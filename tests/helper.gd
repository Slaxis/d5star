# TestHelper — the small assertion kit used by every test.
# Accumulates failures per-test (no GDScript exceptions) so a failed
# assertion doesn't abort the rest of the function. Also counts every
# assertion made, so the runner can tell a test that passed from one
# that died before asserting anything.
extends RefCounted

var _failures: Array = []
var _checks: int = 0

func reset() -> void:
	_failures.clear()
	_checks = 0

func has_failures() -> bool:
	return _failures.size() > 0

func failures() -> Array:
	return _failures

func checks() -> int:
	return _checks

# --- assertions ---

func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	_checks += 1
	if not _equal(actual, expected):
		_failures.append("%s — expected %s, got %s" % [msg, str(expected), str(actual)])

# Two values GDScript cannot compare, as a String and a Dictionary, are not equal:
# a failure, where `!=` would be an error that stops the test with only what it
# asserted before.
static func _equal(a: Variant, b: Variant) -> bool:
	var ta: int = typeof(a)
	var tb: int = typeof(b)
	if ta == tb or ta == TYPE_NIL or tb == TYPE_NIL:
		return a == b
	if ta in [TYPE_INT, TYPE_FLOAT] and tb in [TYPE_INT, TYPE_FLOAT]:
		return a == b
	if ta in [TYPE_STRING, TYPE_STRING_NAME] and tb in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(a) == String(b)
	return false

func assert_gt(actual: float, threshold: float, msg: String = "") -> void:
	_checks += 1
	if actual <= threshold:
		_failures.append("%s — expected > %.3f, got %.3f" % [msg, threshold, actual])

func assert_lt(actual: float, threshold: float, msg: String = "") -> void:
	_checks += 1
	if actual >= threshold:
		_failures.append("%s — expected < %.3f, got %.3f" % [msg, threshold, actual])

func assert_between(actual: float, low: float, high: float, msg: String = "") -> void:
	_checks += 1
	if actual < low or actual > high:
		_failures.append("%s — expected in [%.3f, %.3f], got %.3f" % [msg, low, high, actual])

func assert_true(cond: bool, msg: String = "") -> void:
	_checks += 1
	if not cond:
		_failures.append("%s — expected true" % msg)
