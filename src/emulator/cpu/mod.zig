const std = @import("std");
const debug = @import("debug.zig");
const instructions = @import("instructions/mod.zig");
const joypad = @import("../joypad.zig");
const ppu = @import("../ppu/mod.zig");
const apu = @import("../apu/mod.zig");
const timer = @import("timer.zig");
const dma = @import("dma.zig");
const bus = @import("bus.zig");
const cpu_types = @import("types.zig");
pub const MemoryMap = cpu_types.MemoryMap;
pub const Registers = cpu_types.Registers;
pub const memory_map_offsets = cpu_types.memory_map_offsets;
const emulator = @import("../mod.zig");
const processInstruction = @import("processor/mod.zig").processInstruction;
const processInterrupt = @import("processor/mod.zig").processInterrupt;

const enable_debug = false;
const gameboy_doctor = false;

pub fn cycle(gb: *emulator.EmulatorContext, cycles: u8) void {
    gb.pending_t_cycles += cycles;
}

pub fn step(gb: *emulator.EmulatorContext) !void {
    joypad.update_state(gb);

    const interrupt_mask_to_service = gb.memory_map.IF.requested_interrupt.mask & gb.memory_map.IE.enabled_interrupt_mask;
    if (gb.enable_interrupts_master and interrupt_mask_to_service != 0) {
        const interrupt_bit_index = @ctz(interrupt_mask_to_service);
        const interrupt_bit_mask: u5 = @intCast(@as(u16, 1) << interrupt_bit_index);
        const interrupt_jump_address: u8 = 0x40 + @as(u8, interrupt_bit_index) * 0x08;
        gb.memory_map.IF.requested_interrupt.mask ^= interrupt_bit_mask;
        gb.enable_interrupts_master = false;
        processInterrupt(gb, interrupt_jump_address);
        gb.is_halted = false;
    }

    if (gb.is_halted) {
        cycle(gb, 4);
    } else {
        if (gameboy_doctor) {
            std.debug.print("A:{x:02} F:{x:02} B:{x:02} C:{x:02} D:{x:02} E:{x:02} H:{x:02} L:{x:02} SP:{x:04} PC:{x:04} PCMEM:{x:02},{x:02},{x:02},{x:02}\n", .{
                gb.registers.af.bytes.a,
                gb.registers.af.bytes.f.byte,
                gb.registers.bc.bytes.b,
                gb.registers.bc.bytes.c,
                gb.registers.de.bytes.d,
                gb.registers.de.bytes.e,
                gb.registers.hl.bytes.h,
                gb.registers.hl.bytes.l,
                gb.registers.sp,
                gb.registers.pc,
                bus.readByte(gb, gb.registers.pc),
                bus.readByte(gb, gb.registers.pc +% 1),
                bus.readByte(gb, gb.registers.pc +% 2),
                bus.readByte(gb, gb.registers.pc +% 3),
            });
        }
        const current_instruction = instructions.decode(gb);
        if (enable_debug) {
            debug.printRegisters(gb);
            debug.printInstruction(current_instruction);
        }
        processInstruction(gb, current_instruction);
    }

    std.debug.assert(isValidProgramCounter(gb.registers.pc));
    std.debug.assert(gb.registers.af.bytes.f.flags._unused == 0);

    consumePendingCycles(gb);
}

fn isValidProgramCounter(pc: u16) bool {
    return switch (pc) {
        0x0000...0x7fff => true, // ROM
        0x8000...0x9fff => false, // VRAM
        0xa000...0xbfff => true, // External RAM
        0xc000...0xcfff => true, // RAM
        0xd000...0xdfff => true, // RAM (Banked on CGB)
        0xe000...0xfdff => false, // Echo RAMBANK
        0xfe00...0xfe9f => false, // OAM RAM
        0xfea0...0xfeff => false, // Nothing
        0xff00...0xff7f, 0xffff => false, // MMIO
        0xff80...0xfffe => true, // HRAM
    };
}

fn consumePendingCycles(gb: *emulator.EmulatorContext) void {
    const prev_clock_t_cycles = gb.clock.t_cycles;
    gb.clock.t_cycles += gb.pending_t_cycles;

    const clock_falling_edge_mask = prev_clock_t_cycles & ~gb.clock.t_cycles;

    if (gb.pending_t_cycles > 0) {
        if (gb.memory_map.timer.TAC.enable_timer) {
            timer.step(gb, clock_falling_edge_mask);
        }

        if (gb.dma_active) {
            dma.step(gb, gb.pending_t_cycles);
        }

        if (gb.memory_map.ppu.LCDC.enable_lcd_and_ppu) {
            ppu.step(gb, gb.pending_t_cycles);
        }

        var sample: apu.StereoSample = undefined;
        if (gb.memory_map.apu.NR52.enable_apu) {
            const pending_m_cycles = gb.pending_t_cycles / 4;
            apu.step(gb, clock_falling_edge_mask, pending_m_cycles);

            sample = apu.sampleChannels(gb);
        } else {
            sample = apu.StereoSample{ 0, 0 };
        }

        const period = (4 * 1024 * 1024) / 44100;
        gb.sample_counter += gb.pending_t_cycles;

        if (gb.sample_counter > period) {
            gb.sample_counter %= period;

            writeAudioSample(gb, sample[0]);
            writeAudioSample(gb, sample[1]);
        }
    }
    gb.pending_t_cycles = 0;
}

pub fn writeAudioSample(gb: *emulator.EmulatorContext, sample: f32) void {
    gb.audio_ring_buffer[gb.rb_write] = sample;
    gb.rb_write = (gb.rb_write + 1) % gb.audio_ring_buffer.len;
}

pub fn readAudioSample(gb: *emulator.EmulatorContext) []f32 {
    if (gb.rb_read > gb.rb_write) {
        const sample_slice = gb.audio_ring_buffer[gb.rb_read..];
        gb.rb_read = 0;
        return sample_slice;
    } else {
        const sample_slice = gb.audio_ring_buffer[gb.rb_read..gb.rb_write];
        gb.rb_read = gb.rb_write;
        return sample_slice;
    }
}
