/* android.c - Android Auto: starts and ends auto\src (Auto.exe), and carries things between it and the page.
 *
 * It is a program of its own (../auto/README.md). The unit gives its sound, its microphone and the lines on the driver display only to a program
 * with a tile, so Auto.exe asks this one for them (../auto/link.h), and a thread here answers: what those calls are was found by aaayd for
 * Android Auto+. All but android_take and that thread on the window's thread. */
#include "unit.h"
#include "../auto/link.h"

#define LOAD(p) __atomic_load_n(&(p), __ATOMIC_ACQUIRE)
#define STORE(p, v) __atomic_store_n(&(p), (v), __ATOMIC_RELEASE)
enum { END_MS = 8000 };                                /* it gives the driver display back and closes the decoder, each with a limit of its own */

volatile int android_state;
static link_block *b;
static HANDLE process, news, work;
static int want, leaving, shown;
static u32 left_at;

/* ---- what the unit says, for Auto.exe ---- */
static lock events_lk;
static void event(int from, int call, int x, int y)    /* on any thread of the unit's */
{
  lock_in(&events_lk);
  if (b->told - LOAD(b->heard) < LINK_EVENTS) { b->events[b->told % LINK_EVENTS] = (link_event){ from, call, x, y }; STORE(b->told, b->told + 1); }
  lock_out(&events_lk);
  SetEvent(work);
}
#define SOUND(n) static void sound##n(void *o, int x) { (void)o; event(FROM_SOUND, n, x, 0); }
#define CAR(n) static void car##n(void *o, int x, int y) { (void)o; event(FROM_CAR, n, x, y); }
SOUND(0) SOUND(1) SOUND(2) SOUND(3) SOUND(4) SOUND(5) SOUND(6) SOUND(7) SOUND(8) SOUND(9) SOUND(10) SOUND(11) SOUND(12) SOUND(13)
CAR(0) CAR(1) CAR(2) CAR(3) CAR(4) CAR(5) CAR(6) CAR(7) CAR(8) CAR(9) CAR(10) CAR(11) CAR(12) CAR(13) CAR(14) CAR(15) CAR(16) CAR(17) CAR(18) CAR(19)
#define F(n) (void *)n
static void *const sound_calls[14] = { F(sound0), F(sound1), F(sound2), F(sound3), F(sound4), F(sound5), F(sound6), F(sound7), F(sound8), F(sound9), F(sound10), F(sound11), F(sound12), F(sound13) };
static void *const car_calls[20] = { F(car0), F(car1), F(car2), F(car3), F(car4), F(car5), F(car6), F(car7), F(car8), F(car9), F(car10), F(car11), F(car12), F(car13), F(car14), F(car15), F(car16), F(car17), F(car18), F(car19) };
static const void *const sound_listener[1] = { sound_calls }, *const car_listener[1] = { car_calls };      /* as C++ objects look: a pointer to their functions */

/* ---- the questions ---- */
typedef struct { const char *p; u32 n; } text;         /* QVICIF_Common_String, handed over by address. The 0 at the end counts */
typedef int (*plain)(void *);
static struct { void *sound, *media, *car, *lines; void *ask[ASK_LINES + 1]; } unit;

static void look_up(void)
{
  static int done;
  if (done) return;
  done = 1;
  HANDLE m = dll_load("QtVictoriaIF.dll");
  static const struct { int what; const char *name; } all[] = {
    { ASK_SOUND_LISTEN, "?SetOnEventCallback@QVICIFResourceStat@@QAA_NPAVAbstractQVICIFResourceStatCallBack@@@Z" },
    { ASK_SOUND_PRIORITY, "?GetAudioPriority@QVICIFResourceStat@@QBA?AW4QVICIF_AUDIO_PRIORITY@QtVictoriaIF_Common@@XZ" },
    { ASK_SOUND, "?RequestAudioOutputEntertainment@QVICIFResourceStat@@QBA_NXZ" }, { ASK_SOUND_STOPPED, "?ReportStoppedOutEntertainment@QVICIFResourceStat@@QBA_NXZ" },
    { ASK_SECOND, "?RequestAudioOutputInfotainment@QVICIFResourceStat@@QBA_NXZ" }, { ASK_SECOND_BACK, "?ReleaseAudioOutputInfotainment@QVICIFResourceStat@@QBA_NXZ" },
    { ASK_MIC, "?RequestAudioInputEntertainment@QVICIFResourceStat@@QBA_NXZ" }, { ASK_MIC_BACK, "?ReleaseAudioInputEntertainment@QVICIFResourceStat@@QBA_NXZ" },
    { ASK_DEVICE, "?GetWaveDeviceId@QVICIFMedia@@QBA_NW4QVICIF_SOUND_WAVE_DEVICE_TYPE@1@PAK@Z" }, { ASK_MUTE, "?RequestSetMuteStatus@QVICIFMedia@@QAA_N_N@Z" },
    { ASK_NO_NOISE, "?RequestStartNoiseCanceler@QVICIFMedia@@QAA_NXZ" }, { ASK_CAR_LISTEN, "?AddEventCallback@QVICIFHUInfo@@QAA_NPBVAbstractQVICIFHUInfoCallBack@@@Z" },
    { ASK_LINES_BEGIN, "?Initialize@QVICIFBuiltInDIM@@QAAXXZ" }, { ASK_LINES, "?RequestSetNowPlayingInfo@QVICIFBuiltInDIM@@QBA_NUQVICIF_Common_String@@0000@Z" } };
  for (u32 i = 0; i < sizeof all / sizeof *all; i++) unit.ask[all[i].what] = dll_function(m, all[i].name);
  void *(*get)(void);
  if ((get = dll_function(m, "?GetInstance@QVICIFResourceStat@@SAPAV1@XZ"))) unit.sound = get();
  if ((get = dll_function(m, "?GetInstance@QVICIFMedia@@SAPAV1@XZ"))) unit.media = get();
  if ((get = dll_function(m, "?GetInstance@QVICIFHUInfo@@SAPAV1@XZ"))) unit.car = get();
}

static int answer(int what, int with)
{
  static int heard[ASK_LINES + 1];                     /* it listens, or has begun: once, however often Auto.exe is started */
  look_up();
  if (what <= ASK_NOTHING || what > ASK_LINES || !unit.ask[what]) return 0;
  void *f = unit.ask[what];
  void *o = what >= ASK_LINES_BEGIN ? unit.lines : what == ASK_CAR_LISTEN ? unit.car : what >= ASK_DEVICE ? unit.media : unit.sound;
  if (what == ASK_LINES_BEGIN) {                       /* not touched before it is needed */
    void *(*get)(void) = dll_function(dll_load("QtVictoriaIF.dll"), "?GetInstance@QVICIFBuiltInDIM@@SAPAV1@XZ");
    if (!o) o = unit.lines = get ? get() : 0;
  }
  if (!o) return 0;
  switch (what) {
  case ASK_SOUND_LISTEN: case ASK_CAR_LISTEN:
    if (!heard[what]) heard[what] = ((int (*)(void *, const void *))f)(o, what == ASK_CAR_LISTEN ? car_listener : sound_listener) & 0xFF;
    return heard[what];
  case ASK_LINES_BEGIN: if (!heard[what]) { heard[what] = 1; ((void (*)(void *))f)(o); } return 1;
  case ASK_DEVICE: { DWORD d = 0xFFFFFFFFu; int r = ((int (*)(void *, int, DWORD *))f)(o, with, &d) & 0xFF; b->value = d; return r; }
  case ASK_SOUND_PRIORITY: return ((plain)f)(o);
  case ASK_MUTE: return ((int (*)(void *, int))f)(o, with) & 0xFF;
  case ASK_LINES: {
    static char copy[5][320];
    text t[5];
    for (int i = 0; i < 5; i++) {
      memcpy(copy[i], b->text[i], 320); copy[i][319] = 0;
      u32 n = (u32)strlen(copy[i]);
      t[i] = (text){ copy[i], n ? n + 1 : 0 };
    }
    return ((int (*)(void *, const text *, const text *, const text *, const text *, const text *))f)(o, &t[0], &t[1], &t[2], &t[3], &t[4]) & 0xFF;
  }
  }
  return ((plain)f)(o) & 0xFF;
}

static DWORD clerk(void *unused)
{
  (void)unused;
  touch_stack(6);
  for (u32 seen = 0; ; WaitForSingleObject(news, 200)) {
    STORE(b->beat, GetTickCount());                    /* not the window's thread: that one can be held up for long while the unit starts */
    STORE(b->line_got, LOAD(b->line_put));            /* what Auto.exe says of itself is not kept */
    u32 n = LOAD(b->asked);
    if (n != b->answered) { b->answer = answer(b->ask, b->with); STORE(b->answered, n); SetEvent(work); }
    u32 p = LOAD(b->pictures);
    if (p != seen) { seen = p; if (video_came) video_came(); }
  }
  return 0;
}

/* ---- the program ---- */
static void put(int what, int value)
{
  if (!process || leaving || b->put - LOAD(b->got) >= LINK_COMMANDS) return;
  b->commands[b->put % LINK_COMMANDS] = (link_command){ what, value };
  STORE(b->put, b->put + 1);
  SetEvent(work);
}

static int begin(void)
{
  static wchar_t path[320], number[16];
  static u32 last;
  PROCESS_INFORMATION p = { 0 };
  if (!b) {
    news = CreateEventW(0, 0, 0, LINK_NEWS); work = CreateEventW(0, 0, 0, LINK_WORK);
    HANDLE h = CreateFileMappingW(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof(link_block), LINK_MAP);
    link_block *m = h ? MapViewOfFile(h, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(link_block)) : 0;
    if (!m || !news || !work) { LOGE("[android] no shared memory, error %u", GetLastError()); return 0; }
    lock_init(&events_lk);
    memset(m, 0, offsetof(link_block, picture));
    m->newest = m->showing = -1;
    b = m;
    if (!thread_start("android", clerk, 0, 128 * 1024, 235)) return 0;      /* as Auto.exe's thread for the sound, which waits for it */
  }
  b->got = b->put; b->heard = b->told; b->newest = -1; b->answered = b->asked;
  memset(&b->state, 0, sizeof b->state);
  b->said &= ~1u;
  u32 me = GetTickCount() & 0x7FFFFFFF;
  if (me <= last) me = last + 1;
  last = me;
  STORE(b->beat, GetTickCount());
  STORE(b->owner, me);
  wsprintfW(path, L"%sapp\\Auto.exe", g_base);
  wsprintfW(number, L"%d", me);
  if (!CreateProcessW(path, number, 0, 0, 0, 0, 0, 0, 0, &p)) { LOGE("[android] Auto.exe cannot be started, error %u", GetLastError()); b->owner = 0; return 0; }
  CloseHandle(p.hThread);
  process = p.hProcess;
  leaving = 0;
  put(LINK_SHOWN, shown);
  LOG("[android] Auto.exe is started");
  return 1;
}

void android_set(int on)
{
  want = on;
  keep_mark(L"android", on);
  if (!on && !process) android_state = ANDROID_OFF;    /* also when it had ended by itself */
}

void android_beat(void)
{
  static int asked;
  static wchar_t mark[300];
  if (!asked++) { wsprintfW(mark, L"%sandroid", g_data); if (ihu_file_exists(mark)) { LOG("[android] it was on"); want = 1; } }
  if (process) {
    if (!want && !leaving) { leaving = 1; left_at = GetTickCount(); STORE(b->owner, 0); SetEvent(work); }
    int over = WaitForSingleObject(process, 0) == 0;
    if (!over && leaving && GetTickCount() - left_at > END_MS) { LOGE("[android] it does not end by itself"); TerminateProcess(process, 0); over = 1; }
    if (over) {
      DWORD code = 0;
      GetExitCodeProcess(process, &code);
      CloseHandle(process);
      process = 0;
      b->newest = -1;
      if (!leaving) { LOGE("[android] Auto.exe has ended by itself, %x", code); want = 0; android_state = ANDROID_ENDED; return; }      /* the mark stays: with the next start again */
    }
  }
  if (!process) { if (want && !begin()) { want = 0; android_state = ANDROID_ENDED; return; } if (!want && android_state != ANDROID_ENDED) android_state = ANDROID_OFF; }
  if (process) android_state = leaving ? ANDROID_ENDS : ANDROID_ON;
}

void android_end(void)
{
  want = 0;
  for (int i = 0; i < 200 && process; i++) { android_beat(); Sleep(20); }
}

void android_show(int on) { if (on == shown) return; shown = on; put(LINK_SHOWN, on); }
void android_command(int what, int value) { put(what, value); }

void android_look(link_state *s)                       /* how it stands; all 0 while it does not run */
{
  static link_state good;
  if (!process || leaving) { memset(s, 0, sizeof *s); memset(&good, 0, sizeof good); return; }
  u32 n = LOAD(b->said);
  if (!(n & 1)) {                                      /* being written: as it was */
    memcpy(s, &b->state, sizeof *s);
    __sync_synchronize();
    if (LOAD(b->said) == n) { s->head[sizeof s->head - 1] = s->detail[sizeof s->detail - 1] = s->phone[sizeof s->phone - 1] = 0; good = *s; }
  }
  *s = good;
}

/* ---- the picture ---- */
unsigned android_pictures(void) { return b && process && !leaving ? LOAD(b->pictures) : 0; }
const u8 *android_take(const u8 **uv, int *w, int *h, int *fresh)      /* the drawing thread; stays as it is until the next call */
{
  static u32 taken;
  static int before = -1;
  if (!b) return 0;
  u32 count = LOAD(b->pictures);
  int n;
  do { n = LOAD(b->newest); __atomic_store_n(&b->showing, n, __ATOMIC_SEQ_CST); } while (__atomic_load_n(&b->newest, __ATOMIC_SEQ_CST) != n);      /* once it is still the newest, Auto.exe has seen that it is taken */
  if (n < 0 || n > 2) return 0;
  *w = b->width[n]; *h = b->height[n];
  if (*w < 2 || *h < 2 || *w > 1920 || *h > 1920 || *w * *h * 3 / 2 > LINK_PICTURE) return 0;
  *fresh = n != before || count != taken;
  if (*fresh) b->drawn++;
  before = n; taken = count;
  *uv = b->picture[n] + *w * *h;
  return b->picture[n];
}
