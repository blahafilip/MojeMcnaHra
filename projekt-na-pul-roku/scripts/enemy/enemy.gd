class_name Enemy
extends CharacterBody2D
## Nepřítel: pronásleduje hráče, způsobuje poškození při kontaktu.
## Druh nepřítele (kind) určuje rychlost, životy a schopnost:
##  BASIC   – obyčejný, jen běží k hráči
##  RUNNER  – rychlík, málo životů
##  DASHER  – chvilku se zastaví a pak se prudce rozběhne na hráče (výpad)
##  SHOOTER – drží odstup a střílí
##  MINION  – malý a rychlý, 1 život (vyvolává ho boss)
##  BOSS    – obří, hodně životů, vyvolává miniony a používá 3 útoky:
##            kruh střel, velká koule, kulomet
##  BOMBER  – kamikadze: doběhne k hráči, zastaví se, zabliká a vybuchne
##  BLINKER – přízrak: po chvíli zmizí a objeví se hráči za zády / vedle něj
##  TANK    – pomalý obrněnec s hodně životy, střílí kruh střel, pod 50 % zuří

signal died(enemy)

enum Kind { BASIC, RUNNER, DASHER, SHOOTER, MINION, BOSS, BOMBER, BLINKER, TANK }

const DAMAGE := 1
const BOSS_BAR_Y := -30.0 # výška baru života bosse nad středem (uprav podle sprite)

# --- Ladění bosse ---
const RING_BULLETS := 12        # počet střel v kruhu (12 = mezery 30°, je kudy proklouznout)
const RING_SPEED := 220.0
const ORB_SPEED := 190.0        # rychlost velké koule
const ORB_SPEED_P2 := 240.0     # ve druhé fázi (pod 50 % života)
const ORB_RADIUS := 30.0
const GUN_DURATION := 2.5       # jak dlouho kulomet střílí (sprint hráče vydrží ~2.9 s)
const GUN_INTERVAL := 0.1       # prodleva mezi výstřely
const GUN_INTERVAL_P2 := 0.07
const GUN_BULLET_SPEED := 340.0 # pomalejší než sprint hráče (416), rychlejší než chůze (260)
const MINION_SPEED := 235.0

# --- Ladění nových nepřátel ---
const BOMB_FUSE_DISTANCE := 75.0 # na jakou vzdálenost od hráče se zapálí zápalná šňůra
const BOMB_FUSE_TIME := 0.6      # jak dlouho bliká před výbuchem
const BOMB_RADIUS := 110.0       # dosah výbuchu
const BLINK_WINDUP := 0.5        # jak dlouho vybledá před teleportem
const BLINK_PAUSE := 0.4         # jak dlouho po teleportu stojí (čas na reakci)
const BLINK_MIN_DIST := 240.0    # kde se objeví vůči hráči (min / max vzdálenost)
const BLINK_MAX_DIST := 320.0
const TANK_RAGE_SPEED := 1.9     # o kolik zrychlí, když zuří
const TANK_RING_BULLETS := 8     # střely tanku v kruhu (mezery 45°)

## Druh se nastavuje PŘED přidáním do scény: enemy.kind = Enemy.Kind.DASHER
@export var kind: Kind = Kind.BASIC

var speed := 140.0
var lives := 3
var max_lives := 3
var self_destructed := false # kamikadze, který vybuchl sám (za to nejsou body)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
var player: CharacterBody2D = null
var posledni_smer := "dopredu"

var _flash_tween: Tween
var _tint := Color.WHITE

# stav schopností
var _ability_timer := 0.0
var _state := "chase"
var _state_timer := 0.0
var _dash_dir := Vector2.ZERO
var _strafe := 1.0
var _blink_on := false
var _blink_timer := 0.0
var _boom_t := 0.0
var _enraged := false

# stav bosse
var _boss_attack := ""
var _attack_cooldown := 2.5
var _gun_timer := 0.0
var _ring2_timer := 0.0
var _ring2_offset := 0.0


func _ready() -> void:
	add_to_group("enemies")
	# Automaticky si najde hráče ve scéně podle skupiny
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]

	_apply_kind()
	lives = max_lives
	animated_sprite.modulate = _tint
	_strafe = 1.0 if randf() < 0.5 else -1.0


## Nastaví rychlost, životy, barvu a velikost podle druhu
func _apply_kind() -> void:
	match kind:
		Kind.BASIC:
			pass # výchozí hodnoty
		Kind.RUNNER:
			speed = 230.0
			max_lives = 2
			_tint = Color(1.0, 0.9, 0.3)
		Kind.DASHER:
			speed = 120.0
			max_lives = 4
			_tint = Color(1.0, 0.6, 0.2)
			_ability_timer = randf_range(1.0, 2.5)
		Kind.SHOOTER:
			speed = 110.0
			max_lives = 3
			_tint = Color(0.75, 0.45, 1.0)
			_ability_timer = randf_range(0.5, 1.5)
		Kind.MINION:
			speed = MINION_SPEED
			max_lives = 1
			_tint = Color(0.6, 1.0, 0.6)
			scale = Vector2(0.65, 0.65)
			add_to_group("minions")
		Kind.BOSS:
			speed = 70.0
			max_lives = 60
			_tint = Color(0.7, 0.7, 0.85)
			scale = Vector2(3.0, 3.0)
			_ability_timer = 4.0   # první vyvolání miniónů
			_attack_cooldown = 2.5 # první útok
		Kind.BOMBER:
			speed = 175.0
			max_lives = 2
			_tint = Color(1.0, 0.5, 0.2)
			scale = Vector2(0.9, 0.9)
		Kind.BLINKER:
			speed = 140.0
			max_lives = 3
			_tint = Color(0.5, 0.9, 1.0)
			_ability_timer = randf_range(2.0, 4.0)
		Kind.TANK:
			speed = 75.0
			max_lives = 14
			_tint = Color(0.5, 0.55, 0.7)
			scale = Vector2(1.5, 1.5)
			_ability_timer = randf_range(2.5, 4.5)


func _physics_process(delta: float) -> void:
	if _state == "boom":
		return # kamikadze už vybuchl, zbývá jen doznívající efekt
	if not player or not is_instance_valid(player):
		return

	# Výpočet směru k hráči
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized()
	var move_dir := dir
	var move_speed := speed

	# --- SCHOPNOSTI PODLE DRUHU ---
	match kind:
		Kind.SHOOTER:
			if dist > 380.0:
				move_dir = dir                       # moc daleko -> přiblíž se
			elif dist < 260.0:
				move_dir = -dir                      # moc blízko -> couvej
			else:
				move_dir = dir.orthogonal() * _strafe # ideální vzdálenost -> kruž kolem
				move_speed = speed * 0.6
			_ability_timer -= delta
			if _ability_timer <= 0.0:
				_shoot(dir, 300.0)
				_ability_timer = 1.7

		Kind.DASHER:
			match _state:
				"chase":
					_ability_timer -= delta
					if _ability_timer <= 0.0 and dist < 480.0:
						_state = "windup" # nachystá se (zastaví a zasvítí)
						_state_timer = 0.5
						_dash_dir = dir
						animated_sprite.modulate = Color(2.5, 2.5, 1.0)
				"windup":
					move_speed = 0.0
					_state_timer -= delta
					if _state_timer <= 0.0:
						_state = "dash"
						_state_timer = 0.4
				"dash":
					move_dir = _dash_dir
					move_speed = 560.0
					_state_timer -= delta
					if _state_timer <= 0.0:
						_state = "chase"
						_ability_timer = 3.0
						animated_sprite.modulate = _tint

		Kind.BOMBER:
			match _state:
				"chase":
					if dist < BOMB_FUSE_DISTANCE:
						_state = "fuse" # zastaví se a bliká, pak vybuchne
						_state_timer = BOMB_FUSE_TIME
						queue_redraw()  # ukáže se dosah výbuchu
				"fuse":
					move_speed = 0.0
					_state_timer -= delta
					_blink_timer -= delta
					if _blink_timer <= 0.0:
						_blink_timer = 0.1
						_blink_on = not _blink_on
						animated_sprite.modulate = Color(2.5, 2.5, 2.5) if _blink_on else _tint
					if _state_timer <= 0.0:
						_explode()
						return

		Kind.BLINKER:
			match _state:
				"chase":
					_ability_timer -= delta
					if _ability_timer <= 0.0:
						_state = "windup"
						_state_timer = BLINK_WINDUP
				"windup": # vybledne a zmizí
					move_speed = 0.0
					_state_timer -= delta
					var fade := clampf(_state_timer / BLINK_WINDUP, 0.0, 1.0)
					animated_sprite.modulate = Color(_tint.r, _tint.g, _tint.b, 0.15 + 0.85 * fade)
					if _state_timer <= 0.0:
						_teleport()
						_state = "reappear"
						_state_timer = BLINK_PAUSE
				"reappear": # objeví se a chvilku stojí
					move_speed = 0.0
					_state_timer -= delta
					var appear := 1.0 - clampf(_state_timer / BLINK_PAUSE, 0.0, 1.0)
					animated_sprite.modulate = Color(_tint.r, _tint.g, _tint.b, 0.3 + 0.7 * appear)
					if _state_timer <= 0.0:
						animated_sprite.modulate = _tint
						_state = "chase"
						_ability_timer = randf_range(3.0, 5.0)

		Kind.TANK:
			if not _enraged and lives <= max_lives / 2:
				_enraged = true # pod 50 % života zuří: je rychlejší a střílí častěji
				speed *= TANK_RAGE_SPEED
				_tint = Color(1.0, 0.45, 0.4)
				animated_sprite.modulate = _tint
				move_speed = speed
			match _state:
				"chase":
					_ability_timer -= delta
					if _ability_timer <= 0.0:
						_state = "windup" # zastaví se a zasvítí
						_state_timer = 0.7
						animated_sprite.modulate = Color(2.0, 2.0, 2.0)
				"windup":
					move_speed = 0.0
					_state_timer -= delta
					if _state_timer <= 0.0:
						_ring(TANK_RING_BULLETS, randf() * TAU, 200.0, Color(0.6, 0.7, 1.0))
						_state = "chase"
						_ability_timer = 3.0 if _enraged else 5.0
						animated_sprite.modulate = _tint

		Kind.BOSS:
			# Vyvolávání miniónů běží nezávisle na útocích
			_ability_timer -= delta
			if _ability_timer <= 0.0:
				_summon_minions(3)
				_ability_timer = 8.0

			# Druhý kruh střel (jen ve fázi 2), spustí se se zpožděním po prvním
			if _ring2_timer > 0.0:
				_ring2_timer -= delta
				if _ring2_timer <= 0.0:
					_radial_burst(_ring2_offset)

			match _state:
				"chase":
					_attack_cooldown -= delta
					if _attack_cooldown <= 0.0:
						_start_boss_attack()
				"windup": # boss se zastaví a zasvítí barvou útoku
					move_speed = 0.0
					_state_timer -= delta
					if _state_timer <= 0.0:
						_state = "attack"
						_begin_boss_attack(dir)
				"attack":
					move_speed = 0.0
					_state_timer -= delta
					if _boss_attack == "gun":
						_gun_timer -= delta
						if _gun_timer <= 0.0:
							_gun_timer = GUN_INTERVAL_P2 if _is_phase2() else GUN_INTERVAL
							_fire_gun_bullet(dir)
					if _state_timer <= 0.0:
						_state = "chase"
						_attack_cooldown = 1.2 if _is_phase2() else 2.2
						animated_sprite.modulate = _tint

	velocity = move_dir * move_speed
	move_and_slide()

	# --- PŘEPÍNÁNÍ ANIMACÍ PRO NEPŘÍTELE ---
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
	# --------------------------------------

	# Zranění hráče při kontaktu
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider and collider.has_method("take_hit"):
			collider.take_hit(global_position)


# --- Kamikadze -----------------------------------------------------------

## Výbuch: zraní hráče v dosahu a nepřítel zmizí (za to nejsou body)
func _explode() -> void:
	get_tree().call_group("explosion_sound", "play")
	self_destructed = true
	_state = "boom"
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	animated_sprite.visible = false
	if player and is_instance_valid(player) and global_position.distance_to(player.global_position) <= BOMB_RADIUS:
		player.take_hit(global_position)
	died.emit(self)
	var tween := create_tween()
	tween.tween_method(_set_boom, 0.0, 1.0, 0.3)
	tween.tween_callback(queue_free)


func _set_boom(t: float) -> void:
	_boom_t = t
	queue_redraw()


# --- Přízrak -------------------------------------------------------------

## Přenese se do blízkosti hráče (ale ne mimo arénu)
func _teleport() -> void:
	var angle := randf() * TAU
	var target := player.global_position + Vector2.from_angle(angle) * randf_range(BLINK_MIN_DIST, BLINK_MAX_DIST)
	var r := Arena.RECT.grow(-50.0)
	target.x = clampf(target.x, r.position.x, r.end.x)
	target.y = clampf(target.y, r.position.y, r.end.y)
	global_position = target


# --- Útoky bosse -------------------------------------------------------

func _is_phase2() -> bool:
	return lives <= max_lives / 2


## Vybere další útok (nikdy ne dvakrát za sebou) a začne ho "nabíjet"
func _start_boss_attack() -> void:
	var options: Array[String] = ["radial", "orb", "gun"]
	options.erase(_boss_attack)
	_boss_attack = options.pick_random()
	_state = "windup"
	match _boss_attack:
		"radial": # oranžová záře
			_state_timer = 0.8
			animated_sprite.modulate = Color(2.0, 1.3, 0.4)
		"orb": # modrá záře
			_state_timer = 0.9
			animated_sprite.modulate = Color(0.5, 0.8, 2.5)
		"gun": # červená záře
			_state_timer = 0.9
			animated_sprite.modulate = Color(2.5, 0.5, 0.5)


## Nabíjení skončilo -> útok se provede
func _begin_boss_attack(dir: Vector2) -> void:
	match _boss_attack:
		"radial":
			var offset := randf() * TAU
			_radial_burst(offset)
			_state_timer = 0.5
			if _is_phase2():
				# druhý kruh pootočený o půl mezery, vyletí chvilku po prvním
				_ring2_offset = offset + TAU / RING_BULLETS / 2.0
				_ring2_timer = 0.6
				_state_timer = 1.2
		"orb":
			var orb_speed := ORB_SPEED_P2 if _is_phase2() else ORB_SPEED
			_shoot(dir, orb_speed, ORB_RADIUS, Color(0.4, 0.6, 1.0), 7.0)
			_state_timer = 0.6
		"gun":
			_state_timer = GUN_DURATION
			_gun_timer = 0.0


## 1) Kruh střel do všech stran (mezi střelami je místo na uhnutí)
func _radial_burst(offset: float) -> void:
	_ring(RING_BULLETS, offset, RING_SPEED, Color(1.0, 0.6, 0.2))


## 3) Kulomet: míří vždy na hráčovu AKTUÁLNÍ pozici (nepředbíhá ho).
## Střely jsou pomalejší než sprint hráče, takže se před nimi dá utéct.
func _fire_gun_bullet(dir: Vector2) -> void:
	var aim := dir.rotated(randf_range(-0.07, 0.07))
	_shoot(aim, GUN_BULLET_SPEED, 6.0, Color(1.0, 0.85, 0.2), 5.0)


# --- Společné schopnosti ---------------------------------------------------

## Kruh střel rovnoměrně do všech stran
func _ring(count: int, offset: float, ring_speed: float, color: Color) -> void:
	for i in count:
		_shoot(Vector2.from_angle(offset + TAU * i / count), ring_speed, 8.0, color)


func _shoot(dir: Vector2, projectile_speed: float, radius := 7.0, color := Color(1.0, 0.4, 0.9), life := 4.0) -> void:
	var bullet := EnemyProjectile.new()
	bullet.direction = dir
	bullet.speed = projectile_speed
	bullet.radius = radius
	bullet.color = color
	bullet.life = life
	get_parent().add_child(bullet)
	bullet.global_position = global_position + dir * 28.0 * scale.x


func _summon_minions(count: int) -> void:
	if get_tree().get_nodes_in_group("minions").size() >= 9:
		return # ať se jich nenasype příliš
	var scene := load(scene_file_path) as PackedScene
	if scene == null:
		return
	for i in count:
		var minion: Enemy = scene.instantiate()
		minion.kind = Kind.MINION
		get_parent().add_child(minion)
		minion.global_position = global_position + Vector2.from_angle(randf() * TAU) * 120.0


# --- Zásah ----------------------------------------------------------------

## Volá se, když nepřítele zasáhne střela hráče
func take_damage(amount: int) -> void:
	if lives <= 0 or _state == "boom":
		return
	lives -= amount
	_flash_red()
	queue_redraw()
	if lives <= 0:
		died.emit(self)
		queue_free() # Zničí nepřítele


## Krátké zčervenání po zásahu
func _flash_red() -> void:
	if _flash_tween:
		_flash_tween.kill() # při rychlé střelbě začne flash znovu
	modulate = Color(1.0, 0.2, 0.2)
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.15)


## Bar života bosse, varování před výbuchem a výbuch kamikadze
func _draw() -> void:
	if kind == Kind.BOSS:
		var width := 44.0
		draw_rect(Rect2(-width / 2.0, BOSS_BAR_Y, width, 5.0), Color(0, 0, 0, 0.7))
		var ratio := float(max(lives, 0)) / float(max_lives)
		draw_rect(Rect2(-width / 2.0, BOSS_BAR_Y, width * ratio, 5.0), Color(0.9, 0.2, 0.2))
	elif kind == Kind.BOMBER:
		var local_radius := BOMB_RADIUS / scale.x # kreslí se v lokálních souřadnicích
		if _state == "fuse":
			# dosah výbuchu, ať hráč ví, kam nemá stát
			draw_arc(Vector2.ZERO, local_radius, 0.0, TAU, 48, Color(1.0, 0.2, 0.1, 0.7), 2.0)
		elif _state == "boom":
			draw_circle(Vector2.ZERO, local_radius * _boom_t, Color(1.0, 0.55, 0.15, 0.6 * (1.0 - _boom_t)))
			draw_arc(Vector2.ZERO, local_radius * _boom_t, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, 1.0 - _boom_t), 3.0)
