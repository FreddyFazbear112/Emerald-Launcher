#include "EmulatorHost.h"
#include "../Vendor/clownmdemu-libretro/libretro-common/include/libretro.h"
#include <stdatomic.h>
#include <pthread.h>
#include <string.h>
#include <stdio.h>
#include <limits.h>

#define FRAME_MAX_W 512
#define FRAME_MAX_H 480
#define AUDIO_RING_FRAMES 32768u
#define AUDIO_RING_MASK (AUDIO_RING_FRAMES - 1u)

static uint32_t pixels[FRAME_MAX_W * FRAME_MAX_H];
static unsigned frame_width = 320, frame_height = 224;
static pthread_mutex_t frame_lock = PTHREAD_MUTEX_INITIALIZER;
static bool running = false;
static bool paused = false;
static bool core_initialized = false;
static atomic_bool buttons[RETRO_DEVICE_ID_JOYPAD_R3 + 1];
static int16_t audio_ring[AUDIO_RING_FRAMES * 2];
static atomic_uint audio_head = 0;
static atomic_uint audio_tail = 0;
static unsigned audio_sample_rate = 44100;
static double game_frame_rate = 60.0;
static char system_directory[PATH_MAX];
static char save_directory[PATH_MAX];
static char current_sram_path[PATH_MAX];

static bool environment_callback(unsigned command, void *data) {
    switch (command) {
        case RETRO_ENVIRONMENT_SET_PIXEL_FORMAT:
            return data && (*(enum retro_pixel_format *)data == RETRO_PIXEL_FORMAT_XRGB8888);
        case RETRO_ENVIRONMENT_GET_CAN_DUPE:
            if (data) { *(bool *)data = true; return true; }
            return false;
        case RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY:
        case RETRO_ENVIRONMENT_GET_CORE_ASSETS_DIRECTORY:
            if (data && system_directory[0]) { *(const char **)data = system_directory; return true; }
            return false;
        case RETRO_ENVIRONMENT_GET_SAVE_DIRECTORY:
            if (data && save_directory[0]) { *(const char **)data = save_directory; return true; }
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
    if (!data || width == 0 || height == 0 || width > FRAME_MAX_W || height > FRAME_MAX_H) return;
    pthread_mutex_lock(&frame_lock);
    for (unsigned y = 0; y < height; ++y)
        memcpy(pixels + y * FRAME_MAX_W, (const uint8_t *)data + y * pitch, width * sizeof(uint32_t));
    frame_width = width;
    frame_height = height;
    pthread_mutex_unlock(&frame_lock);
}

static void audio_sample_callback(int16_t left, int16_t right) {
    const int16_t sample[2] = { left, right };
    uint32_t head = atomic_load_explicit(&audio_head, memory_order_relaxed);
    uint32_t tail = atomic_load_explicit(&audio_tail, memory_order_acquire);
    if (head - tail >= AUDIO_RING_FRAMES) return;
    audio_ring[(head & AUDIO_RING_MASK) * 2] = sample[0];
    audio_ring[(head & AUDIO_RING_MASK) * 2 + 1] = sample[1];
    atomic_store_explicit(&audio_head, head + 1, memory_order_release);
}

static size_t audio_batch_callback(const int16_t *data, size_t frames) {
    if (!data) return 0;
    uint32_t head = atomic_load_explicit(&audio_head, memory_order_relaxed);
    uint32_t tail = atomic_load_explicit(&audio_tail, memory_order_acquire);
    size_t available = AUDIO_RING_FRAMES - (size_t)(head - tail);
    size_t count = frames < available ? frames : available;
    for (size_t i = 0; i < count; ++i) {
        uint32_t slot = (head + (uint32_t)i) & AUDIO_RING_MASK;
        audio_ring[slot * 2] = data[i * 2];
        audio_ring[slot * 2 + 1] = data[i * 2 + 1];
    }
    atomic_store_explicit(&audio_head, head + (uint32_t)count, memory_order_release);
    return count;
}

static void input_poll_callback(void) {}
static int16_t input_state_callback(unsigned port, unsigned device, unsigned index, unsigned id) {
    (void)index;
    if (port != 0 || device != RETRO_DEVICE_JOYPAD || id > RETRO_DEVICE_ID_JOYPAD_R3) return 0;
    return atomic_load_explicit(&buttons[id], memory_order_relaxed) ? 1 : 0;
}

bool sonic_emulator_set_directories(const char *system_path, const char *save_path) {
    if (!system_path || !save_path || !system_path[0] || !save_path[0]) return false;
    if (snprintf(system_directory, sizeof(system_directory), "%s", system_path) >= (int)sizeof(system_directory)) return false;
    if (snprintf(save_directory, sizeof(save_directory), "%s", save_path) >= (int)sizeof(save_directory)) return false;
    return true;
}

static void load_save_ram(const char *rom_path) {
    current_sram_path[0] = '\0';
    const char *base = strrchr(rom_path, '/');
    base = base ? base + 1 : rom_path;
    char name[PATH_MAX];
    if (snprintf(name, sizeof(name), "%s", base) >= (int)sizeof(name)) return;
    char *extension = strrchr(name, '.');
    if (extension) *extension = '\0';
    if (snprintf(current_sram_path, sizeof(current_sram_path), "%s/%s.srm", save_directory, name) >= (int)sizeof(current_sram_path)) {
        current_sram_path[0] = '\0';
        return;
    }
    void *memory = retro_get_memory_data(RETRO_MEMORY_SAVE_RAM);
    size_t size = retro_get_memory_size(RETRO_MEMORY_SAVE_RAM);
    if (!memory || size == 0) return;
    FILE *file = fopen(current_sram_path, "rb");
    if (!file) return;
    bool size_matches = fseek(file, 0, SEEK_END) == 0 && ftell(file) == (long)size && fseek(file, 0, SEEK_SET) == 0;
    if (size_matches) (void)fread(memory, 1, size, file);
    fclose(file);
}

void sonic_emulator_save_memory(void) {
    if (!running || !current_sram_path[0]) return;
    void *memory = retro_get_memory_data(RETRO_MEMORY_SAVE_RAM);
    size_t size = retro_get_memory_size(RETRO_MEMORY_SAVE_RAM);
    if (!memory || size == 0) return;
    char temporary_path[PATH_MAX];
    if (snprintf(temporary_path, sizeof(temporary_path), "%s.tmp", current_sram_path) >= (int)sizeof(temporary_path)) return;
    FILE *file = fopen(temporary_path, "wb");
    if (!file) return;
    bool complete = fwrite(memory, 1, size, file) == size && fflush(file) == 0;
    if (fclose(file) != 0) complete = false;
    if (complete) {
        if (rename(temporary_path, current_sram_path) != 0) remove(temporary_path);
    } else {
        remove(temporary_path);
    }
}

bool sonic_emulator_start(const char *rom_path) {
    if (running) sonic_emulator_shutdown();
    if (!rom_path || !rom_path[0]) return false;
    pthread_mutex_lock(&frame_lock);
    memset(pixels, 0, sizeof(pixels));
    frame_width = 320;
    frame_height = 224;
    pthread_mutex_unlock(&frame_lock);
    for (unsigned i = 0; i <= RETRO_DEVICE_ID_JOYPAD_R3; ++i)
        atomic_store_explicit(&buttons[i], false, memory_order_relaxed);
    atomic_store_explicit(&audio_head, 0, memory_order_relaxed);
    atomic_store_explicit(&audio_tail, 0, memory_order_relaxed);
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
    if (!retro_load_game(&game)) {
        retro_deinit();
        core_initialized = false;
        return false;
    }

    load_save_ram(rom_path);

    struct retro_system_av_info av_info = {0};
    retro_get_system_av_info(&av_info);
    if (av_info.timing.sample_rate >= 8000.0 && av_info.timing.sample_rate <= 192000.0)
        audio_sample_rate = (unsigned)(av_info.timing.sample_rate + 0.5);
    if (av_info.timing.fps >= 20.0 && av_info.timing.fps <= 240.0)
        game_frame_rate = av_info.timing.fps;
    running = true;
    return true;
}

void sonic_emulator_run_frame(void) {
    if (running && !paused) retro_run();
}

void sonic_emulator_set_paused(bool value) { paused = value; }

void sonic_emulator_set_button(unsigned button, bool pressed) {
    if (button <= RETRO_DEVICE_ID_JOYPAD_R3)
        atomic_store_explicit(&buttons[button], pressed, memory_order_relaxed);
}

bool sonic_emulator_copy_frame(uint32_t *destination, size_t capacity, unsigned *width, unsigned *height) {
    if (!destination || !width || !height) return false;
    pthread_mutex_lock(&frame_lock);
    unsigned w = frame_width, h = frame_height;
    if ((size_t)w * h > capacity) {
        pthread_mutex_unlock(&frame_lock);
        return false;
    }
    for (unsigned y = 0; y < h; ++y)
        memcpy(destination + y * w, pixels + y * FRAME_MAX_W, w * sizeof(uint32_t));
    *width = w;
    *height = h;
    pthread_mutex_unlock(&frame_lock);
    return true;
}

unsigned sonic_emulator_audio_sample_rate(void) { return audio_sample_rate; }
double sonic_emulator_frame_rate(void) { return game_frame_rate; }

void sonic_emulator_read_audio(float *output, size_t frames) {
    if (!output) return;
    uint32_t tail = atomic_load_explicit(&audio_tail, memory_order_relaxed);
    uint32_t head = atomic_load_explicit(&audio_head, memory_order_acquire);
    size_t available = (size_t)(head - tail);
    size_t count = frames < available ? frames : available;
    for (size_t i = 0; i < count; ++i) {
        uint32_t slot = (tail + (uint32_t)i) & AUDIO_RING_MASK;
        output[i * 2] = (float)audio_ring[slot * 2] / 32768.0f;
        output[i * 2 + 1] = (float)audio_ring[slot * 2 + 1] / 32768.0f;
    }
    for (size_t i = count; i < frames; ++i) {
        output[i * 2] = 0.0f;
        output[i * 2 + 1] = 0.0f;
    }
    atomic_store_explicit(&audio_tail, tail + (uint32_t)count, memory_order_release);
}

void sonic_emulator_shutdown(void) {
    if (running) { sonic_emulator_save_memory(); retro_unload_game(); running = false; }
    current_sram_path[0] = '\0';
    if (core_initialized) { retro_deinit(); core_initialized = false; }
    for (unsigned i = 0; i <= RETRO_DEVICE_ID_JOYPAD_R3; ++i)
        atomic_store_explicit(&buttons[i], false, memory_order_relaxed);
    paused = false;
    atomic_store_explicit(&audio_head, 0, memory_order_relaxed);
    atomic_store_explicit(&audio_tail, 0, memory_order_relaxed);
}
