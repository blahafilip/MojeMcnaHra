class_name GameState
extends RefCounted
## Pamatuje si, jaký herní mód hráč vybral v menu.
## Nemusí se nikam registrovat – použiješ ho odkudkoliv: GameState.mode

enum Mode { ENDLESS, CAMPAIGN }

static var mode: Mode = Mode.ENDLESS
