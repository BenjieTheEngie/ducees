extends RefCounted

## One per shopper. Only solo and the party host advance the clock.
const CRUISE := 6.0
const DASH := 9.0
const ACCEL := 16.0
const BRAKE := 22.0
const DURATION := 3.0
const WAIT := 0.8
const REFILL := 5.0
const RESTART := 0.40
const ACTIVE := 128
const TIRED := 256

var charge := 1.0
var active := false
var exhausted := false
var _wait := 0.0


func tick(delta: float, pressed: bool, throttle: float, in_van: bool, effect := 1.0) -> float:
	# A drink, spill or stun replaces sprint. No stacking, no way to sprint
	# through a penalty. The van has its own top speed and lets you rest.
	var dt := maxf(delta, 0.0)
	active = pressed and throttle > 0.1 and not exhausted and not in_van and is_equal_approx(effect, 1.0)
	if active:
		charge = maxf(0.0, charge - dt / DURATION)
		_wait = WAIT
		if charge <= 0.000001:
			charge = 0.0
			active = false
			exhausted = true
		return DASH
	var rest := maxf(dt - _wait, 0.0)
	_wait = maxf(0.0, _wait - dt)
	charge = minf(1.0, charge + rest / REFILL)
	if charge >= RESTART - 0.000001:
		exhausted = false
	return CRUISE


func packed() -> int:
	var percent := roundi(charge * 100.0)
	return percent | (ACTIVE if active else 0) | (TIRED if exhausted else 0)


static func valid(bits: int) -> bool:
	return bits >= 0 and bits < 512 and (bits & 127) <= 100 and (bits & (ACTIVE | TIRED)) != (ACTIVE | TIRED) and ((bits & TIRED) == 0 or (bits & 127) <= 40)


func display_snapshot(bits: int) -> void:
	charge = float(bits & 127) / 100.0
	active = bool(bits & ACTIVE)
	exhausted = bool(bits & TIRED)
