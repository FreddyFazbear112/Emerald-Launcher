# Emerald Garden - iOS Port

Proof of concept iOS port of Emerald Garden, a dual-screen Sonic game with Chao Garden integration.

## Architecture

This is a minimal iOS SwiftUI port demonstrating the UI layer. The full port would require:

### Current State (Proof of Concept)
- ✅ Basic SwiftUI app structure
- ✅ Xcode project configuration
- ✅ Main menu UI (Random Level, Level Select, Chao Garden)
- ✅ Landscape orientation support
- ✅ iPad and iPhone support

### Required for Full Port

#### 1. Swift UI Layer (Replace Kotlin/Android)
- Port ~50 Kotlin files to Swift:
  - HomeActivity.kt → HomeView.swift
  - GameActivity.kt → GameView.swift
  - GardenActivity.kt → GardenView.swift
  - And 47 more files...
- Replace Jetpack Compose with SwiftUI
- Replace Android-specific APIs with iOS equivalents:
  - SharedPreferences → UserDefaults
  - File system → FileManager
  - Content providers → UIDocumentPicker

#### 2. Native C++ Emulators
- **BlastEm (Genesis emulator)**: Cross-compile for iOS ARM64
  - Currently built for Android with NDK
  - Needs iOS build with Xcode toolchain
  - Libretro core integration
- **Dolphin (GameCube emulator)**: Cross-compile for iOS ARM64
  - Currently built for Android with NDK + CMake
  - Needs iOS build with Xcode + CMake
  - Heavy C++ codebase, significant effort

#### 3. Build System
- Android: Gradle + CMake
- iOS: Xcode + Swift Package Manager/CocoaPods
- Create unified build scripts or separate per-platform

#### 4. Platform-Specific Features
- Android dual-screen → iOS single-screen adaptation
- Game controller support (Game Controller framework)
- File import (UIDocumentPicker for ROM/disc files)
- Screen management (iPhone vs iPad layouts)

## Building the Proof of Concept

```bash
# Open in Xcode
open EmeraldGarden.xcodeproj

# Or build from command line
xcodebuild -project EmeraldGarden.xcodeproj -scheme EmeraldGarden -configuration Debug
```

## Next Steps for Full Port

1. **Port Core Logic**: Create Swift equivalents of Kotlin business logic
2. **Build Emulators**: Set up iOS builds for BlastEm and Dolphin
3. **Integration**: Connect Swift UI to C++ emulators via Swift-C interop
4. **Testing**: Test on real iOS devices (requires Apple Developer account)
5. **CI/CD**: Set up GitHub Actions for automated iOS builds

## Challenges

- **BlastEm**: Genesis emulator needs iOS ARM64 build
- **Dolphin**: Large C++ codebase, complex dependencies
- **Emulator Integration**: Swift-C interop for libretro cores
- **Code Signing**: Requires Apple Developer account ($99/year)
- **App Store**: Must pass Apple's review process
- **Dual-screen adaptation**: Android dual-screen → iOS single-screen

## License

Based on Emerald Garden (GPLv3). See the original repository for full license details.

## Credits

- Original Emerald Garden: https://github.com/TheCDJohnson/emerald-garden
- BlastEm: https://github.com/libretro/blastem
- Dolphin: https://github.com/dolphin-emu/dolphin
