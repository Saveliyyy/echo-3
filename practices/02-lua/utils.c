#include "calc.h"
#include <dirent.h>
#include <errno.h>
#include <inttypes.h>
#include <stdio.h>
#include <string.h>
#include <lua.h>
#include <lauxlib.h>

static int next_number(lua_State *L) {
    lua_Integer seed = luaL_optinteger(L, 1, lua_tointeger(L, lua_upvalueindex(1)));
    luaL_argcheck(L, seed > 0 && seed <= UINT32_MAX, 1, "seed outside 1..2^32-1");
    lua_pushinteger(L, rnd((uint32_t)seed));
    lua_copy(L, -1, lua_upvalueindex(1));
    return 1;
}

static int hex_string(lua_State *L) {
    lua_Integer n = luaL_checkinteger(L, 1);
    uint64_t magnitude = n < 0 ? 0 - (uint64_t)n : (uint64_t)n;
    char text[24];
    snprintf(text, sizeof text, "%s0x%" PRIx64, n < 0 ? "-" : "", magnitude);
    lua_pushstring(L, text);
    return 1;
}

/* Lua-managed scratch memory also survives luaL_error's non-local exit. */
static double *sequence(lua_State *L, size_t *n) {
    luaL_checktype(L, 1, LUA_TTABLE);
    *n = lua_rawlen(L, 1);
    luaL_argcheck(L, *n <= SIZE_MAX / sizeof(double), 1, "sequence too long");
    double *v = lua_newuserdatauv(L, *n * sizeof *v, 0);
    for (size_t i = 0; i < *n; ++i) {
        lua_rawgeti(L, 1, (lua_Integer)i + 1);
        v[i] = luaL_checknumber(L, -1);
        lua_pop(L, 1);
    }
    return v;
}

static int add_all(lua_State *L) {
    double start = luaL_optnumber(L, 2, 0);
    size_t n;
    double *v = sequence(L, &n);
    lua_pushnumber(L, sum(v, n, start));
    return 1;
}

static int invroot(lua_State *L) {
    const float y = rsqrt((float)luaL_checknumber(L, 1));
    luaL_argcheck(L, y > 0, 1, "expected positive finite float");
    lua_pushnumber(L, y);
    return 1;
}

static int filtered(lua_State *L) {
    double alpha = luaL_checknumber(L, 2);
    size_t n;
    double *v = sequence(L, &n);
    luaL_argcheck(L, smooth(v, n, alpha), 2, "alpha must be in [0,1]");
    lua_newtable(L);
    for (size_t i = 0; i < n; ++i) {
        lua_pushnumber(L, v[i]);
        lua_rawseti(L, -2, (lua_Integer)i + 1);
    }
    return 1;
}

static void release(DIR **handle) {
    if (*handle) { closedir(*handle); *handle = NULL; }
}

static int close_dir(lua_State *L) {
    release(luaL_checkudata(L, 1, "utils.dir"));
    return 0;
}

static int next_file(lua_State *L) {
    DIR **dir = lua_touserdata(L, lua_upvalueindex(1));
    while (*dir) {
        errno = 0;
        const struct dirent *entry = readdir(*dir);
        if (!entry) {
            int error = errno;
            release(dir);
            if (error) return luaL_error(L, "%s", strerror(error));
            return 0;
        }
        if (!strcmp(entry->d_name, ".") || !strcmp(entry->d_name, "..")) continue;
        lua_pushstring(L, entry->d_name);
        return 1;
    }
    return 0;
}

static int files(lua_State *L) {
    const char *path = luaL_checkstring(L, 1);
    DIR **dir = lua_newuserdatauv(L, sizeof *dir, 0);
    *dir = NULL;
    luaL_setmetatable(L, "utils.dir");
    *dir = opendir(path);
    if (!*dir) return luaL_error(L, "%s: %s", path, strerror(errno));
    lua_pushvalue(L, -1);
    lua_pushcclosure(L, next_file, 1);
    lua_pushnil(L);
    lua_pushnil(L);
    lua_pushvalue(L, -4);  /* fourth return is the closing value for Lua 5.4 for */
    return 4;
}

int luaopen_utils(lua_State *L) {
    static const luaL_Reg api[] = {
        {"hex", hex_string}, {"sum", add_all}, {"files", files},
        {"rsqrt", invroot}, {"smooth", filtered}, {NULL, NULL}
    };
    luaL_newmetatable(L, "utils.dir");
    lua_pushcfunction(L, close_dir); lua_setfield(L, -2, "__gc");
    lua_pushcfunction(L, close_dir); lua_setfield(L, -2, "__close");
    lua_pop(L, 1);
    luaL_newlib(L, api);
    lua_pushinteger(L, 1);
    lua_pushcclosure(L, next_number, 1);
    lua_setfield(L, -2, "rnd");
    return 1;
}
