/* picture.c - JPEG pictures for WebKit. The unit's WebKit leaves them to a part of Qt that the unit does not have, so no photo was shown.
 * Here one becomes a Windows bitmap, which its Qt can read; main.cpp puts that in the picture's place. Decoder: stb_image, public domain. */
#include <ihu/ihu.h>
#include "../view/util.h"

#define abs(x) __builtin_abs(x)
#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_STATIC
#define STBI_ONLY_JPEG
#define STBI_NO_HDR
#define STBI_NO_LINEAR
#define STBI_NO_STDIO
#define STBI_NO_SIMD
#define STBI_NO_THREAD_LOCALS
#define STBI_NO_FAILURE_STRINGS
#define STBI_ASSERT(x) ((void)0)
#define STBI_MALLOC(n) ihu_alloc(n)
#define STBI_FREE(p) picture_free(p)
#define STBI_REALLOC_SIZED(p, old, new) picture_more(p, old, new)
void picture_free(void *p) { if (p) ihu_free(p); }
static inline void *picture_more(void *p, size_t old, size_t new) { void *q = ihu_alloc(new); if (q && p) { memcpy(q, p, old < new ? old : new); ihu_free(p); } return q; }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-function"
#pragma clang diagnostic ignored "-Wunused-parameter"
#pragma clang diagnostic ignored "-Wsign-compare"
#include "stb/stb_image.h"
#pragma clang diagnostic pop

enum { HEAD = 54, MOST = 2 << 20 };                    /* shortcut: larger pictures (over 2 million dots) are left out, for the app has 64 MB; decode them smaller if they are missed */

static void put32(u8 *to, u32 v) { for (int i = 0; i < 4; i++) to[i] = (u8)(v >> (8 * i)); }

/* 0: it is no JPEG, or too large, or broken. To be given to picture_free */
u8 *picture_bitmap(const u8 *from, int n, int *size)
{
  int w, h, kinds;
  if (n < 64 || from[0] != 0xFF || from[1] != 0xD8 || from[2] != 0xFF) return 0;
  if (!stbi_info_from_memory(from, n, &w, &h, &kinds) || w < 1 || h < 1 || w > MOST / h) return 0;
  u8 *dots = stbi_load_from_memory(from, n, &w, &h, &kinds, 3);
  if (!dots) return 0;
  int row = (w * 3 + 3) & ~3;
  u8 *b = ihu_alloc((size_t)(HEAD + row * h));
  if (b) {
    memset(b, 0, HEAD);
    b[0] = 'B'; b[1] = 'M'; b[10] = HEAD; b[14] = 40; b[26] = 1; b[28] = 24;
    put32(b + 2, (u32)(HEAD + row * h)); put32(b + 18, (u32)w); put32(b + 22, (u32)h); put32(b + 34, (u32)(row * h));
    for (int y = 0; y < h; y++) {                      /* the lowest row first; blue, green, red */
      const u8 *s = dots + (h - 1 - y) * w * 3;
      u8 *d = b + HEAD + y * row;
      for (int x = 0; x < w; x++, s += 3, d += 3) { d[0] = s[2]; d[1] = s[1]; d[2] = s[0]; }
      for (int x = w * 3; x < row; x++) *d++ = 0;
    }
    *size = HEAD + row * h;
  }
  picture_free(dots);
  return b;
}
