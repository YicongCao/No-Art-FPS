# No-Art-FPS

A 60-second score-attack FPS built with Godot and Blender. Play across nine maps, starting in Sandgate.

**[Play in your browser](https://yicongcao.github.io/No-Art-FPS/)** · [Desktop downloads](https://github.com/YicongCao/No-Art-FPS/releases/latest) · [Development guide](docs/development.md)

**Resolution** · The game starts at native resolution. Open the pause menu to select Native, 85%, 70%, or 50% for the 3D scene. The HUD stays sharp. The game remembers your choice and only suggests a lower setting if frame rates stay low.

## Map comparison

Compare the low-poly art from the [first build with all nine current maps](https://github.com/YicongCao/No-Art-FPS/commit/ac1486567dd1181b752c8a7d888caafc70adbaae) with the [Cinema rework](https://github.com/YicongCao/No-Art-FPS/commit/fb5d5bba4de67f581c41462ac8b289c4c6f3db9f). Each pair uses the same camera position, angle and 60° field of view. Select an image to see it at full size.

<table width="100%">
  <thead>
    <tr>
      <th scope="col" width="50%">Original</th>
      <th scope="col" width="50%">Cinema</th>
    </tr>
  </thead>
  <tbody>
    <tr><th colspan="2">Sunset Park</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/amusement_park.png"><img src="artifacts/readme/original/amusement_park.png" width="100%" alt="Original Sunset Park carousel and roller coaster against a peach sky"></a></td>
      <td><a href="artifacts/readme/cinema/amusement_park.png"><img src="artifacts/readme/cinema/amusement_park.png" width="100%" alt="Cinema Sunset Park carousel and illuminated Ferris wheel reflected in wet paving"></a></td>
    </tr>
    <tr><th colspan="2">Last Ferry</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/last_ferry.png"><img src="artifacts/readme/original/last_ferry.png" width="100%" alt="Original Last Ferry deck with a blue ramp and a searchlight under the moon"></a></td>
      <td><a href="artifacts/readme/cinema/last_ferry.png"><img src="artifacts/readme/cinema/last_ferry.png" width="100%" alt="Cinema Last Ferry deck with steel stairs and harbor cranes in the mist"></a></td>
    </tr>
    <tr><th colspan="2">Sandgate</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/sandgate.png"><img src="artifacts/readme/original/sandgate.png" width="100%" alt="Original Sandgate market street under a clear blue sky"></a></td>
      <td><a href="artifacts/readme/cinema/sandgate.png"><img src="artifacts/readme/cinema/sandgate.png" width="100%" alt="Cinema Sandgate market with fabric canopies and hanging lamps above the stalls"></a></td>
    </tr>
    <tr><th colspan="2">Night Studio</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/night_studio.png"><img src="artifacts/readme/original/night_studio.png" width="100%" alt="Original Night Studio with pink seats facing a striped stage backdrop"></a></td>
      <td><a href="artifacts/readme/cinema/night_studio.png"><img src="artifacts/readme/cinema/night_studio.png" width="100%" alt="Cinema Night Studio with overhead lighting rigs and a glowing stage arch"></a></td>
    </tr>
    <tr><th colspan="2">BB Office</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/bb_office.png"><img src="artifacts/readme/original/bb_office.png" width="100%" alt="Original BB Office with purple cubicles and exposed ceiling pipes"></a></td>
      <td><a href="artifacts/readme/cinema/bb_office.png"><img src="artifacts/readme/cinema/bb_office.png" width="100%" alt="Cinema BB Office with glass partitions and rows of strip lights above the desks"></a></td>
    </tr>
    <tr><th colspan="2">Ginza Station</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/ginza_station.png"><img src="artifacts/readme/original/ginza_station.png" width="100%" alt="Original Ginza Station platform with a cream pillar in front of the departure board"></a></td>
      <td><a href="artifacts/readme/cinema/ginza_station.png"><img src="artifacts/readme/cinema/ginza_station.png" width="100%" alt="Cinema Ginza Station with a lit departure board and vending machine beside the escalator"></a></td>
    </tr>
    <tr><th colspan="2">Snowline Observatory</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/snowline.png"><img src="artifacts/readme/original/snowline.png" width="100%" alt="Original Snowline Observatory with a yellow dome and blue doorway"></a></td>
      <td><a href="artifacts/readme/cinema/snowline.png"><img src="artifacts/readme/cinema/snowline.png" width="100%" alt="Cinema Snowline Observatory with a copper-colored dome framed by snowy peaks"></a></td>
    </tr>
    <tr><th colspan="2">Hogwarts</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/hogwarts.png"><img src="artifacts/readme/original/hogwarts.png" width="100%" alt="Original Hogwarts lawn, banners and castle towers against a pink sky"></a></td>
      <td><a href="artifacts/readme/cinema/hogwarts.png"><img src="artifacts/readme/cinema/hogwarts.png" width="100%" alt="Cinema Hogwarts with illuminated castle windows beyond the twilight lawn"></a></td>
    </tr>
    <tr><th colspan="2">Palm House</th></tr>
    <tr>
      <td><a href="artifacts/readme/original/palm_house.png"><img src="artifacts/readme/original/palm_house.png" width="100%" alt="Original Palm House with a white greenhouse frame and red base"></a></td>
      <td><a href="artifacts/readme/cinema/palm_house.png"><img src="artifacts/readme/cinema/palm_house.png" width="100%" alt="Cinema Palm House with palms behind green glass and sunlight across the entrance"></a></td>
    </tr>
  </tbody>
</table>

[Watch the 45-second gameplay trailer](artifacts/gameplay-trailer.mp4) · [Watch the full automated QA run (uncut MP4)](artifacts/qa-run.mp4)

## Play locally

Open `project.godot` in Godot 4.7.2 and press **F5**, or run `./tools/run.sh` with Godot on your PATH. On macOS, you can also run `./Play\ No-Art-FPS.command`; it also finds Godot in `/Applications/Godot.app`. Both launchers refresh local asset imports before starting, including after a `git pull`.

**Controls** · WASD to move, hold Shift to sprint, mouse to aim, left click to fire, Space to jump, R to reload, G to throw a grenade, Esc to pause. The browser version also supports landscape touch controls.
