const std = @import("std");
const emulator = @import("mod.zig");

pub const Keys = packed struct {
    dpad: packed union {
        pressed: packed struct {
            right: bool,
            left: bool,
            up: bool,
            down: bool,
        },
        pressed_mask: u4,
    },
    buttons: packed union {
        pressed: packed struct {
            a: bool,
            b: bool,
            select: bool,
            start: bool,
        },
        pressed_mask: u4,
    },
};

pub fn update_state(gb: *emulator.EmulatorContext) void {
    gb.memory_map.JOYP.released_state = switch (gb.memory_map.JOYP.input_selector) {
        .Both => ~(gb.keys.buttons.pressed_mask | gb.keys.dpad.pressed_mask),
        .Buttons => ~gb.keys.buttons.pressed_mask,
        .DPad => ~gb.keys.dpad.pressed_mask,
        .None => 0xf,
    };
}
