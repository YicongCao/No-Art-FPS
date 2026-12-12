# Last Ferry

Choose the harbor thumbnail in the top right of the map grid, or run `./tools/run.sh -- --ferry` with Godot 4.7.2 on the path. The other eight maps keep their existing presentation.

![Native gameplay on the wet deck](deck.png)

![First-person view with the low-ammo display](aim.png)

![Chrome running the local Web export](web.png)

## Rendering

The camera below the deck reflects the ship and skyline into standing water. A noise field breaks up the reflection across steel seams, worn paint and drains. The ocean reuses this image with a wave distortion, so reflections on the lower sea surface are approximate. The sky uses a cylindrical projection of the cloud texture. Cranes, tanks and the other port buildings are meshes.

Desktop renders an 896-pixel-wide reflection with actors and a separate layer of windblown spray. Reduced motion hides the spray. Web uses a 480-pixel-wide reflection and omits reflected actors and spray. The HUD shows the magazine while partially empty or reloading. The low-health edge effect remains unchanged.

## Rebuild and check

The two Blender 5.2.2 scripts regenerate the editable scenes under `art_source/` and the material-batched GLBs under `assets/models/ferry/`. Regenerating overwrites manual edits to these files.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/build_last_ferry.py
blender --background --factory-startup --python-exit-code 1 --python tools/build_ferry_viewmodel.py
godot --headless --editor --import --path .
godot --path . --fixed-fps 60 --script tests/ferry_cinema_check.gd
godot --path . --fixed-fps 60 --script tests/last_ferry_check.gd -- --ferry
```

The cinema check writes native gameplay views to `artifacts/local/cinema/`. Append `-- --thumbnail` to that check to refresh the map card. The tour check walks the playable routes and runs a full round. The screenshots are automated captures.

## Sky source

The built-in imagegen tool generated `assets/textures/ferry_squall.png` with the following prompt.

> Create an ultra wide panoramic sky texture, aspect ratio 3:1 or wider. Photorealistic sky photography for an original 3D game, cropped cylindrical panorama of a North Atlantic industrial harbor after heavy rain at the last light of dusk. SKY ONLY. Moody, richly detailed layered dark petroleum-blue and steel-grey storm cloud ceiling, lighter silver edges on towering billowing cumulus. A horizontal, vividly luminous narrow band of burnt orange, apricot, pale gold light and sun rays breaks through dark hanging rainclouds near the bottom, strongest slightly RIGHT OF CENTER at x=60%, y=87%, then fades back to blue at the edges. A few distant barely discernible hazy indigo mountainous coastal silhouettes at the very bottom, horizon at 96% image height, flat. Most of the upper half is deep dark cool grey blue cloud cover. Shoot wide dynamic range in the style of a cinematic large-format film still. Matching left and right edges in color and value so it can wrap. Natural and textured, no illustration. No text, no structures, no buildings, no objects, no foreground, no ocean or waves, no landmarks, no borders or letterboxing, no sun disc or lens flare.
