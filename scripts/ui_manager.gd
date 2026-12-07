class_name UIManager
extends CanvasLayer
## UI — HUD, 고양이 선택 표시, 이모티콘 조합/전송, 방향키.
## 도트 그래픽에 어울리게 나무 판 텍스처 + 도트 폰트를 쓴다.

signal dir_pressed(dir)
signal wait_pressed
signal reset_pressed

var comms: CommunicationManager
var font: Font

var sel_label: Label
var combo_icons: HBoxContainer
var send_btn: Button
var msg_label: Label
var stage_label: Label
var clear_panel: PanelContainer

func build(c: CommunicationManager, f: Font) -> void:
	comms = c
	font = f
	comms.selection_changed.connect(_on_selection)
	comms.signal_sent.connect(func(_c2, _co, _i): _refresh_combo())

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 보드 탭이 _unhandled_input 에 닿도록
	add_child(root)

	_build_hud(root)
	_build_signal_bar(root)
	_build_emote_bar(root)
	_build_dpad(root)
	_build_clear(root)

func _mk_btn(parent: Node, text: String, rect: Rect2, fs := 16) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", fs)
	parent.add_child(b)
	return b

func _mk_icon_btn(parent: Node, tex_path: String, rect: Rect2) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load(tex_path)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	parent.add_child(b)
	return b

## 우측 컨트롤 패널 — 가로 720×420, 보드(0~380) 오른쪽 x400~712 영역
const PANEL_X := 400
const PANEL_W := 312

func _build_hud(root: Control) -> void:
	stage_label = Label.new()
	stage_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_label.position = Vector2(PANEL_X, 12)
	stage_label.size = Vector2(220, 22)
	if font:
		stage_label.add_theme_font_override("font", font)
	stage_label.add_theme_font_size_override("font_size", 15)
	stage_label.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	root.add_child(stage_label)

	var rst := _mk_btn(root, "리셋", Rect2(644, 10, 64, 28), 13)
	rst.pressed.connect(func(): reset_pressed.emit())

	msg_label = Label.new()
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_label.position = Vector2(PANEL_X, 40)
	msg_label.size = Vector2(PANEL_W, 42)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font:
		msg_label.add_theme_font_override("font", font)
	msg_label.add_theme_font_size_override("font_size", 11)
	msg_label.add_theme_color_override("font_color", Color(0.9, 0.95, 0.85))
	root.add_child(msg_label)

func _build_signal_bar(root: Control) -> void:
	sel_label = Label.new()
	sel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_label.position = Vector2(PANEL_X, 88)
	sel_label.size = Vector2(180, 26)
	sel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sel_label.text = "고양이 선택"
	if font:
		sel_label.add_theme_font_override("font", font)
	sel_label.add_theme_font_size_override("font_size", 13)
	sel_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	root.add_child(sel_label)

	combo_icons = HBoxContainer.new()
	combo_icons.position = Vector2(PANEL_X, 114)
	combo_icons.size = Vector2(180, 30)
	combo_icons.add_theme_constant_override("separation", 4)
	root.add_child(combo_icons)

	var clr := _mk_btn(root, "X", Rect2(584, 115, 26, 26), 12)
	clr.pressed.connect(func(): comms.clear_combo(); _refresh_combo())

	send_btn = _mk_btn(root, "전달", Rect2(614, 112, 90, 32), 15)
	send_btn.disabled = true
	send_btn.pressed.connect(func():
		comms.send()
		_refresh_combo())

func _build_emote_bar(root: Control) -> void:
	var ids: Array = SignalInterpreter.ORDER
	var bw := 48
	var gap := 6
	var per_row := 4
	for i in ids.size():
		var row := i / per_row
		var col := i % per_row
		var in_row := mini(per_row, ids.size() - row * per_row)
		var row_w := in_row * (bw + gap) - gap
		var x0 := PANEL_X + int((PANEL_W - row_w) / 2.0)
		var y := 154 + row * (bw + gap)
		var id: String = ids[i]
		var b := _mk_icon_btn(root, "res://assets/emote/%s.png" % id,
			Rect2(x0 + col * (bw + gap), y, bw, bw))
		b.tooltip_text = SignalInterpreter.EMOTICONS[id]["label"]
		b.pressed.connect(func():
			if comms.add_emote(id):
				_refresh_combo())

func _build_dpad(root: Control) -> void:
	var bs := 48
	var x0 := PANEL_X + int((PANEL_W - bs * 3) / 2.0)
	var cx := x0 + bs  # 가운데 열
	var y0 := 268
	var arrow := "res://assets/emote/arrow.png"
	var mk := func(tex_rot: float, px: int, py: int, d: int):
		var b := TextureButton.new()
		var tr := TextureRect.new()
		tr.texture = load(arrow)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.rotation_degrees = tex_rot
		tr.pivot_offset = Vector2(bs / 2.0, bs / 2.0)
		b.add_child(tr)
		b.position = Vector2(px, py)
		b.size = Vector2(bs, bs)
		b.modulate = Color(1, 0.95, 0.85)
		root.add_child(b)
		b.pressed.connect(func(): dir_pressed.emit(d))
	mk.call(0.0,   cx,        y0,          0)  # ↑
	mk.call(90.0,  cx + bs,   y0 + bs,     1)  # →
	mk.call(180.0, cx,        y0 + bs * 2, 2)  # ↓
	mk.call(270.0, cx - bs,   y0 + bs,     3)  # ←

	var wait := _mk_btn(root, "대기", Rect2(644, y0 + bs, 64, bs), 14)
	wait.pressed.connect(func(): wait_pressed.emit())

func _build_clear(root: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear_panel = PanelContainer.new()
	clear_panel.custom_minimum_size = Vector2(300, 120)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	clear_panel.add_child(vb)
	var t := Label.new()
	t.text = "★ 스테이지 클리어 ★"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font:
		t.add_theme_font_override("font", font)
	t.add_theme_font_size_override("font_size", 20)
	vb.add_child(t)
	var s := Label.new()
	s.text = "고양이들과 힘을 합쳐 출구에 도착했어요"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font:
		s.add_theme_font_override("font", font)
	s.add_theme_font_size_override("font_size", 12)
	vb.add_child(s)
	var again := _mk_btn(vb, "다시 하기", Rect2(0, 0, 0, 40), 14)
	again.pressed.connect(func():
		clear_panel.visible = false
		reset_pressed.emit())
	clear_panel.visible = false
	center.add_child(clear_panel)
	root.add_child(center)

## ---------- 상태 반영 ----------

func set_stage_name(n: String, hint: String) -> void:
	stage_label.text = "STAGE 1 · " + n
	msg_label.text = hint

func show_message(t: String) -> void:
	msg_label.text = t

func show_clear() -> void:
	clear_panel.visible = true

func _on_selection(cat: Cat) -> void:
	sel_label.text = "→ %s" % cat.cat_name if cat else "고양이 선택"
	_refresh_combo()

func _refresh_combo() -> void:
	for c in combo_icons.get_children():
		c.queue_free()
	for id in comms.combo:
		var tr := TextureRect.new()
		tr.texture = load("res://assets/emote/%s.png" % id)
		tr.custom_minimum_size = Vector2(34, 34)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		combo_icons.add_child(tr)
	send_btn.disabled = comms.selected_cat == null or comms.combo.is_empty()
