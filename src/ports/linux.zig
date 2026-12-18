//! Minimal SDL2 video boundary. Loading by SONAME avoids a build-time SDL SDK.
const std = @import("std");
const host = @import("host.zig");
const Handle = *anyopaque;
const Key = extern struct { kind: u32, timestamp: u32, window: u32, state: u8, repeat: u8, padding: u16, scancode: i32 };
const Mouse = extern struct { kind: u32, timestamp: u32, window: u32, which: u32, button: u8, state: u8, clicks: u8, pad: u8, x: i32, y: i32 };
const Event = extern union { kind: u32, key: Key, mouse: Mouse, space: [7]u64 };
comptime {
    if (@sizeOf(Event) != 56 or @offsetOf(Key, "scancode") != 16 or @offsetOf(Mouse, "x") != 20)
        @compileError("Unexpected SDL2 event layout");
}
const SDL = struct {
    Init: *const fn (u32) callconv(.C) i32,
    Quit: *const fn () callconv(.C) void,
    CreateWindow: *const fn ([*:0]const u8, i32, i32, i32, i32, u32) callconv(.C) ?Handle,
    DestroyWindow: *const fn (Handle) callconv(.C) void,
    CreateRenderer: *const fn (Handle, i32, u32) callconv(.C) ?Handle,
    DestroyRenderer: *const fn (Handle) callconv(.C) void,
    RenderSetLogicalSize: *const fn (Handle, i32, i32) callconv(.C) i32,
    CreateTexture: *const fn (Handle, u32, i32, i32, i32) callconv(.C) ?Handle,
    DestroyTexture: *const fn (Handle) callconv(.C) void,
    UpdateTexture: *const fn (Handle, ?Handle, *const anyopaque, i32) callconv(.C) i32,
    RenderClear: *const fn (Handle) callconv(.C) i32,
    RenderCopy: *const fn (Handle, Handle, ?Handle, ?Handle) callconv(.C) i32,
    RenderPresent: *const fn (Handle) callconv(.C) void,
    GetTicks: *const fn () callconv(.C) u32,
    PollEvent: *const fn (*Event) callconv(.C) i32,
    Delay: *const fn (u32) callconv(.C) void,
    fn load(lib: *std.DynLib) !SDL {
        var s: SDL = undefined;
        inline for (std.meta.fields(SDL)) |f|
            @field(s, f.name) = lib.lookup(f.type, "SDL_" ++ f.name) orelse return error.MissingSDL2Symbol;
        return s;
    }
};

pub fn run(smoke: bool) !void {
    var lib = std.DynLib.open("libSDL2-2.0.so.0") catch return error.InstallSDL2Runtime;
    defer lib.close();
    const s = try SDL.load(&lib);
    if (s.Init(0x20) != 0) return error.VideoInit;
    defer s.Quit();
    const center = 0x2fff0000;
    const win = s.CreateWindow("ЭХО-3", center, center, host.width * 2, host.height * 2, 0x24) orelse return error.Window;
    defer s.DestroyWindow(win);
    const ren = s.CreateRenderer(win, -1, 0) orelse return error.Renderer;
    defer s.DestroyRenderer(ren);
    if (s.RenderSetLogicalSize(ren, host.width, host.height) != 0) return error.LogicalSize;
    const tex = s.CreateTexture(ren, 0x16362004, 1, host.width, host.height) orelse return error.Texture;
    defer s.DestroyTexture(tex);
    var ev: Event = undefined;
    while (true) {
        while (s.PollEvent(&ev) != 0) switch (ev.kind) {
            0x100 => return,
            0x300 => if (ev.key.repeat == 0) {
                const code = ev.key.scancode;
                host.key(switch (code) {
                    41 => return,
                    40, 88 => 13,
                    42 => 8,
                    44 => ' ',
                    56, 58 => '?',
                    79 => 'D',
                    80 => 'A',
                    81 => 'S',
                    82 => 'W',
                    4...29 => @intCast('A' + code - 4),
                    else => continue,
                });
            },
            0x401 => if (ev.mouse.button == 1) {
                host.click(ev.mouse.x, ev.mouse.y);
            },
            else => {},
        };
        host.paint(s.GetTicks());
        if (s.UpdateTexture(tex, null, &host.frame.pixels, host.width * 4) != 0 or
            s.RenderClear(ren) != 0 or s.RenderCopy(ren, tex, null, null) != 0) return error.Draw;
        s.RenderPresent(ren);
        if (smoke) return;
        s.Delay(33);
    }
}
