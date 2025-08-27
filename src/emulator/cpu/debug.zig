const emulator = @import("../mod.zig");
const std = @import("std");

const instructions = @import("instructions/mod.zig");
const instructions_types = @import("instructions/types.zig");

pub fn printInstruction(instruction: instructions.Instruction) void {
    switch (instruction) {
        .NOP => std.debug.print("nop\n", .{}),
        .LD_R16_IMM16 => |data| std.debug.print("LD {s}, {x:0>4}\n", .{ register16ToString(data.register), data.immediate_word }),
        .LD_INDIRECT_A => |data| std.debug.print("LD [{s}], A\n", .{indirectAccessToString(data)}),
        .LD_A_INDIRECT => |data| std.debug.print("LD A, [{s}]\n", .{indirectAccessToString(data)}),
        .LD_IMM16_SP => |data| std.debug.print("LD [{x:0>4}], SP\n", .{data.immediate_word}),
        .INC_R16 => |data| std.debug.print("INC {s}\n", .{register16ToString(data)}),
        .DEC_R16 => |data| std.debug.print("DEC {s}\n", .{register16ToString(data)}),
        .ADD_HL_R16 => |data| std.debug.print("ADD HL, {s}\n", .{register16ToString(data)}),
        .INC_R8 => |data| std.debug.print("INC {s}\n", .{register8ToString(data)}),
        .DEC_R8 => |data| std.debug.print("DEC {s}\n", .{register8ToString(data)}),
        .LD_R8_IMM8 => |data| std.debug.print("LD {s}, {x:0>2}\n", .{ register8ToString(data.register), data.immediate_byte }),
        .RLCA => std.debug.print("RLCA\n", .{}),
        .RRCA => std.debug.print("RRCA\n", .{}),
        .RLA => std.debug.print("RLA\n", .{}),
        .RRA => std.debug.print("RRA\n", .{}),
        .DAA => std.debug.print("DAA\n", .{}),
        .CPL => std.debug.print("CPL\n", .{}),
        .SCF => std.debug.print("SCF\n", .{}),
        .CCF => std.debug.print("CCF\n", .{}),
        .JR_IMM8 => |data| std.debug.print("JR {} (dec)\n", .{data.immediate_byte}),
        .JR_COND_IMM8 => |data| std.debug.print("JR {s}, {} (dec)\n", .{ conditionToString(data.condition), data.offset }),
        .STOP => std.debug.print("STOP\n", .{}),
        .LD_R8_R8 => |data| std.debug.print("LD {s}, {s}\n", .{ register8ToString(data.destination), register8ToString(data.source) }),
        .HALT => std.debug.print("HALT\n", .{}),
        .ADD_A_R8 => |data| std.debug.print("ADD A, {s}\n", .{register8ToString(data)}),
        .ADC_A_R8 => |data| std.debug.print("ADC A, {s}\n", .{register8ToString(data)}),
        .SUB_A_R8 => |data| std.debug.print("SUB A, {s}\n", .{register8ToString(data)}),
        .SBC_A_R8 => |data| std.debug.print("SBC A, {s}\n", .{register8ToString(data)}),
        .AND_A_R8 => |data| std.debug.print("AND A, {s}\n", .{register8ToString(data)}),
        .XOR_A_R8 => |data| std.debug.print("XOR A, {s}\n", .{register8ToString(data)}),
        .OR_A_R8 => |data| std.debug.print("OR A, {s}\n", .{register8ToString(data)}),
        .CP_A_R8 => |data| std.debug.print("CP A, {s}\n", .{register8ToString(data)}),
        .ADD_A_IMM8 => |data| std.debug.print("ADD A, {x:0>2}\n", .{data.immediate_byte}),
        .ADC_A_IMM8 => |data| std.debug.print("ADC A, {x:0>2}\n", .{data.immediate_byte}),
        .SUB_A_IMM8 => |data| std.debug.print("SUB A, {x:0>2}\n", .{data.immediate_byte}),
        .SBC_A_IMM8 => |data| std.debug.print("SBC A, {x:0>2}\n", .{data.immediate_byte}),
        .AND_A_IMM8 => |data| std.debug.print("AND A, {x:0>2}\n", .{data.immediate_byte}),
        .XOR_A_IMM8 => |data| std.debug.print("XOR A, {x:0>2}\n", .{data.immediate_byte}),
        .OR_A_IMM8 => |data| std.debug.print("OR A, {x:0>2}\n", .{data.immediate_byte}),
        .CP_A_IMM8 => |data| std.debug.print("CP A, {x:0>2}\n", .{data.immediate_byte}),
        .RET_COND => |data| std.debug.print("RET {s}\n", .{conditionToString(data)}),
        .RET => std.debug.print("RET\n", .{}),
        .RETI => std.debug.print("RETI\n", .{}),
        .JP_COND_IMM16 => |data| std.debug.print("JP {s}, {x:0>4}\n", .{ conditionToString(data.condition), data.immediate_word }),
        .JP_IMM16 => |data| std.debug.print("JP {x:0>4}\n", .{data.immediate_word}),
        .JP_HL => std.debug.print("JP hl\n", .{}),
        .CALL_COND_IMM16 => |data| std.debug.print("CALL {s}, {x:0>4}\n", .{ conditionToString(data.condition), data.immediate_word }),
        .CALL_IMM16 => |data| std.debug.print("CALL {x:0>4}\n", .{data.immediate_word}),
        .RST => |data| std.debug.print("RST {x:0>2}\n", .{data.target}),
        .POP => |data| std.debug.print("POP {s}\n", .{register16ToString(data)}),
        .PUSH => |data| std.debug.print("PUSH {s}\n", .{register16ToString(data)}),
        .LDH_C_A => std.debug.print("LD (C), a\n", .{}),
        .LDH_IMM8_A => |data| std.debug.print("LDH ({x:0>2}), A\n", .{data.immediate_byte}),
        .LD_IMM16_A => |data| std.debug.print("LDH ({x:0>4}), A\n", .{data.immediate_word}),
        .LDH_A_C => std.debug.print("LD A, (C)\n", .{}),
        .LDH_A_IMM8 => |data| std.debug.print("LDH A, ({x:0>2})\n", .{data.immediate_byte}),
        .LD_A_IMM16 => |data| std.debug.print("LDH A, ({x:0>4})\n", .{data.immediate_word}),
        .ADD_SP_IMM8 => |data| std.debug.print("ADD SP, {} (DEC)\n", .{data.immediate_byte}),
        .LD_HL_SP_PLUS_IMM8 => |data| std.debug.print("LD HL, SP + {} (DEC)\n", .{data.immediate_byte}),
        .LD_SP_HL => std.debug.print("LD SP, HL\n", .{}),
        .DI => std.debug.print("DI\n", .{}),
        .EI => std.debug.print("EI\n", .{}),
        .RLC => |data| std.debug.print("RLC {s}\n", .{register8ToString(data)}),
        .RRC => |data| std.debug.print("RRC {s}\n", .{register8ToString(data)}),
        .RL => |data| std.debug.print("RL {s}\n", .{register8ToString(data)}),
        .RR => |data| std.debug.print("RR {s}\n", .{register8ToString(data)}),
        .SLA => |data| std.debug.print("SLA {s}\n", .{register8ToString(data)}),
        .SRA => |data| std.debug.print("SRA {s}\n", .{register8ToString(data)}),
        .SWAP => |data| std.debug.print("SWAP {s}\n", .{register8ToString(data)}),
        .SRL => |data| std.debug.print("SRL {s}\n", .{register8ToString(data)}),
        .BIT => |data| std.debug.print("BIT {}, {s}\n", .{ data.bit, register8ToString(data.register) }),
        .RES => |data| std.debug.print("RES {}, {s}\n", .{ data.bit, register8ToString(data.register) }),
        .SET => |data| std.debug.print("SET {}, {s}\n", .{ data.bit, register8ToString(data.register) }),
        .INVALID => std.debug.print("invalid\n", .{}),
    }
}

fn register8ToString(register: instructions_types.Register8) [:0]const u8 {
    return switch (register) {
        .B => "B",
        .C => "C",
        .D => "D",
        .E => "E",
        .H => "H",
        .L => "L",
        .HLI => "(HL)",
        .A => "A",
    };
}

fn register16ToString(register: instructions_types.Register16) [:0]const u8 {
    return switch (register) {
        .BC => "BC",
        .DE => "DE",
        .HL => "HL",
        .SP => "SP",
        .AF => "AF",
    };
}

fn indirectAccessToString(indirect_access: instructions_types.IndirectAccess) [:0]const u8 {
    return switch (indirect_access.register) {
        .BC => "BC",
        .DE => "DE",
        .HL => if (indirect_access.update == .Increment) "HL+" else "HL-",
        else => unreachable,
    };
}

fn conditionToString(cond: instructions_types.JumpCondition) [:0]const u8 {
    return @tagName(cond);
}

pub fn printRegisters(gb: *emulator.EmulatorContext) void {
    std.debug.print("PC {x:0>4} SP {x:0>4}", .{ gb.registers.pc, gb.registers.sp });
    std.debug.print(" A {x:0>2} Flags {s} {s} {s} {s}", .{
        gb.registers.af.bytes.a,
        if (gb.registers.af.bytes.f.flags.zero == 1) "Z" else "_",
        if (gb.registers.af.bytes.f.flags.subtract == 1) "N" else "_",
        if (gb.registers.af.bytes.f.flags.half_carry == 1) "H" else "_",
        if (gb.registers.af.bytes.f.flags.carry == 1) "C" else "_",
    });
    std.debug.print(" B {x:0>2} C {x:0>2}", .{ gb.registers.bc.bytes.b, gb.registers.bc.bytes.c });
    std.debug.print(" D {x:0>2} E {x:0>2}", .{ gb.registers.de.bytes.d, gb.registers.de.bytes.e });
    std.debug.print(" H {x:0>2} L {x:0>2}", .{ gb.registers.hl.bytes.h, gb.registers.hl.bytes.l });
}
