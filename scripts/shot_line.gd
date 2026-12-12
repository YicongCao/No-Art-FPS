extends MeshInstance3D

const CombatFX = preload("res://scripts/combat_fx.gd")
static var profile: GradientTexture2D

func _ready() -> void:
	mesh = BoxMesh.new()
	mesh.size = Vector3.ONE
	var paint = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if CombatFX.cinema_enabled(self):
		if not profile:
			profile = GradientTexture2D.new()
			profile.width = 32
			profile.height = 32
			profile.fill = GradientTexture2D.FILL_RADIAL
			profile.fill_from = Vector2(.5,.5)
			profile.fill_to = Vector2(1.08,.5)
			profile.gradient = Gradient.new()
			profile.gradient.offsets = PackedFloat32Array([0.,.47,1.])
			profile.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.9),Color(1,1,1,0)])
		paint.albedo_texture = profile
		paint.uv1_scale = Vector3(3.,2.,1.)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func set_segment(from: Vector3, to: Vector3, width: float) -> void:
	var offset = to-from
	var length = offset.length()
	if length<.001:
		hide()
		return
	var direction = offset/length
	var up = Vector3.RIGHT if absf(direction.y)>.98 else Vector3.UP
	var alignment = Basis.looking_at(direction,up).scaled_local(Vector3(width,width,length))
	global_transform = Transform3D(alignment,(from+to)*.5)
	show()
