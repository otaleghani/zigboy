const bus = @import("../bus.zig");
const cpu = @import("../mod.zig");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const JP_IMM16 = @import("../instructions/types.zig").JP_IMM16;
const JP_COND_IMM16 = @import("../instructions/types.zig").JP_COND_IMM16;

pub fn process_JP_IMM16(gb: *emulator.EmulatorContext, data: JP_IMM16) void {
    utils.writeProgramCounter(gb, data.immediate_word);
}

pub fn process_JP_COND_IMM16(gb: *emulator.EmulatorContext, data: JP_COND_IMM16) void {
    if (utils.shouldJump(gb, data.condition)) {
        process_JP_IMM16(gb, .{ .immediate_word = data.immediate_word });
    }
}

pub fn process_JP_HL(gb: *emulator.EmulatorContext) void {
    gb.registers.pc = gb.registers.hl.pair;
}
