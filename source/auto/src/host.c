/* host.c - Android Auto+ without its window. It takes the place of main.cpp, shell.cpp, screen.c, log.c and permit.cpp of the original.
 *
 * Lysview.exe starts this program with a number on its command line and shows what is in the memory both share (../link.h). It ends itself when
 * that number changes or Lysview.exe is gone. The unit's QtVictoriaIF.dll knows only programs with a tile, so what the other files ask of it
 * through qvi() goes to Lysview.exe, and the car's callbacks come back from there.
 *
 * Copyright (C) 2026 Zephyre195, GNU General Public License version 3. The start-up order, the settings and the crash handler are aaayd's. */
#include "cluster.h"
#include "link.h"

#define LOAD(p) __atomic_load_n(&(p), __ATOMIC_ACQUIRE)
#define STORE(p, v) __atomic_store_n(&(p), (v), __ATOMIC_RELEASE)
enum { GONE_MS = 10000, ANSWER_MS = 5000 };

link_block *shared;
const wchar_t *g_data, *g_app;
volatile unsigned log_count, screen_drawn;
void *(*copy_fast)(void *, const void *, size_t) = memcpy;
static HANDLE news, work;
static unsigned me;

/* ---- log.c's part: a line goes to the window's log ---- */
static lock lines_lk;
void log_line(int level, const char *f, ...)
{
  char t[LINK_LINE];
  static unsigned lost;
  va_list ap;
  if (!shared) return;
  va_start(ap, f);
  int n = fmt_v(t, sizeof t - 1, f, ap);
  va_end(ap);
  t[n < (int)sizeof t ? n : (int)sizeof t - 1] = 0;
  lock_in(&lines_lk);
  if (shared->line_put - LOAD(shared->line_got) >= LINK_LINES) lost++;
  else {
    unsigned i = shared->line_put % LINK_LINES;
    shared->lines[i].level = level == AA_ERROR ? 0 : level == AA_INFO ? 1 : 2;
    if (lost) { fmt(shared->lines[i].text, LINK_LINE, "%u lines lost, then: %s", lost, t); lost = 0; } else memcpy(shared->lines[i].text, t, sizeof t);
    STORE(shared->line_put, shared->line_put + 1);
    log_count++;
  }
  lock_out(&lines_lk);
  SetEvent(news);
}
void log_flush(void) { for (int i = 0; shared && i < 100 && LOAD(shared->line_got) != shared->line_put; i++) { SetEvent(news); Sleep(5); } }
void log_sample(const u8 *p, u32 n) { (void)p; (void)n; }

HANDLE thread_start(const char *name, DWORD (*fn)(void *), void *arg, DWORD stack, int priority)
{
  DWORD id = 0;
  HANDLE th = CreateThread(0, stack, fn, arg, stack ? 0x10000 /* STACK_SIZE_PARAM_IS_A_RESERVATION */ : 0, &id);
  if (!th) { LOGE("[thread] %s cannot be started, error %u", name, GetLastError()); return 0; }
  static int (*set)(HANDLE, int);
  if (!set) { HANDLE core = LoadLibraryW(L"coredll.dll"); if (core) set = GetProcAddressW(core, L"CeSetThreadPriority"); }
  if (priority != 251 && set) set(th, priority);
  return th;
}
HANDLE dll_load(const char *name)
{
  wchar_t w[80];
  int i = 0;
  for (; name[i] && i < 79; i++) w[i] = (wchar_t)name[i];
  w[i] = 0;
  HANDLE h = LoadLibraryW(w);
  if (!h) LOGE("[dll] %s cannot be loaded, error %u", name, GetLastError());
  return h;
}
void *dll_function(HANDLE dll, const char *name)
{
  wchar_t w[220];
  int i = 0;
  if (!dll) return 0;
  for (; name[i] && i < 219; i++) w[i] = (wchar_t)name[i];
  w[i] = 0;
  void *p = GetProcAddressW(dll, w);
  if (!p) LOGE("[dll] there is no %s", name);
  return p;
}

static LONG on_crash(void **info)                      /* the shared memory outlives this program: the window writes the line down */
{
  static int count;
  const DWORD *r = info[0], *c = info[1];              /* EXCEPTION_RECORD; CONTEXT: flags, r0 to r12, sp, lr, pc, psr */
  plane_crash();                                       /* the driver display first: it may be reading memory of ours */
  if (count++ < 5) LOGE("[crash] code %x at %x, address %x; lr %x sp %x r0 %x r1 %x r2 %x r3 %x; ihu_main is at %x", r[0], r[3], r[4] > 1 ? r[6] : 0, c[15], c[14], c[1], c[2], c[3], c[4], (u32)ihu_main);
  return 0;                                            /* EXCEPTION_CONTINUE_SEARCH */
}

/* ---- questions to the window ---- */
static lock ask_lk, hear_lk;
static const void *const *listener[2];

static void hear(void)                                 /* the car's callbacks, in their order */
{
  lock_in(&hear_lk);
  while (shared->heard != LOAD(shared->told)) {
    link_event e = shared->events[shared->heard % LINK_EVENTS];
    STORE(shared->heard, shared->heard + 1);
    if ((e.from != FROM_SOUND && e.from != FROM_CAR) || !listener[e.from] || e.call < 1 || e.call >= (e.from == FROM_SOUND ? 14 : 20)) continue;
    void (*call)(void *, int, int) = ((void (*const *)(void *, int, int))listener[e.from][0])[e.call];
    call((void *)listener[e.from], e.a, e.b);
  }
  lock_out(&hear_lk);
}

static int question(int what, int with, u32 *value, const char *const text[5])      /* 0 without an answer */
{
  int r = 0;
  lock_in(&ask_lk);
  shared->ask = what; shared->with = with; shared->answer = 0; shared->value = 0;
  for (int i = 0; i < 5; i++) fmt(shared->text[i], sizeof shared->text[i], "%s", text ? text[i] : "");
  unsigned n = shared->asked + 1;
  STORE(shared->asked, n);
  SetEvent(news);
  u32 t = GetTickCount();
  while (LOAD(shared->answered) != n && GetTickCount() - t < ANSWER_MS) Sleep(1);
  if (LOAD(shared->answered) == n) { r = shared->answer; if (value) *value = shared->value; }
  else LOGE("[host] the window does not answer question %d", what);
  lock_out(&ask_lk);
  hear();                                              /* what the car said to it comes before the answer is used */
  return r;
}

typedef struct { const char *p; u32 n; } text;         /* QVICIF_Common_String, handed over by address */
static int an_object;
static void *object(void) { return &an_object; }
static int sound_listen(void *o, const void *l) { (void)o; listener[FROM_SOUND] = l; return question(ASK_SOUND_LISTEN, 0, 0, 0); }
static int car_listen(void *o, const void *l) { (void)o; listener[FROM_CAR] = l; return question(ASK_CAR_LISTEN, 0, 0, 0); }
#define PLAIN(name, what) static int name(void *o) { (void)o; return question(what, 0, 0, 0); }
PLAIN(priority, ASK_SOUND_PRIORITY) PLAIN(sound, ASK_SOUND) PLAIN(stopped, ASK_SOUND_STOPPED) PLAIN(second, ASK_SECOND) PLAIN(second_back, ASK_SECOND_BACK)
PLAIN(mic, ASK_MIC) PLAIN(mic_back, ASK_MIC_BACK) PLAIN(no_noise, ASK_NO_NOISE)
static int device(void *o, int type, DWORD *d) { (void)o; u32 v = 0xFFFFFFFFu; int r = question(ASK_DEVICE, type, &v, 0); *d = v; return r; }
static int mute(void *o, int on) { (void)o; return question(ASK_MUTE, on & 0xFF, 0, 0); }
static void lines_begin(void *o) { (void)o; question(ASK_LINES_BEGIN, 0, 0, 0); }
static int lines(void *o, const text *a, const text *b, const text *c, const text *d, const text *e)
{
  const char *const t[5] = { a->p, b->p, c->p, d->p, e->p };
  (void)o;
  return question(ASK_LINES, 0, 0, t);
}

void *qvi(const char *name)
{
  static const struct { const char *name; void *fn; } all[] = {
    { "?GetInstance@QVICIFResourceStat@@SAPAV1@XZ", (void *)object }, { "?GetInstance@QVICIFMedia@@SAPAV1@XZ", (void *)object },
    { "?GetInstance@QVICIFHUInfo@@SAPAV1@XZ", (void *)object }, { "?GetInstance@QVICIFBuiltInDIM@@SAPAV1@XZ", (void *)object },
    { "?SetOnEventCallback@QVICIFResourceStat@@QAA_NPAVAbstractQVICIFResourceStatCallBack@@@Z", (void *)sound_listen },
    { "?AddEventCallback@QVICIFHUInfo@@QAA_NPBVAbstractQVICIFHUInfoCallBack@@@Z", (void *)car_listen },
    { "?GetAudioPriority@QVICIFResourceStat@@QBA?AW4QVICIF_AUDIO_PRIORITY@QtVictoriaIF_Common@@XZ", (void *)priority },
    { "?RequestAudioOutputEntertainment@QVICIFResourceStat@@QBA_NXZ", (void *)sound }, { "?ReportStoppedOutEntertainment@QVICIFResourceStat@@QBA_NXZ", (void *)stopped },
    { "?RequestAudioOutputInfotainment@QVICIFResourceStat@@QBA_NXZ", (void *)second }, { "?ReleaseAudioOutputInfotainment@QVICIFResourceStat@@QBA_NXZ", (void *)second_back },
    { "?RequestAudioInputEntertainment@QVICIFResourceStat@@QBA_NXZ", (void *)mic }, { "?ReleaseAudioInputEntertainment@QVICIFResourceStat@@QBA_NXZ", (void *)mic_back },
    { "?GetWaveDeviceId@QVICIFMedia@@QBA_NW4QVICIF_SOUND_WAVE_DEVICE_TYPE@1@PAK@Z", (void *)device },
    { "?RequestSetMuteStatus@QVICIFMedia@@QAA_N_N@Z", (void *)mute }, { "?RequestStartNoiseCanceler@QVICIFMedia@@QAA_NXZ", (void *)no_noise },
    { "?Initialize@QVICIFBuiltInDIM@@QAAXXZ", (void *)lines_begin }, { "?RequestSetNowPlayingInfo@QVICIFBuiltInDIM@@QBA_NUQVICIF_Common_String@@0000@Z", (void *)lines } };
  for (u32 i = 0; i < sizeof all / sizeof *all; i++) if (str_eq(all[i].name, name)) return all[i].fn;
  LOGE("[host] nobody answers for %s", name);
  return 0;
}

/* shortcut: the original registers a phone's address with the unit for Android Auto over Wi-Fi, which takes a program with a tile. So it is by cable
 * only here; view/unit.cpp does the same for the browser's sites and could for this */
int permit_ask(const char *host) { (void)host; return 0; }

/* ---- video.c's part: the pictures lie in the shared memory ---- */
void picture_there(void) { STORE(shared->pictures, shared->pictures + 1); SetEvent(news); }

/* ---- the window's commands, and how things stand ---- */
static void command(int what, int v)
{
  int mapped = g_set.map && g_set.display;
  if (what >= LINK_FINGER && what < LINK_FINGER + 4) { session_touch(what - LINK_FINGER, v >> 26 & 31, (v >> 13 & 8191) * 10000 / 8191, (v & 8191) * 10000 / 8191); return; }
  LOG("[host] command %d, %d", what, v);
  switch (what) {
  case LINK_SHOWN: session_screen(v); return;
  case LINK_KEY: session_key(v == 2 ? AA_KEY_NEXT : v == 3 ? AA_KEY_PREVIOUS : AA_KEY_PLAY_PAUSE); return;
  case LINK_RETRY: usb_retry(); return;
  case LINK_DARE: video_dare(); return;
  case LINK_FPS: g_set.fps = v == 60 ? 60 : 30; break;
  case LINK_SIZE: if (v < 60 || v > 180) return; g_set.size = v; g_set.dpi = 0; break;
  case LINK_LIVE_MAP: g_set.map = v ? MAP_LIVE : 0; if (v) { g_set.display = 2; plane_dare(); } break;
  default: return;
  }
  if (mapped != (g_set.map && g_set.display)) session_map(!mapped);      /* only then: a stream that goes on must not lose its beginning */
  settings_save();
}

static void say(void)
{
  static ui_state u;
  session_ui(&u);
  link_state *s = &shared->state;
  STORE(shared->said, shared->said | 1);
  __sync_synchronize();
  s->stage = u.stage; s->connected = u.connected; s->projecting = u.projecting; s->video_bad = u.video_bad;
  s->map = g_set.map && g_set.display; s->map_held = plane_held(); s->fps = g_set.fps; s->size = g_set.size;
  memcpy(s->head, u.head, sizeof s->head); memcpy(s->detail, u.detail, sizeof s->detail); memcpy(s->phone, u.phone, sizeof s->phone);
  STORE(shared->said, (shared->said | 1) + 1);
}

int ihu_main(void)
{
  static wchar_t dir[260], data[300], app[300], path[320];
  for (const wchar_t *c = ihu_cmdline; c && *c; c++) if (*c >= '0' && *c <= '9') me = me * 10 + (unsigned)(*c - '0');
  HANDLE h = CreateFileMappingW(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof(link_block), LINK_MAP);
  link_block *b = h ? MapViewOfFile(h, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(link_block)) : 0;
  if (!b || !me || LOAD(b->owner) != me) return 1;     /* not started by Lysview */
  news = CreateEventW(0, 0, 0, LINK_NEWS); work = CreateEventW(0, 0, 0, LINK_WORK);
  lock_init(&lines_lk); lock_init(&ask_lk); lock_init(&hear_lk);
  shared = b;
  int n = (int)GetModuleFileNameW(0, dir, 260);
  while (n > 0 && dir[n - 1] != L'\\') n--;
  dir[n] = 0;                                          /* ...0x000000B9\app\ */
  wsprintfW(app, L"%sauto\\", dir);
  int k = n - 1;
  while (k > 0 && dir[k - 1] != L'\\') k--;
  dir[k > 0 ? k : 0] = 0;
  wsprintfW(path, L"%sdata\\auto", dir);
  CreateDirectoryW(path, 0);
  wsprintfW(data, L"%s\\", path);
  g_data = data; g_app = app;
  HANDLE core = LoadLibraryW(L"coredll.dll");
  void *(*fast)(void *, const void *, size_t) = core ? GetProcAddressW(core, L"memcpy") : 0;
  void *(*handler)(DWORD, void *) = core ? GetProcAddressW(core, L"AddVectoredExceptionHandler") : 0;
  if (fast) copy_fast = fast;
  if (handler) handler(1, on_crash);
  LOG("[host] Android Auto+ " APP_VERSION " for Lysview, ihu_main at %x", (u32)ihu_main);
  if (ihu30()) { LOGE("[host] this is an IHU 3.0: Lysview's Android Auto is for the 3.2 only"); log_flush(); return 2; }
  settings_load();
  g_set.wireless = 0;                                  /* shortcut: see permit_ask. By cable only until a car has shown that it works */
  video_check();
  plane_check();
  session_start();
  plane_repair();
  car_start();
  dim_start();
  sound_start();
  mic_start();
  wheel_start();
  usb_start();
  for (u32 told = 0; LOAD(b->owner) == me && GetTickCount() - LOAD(b->beat) < GONE_MS; WaitForSingleObject(work, 20)) {
    while (b->got != LOAD(b->put)) {
      link_command c = b->commands[b->got % LINK_COMMANDS];
      STORE(b->got, b->got + 1);
      command(c.what, c.value);
    }
    hear();
    screen_drawn = b->drawn;
    if (GetTickCount() - told >= 100) { told = GetTickCount(); say(); }
  }
  LOG("[host] ends: %s", LOAD(b->owner) == me ? "the window is gone" : "the window wants it");
  usb_end();
  session_bye();
  map_end();                                           /* the driver display is given back */
  cluster_end(1000);
  video_end(2500);
  Sleep(400);
  LOG("[host] ended");
  log_flush();
  return 0;
}
