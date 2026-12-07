class_name StageData
## 스테이지 정의. 맵은 문자열 배열(위가 row0), 문자는 TileDefs.TILES 참조.
## 고양이 스폰·오브젝트는 맵과 분리해 지정한다.

const STAGES := [
	{
		"name": "함께 여는 문",
		"hint": "혼자선 버튼과 문을 동시에 지날 수 없어요 · 고양이를 눌러 신호를 보내 보세요",
		"map": [
			"#########",
			"#.E.#...#",
			"#.D.#...#",
			"#...#...#",
			"#...#...#",
			"#...#...#",
			"#...#.B.#",
			"#.......#",
			"#########",
		],
		"player": {"type": "B", "name": "치즈", "pos": [2, 4], "dir": 0},
		"cats": [
			{"id": "a", "type": "A", "name": "구름", "personality": "curious", "pos": [5, 4], "dir": 2},
			{"id": "b", "type": "D", "name": "모카", "personality": "diligent", "pos": [6, 7], "dir": 0},
			{"id": "c", "type": "C", "name": "쿠키", "personality": "timid", "pos": [3, 7], "dir": 0},
		],
		"objects": [
			{"kind": "box", "pos": [6, 3]},
		],
	},
]
