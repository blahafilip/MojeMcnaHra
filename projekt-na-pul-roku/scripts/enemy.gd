class_name Enemy
extends CharacterBody2D
## Melee nepřítel: jde přímo k hráči, při kontaktu mu ubere život.
## smer = (pozice_hrace - pozice_nepritele), normalizovat, jít tím směrem.

signal died(enemy: Enemy)

@export var speed := 90.0
@export var max_hp := 3

const CONTACT_DISTANCE := 28.0

var hp := max_hp
var _player: Player


func _ready() -> void:
	hp = max_hp
	_player = get_tree().get_first_node_in_group("player") as Player


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var dir := (_player.global_position - global_position).normalized()
	velocity = dir * speed
	move_and_slide()

	if global_position.distance_to(_player.global_position) < CONTACT_DISTANCE:
		_player.take_hit(global_position)


func take_damage(amount: int) -> void:
	hp -= amount
	modulate = Color(3.0, 3.0, 3.0) # krátký bílý záblesk
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.12)
	if hp <= 0:
		died.emit(self)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 14.0, Color(0.9, 0.25, 0.25))
