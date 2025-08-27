const std = @import("std");
const cartridge = @import("cartridge/mod.zig");
const ppu = @import("ppu/mod.zig");
const apu = @import("apu/mod.zig");
const cpu = @import("cpu/mod.zig");
const memory_map_offsets = cpu.memory_map_offsets;
const bus = @import("cpu/bus.zig");
const sdl = @import("sdl/mod.zig");

const emulator_types = @import("types.zig");
pub const EmulatorContext = emulator_types.EmulatorContext;

pub fn run() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    if (args.len < 2) {
        std.log.err("Usage: {s} [path/to/rom.bin]", .{args[0]});
        return;
    }

    const rom_path = args[1];
    const rom_file = try std.fs.cwd().openFile(rom_path, .{});
    defer rom_file.close();

    const rom_size = try rom_file.getEndPos();
    const rom_data = try allocator.alloc(u8, rom_size);
    defer allocator.free(rom_data);

    _ = try rom_file.readAll(rom_data);
    var cartridgeContext = try cartridge.createCartridgeContext(allocator, rom_data);
    defer cartridge.destroyCartridgeContext(allocator, &cartridgeContext);
    // cartridge.debugPrint(&cartridgeContext);

    var emulatorContext = try createEmulatorContext(allocator, &cartridgeContext);
    defer destroyEmulatorContext(allocator, &emulatorContext);

    try sdl.executeMainLoop(allocator, &emulatorContext);
}

pub fn createEmulatorContext(allocator: std.mem.Allocator, cart_state: *cartridge.CartridgeContext) !EmulatorContext {
    const ram = try allocator.alloc(u8, 8192);
    errdefer allocator.free(ram);

    const vram = try allocator.alloc(u8, 8192);
    errdefer allocator.free(vram);

    const screen_output = try allocator.alloc(u8, ppu.screen_size_bytes);
    errdefer allocator.free(screen_output);

    const audio_ring_buffer = try allocator.alloc(f32, 4096);
    errdefer allocator.free(audio_ring_buffer);

    // http://www.codeslinger.co.uk/pages/projects/gameboy/hardware.html
    var memory_map: cpu.MemoryMap = undefined;
    const memory_bytes = std.mem.asBytes(&memory_map);
    memory_bytes[memory_map_offsets.NR10] = 0x80;
    memory_bytes[memory_map_offsets.NR11] = 0xBF;
    memory_bytes[memory_map_offsets.NR12] = 0xF3;
    memory_bytes[memory_map_offsets.NR14] = 0xBF;
    memory_bytes[memory_map_offsets.NR21] = 0x3F;
    memory_bytes[memory_map_offsets.NR22] = 0x00;
    memory_bytes[memory_map_offsets.NR24] = 0xBF;
    memory_bytes[memory_map_offsets.NR30] = 0x7F;
    memory_bytes[memory_map_offsets.NR31] = 0xFF;
    memory_bytes[memory_map_offsets.NR32] = 0x9F;
    memory_bytes[memory_map_offsets.NR34] = 0xBF;
    memory_bytes[memory_map_offsets.NR41] = 0xFF;
    memory_bytes[memory_map_offsets.NR42] = 0x00;
    memory_bytes[memory_map_offsets.NR43] = 0x00;
    memory_bytes[memory_map_offsets.NR23] = 0xBF;
    memory_bytes[memory_map_offsets.NR50] = 0x77;
    memory_bytes[memory_map_offsets.NR51] = 0xF3;
    memory_bytes[memory_map_offsets.NR52] = 0xF1;
    memory_bytes[memory_map_offsets.LCDC] = 0x91;
    memory_bytes[memory_map_offsets.SCY] = 0x00;
    memory_bytes[memory_map_offsets.SCX] = 0x00;
    memory_bytes[memory_map_offsets.LYC] = 0x00;
    memory_bytes[memory_map_offsets.BGP] = 0xFC;
    memory_bytes[memory_map_offsets.OBP0] = 0xFF;
    memory_bytes[memory_map_offsets.OBP1] = 0xFF;
    memory_bytes[memory_map_offsets.WY] = 0x00;
    memory_bytes[memory_map_offsets.WX] = 0x00;
    memory_bytes[memory_map_offsets.IE] = 0x00;
    memory_map.JOYP.input_selector = .Both;
    memory_map.JOYP._unused = 0b11;
    memory_map.ppu.LY = 0;

    return EmulatorContext{
        .cartridge = cart_state,
        .registers = .{
            .bc = .{ .pair = 0x0013 },
            .de = .{ .pair = 0x00D8 },
            .hl = .{ .pair = 0x014D },
            .af = .{ .pair = 0x01B0 },
            .sp = 0xFFFE,
            .pc = 0x0100,
        },
        .ram = ram,
        .vram = vram,
        .memory_map = memory_map,
        .clock = .{ .t_cycles = 0 },
        .keys = .{ .dpad = .{ .pressed_mask = 0 }, .buttons = .{ .pressed_mask = 0 } },
        .screen_output = screen_output,
        .ppu = ppu.createPpuContext(vram),
        .apu = apu.createApuContext(),
        .audio_ring_buffer = audio_ring_buffer,
    };
}

pub fn destroyEmulatorContext(allocator: std.mem.Allocator, gb: *EmulatorContext) void {
    allocator.free(gb.ram);
    allocator.free(gb.vram);
    allocator.free(gb.screen_output);
    allocator.free(gb.audio_ring_buffer);
}
