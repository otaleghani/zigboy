const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const INC_R16 = @import("../instructions/types.zig").INC_R16;
const INC_R8 = @import("../instructions/types.zig").INC_R8;

pub fn process_INC_R16(gb: *emulator.EmulatorContext, data: INC_R16) void {
    const value = utils.readRegister16(gb, data);
    utils.writeRegister16(gb, data, value +% 1);
}

pub fn process_INC_R8(gb: *emulator.EmulatorContext, data: INC_R8) void {
    const value = utils.readRegister8(gb, data);
    const result = value +% 1;
    _, const half_carry = @addWithOverflow(@as(u4, @truncate(value)), 1);
    const zero: u1 = @intFromBool(result == 0);

    utils.writeRegister8(gb, data, result);
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.subtract = 0;
}
