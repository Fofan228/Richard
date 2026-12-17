extends RefCounted

signal changed
signal leveled_up(level: int)

const SCROLL_KEY := "SawmillCircularStrikeScroll"
const STRENGTH_REQUIRED := 2
const AGILITY_REQUIRED := 2
const DOUBLE_STRIKE_AGILITY := 2
const HEAVY_STRIKE_STRENGTH := 2
const BACKSTEP_AGILITY := 2
const ATTR_POINTS := 3
const ATTRS := ["strength", "agility", "vitality"]
const GATE_KNIGHT_XP := 120
const SPIDER_QUEEN_XP := 160
const FOREST_ENEMY_XP := 20
const SCROLL_XP := 40

var attributes := {"strength": 1, "agility": 1, "vitality": 1}
var points_left := ATTR_POINTS
var circular_strike_learned := false
var double_strike_learned := false
var heavy_strike_learned := false
var backstep_learned := false
var level := 1
var xp := 0
var rewarded := {}

func threshold(target_level: int) -> int:
	var steps := maxi(0, target_level - 1)
	return 100 * steps + 25 * steps * (steps - 1)

func skill_points() -> int:
	@warning_ignore("integer_division")
	return maxi(0, level / 2 - int(circular_strike_learned) - int(double_strike_learned) - int(heavy_strike_learned) - int(backstep_learned))

func award_xp(source_id: String, amount: int) -> bool:
	if source_id.is_empty() || amount <= 0 || rewarded.has(source_id):
		return false
	rewarded[source_id] = amount
	xp += amount
	var previous_level := level
	_update_level()
	points_left += level - previous_level
	if level != previous_level:
		leveled_up.emit(level)
	changed.emit()
	return true

func _update_level():
	level = 1
	while xp >= threshold(level + 1):
		level += 1

func spend_attribute(key: String) -> bool:
	if points_left <= 0 || !attributes.has(key):
		return false
	attributes[key] += 1
	points_left -= 1
	changed.emit()
	return true

func can_learn(has_scroll: bool) -> bool:
	return has_scroll && skill_points() > 0 && !circular_strike_learned && \
		attributes["strength"] >= STRENGTH_REQUIRED && attributes["agility"] >= AGILITY_REQUIRED

func learn(has_scroll: bool) -> bool:
	if !can_learn(has_scroll):
		return false
	circular_strike_learned = true
	changed.emit()
	return true

func can_learn_double_strike() -> bool:
	return !double_strike_learned && skill_points() > 0 && attributes["agility"] >= DOUBLE_STRIKE_AGILITY

func learn_double_strike() -> bool:
	if !can_learn_double_strike():
		return false
	double_strike_learned = true
	changed.emit()
	return true

func can_learn_heavy_strike() -> bool:
	return !heavy_strike_learned && skill_points() > 0 && attributes["strength"] >= HEAVY_STRIKE_STRENGTH

func learn_heavy_strike() -> bool:
	if !can_learn_heavy_strike():
		return false
	heavy_strike_learned = true
	changed.emit()
	return true

func can_learn_backstep() -> bool:
	return !backstep_learned && skill_points() > 0 && attributes["agility"] >= BACKSTEP_AGILITY

func learn_backstep() -> bool:
	if !can_learn_backstep():
		return false
	backstep_learned = true
	changed.emit()
	return true

func bonus_damage() -> int:
	return 2 * (int(attributes["strength"]) - 1)

func attack_cooldown() -> float:
	return maxf(0.35, 0.65 - 0.04 * (int(attributes["agility"]) - 1))

func bonus_health() -> int:
	return 5 * (int(attributes["vitality"]) - 1)

func snapshot() -> Dictionary:
	return {
		"attributes": attributes.duplicate(),
		"circular_strike_learned": circular_strike_learned,
		"double_strike_learned": double_strike_learned,
		"heavy_strike_learned": heavy_strike_learned,
		"backstep_learned": backstep_learned,
		"rewards": rewarded.duplicate(),
	}

func restore(data: Dictionary, gate_defeated := false, forest_cleared := {}):
	rewarded = {}
	xp = 0
	var old_rewards: Dictionary = data.get("rewards", {})
	if !data.has("rewards"):
		if gate_defeated:
			old_rewards["castle/gate_knight"] = GATE_KNIGHT_XP
		for key in forest_cleared:
			if key == SCROLL_KEY:
				old_rewards["sawmill/scroll"] = SCROLL_XP
			elif key == "SawmillSpiderQueen":
				old_rewards["sawmill/queen"] = SPIDER_QUEEN_XP
			elif key in ["GriffinDefeated", "WyvernDefeated"]:
				old_rewards["hunt/" + key] = 250 if key == "WyvernDefeated" else 180
			elif key in ["ClearingWolf", "RidgeSpider", "BridgeWolf", "WestSpider", "EastSpider", "CampWolf", "CampSpider"]:
				old_rewards["black_pine/" + key] = FOREST_ENEMY_XP
	for id in old_rewards:
		var amount := clampi(int(old_rewards[id]), 0, 1000)
		if amount > 0:
			rewarded[id] = amount
			xp += amount
	_update_level()
	var saved: Dictionary = data.get("attributes", {})
	points_left = ATTR_POINTS + level - 1
	for key in ATTRS:
		var spent := clampi(int(saved.get(key, 1)) - 1, 0, points_left)
		attributes[key] = 1 + spent
		points_left -= spent
	circular_strike_learned = data.get("circular_strike_learned", false) == true
	double_strike_learned = data.get("double_strike_learned", false) == true
	heavy_strike_learned = data.get("heavy_strike_learned", false) == true
	backstep_learned = data.get("backstep_learned", false) == true
	changed.emit()
