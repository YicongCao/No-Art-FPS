extends RefCounted

const DURATION := 1.05
var running := false
var grade: ShaderMaterial
var sky: ShaderMaterial
var day_key: Color
var night_key: Color
var day_fill: Color
var night_fill: Color
var day_key_energy: float
var night_key_energy: float
var day_fill_energy: float
var night_fill_energy: float

func capture(game: Node) -> void:
	var env: Environment = game.world_environment.environment
	day_key = game.sun.light_color
	day_fill = env.ambient_light_color
	day_key_energy = game.sun.light_energy
	day_fill_energy = env.ambient_light_energy
	grade = game.player.outline.material_override
	if env.sky and env.sky.sky_material is ShaderMaterial and game.arena.map_id!="amusement_park":
		var material := env.sky.sky_material as ShaderMaterial
		if material.shader==preload("res://assets/shaders/cinema_sky.gdshader"):sky = material

func begin(game: Node) -> void:
	var env: Environment = game.world_environment.environment
	night_key = game.sun.light_color
	night_fill = env.ambient_light_color
	night_key_energy = game.sun.light_energy
	night_fill_energy = env.ambient_light_energy
	running = true
	update(game)

func update(game: Node) -> void:
	var elapsed: float = game.rules.destroy_duration-game.rules.remaining()
	var phase := 1. if game.reduced_motion else clampf(elapsed/DURATION,0.,1.)
	var key := smoothstep(0.,.74,phase)
	var fill := smoothstep(.08,1.,phase)
	var env: Environment = game.world_environment.environment
	game.sun.light_color = day_key.lerp(night_key,key)
	game.sun.light_energy = lerpf(day_key_energy,night_key_energy,key)
	env.ambient_light_color = day_fill.lerp(night_fill,fill)
	env.ambient_light_energy = lerpf(day_fill_energy,night_fill_energy,fill)
	if sky:sky.set_shader_parameter("frenzy",smoothstep(.09,.95,phase))
	if phase>=1.:reset()
	else:grade.set_shader_parameter("frenzy_phase",phase)

func reset() -> void:
	if grade:grade.set_shader_parameter("frenzy_phase",0.)
	grade = null
	sky = null
	running = false
