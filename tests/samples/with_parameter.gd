extends PlayTest
## Has a test that cannot be called, on purpose. `tests/run.gd` runs it to see that the run
## says so and ends.


func test_needs_a_value(_value: int) -> void:
	print("sample runs without its value")


func test_has_a_value(value := 1) -> void:
	print("sample end %d" % value)
