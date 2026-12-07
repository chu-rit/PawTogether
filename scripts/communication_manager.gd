class_name CommunicationManager
extends RefCounted
## 이모티콘 의사소통 — 고양이 선택, 신호 조합, 전달.
## 해석 자체는 SignalInterpreter 에 위임한다.

signal signal_sent(cat, combo, intent)
signal selection_changed(cat)

var selected_cat: Cat = null
var combo: Array = []          # 선택된 이모티콘 id 순서

func select(cat: Cat) -> void:
	if selected_cat == cat:
		return
	if selected_cat:
		selected_cat.selected = false
	selected_cat = cat
	if cat:
		cat.selected = true
	selection_changed.emit(cat)

func clear_selection() -> void:
	select(null)

func add_emote(id: String) -> bool:
	if not SignalInterpreter.EMOTICONS.has(id):
		return false
	if combo.size() >= SignalInterpreter.MAX_COMBO:
		combo.pop_front()
	combo.append(id)
	return true

func clear_combo() -> void:
	combo.clear()

## 선택된 AI 고양이에게 조합을 전달한다. (플레이어 고양이에는 전달 불가)
func send() -> Dictionary:
	if selected_cat == null or selected_cat.is_player or combo.is_empty():
		return {}
	var intent := SignalInterpreter.interpret(combo)
	selected_cat.signal_log.append({"combo": combo.duplicate(), "intent": intent})
	signal_sent.emit(selected_cat, combo.duplicate(), intent)
	clear_combo()
	return intent
