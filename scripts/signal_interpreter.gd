class_name SignalInterpreter
## 이모티콘 조합 → 의도(intent) 해석 모듈.
## 해석 로직을 게임 로직과 분리 — 추후 소형 언어모델이 같은 입출력을 대체할 수 있게
## 순수 데이터(Dictionary)만 주고받는다.

## 이모티콘 레지스트리 — icon 은 assets/emote/<id>.png
const EMOTICONS := {
	"look":     {"glyph": "👀", "role": "verb", "label": "살펴봐"},
	"move":     {"glyph": "🐾", "role": "verb", "label": "가봐"},
	"box":      {"glyph": "📦", "role": "obj",  "label": "상자"},
	"push":     {"glyph": "💪", "role": "verb", "label": "밀어봐"},
	"together": {"glyph": "🤝", "role": "verb", "label": "같이"},
	"heart":    {"glyph": "❤️", "role": "verb", "label": "이리로"},
	"door":     {"glyph": "🚪", "role": "obj",  "label": "문/출구"},
}
const ORDER := ["look", "move", "box", "push", "together", "heart", "door"]
const MAX_COMBO := 3

## 조합 해석 결과 intent 종류
## explore: 주변 흥미 오브젝트로 이동 / push_box: 상자 밀기 / follow: 플레이어 따라가기
## approach: 플레이어 곁으로 / observe: 주변 관찰 보고 / go_door: 문 쪽으로 / confused: 이해 못함
static func interpret(combo: Array) -> Dictionary:
	var has := func(id): return combo.has(id)
	if combo.is_empty():
		return {"kind": "confused"}
	if has.call("box") and has.call("push"):
		return {"kind": "push_box", "desc": "상자를 밀어 봐"}
	if has.call("door") and has.call("push"):
		return {"kind": "push_box", "desc": "뭔가 밀어 봐"}  # 문을 밀라는 신호도 밀기로 해석
	if has.call("box") and has.call("move"):
		return {"kind": "go_box", "desc": "상자 쪽으로 가 봐"}
	if has.call("door"):
		return {"kind": "go_door", "desc": "문 쪽으로 가 봐"}
	if has.call("box"):
		return {"kind": "go_box", "desc": "상자가 궁금해"}
	if has.call("push"):
		return {"kind": "push_box", "desc": "밀 수 있으면 밀어 봐"}
	if has.call("together"):
		return {"kind": "follow", "desc": "같이 가자"}
	if has.call("heart"):
		return {"kind": "approach", "desc": "이리 와"}
	if has.call("look"):
		return {"kind": "observe", "desc": "주변을 살펴 봐"}
	if has.call("move"):
		return {"kind": "explore", "desc": "가 봐"}
	return {"kind": "confused"}
