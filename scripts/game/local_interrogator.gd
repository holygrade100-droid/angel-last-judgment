extends "res://scripts/game/interrogator.gd"

const TOPICS := {
	"act": ["сделал", "случил", "поступ", "что", "убил", "сделан", "ответ", "делал"],
	"motive": ["почему", "зачем", "решил", "ради", "мотив", "боял", "выбор", "хотел"],
	"cost": ["пострад", "жертв", "кого", "кому", "цена", "выжил", "последств", "погиб"],
	"remorse": ["жал", "раска", "вин", "снова", "прост", "исправ", "иначе", "сожал"]
}
const PRIORITY := ["remorse", "motive", "cost", "act"]

func answer(question: String, case_data: Dictionary, transcript: Array) -> Dictionary:
	var normalized := question.to_lower().replace("ё", "е")
	var words := Array(normalized.split(" ", false))
	var heard := {}
	for exchange: Dictionary in transcript:
		heard[exchange.get("clue", "")] = true
	for topic: String in PRIORITY:
		for stem: String in TOPICS[topic]:
			if stem.length() <= 5:
				if not words.any(func(word: String) -> bool: return word.strip_edges().begins_with(stem)):
					continue
			elif not normalized.contains(stem):
				continue
			var line: String = case_data["answers"][topic]
			if heard.has(topic):
				line = "Я уже об этом говорил. " + line
			return {"reply": line, "clue": topic}
	if normalized.contains("имя") or normalized.begins_with("кто"):
		return {"reply": "Моё имя — %s. При жизни %s." % [case_data["name"], case_data["role_sentence"]], "clue": ""}
	return {"reply": case_data["unheard"], "clue": ""}
