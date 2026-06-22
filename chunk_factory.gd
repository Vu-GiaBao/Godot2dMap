extends Node

const BASE_CHUNK_SCENE = preload("res://base_chunk.tscn")
const LOOT_CHEST_SCENE = preload("res://loot_chest.tscn")
const GRAVESTONES_POOL: Array[Vector2i] = [
	Vector2i(0, 1),  
	Vector2i(1, 1),  
	Vector2i(2, 1),  
	Vector2i(2, 2)  
]
func _init() -> void:
	RenderingServer.set_default_clear_color(Color("#465a4c"))

func create_chunk(chunk_pos: Vector2i) -> Node2D:
	var chunk: Node2D = BASE_CHUNK_SCENE.instantiate()
	var floor_layer: TileMapLayer = chunk.get_node("FloorLayer") as TileMapLayer
	var used_tiles: Dictionary = {}

	for y in range(32):
		for x in range(32):
			var local_pos := Vector2i(x, y)
			if used_tiles.has(local_pos):
				continue

			var global_pos := chunk_pos * 32 + local_pos
			var decision := LevelDirector.get_feature_spawn_decision(global_pos)

			if decision == "water_cluster":
				if x + 3 < 32 and y + 2 < 32:
					var fits := true
					for dy in range(3):
						for dx in range(4):
							if used_tiles.has(local_pos + Vector2i(dx, dy)):
								fits = false
								break
						if not fits:
							break
					if fits:
						for dy in range(3):
							for dx in range(4):
								var target_pos := local_pos + Vector2i(dx, dy)
								floor_layer.set_cell(target_pos, 0, Vector2i(4 + dx, 5 + dy))
								used_tiles[target_pos] = true

			elif decision == "stone_cluster":
				if x + 2 < 32 and y + 2 < 32:
					var fits := true
					for dy in range(3):
						for dx in range(3):
							if used_tiles.has(local_pos + Vector2i(dx, dy)):
								fits = false
								break
						if not fits:
							break
					if fits:
						for dy in range(3):
							for dx in range(3):
								var target_pos := local_pos + Vector2i(dx, dy)
								floor_layer.set_cell(target_pos, 0, Vector2i(9 + dx, 5 + dy))
								used_tiles[target_pos] = true

	for y in range(32):
		for x in range(32):
			var local_pos := Vector2i(x, y)
			if used_tiles.has(local_pos):
				continue

			var roll := randf()
		
			if roll < 0.012:
				var obstacle_atlas: Vector2i
				if randf() < 0.5:
					obstacle_atlas = GRAVESTONES_POOL.pick_random()
				else:
					obstacle_atlas = Vector2i(4, 1)
				
				floor_layer.set_cell(local_pos, 0, obstacle_atlas)
				used_tiles[local_pos] = true
			
			if roll < 0.001:
				var chest_allowed := true
				var check_radius := 50 #Check chest radius
				
				for dy_check in range(-check_radius, check_radius + 1):
					for dx_check in range(-check_radius, check_radius + 1):
						var check_pos := local_pos + Vector2i(dx_check, dy_check)
						if used_tiles.has(check_pos) and str(used_tiles[check_pos]) == "chest":
							chest_allowed = false
							break
					if not chest_allowed:
						break
				if chest_allowed:
					var chest: Node2D = LOOT_CHEST_SCENE.instantiate()
					chest.position = Vector2(x * 16 + 8, y * 16 + 8)
					chunk.add_child(chest)
					used_tiles[local_pos] = "chest"
	return chunk
