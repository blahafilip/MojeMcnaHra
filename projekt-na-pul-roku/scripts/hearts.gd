class_name Hearts
extends Control

# Každé X je jeden barevný čtvereček srdíčka.
const SHAPE: Array[String] = [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X..."
]
const PIXEL := 4
const GAP := 8

var lives := Player.MAX_LIVES


func set_lives(value: int) -> void:
	lives = value
	queue_redraw()


func _draw() -> void:
	var width := SHAPE[0].length() * PIXEL
	var total_width := Player.MAX_LIVES * (width + GAP) - GAP
	var start_x := roundf((size.x - total_width) / 2.0)
	for i in Player.MAX_LIVES:
		var color := Color("#ff455b") if i < lives else Color("#606577")
		var x := start_x + i * (width + GAP)
		for row in SHAPE.size():
			for column in SHAPE[row].length():
				if SHAPE[row][column] == "X":
					draw_rect(Rect2(x + column * PIXEL, row * PIXEL, PIXEL, PIXEL), color)
