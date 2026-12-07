extends Control
## Úvodní menu: název hry + výběr módu.
## Celé UI se vytvoří v kódu, takže stačí scéna s jedním Control uzlem.

const GAME_SCENE := "res://scenes/main.tscn"
const GAME_TITLE := "SURVIVAL ARENA"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Pozadí
	var background := ColorRect.new()
	background.color = Color(0.09, 0.1, 0.13)
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Středění obsahu
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	# Název hry
	var title := Label.new()
	title.text = GAME_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Přežij vlny nepřátel"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
	box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	box.add_child(spacer)

	# Tlačítka módů
	var endless_button := _make_button("Endless mód")
	endless_button.pressed.connect(_start_game.bind(GameState.Mode.ENDLESS))
	box.add_child(endless_button)

	var campaign_button := _make_button("Kampaň")
	campaign_button.pressed.connect(_start_game.bind(GameState.Mode.CAMPAIGN))
	box.add_child(campaign_button)

	var quit_button := _make_button("Konec")
	quit_button.pressed.connect(get_tree().quit)
	box.add_child(quit_button)

	# Popis módů
	var modes_hint := Label.new()
	modes_hint.text = "Endless: přežij co nejdéle · Kampaň: 3 vlny a boss"
	modes_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modes_hint.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
	box.add_child(modes_hint)

	# Nápověda k ovládání
	var hint := Label.new()
	hint.text = "WASD pohyb · Shift sprint · myš míření · levé tlačítko střelba"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
	box.add_child(hint)

	var music_credit := Label.new()
	music_credit.text = "Hudba · Bitcade Audio · schniersky.itch.io/bitcade · CC BY 4.0"
	music_credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	music_credit.add_theme_font_size_override("font_size", 14)
	music_credit.add_theme_color_override("font_color", Color(0.65, 0.67, 0.73))
	box.add_child(music_credit)

	endless_button.grab_focus() # jde ovládat i šipkami + Enter


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 56)
	button.add_theme_font_size_override("font_size", 24)
	return button


func _start_game(mode: GameState.Mode) -> void:
	GameState.mode = mode
	get_tree().change_scene_to_file(GAME_SCENE)
