class_name Enemy
extends CharacterBody2D
## Nepřítel: pronásleduje hráče, způsobuje poškození při kontaktu.

signal died(enemy)

const SPEED := 140.0
const DAMAGE := 1
var lives := 3

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
var player: CharacterBody2D = null
var posledni_smer := "dopredu"
var _flash_tween: Tween


func _ready() -> void:
	add_to_group("enemies")
	# Automaticky si najde hráče ve scéně podle skupiny
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]


func _physics_process(_delta: float) -> void:
	if not player or not is_instance_valid(player):
		return

	# Výpočet směru k hráči
	var dir := (player.global_position - global_position).normalized()
	velocity = dir * SPEED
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


## Volá se, když nepřítele zasáhne střela hráče
func take_damage(amount: int) -> void:
	lives -= amount
	_flash_red()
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
