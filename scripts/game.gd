extends Node2D

const TILE := 16
const SPEED := 72.0
const SOLID := "#cnbft"
const MAP: PackedStringArray = [
	"####################",
	"#..................#",
	"#..cc.......n......#",
	"#..cc..............#",
	"#..................#",
	"#..................#",
	"#........@.........#",
	"#######++++++#######",
	"#........m.........#",
	"#..bb..............#",
	"#..bb..............#",
	"#............ff....#",
	"#............ff....#",
	"#......tt..........#",
	"#......tt..........#",
	"#.................k#",
	"####################",
]
const LINE := {
	"n": "She slipped out the back door. Find her before snack time.",
	"c": "The couch is warm. Her bell jingled by the back door.",
	"b": "The leaves shake. She ran toward the flowers.",
	"f": "Paw prints leave the flowers and head to the right corner.",
	"t": "No kitten up here. Just leaves.",
}
const FOUND := "There she is, curled in the grass. She mews and follows you."
const STAY := "She stays by your feet."

var player: CharacterBody2D
var sprite: Sprite2D
var miso: Sprite2D
var miso_home := Vector2.ZERO
var label: Label
var frames := {}
var last_dir := Vector2i(0, 1)
var side := false
var walk := 0.0
var bob := 0.0
var found := false
var goal := "Find your kitten."
var detail := "Arrows move. E looks."


func _ready() -> void:
	var err := _check()
	if err != "":
		push_error(err)
		get_tree().quit(1)
		return
	_build()
	if OS.get_environment("HOUSE_YARD_CHECK") == "1":
		print("house-and-yard ok")
		get_tree().quit(0)


func _unhandled_input(event: InputEvent) -> void:
	if player == null:
		return
	var look := event.is_action_pressed("ui_accept")
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		look = true
	if not look:
		return
	_speak()
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.velocity = dir * SPEED
	player.move_and_slide()
	var moving := dir != Vector2.ZERO
	if moving:
		if absf(dir.x) > absf(dir.y):
			last_dir = Vector2i(int(signf(dir.x)), 0)
			side = true
		else:
			last_dir = Vector2i(0, int(signf(dir.y)))
			side = false
		walk += delta * 8.0
	var frame := int(walk) % 2 if moving else 0
	sprite.texture = frames["side" if side else "front"][frame]
	sprite.flip_h = side and last_dir.x < 0
	sprite.position = Vector2(0, -1 if moving and int(walk) % 2 == 0 else 0)
	if miso == null:
		return
	if found:
		# ponytail: she glides through props. Give her a body if she should walk around them.
		var goal_at := player.position + Vector2(-4, 6)
		miso.position = miso.position.lerp(goal_at, clampf(delta * 4.0, 0.0, 1.0))
	else:
		bob += delta
		miso.position = miso_home + Vector2(0, sin(bob * 3.0) * 0.7)


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frames = {
		"front": [_tex("res://assets/ada_front_0.png"), _tex("res://assets/ada_front_1.png")],
		"side": [_tex("res://assets/ada_side_0.png"), _tex("res://assets/ada_side_1.png")],
	}
	var ground := Node2D.new()
	ground.name = "Ground"
	add_child(ground)
	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	add_child(actors)
	_paint(ground, actors)
	_player(actors)
	_ui()


func _paint(ground: Node2D, actors: Node2D) -> void:
	var wood := _tex("res://assets/wood.png")
	var wood_b := _tex("res://assets/wood_b.png")
	var grass := _tex("res://assets/grass.png")
	var grass_b := _tex("res://assets/grass_b.png")
	var wall := _tex("res://assets/wall.png")
	var window := _tex("res://assets/window.png")
	var fence := _tex("res://assets/fence.png")
	for y in MAP.size():
		var row := MAP[y]
		for x in row.length():
			var ch := row[x]
			var tex: Texture2D
			if ch == "#":
				if y >= 8:
					tex = fence
				elif y == 0 and (x == 5 or x == 14):
					tex = window
				else:
					tex = wall
			elif ch == "+" or y <= 7:
				tex = wood_b if (x + y) % 2 == 1 else wood
			else:
				tex = grass_b if (x + y) % 2 == 1 else grass
			var tile := Sprite2D.new()
			tile.texture = tex
			tile.centered = false
			tile.position = Vector2(x * TILE, y * TILE)
			ground.add_child(tile)
			if SOLID.contains(ch):
				_solid(Vector2i(x, y))
	for ch in ["c", "n", "b", "f", "t", "m", "k"]:
		_prop(actors, ch)


func _prop(parent: Node2D, ch: String) -> void:
	var cells := _cells(ch)
	var tex := _tex("res://assets/%s.png" % _prop_name(ch))
	var min_x := cells[0].x
	var max_x := cells[0].x
	var max_y := cells[0].y
	for cell in cells:
		min_x = mini(min_x, cell.x)
		max_x = maxi(max_x, cell.x)
		max_y = maxi(max_y, cell.y)
	var width := (max_x - min_x + 1) * TILE
	var bottom := (max_y + 1) * TILE
	var prop := Sprite2D.new()
	prop.texture = tex
	prop.centered = false
	prop.position = Vector2(min_x * TILE + (width - tex.get_width()) / 2.0, bottom - tex.get_height())
	parent.add_child(prop)
	if ch == "k":
		miso = prop
		miso_home = prop.position


func _player(parent: Node2D) -> void:
	var start := _cells("@")[0]
	player = CharacterBody2D.new()
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	player.position = Vector2(start) * TILE
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 10)
	shape.shape = rect
	shape.position = Vector2(TILE * 0.5, TILE * 0.5)
	player.add_child(shape)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture = frames["front"][0]
	player.add_child(sprite)
	var cam := Camera2D.new()
	cam.position = Vector2(TILE * 0.5, TILE * 0.5)
	cam.zoom = Vector2(5, 5)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = MAP[0].length() * TILE
	cam.limit_bottom = MAP.size() * TILE
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)
	parent.add_child(player)
	cam.make_current()


func _solid(cell: Vector2i) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(cell) * TILE
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE)
	shape.shape = rect
	shape.position = Vector2(TILE * 0.5, TILE * 0.5)
	body.add_child(shape)
	add_child(body)


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := Panel.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 24.0
	panel.offset_right = -24.0
	panel.offset_top = -132.0
	panel.offset_bottom = -16.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2c241c")
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	label = Label.new()
	label.anchor_right = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = 20.0
	label.offset_top = 16.0
	label.offset_right = -20.0
	label.offset_bottom = -16.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("f6edd8"))
	panel.add_child(label)
	_refresh_text()


func _speak() -> void:
	var id := _nearest(_player_tile(), last_dir)
	if id == "":
		detail = "She is safe." if found else "Nothing here."
	elif id == "k" and not found:
		found = true
		goal = "You found her."
		detail = FOUND
	elif id == "k":
		detail = STAY
	else:
		detail = LINE[id]
	_refresh_text()


func _refresh_text() -> void:
	label.text = goal + "\n" + detail


func _player_tile() -> Vector2i:
	return Vector2i(
		floori((player.position.x + TILE * 0.5) / TILE),
		floori((player.position.y + TILE * 0.5) / TILE)
	)


func _check() -> String:
	var width := MAP[0].length()
	for row in MAP:
		if row.length() != width:
			return "ragged map"
	if _cells("@").size() != 1:
		return "need one start"
	if _cells("k").size() != 1:
		return "need one kitten"
	if _cells("+").is_empty():
		return "missing door"
	for ch in LINE.keys():
		if _cells(ch).is_empty():
			return "missing " + ch
	var note := _cells("n")[0]
	var below := note + Vector2i(0, 1)
	if SOLID.contains(_char(below)):
		return "note is blocked below"
	if _nearest(below, Vector2i(0, -1)) != "n":
		return "note cannot be read from below"
	if _nearest(_cells("@")[0], Vector2i(0, 1)) == "k":
		return "kitten is already in reach"
	return ""


func _nearest(at: Vector2i, facing: Vector2i) -> String:
	var best := ""
	var best_rank := 99
	for y in MAP.size():
		var row := MAP[y]
		for x in row.length():
			var ch := row[x]
			if not LINE.has(ch) and ch != "k":
				continue
			var place := Vector2i(x, y)
			var delta := place - at
			if maxi(absi(delta.x), absi(delta.y)) > 1:
				continue
			var rank := 0 if place == at or place == at + facing else 1
			if rank < best_rank:
				best_rank = rank
				best = ch
	return best


func _cells(ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in MAP.size():
		var row := MAP[y]
		for x in row.length():
			if row[x] == ch:
				out.append(Vector2i(x, y))
	return out


func _char(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= MAP.size():
		return "#"
	var row := MAP[cell.y]
	if cell.x < 0 or cell.x >= row.length():
		return "#"
	return row[cell.x]


func _prop_name(ch: String) -> String:
	match ch:
		"c":
			return "couch"
		"n":
			return "note"
		"b":
			return "bush"
		"f":
			return "flowers"
		"t":
			return "tree"
		"m":
			return "mat"
		_:
			return "miso"


func _tex(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex == null:
		push_error("missing texture " + path)
		get_tree().quit(1)
	return tex
