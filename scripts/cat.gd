class_name Cat
extends Node2D
## 고양이 캐릭터 — 독립 객체. 격자 위치·방향·성격·행동상태·신호 기록을 보유한다.
## 시각: 64×64 스프라이트(발끝 기준 하단 앵커) + 이름표 + 말풍선 + 플레이어 표시.

const CELL := 40
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var cat_id := ""
var cat_type := "A"          # 스프라이트 세트 (A/B/C/D)
var cat_name := ""
var personality := ""
var is_player := false
var cell := Vector2i.ZERO
var dir := 2                 # 0↑ 1→ 2↓ 3←
var state := "idle"          # idle/move/observe/approach/interact/react
var intent: Dictionary = {}  # 플레이어가 보낸 신호의 해석 결과
var signal_log: Array = []   # 받은 신호 조합 기록

var game_font: Font

var spr: Sprite2D
var name_label: Label
var bubble: Node2D
var marker: Node2D
var _idle_t := 0.0
var _idle_phase := 0
var _bubble_icons: Array = []
var _bubble_until := 0.0
var _moving := false
var _tex_cache := {}

signal cell_changed(cat)
signal move_finished(cat)

func setup(d: Dictionary) -> void:
	cat_id = d.get("id", "p")
	cat_type = d.get("type", "A")
	cat_name = d.get("name", cat_id)
	personality = d.get("personality", "")
	cell = Vector2i(d["pos"][0], d["pos"][1])
	dir = d.get("dir", 2)
	position = _cell_px(cell)

func _ready() -> void:
	spr = Sprite2D.new()
	spr.centered = false
	spr.offset = Vector2(-32, -62)   # 발끝이 칸 중심보다 살짝 아래
	add_child(spr)

	name_label = Label.new()
	name_label.text = cat_name
	if game_font:
		name_label.add_theme_font_override("font", game_font)
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.position = Vector2(-20, 16)
	name_label.size = Vector2(40, 12)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(name_label)

	marker = Node2D.new()
	marker.draw.connect(_draw_marker)
	add_child(marker)

	bubble = Node2D.new()
	bubble.position = Vector2(0, -74)
	bubble.draw.connect(_draw_bubble)
	bubble.visible = false
	add_child(bubble)

	_update_sprite()

func _cell_px(c: Vector2i) -> Vector2:
	return Vector2(c.x * CELL + CELL / 2.0, c.y * CELL + CELL / 2.0)

func _tex(pose: String, d: int) -> Texture2D:
	var key := "%s_%d" % [pose, d]
	if not _tex_cache.has(key):
		var p := "res://assets/cats/%s_%s_%d.png" % [cat_type, pose, d]
		_tex_cache[key] = load(p) if ResourceLoader.exists(p) else null
	return _tex_cache[key]

func _update_sprite() -> void:
	var pose := "idle"
	if state == "move":
		pose = "walk%d" % (_idle_phase % 2 + 1)
	elif state == "react":
		pose = _react_pose()
	elif state == "observe":
		pose = _observe_pose()
	var t: Texture2D = _tex(pose, dir)
	if t == null:
		t = _tex("idle", dir)
	if t == null:
		t = _tex("idle", 2)
	if t:
		spr.texture = t

func _react_pose() -> String:
	match cat_type:
		"A": return "startle1"
		"B": return "perk"
		"C": return "crouch"
	return "idle"

func _observe_pose() -> String:
	match cat_type:
		"B": return "tiltL"
		"C": return "stretchHalf"
	return "idle2" if ResourceLoader.exists("res://assets/cats/%s_idle2_%d.png" % [cat_type, dir]) else "idle"

func _process(delta: float) -> void:
	_idle_t += delta
	if _bubble_until > 0 and Time.get_ticks_msec() / 1000.0 > _bubble_until:
		bubble.visible = false
		_bubble_until = 0
	if selected:
		queue_redraw()
	if not _moving:
		# 0.8초 간격 idle ↔ idle2 (없으면 idle 유지)
		if _idle_t > 0.8:
			_idle_t = 0
			_idle_phase += 1
			if state == "idle":
				_update_sprite()
		marker.queue_redraw()

## ---------- 외부 명령 ----------

func move_to(c: Vector2i, move_ms := 200) -> void:
	var d := c - cell
	for i in 4:
		if DIRS[i] == d:
			dir = i
	cell = c
	state = "move"
	_moving = true
	_idle_phase += 1
	_update_sprite()
	var tw := create_tween()
	tw.tween_property(self, "position", _cell_px(c), move_ms / 1000.0) \
		.set_trans(Tween.TRANS_SINE)
	# 걷기 프레임 교체
	var mid := create_tween()
	mid.tween_interval(move_ms / 2000.0)
	mid.tween_callback(func(): _idle_phase += 1; _update_sprite())
	tw.tween_callback(func():
		_moving = false
		state = "idle"
		_update_sprite()
		cell_changed.emit(self)
		move_finished.emit(self))

func face(d: int) -> void:
	dir = clampi(d, 0, 3)
	_update_sprite()

func set_state(s: String) -> void:
	state = s
	_update_sprite()

## 말풍선 — 아이콘 키 배열 (emote/<key>.png 또는 "confused"·"empty" 같은 글리프 키)
func show_bubble(icons: Array, secs := 1.6) -> void:
	_bubble_icons = icons
	_bubble_until = Time.get_ticks_msec() / 1000.0 + secs
	bubble.visible = true
	bubble.queue_redraw()

## ---------- 마커/말풍선 그리기 ----------

func _draw_marker() -> void:
	if is_player:
		var bob := sin(Time.get_ticks_msec() / 300.0) * 2.0
		var y := -66 + bob
		# 노란 ▼ 화살표
		var col := Color(1.0, 0.85, 0.25)
		marker.draw_colored_polygon(
			[Vector2(-6, y), Vector2(6, y), Vector2(0, y + 7)], col)
		marker.draw_polyline(
			[Vector2(-6, y), Vector2(6, y), Vector2(0, y + 7), Vector2(-6, y)],
			Color(0.25, 0.15, 0.05), 1.0)

func _draw_bubble() -> void:
	var n := _bubble_icons.size()
	var w := maxi(n * 22 + 8, 28)
	var rect := Rect2(-w / 2.0, -14, w, 26)
	bubble.draw_rect(rect, Color(0.06, 0.05, 0.04, 0.85), true)
	bubble.draw_rect(Rect2(rect.position + Vector2(1, 1), rect.size - Vector2(2, 2)),
		Color(1, 0.98, 0.92, 0.97), true)
	for i in n:
		var key: String = _bubble_icons[i]
		var tex := _emote_tex(key)
		var ix := -w / 2.0 + 5 + i * 22
		if tex:
			bubble.draw_texture_rect(tex, Rect2(ix, -10, 18, 18), false)
		else:
			bubble.draw_string(ThemeDB.fallback_font,
				Vector2(ix, 6), key, HORIZONTAL_ALIGNMENT_LEFT, 20, 15, Color(0.15, 0.1, 0.1))

func _emote_tex(key: String) -> Texture2D:
	var p := "res://assets/emote/%s.png" % key
	return load(p) if ResourceLoader.exists(p) else null

## 선택 표시 (CommunicationManager 가 토글)
var selected := false:
	set(v):
		selected = v
		queue_redraw()

func _draw() -> void:
	if selected and not is_player:
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 200.0)
		draw_arc(Vector2.ZERO, 18, 0, TAU, 24,
			Color(0.4, 0.85, 1.0, pulse), 2.0)
