# Tank Storm: flow

## Game khulna
Loading (internet ki jaanch sath sath; net na ho to bhi game khulti hai, bas ads nahi aate)
- **Pehli dafa:** koi ad nahi -> seedha MISSION 1 -> (tank tabah ho to ek FREE REVIVE) -> nateeja (DOUBLE REWARD / CONTINUE) -> HOME -> daily check-in khud khulta hai
- **Us ke baad:** app open ad -> HOME

## Har mission
HOME -> BATTLE -> briefing (maqsad, ad dekh kar extra rocket) -> START -> loading -> jang -> **1 ad** -> nateeja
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
- **HELICOPTER** (`heli.gd`, `heli_pilot.gd`): har mission ke doosre marhale mein (`Game.heli_at`), aur kabhi kabhi madad mein (`HELI_ODDS`). Hawa mein thehrta hai, apni bari mein jagah badal kar gun, 4 rockets ya missile.
  Sirf seedha rocket (ya bohat qareeb ka dhamaka) lagta hai. Tabahi 5 tarah ki (`_end_*`): hawa mein phatna, gir kar dhamaka, utar jana (2 pilot nikal kar larte hain), dum tootna, pilot parachute se kood jana.
- **HELP button** (upar baayein): soldier = 2,500 coins ya 1 ad (5 tak), friend tank = 20,000 coins, 2 diamonds ya 1 ad. Saathi aap ke fire ke baad fire karte hain aur agle ilaqe mein sath jate hain. Pehli mission mein yeh button nahi hota.
- **Tank ka wazan** (`tank.gd`: `_support`, `_stick_to_ground`): chalte raho to raftaar banti hai, tez raftaar mein gadhe ke kinare se uchhal kar zor se girta hai.
- **Laal jhanda = 5 meter**: do tankon ke beech kam se kam 5 meter jagah rehti hai (`GAP`, `_fronts`, `_enemy_room` in `main.gd`). Aap fuel ke hisab se chal kar dushman ke 5 meter paas tak ja sakte hain; jhanda dushman ke sath khisakta hai.

## Ads (`scripts/ads.gd`)
**Google ka hissa (`MobileAds.initialize`) tayyar hone se pehle koi ad ya banner mat mango (`_up`)**: warna Android poori game band kar deta hai (1.3.2 tak offline crash ki wajah yehi thi).

| Kahan | Qism |
|---|---|
| App khulna | app open |
| Match start | no ad (Google Play does not allow a full screen ad at the start of a level) |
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

## Offline play (1.3.0)
- Missions and Bluetooth battles run without internet. `Net` only watches the connection: online battles, ads, and the daily prizes need it. As soon as the internet is on, ads start and load.
- Daily prizes need the internet because the real date comes from a server (moving the phone's date forward gives nothing).

## 1 VS 1 (1.3.0)
- Menu page: `pvp_page.gd`. Match manager: autoload `Duel` (`duel.gd`). Battle: `duel_battle.gd` (extends `main.gd`), scene `duel.tscn`.
- ONLINE: `cloud.gd` talks to Firebase Realtime Database (project `tank-storm`, Singapore) over https. 45 rooms `slots/s00..s44` = at most 45 matches; the rules in `firebase/database.rules.json` enforce it. 15 seconds without a player, or all rooms full: a bot plays straight away. The screen says "OPPONENT FOUND!" in both cases; bots are explained in the Terms and the Privacy Policy, and nothing in the game calls a bot a real player (names from `Game.BOTS`, 70% of its rockets hit, 50-60% in a player's first six battles).
- BLUETOOTH: `blue.gd` with the BLE Link addon, HOST and JOIN.
- Both phones build the same ground, trees and wind from the match seed; the guest sees the field mirrored, so everybody is on the left. The phone whose turn it is does the sums and sends a "book" of the shot (`shot_book.gd`), the other phone replays it, then both take the same state.
- Everybody has 150 HP, 2 heavy rounds, 1 airstrike and 1 repair kit. 10 rounds, then more HP wins. 3 turns without a shot, or leaving, loses. A lost connection does not count.
- Ads: none before the search or the battle (Google Play rule), one after the battle, DOUBLE REWARD on the result. Never inside the battle.

- During the opponent's turn the camera stays on his tank until he fires (`trailing` in main.gd, also for enemy tanks in missions). The moving phone sends place and speed 4 times a second (`_tell_pose`), and start and stop at once.
- The friend code battle was removed in 1.3.1.
- Crowds (1.3.2): a player without a room takes any free room or joins any waiting player, then pairs form by room number (`Cloud._pick`: the 2nd waiting host moves to the 1st, the 4th to the 3rd), and a refused request waits a random moment before it asks again. Tested with the real `cloud.gd` and a local copy of the server rules: 300 players at once, 90 play each other within 2 s, the other 210 get a bot within 3 s (12 s before).

## Ranks and daily missions (1.3.0)
- 10 ranks from SOLDIER to GENERAL (`Game.RANKS`), XP from missions and 1 VS 1. Prizes are claimed in DAILY > RANK.
- 3 daily missions (`Game.TASKS`) with coins, and a bonus for all 3.

## Fuel upgrade (1.3.1)
- Modify Room has a sixth slot, FUEL (`Game.SLOTS`): +12% fuel per part, 5 parts, same prices as the other slots. The part hangs behind the hull (`Fuel` node in tank.tscn, art `assets/tanks/fuel.png`, `TankArt.FUEL`, same for every tank). It is never damaged, so it has no icon under the health bar.
- 1 VS 1 stays equal: everybody has the same fuel there (`Game.duel_stats`), the part is only for looks.
- Net jana (1.4.0): online 1 VS 1 (asli khiladi ya bot) mein net jaye to jang ruk jati hai, "YOU ARE OFFLINE". Net wapas aate hi doosra jeetta hai aur aap ki haar likhi jati hai. 20 second se zyada app se bahar (`Duel.AWAY_MOST`), ya game band kar di (`Game.duel_open`): haar.
  Bot sirf tab milta hai jab isi lamhe ki nayi jaanch kamyab ho (`Net.check_now`). `Net.fast` = online match ke dauran har 3 second jaanch; 2.5 second lagataar net na ho tab offline.

## STORM MARK 1 and tank endings (1.5.0)
- STORM MARK 1 (`Game.STORM`, 5,000,000 coins): 90% of direct hits bounce off in missions, 40% in 1 VS 1 (TIGER 60% and 20%). Its hull has six wheels and its own layout (`Tank.LAY`: hinges, wheels, seats, hit zones); all other tanks use the shared layout. As an enemy it comes first in missions 15, 25, 35... with half HP (`Game.STORM_HP`), and in 40% of the TIGER backups from level 15. A hit on the ground next to it always does damage; a tip says so after the first bounce.
- Entrance scene: `main.gd _king_scene`, for TIGER and STORM MARK 1. In 1 VS 1 each phone shows the opponent's tank if he has one of the two; if only one player has one, both phones show that tank.
- A tank dies in one of 5 ways (`tank_end.gd`, shuffled bag, the same one on both phones in 1 VS 1): 1 blows up at once, 2 a flame grows out of the hatch and then it explodes, 3 the turret flies off, 4 it breaks in two, 5 the crew runs away and it blows up piece by piece. The turn waits for the scene (`_blasting`). `died` comes with the big explosion. `TankEnd.clear()` puts everything back for a revive.
- 1 VS 1 version check: `Duel.VERSION` (Bluetooth) and `Cloud.RULES` (online room code). Raise both together when battles change. A phone with the lower version sees "Please update your version" with a button to the Play Store.
- 1 VS 1: once a tank is destroyed and the other phone knows it, the result is final (`_settled`), even if the internet goes or a player leaves during the scene.
