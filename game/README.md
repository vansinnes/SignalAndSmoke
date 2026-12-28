# Smoke and Signal

A Napoleonic battle where every order travels by flag. Made for Godot 4.8.


## The campaign

`campaign.tscn` is the map table. The code is in `scripts/campaign`: `world.gd` (the map as the rules see it), `realm.gd` (all rules
and the saved game), `rivals.gd` (the other rulers), `table.gd` (picture and mouse), `desk.gd` (panels), `pieces.gd` (things on the table).
Prices, yields and unit costs are the tables at the top of `realm.gd`. The map comes from `tools/campaign`: `provinces.py` lists the
provinces, `bake.py` works them out from Natural Earth data (public domain), `paint.py` draws the paper and `portraits.py` the portraits.
The typeface is IM Fell English (SIL Open Font License, see `art/fonts/OFL.txt`).

## Play
1. Open Godot, choose Import, and pick `project.godot` in this folder.
2. Press F5.

## Choosing the armies
The main menu has the campaign, quick battle and options. In a quick battle you pick both countries, the number of generals, units and men, the field, the season and the difficulty. Eight armies, each dressed as in one year:
France 1807, Britain 1812, Austria 1809, Prussia 1813, Russia 1812, Spain 1808, Sweden 1813 and Bavaria 1809 for the
German states (there was no Germany yet). They differ in uniforms, flags and names, not in strength.

Difficulty: on Normal both armies are equal. On Easy the enemy shoots and loads a little worse, loses heart sooner and his
general thinks slower. On Hard it is the other way round. The numbers are at the top of `scripts/config.gd`.
When the battle is over you see what every unit on both sides lost and killed.

## Before the battle
You place your army inside the gold box, seen from above. Drag units with the left button, or
hold the right button and draw the line they should form. You and the signal post can be dragged too.
The box is `ZONE` in `scripts/config.gd`. Press Enter to start.

## The idea
You -> your flagman -> the central signal post -> the unit's own flag -> the officer.
Hills, distance, powder smoke and dead flagmen break the chain. When it breaks, ride
within shouting distance, send a rider (Ctrl while letting go of the order wheel), or move the signal post (M).

## Orders
Choose a unit with 1-9 (0 = all infantry) or look at it and tap Q. Hold Q for the order wheel, push the
mouse towards an order and let go. Time crawls while the wheel is open.

| Order | What the officers do |
|---|---|
| Attack | Infantry: advance on the enemy you look at, line up, fire at 45 m, charge if he wavers |
| Charge | Straight in with bayonet or sabre |
| Volley and charge | Infantry: close in at the quick step to 26 m, both front ranks fire in one volley, then the bayonet without reloading |
| Flank | Go round his side. Infantry fires into it, cavalry charges it |
| Skirmish | Cavalry fires pistols at 50 m, rides out to 150 m, lines up, reloads, repeats |
| Skirmish (light infantry) | Open order, fire at will from 115 m, run back when enemy infantry comes within 92 m, shoot again |
| Counter-flank | Cavalry hunts enemy cavalry, infantry squares at once when cavalry comes |
| Fall back, Hold position, Move here, Call reserves | As they say |
| Battery: Free targets | The gunners choose target and shot themselves. They always start like this |
| Battery: This target | Fire only at the enemy you look at, and turn to follow him |
| Battery: Ball shot, Canister shot | Fix the shot. Canister waits until someone is within 160 m |

The wheel only shows what the chosen unit can do.

**Move here** gives you a circle with a cross on the ground. Left click sends them there, facing the way you look.
Hold the left button and drag to choose which way they face: the spot stays, the arrow follows your hand and the
order goes when you let go. Push up for away from you, pull down for towards you. A front you drew stands for
20 seconds after they arrive, like a Face order, before the officer may turn it. The mouse wheel turns the front a
little, Esc cancels. It turns green when they will stand behind a fence.
While you point, Z, X and C choose line, column or square: they march as they are and form up like that when they
get there. The same key again takes it back. An ordered square stands until cavalry has come and gone.
Esc goes one step back at a time: stop pointing, let go of the chosen units, open the menu.

## The field
Every battle gets a new field: grass plains, hill country or farmland. Press N while placing your army for another one.
- Soldiers hop fences, horses jump them, guns drive through them and cannon balls smash them.
- Officers put their men behind a fence or stone wall within 10 m when an enemy is in sight. A wall roughly halves
  the losses from musketry in front (`COVER`), rails help a little less. It does nothing against a flank attack.

## High ground and tired men
- Whoever stands higher shoots and fights better. The full advantage comes at `HIGH_GROUND` metres.
- **Move here** tells you if the place is high or low, compared with the nearest enemy you know of (or with where the
  unit stands now, if you know of none).
- Running, climbing and fighting tire men, and rest helps. The unit's card says "winded" and then "tired".

## The weight of a cavalry charge
- Riders keep their speed when they hit a formation. Men in the way are killed, thrown down or pushed aside. Thrown men get
  up again after 2 to 4 seconds. Every man a rider hits costs him speed.
- Heavy cavalry gets through a steady line, but pays for it in horses, and the line usually holds. Light cavalry is stopped in the first
  ranks. From the side or rear, or against shaken men, both ride right through and the enemy often runs.
- How deep they get depends on speed, slope, tired horses, a fence in front of the target, its ranks, its courage and
  whether its muskets are loaded. A charge that starts too close, or goes through trees, has no weight.
- Riders who get through gather about 50 m behind the enemy and need some seconds to form up again. Riders who are stuck
  in a steady formation pull out by themselves after about 10 seconds.
- A steady square still turns cavalry away. Heavy cavalry can break a shaken one, or one that is still forming.
- The numbers are under `# cavalry impact` in `scripts/config.gd`.

## Seeing and hiding
- You only see enemies that your own men or you can see. Hills and groves hide them, and hide your men from the enemy too.
- Troops who stand still and hold their fire are only spotted from about 250 m, marching or firing ones from 420 m. In a
  grove it is 45 m, until they fire.
- A closed eye beside a unit's number, and "hidden" on its card, mean that the enemy does not see it.
- A pale outline on the ground shows where a hidden enemy was last seen, and how long ago. It fades after a minute and a
  half. You can order Attack, Charge or Flank against it.
- Pointing with **Move here** or dragging a unit before the battle tells you if the place is "in the trees" or
  "out of the enemy's sight".
- The first time an enemy comes within 150 m you get a warning and a drum roll. Space pauses, Tab is half speed.

## Riding down broken units
- Cavalry rides after men who run. It starts by itself when the unit it is fighting breaks, or when you give it **Charge** or
  **Flank** while you look at a running enemy (the crosshair says "running"). On Hold position or Counter-flank it stays put.
- Light cavalry is the hunter: faster, kills about twice as many, and goes on for up to 200 m. Heavy cavalry gives up after
  about 60 m with tired horses, and rather goes straight on into the next weak formation.
- Men who are being chased don't rally. Some throw themselves flat or run to the side. A unit cut down below a quarter of
  its men is finished for good.
- Riders in pursuit are in loose order: musketry hits them more and a countercharge can break them. They pull up about 70 m
  from a steady formation, at the edge of the field, or when they lose sight of the runners.
- A new order needs about 3 seconds to reach light cavalry in pursuit, 5 for heavy.
- The numbers are at the end of `scripts/config.gd`, under `# pursuit`.

## The map
Press N to show or hide it. Blue bars with numbers are your units, the short tick shows which way they face. Red bars are
enemies you see, hollow red ones are where you last saw them. Gold outlines are places you have sent units to (green: behind a
fence). The gold arrow is you, the small flag is the signal post. Dark green spots are groves, thin lines are contours.

## Cannon balls
A ball that comes in low skips off the ground and flies on, up to twice (`BOUNCES`), slower each time, and is still deadly. If it hits the
ground too steeply it digs in: over 9 degrees, or 5 on ploughed earth (`BOUNCE_ANGLE`). Slopes count, so a bank
facing the guns stops balls.

## Guns under attack
When an enemy comes within 25 m the gunners leave the guns, take up muskets and fight like infantry.
They go back to the guns when nobody is near any more.

F opens the drill book with the detailed orders (paces, formations, volleys).
Officers turn only when it makes them safer, and never if it opens a flank. A line in a close
firefight is pinned: that is the moment to flank it.
An order no flag can carry goes by rider after 10 seconds.
Steady infantry fires by ranks: the front kneels to reload, the second fires over it.
Space pauses the battle so you can look around and give orders. Tab is half speed.

## The general
You can be shot, stabbed and hit by cannon. When you fall, the officers act on their own and every
unit slowly loses heart until your second-in-command takes over (`GENERAL_DOWN`). After the third
general the army has no leader for the rest of the battle.

## Muskets
Deadly at 25 m, fair at 50 m, very poor at 100 m: `AIM_CHANCE` in `scripts/config.gd`. Choose an
infantry unit to see the distances on the ground.

## Smoke and wind
The arrow at the top shows where the wind blows. Smoke drifts with it and hides flags, so an army
with the wind in its face loses its signals first. Place the signal post with that in mind.
Runs slowly in heavy smoke? Lower `SMOKE` in `scripts/config.gd`.

## Where to change things
| File | What it holds |
|---|---|
| `scripts/config.gd` | All balance numbers: speeds, ranges, morale, signal times |
| `scripts/unit.gd` | A unit and its individual men |
| `scripts/signal_net.gd` | The flag chain and riders |
| `scripts/general.gd` | The general, his flagman, rally and sabre |
| `scripts/commander_ai.gd` | The enemy general |
| `scripts/battle.gd` | Army setup (`_army`), shooting, cannons, victory |
| `scripts/menu.gd`, `front_page.gd` | The main menu: the picture behind it, and its pages |
| `scripts/options.gd`, `settings.gd` | The options page, and the saved choices |
| `scripts/look.gd`, `trees.gd`, `grass.gd`, `effects.gd` | Light and sky, trees, grass, and what the fighting does to the field |
| `art/look/`, `tools/look/` | Pictures of ground, leaves, smoke and sky, and the programs that make them |
| `scripts/sheet.gd` | The paper look all menus share |
| `art/battle.webp` | The painting behind the menu |
| `test/paint.gd`, `tools/art/painting.py` | Make paintings from scenes in the game (not used by the menu now) |
| `scripts/nations.gd`, `art/flags/` | The armies: names, texts and flags |
| `scripts/terrain.gd` | Makes the fields: hills, road, crops, fences |
| `scripts/scenery.gd` | Ground, fences, trees and farms you see |
| `scripts/player.gd` | Camera, keys and orders |
| `scripts/loading.gd`, `art/splash.png` | Loading screen. Replace the picture to change it (16:9) |
| `scripts/deploy.gd` | Placing the army before the battle |
| `scripts/hud.gd` | Everything on screen |
| `scripts/tac_map.gd` | The small map |
| `scripts/sfx.gd`, `sounds/` | Sounds. Replace an .ogg with your own to change one |
| `scripts/models.gd` | Loads the Blender models and picks the detail level |
| `scripts/palettes.gd` | Uniform colours for every unit in every army |
| `scripts/fallen.gd` | The dead on the field |
| `shaders/soldier.gdshader` | All soldier and horse animation |

## Changing the models
1. Open `blender/signal_and_smoke_models.blend` (made with Blender 5.3).
2. Each model is a collection, and each moving part is its own object. Keep the object's
   custom property `part`, and keep the first word of the material names (Coat, Brass, Skin ...).
3. In the Scripting tab, open `export_to_godot.py` and press Run. It writes `models/*.glb`
   with four detail levels each. Go back to Godot and it reloads them.

Runs slowly? Lower `DETAIL` in `scripts/config.gd` (0.5 is much lighter).
