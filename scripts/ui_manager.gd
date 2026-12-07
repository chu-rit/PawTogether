class_name UIManager
extends CanvasLayer
## UI — HUD, 고양이 선택 표시, 이모티콘 조합/전송, 방향키.
## 원본처럼 나무 판자 스프라이트(hud-wood-*) + 크림 글자/갈색 외곽선.

signal dir_pressed(dir)
signal wait_pressed
signal reset_pressed

const WOOD := {
	"btn": "res://assets/ui/hud-wood-btn.png",
	"btn_up": "res://assets/ui/hud-wood-btn-up.png",
	"btn_v1": "res://assets/ui/hud-wood-btn-v1.png",
	"btn_v2": "res://assets/ui/hud-wood-btn-v2.png",
	"btn_sm": "res://assets/ui/hud-wood-btn-sm.png",
	"slot": "res://assets/ui/hud-wood-slot.png",
	"slot_first": "res://assets/ui/hud-wood-slot-first.png",
	"slot_last": "res://assets/ui/hud-wood-slot-last.png",
	"plate": "res://assets/ui/hud-wood-plate.png",
}
const CREAM := Color(0.99, 0.95, 0.87)       # 나무 위 글자색 #fdf3df
const OUTLINE := Color(0.18, 0.11, 0.05)     # 외곽선 #2f1b0c

## 우측 컨트롤 패널 — 가로 720×420, 보드(0~380) 오른쪽 x400~712 영역
const PANEL_X := 400
const PANEL_W := 312

var comms: CommunicationManager
var font: Font

var sel_label: Label
var combo_slots: Array = []          # TextureRect 3개 (고정 슬롯)
var send_btn: TextureButton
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

## ---------- 공통 부품 ----------

func _tex(key: String) -> Texture2D:
	return load(WOOD[key])

func _frame(parent: Node, tex: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func _wood_btn(parent: Node, tex: Texture2D, rect: Rect2) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = tex
	b.texture_pressed = tex
	b.texture_hover = tex
	b.texture_disabled = tex
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.position = rect.position
	b.size = rect.size
	parent.add_child(b)
	b.button_down.connect(func(): b.modulate = Color(0.78, 0.78, 0.78))
	b.button_up.connect(func(): b.modulate = Color(0.55, 0.55, 0.55) if b.disabled else Color(1, 1, 1))
	return b

func _label(parent: Node, text: String, fs: int, color := CREAM, outlined := true) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	if outlined:
		l.add_theme_color_override("font_outline_color", OUTLINE)
		l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l

func _icon(parent: Node, tex_path: String, size: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(tex_path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size = Vector2(size, size)
	parent.add_child(tr)
	return tr

func _centered_icon(parent: Control, tex_path: String, size: float) -> void:
	var tr := _icon(parent, tex_path, size)
	tr.position = (parent.size - tr.size) / 2.0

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

## ---------- 구역 ----------

func _build_hud(root: Control) -> void:
	# 스테이지 명판 — 원본의 잎 달린 긴 나무판
	var plate := _frame(root, _tex("plate"), Rect2(PANEL_X + 2, 10, 248, 48))
	stage_label = _label(plate, "", 13)
	stage_label.position = Vector2(30, 0)
	stage_label.size = Vector2(188, 48)
	stage_label.set_anchors_preset(Control.PRESET_TOP_LEFT)

	var rst := _wood_btn(root, _tex("btn_sm"), Rect2(656, 8, 52, 56))
	_label(rst, "리셋", 11)
	rst.pressed.connect(func(): reset_pressed.emit())

	msg_label = Label.new()
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_label.position = Vector2(PANEL_X + 4, 64)
	msg_label.size = Vector2(PANEL_W - 8, 34)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font:
		msg_label.add_theme_font_override("font", font)
	msg_label.add_theme_font_size_override("font_size", 11)
	msg_label.add_theme_color_override("font_color", Color(0.9, 0.95, 0.85))
	root.add_child(msg_label)

func _build_signal_bar(root: Control) -> void:
	sel_label = Label.new()
	sel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_label.position = Vector2(PANEL_X + 4, 100)
	sel_label.size = Vector2(240, 24)
	sel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sel_label.text = "고양이 선택"
	if font:
		sel_label.add_theme_font_override("font", font)
	sel_label.add_theme_font_size_override("font_size", 13)
	sel_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	root.add_child(sel_label)

	var clr := _wood_btn(root, _tex("btn_sm"), Rect2(680, 98, 28, 30))
	_label(clr, "X", 10)
	clr.pressed.connect(func(): comms.clear_combo(); _refresh_combo())

	# 콤보 슬롯 3개 — 원본 인벤토리처럼 양끝 잎 달린 나무 슬롯
	var slot_tex := [_tex("slot_first"), _tex("slot"), _tex("slot_last")]
	for i in 3:
		combo_slots.append(_frame(root, slot_tex[i], Rect2(PANEL_X + 4 + i * 46, 128, 42, 38)))

	send_btn = _wood_btn(root, _tex("plate"), Rect2(560, 126, 148, 40))
	_label(send_btn, "전달", 14)
	send_btn.disabled = true
	send_btn.modulate = Color(0.55, 0.55, 0.55)
	send_btn.pressed.connect(func():
		comms.send()
		_refresh_combo())

func _build_emote_bar(root: Control) -> void:
	var ids: Array = SignalInterpreter.ORDER
	var bw := 40
	var pitch := 44
	var x0 := PANEL_X + int((PANEL_W - ids.size() * pitch + (pitch - bw)) / 2.0)
	for i in ids.size():
		var id: String = ids[i]
		var key := "slot_first" if i == 0 else ("slot_last" if i == ids.size() - 1 else "slot")
		var b := _wood_btn(root, _tex(key), Rect2(x0 + i * pitch, 176, bw, 36))
		_centered_icon(b, "res://assets/emote/%s.png" % id, 26)
		b.tooltip_text = SignalInterpreter.EMOTICONS[id]["label"]
		b.pressed.connect(func():
			if comms.add_emote(id):
				_refresh_combo())

func _build_dpad(root: Control) -> void:
	var bs := 66
	var pitch := 70
	var x0 := PANEL_X + int((PANEL_W - pitch * 2 - bs) / 2.0)
	var y0 := 226
	var arrow := "res://assets/emote/arrow.png"
	# 원본과 같은 판 배치: ↑잎판 · ←v1 · ↓기본 · →v2, 대기는 우상단 칸
	var mk := func(tex_key: String, tex_rot: float, px: int, py: int, d: int):
		var b := _wood_btn(root, _tex(tex_key), Rect2(px, py, bs, bs))
		var tr := _icon(b, arrow, bs)
		tr.rotation_degrees = tex_rot
		tr.pivot_offset = Vector2(bs / 2.0, bs / 2.0)
		b.pressed.connect(func(): dir_pressed.emit(d))
	mk.call("btn_up", 0.0,   x0 + pitch, y0,          0)  # ↑
	mk.call("btn_v2", 90.0,  x0 + pitch * 2, y0 + pitch, 1)  # →
	mk.call("btn",    180.0, x0 + pitch, y0 + pitch,  2)  # ↓
	mk.call("btn_v1", 270.0, x0,         y0 + pitch,  3)  # ←

	var wait := _wood_btn(root, _tex("btn_sm"), Rect2(x0 + pitch * 2, y0, bs, bs))
	_label(wait, "대기", 12)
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
	for slot in combo_slots:
		for c in slot.get_children():
			c.queue_free()
	for i in comms.combo.size():
		_centered_icon(combo_slots[i], "res://assets/emote/%s.png" % comms.combo[i], 26)
	send_btn.disabled = comms.selected_cat == null or comms.combo.is_empty()
	send_btn.modulate = Color(0.55, 0.55, 0.55) if send_btn.disabled else Color(1, 1, 1)
