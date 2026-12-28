Sonic Handheld / Emerald Garden for iPhone
===========================================

An iPhone-first companion handheld inspired by the supplied Emerald Garden reference recording.

Architecture
------------
- SwiftUI owns the native iPhone interface, navigation, touch controls and lifecycle.
- Sonic 1 Forever, Sonic 2 Absolute and Sonic 3 A.I.R. are the three enhanced Genesis-era game engines being brought into one Emerald Garden launcher. Each remains its own engine and keeps its own data and mod formats.
- BlastEm remains a separate legacy Genesis emulator path while the three enhanced engines are integrated and verified. It is not being removed prematurely.
- The Chao Garden is a separate GameCube experience powered by Dolphin; it must use the user's own Sonic Adventure 2: Battle (USA) disc image.
- The companion UI is designed to sit beside/under gameplay, with the original game's aspect ratio preserved (no stretching).
- Audio, video, controller input, pause/resume and per-game save data must be connected to the appropriate native runtime.

Pinned engine sources
---------------------
Sonic 1 Forever
- Source: https://github.com/idktrolled/sonic-1-forever
- Pinned revision: 2af9aeb0d161c01570d658fee1f12114310167b4.
- Based on the Retro Engine v4 decompilation and includes an upstream iOS Xcode project.
- Requires the user's own legally obtained game data (Data.rsdk); a Genesis .bin ROM is not a substitute.
- The iOS runtime still needs to be integrated into Emerald Garden and bridged to the SwiftUI host.

Sonic 2 Absolute
- Source: https://github.com/idktrolled/sonic-2-absolute
- Pinned revision: 3d46578095a59ceb291d54f4ae56c2be66768a73 (branch foreve).
- The selected source includes an iOS Xcode project and an RSDKv4 mod API / native mods menu.
- Its source license prohibits commercial use, requires attribution, and prohibits redistribution of original game assets. This project must remain non-commercial if this source is used.
- The upstream iOS target has not yet been built or connected to Emerald Garden. Its presence as a submodule is source staging, not proof of working gameplay.

Sonic 3 A.I.R.
- Source: https://github.com/Eukaryot/sonic3air
- Pinned revision: e2891d639a31daaee2381102b18c8c9964ef3f10 (branch main).
- The upstream source includes the Oxygen Engine, its own mod manager and modding documentation. Its documented build targets include macOS Xcode, Windows, Linux, Android and Web; there is no documented iOS target in the upstream README.
- An iOS port will require platform work for its engine, graphics, audio, input and dependencies. This is not a drop-in iOS library.
- The upstream repository is GPL-3.0 and describes itself as a non-profit fan project, not intended for direct distribution. Any fork or redistribution must follow the upstream licensing and project-owner guidance.

Mod support
-----------
- Emerald Garden's current Mod Hub is a metadata catalog for folders containing manifest.json. It can register descriptive level and launcher entries, but it does not yet load native game mods.
- Native mod support must be implemented separately for each engine: Forever/RSDKv4, Absolute/RSDKv4 and A.I.R./Oxygen Engine. Their archives, APIs, dependencies and load rules are not assumed to be interchangeable.
- The three source engines are pinned independently so their native mod systems can be integrated without pretending the catalog itself activates them.

Game data and legal requirements
--------------------------------
- No commercial games, ROMs, disc images, BIOS files, Data.rsdk files or copyrighted game assets are bundled or linked. Users must import their own legally obtained game copies.
- Third-party source license texts and notices must ship with any redistributed application or source package.
- Sonic 1 Forever and Sonic 2 Absolute source licenses prohibit commercial use. Sonic 3 A.I.R. is GPL-3.0 and its upstream project states it is a non-profit fan project. The project is unofficial and is not affiliated with or endorsed by SEGA, Nintendo or AYN.

Current implementation status
-----------------------------
- All three enhanced engine source repositories are now pinned as submodules on iphone-development.
- Sonic 1 Forever: source staged; native iOS runtime integration is not complete.
- Sonic 2 Absolute: source staged; upstream iOS Xcode project and native mod API identified, but not yet integrated or built by Emerald Garden.
- Sonic 3 A.I.R.: source staged; no upstream iOS target documented, so an iOS platform port is still required.
- BlastEm Genesis core source and device/simulator build jobs remain in place as a fallback while enhanced runtimes are developed.
- Dolphin / Iridia source remains in place; the Chao Garden must not be presented as playable until the user's SA2: Battle image boots and has been tested on-device.
- Existing native SwiftUI player shell remains; the enhanced runtime renderer/audio/input bridges and custom Emerald Garden controls still need implementation.
- The 51-stage catalog, act progression, item-drop/inventory loop, all ten characters and final Chao Garden visuals are not yet complete.

Build
-----
GitHub Actions currently builds the existing emulator sources and app targets. The current workflow does not yet compile the newly pinned Sonic 2 Absolute or Sonic 3 A.I.R. submodules, and Sonic 1 Forever is still source-only until its iOS target is wired into the app build. A successful unsigned archive is not an installable IPA: signing and SideStore packaging are separate steps.
