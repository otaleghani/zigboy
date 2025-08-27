const cpu = @import("../mod.zig");
const bus = @import("../bus.zig");
const emulator = @import("../../mod.zig");
const instructions_types = @import("../instructions/types.zig");
const Register16 = instructions_types.Register16;
const Register8 = instructions_types.Register8;
const PointerUpdate = instructions_types.PointerUpdate;
const JumpCondition = instructions_types.JumpCondition;

pub fn writeRegister16(gb: *emulator.EmulatorContext, register: Register16, value: u16) void {
    switch (register) {
        .BC => gb.registers.bc.pair = value,
        .DE => gb.registers.de.pair = value,
        .HL => gb.registers.hl.pair = value,
        .AF => gb.registers.af.pair = value & 0xfff0,
        .SP => gb.registers.sp = value,
    }
}

pub fn readRegister16(gb: *emulator.EmulatorContext, register: Register16) u16 {
    return switch (register) {
        .BC => gb.registers.bc.pair,
        .DE => gb.registers.de.pair,
        .HL => gb.registers.hl.pair,
        .AF => gb.registers.af.pair,
        .SP => gb.registers.sp,
    };
}

pub fn writeRegister8(gb: *emulator.EmulatorContext, register: Register8, value: u8) void {
    switch (register) {
        .B => gb.registers.bc.bytes.b = value,
        .C => gb.registers.bc.bytes.c = value,
        .D => gb.registers.de.bytes.d = value,
        .E => gb.registers.de.bytes.e = value,
        .H => gb.registers.hl.bytes.h = value,
        .L => gb.registers.hl.bytes.l = value,
        .HLI => bus.writeByte(gb, gb.registers.hl.pair, value),
        .A => gb.registers.af.bytes.a = value,
    }
}

pub fn readRegister8(gb: *emulator.EmulatorContext, register: Register8) u8 {
    return switch (register) {
        .B => gb.registers.bc.bytes.b,
        .C => gb.registers.bc.bytes.c,
        .D => gb.registers.de.bytes.d,
        .E => gb.registers.de.bytes.e,
        .H => gb.registers.hl.bytes.h,
        .L => gb.registers.hl.bytes.l,
        .HLI => bus.readByte(gb, gb.registers.hl.pair),
        .A => gb.registers.af.bytes.a,
    };
}

pub fn incrementHl(gb: *emulator.EmulatorContext, update: PointerUpdate) void {
    var value = readRegister16(gb, .HL);

    switch (update) {
        .Increment => value +%= 1,
        .Decrement => value -%= 1,
        .None => {},
    }

    writeRegister16(gb, .HL, value);
}

pub fn writeProgramCounter(gb: *emulator.EmulatorContext, value: u16) void {
    cpu.cycle(gb, 4);
    gb.registers.pc = value;
}

pub fn shouldJump(gb: *emulator.EmulatorContext, condition: JumpCondition) bool {
    return switch (condition) {
        .C => gb.registers.af.bytes.f.flags.carry == 1,
        .NC => gb.registers.af.bytes.f.flags.carry == 0,
        .Z => gb.registers.af.bytes.f.flags.zero == 1,
        .NZ => gb.registers.af.bytes.f.flags.zero == 0,
    };
}
