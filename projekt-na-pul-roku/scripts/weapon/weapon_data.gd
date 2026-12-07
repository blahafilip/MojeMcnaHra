class_name WeaponData
extends Resource

@export var display_name: String
@export var texture: Texture2D
@export var shot_sound: AudioStream
@export var sound_pitch := 1.0
@export var projectile_scene: PackedScene
@export var sprite_position: Vector2 = Vector2(11, 2)
@export var muzzle_position: Vector2 = Vector2(23, -3)
@export var damage: int = 1
@export var bullet_speed: float = 700.0
@export var shoot_cooldown: float = 0.1
@export_range(1, 12) var projectiles_per_shot: int = 1
@export_range(0.0, 60.0) var spread_degrees: float = 0.0
