//! Minimal ELF/Linux entry point for i386 environments without 32-bit libc.
//! Its only system calls are write(1,...) and exit. It runs the real cartridge.
const std = @import("std");
const linux = std.os.linux;
pub export fn _start() callconv(.Naked) noreturn {
    asm volatile (
        \\ andl $-16, %esp
        \\ call replay
    );
}
export fn replay() callconv(.C) noreturn {
    const hash = @import("check.zig").run() catch linux.exit(2);
    var buf: [48]u8 = undefined;
    const line = std.fmt.bufPrint(&buf, "ECHO-3  ptr={d}  hash={x:0>8}\n", .{ @bitSizeOf(usize), hash }) catch linux.exit(3);
    if (linux.write(1, line.ptr, line.len) != line.len) linux.exit(4);
    linux.exit(0);
}
