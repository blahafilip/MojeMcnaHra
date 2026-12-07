extends Area2D
## Projektil hráče. Letí rovně, po zásahu zmizí.

var direction := Vector2.RIGHT
var speed := 700.0
var damage := 1
var _lifetime := 2.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	if body.has_method("take_damage"):
		body.take_damage(damage)
