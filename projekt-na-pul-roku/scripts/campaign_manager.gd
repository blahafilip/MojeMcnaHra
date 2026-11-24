class_name CampaignManager
extends Node
## Řídí kampaň: 3 vlny nepřátel s různými schopnostmi, ve třetí je boss.
## Vlny spawnuje, hlídá kdy jsou vyčištěné a posílá signály do main.gd.

signal wave_started(wave: int, total: int, wave_name: String)
signal enemy_killed(enemy: Enemy)
signal wave_cleared(wave: int)
signal campaign_completed

const WAVE_PAUSE := 3.0
const MIN_SPAWN_DISTANCE := 450.0 # nepřátelé se nespawnují hráči na hlavu

## Scéna nepřítele (nastav v main.gd / v Inspectoru)
@export var enemy_scene: PackedScene
## Oblast mapy, kde se spawnuje (nastav z main.gd podle velikosti arény)
var arena_rect := Rect2(0, 0, 2400, 1400)

var wave := 0
var _alive := 0
var _finished := false

## Definice vln: [druh nepřítele, počet]
var _waves := [
	{
		"name": "Vlna 1: Rojnice",
		"enemies": [[Enemy.Kind.BASIC, 7], [Enemy.Kind.RUNNER, 4]],
	},
	{
		"name": "Vlna 2: Elita",
		"enemies": [[Enemy.Kind.BASIC, 4], [Enemy.Kind.DASHER, 5], [Enemy.Kind.SHOOTER, 4]],
	},
	{
		"name": "Vlna 3: BOSS",
		"enemies": [[Enemy.Kind.BOSS, 1]],
	},
]


## Body za zabití podle druhu
static func points_for(enemy: Enemy) -> int:
	match enemy.kind:
		Enemy.Kind.RUNNER: return 120
		Enemy.Kind.DASHER: return 150
		Enemy.Kind.SHOOTER: return 150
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
	for group in data["enemies"]:
		for i in group[1]:
			_spawn(group[0])


func _spawn(kind: Enemy.Kind) -> void:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.kind = kind # musí být nastaveno před add_child
	get_parent().add_child(enemy)
	enemy.global_position = _random_spawn_position()


func _on_node_added(node: Node) -> void:
	if node is Enemy:
		_alive += 1
		node.died.connect(_on_enemy_died)


func _on_enemy_died(enemy: Enemy) -> void:
	_alive -= 1
	enemy_killed.emit(enemy)

	if enemy.kind == Enemy.Kind.BOSS:
		_kill_minions.call_deferred() # když padne boss, zmizí i jeho přisluhovači

	if _alive <= 0 and not _finished:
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
	await get_tree().create_timer(WAVE_PAUSE).timeout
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
