const ppu = @import("mod.zig");

pub const PpuContext = struct {
    vram: []u8,
    vram_tile_data0: []u8,
    vram_tile_data1: []u8,
    vram_tile_map0: []u8,
    vram_tile_map1: []u8,
    oam_sprites: [ppu.oam_sprite_count]Sprite = undefined,
    h_cycles: u16 = 0,
    internal_wy: u8 = 0,
    last_stat_interrupt_line: bool = false,
    has_frame_to_consume: bool = false,
    active_sprite_indices: [ppu.line_max_active_sprites]u8 = undefined,
    active_sprite_count: u8 = 0,
};

pub const Sprite = packed struct {
    position_y: u8,
    position_x: u8,
    tile_index: u8,
    attributes: packed struct {
        cgb_palette: u3,
        bank: u1,
        dmg_palette: u1,
        flip_x: bool,
        flip_y: bool,
        priority: u1,
    },
};

pub const Registers = packed struct {
    LCDC: packed struct {
        enable_bg_and_window: bool,
        obj_enable: bool,
        obj_size_mode: enum(u1) {
            Sprite8x8,
            Sprite8x16,
        },
        bg_tile_map_area: enum(u1) {
            Mode9800to9BFF,
            Mode9C00to9FFF,
        },
        bg_and_window_tile_data_area: enum(u1) {
            ModeSigned8800to97FF,
            ModeUnsigned8000to8FFF,
        },
        enable_window: bool,
        window_tile_map_area: enum(u1) {
            Mode9800to9BFF,
            Mode9C00to9FFF,
        },
        enable_lcd_and_ppu: bool,
    },
    STAT: packed struct {
        ppu_mode: enum(u2) {
            HBlank,
            VBlank,
            ScanOAM,
            Drawing,
        },
        lyc_equal_ly: bool,
        enable_hblank_interrupt: bool,
        enable_vblank_interrupt: bool,
        enable_scan_oam_interrupt: bool,
        enable_lyc_interrupt: bool,
        _unused: u1,
    },
    SCY: u8,
    SCX: u8,
    LY: u8,
    LYC: u8,
    DMA: u8,
    BGP: Palette,
    OBP0: Palette,
    OBP1: Palette,
    WY: u8,
    WX: u8,
    KEY0: u8,
    KEY1: u8,
    _unused_4E: u8,
    VBK: u8,
};

pub const Palette = packed struct {
    id_0_color: u2,
    id_1_color: u2,
    id_2_color: u2,
    id_3_color: u2,
};

pub const TileMapPosition = packed struct {
    x: u8,
    y: u8,
};

pub const TileLocalPosition = packed struct {
    pixel_x: u3,
    tile_x: u5,
    pixel_y: u3,
    tile_y: u5,
};

pub const SpriteTileInfo = struct {
    pixel_x: u3,
    pixel_y: u3,
    tile_index: u8,
};
