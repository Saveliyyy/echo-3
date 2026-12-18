//! Native Win32 port. The only drawing operation is a single GDI bitmap transfer.
const std = @import("std");
const host = @import("host.zig");
const win = std.os.windows;
const WINAPI = win.WINAPI;
const Handle = *anyopaque;
const Text = [*:0]const u16;
const wide = std.unicode.utf8ToUtf16LeStringLiteral;
const Rect = extern struct { left: i32, top: i32, right: i32, bottom: i32 };
const Msg = extern struct { hwnd: ?Handle, id: u32, w: usize, l: isize, time: u32, x: i32, y: i32, private: u32 };
const WndClass = extern struct {
    style: u32 = 3,
    proc: *const fn (Handle, u32, usize, isize) callconv(WINAPI) isize,
    class_extra: i32 = 0,
    win_extra: i32 = 0,
    instance: Handle,
    icon: ?Handle = null,
    cursor: ?Handle,
    brush: ?Handle = null,
    menu: ?Text = null,
    name: Text,
};
const Bitmap = extern struct {
    size: u32 = 40,
    width: i32 = host.width,
    height: i32 = -host.height,
    planes: u16 = 1,
    depth: u16 = 32,
    compression: u32 = 0,
    bytes: u32 = 0,
    xppm: i32 = 0,
    yppm: i32 = 0,
    colors: u32 = 0,
    used: u32 = 0,
    palette: u32 = 0,
};
extern "user32" fn RegisterClassW(*const WndClass) callconv(WINAPI) u16;
extern "user32" fn LoadCursorW(?Handle, usize) callconv(WINAPI) ?Handle;
extern "user32" fn CreateWindowExW(u32, Text, Text, u32, i32, i32, i32, i32, ?Handle, ?Handle, Handle, ?Handle) callconv(WINAPI) ?Handle;
extern "user32" fn DefWindowProcW(Handle, u32, usize, isize) callconv(WINAPI) isize;
extern "user32" fn PostQuitMessage(i32) callconv(WINAPI) void;
extern "user32" fn DestroyWindow(Handle) callconv(WINAPI) i32;
extern "user32" fn AdjustWindowRect(*Rect, u32, i32) callconv(WINAPI) i32;
extern "user32" fn GetSystemMetrics(i32) callconv(WINAPI) i32;
extern "user32" fn GetDC(Handle) callconv(WINAPI) ?Handle;
extern "user32" fn ReleaseDC(Handle, Handle) callconv(WINAPI) i32;
extern "user32" fn PeekMessageW(*Msg, ?Handle, u32, u32, u32) callconv(WINAPI) i32;
extern "user32" fn DispatchMessageW(*const Msg) callconv(WINAPI) isize;
extern "gdi32" fn StretchDIBits(Handle, i32, i32, i32, i32, i32, i32, i32, i32, *const anyopaque, *const Bitmap, u32, u32) callconv(WINAPI) i32;

var scale: i32 = 2;
fn windowProc(hwnd: Handle, id: u32, w: usize, l: isize) callconv(WINAPI) isize {
    switch (id) {
        2 => PostQuitMessage(0), // WM_DESTROY
        0x100 => { // WM_KEYDOWN. Bit 30 suppresses OS auto-repeat.
            if (l & (1 << 30) != 0) return 0;
            if (w == 27) {
                _ = DestroyWindow(hwnd);
                return 0;
            }
            host.key(switch (w) {
                37 => 'A',
                38 => 'W',
                39 => 'D',
                40 => 'S',
                112, 191 => '?',
                else => @truncate(w),
            });
        },
        0x201 => { // WM_LBUTTONDOWN, client coordinates.
            const x: i16 = @truncate(l);
            const y: i16 = @truncate(l >> 16);
            host.click(@divTrunc(x, scale), @divTrunc(y, scale));
        },
        else => return DefWindowProcW(hwnd, id, w, l),
    }
    return 0;
}

pub fn run(smoke: bool) !void {
    const app = win.kernel32.GetModuleHandleW(null) orelse return error.Module;
    const class = WndClass{ .proc = windowProc, .instance = app, .cursor = LoadCursorW(null, 32512), .name = wide("Echo3Window") };
    if (RegisterClassW(&class) == 0) return error.Register;
    if (GetSystemMetrics(0) < 1060 or GetSystemMetrics(1) < 735) scale = 1;
    const width = host.width * scale;
    const height = host.height * scale;
    const style = 0x10ca0000; // visible, caption, system menu, minimize
    var bounds = Rect{ .left = 0, .top = 0, .right = width, .bottom = height };
    if (AdjustWindowRect(&bounds, style, 0) == 0) return error.Adjust;
    const win_w = bounds.right - bounds.left;
    const win_h = bounds.bottom - bounds.top;
    const window = CreateWindowExW(0, class.name, wide("ЭХО-3  /  Подлёдная связь"), style, @divTrunc(GetSystemMetrics(0) - win_w, 2), @divTrunc(GetSystemMetrics(1) - win_h, 2), win_w, win_h, null, null, app, null) orelse return error.Window;
    var msg: Msg = undefined;
    var clock = try std.time.Timer.start();
    while (true) {
        while (PeekMessageW(&msg, null, 0, 0, 1) != 0) {
            if (msg.id == 0x12) return;
            _ = DispatchMessageW(&msg);
        }
        const dc = GetDC(window) orelse return error.DrawingContext;
        host.paint(clock.read() / std.time.ns_per_ms);
        const lines = StretchDIBits(dc, 0, 0, width, height, 0, 0, host.width, host.height, &host.frame.pixels, &Bitmap{}, 0, 0x00cc0020);
        _ = ReleaseDC(window, dc);
        if (lines == 0 or lines == -1) return error.Draw;
        if (smoke) {
            _ = DestroyWindow(window);
            return;
        }
        std.time.sleep(33 * std.time.ns_per_ms);
    }
}
