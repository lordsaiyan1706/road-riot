extends Node
## Developer tool: reads command-line options (after `--`) so the game can be
## driven and screenshotted automatically, e.g. for testing without a person.
##
##   godot --path . -- --autodrive --start-z=120000 --capture=/tmp/shots --capture-frames=30,90 --quit-after=100
##
## Options:
##   --autodrive              the test driver steers/accelerates by itself
##   --start-z=<units>        start further down the track
##   --capture=<dir>          directory for PNG screenshots
##   --capture-frames=a,b,c   frame numbers to capture
##   --quit-after=<frames>    exit after N frames
## Normal players never pass these, so this node does nothing in normal play.

var args: Dictionary = {}
var _frame := 0
var _capture_frames: PackedInt32Array = []
var _quit_after := -1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("capture-frames"):
		for f in String(args["capture-frames"]).split(","):
			_capture_frames.append(int(f))
	_quit_after = int(args.get("quit-after", "-1"))
	process_priority = 1000 # run after gameplay each frame


func has_flag(flag_name: String) -> bool:
	return args.has(flag_name)


func get_arg(arg_name: String, default_value: String = "") -> String:
	return args.get(arg_name, default_value)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame in _capture_frames and args.has("capture"):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "%s/frame_%04d.png" % [args["capture"], _frame]
		img.save_png(path)
		print("[DebugCapture] saved ", path)
	if _quit_after > 0 and _frame >= _quit_after:
		get_tree().quit()
