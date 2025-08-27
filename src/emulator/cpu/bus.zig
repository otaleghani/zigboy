const std = @import("std");
const assert = std.debug.assert;

const cpu = @import("mod.zig");
const apu = @import("../apu/mod.zig");
const ppu = @import("../ppu/mod.zig");
const cartridge = @import("../cartridge/mod.zig");
const emulator = @import("../mod.zig");
const memory_map_offsets = @import("../cpu/types.zig").memory_map_offsets;

pub fn readByte(gb: *emulator.EmulatorContext, address: u16) u8 {
    cpu.cycle(gb, 4);

    switch (address) {
        // ROM BANK 1
        0x0000...0x3FFF => {
            assert(!gb.dma_active);
            return cartridge.readByteBank0(gb.cartridge, @intCast(address));
        },
        // ROM BANK
        0x4000...0x7FFF => {
            assert(!gb.dma_active);
            return cartridge.readByteBankX(gb.cartridge, @truncate(address));
        },
        // VRAM
        0x8000...0x9FFF => {
            assert(!gb.dma_active);
            const is_ppu_drawing = gb.memory_map.ppu.STAT.ppu_mode == .Drawing;
            const lcd_was_on = gb.memory_map.ppu.LCDC.enable_lcd_and_ppu;
            assert(!is_ppu_drawing or !lcd_was_on);
            if (is_ppu_drawing) {
                return 0xff;
            } else {
                return gb.vram[address - 0x8000];
            }
        },
        // RAM
        0xA000...0xBFFF => return cartridge.readByteRam(gb.cartridge, @intCast(address - 0xa000)),
        0xC000...0xCFFF => return gb.ram[address - 0xc000],
        0xD000...0xDFFF => return gb.ram[address - 0xc000],
        0xE000...0xFDFF => unreachable,
        // OAM
        0xFE00...0xFE9F => {
            assert(!gb.dma_active);
            assert(gb.memory_map.ppu.STAT.ppu_mode != .ScanOAM);
            // assert(gb.memory_map.ppu.STAT.ppu_mode != .Drawing);

            const offset: u8 = @truncate(address);
            const oam_memory = std.mem.sliceAsBytes(&gb.ppu.oam_sprites);

            return oam_memory[offset];
        },
        0xFEA0...0xFEFF => unreachable,
        // MEMORY MAP
        0xFF00...0xFF7F, 0xFFFF => {
            const offset: u8 = @truncate(address);
            const memory_bytes: []u8 = std.mem.asBytes(&gb.memory_map);

            switch (offset) {
                memory_map_offsets.JOYP => return memory_bytes[offset] & 0x0F,
                memory_map_offsets.DIV => return gb.clock.bits.div,
                memory_map_offsets.TIMA, memory_map_offsets.TMA, memory_map_offsets.TAC => return memory_bytes[offset],
                memory_map_offsets.NR10...memory_map_offsets.WAV_END => return apu.readByte(&gb.apu, &gb.memory_map.apu, memory_bytes, offset), // APU
                memory_map_offsets.LCDC...memory_map_offsets.LYC => return ppu.readByte(&gb.ppu, &gb.memory_map.ppu, memory_bytes, offset), // PPU
                memory_map_offsets.DMA => return memory_bytes[offset],
                memory_map_offsets.BGP...memory_map_offsets.VBK => return ppu.readByte(&gb.ppu, &gb.memory_map.ppu, memory_bytes, offset), // PPU
                else => return memory_bytes[offset],
            }
        },
        // HRAM
        0xFF80...0xFFFE => {
            const offset: u8 = @truncate(address);
            const memory_bytes = std.mem.asBytes(&gb.memory_map);
            return memory_bytes[offset];
        },
    }
}

pub fn writeByte(gb: *emulator.EmulatorContext, address: u16, value: u8) void {
    cpu.cycle(gb, 4);

    switch (address) {
        // ROM
        0x0000...0x7FFF => {
            assert(!gb.dma_active);
            cartridge.writeByteRom(gb.cartridge, @intCast(address), value);
        },
        // VRAM
        0x8000...0x9FFF => {
            assert(!gb.dma_active);
            gb.vram[address - 0x8000] = value;
        },
        // RAM
        0xA000...0xBFFF => cartridge.writeByteRam(gb.cartridge, @intCast(address - 0xa000), value),
        0xC000...0xCFFF => gb.ram[address - 0xc000] = value,
        0xD000...0xDFFF => gb.ram[address - 0xc000] = value,
        0xE000...0xFDFF => {},
        // OAM
        0xFE00...0xFE9F => {
            assert(!gb.dma_active);
            assert(gb.memory_map.ppu.STAT.ppu_mode != .ScanOAM);
            // assert(gb.memory_map.ppu.STAT.ppu_mode != .Drawing);

            const offset: u8 = @truncate(address);
            const oam_memory = std.mem.sliceAsBytes(&gb.ppu.oam_sprites);

            oam_memory[offset] = value;
        },
        0xFEA0...0xFEFF => {},
        // MEMORY MAP
        0xFF00...0xFF7F, 0xFFFF => {
            const offset: u8 = @truncate(address);
            const memory_bytes = std.mem.asBytes(&gb.memory_map);

            switch (offset) {
                memory_map_offsets.JOYP => gb.memory_map.JOYP.input_selector = @enumFromInt((value >> 4) & 0b11),
                memory_map_offsets.DIV => gb.clock.t_cycles = 0,
                memory_map_offsets.TIMA, memory_map_offsets.TMA, memory_map_offsets.TAC => memory_bytes[offset] = value,
                memory_map_offsets.NR10...memory_map_offsets.WAV_END => apu.writeByte(&gb.apu, &gb.memory_map.apu, memory_bytes, offset, value), // APU
                memory_map_offsets.LCDC...memory_map_offsets.LYC => ppu.writeByte(&gb.ppu, &gb.memory_map.ppu, memory_bytes, offset, value), // PPU
                memory_map_offsets.DMA => {
                    assert(value <= 0xdf);
                    gb.memory_map.ppu.DMA = value;

                    gb.dma_active = true;
                    gb.dma_current_offset = 0;
                },
                else => memory_bytes[offset] = value,
                memory_map_offsets.BGP...memory_map_offsets.VBK => ppu.writeByte(&gb.ppu, &gb.memory_map.ppu, memory_bytes, offset, value), // PPU
            }
        },
        // HRAM
        0xFF80...0xFFFE => {
            const offset: u8 = @truncate(address);
            const memory_bytes = std.mem.asBytes(&gb.memory_map);
            memory_bytes[offset] = value;
        },
    }
}

pub fn readWord(gb: *emulator.EmulatorContext, address: u16) u16 {
    const l = readByte(gb, address);
    const h = readByte(gb, address + 1);
    return @as(u16, l) | (@as(u16, @intCast(h)) << 8);
}

pub fn writeWord(gb: *emulator.EmulatorContext, address: u16, value: u16) void {
    writeByte(gb, address, @truncate(value));
    writeByte(gb, address + 1, @truncate(value >> 8));
}
