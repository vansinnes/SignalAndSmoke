class_name Vision
## What each army can see of the other. Nothing here is drawn; others ask this class.

var battle: Battle
# for each side (0 you, 1 the enemy): Unit -> {at: Vector2, face: Vector2, t: float}, where it was last seen
var known: Array[Dictionary] = [{}, {}]

func setup(b: Battle) -> void:
	battle = b

func step(_dt: float) -> void:
	pass

## Does this side see that enemy unit right now?
func sees(_side: int, _u: Unit) -> bool:
	return true

## Where this side last saw it: {at, face, t}. Empty if it never has.
func last_seen(side: int, u: Unit) -> Dictionary:
	if sees(side, u): return {at = u.anchor, face = u.face, t = battle.time}
	return known[side].get(u, {})
