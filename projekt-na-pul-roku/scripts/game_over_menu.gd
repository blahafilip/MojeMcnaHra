extends Control

# Signál, kterým pošleme zapsané jméno do hlavní scény
signal score_submitted(player_name: String)

const MENU_SCENE := "res://scenes/menu.tscn"
const RETURN_DELAY := 1.5 # za kolik sekund po odeslání se vrátí do menu

@onready var label: Label = %Label
@onready var line_edit: LineEdit = %LineEdit
@onready var submit_button: Button = %Button

var title_text: String = "GAME OVER" # main.gd ho může změnit (např. při výhře)
var final_score: int = 0
var _submitted := false
var _bottom_button: Button

func _ready() -> void:
	top_level = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	if label:
		label.text = "%s\nSkóre: %d" % [title_text, final_score]
	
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
	if _submitted:
		return
	var name_text = line_edit.text.strip_edges()
	if name_text == "":
		return
	_submitted = true
	score_submitted.emit(name_text)
	
	# Schováme formulář a ukážeme potvrzení
	line_edit.hide()
	submit_button.hide()
	if label:
		label.text = "Skóre odesláno!\nVracím do menu…"
	_bottom_button.text = "Zpět do menu"
	_bottom_button.grab_focus()
	
	# Chvilku počkáme (aby stihlo odejít odeslání na web) a vrátíme se do menu
	await get_tree().create_timer(RETURN_DELAY).timeout
	_go_to_menu()

func _on_submit_text(_text: String) -> void:
	_on_submit()

func _go_to_menu() -> void:
	# kdyby byla hra při Game Over pozastavená, menu by jinak nereagovalo
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
