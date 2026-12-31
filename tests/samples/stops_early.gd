extends PlayTest
## Stops before its end with exit code 0, on purpose. `tests/all.sh` and
## `run_in_window.sh` have to notice.


func test_it_stops() -> void:
	print("Picture: sample")
	quit(0)
	await ticks(1000)
