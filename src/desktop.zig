const std = @import("std");
const builtin = @import("builtin");
const host = @import("ports/host.zig");
const driver = switch (builtin.os.tag) {
    .linux => @import("ports/linux.zig"),
    .windows => @import("ports/windows.zig"),
    else => @compileError("Choose Linux or Windows, or build the Web target"),
};
pub fn main() !void {
    const allocator = std.heap.page_allocator;
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    if (args.len == 2 and std.mem.eql(u8, args[1], "--check")) return @import("check.zig").main();
    try host.start();
    try driver.run(args.len == 2 and std.mem.eql(u8, args[1], "--smoke"));
}
