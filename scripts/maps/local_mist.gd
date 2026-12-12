extends MultiMeshInstance3D

var game: Node3D
var wind: Vector2
var drift := Vector2.ZERO
var mist := ShaderMaterial.new()

func _init(host: Node3D, velocity: Vector2, banks: Array) -> void:
	name = "LocalMist"
	game = host
	wind = velocity
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.shader = preload("res://assets/shaders/local_mist.gdshader")
	mist.render_priority = -100
	mist.set_shader_parameter("detail_noise",preload("res://assets/textures/rain_market/surface_noise.png"))
	mist.set_shader_parameter("compact",OS.has_feature("web"))
	var shell := SphereMesh.new()
	shell.radius = 1.04
	shell.height = 2.08
	shell.radial_segments = 16
	shell.rings = 8
	shell.material = mist
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = shell
	multimesh.instance_count = banks.size()
	for index in banks.size():
		var bank: Array = banks[index]
		multimesh.set_instance_transform(index,Transform3D(Basis.from_scale(bank[1]),bank[0]))
		multimesh.set_instance_custom_data(index,Color(bank[2],bank[3]))

func _process(delta: float) -> void:
	if game.reduced_motion:return
	drift += wind*delta
	mist.set_shader_parameter("drift",drift)
