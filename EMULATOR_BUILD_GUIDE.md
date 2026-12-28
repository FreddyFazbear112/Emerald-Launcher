# Emulator Build Guide for iOS

This document explains what is needed to build and integrate BlastEm and Dolphin emulators for iOS.

## Current Status

**Swift UI Layer**: ✅ Complete
**Emulator Bridge Layer**: ✅ Infrastructure in place
**Actual Emulator Builds**: ❌ NOT IMPLEMENTED (requires 6-9 weeks)

## What Exists Now

- Swift-C bridge headers (`EmulatorBridge.h`)
- Placeholder C++ implementations (`EmulatorBridge.cpp`)
- Swift wrapper (`EmulatorWrapper.swift`)
- Metal renderer scaffold (`EmulatorRenderer`)
- Build script placeholders

## What Needs to Be Done

### 1. BlastEm (Genesis Emulator) - 2-3 weeks

**Reference**: `emerald-garden/tools/build-blastem.sh` (Android build)

**Required Steps**:
1. Clone BlastEm: `git clone https://github.com/libretro/blastem.git`
2. Apply patches from `emerald-garden/genesis/`:
   - `blastem.patch` - 16:9 picture support
   - `wide.c`, `wide.h` - Widescreen rendering
   - `smooth.c`, `smooth.h` - 120 FPS interpolation
3. Configure for iOS ARM64:
   - Use Xcode toolchain instead of Android NDK
   - Target `arm64` architecture
   - iOS SDK headers and libraries
4. Build as static library:
   - Compile with iOS compiler (clang)
   - Link against iOS frameworks
   - Create `.a` or `.framework`
5. Integrate with Xcode:
   - Add to EmeraldGarden.xcodeproj
   - Configure build phases
   - Link with Swift code

**Challenges**:
- BlastEm uses x86-specific code for some features
- Memory layout differences between Android and iOS
- libretro core needs iOS adaptation
- Performance optimization for ARM64

### 2. Dolphin (GameCube Emulator) - 4-6 weeks

**Reference**: `emerald-garden/tools/build-garden.sh` (Android build)

**Required Steps**:
1. Clone Dolphin: `git clone https://github.com/dolphin-emu/dolphin.git`
2. Initialize submodules (20+ dependencies):
   ```bash
   git submodule update --init --recursive
   ```
3. Apply patches from `emerald-garden/garden/patches/dolphin.patch`
4. Build dependencies for iOS:
   - fmt (string formatting)
   - mbedtls (cryptography)
   - imgui (debug UI)
   - OpenGL ES (Metal backend needed)
   - And 15+ more libraries
5. Configure CMake for iOS:
   ```cmake
   -DCMAKE_TOOLCHAIN_FILE=ios.toolchain.cmake
   -DPLATFORM=OS64
   -DARCH=arm64
   ```
6. Build Dolphin core:
   - Disable Vulkan (not supported on iOS)
   - Use Metal for rendering
   - Optimize for mobile performance
7. Integrate with Xcode:
   - Add to project
   - Link static libraries
   - Handle framework dependencies

**Challenges**:
- ~2 million lines of C++ code
- 20+ dependencies each needing iOS builds
- Vulkan → Metal conversion required
- Memory and performance constraints
- Complex build system (CMake with platform-specific configs)

### 3. Swift-C Integration - 2-3 weeks

**Required Steps**:
1. Implement frame callbacks:
   - C++ → Swift bridge for video frames
   - Metal texture conversion
   - Efficient memory transfer
2. Implement audio callbacks:
   - C++ → Swift bridge for audio
   - AVAudioEngine integration
3. Memory management:
   - Safe sharing between Swift and C++
   - ARC vs manual memory management
   - Thread safety
4. Input handling:
   - Game Controller framework → C++
   - Touch controls → C++
5. Performance optimization:
   - Minimize bridge overhead
   - Efficient texture uploads
   - Frame timing

## Build Script Templates

### BlastEm iOS Build (Skeleton)

```bash
#!/bin/bash
# Build BlastEm for iOS ARM64

IOS_SDK=$(xcrun --sdk iphoneos --show-sdk-path)
IOS_CC=$(xcrun --sdk iphoneos --find clang)
IOS_CXX=$(xcrun --sdk iphoneos --find clang++)

# Clone and patch
git clone https://github.com/libretro/blastem.git
cd blastem
patch -p1 < ../genesis/blastem.patch

# Configure for iOS
export CC=$IOS_CC
export CXX=$IOS_CXX
export CFLAGS="-arch arm64 -isysroot $IOS_SDK"
export LDFLAGS="-arch arm64 -isysroot $IOS_SDK"

# Build
make -f Makefile.libretro platform=ios

# Output: libblastem.a
```

### Dolphin iOS Build (Skeleton)

```bash
#!/bin/bash
# Build Dolphin for iOS ARM64

# Clone and init submodules
git clone https://github.com/dolphin-emu/dolphin.git
cd dolphin
git submodule update --init --recursive

# Apply patches
patch -p1 < ../garden/patches/dolphin.patch

# Configure CMake for iOS
cmake -B build-ios \
  -DCMAKE_TOOLCHAIN_FILE=ios.toolchain.cmake \
  -DPLATFORM=OS64 \
  -DARCH=arm64 \
  -DENABLE_VULKAN=OFF \
  -DUSE_METAL=ON \
  -DENABLE_ANALYTICS=OFF \
  -DENABLE_AUTOUPDATE=OFF

# Build
cmake --build build-ios --config Release

# Output: libdolphin.a + dependencies
```

## Testing Requirements

After building, you need:
1. iOS device (simulator has limited performance)
2. Apple Developer account ($99/year)
3. Test ROMs (user-provided)
4. Test disc images (user-provided)
5. Performance profiling
6. Memory leak testing
7. Stability testing

## Alternatives

If building emulators for iOS is too complex:

1. **Use existing iOS emulators**:
   - iGBA (GBA) - might not fit your needs
   - Delta - has Genesis but not GameCube
   
2. **Cloud emulation**:
   - Run emulators on server
   - Stream to iOS device
   - Requires server infrastructure

3. **Web-based approach**:
   - Build emulators as WebAssembly
   - Run in web view
   - Performance limitations

## Summary

To complete the iOS port with actual emulation:

| Component | Effort | Status |
|-----------|--------|--------|
| Swift UI Layer | ✅ Complete | Done |
| Data Models | ✅ Complete | Done |
| Bridge Infrastructure | ✅ Complete | Done |
| BlastEm iOS Build | 2-3 weeks | ❌ Not started |
| Dolphin iOS Build | 4-6 weeks | ❌ Not started |
| Swift-C Integration | 2-3 weeks | ❌ Not started |
| Testing & Optimization | 2-3 weeks | ❌ Not started |
| **Total** | **10-15 weeks** | **~15% complete** |

The infrastructure I've built today provides the foundation. The remaining work is specialized iOS development requiring:
- iOS build system expertise
- C++ cross-compilation experience
- Metal graphics programming
- Swift-C interop knowledge
- Performance optimization skills

This is typically done by an iOS developer with emulator experience, not a general-purpose AI assistant.
