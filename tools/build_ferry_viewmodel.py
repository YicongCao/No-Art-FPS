import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from toy_blocks import PAINT, ROOT, begin, box, cyl, export, finish, reset, sculpt_loft, segment, wedge, xyz

reset(ROOT / "assets/models/ferry")
PAINT.update({
    "graphite": ("27313A", .36, .68, 0),
    "ceramic": ("707C7D", .34, .31, 0),
    "carbon": ("121920", .59, .13, 0),
    "titanium": ("9CA9AA", .26, .89, 0),
    "oxide": ("BC4B1E", .38, .38, 0),
    "bronze": ("B1814F", .28, .78, 0),
    "phosphor": ("64EBF2", .24, .05, 2.2),
    "amber": ("FF841F", .24, .08, 1.8),
    "leather": ("332F2D", .74, 0, 0),
    "canvas": ("434B45", .84, 0, 0),
})
begin("Pelagic")


def shell(label, sections, coating):
    sculpt_loft(label, (0,0,0), [(depth,0,level,width,height) for depth,level,width,height in sections],
                coating, axis="z", exponent=.42, sides=24)


def hoop(label, depth, radius, width, coating):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=width, major_segments=64,
                                    minor_segments=12, location=xyz((0,.269,depth)), rotation=(math.pi/2,0,0))
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    finish(bpy.context.object,label,coating,0)


shell("Inner shell", [(-.94,.008,.09,.102),(-.71,.012,.12,.148),(-.32,.008,.16,.19),
                      (-.26,0,.176,.217),(.29,-.006,.187,.21),(.53,-.03,.153,.184)], "carbon")
shell("Stern fairing", [(.155,.012,.196,.206),(.19,.014,.21,.213),(.38,-.012,.18,.18),
                       (.49,-.026,.162,.166)], "graphite")
shell("Nose", [(-1,.01,.094,.089),(-.96,.01,.114,.111),(-.87,.01,.113,.114),
                (-.83,.01,.092,.09)], "graphite")
for depth, shade in ((-.945,"bronze"),(-.904,"carbon"),(-.862,"oxide"),(-.825,"titanium"),(-.798,"phosphor")):
    cyl("Inlay",(0,.01,depth),.063,.016,shade,"z",32,.003)
shell("Fore fairing", [(-.778,.013,.124,.128),(-.73,.019,.155,.169),(-.46,.01,.173,.194),
                        (-.33,.01,.158,.178)], "ceramic")
shell("Armored spine", [(-.35,.018,.147,.17),(-.29,.019,.19,.207),(.078,.008,.21,.224),
                       (.135,.008,.192,.215)], "graphite")
for depth in (-.717,-.693,-.408,-.38,-.35):
    cyl("Insulator",(0,.016,depth),.093,.015,"carbon","z",16,.002)
for side in (-1,1):
    for index in range(6):
        depth = -.65+index*.039
        box("Gasket",(side*.081,.03,depth),(.013,.075,.023),"carbon",.005,(-.38,0,0))
        box("Heat tint",(side*.088,.03,depth),(.006,.06,.007),"bronze",.002,(-.38,0,0))
    wedge("Cheek",(side*.094,.012,-.088),(.025,.40),(.027,.325),.146,
          "ceramic",.009,top_shift=(0,.031))
    box("Recess",(side*.11,.037,-.056),(.012,.057,.253),"carbon",.006)
    box("Light guide",(side*.117,.04,-.091),(.006,.011,.155),"phosphor",.002)
    for index in range(4):
        box("Index",(side*.118,.038,.011+index*.014),(.007,.031,.006),"bronze",.002,(-.28,0,0))
    for depth in (-.18,.079,.21):
        cyl("Bezel",(side*.109,-.03,depth),.017,.013,"graphite","x",24,.003)
        cyl("Captive stud",(side*.116,-.03,depth),.01,.006,"titanium","x",6,.001)
        cyl("Socket",(side*.12,-.03,depth),.005,.002,"carbon","x",6,.0006)
    for index in range(5):
        box("Side rib",(side*.097,.022,.186+.024*index),(.024,.105,.015),"carbon",.004,(.18,0,0))
    box("Safety paint",(side*.089,.062,.142),(.028,.10,.036),"oxide",.006,(.19,0,0))
    segment("Shoulder",(side*.063,.093,-.31),(side*.074,.096,.114),(.027,.029),"carbon",.005)
    for index in range(4):
        box("Chevron",(side*.079,.096,-.043+index*.037),(.02,.018,.014),"oxide",.002,(0,.38*side,0))
box("Top inset",(0,.12,-.024),(.123,.033,.59),"carbon",.008)
for index in range(14):
    depth = -.325+index*.041
    box("Spine plate",(0,.143,depth),(.115,.021,.024),"graphite",.004)
    box("Machined edge",(0,.152,depth+.008),(.096,.003,.003),"titanium",.001)
    box("Slot",(0,.154,depth),(.044,.003,.01),"carbon",.001)
box("Base",(0,.166,-.17),(.168,.046,.155),"graphite",.011)
for side in (-1,1):
    segment("Cradle",(side*.061,.175,-.178),(side*.078,.246,-.176),(.025,.074),"graphite",.006)
    cyl("Control",(side*.089,.205,-.17),.036,.035,"carbon","x",32,.004)
    cyl("Control edge",(side*.109,.205,-.17),.031,.009,"bronze","x",32,.002)
    cyl("Dial",(side*.116,.205,-.17),.023,.009,"graphite","x",32,.002)
    for index in range(14):
        phase = index*math.tau/14
        box("Knurl",(side*.09,.205+.036*math.cos(phase),-.17+.036*math.sin(phase)),
            (.029,.005,.006),"ceramic",.001,(phase,0,0))
    box("Locator",(side*.054,.18,-.09),(.014,.009,.004),"phosphor",.002)
for depth, radius, width, shade in ((-.213,.069,.011,"carbon"),(-.195,.071,.014,"graphite"),
                                     (-.177,.074,.009,"oxide"),(-.16,.071,.013,"graphite"),
                                     (-.145,.07,.008,"titanium"),(-.138,.066,.006,"carbon")):
    hoop("Optic surround",depth,radius,width,shade)
for index in range(3):
    angle = math.pi*(.5+index*.5)
    box("Fiducial",(.065*math.sin(angle),.269+.065*math.cos(angle),-.131),(.007,.007,.004),"phosphor",.001)
wedge("Guide",(0,.144,-.65),(.067,.072),(.018,.024),.092,"graphite",.004)
box("Light pip",(0,.197,-.65),(.012,.016,.015),"amber",.002)
for side in (-1,1):
    segment("Guard",(side*.028,.107,-.65),(side*.046,.195,-.65),(.012,.021),"graphite",.003)
    offset = -.066 if side<0 else .05
    depth = -.445 if side<0 else .243
    sculpt_loft("Palm",(offset,-.135,depth),[(-.093,0,.023,.108,.133),(-.045,0,0,.155,.187),
                (.043,0,0,.159,.182),(.082,0,0,.127,.135)],"leather",exponent=.69)
    for index in range(4):
        station = depth+(index-1.5)*.042
        segment("Finger",(offset+side*.051,-.143,station),(offset+side*.055,-.055,station+.015),
                (.045,.039),"leather",.016)
        box("Knuckle",(offset+side*.077,-.087,station),(.019,.048,.034),"carbon",.007)
    segment("Thumb",(offset+side*.063,-.115,depth+.082),(offset+side*.039,.002,depth+.012),
            (.062,.063),"leather",.025)
    wrist = (offset+side*.078,-.248,depth+.096)
    segment("Wrist",(offset,-.17,depth),wrist,(.152,.15),"carbon",.034)
    segment("Sleeve",wrist,(offset+side*.21,-.49,depth+.29),(.209,.214),"canvas",.054)
    for index, shade in enumerate(("graphite","carbon","oxide","carbon")):
        box("Cuff",(wrist[0]+side*index*.01,wrist[1]-index*.016,wrist[2]+index*.013),
            (.205,.022,.208),shade,.008,(-.54,0,side*.35))

bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source/ferry_viewmodel.blend"),compress=True)
export("pelagic")
