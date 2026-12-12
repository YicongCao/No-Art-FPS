# Cinema arenas

All nine maps in the selector use the Pelagic first-person model, film grading and compact HUD. The two comedy modes retain their own props and ammo art.

![Nine opening views from the local Chrome WebGL build, in selector order](web-roster.png)

## Eight additional sets

| Arena | Set and lighting |
| --- | --- |
| Sandgate | Cloth shades, bronze lanterns, market masonry and a sunlit skyline |
| Amusement Park | Illuminated observation wheel, suspended bulbs and wet promenade paving |
| Night Studio | Suspended trusses, cable runs, marquee lights and a reflective stage approach |
| BB Office | Louvered windows, wood ceiling baffles and warm light across the workstations |
| Ginza Station | Overhead utility runs, platform lighting and polished terrazzo |
| Snowline | Layered mountain ridge, slope-dependent snow, vent panels and entrance ice |
| Hogwarts | Timber galleries, warm lanterns, wooded edges and a second row of towers |
| Palm House | Brass fanlight, palm fronds, hanging plants and misted greenhouse glazing |

![Eight native gameplay captures shortly after the start](openings.png)

Each extension loads with its own arena. The existing scene still owns navigation, collision, destructible props and animated fixtures. The new ridge replaces the original Snowline backdrop. Each set has one exported mesh per material. Open `art_source/cinema_sets.blend` and enable a single map collection at a time in the Outliner. All collections share the game origin.

The park, studio and central station platform use a mirror camera across the ground plane. Slabs at slightly different heights share this plane. The station excludes its combined shell and track bed so they cannot block the camera. Desktop Web reduces the reflection width to 480 pixels and excludes actors. Touch Web skips the extra camera on these three maps.

## Last Ferry

Choose the harbor thumbnail in the top right of the map grid, or run `./tools/run.sh -- --ferry` with Godot 4.7.2 on the path.

![Native gameplay on the wet deck](deck.png)

![First-person view with the low-ammo display](aim.png)

![Chrome running the local Web export](web.png)

## Rendering

The camera below the deck reflects the ship and skyline into standing water. A noise field breaks up the reflection across steel seams, worn paint and drains. The ocean reuses this image with a wave distortion, so reflections on the lower sea surface are approximate. The sky uses a cylindrical projection of the cloud texture. Cranes, tanks and the other port buildings are meshes.

Desktop renders an 896-pixel-wide reflection with actors and a separate layer of windblown spray. Reduced motion hides the spray. Web uses a 480-pixel-wide reflection and omits reflected actors and spray. The HUD shows the magazine while partially empty or reloading. The low-health edge effect remains unchanged.

## Rebuild and check

The Blender 5.2.2 scripts regenerate the editable scenes under `art_source/` and the material-batched GLBs under `assets/models/ferry/` and `assets/models/cinema/`. Regenerating overwrites manual edits to these files.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/build_last_ferry.py
blender --background --factory-startup --python-exit-code 1 --python tools/build_ferry_viewmodel.py
blender --background --factory-startup --python-exit-code 1 --python tools/build_cinema_sets.py
godot --headless --editor --import --path .
godot --path . --fixed-fps 60 --script tests/cinema_roster_check.gd
godot --path . --fixed-fps 60 --script tests/web_prop_batches_check.gd
godot --path . --fixed-fps 60 --script tests/ferry_cinema_check.gd
godot --path . --fixed-fps 60 --script tests/last_ferry_check.gd -- --ferry
```

The roster check captures the opening, frenzy and clean card composition for each new set under `artifacts/local/cinema/roster/`. The ferry cinema check writes its views to `artifacts/local/cinema/`. Append `-- --thumbnail` to either cinema check to refresh its map cards. Run `godot --path . --fixed-fps 60 --script tools/capture_web_title.gd -- --sandgate` to refresh the first Web loading frame, then import before exporting. All screenshots here are automated captures.

## Texture sources

The built-in imagegen tool generated `assets/textures/cinema_mineral.png` for surface breakup and relief.

> Produce a square 1:1 seamless tileable grayscale PBR surface texture for a realistic original game. Orthographic scan of about 2 metres by 2 metres of weathered fine-grain light cement plaster, medium gray with subtle cloudy discoloration, rubbed patches of smoother finish, hairline cracks, many tiny irregular black pinhole pits, rough speckled grains and mineral traces. Subtle traces of dirt, real high frequency detail across entire texture. Atmospheric aged historic building, realistic scanned albedo, neutral monochrome, medium contrast, average brightness 55%, completely uniform diffuse lighting. Seamless repetition in X and Y. No border, no vignette, no perspective, no directional shadows or highlights, no shapes, no tiles or joint lines, no text or objects. Fill whole image with the surface.

The same tool generated `assets/textures/cinema_daybreak.png` for Sandgate and Palm House.

> Very wide panoramic texture, aspect ratio 3:1 or wider. Sky ONLY. A real large format photograph of a subtropical blue morning sky just after a warm rain, a panoramic cylindrical environment background for a realistic 3D game. Rich graduated cerulean blue at top fading to warm pale apricot haze exactly at very bottom. Voluminous, finely detailed cream cumulus clouds near the horizon and mid-elevation, slightly slate blue shadows on cloud undersides and sunlit pale buttery gold edges. Thin streaks of cirrus high overhead. Warm sunlight brightest slightly right of center x=60%, y=78%, behind a cloud edge, no visible sun disc. Match left and right edges in color and brightness to wrap a cylinder. Only sky from zenith all the way down to the horizon at bottom edge. No terrain, no ground, no water, no human objects, no birds, no buildings or borders, no lens flare, no writing, no black bars.

The built-in imagegen tool generated `assets/textures/ferry_squall.png` with the following prompt.

> Create an ultra wide panoramic sky texture, aspect ratio 3:1 or wider. Photorealistic sky photography for an original 3D game, cropped cylindrical panorama of a North Atlantic industrial harbor after heavy rain at the last light of dusk. SKY ONLY. Moody, richly detailed layered dark petroleum-blue and steel-grey storm cloud ceiling, lighter silver edges on towering billowing cumulus. A horizontal, vividly luminous narrow band of burnt orange, apricot, pale gold light and sun rays breaks through dark hanging rainclouds near the bottom, strongest slightly RIGHT OF CENTER at x=60%, y=87%, then fades back to blue at the edges. A few distant barely discernible hazy indigo mountainous coastal silhouettes at the very bottom, horizon at 96% image height, flat. Most of the upper half is deep dark cool grey blue cloud cover. Shoot wide dynamic range in the style of a cinematic large-format film still. Matching left and right edges in color and value so it can wrap. Natural and textured, no illustration. No text, no structures, no buildings, no objects, no foreground, no ocean or waves, no landmarks, no borders or letterboxing, no sun disc or lens flare.
