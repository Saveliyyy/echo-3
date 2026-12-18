#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

int luaopen_utils(lua_State *L);

static int discriminant(lua_State *L) {
    /* a b c -> a b c b² -> a b c b² 4ac -> a b c D */
    for (int i = 1; i <= 3; ++i) luaL_checknumber(L, i);
    lua_pushvalue(L, 2); lua_pushvalue(L, 2);
    lua_arith(L, LUA_OPMUL);
    lua_pushinteger(L, 4); lua_pushvalue(L, 1);
    lua_arith(L, LUA_OPMUL);
    lua_pushvalue(L, 3); lua_arith(L, LUA_OPMUL);
    lua_arith(L, LUA_OPSUB);
    return 1;
}

int main(int argc, char **argv) {
    lua_State *L = luaL_newstate();
    if (!L) return 1;
    luaL_openlibs(L);
    luaL_requiref(L, "utils", luaopen_utils, 1);
    const char *globals[] = {"rnd", "hex", "sum", "files", NULL};
    for (int i = 0; globals[i]; ++i) {
        lua_getfield(L, -1, globals[i]);
        lua_setglobal(L, globals[i]);
    }
    lua_pop(L, 1);
    lua_register(L, "discriminant", discriminant);
    int status;
    if (argc == 1) {
        status = luaL_dostring(L, "print('Hello from ' .. _VERSION)");
    } else if (argc == 5 && !strcmp(argv[1], "-d")) {
        lua_getglobal(L, "discriminant");
        for (int i = 2; i < 5; ++i) lua_pushstring(L, argv[i]);
        status = lua_pcall(L, 3, 1, 0);
        if (status == LUA_OK) printf("D = %.12g\n", lua_tonumber(L, -1));
    } else if (argc == 2) {
        status = luaL_dofile(L, argv[1]);
    } else {
        fputs("Usage: host [script.lua | -d a b c]\n", stderr);
        lua_close(L);
        return 2;
    }
    if (status != LUA_OK) fprintf(stderr, "%s\n", lua_tostring(L, -1));
    lua_close(L);
    return status != LUA_OK;
}
