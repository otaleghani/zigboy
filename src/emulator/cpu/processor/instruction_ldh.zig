const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const bus = @import("../bus.zig");
const cpu = @import("../mod.zig");
const LDH_A_IMM8 = @import("../instructions/types.zig").LDH_A_IMM8;
const LDH_IMM8_A = @import("../instructions/types.zig").LDH_IMM8_A;

const ldh_offset: u16 = 0xFF00;

pub fn process_LDH_C_A(gb: *emulator.EmulatorContext) void {
    bus.writeByte(gb, ldh_offset + gb.registers.bc.bytes.c, gb.registers.af.bytes.a);
}

pub fn process_LDH_A_C(gb: *emulator.EmulatorContext) void {
    gb.registers.af.bytes.a = bus.readByte(gb, ldh_offset + gb.registers.bc.bytes.c);
}

pub fn process_LDH_A_IMM8(gb: *emulator.EmulatorContext, data: LDH_A_IMM8) void {
    gb.registers.af.bytes.a = bus.readByte(gb, ldh_offset + data.immediate_byte);
}

pub fn process_LDH_IMM8_A(gb: *emulator.EmulatorContext, data: LDH_IMM8_A) void {
    bus.writeByte(gb, ldh_offset + data.immediate_byte, gb.registers.af.bytes.a);
}
