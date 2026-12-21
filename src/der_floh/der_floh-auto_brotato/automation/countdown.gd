extends Reference

## A countdown shown above the buttons it is about to press, which Esc cancels.

const CountdownInput := preload("res://mods-unpacked/der_floh-auto_brotato/automation/countdown_input.gd")
const FONT := "res://resources/fonts/actual/base/font_40_outline_thick.tres"
const HINT := "AUTO_BROTATO_COUNTDOWN_HINT"

var _running := false
var _remaining := 0.0
var _text_key := ""
var _labels := []
var _input: Node


## Without seconds left there is nothing to show: the next advance() is already due.
func start(seconds: float, buttons: Array, input_owner: Node, text_key: String) -> void:
	stop()
	_running = true
	_remaining = seconds
	_text_key = text_key
	if seconds <= 0.0:
		return
	for button in buttons:
		_add_label(button)
	_input = CountdownInput.new()
	input_owner.add_child(_input)
	_show_remaining()


func stop() -> void:
	_running = false
	for label in _labels:
		if is_instance_valid(label):
			label.queue_free()
	_labels.clear()
	if is_instance_valid(_input):
		_input.queue_free()
	_input = null


func is_running() -> bool:
	return _running


func remaining_seconds() -> float:
	return _remaining


func was_cancelled() -> bool:
	return is_instance_valid(_input) and _input.cancelled


## Counts down; true once the time is up.
func advance(delta: float) -> bool:
	_set_passthrough(false)
	if _remaining <= 0.0:
		return true
	_remaining = max(0.0, _remaining - delta)
	_show_remaining()
	return false


## Keeps the time while something else waits for the player, and lets Esc through to it.
func hold(text: String) -> void:
	_set_passthrough(true)
	_show(text)


func _set_passthrough(passthrough: bool) -> void:
	if is_instance_valid(_input):
		_input.passthrough = passthrough


func _show_remaining() -> void:
	_show(tr(_text_key) % int(ceil(_remaining)))


func _show(text: String) -> void:
	for label in _labels:
		if is_instance_valid(label):
			label.text = "%s\n%s" % [text, tr(HINT)]


func _add_label(button: BaseButton) -> void:
	var box = button.get_parent()
	if not box is BoxContainer:
		return
	var label := Label.new()
	label.align = Label.ALIGN_CENTER
	if ResourceLoader.exists(FONT):
		label.add_font_override("font", load(FONT))
	box.add_child(label)
	box.move_child(label, button.get_index())
	_labels.append(label)
