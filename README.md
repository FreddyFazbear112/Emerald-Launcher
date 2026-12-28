Sonic Handheld for iPhone
=========================

An iPhone-first implementation based on the supplied reference recording.

Current code in this branch:
- SwiftUI iOS app project definition (XcodeGen).
- Local Sega Genesis ROM import for .bin, .gen, .md and .smd files.
- Persistent imported-game index and local ROM storage.
- Chao care prototype with persistent happiness, stamina, intelligence and ring balance; pet, feed and train actions.
- GitHub Actions simulator build workflow.

Not yet implemented: Genesis emulation runtime, 51-level selector, final dual-screen handheld layout, full character roster, complete inventory/drop system, and finished 3D Chao Garden. Importing a ROM does not yet launch it. No commercial ROMs or copyrighted game assets are bundled.

Build locally: install XcodeGen, run xcodegen generate, then build SonicIOS.xcodeproj with Xcode.
