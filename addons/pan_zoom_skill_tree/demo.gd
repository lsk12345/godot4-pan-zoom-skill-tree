extends Control

const Graph := preload("res://addons/pan_zoom_skill_tree/skill_tree_graph.gd")
const MAP := [
	{"id": "Spark", "pos": Vector2(-494, -18), "value": 250, "symbol": 0},
	{"id": "Flux", "pos": Vector2(-327, -122), "value": 1500, "symbol": 5, "requires": ["Spark"]},
	{"id": "Tide", "pos": Vector2(-333, 95), "value": 2800, "symbol": 2, "requires": ["Spark"]},
	{"id": "Pulsar", "pos": Vector2(-122, -174), "value": 18000, "symbol": 8, "requires": ["Flux"]},
	{"id": "Prism", "pos": Vector2(-143, -20), "value": 74000, "symbol": 3, "requires": ["Flux", "Tide"]},
	{"id": "Orbit", "pos": Vector2(-110, 135), "value": 360000, "symbol": 1, "requires": ["Tide"]},
	{"id": "Quasar", "pos": Vector2(72, -98), "value": 1200000, "symbol": 7, "requires": ["Pulsar", "Prism"]},
	{"id": "Aurora", "pos": Vector2(69, 83), "value": 8500000, "symbol": 4, "requires": ["Prism", "Orbit"]},
	{"id": "Zenith", "pos": Vector2(260, -166), "value": 45000000, "symbol": 6, "requires": ["Quasar"]},
	{"id": "Nova", "pos": Vector2(274, -14), "value": 2600000000, "symbol": 9, "requires": ["Quasar", "Aurora"]},
	{"id": "Eclipse", "pos": Vector2(251, 142), "value": 12500000000, "symbol": 11, "requires": ["Aurora"]},
	{"id": "Infinity", "pos": Vector2(485, -21), "value": 1000000000000, "symbol": 8, "requires": ["Zenith", "Nova", "Eclipse"]}
]

var graph := Graph.new()
var _total := 0.0
var _count := 0
var _scale_pct := 100
var _note := ""


func _ready() -> void:
	add_child(graph)
	graph.skill_pressed.connect(_choose)
	graph.skill_unlocked.connect(_reward)
	graph.zoom_changed.connect(_on_zoom)
	resized.connect(_layout)
	_layout()
	_restart()


func _layout() -> void:
	graph.position = Vector2(0, 78)
	graph.size = Vector2(size.x, maxf(1.0, size.y - 140.0))
	graph.reset_view(minf(graph.size.x / 1200.0, graph.size.y / 490.0))
	queue_redraw()


func _restart() -> void:
	var problem := graph.configure(MAP)
	if problem != "":
		push_error(problem)
		return
	_total = 0.0
	_count = 0
	for id in ["Spark", "Flux", "Tide"]:
		graph.unlock(id)
	_note = "Choose a gold star to collect its energy."
	queue_redraw()


func _on_zoom(factor: float) -> void:
	_scale_pct = roundi(factor * 100.0)
	queue_redraw()


func _choose(id: String) -> void:
	if graph.unlock(id):
		return
	if graph.is_unlocked(id):
		_note = id + " is already active."
	else:
		for row in MAP:
			if row["id"] == id:
				var missing := PackedStringArray()
				for source in row["requires"]:
					if not graph.is_unlocked(source):
						missing.append(source)
				_note = id + " needs " + ", ".join(missing) + "."
	queue_redraw()


func _reward(id: String) -> void:
	for row in MAP:
		if row["id"] == id:
			_count += 1
			_total += row["value"]
			_note = id + "   +" + Graph.format_number(row["value"]) + " energy"
	if _count == MAP.size():
		_note = "Constellation complete!   Press R to replay."
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			_layout()
		elif event.keycode == KEY_R:
			_layout()
			_restart()


func _text(x: float, y: float, caption: String, pixels: int, tone: Color) -> void:
	draw_string(get_theme_default_font(), Vector2(x, y), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, tone)


func _draw() -> void:
	var ink := Color("0a1022")
	var mist := Color("adbedf")
	var rule := Color("293559")
	draw_rect(Rect2(Vector2.ZERO, size), Color("080f23"))
	for i in range(24):
		draw_circle(size * Vector2(0.25, 0.42), 520.0 - i * 20.0, Color(0.04, 0.52, 0.65, 0.009))
		draw_circle(size * Vector2(0.78, 0.6), 555.0 - i * 22.0, Color(0.36, 0.25, 0.85, 0.012))
	for i in range(510):
		var p := Vector2(fposmod(i * 0.61803, 1.0) * size.x, fposmod(sin(i * 13.53) * 969.0, 1.0) * size.y)
		draw_circle(p, 0.6 + (i % 3) * 0.28, Color(mist, 0.2 + (i % 5) * 0.08))
		if i % 23 == 0:
			draw_line(p - Vector2(3, 0), p + Vector2(3, 0), mist, 1.0, true)
			draw_line(p - Vector2(0, 4), p + Vector2(0, 4), mist, 1.0, true)
	for i in range(3):
		draw_arc(size * 0.5, 245.0 + i * 136.0, 0.0, TAU, 180, Color(mist, 0.08), 1.0, true)
	var edge := size.y - 62.0
	draw_rect(Rect2(0, 0, size.x, 78), ink)
	draw_rect(Rect2(0, edge, size.x, 62), ink)
	draw_line(Vector2(0, 77), Vector2(size.x, 77), rule)
	draw_line(Vector2(0, edge), Vector2(size.x, edge), rule)
	var crest := Vector2(47, 39)
	for i in range(4):
		var ray := Vector2.UP.rotated(PI * i / 2.0)
		draw_colored_polygon(PackedVector2Array([crest + ray * 22, crest + ray.orthogonal() * 6, crest - ray.orthogonal() * 6]), Graph.ACTIVE)
	_text(83, 50, "Skill Tree", 31, Color.WHITE)
	if size.x >= 920:
		_text(253, 46, "MICKY  /  STAR MAP", 14, mist)
	if size.x >= 710:
		_text(size.x - 524, 45, "%d / 12" % _count, 18, Color.WHITE)
		for i in range(12):
			draw_rect(Rect2(size.x - 443 + i * 13, 32, 9, 15), Graph.ACTIVE if i < _count else rule)
		_text(size.x - 252, 45, "ENERGY", 13, mist)
		_text(size.x - 180, 47, Graph.format_number(_total), 22, Graph.ACTIVE)
	_text(size.x - 86, 46, "%d%%" % _scale_pct, 17, mist)
	_text(32, edge + 38, _note, 16, Graph.READY)
	if size.x >= 980:
		_text(size.x - 510, edge + 38, "Wheel   Zoom      /      Drag   Pan      /      F   Fit      /      R   Reset", 15, mist)
