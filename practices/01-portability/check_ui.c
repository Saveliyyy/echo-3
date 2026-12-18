#define SDL_MAIN_HANDLED
#include "miniui.h"
#include <assert.h>

static void click(UI *u, Uint32 type, int x) {
    SDL_Event e = {0};
    e.type = type;
    e.button.button = SDL_BUTTON_LEFT;
    e.button.x = x;
    e.button.y = 25;
    ui_event(u, &e);
}

int main(void) {
    SDL_SetMainReady();
    assert(SDL_Init(0) == 0);
    SDL_Surface *surface = SDL_CreateRGBSurfaceWithFormat(0,240,64,32,SDL_PIXELFORMAT_ARGB8888);
    assert(surface);
    SDL_Renderer *renderer = SDL_CreateSoftwareRenderer(surface);
    assert(renderer);
    UI u = {0};
    SDL_Rect box = {10, 5, 120, 40};
    ui_begin(&u, renderer);
    click(&u, SDL_MOUSEBUTTONDOWN, 40);
    assert(!ui_button(&u, 1, box, "PUSH") && u.active == 1);
    ui_end(&u);
    ui_begin(&u, renderer);
    click(&u, SDL_MOUSEBUTTONUP, 170);
    assert(!ui_button(&u, 1, box, "PUSH"));
    ui_end(&u);
    assert(!u.active);

    int enabled = 0;
    ui_begin(&u, renderer);
    click(&u, SDL_MOUSEBUTTONDOWN, 30);
    click(&u, SDL_MOUSEBUTTONUP, 30);
    ui_check(&u, 2, box, "SNOW", &enabled);
    ui_end(&u);
    assert(enabled && !u.active);

    int rate = 0;
    ui_begin(&u, renderer);
    click(&u, SDL_MOUSEBUTTONDOWN, 70);
    ui_slider(&u, 3, box, &rate, 10);
    ui_end(&u);
    assert(rate == 5 && u.active == 3);
    ui_begin(&u, renderer);
    click(&u, SDL_MOUSEBUTTONUP, 200);
    ui_slider(&u, 3, box, &rate, 10);
    ui_end(&u);
    assert(rate == 10 && !u.active);
    SDL_DestroyRenderer(renderer);
    SDL_FreeSurface(surface);
    SDL_Quit();
    return 0;
}
