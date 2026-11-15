extends Node2D
## Hlavní scéna: vlny nepřátel, skóre, HUD, Game Over.

const POINTS_PER_KILL := 100
const WAVE_PAUSE := 2.0

@export var enemy_scene: PackedScene

@onready var player: Player = $Player
@onready var score_label: Label = $HUD/ScoreLabel
@onready var lives_label: Label = $HUD/LivesLabel
@onready var wave_label: Label = $HUD/WaveLabel
@onready var game_over_label: Label = $HUD/GameOverLabel
@onready var http_request: HTTPRequest = $HTTPRequest

var score := 0
var wave := 0
var enemies_alive := 0
var game_over := false
var game_over_menu_scene: PackedScene = preload("res://scenes/game_over_menu.tscn")

func _ready() -> void:
	player.lives_changed.connect(_on_lives_changed)
	player.died.connect(_on_player_died)
	game_over_label.hide()
	_update_hud()
	_start_next_wave()
	http_request.request_completed.connect(_on_request_completed)


func _unhandled_input(event: InputEvent) -> void:
	if game_over and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


# --- Vlny -----------------------------------------------------------------

## Počet nepřátel ve vlně. TODO: vlna 1 = 5 melee, vlna 2 = 10 (melee + ranged),
## vlna 3 = boss, potom endless režim. Zatím jen jednoduchý vzorec.
func _enemy_count_for_wave(w: int) -> int:
	return 5 + (w - 1) * 3


func _start_next_wave() -> void:
	if game_over:
		return
	wave += 1
	_update_hud()
	for i in _enemy_count_for_wave(wave):
		_spawn_enemy()


func _spawn_enemy() -> void:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.global_position = _random_spawn_position()
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	enemies_alive += 1


## Náhodná pozice u okraje arény, dost daleko od hráče.
func _random_spawn_position() -> Vector2:
	var r := Arena.RECT.grow(-30.0)
	var pos := Vector2.ZERO
	for attempt in 20:
		match randi() % 4:
			0: pos = Vector2(randf_range(r.position.x, r.end.x), r.position.y)
			1: pos = Vector2(randf_range(r.position.x, r.end.x), r.end.y)
			2: pos = Vector2(r.position.x, randf_range(r.position.y, r.end.y))
			3: pos = Vector2(r.end.x, randf_range(r.position.y, r.end.y))
		if pos.distance_to(player.global_position) > 300.0:
			break
	return pos


func _on_enemy_died(_enemy: Enemy) -> void:
	score += POINTS_PER_KILL
	enemies_alive -= 1
	_update_hud()
	if enemies_alive <= 0 and not game_over:
		# TODO: tady nabídnout výběr nové zbraně (menu), pak teprve další vlna
		await get_tree().create_timer(WAVE_PAUSE).timeout
		_start_next_wave()


# --- Hráč / HUD -----------------------------------------------------------

func _on_lives_changed(_lives: int) -> void:
	_update_hud()


func _on_player_died() -> void:
	game_over = true
	# TODO: formulář na přezdívku + odeslání skóre na zapis.php (HTTPRequest)
	
	var menu = game_over_menu_scene.instantiate()
	menu.final_score = score # Předáme aktuální skóre do menu
	add_child(menu)
	
	menu.score_submitted.connect(func(player_name: String):
		odeslat_skore(player_name, score, "endless")
		)

func _update_hud() -> void:
	score_label.text = "Skóre: %d" % score
	lives_label.text = "Životy: %d" % player.lives
	wave_label.text = "Vlna: %d" % wave


# Tuto funkci si můžeš zavolat kdykoliv, když hra skončí (např. při Game Over)
func odeslat_skore(jmeno_hrace: String, skore: int, rezim_hry: String) -> void:
	var url = "http://localhost/cambal/survival-arena/save_score.php"
	
	var body = "jmeno=" + jmeno_hrace.uri_encode() + "&skore=" + str(skore) + "&rezim=" + rezim_hry.uri_encode()
	var headers = ["Content-Type: application/x-www-form-urlencoded"]
	
	var error = http_request.request(url, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		print("Chyba: Nepodařilo se odeslat HTTP požadavek!")

# Tato funkce zpracuje odpověď ze serveru (zavolá se sama po odeslání)
func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		print("Úspěch! Odpověď ze serveru: ", body.get_string_from_utf8())
	else:
		print("Chyba serveru, HTTP kód: ", response_code)
