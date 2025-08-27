const std = @import("std");
const assert = std.debug.assert;
const emulator = @import("../mod.zig");
pub const oam_sprite_count = 40;
const ppu_types = @import("types.zig");
const Sprite = ppu_types.Sprite;
const TileMapPosition = ppu_types.TileMapPosition;
const TileLocalPosition = ppu_types.TileLocalPosition;
const Palette = ppu_types.Palette;
const SpriteTileInfo = ppu_types.SpriteTileInfo;

pub fn spritesLessThan(oam_sprites: [oam_sprite_count]Sprite, a_index: u8, b_index: u8) bool {
    const a = oam_sprites[a_index];
    const b = oam_sprites[b_index];

    return a.position_x > b.position_x;
}

pub fn getSprites(gb: *emulator.EmulatorContext) @Vector(2, u8) {
    return switch (gb.memory_map.ppu.LCDC.obj_size_mode) {
        .Sprite8x8 => .{ 8, 8 },
        .Sprite8x16 => .{ 8, 16 },
    };
}

pub fn all(vector: anytype) bool {
    const type_info = @typeInfo(@TypeOf(vector));
    assert(type_info.vector.child == bool);
    assert(type_info.vector.len > 1);

    return @reduce(.And, vector);
}

pub fn positionTileLocalFromPositionInTileMap(pixel_offset: TileMapPosition) TileLocalPosition {
    return @bitCast(pixel_offset);
}

pub fn tileMapIndexFlatFromTileLocalPosition(position_tile_local: TileLocalPosition) u10 {
    const FlatIndexAdapater = packed struct {
        tile_x: u5,
        tile_y: u5,
    };

    return @bitCast(FlatIndexAdapater{
        .tile_x = position_tile_local.tile_x,
        .tile_y = position_tile_local.tile_y,
    });
}

pub fn getTileData(tile_data: []u8, tile_index: u12) []u8 {
    const index: u32 = tile_index;
    return tile_data[index * 16 .. index * 16 + 16];
}

pub fn readTilePixel(tile_data: []u8, x: u3, y: u3) u2 {
    assert(tile_data.len == 16);

    const lsb: u1 = @intCast((tile_data[@as(u4, 2) * y] >> (7 - x)) & 0b1);
    const msb: u1 = @intCast((tile_data[@as(u4, 2) * y + 1] >> (7 - x)) & 0b1);

    return @as(u2, msb) << 1 | lsb;
}

pub fn evaluatePalette(palette: Palette, color_id: u2) u2 {
    return switch (color_id) {
        0 => palette.id_0_color,
        1 => palette.id_1_color,
        2 => palette.id_2_color,
        3 => palette.id_3_color,
    };
}

pub fn getScreenCoordsToSpriteCoords(sprite: Sprite, screen_coord: @Vector(2, u8)) @Vector(2, u8) {
    return .{
        screen_coord[0] + 8 -% sprite.position_x,
        screen_coord[1] + 16 -% sprite.position_y,
    };
}

pub fn getSpriteTileInfo(sprite: Sprite, sprites_extent: @Vector(2, u8), pixel_coord: @Vector(2, u8)) SpriteTileInfo {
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
