const emulator = @import("../../mod.zig");

pub fn process_EI(gb: *emulator.EmulatorContext) void {
    // TODO: Make it next switch in the next operation
    gb.enable_interrupts_master = true;
}
