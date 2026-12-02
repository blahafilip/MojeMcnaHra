class_name GameOverMenu
extends Control

# Signál, kterým pošleme zapsané jméno do hlavní scény
signal score_submitted(player_name: String)

const MENU_SCENE := "res://scenes/Menu.tscn"
const RETURN_DELAY := 1.5

@onready var label: Label = %Label
@onready var line_edit: LineEdit = %LineEdit
@onready var submit_button: Button = %Button

var title_text: String = "GAME OVER" # main.gd ho může změnit (např. při výhře)
var final_score: int = 0
var _submitting := false
var _saved := false
var _bottom_button: Button

func _ready() -> void:
	top_level = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	_show_result()
	
	# Propojíme stisknutí tlačítka a stisknutí Enteru v políčku
	submit_button.pressed.connect(_on_submit)
	line_edit.text_submitted.connect(_on_submit_text)
	
	# Tlačítko dole: "Nechci odesílat skóre" (po odeslání se přepíše na "Zpět do menu")
	_create_bottom_button()
	
	# Hned po otevření menu aktivujeme políčko, ať do něj může hráč rovnou psát
	line_edit.grab_focus()

func _create_bottom_button() -> void:
	_bottom_button = Button.new()
	_bottom_button.text = "Nechci odesílat skóre"
	_bottom_button.add_theme_font_size_override("font_size", 20)
	add_child(_bottom_button)
	# ukotvení dolů na střed, šířka 280, výška 50
	_bottom_button.anchor_left = 0.5
	_bottom_button.anchor_right = 0.5
	_bottom_button.anchor_top = 1.0
	_bottom_button.anchor_bottom = 1.0
	_bottom_button.offset_left = -140.0
	_bottom_button.offset_right = 140.0
	_bottom_button.offset_top = -90.0
	_bottom_button.offset_bottom = -40.0
	_bottom_button.pressed.connect(_go_to_menu)

func _on_submit() -> void:
	if _submitting or _saved:
		return
	var name_text = line_edit.text.strip_edges()
	if name_text == "":
		return
	if final_score <= 0:
		_show_result("Do žebříčku lze uložit skóre od 1 bodu.")
		return
	_submitting = true
	line_edit.editable = false
	submit_button.disabled = true
	_bottom_button.disabled = true
	_show_result("Odesílám skóre…")
	score_submitted.emit(name_text)

func show_score_saved() -> void:
	_submitting = false
	_saved = true
	line_edit.hide()
	submit_button.hide()
	_show_result("Skóre uloženo. Vracím do menu…")
	_bottom_button.disabled = false
	_bottom_button.text = "Zpět do menu"
	_bottom_button.grab_focus()

	await get_tree().create_timer(RETURN_DELAY).timeout
	if is_inside_tree():
		_go_to_menu()

func show_score_error(message: String) -> void:
	_submitting = false
	line_edit.editable = true
	submit_button.disabled = false
	_bottom_button.disabled = false
	_show_result(message)
	line_edit.grab_focus()

func _show_result(status := "") -> void:
	label.text = "%s\nSkóre: %d" % [title_text, final_score]
	if not status.is_empty():
		label.text += "\n" + status

func _unhandled_input(event: InputEvent) -> void:
	if not _submitting and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		get_tree().reload_current_scene()

func _on_submit_text(_text: String) -> void:
	_on_submit()

func _go_to_menu() -> void:
	# kdyby byla hra při Game Over pozastavená, menu by jinak nereagovalo
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
