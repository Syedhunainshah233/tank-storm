# Tank Game: flow

## Kholna
Godot mein **Import** -> is folder ki `project.godot` -> **F5** (game menu se shuru hota hai).

## Controls
| Kaam | Keyboard / Mouse |
|---|---|
| Chalna | A / D ya Left / Right |
| Barrel | W / S ya Up / Down |
| Power | Q / E |
| Nishana mouse se | left button daba kar kheenchein |
| Gola badalna | 1, 2, 3 |
| Repair kit | R |
| Fire | Space |
| Zoom in / out | mouse wheel ya Z / X (screen par bhi button) |
| Dushman ko dekhna | C daba kar rakhein (aankh wala button) |
| Maidan mein ghoomna | right button daba kar kheenchein |
| Pause | Esc |

Power aur barrel ka button zara sa dabayein to bareek farq, daba kar rakhein to tez.

## Screens
MENU -> PLAY -> jang -> nateeja (coins, diamonds, stars) -> agla level ya menu
MENU -> TANKS (5 tank, upgrades, parts dekhna), SHOP, SETTINGS, CONTROLS, EXIT

## Jang ka flow (`scripts/main.gd`)
INTRO -> AIM (aap) -> FLY (gola) -> ENEMY (dushman) -> FLY -> AIM ... -> OVER

- Turret par gola = CRITICAL (zyada nuqsaan). Chain par gola = tank agli bari dheema.
- Laal drum par gola lage to woh bhi phat ta hai.
- Har tank sirf apne do jhandon ke beech chal sakta hai.

## Kaunsi file kya karti hai
- `game.gd` coins, diamonds, tanks, maps, shop, level, save
- `sfx.gd` saari awazein          - `fx.gd` dhamaka, aag, dhuan
- `main.gd` jang                  - `menu.gd` menu, garage, shop
- `tank.gd` tank ke parts aur harkat  - `tracks.gd` chain
- `terrain.gd` zameen aur gadhe    - `prop.gd` darakht, pathar, drum
- `projectile.gd` gola            - `game_camera.gd` zoom aur camera
- `hud.gd` buttons                - `health_bar.gd` HP bar     - `minimap.gd` naqsha
- `limits.gd` had ke jhande        - `weather.gd` barf, ret, chingariyan

## Aasan changes
- Tank ki qeemat / taqat, maps ke rang, shop: `game.gd` ke upar wali lists
- Dushman asaan / mushkil: `game.gd` mein `enemy_for` (error bara = kamzor nishana)
- Tank ki had: `main.gd` mein `PLAYER_ZONE`, `ENEMY_ZONE`
- Damage aur gadhe ka size: `main.gd` mein `AMMO`, `BOMB`, `DRUM`
- Koi awaz badalni ho: `assets/sound/` mein usi naam ki .ogg rakh dein
  (`destroy_1` se `destroy_5` tank tabah hone ki 5 awazein hain)
