#ifndef WINTER_H
#define WINTER_H
#include <SDL.h>
enum { COLS = 400, ROWS = 144 };
typedef struct {
    Uint8 cells[ROWS][COLS];
    Uint32 seed;
} Winter;
void plant(Winter *w, Uint32 seed);
void advance(Winter *w, int intensity);
void paint(const Winter *w, SDL_Renderer *r, SDL_Rect area);
#endif
