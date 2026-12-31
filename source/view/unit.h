/* unit.h - what the files of Lysview share. Everything here is C; the window is C++ (shell.cpp). */
#pragma once
#include <ihu/ihu.h>
#include "util.h"
#ifdef __cplusplus
extern "C" {
#endif
#define APP_FOLDER L"Lysview"                        /* on a USB stick */

/* ---- start.c ---- */
void first_start(void);                                /* first of all */
void picture_run(void);                                /* the thread that brings the owner's own picture of the car from a USB stick */
extern volatile int own_picture;                       /* 1: data has the owner's own picture of the car, from a stick */
extern const wchar_t *g_data;                          /* "...\0x000000B9\data\" */
extern wchar_t g_base[260];                            /* "...\0x000000B9\" */

typedef struct { int cs[8]; } lock;                    /* CRITICAL_SECTION */
#define lock_init(l) InitializeCriticalSection(l)
#define lock_in(l) EnterCriticalSection(l)
#define lock_out(l) LeaveCriticalSection(l)
HANDLE thread_start(const char *name, DWORD (*fn)(void *), void *arg, DWORD stack, int priority);     /* 251: normal; smaller is more urgent */
void *dll_function(HANDLE dll, const char *name);
HANDLE dll_load(const char *name);
extern void *(*copy_fast)(void *, const void *, size_t);    /* the unit's own memcpy */
void touch_stack(int pages);                           /* before a function with large frames runs on a thread */

/* ---- CarPlay: klusekP/SensusCarPlay receiver behind the same interface (view/adapter.cpp), pinch and DIM map ---- */
#include "carplay_core.h"
void carplay_resize_to(int on);                        /* the receiver is always full size; kept for the shell */
void carplay_touch(unsigned v);                        /* one finger, klusekP encoding: x | y<<10 | down<<20 | id<<23 */
void carplay_key(int key, int down);                   /* the car's media buttons: 3 play, 4 next, 5 previous */
void carplay_stop(void);                               /* end the receiver (command 7) */

/* ---- marks.c ---- */
extern volatile int look_state;                        /* 0: light or dark as the car has it, 1: light, 2: dark */
void look_set(int look);                               /* remembers it for the next starts */
extern volatile int accent_state;                      /* the colour of the page's buttons, see qml/Theme.qml */
void accent_set(int which);
void keep_mark(const wchar_t *name, int on);           /* a file of that name in data, or none */
int has_mark(const wchar_t *name);
void choices_remembered(void);

/* ---- lys_screen.c: Android Auto's and the browser's pictures (the iPhone's is the core's screen.c) ---- */
int lys_screen_start(void);
enum { SCREEN_PHONE, SCREEN_WEB, SCREEN_ANDROID };
void lys_screen_place(int x, int y, int w, int h, int whose);
void lys_screen_draw(void);
extern volatile unsigned lys_screen_drawn;

/* ---- web.c ---- */
extern volatile int web_state;                         /* web.h: WEB_... */
void web_command_in(int what, int value);
void web_beat(void);                                   /* a hundred times a second */
unsigned web_picture(void);                            /* the number of the newest picture, 0: none */
int web_progress(void);
int web_typing(void);
unsigned web_text(const u16 **url, const u16 **title); /* counts up when they are new */
const u32 *web_take(int *w, int *h, int *fresh);       /* drawing thread; then web_taken */
void web_taken(void);

/* ---- android.c ---- */
enum { ANDROID_ENDED = -1, ANDROID_OFF, ANDROID_ON, ANDROID_ENDS };      /* ENDED: by itself; ENDS: it closes things, up to eight seconds */
extern volatile int android_state;
void android_set(int on);                              /* remembered for the next starts */
void android_beat(void);                               /* five times a second */
void android_show(int on);                             /* whether its picture is wanted on the screen */
void android_command(int what, int value);             /* ../auto/link.h: LINK_... */
unsigned android_pictures(void);                       /* how many so far */
const u8 *android_take(const u8 **uv, int *w, int *h, int *fresh);      /* as video_take */
void android_end(void);

/* ---- car.c ---- */
typedef struct { int any, known, unit[3], value[4]; u8 now[14], normal[14]; } car_facts;      /* any: the car has said something; known: `normal` is what it says while all is shut. The rest: car.c */
extern car_facts car_is;
extern char car_says[220];                             /* numbers for qml/Car.qml, "": the unit has no such library */
void car_beat(void);
void car_normal(void);
/* ---- unit.cpp ---- */
int unit_start(void *block);                           /* web_block; again for each start of the browser; 0: no site can be registered */
void unit_beat(void);
/* ---- online.c ---- */
int firewall_open(void);                               /* ../web/firewall.c */
int certificates(const wchar_t *path, const char **why);      /* ../web/certificates.c */
extern int online_granted;
extern char online_at[32];                                /* the car's position as the unit has it, "": not known */
extern u16 online_kept[160], online_chosen[160];
void online_start(void);
void online_ask(int site);
void online_beat(int free);
void online_road(void *engine);                        /* unit.cpp */
void online_keep(int which, int c);                    /* 0 the town, 1 the choices */
void place_beat(void);

void unit_end(void);                                   /* gives the site back */
#ifdef __cplusplus
}
#endif
