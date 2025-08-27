const bus = @import("../bus.zig");
const cpu = @import("../../cpu/mod.zig");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const LD_R16_IMM16 = @import("../instructions/types.zig").LD_R16_IMM16;
const LD_INDIRECT_A = @import("../instructions/types.zig").LD_INDIRECT_A;
const LD_A_INDIRECT = @import("../instructions/types.zig").LD_A_INDIRECT;
const LD_IMM16_SP = @import("../instructions/types.zig").LD_IMM16_SP;
const LD_R8_IMM8 = @import("../instructions/types.zig").LD_R8_IMM8;
const LD_R8_R8 = @import("../instructions/types.zig").LD_R8_R8;
const LD_IMM16_A = @import("../instructions/types.zig").LD_IMM16_A;
const LD_A_IMM16 = @import("../instructions/types.zig").LD_A_IMM16;
const LD_HL_SP_PLUS_IMM8 = @import("../instructions/types.zig").LD_HL_SP_PLUS_IMM8;

/// LD rr, nn | Load to the 16-bit register rr, the immediate 16-bit data nn
pub fn process_LD_R16_IMM16(gb: *emulator.EmulatorContext, data: LD_R16_IMM16) void {
    utils.writeRegister16(gb, data.register, data.immediate_word);
}

pub fn process_LD_INDIRECT_A(gb: *emulator.EmulatorContext, data: LD_INDIRECT_A) void {
    const address = utils.readRegister16(gb, data.register);
    bus.writeByte(gb, address, gb.registers.af.bytes.a);
    if (data.register == .HL) {
        utils.incrementHl(gb, data.update);
    }
}

pub fn process_LD_A_INDIRECT(gb: *emulator.EmulatorContext, data: LD_A_INDIRECT) void {
    const address = utils.readRegister16(gb, data.register);
    gb.registers.af.bytes.a = bus.readByte(gb, address);
    if (data.register == .HL) {
        utils.incrementHl(gb, data.update);
    }
}

pub fn process_LD_IMM16_SP(gb: *emulator.EmulatorContext, data: LD_IMM16_SP) void {
    bus.writeWord(gb, data.immediate_word, gb.registers.sp);
}

pub fn process_LD_R8_IMM8(gb: *emulator.EmulatorContext, data: LD_R8_IMM8) void {
    utils.writeRegister8(gb, data.register, data.immediate_byte);
}

pub fn process_LD_R8_R8(gb: *emulator.EmulatorContext, data: LD_R8_R8) !void {
    const value = utils.readRegister8(gb, data.source);
    utils.writeRegister8(gb, data.destination, value);
}

pub fn process_LD_IMM16_A(gb: *emulator.EmulatorContext, data: LD_IMM16_A) void {
    bus.writeByte(gb, data.immediate_word, gb.registers.af.bytes.a);
}

pub fn process_LD_A_IMM16(gb: *emulator.EmulatorContext, data: LD_A_IMM16) void {
    gb.registers.af.bytes.a = bus.readByte(gb, data.immediate_word);
}

pub fn process_LD_HL_SP_PLUS_IMM8(gb: *emulator.EmulatorContext, data: LD_HL_SP_PLUS_IMM8) void {
    cpu.cycle(gb, 4);

    _, const carry = @addWithOverflow(@as(u8, @truncate(gb.registers.sp)), @as(u8, @bitCast(data.immediate_byte)));
    _, const half_carry = @addWithOverflow(@as(u4, @truncate(gb.registers.sp)), @as(u4, @intCast(data.immediate_byte & 0xf)));

    gb.registers.hl.pair = gb.registers.sp +% @as(u16, @bitCast(@as(i16, data.immediate_byte)));
    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.zero = 0;
}

pub fn process_LD_SP_HL(gb: *emulator.EmulatorContext) void {
    cpu.cycle(gb, 4);
    gb.registers.sp = gb.registers.hl.pair;
}
