extends Node2D
## Paw Together — 메인 씬. 모든 매니저를 조립한다.

const BOARD_POS := Vector2(20, 30)

var game: GameManager
var board: Board
var cats_node: Node2D
var ui: UIManager
var font: Font

func _ready() -> void:
	font = load("res://fonts/Galmuri11-Bold.ttf")

	game = GameManager.new()
	game.game_font = font
	add_child(game)

	board = Board.new()
	board.position = BOARD_POS
	add_child(board)

	cats_node = Node2D.new()
	board.add_child(cats_node)

	ui = UIManager.new()
	add_child(ui)
	ui.build(game.comms, font)

	game.load_stage(0, cats_node, board)
	ui.set_stage_name(StageData.STAGES[0]["name"], StageData.STAGES[0]["hint"])

	# 신호 연결
	ui.dir_pressed.connect(func(d): game.player_move(d))
	ui.wait_pressed.connect(func(): game.player_wait())
	ui.reset_pressed.connect(func(): _reset())
	game.message.connect(func(t): ui.show_message(t))
	game.cleared.connect(func(): ui.show_clear())

func _reset() -> void:
	game.load_stage(0, cats_node, board)
	game.comms.clear_selection()

func _unhandled_input(event: InputEvent) -> void:
	# 키보드 이동
	for i in 4:
		var act: String = ["move_up", "move_right", "move_down", "move_left"][i]
		if event.is_action_pressed(act):
			game.player_move(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("act_wait"):
		game.player_wait()
		return
	if event.is_action_pressed("act_reset"):
		_reset()
		return

	# 보드 탭 → 고양이 선택
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed = true
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		pos = event.position
	if pressed:
		var local: Vector2 = board.to_local(pos)
		var cell := Vector2i(int(floor(local.x / Board.CELL)), int(floor(local.y / Board.CELL)))
		if map_inside(cell):
			_on_cell_tapped(cell)

func map_inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < game.map.cols and c.y < game.map.rows

func _on_cell_tapped(cell: Vector2i) -> void:
	var cat: Cat = game.cat_at(cell)
	if cat != null and not cat.is_player:
		game.comms.select(cat)
	elif cat == null:
		game.comms.clear_selection()
