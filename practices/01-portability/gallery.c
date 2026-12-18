#define SDL_MAIN_HANDLED
#include "miniui.h"
#include "winter.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static void block(SDL_Renderer *r, SDL_Rect b, Uint32 rgb) {
    SDL_SetRenderDrawColor(r, rgb >> 16, rgb >> 8, rgb, 255);
    SDL_RenderFillRect(r, &b);
}

static void split(SDL_Renderer *r, SDL_Rect b, int depth) {
    static const Uint32 palette[] = {0xda3326,0xffcb25,0x1956aa,0xf6f2e7,
                                     0xf6f2e7,0xf6f2e7,0xf6f2e7,0x161618};
    if (!depth || (depth <= 3 && rand()%4 == 0) || (b.w < 110 && b.h < 110)) {
        b.x += 4; b.y += 4; b.w -= 8; b.h -= 8;
        block(r, b, palette[rand()%8]);
        return;
    }
    SDL_Rect other = b;
    if (b.w > b.h) {
        b.w = b.w * (28 + rand()%45) / 100;
        other.x += b.w; other.w -= b.w;
    } else {
        b.h = b.h * (28 + rand()%45) / 100;
        other.y += b.h; other.h -= b.h;
    }
    split(r, b, depth-1);
    split(r, other, depth-1);
}

static int render(UI *u, Winter *winter, int mode, unsigned seed) {
    SDL_Renderer *r = u->renderer;
    const SDL_Rect canvas = {0, 0, 800, 480};
    static int falling = 1, rate = 6;
    if (mode == 1) {
        block(r, canvas, 0xffffff);
        block(r, (SDL_Rect){220,60,360,360}, 0x000000);
    } else if (mode == 2) {
        block(r, canvas, 0x101010);
        srand(seed);
        split(r, canvas, 4 + rand()%3);
    } else {
        block(r, canvas, 0x0b1930);
        ui_text(u, 30, 30, "POLAR STATION", 6, 0x89e4de);
        ui_text(u, 644, 37, mode == 3 ? "SNOW" : "MENU", 4, 0xffc867);
        if (falling) advance(winter, rate);
        paint(winter, r, (SDL_Rect){0,80,800,288});
        if (mode == 3) {
            ui_text(u, 30, 412, "R   RESET     M   MENU     ESC   EXIT", 3, 0xc3ebee);
        } else {
            if (ui_button(u, 1, (SDL_Rect){28,401,144,46}, "RESET")) plant(winter, seed);
            ui_check(u, 2, (SDL_Rect){186,401,146,46}, "SNOW", &falling);
            ui_text(u, 366, 417, "RATE", 3, 0xc3ebee);
            ui_slider(u, 3, (SDL_Rect){432,414,194,20}, &rate, 18);
            if (ui_button(u, 4, (SDL_Rect){667,401,105,46}, "EXIT")) return 0;
        }
    }
    return 1;
}

int main(int argc, char **argv) {
    int smoke = argc > 1 && !strcmp(argv[1], "--smoke");
    int mode = smoke ? 1 : argc > 1 ? atoi(argv[1]) : 4;
    if (mode < 1 || mode > 4) return 2;
    SDL_SetMainReady();
    if (SDL_Init(SDL_INIT_VIDEO) != 0) { puts(SDL_GetError()); return 1; }
    SDL_Window *window = SDL_CreateWindow("Polar | 1-4 scenes | R reset | Esc exit",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, 800, 480, smoke ? SDL_WINDOW_HIDDEN : 0);
    SDL_Renderer *r = window ? SDL_CreateRenderer(window, -1, SDL_RENDERER_SOFTWARE) : NULL;
    if (!r) { puts(SDL_GetError()); SDL_DestroyWindow(window); SDL_Quit(); return 1; }
    unsigned seed = smoke ? 719u : (unsigned)(time(NULL) ^ SDL_GetPerformanceCounter());
    Winter w;
    plant(&w, seed);
    UI u = {0};
    int running = 1, failed = 0;
    while (running) {
        ui_begin(&u, r);
        SDL_Event e;
        while (SDL_PollEvent(&e)) {
            ui_event(&u, &e);
            if (e.type == SDL_QUIT) running = 0;
            if (e.type != SDL_KEYDOWN) continue;
            SDL_Keycode key = e.key.keysym.sym;
            if (key == SDLK_ESCAPE) running = 0;
            if (key >= SDLK_1 && key <= SDLK_4) mode = key - SDLK_0;
            if (key == SDLK_m) mode = 4;
            if (key == SDLK_r) plant(&w, ++seed);
        }
        if (smoke && mode == 3) for (int i = 0; i < 390; ++i) advance(&w, 8);
        if (!render(&u, &w, mode, seed)) running = 0;
        ui_end(&u);
        if (smoke) {
            char path[40];
            snprintf(path, sizeof path, "build/scene%d.bmp", mode);
            SDL_Surface *s = SDL_CreateRGBSurfaceWithFormat(0,800,480,32,SDL_PIXELFORMAT_ARGB8888);
            if (!s || SDL_RenderReadPixels(r, NULL, SDL_PIXELFORMAT_ARGB8888,
                                            s->pixels, s->pitch) || SDL_SaveBMP(s, path)) {
                puts(SDL_GetError());
                failed = 1;
            }
            SDL_FreeSurface(s);
            if (++mode > 4) running = 0;
        }
        SDL_RenderPresent(r);
        if (!smoke) SDL_Delay(24);
    }
    SDL_DestroyRenderer(r);
    SDL_DestroyWindow(window);
    SDL_Quit();
    return failed;
}
