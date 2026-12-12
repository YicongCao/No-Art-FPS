"""Build eight editable set extensions and one batched GLB per arena."""
from collections import defaultdict
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/models/cinema"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
PALETTE = {
    "iron": "26343c", "steel": "88989b", "brass": "b88a4f", "copper": "a95a33",
    "rubber": "1c2326", "oak": "704631", "stone": "887b68", "plaster": "c59c76",
    "patina": "376f69", "foliage": "275838", "fern": "639345", "slate": "35414b",
    "canvas": "cf6933", "linen": "dcc9a4", "ice": "bedae5", "basalt": "405465",
    "tungsten": "ffb14a", "pearl": "fff1d3", "cyan": "4bd8ff", "rose": "ff365e",
}
MATERIALS = {}
for name, rgb in PALETTE.items():
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    material.use_backface_culling = name not in ("linen","canvas","fern","foliage")
    shader = material.node_tree.nodes.get("Principled BSDF")
    color = [int(rgb[index:index + 2], 16) / 255 for index in (0, 2, 4)]
    material.diffuse_color = (*[value ** 2.2 for value in color], 1)
    shader.inputs["Base Color"].default_value = material.diffuse_color
    if name in ("tungsten", "pearl", "cyan", "rose"):
        shader.inputs["Emission Color"].default_value = material.diffuse_color
        shader.inputs["Emission Strength"].default_value = 3.2
    MATERIALS[name] = material


class Set:
    def __init__(self, name):
        self.name = name
        self.groups = defaultdict(lambda: ([], []))
        self.random = Random(name)

    def mesh(self, paint, vertices, faces):
        points, polygons = self.groups[paint]
        offset = len(points)
        points.extend((right, -back, up) for right, up, back in vertices)
        polygons.extend(tuple(index + offset for index in face) for face in faces)

    def box(self, paint, at, size, yaw=0):
        points = []
        for side, up, depth in ((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                                (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)):
            right, back = side * size[0] / 2, depth * size[2] / 2
            points.append((at[0] + right*cos(yaw) + back*sin(yaw), at[1] + up*size[1]/2,
                           at[2] + back*cos(yaw) - right*sin(yaw)))
        self.mesh(paint, points, [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])

    def rod(self, paint, start, end, radius, tip=None, sides=8):
        axis = (Vector(end) - Vector(start)).normalized()
        tangent = axis.orthogonal().normalized()
        cross = axis.cross(tangent)
        points = [Vector(center) + width*(tangent*cos(tau*index/sides) + cross*sin(tau*index/sides))
                  for center, width in ((start,radius),(end,tip or radius)) for index in range(sides)]
        faces = [tuple(reversed(range(sides))), tuple(range(sides, 2*sides))]
        for index in range(sides):
            other = (index+1) % sides
            faces.append((index,other,other+sides,index+sides))
        self.mesh(paint, points, faces)

    def curve(self, paint, points, radius, sides=6):
        for first, second in zip(points, points[1:]):
            self.rod(paint, first, second, radius, sides=sides)

    def cable(self, start, end, sag, steps, bulbs=()):
        line = [Vector(start).lerp(Vector(end), index/steps) - Vector((0,sag*sin(pi*index/steps),0))
                for index in range(steps+1)]
        self.curve("rubber", line, .022)
        if bulbs:
            for index, point in enumerate(line[1:-1]):
                self.rod("iron", point, point-Vector((0,.12,0)), .039)
                self.rod(bulbs[index % len(bulbs)], point-Vector((0,.12,0)), point-Vector((0,.25,0)), .054, .094)

    def export(self):
        collection = bpy.data.collections.new(self.name)
        bpy.context.scene.collection.children.link(collection)
        bpy.ops.object.select_all(action="DESELECT")
        for paint, (points, faces) in self.groups.items():
            mesh = bpy.data.meshes.new(self.name+"_"+paint)
            mesh.from_pydata(points, [], faces)
            assert not mesh.validate()
            mesh.update()
            mesh.materials.append(MATERIALS[paint])
            model = bpy.data.objects.new(mesh.name, mesh)
            collection.objects.link(model)
            if paint in ("iron","steel","brass","copper","oak","stone","patina"):
                bevel = model.modifiers.new("Machined edges", "BEVEL")
                bevel.width = .009
                bevel.segments = 1
                bevel.angle_limit = 1.2
                bevel.harden_normals = True
            model.select_set(True)
        result = bpy.ops.export_scene.gltf(filepath=str(OUT / (self.name+".glb")), use_selection=True,
                                           export_apply=True, export_yup=True, export_cameras=False,
                                           export_animations=False, export_texcoords=False)
        assert "FINISHED" in result
        collection.hide_viewport = True
        collection.hide_render = True


def sandgate(scene):
    for side in (-1,1):
        for slot in range(10):
            right = -29+slot*6
            height = scene.random.uniform(6,13)
            scene.box("plaster",(right,height/2,side*29),(5.9,height,6))
            scene.box("stone",(right,height,side*29),(6.2,.35,6.3))
            for offset in (-1.8,0,1.8):
                scene.box("oak",(right+offset,height-1.6,side*25.98),(.75,1.55,.11))
            if slot % 3 == 1:
                for level, radius, top, width, paint in (
                    (0,1.45,4,1.42,"plaster"),(4,1.75,4.4,1.8,"stone"),(4.4,1.14,6,1.12,"plaster"),
                    (6,1.32,6.8,.99,"patina"),(6.8,.99,7.7,.12,"patina"),(7.7,.09,8.5,.035,"brass")):
                    scene.rod(paint,(right,height+level,side*29),(right,height+top,side*29),radius,width,16)
    for depth in (11.7,6.5,1.3,-2.6):
        scene.cable((11.73,5.18,depth),(23.19,5.05,depth-.7),.91,14)
        scene.cable((11.73,5.38,depth),(23.19,5.19,depth-.7),.46,14)
        for slot in range(5):
            fraction = (slot+1)/6
            right = 11.73+11.46*fraction
            back = depth-.7*fraction
            height = 5.18-.13*fraction-.91*sin(pi*fraction)
            for low, high, radius, tip, paint in ((0,.15,.05,.18,"brass"),(.15,.47,.16,.105,"tungsten"),
                                                   (.47,.6,.15,.025,"brass")):
                scene.rod(paint,(right,height-low,back),(right,height-high,back),radius,tip)
    for right, back, width, turn in ((12,7,5,1),(22.98,3.3,4,-1),(-3.3,6.2,4,1)):
        for index in range(12):
            depth = back+index*.38
            def point(step, edge):
                fraction = step/12
                return (right+turn*width*fraction,4.83-1.13*fraction-.57*sin(pi*fraction)
                        +.042*edge,depth+.38*edge+.1*sin(pi*fraction))
            for step in range(12):
                panel = [point(step,0),point(step,1),point(step+1,1),point(step+1,0)]
                scene.mesh("canvas" if index%4 else "linen",panel,[(0,1,2,3)])
            if not index%3:
                scene.curve("oak",[point(step,0) for step in range(13)],.038)
        scene.rod("oak",point(12,1),(right+turn*width,3.7,back),.063)
        for depth in (back,back+4.56):
            anchor = 5.6 if right<0 else (23.15 if turn==1 else 11.8)
            scene.rod("rubber",(right+turn*width,3.7,depth),(anchor,5.3,depth),.028)
    for depth in (-2,.8,4.2,7.5,10.8,14):
        scene.box("stone",(23.03,2.68,depth),(.23,5.4,.36))
        for level in (.25,2.06,4.98):
            scene.box("plaster",(22.98,level,depth),(.36,.25,.55))
        for offset in range(6):
            scene.box("oak",(22.99,5.12,depth+offset*.46),(.64,.16,.15))


def amusement_park(scene):
    def rim(index, radius, depth):
        angle = tau*index/48
        return (-18+radius*cos(angle),15+radius*sin(angle),depth)
    for depth in (-34,-31.8):
        for radius, paint in ((13.2,"iron"),(12.5,"rose"),(12.12,"steel")):
            scene.curve(paint,[rim(index,radius,depth) for index in range(49)],.104)
        for index in range(48):
            scene.rod("steel",rim(index,13.2,depth),rim(index+1,12.12,depth),.065)
            if not index%2:
                scene.rod("steel",rim(index,12.5,depth),rim(index+5,1,depth),.043)
                scene.rod("cyan",rim(index,12.5,depth),rim(index-5,1,depth),.035)
        for foot in (-6,6):
            scene.rod("iron",(-18+foot,-2,depth),(-18,15,depth),.59,.27)
        scene.rod("tungsten",(-18,15,depth-.18),(-18,15,depth+.18),1.35,sides=24)
    for index in range(0,48,3):
        scene.rod("iron",rim(index,13.2,-34),rim(index,13.2,-31.8),.105)
        right, height, back = rim(index,13.2,-32.9)
        for level, width, paint in ((-.29,.22,"rose"),(-.85,.92,"iron"),(-1.43,.28,"tungsten")):
            scene.box(paint,(right,height+level,back),(1.66,width,1.65))
    for side in (-1,1):
        for depth in (-14,1,14):
            scene.rod("iron",(side*35,-2,depth),(side*35,8,depth),.16,.091)
            scene.cable((side*35,8,depth),(side*9,6.7,depth),1.7,24,("cyan","pearl"))
            if side==1:
                scene.cable((-9,6.7,depth),(9,6.7,depth),.86,22,("tungsten","rose","pearl"))
        scene.cable((side*9,6.7,-14),(side*9,6.7,14),1.45,32,("pearl","tungsten"))
    for index in range(50):
        height = scene.random.uniform(4,17)
        scene.box("slate",(-75+index*3,height/2,-53),(3.8,height,6))


def night_studio(scene):
    for depth in (-8,-3,2,7,12):
        for offset in (-.23,.23):
            for height in (6.34,6.89):
                scene.rod("steel",(-10.4,height,depth+offset),(10.4,height,depth+offset),.045)
            for index in range(32):
                right = -10.4+index*.65
                scene.rod("steel",(right,6.34+index%2*.55,depth+offset),
                          (right+.65,6.89-index%2*.55,depth+offset),.031)
        for right in (-9,-6,-3,0,3,6,9):
            scene.rod("iron",(right,8.3,depth),(right,5.98,depth),.065)
            scene.rod("rubber",(right,6.06,depth),(right,5.65,depth-.32),.25,.31,12)
            scene.rod("cyan" if right%2 else "tungsten",(right,5.65,depth-.32),
                      (right,5.6,depth-.36),.223,sides=12)
            if right < 9:
                scene.cable((right,6.37,depth+.21),(right+3,6.37,depth+.21),.42,10)
    for side in (-1,1):
        for index in range(10):
            right = side*(6.99+.32*index)
            height = 4.9+.46*cos(index*.72)
            scene.rod("iron",(right,.05,-7.7),(right,height,-7.7),.155,sides=12)
            scene.box("rose" if index%3 else "cyan",(right,height/2,-7.52),(.045,height-.12,.052))
        for level in range(3):
            scene.box("tungsten" if level==1 else "brass",(side*4.85,.09+level*.056,-1.633),(4.6,.03,.043))
    for index in range(2):
        scene.curve("tungsten" if index else "rose",
                    [((6.99+.17*index)*cos(step*pi/48),3.06+(2.67+.17*index)*sin(step*pi/48),-7.64)
                     for step in range(49)],.044)


def bb_office(scene):
    for side in (-1,1):
        for index in range(14):
            depth = -19.5+index*3
            for level in range(7+index%4*2):
                scene.box("steel",(side*26.57,3.52-.113*level,depth),(.132,.038,2.86))
            for offset in (-1.13,1.13):
                scene.rod("iron",(side*26.57,3.7,depth+offset),(side*26.57,2.06,depth+offset),.015)
        for depth in (-15,-9,-3,3,9,15):
            for right in (3.5,12.6,17.45,23.45):
                center = side*right
                scene.box("iron",(center,3.55,depth),(1.93,.12,3.84))
                for index in range(11):
                    scene.box("oak",(center-.835+.167*index,3.42,depth),(.087,.22,3.82))
                for offset in (-1,1):
                    scene.box("pearl",(center+offset*.95,3.457,depth),(.046,.085,3.75))
                    scene.rod("iron",(center,3.79,depth+offset*1.53),(center,3.6,depth+offset*1.53),.033)
        for index in range(9):
            right = side*(index*2.6+1)
            scene.box("iron",(right,2.64,20.73),(2.49,1.44,.13))
            for slot in range(6):
                scene.box("cyan" if slot==0 else "patina",(right,2.11+.21*slot,20.65),(2.43,.09,.045))


def ginza_station(scene):
    for side in (-1,1):
        for right in (4.42,9.46,18.82):
            for offset, height, paint, radius in ((0,6.28,"steel",.17),(.36,6.32,"copper",.09),
                                                  (-.36,6.32,"iron",.104)):
                center = side*(right+offset)
                scene.rod(paint,(center,height,-22),(center,height,22),radius,sides=12)
                for depth in range(-20,21,4):
                    scene.rod("iron",(center,height,depth-.07),(center,height,depth+.07),radius+.032)
            for depth in range(-20,21,4):
                scene.box("steel",(side*right,6.044,depth),(1.35,.094,.14))
                for offset in (-.57,.57):
                    scene.rod("steel",(side*right+offset,6.05,depth),(side*right+offset,7.21,depth),.04)
        for depth in (-10,-6,6,10,14,18):
            scene.box("iron",(side*3.92,4.19,depth),(.49,.28,3.89))
            scene.box("pearl",(side*3.92,4.035,depth),(.36,.05,3.76))
            scene.box("tungsten",(side*3.665,4.19,depth),(.025,.072,3.8))
            for offset in (-1.5,1.5):
                scene.rod("iron",(side*3.92,4.29,depth+offset),(side*3.92,7.2,depth+offset),.039)
        for depth in range(-20,21,2):
            scene.box("iron",(side*4.61,.145,depth),(.09,.17,1.96))
            scene.box("cyan",(side*4.55,.15,depth),(.034,.051,1.83))
            scene.box("steel",(side*9.54,2.81,depth),(.093,.54,.18))
        for depth in (-21.9,21.9):
            for height in (3.62,4.03,4.33):
                scene.rod("steel",(side*21,height,depth),(0,height,depth),.11)


def snowline(scene):
    def polar(index, radius, height):
        angle = tau*index/40
        return (cos(angle)*radius,height,sin(angle)*radius-2.7)
    for index in range(40):
        for level, radius, paint in ((4.14,11.71,"iron"),(4.33,11.73,"steel"),(4.54,11.88,"ice"),
                                     (3.99,11.67,"copper"),(3.91,11.11,"tungsten")):
            scene.rod(paint,polar(index,radius,level),polar(index+1,radius,level),.044 if level<4 else .084)
        if index in (0,39,9,10,19,20,24,25):
            continue
        yaw = pi/2-index*tau/40
        scene.box("steel",polar(index,11.71,2.17),(.132,4.24,.156),yaw)
        for level in (.45,1.38,2.39,3.86):
            scene.box("iron",polar(index,11.79,level),(.27,.18,.075),yaw)
            scene.rod("steel",polar(index,11.82,level),polar(index,11.89,level),.049,sides=6)
        for slot in range(7):
            scene.box("iron",polar(index+.5,11.622,1.53+slot*.084),(.91,.042,.096),yaw-pi/40)
        scene.box("steel",polar(index+.5,11.63,.69),(1.66,.11,.075),yaw-pi/40)
    for side in (-1,1):
        for right in (1.55,1.99):
            scene.rod("steel",(right*side,.04,9.84),(right*side,3.08,9.84),.066)
        scene.box("tungsten",(side*1.76,1.53,9.807),(.094,2.47,.055))
        for level in (.3,1.2,2.12,2.77):
            scene.box("iron",(side*1.77,level,9.83),(.55,.085,.18))
        scene.box("rose",(side*1.59,3.175,10.61),(.74,.08,.09))
    for index in range(55):
        right = scene.random.uniform(-2.04,2.04)
        scene.rod("ice",(right,3.35,10.57),(right+.03,scene.random.uniform(2.91,3.27),10.59),
                  scene.random.uniform(.023,.061),.003,6)
    points, faces = [], []
    segments = 416
    for row in range(22):
        for index in range(segments):
            angle = tau*(index+scene.random.uniform(-.23,.23))/segments
            radius = 31+row*2.72+scene.random.uniform(-.72,.72)
            summit = 14+2.8*sin(angle*8)+sin(angle*17)
            slope = max(0,1-abs(row-summit)/16)
            ridge = 39+8*sin(5*angle)+5*cos(19*angle)-9*abs(sin(13*angle+row*.088))
            ridge -= 4*abs(sin(31*angle+row*.14))+2.4*abs(cos(67*angle-row*.23))
            height = ridge*slope+scene.random.uniform(-1.25,1.25)-4 if row else -8
            points.append((radius*cos(angle),height,radius*sin(angle)))
            if row:
                left = row*segments+index
                right = row*segments+(index+1)%segments
                faces.extend([(left-segments,right-segments,left),(left,right-segments,right)])
    scene.mesh("basalt",points,faces)


def hogwarts(scene):
    for index in range(32):
        if index in (0,1,2,3,5,6,22,23,29,30,31):
            continue
        def point(step,height,extend=3.64):
            return (-25.3+(15+extend)*cos(step*tau/32),height,16.5+(19+extend)*sin(step*tau/32))
        scene.rod("oak",point(index,1.86),point(index,5.38),.096)
        scene.rod("brass",point(index,5.38),point(index,5.78),.15,.012)
        scene.rod("oak",point(index,3.44),point(index+1,3.44),.12)
        scene.rod("oak",point(index,3.44),point(index+.5,4.58),.09)
        scene.rod("oak",point(index+1,3.44),point(index+.5,4.58),.09)
        for radius in (3.1,4.14):
            scene.curve("slate",[point(index,3.52,radius),point(index+.5,4.72,radius),
                                 point(index+1,3.52,radius)],.105)
        scene.rod("tungsten",point(index,3.47,3.16),point(index,3.87,3.16),.135)
        scene.rod("iron",point(index,3.89,3.16),point(index,4.12),.052)
    for index in range(19):
        right = index*4-39
        back = -47-scene.random.uniform(0,9)
        height = scene.random.uniform(12,27)
        scene.box("stone",(right,height/2,back),(4.6,height,8))
        scene.rod("slate",(right,height,back),(right,height+7,back),3.87,.075,8)
        for side in (-1,1):
            scene.rod("stone",(right+side*1.84,0,back+3.9),(right+side*1.84,height+1,back+3.9),.4)
            scene.rod("slate",(right+side*1.84,height+1,back+3.9),(right+side*1.84,height+4,back+3.9),.57,.044)
        for level in range(7,int(height)-2,4):
            for slot in (-1,0,1):
                scene.box("tungsten" if scene.random.random()>.4 else "iron",
                          (right+slot*.86,level,back+4.02),(.32,1.51,.097))
    for index in range(140):
        right, back = scene.random.choice((-1,1))*scene.random.uniform(47,62),scene.random.uniform(-42,53)
        height = scene.random.uniform(4,16)
        for band in range(3):
            scene.rod("foliage",(right,height*(.09+.23*band),back),(right,height*(.63+.2*band),back),
                      height*(.185-.028*band),.04,7)


def palm_house(scene):
    def frond(origin, angle, length, lift, crown=False):
        direction = Vector((cos(angle),0,sin(angle)))
        across = Vector((-sin(angle),0,cos(angle)))
        def stem(fraction):
            return Vector(origin)+direction*length*fraction+Vector((0,lift*fraction+length*.31*sin(fraction*pi),0))
        if not crown:
            scene.curve("fern",[stem(step/6) for step in range(7)],.012,4)
        for index in range(10):
            fraction = index/11
            for side in (-1,1):
                width = length*(.09+.18*sin(pi*fraction))
                base = stem(fraction)
                tip = stem(fraction+.18)+across*width*side-Vector((0,width*.49,0))
                ridge = base.lerp(tip,.46)+Vector((0,.046,0))
                scene.mesh("foliage" if index%3 else "fern",
                           (base,ridge,stem(fraction+.094),tip),[(0,1,3),(1,2,3)])
    crowns = [(-17,6.2,-17.8),(18,6.6,17.2),(-17,6.9,13.2),(19,6.4,-12.8),(-12,5.8,11.2),
              (-3.95,5.9,6.39),(5.26,6.1,5.26),(-5.26,6,-5.08),(5.26,5.8,-5.08)]
    for index in range(28):
        side = index//7
        offset = (index%7)/3.5-1
        radius = (24.4+(index%3)*.9)*1.02
        right, back = [(offset,-1),(1,offset),(-offset,1),(-1,-offset)][side]
        crowns.append((right*radius,6.5+(index%4)*1.1,back*radius))
    for center in crowns:
        for leaf in range(13):
            frond(center,leaf*tau/13,scene.random.uniform(2.3,3.86),scene.random.uniform(-1.52,.64),True)
    for side in (-1,1):
        for right, level, back in ((3.4,.01,10.54),(4.8,.01,9.83),(3.62,.07,15.91),
                                   (7.4,.75,3),(7.4,.75,-3),(3.55,.03,-10.4)):
            for index in range(10):
                frond((right*side,level,back),index*tau/10,scene.random.uniform(.81,1.64),
                      scene.random.uniform(.29,1.35))
        for right in (1.69,3.96):
            scene.rod("patina",(side*right,0,10.26),(side*right,4.82,10.26),.092,sides=12)
            for height in (.2,.42,2.82,3.04,4.48):
                scene.rod("brass",(side*right,height,10.26),(side*right,height+.11,10.26),.146)
        for level in (2.56,2.96):
            scene.rod("patina",(side*2.6,level,16.4),(side*2.6,level+.073,16.4),.278,sides=12)
        scene.rod("brass",(side*2.6,3.03,16.4),(side*2.6,3.36,16.4),.282,.025,12)
        for index in range(6):
            right, back = side*2.6+.22*cos(index*pi/3),16.4+.22*sin(index*pi/3)
            scene.rod("patina",(right,2.61,back),(right,3,back),.024)
    for index in range(8):
        angle = index*tau/8
        for slot in range(15):
            distance = -3.85+.55*slot
            right = 10.18*cos(angle)-distance*sin(angle)
            back = 10.18*sin(angle)+distance*cos(angle)
            height = scene.random.uniform(.25,1.55)
            scene.rod("foliage",(right,4.7,back),(right,4.7-height,back),.022)
            for leaf in range(8):
                start = Vector((right,4.67-leaf*height/8,back))
                end = start+Vector((scene.random.uniform(-.23,.23),-.21,scene.random.uniform(-.23,.23)))
                scene.rod("fern" if leaf%3 else "foliage",start,end,.076,.005,4)
    for radius in (1.63,1.83):
        scene.curve("brass",[(radius*cos(index*pi/32),3.05+radius*.76*sin(index*pi/32),10.26)
                             for index in range(33)],.044)
    for slot in range(13):
        angle = pi*slot/12
        scene.rod("patina",(0,3.09,10.26),(1.64*cos(angle),3.09+1.23*sin(angle),10.26),.025)
    scene.rod("brass",(0,3.17,10.25),(0,3.17,10.36),.27,sides=24)


for builder in (amusement_park, sandgate, night_studio, bb_office, ginza_station, snowline, hogwarts, palm_house):
    extension = Set(builder.__name__)
    builder(extension)
    extension.export()
bpy.data.collections["amusement_park"].hide_viewport = False
bpy.data.collections["amusement_park"].hide_render = False
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source/cinema_sets.blend"), compress=True)
