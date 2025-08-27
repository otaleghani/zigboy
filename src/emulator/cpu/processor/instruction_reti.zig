const emulator = @import("../../mod.zig");
const process_RET = @import("instruction_ret.zig").process_RET;

pub fn process_RETI(gb: *emulator.EmulatorContext) void {
    process_RET(gb);
    gb.enable_interrupts_master = true;
}
