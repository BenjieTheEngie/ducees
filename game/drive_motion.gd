extends RefCounted
## Shared arcade longitudinal acceleration and lateral tire grip.
## Momentum follows the existing velocity rather than instantly rotating with the cart.


static func step(current: Vector3, forward: Vector3, target_speed: float, acceleration: float, braking: float, grip: float, delta: float) -> Vector3:
	var direction := Vector3(forward.x, 0.0, forward.z).normalized()
	var horizontal := Vector3(current.x, 0.0, current.z)
	if direction.is_zero_approx() or delta <= 0.0:
		return horizontal
	var longitudinal := horizontal.dot(direction)
	var lateral := horizontal - direction * longitudinal
	var rate := acceleration
	if is_zero_approx(target_speed) or longitudinal * target_speed < 0.0 or absf(longitudinal) > absf(target_speed):
		rate = braking
	longitudinal = move_toward(longitudinal, target_speed, maxf(rate, 0.0) * delta)
	lateral = lateral.move_toward(Vector3.ZERO, maxf(grip, 0.0) * delta)
	# Turning cannot create more speed than the current speed or requested cap.
	return (direction * longitudinal + lateral).limit_length(maxf(horizontal.length(), absf(target_speed)))
