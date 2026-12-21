extends "res://mods-unpacked/der_floh-test_harness/integration_test.gd"

# The choice delay sets how long a crate item or level-up stays on screen before it is answered; at 0 each
# one is answered in the frame it shows.

const MOD_ID := "der_floh-auto_brotato"
const PLAYER := 0
const CRATES := 5
const LEVEL_UPS := 5
const DELAY_MS := 300.0
const DELAY_CRATES := 3
const DELAY_SLACK_MS := 250.0
const SHOP_WAIT_MS := 20000
const ANSWER_SIGNALS := ["item_take_button_pressed", "item_discard_button_pressed", "choose_button_pressed"]

var _shown_frame := -1
var _answered_frames := []
var _answered_at := []


func before_each():
	use_value(DebugService, "no_enemies", true)
	use_setting(MOD_ID, "auto_start_next_wave", false)
	use_setting(MOD_ID, "auto_recycle_crate_items", true)
	use_setting(MOD_ID, "auto_take_crate_items", true)
	use_setting(MOD_ID, "auto_pick_level_ups", true)
	use_setting(MOD_ID, "item_rules", {})
	use_setting(MOD_ID, "level_up_weights", {})


func test_instant_answers_one_offer_per_frame():
	use_setting(MOD_ID, "choice_delay_ms", 0.0)
	if not yield(_answer_wave_end(CRATES, LEVEL_UPS), "completed"):
		return
	if not expect_eq(_answered_frames.size(), CRATES + LEVEL_UPS, "answered offers"):
		return
	expect_eq(_answered_frames.front() - _shown_frame, 0, "frames from the screen showing to the first answer")
	expect_eq(_gaps(_answered_frames), _filled(1, CRATES + LEVEL_UPS - 1), "frames between answers")


func test_a_choice_delay_keeps_each_offer_on_screen():
	use_setting(MOD_ID, "choice_delay_ms", DELAY_MS)
	if not yield(_answer_wave_end(DELAY_CRATES, 0), "completed"):
		return
	if not expect_eq(_answered_at.size(), DELAY_CRATES, "answered crate items"):
		return
	for gap in _gaps(_answered_at):
		expect_between(gap, DELAY_MS, DELAY_MS + DELAY_SLACK_MS, "milliseconds between two answers")


func _answer_wave_end(crates: int, level_ups: int):
	if not yield(fresh_run(), "completed"):
		return false
	if crates > 0 and not yield(queue_crates(crates), "completed"):
		return false
	if level_ups > 0 and not yield(queue_level_ups(level_ups), "completed"):
		return false
	_record_answers()
	if not yield(end_wave_async(), "completed"):
		return false
	return expect(yield(await_shop(SHOP_WAIT_MS), "completed"), "the shop opened after every answer")


func _record_answers() -> void:
	_shown_frame = -1
	_answered_frames.clear()
	_answered_at.clear()
	var _shown_connected = access.upgrades_ui().connect("visibility_changed", self, "_on_visibility_changed")
	var container = access.upgrade_container(PLAYER)
	for signal_name in ANSWER_SIGNALS:
		var _connected = container.connect(signal_name, self, "_on_answered")


func _on_visibility_changed() -> void:
	if _shown_frame < 0:
		_shown_frame = Engine.get_idle_frames()


func _on_answered(_choice) -> void:
	_answered_frames.append(Engine.get_idle_frames())
	_answered_at.append(OS.get_ticks_msec())


static func _gaps(values: Array) -> Array:
	var gaps := []
	for i in range(1, values.size()):
		gaps.append(values[i] - values[i - 1])
	return gaps


static func _filled(value, count: int) -> Array:
	var values := []
	for _i in count:
		values.append(value)
	return values
