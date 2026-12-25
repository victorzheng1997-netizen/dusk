class_name T
extends RefCounted
## Tiny assertion helpers for the headless test runner.

static var current := ""
static var failures: Array[String] = []
static var errors_allowed := false
## How many checks this test has made. The runner fails a test that makes none.
static var checks := 0


static func eq(a, b, msg := "") -> void:
	checks += 1
	if typeof(a) != typeof(b) and not (_is_num(a) and _is_num(b)):
		_fail("expected %s (%s), got %s (%s) %s" % [var_to_str(b), type_string(typeof(b)), var_to_str(a), type_string(typeof(a)), msg])
	elif a != b:
		_fail("expected %s, got %s %s" % [var_to_str(b), var_to_str(a), msg])


static func ok(cond: bool, msg := "") -> void:
	checks += 1
	if not cond:
		_fail("not ok %s" % msg)


## Call from a test that deliberately triggers engine errors.
static func allow_errors() -> void:
	errors_allowed = true


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func ticks(n := 1) -> void:
	for i in n:
		await tree().physics_frame


static func frames(n := 1) -> void:
	for i in n:
		await tree().process_frame


## Taps a button, with a frame either side for whatever is listening.
static func press(action: String) -> void:
	await frames()
	Input.action_press(action)
	await frames()
	Input.action_release(action)
	await frames()


static func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


static func _fail(text: String) -> void:
	# One line each, because tools/test.sh shows only the lines marked FAIL.
	failures.append("%s: %s" % [current, text.strip_edges().replace("\n", " ")])
