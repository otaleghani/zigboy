const emulator = @import("../../mod.zig");

pub fn process_CCF(gb: *emulator.EmulatorContext) void {
    gb.registers.af.bytes.f.flags.carry ^= 1;
    gb.registers.af.bytes.f.flags.half_carry = 0;
    gb.registers.af.bytes.f.flags.subtract = 0;
}
