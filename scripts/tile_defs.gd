class_name TileDefs
## 타일 문자 → 지형/구조물/규칙 매핑.
## cat-stealth의 FOREST_TILES/LAYER_FEAT 에 대응 — 같은 스프라이트 이름을 재사용한다.
## rule: decor=통행, solid=벽·장애물, water=못 지나가지만 시선 통과,
##       button=버튼(누르면 문 열림), door=문, exit=출구

const TERR_TEX := {
	"grass": "res://assets/tiles/tg_grass.png",
	"dirt": "res://assets/tiles/tg_dirt.png",
	"floor": "res://assets/tiles/tg_floor.png",
	"water": "res://assets/tiles/tg_water.png",
}

const TILES := {
	"#": {"terr": "floor", "feat": "ob_pine", "rule": "solid", "name": "침엽수"},
	"t": {"terr": "floor", "feat": "ob_tree", "rule": "solid", "name": "나무"},
	"T": {"terr": "floor", "feat": "ob_tree_big", "rule": "solid", "name": "큰나무"},
	"s": {"terr": "floor", "feat": "ob_stump", "rule": "solid", "name": "그루터기"},
	"r": {"terr": "floor", "feat": "ob_rock", "rule": "solid", "name": "바위"},
	"b": {"terr": "floor", "feat": "ob_bush", "rule": "solid", "name": "덤불"},
	".": {"terr": "floor", "feat": null, "rule": "decor", "name": "숲바닥"},
	"f": {"terr": "floor", "feat": null, "rule": "decor", "name": "숲바닥"},
	"d": {"terr": "dirt", "feat": null, "rule": "decor", "name": "흙길"},
	"~": {"terr": "water", "feat": null, "rule": "water", "name": "물"},
	"*": {"terr": "floor", "feat": "ob_flower_p", "rule": "decor", "name": "보라꽃"},
	"w": {"terr": "floor", "feat": "ob_flower_w", "rule": "decor", "name": "흰꽃"},
	"h": {"terr": "floor", "feat": "ob_shroom", "rule": "decor", "name": "버섯"},
	"n": {"terr": "floor", "feat": "ob_fern", "rule": "decor", "name": "고사리"},
	"u": {"terr": "floor", "feat": "ob_scrub", "rule": "solid", "name": "수풀"},
	"B": {"terr": "floor", "feat": "woodbtn", "rule": "button", "name": "나무 버튼"},
	"D": {"terr": "floor", "feat": "wooddoor", "rule": "door", "name": "나무 문"},
	"E": {"terr": "floor", "feat": "exitlog", "rule": "exit", "name": "출구"},
	"c": {"terr": "floor", "feat": "ob_tower", "rule": "decor", "name": "캣타워"},
}

## 구조물 스프라이트 경로 (tiles/<feat>.png). feat 가 null 이면 지형만 그린다.
static func feat_texture_path(feat: String) -> String:
	return "res://assets/tiles/%s.png" % feat

static func tile(ch: String) -> Dictionary:
	return TILES.get(ch, TILES["."])

static func rule(ch: String) -> String:
	return tile(ch)["rule"]
