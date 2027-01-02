/* adapter.cpp - Volvo Connect S 0.4.46S (Chengdu core): the Lysview shell
 * (qml/, view/shell.cpp) with the CarPlay core swapped to the Chengdu
 * SensusCarPlay 1.0.31-beta binaries (csco11094995/sensuscarplay-chengdu-
 * homebrew, author SensusPlay; GPL-3.0, klusekP lineage after LIVI).
 *
 * Integration route (a): the Chengdu receiver + Bluetooth programs are shipped
 * verbatim under their own names (SensusCarPlayReceiver.exe /
 * SensusCarPlayBluetooth.exe, chengdu/) and driven from here through their
 * shared memory, exactly as the Chengdu host drives them: area name
 * SensusCarPlayArea30, the 1.0.20-era Area layout (no theme word, no
 * OpenSettings request), data\map-view with the six driver-display settings,
 * data\tile-video, data\music-old, the autostart manifest line naming
 * SensusCarPlayReceiver.exe, and the SensusCarPlay-off USB rescue file.
 * The Chengdu view host (SensusCarPlay.exe) is NOT used: it has no Lysview
 * dashboard/WEX/browser/Android Auto services. Its extras that live in the
 * host are ported here/in QML instead: door/window banner (main.qml alarm,
 * from the SensusLink car module), USB-first with automatic wireless
 * fallback when no phone is on the cable (cable_phone() below, the DiPO
 * field the Chengdu host reads), old-music output (voice::old, command 39).
 * Its white/black/blue skin is not ported; Lysview day/night + accent stays.
 *
 * What the Chengdu receiver (1.0.20-era core) does not have, so the shell no
 * longer offers it: CarPlay theme following the car (klusekP 1.0.21),
 * settings from the icon on the CarPlay screen (that icon presses Home),
 * a driver-display map on/off toggle, and compass/speed-limit/display-scale
 * driver-display choices. Sound gains and independent nav volume stay: they
 * are mixed here on the host side (voice.h), not in the receiver.
 *
 * Differences the shell cannot see past, and where they are taken up:
 *  - the receiver is always full size, so the picture-size choice has nothing to choose (carplay_resize_to);
 *  - two fingers are always described to the phone (pinch-to-zoom), the toggle only stops the second
 *    finger being passed on (carplay_fingers);
 *  - leaving full view hides the picture but keeps the session (music and the DIM map go on, as in
 *    klusekP's app); only Stop ends the receiver (carplay_stop, command 7);
 *  - the driver-display choices (cluster.h: content, direction position, resolution, zoom,
 *    arrival time, song) are in Settings > CarPlay too (command 19, data\map-view, read by the
 *    receiver at the next connection).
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
#include "src/programs.h"
#include "src/boot.h"
#include "src/export.h"
#include "src/wipe.h"
#include "src/libraries.h"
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
volatile int carplay_settings;                          /* picture hidden for the settings (small-window button, command 47) */
volatile int banner_h;                                  /* px at the top of full view left to the QML anomaly banner (command 48): the picture is drawn OVER the QML page (screen_draw afterRendering), so a QML overlay alone is covered by CarPlay - the picture must give the strip up */
volatile int dim_view, dim_side, dim_size, dim_zoom = 5, dim_eta = 1, dim_song;
volatile int auto_wireless = 0, old_music;              /* USB-first auto-wireless: OFF unless the owner turned it on here (0.4.45S fix: wireless can leave CarPlay with no picture, so it is never the default); old music output */
volatile int touch_dy;                                  /* touch calibration, pixels added to a full-view finger's y (0 = as drawn) */
volatile int carplay_autostart, autostart_failed, auto_open, tile_video;
volatile int media_gain = 6, nav_gain = 5, split_audio = 1;
volatile int logs_saved, wiped_state, blue_state, blue_step, blue_error, blue_hotspot, blue_knocks;
volatile int lib_state, lib_done, lib_count, expand_asked, tile_showing;
void (*volatile video_came)(void);
volatile unsigned video_pictures, screen_drawn;

static const core_app *app;
static wchar_t app_dir[300];                            /* "...\0x000000F2\app\" */
static volatile int wanted;                             /* the picture is wanted on the screen */
static volatile int place_full;                         /* the shell last gave us full view (carplay_place) */
static volatile int place_tile, tile_x, tile_y, tile_w, tile_h;
static volatile int full_x = FULL_X, full_y = FULL_Y, full_w = FULL_W, full_h = FULL_H;  /* the full-view place the HMI gave the shell */
static volatile int wireless;
static DWORD boot_at;
static volatile int resume_wanted;                      /* picture was wanted when full view was left; resume on return */
static volatile int running;                            /* 0 idle, 1 receiver working, 2 ended badly */
static volatile int fingers_wanted = 2;
static DWORD changed_at;                                /* when the receiver last said something new */
static check::Status seen;
/* 0.4.45S first-plug watchdog: auto-open used to need the cable replugged
 * twice - the receiver was started after the phone was already on the cable
 * (or not started at all for auto-open alone) and missed the plug event.
 * While a session is wanted/listened for and none has come, the cable state
 * is re-read every 2 s; a phone on the cable with no session for 9 s gets
 * the receiver restarted by software (twice at most per plug), which is
 * what replugging did by hand. Milestones go to data\view.log. */
static DWORD receiver_started_at;
static int cable_state = -1;                            /* -1 not known, 0 no phone, 1 phone on the cable */
static DWORD cable_checked_at, cable_since;
static int plug_restarts;
static DWORD restart_at;                                /* when a watchdog restart may start the receiver again */
static int restart_air;
static int session_logged;
/* 0.4.46S replug-fullscreen fix. Root cause of "sound but no auto-fullscreen
 * after several plug/unplug cycles": auto-open was a single-shot edge gated
 * on !wanted and on the app being in NEITHER full view NOR its tile
 * (expand_asked++ only when !place_full && !place_tile). After an unplug the
 * car/user leaves the app in its tile (place_tile=1) and wanted often stays 1
 * (the tile-video branch of carplay_show(0) keeps it; nothing cleared it on
 * disconnect), so on replug the session came back with sound, carplay_live
 * went LIVE_YES, but no fullscreen was ever asked for again - only tapping
 * the car's CarPlay icon / reopening the app (the shell's tile-opened timer)
 * recovered it. A quick replug could also be missed entirely when the
 * receiver kept seen.now up across the unplug, so there was no new edge.
 * Now: every new session (seen.now edge, cable replug edge, receiver
 * wantFull, phone Expand request) arms a bounded fullscreen-ask budget
 * (8 asks, 2 s apart, as upstream klusekP full.h) that runs while the
 * session is live and the app is not in full view - tile included. A
 * deliberate leave after a stable picture pauses it for that session only;
 * the next plug/session re-arms. Sound-without-picture is logged and, in
 * full view, the view area is renegotiated once per session. */
static int session_on;                                  /* seen.now level last beat */
static unsigned session_gen;                            /* goes up per session/plug */
static DWORD session_since;
static int expand_left;                                 /* fullscreen asks left for this session */
static DWORD expand_next;
static unsigned expand_armed_gen;
static unsigned dismissed_gen;                          /* user left fullscreen on purpose this session */
static DWORD picture_since;                             /* picture showing in full view since */
static unsigned want_full_seen;
static int want_full_init;
static DWORD no_picture_since;
static unsigned place_kicked_gen;
static void arm_expand(const char *why, DWORD now)
{
  expand_left = 8;
  expand_next = now;
  expand_armed_gen = session_gen;
  LOG("[auto] session %u: fullscreen will be asked (%s, full %d, tile %d, wanted %d, auto-open %d)",
      session_gen, why, place_full, place_tile, wanted, auto_open);
}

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
  const unsigned mode = !wanted || carplay_settings ? shared::Hidden
                      : place_full ? shared::Whole
                      : place_tile && tile_video ? shared::Tile : shared::Hidden;
  if (shared::area)
    __atomic_store_n(&shared::area->place, mode, __ATOMIC_RELEASE);
  const bool live = wanted && running == 1 && shared::area && shared::area->status.now && !hw::ended.get() && !hw::broken.get();
  const unsigned confirmed = shared::area ? __atomic_load_n(&shared::area->confirmed, __ATOMIC_ACQUIRE) : 0;
  const auto video = shared::mainVideo(live ? mode : shared::Hidden, confirmed);
  const bool tile = mode == shared::Tile;
  if (tile) {
    int w = tile_w, h = tile_h;
    const int high = (w * (int)shared::TileHeight + (int)shared::Canvas / 2) / (int)shared::Canvas;
    if (high <= h) h = high; else w = (h * (int)shared::Canvas + (int)shared::TileHeight / 2) / (int)shared::TileHeight;
    hw::where = hw::Rect{ tile_x + (tile_w - w) / 2, 1024 - tile_y - (tile_h - h) / 2 - h, w, h };
  } else hw::where = hw::Rect{ full_x, 1024 - full_y - full_h, full_w, full_h };
  hw::strip.put(place_full ? banner_h : 0);   /* paint() scissors the top strip out of the picture, QML banner shows there, picture undistorted */
  hw::corner.put(video.show ? (314u<<16)|70u : 0);   /* 0.4.49S: bottom-right corner left to the QML Volvo Connect S Settings pill (fullscreen + live tile), picture undistorted */
  hw::tile.put(tile && video.show ? 1 : 0);
  hw::across.put(tile || (shared::area && shared::area->status.mainWidth == shared::Canvas && shared::area->across == shared::Canvas)
                     ? shared::Canvas : shared::MainWidth);
  hw::motion.takes.put(video.decode);
  if (video.show != (watching.get() != 0)) {
    watching.put(video.show);
    LOG("[host] CarPlay %s the screen", video.show ? "on" : "off");
  }
  carplay_x = hw::where.x; carplay_y = 1024 - hw::where.y - hw::where.h;
  carplay_w = video.show ? hw::where.w : 0;
  carplay_h = video.show ? hw::where.h : 0;
  tile_showing = tile && video.show ? 1 : 0;
  return video.show ? 1 : 0;
}
int carplay_place(int place, int x, int y, int w, int h)
{
  place_full = place == PLACE_FULL;
  place_tile = place == PLACE_TILE;
  if (place_tile && w > 0 && h > 0) { tile_x = x; tile_y = y; tile_w = w; tile_h = h; }
  if (place_full && w > 0 && h > 0) {                   /* the shell's actual full-view place, not an assumed 10,56,748,856 */
    full_x = x < 0 ? 0 : x > 768 - 1 ? 768 - 1 : x;
    full_y = y < 0 ? 0 : y > 1024 - 1 ? 1024 - 1 : y;
    full_w = w > 768 - full_x ? 768 - full_x : w;
    full_h = h > 1024 - full_y ? 1024 - full_y : h;
  }
  /* Leaving full view hides the picture but keeps the session (carplay_show(0) from
   * onFullChanged); live stays LIVE_YES, so without this the dashboard stays hidden
   * behind a black screen on return, with no tile to tap. Resume what was wanted. */
  if (place_full && resume_wanted && running == 1 && !carplay_settings) { wanted = 1; resume_wanted = 0; LOG("[host] back in full view, CarPlay too"); }
  return apply_place();
}

/* ---- the receiver's life ---- */
/* Chengdu host extra: USB first, wireless if no phone is on the cable.
 * The radio's own CarPlay program (DiPO.exe) notes whether a phone is
 * plugged in (quiet.h in the receiver source: field 0xc2ad8, 0 = a phone
 * is there, 1 = none). Read only, and only in the very program whose code
 * checksum is the known one; anything else is "not known" and the wired
 * way is taken, as before. 1: phone on the cable, 0: none, -1: not known. */
static int cable_phone()
{
  typedef BOOL (*ReadFn)(HANDLE, const void *, void *, DWORD, DWORD *);
  typedef HANDLE (*OpenFn)(DWORD, BOOL, DWORD);
  typedef HANDLE (*SnapFn)(DWORD, DWORD);
  typedef BOOL (*StepFn)(HANDLE, void *);
  typedef BOOL (*DoneFn)(HANDLE);
  HANDLE core = LoadLibraryW(L"coredll.dll"), tool = LoadLibraryW(L"toolhelp.dll");
  if (!core || !tool) return -1;
  ReadFn readOf = (ReadFn)GetProcAddressW(core, L"ReadProcessMemory");
  OpenFn openOf = (OpenFn)GetProcAddressW(core, L"OpenProcess");
  SnapFn snapshot = (SnapFn)GetProcAddressW(tool, L"CreateToolhelp32Snapshot");
  StepFn first = (StepFn)GetProcAddressW(tool, L"Process32First");
  StepFn next = (StepFn)GetProcAddressW(tool, L"Process32Next");
  DoneFn done = (DoneFn)GetProcAddressW(tool, L"CloseToolhelp32Snapshot");
  if (!readOf || !openOf || !snapshot || !first || !next || !done) return -1;
  programs::Process proc; DWORD id = 0;
  HANDLE snap = snapshot(0x40000002, 0);
  if (!snap || snap == INVALID_HANDLE_VALUE) return -1;
  proc.size = sizeof proc;
  if (first(snap, &proc)) do { if (programs::same(proc.exe, L"DiPO.exe")) id = proc.id; proc.size = sizeof proc; } while (!id && next(snap, &proc));
  done(snap);
  if (!id) { LOG("[usb] the radio's CarPlay is not there: it cannot be told whether a phone is on the cable"); return -1; }
  HANDLE program = openOf(0, 0, id);
  if (!program) program = openOf(0x1f0fff, 0, id);
  if (!program) { LOGE("[usb] the radio's CarPlay cannot be opened, error %u", GetLastError()); return -1; }
  static unsigned part[1024];
  unsigned sum = 0x811c9dc5; DWORD got = 0; bool read = true;
  for (unsigned at = 0x1e000; at < 0x1e000 + 0x1a000 && read; at += sizeof part) {
    read = readOf(program, (const void *)(size_t)at, part, sizeof part, &got) && got == sizeof part;
    if (read) for (unsigned v : part) sum = (sum ^ v) * 0x01000193u;
  }
  int answer = -1;
  if (!read) LOGE("[usb] the radio's CarPlay cannot be read, error %u", GetLastError());
  else if (sum != 0x4971fd1f) LOG("[usb] the radio's CarPlay is another one, %x: it is left alone", sum);
  else {
    unsigned none = 2;
    if (readOf(program, (const void *)(size_t)0xc2ad8, &none, 4, &got) && got == 4 && none <= 1) answer = none ? 0 : 1;
    else LOGE("[usb] the field of the cable's phone cannot be read, %u", GetLastError());
  }
  CloseHandle(program);
  LOG("[host] a phone on the cable: %d (1 yes, 0 no, -1 not known)", answer);
  return answer;
}
static void start_receiver(int air = 0)
{
  wireless = air;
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
  shared::area->air.on = air ? 1 : 0;
  seen = check::Status{};
  wchar_t path[340];
  wsprintfW(path, L"%sSensusCarPlayReceiver.exe", app_dir);
  static wchar_t word[] = L"by-app";
  if (!ihu_spawn(path, word)) {
    LOGE("[host] the receiver did not start, error %u", GetLastError());
    running = 2; carplay_live = LIVE_NO_ANSWER;
    return;
  }
  changed_at = GetTickCount();
  receiver_started_at = changed_at;
  cable_checked_at = 0;                                 /* look at the cable at once */
  cable_since = cable_state == 1 ? changed_at : 0;
  session_logged = 0;
  running = 1;
  carplay_live = LIVE_ASKED;
  LOG("[auto] receiver started (%s, wanted %d, auto-open %d, autostart %d, cable %d): connect the iPhone",
      air ? "wireless" : "wired", wanted, auto_open, carplay_autostart, cable_state);
  if (air) {
    wsprintfW(path, L"%sSensusCarPlayBluetooth.exe", app_dir);
    if (ihu_spawn(path, 0)) { blue_state = 1; LOG("[host] wireless test: Bluetooth program started"); }
    else { blue_state = 3; LOGE("[host] the Bluetooth program did not start, error %u", GetLastError()); }
  }
}
void carplay_stop(void)
{
  wanted = 0;
  if (shared::area && blue_state == 1) shared::area->blue.stop = 1;
  blue_state = 0; wireless = 0;
  resume_wanted = 0;
  carplay_settings = 0;
  if (shared::area && running == 1) shared::area->stop = 1;
  running = 0;
  carplay_live = LIVE_NO;
  carplay_link = LINK_READY;
  plug_restarts = 0; cable_since = 0; restart_at = 0; session_logged = 0;
  expand_left = 0; dismissed_gen = 0; session_on = 0; no_picture_since = 0;
  apply_place();
  LOG("[auto] receiver stopped by hand: watchdog off");
}
void carplay_show(int on)
{
  if (on) {
    wanted = 1; resume_wanted = 0; carplay_settings = 0; plug_restarts = 0; restart_at = 0;
    dismissed_gen = 0;
    if (session_on && !place_full) arm_expand("asked for by hand", GetTickCount());
    LOG("[auto] CarPlay asked for (running %d, auto-open %d, cable %d)", running, auto_open, cable_state);
    /* Chengdu: wired first; no phone on the cable -> the wireless way */
    int air = 0;
    if (auto_wireless && running != 1 && cable_phone() == 0) { air = 1; LOG("[host] no phone on the cable: the wireless way is taken"); }
    start_receiver(air);
  }
  else {
    /* Leaving full view shortly after the phone came is usually the car
     * demoting the app to its tile (upstream full.h "Fresh"), not the user:
     * only a leave after a stable picture counts as deliberate, and it
     * pauses auto-fullscreen for this session only, never the next plug. */
    const DWORD now = GetTickCount();
    if (session_on && session_since && now - session_since > 12000
        && picture_since && now - picture_since > 4000) {
      dismissed_gen = session_gen; expand_left = 0;
      LOG("[auto] session %u: fullscreen left on purpose, auto-fullscreen paused until the next plug", session_gen);
    }
    if (tile_video && running == 1) { /* live tile: the picture moves to the home-screen tile */ }
    else { if (wanted && running == 1) resume_wanted = 1; wanted = 0; }  /* hidden, not ended: music and the DIM map go on */
  }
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
  if (touch_dy && place_full) {                         /* calibration: shift the finger the phone hears, full view only */
    int y = (int)(v >> 10 & 1023) + touch_dy;
    y = y < 0 ? 0 : y > 855 ? 855 : y;
    v = (v & ~(1023u << 10)) | ((unsigned)y << 10);
  }
  shared::touch(v);
}
static void touch_cal_save()
{
  wchar_t w[340]; wsprintfW(w, L"%sdata\\touch-cal", g_base);
  HANDLE h = CreateFileW(w, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (h == INVALID_HANDLE_VALUE) return;
  const short b = (short)touch_dy;
  DWORD n = 0; WriteFile(h, &b, 2, &n, 0); FlushFileBuffers(h); CloseHandle(h);
}
static void touch_cal_load()
{
  wchar_t w[340]; wsprintfW(w, L"%sdata\\touch-cal", g_base);
  HANDLE h = CreateFileW(w, GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  touch_dy = 0;
  if (h != INVALID_HANDLE_VALUE) {
    short b = 0; DWORD n = 0;
    if (ReadFile(h, &b, 2, &n, 0) && n == 2 && b >= -240 && b <= 240) touch_dy = b;
    CloseHandle(h);
  }
}
void carplay_settings_set(int on)
{
  carplay_settings = on ? 1 : 0;
  if (on) expand_left = 0;                              /* do not ask for fullscreen over the settings */
  LOG("[host] settings %s: picture %s, session kept", on ? "open" : "closed", on ? "hidden" : "back");
}
void carplay_banner_set(int h)
{
  int v = h < 0 ? 0 : h > 230 ? 230 : h;   /* 0.4.48S: strip height grows per alert line, capped */
  if (v != banner_h) { banner_h = v; LOG("[host] anomaly banner strip %d px", v); }
}
void carplay_touch_cal_set(int dy)
{
  touch_dy = dy < -240 ? -240 : dy > 240 ? 240 : dy;
  touch_cal_save();
  LOG("[host] touch calibration: y %+d px", touch_dy);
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
  (void)rate;                                           /* the Chengdu receiver always asks for the DIM map; no on/off toggle */
  dim_rate = 60;
  dim_state = seen.map ? DIM_LIVE : DIM_WAITS;
}
void dim_way(int chip) { dim_chip = chip; }             /* the receiver decodes the map itself */
static void publish_dim()
{
  dim_view = cluster::now[cluster::View]; dim_side = cluster::now[cluster::Side];
  dim_size = cluster::now[cluster::Size]; dim_zoom = cluster::now[cluster::Zoom];
  dim_eta = cluster::now[cluster::Eta]; dim_song = cluster::now[cluster::Song];
}
void dim_setting(int what, int value)
{
  if (what < 0 || what >= (int)cluster::Count || value < 0) return;
  LOG("[host] driver display, setting %d: %d, %s", what, value, cluster::set((unsigned)what, (unsigned)value) ? "kept" : "NOT kept");
  publish_dim();
}

/* ---- CarPlay+ functions (0.5.1S) ---- */
static void audio_save()
{
  wchar_t w[340]; wsprintfW(w, L"%sdata\\audio", g_base);
  HANDLE h = CreateFileW(w, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (h == INVALID_HANDLE_VALUE) return;
  const unsigned char b[3] = { (unsigned char)media_gain, (unsigned char)nav_gain, (unsigned char)split_audio };
  DWORD n = 0; WriteFile(h, b, 3, &n, 0); FlushFileBuffers(h); CloseHandle(h);
}
static void audio_load()
{
  wchar_t w[340]; wsprintfW(w, L"%sdata\\audio", g_base);
  HANDLE h = CreateFileW(w, GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  if (h != INVALID_HANDLE_VALUE) {
    unsigned char b[3]; DWORD n = 0;
    if (ReadFile(h, b, 3, &n, 0) && n == 3) {
      if (b[0] <= 10) media_gain = b[0];
      if (b[1] <= 10) nav_gain = b[1];
      split_audio = b[2] ? 1 : 0;
    }
    CloseHandle(h);
  }
  voice::mediaGain = media_gain; voice::navGain = nav_gain; voice::splitAudio = split_audio;
}
void carplay_audio_set(int what, int value)
{
  if (what == 0 && value >= 0 && value <= 10) media_gain = value;
  else if (what == 1 && value >= 0 && value <= 10) nav_gain = value;
  else if (what == 2) split_audio = value ? 1 : 0;
  else return;
  voice::mediaGain = media_gain; voice::navGain = nav_gain; voice::splitAudio = split_audio;
  audio_save();
  LOG("[host] sound: media %d%%, nav %d%%, split %d", 50 + media_gain * 10, 50 + nav_gain * 10, split_audio);
}
void carplay_autostart_set(int on)
{
  const bool done = boot::set(g_base, app_dir, on != 0);
  carplay_autostart = boot::wanted(g_base) ? 1 : 0;
  autostart_failed = done ? 0 : 1;
  boot_at = 0;
  LOG("[host] start with the car: %s%s", carplay_autostart ? "on" : "off", done ? "" : ", it could not be changed");
  if (on && done && running != 1) start_receiver();
}
void carplay_auto_open_set(int on)
{
  auto_open = on ? 1 : 0;
  keep_mark(L"auto-open", auto_open);
  LOG("[auto] open on connect: %s", auto_open ? "on, receiver listens now" : "off");
  if (auto_open && running != 1) { plug_restarts = 0; start_receiver(auto_wireless && cable_phone() == 0 ? 1 : 0); }
}
void carplay_tile_set(int on)
{
  tile_video = on ? 1 : 0;
  if (tile_video) boot::put(boot::in(g_base, L"tile-video"), 1);
  else DeleteFileW(boot::in(g_base, L"tile-video"));
  LOG("[host] live tile: %s (counts from the receiver's next start)", tile_video ? "on" : "off");
  apply_place();
}
void carplay_wireless(int on)
{
  if (on && running == 1 && !wireless) { blue_state = 4; LOG("[host] wireless test refused: the receiver works, stop it first"); return; }
  if (on) { wanted = 1; resume_wanted = 0; carplay_settings = 0; start_receiver(1); }
  else carplay_stop();
  apply_place();
}
void carplay_auto_wireless_set(int on)
{
  auto_wireless = on ? 1 : 0;
  keep_mark(L"auto-wireless-on", auto_wireless);        /* only an explicit turn-on here is remembered */
  keep_mark(L"no-auto-wireless", 0);                    /* the old default-on mark scheme is gone */
  LOG("[host] USB first, wireless if no phone on the cable: %s (explicit choice)", auto_wireless ? "on" : "off");
}
void carplay_old_music_set(int on)
{
  old_music = on ? 1 : 0;
  const wchar_t *file = boot::in(g_base, L"music-old");
  if (old_music) boot::put(file, 4); else DeleteFileW(file);
  voice::old = boot::there(file);
  LOG("[host] music goes %s", voice::old ? "the old way" : "to the output for media");
}
static DWORD save_thread(void *)
{
  logs_saved = (int)stick::run(g_base);
  LOG("[host] report to USB: %d (1 done, 2 no stick, 3 failed)", logs_saved);
  return 0;
}
void carplay_save_logs(void)
{
  if (logs_saved == 4) return;
  logs_saved = 4;
  thread_start("save-logs", save_thread, 0, 0, 251);
}
void carplay_clear_data(void)
{
  if (running == 1) { wiped_state = 3; LOG("[host] clear data refused: the receiver works"); return; }
  ihu_log_end();
  const unsigned left = wipe::run(g_base);
  if (shared::area) { shared::clear(); memset(shared::area->sound, 0, sizeof shared::area->sound); memset(shared::area->mic, 0, sizeof shared::area->mic); shared::area->status = check::Status{}; }
  seen = check::Status{};
  wiped_state = left ? 2 : 1;
  LOG("[host] data cleared, %u files left", left);
}
void carplay_copy_libraries(void)
{
  if (running == 1) { lib_state = 5; return; }
  libraries::start(g_base);
  lib_state = (int)libraries::state;
}

static DWORD beat(void *)
{
  unsigned pictures = 0;
  for (;;) {
    Sleep(20);                                          /* upstream watch() cadence: fresh pictures and place changes */
    if (!shared::area) continue;
    const unsigned request = __atomic_exchange_n(&shared::area->viewRequest, 0u, __ATOMIC_ACQ_REL);
    if (request == shared::Expand && running == 1 && carplay_settings) {
      LOG("[host] phone Expand request held: settings are open (0.4.48S 30 s auto-return)");
    } else if (request == shared::Expand && running == 1) {
      expand_asked++;
      LOG("[auto] session %u: the phone asks for the whole screen (live tile)", session_gen);
      if (session_on && !place_full && dismissed_gen != session_gen) arm_expand("phone Expand request", GetTickCount());
    } else if (request) LOG("[host] view request %u ignored", request);
    if (!want_full_init) { want_full_init = 1; want_full_seen = shared::area->wantFull; }
    else if (shared::area->wantFull != want_full_seen) {
      want_full_seen = shared::area->wantFull;
      LOG("[auto] session %u: the receiver asks for the whole screen (wantFull %u)", session_gen, want_full_seen);
      if (running == 1 && seen.now && carplay_settings) LOG("[host] receiver wantFull held: settings are open (0.4.48S)");
      else if (running == 1 && seen.now) { wanted = 1; resume_wanted = 0; arm_expand("receiver wantFull", GetTickCount()); }
    }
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
      wsprintfW(path, L"%sSensusCarPlayReceiver.exe", app_dir);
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
      dim_state = seen.map ? DIM_LIVE : seen.now ? DIM_NONE : DIM_WAITS;
    } else if (running == 0) {
      carplay_link = LINK_READY;
      if (carplay_live != LIVE_NO) carplay_live = LIVE_NO;
      carplay_route = 0;
    }
    if (boot_at && (int)(now - boot_at) >= 0) {
      boot_at = 0;
      const bool serving = shared::area && shared::area->serving && (int)(now - shared::area->serving) < 5000;
      const int how = boot::opened(g_base, app_dir, serving);
      carplay_autostart = how == 1; autostart_failed = how == 2 ? 2 : 0;
      if (how == 1 && running != 1) { LOG("[host] start with the car: listening for the phone"); start_receiver(); }
    }
    /* 0.4.46S session/fullscreen state machine (see the state above):
     * edge-armed, level-retried, tile included, stale wanted/place flags
     * can no longer swallow the fullscreen ask. */
    {
      const int session = running == 1 && seen.now ? 1 : 0;
      if (session && !session_on) {
        session_gen++; session_since = now; session_logged = 0;
        no_picture_since = 0; plug_restarts = 0; cable_since = 0;
        LOG("[session] %u live (main %d, map %d, full %d, tile %d, wanted %d, auto-open %d, autostart %d, cable %d)",
            session_gen, seen.main, seen.map, place_full, place_tile, wanted, auto_open, carplay_autostart, cable_state);
        if ((auto_open || carplay_autostart) && !carplay_settings) {
          wanted = 1; resume_wanted = 0;
          LOG("[auto] iPhone connected: CarPlay opens by itself (session %u)", session_gen);
          if (!place_full) arm_expand("new session", now);
          else expand_armed_gen = session_gen;
        }
      } else if (!session && session_on) {
        LOG("[session] %u ended after %u ms (full %d, tile %d, wanted %d): fullscreen flags reset for the next plug",
            session_gen, now - session_since, place_full, place_tile, wanted);
        expand_left = 0; session_logged = 0; no_picture_since = 0; picture_since = 0;
        if (!place_full) resume_wanted = 0;             /* no stale resume into a later session */
      }
      session_on = session;
      if (watching.get() && place_full) { if (!picture_since) picture_since = now; }
      else picture_since = 0;
      /* missed edge (app/receiver started with the session already up, or
       * seen.now never dropped): a live session that was never armed for
       * fullscreen, is not in full view and was not dismissed gets armed */
      if (session && (auto_open || carplay_autostart) && !place_full && !carplay_settings
          && dismissed_gen != session_gen && expand_left <= 0 && expand_armed_gen != session_gen) {
        wanted = 1; resume_wanted = 0;
        arm_expand("live session never armed (missed connect edge)", now);
      }
      if (place_full && expand_left > 0) {
        LOG("[auto] session %u: fullscreen reached, %d asks unused", session_gen, expand_left);
        expand_left = 0;
      }
      if (expand_left > 0 && session && !place_full && !carplay_settings
          && dismissed_gen != session_gen && (int)(now - expand_next) >= 0) {
        expand_left--; expand_next = now + 2000; expand_asked++;
        LOG("[auto] session %u: asking fullscreen (%d asks left, tile %d, wanted %d, main %d)",
            session_gen, expand_left, place_tile, wanted, seen.main);
        if (!expand_left)
          LOG("[auto] session %u: fullscreen asks exhausted; a replug or new session re-arms", session_gen);
      }
      /* sound without picture: the replug symptom. Log it, keep asking for
       * fullscreen above, and in full view renegotiate the view area once
       * per session (place Hidden for a beat; apply_place rewrites Whole
       * within 500 ms) in case confirmed/place went stale across plugs. */
      const int sounding = shared::area && (shared::area->sound[0].on || shared::area->sound[1].on);
      if (session && sounding && !watching.get()) {
        if (!no_picture_since) {
          no_picture_since = now;
          LOG("[session] %u: sound without picture (main %d, full %d, tile %d, wanted %d, confirmed %u)",
              session_gen, seen.main, place_full, place_tile, wanted,
              __atomic_load_n(&shared::area->confirmed, __ATOMIC_ACQUIRE));
        } else if (place_full && wanted && now - no_picture_since >= 6000
                   && place_kicked_gen != session_gen) {
          place_kicked_gen = session_gen;
          __atomic_store_n(&shared::area->place, shared::Hidden, __ATOMIC_RELEASE);
          LOG("[session] %u: still no picture in full view after 6 s, view area renegotiated once (main %d, confirmed %u)",
              session_gen, seen.main, __atomic_load_n(&shared::area->confirmed, __ATOMIC_ACQUIRE));
        }
      } else no_picture_since = 0;
      /* quick replug the receiver rode through (seen.now never dropped):
       * watch the cable while a live session is not in full view, so the
       * replug is a fresh session for fullscreen purposes. Bounded to
       * that state; the 2 s cable read already runs in the watchdog. */
      if (session && (auto_open || carplay_autostart) && !place_full && !wireless
          && (expand_left > 0 || now - session_since < 120000)
          && (!cable_checked_at || now - cable_checked_at >= 2000)) {
        cable_checked_at = now;
        const int c = cable_phone();
        if (c != cable_state) {
          LOG("[auto] session %u: cable phone %d -> %d while live and not fullscreen", session_gen, cable_state, c);
          const int was = cable_state;
          cable_state = c;
          if (was == 0 && c == 1) {
            session_gen++; session_since = now; dismissed_gen = 0; no_picture_since = 0;
            wanted = 1; resume_wanted = 0;
            arm_expand("cable replugged under a live session", now);
          }
        }
      }
    }
    /* first-plug watchdog (see the state above): software replug */
    if (restart_at && (int)(now - restart_at) >= 0 && running != 1) {
      restart_at = 0;
      LOG("[auto] watchdog: starting the receiver again (%s)", restart_air ? "wireless" : "wired");
      start_receiver(restart_air);
    }
    if (running == 1 && seen.now) {
      if (!session_logged) {
        session_logged = 1;
        LOG("[auto] session live %u ms after the receiver started (cable %d, restarts %d)",
            now - receiver_started_at, cable_state, plug_restarts);
      }
      plug_restarts = 0; cable_since = 0;
    } else if (running == 1 && !seen.now && (wanted || auto_open || carplay_autostart)) {
      if (!cable_checked_at || now - cable_checked_at >= 2000) {
        cable_checked_at = now;
        const int c = cable_phone();
        if (c != cable_state) {
          LOG("[auto] cable phone %d -> %d (wanted %d, auto-open %d, wireless %d, %u ms since receiver start)",
              cable_state, c, wanted, auto_open, wireless, now - receiver_started_at);
          cable_state = c;
          if (c == 1) cable_since = now;
          if (c == 0) { cable_since = 0; plug_restarts = 0; }
        }
      }
      const bool cable_stuck = cable_state == 1 && cable_since && now - cable_since >= 9000
                               && now - receiver_started_at >= 9000 && plug_restarts < 2;
      const bool blind_stuck = cable_state < 0 && now - receiver_started_at >= 25000 && plug_restarts < 1;
      if (cable_stuck || blind_stuck) {
        plug_restarts++;
        restart_air = cable_stuck ? 0 : (wireless && (auto_wireless || blue_state == 1)) ? 1 : 0;  /* a blind restart never starts wireless by itself: only an explicit wireless session is resumed as wireless */
        restart_at = (now + 1500) | 1;
        LOG("[auto] %s, no session: restarting the receiver instead of a replug (try %d)",
            cable_stuck ? "phone on the cable for 9 s" : "cable state not known for 25 s", plug_restarts);
        if (shared::area) shared::area->stop = 1;
        running = 0; carplay_live = LIVE_ASKED;
      }
    }
    if (shared::area) {
      blue_step = (int)shared::area->blue.step; blue_error = (int)shared::area->blue.error;
      blue_hotspot = (int)shared::area->blue.hotspot; blue_knocks = (int)shared::area->blue.knocks;
      if (blue_state == 1 && shared::area->blue.done) blue_state = 2;
    }
    static unsigned beat_n;
    if (++beat_n % 25 == 0) {                           /* 0.4.45S perf: twice a second is plenty here */
      libraries::look();
      lib_state = (int)libraries::state; lib_done = (int)libraries::done; lib_count = (int)libraries::count;
    }
    if (running != 1) resume_wanted = 0;
    /* 0.4.45S perf: apply_place every 20 ms rewrote the shared area and the
     * paint geometry fifty times a second under the picture. It now runs
     * when anything it depends on changes (the phone connecting is one of
     * those: seen.now/main), and twice a second as a safety net - the
     * black-tile lesson is kept, the cadence is not. */
    {
      static unsigned applied_sig, applied_at;
      const unsigned confirmed = shared::area ? __atomic_load_n(&shared::area->confirmed, __ATOMIC_ACQUIRE) : 0;
      unsigned sig = (unsigned)(wanted * 3 + carplay_settings * 5 + place_full * 7 + place_tile * 11
                     + tile_video * 13 + running * 17 + seen.now * 19 + seen.main * 23 + seen.map * 29);
      sig = sig * 131 + (unsigned)(tile_x * 3 + tile_y * 5 + tile_w * 7 + tile_h * 11);
      sig = sig * 131 + (unsigned)(full_x * 3 + full_y * 5 + full_w * 7 + full_h * 11);
      sig = sig * 131 + confirmed;
      sig = sig * 131 + (shared::area ? shared::area->status.mainWidth + shared::area->across * 3 : 0);
      sig = sig * 131 + hw::ended.get() * 3 + hw::broken.get() * 5;
      if (sig != applied_sig || now - applied_at >= 500) {
        applied_sig = sig; applied_at = now;
        apply_place();                                  /* the phone may have connected since the shell last asked */
      }
    }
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
  dim_rate = 60;                                        /* Chengdu receiver: the DIM map is always asked for */
  dim_state = DIM_WAITS;
  /* 0.4.45S fix, wireless default off: it used to be on unless turned off
   * (no-auto-wireless mark), and wireless can leave CarPlay with no
   * picture. Now only an explicit turn-on in Settings counts
   * (auto-wireless-on mark, written by carplay_auto_wireless_set), so a
   * fresh install and every install the old default had switched on are
   * off once, until the owner turns it on again knowingly. The wired
   * path, auto-open and the watchdog never start wireless on their own. */
  auto_wireless = has_mark(L"auto-wireless-on") ? 1 : 0;
  if (has_mark(L"no-auto-wireless")) keep_mark(L"no-auto-wireless", 0);
  touch_cal_load();
  voice::old = boot::there(boot::in(g_base, L"music-old")); old_music = voice::old ? 1 : 0;
  pinch_state = fingers_wanted < 2 ? PINCH_OFF : PINCH_WAITS;
  cluster::home = g_base;
  cluster::read();
  publish_dim();
  audio_load();
  auto_open = has_mark(L"auto-open") ? 1 : 0;
  tile_video = boot::there(boot::in(g_base, L"tile-video")) ? 1 : 0;
  carplay_autostart = boot::wanted(g_base) ? 1 : 0;
  boot_at = (GetTickCount() + 2500) | 1;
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
  /* 0.4.45S: auto-open alone never started the receiver at app start (only
   * autostart did, 2.5 s later), so the first plug had nothing listening
   * and only a replug - after tapping - connected. Listen from the start. */
  if (auto_open && running != 1 && shared::area) {
    LOG("[auto] open on connect is on: receiver listens from app start");
    plug_restarts = 0;
    start_receiver(auto_wireless && cable_phone() == 0 ? 1 : 0);
  }
  /* Startup lesson kept (0.4.3S spinner): nothing that loads a Qt library
   * (QtVictoriaIF/AppSettingLib) runs here, before Qt. The Chengdu core has
   * no CarPlay theme to ask the car about, so carplay_qt_up() only logs the
   * milestone; Lysview day/night comes from car.c/carSays as before. */
  thread_start("adapter", beat, 0, 0, 251);
}

void carplay_qt_up(void)                                /* Qt and the QML are up */
{
  LOG("[host] qt up (Chengdu core: no theme signal to ask for)");
}

} /* extern "C" */
