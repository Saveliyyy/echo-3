#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <lua.h>
#include <lualib.h>
#include <lauxlib.h>
#include <stdio.h>
#include <string.h>

static int rect(lua_State *L) {
    SDL_Renderer *r = lua_touserdata(L, lua_upvalueindex(1));
    SDL_Rect b = {0};
    b.x = (int)luaL_checkinteger(L, 1);
    b.y = (int)luaL_checkinteger(L, 2);
    b.w = (int)luaL_checkinteger(L, 3);
    b.h = (int)luaL_checkinteger(L, 4);
    Uint32 rgb = (Uint32)luaL_checkinteger(L, 5);
    SDL_SetRenderDrawColor(r, rgb >> 16, rgb >> 8, rgb, 255);
    if (SDL_RenderFillRect(r, &b)) return luaL_error(L, "%s", SDL_GetError());
    return 0;
}

static int play(lua_State *L, SDL_Renderer *r, const char *path, int test) {
    luaL_openlibs(L);
    lua_pushlightuserdata(L, r);
    lua_pushcclosure(L, rect, 1);
    lua_setglobal(L, "rect");
    if (luaL_dofile(L, path)) return 1;
    int left = 0, right = 0;
    for (unsigned frame = 0;; ++frame) {
        int reset = 0;
        SDL_Event e;
        while (SDL_PollEvent(&e)) {
            if (e.type == SDL_QUIT) return 0;
            if (e.type == SDL_WINDOWEVENT && e.window.event == SDL_WINDOWEVENT_FOCUS_LOST)
                left = right = 0;
            if (e.type != SDL_KEYDOWN && e.type != SDL_KEYUP) continue;
            int down = e.type == SDL_KEYDOWN;
            switch (e.key.keysym.sym) {
                case SDLK_ESCAPE: return 0;
                case SDLK_LEFT: left = down; break;
                case SDLK_RIGHT: right = down; break;
                case SDLK_r: reset = down; break;
                default: break;
            }
        }
        lua_getglobal(L, "frame");
        lua_pushinteger(L, test ? (frame < 10 ? -1 : 0) : right-left);
        lua_pushboolean(L, reset);
        if (lua_pcall(L, 2, 0, 0)) return 1;
        if (test && frame == 15) {
            SDL_Surface *s = SDL_CreateRGBSurfaceWithFormat(0,320,192,32,SDL_PIXELFORMAT_ARGB8888);
            int err = !s || SDL_RenderReadPixels(r, NULL, SDL_PIXELFORMAT_ARGB8888,
                              s->pixels, s->pitch) || SDL_SaveBMP(s, "build/frame.bmp");
            SDL_FreeSurface(s);
            if (err) { lua_pushstring(L, SDL_GetError()); return 1; }
            lua_getglobal(L, "check");
            return lua_pcall(L, 0, 0, 0) != LUA_OK;
        }
        SDL_RenderPresent(r);
        SDL_Delay(test ? 0 : 16);
    }
}

int main(int argc, char **argv) {
    if (argc < 2) { puts("Usage: engine SCRIPT [--smoke]"); return 2; }
    int test = argc == 3 && !strcmp(argv[2], "--smoke");
    SDL_SetMainReady();
    if (SDL_Init(SDL_INIT_VIDEO)) { puts(SDL_GetError()); return 1; }
    int scale = test ? 1 : 3;
    SDL_Window *w = SDL_CreateWindow("Beacon | arrows: move | R: restart | Esc: quit",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, 320*scale, 192*scale, test ? SDL_WINDOW_HIDDEN : 0);
    SDL_Renderer *r = w ? SDL_CreateRenderer(w, -1, SDL_RENDERER_SOFTWARE) : NULL;
    lua_State *L = luaL_newstate();
    int status = 1;
    if (L && r && SDL_RenderSetLogicalSize(r, 320, 192) == 0) {
        status = play(L, r, argv[1], test);
        if (status) fprintf(stderr, "%s\n", lua_tostring(L, -1));
    } else fprintf(stderr, "initialization failed: %s\n", SDL_GetError());
    if (L) lua_close(L);
    SDL_DestroyRenderer(r);
    SDL_DestroyWindow(w);
    SDL_Quit();
    return status;
}
