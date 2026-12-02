class_name EnemyIndicator
extends Control
## Ukazatel směru nepřátel mimo obrazovku (kampaň má velkou mapu):
## šipka na okraji obrazovky ukazuje k nepříteli. Čím je blíž, tím je výraznější.
## Boss má velkou fialovou šipku.

const EDGE_MARGIN := 36.0      # jak daleko od kraje obrazovky leží šipky
const FAR_DISTANCE := 1500.0   # od této vzdálenosti už je šipka nejslabší
const ARROW_COLOR := Color(1.0, 0.3, 0.25)
const BOSS_COLOR := Color(0.85, 0.35, 1.0)

var arrows_drawn := 0 # kolik šipek se naposledy nakreslilo (hodí se při ladění)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE # nesmí blokovat klikání


func _process(_delta: float) -> void:
	queue_redraw()


## Bod na okraji obrazovky (zmenšené o okraj) ve směru dir od středu.
static func edge_point(center: Vector2, half: Vector2, dir: Vector2) -> Vector2:
	var scale_x := half.x / maxf(absf(dir.x), 0.0001)
	var scale_y := half.y / maxf(absf(dir.y), 0.0001)
	return center + dir * minf(scale_x, scale_y)


func _draw() -> void:
	var screen := Rect2(Vector2.ZERO, size)
	var center := size / 2.0
	var half := center - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	var canvas_xf := get_viewport().get_canvas_transform()

	var arrows: Array = []
	var boss_arrows: Array = []

	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or not is_instance_valid(enemy):
			continue
		# pozice nepřítele na obrazovce (zohlední kameru)
		var pos := canvas_xf * enemy.global_position
		if screen.has_point(pos):
			continue # je vidět, šipku nepotřebuje
		var to := pos - center
		var dist := to.length()
		if dist < 1.0:
			continue
		var dir := to / dist
		var closeness := clampf(1.0 - dist / FAR_DISTANCE, 0.0, 1.0)

		var is_boss := enemy.kind == Enemy.Kind.BOSS
		var arrow_size := 12.0
		if is_boss:
			arrow_size = 22.0
		elif enemy.kind == Enemy.Kind.MINION:
			arrow_size = 8.0
		var color := BOSS_COLOR if is_boss else ARROW_COLOR
		color.a = 1.0 if is_boss else 0.45 + 0.55 * closeness
		var item := [edge_point(center, half, dir), dir, arrow_size, color]
		if is_boss:
			boss_arrows.append(item)
		else:
			arrows.append(item)

	# Šipky (boss naposled, aby byl navrchu)
	arrows_drawn = arrows.size() + boss_arrows.size()
	for item in arrows:
		_draw_arrow(item[0], item[1], item[2], item[3])
	for item in boss_arrows:
		_draw_arrow(item[0], item[1], item[2], item[3])


## Trojúhelník ukazující směrem k nepříteli
func _draw_arrow(pos: Vector2, dir: Vector2, arrow_size: float, color: Color) -> void:
	var side := dir.orthogonal()
	var tip := pos + dir * arrow_size
	var base_a := pos - dir * arrow_size * 0.6 + side * arrow_size * 0.7
	var base_b := pos - dir * arrow_size * 0.6 - side * arrow_size * 0.7
	draw_colored_polygon(PackedVector2Array([tip, base_a, base_b]), color)
