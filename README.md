# Hunt

Godot 4 first-person paranormal investigation horror starter project.

## Included
- First-person CharacterBody3D movement, mouse look, sprint, and camera.
- Dark 3D investigation environment built from primitive meshes.
- ENet host/join foundation configured for up to six players.
- Roaming ghost AI that pursues nearby players.
- Investigate interaction (E) and a three-reading evidence objective.
- Android arm64 export preset.
- GitHub Actions workflow to export and upload a debug APK.

## Controls
- WASD: move
- Mouse: look
- Shift: sprint
- E: investigate
- F1: host
- F2: join localhost
- Esc: release mouse

## Open the project
Open `project.godot` in Godot 4.3 or a compatible Godot 4 release.

## Build Android APK
Install matching Godot Android export templates and configure Android SDK/JDK for local exports. The GitHub Actions workflow runs on pushes to `main` and can also be started manually from Actions. Download the `Hunt-Android-debug` artifact from the workflow run.

## Current multiplayer scope
This is a foundation, not a finished synchronized online game. Network player spawning, replicated transforms, authoritative ghost AI, shared evidence state, lobby UI, and reconnection still need implementation and testing before public multiplayer release. The workflow produces a debug APK; production signing requires a private keystore and secure signing configuration.
