extends Reference

## Every use of the game's private members goes through here, each guarded, so a game update that renames
## one quietly switches the matching automation off instead of closing the game.

const WAVE_SCENE := "res://main.tscn"
const SHOP_SCENES := ["res://ui/menus/shop/shop.tscn", "res://ui/menus/shop/coop_shop.tscn"]
const ABYSSAL_TERRORS := "abyssal_terrors"
const NO_CHOICE := -1
const BUTTON_DELAY_TIMEOUT := "_on_ButtonDelayTimer_timeout"
const MUTATION_TRACKER := "P0LP0T-MutationTracker"
const MUTATION_WINDOW_SCRIPT := "res://mods-unpacked/P0LP0T-MutationTracker/ui/mutation_summary.gd"


static func is_wave_scene(scene: Node) -> bool:
	return scene != null and scene.filename == WAVE_SCENE


static func is_shop_scene(scene: Node) -> bool:
	return scene != null and scene.filename in SHOP_SCENES


static func curses_active() -> bool:
	return ProgressData.has_item_set(ABYSSAL_TERRORS)


static func player_count() -> int:
	return RunData.get_player_count()


# --- End of wave ---

static func upgrades_ui(scene: Node) -> Node:
	if not is_wave_scene(scene):
		return null
	var member := "_coop_upgrades_ui" if RunData.is_coop_run else "_upgrades_ui"
	var ui = scene.get(member) if member in scene else null
	return ui if is_instance_valid(ui) and "_player_is_choosing" in ui and ui.has_method("_get_player_container") else null


static func is_choosing(ui: Node, player_index: int) -> bool:
	return ui.visible and player_index < ui._player_is_choosing.size() and ui._player_is_choosing[player_index]


static func container(ui: Node, player_index: int) -> Node:
	var found = ui._get_player_container(player_index)
	return found if is_instance_valid(found) and "_button_pressed" in found and found.has_method("is_showing_item") else null


static func is_locked(container: Node) -> bool:
	return container._button_pressed


## Ends the panel's 0.1 s button delay after a press early, the way its timer does; false if it is still on.
static func end_button_delay(container: Node) -> bool:
	if is_locked(container) and container.has_method(BUTTON_DELAY_TIMEOUT):
		container.call(BUTTON_DELAY_TIMEOUT)
	return not is_locked(container)


## Changes for every new level-up, crate, extra crate item and reroll; the item itself can't tell, because an
## uncursed roll hands out the shared item resource.
static func offer_key(ui: Node, container: Node, player_index: int) -> Array:
	var extras = ui._extra_items_to_process[player_index] if "_extra_items_to_process" in ui else []
	var rerolls = container._reroll_count if "_reroll_count" in container else 0
	return [ui._showing_option[player_index], extras.size(), container.is_showing_item(), rerolls]


static func shown_item(container: Node):
	return container._item_data if "_item_data" in container else null


static func can_take(container: Node, item, player_index: int) -> bool:
	if item is WeaponData and not RunData.can_take_weapon(item, player_index):
		return false
	if item.is_meca and container.has_method("_needs_meca_effect_choice") and container._needs_meca_effect_choice():
		return "_meca_effect_choice_selected" in container and container._meca_effect_choice_selected != NO_CHOICE
	return true


static func take_button(container: Node) -> BaseButton:
	return _button(container, "_take_button")


static func recycle_button(container: Node) -> BaseButton:
	return _button(container, "_discard_button")


## The visible level-up choices as [upgrade_data, button]; hidden ones keep the data of an older offer.
static func offered_upgrades(container: Node) -> Array:
	var offered := []
	if not container.has_method("_get_upgrade_uis") or not "_old_upgrades" in container:
		return offered
	var current: Array = container._old_upgrades
	var upgrade_uis: Array = container._get_upgrade_uis()
	for i in min(upgrade_uis.size(), current.size()):
		var upgrade_ui = upgrade_uis[i]
		if is_instance_valid(upgrade_ui) and upgrade_ui.visible and upgrade_ui.upgrade_data == current[i] and current[i] != null:
			offered.append([current[i], upgrade_ui.button])
	return offered


## True once the wave ended the run, won or lost: the scene changes to the end of the run, not to the shop.
static func is_run_over(scene: Node) -> bool:
	return _is_flag_set(scene, "_is_run_won") or _is_flag_set(scene, "_is_run_lost")


# --- Mutation Tracker (Workshop mod) ---

## Mutation Tracker's Mutations window, which the wave scene shows on a canvas layer when something mutated
## and waits for before it changes scene. Its nodes have generated names, so it is found by its script.
static func mutation_window(scene: Node) -> Control:
	if not is_wave_scene(scene) or not ModLoaderMod.is_mod_loaded(MUTATION_TRACKER):
		return null
	for layer in scene.get_children():
		if not layer is CanvasLayer:
			continue
		for window in layer.get_children():
			if _is_open_mutation_window(window):
				return window
	return null


static func mutation_continue_button(window: Control) -> BaseButton:
	return _button(window, "_continue_button")


static func _is_open_mutation_window(node: Node) -> bool:
	var script = node.get_script()
	if not node is Control or script == null or script.resource_path != MUTATION_WINDOW_SCRIPT:
		return false
	return node.is_visible_in_tree() and not _is_flag_set(node, "_closed")


# --- Shop ---

static func go_button(shop: Node, player_index: int) -> BaseButton:
	if not shop.has_method("_get_go_button"):
		return null
	var button = shop._get_go_button(player_index)
	return button if is_instance_valid(button) and button is BaseButton else null


static func is_player_ready(shop: Node, player_index: int) -> bool:
	return "_player_pressed_go_button" in shop and shop._player_pressed_go_button[player_index]


## True while a shop popup waits for the player; the game would leave the shop with it still open.
static func is_shop_blocked(shop: Node) -> bool:
	if "_block_background" in shop and is_instance_valid(shop._block_background) and shop._block_background.visible:
		return true
	if not RunData.is_coop_run or not shop.has_method("_get_coop_player_container"):
		return false
	for player_index in player_count():
		var player_container = shop._get_coop_player_container(player_index)
		if is_instance_valid(player_container) and "_popup_dim_screen" in player_container and player_container._popup_dim_screen.visible:
			return true
	return false


static func shop_content(shop: Node) -> Control:
	var content = shop.get_node_or_null("Content")
	return content if content is Control else null


static func _is_flag_set(holder: Object, member: String) -> bool:
	return member in holder and bool(holder.get(member))


static func _button(holder: Node, member: String) -> BaseButton:
	var button = holder.get(member) if member in holder else null
	return button if is_instance_valid(button) and button is BaseButton else null
