extends Reference

## Presses Continue on Mutation Tracker's Mutations window, which holds the wave scene back from the shop, after
## the same countdown as the shop's Go button. The window before the end of the run is left to the player.

const GameAccess := preload("res://mods-unpacked/der_floh-auto_brotato/core/game_access.gd")
const Settings := preload("res://mods-unpacked/der_floh-auto_brotato/core/settings.gd")
const Rules := preload("res://mods-unpacked/der_floh-auto_brotato/core/rules.gd")
const Countdown := preload("res://mods-unpacked/der_floh-auto_brotato/automation/countdown.gd")
const COUNTDOWN_TEXT := "AUTO_BROTATO_CONTINUE_COUNTDOWN"

var _settings: Node
var _countdown := Countdown.new()
var _scene: Node
var _window: Control
var _window_id := 0
var _cancelled := false


func _init(settings: Node) -> void:
	_settings = settings


## A window seen for the first time is answered on a later call at the earliest, never in the frame it opened.
func tick(scene: Node, delta: float, paused: bool) -> void:
	var window := GameAccess.mutation_window(scene)
	var window_id: int = window.get_instance_id() if window != null else 0
	if window_id != _window_id:
		_on_window_changed(scene, window, window_id)
		return
	if window == null or paused or not _countdown.is_running():
		return
	if _countdown.was_cancelled():
		_cancelled = true
		_countdown.stop()
		return
	if _countdown.advance(delta):
		_countdown.stop()
		var button := GameAccess.mutation_continue_button(window)
		if button != null:
			button.emit_signal("pressed")


func on_settings_changed() -> void:
	if not is_instance_valid(_window) or _cancelled:
		return
	if not _countdown.is_running():
		_start_if_wanted()
	elif not _settings.get_value(Settings.AUTO_NEXT_WAVE):
		_countdown.stop()


func is_counting() -> bool:
	return _countdown.is_running()


func remaining_seconds() -> float:
	return _countdown.remaining_seconds()


func _on_window_changed(scene: Node, window: Control, window_id: int) -> void:
	_countdown.stop()
	_scene = scene
	_window = window
	_window_id = window_id
	_cancelled = false
	if window != null:
		_start_if_wanted()


func _start_if_wanted() -> void:
	var button := GameAccess.mutation_continue_button(_window)
	if button != null and _should_continue():
		_countdown.start(float(_settings.get_value(Settings.NEXT_WAVE_DELAY)), [button], _window, COUNTDOWN_TEXT)


func _should_continue() -> bool:
	if not _settings.get_value(Settings.AUTO_NEXT_WAVE) or not is_instance_valid(_scene) or GameAccess.is_run_over(_scene):
		return false
	return Rules.is_within_wave_limit(RunData.get_next_wave(), int(_settings.get_value(Settings.NEXT_WAVE_LIMIT)))
