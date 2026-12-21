extends Reference

## Starts the next wave from the shop by pressing every player's Go button, after an optional countdown that
## Esc cancels for this shop.

const GameAccess := preload("res://mods-unpacked/der_floh-auto_brotato/core/game_access.gd")
const Settings := preload("res://mods-unpacked/der_floh-auto_brotato/core/settings.gd")
const Rules := preload("res://mods-unpacked/der_floh-auto_brotato/core/rules.gd")
const Countdown := preload("res://mods-unpacked/der_floh-auto_brotato/automation/countdown.gd")
const COUNTDOWN_TEXT := "AUTO_BROTATO_COUNTDOWN"
const WAIT_TEXT := "AUTO_BROTATO_COUNTDOWN_WAIT"

var _settings: Node
var _countdown := Countdown.new()
var _shop: Node
var _resumed := false
var _cancelled := false


func _init(settings: Node) -> void:
	_settings = settings


func on_shop_entered(shop: Node, resumed: bool) -> void:
	_countdown.stop()
	_shop = shop
	_resumed = resumed
	_cancelled = false
	_start_if_wanted()


func on_shop_left() -> void:
	_countdown.stop()
	_shop = null


func on_settings_changed() -> void:
	if not is_instance_valid(_shop) or _cancelled:
		return
	if not _countdown.is_running():
		_start_if_wanted()
	elif not _settings.get_value(Settings.AUTO_NEXT_WAVE):
		_countdown.stop()


func tick(delta: float, paused: bool) -> void:
	if not _countdown.is_running() or not is_instance_valid(_shop) or paused:
		return
	if _countdown.was_cancelled():
		_cancelled = true
		_countdown.stop()
		return
	if GameAccess.is_shop_blocked(_shop):
		_countdown.hold(tr(WAIT_TEXT))
		return
	if _countdown.advance(delta):
		_press_go_buttons()
		_countdown.stop()


func is_counting() -> bool:
	return _countdown.is_running()


func remaining_seconds() -> float:
	return _countdown.remaining_seconds()


func _start_if_wanted() -> void:
	if _should_start():
		_countdown.start(float(_settings.get_value(Settings.NEXT_WAVE_DELAY)), _go_buttons(), _shop, COUNTDOWN_TEXT)


func _should_start() -> bool:
	if _resumed or not _settings.get_value(Settings.AUTO_NEXT_WAVE):
		return false
	# Pressing Go in the shop that offers endless mode would silently decide against it.
	if RunData.should_show_endless_button():
		return false
	return Rules.is_within_wave_limit(RunData.get_next_wave(), int(_settings.get_value(Settings.NEXT_WAVE_LIMIT)))


func _go_buttons() -> Array:
	var buttons := []
	for player_index in GameAccess.player_count():
		var button := GameAccess.go_button(_shop, player_index)
		if button != null:
			buttons.append(button)
	return buttons


func _press_go_buttons() -> void:
	for player_index in GameAccess.player_count():
		if GameAccess.is_player_ready(_shop, player_index):
			continue
		var button := GameAccess.go_button(_shop, player_index)
		if button == null:
			continue
		if RunData.is_coop_run:
			FocusEmulatorSignal.emit(button, "pressed", player_index)
		else:
			button.emit_signal("pressed")
