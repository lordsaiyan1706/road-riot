extends Node
## Registers ROAD RIOT's input actions with their default bindings.
##
## Why an autoload instead of only Project Settings > Input Map?
## - All game code only ever asks for ACTION NAMES (e.g. "accelerate"), never
##   keys, so controls can be rebound without touching gameplay code.
## - Defaults live in one readable table below. If an action is already defined
##   in Project Settings, that definition wins and is left untouched, so you can
##   rebind in the editor too.
## - Mobile touch buttons (phase 8) will press these same actions.

## Action name -> default keys (physical keycodes, layout independent).
const DEFAULT_KEYS := {
	"accelerate": [KEY_UP, KEY_W],
	"brake": [KEY_DOWN, KEY_S],
	"steer_left": [KEY_LEFT, KEY_A],
	"steer_right": [KEY_RIGHT, KEY_D],
	"punch_left": [KEY_J],
	"punch_right": [KEY_L],
	"kick": [KEY_K],
	"weapon": [KEY_I],
	"pause": [KEY_ESCAPE, KEY_P],
	"confirm": [KEY_ENTER, KEY_SPACE],
}

## Optional gamepad defaults (Xbox-style layout).
const DEFAULT_JOY_BUTTONS := {
	"accelerate": [JOY_BUTTON_A],
	"brake": [JOY_BUTTON_B],
	"steer_left": [JOY_BUTTON_DPAD_LEFT],
	"steer_right": [JOY_BUTTON_DPAD_RIGHT],
	"punch_left": [JOY_BUTTON_LEFT_SHOULDER],
	"punch_right": [JOY_BUTTON_RIGHT_SHOULDER],
	"kick": [JOY_BUTTON_X],
	"weapon": [JOY_BUTTON_Y],
	"pause": [JOY_BUTTON_START],
	"confirm": [JOY_BUTTON_A],
}


func _enter_tree() -> void:
	register_defaults()


static func register_defaults() -> void:
	for action in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue # defined in Project Settings: respect user bindings
		InputMap.add_action(action, 0.5)
		for key in DEFAULT_KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		for button in DEFAULT_JOY_BUTTONS.get(action, []):
			var jev := InputEventJoypadButton.new()
			jev.button_index = button
			InputMap.action_add_event(action, jev)


## Replace all keyboard bindings of an action at runtime (for a future options menu).
static func rebind_key(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
