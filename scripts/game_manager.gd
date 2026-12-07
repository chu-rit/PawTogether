class_name GameManager
extends Node
## 게임 전체 상태·턴 진행 관리.
## 플레이어 행동 1회 = 1턴 → AI 고양이들이 순서대로 행동 → 퍼즐·클리어 판정.

signal turn_done(turn)
signal cleared
signal message(text)

const MOVE_MS := 200
const AI_GAP_MS := 90

var map := MapManager.new()
var puzzle: PuzzleManager
var comms := CommunicationManager.new()
var provider: AIProvider = RuleBasedProvider.new()

var board: Board
var player_cat: Cat
var ai_cats: Array = []
var objects: Array = []        # {kind, pos, blocks}
var busy := false
var turn := 0
var stage_idx := 0

var cat_parent: Node2D
var game_font: Font

func _ready() -> void:
	puzzle = PuzzleManager.new(map)
	puzzle.stage_cleared.connect(func(): cleared.emit())
	puzzle.door_changed.connect(func(open):
		message.emit("문이 열렸어요!" if open else "문이 닫혔어요"))
	comms.signal_sent.connect(_on_signal_sent)

func load_stage(idx: int, cat_container: Node2D, brd: Board) -> void:
	stage_idx = idx
	cat_parent = cat_container
	board = brd
	var stage: Dictionary = StageData.STAGES[idx]
	map.load_stage(stage)
	objects.clear()
	for b in map.buttons():
		objects.append({"kind": "button", "pos": b, "blocks": false})
	for d in map.doors():
		objects.append({"kind": "door", "pos": d, "blocks": false})
	for o in stage.get("objects", []):
		var cell := Vector2i(o["pos"][0], o["pos"][1])
		objects.append({"kind": o["kind"], "pos": cell, "blocks": true})
	board.setup(map, puzzle)
	for o in objects:
		if o["kind"] == "box":
			board.place_box(o["pos"])

	# 고양이 스폰
	player_cat = null
	ai_cats.clear()
	for c in cat_parent.get_children():
		c.queue_free()
	var pd: Dictionary = stage["player"].duplicate()
	pd["id"] = "player"
	player_cat = _spawn_cat(pd)
	player_cat.is_player = true
	for cd in stage["cats"]:
		ai_cats.append(_spawn_cat(cd))
	turn = 0
	busy = false
	_update_puzzle()

func _spawn_cat(d: Dictionary) -> Cat:
	var cat := Cat.new()
	cat.game_font = game_font
	cat.setup(d)
	cat_parent.add_child(cat)
	return cat

## ---------- 월드 스냅샷 (AIProvider 입력 경계) ----------

func world_snapshot() -> Dictionary:
	var cats: Array = []
	for c in [player_cat] + ai_cats:
		cats.append({"id": c.cat_id, "pos": c.cell, "type": c.cat_type, "is_player": c.is_player})
	return {
		"walkable": func(c: Vector2i) -> bool: return map.tile_walkable(c),
		"cats": cats,
		"objects": objects.map(func(o): return o.duplicate()),
		"player_pos": player_cat.cell,
		"exit_pos": map.exit_pos,
	}

## ---------- 플레이어 입력 ----------

func player_move(dir: int) -> void:
	if busy or puzzle.cleared:
		return
	var d: Vector2i = Cat.DIRS[dir]
	var tgt := player_cat.cell + d
	player_cat.face(dir)
	# 상자 밀기 — 앞칸에 상자 + 너머가 비어 있으면 함께 이동
	var box: Variant = _object_at(tgt, "box")
	if box != null:
		var beyond: Vector2i = tgt + d
		if not _free_for_obj(beyond):
			message.emit("상자가 더 못 가요")
			return
		box["pos"] = beyond
		board.move_box(beyond, MOVE_MS)
	elif not _free_for_cat(tgt, player_cat.cat_id):
		message.emit("그쪽으론 못 가요")
		return
	busy = true
	player_cat.move_to(tgt, MOVE_MS)
	await player_cat.move_finished
	_advance_turn()

func player_wait() -> void:
	if busy or puzzle.cleared:
		return
	busy = true
	_advance_turn()

func player_push_check() -> bool:
	# 플레이어가 상자를 밀 수도 있다 — 같은 규칙(앞칸에 상자 + 너머가 비어 있으면)
	var tgt: Vector2i = player_cat.cell + Cat.DIRS[player_cat.dir]
	var box: Variant = _object_at(tgt, "box")
	if box == null:
		return false
	var beyond: Vector2i = box["pos"] + Cat.DIRS[player_cat.dir]
	if not _free_for_obj(beyond):
		return false
	return true

## ---------- 턴 진행 ----------

func _advance_turn() -> void:
	turn += 1
	_update_puzzle()
	# AI 고양이들이 차례로 행동
	for cat in ai_cats:
		var perception := AIProvider.build_perception(
			{"id": cat.cat_id, "pos": cat.cell, "dir": cat.dir,
			 "personality": cat.personality, "intent": cat.intent},
			world_snapshot())
		var action: Dictionary = provider.decide(perception)
		await _execute_action(cat, action)
		if AI_GAP_MS > 0:
			await get_tree().create_timer(AI_GAP_MS / 1000.0).timeout
	_update_puzzle()
	puzzle.check_clear(player_cat.cell)
	busy = false
	turn_done.emit(turn)

func _execute_action(cat: Cat, action: Dictionary) -> void:
	match action.get("type", "wait"):
		"move":
			var tgt := Vector2i(cat.cell + Cat.DIRS[action["dir"]])
			if _free_for_cat(tgt, cat.cat_id):
				cat.move_to(tgt, MOVE_MS)
				await cat.move_finished
			else:
				cat.face(action["dir"])
		"push":
			var d: Vector2i = Cat.DIRS[action["dir"]]
			var btgt: Vector2i = cat.cell + d
			var box: Variant = _object_at(btgt, "box")
			if box != null:
				var beyond: Vector2i = btgt + d
				if _free_for_obj(beyond):
					cat.face(action["dir"])
					box["pos"] = beyond
					board.move_box(beyond, MOVE_MS)
					await get_tree().create_timer(MOVE_MS / 1000.0).timeout
		"face":
			cat.face(action["dir"])
		"emote":
			cat.set_state("observe")
			cat.show_bubble(action.get("icons", ["confused"]), 1.8)
			await get_tree().create_timer(0.35).timeout
			cat.set_state("idle")
		"wait":
			pass

## ---------- 신호 전달 ----------

func _on_signal_sent(cat: Cat, combo: Array, intent: Dictionary) -> void:
	cat.intent = intent
	cat.set_state("react")
	cat.show_bubble(combo, 1.4)
	message.emit("%s에게 신호를 보냈어요 — %s" % [cat.cat_name, intent.get("desc", "?")])
	await get_tree().create_timer(0.5).timeout
	if cat.state == "react":
		cat.set_state("idle")

func send_signal() -> void:
	comms.send()

## ---------- 점유/판정 ----------

func _object_at(cell: Vector2i, kind: String) -> Variant:
	for o in objects:
		if o["kind"] == kind and o["pos"] == cell:
			return o
	return null

func cat_at(cell: Vector2i) -> Cat:
	for c in [player_cat] + ai_cats:
		if c and c.cell == cell:
			return c
	return null

func _free_for_cat(cell: Vector2i, id: String) -> bool:
	if not map.tile_walkable(cell):
		return false
	for c in [player_cat] + ai_cats:
		if c.cat_id != id and c.cell == cell:
			return false
	for o in objects:
		if o["pos"] == cell and o.get("blocks", false):
			return false
	return true

func _free_for_obj(cell: Vector2i) -> bool:
	if not map.tile_walkable(cell):
		return false
	for c in [player_cat] + ai_cats:
		if c.cell == cell:
			return false
	for o in objects:
		if o["pos"] == cell and o.get("blocks", false):
			return false
	return true

func _update_puzzle() -> void:
	var occ: Array = []
	for c in [player_cat] + ai_cats:
		if c:
			occ.append(c.cell)
	for o in objects:
		if o["kind"] == "box":
			occ.append(o["pos"])
	puzzle.update_buttons(occ)
	board.queue_redraw()
