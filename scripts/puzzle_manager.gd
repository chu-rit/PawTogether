class_name PuzzleManager
extends RefCounted
## 퍼즐 진행 — 버튼 눌림 → 문 개방 → 출구 도달 클리어 판정.

signal door_changed(open)
signal stage_cleared

var map: MapManager
var pressed: Array = []        # 현재 눌린 버튼 좌표
var cleared := false

func _init(m: MapManager) -> void:
	map = m

## 엔티티(고양이·플레이어·상자) 점유 목록을 받아 버튼 상태 갱신.
## 문은 맵의 모든 버튼이 동시에 눌려 있을 때만 열린다 (cat-stealth 와 같은 규칙).
func update_buttons(occupied: Array) -> void:
	var new_pressed: Array = []
	for b in map.buttons():
		if b in occupied:
			new_pressed.append(b)
	var open := not new_pressed.is_empty() and new_pressed.size() == map.buttons().size()
	if open != map.door_open:
		map.door_open = open
		door_changed.emit(open)
	pressed = new_pressed

func check_clear(player_cell: Vector2i) -> void:
	if not cleared and map.is_exit(player_cell):
		cleared = true
		stage_cleared.emit()
