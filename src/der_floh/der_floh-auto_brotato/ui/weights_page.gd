extends Control

## One weight per level-up kind: an offered level-up is picked with a chance in proportion to its weight.
## The kinds are read from the game's data whenever the page opens.

signal back_button_pressed

const Widgets := preload("res://mods-unpacked/der_floh-auto_brotato/ui/widgets.gd")
const Settings := preload("res://mods-unpacked/der_floh-auto_brotato/core/settings.gd")
const Rules := preload("res://mods-unpacked/der_floh-auto_brotato/core/rules.gd")
const Catalog := preload("res://mods-unpacked/der_floh-auto_brotato/core/catalog.gd")
const SOURCE := "page"
const WEIGHT_STEP := 5.0
const ICON_SIZE := Vector2(48, 48)
const CONTENT_WIDTH := 1100
const SEPARATION := 12

var _settings: Node
var _list: VBoxContainer
var _rows := {}
var _refreshing := false


func setup(settings: Node) -> void:
	_settings = settings
	name = "AutoBrotatoWeightsPage"
	var column := VBoxContainer.new()
	column.add_constant_override("separation", SEPARATION)
	Widgets.setup_page(self).add_child(column)
	column.add_child(Widgets.title(tr("AUTO_BROTATO_LEVEL_UPS")))
	column.add_child(Widgets.hint(tr("AUTO_BROTATO_WEIGHTS_HINT")))
	column.add_child(_rows_scroll())
	column.add_child(_button_row())


## Called by the game's Menus.switch when the page opens.
func init() -> void:
	_update_rows()
	_refresh()
	if not _rows.empty():
		Widgets.focus(_rows.values()[0].slider)


func _input(event: InputEvent) -> void:
	if visible and Widgets.is_cancel_released(event):
		get_tree().set_input_as_handled()
		emit_signal("back_button_pressed")


func _rows_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.scroll_horizontal_enabled = false
	scroll.follow_focus = true
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(center)
	_list = VBoxContainer.new()
	_list.rect_min_size.x = CONTENT_WIDTH
	_list.add_constant_override("separation", SEPARATION)
	center.add_child(_list)
	return scroll


func _button_row() -> HBoxContainer:
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGN_CENTER
	buttons.add_constant_override("separation", SEPARATION)
	_add_button(buttons, tr("AUTO_BROTATO_SET_ALL_TO_0"), "_on_set_all_to_zero_pressed")
	_add_button(buttons, tr("AUTO_BROTATO_RESET"), "_on_reset_pressed")
	_add_button(buttons, tr("MENU_BACK"), "emit_signal", ["back_button_pressed"])
	return buttons


func _add_button(row: Control, text: String, method: String, binds := []) -> void:
	var button := Widgets.menu_button(text)
	var _connected = button.connect("pressed", self, method, binds)
	row.add_child(button)


func _update_rows() -> void:
	var kinds: Array = Catalog.upgrade_kinds()
	var upgrade_ids := []
	for kind in kinds:
		upgrade_ids.append(kind[0])
	if upgrade_ids == _rows.keys():
		return
	for row in _list.get_children():
		row.queue_free()
	_rows.clear()
	for kind in kinds:
		_list.add_child(_weight_row(kind[0], kind[1]))


func _weight_row(upgrade_id: String, upgrade) -> HBoxContainer:
	var weight_row := Widgets.slider_row(_kind_name(upgrade), float(Rules.NEVER_WEIGHT), float(Rules.DEFAULT_WEIGHT), WEIGHT_STEP)
	var icon := TextureRect.new()
	icon.texture = upgrade.get_icon() if upgrade.has_method("get_icon") else upgrade.icon
	icon.expand = true
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.rect_min_size = ICON_SIZE
	weight_row.row.add_child(icon)
	weight_row.row.move_child(icon, 0)
	var _connected = weight_row.slider.connect("value_changed", self, "_on_weight_changed", [upgrade_id])
	_rows[upgrade_id] = weight_row
	return weight_row.row


# Level-ups are named after body parts, so the stat they raise follows in brackets: "Chest (Armor)".
static func _kind_name(upgrade) -> String:
	var kind_name := TranslationServer.translate(upgrade.name)
	if upgrade.effects.empty() or not "key" in upgrade.effects[0]:
		return kind_name
	var stat_key: String = String(upgrade.effects[0].key).to_upper()
	var stat_name := TranslationServer.translate(stat_key)
	if stat_name == stat_key:
		return kind_name
	return "%s (%s)" % [kind_name, stat_name.trim_prefix("% ")]


func _refresh() -> void:
	_refreshing = true
	var weights: Dictionary = _settings.get_rules(Settings.LEVEL_UP_WEIGHTS)
	for upgrade_id in _rows:
		var weight_row: Dictionary = _rows[upgrade_id]
		weight_row.slider.value = Rules.weight_of(weights, upgrade_id)
		weight_row.value.text = str(int(weight_row.slider.value))
	_refreshing = false


func _on_weight_changed(value: float, upgrade_id: String) -> void:
	_rows[upgrade_id].value.text = str(int(value))
	if _refreshing:
		return
	var weights: Dictionary = _settings.get_rules(Settings.LEVEL_UP_WEIGHTS)
	weights[upgrade_id] = value
	_settings.set_rules(Settings.LEVEL_UP_WEIGHTS, weights, SOURCE)


## Only the listed kinds: one that shows up later, for example from a mod installed afterwards, starts at 100.
func _on_set_all_to_zero_pressed() -> void:
	var weights: Dictionary = _settings.get_rules(Settings.LEVEL_UP_WEIGHTS)
	for upgrade_id in _rows:
		weights[upgrade_id] = float(Rules.NEVER_WEIGHT)
	_settings.set_rules(Settings.LEVEL_UP_WEIGHTS, weights, SOURCE)
	_refresh()


func _on_reset_pressed() -> void:
	_settings.set_rules(Settings.LEVEL_UP_WEIGHTS, {}, SOURCE)
	_refresh()
