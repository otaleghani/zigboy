const std = @import("std");
const assert = std.debug.assert;
const cart_types = @import("types.zig");
pub const CartridgeContext = cart_types.CartridgeContext;
pub const CartridgeHeader = cart_types.CartridgeHeader;
const getCartridgeType = cart_types.getCartridgeType;
const getLicenceeName = cart_types.getLicenceeName;
const getCartridgeProperties = cart_types.getCartridgeProperties;

const mbc = @import("mbc/mod.zig");
pub const readByteRam = mbc.readByteRam;
pub const readByteBank0 = mbc.readByteBank0;
pub const readByteBankX = mbc.readByteBankX;
pub const writeByteRom = mbc.writeByteRom;
pub const writeByteRam = mbc.writeByteRam;

pub const max_rom_byte_size = 8 * 1024 * 1024;
pub const rom_bank_size_bytes = 16 * 1024;
pub const ram_bank_size_bytes = 16 * 1024;

const logo_size_bytes = 48;
const cart_header_offset_bytes = 0x100;
const cart_header_size_bytes = 0x50;

pub fn debugPrint(context: *CartridgeContext) void {
    std.debug.print("Title    : {s}\n", .{context.header.title});
    std.debug.print("Type     : {any} ({s})\n", .{
        context.header.cart_type,
        getCartridgeType(context.header.cart_type),
    });

    const size: u5 = @intCast(context.header.rom_size);
    std.debug.print("ROM Size : {d} KB\n", .{@as(u32, 32) << size});
    std.debug.print("RAM Size : {x:0>2}\n", .{context.header.ram_size});
    std.debug.print("LIC Code : {x:0>2} ({s})\n", .{
        context.header.licensee_code,
        getLicenceeName(context.header.licensee_code),
    });
    std.debug.print("ROM Vers : {x:0>2}\n", .{context.header.version});
}

pub fn createCartridgeContext(allocator: std.mem.Allocator, cart_rom: []u8) !CartridgeContext {
    const cart_header: *CartridgeHeader = @ptrCast(@alignCast(cart_rom[0x100..].ptr));

    const rom_bank_count = switch (cart_header.rom_size) {
        0...8 => |value| @as(u10, 1) << @intCast(value + 1),
        else => unreachable,
    };
    const rom_size_bytes = @as(usize, rom_bank_count) * rom_bank_size_bytes;
    assert(cart_rom.len == rom_size_bytes);

    const ram_bank_count: u5 = switch (cart_header.ram_size) {
        0 => 0,
        2 => 1,
        3 => 4,
        4 => 16,
        5 => 8,
        else => unreachable,
    };
    const ram_size_bytes = @as(usize, ram_bank_count) * ram_bank_size_bytes;

    const properties = getCartridgeProperties(cart_header.cart_type);
    assert(properties.has_ram == (ram_bank_count != 0));

    return CartridgeContext{
        .rom = cart_rom,
        .header = cart_header,
        .rom_bank_count = rom_bank_count,
        .ram_bank_count = ram_bank_count,
        .mbc_state = try mbc.createMbcContext(allocator, properties.mbc_type, ram_size_bytes, rom_size_bytes),
    };
}

pub fn destroyCartridgeContext(allocator: std.mem.Allocator, cart: *CartridgeContext) void {
    mbc.destroyMbcContext(allocator, cart.mbc_state);
}
