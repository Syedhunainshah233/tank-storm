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
- **Ghari 2:30** (har ilaqe ki apni): waqt khatam hote hi, chahe kisi ki bari ho ya rocket hawa mein ho (`_hold`) -> "TIME'S UP!" manzar (flares, jets, dhamake) -> dushman ki madad: tank ya soldiers.
  Level ke sath barhti hai: 1 se 4 tank, 2 se 7 soldiers. Ek ilaqe mein zyada se zyada 2 dafa. (`TIME`, `WAVES`, `_backup_plan` in `main.gd`)
- **Soldiers** (`squad.gd`): zyada tar RPG, baaqi rifle / SMG / machine gun, aur ek SNIPER jo oonchi jagah par lait kar laser se nishana leta hai.
- **HELP button** (upar baayein): soldier = 2,500 coins ya 1 ad (5 tak), friend tank = 20,000 coins, 2 diamonds ya 1 ad. Saathi aap ke fire ke baad fire karte hain aur agle ilaqe mein sath jate hain. Pehli mission mein yeh button nahi hota.
- **Tank ka wazan** (`tank.gd`: `_support`, `_stick_to_ground`): chalte raho to raftaar banti hai, tez raftaar mein gadhe ke kinare se uchhal kar zor se girta hai.
- **Laal jhanda = 5 meter**: do tankon ke beech kam se kam 5 meter jagah rehti hai (`GAP`, `_fronts`, `_enemy_room` in `main.gd`). Aap fuel ke hisab se chal kar dushman ke 5 meter paas tak ja sakte hain; jhanda dushman ke sath khisakta hai.

## Ads (`scripts/ads.gd`)
| Kahan | Qism |
|---|---|
| App khulna | app open |
| Match start | interstitial |
| Mission complete / fail | interstitial |
| Double reward, revive, apna soldier, friend tank, +1 rocket, 2,500 coins, 1 diamond, daily x2 | rewarded |
| Home | banner |
| Shop | native |

Ad tayyar na ho to 8 second (rewarded 10) "LOADING AD..." ka intezar. Google ke paas ad na ho to game aage barh jati hai.

## Files
`game.gd` save, paisa, missions, tanks | `net.gd` internet | `ads.gd` ads | `loader.gd` loading | `boot.gd` khulna | `menu.gd` home, shop, daily, settings | `garage.gd` tanks aur Modify Room | `main.gd` jang | `hud.gd` buttons aur nateeja | `tank.gd`, `tank_damage.gd` tank aur 10 damage stages | `projectile.gd` rockets | `enemy_base.gd`, `base_weapon.gd`, `soldier.gd`, `squad.gd` bases aur soldiers | `airdrop.gd`, `air_unit.gd` jahaz | `fx.gd` effects | `sfx.gd` awazein

## Test APK
Preset "Android Unlocked" (feature `unlocked`): sab tanks, parts, coins, diamonds khule.

## v1.2
- Stage jeetne par soldiers tank par charh kar baithte hain (friend tank ho to aadhe us par), agle ilaqe mein kood kar utarte hain. Dushman ke soldiers bhi tank par baith kar aate hain, un ka tank phir wapas chala jata hai.
- Rocket powers: Ranger armour torta hai (agla waar +40%), Dune Fox 2 bari dheema, Frostbite 1 bari hil nahi sakta (fire kar sakta hai), Inferno 3 bari aag, Voltage aim kharab.
- Tanks 120K se 2M coins. Har part ke level: 10K, 25K, 50K, 100K, 200K. Mission inaam `Game.mission_pay()`.
- Awazein: `voice.gd`, files `assets/voice/`. Settings mein Voices on/off.
- Graphics: tank/base/unit atlas aur maps `realistic` pipeline se bante hain, `.import` mein lossy webp.

## Tiger and commanders (1.2.0)
- Your turn: the hatch opens and your commander comes up; after the shot he goes in and the hatch closes. Same for every enemy and friend tank on its own turn.
- TIGER: 80% of its direct hits are critical (+50%), 60% of direct hits on it bounce off. From level 5 it comes with the 2:30 enemy backup (70% chance, once per mission); every 10th mission it is the first enemy tank.
- Its entrance is an 8.6 s scene (main.gd `_tiger_scene`); a tap skips it.

## Enemy backup transport (1.2.1)
- Backup with soldiers only: they arrive sitting in an open military car (4 per car), jump out, and the car stays where it stopped.
- Backup with a tank: a few soldiers ride on that tank and jump off when it stops (also on the TIGER). No car comes.
- A parked car stops your rockets, blows up when hit (hurts everyone near it) and is crushed when your tank drives over it.

## Turn timer and travel sound (1.2.2)
- Your turn lasts 25 seconds (`TURN` in main.gd). The ring around FIRE shows it: green, yellow at 10, red with beeps at 5. No shot in time -> "TIME OUT!", friends fire, then the enemy turn. No ammo is spent.
- The timer stops during pause, HELP, ads and the backup scene. After a help or backup scene at least 10 seconds are left.
- Scripted travel (next stage, friend tank, enemy backup, military car): engine and track sound keep one pitch and one volume, whatever the speed. The old "advance" rev sound is gone.
