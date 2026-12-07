extends SceneTree
## 헤드리스 시뮬레이션 테스트 — godot --headless --script tools/sim_test.gd
## 실제 게임 흐름을 코드로 재현해 검증한다.

var main
var failures := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK  ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var g: GameManager = main.game

	print("== 초기 상태 ==")
	check(g.player_cat != null, "플레이어 고양이 존재")
	check(g.player_cat.cat_type == "B", "플레이어는 치즈(B)")
	check(g.player_cat.cell == Vector2i(2, 4), "플레이어 시작 위치 (2,4)")
	check(g.ai_cats.size() == 3, "AI 고양이 3마리")
	check(g.ai_cats.all(func(c): return not c.is_player), "AI는 직접 조작 불가")
	check(not g.map.door_open, "문은 처음에 닫힘")

	print("== 문은 플레이어 혼자 못 연다 ==")
	# 플레이어를 문 앞(2,3)으로 이동
	await _move(g, 0)          # (2,4)->(2,3)
	check(g.player_cat.cell == Vector2i(2, 3), "플레이어가 문 앞 (2,3) 도착")
	await _move(g, 0)          # 문으로 진입 시도 → 닫혀 있어 막힘
	check(g.player_cat.cell == Vector2i(2, 3), "닫힌 문 통과 불가 — 혼자선 출구 불가")

	print("== AI 고양이 선택 + 신호 ==")
	var cat_a: Cat = g.ai_cats[0]
	g.comms.select(cat_a)
	check(g.comms.selected_cat == cat_a, "고양이 a(구름) 선택됨")
	g.comms.add_emote("move")
	var intent: Dictionary = g.comms.send()
	check(intent.get("kind") == "explore", "🐾 → explore 해석")
	check(cat_a.intent.get("kind") == "explore", "고양이가 신호를 intent로 저장")
	check(cat_a.signal_log.size() == 1, "신호 기록 1건")

	print("== 고양이가 버튼으로 가면 문이 열린다 ==")
	var opened := false
	for i in 8:
		await _move(g, 2)       # 제자리 대기 대신 아래로(벽) — 턴만 진행... 아래(2,4)는 통행 가능
		if g.map.door_open:
			opened = true
			break
	check(opened, "버튼이 눌려 문이 열림")

	print("== 열린 문을 지나 출구로 ==")
	# 플레이어를 문 쪽으로 다시 유도: 현재 위치에서 (2,3) 까지 이동 후 문 통과
	var guard := 0
	while g.player_cat.cell != Vector2i(2, 3) and guard < 10:
		await _step_toward(g, Vector2i(2, 3))
		guard += 1
	check(g.player_cat.cell == Vector2i(2, 3), "플레이어 문 앞 복귀")
	await _move(g, 0)          # 문 통과 (2,2)
	check(g.player_cat.cell == Vector2i(2, 2), "열린 문 통과")
	await _move(g, 0)          # 출구 (2,1)
	check(g.puzzle.cleared, "스테이지 클리어 판정")

	print("== 상호작용: 📦💪 상자 밀기 ==")
	var cat_b: Cat = g.ai_cats[1]
	g.comms.select(cat_b)
	g.comms.add_emote("box")
	g.comms.add_emote("push")
	var it2: Dictionary = g.comms.send()
	check(it2.get("kind") == "push_box", "📦💪 → push_box 해석")

	print("== 이해 못한 신호 ==")
	var weird: Dictionary = SignalInterpreter.interpret(["look", "heart", "door"])
	print("   look+heart+door → ", weird.get("kind"))

	print("")
	if failures == 0:
		print("ALL TESTS PASSED")
	else:
		print(failures, " FAILURES")
	quit(1 if failures else 0)

func _move(g: GameManager, dir: int) -> void:
	g.player_move(dir)
	var t := 0
	while g.busy and t < 300:
		await process_frame
		t += 1

func _step_toward(g: GameManager, tgt: Vector2i) -> void:
	var d := tgt - g.player_cat.cell
	var dir := -1
	if abs(d.x) >= abs(d.y):
		dir = 1 if d.x > 0 else 3
	else:
		dir = 2 if d.y > 0 else 0
	await _move(g, dir)
