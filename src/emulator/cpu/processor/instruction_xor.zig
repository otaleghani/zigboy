const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const XOR_A_R8 = @import("../instructions/types.zig").XOR_A_R8;
const XOR_A_IMM8 = @import("../instructions/types.zig").XOR_A_IMM8;

pub fn process_XOR_A_R8(gb: *emulator.EmulatorContext, data: XOR_A_R8) void {
    process_XOR_A(gb, utils.readRegister8(gb, data));
}

pub fn process_XOR_A_IMM8(gb: *emulator.EmulatorContext, data: XOR_A_IMM8) void {
    process_XOR_A(gb, data.immediate_byte);
}

fn process_XOR_A(gb: *emulator.EmulatorContext, value: u8) void {
    const result = gb.registers.af.bytes.a ^ value;
    const zero: u1 = @intFromBool(result == 0);

    gb.registers.af.bytes.a = result;
    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.half_carry = 0;
    gb.registers.af.bytes.f.flags.carry = 0;
    gb.registers.af.bytes.f.flags.subtract = 0;
}
