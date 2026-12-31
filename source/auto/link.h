/* link.h - the memory that Lysview's window (Lysview.exe) and its Android Auto (Auto.exe) share.
 *
 * Auto.exe is Android Auto+ by aaayd without its window: it talks to the phone, decodes the picture and plays the sound. The unit gives its sound,
 * its microphone and the lines on the driver display only to a program with a tile, and that is Lysview.exe. So Auto.exe asks for those here.
 *
 * Copyright (C) 2026 Zephyre195. This file alone may be used under the GNU General Public License version 2 or any later version, as both
 * programs include it: Lysview.exe is under version 2, Auto.exe under version 3. */
#pragma once

#define LINK_MAP L"LysviewAuto"
#define LINK_NEWS L"LysviewAutoNews"                   /* an event: Auto.exe has a picture, a question or a line for the window */
#define LINK_WORK L"LysviewAutoWork"                   /* an event: the window has a command, an answer or word from the car */
enum { LINK_COMMANDS = 256, LINK_EVENTS = 64, LINK_LINES = 256, LINK_LINE = 400, LINK_PICTURE = 944 * 1080 * 3 / 2 };      /* the largest picture: 1080 lines, as wide as the place */
enum {                                                 /* commands */
  LINK_RETRY = 1, LINK_FPS, LINK_SIZE, LINK_DARE, LINK_LIVE_MAP,
  LINK_SHOWN = 20,                                     /* whether the picture is on the screen */
  LINK_KEY,                                            /* a button beside the knob: 1 play or pause, 2 next, 3 previous */
  LINK_FINGER = 30                                     /* + 0 down, 1 up, 2 moved, 3 that was all of a move; id << 26 | x << 13 | y, x and y from 0 to 8191 over the picture */
};
enum {                                                 /* questions. Those from SOUND_LISTEN on go to the unit's QtVictoriaIF.dll */
  ASK_NOTHING, ASK_SOUND_LISTEN, ASK_SOUND_PRIORITY, ASK_SOUND, ASK_SOUND_STOPPED, ASK_SECOND, ASK_SECOND_BACK, ASK_MIC, ASK_MIC_BACK,
  ASK_DEVICE, ASK_MUTE, ASK_NO_NOISE, ASK_CAR_LISTEN, ASK_LINES_BEGIN, ASK_LINES
};
enum { FROM_SOUND, FROM_CAR };                         /* whose callbacks an event is one of */

typedef struct { int what, value; } link_command;
typedef struct { int from, call, a, b; } link_event;
typedef struct {
  int stage, connected, projecting, video_bad, map, map_held, fps, size;
  char head[80], detail[260], phone[120];
} link_state;
typedef struct {
  unsigned owner;                                      /* window: a number for the program it started; another one: that program ends itself */
  unsigned beat;                                       /* window: GetTickCount() at its last look */
  unsigned put, got;                                   /* window, Auto.exe */
  link_command commands[LINK_COMMANDS];
  unsigned told, heard;                                /* window, Auto.exe */
  link_event events[LINK_EVENTS];
  unsigned asked, answered;                            /* Auto.exe, window: one question at a time */
  int ask, with, answer;
  unsigned value;
  char text[5][320];
  unsigned said;                                       /* Auto.exe: odd while `state` is being written */
  link_state state;
  unsigned line_put, line_got;                         /* Auto.exe, window: for the log */
  struct { int level; char text[LINK_LINE]; } lines[LINK_LINES];
  int newest, showing;                                 /* which picture is the newest, which one the window reads; -1: none. Neither is ever written into */
  unsigned pictures, drawn;                            /* how many so far */
  int width[3], height[3];
  unsigned char picture[3][LINK_PICTURE] __attribute__((aligned(64)));
} link_block;

#ifdef __cplusplus
extern "C"
#endif
void android_look(link_state *s);                      /* view/android.c: how it stands; all 0 while it does not run */
