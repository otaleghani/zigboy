const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const JR_IMM8 = @import("../instructions/types.zig").JR_IMM8;
const JR_COND_IMM8 = @import("../instructions/types.zig").JR_COND_IMM8;

pub fn process_JR_IMM8(gb: *emulator.EmulatorContext, data: JR_IMM8) void {
    const address = gb.registers.pc +% @as(u16, @bitCast(@as(i16, data.immediate_byte)));
    utils.writeProgramCounter(gb, address);
}

pub fn process_JR_COND_IMM8(gb: *emulator.EmulatorContext, data: JR_COND_IMM8) void {
    if (utils.shouldJump(gb, data.condition)) {
        process_JR_IMM8(gb, .{ .immediate_byte = data.offset });
    }
}
