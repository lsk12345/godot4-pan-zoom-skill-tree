extends Control
## Micky · MIT
## Edges point from each prerequisite to the skill it unlocks.
## Connect skill_pressed to your rules, then call unlock to commit the choice.

signal skill_pressed(id: String)
signal skill_unlocked(id: String)
signal zoom_changed(factor: float)

const MIN_ZOOM := 0.25
const MAX_ZOOM := 3.5
const RADIUS := 30.0
const ACTIVE := Color("52f5ce")
const READY := Color("ffca67")
const LOCKED := Color("9aa9d4")

var _skills: Dictionary = {}
var _owned: Dictionary = {}
var _zoom := 1.0
var _target := 1.0
var _pivot := Vector2.ZERO
var _offset := Vector2.ZERO
var _button := 0
var _press := Vector2.ZERO
var _pressed_id := ""
var _drag := false
var _hover := ""


func _ready() -> void:
	clip_contents = true
	mouse_exited.connect(_clear_hover)
	set_process(_zoom != _target)


# Kahn's algorithm checks every component, including disconnected cycles.
static func validate(rows: Array) -> String:
	var degree := {}
	var children := {}
	for row in rows:
		if not row is Dictionary or not row.get("id") is String:
			return "Expected a dictionary with a string id"
		var id: String = row["id"]
		if id.strip_edges() == "" or degree.has(id):
			return "Empty or duplicate id: " + id
		if not row.get("pos") is Vector2 or not row["pos"].is_finite():
			return "Invalid position: " + id
		if not row.get("requires", []) is Array:
			return "Invalid prerequisites: " + id
		if not row.get("symbol", 0) is int or not row.get("label", id) is String:
			return "Invalid symbol or label: " + id
		var value = row.get("value", 0)
		if not (value is float or value is int) or not is_finite(float(value)):
			return "Invalid value: " + id
		degree[id] = 0
		children[id] = []
	var queue := []
	for row in rows:
		var id: String = row["id"]
		var seen := {}
		for source in row.get("requires", []):
			if not source is String or not degree.has(source):
				return "Unknown prerequisite for " + id
			if source == id or seen.has(source):
				return "Self or repeated edge at " + id
			seen[source] = true
			children[source].append(id)
			degree[id] += 1
		if degree[id] == 0:
			queue.append(id)
	var cursor := 0
	while cursor < queue.size():
		var source: String = queue[cursor]
		cursor += 1
		for child in children[source]:
			degree[child] -= 1
			if degree[child] == 0:
				queue.append(child)
	return "" if cursor == rows.size() else "Cycle in skill graph"


# Replace only after successful validation. Keep caller-owned data separate.
func configure(rows: Array) -> String:
	var problem := validate(rows)
	if problem != "":
		return problem
	_skills.clear()
	_owned.clear()
	_cancel_drag()
	_clear_hover()
	for row in rows:
		_skills[row["id"]] = row.duplicate(true)
	queue_redraw()
	return ""


func is_unlocked(id: String) -> bool:
	return _owned.has(id)


func can_unlock(id: String) -> bool:
	if not _skills.has(id) or is_unlocked(id):
		return false
	for source in _skills[id].get("requires", []):
		if not is_unlocked(source):
			return false
	return true


func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false
	_owned[id] = true
	queue_redraw()
	skill_unlocked.emit(id)
	return true


static func format_number(value: float) -> String:
	var units := ["", "K", "M", "B", "T"]
	var magnitude := absf(value)
	var unit := 0
	while magnitude >= 999.95 and unit < 4:
		magnitude /= 1000.0
		unit += 1
	var rounded := roundf(magnitude * 10.0) / 10.0
	var sign_text := "-" if value < 0.0 and rounded > 0.0 else ""
	return sign_text + ("%.1f" % rounded).trim_suffix(".0") + units[unit]


func graph_to_local(point: Vector2) -> Vector2:
	return size * 0.5 + _offset + point * _zoom


func local_to_graph(point: Vector2) -> Vector2:
	return (point - size * 0.5 - _offset) / _zoom


func reset_view(factor: float = 1.0) -> void:
	_cancel_drag()
	_zoom = clampf(factor, MIN_ZOOM, MAX_ZOOM)
	_target = _zoom
	_offset = Vector2.ZERO
	set_process(false)
	_clear_hover()
	zoom_changed.emit(_zoom)
	queue_redraw()


func zoom_at(point: Vector2, steps: float) -> void:
	_pivot = point
	_target = clampf(_target * pow(1.18, steps), MIN_ZOOM, MAX_ZOOM)
	set_process(true)


func _process(delta: float) -> void:
	# Reproject each frame so a second wheel event can move the anchor.
	var under_cursor := local_to_graph(_pivot)
	_zoom = lerpf(_zoom, _target, 1.0 - exp(-15.0 * delta))
	if absf(_target - _zoom) < 0.0001:
		_zoom = _target
		set_process(false)
	_offset += _pivot - graph_to_local(under_cursor)
	_update_hover(get_local_mouse_position())
	zoom_changed.emit(_zoom)
	queue_redraw()


func _pick(point: Vector2) -> String:
	var pos := local_to_graph(point)
	var hit := ""
	for id in _skills:
		if pos.distance_to(_skills[id]["pos"]) <= RADIUS:
			hit = id
	return hit


func _update_hover(point: Vector2) -> void:
	var id := _pick(point) if Rect2(Vector2.ZERO, size).has_point(point) else ""
	if id != _hover:
		_hover = id
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if id != "" else CURSOR_ARROW
		queue_redraw()


func _clear_hover() -> void:
	_hover = ""
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()


func _cancel_drag() -> void:
	_button = 0
	_drag = false
	_pressed_id = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_drag()
		_clear_hover()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _button != 0:
			var shift: Vector2 = event.position - _press
			if _drag or shift.length() > 5.0:
				_drag = true
				_offset += shift
				_press = event.position
				queue_redraw()
		_update_hover(event.position)
		return
	if not event is InputEventMouseButton:
		return
	var key: int = event.button_index
	if key == MOUSE_BUTTON_WHEEL_UP or key == MOUSE_BUTTON_WHEEL_DOWN:
		if event.pressed:
			var steps: float = event.factor if event.factor > 0.0 else 1.0
			zoom_at(event.position, steps if key == MOUSE_BUTTON_WHEEL_UP else -steps)
			accept_event()
		return
	if key != MOUSE_BUTTON_LEFT and key != MOUSE_BUTTON_MIDDLE:
		return
	if event.pressed and _button == 0:
		_button = key
		_press = event.position
		_pressed_id = _pick(_press)
		_drag = false
	elif not event.pressed and key == _button:
		var hit := _pick(event.position)
		var clicked := not _drag and key == MOUSE_BUTTON_LEFT and hit == _pressed_id
		_cancel_drag()
		if clicked and hit != "":
			skill_pressed.emit(hit)
	accept_event()


func _draw() -> void:
	draw_set_transform(graph_to_local(Vector2.ZERO), 0.0, Vector2.ONE * _zoom)
	for id in _skills:
		var row: Dictionary = _skills[id]
		for source in row.get("requires", []):
			var tone := Color("404f78")
			if is_unlocked(source):
				tone = ACTIVE if is_unlocked(id) else READY
			_draw_edge(_skills[source]["pos"], row["pos"], tone)
	for id in _skills:
		var tone := ACTIVE if is_unlocked(id) else (READY if can_unlock(id) else LOCKED)
		_draw_skill(id, _skills[id], tone)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_edge(a: Vector2, b: Vector2, tone: Color) -> void:
	var dir := a.direction_to(b)
	if a.distance_to(b) <= 2.0 * RADIUS:
		return
	var start := a + dir * RADIUS
	var end := b - dir * RADIUS
	var tip := start.lerp(end, 0.58)
	var wing := dir.orthogonal() * 4.0
	draw_line(start, end, Color(tone, 0.1), 7.0, true)
	draw_line(start, end, tone, 1.8, true)
	draw_colored_polygon(PackedVector2Array([tip + dir * 5.0, tip - dir * 4.0 + wing, tip - dir * 4.0 - wing]), tone)


func _draw_skill(id: String, row: Dictionary, tone: Color) -> void:
	var p: Vector2 = row["pos"]
	var lit := tone != LOCKED
	if lit or id == _hover:
		for i in range(5):
			draw_circle(p, 51.0 - 4.0 * i, Color(tone, 0.035))
	draw_circle(p, RADIUS, Color("0b122a"))
	draw_circle(p, 25.0, Color(tone, 0.17 if lit else 0.07))
	draw_arc(p, RADIUS, 0.0, TAU, 64, tone, 2.0 if lit else 1.3, true)
	draw_arc(p, 25.0, 0.0, TAU, 64, Color(tone, 0.4), 1.0, true)
	if id == _hover:
		draw_arc(p, 36.0, 0.0, TAU, 64, Color.WHITE, 1.6, true)
	_draw_symbol(p, int(row.get("symbol", 0)), tone)
	if is_unlocked(id):
		var dot := p + Vector2(21, -21)
		draw_circle(dot, 9.0, tone)
		draw_polyline(PackedVector2Array([dot + Vector2(-4, 0), dot + Vector2(-1, 3), dot + Vector2(4, -3)]), Color("0b122a"), 2.0, true)
	var font := get_theme_default_font()
	draw_string(font, p + Vector2(-72, 51), str(row.get("label", id)), HORIZONTAL_ALIGNMENT_CENTER, 144, 17, Color("f4f6ff"))
	if row.has("value"):
		draw_string(font, p + Vector2(-72, 70), format_number(row["value"]), HORIZONTAL_ALIGNMENT_CENTER, 144, 14, tone)


# Override to draw custom marks. Symbols are independent of graph rules.
func _draw_symbol(p: Vector2, symbol: int, tone: Color) -> void:
	var kind := symbol % 4
	var sides := 4 + floori(symbol / 4.0)
	sides = clampi(sides, 3, 8)
	if kind == 1:
		for i in range(sides):
			var ray := Vector2.UP.rotated(TAU * i / sides)
			draw_line(p + ray * 4.0, p + ray * 15.0, tone, 2.0, true)
			draw_circle(p + ray * 15.0, 2.6, tone)
		draw_circle(p, 5.0, tone)
		return
	if kind == 2:
		for i in range(3):
			var v := Vector2(0, -10 + i * 10)
			draw_polyline(PackedVector2Array([p + v + Vector2(-10, 4), p + v + Vector2(0, -3), p + v + Vector2(10, 4)]), tone, 2.4, true)
		return
	var points := PackedVector2Array()
	for i in range(sides * 2 + 1):
		var radius := 16.0 if i % 2 == 0 else (6.0 if kind == 0 else 13.0)
		points.append(p + Vector2.UP.rotated(PI * i / sides) * radius)
	draw_polyline(points, tone, 2.0, true)
	draw_circle(p, 3.0 if kind == 0 else 6.0, tone)
