const emulator = @import("../../mod.zig");

pub fn process_CPL(gb: *emulator.EmulatorContext) void {
    gb.registers.af.bytes.a = ~gb.registers.af.bytes.a;
    gb.registers.af.bytes.f.flags.half_carry = 1;
    gb.registers.af.bytes.f.flags.subtract = 1;
}
