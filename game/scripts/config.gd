class_name Config
# difficulty: 0 easy, 1 normal, 2 hard. Each row is [easy, normal, hard]
static var level := 1
const LEVELS := ["Easy", "Normal", "Hard"]
const ENEMY_SKILL := [0.87, 1.0, 1.10]      # how often his shots and blows hit
const ENEMY_LOADING := [0.94, 1.0, 1.06]    # how fast he reloads
const ENEMY_FEAR := [1.10, 1.0, 0.93]       # how hard losses hit his morale
const YOUR_FEAR := [0.93, 1.0, 1.05]        # and yours
const ENEMY_THINKS := [2.8, 1.6, 1.1]       # seconds between the enemy general's decisions
static func skill(side: int) -> float: return ENEMY_SKILL[level] if side == 1 else 1.0
static func loading(side: int) -> float: return ENEMY_LOADING[level] if side == 1 else 1.0
static func fear(side: int) -> float: return ENEMY_FEAR[level] if side == 1 else YOUR_FEAR[level]
## All the balance numbers in one place. Change them and press Play.

const MEN_PER_UNIT := 120     # infantry
const LIGHT_MEN := 80         # light infantry
const RIDERS_PER_UNIT := 40   # cavalry
const GUNS_PER_BATTERY := 4
const CREW_PER_GUN := 6

# graphics: raise DETAIL for sharper models further away, lower it for more speed
static var DETAIL := 1.0   # set by the options, see settings.gd
const LOD_DISTANCE := [13.0, 42.0, 110.0]

# deployment: the box you may place troops in (x, z, width, depth). The enemy's is mirrored.
const ZONE := Rect2(-270, 50, 540, 240)

# speeds, metres per second
const WALK := 1.5
const RUN := 3.4
const CAV_TROT := 3.8
const CAV_CHARGE := 9.5
const GUN_MOVE := 1.2

# muskets
const MUSKET_RANGE := 100.0
# chance that a shot hits, by distance: deadly at 25 m, fair at 50 m, very poor at 100 m
const AIM_METRES := [0.0, 25.0, 50.0, 75.0, 100.0, 130.0]
const AIM_CHANCE := [0.42, 0.28, 0.10, 0.045, 0.015, 0.0]
const RELOAD_TIME := 10.0
const VOLLEY_SHOCK := 15.0     # morale the enemy loses when a whole company fires at once and comes on with the bayonet
const VOLLEY_CHARGE := 26.0    # Volley and charge: the company halts here, fires both ranks and goes in
const RANKS_FIRING := 2       # front rank fires and kneels, second fires over it, the rest wait

# the sky
const CLOUD_HIGH := 420.0      # metres above the field
const CLOUD_TILE := 2600.0     # metres before the pattern repeats
const CLOUD_SPEED := 3.5       # up there the wind is this much stronger
const CLOUD_LEAST := 0.28      # share of the sky, differs from battle to battle
const CLOUD_MOST := 0.52
const CLOUD_SHADOW := 0.36     # how much darker the ground is under a cloud

# light infantry
const LIGHT_REACH := 1.5       # every musket distance times this, 150 m instead of 100
const LIGHT_RELOAD := 1.35     # they aim and load with care: so much longer between shots
const LIGHT_PACE := 1.7        # compared with an ordinary march, while they skirmish
const LIGHT_STAND := 116.0     # skirmishers stop here and shoot, outside the reach of ordinary muskets
const LIGHT_FOLLOW := 134.0    # further away than this they go after him
const LIGHT_GIVE := 92.0       # nearer than this they give ground
const LIGHT_STEP := 36.0       # this many metres at a time
const OPEN_FILE := 1.35        # metres between men in open order
const OPEN_RANK := 2.4
const OPEN_COVER := 0.5        # chance to hit men in open order, compared with a closed line
const OPEN_IMPACT := 0.4       # and how well they stop a cavalry charge

# cannons
const CANNON_RANGE := 430.0
const CANISTER_RANGE := 100.0  # gunners left to themselves switch to canister inside this
const CANISTER_REACH := 160.0  # ordered to use canister, they hold fire until someone is this close
const CANNON_RELOAD := 25.0
const BALL_MAX_HITS := 4
const CANISTER_HITS := 0.24     # chance per pellet, 24 pellets
const BALL_SPEED := 125.0
const BOUNCES := 2              # how many times a ball can skip off the ground
const BOUNCE_ANGLE := 9.0     # degrees. Steeper than this against the ground and it digs in
const BOUNCE_KEEPS := 0.68     # share of its speed a ball keeps each time
const BOUNCE_ANGLE_SOFT := 5.0 # the same on ploughed earth
const GUNS_LOST_AT := 25.0     # an enemy this close and the gunners take up muskets
const GUNS_BACK_AT := 40.0     # they return to the guns when nobody is this near

# high ground
const HIGH_GROUND := 6.0       # metres higher for the full advantage
const HIGH_AIM := 0.30         # shots hit this much more often from the top
const LOW_AIM := 0.25          # and this much less when fired uphill
const HIGH_BLOW := 0.25        # bayonet and sabre: the upper side strikes this much better, the lower side worse
const HIGH_SHOCK := 0.45       # a charge downhill frightens this much more, uphill less
const LEAN := 20.0             # in a melee the slope is measured this far out behind both sides
const CLIMB := {foot = 2.0, horse = 2.2, guns = 4.0} # share of the speed lost per metre of rise per metre walked
const DESCENT := 0.6           # the same, won back downhill
const SLOWEST := {foot = 0.5, horse = 0.5, guns = 0.3}
const FASTEST := 1.12
const HIGH_REACH := 12.0       # an officer moves his line this far for better ground
const HIGH_WORTH := 1.0        # but only if it is this many metres higher
const CREST_HALT := 9.0        # an attack may halt this much sooner to keep the high ground
# tired men. 0 is fresh, 1 is worn out. All rates are per second
const TIRE_RUN := 0.0095       # infantry at the double
const TIRE_GALLOP := 0.013
const TIRE_FIGHT := 0.005
const TIRE_MARCH := 0.0003
const TIRE_CLIMB := 0.02       # extra when marching, times the slope
const TIRE_CLIMB_RUN := 6.5    # running uphill: this many times the slope on top
const REST := 0.0075           # won back when standing
const TIRED_SPEED := 0.25      # what a worn out company loses: speed on the charge,
const TIRED_BLOW := 0.30       # strength in the melee,
const TIRED_LOAD := 0.15       # loading,
const TIRED_HEART := 0.35      # and how fast it gets its courage back

static func high_aim(edge: float) -> float: return 1.0 + edge * (HIGH_AIM if edge > 0.0 else LOW_AIM)

# groves
const TREE_TOP := 7.0          # metres. Lines of sight and cannon balls above this pass over the trees
const GROVE_VIEW := 22.0       # metres of trees you can still see through
const GROVE_WALK := 0.75       # how fast infantry gets on between the trees,
const GROVE_RIDE := 0.45       # cavalry, which cannot charge in there either,
const GROVE_GUNS := 0.35       # and cannons
const GROVE_COVER := 0.35      # share of musket and canister hits the trees take
const GROVE_BALL := 6.0        # metres a cannon ball flies among trees, on average, before a trunk stops it
const GROVE_LANE := 14.0      # gunners among the trees clear this much in front of their guns

# sight
const SIGHT := 420.0           # how far anyone can make out a unit that marches or fires in the open
const SIGHT_STILL := 250.0     # and one that stands still and keeps quiet
const SIGHT_EVERY := 0.4       # seconds for one look around the whole field
const SIGHT_GRACE := 1.5       # seconds a unit stays seen after it slips out of view
const SIGHT_CONTACT := 28.0    # this close nobody can hide
const SIGHT_WOOD := 45.0       # a unit in a grove is seen from here...
const SIGHT_FIRING := 200.0    # ...or from here once it fires or moves fast
const SIGHT_FAST := 3.0        # metres per second that count as fast
const SIGHT_WALL := 120.0      # men who crouch behind a stone wall are seen from here
const SIGHT_FLASH := 5.0       # seconds a shot gives the shooter away
const SIGHT_FLASHES := 100.0   # muzzle flashes show through the thickest smoke this far
const SIGHT_SMOKE := 1.6       # how much smoke hides a unit
const GUNS_WAIT := 20.0        # seconds the guns wait for a target you gave them to show itself again
const EYE_FOOT := 2.0
const EYE_MOUNTED := 2.8
const MAN_HEIGHT := 1.6        # what must show above the hill
const SEARCH_NEAR := 14.0      # hunters stop this close to where a lost enemy was last seen

# fences
const COVER := 0.55            # how much a stone wall lowers the chance to be hit from the front. Rails do 3/4 of it
const COVER_REACH := 10.0      # officers use a fence this close
const HOP := 0.7               # seconds to get over

# cavalry against infantry
const CHARGE_FEAR := 1.6       # morale per second while a charge is coming at you
const SABRE_KILL := 0.26       # chance that a rider's blow kills

# cavalry impact: what happens when a charge reaches a formation
const IMPACT_MIN := 5.5        # metres per second. Slower than this and they just start fencing
const IMPACT_LOSS := 0.88      # speed a rider loses for every man he hits in a fresh, loaded line that faces him
const IMPACT_LIGHT := 3.0      # light horses lose this much more
const IMPACT_SOFT := 0.2       # men who have lost heart stop them only this much
const IMPACT_SIDE := 0.16      # so do men who are hit in the side or back
const IMPACT_EMPTY := 0.75     # and men with empty muskets
const IMPACT_COLUMN := 0.4     # a column
const IMPACT_BUSY := 0.6       # a formation that fights someone else or is in disorder
const IMPACT_SLOPE := 0.4      # full height advantage: this much easier to get in, uphill that much harder
const IMPACT_WEAK := 30.0      # morale at which a formation stops nobody...
const IMPACT_FIRM := 75.0      # ...and at which it stands like a wall
const IMPACT_FLOOR := 0.62     # against weak resistance the riders always keep some speed. Higher is more
const IMPACT_STOP := 2.2       # slower than this and a rider is stopped in the ranks
const IMPACT_FENCE := 0.45     # share of the speed a fence in front of the enemy takes
const IMPACT_THROUGH := 0.5    # with this share of the riders through, the rest cut their way out after them
const IMPACT_PRICE := 0.07     # chance per man hit that a steady, loaded front brings the horse down
const IMPACT_KILL_HEAVY := 0.17 # chance that a man who is hit at full speed is killed or wounded
const IMPACT_KILL_LIGHT := 0.10
const IMPACT_KILL_HORSE := 0.13 # rider against rider
const IMPACT_LOSS_HORSE := 0.7
const IMPACT_THROW := 0.75     # chance that he is thrown to the ground if not
const IMPACT_SHOCK_HEAVY := 11.0 # morale lost at once
const IMPACT_SHOCK_LIGHT := 5.0
const IMPACT_SHOCK_SIDE := 26.0 # extra when hit in the side or rear
const IMPACT_ROLLED := 14.0    # and again, up to this much, when the riders have gone through him from there
const IMPACT_SQUARE := 20.0    # morale a square loses when riders get right through it
const IMPACT_TIRES := 0.10
const IMPACT_SHAKE_REACH := 55.0 # metres from which you feel the ground shake
const SABRE_STEADY := 0.17      # a rider's blows do this much against men who keep their heads
const BAYONET_HORSE := 0.020   # chance that a foot soldier's blow brings a rider down
const HEAVY_BLOW := 1.2        # big men on big horses strike harder in the melee
const DOWN_MIN := 2.0          # seconds until a man who was thrown down is on his feet again
const DOWN_MAX := 4.2
const GET_UP := 0.9            # the last part of that, getting up
const STAGGER := 0.6
const REEL_MIN := 10.0         # seconds until the ranks are closed again
const REEL_MAX := 15.0
const REEL_DRESS := 7.0        # with this much left the officers fill the gaps
const REEL_WALK := 0.6
const RALLY_BEYOND := 48.0     # metres past the enemy where the riders gather again
const RALLY_SPEED := 0.75      # share of the charging speed on the way there
const REFORM_MIN := 6.0        # seconds they need to form up again
const REFORM_MAX := 14.0
const STUCK_MIN := 8.0         # riders who can't break a steady formation pull out after this many seconds
const STUCK_MAX := 12.0
const STUCK_STEADY := 42.0     # morale above which it counts as steady
const STUCK_AFRAID := 45.0     # riders whose own morale is below this do not wait that long
const SQUARE_HEAVY := 50.0     # a square with less heart than this can be ridden down by heavy cavalry
const SQUARE_LIGHT := 25.0     # and by light

# cavalry skirmishing: ride in, empty the pistols, ride out, reload
const PISTOL_RANGE := 50.0
const PISTOL_HIT := 0.11
const PISTOL_RELOAD := 14.0
const SKIRMISH_NEAR := 150.0   # they line up and reload this far away
const MOVING_TARGET := 0.45    # galloping horsemen are this much harder to hit

# the general can be hurt
const GENERAL_DOWN := 35.0     # seconds until the second-in-command takes over
const GENERAL_SHOCK := 8.0     # morale every unit loses at once when he falls
const LEADERLESS := 0.42       # and per second for as long as nobody commands
const GENERAL_SCREENED := 0.3  # how exposed he is behind a line of his own men

# fallen men who are still moving
const WOUNDED := 0.35

# orders in paces, and officers who think for themselves
const PACE := 0.75             # metres
const PACES := [10, 25, 50, 75]
const OFFICER_SIGHT := 260.0   # how far an officer looks for threats
const OFFICER_WHEEL := 0.16    # radians per second when a line turns on its own officer's word
const OFFICER_NOTICE := {steady = 2.5, cautious = 3.5, reckless = 1.8} # seconds before he acts
const TURN_GAIN := 0.35        # he only turns if it makes his position this much safer
const ATTACK_RANGE := 45.0     # an attacking line halts here and opens fire
const RIDER_AFTER := 10.0      # seconds a flag order may be stuck before a rider goes instead
const FACING_LOCK := 20.0      # after your Face order he leaves the facing alone this long
const FLANK_WIDTH := 45.0      # how wide cavalry swings around a unit
const GUARD_REACH := 190.0     # guarding cavalry goes for enemy cavalry inside this

# morale (0..100)
const SHAKEN := 60.0
const WAVERING := 35.0
const ROUTING := 14.0
const RALLY_AT := 42.0
const LOSS_DRAIN := 0.72      # morale lost per man
const FLANK_MULT := 1.8       # hits from the side or rear hurt morale more
const CANNON_MULT := 1.6
const GENERAL_RADIUS := 50.0
const GENERAL_REGEN := 1.3
const SPEECH_RADIUS := 100.0
const SPEECH_BOOST := 18.0
const SPEECH_COOLDOWN := 50.0

# smoke and wind
const SMOKE := 1.0             # amount of smoke you see, lower it if the game runs slowly
const SMOKE_LIFE := 30.0       # seconds before a puff is gone
const WIND_MIN := 0.9          # metres per second
const WIND_MAX := 2.4
const CANNON_PUFFS := 26

# flag signals
const VOICE_RANGE := 45.0     # inside this you just shout
const FLAG_RANGE := 430.0
const T_YOUR_FLAG := 1.5      # seconds your flagman needs
const T_POST := 1.3           # seconds the central post needs per order
const T_ACK := 0.9            # seconds a unit needs to answer
const SMOKE_BLOCK := 0.8       # how much smoke a signal can pass through
const RIDER_SPEED := 13.0

# drawing with the mouse which way a unit should face (Move here)
const DRAG_START := 4.0        # metres the pointer must move before it counts as a drag
const DRAG_CLICK := 0.15       # seconds: let go sooner than this and it was a click
const DRAG_REACH := 130.0      # how far the hand can pull the pointer, so turning back is always a short way
const DRAG_SCALE := Vector2(0.1, 0.3)   # metres on the ground for each step of the mouse, near and far
const DRAG_RISE := 0.3         # the view climbs this share of the distance to show the ground better
const DRAG_RISE_MAX := 60.0

# enemy general
const GENERAL_STYLES := ["attacker", "careful", "schemer"]   # one is picked for each battle
const GENERAL_FORMS_UP := {attacker = 50.0, careful = 100.0, schemer = 80.0}   # seconds before his line goes forward
const GENERAL_KEEPS_HILL := 170.0     # a careful general on a good hill waits this long for you to come
const GENERAL_GOOD_HILL := 2.5        # metres his line must look down on the approach for that
const GENERAL_REMEMBERS := 60.0       # seconds he trusts the place where he last saw a unit
const GENERAL_SPACING := 42.0         # metres from company to company in his line
const GENERAL_BOUND := 45.0           # the line goes forward this far, then waits for the slowest
const GENERAL_WHEEL := 0.2            # radians the line turns at each bound
const GENERAL_CONTACT := 125.0        # an enemy this near and the companies fight instead of marching
const GENERAL_RECEIVES := {attacker = 25.0, careful = 60.0, schemer = 40.0}   # seconds he stands and shoots at an enemy who comes on
const GENERAL_LIKES_FENCES := 0.8     # a company behind a fence is worth this many metres of height
const GENERAL_GROVE_SAFE := 60.0      # men in a grove count as hidden from eyes further off than this
const GENERAL_STEEP := 3.0            # metres uphill to a steady line that he would rather go round
const GENERAL_RESERVE_HIDES := 0.3    # chance that the schemer hides a reserve company instead of dragoons
const GENERAL_LATEST := 300.0         # seconds after which nobody waits any longer

static func aim_chance(d: float) -> float:
	for i in range(1, AIM_METRES.size()):
		if d <= AIM_METRES[i]:
			return lerpf(AIM_CHANCE[i - 1], AIM_CHANCE[i], (d - AIM_METRES[i - 1]) / (AIM_METRES[i] - AIM_METRES[i - 1]))
	return 0.0

# pursuit: cavalry after men who run. Light is the hussars, heavy the dragoons
const CHARGE_SPEED := {light = 10.5, heavy = 9.0}   # flat out, metres per second
const CHASE_SPEED := {light = 9.0, heavy = 7.3}     # riding men down
const CHASE_REACH := {light = 200.0, heavy = 60.0}  # metres, then the officer calls them back
const CHASE_TIME := {light = 90.0, heavy = 22.0}    # and seconds, whichever comes first
const CHASE_TIRES := {light = 0.55, heavy = 2.2}    # compared with an ordinary gallop
const CHASE_REFORM := {light = 6.0, heavy = 10.0}   # seconds in loose order afterwards
const CHASE_OBEYS := {light = 3.0, heavy = 5.0}     # seconds before a new order gets through to them
const CHASE_START := {light = 100.0, heavy = 45.0}  # they go after a foe who breaks inside this
const CHASE_SWING := {light = 0.7, heavy = 0.5}    # blows per second at a man within reach
const CHASE_KILL := {light = 0.10, heavy = 0.14}    # chance that such a blow kills
const CHASE_SPREAD := {light = 26.0, heavy = 38.0}  # how far a rider strays from the others
const CHASE_SPENT := 0.85      # this tired and they stop
const CHASE_STOP := 70.0       # metres to a steady enemy formation in front
const CHASE_EDGE := Vector2(350, 300)
const CHASE_EXPOSED := 1.3     # loose riders are hit this much more often by musketry
const CHASE_CAUGHT := 14.0     # morale they lose when a charge finds them in loose order
const CHASE_NEXT := 80.0       # heavy cavalry goes straight on to a weak formation this near
const CHASE_FLAT := 0.20       # chance that a man who is missed throws himself flat
const CHASE_SCATTER := 0.45    # or runs off to the side
const CHASE_HOUNDED := 8.0     # seconds after the last rider before broken men think of rallying
const CHASE_FINISHED := 0.25   # ridden down below this share of its men a unit is gone for good
const CHASE_LAST := 15.0       # seconds its last men are still seen running
const ENEMY_CHASES := [0.45, 1.0, 1.0]   # the enemy's reach and eagerness: easy, normal, hard
const GENERAL_SPENT := 0.6     # the enemy general rests cavalry more tired than this
const GENERAL_HUNTS := 220.0   # and sends hussars after broken units this near to them
const GENERAL_LONELY := 75.0   # with no friend of theirs inside this
const GENERAL_BREAKS := 48.0   # his dragoons go for lines with less heart than this
