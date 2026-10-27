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

# Odkaz na náš AnimatedSprite2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

# Pamatuje si poslední směr, aby postavička po zastavení koukala tam, kam naposledy šla
var posledni_smer := "dopredu"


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

	# --- PŘEPÍNÁNÍ ANIMACÍ PODLE SMĚRU ---
	if dir != Vector2.ZERO:
		# Upřednostníme horizontální pohyb, nebo vertikální podle toho, co je větší
		if abs(dir.x) > abs(dir.y):
			if dir.x < 0:
				posledni_smer = "leva"
			else:
				posledni_smer = "prava"
		else:
			if dir.y < 0:
				posledni_smer = "dozadu"
			else:
				posledni_smer = "dopredu"
		
		animated_sprite.play(posledni_smer)
	else:
		# Když hráč stojí, přehraje se animace podle posledního směru
		animated_sprite.play(posledni_smer)
	# ------------------------------------

	# Střelba
	_cooldown -= delta
	if Input.is_action_pressed("shoot") and _cooldown <= 0.0:
		_shoot()
		_cooldown = SHOOT_COOLDOWN

	# Imunita
	if _immune_timer > 0.0:
		_immune_timer -= delta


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


## Barevný flash (modulace barvy) při zranění
func _flash() -> void:
	modulate = Color(1.0, 0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, IMMUNITY_TIME * 0.5)
