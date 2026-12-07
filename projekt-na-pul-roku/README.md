# Survival Arena – herní část (Godot 4.4+)

Hudba od [Bitcade Audio](https://schniersky.itch.io/bitcade) pochází z [Bitcade Free Music Pack Vol. 1](https://schniersky.itch.io/bitcade-free-music-pack) pod licencí [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Otevři v Godotu: Import → vyber `project.godot` → F5.

## Ovládání
- **WASD** pohyb, **myš** míření, **levé tlačítko** střelba
- **R** po Game Over = restart

## Co už je hotové
- pohyb hráče (normalizovaný, diagonála není rychlejší), zdi arény
- střelba na kurzor myši (projektil letí přímo)
- melee nepřítel (jde za hráčem), 3 životy, imunita 1 s, červený flash + knockback
- vlny (zatím jednoduchý vzorec), skóre 100 b. za zabití, HUD, Game Over + restart

## Struktura
- `scenes/` – main, player, enemy, bullet
- `scripts/` – `main.gd` (vlny, skóre, HUD), `player.gd`, `enemy.gd`, `bullet.gd`, `arena.gd`
- grafika je zatím kreslená kódem (`_draw()`), později vyměnit za sprity z itch.io

## Fyzikální vrstvy
1 = zdi, 2 = hráč, 3 = nepřátelé, 4 = projektily hráče
(při přidání ranged projektilů nepřítele přidej 5. vrstvu)

## TODO (podle zadání)
- [ ] screen shake kamery + zvuk zásahu (kamera `Camera2D` v `main.tscn` už je)
- [ ] ranged nepřítel (drží odstup, střílí) – vlna 2
- [ ] boss (vlna 3), endless režim po ní (15 s intervaly)
- [ ] 4 zbraně (třída/resource s parametry) + menu výběru po vlnách 1–3
- [x] krystaly v obou režimech (šance 18 %, hodnota 50/75/100 bodů, na sebrání je 20 sekund)
- [ ] formulář s přezdívkou po Game Over + `HTTPRequest` na `zapis.php`
- [ ] hrací srdíčka místo textu, sprity, animace, zvuky
