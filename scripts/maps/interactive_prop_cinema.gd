extends RefCounted

const ORIGINAL = {
	"wood":"b87952","edge":"f1d29a","red":"e86759","gold":"f3c95e","blue":"58a9dd",
	"teal":"3c9390","purple":"9b75c0","dark":"283e52","white":"f2eacf","green":"73ae69",
	"leaf":"3c7855","glass":"afe3ea","terra":"ca7758","soil":"685044","silver":"a7bbcb","pink":"ed87b3"
}
enum { MATTE, WOOD, METAL, FABRIC, ICE, DIAL, DISPLAY, ARMOR, FOIL, PRINT, STRIP_LIGHT, LENS, SNOW, KEYS }
const IRON = ["414a4d",METAL]
const BRASS = ["bb874a",METAL]
const STEEL = ["9a9e9b",METAL]
const FROZEN = ["a4bfd0",ICE]
const DEFAULTS = {
	"wood":["865738",WOOD],"edge":["c19e6c",MATTE],"red":["b74230",MATTE],"gold":BRASS,
	"blue":["395465",METAL],"teal":["32605c",METAL],"purple":["623737",FABRIC],
	"dark":["26292b",MATTE],"white":["d8ceaf",MATTE],"green":["4a643d",MATTE],
	"leaf":["40613a",MATTE],"terra":["a95333",MATTE],"soil":["493326",MATTE],
	"silver":STEEL,"pink":["8e5041",METAL],"glass":FROZEN
}
const FINISHES = {
	"icicles":{"blue":IRON,"silver":STEEL},
	"frost":{"gold":["9c5837",METAL],"blue":IRON},
	"snowman":{"white":["d2dfed",SNOW],"red":["843626",FABRIC],"dark":["252324",FABRIC]},
	"figures":{"white":STEEL,"gold":BRASS,"teal":["376363",ARMOR],"purple":["804634",ARMOR],"dark":["252c32",LENS]},
	"screens":{"dark":IRON,"blue":["14272e",DISPLAY],"white":["373e42",KEYS]},
	"target":{"purple":["684228",DIAL],"gold":["c5a16b",DIAL],"teal":["9c3120",DIAL]},
	"armor":{"silver":["98928a",ARMOR],"teal":["78342b",ARMOR],"dark":["221f1b",METAL]},
	"vending":{"red":IRON,"white":STEEL,"gold":["bd703c",FOIL],"blue":["537785",FOIL],"teal":["496853",FOIL]},
	"newspapers":{"white":["dbd3bc",PRINT],"red":["733322",MATTE]},
	"umbrellas":{"blue":["304150",FABRIC],"white":["9f8767",FABRIC],"purple":["733d34",FABRIC],"teal":IRON},
	"cans":{"red":["be4835",FOIL],"teal":["336861",FOIL],"white":["bda475",FOIL]},
	"popcorn":{"red":["873931",METAL],"gold":["ca9452",MATTE],"white":["dacdae",FOIL]},
	"balloons":{"purple":IRON,"gold":["d3963e",MATTE],"blue":["427483",MATTE]},
	"vests":{"teal":IRON,"gold":["cc6024",FABRIC],"white":STEEL},
	"chairs":{"white":STEEL,"teal":["4a7070",FABRIC]},
	"bottles":{"green":["436555",METAL],"white":["c5ae7d",MATTE]},
	"paper_roll":{"blue":["697175",FABRIC]},
	"foam":{"white":["a3a09b",FABRIC]},
	"soilbags":{"edge":["a08b62",FABRIC]},
	"fruit":{"gold":["d79330",MATTE]},
	"pots":{"teal":["566961",MATTE],"blue":["867056",MATTE]},
	"slats":{"teal":["466461",WOOD],"edge":BRASS}
}

var parts := {}
var swatches := {}
var surface := ShaderMaterial.new()
var glazing := ShaderMaterial.new()

func _init() -> void:
	surface.shader = preload("res://assets/shaders/cinema_prop.gdshader")
	glazing.shader = preload("res://assets/shaders/cinema_prop_glass.gdshader")
	for paint in [surface,glazing]:
		paint.set_shader_parameter("detail_noise",preload("res://assets/textures/rain_market/surface_noise.png"))
		paint.set_shader_parameter("mineral",preload("res://assets/textures/cinema_mineral.png"))

func dress(prop: Node3D) -> void:
	var kind: String = prop.kind
	for part: MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
		if part.name=="Target0" and kind in ["vending","popcorn","vests"]:
			part.material_override = glazing
			continue
		var source := part.mesh
		if not parts.has(source):
			parts[source] = build_part(kind,part)
		part.mesh = parts[source]
		part.material_override = surface

func swatch(color: Color) -> String:
	if not swatches.has(color):
		var nearest := INF
		for label in ORIGINAL:
			var delta := Color(ORIGINAL[label]).srgb_to_linear()-color
			var distance := Vector3(delta.r,delta.g,delta.b).length_squared()
			if distance<nearest:
				nearest = distance
				swatches[color] = label
	return swatches[color]

func build_part(kind: String, part: MeshInstance3D) -> ArrayMesh:
	var data := part.mesh.surface_get_arrays(0)
	var palette: Dictionary = FINISHES.get(kind,{})
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var styles := PackedVector2Array()
	var base := part.name=="Base"
	var slot := int(str(part.name).trim_prefix("Target")) if str(part.name).begins_with("Target") else -1
	if kind=="icicles" and slot>=0:
		return build_ice(part.get_aabb().size.y,slot)
	var tints := {}
	for index in points.size():
		var label := swatch(colors[index])
		var finish: Array = palette.get(label,DEFAULTS[label])
		var point := points[index]
		if kind=="screens" and slot==0 and label=="white":
			finish = palette.blue
		elif kind=="figures" and label=="gold" and point.y<.04:
			point.y = point.y*2.6+.025
		elif kind=="figures" and label=="white":
			normals[index] = (point-Vector3.UP*.52).normalized()
		elif kind=="armor" and label=="teal":
			point.x *= .68+.32*smoothstep(-.33,.04,point.y)
		elif kind=="armor" and label=="silver":
			normals[index] = (point*Vector3(1.,.86,1.35)).normalized()
		elif kind=="snowman" and label=="red":
			point = Vector3(point.x*.18+.09,point.y*1.8-.08,point.z*.55+.135-(point.y-.10)*.34)
		elif kind=="snowman" and label=="white":
			normals[index] = point.normalized()
		elif label=="wood" and point.y<-.035 and kind in ["screens","figures","takeout","clapper","cans","seedlings"]:
			finish = IRON
		points[index] = point
		if not tints.has(finish[0]):tints[finish[0]] = Color(finish[0])
		colors[index] = tints[finish[0]]
		styles.append(Vector2(finish[1],slot))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = styles
	arrays[Mesh.ARRAY_INDEX] = data[Mesh.ARRAY_INDEX]
	if base and kind=="vending":
		for height in [.40,.77,1.14]:
			panel(arrays,Vector3(0,height,.02),Vector3(.84,.045,.44),STEEL)
			panel(arrays,Vector3(0,height,.247),Vector3(.81,.024,.018),["e6c88a",STRIP_LIGHT])
		panel(arrays,Vector3(0,.23,.21),Vector3(.84,.34,.16),IRON)
		panel(arrays,Vector3(0,.215,.296),Vector3(.58,.135,.014),DEFAULTS.dark)
		panel(arrays,Vector3(0,.29,.31),Vector3(.61,.018,.035),STEEL)
		panel(arrays,Vector3(0,1.574,.298),Vector3(.80,.025,.014),["c6e4ed",STRIP_LIGHT])
	elif base and kind=="popcorn":
		panel(arrays,Vector3(0,1.085,.229),Vector3(.68,.023,.038),["ffcf8e",STRIP_LIGHT])
		panel(arrays,Vector3(0,.42,.24),Vector3(.62,.018,.021),BRASS)
	elif base and kind=="vests":
		for side in [-1,1]:
			panel(arrays,Vector3(side*.535,.1,.24),Vector3(.08,1.04,.48),IRON)
		panel(arrays,Vector3(0,.60,.24),Vector3(1.15,.07,.48),STEEL)
	elif base and kind=="icicles":
		panel(arrays,Vector3(-.55,.94,0),Vector3(1.27,.042,.22),["d2dfed",SNOW])
		for position in [0.,-1.1]:
			panel(arrays,Vector3(position,-.88,0),Vector3(.18,.09,.28),IRON)
	elif kind=="snowman" and slot==1:
		var scarf := CylinderMesh.new()
		scarf.height = .11
		scarf.top_radius = .21
		scarf.bottom_radius = .29
		scarf.radial_segments = 18
		scarf.rings = 0
		append_piece(arrays,scarf,Vector3.UP*.225,palette.red)
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func panel(arrays: Array, center: Vector3, size: Vector3, finish: Array) -> void:
	var box := BoxMesh.new()
	box.size = size
	append_piece(arrays,box,center,finish)

func append_piece(arrays: Array, piece: PrimitiveMesh, center: Vector3, finish: Array) -> void:
	var faces := piece.get_mesh_arrays()
	var offset: int = arrays[Mesh.ARRAY_VERTEX].size()
	for corner in faces[Mesh.ARRAY_VERTEX]:
		arrays[Mesh.ARRAY_VERTEX].append(corner+center)
		arrays[Mesh.ARRAY_COLOR].append(Color(finish[0]))
		arrays[Mesh.ARRAY_TEX_UV2].append(Vector2(finish[1],-1))
	arrays[Mesh.ARRAY_NORMAL].append_array(faces[Mesh.ARRAY_NORMAL])
	for index in faces[Mesh.ARRAY_INDEX]:arrays[Mesh.ARRAY_INDEX].append(offset+index)

func build_ice(height: float, slot: int) -> ArrayMesh:
	var crystal := CylinderMesh.new()
	crystal.radial_segments = 12
	crystal.rings = 11
	crystal.height = height
	crystal.top_radius = .098
	crystal.bottom_radius = .005
	var arrays := crystal.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	var styles := PackedVector2Array()
	for index in points.size():
		var point := points[index]
		var along := point.y/height+.5
		var phase := along*16.+float(slot)*3.75
		var scale := .69+.095*sin(phase)+.09*sin(point.z*64.+slot)+.20*along
		point.x = point.x*scale + (1.-along)*sin(phase*.34)*.029
		point.z = point.z*scale + (1.-along)*cos(phase*.28)*.019
		point.y = lerpf(-height*.5,.34,along)
		points[index] = point
		colors.append(Color(FROZEN[0]))
		styles.append(Vector2(ICE,slot))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = styles
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result
