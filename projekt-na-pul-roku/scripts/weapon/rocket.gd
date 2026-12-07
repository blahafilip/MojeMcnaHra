extends "res://scripts/weapon/bullet.gd"

const BLAST_RADIUS := 90.0
const BLAST_DURATION := 0.3

var _exploded := false
var _blast_progress := 0.0


func _on_body_entered(body: Node) -> void:
	if _exploded or is_queued_for_deletion():
		return

	_exploded = true
	get_tree().call_group("explosion_sound", "play")
	$Sprite2D.hide()
	set_physics_process(false)
	set_deferred("monitoring", false)
	queue_redraw()

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == body or global_position.distance_to(enemy.global_position) <= BLAST_RADIUS:
			enemy.take_damage(damage)

	# Výbuch zůstane na místě dopadu a postupně zmizí.
	var tween := create_tween()
	tween.tween_method(_animate_blast, 0.0, 1.0, BLAST_DURATION)
	tween.tween_callback(queue_free)


func _animate_blast(progress: float) -> void:
	_blast_progress = progress
	queue_redraw()


func _draw() -> void:
	if not _exploded:
		return

	var radius := lerpf(12.0, BLAST_RADIUS, _blast_progress)
	var opacity := 1.0 - _blast_progress
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.4, 0.08, opacity * 0.45))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.8, 0.3, opacity), 3.0)
