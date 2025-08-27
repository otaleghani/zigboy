const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");

pub fn process_RRA(gb: *emulator.EmulatorContext) void {
    const carry: u1 = @truncate(gb.registers.af.bytes.a & 1);
    gb.registers.af.bytes.a = gb.registers.af.bytes.a >> 1 | (@as(u8, gb.registers.af.bytes.f.flags.carry) << 7);

    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.half_carry = 0;
    gb.registers.af.bytes.f.flags.zero = 0;
}
