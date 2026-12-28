Sonic Handheld / Emerald Garden for iPhone
===========================================

An iPhone-first companion handheld inspired by the supplied Emerald Garden reference recording.

Architecture
------------
- SwiftUI owns the native iPhone interface, navigation, touch controls and lifecycle.
- Sonic 1 Forever (Retro Engine v4 decompilation) is the selected enhanced Sonic 1 runtime. It is included as a pinned source submodule under Vendor/sonic-1-forever.
- The Forever runtime is a recompilation/decompilation-based engine, not a Genesis emulator. It requires the user's own legally obtained Sonic 1 game data (Data.rsdk); no game data is bundled.
- BlastEm remains the separate Genesis emulator path for original Mega Drive titles that are not moved to the Forever runtime.
- The Chao Garden is a separate GameCube experience powered by Dolphin; it must use the user's own Sonic Adventure 2: Battle (USA) disc image.
- The companion UI is designed to sit beside/under gameplay, with the original game's aspect ratio preserved (no stretching).
- Audio, video, controller input, pause/resume and per-game save data are handled by the relevant runtime host.

Sonic 1 Forever integration
---------------------------
- Source: https://github.com/idktrolled/sonic-1-forever
- Pinned source revision: 2af9aeb0d161c01570d658fee1f12114310167b4 (branch foreve).
- The upstream project includes an iOS Xcode project, which gives us a real iOS porting starting point.
- The source license prohibits commercial use, requires attribution, and prohibits redistribution of the original game data. This project must remain non-commercial if this source is used.
- The upstream README requires legally obtained Sonic 1 / Sonic 2 game data. Import the appropriate Data.rsdk from the user's own copy; do not treat a Genesis .bin ROM as a substitute.
- The iOS runtime still needs to be extracted/embedded as a library or integrated Xcode target and bridged to Emerald Garden's native SwiftUI host. The source submodule being present does not mean that integration or gameplay is complete.

Other emulator architecture
---------------------------
- BlastEm (libretro port) remains available for Sega Genesis / Mega Drive titles.
- Dolphin / Iridia remains the planned GameCube runtime for Sonic Adventure 2: Battle and the Chao Garden. The Dolphin binary may be built separately, but its boot/render/controller bridge into Emerald Garden is not complete.
- SA2: Battle is identified as the Chao Garden source and is never passed to the Genesis core.

Legal / content
---------------
No commercial games, ROMs, disc images, BIOS files or copyrighted game assets are bundled or linked. Users must import their own legally obtained game copies. Third-party source license texts and notices must ship with the application. This project is unofficial and is not affiliated with or endorsed by SEGA, Nintendo or AYN.

Current implementation status
------------------------------
- Sonic 1 Forever source added as a pinned submodule; native iOS runtime integration is not yet complete.
- BlastEm Genesis core source and device/simulator build jobs remain in place.
- Dolphin / Iridia source remains in place; the Chao Garden must not be presented as playable until its user's SA2: Battle image boots and has been tested on-device.
- Existing native SwiftUI player shell remains; the Forever renderer/audio/input bridge and custom Emerald Garden controls still need implementation.
- The 51-stage catalog, act progression, item-drop/inventory loop, all ten characters and final Chao Garden visuals are not yet complete.

Build
-----
GitHub Actions currently builds the emulator sources and app targets. A successful unsigned archive is not an installable IPA: signing and SideStore packaging are separate steps. The new Forever submodule is source-only until its iOS target is wired into the app build.
