class_name CampaignManager
extends Node
## Řídí kampaň: 8 vln nepřátel, každá těžší než ta předchozí, v poslední je boss.
## Vlny spawnuje, hlídá kdy jsou vyčištěné a posílá signály do main.gd.

signal wave_started(wave: int, total: int, wave_name: String)
signal enemy_killed(enemy: Enemy)
signal wave_cleared(wave: int)
signal campaign_completed

const WAVE_PAUSE := 3.0
const SPAWN_INTERVAL := 0.12        # nepřátelé se objevují postupně, ne všichni naráz
const MIN_SPAWN_DISTANCE := 450.0   # nepřátelé se nespawnují hráči na hlavu
const SPEED_BONUS_PER_WAVE := 0.025 # každá vlna je o 2,5 % rychlejší...
const MAX_SPEED_BONUS := 0.15       # ...maximálně o 15 %
const HP_BONUS_FROM_WAVE := 6       # od této vlny mají nepřátelé o 1 život víc

## Scéna nepřítele (nastav v main.gd / v Inspectoru)
@export var enemy_scene: PackedScene
## Oblast mapy, kde se spawnuje (nastav z main.gd podle velikosti arény)
var arena_rect := Rect2(0, 0, 2400, 1400)

var wave := 0
var _alive := 0
var _spawning := false
var _finished := false

## Definice vln: [druh nepřítele, počet]. Čím vyšší vlna, tím víc a nebezpečnějších nepřátel.
var _waves := [
	{
		"name": "Vlna 1: Rojnice",
		"enemies": [[Enemy.Kind.BASIC, 7], [Enemy.Kind.RUNNER, 4]],
	},
	{
		"name": "Vlna 2: Rychlá smečka",
		"enemies": [[Enemy.Kind.BASIC, 6], [Enemy.Kind.RUNNER, 8]],
	},
	{
		"name": "Vlna 3: Výpady",
		"enemies": [[Enemy.Kind.BASIC, 4], [Enemy.Kind.RUNNER, 3], [Enemy.Kind.DASHER, 5]],
	},
	{
		"name": "Vlna 4: Kamikadze",
		"enemies": [[Enemy.Kind.BASIC, 4], [Enemy.Kind.BOMBER, 8], [Enemy.Kind.SHOOTER, 3]],
	},
	{
		"name": "Vlna 5: Přízraky",
		"enemies": [[Enemy.Kind.BASIC, 3], [Enemy.Kind.BLINKER, 6], [Enemy.Kind.SHOOTER, 4], [Enemy.Kind.DASHER, 3]],
	},
	{
		"name": "Vlna 6: Obrněnci",
		"enemies": [[Enemy.Kind.TANK, 3], [Enemy.Kind.BASIC, 6], [Enemy.Kind.RUNNER, 5], [Enemy.Kind.BOMBER, 4], [Enemy.Kind.SHOOTER, 3]],
	},
	{
		"name": "Vlna 7: Peklo",
		"enemies": [[Enemy.Kind.TANK, 3], [Enemy.Kind.BLINKER, 5], [Enemy.Kind.BOMBER, 6], [Enemy.Kind.DASHER, 5], [Enemy.Kind.SHOOTER, 6], [Enemy.Kind.RUNNER, 4]],
	},
	{
		"name": "Vlna 8: BOSS",
		"enemies": [[Enemy.Kind.BOSS, 1]],
	},
]


## Body za zabití podle druhu
static func points_for(enemy: Enemy) -> int:
	if enemy.self_destructed:
		return 0 # kamikadze, který vybuchl sám, body nedává
	match enemy.kind:
		Enemy.Kind.RUNNER: return 120
		Enemy.Kind.DASHER: return 150
		Enemy.Kind.SHOOTER: return 150
		Enemy.Kind.BOMBER: return 130
		Enemy.Kind.BLINKER: return 170
		Enemy.Kind.TANK: return 300
		Enemy.Kind.MINION: return 25
		Enemy.Kind.BOSS: return 2000
		_: return 100


func total_waves() -> int:
	return _waves.size()


func start() -> void:
	# Každý nově přidaný nepřítel (i ti vyvolaní bossem) se sám zaregistruje
	get_tree().node_added.connect(_on_node_added)
	_next_wave()


func _next_wave() -> void:
	if _finished:
		return
	wave += 1
	var data: Dictionary = _waves[wave - 1]
	wave_started.emit(wave, _waves.size(), data["name"])

	# Seznam všech nepřátel vlny, promíchaný (ať nepřijdou všichni stejní naráz)
	var kinds: Array = []
	for group in data["enemies"]:
		for i in group[1]:
			kinds.append(group[0])
	kinds.shuffle()

	# Spawnují se postupně; do konce spawnu se vlna nemůže počítat jako hotová
	_spawning = true
	for kind in kinds:
		_spawn(kind)
		await get_tree().create_timer(SPAWN_INTERVAL, false).timeout
		if not is_inside_tree():
			return
	_spawning = false
	if _alive <= 0 and not _finished:
		_wave_done()


func _spawn(kind: Enemy.Kind) -> void:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.kind = kind # musí být nastaveno před add_child
	get_parent().add_child(enemy)
	enemy.global_position = _random_spawn_position()

	# Obtížnost roste: rychlejší nepřátelé, od 6. vlny i odolnější (boss se neupravuje)
	if kind != Enemy.Kind.BOSS:
		enemy.speed *= 1.0 + minf(SPEED_BONUS_PER_WAVE * (wave - 1), MAX_SPEED_BONUS)
		if wave >= HP_BONUS_FROM_WAVE:
			enemy.lives += 1
			enemy.max_lives += 1


func _on_node_added(node: Node) -> void:
	if node is Enemy:
		_alive += 1
		node.died.connect(_on_enemy_died)


func _on_enemy_died(enemy: Enemy) -> void:
	_alive -= 1
	enemy_killed.emit(enemy)

	if enemy.kind == Enemy.Kind.BOSS:
		_kill_minions.call_deferred() # když padne boss, zmizí i jeho přisluhovači

	if _alive <= 0 and not _spawning and not _finished:
		_wave_done()


func _kill_minions() -> void:
	for minion in get_tree().get_nodes_in_group("minions"):
		if is_instance_valid(minion):
			minion.take_damage(9999)


func _wave_done() -> void:
	wave_cleared.emit(wave)
	if wave >= _waves.size():
		_finished = true
		campaign_completed.emit()
		return
	await get_tree().create_timer(WAVE_PAUSE, false).timeout
	if is_inside_tree():
		_next_wave()


## Náhodné místo u okraje mapy, dost daleko od hráče
func _random_spawn_position() -> Vector2:
	var r := arena_rect.grow(-60.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var pos := r.get_center()
	for attempt in 30:
		match randi() % 4:
			0: pos = Vector2(randf_range(r.position.x, r.end.x), r.position.y)
			1: pos = Vector2(randf_range(r.position.x, r.end.x), r.end.y)
			2: pos = Vector2(r.position.x, randf_range(r.position.y, r.end.y))
			3: pos = Vector2(r.end.x, randf_range(r.position.y, r.end.y))
		if player == null or pos.distance_to(player.global_position) > MIN_SPAWN_DISTANCE:
			break
	return pos
