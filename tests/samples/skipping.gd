extends PlayTest
## Leaves things out, on purpose. `tests/run.gd` runs it to see that `PlayTest` says so.


func test_a_part_is_left_out() -> void:
	for part in 2:
		skip("sample reason")
	print("sample end")


func test_nothing_is_left_out() -> void:
	check(true, "sample check")
