//! Host tool. Keep the web cartridge runnable from file:// with no fetch().
const std = @import("std");
pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const alloc = arena.allocator();
    const args = try std.process.argsAlloc(alloc);
    if (args.len != 4) return error.ExpectedTemplateWasmOutput;
    const dir = std.fs.cwd();
    const template = try dir.readFileAlloc(alloc, args[1], 1 << 20);
    const wasm = try dir.readFileAlloc(alloc, args[2], 16 << 20);
    const encoder = std.base64.standard.Encoder;
    const storage = try alloc.alloc(u8, encoder.calcSize(wasm.len));
    const marker = "__ECHO_WASM__";
    const i = std.mem.indexOf(u8, template, marker) orelse return error.MissingMarker;
    const file = try dir.createFile(args[3], .{});
    defer file.close();
    try file.writeAll(template[0..i]);
    try file.writeAll(encoder.encode(storage, wasm));
    try file.writeAll(template[i + marker.len ..]);
}
