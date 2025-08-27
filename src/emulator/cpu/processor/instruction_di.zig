const emulator = @import("../../mod.zig");

pub fn process_DI(gb: *emulator.EmulatorContext) void {
    gb.enable_interrupts_master = false;
}
