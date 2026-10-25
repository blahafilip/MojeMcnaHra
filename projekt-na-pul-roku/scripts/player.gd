class_name Player
extends CharacterBody2D
## Hráč: pohyb WASD, střelba na myš, 3 životy, imunita + zpětná vazba po zásahu.

signal lives_changed(lives: int)
signal died

const SPEED := 260.0
const MAX_LIVES := 3
const SHOOT_COOLDOWN := 0.25
const BULLET_SPEED := 700.0
const BULLET_DAMAGE := 1
const IMMUNITY_TIME := 1.0
const KNOCKBACK_FORCE := 600.0
const KNOCKBACK_DECAY := 2500.0

@export var bullet_scene: PackedScene

var lives := MAX_LIVES
var _cooldown := 0.0
var _immune_timer := 0.0
var _knockback := Vector2.ZERO
var _dead := false


func _ready() -> void:
	add_to_group("player")


func _physics_process(delta: float) -> void:
	if _dead:
		return

	# Pohyb: get_vector vrací vektor délky max 1, takže diagonála NENÍ rychlejší.
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	move_and_slide()

	# Střelba
	_cooldown -= delta
	if Input.is_action_pressed("shoot") and _cooldown <= 0.0:
		_shoot()
		_cooldown = SHOOT_COOLDOWN

	# Imunita
	if _immune_timer > 0.0:
		_immune_timer -= delta

	queue_redraw() # překreslit kvůli míření


func _shoot() -> void:
	var dir := (get_global_mouse_position() - global_position).normalized()
	var bullet := bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = global_position + dir * 20.0
	bullet.direction = dir
	bullet.speed = BULLET_SPEED
	bullet.damage = BULLET_DAMAGE


## Volá nepřítel při kontaktu. from_pos = pozice nepřítele (kvůli knockbacku).
func take_hit(from_pos: Vector2) -> void:
	if _dead or _immune_timer > 0.0:
		return
	lives -= 1
	_immune_timer = IMMUNITY_TIME
	_knockback = (global_position - from_pos).normalized() * KNOCKBACK_FORCE
	_flash()
	lives_changed.emit(lives)
	if lives <= 0:
		_dead = true
		velocity = Vector2.ZERO
		died.emit()
		queue_redraw()


## Barevný flash (modulace barvy) – TODO: zvuk zásahu a screen shake kamery.
func _flash() -> void:
	modulate = Color(1.0, 0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, IMMUNITY_TIME * 0.5)


func _draw() -> void:
	if _dead:
		draw_circle(Vector2.ZERO, 14.0, Color(0.3, 0.3, 0.3))
		return
	draw_circle(Vector2.ZERO, 14.0, Color(0.3, 0.7, 1.0))
	draw_line(Vector2.ZERO, get_local_mouse_position().normalized() * 24.0, Color.WHITE, 3.0)
