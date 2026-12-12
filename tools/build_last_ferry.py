"""Build the Last Ferry Blender source and material-batched GLBs."""
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/maps"))
from toy_kit import (
    chipped_box,
    export_toy_parts,
    repair_patch_plate,
    segmented_coping,
    slanted_wall_seam,
    stepped_plinth,
    tapered_box,
)

OUT = ROOT / "assets/models/ferry"
LAYOUT = json.loads((ROOT / "tools/maps/last_ferry_layout.json").read_text())
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def xyz(p):
    return (p[0], -p[2], p[1])


def material(name, rgb, glow=0):
    srgb = [int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    color = (*[c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4 for c in srgb], 1)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = .46
    if glow:
        shader.inputs["Emission Color"].default_value = color
        shader.inputs["Emission Strength"].default_value = glow
    return mat


palette = {name: material(name, color, glow) for name, color, glow in (
    ("deck", "434D51", 0), ("cream", "B0B4AA", 0),
    ("green", "305954", 0), ("green_dark", "1D3036", 0), ("metal", "29343A", 0),
    ("blue", "344953", 0), ("blue_light", "7D9298", 0), ("violet", "9D4933", 0),
    ("teal", "286166", 0), ("coral", "D3421D", 0), ("gold", "D28A25", 0),
    ("lamp", "FFBC60", 2.1), ("moonlight", "FFEDC1", 3.4),
    ("shore", "192734", 0), ("shore_light", "3E4B53", 0),
    ("steel", "859297", 0), ("signal", "FF300B", 3), ("ice", "95EDFF", 2.2),
    ("rubber", "131C22", 0), ("glass", "183443", 0),
    ("facade", "1A2833", 0),
)}


class Kit:
    def __init__(self, name, location=(0, 0, 0)):
        self.name = name
        self.location = location
        self.parts = []
        self.collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.collection)

    def mesh(self, label, vertices, faces, color):
        self.parts.append((label, vertices, faces, color))
        data = bpy.data.meshes.new(label)
        data.from_pydata([xyz(v) for v in vertices], [], faces)
        data.update()
        data.materials.append(palette[color])
        obj = bpy.data.objects.new(label, data)
        self.collection.objects.link(obj)

    def box(self, label, center, size, color, taper=0.0):
        if taper:
            tapered_box(self.mesh, label, center, size, color, taper=taper)
            return
        x, y, z = center
        dx, dy, dz = (n / 2 for n in size)
        vertices = [(x + sx * dx, y + sy * dy, z + sz * dz)
                    for sx, sy, sz in ((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                                       (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))]
        self.mesh(label, vertices, [(3,2,1,0),(4,5,6,7),(0,1,5,4),
                                    (1,2,6,5),(2,3,7,6),(3,0,4,7)], color)

    def rod(self, label, start, end, radius, color, sides=8, top=None):
        start, end = Vector(start), Vector(end)
        axis = (end - start).normalized()
        tangent = axis.cross(Vector((0, 1, 0)))
        if tangent.length < .01:
            tangent = axis.cross(Vector((1, 0, 0)))
        tangent.normalize()
        bitangent = axis.cross(tangent)
        vertices = []
        for center, r in ((start, radius), (end, radius if top is None else top)):
            vertices.extend(center + r * (math.cos(i * math.tau / sides) * tangent
                                          + math.sin(i * math.tau / sides) * bitangent)
                            for i in range(sides))
        faces = [tuple(reversed(range(sides))), tuple(range(sides, sides * 2))]
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((i, j, j + sides, i + sides))
        self.mesh(label, vertices, faces, color)

    def loft(self, label, points, rings, color, cap=True):
        count = len(points)
        vertices = [(x * scale, y, z * scale) for y, scale in rings for x, z in points]
        faces = [(ring * count + i, (ring + 1) * count + i, (ring + 1) * count + (i + 1) % count,
                  ring * count + (i + 1) % count) for ring in range(len(rings) - 1) for i in range(count)]
        if cap:
            faces += [tuple(range(count)), tuple(reversed(range(len(vertices) - count, len(vertices))))]
        self.mesh(label, vertices, faces, color)

    def export(self):
        bl_parts = [(label, [xyz(p) for p in points], polygons, color)
                    for label, points, polygons, color in self.parts]
        export_toy_parts(
            self.name,
            bl_parts,
            palette,
            OUT / f"{self.name}.glb",
            max_bevel=0.028,
            skip_labels=("Deck seam", "Pennant", "Waterline", "Harbor silhouette", "Distant light"),
        )


def railing(kit, a, b, color="cream"):
    a, b = Vector(a), Vector(b)
    for level in (.47, 1.02):
        height = Vector((0, level, 0))
        kit.rod("Rail", a + height, b + height, .058, color, 8)
    count = math.ceil((b - a).length / 2.2)
    for i in range(count):
        post = a.lerp(b, i / count)
        kit.rod("Post", post, post + Vector((0, 1.06, 0)), .068, color, 8)
        kit.box("Post collar", (post.x, post.y + .06, post.z), (.16, .12, .16), "metal")
        kit.box("Post cap", (post.x, post.y + 1.08, post.z), (.15, .08, .15), "gold")


kits = []
deck = Kit("deck")
kits.append(deck)
outline = LAYOUT["outline"]
deck.loft("Green hull", outline, [(-4.35, .77), (-2.2, .965), (-.52, 1)], "green")
deck.loft("Waterline", outline, [(-3.25, .876), (-2.96, .903)], "green_dark", False)
deck.loft("Ivory gunwale", outline, [(-.52, 1), (-.13, 1.005)], "cream", False)
deck.loft("Timber deck", outline, [(-.13, 1.005), (0, 1)], "deck")
for side in (-1, 1):
    for z in range(-12, 22, 3):
        deck.box("Passenger window frame", (side * 13.38, -1.21, z), (.18, .98, 2.18), "green_dark")
        deck.box("Passenger window sill", (side * 13.44, -1.72, z), (.24, .12, 2.28), "cream")
        deck.box("Passenger window", (side * 13.46, -1.21, z), (.05, .72, 1.88), "lamp")
deck = Kit("bulwark")
kits.append(deck)
for i, (x, z) in enumerate(outline):
    x2, z2 = outline[(i + 1) % len(outline)]
    railing(deck, (x * .981, 0, z * .985), (x2 * .981, 0, z2 * .985))
for side in (-1, 1):
    for z in (-16, -6, 4, 14):
        x = side * 12.45
        stepped_plinth(deck.mesh, "Lamp deck foot", (x, .11, z), .38, .22, .38, "gold", flare=.035)
        deck.rod("Lamp collar", (x, .22, z), (x, .42, z), .13, "metal", 8)
        deck.rod("Lamp pole", (x, .20, z), (x, 2.50, z), .095, "blue", 8, .072)
        deck.box("Lamp shade", (x, 2.53, z), (.54, .18, .42), "blue", taper=(.08, .08))
        deck.box("Lamp shade cap", (x, 2.64, z), (.38, .08, .30), "gold")
        deck.box("Warm lamp", (x, 2.38, z), (.38, .15, .28), "lamp")
        for level in (.48, 2.22):
            deck.rod("Sleeve", (x, level, z), (x, level+.07, z), .106, "steel", 12)
        for offset in (-.16, -.08, 0, .08, .16):
            deck.box("Lens guard", (x+offset, 2.38, z), (.018, .21, .32), "metal")
    for level, radius, paint in ((.12, .082, "metal"), (.27, .045, "coral"), (.37, .03, "steel")):
        deck.rod("Return line", (side*13.14, level, -13), (side*13.14, level, 21), radius, paint, 12)
    for station in range(-13, 22, 2):
        deck.box("Pipe clamp", (side*13.14, .23, station), (.2, .44, .06), "blue_light")
        deck.box("Running light", (side*13.01, .2, station), (.05, .09, .24), "ice")
    for z in (-21, 7, 20):
        x = side * (10.7 if z < -20 else 13.06)
        for index in range(12):
            angle = math.tau * index / 12
            next_angle = angle + math.tau / 12
            a = (x, .73 + math.cos(angle)*.33, z + math.sin(angle)*.33)
            b = (x, .73 + math.cos(next_angle)*.33, z + math.sin(next_angle)*.33)
            deck.rod("Lifebuoy",a,b,.076,"cream" if index%3==0 else "coral",6)

bridge = Kit("bridge")
kits.append(bridge)
b = LAYOUT["bridge"]
x, h, half, ramp_width, end = (b[k] for k in ("x","height","end","ramp_width","ramp_end"))
bridge_outline = b["outline"]
bridge.loft("Observation deck", [(x + px, z) for px, z in bridge_outline], [(h-.36,1),(h,1)], "blue")
for (px, z), (qx, w) in zip(bridge_outline, bridge_outline[1:] + bridge_outline[:1]):
    if z != w or abs(z) < half:
        railing(bridge, (x + px, h, z), (x + qx, h, w), "blue_light")
for side in (-1, 1):
    for z in (-2.15, 2.15):
        px = x + side * 3.5
        stepped_plinth(bridge.mesh, "Bridge pier foot", (px, .14, z), .52, .28, .52, "metal", flare=.04)
        bridge.box("Support", (px, 1.18, z), (.40, 2.18, .40), "gold", taper=(.09, .09))
        bridge.box("Support capital", (px, 2.20, z), (.52, .18, .52), "cream", taper=(-.06, -.06))
        bridge.rod("Bridge knee brace", (px, 1.55, z), (px - side * .75, h - .28, z), .085, "gold", 6)
    ramp = Kit("bridge_ramp_fore" if side < 0 else "bridge_ramp_aft")
    kits.append(ramp)
    za, zb = half * side, end * side
    left, right = x - ramp_width / 2, x + ramp_width / 2
    vertices = [(left,h,za),(right,h,za),(right,0,zb),(left,0,zb),
                (left,h-.28,za),(right,h-.28,za),(right,-.28,zb),(left,-.28,zb)]
    faces = [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]
    ramp.mesh("Ramp", vertices, faces if side < 0 else [tuple(reversed(f)) for f in faces], "blue")
    for s_t in range(12):
        u0, u1 = s_t / 12, (s_t + 1) / 12
        um = (u0 + u1) * .5
        ry = h * (1 - um)
        rz = za + (zb - za) * um
        ramp.box("Ramp tread rib", (x, ry + .018, rz), (ramp_width - .22, .045, .14), "gold" if s_t % 3 == 0 else "blue_light")
    for edge in (left + .04, right - .04):
        c_top = [(edge-.09,h+.16,za),(edge+.09,h+.16,za),(edge+.09,.16,zb),(edge-.09,.16,zb)]
        c_bot = [(edge-.09,h-.32,za),(edge+.09,h-.32,za),(edge+.09,-.32,zb),(edge-.09,-.32,zb)]
        c_faces = [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]
        ramp.mesh("Ramp stringer cheek", c_top + c_bot, c_faces if side < 0 else [tuple(reversed(f)) for f in c_faces], "cream")
        railing(ramp, (edge, h, za), (edge, 0, zb), "gold")
        for index in range(8):
            base = Vector((edge, h*(1-index/8)+.17, za+side*index))
            ramp.rod("Path light", base, base+Vector((0, -.18, side*.54)), .023, "ice")
            ramp.rod("Cleat", base-Vector((0, .1, 0)), base+Vector((0, .12, 0)), .056, "metal")
    for index in range(1, 24):
        ramp.box("Anti slip", (x, h*index/24+.02, side*(end-index/3)), (3.86,.032,.052), "steel")

cabin = Kit("deckhouse", LAYOUT["deckhouse"])
kits.append(cabin)
stepped_plinth(cabin.mesh, "Wheelhouse coaming plinth", (0, .18, 0), 5.98, .36, 5.38, "metal", flare=.045)
cabin.box("Green trim", (0, .54, 0), (5.88, .56, 5.28), "green", taper=(.02, .02))
cabin.box("Belt rail", (0, .85, 0), (5.98, .10, 5.38), "gold")
cabin.box("Wheelhouse", (0, 1.72, 0), (5.76, 1.78, 5.16), "cream", taper=(.04, .04))
for sx in (-1, 1):
    for sz in (-1, 1):
        cabin.box("Cabin corner pilaster", (sx * 2.80, 1.48, sz * 2.50), (.24, 2.38, .24), "cream", taper=(.05, .05))
cabin.box("Roof cornice", (0, 2.64, 0), (6.08, .14, 5.50), "green", taper=(-.04, -.04))
segmented_coping(cabin.mesh, "Roof", (0, 2.82, 0), 6.40, .28, 5.82, "green_dark", seg_len=1.55, gap=.028, slant=.18, wear=.74)
for side in (-1, 1):
    slanted_wall_seam(cabin.mesh, (side * 1.15, .54, side * 2.64), 1.25, .44, 0.0 if side > 0 else math.pi, "green_dark", "gold")
    repair_patch_plate(cabin.mesh, (side * 2.88, .54, .85), .86, .42, math.pi/2 * side, "gold", "metal")
for side in (-1, 1):
    cabin.box("Bridge sun visor", (0, 2.32, side * 2.74), (5.50, .12, .34), "green_dark", taper=(.02, .06))
    for offset in (-1.65, 0, 1.65):
        cabin.box("Window frame", (offset, 1.74, side * 2.60), (1.44, .98, .15), "metal")
        cabin.box("Window sill", (offset, 1.22, side * 2.66), (1.56, .12, .24), "gold")
        cabin.box("Warm window", (offset, 1.74, side * 2.675), (1.22, .74, .035), "glass")
        cabin.box("Cabin strip", (offset, 2.12, side*2.71), (1.16,.045,.04), "lamp")
        cabin.rod("Wiper", (offset-.5,1.32,side*2.73), (offset+.22,1.88,side*2.73), .025, "rubber")
        cabin.box("Side window frame", (side * 2.89, 1.74, offset), (.15, .94, 1.28), "metal")
        cabin.box("Side window sill", (side * 2.95, 1.24, offset), (.24, .12, 1.38), "gold")
        cabin.box("Side window", (side * 2.96, 1.74, offset), (.04, .76, 1.08), "glass")
        cabin.box("Side strip", (side*2.98,2.1,offset), (.04,.042,1.04), "lamp")
    for index in range(5):
        cabin.rod("Exhaust", (side*1.28,2.94,index*.3), (side*1.28,3.94-index*.12,index*.3), .126, "steel", 12)
    cabin.rod("Whip", (side*2.4,2.94,-1), (side*2.4,5.95,-1), .035, "metal")
    cabin.rod("Pilot", (side*2.4,5.95,-1), (side*2.4,6.09,-1), .075, "signal")
cabin.rod("Funnel base collar", (0, 2.90, .65), (0, 3.16, .65), .84, "metal", 12, .76)
cabin.rod("Funnel", (0, 3.12, .65), (0, 4.65, .65), .74, "green", 12, .58)
cabin.rod("Funnel gold band", (0, 4.10, .65), (0, 4.30, .65), .67, "gold", 12)
cabin.rod("Funnel rim", (0, 4.62, .65), (0, 4.84, .65), .64, "cream", 12)
cabin.rod("Steam whistle", (0, 3.35, -.14), (0, 4.45, -.14), .075, "gold", 8)

mast = Kit("mast", LAYOUT["mast"])
kits.append(mast)
stepped_plinth(mast.mesh, "Mast deck plinth", (0, .18, 0), 1.48, .36, 1.48, "metal", flare=.06)
mast.rod("Foot", (0, .32, 0), (0, 1.65, 0), .54, "gold", 12, .42)
mast.rod("Mast", (0, 1.5, 0), (0, 12, 0), .38, "cream", 12, .15)
for y_ring in (2.8, 5.2, 7.8, 10.2):
    mast.rod("Mast brass collar", (0, y_ring, 0), (0, y_ring + .22, 0), .42 - y_ring * .018, "gold", 12)
mast.box("Crow's nest hub", (0, 8.2, 0), (.88, .54, .88), "blue", taper=(.06, .06))
mast.rod("Yardarm", (-3.6, 8.2, 0), (3.6, 8.2, 0), .17, "gold", 10, .12)
for side in (-1, 1):
    mast.rod("Stay", (0, 11.4, 0), (side * 6, 1, -8.4), .045, "metal", 6)
    mast.rod("Arm stay", (0, 11.4, 0), (side * 3.45, 8.22, 0), .045, "metal", 6)
    mast.box("Spotlight housing", (side * 2.95, 8.02, 0), (.62, .30, .46), "blue", taper=(.06, .06))
    mast.box("Deck spotlight", (side * 2.95, 7.90, 0), (.52, .18, .38), "lamp")
    mast.rod("Ladder rail", (side*.24,2.65,.43), (side*.24,11.6,.43), .032, "steel")
    mast.rod("Aerial", (side*2,8.22,0), (side*2,10.78,0), .04, "metal")
    mast.rod("Marker", (side*2,10.78,0), (side*2,10.94,0), .07, "signal")
    for level in (7.85, 8.54):
        mast.rod("Truss beam", (0,level,0), (side*3.74,level,0), .065, "metal")
    for index in range(8):
        mast.rod("Diagonal", (side*.46*index,7.85+.69*(index%2),0),
                 (side*.46*(index+1),8.54-.69*(index%2),0), .047, "steel")
    for station in (-16, 14):
        def cable(step):
            fraction = step/12
            return ((side*12.45+.55)*fraction, 11.45-8.84*fraction-1.32*math.sin(math.pi*fraction),
                    station*fraction)

        for index in range(12):
            mast.rod("Catenary", cable(index), cable(index+1), .022, "rubber", 6)
            if index % 2:
                mast.rod("Pendant", cable(index), Vector(cable(index))-Vector((0,.15,0)), .053, "lamp")
for index in range(29):
    level = 2.86+index*.305
    mast.rod("Rung", (-.24,level,.43), (.24,level,.43), .024, "steel")
mast.rod("Radar platform", (0,11.68,0), (0,11.88,0), .92, "metal", 24)
mast.box("Radar array", (0,12.19,0), (2.9,.32,.38), "cream", taper=(.05,.02))
mast.rod("Lightning rod", (0,12.3,0), (0,14.25,0), .043, "metal")
mast.rod("Masthead", (0,14.25,0), (0,14.51,0), .102, "signal")

for name, color in (("crates_teal","teal"), ("crates_purple","violet"), ("locker","gold"), ("lifeboat","coral")):
    kit = Kit(name)
    kits.append(kit)
    if name == "lifeboat":
        skiff = [(-.6,2.25),(-.9,1.32),(-.9,-1.3),(-.55,-2.0),(0,-2.45),(.55,-2),(.9,-1.3),(.9,1.32),(.6,2.25)]
        kit.loft("Boat", skiff, [(.31, .65), (.91,1)], "coral")
        kit.loft("Boat gunwale", skiff, [(.86, 1.02), (.96, 1.03)], "gold", False)
        kit.loft("Canvas", skiff, [(.95,1),(1.10,.92)], "cream")
        for station in (-1.4, -.45, .45, 1.4):
            kit.box("Harness", (0,1.106,station), (1.63,.028,.095), "metal")
            for side in (-1,1):
                kit.rod("Tie down", (side*.81,1.10,station), (side*.92,.32,station), .039, "metal")
        for z in (-1.48,1.48):
            stepped_plinth(kit.mesh, "Cradle", (0,.17,z), 1.36, .34, .40, "metal", flare=.035)
    elif name == "locker":
        w, height, d = 1.65, 1.95, 1.35
        stepped_plinth(kit.mesh, "Low plinth", (0,.10,0), w+.10, .20, d+.10, "metal", flare=.03)
        kit.box("Shell", (0,height/2+.04,0), (w-.04,height-.16,d-.04), color, taper=(.03,.03))
        segmented_coping(kit.mesh, "Locker cap", (0,height+.02,0), w+.14, .15, d+.14, "cream", seg_len=.9, gap=.02)
        for sx in (-1, 1):
            kit.box("Locker door", (sx*.38, height*.52, d*.50), (.68, height-.38, .065), "cream")
            kit.box("Latch", (sx*.14, height*.54, d*.54), (.09, .24, .065), "metal")
            for index in range(6):
                kit.box("Locker vent", (sx*.38, 1.32+index*.065, d*.54), (.44, .035, .035), "metal")
            for level in (.4, 1.54):
                kit.rod("Hinge", (sx*.72,level,.72), (sx*.72,level+.16,.72), .045, "steel")
            kit.box("Indicator", (sx*.38,1.1,.72), (.16,.025,.035), "ice")
    else:
        w, height, d = (2.75, 1.34, 2.08)
        stepped_plinth(kit.mesh, "Low plinth", (0,.09,0), w+.10, .18, d+.10, "metal", flare=.035)
        kit.box("Shell", (0,height/2+.02,0), (w-.08,height-.08,d-.08), color, taper=(.02,.02))
        for y_band in (.22, height-.08):
            kit.box("Binding rail", (0,y_band,0), (w+.06,.14,d+.06), "cream")
        for sx in (-1, 1):
            for sz in (-1, 1):
                if sx > 0 and sz > 0:
                    chipped_box(kit.mesh, "Chipped corner post", (sx*(w*.5-.08),height/2+.02,sz*(d*.5-.08)),
                                (.18,height-.04,.18), "cream", taper=(.03,.03), chips=[((1.0,1.0,1.0),.09)])
                else:
                    kit.box("Corner post", (sx*(w*.5-.08),height/2+.02,sz*(d*.5-.08)), (.18,height-.04,.18), "cream", taper=(.03,.03))
        for side in (-1, 1):
            kit.box("Corner straps", (side * w*.28,height/2+.02,0), (.16,height+.04,d+.06), "gold")
            kit.box("Side batten", (0,height*.54,side*(d*.5-.01)), (w-.26,.13,.065), "cream")
            repair_patch_plate(kit.mesh, (side * .68, height*.54, side*(d*.5-.03)), .58, .38,
                               0.0 if side > 0 else math.pi, "gold", "metal")
        kit.box("Latch", (0,height*.54,d*.53), (.40,.18,.08), "metal")
        for side in (-1,1):
            for index in range(-5,6):
                kit.box("Corrugation", (index*.22,.71,side*1.013), (.105,.90,.06), color, taper=(.02,.01))
            for index in range(-3,4):
                kit.box("End rib", (side*1.35,.71,index*.23), (.07,.9,.115), color)
            for offset in (-1.23,1.23):
                for level in (.23,1.26):
                    kit.box("Corner casting", (offset,level,side*1.08), (.21,.16,.055), "metal")
                    kit.rod("Pin", (offset,level,side*1.10),(offset,level,side*1.13),.046,"steel",6)
                kit.box("Reflector", (offset,.82,side*1.062), (.095,.22,.04), "lamp")
        for index in range(-5,6):
            kit.box("Lid rib", (index*.195,1.337,0), (.085,.042,1.9), "metal")

light = Kit("lighthouse", LAYOUT["lighthouse"])
kits.append(light)
light.rod("Breakwater", (0,-.55,0), (0,.2,0), 5.3, "shore", 8, 4.1)
light.rod("Tower plinth", (0,0,0), (0,.55,0), 1.82, "shore_light", 10, 1.68)
light.rod("Tower base", (0,.5,0), (0,3,0), 1.65, "cream", 10, 1.36)
light.rod("Red belt", (0,3,0), (0,5.5,0), 1.36, "coral", 10, 1.11)
light.rod("Tower top", (0,5.5,0), (0,10.5,0), 1.11, "cream", 10, .85)
light.rod("Gallery corbel", (0,10.12,0), (0,10.40,0), .92, "gold", 12, 1.24)
light.rod("Gallery", (0,10.38,0), (0,10.78,0), 1.32, "green_dark", 12)
light.rod("Lens", (0,10.78,0), (0,12.05,0), .82, "moonlight", 10)
for i in range(6):
    a = i * math.tau / 6
    light.rod("Lantern mullion", (.85*math.cos(a),10.78,.85*math.sin(a)), (.85*math.cos(a),12.05,.85*math.sin(a)), .055, "metal", 6)
light.rod("Roof", (0,12.05,0), (0,13.05,0), 1.12, "coral", 10, .12)

pier = Kit("pier", LAYOUT["pier"])
kits.append(pier)
pier.box("Quay", (0,.31,0), (33,1.5,13), "shore")
segmented_coping(pier.mesh, "Quay coping", (0,1.08,6.35), 33.2, .20, .55, "cream", seg_len=2.2, gap=.04, slant=.24, wear=.86)
stepped_plinth(pier.mesh, "Terminal plinth", (0,1.22,-.75), 16.8, .44, 6.5, "metal", flare=.06)
pier.box("Terminal", (0,2.65,-.75), (16.5,4.3,6.2), "shore_light", taper=(.03,.03))
slanted_wall_seam(pier.mesh, (-5.8,2.6,2.35), 1.65, 1.45, 0.0, "shore", "cream", tie_color="metal")
repair_patch_plate(pier.mesh, (5.8,1.8,2.35), 1.15, .72, 0.0, "gold", "metal")
segmented_coping(pier.mesh, "Terminal roof", (0,4.96,-.75), 18.2, .36, 7.1, "green_dark", seg_len=2.2, gap=.035)
for i in range(8):
    wx = (i-3.5)*1.87
    pier.box("Terminal window frame", (wx,2.7,2.34), (1.60,1.52,.18), "metal")
    pier.box("Terminal window sill", (wx,1.92,2.42), (1.72,.14,.28), "cream")
    pier.box("Terminal windows", (wx,2.7,2.43), (1.42,1.32,.08), "lamp")
for x in (-14,-9,9,14):
    pier.rod("Harbor lamp", (x,.9,4.6),(x,4.05,4.6),.12,"metal")
    pier.box("Harbor light", (x,4.03,4.6),(.55,.25,.43),"moonlight")


def gantry(origin, scale, yaw):
    def point(across, level, along):
        return Vector(origin)+scale*Vector((across*math.cos(yaw)-along*math.sin(yaw), level,
                                           across*math.sin(yaw)+along*math.cos(yaw)))

    def beam(start, finish, radius, paint="shore"):
        pier.rod("Harbor silhouette", point(*start), point(*finish), radius*scale, paint, 6)

    for side in (-1,1):
        for depth in (-2,2):
            beam((side*5,.4,depth), (side*3,16,depth), .55)
            beam((side*3,16,depth), (0,24,depth), .32, "coral")
            beam((0,24,depth), (side*11,16,depth), .085)
            beam((0,24,depth), (19,16,depth), .073)
            beam((side*5,3,depth), (-side*3,15,depth), .125)
            beam((11+side*.82,16,depth), (11+side*.82,7,depth), .061)
        beam((side*5,1,-3), (side*5,1,3), .64)
        beam((side*3,16,-2), (side*3,16,2), .45)
    for depth in (-2,2):
        beam((-12,16,depth), (19,16,depth), .34)
        beam((-12,17.3,depth), (19,17.3,depth), .16)
        for index in range(20):
            beam((-12+index*1.55,16+index%2*1.3,depth), (-10.45+index*1.55,17.3-index%2*1.3,depth), .117)
        beam((10,7,depth), (12,7,depth), .27, "gold")
        beam((0,24,depth), (0,24.45,depth), .21, "signal")
        beam((18.92,16,depth), (18.92,16.4,depth), .22, "signal")
    beam((10,7,-2), (10,7,2), .24)
    beam((12,7,-2), (12,7,2), .24)
    pier.box("Harbor silhouette", point(-8,18.35,0), (5*scale,3*scale,5*scale), "shore_light")
    pier.box("Distant light", point(-8,18.6,0), (5.1*scale,.35*scale,5.1*scale), "lamp")


for across, along, scale, yaw in ((-12,-5,1.57,-.32),(16,-16,1.02,.35),(42,-48,.83,-.43),
                                  (141,-19,1.34,2.72),(128,126,1.68,3.5),(-32,105,1.8,.78)):
    pier.box("Harbor silhouette", (across,0,along), (26,1.8,24), "shore")
    gantry((across,.5,along),scale,yaw)
    for row in range(3):
        for level in range(1+(row+int(across))%3):
            center = (across+row*6-7, 2.07+level*2.37, along+8.8)
            pier.box("Harbor silhouette", center, (5.96,2.33,2.42), ("blue","violet","teal")[(row+level)%3])
            for side in (-1,1):
                pier.box("Harbor silhouette", (center[0]+side*2.9,center[1],center[2]), (.12,2.35,2.49), "metal")
            for rib in range(12):
                pier.box("Harbor silhouette", (center[0]+rib*.47-2.58,center[1],center[2]+1.21), (.16,2.15,.08), "metal")
    for index in range(5):
        pier.box("Distant light", (across-11+index*5, .92, along+12), (.44,.16,.25), "lamp")
for index in range(68):
    angle = math.tau*index/68
    distance = 135+math.sin(index*9)*14
    across = 48+distance*math.sin(angle)
    along = 61-distance*math.cos(angle)
    height = 5+(index*37%16)+(9 if index%7==0 else 0)
    pier.box("Harbor silhouette", (across,-.75,along), (22,4,23), "shore")
    if index%3==2:
        pier.rod("Harbor silhouette", (across,1,along), (across,height,along), 7, "shore_light", 24)
        for level in range(3,height,3):
            pier.rod("Harbor silhouette", (across,level,along), (across,level+.23,along), 7.16, "metal", 24)
        pier.rod("Harbor silhouette", (across,height,along), (across,height+1.6,along), 7.1, "metal", 24, 1.4)
        continue
    pier.box("Harbor silhouette", (across,height/2-.5,along), (14,height,16), "facade")
    pier.box("Harbor silhouette", (across,height-.45,along), (14.5,.32,16.5), "metal")
    pier.box("Harbor silhouette", (across,height,along), (8,2,8), "shore")
    for offset in (-4.5,-2.9,3.6):
        pier.box("Harbor silhouette", (across+offset,height,along+4), (1.2,2.5,2.6), "shore_light")
    if index%4 == 1:
        for offset in (-2,2):
            pier.rod("Harbor silhouette", (across+offset,height,along), (across+offset,height+12,along), .92,"shore",8,.62)
            pier.rod("Distant light", (across+offset,height+12,along), (across+offset,height+12.55,along), .37,"signal")

drum = Kit("drum_trim")
kits.append(drum)
for level in (.045,.38,.85,1.22):
    drum.rod("Rolled seam", (0,level-.022,0),(0,level+.022,0),.455,"metal",40)
for level in (.12,1.1):
    drum.rod("Safety band", (0,level,0),(0,level+.052,0),.449,"gold",40)
drum.rod("Lid", (0,1.23,0),(0,1.246,0),.42,"blue",40)
for offset in (-.27,.27):
    drum.rod("Plug", (offset,1.24,0),(offset,1.28,0),.072,"steel",8)
    drum.rod("Recess", (offset,1.28,0),(offset,1.283,0),.045,"rubber",8)

for kit in kits:
    kit.export()

bpy.context.scene.name = "Ferry Asset Library"
preview = bpy.data.scenes.new("Last Ferry Layout")
for kit in kits:
    positions = [item["at"] for item in LAYOUT["props"] if item["asset"] == kit.name] or [kit.location]
    if kit == drum:
        positions = LAYOUT["barrels"]
    for pos in positions:
        obj = bpy.data.objects.new(kit.name, None)
        obj.instance_type = "COLLECTION"
        obj.instance_collection = kit.collection
        obj.location = xyz(pos)
        preview.collection.objects.link(obj)
camera_data = bpy.data.cameras.new("Ferry overview")
camera_data.type = "ORTHO"
camera_data.ortho_scale = 79
camera = bpy.data.objects.new("Ferry overview", camera_data)
camera.location = xyz((36, 62, 39))
camera.rotation_euler = (Vector(xyz((0,0,-4))) - camera.location).to_track_quat("-Z","Y").to_euler()
preview.collection.objects.link(camera)
preview.camera = camera
bpy.context.window.scene = preview
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source/last_ferry.blend"), compress=True)
print("FERRY_ASSETS_READY", len(kits))
