class_name MapManager
extends RefCounted
## 맵/타일 관리 — 격자 좌표, 통행 판정, 문/버튼 상태.

var cols := 0
var rows := 0
var tiles: Array = []          # tiles[y][x] = String 문자
var exit_pos := Vector2i(-999, -999)
var door_open := false         # PuzzleManager 가 갱신

func load_stage(stage: Dictionary) -> void:
	tiles.clear()
	rows = stage["map"].size()
	cols = stage["map"][0].length()
	for y in rows:
		var row: Array = []
		for x in cols:
			var ch: String = stage["map"][y][x]
			row.append(ch)
			if ch == "E":
				exit_pos = Vector2i(x, y)
		tiles.append(row)

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows

func tile_at(c: Vector2i) -> String:
	if not inside(c):
		return "#"
	return tiles[c.y][c.x]

func rule_at(c: Vector2i) -> String:
	return TileDefs.rule(tile_at(c))

## 타일 자체 통행 가능 여부 (엔티티 점유는 별도)
func tile_walkable(c: Vector2i) -> bool:
	var r := rule_at(c)
	match r:
		"solid", "water":
			return false
		"door":
			return door_open
	return true

func is_door(c: Vector2i) -> bool:
	return rule_at(c) == "door"

func is_button(c: Vector2i) -> bool:
	return rule_at(c) == "button"

func is_exit(c: Vector2i) -> bool:
	return rule_at(c) == "exit"

func buttons() -> Array:
	var out: Array = []
	for y in rows:
		for x in cols:
			if is_button(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out

func doors() -> Array:
	var out: Array = []
	for y in rows:
		for x in cols:
			if is_door(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out
