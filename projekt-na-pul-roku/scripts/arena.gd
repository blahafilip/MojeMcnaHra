class_name Arena
extends Node2D
## Aréna: nakreslí podlahu a vytvoří neviditelné zdi (kolize).
## Fyzikální vrstvy: 1 = zdi, 2 = hráč, 3 = nepřátelé, 4 = projektily hráče.
## Velikost arény závisí na módu: endless = původní, kampaň = velká mapa.

const ENDLESS_RECT := Rect2(Vector2(40, 40), Vector2(1200, 640))
const CAMPAIGN_RECT := Rect2(Vector2(40, 40), Vector2(2400, 1400))
const WALL_THICKNESS := 60.0  # Zvětšeno z 40 na 60, aby rychlý hráč zdí neproletěl
const GRID_SIZE := 160.0

## Aktuální oblast arény (nastaví se podle módu při načtení scény).
## Používá se jako Arena.RECT, takže ostatní skripty zůstávají beze změny.
static var RECT := ENDLESS_RECT


func _ready() -> void:
	if GameState.mode == GameState.Mode.CAMPAIGN:
		RECT = CAMPAIGN_RECT
	else:
		RECT = ENDLESS_RECT

	_add_wall(Rect2(RECT.position.x - WALL_THICKNESS, RECT.position.y - WALL_THICKNESS, RECT.size.x + 2 * WALL_THICKNESS, WALL_THICKNESS)) # nahoře
	_add_wall(Rect2(RECT.position.x - WALL_THICKNESS, RECT.end.y, RECT.size.x + 2 * WALL_THICKNESS, WALL_THICKNESS)) # dole
	_add_wall(Rect2(RECT.position.x - WALL_THICKNESS, RECT.position.y, WALL_THICKNESS, RECT.size.y)) # vlevo
	_add_wall(Rect2(RECT.end.x, RECT.position.y, WALL_THICKNESS, RECT.size.y)) # vpravo
	queue_redraw()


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

	# V kampani (velká mapa) nakreslíme mřížku, ať je vidět, že se hráč hýbe
	if GameState.mode == GameState.Mode.CAMPAIGN:
		var grid_color := Color(1, 1, 1, 0.05)
		var x := RECT.position.x + GRID_SIZE
		while x < RECT.end.x:
			draw_line(Vector2(x, RECT.position.y), Vector2(x, RECT.end.y), grid_color, 2.0)
			x += GRID_SIZE
		var y := RECT.position.y + GRID_SIZE
		while y < RECT.end.y:
			draw_line(Vector2(RECT.position.x, y), Vector2(RECT.end.x, y), grid_color, 2.0)
			y += GRID_SIZE

	draw_rect(RECT, Color(0.45, 0.47, 0.55), false, 4.0)
