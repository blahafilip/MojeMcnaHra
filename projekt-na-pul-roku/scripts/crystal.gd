class_name Crystal
extends Area2D

signal collected(points: int)

const COLORS := {
	50: Color("#48dfff"),
	75: Color("#c77aff"),
	100: Color("#ffcb42"),
}

var points := 50
var _collected := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Hráč
	var circle := CircleShape2D.new()
	circle.radius = 15.0
	var collision := CollisionShape2D.new()
	collision.shape = circle
	add_child(collision)
	body_entered.connect(_on_body_entered)

	# Během výběru zbraně se čas na sebrání zastaví.
	await get_tree().create_timer(20.0, false).timeout
	if not _collected:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _collected or not body is Player:
		return
	_collected = true
	set_deferred("monitoring", false)
	collected.emit(points)
	queue_redraw()

	var label := Label.new()
	label.text = "+%d" % points
	label.position = Vector2(-20, -20)
	label.modulate = COLORS[points]
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", -55.0, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(queue_free)


func _draw() -> void:
	if _collected:
		return
	var color: Color = COLORS[points]
	var top := Vector2(0, -15)
	var bottom := Vector2(0, 15)
	var left := Vector2(-10, -3)
	var right := Vector2(10, -3)
	draw_circle(Vector2.ZERO, 18.0, Color(color, 0.14))
	draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), color)
	draw_colored_polygon(PackedVector2Array([top, left, Vector2.ZERO]), color.lightened(0.6))
	draw_colored_polygon(PackedVector2Array([right, bottom, Vector2.ZERO]), color.darkened(0.35))
