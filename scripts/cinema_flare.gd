extends MeshInstance3D

static var quad: QuadMesh
var light := ShaderMaterial.new()

func _init(tint: Color, width: float) -> void:
	if not quad:
		quad = QuadMesh.new()
		quad.size = Vector2(1.,.2)
	mesh = quad
	scale = Vector3.ONE*width
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.shader = preload("res://assets/shaders/cinema_flare.gdshader")
	light.set_shader_parameter("tint",tint)
	material_override = light

func set_strength(strength: float) -> void:
	visible = strength>.01
	if visible:light.set_shader_parameter("intensity",strength)

func flash(parent: Node3D, point: Vector3, strength: float, duration: float) -> void:
	parent.add_child(self)
	global_position = point
	set_strength(strength)
	var fade := create_tween()
	fade.tween_method(set_strength,strength,0.,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_callback(queue_free)
