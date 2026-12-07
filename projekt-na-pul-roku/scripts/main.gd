extends Node2D
## Hlavní scéna: vlny nepřátel (endless) / kampaň, skóre, HUD, Game Over.

const POINTS_PER_KILL := 100
const CRYSTAL_CHANCE := 0.18
const WAVE_PAUSE := 2.0
const ENDLESS_SPAWN_INTERVAL := 0.1
const SHOTGUN = preload("res://assets/weapon/shotgun.tres")
const RIFLE = preload("res://assets/weapon/rifle.tres")
const SMG = preload("res://assets/weapon/smg.tres")
const RPG = preload("res://assets/weapon/rpg.tres")

@export var enemy_scene: PackedScene
@export var score_url := "http://localhost/blaha/survival-arena/save_score.php"

@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var score_label: Label = $HUD/ScoreLabel
@onready var hearts: Hearts = $HUD/Hearts
@onready var wave_label: Label = $HUD/WaveLabel
@onready var game_over_label: Label = $HUD/GameOverLabel
@onready var http_request: HTTPRequest = $HTTPRequest
@onready var weapon_choice: WeaponChoice = $HUD/WeaponChoice

var score := 0
var wave := 0
var enemies_alive := 0
var game_over := false
var game_over_menu_scene: PackedScene = preload("res://scenes/game_over_menu.tscn")
var result_menu: GameOverMenu

var hit_flash: HitFlash

# Kampaň
var is_campaign := false
var campaign: CampaignManager
var _banner_id := 0


func _ready() -> void:
	is_campaign = GameState.mode == GameState.Mode.CAMPAIGN

	# Červené zablikání okrajů obrazovky při zásahu (endless i kampaň)
	hit_flash = HitFlash.new()
	hud.add_child(hit_flash)
	hud.move_child(hit_flash, 0) # pod ostatní texty HUD

	player.lives_changed.connect(_on_lives_changed)
	hearts.set_lives(player.lives)
	player.died.connect(_on_player_died)
	http_request.request_completed.connect(_on_request_completed)
	weapon_choice.weapon_selected.connect(_on_weapon_selected)
	http_request.process_mode = Node.PROCESS_MODE_ALWAYS
	http_request.timeout = 10.0
	game_over_label.hide()

	if is_campaign:
		_setup_campaign()
	else:
		_update_hud()
		_start_next_wave()


func _process(_delta: float) -> void:
	# V kampani je mapa větší než obrazovka, kamera sleduje hráče
	if is_campaign:
		camera.global_position = player.global_position


# --- Kampaň ----------------------------------------------------------------

func _setup_campaign() -> void:
	var rect := Arena.RECT

	# Hráč začíná uprostřed velké mapy
	player.global_position = rect.get_center()

	# Kamera nevyjede za zdi mapy
	camera.global_position = player.global_position
	camera.limit_left = int(rect.position.x - Arena.WALL_THICKNESS)
	camera.limit_top = int(rect.position.y - Arena.WALL_THICKNESS)
	camera.limit_right = int(rect.end.x + Arena.WALL_THICKNESS)
	camera.limit_bottom = int(rect.end.y + Arena.WALL_THICKNESS)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0

	# Manažer vln (rojnice -> ... -> boss)
	campaign = CampaignManager.new()
	campaign.enemy_scene = enemy_scene
	campaign.arena_rect = rect
	add_child(campaign)
	campaign.wave_started.connect(_on_campaign_wave_started)
	campaign.enemy_killed.connect(_on_campaign_enemy_killed)
	campaign.wave_cleared.connect(_on_campaign_wave_cleared)
	campaign.campaign_completed.connect(_on_campaign_completed)

	# Šipky na okraji obrazovky ukazují, kde jsou nepřátelé mimo záběr
	var indicator := EnemyIndicator.new()
	hud.add_child(indicator)
	hud.move_child(indicator, 0) # pod ostatní texty HUD

	_update_hud()
	campaign.start()


func _on_campaign_wave_started(w: int, total: int, wave_name: String) -> void:
	if w == total:
		$Music.play_track(preload("res://assets/sounds/Bitcade-Music-06-Boss.wav"))
	wave = w
	_update_hud()
	_show_banner(wave_name)


func _on_campaign_enemy_killed(enemy: Enemy) -> void:
	if game_over:
		return
	score += CampaignManager.points_for(enemy)
	_try_drop_crystal(enemy)
	_update_hud()


func _on_campaign_wave_cleared(completed_wave: int) -> void:
	if completed_wave < campaign.total_waves():
		_offer_weapons(completed_wave)


func _on_campaign_completed() -> void:
	_show_end_screen("BOSS PORAŽEN!\nKAMPAŇ DOKONČENA!")


## Nápis uprostřed obrazovky na chvilku (název vlny apod.)
func _show_banner(text: String, seconds := 2.0) -> void:
	_banner_id += 1
	var id := _banner_id
	game_over_label.text = text
	game_over_label.show()
	await get_tree().create_timer(seconds).timeout
	if id == _banner_id and not game_over:
		game_over_label.hide()


# --- Vlny (endless) --------------------------------------------------------

## Počet nepřátel ve vlně. Zatím jen jednoduchý vzorec.
func _enemy_count_for_wave(w: int) -> int:
	return 5 + (w - 1) * 3


func _start_next_wave() -> void:
	if game_over:
		return
	wave += 1
	enemies_alive = _enemy_count_for_wave(wave)
	_update_hud()
	var count := enemies_alive
	for i in count:
		_spawn_enemy()
		if i < count - 1:
			await get_tree().create_timer(ENDLESS_SPAWN_INTERVAL, false).timeout
			if game_over:
				return


func _spawn_enemy() -> void:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.global_position = _random_spawn_position()
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)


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


func _on_enemy_died(enemy: Enemy) -> void:
	if game_over:
		return
	score += POINTS_PER_KILL
	_try_drop_crystal(enemy)
	enemies_alive -= 1
	_update_hud()
	if enemies_alive == 0:
		_finish_endless_wave.call_deferred()


func _finish_endless_wave() -> void:
	if game_over:
		return
	if wave % 2 == 0:
		_offer_weapons(wave)
	else:
		_wait_for_next_endless_wave()


func _wait_for_next_endless_wave() -> void:
	await get_tree().create_timer(WAVE_PAUSE, false).timeout
	_start_next_wave()


# --- Krystaly ------------------------------------------------------------

func _try_drop_crystal(enemy: Enemy) -> void:
	if enemy.self_destructed or enemy.kind == Enemy.Kind.BOSS:
		return
	if randf() < CRYSTAL_CHANCE:
		# Při zpracování kolize počkáme s přidáním dalšího objektu.
		_spawn_crystal.call_deferred(enemy.global_position)


func _spawn_crystal(drop_position: Vector2) -> void:
	if game_over:
		return
	var crystal := Crystal.new()
	crystal.points = Crystal.COLORS.keys().pick_random()
	crystal.position = to_local(drop_position)
	crystal.collected.connect(_on_crystal_collected)
	add_child(crystal)


func _on_crystal_collected(points: int) -> void:
	if game_over:
		return
	$CrystalSound.play()
	score += points
	_update_hud()


# --- Výběr zbraně --------------------------------------------------------

func _offer_weapons(completed_wave: int) -> void:
	if game_over or completed_wave % 2 != 0:
		return

	var options: Array[WeaponData] = [SHOTGUN, RIFLE, SMG]
	if not is_campaign or completed_wave >= 4:
		options.append(RPG)
	options.erase(player.current_weapon)
	options.shuffle()

	get_tree().paused = true
	weapon_choice.show_choices(options[0], options[1])


func _on_weapon_selected(weapon: WeaponData) -> void:
	player.equip_weapon(weapon)
	get_tree().paused = false
	if not is_campaign:
		_wait_for_next_endless_wave()


# --- Hráč / HUD -----------------------------------------------------------

func _on_lives_changed(lives: int) -> void:
	hearts.set_lives(lives)
	$HitSound.play()
	hit_flash.flash() # červené okraje obrazovky


func _on_player_died() -> void:
	_show_end_screen("GAME OVER")


## Okno s výsledkem a odesláním skóre (smrt hráče i vítězství v kampani)
func _show_end_screen(title: String) -> void:
	if game_over:
		return
	game_over = true
	$Music.stop()
	weapon_choice.hide()
	_banner_id += 1 # zruší případný rozdělaný nápis
	game_over_label.hide()

	var final_score := score
	result_menu = game_over_menu_scene.instantiate() as GameOverMenu
	result_menu.title_text = title
	result_menu.final_score = final_score
	result_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	var rezim := "campaign" if is_campaign else "endless"
	result_menu.score_submitted.connect(odeslat_skore.bind(final_score, rezim))
	hud.add_child(result_menu)
	get_tree().paused = true


func _update_hud() -> void:
	score_label.text = "Skóre: %d" % score
	if is_campaign and campaign:
		wave_label.text = "Vlna: %d/%d" % [wave, campaign.total_waves()]
	else:
		wave_label.text = "Vlna: %d  ·  Zbývá: %d" % [wave, enemies_alive]


# Tuto funkci si můžeš zavolat kdykoliv, když hra skončí (např. při Game Over)
func odeslat_skore(jmeno_hrace: String, skore: int, rezim_hry: String) -> void:
	var body = "jmeno=" + jmeno_hrace.uri_encode() + "&skore=" + str(skore) + "&rezim=" + rezim_hry.uri_encode()
	var headers = ["Content-Type: application/x-www-form-urlencoded"]
	
	var error = http_request.request(score_url, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		result_menu.show_score_error("Odeslání se nepodařilo. Zkus to znovu.")

# Tato funkce zpracuje odpověď ze serveru (zavolá se sama po odeslání)
func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.get_string_from_utf8().strip_edges() == "Skóre úspěšně uloženo.":
		result_menu.show_score_saved()
	elif result == HTTPRequest.RESULT_SUCCESS and response_code == 400:
		result_menu.show_score_error("Server odmítl údaje. Zkontroluj jméno a skóre.")
	else:
		result_menu.show_score_error("Uložení se nepodařilo potvrdit. Zkontrolujte laragon.")
