#include "miniui.h"

static void fill(UI *u, SDL_Rect b, Uint32 c) {
    SDL_SetRenderDrawColor(u->renderer, c >> 16, c >> 8, c, 255);
    SDL_RenderFillRect(u->renderer, &b);
}

void ui_begin(UI *u, SDL_Renderer *r) {
    u->renderer = r;
    u->pressed = u->released = 0;
}

void ui_event(UI *u, const SDL_Event *e) {
    if (e->type == SDL_MOUSEMOTION) {
        u->x = e->motion.x;
        u->y = e->motion.y;
    } else if ((e->type == SDL_MOUSEBUTTONDOWN || e->type == SDL_MOUSEBUTTONUP)
               && e->button.button == SDL_BUTTON_LEFT) {
        u->x = e->button.x;
        u->y = e->button.y;
        u->down = e->type == SDL_MOUSEBUTTONDOWN;
        if (u->down) u->pressed = 1; else u->released = 1;
    } else if (e->type == SDL_WINDOWEVENT && e->window.event == SDL_WINDOWEVENT_FOCUS_LOST) {
        u->down = u->pressed = u->active = 0;
    }
}

void ui_end(UI *u) {
    if (!u->down) u->active = 0;
}

void ui_text(UI *u, int x, int y, const char *s, int scale, Uint32 rgb) {
    static const Uint8 letters[][5] = {
        {2,5,7,5,5},{6,5,6,5,6},{3,4,4,4,3},{6,5,5,5,6},{7,4,6,4,7},
        {7,4,6,4,4},{3,4,5,5,3},{5,5,7,5,5},{7,2,2,2,7},{1,1,1,5,2},
        {5,5,6,5,5},{4,4,4,4,7},{5,7,7,5,5},{5,7,7,7,5},{2,5,5,5,2},
        {6,5,6,4,4},{2,5,5,7,3},{6,5,6,5,5},{3,4,2,1,6},{7,2,2,2,2},
        {5,5,5,5,7},{5,5,5,5,2},{5,5,7,7,5},{5,5,2,5,5},{5,5,2,2,2},
        {7,1,2,4,7}
    };
    for (; *s; ++s, x += 4 * scale) {
        if (*s < 'A' || *s > 'Z') continue;
        for (int j = 0; j < 5; ++j)
            for (int i = 0; i < 3; ++i)
                if (letters[*s - 'A'][j] & (4 >> i))
                    fill(u, (SDL_Rect){x + i*scale, y + j*scale, scale, scale}, rgb);
    }
}

static int hover(UI *u, int id, SDL_Rect box) {
    const SDL_Point p = {u->x, u->y};
    int hot = SDL_PointInRect(&p, &box);
    if (hot && u->pressed && !u->active) u->active = id;
    return hot;
}

int ui_button(UI *u, int id, SDL_Rect b, const char *label) {
    int hot = hover(u, id, b);
    fill(u, b, u->active == id ? 0xf3b548 : hot ? 0x62dfce : 0x1d3e51);
    ui_text(u, b.x + 14, b.y + (b.h - 15) / 2, label, 3,
            hot || u->active == id ? 0x0b1930 : 0xc3ebee);
    return hot && u->active == id && u->released;
}

void ui_check(UI *u, int id, SDL_Rect b, const char *name, int *on) {
    if (ui_button(u, id, b, name)) *on = !*on;
    fill(u, (SDL_Rect){b.x + b.w - 30, b.y + b.h/2 - 8, 16, 16}, *on ? 0xf8c34a : 0x101e30);
}

void ui_slider(UI *u, int id, SDL_Rect b, int *value, int max) {
    if (b.w < 2 || max < 1) return;
    hover(u, id, b);
    if (u->active == id)
        *value = SDL_clamp(u->x - b.x, 0, b.w - 1) * max / (b.w - 1);
    *value = SDL_clamp(*value, 0, max);
    int w = *value * (b.w - 1) / max;
    fill(u, b, 0x19354a);
    fill(u, (SDL_Rect){b.x, b.y, w, b.h}, 0x4abcb1);
    fill(u, (SDL_Rect){b.x + w - 4, b.y - 3, 8, b.h+6}, 0xffd57b);
}
