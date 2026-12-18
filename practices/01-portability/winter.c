#include "winter.h"
#include <string.h>
enum { AIR, BARK, WOOD, SOIL, FLAKE, ICE };

static Uint32 sample(Winter *w) {
    Uint32 x = w->seed;
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    return w->seed = x;
}

static void twig(Winter *w, int x, int y, int dx, int size, int width) {
    for (int i = 0; i < size; ++i) {
        int xx = x + dx * i / size;
        for (int k = -width; k <= width; ++k)
            if (xx + k >= 0 && xx + k < COLS && y - i >= 0)
                w->cells[y-i][xx+k] = k >= 0 ? BARK : WOOD;
    }
    if (width > 0) {
        twig(w, x+dx, y-size, dx/2-9, size*2/3, width/2);
        twig(w, x+dx, y-size, dx/2+9, size*2/3, width/2);
    }
}

void plant(Winter *w, Uint32 seed) {
    memset(w, 0, sizeof *w);
    w->seed = seed ? seed : 1;
    for (int x = 0; x < COLS; ++x) {
        int height = 4 + ((x / 8 + x / 21) % 4);
        for (int y = ROWS-height; y < ROWS; ++y) w->cells[y][x] = SOIL;
    }
    for (int i = 0; i < 7; ++i)
        twig(w, 25 + i * 57, ROWS - 4, i%3-1, i%2 ? 18 : 32, i%2 ? 2 : 4);
}

void advance(Winter *w, int intensity) {
    /* Bottom up: no flake can be stepped twice. Alternate the first diagonal. */
    for (int y = ROWS - 2; y >= 0; --y) {
        for (int x = 0; x < COLS; ++x) {
            if (w->cells[y][x] != FLAKE) continue;
            const int d = (sample(w) & 1) ? 1 : -1;
            const int dirs[3] = {0, d, -d};
            w->cells[y][x] = ICE;
            for (int i = 0; i < 3; ++i) {
                int next = x + dirs[i];
                if (next >= 0 && next < COLS && w->cells[y+1][next] == AIR) {
                    w->cells[y][x] = AIR;
                    w->cells[y+1][next] = FLAKE;
                    break;
                }
            }
        }
    }
    for (int i = 0; i < intensity; ++i) {
        unsigned x = sample(w) % COLS;
        if (!w->cells[0][x]) w->cells[0][x] = FLAKE;
    }
}

void paint(const Winter *w, SDL_Renderer *r, SDL_Rect area) {
    const Uint32 palette[] = {0, 0x653c42, 0xc77543, 0x6091a9, 0xe7fbff, 0xbae5f6};
    for (int y = 0; y < ROWS; ++y) {
        SDL_SetRenderDrawColor(r, 7+y/9, 17+y/5, 37+y/4, 255);
        SDL_Rect band = {area.x, area.y+area.h*y/ROWS, area.w, area.h/ROWS};
        SDL_RenderFillRect(r, &band);
        for (int x = 0; x < COLS; ++x) {
            Uint32 c = palette[w->cells[y][x]];
            if (!c) continue;
            SDL_SetRenderDrawColor(r, c >> 16, c >> 8, c, 255);
            SDL_Rect pixel = {area.x+area.w*x/COLS, band.y, area.w/COLS, band.h};
            SDL_RenderFillRect(r, &pixel);
        }
    }
}
