extends Node2D

func initialize(chunk_pos: Vector2i) -> void:
	var floor_layer = get_node("FloorLayer") as TileMapLayer
	for x in range(16):
		for y in range(16):
			var global_tile_pos = Vector2i(chunk_pos.x * 16 + x, chunk_pos.y * 16 + y)
			var tile_type = LevelDirector.get_tile_type(global_tile_pos)
			floor_layer.set_cell(Vector2i(x, y), 0, tile_type)
