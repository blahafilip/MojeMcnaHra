class_name Player
extends CharacterBody2D
## Hráč: pohyb WASD, sprint na Shift, střelba na myš, 3 životy, imunita + zpětná vazba po zásahu.

signal lives_changed(lives: int)
signal died

const SPEED := 150
const MAX_LIVES := 3
const SHOOT_COOLDOWN := 0.25
const BULLET_SPEED := 700.0
const BULLET_DAMAGE := 1
const IMMUNITY_TIME := 1.0
const KNOCKBACK_FORCE := 600.0
const KNOCKBACK_DECAY := 2500.0

# NOVÉ: sprint a stamina
const SPRINT_MULTIPLIER := 1.6      # o kolik je sprint rychlejší
const MAX_STAMINA := 100.0
const STAMINA_DRAIN := 35.0         # ztráta za sekundu při sprintu
const STAMINA_REGEN := 20.0         # obnova za sekundu
const STAMINA_REGEN_DELAY := 0.8    # pauza po sprintu, než se začne obnovovat
const EXHAUST_RECOVER := 25.0       # po vyčerpání jde sprintovat až od téhle hodnoty

# NOVÉ: vzhled baru nad hráčem (uprav podle velikosti spritu)
const BAR_WIDTH := 40.0
const BAR_HEIGHT := 5.0
const BAR_OFFSET_Y := -50.0         # čím víc záporné, tím výš nad hlavou

@export var bullet_scene: PackedScene

var lives := MAX_LIVES
var _cooldown := 0.0
var _immune_timer := 0.0
var _knockback := Vector2.ZERO
var _dead := false

# NOVÉ
var stamina := MAX_STAMINA
var _regen_delay := 0.0
var _exhausted := false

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

	# NOVÉ: sprint (Shift) – jen když se hýbeš a nejsi vyčerpaný
	var wants_sprint := Input.is_physical_key_pressed(KEY_SHIFT) and dir != Vector2.ZERO
	var sprinting := wants_sprint and not _exhausted and stamina > 0.0
	var current_speed := SPEED * (SPRINT_MULTIPLIER if sprinting else 1.0)
	_update_stamina(sprinting, delta)

	velocity = dir * current_speed + _knockback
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
	# NOVÉ: při sprintu se animace přehrává rychleji
	animated_sprite.speed_scale = 1.5 if sprinting else 1.0
	# ------------------------------------

	# Střelba
	_cooldown -= delta
	if Input.is_action_pressed("shoot") and _cooldown <= 0.0:
		_shoot()
		_cooldown = SHOOT_COOLDOWN

	# Imunita
	if _immune_timer > 0.0:
		_immune_timer -= delta


# NOVÉ: stamina – při sprintu ubývá, po krátké pauze se obnovuje
func _update_stamina(sprinting: bool, delta: float) -> void:
	if sprinting:
		stamina = max(stamina - STAMINA_DRAIN * delta, 0.0)
		_regen_delay = STAMINA_REGEN_DELAY
		if stamina <= 0.0:
			_exhausted = true
	elif _regen_delay > 0.0:
		_regen_delay -= delta
	else:
		stamina = min(stamina + STAMINA_REGEN * delta, MAX_STAMINA)
		if _exhausted and stamina >= EXHAUST_RECOVER:
			_exhausted = false
	queue_redraw()


# NOVÉ: bar staminy nad hráčem
func _draw() -> void:
	if _dead:
		return
	var pos := Vector2(-BAR_WIDTH / 2.0, BAR_OFFSET_Y)
	draw_rect(Rect2(pos, Vector2(BAR_WIDTH, BAR_HEIGHT)), Color(0, 0, 0, 0.6))
	var fill_color := Color(1.0, 0.45, 0.15) if _exhausted else Color(0.3, 0.9, 0.4)
	var fill_width := BAR_WIDTH * (stamina / MAX_STAMINA)
	draw_rect(Rect2(pos, Vector2(fill_width, BAR_HEIGHT)), fill_color)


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
		queue_redraw() # NOVÉ: schová bar po smrti


## Barevný flash (modulace barvy) při zranění
func _flash() -> void:
	modulate = Color(1.0, 0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, IMMUNITY_TIME * 0.5)
