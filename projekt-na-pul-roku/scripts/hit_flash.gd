class_name HitFlash
extends Control
## Červené zablikání okrajů obrazovky, když hráč dostane zásah.
## Volá se z main.gd: hit_flash.flash()

const GLOW_SIZE := 170.0   # šířka červeného okraje
const START_ALPHA := 0.6   # síla záblesku (0 = nic, 1 = plná barva)
const FADE_SPEED := 1.4    # jak rychle mizí (průhlednost za sekundu)
const FLASH_COLOR := Color(1.0, 0.05, 0.05)

var _alpha := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE # nesmí blokovat klikání


func flash() -> void:
	_alpha = START_ALPHA


func _process(delta: float) -> void:
	if _alpha > 0.0:
		_alpha = maxf(_alpha - FADE_SPEED * delta, 0.0)
		queue_redraw()


func _draw() -> void:
	if _alpha <= 0.0:
		return
	var w := size.x
	var h := size.y
	var g := GLOW_SIZE
	_draw_edge(Vector2(0, 0), Vector2(w, 0), Vector2(w, g), Vector2(0, g))       # nahoře
	_draw_edge(Vector2(0, h), Vector2(w, h), Vector2(w, h - g), Vector2(0, h - g)) # dole
	_draw_edge(Vector2(0, 0), Vector2(0, h), Vector2(g, h), Vector2(g, 0))       # vlevo
	_draw_edge(Vector2(w, 0), Vector2(w, h), Vector2(w - g, h), Vector2(w - g, 0)) # vpravo


## Čtyřúhelník s přechodem: u kraje obrazovky barevný, dovnitř průhledný
func _draw_edge(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2) -> void:
	var edge := FLASH_COLOR
	edge.a = _alpha
	var inner := FLASH_COLOR
	inner.a = 0.0
	draw_polygon(PackedVector2Array([p0, p1, p2, p3]), PackedColorArray([edge, edge, inner, inner]))
