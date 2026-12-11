extends Logger
## Collects engine and script errors raised while a test runs, so a test
## that aborts on a runtime error is reported as a failure.

var errors: Array[String] = []
var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		editor_notify: bool, error_type: int, script_backtrace: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	var msg := rationale if rationale != "" else code
	errors.append("%s (%s:%d)" % [msg, file.get_file(), line])
	_mutex.unlock()


func take() -> Array[String]:
	_mutex.lock()
	var out := errors.duplicate()
	errors.clear()
	_mutex.unlock()
	return out
