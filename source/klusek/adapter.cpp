/* adapter.cpp - Volvo Connect S: the Lysview shell (qml/, view/shell.cpp) with the CarPlay core replaced.
 *
 * Everything the shell asks of a CarPlay core (view/carplay_core.h, the interface nis057489's CarPlay Core
 * defined) is answered here by klusekP/SensusCarPlay's independent receiver instead: a second program
 * (VolvoConnectSReceiver.exe) that pairs with the iPhone itself, asks it for the whole centre screen
 * (748 x 856) and a map on the driver display, and hands the picture, the sound and the fingers over
 * through shared memory (klusek/src/shared.h). This file is the app's side of that: the hardware decoder
 * and the drawing (klusek/src/decoder.h, paint.h), the loudspeakers and microphone (voice.h), and the
 * receiver's life (Connect on the dashboard tile starts it, Stop ends it).
 *
 * Differences the shell cannot see past, and where they are taken up:
 *  - the receiver is always full size, so the picture-size choice has nothing to choose (carplay_resize_to);
 *  - two fingers are always described to the phone (pinch-to-zoom), the toggle only stops the second
 *    finger being passed on (carplay_fingers);
 *  - the driver-display map is part of the session; the toggle is remembered and reported, and takes
 *    effect by not asking the phone for the map (dim_map, data\dim-off, read by the receiver);
 *  - leaving full view hides the picture but keeps the session (music and the DIM map go on, as in
 *    klusekP's app); only Stop ends the receiver (carplay_stop, command 7).
 */
#include "../view/view.h"

/* klusekP's headers write their log with ihu_log and a time in front, as their view does */
#define ihu_log(text, ...) ihu_log(L"%u " text, GetTickCount(), ##__VA_ARGS__)
#include "src/shared.h"
#include "src/decoder.h"
#include "src/paint.h"
#include "src/input.h"
#include "src/cluster.h"
#include "src/voice.h"
#undef ihu_log

extern "C" {

/* ---- what the shell reads (carplay_core.h) ---- */
volatile int carplay_link = LINK_READY;                 /* the receiver can always be started */
volatile unsigned carplay_sum;
volatile int carplay_size = 1;                          /* full from the next connection on */
volatile int carplay_lent;
volatile int carplay_live = LIVE_NO;
volatile int carplay_x, carplay_y, carplay_w, carplay_h;
volatile int carplay_plane;
volatile int pinch_state = PINCH_WAITS;
volatile int dim_state = DIM_WAITS, dim_rate = 60, dim_chip;
volatile int carplay_route;
void (*volatile video_came)(void);
volatile unsigned video_pictures, screen_drawn;

static const core_app *app;
static wchar_t app_dir[300];                            /* "...\0x000000F2\app\" */
static volatile int wanted;                             /* the picture is wanted on the screen */
static volatile int place_full;                         /* the shell last gave us full view (carplay_place) */
static volatile int resume_wanted;                      /* picture was wanted when full view was left; resume on return */
static volatile int running;                            /* 0 idle, 1 receiver working, 2 ended badly */
static volatile int fingers_wanted = 2;
static DWORD changed_at;                                /* when the receiver last said something new */
static check::Status seen;

/* ---- the log, and the small things the core used to provide (view/unit.h) ---- */
void log_line(int level, const char *f, ...)
{
  (void)level;
  char narrow[512];
  va_list ap;
  va_start(ap, f);
  fmt_v(narrow, sizeof narrow, f, ap);
  va_end(ap);
  wchar_t wide[512];
  int i = 0;
  for (; narrow[i] && i < 511; i++) wide[i] = (u8)narrow[i];
  wide[i] = 0;
  ihu_log(L"%s", wide);
}
void log_sync(void) {}

void core_start(const core_app *a)
{
  app = a;
  wchar_t path[340];
  wsprintfW(path, L"%sview.log", a->data);
  HANDLE old = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  if (old != INVALID_HANDLE_VALUE) { const DWORD size = GetFileSize(old, 0); CloseHandle(old); if (size > 150000) DeleteFileW(path); }
  ihu_log_to_file(path);
  int n = (int)GetModuleFileNameW(0, app_dir, 300);
  while (n > 0 && app_dir[n - 1] != L'\\') n--;
  app_dir[n] = 0;
}

__attribute__((noinline)) void touch_stack(int pages)
{
  char page[3800];
  page[0] = page[3799] = (char)pages;
  __asm__ volatile("" : : "r"(page) : "memory");
  if (pages > 1) touch_stack(pages - 1);
  __asm__ volatile("" : : "r"(page) : "memory");
}
void *(*copy_fast)(void *, const void *, size_t) = memcpy;
HANDLE thread_start(const char *name, DWORD (*fn)(void *), void *arg, DWORD stack, int priority)
{
  DWORD id = 0;
  HANDLE th = CreateThread(0, stack, fn, arg, stack ? 0x10000 : 0, &id);
  if (!th) { LOGE("[thread] %s cannot be started, error %u", name, GetLastError()); return 0; }
  static int (*set)(HANDLE, int);
  if (!set) { HANDLE unit = LoadLibraryW(L"coredll.dll"); if (unit) set = (int (*)(HANDLE, int))GetProcAddressW(unit, L"CeSetThreadPriority"); }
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

/* marks in data, as the core kept them */
static void mark_path(wchar_t *w, const wchar_t *name) { wsprintfW(w, L"%s%s", app->data, name); }
int has_mark(const wchar_t *name) { wchar_t w[340]; mark_path(w, name); return GetFileAttributesW(w) != 0xFFFFFFFFu; }
void keep_mark(const wchar_t *name, int on)
{
  wchar_t w[340];
  mark_path(w, name);
  if (!on) { DeleteFileW(w); return; }
  HANDLE h = CreateFileW(w, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (h != INVALID_HANDLE_VALUE) CloseHandle(h);
}

/* ---- the picture: the receiver's queue into the unit's decoder, drawn over the page ---- */
static hw::Counter watching;
alignas(8) static unsigned char work[projection::LiveInput::Room + projection::Queue::Capacity];
static projection::LiveInput input(work);
static bool resumed = true;
static bool never() { return false; }
static bool main_paused() { if (hw::motion.takes.get()) return false; resumed = true; return true; }
static void main_want() { shared::area->wantMain = 1; }
static const hw::Byte *main_peek(hw::U &n, hw::U &w, hw::U &h, bool)
{
  if (resumed) { resumed = false; input.attach(shared::area); main_want(); }
  if (!input.step(GetTickCount())) return 0;
  n = input.size;
  if (projection::inspect(input.data, n).mask & projection::NalSps) { w = (unsigned)input.w; h = (unsigned)input.h; }
  return input.data;
}
static void main_pop() { input.prepared = false; }
static void start_decoder()
{
  hw::ended.put(0); hw::broken.put(0); resumed = true;
  hw::source = { never, main_paused, main_peek, main_pop, main_want, hw::native::clear };
  HANDLE h = CreateThread(0, 0, hw::run, 0, 0, 0);
  if (h) CloseHandle(h); else { LOGE("[host] no thread for the decoder, error %u", GetLastError()); hw::ended.put(0x10000 | 116); }
}

int screen_start(void) { return 1; }                    /* paint.h loads GLES itself, on the drawing thread */
void screen_swapped(void) { screen_drawn++; }
void screen_hole(int, int, int) {}
void screen_draw(void)
{
  if (const unsigned e = hw::paint(watching.get() != 0))
    if (!hw::broken.get()) { hw::broken.put(e); LOGE("[host] the picture cannot be drawn: %u", e); }
}

/* The picture's place, worked out afresh whenever anything it depends on may have changed.
 * 0.5.2S did this only in carplay_place, which the shell calls on a layout change: at that
 * moment the iPhone was not connected yet, so watching stayed 0 and carplay_w/h stayed 0.
 * The shell's beat re-asks only when carplay_w/h change, so after the phone connected
 * nothing ever turned the picture on: QML hid the dashboard (live==2) and paint(false)
 * drew nothing over it -- a black screen. klusekP's own view re-works this every 20 ms
 * (watch() in their main.cpp); the beat below now does the same. */
static int apply_place()
{
  const bool full = place_full != 0;
  if (shared::area)
    __atomic_store_n(&shared::area->place, full ? shared::Whole : shared::Hidden, __ATOMIC_RELEASE);
  const bool live = full && wanted && running == 1 && shared::area && shared::area->status.now && !hw::ended.get() && !hw::broken.get();
  const auto video = shared::mainVideo(live ? shared::Whole : shared::Hidden,
                                        shared::area ? __atomic_load_n(&shared::area->confirmed, __ATOMIC_ACQUIRE) : 0);
  hw::where = hw::Rect{ FULL_X, 1024 - FULL_Y - FULL_H, FULL_W, FULL_H };
  hw::tile.put(0);
  /* as upstream watch(): a phone that negotiated the wide canvas is cut to the centre part */
  hw::across.put(shared::area && shared::area->status.mainWidth == shared::Canvas && shared::area->across == shared::Canvas
                     ? shared::Canvas : shared::MainWidth);
  hw::motion.takes.put(video.decode);
  if (video.show != (watching.get() != 0)) {
    watching.put(video.show);
    LOG("[host] CarPlay %s the screen", video.show ? "on" : "off");
  }
  carplay_x = FULL_X; carplay_y = FULL_Y;
  carplay_w = video.show ? FULL_W : 0;
  carplay_h = video.show ? FULL_H : 0;
  return video.show ? 1 : 0;
}
int carplay_place(int place, int x, int y, int w, int h)
{
  (void)x; (void)y; (void)w; (void)h;
  place_full = place == PLACE_FULL;
  /* Leaving full view hides the picture but keeps the session (carplay_show(0) from
   * onFullChanged); live stays LIVE_YES, so without this the dashboard stays hidden
   * behind a black screen on return, with no tile to tap. Resume what was wanted. */
  if (place_full && resume_wanted && running == 1) { wanted = 1; resume_wanted = 0; LOG("[host] back in full view, CarPlay too"); }
  return apply_place();
}

/* ---- the receiver's life ---- */
static void start_receiver()
{
  if (running == 1) return;
  if (!shared::area) { running = 2; carplay_live = LIVE_NO_ANSWER; return; }
  if ((hw::ended.get() && hw::ended.get() != (0x10000 | 114)) || hw::broken.get()) {
    if (hw::ended.get()) start_decoder(); else hw::broken.put(0);
  }
  shared::clear();
  memset(shared::area->sound, 0, sizeof shared::area->sound);
  memset(shared::area->mic, 0, sizeof shared::area->mic);
  shared::area->status = check::Status{};
  memset(&shared::area->blue, 0, sizeof shared::area->blue);
  memset(&shared::area->air, 0, sizeof shared::area->air);
  shared::area->stop = 0;
  seen = check::Status{};
  wchar_t path[340];
  wsprintfW(path, L"%sVolvoConnectSReceiver.exe", app_dir);
  static wchar_t word[] = L"by-app";
  if (!ihu_spawn(path, word)) {
    LOGE("[host] the receiver did not start, error %u", GetLastError());
    running = 2; carplay_live = LIVE_NO_ANSWER;
    return;
  }
  changed_at = GetTickCount();
  running = 1;
  carplay_live = LIVE_ASKED;
  LOG("[host] receiver started: connect the iPhone");
}
void carplay_stop(void)
{
  wanted = 0;
  resume_wanted = 0;
  if (shared::area && running == 1) shared::area->stop = 1;
  running = 0;
  carplay_live = LIVE_NO;
  carplay_link = LINK_READY;
  apply_place();
  LOG("[host] receiver stopped");
}
void carplay_show(int on)
{
  if (on) { wanted = 1; resume_wanted = 0; start_receiver(); }
  else { if (wanted && running == 1) resume_wanted = 1; wanted = 0; }  /* hidden, not ended: music and the DIM map go on */
  apply_place();
}
void carplay_end(void) { if (running == 1 && shared::area) shared::area->stop = 1; }
void carplay_resize(void) {}
void carplay_resize_to(int on) { (void)on; carplay_size = running == 1 && seen.now ? 2 : 1; }
void carplay_rejoin(int) {}
void carplay_press(void) {}                             /* touches come with their place now: carplay_touch */
void carplay_touch(unsigned v)
{
  if (!shared::area || !watching.get()) return;
  if (fingers_wanted < 2 && (v >> 23 & 1)) return;      /* one finger only, as chosen */
  shared::touch(v);
}
void carplay_key(int key, int down)
{
  if (!shared::area || !seen.now) return;
  if (key == 6) shared::speak(down ? 2 : 3);            /* Siri held / let go */
  else if (down) shared::press((unsigned)key);          /* 3 play/pause, 4 next, 5 previous */
}
void carplay_fingers(int fingers)
{
  fingers_wanted = fingers >= 2 ? 2 : 1;
  keep_mark(L"two-fingers", fingers_wanted == 2);
  keep_mark(L"one-finger", fingers_wanted < 2);         /* remembered; a fresh install has neither mark and defaults to two */
  pinch_state = fingers_wanted < 2 ? PINCH_OFF : seen.now ? PINCH_TWO : PINCH_WAITS;
}
void dim_map(int rate)
{
  dim_rate = rate;
  keep_mark(L"dim-60", rate == 60);
  keep_mark(L"dim-30", rate == 30);
  keep_mark(L"dim-off", rate == 0);                     /* the receiver reads this before a session */
  dim_state = rate == 0 ? DIM_OFF : seen.map ? DIM_LIVE : DIM_WAITS;
}
void dim_way(int chip) { dim_chip = chip; }             /* the receiver decodes the map itself */

static DWORD beat(void *)
{
  unsigned pictures = 0;
  for (;;) {
    Sleep(20);                                          /* upstream watch() cadence: fresh pictures and place changes */
    if (!shared::area) continue;
    shared::area->window = GetTickCount() | 1;
    shared::area->seen = wanted;
    const check::Status s = shared::area->status;
    const DWORD now = GetTickCount();
    if (s.magic == check::Magic && (s.run != seen.run || s.ms != seen.ms || s.step != seen.step)) {
      seen = s;
      changed_at = now;
      if (s.step == check::StepDone && running == 1) { running = 0; carplay_live = LIVE_NO; }
      else if (running != 1 && s.step && s.step != check::StepDone) running = 1;   /* one the radio started */
    }
    if (running == 1 && changed_at && now - changed_at > 15000) {
      /* gone without a word: it cannot end its sound or put the driver display back itself */
      LOGE("[host] the receiver has gone quiet; asking it to mend");
      shared::hush();
      wchar_t path[340];
      static wchar_t word[] = L"by-app mend";
      wsprintfW(path, L"%sVolvoConnectSReceiver.exe", app_dir);
      if (!ihu_spawn(path, word)) LOGE("[host] nothing can be put back, error %u", GetLastError());
      running = 2;
      carplay_live = LIVE_NO_ANSWER;
    }
    if (running == 1) {
      carplay_link = seen.now ? LINK_PHONE : LINK_READY;
      carplay_size = seen.now ? 2 : 1;
      carplay_route = seen.now ? 1 : 0;
      if (hw::broken.get() || hw::ended.get()) carplay_live = LIVE_NO_DECODER;
      else carplay_live = seen.now && seen.main ? LIVE_YES : LIVE_ASKED;
      pinch_state = fingers_wanted < 2 ? PINCH_OFF : seen.now ? PINCH_TWO : PINCH_WAITS;
      if (dim_rate) dim_state = seen.map ? DIM_LIVE : seen.now ? DIM_NONE : DIM_WAITS;
    } else if (running == 0) {
      carplay_link = LINK_READY;
      if (carplay_live != LIVE_NO) carplay_live = LIVE_NO;
      carplay_route = 0;
    }
    if (running != 1) resume_wanted = 0;
    apply_place();                                      /* the phone may have connected since the shell last asked */
    const unsigned decoded = hw::motion.decoded.get();
    if (decoded != pictures) {
      pictures = decoded;
      video_pictures = decoded;
      if (video_came) video_came();
    }
    if (watching.get() && hw::motion.ready.get() == hw::Motion::Fresh && video_came) video_came();
  }
  return 0;
}

void carplay_start(void)
{
  fingers_wanted = has_mark(L"two-fingers") || !has_mark(L"one-finger") ? 2 : 1;
  dim_rate = has_mark(L"dim-off") ? 0 : has_mark(L"dim-30") ? 30 : 60;
  dim_state = dim_rate == 0 ? DIM_OFF : DIM_WAITS;
  pinch_state = fingers_wanted < 2 ? PINCH_OFF : PINCH_WAITS;
  cluster::home = g_base;
  cluster::read();
  hw::native::begin(g_base);
  if (shared::open()) {
    start_decoder();
    voice::begin();
    const check::Status s = shared::area->status;
    if (s.magic == check::Magic && s.step && s.step != check::StepDone) {
      running = 1;                                      /* the radio started it: take it over */
      seen = s;
      changed_at = GetTickCount();
      LOG("[host] a receiver is already working");
    }
  } else {
    carplay_link = LINK_CLOSED;
    LOGE("[host] no shared memory for the receiver");
  }
  thread_start("adapter", beat, 0, 0, 251);
}

} /* extern "C" */
