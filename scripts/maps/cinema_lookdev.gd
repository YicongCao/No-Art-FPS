extends "res://scripts/maps/cinema_base.gd"

const SURFACING = preload("res://assets/shaders/cinema_surface.gdshader")
const MINERAL = preload("res://assets/textures/cinema_mineral.png")
const LIGHTING = {
	"sandgate": {"key":"ffc887","energy":1.31,"angle":Vector3(-31,49,0),"fill":"acc8e1","ambient":.46,"mist":"d6ad85","density":.006,"day":.84},
	"amusement_park": {"key":"ff9c72","energy":.71,"angle":Vector3(-9,149,0),"fill":"9faedf","ambient":.36,"mist":"9d7391","density":.005,"day":.02},
	"night_studio": {"key":"ffdab1","energy":.14,"angle":Vector3(-61,15,0),"fill":"9bafd9","ambient":.31,"mist":"614782","density":.008},
	"bb_office": {"key":"ffc687","energy":1.23,"angle":Vector3(-6,-81,0),"fill":"91b7cb","ambient":.34,"mist":"698699","density":.005,"day":.25},
	"ginza_station": {"key":"cef0ff","energy":.21,"angle":Vector3(-56,-24,0),"fill":"91b2c4","ambient":.39,"mist":"518298","density":.005},
	"snowline": {"key":"ffcb93","energy":.98,"angle":Vector3(-19,-62,0),"fill":"a8c8ff","ambient":.46,"mist":"7396ba","density":.008,"day":.46},
	"hogwarts": {"key":"ffa371","energy":.92,"angle":Vector3(-16,-147,0),"fill":"b7b6e1","ambient":.39,"mist":"95687f","density":.005,"day":.05},
	"palm_house": {"key":"fff0d2","energy":1.24,"angle":Vector3(-35,128,0),"fill":"a3c8c0","ambient":.48,"mist":"95b9a6","density":.008,"day":.87},
}
const REPAINT = {
	"sandgate":{"purple":"76534a","pale":"d9b584","cap":"b08156","plaster":"c69770","sand":"bd905e","teal":"285956"},
	"amusement_park":{"blue":"20546e","gold":"bd7234","brick":"a53d37","white":"dbc8af"},
	"night_studio":{"gold":"ae7339","violet":"481f48","navy":"161c28","blue":"344452","ivory":"b68661"},
	"bb_office":{"carpet":"56595a","carpet_light":"666461","carpet_dark":"47494b","violet":"64372a","slate":"384248","teal":"295354","soffit":"465251"},
	"ginza_station":{"tile":"aab4ae","door":"b1b9b3","tile_dark":"5e706c","grey":"647277","ceiling":"354648"},
	"snowline":{"orange":"be5720","orange_light":"d77634","orange_dark":"783821","blue":"30495c","cobalt":"243746","purple":"394a50","plum":"263338"},
	"hogwarts":{"stone":"867464","trim":"a08774","turf":"6c853b","turf_dark":"5e773a","slate":"374355","chalk":"d8cfad"},
	"palm_house":{"frame":"366454","brick":"934c35","paving":"918779","paving_dark":"716c61","gravel":"94826b","stone":"998465","white":"b9bc9b"},
}
const FLOORS = {
	"amusement_park":{"path":"Grounds","paints":{"sand":"484146","brick":"74352d","cream":"746457"},"spacing":Vector2(.7,.44),"polish":.59},
	"ginza_station":{"path":"Architecture/island_platform","paints":{"terrazzo":"89938f"},"spacing":Vector2(.85,.85),"polish":.42},
	"night_studio":{"path":"Architecture/Shell","paints":{"floor":"343338"},"spacing":Vector2(2.4,3.6),"polish":.61},
}
var sky_paint: ShaderMaterial
var station_lamps: Array[Node3D] = []

func classify(label: String) -> int:
	var paint := label.get_slice(".",0)
	if paint=="slate" and arena.map_id=="amusement_park":return 12
	if paint in ["stone","flagstone","brick","brick_dark"]:return 9
	if paint=="basalt":return 11
	if paint in ["pale","gravel","gravel_dark","cap","trim","shade","paving_dark"]:return 2
	if paint in ["patina","frame","cobalt","galvanized","aluminum"]:return 1
	if paint in ["fern","foliage","moss","lawn","lawn_dark","palm_dark"]:return 5
	if paint in ["linen","canvas"]:return 4
	if paint in ["glass_blue","window"] or (paint=="glass" and arena.map_id=="palm_house"):return 13
	if paint in ["glass","screen","display_glass","laptop_glass"]:return 10
	if paint in ["tile_dark","terrazzo_dark"]:return 7
	return super.classify(paint)

func surface_shader(cull: int, _base: Shader) -> Shader:
	return super.surface_shader(cull,SURFACING)

func apply_weathering(material: ShaderMaterial) -> void:
	if material.shader==WALL_PAINT:
		super.apply_weathering(material)
		return
	material.set_shader_parameter("mineral",MINERAL)
	material.set_shader_parameter("detail_noise",DETAIL)

func configure_glazing() -> void:
	if arena.map_id not in ["bb_office","night_studio","palm_house","ginza_station","snowline"]:return
	var glazing := ShaderMaterial.new()
	glazing.shader = preload("res://assets/shaders/cinema_glass.gdshader")
	glazing.set_shader_parameter("detail_noise",DETAIL)
	glazing.set_shader_parameter("sky_tint",Color(LIGHTING[arena.map_id].fill))
	glazing.set_shader_parameter("lamp_tint",Color(LIGHTING[arena.map_id].key))
	glazing.set_shader_parameter("humid",arena.map_id=="palm_house")
	if arena.map_id=="bb_office":
		for pane in arena.get_node("Architecture").find_children("Glass*","MeshInstance3D",false,false):
			pane.material_override = glazing
	elif arena.map_id=="night_studio":
		for partition in ["ControlPartition","NewsroomPartition"]:
			arena.get_node("Props/"+partition+"/Glass").material_override = glazing
	elif arena.map_id=="palm_house":
		for pane in arena.get_node("Architecture/glasshouse_glass").find_children("*","MeshInstance3D",true,false):
			pane.material_override = glazing
		set_panes("Props/GlassBreach",glazing)
	else:
		var sealed := ShaderMaterial.new()
		sealed.shader = SURFACING
		sealed.set_shader_parameter("kind",13)
		sealed.set_shader_parameter("base_color",Color("527894" if arena.map_id=="snowline" else "355364"))
		apply_weathering(sealed)
		if arena.map_id=="snowline":
			set_panes("Architecture/observatory_drum",sealed)
		else:
			set_panes("Architecture/bridges",glazing)
			set_panes("Architecture/island_platform",sealed)
			set_panes("Architecture/side_passages",sealed)

func set_panes(path: String, paint: ShaderMaterial) -> void:
	for pane: MeshInstance3D in arena.get_node(path).find_children("*","MeshInstance3D",true,false):
		for index in pane.mesh.get_surface_count():
			var source := pane.mesh.surface_get_material(index)
			if source and source.resource_name.get_slice(".",0)=="glass":
				pane.set_surface_override_material(index,paint)

func configure_materials() -> void:
	var extension: Node3D = load("res://assets/models/cinema/%s.glb"%arena.map_id).instantiate()
	extension.name = "CinemaSet"
	arena.add_child(extension)
	if arena.map_id=="snowline":arena.get_node("Architecture/ridge").hide()
	configure_glazing()
	dress_barrels()
	super.configure_materials()
	var floor_profile: Dictionary = FLOORS.get(arena.map_id,{})
	var floor_root: Node3D
	if not floor_profile.is_empty():
		floor_root = arena.get_node(floor_profile.path)
		if DisplayServer.get_name()!="headless" and not (OS.has_feature("web") and arena.game.touch_mode):
			create_mirror()
	var palette: Dictionary = REPAINT[arena.map_id]
	var finishes := surface_shaders.values()
	for mesh: MeshInstance3D in arena.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		var on_floor := floor_root and floor_root.is_ancestor_of(mesh)
		var reflective := false
		for index in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if not source:continue
			var label := source.resource_name.get_slice(".",0)
			if on_floor and floor_profile.paints.has(label):
				mesh.set_surface_override_material(index,floor_material(floor_profile,label))
				reflective = true
			elif palette.has(label):
				var paint := mesh.get_active_material(index) as ShaderMaterial
				if paint and finishes.has(paint.shader):
					paint.set_shader_parameter("base_color",Color(palette[label]))
		if mirror and not reflective and not "station_shell" in str(mesh.get_path()):
			mesh.layers |= REFLECTION_LAYER
		if arena.map_id=="ginza_station" and extension.is_ancestor_of(mesh) and "pearl" in mesh.name:
			station_lamps.append(mesh)

func floor_material(profile: Dictionary, label: String) -> ShaderMaterial:
	if cache.has(label):return cache[label]
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/cinema_floor.gdshader")
	paint.set_shader_parameter("stone",Color(profile.paints[label]))
	paint.set_shader_parameter("mineral",MINERAL)
	paint.set_shader_parameter("detail_noise",DETAIL)
	paint.set_shader_parameter("spacing",profile.spacing)
	paint.set_shader_parameter("polish",profile.polish)
	paint.set_shader_parameter("puddles",arena.map_id=="amusement_park")
	if mirror:
		paint.set_shader_parameter("reflection_tex",reflection.get_texture())
		paint.set_shader_parameter("reflecting",true)
	cache[label] = paint
	return paint

func lamp(at: Vector3, tint: String, energy: float, reach: float) -> OmniLight3D:
	var source := OmniLight3D.new()
	source.light_color = Color(tint)
	source.light_energy = energy
	source.omni_range = reach
	source.omni_attenuation = 1.28
	source.position = at
	add_child(source)
	fixture_count += 1
	return source

func configure_fixtures() -> void:
	super.configure_fixtures()
	match arena.map_id:
		"sandgate":
			for depth in [11.4,6.2,1.,-2.9]:
				lamp(Vector3(15.55,3.42,depth),"ffae55",3.,6.)
				lamp(Vector3(21.26,3.78,depth),"ffae55",2.6,5.)
		"amusement_park":
			for side in [-1,1]:
				for depth in [-13,1,13]:
					lamp(Vector3(side*6,3.4,depth),"ff3875" if side<0 else "24ccff",7.,9.)
				lamp(Vector3(side*2.55,2.3,3.6),"ffa94b",4.5,7.)
		"night_studio":
			for side in [-1,1]:
				lamp(Vector3(side*7.8,2.9,-6.5),"ff236c",7.,7.)
				lamp(Vector3(side*6.,4.,1.5),"19baff",6.8,9.)
				lamp(Vector3(side*4.5,1.2,-1.2),"ff923d",2.3,5.)
				lamp(Vector3(side*15.,3.,8.),"ffc981",4.,9.)
		"bb_office":
			for right in [-14,0,7,21]:
				for depth in [-10.,2.,13.]:
					lamp(Vector3(right,3.2,depth),"9ce2ff" if right<6 else "ffce92",3.1,8.2)
		"ginza_station":
			for side in [-1,1]:
				for depth in [-9,-4,7,12,17]:
					station_lamps.append(lamp(Vector3(side*3.6,3.8,depth),"ffe9bd",4.2,7.8))
				for depth in [-9,4,16]:
					lamp(Vector3(side*4.1,.9,depth),"4adfff",1.,4.)
		"snowline":
			lamp(Vector3(0,2.73,10.),"ffa957",5.,5.8)
			for side in [-1,1]:
				lamp(Vector3(side*4.6,3.,3.4),"ffc46f",5.,8.)
				lamp(Vector3(side*4.6,3.,-6.),"5fe7ff",4.7,8.)
		"hogwarts":
			for index in range(8):
				var angle := TAU*index/8
				lamp(Vector3(-25.3+17.3*cos(angle),3.3,16.5+21.3*sin(angle)),"ff932f",6.,8.5)
			lamp(Vector3(-16,8,-22),"ffad60",13.,17.)
		"palm_house":
			for side in [-1,1]:
				lamp(Vector3(side*2.6,2.78,16.4),"ffbf65",2.7,5.1)
				lamp(Vector3(side*3,3.32,8.9),"ffce7b",3.8,6.3)
				lamp(Vector3(side*5,3.,-3),"b9ffcd",3.1,6.6)

func configure_atmosphere() -> void:
	super.configure_atmosphere()
	var env: Environment = arena.environment_override
	var profile: Dictionary = LIGHTING[arena.map_id]
	if profile.has("day"):
		sky_paint = ShaderMaterial.new()
		sky_paint.shader = preload("res://assets/shaders/cinema_sky.gdshader")
		var clouds := preload("res://assets/textures/cinema_daybreak.png") if profile.day>.7 else preload("res://assets/textures/ferry_squall.png")
		sky_paint.set_shader_parameter("cloudbank",clouds)
		sky_paint.set_shader_parameter("zenith",Color(profile.fill).darkened(.59))
		sky_paint.set_shader_parameter("horizon",Color(profile.mist))
		sky_paint.set_shader_parameter("daylight",profile.day)
		sky_paint.set_shader_parameter("nightfall",0.)
		env.background_mode = Environment.BG_SKY
		if not env.sky:
			env.sky = Sky.new()
			env.sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.sky.sky_material = sky_paint
		if arena.map_id=="hogwarts":arena.sky_paint = sky_paint
	env.fog_enabled = true
	env.fog_density = profile.density
	env.fog_light_color = Color(profile.mist)
	env.fog_light_energy = .58
	env.fog_sky_affect = .035
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = .96
	env.glow_enabled = true
	env.glow_intensity = .56
	env.glow_bloom = .035
	env.glow_hdr_threshold = .85
	if arena.map_id=="palm_house" and DisplayServer.get_name()!="headless":
		add_child(preload("res://scripts/maps/local_mist.gd").new(arena.game,Vector2(.004,.003),[
			[Vector3(-3,2.65,6.4),Vector3(4,2.35,3),Color("c8f1da"),.105],
			[Vector3(5.9,2,2.1),Vector3(3.4,2.15,5.3),Color("ffedbc"),.075],
			[Vector3(-1,2.1,-6.6),Vector3(6.6,2.6,3.6),Color("b7e6d9"),.085],
		]))

func apply_state(active: bool) -> void:
	frenzy = active
	var env: Environment = arena.environment_override
	var sun: DirectionalLight3D = arena.game.sun
	var profile: Dictionary = LIGHTING[arena.map_id]
	sun.rotation_degrees = profile.angle
	sun.light_color = Color("ff955e") if active else Color(profile.key)
	sun.light_energy = profile.energy*(.6 if active else 1.)
	sun.shadow_bias = .055
	env.ambient_light_color = Color(profile.fill).lerp(Color("ff838c"),.43 if active else 0.)
	env.ambient_light_energy = profile.ambient*(.82 if active else 1.)
	if sky_paint:
		sky_paint.set_shader_parameter("sun_direction",sun.global_basis.z)
		sky_paint.set_shader_parameter("frenzy",1. if active and arena.map_id!="amusement_park" else 0.)
	if not has_meta(&"frenzy_fixtures"):
		var fixtures := station_lamps.duplicate()
		for entry in receivers:
			if entry.mode!="station":continue
			fixtures.append(entry.node)
			if entry.has("light"):fixtures.append(entry.light)
		var roofs: Array[ShaderMaterial] = []
		for paint in cache.values():
			if paint is ShaderMaterial and paint.get_shader_parameter("roof_pattern")==true:
				roofs.append(paint)
		set_meta(&"frenzy_fixtures",fixtures)
		set_meta(&"frenzy_roofs",roofs)
	for source: Node3D in get_meta(&"frenzy_fixtures"):source.visible = not active
	for paint: ShaderMaterial in get_meta(&"frenzy_roofs"):
		paint.set_shader_parameter("daylight",0. if active else 1.)

func _process(_delta: float) -> void:
	update_mirror()
