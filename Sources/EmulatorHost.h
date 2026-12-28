#ifndef EMULATOR_HOST_H
#define EMULATOR_HOST_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
bool sonic_emulator_set_directories(const char *system_path, const char *save_path);
bool sonic_emulator_start(const char *rom_path);
void sonic_emulator_run_frame(void);
void sonic_emulator_set_paused(bool paused);
void sonic_emulator_save_memory(void);
void sonic_emulator_set_button(unsigned button, bool pressed);
bool sonic_emulator_copy_frame(uint32_t *destination, size_t capacity, unsigned *width, unsigned *height);
unsigned sonic_emulator_audio_sample_rate(void);
double sonic_emulator_frame_rate(void);
void sonic_emulator_read_audio(float *interleaved_stereo, size_t frames);
void sonic_emulator_shutdown(void);
#endif
