Sonic Handheld / Emerald Garden for iPhone
===========================================

An iPhone-first companion handheld inspired by the supplied Emerald Garden reference recording.

Architecture
------------
- SwiftUI owns the native iPhone interface, navigation, touch controls and lifecycle.
- BlastEm (libretro port) runs Sega Genesis / Mega Drive game code in-process.
- The Chao Garden is a separate GameCube experience powered by Dolphin; it must use the user's own Sonic Adventure 2: Battle (USA) disc image.
- The companion UI is designed to sit beside/under gameplay, with the original game's aspect ratio preserved (no stretching).
- Audio, video, controller input, pause/resume and per-game save RAM are handled by the emulator host.

Legal / content
---------------
No commercial games, ROMs, disc images, BIOS files or copyrighted game assets are bundled or linked. Users must import their own legally obtained game copies. BlastEm and Dolphin are third-party open-source projects; their license texts and notices must ship with the application. This project is unofficial and is not affiliated with or endorsed by SEGA, Nintendo or AYN.

Current implementation status
------------------------------
- Genesis core source: BlastEm libretro submodule, pinned to a specific upstream commit.
- Genesis iOS device and simulator static-core build jobs.
- Native SwiftUI player shell and libretro video/audio/input host.
- Imported Genesis game files and persistent save RAM.
- Chao Garden progression UI remains a prototype until the Dolphin GameCube runtime is embedded and connected to SA2: Battle.
- The 51-stage catalog, act progression, item-drop/inventory loop, all ten characters and final Chao Garden visuals are not yet complete.

Build
-----
GitHub Actions builds an unsigned iPhone archive and an iOS Simulator app. A successful unsigned archive is not an installable IPA: signing and SideStore packaging are separate steps.
