#ifndef EMULATOR_HOST_H
#define EMULATOR_HOST_H
#include <stdbool.h>
#include <stdint.h>
bool sonic_emulator_start(const char *rom_path);
void sonic_emulator_run_frame(void);
void sonic_emulator_set_paused(bool paused);
void sonic_emulator_set_button(unsigned button, bool pressed);
const uint32_t *sonic_emulator_framebuffer(void);
unsigned sonic_emulator_frame_width(void);
unsigned sonic_emulator_frame_height(void);
void sonic_emulator_shutdown(void);
#endif
