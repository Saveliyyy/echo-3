#ifndef MINIUI_H
#define MINIUI_H
#include <SDL.h>
/* Only the captured id persists. Geometry and labels belong to the caller. */
typedef struct {
    SDL_Renderer *renderer;
    int x, y, down, pressed, released, active;
} UI;
void ui_begin(UI *u, SDL_Renderer *r);
void ui_event(UI *u, const SDL_Event *e);
void ui_end(UI *u);
void ui_text(UI *u, int x, int y, const char *s, int scale, Uint32 rgb);
int ui_button(UI *u, int id, SDL_Rect box, const char *label);
void ui_check(UI *u, int id, SDL_Rect box, const char *name, int *on);
void ui_slider(UI *u, int id, SDL_Rect box, int *value, int max);
#endif
