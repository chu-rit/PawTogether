class_name AIProvider
extends RefCounted
## AI 판단 인터페이스 — 향후 온디바이스 LLM(SmolLM2·Gemma)으로 교체 가능한 추상층.
## 입력: 고양이 상태 + 주변 인식 + 월드 스냅샷(순수 Dictionary)
## 출력: 행동(action) Dictionary — 게임 엔진이 검증·실행한다.
##   {"type": "move",  "dir": 0..3}
##   {"type": "push",  "dir": 0..3}
##   {"type": "face",  "dir": 0..3}
##   {"type": "wait"}
##   {"type": "emote", "icons": [String]}
## 판단(여기)과 실행(게임 로직)은 엄격히 분리한다.

func decide(_perception: Dictionary) -> Dictionary:
	push_error("AIProvider.decide() not implemented")
	return {"type": "wait"}

## 월드 스냅샷 빌더 — provider 가 게임 객체를 직접 참조하지 않게 하는 직렬화 경계.
static func build_perception(cat: Dictionary, world: Dictionary) -> Dictionary:
	return {
		"cat": cat.duplicate(true),
		"world": world.duplicate(true),
	}
