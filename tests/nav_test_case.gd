class_name NavTestCase
extends RefCounted
## پایه ساده تست‌های منطقی. هر کلاس تست متدهای test_* دارد.

var checks := 0
var failures: Array[String] = []
var current_test := ""


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("%s: %s" % [current_test, msg])


func check_eq(actual, expected, msg: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [msg, str(expected), str(actual)])


func check_near(actual: float, expected: float, eps: float, msg: String) -> void:
	check(absf(actual - expected) <= eps, "%s (expected %s ± %s, got %s)" % [msg, str(expected), str(eps), str(actual)])


func execute() -> void:
	for m in get_method_list():
		var n: String = str(m["name"])
		if not n.begins_with("test_"):
			continue
		current_test = n
		call(n)
