/* text.c - what WebKit asks the unit's text library (ICU 4.0) for and does not get.
 *
 * The unit's icudt40.dll, where the library's tables should be, is empty. So ubrk_open() (where may a text be split) and ucol_open() (what
 * comes first in a list) return nothing, WebKit does not look, and the browser ended at the first text it had to split: in ubrk_isBoundary
 * with 0. Those functions are answered here instead, by simple rules. WebKit's own table of the functions it calls is changed for that; it is
 * in the library's data, which each program has for itself. The rules follow Unicode's UAX 14 and 29 in outline.
 * shortcut: Thai, Lao and Khmer lines break only at spaces, flags of two letters may be split; a dictionary would be needed. */
#include <ihu/ihu.h>
#include "../view/util.h"

enum { BY_LETTER = 0, BY_WORD, BY_LINE, BY_SENTENCE, DONE = -1 };
typedef struct { int kind, n, at, room; const u16 *t; u16 *own; } splitter;

static signed char (*kind_of)(int c);                  /* u_charType: needs no table */
static int (*next_of)(void *text);                     /* utext_next32 */

static int mark(int c) { return c >= 0x300 && (c == 0x200D || (c >= 0xFE00 && c <= 0xFE0F) || (c >= 0x1F3FB && c <= 0x1F3FF) || (kind_of(c) >= 6 && kind_of(c) <= 8)); }
static int digit(int c) { return c < 128 ? c >= '0' && c <= '9' : kind_of(c) == 9; }
static int wide(int c) { return (c >= 0x2E80 && c <= 0x9FFF && c != 0x3000) || (c >= 0xAC00 && c <= 0xD7A3) || (c >= 0xF900 && c <= 0xFAFF) || (c >= 0xFF01 && c <= 0xFF60) || (c >= 0x1F300 && c <= 0x1FAFF) || (c >= 0x20000 && c <= 0x3FFFF); }
static int letter(int c)
{
  if (c < 128) return (c | 32) >= 'a' && (c | 32) <= 'z';
  return kind_of(c) >= 1 && kind_of(c) <= 5 && !(wide(c) && !(c >= 0xAC00 && c <= 0xD7A3));
}
static int space(int c) { return c == ' ' || c == '\t' || c == 0x1680 || (c >= 0x2000 && c <= 0x200A && c != 0x2007) || c == 0x205F || c == 0x3000; }
static int newline(int c) { return (c >= 10 && c <= 13) || c == 0x85 || c == 0x2028 || c == 0x2029; }
static int one_of(int c, const u16 *set) { while (*set) if (*set++ == c) return 1; return 0; }

static int before(const splitter *s, int i)            /* the character that ends at i */
{
  if (i <= 0) return 0;
  int c = s->t[i - 1];
  return (c & 0xFC00) == 0xDC00 && i > 1 && (s->t[i - 2] & 0xFC00) == 0xD800 ? 0x10000 + ((s->t[i - 2] & 0x3FF) << 10) + (c & 0x3FF) : c;
}
static int from(const splitter *s, int i)              /* the one that begins there */
{
  if (i >= s->n) return 0;
  int c = s->t[i];
  return (c & 0xFC00) == 0xD800 && i + 1 < s->n && (s->t[i + 1] & 0xFC00) == 0xDC00 ? 0x10000 + ((c & 0x3FF) << 10) + (s->t[i + 1] & 0x3FF) : c;
}

static int splits(const splitter *s, int i)            /* may it be split there? */
{
  static const u16 not_first[] = { '!', ')', ',', '.', ':', ';', '?', ']', '}', '/', '%', '"', '\'', 0xBB, 0x2019, 0x201D, 0x2026, 0x3001, 0x3002, 0x3005, 0x3009, 0x300B, 0x300D, 0x300F, 0x3011, 0x3015, 0x3041, 0x3043, 0x3045,
    0x3047, 0x3049, 0x3063, 0x3083, 0x3085, 0x3087, 0x30A1, 0x30A3, 0x30A5, 0x30A7, 0x30A9, 0x30C3, 0x30E3, 0x30E5, 0x30E7, 0x30FB, 0x30FC, 0xFF01, 0xFF09, 0xFF0C, 0xFF0E, 0xFF1A, 0xFF1B, 0xFF1F, 0xFF3D, 0xFF5D, 0 };
  static const u16 not_last[] = { '(', '[', '{', '"', '\'', 0xAB, 0x2018, 0x201C, 0x3008, 0x300A, 0x300C, 0x300E, 0x3010, 0x3014, 0xFF08, 0xFF3B, 0xFF5B, 0 };
  if (i <= 0 || i >= s->n) return i == 0 || i == s->n;
  if ((s->t[i] & 0xFC00) == 0xDC00 && (s->t[i - 1] & 0xFC00) == 0xD800) return 0;
  int a = before(s, i), b = from(s, i);
  if (a == '\r' && b == '\n') return 0;
  if (newline(a)) return 1;
  if (mark(b) || a == 0x200D) return s->kind != BY_LETTER && s->kind != BY_LINE && (space(a) || newline(a));
  if (s->kind == BY_LETTER) return 1;
  for (int k = i; mark(a) && k > 0; ) { k -= a > 0xFFFF ? 2 : 1; a = before(s, k); }      /* a letter with its marks */
  if (s->kind == BY_LINE) {
    if (newline(b) || space(b) || a == 0xA0 || b == 0xA0 || a == 0x2060 || b == 0x2060 || a == 0xFEFF || b == 0xFEFF) return 0;
    if (space(a) || a == 0x200B) return b != 0x200B;
    if (a == 0xAD || a == 0x2013 || a == 0x2014 || a == 0x2010) return !one_of(b, not_first);
    if (a == '-') return letter(b) && i > 1 && !space(before(s, i - 1));
    return (wide(a) || wide(b)) && !one_of(b, not_first) && !one_of(a, not_last);
  }
  if (s->kind == BY_SENTENCE) {
    int k = i, c;
    if (space(b) || !space(a)) return 0;
    while (space(c = before(s, k))) k--;
    while (c == '"' || c == ')' || c == 0x201D || c == 0x2019) c = before(s, --k);
    return c == '.' || c == '!' || c == '?';
  }
  int left = letter(a) || digit(a) || a == '_', right = letter(b) || digit(b) || b == '_';
  if (left && right) return 0;
  if (left && (b == '\'' || b == 0x2019 || b == '.')) { int c = from(s, i + 1); if (letter(a) && letter(c)) return 0; }
  if (right && (a == '\'' || a == 0x2019 || a == '.')) { int c = before(s, i - 1); if (letter(c) && letter(b)) return 0; }
  if (digit(a) && (b == '.' || b == ',') && digit(from(s, i + 1))) return 0;
  if (digit(b) && (a == '.' || a == ',') && digit(before(s, i - 1))) return 0;
  return 1;
}

/* ---- as ICU's header has them ---- */
static int set_text(splitter *s, const u16 *t, int n, int *e)
{
  if (*e > 0) return 0;
  if (n < 0) for (n = 0; t && t[n]; n++) {}
  s->t = t; s->n = t ? n : 0; s->at = 0;
  return 1;
}
static void brk_set_text(splitter *s, const u16 *t, int n, int *e) { if (s) set_text(s, t, n, e); }
static splitter *brk_open(int kind, const char *language, const u16 *t, int n, int *e)
{
  (void)language;
  if (*e > 0) return 0;
  splitter *s = ihu_alloc(sizeof *s);
  if (!s) { *e = 7; return 0; }                        /* U_MEMORY_ALLOCATION_ERROR */
  s->kind = kind >= BY_LETTER && kind <= BY_SENTENCE ? kind : BY_LETTER;
  *e = 0;
  set_text(s, t, n, e);
  return s;
}
static splitter *brk_open_rules(const u16 *rules, int rules_n, const u16 *t, int n, void *where, int *e) { (void)rules; (void)rules_n; (void)where; return brk_open(BY_LETTER, 0, t, n, e); }      /* WebKit's are for the cursor, letter by letter */
static void brk_close(splitter *s) { if (s) { if (s->own) ihu_free(s->own); ihu_free(s); } }
static void brk_set_utext(splitter *s, void *text, int *e)      /* WebKit's own kind of text; it is new and at its beginning */
{
  if (!s || *e > 0) return;
  int n = 0;
  for (int c; (c = next_of(text)) >= 0; ) {
    if (n + 2 > s->room) {
      int room = s->room ? s->room * 2 : 256;
      u16 *more = room < 1 << 24 ? ihu_alloc((size_t)room * 2) : 0;
      if (!more) { *e = 7; break; }
      if (s->own) { memcpy(more, s->own, (size_t)n * 2); ihu_free(s->own); }
      s->own = more; s->room = room;
    }
    if (c > 0xFFFF) { s->own[n++] = (u16)(0xD7C0 + (c >> 10)); s->own[n++] = (u16)(0xDC00 | (c & 0x3FF)); }
    else s->own[n++] = (u16)c;
  }
  s->t = s->own; s->n = n; s->at = 0;
}
static int brk_first(splitter *s) { return s ? s->at = 0 : DONE; }
static int brk_current(const splitter *s) { return s ? s->at : DONE; }
static int brk_following(splitter *s, int i)
{
  if (!s) return DONE;
  if (i < 0) return s->at = 0;
  if (i >= s->n) { s->at = s->n; return DONE; }
  do i++; while (!splits(s, i));
  return s->at = i;
}
static int brk_next(splitter *s) { return s ? brk_following(s, s->at) : DONE; }
static int brk_preceding(splitter *s, int i)
{
  if (!s) return DONE;
  if (i > s->n) return s->at = s->n;
  if (i <= 0) { s->at = 0; return DONE; }
  do i--; while (!splits(s, i));
  return s->at = i;
}
static signed char brk_is_boundary(splitter *s, int i)
{
  if (!s) return 1;
  if (i < 0) { s->at = 0; return 0; }
  if (i > s->n) { s->at = s->n; return 0; }
  if (splits(s, i)) { s->at = i; return 1; }
  brk_following(s, i);
  return 0;
}
static int brk_status(splitter *s)                     /* what kind of word has just ended: 0 none, 100 a number, 200 letters, 400 a sign */
{
  int c = s ? before(s, s->at) : 0;
  if (!s || s->kind != BY_WORD || !c) return 0;
  return digit(c) ? 100 : letter(c) || mark(c) ? 200 : wide(c) ? 400 : 0;
}

/* sorting: without regard to capitals, then with. shortcut: "ä" comes after "z"; use a table if anybody sorts lists in the car */
static int order;                                      /* stands for the thing that would be opened */
static void *col_open(const char *language, int *e) { (void)language; *e = 0; return &order; }
static void nothing(void) {}
static int zero(void) { return 0; }
static int lower(int c) { return c >= 'A' && c <= 'Z' ? c + 32 : (c >= 0xC0 && c <= 0xDE && c != 0xD7) || (c >= 0x410 && c <= 0x42F) || (c >= 0x391 && c <= 0x3A9) ? c + 32 : c; }
static int col_compare(const void *o, const u16 *a, int n, const u16 *b, int m)
{
  (void)o;
  int by_case = 0;
  if (n < 0) for (n = 0; a[n]; n++) {}
  if (m < 0) for (m = 0; b[m]; m++) {}
  for (int i = 0; i < n && i < m; i++) {
    int x = lower(a[i]), y = lower(b[i]);
    if (x != y) return x < y ? -1 : 1;
    if (!by_case && a[i] != b[i]) by_case = a[i] > b[i] ? -1 : 1;      /* small letters first */
  }
  return n != m ? n < m ? -1 : 1 : by_case;
}
static const char *col_language(void *o, int kind, int *e) { (void)o; (void)kind; *e = 0; return ""; }
static void col_set(void *o, int what, int v, int *e) { (void)o; (void)what; (void)v; *e = 0; }
static int col_get(void *o, int what, int *e) { (void)o; (void)what; *e = 0; return 0; }
static void *search_open(const u16 *a, int n, const u16 *b, int m, const char *l, void *k, int *e) { (void)a; (void)n; (void)b; (void)m; (void)l; (void)k; *e = 0; return &order; }
static void *search_order(void *s) { (void)s; return &order; }
static int search_next(void *s, int *e) { (void)s; *e = 0; return DONE; }      /* nothing is ever found: Lysview has no "find in page" */
static void search_set(void *s, void *a, int b, int *e) { (void)s; (void)a; (void)b; *e = 0; }
static void search_at(void *s, int a, int *e) { (void)s; (void)a; *e = 0; }

#ifndef TEXT_TEST
void *picture_reader(void *self, void *from, const void *format);      /* main.cpp */
void *(*qt_reader)(void *, void *, const void *);      /* Qt's own, which it calls */
#define READER L"??0QImageReader@@QAA@PAVQIODevice@@ABVQByteArray@@@Z"
#endif
static const struct { const wchar_t *library, *name; const void *ours; } ANSWERS[] = {
#ifndef TEXT_TEST
  { L"Qt5Gui.dll", READER, (const void *)picture_reader },
#endif
#define BRK(name, f) { L"icuuc40.dll", L"ubrk_" name L"_4_0", (const void *)f }
#define COL(name, f) { L"icuin40.dll", name L"_4_0", (const void *)f }
  BRK(L"open", brk_open), BRK(L"openRules", brk_open_rules), BRK(L"close", brk_close), BRK(L"setText", brk_set_text), BRK(L"setUText", brk_set_utext), BRK(L"first", brk_first), BRK(L"next", brk_next),
  BRK(L"current", brk_current), BRK(L"following", brk_following), BRK(L"preceding", brk_preceding), BRK(L"isBoundary", brk_is_boundary), BRK(L"getRuleStatus", brk_status),
  COL(L"ucol_open", col_open), COL(L"ucol_close", nothing), COL(L"ucol_strcoll", col_compare), COL(L"ucol_getLocaleByType", col_language), COL(L"ucol_setAttribute", col_set), COL(L"ucol_getAttribute", col_get),
  COL(L"ucol_getStrength", zero), COL(L"ucol_setStrength", nothing), COL(L"usearch_open", search_open), COL(L"usearch_getCollator", search_order), COL(L"usearch_next", search_next), COL(L"usearch_getMatchedLength", zero),
  COL(L"usearch_reset", nothing), COL(L"usearch_setText", search_set), COL(L"usearch_setPattern", search_set), COL(L"usearch_setOffset", search_at),
};
enum { ALL = sizeof ANSWERS / sizeof ANSWERS[0] };

#ifndef TEXT_TEST
void text_start(void)                                  /* before the first page */
{
  static wchar_t path[300];
  static u8 head[4096];
  struct { u8 *base; DWORD size; void *entry; } m = { 0, 0, 0 };
  DWORD got = 0;
  int put = 0;
  HANDLE core = LoadLibraryW(L"coredll.dll"), web = LoadLibraryW(L"Qt5WebKit.dll"), words = LoadLibraryW(L"icuuc40.dll");
  BOOL (*about)(HANDLE, HANDLE, void *, DWORD) = core ? GetProcAddressW(core, L"GetModuleInformation") : 0;
  if (words) { kind_of = GetProcAddressW(words, L"u_charType_4_0"); next_of = GetProcAddressW(words, L"utext_next32_4_0"); }
  if (!web || !about || !kind_of || !next_of || !about((HANDLE)0x42, web, &m, sizeof m) || !m.base) { LOG("ERROR the text library is not as expected: %d %d %d %d", web != 0, about != 0, kind_of != 0, next_of != 0); return; }
  LOG("Qt5WebKit.dll is at %x, %x bytes", (u32)m.base, m.size);
  GetModuleFileNameW(web, path, 299);
  HANDLE f = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  if (f == INVALID_HANDLE_VALUE) { LOG("ERROR Qt5WebKit.dll cannot be read, error %u", GetLastError()); return; }
  BOOL read = ReadFile(f, head, sizeof head, &got, 0);
  CloseHandle(f);
  u32 pe = *(u32 *)(void *)(head + 0x3C);
  if (!read || got != sizeof head || pe > sizeof head - 256 || (pe & 3) || memcmp(head + pe, "PE\0", 4)) { LOG("ERROR Qt5WebKit.dll is not understood"); return; }
  u32 at = *(u32 *)(void *)(head + pe + 24 + 96 + 12 * 8), size = *(u32 *)(void *)(head + pe + 24 + 96 + 12 * 8 + 4);      /* where the addresses of what it calls are */
  if (!at || (at & 3) || size > 1 << 16 || at > m.size || size > m.size - at) { LOG("ERROR Qt5WebKit.dll has no table: %x %x", at, size); return; }
  void **slot = (void **)(void *)(m.base + at);
  HANDLE gui = LoadLibraryW(L"Qt5Gui.dll");
  qt_reader = gui ? GetProcAddressW(gui, READER) : 0;
  for (int i = 0; i < ALL; i++) {
    HANDLE l = LoadLibraryW(ANSWERS[i].library);
    void *theirs = l ? GetProcAddressW(l, ANSWERS[i].name) : 0;
    for (u32 k = 0; theirs && k < size / 4; k++) if (slot[k] == theirs) { slot[k] = (void *)ANSWERS[i].ours; put++; }
  }
  LOG("%s%d of %d functions are answered here", put == ALL ? "" : "ERROR ", put, (int)ALL);
}
#endif
