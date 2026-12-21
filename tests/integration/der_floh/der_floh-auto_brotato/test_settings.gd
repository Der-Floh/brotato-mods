extends "res://mods-unpacked/der_floh-test_harness/integration_test.gd"

# Settings live in GML's config system: off by default, saved to a "user" config on the first change.

const MOD_ID := "der_floh-auto_brotato"
const SWITCHES := ["auto_recycle_crate_items", "auto_take_crate_items", "auto_pick_level_ups", "auto_start_next_wave"]
const USER_CONFIG_PATH := "user://configs/der_floh-auto_brotato/user.json"
const SETTINGS_PATH := "res://mods-unpacked/der_floh-auto_brotato/core/settings.gd"


func test_everything_starts_switched_off():
	for switch in SWITCHES:
		expect_eq(mod(MOD_ID).call("get_" + switch), false, switch)
	expect_eq(mod(MOD_ID).get_choice_delay_ms(), 0.0, "choice_delay_ms")
	expect_eq(mod(MOD_ID).get_next_wave_delay(), 0.0, "next_wave_delay")
	expect_eq(mod(MOD_ID).get_next_wave_limit(), 0.0, "next_wave_limit")


func test_a_change_is_saved_in_the_user_config():
	use_setting(MOD_ID, "next_wave_delay", 3.0)
	use_setting(MOD_ID, "item_rules", {"item_helmet": {"mode": "recycle"}})
	use_setting(MOD_ID, "level_up_weights", {"upgrade_armor": 25.0})
	var settings = mod(MOD_ID).settings()
	settings.save_now()
	var config = ModLoaderStore.mod_data[MOD_ID].current_config
	expect_eq(config.name, "user", "current config")
	expect_eq(config.validate(), "", "validation of the config with the rule lists")
	var saved := _read_json(USER_CONFIG_PATH)
	expect_eq(typeof(saved.get("next_wave_delay")), TYPE_REAL, "type of a saved number")
	expect_eq(saved.get("next_wave_delay"), 3.0, "saved delay")
	expect_eq(saved.get("item_rules"), {"item_helmet": {"mode": "recycle"}}, "saved item rules")
	expect_eq(saved.get("level_up_weights"), {"upgrade_armor": 25.0}, "saved weights")


func test_numbers_stay_in_their_range():
	use_setting(MOD_ID, "next_wave_delay", 42.0)
	expect_eq(mod(MOD_ID).get_next_wave_delay(), 10.0, "a delay above 10 s")
	use_setting(MOD_ID, "next_wave_limit", 2.6)
	expect_eq(mod(MOD_ID).get_next_wave_limit(), 3.0, "a fractional wave limit")
	use_setting(MOD_ID, "next_wave_limit", 999.0)
	expect_eq(mod(MOD_ID).get_next_wave_limit(), 999.0, "a wave limit near the top")
	use_setting(MOD_ID, "next_wave_limit", 1500.0)
	expect_eq(mod(MOD_ID).get_next_wave_limit(), 1000.0, "a wave limit above 1000")
	use_setting(MOD_ID, "choice_delay_ms", 5000.0)
	expect_eq(mod(MOD_ID).get_choice_delay_ms(), 1000.0, "a choice delay above 1000 ms")
	use_setting(MOD_ID, "choice_delay_ms", 237.0)
	expect_eq(mod(MOD_ID).get_choice_delay_ms(), 250.0, "a choice delay between two 50 ms steps")


# dami's sliders come from the manifest's schema; the mod's page and Oudstand's from settings.gd.
func test_the_manifest_has_the_same_number_ranges():
	var settings_script = load(SETTINGS_PATH)
	var properties: Dictionary = ModLoaderStore.mod_data[MOD_ID].manifest.config_schema.properties
	for key in settings_script.NUMBER_RANGES:
		var schema: Dictionary = properties.get(key, {})
		var number_range: Array = settings_script.NUMBER_RANGES[key]
		var expected := [number_range[0], number_range[1], settings_script.NUMBER_STEPS[key]]
		expect_eq([schema.get("minimum"), schema.get("maximum"), schema.get("multipleOf")], expected, key + " range and step")


func test_a_config_from_an_older_version_gets_the_settings_added_since():
	use_setting(MOD_ID, "next_wave_delay", 2.0)
	var config = ModLoaderStore.mod_data[MOD_ID].current_config
	if not expect_eq(config.name, "user", "current config"):
		return
	var _erased = config.data.erase("choice_delay_ms")
	mod(MOD_ID).settings().add_missing_defaults()
	expect_eq(config.data.get("choice_delay_ms"), 0.0, "the setting added since")
	expect_eq(config.validate(), "", "validation of the completed config")


func test_texts_are_english_whatever_the_game_language():
	var locale: String = TranslationServer.get_locale()
	on_cleanup(TranslationServer, "set_locale", [locale])
	TranslationServer.set_locale("de")
	expect_eq(tr("AUTO_BROTATO_TAKE_ALL"), "Take all", "a page text with the game in German")
	expect_eq(tr("AUTO_PICK_LEVEL_UPS"), "Pick level-ups", "a setting label with the game in German")


func _read_json(path: String) -> Dictionary:
	var file := File.new()
	if file.open(path, File.READ) != OK:
		fail("%s can't be read" % path)
		return {}
	var parsed := JSON.parse(file.get_as_text())
	file.close()
	return parsed.result if parsed.error == OK and parsed.result is Dictionary else {}
