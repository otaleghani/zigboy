const std = @import("std");
const emulator = @import("../../mod.zig");

pub fn process_HALT(gb: *emulator.EmulatorContext) void {
    std.debug.assert(gb.enable_interrupts_master);
    gb.is_halted = true;
}
