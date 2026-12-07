extends RefCounted

const Interrogator = preload("res://scripts/game/interrogator.gd")
const LocalInterrogator = preload("res://scripts/game/local_interrogator.gd")
const SaveStore = preload("res://scripts/game/save_store.gd")
const VERDICTS := {"light": "Рай", "wait": "Чистилище", "dark": "Ад"}
const MAX_QUESTION := 280
const TOPIC_COUNT := 4

var cases: Array
var transcript: Array = []
var rulings: Array = []
var store: SaveStore
var provider: Interrogator
var save_error := OK

func _init(save_store: SaveStore = null, interrogator: Interrogator = null) -> void:
	store = save_store if save_store != null else SaveStore.new()
	provider = interrogator if interrogator != null else LocalInterrogator.new()
	cases = JSON.parse_string(FileAccess.get_file_as_string("res://content/souls.json"))
	_restore()

func current_case() -> Dictionary:
	return {} if finished() else cases[rulings.size()]

func finished() -> bool:
	return rulings.size() == cases.size()

func clue_count() -> int:
	var clues := {}
	for exchange: Dictionary in transcript:
		if not exchange["clue"].is_empty():
			clues[exchange["clue"]] = true
	return clues.size()

func ask(raw_question: String) -> bool:
	var question := raw_question.strip_edges().left(MAX_QUESTION)
	if finished() or question.is_empty():
		return false
	var answer := provider.answer(question, current_case(), transcript)
	transcript.append({"question": question, "reply": answer["reply"], "clue": answer["clue"]})
	_save()
	return true

func rule(verdict: String) -> bool:
	if finished() or not VERDICTS.has(verdict):
		return false
	rulings.append({
		"id": current_case()["id"],
		"verdict": verdict,
		"clues": clue_count(),
		"aligned": current_case()["weighing"].has(verdict)
	})
	transcript.clear()
	_save()
	return true

func ending() -> Dictionary:
	var aligned := 0
	var heard := 0
	for decision: Dictionary in rulings:
		aligned += int(decision["aligned"])
		heard += int(decision["clues"])
	if aligned >= 22 and heard >= 60:
		return {"title": "Весы остаются в твоих руках", "body": "Последняя душа ушла, а зал не опустел. В тишине ты различаешь голоса всех, кого выслушал. Суд будет продолжаться при тебе."}
	if heard < 40:
		return {"title": "Пустой зал", "body": "Печати лежат на столе. За ними почти не слышно голосов. В тишине тебе предстоит ответить на один вопрос: кого именно ты судил?"}
	return {"title": "Апелляция", "body": "Над дверью появляется новый список. В нём имена тех, чьи решения ещё можно пересмотреть. Первым стоит твоё."}

func restart() -> void:
	rulings.clear()
	transcript.clear()
	_save()

func _save() -> void:
	save_error = store.save_game({"schema": 1, "rulings": rulings, "transcript": transcript})

func _restore() -> void:
	var state := store.load_game()
	var saved_rulings: Variant = state.get("rulings", [])
	if saved_rulings is Array:
		for entry: Variant in saved_rulings:
			if rulings.size() >= cases.size() or not entry is Dictionary:
				break
			if entry.get("id") != current_case()["id"] or not VERDICTS.has(entry.get("verdict")):
				break
			var count: Variant = entry.get("clues", 0)
			if not count is float and not count is int:
				break
			rulings.append({
				"id": entry["id"],
				"verdict": entry["verdict"],
				"clues": clampi(int(count), 0, TOPIC_COUNT),
				"aligned": current_case()["weighing"].has(entry["verdict"])
			})
	var saved_transcript: Variant = state.get("transcript", [])
	if not finished() and saved_rulings is Array and rulings.size() == saved_rulings.size() and saved_transcript is Array:
		for entry: Variant in saved_transcript:
			if entry is Dictionary and entry.get("question") is String and entry.get("reply") is String:
				var clue: Variant = entry.get("clue", "")
				if clue in ["act", "motive", "cost", "remorse", ""]:
					transcript.append({"question": entry["question"], "reply": entry["reply"], "clue": clue})
