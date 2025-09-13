const std = @import("std");

fn lazyPathFrom(b: *std.Build, p: []const u8) std.Build.LazyPath {
    if (std.fs.path.isAbsolute(p)) {
        return .{ .cwd_relative = p };
    } else {
        return b.path(p);
    }
}

pub fn build(b: *std.Build) void {
    const env = std.process.getEnvMap(b.allocator) catch unreachable;
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "blitforge",
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    // SDL2 include/lib paths may need to be specified on Windows.
    const sdl2_include = b.option([]const u8, "sdl2-include", "Path to SDL2 include dir (optional)");
    const sdl2_lib = b.option([]const u8, "sdl2-lib", "Path to SDL2 lib dir (optional)");
    const env_inc = env.get("SDL2_INCLUDE_DIR");
    const env_lib = env.get("SDL2_LIB_DIR");

    // Define SDL_MAIN_HANDLED to use our own main.
    exe.root_module.addCMacro("SDL_MAIN_HANDLED", "1");

    // Link SDL2 system library; set include/lib paths if provided.
    if (sdl2_include) |inc| {
        exe.addIncludePath(lazyPathFrom(b, inc));
    } else if (env_inc) |e| {
        exe.addIncludePath(lazyPathFrom(b, e));
    }
    if (sdl2_lib) |lib| {
        exe.addLibraryPath(lazyPathFrom(b, lib));
    } else if (env_lib) |e| {
        exe.addLibraryPath(lazyPathFrom(b, e));
    }
    exe.linkSystemLibrary("SDL2");

    // On Linux/Pi we may also need extra libs depending on SDL build.
    exe.linkSystemLibrary("c");

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| run_cmd.addArgs(args);
    b.step("run", "Run BlitForge OS editor").dependOn(&run_cmd.step);
}
