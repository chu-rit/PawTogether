class_name Board
extends Node2D
## 보드 렌더러 — 타일(지형+구조물)·오브젝트를 그리고, 고양이 노드를 담는 컨테이너.
## cat-stealth view.js 이식:
##   지형 텍스처를 보드 크기로 반복 베이크 → 칸 단위 샘플링 (이음새 없음)
##   서로 다른 지형이 맞닿으면 우선순위 높은 쪽이 물결 밴드로 스며듦
##   물가는 sh_e/sh_i 오토타일 스프라이트 + 변 단위 수위 전파
##   구조물은 칸보다 크게(bottom 앵커·칸별 흔들림·반전) 그려 격자를 숨김
##   칸 위로 넘친 수관은 별도 노드(canopy)로 엔티티 위에 다시 그림

const CELL := 40
const TERR_PRIO := {"water": 0, "floor": 1, "grass": 2, "dirt": 3}
const SHORE_LEAK := 10
const SHORE_N := 3
const SHORE_ROT := [270, 90, 0, 180]  # d: 0=동 1=서 2=남 3=북 → canonical(물이 아래)
const SHORE_ADJ := [[[3, 1], [2, 1]], [[3, 0], [2, 0]], [[1, 1], [0, 1]], [[1, 0], [0, 0]]]
const SH_DX := [1, -1, 0, 0]
const SH_DY := [0, 0, 1, -1]
const SH_OPP := [1, 0, 3, 2]
const SH_CORN := [
	[[3, 0], [1, 0], 180, 0, 0],
	[[3, 1], [0, 0], 270, 26, 0],
	[[2, 0], [1, 1], 90, 0, 26],
	[[2, 1], [0, 1], 0, 26, 26],
]

## 구조물 그리기 — 칸보다 크게 그려 이웃 칸에 넘치게 (view.js FEAT_DRAW 이식)
## s: 배율, a: bottom|center|span2|block2, l: 밑바닥 들어올림, im: 스프라이트 대체, jx: 흔들림 고정
const FEAT_DRAW := {
	"ob_tree_big": {"s": 1.55, "a": "bottom", "l": 6},
	"ob_tree": {"s": 2.0, "a": "bottom", "l": 8},
	"ob_pine": {"s": 1.5, "a": "bottom", "l": 6, "im": "ob_pine_hi"},
	"ob_pine_wide": {"s": 2.0, "a": "bottom", "im": "ob_pine_hi", "l": 8},
	"ob_bush": {"s": 1.3, "a": "bottom"},
	"ob_scrub": {"s": 1.25, "a": "bottom"},
	"ob_fern": {"s": 1.1, "a": "bottom"},
	"ob_rock": {"s": 1.15, "a": "bottom", "l": 5},
	"ob_stone": {"s": 2.0, "a": "block2", "im": "ob_stone_hi", "l": 5},
	"ob_stump": {"s": 0.85, "a": "bottom", "l": 5, "jx": 0},
	"ob_log": {"s": 1.25, "a": "bottom"},
	"ob_logw": {"s": 2.0, "a": "span2"},
	"ob_tower": {"s": 1.4, "a": "bottom"},
	"ob_flower_p": {"s": 0.9, "a": "bottom"},
	"ob_flower_w": {"s": 0.9, "a": "bottom"},
	"ob_shroom": {"s": 0.9, "a": "bottom"},
	"ob_sapling": {"s": 0.85, "a": "bottom", "l": 4, "jx": 0},
	"woodbtn": {"s": 1.0, "a": "bottom", "jx": 0},
	"wooddoor": {"s": 1.0, "a": "bottom", "jx": 0},
	"exitlog": {"s": 1.15, "a": "bottom"},
}

var map: MapManager
var puzzle: PuzzleManager
var box_node: Sprite2D
var box_cell := Vector2i(-1, -1)
var canopy_node: Node2D
var tex: Dictionary = {}
var terr_baked := {}
var shore_src := {}
var shore_baked := {}

func setup(m: MapManager, p: PuzzleManager) -> void:
	map = m
	puzzle = p
	puzzle.door_changed.connect(func(_o): queue_redraw())
	_load_textures()
	if canopy_node == null:
		canopy_node = Node2D.new()
		canopy_node.z_index = 10   # 고양이·상자 위 — 넘친 수관이 앞을 가려 깊이감
		canopy_node.draw.connect(_draw_canopy)
		add_child(canopy_node)
	canopy_node.queue_redraw()

func _load_textures() -> void:
	for terr in TileDefs.TERR_TEX:
		tex[terr] = load(TileDefs.TERR_TEX[terr])
	var feats := {}
	for ch in TileDefs.TILES:
		var f: Variant = TileDefs.TILES[ch]["feat"]
		if f != null:
			feats[f] = true
	for f in feats:
		var path := TileDefs.feat_texture_path(f)
		tex[f] = load(path) if ResourceLoader.exists(path) else null
	# im 대체 스프라이트 (ob_pine_hi 등)
	for cfg in FEAT_DRAW.values():
		if cfg.has("im"):
			var p2 := TileDefs.feat_texture_path(cfg["im"])
			tex[cfg["im"]] = load(p2) if ResourceLoader.exists(p2) else null
	tex["woodbtn_p"] = load("res://assets/tiles/woodbtn_p.png")
	tex["wooddoor_o"] = load("res://assets/tiles/wooddoor_o.png")
	tex["box"] = load("res://assets/tiles/box.png")
	tex["mat"] = load("res://assets/tiles/mat.png")
	_load_shore()
	_bake_terrains()

## 물가 스프라이트 — 물·하이라이트 픽셀을 투명 처리해 두고 회전 변형을 구워 둔다
func _load_shore() -> void:
	shore_src.clear()
	for k in ["sh_e1", "sh_e2", "sh_e3", "sh_i", "sh_c"]:
		var t: Texture2D = load("res://assets/tiles/%s.png" % k)
		if t == null:
			continue
		var img := t.get_image().duplicate() as Image
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.b > 150.0 / 255.0 and p.b > p.r + 30.0 / 255.0:
					p.a = 0
					img.set_pixel(x, y, p)
		shore_src[k] = img

## 원본 view.js 의 createPattern(tex,"repeat") 베이크와 같음 —
## 지형 텍스처를 보드 크기로 반복 채운 ImageTexture 를 만들어 둔다.
## (칸마다 %로 샘플링하면 텍스처 크기가 40 배수가 아닐 때 경계가 넘쳐 깨진다)
func _bake_terrains() -> void:
	terr_baked.clear()
	if map == null:
		return
	var w := map.cols * CELL
	var h := map.rows * CELL
	for terr in TileDefs.TERR_TEX:
		var t: Texture2D = tex[terr]
		if t == null:
			continue
		var simg := t.get_image()
		var img := Image.create(w, h, false, simg.get_format())
		for y in range(0, h, simg.get_height()):
			for x in range(0, w, simg.get_width()):
				img.blit_rect(simg,
					Rect2i(Vector2i.ZERO, simg.get_size()), Vector2i(x, y))
		terr_baked[terr] = ImageTexture.create_from_image(img)

func place_box(cell: Vector2i) -> void:
	box_cell = cell
	if box_node == null:
		box_node = Sprite2D.new()
		box_node.texture = tex["box"]
		box_node.centered = false
		add_child(box_node)
	box_node.position = Vector2(cell * CELL)
	z_move()

func move_box(cell: Vector2i, ms := 200) -> void:
	box_cell = cell
	var tw := create_tween()
	tw.tween_property(box_node, "position", Vector2(cell * CELL), ms / 1000.0)

func z_move() -> void:
	# 상자는 타일 위·고양이 아래·수관 아래
	if box_node:
		box_node.z_index = 5

## ---------- 메인 드로우 ----------

func _draw() -> void:
	if map == null:
		return
	for y in map.rows:
		for x in map.cols:
			var c := Vector2i(x, y)
			var t: Dictionary = TileDefs.tile(map.tile_at(c))
			_draw_terrain(c, t["terr"])
	_paint_shores()
	_paint_bands()
	for y in map.rows:
		for x in map.cols:
			var c := Vector2i(x, y)
			var t: Dictionary = TileDefs.tile(map.tile_at(c))
			var feat: Variant = t["feat"]
			if feat != null:
				_paint_feat(c, feat, t["rule"])

func _terr_at(c: Vector2i) -> String:
	return TileDefs.tile(map.tile_at(c))["terr"]

## 베이크된 지형에서 칸 영역을 그대로 그린다 — 칸끼리 이어지는 원본과 같은 방식
func _draw_terrain(c: Vector2i, terr: String) -> void:
	var t: Texture2D = terr_baked.get(terr)
	if t == null:
		draw_rect(Rect2(c * CELL, Vector2(CELL, CELL)), Color(0.2, 0.35, 0.15))
		return
	var r := Rect2(c * CELL, Vector2(CELL, CELL))
	draw_texture_rect_region(t, r, r)

## ---------- 지형 전이: 물결 밴드 (물 제외) ----------

func _paint_bands() -> void:
	var B := 6
	for y in map.rows:
		for x in map.cols:
			var ta := _terr_at(Vector2i(x, y))
			var pa: int = TERR_PRIO.get(ta, -1)
			if pa < 0:
				continue
			if x < map.cols - 1:
				var tb := _terr_at(Vector2i(x + 1, y))
				if TERR_PRIO.has(tb) and tb != ta and tb != "water" and ta != "water":
					var pb: int = TERR_PRIO[tb]
					var hi := tb if pa < pb else ta
					var loX := x if pa < pb else x + 1
					var a_lo := pa < pb
					var tc: Texture2D = terr_baked.get(hi)
					if tc:
						_wavy_band(tc, loX * CELL + (CELL - B if a_lo else 0),
							y * CELL, B, CELL, true, not a_lo)
			if y < map.rows - 1:
				var td := _terr_at(Vector2i(x, y + 1))
				if TERR_PRIO.has(td) and td != ta and td != "water" and ta != "water":
					var pd: int = TERR_PRIO[td]
					var hi2 := td if pa < pd else ta
					var loY := y if pa < pd else y + 1
					var a_lo2 := pa < pd
					var tc3: Texture2D = terr_baked.get(hi2)
					if tc3:
						_wavy_band(tc3, x * CELL, loY * CELL + (CELL - B if a_lo2 else 0),
							CELL, B, false, not a_lo2)

## 우선순위 높은 지형 텍스처를 경계 안쪽으로 물결선으로 넣는다 — 직선 경계 방지
func _wavy_band(tb: Texture2D, px: float, py: float, w: float, h: float,
		horiz: bool, rev: bool) -> void:
	var phase := px * 0.317 + py * 0.731
	if horiz:
		for t in int(h):
			var dw := roundi(2.5 + sin(t * 0.55 + phase) * 1.7
				+ sin(t * 0.21 + phase * 1.9) * 1.6)
			if dw <= 0:
				continue
			dw = mini(dw, int(w))
			var sx := px if rev else px + w - dw
			draw_texture_rect_region(tb,
				Rect2(sx, py + t, dw, 1), Rect2(sx, py + t, dw, 1))
	else:
		for t in int(w):
			var dh := roundi(2.5 + sin(t * 0.55 + phase) * 1.7
				+ sin(t * 0.21 + phase * 1.9) * 1.6)
			if dh <= 0:
				continue
			dh = mini(dh, int(h))
			var sy := py if rev else py + h - dh
			draw_texture_rect_region(tb,
				Rect2(px + t, sy, 1, dh), Rect2(px + t, sy, 1, dh))

## ---------- 지형 전이: 물가 오토타일 ----------

## 이미지를 deg(0/90/180/270) 시계방향 회전한 새 이미지
static func _rot_image(img: Image, deg: int) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, img.get_format())
	for y in h:
		for x in w:
			var p := img.get_pixel(x, y)
			match deg:
				0: out.set_pixel(x, y, p)
				90: out.set_pixel(w - 1 - y, x, p)
				180: out.set_pixel(w - 1 - x, h - 1 - y, p)
				270: out.set_pixel(y, h - 1 - x, p)
	return out

## 볼록 모퉁이 — 엣지 타일 + 오른쪽 회전 스트립 + i 타일 대각 컷
func _make_shore_c(v: int) -> Image:
	var base: Image = shore_src.get("sh_e%d" % v)
	if base == null:
		return null
	var c := base.duplicate() as Image
	var tmp := _rot_image(base, 270)
	c.blit_rect(tmp, Rect2i(24, 0, 16, 30), Vector2i(24, 0))
	var ic: Image = shore_src.get("sh_i")
	if ic:
		c.blit_rect(ic, Rect2i(30, 30, 10, 10), Vector2i(30, 30))
	return c

func _shore_tex(kind: String, rot: int, v: int) -> Texture2D:
	var key := "%s%d_%d" % [kind, rot, v]
	if not shore_baked.has(key):
		var img: Image = null
		if kind == "c":
			img = _make_shore_c(v)
		else:
			var src: Image = shore_src.get("sh_i" if kind == "i" else "sh_e%d" % v)
			if src != null:
				img = _rot_image(src, rot)
		shore_baked[key] = ImageTexture.create_from_image(img) if img != null else null
	return shore_baked[key]

## 물가 타일의 투명한 물 자리에 전역 물결을 깐다 — 이웃 물 칸과 이어지게
func _shore_fill_water(c: Vector2i, r: Rect2) -> void:
	var wc: Texture2D = terr_baked.get("water")
	if wc == null:
		return
	var dst := Rect2(c.x * CELL + r.position.x, c.y * CELL + r.position.y, r.size.x, r.size.y)
	var src := Rect2(dst.position, dst.size)
	draw_texture_rect_region(wc, dst, src)

static func _hashf(x: int, y: int, s := 0) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1274126177) % 4294967296
	h = ((h ^ (h >> 13)) * 1274126177) % 4294967296
	h = (h ^ (h >> 16)) % 4294967296
	return h / 4294967296.0

## 물가 오토타일 — 변 단위 수위 전파. view.js paintShoreAll 이식.
func _paint_shores() -> void:
	var EX := {}
	for y in map.rows:
		for x in map.cols:
			var c := Vector2i(x, y)
			var ta := _terr_at(c)
			var near := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var n := c + Vector2i(dx, dy)
					if n.x >= 0 and n.y >= 0 and n.x < map.cols and n.y < map.rows \
							and _terr_at(n) == "water":
						near = true
			if ta != "" and ta != "water" and near:
				EX[c] = [{"l": 0, "r": 0}, {"l": 0, "r": 0}, {"l": 0, "r": 0}, {"l": 0, "r": 0}]
	var isw := func(c: Vector2i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.x < map.cols and c.y < map.rows \
			and _terr_at(c) == "water"
	var show_span := func(cell: Array, dd: int) -> Dictionary:
		var s: Dictionary = cell[dd]
		var ad = SHORE_ADJ[dd]
		var l: int = s["l"]
		var o: Dictionary = cell[ad[0][0]]
		var e: int = o["l"] if ad[0][1] == 0 else o["r"]
		if e > 0:
			l = maxi(l, SHORE_LEAK)
		var r: int = s["r"]
		o = cell[ad[1][0]]
		e = o["l"] if ad[1][1] == 0 else o["r"]
		if e > 0:
			r = maxi(r, SHORE_LEAK)
		return {"l": l, "r": r}
	for it in 4:
		for c in EX:
			var A: Array = EX[c]
			for d in 4:
				var n = c + Vector2i(SH_DX[d], SH_DY[d])
				var t = null
				if isw.call(n):
					t = {"l": 40, "r": 40}
				elif EX.has(n):
					t = show_span.call(EX[n], SH_OPP[d])
				if t:
					if t["l"] > A[d]["l"]:
						A[d]["l"] = t["l"]
					if t["r"] > A[d]["r"]:
						A[d]["r"] = t["r"]
	for c in EX:
		var C: Array = EX[c]
		var px = c.x * CELL
		var py = c.y * CELL
		var v := 1 + int(floor(_hashf(c.x, c.y) * SHORE_N))
		for d in 4:
			var s: Dictionary = C[d]
			if s["l"] <= 0 and s["r"] <= 0:
				continue
			var e := _shore_tex("e", SHORE_ROT[d], v)
			if e == null:
				continue
			var l := mini(40, s["l"])
			var r := mini(40, s["r"])
			var spans: Array
			if l + r >= 40:
				spans = [[0, 40]]
			elif l > 0 and r > 0:
				spans = [[0, l], [40 - r, 40]]
			elif l > 0:
				spans = [[0, l]]
			else:
				spans = [[40 - r, 40]]
			for sp in spans:
				var a: int = sp[0]
				var b: int = sp[1]
				var sx := 0.0
				var sy := 0.0
				var sw := 0.0
				var sh := 0.0
				match d:
					2:
						sx = a; sy = 24; sw = b - a; sh = 16
					3:
						sx = a; sy = 0; sw = b - a; sh = 16
					0:
						sx = 24; sy = a; sw = 16; sh = b - a
					_:
						sx = 0; sy = a; sw = 16; sh = b - a
				var band := Rect2(sx, sy, sw, sh)
				_shore_fill_water(c, band)
				draw_texture_rect_region(e,
					Rect2(px + sx, py + sy, sw, sh), band)
		for cn in SH_CORN:
			var eA: Dictionary = C[cn[0][0]]
			var eB: Dictionary = C[cn[1][0]]
			var rA: int = eA["l"] if cn[0][1] == 0 else eA["r"]
			var rB: int = eB["l"] if cn[1][1] == 0 else eB["r"]
			if rA <= 0 or rB <= 0:
				continue
			var im := _shore_tex("i", cn[2], 1)
			if im == null:
				continue
			_shore_fill_water(c, Rect2(cn[3], cn[4], 14, 14))
			draw_texture_rect_region(im,
				Rect2(px + cn[3], py + cn[4], 14, 14), Rect2(cn[3], cn[4], 14, 14))

## ---------- 구조물 — 칸보다 크게 그려 격자 숨김 ----------

func _feat_geom(c: Vector2i, cfg: Dictionary, w: float) -> Vector2:
	var jx: float = float(cfg["jx"]) if cfg.has("jx") else float((c.x * 31 + c.y * 17) % 5 - 2) * 1.5
	var a: String = cfg.get("a", "bottom")
	var dx: float
	if a == "span2" or a == "block2":
		dx = c.x * CELL + CELL - w / 2 + jx
	else:
		dx = c.x * CELL + (CELL - w) / 2 + jx
	var dy: float
	if a == "center":
		dy = c.y * CELL + (CELL - w) / 2
	elif a == "block2":
		dy = (c.y + 2) * CELL - w - cfg.get("l", 0)
	else:
		dy = (c.y + 1) * CELL - w - cfg.get("l", 0)
	return Vector2(dx, dy)

func _paint_feat(c: Vector2i, feat: String, rule: String) -> void:
	var key := feat
	if rule == "door" and map.door_open:
		key = "wooddoor_o"
	elif rule == "button" and c in puzzle.pressed:
		key = "woodbtn_p"
	var cfg: Dictionary = FEAT_DRAW.get(feat, {"s": 1.15, "a": "bottom"})
	var im_name: String = key if key != feat else cfg.get("im", feat)
	var t: Texture2D = tex.get(im_name)
	if t == null:
		return
	var w := CELL * float(cfg["s"])
	var p := _feat_geom(c, cfg, w)
	var flip := (c.x * 13 + c.y * 29) % 4 == 0
	if flip:
		draw_set_transform(Vector2(p.x + w / 2.0, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(-w / 2.0, p.y, w, w), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(t, Rect2(p.x, p.y, w, w), false)

## 수관 전면 — 칸 위로 넘친 부분만 엔티티 위에 다시 그린다 (canopy_node z=10)
func _draw_canopy() -> void:
	if map == null:
		return
	for y in map.rows:
		for x in map.cols:
			var c := Vector2i(x, y)
			var feat: Variant = TileDefs.tile(map.tile_at(c))["feat"]
			if feat == null:
				continue
			var cfg: Dictionary = FEAT_DRAW.get(feat, {"s": 1.15, "a": "bottom"})
			var h := CELL * float(cfg["s"])
			var over := h - CELL
			if over <= 0:
				continue
			var im_name: String = cfg.get("im", feat)
			var t: Texture2D = tex.get(im_name)
			if t == null:
				continue
			var w := h
			var p := _feat_geom(c, cfg, w)
			var src_h := t.get_height() * (over / h)
			var flip := (c.x * 13 + c.y * 29) % 4 == 0
			var src := Rect2(0, 0, t.get_width(), src_h)
			if flip:
				draw_set_transform(Vector2(p.x + w / 2.0, 0), 0.0, Vector2(-1, 1))
				draw_texture_rect_region(t, Rect2(-w / 2.0, p.y, w, over), src)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_texture_rect_region(t, Rect2(p.x, p.y, w, over), src)
