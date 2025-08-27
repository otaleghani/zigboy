const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const options = b.addOptions();
    const enable_cpu_debug = b.option(bool, "enable_cpu_debug", "Enables CPU debugging") orelse false;
    options.addOption(bool, "enable_cpu_debug", enable_cpu_debug);
    const enable_cpu_debug_gbd = b.option(bool, "enable_cpu_debug_gbd", "Enables Gameboy Doctor compatible CPU debugging") orelse false;
    options.addOption(bool, "enable_cpu_debug_gbd", enable_cpu_debug_gbd);
    const enable_apu = b.option(bool, "enable_apu", "Enables APU (broken)") orelse false;
    options.addOption(bool, "enable_apu", enable_apu);

    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{
        .name = "zigboy",
        .root_module = exe_mod,
    });

    exe.root_module.addOptions("config", options);

    const sdl_dep = b.dependency("sdl", .{
        .target = target,
        .optimize = optimize,
    });
    const sdl_lib = sdl_dep.artifact("SDL3");

    exe.linkLibrary(sdl_lib);

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);

    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    const exe_unit_tests = b.addTest(.{
        .root_module = exe_mod,
    });

    const run_exe_unit_tests = b.addRunArtifact(exe_unit_tests);

    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_exe_unit_tests.step);
}
