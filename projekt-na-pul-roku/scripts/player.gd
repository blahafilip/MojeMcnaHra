class_name Player
extends CharacterBody2D
## Hráč: pohyb WASD, sprint na Shift, štít na F, střelba na myš, 3 životy, imunita + zpětná vazba po zásahu.

signal lives_changed(lives: int)
signal died

const SPEED := 200
const MAX_LIVES := 70
const SHOOT_COOLDOWN := 0.1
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

# NOVÉ: štít (klávesa F)
const SHIELD_DURATION := 2.0        # jak dlouho štít drží
const SHIELD_COOLDOWN := 8.0        # za jak dlouho se po vypršení nabije znovu
const SHIELD_SPEED_MULT := 0.7      # se štítem se chodí pomaleji
const SHIELD_RADIUS := 48.0         # velikost bubliny (uprav podle velikosti spritu)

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

# NOVÉ: štít
var _shield_timer := 0.0      # víc než 0 = štít je zapnutý
var _shield_cooldown := 0.0   # víc než 0 = štít se nabíjí
var _shield_flash := 0.0      # krátké zesílení štítu, když zachytí zásah

# Odkaz na náš AnimatedSprite2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var muzzle: Marker2D = $WeaponPivot/Muzzle
@onready var weapon_pivot_rest := weapon_pivot.position
@onready var weapon_sprite_rest := weapon_sprite.position
@onready var muzzle_rest := muzzle.position
@export var starting_weapon: WeaponData
var current_weapon: WeaponData

# Pamatuje si poslední směr, aby postavička po zastavení koukala tam, kam naposledy šla
var posledni_smer := "dopredu"

func equip_weapon(weapon: WeaponData) -> void:
	if weapon == null:
		return

	current_weapon = weapon
	$ShotSound.stream = weapon.shot_sound
	$ShotSound.pitch_scale = weapon.sound_pitch
	weapon_sprite.texture = weapon.texture
	weapon_sprite.position = weapon.sprite_position
	muzzle.position = weapon.muzzle_position

	weapon_sprite_rest = weapon.sprite_position
	muzzle_rest = weapon.muzzle_position
	_update_weapon_aim()

func _ready() -> void:
	add_to_group("player")
	equip_weapon(starting_weapon)

## Klávesa F zapne štít (stačí stisknout, nemusí se držet)
func _unhandled_input(event: InputEvent) -> void:
	if _dead:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		if _shield_timer <= 0.0 and _shield_cooldown <= 0.0:
			_shield_timer = SHIELD_DURATION


func _physics_process(delta: float) -> void:
	if _dead:
		return
		

	# Pohyb: get_vector vrací vektor délky max 1, takže diagonála NENÍ rychlejší.
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# NOVÉ: sprint (Shift) – jen když se hýbeš a nejsi vyčerpaný
	var wants_sprint := Input.is_physical_key_pressed(KEY_SHIFT) and dir != Vector2.ZERO
	var sprinting := wants_sprint and not _exhausted and stamina > 0.0
	var current_speed := SPEED * (SPRINT_MULTIPLIER if sprinting else 1.0)
	if _shield_timer > 0.0:
		current_speed *= SHIELD_SPEED_MULT # se štítem jsi pomalejší
	_update_stamina(sprinting, delta)
	_update_shield(delta)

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

	_update_weapon_aim()
	# Střelba
	_cooldown -= delta
	if current_weapon != null and Input.is_action_pressed("shoot") and _cooldown <= 0.0:
		_shoot()
		_cooldown = current_weapon.shoot_cooldown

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


# NOVÉ: štít – drží SHIELD_DURATION, potom se nabíjí SHIELD_COOLDOWN
func _update_shield(delta: float) -> void:
	if _shield_flash > 0.0:
		_shield_flash -= delta
	if _shield_timer > 0.0:
		_shield_timer -= delta
		if _shield_timer <= 0.0:
			_shield_cooldown = SHIELD_COOLDOWN
	elif _shield_cooldown > 0.0:
		_shield_cooldown -= delta


# NOVÉ: bar staminy, bar štítu a bublina štítu
func _draw() -> void:
	if _dead:
		return

	# Bublina štítu
	if _shield_timer > 0.0:
		var alpha := 0.85 if _shield_flash > 0.0 else 0.5
		if _shield_timer < 0.5 and int(_shield_timer * 10.0) % 2 == 0:
			alpha *= 0.4 # těsně před koncem štít bliká
		var fill_alpha := 0.35 if _shield_flash > 0.0 else 0.15
		draw_circle(Vector2.ZERO, SHIELD_RADIUS, Color(0.3, 0.7, 1.0, fill_alpha))
		draw_arc(Vector2.ZERO, SHIELD_RADIUS, 0.0, TAU, 48, Color(0.4, 0.8, 1.0, alpha), 3.0)

	# Bar staminy
	var pos := Vector2(-BAR_WIDTH / 2.0, BAR_OFFSET_Y)
	draw_rect(Rect2(pos, Vector2(BAR_WIDTH, BAR_HEIGHT)), Color(0, 0, 0, 0.6))
	var fill_color := Color(1.0, 0.45, 0.15) if _exhausted else Color(0.3, 0.9, 0.4)
	var fill_width := BAR_WIDTH * (stamina / MAX_STAMINA)
	draw_rect(Rect2(pos, Vector2(fill_width, BAR_HEIGHT)), fill_color)

	# Bar štítu (pod staminou): svítí = připraven, tmavý = nabíjí se
	var shield_pos := pos + Vector2(0.0, BAR_HEIGHT + 2.0)
	draw_rect(Rect2(shield_pos, Vector2(BAR_WIDTH, 3.0)), Color(0, 0, 0, 0.6))
	var shield_ratio := 1.0
	var shield_color := Color(0.4, 0.8, 1.0)
	if _shield_timer > 0.0:
		shield_ratio = _shield_timer / SHIELD_DURATION
	elif _shield_cooldown > 0.0:
		shield_ratio = 1.0 - _shield_cooldown / SHIELD_COOLDOWN
		shield_color = Color(0.25, 0.4, 0.6)
	draw_rect(Rect2(shield_pos, Vector2(BAR_WIDTH * shield_ratio, 3.0)), shield_color)


func _update_weapon_aim() -> void:
	var aim := to_local(get_global_mouse_position())
	if aim.is_zero_approx():
		return

	var aiming_left := aim.x < 0.0
	var side := -1.0 if aiming_left else 1.0
	weapon_pivot.position.x = weapon_pivot_rest.x * side
	weapon_pivot.rotation = aim.angle()
	weapon_sprite.flip_v = aiming_left
	weapon_sprite.position.y = weapon_sprite_rest.y * side
	muzzle.position.y = muzzle_rest.y * side


func _shoot() -> void:
	if current_weapon.shot_sound:
		$ShotSound.play()
	var forward := weapon_pivot.global_transform.x.normalized()
	var to_cursor := get_global_mouse_position() - muzzle.global_position
	var dir := forward
	# Kurzor za hlavní nesmí otočit střelu zpátky k hráči.
	if to_cursor.dot(forward) > 0.0:
		dir = to_cursor.normalized()
	var projectile_scene := current_weapon.projectile_scene
	if projectile_scene == null:
		projectile_scene = bullet_scene

	var count := current_weapon.projectiles_per_shot
	var spread := deg_to_rad(current_weapon.spread_degrees)
	for i in count:
		var offset := 0.0
		if count > 1:
			offset = lerpf(-spread / 2.0, spread / 2.0, float(i) / float(count - 1))
		var shot_direction := dir.rotated(offset)
		var bullet := projectile_scene.instantiate()
		get_parent().add_child(bullet)
		bullet.global_position = muzzle.global_position
		bullet.direction = shot_direction
		bullet.rotation = shot_direction.angle()
		bullet.speed = current_weapon.bullet_speed
		bullet.damage = current_weapon.damage


## Volá nepřítel při kontaktu. from_pos = pozice nepřítele (kvůli knockbacku).
func take_hit(from_pos: Vector2) -> void:
	if _dead:
		return
	# NOVÉ: štít zachytí zásah (život se neodečte, střela zmizí)
	if _shield_timer > 0.0:
		_shield_flash = 0.2
		_knockback = (global_position - from_pos).normalized() * KNOCKBACK_FORCE * 0.3
		return
	if _immune_timer > 0.0:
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
