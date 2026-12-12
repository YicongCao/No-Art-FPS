# No-Art-FPS

A colorful low-poly FPS built with Godot and Blender. Score as many kills as you can in 60 seconds, then try to beat your best.

**[Play in your browser](https://yicongcao.github.io/No-Art-FPS/)** · [Desktop downloads](https://github.com/YicongCao/No-Art-FPS/releases/latest) · [Development guide](docs/development.md)

Nine maps; Sandgate is the default.

**Resolution** · The game starts at native resolution. Open the pause menu to select Native, 85%, 70%, or 50% for the 3D scene. The HUD stays sharp. The game remembers your choice and only suggests a lower setting if frame rates stay low.

<table width="100%">
  <tr>
    <td width="33%"><a href="artifacts/readme/v0.3.0/sunset-park.png"><img src="artifacts/readme/v0.3.0/sunset-park.png" width="100%" alt="Sunset Park carousel with the blue roller coaster behind it"></a></td>
    <td width="33%"><a href="artifacts/readme/v0.3.0/last-ferry.png"><img src="artifacts/readme/v0.3.0/last-ferry.png" width="100%" alt="Last Ferry foredeck with the mast and night harbor skyline"></a></td>
    <td width="33%"><a href="artifacts/readme/v0.3.0/night-studio.png"><img src="artifacts/readme/v0.3.0/night-studio.png" width="100%" alt="Night Studio broadcast camera and stage beneath the spotlight rig"></a></td>
  </tr>
  <tr>
    <td width="33%"><a href="artifacts/readme/v0.3.0/sandgate.png"><img src="artifacts/readme/v0.3.0/sandgate.png" width="100%" alt="Sandgate market street facing the arched double doors"></a></td>
    <td width="33%"><a href="artifacts/readme/v0.3.0/bb-office.png"><img src="artifacts/readme/v0.3.0/bb-office.png" width="100%" alt="BB Office cubicles, desk screens, and exposed ceiling pipes"></a></td>
    <td width="33%"><a href="artifacts/readme/v0.3.0/snowline-observatory.png"><img src="artifacts/readme/v0.3.0/snowline-observatory.png" width="100%" alt="Snowline Observatory dome and falling snow"></a></td>
  </tr>
</table>

[Watch the 45-second gameplay trailer](artifacts/gameplay-trailer.mp4) · [Watch the full automated QA run (uncut MP4)](artifacts/qa-run.mp4)

## Play locally

Open `project.godot` in Godot 4.7.2 and press **F5**, or run `./tools/run.sh` with Godot on your PATH. On macOS, you can also run `./Play\ No-Art-FPS.command`; it also finds Godot in `/Applications/Godot.app`. Both launchers refresh local asset imports before starting, including after a `git pull`.

**Controls** · WASD to move, hold Shift to sprint, mouse to aim, left click to fire, Space to jump, R to reload, G to throw a grenade, Esc to pause. The browser version also supports landscape touch controls.
