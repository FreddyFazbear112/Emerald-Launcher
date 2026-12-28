# Emerald Launcher - Multi-Platform Port

Porting Emerald Garden (https://github.com/TheCDJohnson/emerald-garden) to multiple platforms: iOS, iPadOS, Windows, and regular Android.

## Current Status

### ✅ Completed
- Repository initialized
- iOS proof of concept created
- Basic SwiftUI app structure
- GitHub Actions workflow for iOS builds
- Documentation and architecture plan

### 🚧 In Progress
- iOS UI layer (Swift replacement for Kotlin)
- Native emulator builds for iOS

### 📋 Planned
- Windows port
- Regular Android (single-screen) adaptation
- iPad-specific optimizations

## Project Structure

```
Emerald-Launcher/
├── EmeraldGarden/              # iOS proof of concept
│   ├── EmeraldGarden/         # Swift source files
│   │   ├── App.swift
│   │   ├── ContentView.swift
│   │   └── Info.plist
│   ├── EmeraldGarden.xcodeproj/
│   └── README.md
├── .github/workflows/
│   └── ios-build.yml          # GitHub Actions for iOS builds
├── build-emulators.sh         # Placeholder for emulator build scripts
└── README.md                  # This file
```

## Architecture Overview

### Original (Android)
- **UI Layer**: Kotlin + Jetpack Compose
- **Native Code**: C++ (BlastEm, Dolphin)
- **Build System**: Gradle + CMake + Android NDK
- **Target**: Dual-screen Android handhelds

### iOS Port (Proof of Concept)
- **UI Layer**: Swift + SwiftUI (partial)
- **Native Code**: C++ (not yet ported)
- **Build System**: Xcode
- **Target**: iPhone and iPad (single-screen)

### What Needs Porting

#### 1. Swift UI Layer (~50 Kotlin files)
| Kotlin File | Status | Swift Equivalent |
|-------------|--------|------------------|
| App.kt | ⏳ Pending | AppManager.swift |
| HomeActivity.kt | ⏳ Pending | HomeView.swift |
| GameActivity.kt | ⏳ Pending | GameView.swift |
| GardenActivity.kt | ⏳ Pending | GardenView.swift |
| 47 more files | ⏳ Pending | TBD |

#### 2. Native Emulators
| Component | Android Build | iOS Build | Status |
|-----------|---------------|-----------|--------|
| BlastEm | NDK (ARM64) | Xcode (ARM64) | ❌ Not started |
| Dolphin | NDK + CMake | Xcode + CMake | ❌ Not started |

#### 3. Platform Integration
| Feature | Android | iOS | Status |
|---------|---------|-----|--------|
| Preferences | SharedPreferences | UserDefaults | ⏳ Pending |
| File System | Android File API | FileManager | ⏳ Pending |
| File Picker | Content Provider | UIDocumentPicker | ⏳ Pending |
| Game Controller | Android Gamepad API | Game Controller | ⏳ Pending |
| Dual Screen | Android API | N/A (single screen) | ⏳ Adaptation needed |

## Building the iOS Proof of Concept

### Prerequisites
- macOS with Xcode 15+
- Apple Developer account (for device testing, not required for simulator)

### Local Build
```bash
# Clone the repository
git clone https://github.com/FreddyFazbear112/Emerald-Launcher.git
cd Emerald-Launcher

# Open in Xcode
open EmeraldGarden/EmeraldGarden.xcodeproj

# Or build from command line
cd EmeraldGarden
xcodebuild -project EmeraldGarden.xcodeproj -scheme EmeraldGarden -configuration Debug
```

### GitHub Actions Build
The `.github/workflows/ios-build.yml` workflow automatically builds the iOS app on:
- Push to main/develop branches
- Pull requests
- Manual trigger via workflow_dispatch

## Original Source

Based on Emerald Garden by TheCDJohnson:
- https://github.com/TheCDJohnson/emerald-garden
- License: GPLv3

## Challenges

### Technical Challenges
1. **Emulator Porting**: BlastEm and Dolphin are complex C++ codebases
2. **Swift-C Interop**: Need to interface Swift UI with C++ emulators
3. **Dual-Screen Adaptation**: Original designed for dual-screen Android handhelds
4. **Performance**: iOS has different performance characteristics

### Platform-Specific Challenges
1. **iOS**: 
   - Requires Apple Developer account ($99/year) for App Store
   - Strict App Store review process
   - Code signing requirements
2. **Windows**:
   - Different UI framework (WinUI/MAUI/UWP)
   - Different build system (Visual Studio)
3. **Regular Android**:
   - Single-screen adaptation
   - Different device capabilities

## Estimated Effort

| Platform | UI Port | Emulator Port | Integration | Testing | Total |
|----------|---------|---------------|-------------|----------|-------|
| iOS | 2-3 weeks | 6-9 weeks | 2-3 weeks | 2-3 weeks | 12-18 weeks |
| Windows | 3-4 weeks | 6-9 weeks | 2-3 weeks | 2-3 weeks | 13-19 weeks |
| Regular Android | 1-2 weeks | 0 weeks (reuse) | 1-2 weeks | 1-2 weeks | 3-6 weeks |

**Note**: These are rough estimates. Actual effort may vary significantly.

## Next Steps

### Immediate (iOS)
1. ✅ Create basic SwiftUI app structure
2. ⏳ Port core Kotlin files to Swift
3. ⏳ Set up BlastEm iOS build
4. ⏳ Set up Dolphin iOS build
5. ⏳ Create Swift-C interop layer
6. ⏳ Integrate emulators with Swift UI
7. ⏳ Test on iOS simulator
8. ⏳ Test on real iOS devices

### Future (Other Platforms)
1. Windows port using MAUI or WinUI
2. Regular Android single-screen adaptation
3. iPad-specific optimizations

## Contributing

This is a complex porting project. Contributions welcome in:
- Swift UI porting
- iOS emulator builds
- Windows UI frameworks
- Build automation
- Testing

## License

This project is based on Emerald Garden (GPLv3). See the original repository for full license details.

## Credits

- Original Emerald Garden: https://github.com/TheCDJohnson/emerald-garden
- BlastEm: https://github.com/libretro/blastem
- Dolphin: https://github.com/dolphin-emu/dolphin
