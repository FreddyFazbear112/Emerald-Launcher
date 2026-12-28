#include "EmulatorHost.h"
#include "../Vendor/clownmdemu-libretro/libretro-common/include/libretro.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define FRAME_MAX_W 512
#define FRAME_MAX_H 480
static uint32_t pixels[FRAME_MAX_W * FRAME_MAX_H];
static unsigned frame_width = 320, frame_height = 224;
static bool running = false;
static bool paused = false;
static bool buttons[RETRO_DEVICE_ID_JOYPAD_R3 + 1];
static bool core_initialized = false;

static bool environment_callback(unsigned command, void *data) {
    switch (command) {
        case RETRO_ENVIRONMENT_SET_PIXEL_FORMAT:
            return data && (*(enum retro_pixel_format *)data == RETRO_PIXEL_FORMAT_XRGB8888);
        case RETRO_ENVIRONMENT_GET_CAN_DUPE:
            if (data) { *(bool *)data = true; return true; }
            return false;
        case RETRO_ENVIRONMENT_SET_SUPPORT_NO_GAME:
        case RETRO_ENVIRONMENT_SET_MESSAGE:
        case RETRO_ENVIRONMENT_SET_PERFORMANCE_LEVEL:
            return true;
        default:
            return false;
    }
}
static void video_callback(const void *data, unsigned width, unsigned height, size_t pitch) {
    if (!data || width > FRAME_MAX_W || height > FRAME_MAX_H) return;
    frame_width = width; frame_height = height;
    for (unsigned y = 0; y < height; ++y)
        memcpy(pixels + y * FRAME_MAX_W, (const uint8_t *)data + y * pitch, width * sizeof(uint32_t));
}
static void audio_sample_callback(int16_t left, int16_t right) { (void)left; (void)right; }
static size_t audio_batch_callback(const int16_t *data, size_t frames) { (void)data; return frames; }
static void input_poll_callback(void) {}
static int16_t input_state_callback(unsigned port, unsigned device, unsigned index, unsigned id) {
    (void)index;
    if (port != 0 || device != RETRO_DEVICE_JOYPAD || id > RETRO_DEVICE_ID_JOYPAD_R3) return 0;
    return buttons[id] ? 1 : 0;
}

bool sonic_emulator_start(const char *rom_path) {
    if (running) sonic_emulator_shutdown();
    if (!rom_path || !rom_path[0]) return false;
    memset(pixels, 0, sizeof(pixels));
    memset(buttons, 0, sizeof(buttons));
    paused = false;
    retro_set_environment(environment_callback);
    retro_set_video_refresh(video_callback);
    retro_set_audio_sample(audio_sample_callback);
    retro_set_audio_sample_batch(audio_batch_callback);
    retro_set_input_poll(input_poll_callback);
    retro_set_input_state(input_state_callback);
    retro_init();
    core_initialized = true;
    retro_set_controller_port_device(0, RETRO_DEVICE_JOYPAD);
    struct retro_game_info game = {0};
    game.path = rom_path;
    if (!retro_load_game(&game)) { retro_deinit(); core_initialized = false; return false; }
    running = true;
    return true;
}
void sonic_emulator_run_frame(void) { if (running && !paused) retro_run(); }
void sonic_emulator_set_paused(bool value) { paused = value; }
void sonic_emulator_set_button(unsigned button, bool pressed) {
    if (button <= RETRO_DEVICE_ID_JOYPAD_R3) buttons[button] = pressed;
}
const uint32_t *sonic_emulator_framebuffer(void) { return pixels; }
unsigned sonic_emulator_frame_width(void) { return frame_width; }
unsigned sonic_emulator_frame_height(void) { return frame_height; }
void sonic_emulator_shutdown(void) {
    if (running) { retro_unload_game(); running = false; }
    if (core_initialized) { retro_deinit(); core_initialized = false; }
    memset(buttons, 0, sizeof(buttons));
    paused = false;
}
