#ifndef EMULATOR_BRIDGE_H
#define EMULATOR_BRIDGE_H

#include <stdint.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

// Genesis Emulator (BlastEm) Interface
typedef struct {
    void* context;
    bool initialized;
} GenesisEmulator;

// GameCube Emulator (Dolphin) Interface
typedef struct {
    void* context;
    bool initialized;
} GameCubeEmulator;

// Common Emulator Callbacks
typedef void (*FrameCallback)(const uint32_t* frame, int width, int height, void* userdata);
typedef void (*AudioCallback)(const int16_t* samples, int count, void* userdata);

// Genesis Emulator Functions
GenesisEmulator* genesis_create(void);
void genesis_destroy(GenesisEmulator* emu);
bool genesis_load_rom(GenesisEmulator* emu, const uint8_t* data, size_t size);
void genesis_reset(GenesisEmulator* emu);
void genesis_run_frame(GenesisEmulator* emu);
void genesis_set_frame_callback(GenesisEmulator* emu, FrameCallback callback, void* userdata);
void genesis_set_audio_callback(GenesisEmulator* emu, AudioCallback callback, void* userdata);
uint8_t* genesis_get_memory(GenesisEmulator* emu, size_t* size);
uint32_t genesis_read_memory(GenesisEmulator* emu, uint32_t address);
void genesis_write_memory(GenesisEmulator* emu, uint32_t address, uint32_t value);
void genesis_set_input(GenesisEmulator* emu, uint16_t buttons);

// GameCube Emulator Functions
GameCubeEmulator* gamecube_create(void);
void gamecube_destroy(GameCubeEmulator* emu);
bool gamecube_load_disc(GameCubeEmulator* emu, const char* path);
void gamecube_reset(GameCubeEmulator* emu);
void gamecube_run_frame(GameCubeEmulator* emu);
void gamecube_set_frame_callback(GameCubeEmulator* emu, FrameCallback callback, void* userdata);
void gamecube_set_audio_callback(GameCubeEmulator* emu, AudioCallback callback, void* userdata);
uint8_t* gamecube_get_memory(GameCubeEmulator* emu, size_t* size);
uint32_t gamecube_read_memory(GameCubeEmulator* emu, uint32_t address);
void gamecube_write_memory(GameCubeEmulator* emu, uint32_t address, uint32_t value);
void gamecube_set_input(GameCubeEmulator* emu, uint32_t controller_state);

#ifdef __cplusplus
}
#endif

#endif // EMULATOR_BRIDGE_H
