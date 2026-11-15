extends Control

# Signál, kterým pošleme zapsané jméno do hlavní scény
signal score_submitted(player_name: String)

@onready var label: Label = %Label
@onready var line_edit: LineEdit = %LineEdit
@onready var submit_button: Button = %Button

var final_score: int = 0

func _ready() -> void:
	top_level = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	if label:
		label.text = "GAME OVER\nSkóre: %d" % final_score
	
	# Propojíme stisknutí tlačítka a stisknutí Enteru v políčku
	submit_button.pressed.connect(_on_submit)
	line_edit.text_submitted.connect(_on_submit_text)
	
	# Hned po otevření menu aktivujeme políčko, ať do něj může hráč rovnou psát
	line_edit.grab_focus()

func _on_submit() -> void:
	var name_text = line_edit.text.strip_edges()
	if name_text != "":
		score_submitted.emit(name_text)
		queue_free() # Zavře a smaže toto okénko po odeslání

func _on_submit_text(_text: String) -> void:
	_on_submit()
