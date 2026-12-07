extends SceneTree
## ROAD RIOT automated tests. Run from the project folder:
##
##   godot --headless --path . -s tests/run_tests.gd
##
## Exits with code 0 if all tests pass, 1 otherwise.
## Each test file in TEST_FILES has methods starting with "test_"; a test fails
## if it calls `fail()` (via the helpers in TestCase).

const TEST_FILES := [
	"res://tests/test_track.gd",
	"res://tests/test_projection.gd",
	"res://tests/test_scenery.gd",
	"res://tests/test_renderer.gd",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var passed := 0
	var failed := 0
	for path in TEST_FILES:
		var script: GDScript = load(path)
		var case: TestCase = script.new()
		case.tree = self
		print("\n== ", path.get_file())
		for m in script.get_script_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			case.failures.clear()
			await case.call(name)
			if case.failures.is_empty():
				passed += 1
				print("  PASS ", name)
			else:
				failed += 1
				print("  FAIL ", name)
				for f in case.failures:
					print("       - ", f)
		case.cleanup()
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
