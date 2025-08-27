const bus = @import("../bus.zig");
const cpu = @import("../mod.zig");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const CALL_COND_IMM16 = @import("../instructions/types.zig").CALL_COND_IMM16;
const CALL_IMM16 = @import("../instructions/types.zig").CALL_IMM16;

pub fn process_CALL_IMM16(gb: *emulator.EmulatorContext, data: CALL_IMM16) void {
    process_CALL(gb, data.immediate_word);
}

pub fn process_CALL_COND_IMM16(gb: *emulator.EmulatorContext, data: CALL_COND_IMM16) void {
    if (utils.shouldJump(gb, data.condition)) {
        process_CALL(gb, data.immediate_word);
    }
}

pub fn process_CALL(gb: *emulator.EmulatorContext, address: u16) void {
    gb.registers.sp -= 2;
    bus.writeWord(gb, gb.registers.sp, gb.registers.pc);
    utils.writeProgramCounter(gb, address);
}
