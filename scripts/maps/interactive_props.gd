extends Node3D

const Catalog = preload("res://scripts/maps/interactive_prop_catalog.gd")
const Prop = preload("res://scripts/maps/interactive_prop.gd")
const Cinema = preload("res://scripts/maps/interactive_prop_cinema.gd")
var props: Array[Node3D] = []

func setup(map: Node3D) -> void:
	name = "InteractiveProps"
	var cinema := Cinema.new() if map.game and map.game.uses_cinema(map.map_id) else null
	for entry in Catalog.PLACEMENTS.get(map.map_id,[]):
		var prop := Node3D.new()
		prop.set_script(Prop)
		prop.name = "%s_%02d"%[entry.kind,props.size()]
		add_child(prop)
		prop.position = Vector3(entry.at[0],entry.at[1],entry.at[2])
		prop.rotation.y = entry.yaw
		prop.setup(map.game,entry.kind,Catalog.MODELS[entry.kind])
		if cinema:cinema.dress(prop)
		props.append(prop)

func restore() -> void:
	for prop in props:
		prop.show()
		prop.restore()

func blast(center: Vector3, radius: float) -> void:
	for prop in props:prop.blast(center,radius)

func finale() -> void:
	for prop in props:
		prop.hide()
		prop.pending.clear()
		prop.set_process(false)
		for target in prop.targets:target.body.collision_layer = 0
		prop.game.finale_explosion(prop.global_position+Vector3.UP*.5,.6,Color("d8b98a"))
