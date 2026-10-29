class_name Arena
extends Node2D
## Aréna: nakreslí podlahu a vytvoří neviditelné zdi (kolize).
## Fyzikální vrstvy: 1 = zdi, 2 = hráč, 3 = nepřátelé, 4 = projektily hráče.

const RECT := Rect2(Vector2(40, 40), Vector2(1200, 640))
const WALL_THICKNESS := 60.0  # Zvětšeno z 40 na 60, aby rychlý hráč zdí neproletěl


func _ready() -> void:
	_add_wall(Rect2(RECT.position.x - WALL_THICKNESS, RECT.position.y - WALL_THICKNESS, RECT.size.x + 2 * WALL_THICKNESS, WALL_THICKNESS)) # nahoře
	_add_wall(Rect2(RECT.position.x - WALL_THICKNESS, RECT.end.y, RECT.size.x + 2 * WALL_THICKNESS, WALL_THICKNESS)) # dole
	_add_wall(Rect2(RECT.position.x - WALL_THICKNESS, RECT.position.y, WALL_THICKNESS, RECT.size.y)) # vlevo
	_add_wall(Rect2(RECT.end.x, RECT.position.y, WALL_THICKNESS, RECT.size.y)) # vpravo


func _add_wall(r: Rect2) -> void:
	var body := StaticBody2D.new()

	
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = r.size
	shape.shape = rect_shape
	
	body.position = r.position + r.size / 2.0
	body.add_child(shape)
	add_child(body)


func _draw() -> void:
	draw_rect(RECT, Color(0.13, 0.14, 0.17))
	draw_rect(RECT, Color(0.45, 0.47, 0.55), false, 4.0)
