class_name WeaponChoice
extends Control

signal weapon_selected(weapon: WeaponData)

@onready var left_image: TextureRect = %LeftImage
@onready var right_image: TextureRect = %RightImage
@onready var left_button: Button = %LeftButton
@onready var right_button: Button = %RightButton

var left_weapon: WeaponData
var right_weapon: WeaponData


func _ready() -> void:
	left_button.pressed.connect(func(): _choose(left_weapon))
	right_button.pressed.connect(func(): _choose(right_weapon))


func show_choices(left: WeaponData, right: WeaponData) -> void:
	left_weapon = left
	right_weapon = right
	left_image.texture = left.texture
	right_image.texture = right.texture
	left_button.text = left.display_name
	right_button.text = right.display_name
	show()
	left_button.grab_focus()


func _choose(weapon: WeaponData) -> void:
	if weapon == null:
		return
	hide()
	weapon_selected.emit(weapon)
