extends Node

var noise: FastNoiseLite

func _ready() -> void:
	noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.15

func get_feature_spawn_decision(global_tile_pos: Vector2i) -> String:
	var value: float = noise.get_noise_2d(float(global_tile_pos.x), float(global_tile_pos.y))
	if value >= -1.0 and value < -0.5:
		return "water_cluster"
	elif value > 0.5 and value <= 1.0:
		return "stone_cluster"
	return "none"
