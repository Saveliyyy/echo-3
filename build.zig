const std = @import("std");

fn desktop(b: *std.Build, name: []const u8, arch: std.Target.Cpu.Arch, os: std.Target.Os.Tag, mode: std.builtin.OptimizeMode) void {
    const exe = b.addExecutable(.{
        .name = name,
        .root_source_file = b.path("src/desktop.zig"),
        .target = b.resolveTargetQuery(.{ .cpu_arch = arch, .os_tag = os, .abi = .gnu }),
        .optimize = mode,
    });
    if (os == .windows) {
        exe.subsystem = .Windows;
        exe.linkSystemLibrary("user32");
        exe.linkSystemLibrary("gdi32");
    } else {
        exe.linkLibC();
    }
    const install = b.addInstallArtifact(exe, .{});
    b.getInstallStep().dependOn(&install.step);
    b.step(name, "Build this desktop port").dependOn(&install.step);
}

pub fn build(b: *std.Build) void {
    const mode = b.option(std.builtin.OptimizeMode, "optimize", "Desktop and web optimization") orelse .ReleaseSmall;
    desktop(b, "echo-3", .x86_64, .windows, mode);
    desktop(b, "echo-linux64", .x86_64, .linux, mode);
    desktop(b, "echo-linux32", .x86, .linux, mode);

    const wasm = b.addExecutable(.{
        .name = "echo",
        .root_source_file = b.path("src/web.zig"),
        .target = b.resolveTargetQuery(.{ .cpu_arch = .wasm32, .os_tag = .freestanding }),
        .optimize = mode,
    });
    wasm.entry = .disabled;
    wasm.rdynamic = true;
    const packer = b.addExecutable(.{
        .name = "pack",
        .root_source_file = b.path("tools/pack.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseSafe,
    });
    const pack = b.addRunArtifact(packer);
    pack.addFileArg(b.path("web/index.html"));
    pack.addArtifactArg(wasm);
    const html = pack.addOutputFileArg("Echo-3.html");
    const web = b.step("web", "Build the offline HTML and the raw wasm module");
    web.dependOn(&b.addInstallFile(html, "web/Echo-3.html").step);
    web.dependOn(&b.addInstallArtifact(wasm, .{}).step);
    b.getInstallStep().dependOn(web);

    const probe = b.addExecutable(.{
        .name = "check-i386",
        .root_source_file = b.path("src/check32.zig"),
        .target = b.resolveTargetQuery(.{ .cpu_arch = .x86, .os_tag = .linux, .abi = .musl }),
        .optimize = .ReleaseSmall,
    });
    b.installArtifact(probe);
    const tests = b.addTest(.{ .root_source_file = b.path("src/tests.zig"), .target = b.graph.host, .optimize = .Debug });
    const run = b.addRunArtifact(tests);
    b.step("test", "Run native tests with safety checks on").dependOn(&run.step);
}
