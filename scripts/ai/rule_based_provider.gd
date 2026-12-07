class_name RuleBasedProvider
extends AIProvider
## 규칙 기반 AI — 1단계 개발용. intent(플레이어 신호 해석) + 주변 인식으로 행동을 고른다.

const DIRS = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

func decide(p: Dictionary) -> Dictionary:
	var cat: Dictionary = p["cat"]
	var world: Dictionary = p["world"]
	var intent: Dictionary = cat.get("intent", {})
	var kind: String = intent.get("kind", "")
	match kind:
		"push_box":   return _push_box(cat, world)
		"go_box":     return _approach_kind(cat, world, "box")
		"go_door":    return _approach_kind(cat, world, "door")
		"follow":     return _follow(cat, world)
		"approach":   return _follow(cat, world, true)
		"observe":    return _observe(cat, world)
		"explore":    return _explore(cat, world)
		"confused":   return {"type": "emote", "icons": ["confused"]}
	return _idle_behaviour(cat, world)

## ---------- 행동들 ----------

func _push_box(cat: Dictionary, world: Dictionary) -> Dictionary:
	var pos: Vector2i = cat["pos"]
	var box = _nearest_obj(world["objects"], pos, "box")
	if box == null:
		return _wander(cat, world)
	var bpos: Vector2i = box["pos"]
	var diff = bpos - pos
	# 상자에 인접해 있으면, 상자를 등지고(상자 반대쪽에서) 한 칸 밀기
	if abs(diff.x) + abs(diff.y) == 1:
		var dir = _dir_of(diff)
		var beyond = bpos + DIRS[dir]
		if _free_for_obj(world, beyond):
			return {"type": "push", "dir": dir}
		return {"type": "emote", "icons": ["confused"]}
	# 아니면 상자 주변의 밀 수 있는 면으로 접근
	var tgt = _best_push_spot(world, pos, bpos)
	if tgt != null:
		var nxt = _bfs_next(world, pos, tgt)
		if nxt != null:
			return {"type": "move", "dir": _dir_of(nxt - pos)}
	return _wander(cat, world)

func _approach_kind(cat: Dictionary, world: Dictionary, obj_kind: String) -> Dictionary:
	var pos: Vector2i = cat["pos"]
	var obj = _nearest_obj(world["objects"], pos, obj_kind)
	if obj == null:
		return _wander(cat, world)
	var opos: Vector2i = obj["pos"]
	if (opos - pos).length() < 1.5:
		return {"type": "face", "dir": _dir_of(opos - pos)}
	var spot = _nearest_free_neighbour(world, pos, opos)
	if spot == null:
		return _wander(cat, world)
	var nxt = _bfs_next(world, pos, spot)
	if nxt != null:
		return {"type": "move", "dir": _dir_of(nxt - pos)}
	return _wander(cat, world)

func _follow(cat: Dictionary, world: Dictionary, settle = false) -> Dictionary:
	var pos: Vector2i = cat["pos"]
	var tgt: Vector2i = world["player_pos"]
	var diff = tgt - pos
	if abs(diff.x) + abs(diff.y) <= 1:
		return {"type": "emote", "icons": ["heart" if settle else "together"]}
	var spot = _nearest_free_neighbour(world, pos, tgt)
	if spot == null:
		return _wander(cat, world)
	var nxt = _bfs_next(world, pos, spot)
	if nxt != null:
		return {"type": "move", "dir": _dir_of(nxt - pos)}
	return _wander(cat, world)

func _observe(cat: Dictionary, world: Dictionary) -> Dictionary:
	# 주변에 보이는 오브젝트·고양이를 아이콘으로 보고
	var seen: Array = []
	var pos: Vector2i = cat["pos"]
	for o in world["objects"]:
		if (o["pos"] - pos).length() <= 4.0:
			seen.append(o["kind"])
	for c in world["cats"]:
		if c["id"] != cat["id"] and (c["pos"] - pos).length() <= 4.0:
			seen.append("cat")
	if world["exit_pos"] != Vector2i(-999, -999) and (world["exit_pos"] - pos).length() <= 4.0:
		seen.append("door")
	if seen.is_empty():
		seen = ["empty"]
	return {"type": "emote", "icons": seen.slice(0, 3)}

func _explore(cat: Dictionary, world: Dictionary) -> Dictionary:
	var pos: Vector2i = cat["pos"]
	# 버튼 위에 이미 서 있으면 자리를 지킨다(눌린 상태 유지)
	if _on_button(world, pos):
		return {"type": "wait"}
	# 흥미 오브젝트 우선순위: 버튼 > 상자 > 문
	for kind in ["button", "box", "door"]:
		var obj = _nearest_obj(world["objects"], pos, kind)
		if obj != null:
			var opos: Vector2i = obj["pos"]
			var spot: Variant = null
			if kind == "button":
				spot = opos if _free_for_cat(world, opos, cat["id"]) else null
			else:
				spot = _nearest_free_neighbour(world, pos, opos)
			if spot != null:
				var nxt = _bfs_next(world, pos, spot)
				if nxt != null:
					return {"type": "move", "dir": _dir_of(nxt - pos)}
	return _wander(cat, world)

func _idle_behaviour(cat: Dictionary, world: Dictionary) -> Dictionary:
	# intent 없을 때 성격별 기본 행동 — 버튼 위면 계속 지킴
	if _on_button(world, cat["pos"]):
		return {"type": "wait"}
	match cat.get("personality", ""):
		"curious":  return _wander(cat, world)
		"diligent": return _wander(cat, world)
		"timid":    return {"type": "wait"} if randf() < 0.6 else _wander(cat, world)
	return _wander(cat, world)

func _wander(cat: Dictionary, world: Dictionary) -> Dictionary:
	var pos: Vector2i = cat["pos"]
	var dirs = [0, 1, 2, 3]
	dirs.shuffle()
	for d in dirs:
		var nxt = pos + DIRS[d]
		if _on_button(world, nxt):
			continue   # 신호 없이 우연히 버튼을 밟아 문이 열리는 걸 방지
		if _free_for_cat(world, nxt, cat["id"]):
			return {"type": "move", "dir": d}
	return {"type": "wait"}

## ---------- 월드 조회 ----------

func _dir_of(d: Vector2i) -> int:
	for i in 4:
		if DIRS[i] == d:
			return i
	# 대각 등 비정형 — 가장 가까운 축
	if abs(d.x) >= abs(d.y):
		return 1 if d.x > 0 else 3
	return 2 if d.y > 0 else 0

func _nearest_obj(objs: Array, from: Vector2i, kind: String) -> Variant:
	var best: Variant = null
	var bd = 1e9
	for o in objs:
		if o["kind"] != kind:
			continue
		var d: float = (o["pos"] - from).length()
		if d < bd:
			bd = d
			best = o
	return best

func _on_button(world: Dictionary, pos: Vector2i) -> bool:
	for o in world["objects"]:
		if o["kind"] == "button" and o["pos"] == pos:
			return true
	return false

func _free_for_cat(world: Dictionary, cell: Vector2i, cat_id: String) -> bool:
	if not world["walkable"].call(cell):
		return false
	for c in world["cats"]:
		if c["id"] != cat_id and c["pos"] == cell:
			return false
	for o in world["objects"]:
		if o["pos"] == cell and o.get("blocks", false):
			return false
	return true

func _free_for_obj(world: Dictionary, cell: Vector2i) -> bool:
	if not world["walkable"].call(cell):
		return false
	for c in world["cats"]:
		if c["pos"] == cell:
			return false
	for o in world["objects"]:
		if o["pos"] == cell and o.get("blocks", false):
			return false
	return true

## 목표 주변의 가장 가까운 빈 인접칸
func _nearest_free_neighbour(world: Dictionary, from: Vector2i, tgt: Vector2i) -> Variant:
	var best: Variant = null
	var bd = 1e9
	for d in 4:
		var c: Vector2i = tgt + DIRS[d]
		if not world["walkable"].call(c):
			continue
		var dd: float = (c - from).length()
		if dd < bd:
			bd = dd
			best = c
	return best

## 상자를 밀려면 상자의 4면 중 '밀 방향으로 통하는 면'에 서야 한다 —
## 여기선 상자 옆 빈칸 아무 곳이나 목표로 잡는다.
func _best_push_spot(world: Dictionary, from: Vector2i, bpos: Vector2i) -> Variant:
	return _nearest_free_neighbour(world, from, bpos)

func _bfs_next(world: Dictionary, from: Vector2i, to: Vector2i) -> Variant:
	if from == to:
		return null
	var q = [from]
	var prev = {from: from}
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		if cur == to:
			break
		for d in 4:
			var n: Vector2i = cur + DIRS[d]
			if prev.has(n) or not world["walkable"].call(n):
				continue
			# 다른 고양이·상자는 장애물 (목표 칸 자체는 허용)
			var blocked = false
			if n != to:
				for c in world["cats"]:
					if c["pos"] == n:
						blocked = true
				for o in world["objects"]:
					if o["pos"] == n and o.get("blocks", false):
						blocked = true
			if blocked:
				continue
			prev[n] = cur
			q.append(n)
	if not prev.has(to):
		return null
	var cur: Vector2i = to
	while prev[cur] != from:
		cur = prev[cur]
	return cur
