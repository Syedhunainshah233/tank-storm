# Tank Storm: flow

## Game khulna
Loading -> **internet ki jaanch** (net na ho to "NO INTERNET CONNECTION", game wahin ruki rehti hai)
- **Pehli dafa:** koi ad nahi -> seedha MISSION 1 -> (tank tabah ho to ek FREE REVIVE) -> nateeja (DOUBLE REWARD / CONTINUE) -> HOME -> daily check-in khud khulta hai
- **Us ke baad:** app open ad -> HOME

## Har mission
HOME -> BATTLE -> briefing (maqsad, ad dekh kar extra rocket) -> START -> **1 ad** -> loading -> jang -> **1 ad** -> nateeja
Nateeja: DOUBLE REWARD (ad), NEXT MISSION ya TRY AGAIN, UPGRADE (Modify Room), HOME

## Jang (`scripts/main.gd`)
INTRO -> AIM (aap) -> FLY (rocket) -> ENEMY (har dushman baari baari) ... -> ADVANCE (aage ka ilaqa) -> ... -> OVER
- Marhale: `tank` (ek), `duo` (do ek sath), `base` (20 bases mein se agla). `Game.EARLY` aur `Game.LATE` mein likhe hain.
- Tank tabah -> revive: ad (ek dafa) ya 5 diamonds -> cargo plane -> parachute.
- Zoom / view mode = sirf dekhna, nishane ki line chhup jati hai.
- Jang ke andar koi ad khud nahi khulta.

## Ads (`scripts/ads.gd`)
| Kahan | Qism |
|---|---|
| App khulna | app open |
| Match start | interstitial |
| Mission complete / fail | interstitial |
| Double reward, revive, +1 rocket, 100 coins, 1 diamond, daily x2 | rewarded |
| Home, settings, daily | banner |
| Shop | native |

Ad tayyar na ho to 8 second (rewarded 10) "LOADING AD..." ka intezar. Google ke paas ad na ho to game aage barh jati hai.

## Files
`game.gd` save, paisa, missions, tanks | `net.gd` internet | `ads.gd` ads | `loader.gd` loading | `boot.gd` khulna | `menu.gd` home, shop, daily, settings | `garage.gd` tanks aur Modify Room | `main.gd` jang | `hud.gd` buttons aur nateeja | `tank.gd`, `tank_damage.gd` tank aur 10 damage stages | `projectile.gd` rockets | `enemy_base.gd`, `base_weapon.gd`, `soldier.gd` bases | `airdrop.gd`, `air_unit.gd` jahaz | `fx.gd` effects | `sfx.gd` awazein

## Test APK
Preset "Android Unlocked" (feature `unlocked`): sab tanks, parts, coins, diamonds khule, home page par mission chunne ke teer.
