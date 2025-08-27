const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");

pub fn process_DAA(gb: *emulator.EmulatorContext) void {
    if (gb.registers.af.bytes.f.flags.subtract == 1) {
        if (gb.registers.af.bytes.f.flags.half_carry == 1) {
            gb.registers.af.bytes.a +%= 0xFA;
        }
        if (gb.registers.af.bytes.f.flags.carry == 1) {
            gb.registers.af.bytes.a +%= 0xA0;
        }
    } else {
        var a: i16 = gb.registers.af.bytes.a;
        if ((gb.registers.af.bytes.a & 0xF) > 0x9 or gb.registers.af.bytes.f.flags.half_carry == 1) {
            a += 0x6;
        }
        if ((a & 0x1F0) > 0x90 or gb.registers.af.bytes.f.flags.carry == 1) {
            a += 0x60;
            gb.registers.af.bytes.f.flags.carry = 1;
        } else {
            gb.registers.af.bytes.f.flags.carry = 0;
        }
        gb.registers.af.bytes.a = @intCast(a & 0xff);
    }

    gb.registers.af.bytes.f.flags.half_carry = 0;
    gb.registers.af.bytes.f.flags.zero = @intFromBool(gb.registers.af.bytes.a == 0);
}
