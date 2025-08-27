const std = @import("std");
const CartridgeType = @import("../types.zig").CartridgeType;
const CartridgeContext = @import("../types.zig").CartridgeContext;
const MbcContext = @import("../types.zig").MbcContext;
const mbc_1 = @import("mbc_1.zig");
const mbc_2 = @import("mbc_2.zig");
const rom_bank_size_bytes = @import("../mod.zig").rom_bank_size_bytes;

pub fn createMbcContext(allocator: std.mem.Allocator, mbc_type: CartridgeType, ram_size: usize, rom_size: usize) !MbcContext {
    switch (mbc_type) {
        .ROM_ONLY => {
            return .{ .ROM_ONLY = undefined };
        },
        .MBC1 => {
            const ram = try allocator.alloc(u8, ram_size);
            errdefer allocator.free(ram);
            return .{ .MBC1 = mbc_1.Mbc1State{ .ram = ram, .rom_address_mask = @intCast(rom_size - 1) } };
        },
        .MBC2 => {
            const nibble_ram = try allocator.alloc(u4, 512);
            errdefer allocator.free(nibble_ram);
            return .{ .MBC2 = mbc_2.Mbc2State{ .nibble_ram = nibble_ram } };
        },
        else => {
            return .{ .ROM_ONLY = undefined };
            // std.debug.panic("Not supported MbcState: {s}", @tagName(mbc_type));
        },
    }
}

pub fn destroyMbcContext(allocator: std.mem.Allocator, mbc_state: MbcContext) void {
    switch (mbc_state) {
        .ROM_ONLY => {},
        .MBC1 => |mbc1| {
            allocator.free(mbc1.ram);
        },
        .MBC2 => |mbc2| {
            allocator.free(mbc2.nibble_ram);
        },
        else => {
            // std.debug.panic("Not supported MbcState: {s}", @tagName(mbc_state));
        },
    }
}

pub fn readByteBank0(cart: *const CartridgeContext, address: u14) u8 {
    switch (cart.mbc_state) {
        .ROM_ONLY, .MBC2 => {
            return cart.rom[address];
        },
        .MBC1 => |mbc1| {
            const rom_address = mbc_1.getRomAddress(address, mbc1, 0);
            return cart.rom[rom_address];
        },
        else => unreachable,
    }
}

pub fn readByteBankX(cart: *const CartridgeContext, address: u14) u8 {
    switch (cart.mbc_state) {
        .ROM_ONLY => {
            return cart.rom[@as(u15, address) + rom_bank_size_bytes];
        },
        .MBC1 => |mbc1| {
            const rom_address = mbc_1.getRomAddress(address, mbc1, mbc1.current_rom_bank);
            return cart.rom[rom_address];
        },
        .MBC2 => |mbc2| {
            const banked_address = @as(u21, address) + @as(u21, mbc2.current_rom_bank) * rom_bank_size_bytes;
            return cart.rom[banked_address];
        },
        else => unreachable,
    }
}

pub fn writeByteRom(cart: *CartridgeContext, address: u15, value: u8) void {
    switch (cart.mbc_state) {
        .ROM_ONLY => {},
        .MBC1 => |*mbc1| switch (address) {
            0x0000...0x1fff => { // RAM Enable
                mbc1.ram_enable = @as(u4, @truncate(value)) == 0xa;
            },
            0x2000...0x3fff => { // ROM Bank number
                const bank_number: u5 = @truncate(@max(value, 1));
                mbc1.current_rom_bank = bank_number;
            },
            0x4000...0x5fff => { // RAM Bank number
                const bank_number: u2 = @truncate(value);
                mbc1.current_ram_bank = bank_number;
            },
            0x6000...0x7fff => { // Banking mode
                const mode: u1 = @truncate(value);
                mbc1.banking_mode = @enumFromInt(mode);
            },
        },
        .MBC2 => |*mbc2| switch (address) {
            0x0000...0x3fff => {
                const rom_control = (address & 0x10) != 0;
                if (rom_control) {
                    const bank_number: u4 = @truncate(@max(value % cart.rom_bank_count, 1));
                    mbc2.current_rom_bank = bank_number;
                } else {
                    mbc2.ram_enable = value == 0x0a;
                }
            },
            0x4000...0x7fff => {},
        },
        else => unreachable,
    }
}

pub fn readByteRam(cart: *const CartridgeContext, address: u13) u8 {
    switch (cart.mbc_state) {
        .ROM_ONLY => unreachable,
        .MBC1 => |mbc1| {
            if (mbc1.ram_enable) {
                std.debug.assert(cart.ram_bank_count != 0);

                const ram_address = mbc_1.getRamAddress(address, mbc1);
                return mbc1.ram[ram_address];
            } else {
                return 0xff;
            }
        },
        .MBC2 => |mbc2| {
            std.debug.assert(mbc2.ram_enable);
            return mbc2.nibble_ram[address];
        },
        else => unreachable,
    }
}

pub fn writeByteRam(cart: *CartridgeContext, address: u13, value: u8) void {
    switch (cart.mbc_state) {
        .ROM_ONLY => unreachable,
        .MBC1 => |mbc1| {
            if (mbc1.ram_enable) {
                std.debug.assert(cart.ram_bank_count != 0);

                const ram_address = mbc_1.getRamAddress(address, mbc1);
                mbc1.ram[ram_address] = value;
            }
        },
        .MBC2 => |mbc2| {
            std.debug.assert(mbc2.ram_enable);
            mbc2.nibble_ram[address] = @truncate(value);
        },
        else => unreachable,
    }
}
