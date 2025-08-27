const std = @import("std");
const emulator = @import("../mod.zig");
const bus = @import("bus.zig");

const dma_copy_byte_count = 160;

pub fn step(gb: *emulator.EmulatorContext, t_cycle_count: u8) void {
    const dma_src_address = @as(u16, gb.memory_map.ppu.DMA) << 8;
    const oam_sprites_mem = std.mem.sliceAsBytes(&gb.ppu.oam_sprites);
    const byte_count_to_copy_max = t_cycle_count / 4;
    const copy_offset_begin = gb.dma_current_offset;
    const copy_offset_end = @min(gb.dma_current_offset + byte_count_to_copy_max, dma_copy_byte_count);

    for (copy_offset_begin..copy_offset_end) |offset| {
        oam_sprites_mem[offset] = bus.readByte(gb, dma_src_address + @as(u16, @intCast(offset)));
    }

    gb.dma_current_offset = copy_offset_end;
    if (copy_offset_end == dma_copy_byte_count) {
        gb.dma_active = false;
    }
}
