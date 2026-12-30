extends PlayTest
## Pictures and speed, in a window nobody sees:
##   addons/selenyte/testing/run_in_window.sh res://tests/window.gd


func test_pictures_and_speed() -> void:
	var main := await open_scene("res://main.tscn")
	await ticks(60)
	await save_picture("menu")
	await tap_key(KEY_ENTER)
	await ticks(10)
	await save_picture("start")
	await measure_speed("the first scene")
	await close_scene(main)
