# Gagamba Wars

An original, playable 2D spider-fighting game built with Godot 4 and GDScript. The spiders and arena are drawn in code; no third-party art or game assets are required.

## Run the game

1. Install Godot 4.7.2 or newer (the project currently targets Godot 4.7).
2. Open `project.godot` in Godot, or run `godot --path .`.
3. Press **F6** to run the main scene or **F5** to run the project.

## Controls

- Player 1: **A/D** move, **W** jump/dodge, **F** attack, **G** special.
- Player 2: **Left/Right** move, **Up** jump/dodge, **J** attack, **K** special.
- Android: use the on-screen touch controls. Two-player mode provides a control group for each player.
- Keyboard bindings are named actions in **Project Settings → Input Map** and can be remapped.
- Menus support keyboard/gamepad focus navigation; the interface expands to fit different aspect ratios.
- A special ability requires 55 energy; energy regenerates during a fight.

## First-version features

- Main menu, six selectable spider species, AI battle, same-device two-player battle, and three-round tournament mode.
- Movement, jumping, attacks, species-specific special effects, health, knockback, countdown, timer, AI opponent, results, rematches, and tournament progression.
- Procedurally generated attack, jump, special, and hit sound effects with a working mute setting.
- Locally saved wins, coins, and sound preference (`user://gagamba_wars.cfg`).
- Landscape layout with responsive UI and original procedural spider/arena graphics.

## Export an Android APK

1. Install Godot 4 and the matching **export templates** from **Editor → Manage Export Templates**.
2. Install Android Studio / Android SDK and configure **Editor → Editor Settings → Export → Android** with the SDK path. Install the Android build tools, platform tools, and required Java version listed by your Godot version.
3. In **Project → Export**, add an **Android** preset. Set the package name (for example `com.example.gagambawars`), app name, version, and signing settings.
4. Set the preset orientation to **Landscape** (the project also requests landscape orientation at runtime).
5. Choose **Export Project**, select an `.apk` destination, and enable **Export With Debug** for local testing. Install the APK on a device with `adb install -r path-to.apk`.
6. For a store release, configure a release keystore in the preset and export a signed release build. Keep the keystore and passwords private and backed up.

This first playable version keeps the art and systems self-contained. Store distribution may require additional Android signing, target-SDK, icon, and privacy-policy setup.
