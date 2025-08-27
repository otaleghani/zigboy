const std = @import("std");
const emulator = @import("../mod.zig");
const assert = std.debug.assert;
const memory_map_offsets = @import("../cpu/mod.zig").memory_map_offsets;
const ppu_types = @import("types.zig");
pub const Sprite = ppu_types.Sprite;
pub const Palette = ppu_types.Palette;
pub const SpriteTileInfo = ppu_types.SpriteTileInfo;
pub const TileMapPosition = ppu_types.TileMapPosition;
pub const TileLocalPosition = ppu_types.TileLocalPosition;
pub const Registers = ppu_types.Registers;
pub const PpuContext = ppu_types.PpuContext;

pub const screen_width = 160;
pub const screen_height = 144;
pub const screen_size_bytes = screen_width * screen_height;
pub const oam_sprite_count = 40;
pub const line_max_active_sprites = 10;
const draw_min_duration_cycles = 172;
const hblank_max_duration_cycles = 204;
const scan_line_count = screen_height + 10;
pub const oam_duration_cycles: u32 = 80;
pub const draw_duration_cycles: u32 = 172;
pub const hblank_duration_cycles: u32 = 204;
pub const scan_line_duration_cycles: u32 = oam_duration_cycles + draw_duration_cycles + hblank_duration_cycles;

pub fn createPpuContext(vram: []u8) PpuContext {
    return .{
        .vram = vram,
        .vram_tile_data0 = vram[0x0000..0x1000],
        .vram_tile_data1 = vram[0x0800..0x1800],
        .vram_tile_map0 = vram[0x1800..0x1C00],
        .vram_tile_map1 = vram[0x1C00..0x2000],
    };
}

pub fn resetPpu(ppu: *PpuContext, mmio: *Registers) void {
    ppu.* = createPpuContext(ppu.vram);
    mmio.LY = 0;
}

pub fn writeByte(ppu: *PpuContext, registers: *Registers, memory_map_bytes: []u8, offset: u8, value: u8) void {
    switch (offset) {
        memory_map_offsets.LCDC => {
            const lcd_was_on = registers.LCDC.enable_lcd_and_ppu;
            memory_map_bytes[offset] = value;
            const lcd_is_on = registers.LCDC.enable_lcd_and_ppu;

            if (lcd_was_on and !lcd_is_on) {
                assert(registers.STAT.ppu_mode == .VBlank);
            } else if (!lcd_was_on and lcd_is_on) {
                resetPpu(ppu, registers);
            }
        },
        else => memory_map_bytes[offset] = value,
    }
}

pub fn readByte(ppu: *const PpuContext, registers: *const Registers, memory_map_bytes: []u8, offset: u8) u8 {
    _ = ppu;
    _ = registers;

    return memory_map_bytes[offset];
}

pub fn step(gb: *emulator.EmulatorContext, cycles_to_run: u32) void {
    var cycles_remaining = cycles_to_run;

    while (cycles_remaining > 0) {
        if (gb.memory_map.ppu.STAT.ppu_mode == .VBlank) {
            const cycles_in_line = gb.ppu.h_cycles;
            const cycles_until_next_line = scan_line_duration_cycles - cycles_in_line;
            const cycles_to_process = @min(cycles_remaining, cycles_until_next_line);

            gb.ppu.h_cycles += @as(u16, @intCast(cycles_to_process));
            cycles_remaining -= cycles_to_process;

            if (gb.ppu.h_cycles >= scan_line_duration_cycles) {
                gb.ppu.h_cycles -= @as(u16, @intCast(scan_line_duration_cycles));
                gb.memory_map.ppu.LY += 1;

                if (gb.memory_map.ppu.LY == scan_line_count) {
                    gb.memory_map.ppu.LY = 0;
                    gb.ppu.internal_wy = 0;
                }
            }
        }

        if (gb.memory_map.ppu.LY < screen_height) {
            if (gb.ppu.h_cycles < oam_duration_cycles) {
                gb.memory_map.ppu.STAT.ppu_mode = .ScanOAM;
            } else if (gb.ppu.h_cycles < oam_duration_cycles + draw_duration_cycles) {
                gb.memory_map.ppu.STAT.ppu_mode = .Drawing;
            } else {
                gb.memory_map.ppu.STAT.ppu_mode = .HBlank;
            }

            const cycles_in_mode = switch (gb.memory_map.ppu.STAT.ppu_mode) {
                .ScanOAM => gb.ppu.h_cycles,
                .Drawing => gb.ppu.h_cycles - @as(u16, @intCast(oam_duration_cycles)),
                .HBlank => gb.ppu.h_cycles - @as(u16, @intCast(oam_duration_cycles + draw_duration_cycles)),
                .VBlank => unreachable, // Handled above
            };

            const cycles_until_next_mode = switch (gb.memory_map.ppu.STAT.ppu_mode) {
                .ScanOAM => oam_duration_cycles - cycles_in_mode,
                .Drawing => draw_duration_cycles - cycles_in_mode,
                .HBlank => hblank_duration_cycles - cycles_in_mode,
                .VBlank => unreachable,
            };

            const cycles_to_process = @min(cycles_remaining, cycles_until_next_mode);

            gb.ppu.h_cycles += @as(u16, @intCast(cycles_to_process));
            cycles_remaining -= cycles_to_process;

            if (cycles_to_process == cycles_until_next_mode) {
                switch (gb.memory_map.ppu.STAT.ppu_mode) {
                    .ScanOAM => {
                        activeSpritesForLine(gb);
                    },
                    .Drawing => {
                        renderScanline(gb);
                    },
                    .HBlank => {
                        gb.ppu.h_cycles = 0;
                        gb.memory_map.ppu.LY += 1;

                        if (gb.memory_map.ppu.LCDC.enable_bg_and_window and gb.memory_map.ppu.LCDC.enable_window and gb.memory_map.ppu.LY >= gb.memory_map.ppu.WY and gb.memory_map.ppu.WX <= 166) {
                            gb.ppu.internal_wy += 1;
                        }

                        if (gb.memory_map.ppu.LY == screen_height) {
                            gb.memory_map.ppu.STAT.ppu_mode = .VBlank;
                            gb.memory_map.IF.requested_interrupt.flag.vblank = true;
                            gb.ppu.has_frame_to_consume = true;
                        }
                    },
                    .VBlank => unreachable,
                }
            }
        }
    }

    updatePpuStatus(gb);
}

fn updatePpuStatus(gb: *emulator.EmulatorContext) void {
    var interrupt_line = false;
    const stat = gb.memory_map.ppu.STAT;

    switch (stat.ppu_mode) {
        .HBlank => interrupt_line = interrupt_line or stat.enable_hblank_interrupt,
        .VBlank => interrupt_line = interrupt_line or stat.enable_vblank_interrupt,
        .ScanOAM => interrupt_line = interrupt_line or stat.enable_scan_oam_interrupt,
        .Drawing => {},
    }

    const lyc_equal_ly = gb.memory_map.ppu.LYC == gb.memory_map.ppu.LY;
    gb.memory_map.ppu.STAT.lyc_equal_ly = lyc_equal_ly;
    interrupt_line = interrupt_line or (stat.enable_lyc_interrupt and lyc_equal_ly);

    if (!gb.ppu.last_stat_interrupt_line and interrupt_line) {
        gb.memory_map.IF.requested_interrupt.flag.lcd = true;
    }
    gb.ppu.last_stat_interrupt_line = interrupt_line;
}

fn renderScanline(gb: *emulator.EmulatorContext) void {
    const y = gb.memory_map.ppu.LY;
    if (y >= screen_height) return;

    var line_buffer: [screen_width]u2 = undefined;
    var bg_is_transparent: [screen_width]bool = undefined;

    if (gb.memory_map.ppu.LCDC.enable_bg_and_window) {
        const tile_data_bg = if (gb.memory_map.ppu.LCDC.bg_and_window_tile_data_area == .ModeUnsigned8000to8FFF) gb.ppu.vram_tile_data0 else gb.ppu.vram_tile_data1;
        const tile_map_bg = if (gb.memory_map.ppu.LCDC.bg_tile_map_area == .Mode9800to9BFF) gb.ppu.vram_tile_map0 else gb.ppu.vram_tile_map1;
        const tile_map_win = if (gb.memory_map.ppu.LCDC.window_tile_map_area == .Mode9800to9BFF) gb.ppu.vram_tile_map0 else gb.ppu.vram_tile_map1;

        for (0..screen_width) |x| {
            const screen_x: u8 = @intCast(x);
            const window_covers_bg = gb.memory_map.ppu.LCDC.enable_window and all(@Vector(2, u8){ screen_x + 7, y } >= @Vector(2, u8){ gb.memory_map.ppu.WX, gb.memory_map.ppu.WY });

            const tile_map = if (window_covers_bg) tile_map_win else tile_map_bg;
            const pos_in_map = if (window_covers_bg) TileMapPosition{
                .x = screen_x + 7 - gb.memory_map.ppu.WX,
                .y = gb.ppu.internal_wy,
            } else TileMapPosition{
                .x = screen_x +% gb.memory_map.ppu.SCX,
                .y = y +% gb.memory_map.ppu.SCY,
            };

            const pos_in_tile = positionTileLocalFromPositionInTileMap(pos_in_map);
            const tile_map_idx = tileMapIndexFlatFromTileLocalPosition(pos_in_tile);
            var tile_data_idx = tile_map[tile_map_idx];

            if (gb.memory_map.ppu.LCDC.bg_and_window_tile_data_area == .ModeSigned8800to97FF) {
                if (tile_data_idx < 128) tile_data_idx += 128 else tile_data_idx -= 128;
            }

            const tile_data = getTileData(tile_data_bg, tile_data_idx);
            const color_id = readTilePixel(tile_data, pos_in_tile.pixel_x, pos_in_tile.pixel_y);

            line_buffer[x] = evaluatePalette(gb.memory_map.ppu.BGP, color_id);
            bg_is_transparent[x] = (color_id == 0);
        }
    } else {
        @memset(&line_buffer, 0);
        @memset(&bg_is_transparent, true);
    }

    if (gb.memory_map.ppu.LCDC.obj_enable) {
        const sprites_extent = getSprites(gb);
        const tile_data_sprites = gb.ppu.vram_tile_data0;

        var i: u8 = gb.ppu.active_sprite_count;
        while (i > 0) {
            i -= 1;
            const sprite = gb.ppu.oam_sprites[gb.ppu.active_sprite_indices[i]];

            for (0..8) |sprite_x_offset| {
                const screen_x = sprite.position_x -% 8 +% @as(u8, @intCast(sprite_x_offset));
                if (screen_x >= screen_width) continue; // Skip pixels off-screen

                const pixel_coord_sprite = getScreenCoordsToSpriteCoords(sprite, .{ screen_x, y });
                const is_pixel_in_sprite = all(pixel_coord_sprite >= @Vector(2, u8){ 0, 0 }) and all(pixel_coord_sprite < sprites_extent);
                if (!is_pixel_in_sprite) continue;

                const sprite_tile_info = getSpriteTileInfo(sprite, sprites_extent, pixel_coord_sprite);
                const tile_data = getTileData(tile_data_sprites, sprite_tile_info.tile_index);
                const color_id = readTilePixel(tile_data, sprite_tile_info.pixel_x, sprite_tile_info.pixel_y);

                if (color_id != 0) {
                    const palette = if (sprite.attributes.dmg_palette == 0) gb.memory_map.ppu.OBP0 else gb.memory_map.ppu.OBP1;
                    line_buffer[screen_x] = evaluatePalette(palette, color_id);
                }
            }
        }
    }

    var screen_output = gb.screen_output;
    const screen_line_offset = @as(u32, y) * screen_width;
    for (line_buffer, 0..) |color_val, i| {
        screen_output[screen_line_offset + i] = @intCast(color_val);
    }
}

fn activeSpritesForLine(gb: *emulator.EmulatorContext) void {
    const line_index: u32 = gb.memory_map.ppu.LY;
    const sprites_extent = getSprites(gb);
    const sprite_y_start = line_index + 16 - sprites_extent[1];
    const sprite_y_stop = line_index + 16;

    var current_visible_sprite_index: u8 = 0;

    for (gb.ppu.oam_sprites, 0..) |sprite, sprite_index| {
        const is_sprite_visible = sprite.position_y > sprite_y_start and sprite.position_y <= sprite_y_stop;

        if (is_sprite_visible) {
            gb.ppu.active_sprite_indices[current_visible_sprite_index] = @intCast(sprite_index);
            current_visible_sprite_index += 1;
        }

        if (current_visible_sprite_index == line_max_active_sprites) {
            break;
        }
    }

    gb.ppu.active_sprite_count = current_visible_sprite_index;

    std.sort.pdq(u8, gb.ppu.active_sprite_indices[0..gb.ppu.active_sprite_count], gb.ppu.oam_sprites, spritesLessThan);
}

fn spritesLessThan(oam_sprites: [oam_sprite_count]Sprite, a_index: u8, b_index: u8) bool {
    const a = oam_sprites[a_index];
    const b = oam_sprites[b_index];

    return a.position_x > b.position_x;
}

fn getSprites(gb: *emulator.EmulatorContext) @Vector(2, u8) {
    return switch (gb.memory_map.ppu.LCDC.obj_size_mode) {
        .Sprite8x8 => .{ 8, 8 },
        .Sprite8x16 => .{ 8, 16 },
    };
}

fn all(vector: anytype) bool {
    const type_info = @typeInfo(@TypeOf(vector));
    assert(type_info.vector.child == bool);
    assert(type_info.vector.len > 1);

    return @reduce(.And, vector);
}

fn positionTileLocalFromPositionInTileMap(pixel_offset: TileMapPosition) TileLocalPosition {
    return @bitCast(pixel_offset);
}

fn tileMapIndexFlatFromTileLocalPosition(position_tile_local: TileLocalPosition) u10 {
    const FlatIndexAdapater = packed struct {
        tile_x: u5,
        tile_y: u5,
    };

    return @bitCast(FlatIndexAdapater{
        .tile_x = position_tile_local.tile_x,
        .tile_y = position_tile_local.tile_y,
    });
}

fn getTileData(tile_data: []u8, tile_index: u12) []u8 {
    const index: u32 = tile_index;
    return tile_data[index * 16 .. index * 16 + 16];
}

fn readTilePixel(tile_data: []u8, x: u3, y: u3) u2 {
    assert(tile_data.len == 16);

    const lsb: u1 = @intCast((tile_data[@as(u4, 2) * y] >> (7 - x)) & 0b1);
    const msb: u1 = @intCast((tile_data[@as(u4, 2) * y + 1] >> (7 - x)) & 0b1);

    return @as(u2, msb) << 1 | lsb;
}

fn evaluatePalette(palette: Palette, color_id: u2) u2 {
    return switch (color_id) {
        0 => palette.id_0_color,
        1 => palette.id_1_color,
        2 => palette.id_2_color,
        3 => palette.id_3_color,
    };
}

fn getScreenCoordsToSpriteCoords(sprite: Sprite, screen_coord: @Vector(2, u8)) @Vector(2, u8) {
    return .{
        screen_coord[0] + 8 -% sprite.position_x,
        screen_coord[1] + 16 -% sprite.position_y,
    };
}

fn getSpriteTileInfo(sprite: Sprite, sprites_extent: @Vector(2, u8), pixel_coord: @Vector(2, u8)) SpriteTileInfo {
    var pixel_x: u3 = @intCast(pixel_coord[0]);
    var pixel_y: u4 = @intCast(pixel_coord[1]);

    if (sprite.attributes.flip_x) {
        pixel_x = @intCast(sprites_extent[0] - 1 - pixel_x);
    }

    if (sprite.attributes.flip_y) {
        pixel_y = @intCast(sprites_extent[1] - 1 - pixel_y);
    }

    var tile_index = sprite.tile_index;

    if (sprites_extent[1] == 16) {
        if (pixel_y < 8) {
            tile_index &= 0xFE;
        } else {
            tile_index |= 0x01;
        }
    }

    return SpriteTileInfo{
        .pixel_x = pixel_x,
        .pixel_y = @truncate(pixel_y),
        .tile_index = tile_index,
    };
}
