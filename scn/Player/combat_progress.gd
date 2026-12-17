extends RefCounted

const SCROLL_KEY := "SawmillCircularStrikeScroll"
const STRENGTH_REQUIRED := 2
const AGILITY_REQUIRED := 2
const ATTR_POINTS := 3
const ATTRS := ["strength", "agility", "vitality"]

var attributes := {"strength": 1, "agility": 1, "vitality": 1}
var points_left := ATTR_POINTS
var circular_strike_learned := false

func spend_attribute(key: String) -> bool:
	if points_left <= 0 || !attributes.has(key):
		return false
	attributes[key] += 1
	points_left -= 1
	return true

func can_learn(has_scroll: bool, skill_point_available: bool) -> bool:
	return has_scroll && skill_point_available && !circular_strike_learned && \
		attributes["strength"] >= STRENGTH_REQUIRED && attributes["agility"] >= AGILITY_REQUIRED

func learn(has_scroll: bool, skill_point_available: bool) -> bool:
	if !can_learn(has_scroll, skill_point_available):
		return false
	circular_strike_learned = true
	return true

func snapshot() -> Dictionary:
	return {
		"attributes": attributes.duplicate(),
		"circular_strike_learned": circular_strike_learned,
	}

func restore(data: Dictionary):
	var saved: Dictionary = data.get("attributes", {})
	points_left = ATTR_POINTS
	for key in ATTRS:
		var spent := clampi(int(saved.get(key, 1)) - 1, 0, points_left)
		attributes[key] = 1 + spent
		points_left -= spent
	circular_strike_learned = data.get("circular_strike_learned", false) == true
