class_name FighterPose
extends RefCounted
## Builds the procedural 2D skeleton pose for every fighter state. All poses are
## "targets" (hand/foot goals) which are solved with two-bone IK in solve().

const ARM_UPPER := 80.0
const ARM_LOWER := 78.0
const LEG_UPPER := 106.0
const LEG_LOWER := 108.0


static func T(p: Vector2, c: Vector2, fh: Vector2, bh: Vector2, ff: Vector2, bf: Vector2, o: Dictionary = {}) -> Dictionary:
	var d := {
		"pelvis": p, "chest": c, "fh": fh, "bh": bh, "ff": ff, "bf": bf,
		"fbend": 1.0, "bbend": 1.0, "kf": -1.0, "kb": -1.0,
		"toe_f": Vector2(26.0, 14.0), "toe_b": Vector2(26.0, 14.0), "head_tilt": 0.0,
	}
	d.merge(o, true)
	return d


static func lerp_targets(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in a.keys():
		var va = a[key]
		var vb = b.get(key, va)
		if va is Vector2:
			out[key] = (va as Vector2).lerp(vb, k)
		elif va is float:
			out[key] = lerpf(va, vb, k)
		else:
			out[key] = vb
	return out


static func ik(root: Vector2, target: Vector2, l1: float, l2: float, bend: float) -> Array:
	var diff := target - root
	var raw_len := diff.length()
	var d := clampf(raw_len, absf(l1 - l2) + 0.5, l1 + l2 - 0.5)
	var dir := diff / raw_len if raw_len > 0.001 else Vector2(0.0, 1.0)
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var perp := Vector2(-dir.y, dir.x) * bend
	var joint := root + dir * a + perp * h
	var end := root + dir * d
	return [joint, end]


static func solve(tg: Dictionary) -> Dictionary:
	var p: Vector2 = tg.pelvis
	var c: Vector2 = tg.chest
	var up := (c - p).normalized()
	if up == Vector2.ZERO:
		up = Vector2(0.0, -1.0)
	var rv := Vector2(-up.y, up.x)
	var tilt: float = tg.head_tilt
	var hd := up.rotated(tilt)
	var head := c + hd * 53.0 + Vector2(0.0, 1.0)
	var sh_f := c - up * 2.0 + rv * 27.0
	var sh_b := c - up * 2.0 - rv * 25.0
	var hip_f := p + rv * 14.0
	var hip_b := p - rv * 14.0
	var arm_f := ik(sh_f, tg.fh, ARM_UPPER, ARM_LOWER, tg.fbend)
	var arm_b := ik(sh_b, tg.bh, ARM_UPPER, ARM_LOWER, tg.bbend)
	var leg_f := ik(hip_f, tg.ff, LEG_UPPER, LEG_LOWER, tg.kf)
	var leg_b := ik(hip_b, tg.bf, LEG_UPPER, LEG_LOWER, tg.kb)
	var af: Vector2 = leg_f[1]
	var ab: Vector2 = leg_b[1]
	return {
		"pelvis": p, "chest": c, "up": up, "rv": rv, "hd": hd, "hr": Vector2(-hd.y, hd.x),
		"head": head, "sh_f": sh_f, "sh_b": sh_b, "el_f": arm_f[0], "ha_f": arm_f[1],
		"el_b": arm_b[0], "ha_b": arm_b[1], "hip_f": hip_f, "hip_b": hip_b,
		"kn_f": leg_f[0], "an_f": af, "kn_b": leg_b[0], "an_b": ab,
		"toe_f": af + tg.toe_f, "toe_b": ab + tg.toe_b,
		"body_rot": float(tg.get("body_rot", 0.0)),
	}


static func rotate_solved(P: Dictionary, pivot: Vector2, angle: float, axis_angle: float = 0.0) -> Dictionary:
	var out := P.duplicate()
	for key in ["pelvis", "chest", "head", "sh_f", "sh_b", "el_f", "ha_f", "el_b", "ha_b",
			"hip_f", "hip_b", "kn_f", "an_f", "kn_b", "an_b", "toe_f", "toe_b"]:
		out[key] = pivot + ((P[key] as Vector2) - pivot).rotated(angle)
	for key in ["up", "rv", "hd", "hr"]:
		out[key] = (P[key] as Vector2).rotated(angle)
	out["body_rot"] = angle
	return out


# ---------------------------------------------------------------------------
# Base stances
# ---------------------------------------------------------------------------
static func idle_t(t: float) -> Dictionary:
	var b := sin(t * 3.0)
	var sway := sin(t * 1.5)
	return T(
		Vector2(-4.0 + sway * 2.0, -192.0 + b * 3.0),
		Vector2(16.0 + sway * 2.0, -294.0 + b * 2.0),
		Vector2(122.0 + sin(t * 3.0 + 0.8) * 5.0, -278.0 + cos(t * 3.0) * 4.0 + b * 3.0),
		Vector2(64.0 - sin(t * 3.0) * 3.0, -300.0 - b * 2.0),
		Vector2(78.0, -16.0), Vector2(-82.0, -16.0)
	)


static func walk_t(t: float, dir: int) -> Dictionary:
	var back := dir < 0
	var phase := t * (10.5 if dir >= 0 else 9.0)
	var s := sin(phase)
	var c2 := cos(phase)
	var stride := 38.0 if dir >= 0 else 30.0
	var lift := 22.0 if dir >= 0 else 16.0
	var bob := absf(sin(phase)) * 6.0 - 3.0
	var p := Vector2(-4.0 + sin(phase * 2.0) * 3.0, -190.0 + bob)
	var c := p + Vector2(20.0, -102.0)
	var fh := Vector2(122.0, -276.0 + sin(phase * 2.0 + 0.8) * 7.0)
	var bh := Vector2(64.0 + sin(phase) * 6.0, -298.0 + cos(phase * 2.0) * 5.0)
	if back:
		fh = Vector2(102.0, -286.0 + sin(phase * 2.0) * 4.0)
		bh = Vector2(66.0, -298.0 + cos(phase * 2.0) * 4.0)
	return T(
		p, c, fh, bh,
		Vector2(78.0 + s * stride, -16.0 - maxf(0.0, c2) * lift),
		Vector2(-82.0 - s * stride, -16.0 - maxf(0.0, -c2) * lift)
	)


static func crouch_t(f, t: float) -> Dictionary:
	var guard: bool = f.is_holding_away() if f.has_method("is_holding_away") else false
	var bob := sin(t * 3.2) * 2.0
	if guard:
		return T(
			Vector2(-6.0, -112.0 + bob), Vector2(8.0, -198.0 + bob),
			Vector2(92.0, -256.0 + bob), Vector2(60.0, -266.0 + bob),
			Vector2(82.0, -16.0), Vector2(-86.0, -16.0)
		)
	return T(
		Vector2(-2.0, -116.0 + bob), Vector2(22.0, -204.0 + bob),
		Vector2(114.0, -240.0 + bob), Vector2(62.0, -252.0 + bob),
		Vector2(82.0, -16.0), Vector2(-86.0, -16.0)
	)


static func air_base(f, t: float) -> Dictionary:
	var fall := clampf((f.vel.y + 220.0) / 950.0, 0.0, 1.0)
	var rise := T(
		Vector2(-6.0, -205.0), Vector2(14.0, -305.0),
		Vector2(116.0, -312.0), Vector2(48.0, -322.0),
		Vector2(58.0, -98.0), Vector2(-46.0, -72.0),
		{"toe_f": Vector2(20.0, 16.0), "toe_b": Vector2(22.0, 14.0)}
	)
	var fallp := T(
		Vector2(-6.0, -198.0), Vector2(12.0, -298.0),
		Vector2(130.0, -292.0), Vector2(22.0, -304.0),
		Vector2(74.0, -42.0), Vector2(-66.0, -54.0),
		{"toe_f": Vector2(24.0, 14.0), "toe_b": Vector2(24.0, 14.0)}
	)
	return lerp_targets(rise, fallp, fall)


static func landing_t(f, t: float) -> Dictionary:
	var k := clampf(f.state_time / 0.11, 0.0, 1.0)
	var land := T(
		Vector2(0.0, -146.0), Vector2(26.0, -238.0),
		Vector2(118.0, -256.0), Vector2(64.0, -274.0),
		Vector2(86.0, -16.0), Vector2(-88.0, -16.0)
	)
	return lerp_targets(land, idle_t(t), smoothstep(0.0, 1.0, k))


static func blockstun_t(f, t: float) -> Dictionary:
	var jit := sin(t * 95.0) * 2.2
	if f.block_crouching:
		return T(
			Vector2(-8.0 + jit * 0.5, -110.0), Vector2(6.0 + jit, -196.0),
			Vector2(88.0 + jit, -256.0), Vector2(58.0 + jit, -266.0),
			Vector2(82.0, -16.0), Vector2(-86.0, -16.0)
		)
	return T(
		Vector2(-10.0 + jit * 0.4, -188.0), Vector2(-4.0 + jit, -290.0),
		Vector2(84.0 + jit, -316.0), Vector2(60.0 + jit, -306.0),
		Vector2(74.0, -16.0), Vector2(-88.0, -16.0),
		{"head_tilt": -0.1}
	)


static func hitstun_t(f, t: float) -> Dictionary:
	var jit := sin(t * 70.0) * 3.0
	return T(
		Vector2(-16.0, -188.0), Vector2(-36.0 + jit, -282.0),
		Vector2(116.0 - jit, -320.0 + jit), Vector2(24.0, -248.0),
		Vector2(70.0, -16.0), Vector2(-98.0, -16.0),
		{"head_tilt": -0.24, "fbend": 1.2, "bbend": 1.4}
	)


static func victory_t(t: float) -> Dictionary:
	var b := sin(t * 3.4)
	return T(
		Vector2(0.0, -195.0 + b * 2.5), Vector2(8.0, -300.0 + b * 2.0),
		Vector2(128.0 + sin(t * 3.4) * 4.0, -330.0 - b * 5.0), Vector2(14.0, -204.0),
		Vector2(92.0, -16.0), Vector2(-96.0, -16.0),
		{"bbend": 1.5, "head_tilt": 0.06}
	)


static func kneel_t(t: float) -> Dictionary:
	var b := sin(t * 5.0) * 2.0
	return T(
		Vector2(-8.0, -100.0 + b), Vector2(12.0, -190.0 + b),
		Vector2(94.0, -176.0), Vector2(-38.0, -26.0),
		Vector2(74.0, -16.0), Vector2(-78.0, -16.0),
		{"fbend": 1.4, "bbend": 1.2, "kf": -1.0, "kb": -1.0, "head_tilt": 0.16}
	)


static func lying_t(t: float, ko: bool = false) -> Dictionary:
	var settle := sin(t * 1.6) * 1.5 if not ko else 0.0
	return T(
		Vector2(-18.0, -48.0 + settle), Vector2(-108.0, -54.0 + settle * 0.4),
		Vector2(-22.0, -96.0 + settle), Vector2(-142.0, -12.0),
		Vector2(128.0, -62.0), Vector2(144.0, -20.0),
		{
			"fbend": -1.0, "bbend": -1.0, "kf": -1.0, "kb": 1.0,
			"toe_f": Vector2(24.0, 10.0), "toe_b": Vector2(22.0, 14.0),
			"head_tilt": -0.12,
		}
	)


static func knockdown_air_t(f, t: float) -> Dictionary:
	return T(
		Vector2(-10.0, -196.0), Vector2(-30.0, -288.0),
		Vector2(102.0, -304.0 + sin(t * 20.0) * 4.0), Vector2(18.0, -308.0),
		Vector2(58.0, -92.0), Vector2(-64.0, -108.0),
		{"head_tilt": -0.34, "fbend": 1.3, "bbend": 1.5, "kf": -1.0, "kb": -1.0}
	)


# ---------------------------------------------------------------------------
# Attacks
# ---------------------------------------------------------------------------
static func attack_targets(f, t: float) -> Dictionary:
	var key: String = f.move_name
	var move: Dictionary = f.move
	if move.is_empty():
		return idle_t(t)
	var startup := maxf(0.001, float(move.get("startup", 0.1)))
	var active := maxf(0.001, float(move.get("active", 0.05)))
	var recovery := maxf(0.001, float(move.get("recovery", 0.1)))
	var base: Dictionary
	match key:
		"c_l", "c_h":
			base = crouch_t(f, t)
		"j_l", "j_h":
			base = air_base(f, t)
		_:
			base = idle_t(t)
	var pair := _attack_keys(key)
	var windup: Dictionary = pair[0]
	var strike: Dictionary = pair[1]
	var mt: float = f.move_time
	if mt < startup:
		var k := mt / startup
		k = 1.0 - pow(1.0 - k, 2.2)
		return lerp_targets(base, windup, k)
	elif mt < startup + active:
		var k := (mt - startup) / active
		k = 1.0 - pow(1.0 - k, 2.6)
		return lerp_targets(windup, strike, k)
	else:
		var k := clampf((mt - startup - active) / recovery, 0.0, 1.0)
		if key == "c_h" and k < 0.35:
			# hold the sweep at full extension for a beat before recovering
			return strike
		k = smoothstep(0.0, 1.0, k)
		return lerp_targets(strike, base, k)


static func _attack_keys(key: String) -> Array:
	match key:
		"s_l":
			var windup := T(Vector2(-12.0, -191.0), Vector2(2.0, -293.0), Vector2(72.0, -286.0),
				Vector2(56.0, -298.0), Vector2(78.0, -16.0), Vector2(-84.0, -16.0))
			var strike := T(Vector2(16.0, -187.0), Vector2(48.0, -288.0), Vector2(246.0, -284.0),
				Vector2(42.0, -296.0), Vector2(86.0, -16.0), Vector2(-88.0, -16.0),
				{"head_tilt": 0.06})
			return [windup, strike]
		"s_h":
			var windup := T(Vector2(-24.0, -184.0), Vector2(-36.0, -284.0), Vector2(26.0, -266.0),
				Vector2(108.0, -306.0), Vector2(74.0, -16.0), Vector2(-100.0, -16.0),
				{"fbend": 1.25, "head_tilt": -0.08})
			var strike := T(Vector2(36.0, -180.0), Vector2(80.0, -278.0), Vector2(258.0, -290.0),
				Vector2(28.0, -276.0), Vector2(100.0, -16.0), Vector2(-98.0, -16.0),
				{"toe_b": Vector2(20.0, 18.0), "head_tilt": 0.16, "fbend": 0.55})
			return [windup, strike]
		"c_l":
			var windup := T(Vector2(-10.0, -118.0), Vector2(4.0, -204.0), Vector2(62.0, -230.0),
				Vector2(50.0, -244.0), Vector2(82.0, -16.0), Vector2(-86.0, -16.0))
			var strike := T(Vector2(14.0, -112.0), Vector2(46.0, -192.0), Vector2(220.0, -222.0),
				Vector2(38.0, -238.0), Vector2(86.0, -16.0), Vector2(-88.0, -16.0),
				{"head_tilt": 0.05})
			return [windup, strike]
		"c_h":
			var windup := T(Vector2(-14.0, -106.0), Vector2(-34.0, -190.0), Vector2(64.0, -212.0),
				Vector2(-68.0, -22.0), Vector2(30.0, -32.0), Vector2(-84.0, -16.0),
				{"kb": -1.0, "bbend": 1.3, "head_tilt": -0.05})
			var strike := T(Vector2(10.0, -82.0), Vector2(-24.0, -158.0), Vector2(36.0, -214.0),
				Vector2(-86.0, -12.0), Vector2(242.0, -28.0), Vector2(-70.0, -16.0),
				{"kb": -1.0, "bbend": 1.0, "head_tilt": -0.3, "toe_f": Vector2(24.0, 10.0)})
			return [windup, strike]
		"j_l":
			var windup := T(Vector2(-8.0, -200.0), Vector2(8.0, -300.0), Vector2(104.0, -324.0),
				Vector2(38.0, -318.0), Vector2(60.0, -86.0), Vector2(-52.0, -74.0))
			var strike := T(Vector2(10.0, -196.0), Vector2(36.0, -288.0), Vector2(212.0, -230.0),
				Vector2(20.0, -300.0), Vector2(64.0, -92.0), Vector2(-58.0, -72.0),
				{"head_tilt": 0.14, "fbend": 0.7})
			return [windup, strike]
		"j_h":
			var windup := T(Vector2(-10.0, -196.0), Vector2(-6.0, -292.0), Vector2(72.0, -302.0),
				Vector2(-30.0, -310.0), Vector2(84.0, -150.0), Vector2(-34.0, -70.0),
				{"toe_f": Vector2(20.0, 12.0)})
			var strike := T(Vector2(-14.0, -196.0), Vector2(-10.0, -290.0), Vector2(2.0, -286.0),
				Vector2(-72.0, -260.0), Vector2(224.0, -138.0), Vector2(-48.0, -66.0),
				{"toe_f": Vector2(24.0, 8.0), "fbend": 1.2, "bbend": 1.3, "head_tilt": 0.1})
			return [windup, strike]
		"special":
			var windup := T(Vector2(-18.0, -176.0), Vector2(-14.0, -274.0), Vector2(24.0, -230.0),
				Vector2(-34.0, -242.0), Vector2(74.0, -16.0), Vector2(-94.0, -16.0),
				{"fbend": 1.3, "bbend": 1.3})
			var strike := T(Vector2(22.0, -178.0), Vector2(60.0, -276.0), Vector2(236.0, -280.0),
				Vector2(190.0, -296.0), Vector2(96.0, -16.0), Vector2(-96.0, -16.0),
				{"toe_b": Vector2(20.0, 18.0), "fbend": 0.5, "bbend": 0.5, "head_tilt": 0.06})
			return [windup, strike]
		"super":
			var windup := T(Vector2(-28.0, -164.0), Vector2(-40.0, -260.0), Vector2(-8.0, -200.0),
				Vector2(-62.0, -228.0), Vector2(82.0, -16.0), Vector2(-98.0, -16.0),
				{"fbend": 1.35, "bbend": 1.35, "head_tilt": -0.1})
			var strike := T(Vector2(36.0, -170.0), Vector2(84.0, -268.0), Vector2(252.0, -290.0),
				Vector2(206.0, -304.0), Vector2(112.0, -16.0), Vector2(-102.0, -16.0),
				{"toe_b": Vector2(18.0, 20.0), "fbend": 0.45, "bbend": 0.45, "head_tilt": 0.1})
			return [windup, strike]
	return [idle_t(0.0), idle_t(0.0)]


# ---------------------------------------------------------------------------
# Main pose selector
# ---------------------------------------------------------------------------
static func build(f, t: float) -> Dictionary:
	var state: String = f.state
	var targets: Dictionary
	match state:
		"walk":
			targets = walk_t(t, f.walk_dir)
		"crouch":
			targets = crouch_t(f, t)
		"jump":
			if f.landing_recovery > 0.0:
				targets = landing_t(f, t)
			else:
				targets = air_base(f, t)
		"landing":
			targets = landing_t(f, t)
		"blockstun":
			targets = blockstun_t(f, t)
		"hitstun":
			targets = hitstun_t(f, t)
		"attack":
			targets = attack_targets(f, t)
		"knockdown":
			if f.grounded:
				targets = lying_t(t, false)
			else:
				targets = knockdown_air_t(f, t)
		"ko":
			if f.grounded:
				targets = lying_t(t, true)
			else:
				targets = knockdown_air_t(f, t)
		"wakeup":
			var k := smoothstep(0.0, 1.0, clampf(f.state_time / 0.28, 0.0, 1.0))
			targets = lerp_targets(kneel_t(t), idle_t(t), k)
		"victory":
			targets = victory_t(t)
		_:
			targets = idle_t(t)
	var P := solve(targets)
	if (state == "knockdown" or state == "ko") and not f.grounded:
		var rot := -clampf(f.state_time * 4.7, 0.0, 1.42)
		P = rotate_solved(P, P.pelvis, rot)
	return P
