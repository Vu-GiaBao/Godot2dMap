extends Node2D

func _ready() -> void:
	$TriggerZone.body_entered.connect(_on_player_entered)

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		$TriggerZone.queue_free()
		
		get_tree().call_group("navigation_arrow", "queue_free")
		
		var entrance_tiles: Array[Vector2i] = [
			Vector2i(19, 27),
			Vector2i(20, 27)
		]
		var fence_layer = $DungeonFenceLayer
		for cell_pos in entrance_tiles:
			fence_layer.set_cell(cell_pos, 0, Vector2i(1, 2))
