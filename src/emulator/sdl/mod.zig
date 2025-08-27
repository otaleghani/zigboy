const config = @import("config");
const std = @import("std");
const cpu = @import("../cpu/mod.zig");
const emulator = @import("../mod.zig");
const processor = @import("../cpu/processor/mod.zig");
const ppu = @import("../ppu/mod.zig");
const c = @cImport({
    @cInclude("SDL3/SDL.h");
});

const target_fps: f64 = 59.7275;
const target_frame_duration_ns: u64 = @as(u64, @intFromFloat(1_000_000_000.0 / target_fps));
const scale = 4;

const SdlContext = struct {
    window: *c.SDL_Window,
    renderer: *c.SDL_Renderer,
    texture: *c.SDL_Texture,
    audio_stream: ?*c.struct_SDL_AudioStream,
};

fn createSdlContext() !SdlContext {
    if (!c.SDL_Init(c.SDL_INIT_VIDEO | c.SDL_INIT_AUDIO | c.SDL_INIT_EVENTS)) {
        c.SDL_Log("Unable to initialize SDL: %s", c.SDL_GetError());
        return error.SDLInitializationFailed;
    }
    errdefer c.SDL_Quit();

    const window_width: usize = ppu.screen_width * scale;
    const window_height: usize = ppu.screen_height * scale;

    const window = c.SDL_CreateWindow("Gameboy Emu", @as(c_int, @intCast(window_width)), @as(c_int, @intCast(window_height)), 0) orelse {
        c.SDL_Log("Unable to create window: %s", c.SDL_GetError());
        return error.SDLInitializationFailed;
    };
    errdefer c.SDL_DestroyWindow(window);

    if (!c.SDL_SetHint(c.SDL_HINT_RENDER_VSYNC, "1")) {
        c.SDL_Log("Unable to set hint: %s", c.SDL_GetError());
        return error.SDLInitializationFailed;
    }

    const renderer = c.SDL_CreateRenderer(window, null) orelse {
        c.SDL_Log("Unable to create renderer: %s", c.SDL_GetError());
        return error.SDLInitializationFailed;
    };
    errdefer c.SDL_DestroyRenderer(renderer);

    const texture = c.SDL_CreateTexture(renderer, c.SDL_PIXELFORMAT_ARGB8888, c.SDL_TEXTUREACCESS_STATIC, ppu.screen_width, ppu.screen_height);
    _ = c.SDL_SetTextureScaleMode(texture, c.SDL_SCALEMODE_NEAREST);

    // Audio
    var desired_spec = c.SDL_AudioSpec{
        .format = c.SDL_AUDIO_F32LE,
        .freq = 44100,
        .channels = 2,
    };

    var audio_device_stream: ?*c.struct_SDL_AudioStream = null;

    if (config.enable_apu) {
        audio_device_stream = c.SDL_OpenAudioDeviceStream(c.SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &desired_spec, null, null);
        if (audio_device_stream == null) {
            c.SDL_Log("Could not to open audio: %s", c.SDL_GetError());
            return error.SDLInitializationFailed;
        }

        const audio_device_id = c.SDL_GetAudioStreamDevice(audio_device_stream);
        var obtained_spec: c.SDL_AudioSpec = undefined;

        if (!c.SDL_GetAudioDeviceFormat(audio_device_id, &obtained_spec, null)) {
            c.SDL_Log("Could not get audio format: %s", c.SDL_GetError());
            return error.SDLInitializationFailed;
        }

        if (!c.SDL_ResumeAudioDevice(audio_device_id)) {
            c.SDL_Log("Could not get audio device to resume: %s", c.SDL_GetError());
            return error.SDLInitializationFailed;
        }
    }

    return .{
        .window = window,
        .renderer = renderer,
        .texture = texture,
        .audio_stream = audio_device_stream,
    };
}

fn destroySdlContext(sdl_context: SdlContext) void {
    c.SDL_DestroyTexture(sdl_context.texture);
    c.SDL_DestroyRenderer(sdl_context.renderer);
    c.SDL_DestroyWindow(sdl_context.window);
    c.SDL_DestroyAudioStream(sdl_context.audio_stream);
    c.SDL_Quit();
}

pub fn executeMainLoop(allocator: std.mem.Allocator, gb: *emulator.EmulatorContext) !void {
    const sdl_context = try createSdlContext();
    defer destroySdlContext(sdl_context);

    const title_string = try allocator.alloc(u8, 1024);
    defer allocator.free(title_string);

    const backbuffer = try allocator.alloc(u32, ppu.screen_width * ppu.screen_height);
    defer allocator.free(backbuffer);

    var frame_index: u32 = 0;

    var last_frame_time = c.SDL_GetPerformanceCounter();
    const perf_freq = c.SDL_GetPerformanceFrequency();

    main_loop: while (true) {
        while (!gb.ppu.has_frame_to_consume) {
            var sdlEvent: c.SDL_Event = undefined;
            while (c.SDL_PollEvent(&sdlEvent)) {
                switch (sdlEvent.type) {
                    c.SDL_EVENT_QUIT => {
                        break :main_loop;
                    },
                    c.SDL_EVENT_MOUSE_BUTTON_UP => {},
                    c.SDL_EVENT_KEY_DOWN, c.SDL_EVENT_KEY_UP => {
                        const key_sym = sdlEvent.key.key;
                        const pressed = sdlEvent.type == c.SDL_EVENT_KEY_DOWN;

                        switch (key_sym) {
                            c.SDLK_D => gb.keys.dpad.pressed.right = pressed,
                            c.SDLK_A => gb.keys.dpad.pressed.left = pressed,
                            c.SDLK_W => gb.keys.dpad.pressed.up = pressed,
                            c.SDLK_S => gb.keys.dpad.pressed.down = pressed,
                            c.SDLK_Z => gb.keys.buttons.pressed.a = pressed,
                            c.SDLK_X => gb.keys.buttons.pressed.b = pressed,
                            c.SDLK_P => gb.keys.buttons.pressed.select = pressed,
                            c.SDLK_RETURN => gb.keys.buttons.pressed.start = pressed,
                            c.SDLK_ESCAPE => {
                                break :main_loop;
                            },
                            else => {},
                        }
                    },
                    else => {},
                }
            }

            for (0..2000) |_| {
                try cpu.step(gb);
            }

            if (config.enable_apu) {
                const samples = cpu.readAudioSample(gb);
                const sample_bytes = std.mem.sliceAsBytes(samples);
                if (!c.SDL_PutAudioStreamData(sdl_context.audio_stream, sample_bytes.ptr, @intCast(sample_bytes.len))) {
                    c.SDL_Log("Could not queue audio: %s", c.SDL_GetError());
                    return error.SDLInitializationFailed;
                }
            }
        }

        gb.ppu.has_frame_to_consume = false;
        for (backbuffer, gb.screen_output) |*out, in| {
            out.* = in;
            out.* = switch (in) {
                0 => 0xFF909090,
                1 => 0xFF606060,
                2 => 0xFF404040,
                3 => 0xFF101010,
                else => 0xFFFF0000,
            };
        }

        _ = c.SDL_UpdateTexture(sdl_context.texture, null, @ptrCast(backbuffer.ptr), ppu.screen_width * scale);
        _ = c.SDL_RenderTexture(sdl_context.renderer, sdl_context.texture, null, null);
        _ = c.SDL_RenderPresent(sdl_context.renderer);

        const frame_work_end_time = c.SDL_GetPerformanceCounter();
        const frame_duration_ticks = frame_work_end_time - last_frame_time;
        const elapsed_ns = @as(u64, @intFromFloat(@as(f64, @floatFromInt(frame_duration_ticks)) * 1_000_000_000.0 / @as(f64, @floatFromInt(perf_freq))));

        if (elapsed_ns < target_frame_duration_ns) {
            const time_to_wait_ms = @as(u32, @intFromFloat(@as(f64, @floatFromInt(target_frame_duration_ns - elapsed_ns)) / 1_000_000.0));
            if (time_to_wait_ms > 1) {
                c.SDL_Delay(time_to_wait_ms - 1);
            }

            const target_ticks = @as(u64, @intFromFloat(@as(f64, @floatFromInt(target_frame_duration_ns)) * (@as(f64, @floatFromInt(perf_freq)) / 1_000_000_000.0)));
            while (c.SDL_GetPerformanceCounter() - last_frame_time < target_ticks) {}
        }

        const frame_end_time = c.SDL_GetPerformanceCounter();
        const actual_duration_ticks = frame_end_time - last_frame_time;

        const actual_fps = if (actual_duration_ticks == 0) 0.0 else @as(f64, @floatFromInt(perf_freq)) / @as(f64, @floatFromInt(actual_duration_ticks));
        _ = std.fmt.bufPrintZ(title_string, "Gameboy Emu | Frame: {d} | FPS: {d:.2}", .{ frame_index, actual_fps }) catch {};
        _ = c.SDL_SetWindowTitle(sdl_context.window, title_string.ptr);

        last_frame_time = frame_end_time;

        frame_index += 1;
    }
}
