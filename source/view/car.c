/* car.c - what the car says about itself: doors, tailgate, windows, roof, tyres, and its trip computer. Read only.
 *
 * The unit hands this to every app in its QtVictoriaIF.dll (QVICIFCarSignal), so it needs no account, key or internet. There is no oil level or
 * oil warning in it. The names and their order are those of the unit's own log lines. What a door's number means is written nowhere: so the
 * page asks once for the numbers while everything is shut and right, and after that says what differs. */
#include "unit.h"

typedef struct { int light; char night; u8 tyre[4]; int unit[3], value[4]; } car_info;      /* units: fuel, speed, distance; values: average fuel, average speed, fuel now, distance to empty */
/* tyre[4] is one byte per wheel with no unit or scale anywhere in this
 * interface (checked 0.4.45S: SensusLink turns it into warning bits only,
 * the Chengdu receiver has no tyre signal at all). It is a warning state
 * compared with the all-shut baseline, NOT a psi/kPa number, and no numeric
 * pressure is shown. The raw bytes are logged on change below so a future
 * build can tell from data\view.log whether they ever move like pressure. */
typedef struct { u8 part[10], climate[2], air, spare; } car_more;                            /* four doors and the tailgate, four windows, the roof */
typedef char sizes[sizeof(car_info) == 0x28 && __builtin_offsetof(car_info, unit) == 0xC && sizeof(car_more) == 0xE ? 1 : -1];
enum { PARTS = 14 };                                   /* of car_more.part and car_info.tyre */

char car_says[220];
car_facts car_is;
static u8 now[PARTS], normal[PARTS];
static int is_normal;
static wchar_t file[300];

void car_normal(void)                                  /* everything is shut and right at this moment */
{
  DWORD n = 0;
  memcpy(normal, now, PARTS);
  is_normal = 1;
  HANDLE f = CreateFileW(file, 0x40000000, 0, 0, 2, 0x80, 0);
  if (f != INVALID_HANDLE_VALUE) { WriteFile(f, normal, PARTS, &n, 0); CloseHandle(f); }
  char t[60];
  LOG("[car] all shut: %s, %s", hex_text(t, sizeof t, normal, PARTS, PARTS), n == PARTS ? "kept" : "not kept");
}

void car_beat(void)                                    /* once a second, on the window's thread. 1st time: finds the library */
{
  static void *(*instance)(void), *(*get)(void *, car_info *), *(*get_more)(void *, car_more *);      /* as C++ members that return a structure */
  static int begun;
  static u32 trip_told, lines;
  static car_info told = { .unit = { 4, 2, 2 } };         /* the library's own "unknown" */
  car_info i;
  car_more m;
  if (!begun) {
    begun = 1;
    HANDLE lib = dll_load("QtVictoriaIF.dll");
    void (*init)(void *) = dll_function(lib, "?Initialize@QVICIFCarSignal@@QAAXXZ");
    instance = dll_function(lib, "?GetInstance@QVICIFCarSignal@@SAPAV1@XZ");
    get = dll_function(lib, "?GetInfo@QVICIFCarSignal@@QBA?AUQVICIF_CarSignal_Info@@XZ");
    get_more = dll_function(lib, "?GetInfoExtension@QVICIFCarSignal@@QBA?AUQVICIF_CarSignal_Info_Extension@@XZ");
    if (instance && init) init(instance());            /* does nothing where Qt has done it already */
    wsprintfW(file, L"%scar-normal", g_data);
    HANDLE f = CreateFileW(file, 0x80000000, 1, 0, 3, 0, 0);
    DWORD n = 0;
    if (f != INVALID_HANDLE_VALUE) { is_normal = ReadFile(f, normal, PARTS, &n, 0) && n == PARTS; CloseHandle(f); }
  }
  if (!instance || !get || !get_more) return;
  memset(&i, 0, sizeof i); memset(&m, 0, sizeof m);
  get(instance(), &i); get_more(instance(), &m);
  u8 was[PARTS];
  memcpy(was, now, PARTS);
  memcpy(now, m.part, 10); memcpy(now + 10, i.tyre, 4);
  char t[60];
  if (memcmp(was, now, PARTS) && lines < 300) { lines++; LOG("[car] doors, windows, roof, tyres: %s", hex_text(t, sizeof t, now, PARTS, PARTS)); }
  if (memcmp(was + 10, now + 10, 4) && lines < 300) { lines++; LOG("[car] tyre bytes FL %u FR %u RL %u RR %u (warning state, no numeric pressure in QVICIFCarSignal)", now[10], now[11], now[12], now[13]); }
  if (memcmp(&told.unit, &i.unit, sizeof i.unit + sizeof i.value) && (!trip_told || GetTickCount() - trip_told >= 60000)) {
    trip_told = GetTickCount() | 1; told = i;
    LOG("[car] units %d %d %d, average fuel %d, average speed %d, fuel now %d, to empty %d", i.unit[0], i.unit[1], i.unit[2], i.value[0], i.value[1], i.value[2], i.value[3]);
  }
  int any = i.unit[0] != 4 || i.unit[1] != 2 || i.unit[2] != 2;
  for (int k = 0; k < PARTS; k++) any |= now[k] != 0;
  memcpy(car_is.unit, i.unit, sizeof i.unit); memcpy(car_is.value, i.value, sizeof i.value); memcpy(car_is.now, now, PARTS); memcpy(car_is.normal, normal, PARTS);
  car_is.known = is_normal; car_is.any = any;
  int n = fmt(car_says, sizeof car_says, "%d %d", any, is_normal);
  for (int k = 0; k < PARTS; k++) n += fmt(car_says + n, (int)sizeof car_says - n, " %d", now[k]);
  for (int k = 0; k < PARTS; k++) n += fmt(car_says + n, (int)sizeof car_says - n, " %d", normal[k]);
  for (int k = 0; k < 3; k++) n += fmt(car_says + n, (int)sizeof car_says - n, " %d", i.unit[k]);
  for (int k = 0; k < 4; k++) n += fmt(car_says + n, (int)sizeof car_says - n, " %d", i.value[k]);
  n += fmt(car_says + n, (int)sizeof car_says - n, " %d", i.night != 0);
  fmt(car_says + n, (int)sizeof car_says - n, " %d %d %d", m.air, m.climate[0], m.climate[1]);   /* IAQS air + climate bytes (SensusLink car status) */
  static int night = -1;
  if (any && night != i.night && lines < 300) { lines++; night = i.night; LOG("[car] night %d, light %d", night, i.light); }
}
