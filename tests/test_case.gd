class_name TestCase
extends RefCounted
## Minimal base class for tests (no external test framework needed).

var tree: SceneTree
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_near(a: float, b: float, eps: float, message: String) -> void:
	if absf(a - b) > eps:
		failures.append("%s (got %s, expected %s +- %s)" % [message, a, b, eps])


## Override to free nodes created by the test.
func cleanup() -> void:
	pass
