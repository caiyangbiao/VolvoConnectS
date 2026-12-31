/* marks.c - what Lysview remembers between starts, as files in data: the look, the accent colour, and plain marks.
 * This was in Lysview's view/carplay.c; the CarPlay machinery itself is CarPlay Core's now, which keeps its own marks
 * (full, dim-30/60, two-fingers, ...) in the same folder. */
#include "unit.h"

static const wchar_t *kept(const wchar_t *name) { static wchar_t w[8][300]; static int n; int i = __sync_fetch_and_add(&n, 1) & 7; wsprintfW(w[i], L"%s%s", g_data, name); return w[i]; }
static int there(const wchar_t *name) { return GetFileAttributesW(kept(name)) != 0xFFFFFFFFu; }
static int leave_mark(const wchar_t *name)
{
  HANDLE h = CreateFileW(kept(name), GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (h == INVALID_HANDLE_VALUE) { LOGE("[car] %S cannot be written, error %u", name, GetLastError()); return 0; }
  CloseHandle(h);
  return 1;
}
volatile int look_state;
static const wchar_t *const LOOK[2] = { L"look-light", L"look-dark" };
void look_set(int look) { for (int i = 0; i < 2; i++) if (look == i + 1) leave_mark(LOOK[i]); else DeleteFileW(kept(LOOK[i])); look_state = look; }

enum { ACCENTS = 5 };
volatile int accent_state;
static const wchar_t *const ACCENT[ACCENTS] = { 0, L"accent-1", L"accent-2", L"accent-3", L"accent-4" };
void accent_set(int which) { for (int i = 1; i < ACCENTS; i++) keep_mark(ACCENT[i], which == i); accent_state = which < ACCENTS ? which : 0; }

void choices_remembered(void)
{
  look_state = there(LOOK[0]) ? 1 : there(LOOK[1]) ? 2 : 0;
  for (int i = 1; i < ACCENTS; i++) if (there(ACCENT[i])) accent_state = i;
}
