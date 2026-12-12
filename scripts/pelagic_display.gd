extends MeshInstance3D

const DIGITS = [63,6,91,79,102,109,125,7,127,111]
const READOUT = [Vector3(-.035,-.023,0),Vector3(.035,-.023,0),
	Vector3(-.035,.023,0),Vector3(.035,.023,0)]
static var housing: ArrayMesh
var glass := ShaderMaterial.new()
var displayed := -1

func _init() -> void:
	name = "PelagicDisplay"
	if not housing:housing = make_housing()
	mesh = housing
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.shader = preload("res://assets/shaders/pelagic_display.gdshader")
	material_override = glass
	position = Vector3(0,.180,-.032)
	rotation.x = -.29
	set_count(20)

func set_count(value: int) -> void:
	var count := clampi(value,0,20)
	if count==displayed:return
	displayed = count
	glass.set_shader_parameter("tubes",Vector2i(DIGITS[floori(count*.1)],DIGITS[count%10]))
	glass.set_shader_parameter("count",count)

func readable(camera: Camera3D) -> bool:
	if not is_visible_in_tree() or camera.is_position_behind(global_position):return false
	var viewport := camera.get_viewport().get_visible_rect()
	var pose := global_transform
	for corner in READOUT:
		if not viewport.has_point(camera.unproject_position(pose*corner)):return false
	return true

static func rim(half_width: float, half_height: float, cut: float, depth: float) -> PackedVector3Array:
	var inset_x := half_width-cut
	var inset_y := half_height-cut
	return PackedVector3Array([
		Vector3(-inset_x,half_height,depth),Vector3(inset_x,half_height,depth),
		Vector3(half_width,inset_y,depth),Vector3(half_width,-inset_y,depth),
		Vector3(inset_x,-half_height,depth),Vector3(-inset_x,-half_height,depth),
		Vector3(-half_width,-inset_y,depth),Vector3(-half_width,inset_y,depth)])

static func make_housing() -> ArrayMesh:
	var rings := [
		rim(59,34,9,-55),rim(66,40,11,-44),rim(66,40,11,-4),
		rim(62,36,9,2),rim(61,35,8,2.3),rim(56,32,7,2.3),rim(52,28,5,0)]
	var finish := [Color("526171"),Color("1c2833"),Color("546575"),Color("9eb2bc"),
		Color("29343f"),Color("080e15")]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in finish.size():
		for side in 8:
			var next := (side+1)%8
			var shade: Color = finish[band]
			if side in [3,4,5]:shade = shade.darkened(.55)
			if side==0:shade = shade.lightened(.18)
			var strip := [rings[band][side],rings[band][next],rings[band+1][next],rings[band+1][side]]
			for index in [0,1,2,0,2,3]:
				surface.set_color(shade)
				surface.set_uv(Vector2(strip[index].x/66.,2))
				surface.add_vertex(strip[index]*.001)
	for side in 8:
		for point in [Vector3.ZERO,rings[-1][side],rings[-1][(side+1)%8]]:
			surface.set_color(Color.WHITE)
			surface.set_uv(Vector2(point.x,point.y)/28.)
			surface.add_vertex(point*.001)
	surface.index()
	return surface.commit()
