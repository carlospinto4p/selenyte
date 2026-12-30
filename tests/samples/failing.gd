extends PlayTest
## Fails on purpose. `tests/run.gd` runs it to see that `PlayTest` notices.


func test_a_check_fails() -> void:
	check(false, "sample check")


func test_a_script_error() -> void:
	await ticks(1)
	var nothing: Node = null
	nothing.queue_free()


func test_the_next_one_still_runs() -> void:
	print("sample end")
