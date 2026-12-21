extends "res://mods-unpacked/der_floh-test_harness/integration_test.gd"

# Mutation Tracker's Mutations window holds the wave scene back from the shop after a wave in which something
# mutated. Start the next wave presses its Continue after the same countdown as the shop's Go button.

const MOD_ID := "der_floh-auto_brotato"
const MUTATION_TRACKER := "P0LP0T-MutationTracker"
const PRIMAL_DREAD := "primal_dread"
const WINDOW_SCRIPT := "res://mods-unpacked/P0LP0T-MutationTracker/ui/mutation_summary.gd"
const MUTATED_ITEM := "item_helmet"
const SHORT_DELAY := 1.0
const LONG_DELAY := 3.0
const HALF := 0.5
const LEFT_ALONE_MS := 1500
const WAIT_MS := 20000
const SECOND_WAVE := 2
const PLAYER := 0
const COUNTDOWN_START := "Continuing in"


func before_each():
	use_value(DebugService, "no_enemies", true)
	use_setting(MOD_ID, "auto_start_next_wave", false)
	use_setting(MOD_ID, "next_wave_delay", 0.0)
	use_setting(MOD_ID, "next_wave_limit", 0.0)


func test_without_delay_the_window_is_continued_at_once():
	if not _can_run():
		return
	if not yield(_mutated_wave(), "completed"):
		return
	use_setting(MOD_ID, "auto_start_next_wave", true)
	if yield(_window_after_the_wave(), "completed") == null:
		return
	expect(yield(access.wait_until(self, "_is_in_wave", WAIT_MS, [SECOND_WAVE]), "completed"), "the next wave started")


func test_the_window_is_continued_when_the_countdown_runs_out():
	if not _can_run():
		return
	if not yield(_mutated_wave(), "completed"):
		return
	use_setting(MOD_ID, "next_wave_delay", SHORT_DELAY)
	use_setting(MOD_ID, "auto_start_next_wave", true)
	var window = yield(_window_after_the_wave(), "completed")
	if window == null:
		return
	yield(tree.create_timer(SHORT_DELAY * HALF), "timeout")
	expect(_is_open(window), "the window is open halfway through the countdown")
	expect(_countdown_text(window).begins_with(COUNTDOWN_START), "the text above Continue: '%s'" % _countdown_text(window))
	expect(yield(access.wait_until(self, "_is_in_wave", WAIT_MS, [SECOND_WAVE]), "completed"), "the next wave started")


func test_esc_keeps_the_window_open():
	if not _can_run():
		return
	if not yield(_mutated_wave(), "completed"):
		return
	use_setting(MOD_ID, "next_wave_delay", LONG_DELAY)
	use_setting(MOD_ID, "auto_start_next_wave", true)
	var window = yield(_window_after_the_wave(), "completed")
	if window == null:
		return
	yield(frames(2), "completed")
	expect(_automator().is_counting(), "the countdown runs")
	yield(press_key(KEY_ESCAPE), "completed")
	expect(not _automator().is_counting(), "Esc stopped the countdown")
	yield(tree.create_timer(LONG_DELAY + HALF), "timeout")
	expect(_is_open(window), "the window is still open after the delay")
	yield(_continue_by_hand(window), "completed")


func test_switched_off_leaves_the_window_to_the_player():
	if not _can_run():
		return
	if not yield(_mutated_wave(), "completed"):
		return
	yield(_expect_window_left_alone(), "completed")


func test_the_wave_limit_leaves_the_window_to_the_player():
	if not _can_run():
		return
	if not yield(_mutated_wave(), "completed"):
		return
	use_setting(MOD_ID, "next_wave_limit", float(RunData.current_wave))
	use_setting(MOD_ID, "auto_start_next_wave", true)
	yield(_expect_window_left_alone(), "completed")


func test_the_window_before_the_end_of_the_run_is_left_alone():
	if not _can_run():
		return
	if not yield(_mutated_wave(), "completed"):
		return
	use_value(RunData, "current_wave", RunData.nb_of_waves)
	use_setting(MOD_ID, "auto_start_next_wave", true)
	var window = yield(_window_after_the_wave(), "completed")
	if window == null:
		return
	yield(tree.create_timer(LEFT_ALONE_MS / 1000.0), "timeout")
	expect(_is_open(window), "the window before the end of the run waits for the player")
	_press_continue(window)
	expect(yield(access.wait_until(self, "_has_left_the_wave", WAIT_MS), "completed"), "Continue by hand ended the run")


func _can_run() -> bool:
	if not require_mods([MUTATION_TRACKER]):
		return false
	var active_updates = ProgressData.active_update_data
	if not PRIMAL_DREAD in active_updates:
		skip("needs Primal Dread")
		return false
	return true


## A new run whose wave already had a mutation, so Mutation Tracker shows its window when the wave ends.
func _mutated_wave():
	if not yield(fresh_run(), "completed"):
		return false
	if not yield(give_item(MUTATED_ITEM), "completed"):
		return false
	var candidates: Array = RunData.players_data[PLAYER].get_list_of_items_that_can_get_mutated()
	if not expect(not candidates.empty(), "the player has an item that can mutate"):
		return false
	var _mutated = RunData.mutate_item(candidates[0], PLAYER)
	var tracker = tree.root.get_node_or_null("ModLoader/" + MUTATION_TRACKER)
	return expect(tracker != null and not tracker.mutation_events.empty(), "Mutation Tracker recorded the mutation")


func _window_after_the_wave():
	if not yield(end_wave_async(), "completed"):
		return null
	var shown = yield(access.wait_until(self, "_has_window", WAIT_MS), "completed")
	if not expect(shown, "the Mutations window showed"):
		return null
	return _window()


func _expect_window_left_alone():
	var window = yield(_window_after_the_wave(), "completed")
	if window == null:
		return
	yield(tree.create_timer(LEFT_ALONE_MS / 1000.0), "timeout")
	expect(_is_open(window), "the window waits for the player")
	expect(not _automator().is_counting(), "no countdown runs")
	yield(_continue_by_hand(window), "completed")


func _continue_by_hand(window):
	_press_continue(window)
	expect(yield(await_shop(), "completed"), "Continue by hand opened the shop")


func _window():
	var wave_scene = wave()
	if wave_scene == null:
		return null
	for layer in wave_scene.get_children():
		if not layer is CanvasLayer:
			continue
		for child in layer.get_children():
			var script = child.get_script()
			if script != null and script.resource_path == WINDOW_SCRIPT and not child._closed:
				return child
	return null


func _has_window() -> bool:
	return _window() != null


func _is_in_wave(number: int) -> bool:
	return wave() != null and RunData.current_wave == number


func _has_left_the_wave() -> bool:
	return wave() == null


func _automator():
	return mod(MOD_ID).mutation_window_automator()


static func _is_open(window) -> bool:
	return is_instance_valid(window) and window.is_inside_tree() and not window._closed


static func _press_continue(window) -> void:
	window._continue_button.emit_signal("pressed")


static func _countdown_text(window) -> String:
	var button: Node = window._continue_button
	var index := button.get_index()
	var above = button.get_parent().get_child(index - 1) if index > 0 else null
	return above.text if above is Label else ""
