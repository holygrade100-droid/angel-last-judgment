extends SceneTree

const Session = preload("res://scripts/game/session.gd")
const SaveStore = preload("res://scripts/game/save_store.gd")
const Court = preload("res://main.tscn")
const QUESTIONS := {
	"act": "Что случилось?",
	"motive": "Почему вы так поступили?",
	"cost": "Кто пострадал?",
	"remorse": "О чём вы жалеете?"
}

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := "user://smoke-%d.json" % Time.get_ticks_usec()
	var store := SaveStore.new(path)
	var game := Session.new(store)
	_check(game.cases.size() == 30, "Thirty cases")
	var names := {}
	var replies := {}
	for entry: Dictionary in game.cases:
		names[entry["name"]] = true
		for topic: String in QUESTIONS:
			replies[entry["answers"][topic]] = true
	_check(names.size() == 30 and replies.size() == 120, "Unique souls and testimony")
	_check(not game.ask("   "), "Empty questions are ignored")
	_check(not game.rule("invalid"), "Invalid verdict is ignored")
	_check(game.ask("Какое сегодня число?") and game.clue_count() == 0, "Fallback accepts arbitrary text")
	_check(game.ask(QUESTIONS["act"]) and game.clue_count() == 1, "First clue discovered")
	_check(game.ask(QUESTIONS["act"]) and game.clue_count() == 1, "A repeated clue does not count twice")
	var restored := Session.new(store)
	_check(restored.transcript == game.transcript, "Transcript reloads from disk")
	game = restored

	for index: int in range(game.cases.size()):
		var entry := game.current_case()
		_check(entry["id"] == "%02d" % [index + 1], "Cases advance in order")
		for topic: String in QUESTIONS:
			_check(game.ask(QUESTIONS[topic]), "Question accepted")
			_check(game.transcript.back()["clue"] == topic, "Expected clue for " + QUESTIONS[topic])
		_check(game.clue_count() == Session.TOPIC_COUNT, "All clues can be discovered")
		_check(game.rule(entry["weighing"][0]), "Ruling advances the case")
		_check(game.transcript.is_empty() and game.save_error == OK, "Ruling saves and clears the transcript")
	_check(game.finished() and not game.ask("Здравствуйте"), "Finished game has no open case")
	_check(game.ending()["title"] == "Весы остаются в твоих руках", "Patient and balanced ending")
	restored = Session.new(store)
	_check(restored.finished() and restored.rulings == game.rulings, "Completed campaign reloads")
	game.restart()
	_check(Session.new(store).rulings.is_empty(), "Restart persists")
	game.ask("Что случилось?")
	game.ask("Каковы последствия?")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("incomplete")
	file.close()
	_check(Session.new(store).transcript.size() == 1, "Corrupt save recovers from backup")

	# Exercise the actual game's entry scene, text field, decision dialog and journal.
	for viewport_size: Vector2i in [Vector2i(360, 640), Vector2i(393, 852), Vector2i(480, 850)]:
		root.size = viewport_size
		var court := Court.instantiate()
		court.session = Session.new(SaveStore.new(path + ".ui"))
		root.add_child(court)
		await process_frame
		await process_frame
		_check(court.question.get_global_rect().end.x <= court.size.x, "Question field fits portrait layout")
		var case_id: String = court.session.current_case()["id"]
		court.question.text = QUESTIONS["act"]
		court.question.text_submitted.emit(court.question.text)
		_check(court.session.transcript.size() == 1, "Question UI reaches session")
		court._show_verdicts()
		_check(court.dialog.visible, "Verdict dialog opens")
		court.dialog.custom_action.emit("wait")
		_check(court.session.current_case()["id"] != case_id, "Verdict UI advances the case")
		court._show_journal()
		_check(court.dialog.visible, "Journal opens")
		court.queue_free()
		await process_frame

	for base: String in [path, path + ".ui"]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)
	print("Gameplay smoke checks passed." if failures == 0 else "%d checks failed." % failures)
	quit(0 if failures == 0 else 1)

func _check(condition: bool, context: String) -> void:
	if not condition:
		failures += 1
		push_error(context)
