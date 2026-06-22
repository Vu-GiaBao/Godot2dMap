extends Node2D

const CHUNK_SIZE_PIXELS = 512
const LOAD_RADIUS = 2

var active_chunks = {}
var player: CharacterBody2D
var infinite_loading_active: bool = true
var boss_spawned: bool = false
var boss_chunk_pos: Vector2i = Vector2i.ZERO

var ui_layer: CanvasLayer
var arrow: Polygon2D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player:
		_setup_camera_zoom()
	EventManager.boss_condition_met.connect(_on_boss_condition_met)

func _process(_delta: float) -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if player:
			_setup_camera_zoom()
		else:
			return
			
	var player_chunk_pos = Vector2i(
		floori(player.global_position.x / CHUNK_SIZE_PIXELS),
		floori(player.global_position.y / CHUNK_SIZE_PIXELS)
	)
	
	update_chunks(player_chunk_pos)
	update_ui_arrow()

func _setup_camera_zoom() -> void:
	var camera = player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.zoom = Vector2(3.5, 3.5)

func update_chunks(player_chunk_pos: Vector2i) -> void:
	var visible_chunks = []
	for x in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
		for y in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			visible_chunks.append(player_chunk_pos + Vector2i(x, y))
			
	if infinite_loading_active:
		for chunk_pos in visible_chunks:
			if not active_chunks.has(chunk_pos):
				var chunk = ChunkFactory.create_chunk(chunk_pos)
				chunk.global_position = Vector2(chunk_pos * CHUNK_SIZE_PIXELS)
				add_child(chunk)
				active_chunks[chunk_pos] = chunk
				
	var chunks_to_remove = []
	for chunk_pos in active_chunks.keys():
		if not chunk_pos in visible_chunks:
			chunks_to_remove.append(chunk_pos)
			
	for chunk_pos in chunks_to_remove:
		if boss_spawned and chunk_pos == boss_chunk_pos:
			continue
		var chunk = active_chunks[chunk_pos]
		chunk.queue_free()
		active_chunks.erase(chunk_pos)

func _on_boss_condition_met() -> void:
	infinite_loading_active = false
	
	var move_dir = Vector2i(0, -1)
	if player and player.velocity.length_squared() > 0:
		var norm = player.velocity.normalized()
		if abs(norm.x) > abs(norm.y):
			move_dir = Vector2i(1, 0) if norm.x > 0 else Vector2i(-1, 0)
		else:
			move_dir = Vector2i(0, 1) if norm.y > 0 else Vector2i(0, -1)
			
	var player_chunk_pos = Vector2i(
		floori(player.global_position.x / CHUNK_SIZE_PIXELS),
		floori(player.global_position.y / CHUNK_SIZE_PIXELS)
	)
	boss_chunk_pos = player_chunk_pos + move_dir
	
	if active_chunks.has(boss_chunk_pos):
		active_chunks[boss_chunk_pos].queue_free()
		active_chunks.erase(boss_chunk_pos)
		
	var boss_scene = load("res://boss_dungeon.tscn")
	var boss_instance = boss_scene.instantiate() as Node2D
	boss_instance.global_position = Vector2(boss_chunk_pos * CHUNK_SIZE_PIXELS)
	add_child(boss_instance)
	
	boss_spawned = true
	create_ui_arrow()

func create_ui_arrow() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.add_to_group("navigation_arrow") 
	add_child(ui_layer)
	
	arrow = Polygon2D.new()
	arrow.polygon = PackedVector2Array([
		Vector2(0, -15),
		Vector2(10, -5),
		Vector2(4, -5),
		Vector2(4, 15),
		Vector2(-4, 15),
		Vector2(-4, -5),
		Vector2(-10, -5)
	])
	arrow.color = Color.RED
	arrow.position = get_viewport().get_visible_rect().size / 2.0
	ui_layer.add_child(arrow)

func update_ui_arrow() -> void:
	if is_instance_valid(arrow) and boss_spawned:
		arrow.position = get_viewport().get_visible_rect().size / 2.0
		var boss_pixel_pos = Vector2(boss_chunk_pos * CHUNK_SIZE_PIXELS) + Vector2(256, 256)
		var to_boss = boss_pixel_pos - player.global_position
		arrow.rotation = to_boss.angle() + PI / 2.0
