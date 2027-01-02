/* shell.cpp - the app's dealings with the unit's HMI: where on the screen it may draw, and when. Also what goes
 * between the page (qml/) and the rest: the buttons, and how things stand.
 *
 * From SPAppstore, view/shell.cpp, by way of SensusAuto and SensusMirror. The sequence follows sls13n's sensus-sdk.
 *
 * Built with ihu/toolchain.py and no Qt headers, so the object that receives Qt signals has its
 * meta-object written out by hand below (what moc would generate for a class with a signal and seven slots). */
#include "view.h"
#include "web.h"
#include "../auto/link.h"

/* ---- meta-object of ViewShell ------------------------------------------------ */

static const struct {
  QByteArrayData data[10];
  char chars[71];
} shell_strings = {
  { /* offset = where the text starts, counted from its own entry */
    { -1, 9, 0, 10 * 16 - 0 * 16 + 0 },       /* 0 "ViewShell" */
    { -1, 6, 0, 10 * 16 - 1 * 16 + 10 },      /* 1 "onWill" */
    { -1, 0, 0, 10 * 16 - 2 * 16 + 17 },      /* 2 "" */
    { -1, 5, 0, 10 * 16 - 3 * 16 + 18 },      /* 3 "onDid" */
    { -1, 7, 0, 10 * 16 - 4 * 16 + 24 },      /* 4 "onFrame" */
    { -1, 6, 0, 10 * 16 - 5 * 16 + 32 },      /* 5 "onFull" */
    { -1, 9, 0, 10 * 16 - 6 * 16 + 39 },      /* 6 "onCommand" */
    { -1, 6, 0, 10 * 16 - 7 * 16 + 49 },      /* 7 "onDraw" */
    { -1, 4, 0, 10 * 16 - 8 * 16 + 56 },      /* 8 "came" */
    { -1, 9, 0, 10 * 16 - 9 * 16 + 61 },      /* 9 "onPicture" */
  },
  "ViewShell\0onWill\0\0onDid\0onFrame\0onFull\0onCommand\0onDraw\0came\0onPicture"
};

static const unsigned shell_data[] = {
  7,        /* revision */
  0,        /* class name */
  0, 0,     /* class info */
  8, 14,    /* methods: count, offset */
  0, 0,     /* properties */
  0, 0,     /* enums */
  0, 0,     /* constructors */
  0,        /* flags */
  1,        /* signal count */
  /* the signal, which has to be first: name, argc, parameters, tag, flags (public signal) */
  8, 0, 54, 2, 0x06,
  /* slots: the same, flags (public slot) */
  1, 0, 55, 2, 0x0a,
  3, 0, 56, 2, 0x0a,
  4, 0, 57, 2, 0x0a,
  5, 0, 58, 2, 0x0a,
  6, 0, 59, 2, 0x0a,
  7, 0, 60, 2, 0x0a,
  9, 0, 61, 2, 0x0a,
  /* parameters: return type only (QMetaType::Void) */
  43, 43, 43, 43, 43, 43, 43, 43,
  0
};

class ViewShell;
static void shell_static_metacall(QObject *o, QMetaObject::Call c, int id, void **a);
static QMetaObject shell_meta = { { 0 /* QObject's, set at start */, &shell_strings, shell_data, shell_static_metacall, 0, 0 } };

/* ---- the collapsed tile ----------------------------------------------------------- */

/* What the home screen shows while the app's tile is collapsed, or another app is in it, is what the app itself
 * registers: a name and a picture (QIVIBuiltInSystemUI::registerAppDescriptions). The manifest's icons are for the
 * menu. The unit draws the last description over the open app too, so there it has to be empty. (As in sls13n's
 * sensus-capture, MIT licence, whose tile shows both on a car.)
 * The three strings are passed as addresses, and the function called destroys them. Each text has room for 63 bytes. */
typedef void (*register_fn)(void *ui, void *name, void *spoken, void *picture, int slider, unsigned, unsigned, unsigned, int);
static register_fn register_app;
static wchar_t tile_picture[320];

static void put_text(void *at, const wchar_t *s) { new (at) QString(QString::fromWCharArray((const ushort_t *)s, (int)ihu_wcslen(s))); }

static void describe(QIVIBuiltInSystemUI *ui, bool collapsed)
{
  void *text[3];
  if (!register_app) return;
  put_text(&text[0], collapsed ? L"" APP_NAME : L"");
  put_text(&text[1], L"");
  put_text(&text[2], collapsed ? tile_picture : L"");
  register_app(ui, &text[0], &text[1], &text[2], 0, 0, 0, 0, 0);
  LOG("[view] tile: %s", collapsed ? "name and picture given" : "cleared, the app is open");
}

static bool same(const char *a, const char *b) { while (*a && *a == *b) a++, b++; return *a == *b; }

/* Without anti-aliasing the unit has much less to draw. All apps so far have it on, so it may be that no window comes up without. Hence the
 * mark data\\plain-try, made when the window is first shown and gone with the first frame: a start that finds it has anti-aliasing on again,
 * and leaves the mark for all that follow. */
static bool plain;
static wchar_t plain_mark[300];
bool shell_plain()
{
  wsprintfW(plain_mark, L"%splain-try", g_data);
  plain = GetFileAttributesW(plain_mark) == 0xFFFFFFFFu;
  LOG("[view] anti-aliasing: %s", plain ? "off" : "on, as nothing was drawn without it");
  return plain;
}

enum { WEB_TOP = 100 };                                  /* where the page begins in the app: below qml/Browser.qml's address line */

/* ---- the handshake --------------------------------------------------------------- */

class ViewShell : public QObject {
public:
  QQuickView *const view;

  ViewShell(QQuickView *v, QIVIBuiltInSystemUI *ui)
    : QObject(0), view(v), sysui(ui), timer(0), ticks(0), changing(false), allowed(false), loaded(false), frames(0), blank(0), beat(0),
      described(0), beats(0), seen(0), shown(0), last() {}

  const QMetaObject *metaObject() const override { return &shell_meta; }
  void *qt_metacast(const char *name) override { return name && same(name, "ViewShell") ? this : QObject::qt_metacast(name); }
  int qt_metacall(QMetaObject::Call c, int id, void **a) override
  {
    id = QObject::qt_metacall(c, id, a);
    if (id < 0) return id;
    if (c == QMetaObject::InvokeMetaMethod) {
      if (id < 8) shell_static_metacall(this, c, id, a);
      id -= 8;
    }
    return id;
  }

  QObject *root() { return reinterpret_cast<QObject *>(view->rootObject()); }
  /* 0.4.45S perf: onBeat used to set ~50 QML properties five times a second
   * whether they had changed or not; every setProperty re-runs the bindings
   * behind it on the window thread, under the CarPlay picture. Cache the
   * last value per name and only set what actually changed. */
  struct Cached { const char *name; int v; };
  Cached cached[80]; int cached_n = 0;
  struct CachedText { const char *name; u16 s[280]; };
  CachedText cached_text[8]; int cached_text_n = 0;
  void set(const char *name, int v)
  {
    for (int i = 0; i < cached_n; i++) if (same(cached[i].name, name)) {
      if (cached[i].v == v) return;
      cached[i].v = v;
      if (root()) root()->setProperty(name, QVariant(v));
      return;
    }
    if (cached_n < 80) { cached[cached_n].name = name; cached[cached_n].v = v; cached_n++; }
    if (root()) root()->setProperty(name, QVariant(v));
  }
  void set_text(const char *name, const u16 *s)
  {
    for (int i = 0; i < cached_text_n; i++) if (same(cached_text[i].name, name)) {
      int k = 0; while (k < 279 && cached_text[i].s[k] && cached_text[i].s[k] == s[k]) k++;
      if (cached_text[i].s[k] == s[k]) return;              /* unchanged */
      for (k = 0; k < 279 && s[k]; k++) cached_text[i].s[k] = s[k];
      cached_text[i].s[k] = 0;
      if (root()) root()->setProperty(name, QVariant(QString::fromWCharArray(s, (int)ihu_wcslen((const wchar_t *)s))));
      return;
    }
    if (cached_text_n < 8) {
      CachedText &c = cached_text[cached_text_n++];
      c.name = name;
      int k = 0; for (; k < 279 && s[k]; k++) c.s[k] = s[k];
      c.s[k] = 0;
    }
    if (root()) root()->setProperty(name, QVariant(QString::fromWCharArray(s, (int)ihu_wcslen((const wchar_t *)s))));
  }
  void set_ascii(const char *name, const char *s)
  {
    u16 w[280];
    int i = 0;
    while (i < 279 && s[i]) w[i] = (u8)s[i], i++;
    w[i] = 0;
    set_text(name, w);
  }
  /* The HMI is about to change this app's place, or the user has begun to swipe to another pane: say "go
   * ahead" and stay on the screen, as Volvo's own apps do. onDid says how it ended. */
  int pressed_key = 0;
  bool eventFilter(QObject *, QEvent *e) override
  {
    const int type = e->type();
    if (type != QEvent::KeyPress && type != QEvent::KeyRelease) return false;
    QKeyEvent *k = reinterpret_cast<QKeyEvent *>(e);
    const int code = k->key();
    const int key = code == 0x01000080 || code == 0x01000085 || code == 0x01000086 ? 3 : code == 0x01000083 ? 4 : code == 0x01000082 ? 5 : 0;
    if (!key || k->isAutoRepeat()) return false;
    const bool now = type == QEvent::KeyPress || pressed_key != key;
    pressed_key = type == QEvent::KeyPress ? key : 0;
    if (now) carplay_key(key, type == QEvent::KeyPress);
    return true;
  }

  void onWill()
  {
    LOG("[view] notifyWillSetWidgetState");
    changing = true;
    described = 0;                                     /* given anew after every change, as the unit may have shown another app */
    watch();
    sysui->reportWillSetWidgetStateCompleted(QIVIBuiltInSystemUI::PausingResultNoCapture);
  }

  /* the change is done: take the new place and report at once */
  void onDid()
  {
    LOG("[view] notifyDidSetWidgetState");
    changing = false;
    applyLayout();
    sysui->reportDidSetWidgetStateCompleted(QIVIBuiltInSystemUI::DrawingResultFirstDrawCompleted);
    watch();
  }

  /* A picture of the phone has been decoded: reason to draw the window again. In the window's thread. The mark goes first, so that a
   * picture which comes during this gives a signal of its own. */
  void onPicture()
  {
    __atomic_store_n(&coming, 0, __ATOMIC_SEQ_CST);
    if (shown && allowed && seen != video_pictures) { seen = video_pictures; view->quickWindow()->update(); }
    if (android_shown && allowed && android_seen != android_pictures()) { android_seen = android_pictures(); view->quickWindow()->update(); }
  }

  /* On the decoder's thread. One signal at a time is on its way: where the window is slower than the phone, it draws the newest picture. */
  void came() { if (!__atomic_exchange_n(&coming, 1, __ATOMIC_SEQ_CST)) QMetaObject::activate(this, &shell_meta, 0, 0); }

  void onFrame() { screen_swapped(); if (!frames++) { LOG("[view] first frame drawn"); if (plain) DeleteFileW(plain_mark); } }

  void onFull()
  {
    LOG("[view] full screen asked for");
    opened = 0;
    if (sysui) sysui->requestFullScreenView();
  }

  /* command(int what, int value) of main.qml */
  void onCommand(void **a)
  {
    if (!a || !a[1] || !a[2]) return;
    int what = *(int *)a[1], v = *(int *)a[2];
    /* not what is typed, and not fingers (3: every touch move was a log line
     * and a file write under the CarPlay picture, 0.4.45S) nor choice letters */
    if ((what < WEB_CHAR && what != 3) || what == 19 || (what >= 20 && what < 60 && what != 40 && what != 45)) LOG("[view] button %d, %d", what, v);
    if (what == 1) carplay_resize_to(v);
    else if (what == 4) dim_map(v);                      /* the iPhone's map on the driver display: 60, 30 or 0 pictures a second */
    else if (what == 5) dim_way(v);
    else if (what == 6) carplay_fingers(v);              /* two fingers on CarPlay: 2 or 1 */
    else if (what == 2) carplay_show(v);
    else if (what == 3) carplay_touch((unsigned)v);   /* Volvo Connect S: a finger with its place */
    else if (what == 7) carplay_stop();              /* Volvo Connect S: end the receiver */
    else if (what == 19) dim_setting(v >> 4, v & 15);   /* Volvo Connect S: driver-display choice (cluster.h) */
    else if (what == 21) carplay_save_logs();
    else if (what == 23) carplay_autostart_set(v);
    else if (what == 24) carplay_auto_open_set(v);
    else if (what == 25) carplay_tile_set(v);
    else if (what == 26) carplay_audio_set(v >> 5, v & 31);
    else if (what == 27) carplay_wireless(v);
    else if (what == 28) carplay_clear_data();
    else if (what == 29) carplay_copy_libraries();
    else if (what == 38) carplay_auto_wireless_set(v); /* Chengdu: USB first, auto wireless */
    else if (what == 39) carplay_old_music_set(v);     /* Chengdu: old music output */
    else if (what == 46) carplay_touch_cal_set(v);     /* touch calibration y offset */
    else if (what == 47) { carplay_settings_set(v); show(); }  /* settings over a running CarPlay: hide picture, keep session */
    else if (what == 48) carplay_banner_set(v);        /* anomaly banner strip height */
    else if (what == 8) { car_normal(); beats = 0; }
    else if (what == 20 && v >= 0 && v <= 2) look_set(v);
    else if (what == 22 && v >= 0) accent_set(v);
    else if (what == 30) android_set(v);
    else if (what == 31) { android_page = v != 0; show(); }
    else if (what == 32) android_command(LINK_RETRY, 0);
    else if (what == 33) android_command(LINK_FPS, v);
    else if (what == 34) android_command(LINK_SIZE, v);
    else if (what == 36) android_command(LINK_DARE, 0);
    else if (what == 37 && v >= 1 && v <= 3) android_command(LINK_KEY, v);
    else if (what == 40) online_keep(0, v);
    else if (what == 45) online_keep(1, v);
    else if (what == 41) { online_road(view->engine()); online_ask(v); set("granted", online_granted); }
    else if (what >= 60 && what <= 63) android_command(LINK_FINGER + what - 60, v);
    else if (what >= WEB_OPEN && what <= WEB_HEIGHT) {
      if (what == WEB_OPEN && v) online_beat(0);
      if (what == WEB_OPEN && v != 0) web_height = v;
      if (what == WEB_HEIGHT) web_height = v;
      web_command_in(what, what == WEB_OPEN && v ? 1 : v);
      if (what == WEB_OPEN) { web_open = v != 0; web_command_in(WEB_HEIGHT, web_height); }
      if (what == WEB_OPEN || what == WEB_HEIGHT) show();
    }
  }

  /* the QML is there: show the window if the unit already gave the app its place */
  void start()
  {
    loaded = true;
    online_start();
    set_text("kept", online_kept); set_text("chosen", online_chosen);
    beat = startTimer(10, Qt::CoarseTimer);
    if (!sysui) {                                      /* no way to ask the unit: just show it */
      last.x = 10; last.y = 56; last.width = 748; last.height = 856; last.layoutState = 4;
      place(last);
      render(true);
      return;
    }
    applyLayout();
    watch();
  }

  /* The window covers the whole screen and stays there; the app moves inside it (qml/main.qml). */
  void applyLayout()
  {
    if (!sysui) return;
    SystemUI_LayoutInfo l = sysui->getWidgetAttribute();
    int now = l.layoutState == 2 ? 1 : 2;
    if (described != now) { described = now; describe(sysui, now == 1); }
    if (changing && l.layoutState != 3 && l.layoutState != 4) return;      /* on its way out: as it is until onDid */
    if (l.x != last.x || l.y != last.y || l.width != last.width || l.height != last.height || l.secondaryY != last.secondaryY || l.layoutState != last.layoutState) {
      /* opened, from the menu or by its tile: on to full view by itself. The home button takes it from 4 to 3, and there it stays, or there were no way out */
      if (l.layoutState != 3) opened = 0;
      else if (last.layoutState != 3 && last.layoutState != 4) opened = GetTickCount() | 1;
      if (last.layoutState == 4 && l.layoutState != 4) { left = GetTickCount() | 1; left_live = carplay_live > 0; pushed = asked_back = false; }
      last = l;
      LOG("[view] layout x=%d y=%d w=%d h=%d free from %d,%d state=%u", l.x, l.y, l.width, l.height, l.secondaryX, l.secondaryY, l.layoutState);
      place(l);
    }
    render(l.layoutState == 3 || l.layoutState == 4);    /* on the home screen, full screen */
  }

  void place(const SystemUI_LayoutInfo &l)
  {
    int top = l.layoutState == 3 && l.secondaryY > l.y && l.secondaryY < l.y + l.height - 100 ? l.secondaryY : l.y;     /* a banner of the unit covers what is above */
    set("safeX", l.x); set("safeY", l.y); set("safeWidth", l.width); set("safeHeight", l.height); set("freeY", top); set("layoutState", (int)l.layoutState);
    show();
  }

  /* the phone's picture is only there in full view */
  void show()
  {
    bool full = last.layoutState == 4;
    carplay_place(full ? PLACE_FULL : last.layoutState == 3 ? PLACE_TILE : PLACE_NONE, last.x, last.layoutState == 3 && last.secondaryY > last.y && last.secondaryY < last.y + last.height - 100 ? last.secondaryY : last.y, last.width, last.layoutState == 3 && last.secondaryY > last.y && last.secondaryY < last.y + last.height - 100 ? last.y + last.height - last.secondaryY : last.height);
    shown = (full || last.layoutState == 3) && carplay_live == LIVE_YES && !carplay_settings ? carplay_w * 4096 + carplay_h : 0;
    bool web = full && !shown && web_open && web_state >= WEB_LOADING;
    bool android = android_picture();
    web_shown = web; android_shown = android;
    android_show(full && !shown && android_page);
    if (web) lys_screen_place(last.x, last.y + WEB_TOP, WEB_W, web_height, SCREEN_WEB);
    else if (android) lys_screen_place(last.x, last.y, last.width, last.height, SCREEN_ANDROID);
    else lys_screen_place(0, 0, 0, 0, 0);
    set("androidShown", android);
    set("live", carplay_live); set("pictureHeight", shown ? carplay_h : 0);
    view->quickWindow()->update();
  }

protected:
  /* right after a change the unit may not have settled the place yet: ask again for six seconds */
  void timerEvent(QTimerEvent *e) override
  {
    if (e->timerId() == beat) { onBeat(); return; }
    applyLayout();
    /* shown for two seconds and nothing drawn: the window is hidden and shown again, which brought the first frame of SPAppstore's early versions */
    if (allowed && !frames && ++blank % 8 == 0) {
      LOG("[view] no frame drawn yet: the window is shown again");
      view->window()->hide();
      view->window()->show();
      view->window()->requestActivate();
      if (blank < 40) ticks = 24;
    }
    if (--ticks <= 0 && timer) { killTimer(timer); timer = 0; LOG("[view] settled: state %u, %u frames drawn", last.layoutState, frames); }
  }

private:
  /* a hundred times a second: whether what is shown has changed, and the browser, which is another program. Five times a second: how things
   * stand. The phone's pictures do not wait for this: see onPicture */
  void onBeat()
  {
    if (shown != ((last.layoutState == 4 || last.layoutState == 3) && carplay_live == LIVE_YES && !carplay_settings ? carplay_w * 4096 + carplay_h : 0)) show();
    if (!video_came) onPicture();                      /* only where its signal could not be connected */
    if (!shown) {                                      /* 0.4.45S: under CarPlay fullscreen the browser, the online
                                                          fetch and Android Auto are not looked at a hundred times a
                                                          second; they resume the moment the picture leaves */
      web_beat();
      online_beat(!web_open);
      if (web_shown != (web_open && last.layoutState == 4 && !shown && web_state >= WEB_LOADING)) show();
      if (web_shown && allowed && web_seen != web_picture()) { web_seen = web_picture(); view->quickWindow()->update(); }
      if (android_shown != android_picture()) show();
    }
    if (opened && allowed && !changing && GetTickCount() - opened >= OPEN_MS) onFull();
    if (beats++ % 20) return;
    comeBack();
    if (!shown) {
      set("webState", web_state); set("webProgress", web_progress()); set("webTyping", web_typing());
      const u16 *url = 0, *title = 0;
      unsigned text = web_text(&url, &title);
      if (text != web_words && url) { web_words = text; set_text("webUrl", url); set_text("webTitle", title); }
    }
    set("car", carplay_link); set("size", carplay_size); set("live", carplay_live);
    set("dim", dim_state); set("dimRate", dim_rate); set("dimChip", dim_chip); set("route", carplay_route); set("lent", carplay_lent); set("pinch", pinch_state);
    set("carplaySettings", carplay_settings); set("autoWireless", auto_wireless); set("oldMusic", old_music); set("touchDy", touch_dy);
    set("dimView", dim_view); set("dimSide", dim_side); set("dimSize", dim_size); set("dimZoom", dim_zoom); set("dimEta", dim_eta); set("dimSong", dim_song);
    set("autoStart", carplay_autostart); set("autoFailed", autostart_failed); set("autoOpen", auto_open); set("tileVideo", tile_video);
    set("mediaGain", media_gain); set("navGain", nav_gain); set("splitAudio", split_audio);
    set("logsSaved", logs_saved); set("wiped", wiped_state);
    set("blue", blue_state); set("blueStep", blue_step); set("blueError", blue_error); set("hotspot", blue_hotspot); set("knocks", blue_knocks);
    set("libraries", lib_state); set("libDone", lib_done); set("libCount", lib_count);
    set("expandAsked", expand_asked); set("tileShowing", tile_showing);
    set("picX", carplay_x); set("picY", carplay_y); set("picW", carplay_w); set("picH", carplay_h);
    set("look", look_state); set("accent", accent_state); set("picture", own_picture);
    if (beats % 100 == 1) {                            /* once a second: the car, for the anomaly overlay too */
      car_beat(); set_ascii("carSays", car_says);
      if (!shown) { place_beat(); set_ascii("at", online_at); }
    }
    set("granted", online_granted);
    if (!shown) {                                      /* Android Auto resumes after CarPlay */
      android_beat();
      android_look(&android);
      set("android", android_state); set("androidStage", android.stage); set("androidPicture", android.projecting); set("androidBad", android.video_bad);
      set("androidFps", android.fps); set("androidSize", android.size);
      set_ascii("androidHead", android.head); set_ascii("androidDetail", android.detail); set_ascii("androidName", android.phone);
    }
  }

  bool android_picture() const { return last.layoutState == 4 && !shown && android_page && android.projecting && !android.video_bad && android_pictures(); }

  void watch()
  {
    ticks = 24;
    if (!timer) timer = startTimer(250, Qt::CoarseTimer);
  }

  void render(bool on)
  {
    if (on == allowed || (on && !loaded)) return;
    allowed = on;
    LOG("[view] window %s", on ? "shown" : "hidden");
    if (!on) { view->window()->hide(); return; }
    if (plain && !frames) {
      HANDLE h = CreateFileW(plain_mark, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
      if (h != INVALID_HANDLE_VALUE) CloseHandle(h);
    }
    view->window()->show();
    view->window()->requestActivate();
  }

  QIVIBuiltInSystemUI *sysui;
  int timer, ticks;
  bool changing, allowed, loaded;
  unsigned frames, blank;
  /* Full view comes back by itself, and CarPlay in it: after the camera, a call or a message has pushed the app aside, and when the car has
   * started the app because it was the last one (collapsed, so it is asked for three times). Never while the menu shows one of those. */
  void comeBack()
  {
    static const unsigned after[3] = { 200, 2000, 7000 };      /* ms */
    unsigned now = GetTickCount();
    bool full = last.layoutState == 4, small = last.layoutState == 2 || last.layoutState == 3;
    if (full && by_car) {
      by_car = false;
      if (GetFileAttributesW(live_mark()) != 0xFFFFFFFFu) { LOG("[view] CarPlay was open when the car was left: again"); keep_mark(L"live", 0); carplay_show(1); }      /* the mark comes back with the picture: a start that goes wrong is not repeated */
    }
    if (full && left) {
      if (pushed && left_live) { LOG("[view] back in full view, CarPlay too"); carplay_show(1); }
      left = 0;
    }
    if (carplay_lent == 1) { if (left) pushed = true; free_since = now; }
    else if (left && !pushed) { if (now - left > 2000) left = 0; }      /* it was somebody's wish */
    else if (left && small && !changing && !asked_back && now - free_since >= 1000) { asked_back = true; LOG("[view] what had pushed the app aside is over:"); onFull(); }
    else if (by_car && last.layoutState == 2 && !changing && asks < 3 && now - born >= after[asks]) { asks++; LOG("[view] started by the car, time %d:", asks); onFull(); }
    bool on = full && carplay_live == LIVE_YES;
    if (!by_car && on != noted) { noted = on; keep_mark(L"live", on); }
  }
  static const wchar_t *live_mark() { static wchar_t w[300]; wsprintfW(w, L"%slive", g_data); return w; }

  int beat;                                            /* the timer of onBeat */
  int described;                                       /* the tile: 0 to be given, 1 name and picture, 2 empty */
  unsigned beats, seen;
  int coming = 0;                                      /* 1: the signal of a new picture is on its way to onPicture */
  int shown;                                           /* the size of the picture that is on the screen, 0: none */
  bool web_open = false, web_shown = false;            /* the browser's page is open; its picture is on the screen */
  int web_height = 0;
  enum { OPEN_MS = 600 };                              /* the unit is still moving things until then; by hand it was never faster */
  unsigned left = 0, free_since = 0, born = GetTickCount();      /* see comeBack() */
  int asks = 0;
  bool left_live = false, pushed = false, asked_back = false, noted = false;
public:
  bool by_car = false;
private:
  unsigned opened = 0;                                 /* since when it is small and wants to be full, 0: it does not */
  unsigned web_seen = 0, web_words = 0;
  bool android_page = false, android_shown = false;    /* the page for its picture is open; the picture is there */
  unsigned android_seen = 0;
  link_state android = link_state();
  SystemUI_LayoutInfo last;
};

static void shell_static_metacall(QObject *o, QMetaObject::Call c, int id, void **a)
{
  ViewShell *s = static_cast<ViewShell *>(o);
  if (c != QMetaObject::InvokeMetaMethod) return;
  if (id == 1) s->onWill();
  else if (id == 2) s->onDid();
  else if (id == 3) s->onFrame();
  else if (id == 4) s->onFull();
  else if (id == 5) s->onCommand(a);
  else if (id == 6) { screen_draw(); lys_screen_draw(); }   /* on Qt's drawing thread: the iPhone's picture (core), then Android Auto's or the browser's */
  else if (id == 7) s->onPicture();
  else if (id == 0) QMetaObject::activate(o, &shell_meta, 0, 0);
}

static ViewShell *the_shell;
static void picture_came() { the_shell->came(); }

static bool link_signal(QObject *sender, const char *signal, QObject *receiver, const char *slot, const char *what, Qt::ConnectionType how = Qt::AutoConnection)
{
  /* "2" and "1" are what Qt's SIGNAL() and SLOT() macros put in front */
  QMetaObject::Connection c = QObject::connect(sender, signal, receiver, slot, how);
  LOG("[view] connect %s: %s", what, c.d_ptr ? "ok" : "FAILED");
  return c.d_ptr != 0;
}

/* ---- IVIExtension.dll, loaded while running ------------------------------------------ */

struct LateImport { void **slot; const char *name; };
extern "C" LateImport late_IVIExtension[];                /* made by ihu/toolchain.py from qt.imports */

static bool load_ivi()
{
  HANDLE m = LoadLibraryW(L"IVIExtension.dll");
  if (!m) { LOG("[view] IVIExtension.dll cannot be loaded, error %u", GetLastError()); return false; }
  for (LateImport *f = late_IVIExtension; f->slot; f++) {
    wchar_t w[200];
    int i = 0;
    for (; f->name[i] && i < 199; i++) w[i] = (wchar_t)f->name[i];
    w[i] = 0;
    *f->slot = GetProcAddressW(m, w);
    if (!*f->slot) { LOG("[view] IVIExtension.dll has no %s", f->name); return false; }
  }
  register_app = (register_fn)GetProcAddressW(m, L"?registerAppDescriptions@QIVIBuiltInSystemUI@@QAAXVQString@@00W4SliderType@1@III_N@Z");
  if (!register_app) LOG("[view] IVIExtension.dll cannot register a name for the tile");
  wsprintfW(tile_picture, L"%sapp\\tile_icon.png", g_base);
  LOG("[view] IVIExtension.dll loaded");
  return true;
}

/* ---- setting it up ------------------------------------------------------------------- */

ViewShell *shell_start(QQuickView *view)
{
  QIVIBuiltInSystemUI *sysui = load_ivi() ? new (ihu_alloc(1024)) QIVIBuiltInSystemUI() : 0;
  shell_meta.d.superdata = qobject_meta_import;
  ViewShell *shell = new (ihu_alloc(sizeof(ViewShell) + 64)) ViewShell(view, sysui);
  the_shell = shell;
  if (link_signal(shell, "2came()", shell, "1onPicture()", "a new picture", Qt::QueuedConnection)) video_came = picture_came;      /* queued: from the decoder's thread to the window's */
  link_signal(view->object(), "2frameSwapped()", shell, "1onFrame()", "frameSwapped");
  reinterpret_cast<QObject *>(view)->installEventFilter(shell);   /* Volvo Connect S: media buttons */
  if (screen_start() | lys_screen_start()) link_signal(view->object(), "2afterRendering()", shell, "1onDraw()", "afterRendering", Qt::DirectConnection);
  if (sysui) {
    link_signal(sysui->object(), "2notifyWillSetWidgetState()", shell, "1onWill()", "notifyWillSetWidgetState");
    link_signal(sysui->object(), "2notifyDidSetWidgetState()", shell, "1onDid()", "notifyDidSetWidgetState");
    SystemUI_StartUpInfo st = sysui->requestGetStartUpInformation();
    LOG("[view] start-up info: resume=%u category=%u audio=%u", st.isResume, st.appCategory, st.audioPriority);
    shell->by_car = st.isResume & 0xFF;                /* one byte; the others are not set by the unit */
    sysui->requestSwitchImageOperationOnTile(true);
  }
  return shell;
}

void shell_qml_loaded(ViewShell *shell)
{
  QObject *root = reinterpret_cast<QObject *>(shell->view->rootObject());
  if (root) {
    link_signal(root, "2fullScreenAsked()", shell, "1onFull()", "fullScreenAsked");
    link_signal(root, "2command(int,int)", shell, "1onCommand()", "command");
  }
  else LOG("[view] the QML did not load");
  shell->start();
}
