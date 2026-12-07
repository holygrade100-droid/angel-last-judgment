extends Control

const Session = preload("res://scripts/game/session.gd")
const SoulPortrait = preload("res://scripts/ui/soul_portrait.gd")
const BACKGROUND := Color("#101010")
const PANEL := Color("#191919")
const BORDER := Color("#444444")
const TEXT := Color("#f2f2f2")
const SECONDARY := Color("#b8b8b8")
const CHAPTERS := ["Порог", "Показания", "Суд над судьёй"]
const OPENINGS := [
	"Ты принимаешь печать последнего суда. Перед тобой тридцать душ. Выслушай каждую и реши, куда она уйдёт.",
	"Архив открывается. Ошибки, о которых говорят души, повторяются в показаниях следующих.",
	"На обороте списка обнаруживается ещё одна запись. Почерк похож на твой."
]

var session := Session.new()
var margins: MarginContainer
var column: VBoxContainer
var scroll: ScrollContainer
var body: VBoxContainer
var question: LineEdit
var footer: VBoxContainer
var dialogue_hint: Label
var clue_summary: Label
var status: Label
var journal_button: Button
var dialog: ConfirmationDialog
var keyboard_height := 0

func _ready() -> void:
	theme = _court_theme()
	_build_shell()
	_show_case()
	get_viewport().size_changed.connect(_update_insets)
	_update_insets()

func _process(_delta: float) -> void:
	if OS.get_name() != "Android":
		return
	var height := DisplayServer.virtual_keyboard_get_height()
	if height != keyboard_height:
		keyboard_height = height
		_update_insets()

func _update_insets() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var horizontal := 0
	var top := 0
	var bottom := 0
	if OS.get_name() == "Android" and safe.has_area():
		var window_size := Vector2(get_window().size)
		if window_size.x > 0.0 and window_size.y > 0.0:
			var ratio := size / window_size
			horizontal = ceili(maxi(safe.position.x, int(window_size.x) - safe.end.x) * ratio.x)
			top = ceili(safe.position.y * ratio.y)
			bottom = ceili(maxi(keyboard_height, int(window_size.y) - safe.end.y) * ratio.y)
	margins.add_theme_constant_override("margin_left", 22 + horizontal)
	margins.add_theme_constant_override("margin_right", 22 + horizontal)
	margins.add_theme_constant_override("margin_top", 16 + top)
	margins.add_theme_constant_override("margin_bottom", 12 + bottom)

func _build_shell() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	margins = MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margins)
	column = _stack(margins, 13)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	column.add_child(header)
	var identity := _stack(header, 1)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(identity, "АНГЕЛ", 24)
	_label(identity, "ПОСЛЕДНИЙ СУД", 14, SECONDARY)
	journal_button = _button(header, "Журнал", _show_journal)
	column.add_child(HSeparator.new())

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	body = _stack(scroll, 12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer = _stack(column, 7)
	footer.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	footer.add_child(row)
	question = LineEdit.new()
	question.placeholder_text = "Задайте вопрос душе"
	question.max_length = Session.MAX_QUESTION
	question.clear_button_enabled = true
	question.custom_minimum_size.y = 50
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(question)
	question.text_submitted.connect(_submit_question)
	_button(row, "Спросить", func() -> void: _submit_question(question.text), true)
	_button(footer, "Вынести решение", _show_verdicts)
	status = _label(column, "", 15, SECONDARY)
	status.hide()

func _show_case() -> void:
	_clear_body()
	dialogue_hint = null
	scroll.scroll_vertical = 0
	footer.visible = not session.finished()
	_show_save_status()
	if session.finished():
		var ending := session.ending()
		_label(body, "СУД ЗАВЕРШЁН", 16, SECONDARY)
		_label(body, ending["title"], 38)
		_label(body, ending["body"], 22)
		_label(body, "Рассмотрено дел: %d" % session.rulings.size(), 17, SECONDARY)
		_button(body, "Открыть журнал", _show_journal, true)
		_button(body, "Начать заново", _confirm_restart)
		return

	var entry := session.current_case()
	var index := session.rulings.size()
	var chapter := floori(index / 10.0)
	var chapter_row := HBoxContainer.new()
	body.add_child(chapter_row)
	var chapter_label := _label(chapter_row, CHAPTERS[chapter], 16, SECONDARY)
	chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var progress := _label(chapter_row, "Дело %02d из %d" % [index + 1, session.cases.size()], 16, SECONDARY)
	progress.autowrap_mode = TextServer.AUTOWRAP_OFF
	var line := ProgressBar.new()
	line.max_value = session.cases.size()
	line.value = index
	line.show_percentage = false
	line.custom_minimum_size.y = 3
	body.add_child(line)
	if index % 10 == 0:
		_label(body, OPENINGS[chapter], 17, SECONDARY)

	var card := _inset_panel(body, 15)
	var portrait := SoulPortrait.new()
	portrait.soul_seed = int(entry["id"])
	portrait.custom_minimum_size.y = 112
	card.add_child(portrait)
	_label(card, entry["name"], 34)
	_label(card, entry["role"] + " · " + entry["title"], 17, SECONDARY)
	_label(card, entry["intro"], 19)
	var testimony := HBoxContainer.new()
	body.add_child(testimony)
	var heading := _label(testimony, "Допрос", 23)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clue_summary = _label(testimony, "", 15, SECONDARY)
	_update_clues()
	if session.transcript.is_empty():
		dialogue_hint = _label(body, "Можно спросить о поступке, мотивах, последствиях и сожалении.", 17, SECONDARY)
	for exchange: Dictionary in session.transcript:
		_show_exchange(exchange)
	if not session.transcript.is_empty():
		_scroll_to_latest()

func _show_exchange(exchange: Dictionary) -> void:
	var card := _inset_panel(body, 12)
	_label(card, "Вы · " + exchange["question"], 17, SECONDARY)
	_label(card, exchange["reply"], 20)

func _submit_question(raw_question: String) -> void:
	if not session.ask(raw_question):
		return
	question.clear()
	question.release_focus()
	if is_instance_valid(dialogue_hint):
		dialogue_hint.queue_free()
		dialogue_hint = null
	_show_exchange(session.transcript.back())
	_update_clues()
	_show_save_status()
	_scroll_to_latest()

func _update_clues() -> void:
	clue_summary.text = "Выяснено %d из %d" % [session.clue_count(), Session.TOPIC_COUNT]

func _scroll_to_latest() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func _show_save_status() -> void:
	status.text = "Не удалось сохранить прогресс."
	status.visible = session.save_error != OK

func _show_verdicts() -> void:
	question.release_focus()
	var box := _new_dialog("Решение по делу")
	box.dialog_text = "Куда отправится душа? Выяснено %d из %d обстоятельств." % [session.clue_count(), Session.TOPIC_COUNT]
	box.get_ok_button().hide()
	box.get_cancel_button().text = "К допросу"
	for verdict: String in Session.VERDICTS:
		box.add_button(Session.VERDICTS[verdict], true, verdict)
	box.custom_action.connect(func(verdict: String) -> void:
		if session.rule(verdict):
			box.hide()
			question.clear()
			_show_case()
	)
	_open_dialog(box, 420, 200)

func _show_journal() -> void:
	question.release_focus()
	var box := _new_dialog("Журнал суда")
	box.ok_button_text = "Закрыть"
	box.get_cancel_button().hide()
	var journal := ScrollContainer.new()
	journal.custom_minimum_size.y = minf(size.y * 0.54, 410)
	journal.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(journal)
	var entries := _stack(journal, 10)
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if session.rulings.is_empty():
		_label(entries, "Решений пока нет.", 19, SECONDARY)
	for index: int in range(session.rulings.size() - 1, -1, -1):
		var decision: Dictionary = session.rulings[index]
		var entry: Dictionary = session.cases[index]
		var card := _inset_panel(entries, 12)
		_label(card, entry["name"], 19)
		_label(card, "%s · Выяснено %d из %d" % [Session.VERDICTS[decision["verdict"]], decision["clues"], Session.TOPIC_COUNT], 16, SECONDARY)
	_open_dialog(box, 420, 250)

func _confirm_restart() -> void:
	var box := _new_dialog("Начать новый суд")
	box.dialog_text = "Текущий журнал и решения будут удалены."
	box.ok_button_text = "Начать заново"
	box.get_cancel_button().text = "Отмена"
	box.confirmed.connect(func() -> void:
		session.restart()
		_show_case()
	)
	_open_dialog(box, 400, 180)

func _new_dialog(title_text: String) -> ConfirmationDialog:
	if is_instance_valid(dialog):
		dialog.queue_free()
	dialog = ConfirmationDialog.new()
	dialog.title = title_text
	dialog.theme = theme
	add_child(dialog)
	return dialog

func _open_dialog(box: ConfirmationDialog, width: int, height: int) -> void:
	box.popup_centered(Vector2i(mini(width, int(size.x) - 26), height))

func _clear_body() -> void:
	for item: Node in body.get_children():
		body.remove_child(item)
		item.queue_free()

func _stack(parent: Node, spacing: int) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", spacing)
	parent.add_child(stack)
	return stack

func _inset_panel(parent: Node, padding: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL, BORDER, padding))
	parent.add_child(panel)
	return _stack(panel, 6)

func _label(parent: Node, value: String, font_size: int, shade := TEXT) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", shade)
	parent.add_child(label)
	return label

func _button(parent: Node, title_text: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = title_text
	button.custom_minimum_size.y = 49
	if primary:
		button.add_theme_stylebox_override("normal", _style(TEXT, TEXT, 11))
		button.add_theme_stylebox_override("hover", _style(Color("#d0d0d0"), TEXT, 11))
		button.add_theme_stylebox_override("pressed", _style(Color("#acacac"), TEXT, 11))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, BACKGROUND)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _court_theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 17
	result.set_stylebox("normal", "Button", _style(PANEL, BORDER, 11))
	result.set_stylebox("hover", "Button", _style(Color("#2b2b2b"), SECONDARY, 11))
	result.set_stylebox("pressed", "Button", _style(Color("#393939"), SECONDARY, 11))
	var focus := _style(Color.TRANSPARENT, TEXT, 0)
	focus.draw_center = false
	result.set_stylebox("focus", "Button", focus)
	result.set_stylebox("normal", "LineEdit", _style(PANEL, BORDER, 9))
	result.set_stylebox("focus", "LineEdit", focus)
	result.set_color("font_placeholder_color", "LineEdit", SECONDARY)
	result.set_stylebox("background", "ProgressBar", _style(BORDER, BORDER, 0))
	result.set_stylebox("fill", "ProgressBar", _style(TEXT, TEXT, 0))
	return result

func _style(fill: Color, outline: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style
