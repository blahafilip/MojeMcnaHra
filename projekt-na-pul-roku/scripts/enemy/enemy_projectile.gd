class_name EnemyProjectile
extends Area2D
## Střela nepřítele. Letí rovně, při zásahu hráče mu ubere život.
## Vytváří se čistě v kódu (žádná scéna není potřeba).
## Před přidáním do scény jde nastavit: direction, speed, radius, color, life.

var direction := Vector2.RIGHT
var speed := 300.0
var radius := 7.0
var color := Color(1.0, 0.4, 0.9)
var life := 4.0 # po kolika sekundách střela sama zmizí


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0xFFFFFFFF # vidí všechny vrstvy (hráč, zdi, ...)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.has_method("take_hit"):
		body.take_hit(global_position)
		queue_free()
	elif body is StaticBody2D:
		queue_free() # zeď
	# přes jiné nepřátele střela prostě proletí


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.5, color.lightened(0.6))
