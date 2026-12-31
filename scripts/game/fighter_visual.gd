class_name FighterVisual
extends Node2D
## Draws a fighter as a fully procedural, animated 2D puppet. No sprite sheets:
## every limb, garment, glow and particle is drawn in code each frame.

const OUT := Color("#070912")
var f
var t := 0.0
var style := "kade"
var cm := Color.WHITE
var cmd := Color.WHITE
var cs := Color.WHITE
var csd := Color.WHITE
var ca := Color.WHITE
var cg := Color.WHITE
var ck := Color.WHITE
var ckd := Color.WHITE
var cmetal := Color.WHITE
var ccloth := Color.WHITE
var ccloth_d := Color.WHITE
var ceye := Color.WHITE
var limb_scale := 1.0
var P: Dictionary = {}


func setup(fighter) -> void:
	f = fighter
	var data: Dictionary = f.data
	style = str(data.get("style", "kade"))
	var cols: Dictionary = data["colors"]
	cm = Color(str(cols["primary"]))
	cmd = Color(str(cols["primary_dark"]))
	cs = Color(str(cols["secondary"]))
	csd = Color(str(cols["secondary_dark"]))
	ca = Color(str(cols["accent"]))
	cg = Color(str(cols["glow"]))
	ck = Color(str(cols["skin"]))
	ckd = Color(str(cols["skin_dark"]))
	cmetal = Color(str(cols["metal"]))
	ccloth = Color(str(cols["cloth"]))
	ccloth_d = Color(str(cols["cloth_dark"]))
	ceye = Color(str(cols["eye"]))
	limb_scale = float(data.get("build", 1.0))
	z_index = 10


func _process(delta: float) -> void:
	if f == null:
		return
	if f.get("visual_paused"):
		return
	t += delta
	f.anim_t = t
	if f.get("hit_flash") > 0.0001:
		position = Vector2(sin(t * 140.0) * 3.5, cos(t * 115.0) * 2.5)
		self_modulate = Color(1.7, 1.7, 1.7)
	else:
		position = Vector2.ZERO
		self_modulate = Color.WHITE
	scale = Vector2(float(f.facing) * limb_scale, limb_scale)
	queue_redraw()


func _draw() -> void:
	if f == null:
		return
	P = FighterPose.build(f, t)
	if P.is_empty():
		return
	_draw_aura_back(P)
	_draw_back_accessory(P)
	_draw_leg(P, false)
	_draw_arm(P, false)
	_draw_torso(P)
	_draw_leg(P, true)
	_draw_head(P)
	_draw_arm(P, true)
	_draw_front_bits(P)


# ---------------------------------------------------------------------------
# primitives
# ---------------------------------------------------------------------------
func _dim(c: Color) -> Color:
	return c.darkened(0.36).lerp(Color("#0b0e1a"), 0.1)


func _circle_out(center: Vector2, r: float, fill: Color, ow: float = 5.5) -> void:
	draw_circle(center, r + ow, OUT)
	draw_circle(center, r, fill)
	if r > 8.0:
		draw_circle(center + Vector2(-r * 0.28, -r * 0.32), r * 0.32, fill.lightened(0.22))


func _plate(pts: PackedVector2Array, fill: Color, ow: float = 5.0, outline: Color = OUT) -> void:
	draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, outline, ow, true)


func _capsule(a: Vector2, b: Vector2, wa: float, wb: float, fill: Color, ow: float = 6.0, hl: float = 0.22) -> void:
	var diff := b - a
	if diff.length() < 0.01:
		_circle_out(a, maxf(wa, wb) * 0.5, fill, ow)
		return
	var d := diff.normalized()
	var n := Vector2(-d.y, d.x)
	var wa2 := wa * 0.5
	var wb2 := wb * 0.5
	var oa := wa2 + ow
	var ob := wb2 + ow
	draw_colored_polygon(PackedVector2Array([a + n * oa, b + n * ob, b - n * ob, a - n * oa]), OUT)
	draw_circle(a, oa, OUT)
	draw_circle(b, ob, OUT)
	draw_colored_polygon(PackedVector2Array([a + n * wa2, b + n * wb2, b - n * wb2, a - n * wa2]), fill)
	draw_circle(a, wa2, fill)
	draw_circle(b, wb2, fill)
	if hl > 0.0:
		var side := 1.0 if n.dot(Vector2(-0.45, -1.0)) >= 0.0 else -1.0
		var off := n * side
		draw_line(a + off * wa * 0.19, b + off * wb * 0.19, fill.lightened(hl), maxf(2.0, minf(wa, wb) * 0.16), true)


func _ribbon(start: Vector2, length: float, base_w: float, fill: Color, amp: float, phase: float, freq: float, droop: float) -> void:
	var n := 20
	var pts: Array[Vector2] = []
	for i in n + 1:
		var k := float(i) / float(n)
		var x := start.x - length * k
		var y := start.y + sin(phase + k * freq * TAU) * amp * (0.25 + k) + droop * k * k
		pts.append(Vector2(x, y))
	for i in n + 1:
		var k := float(i) / float(n)
		draw_circle(pts[i], base_w * (1.0 - k * 0.82) * 0.5 + 5.0, OUT)
	for i in n + 1:
		var k := float(i) / float(n)
		draw_circle(pts[i], base_w * (1.0 - k * 0.82) * 0.5, fill)


func _light_mul(c: Color, k: float) -> Color:
	return Color(minf(1.0, c.r * k), minf(1.0, c.g * k), minf(1.0, c.b * k), c.a)


# ---------------------------------------------------------------------------
# back accessory: scarves, capes, power packs, exhaust stacks
# ---------------------------------------------------------------------------
func _draw_aura_back(p: Dictionary) -> void:
	if not _is_charging():
		return
	var k := _charge_amount()
	var c: Vector2 = p.chest
	var col := ca
	var is_super := f.move_name == "super"
	var r := (95.0 + 60.0 * k) * (1.25 if is_super else 1.0)
	for i in 4:
		var rr := r * (1.0 - i * 0.18) + sin(t * 16.0 + i) * 5.0
		draw_circle(c + Vector2(8.0, 18.0), rr, Color(col.r, col.g, col.b, 0.05 + 0.035 * k))
	for i in 10:
		var a := t * (2.2 if not is_super else 3.4) + float(i) * TAU / 10.0
		var rad := r * (0.72 + 0.22 * sin(t * 9.0 + i * 1.7))
		var pos := c + Vector2(8.0 + cos(a) * rad, 16.0 + sin(a) * rad * 0.8 - fmod(t * 90.0 + i * 37.0, 120.0) * k)
		draw_circle(pos, 4.0 + 2.0 * is_super, Color(ck.r, ck.g, ck.b, 0.25 + 0.35 * k))


func _is_charging() -> bool:
	if f.state != "attack":
		return false
	if f.move_name != "special" and f.move_name != "super":
		return false
	return f.move_time < float(f.move.get("startup", 0.2)) + 0.12


func _charge_amount() -> float:
	if f.state != "attack" or f.move.is_empty():
		return 0.0
	var st := maxf(0.001, float(f.move.get("startup", 0.2)))
	var mt: float = f.move_time
	if mt <= st:
		return clampf(mt / st, 0.0, 1.0)
	return clampf(1.0 - (mt - st) / 0.14, 0.0, 1.0)


func _draw_back_accessory(p: Dictionary) -> void:
	var u: Vector2 = p.up
	var r: Vector2 = p.rv
	var chest: Vector2 = p.chest
	var pelvis: Vector2 = p.pelvis
	match style:
		"kade":
			# scarf tails
			var anchor := chest - r * 15.0 + u * 35.0
			var speed_boost := 1.0
			if f.state == "jump" or f.state == "knockdown" or f.state == "ko":
				speed_boost = 1.5
			_ribbon(anchor + Vector2(4.0, 4.0), 190.0 * speed_boost, 40.0, ccloth_d, 20.0, t * 4.2 + 1.2, 1.25, 36.0)
			_ribbon(anchor, 160.0 * speed_boost, 46.0, ccloth, 24.0, t * 4.2, 1.4, 30.0)
			# katana scabbard on the back
			var s0 := pelvis - r * 20.0 + u * 4.0
			var s1 := chest - r * 34.0 + u * 40.0
			var sd := (s1 - s0).normalized()
			_capsule(s0, s1, 17.0, 15.0, csd, 5.0, 0.0)
			_capsule(s0 + sd * 8.0, s0 + sd * 26.0, 18.0, 18.0, cmetal, 3.5, 0.0)
			_capsule(s1, s1 + sd * 40.0, 12.0, 12.0, ccloth_d, 4.5, 0.0)
			draw_line(s1 + sd * 3.0 + Vector2(-sd.y, sd.x) * 16.0, s1 + sd * 3.0 - Vector2(-sd.y, sd.x) * 16.0, cmetal, 7.0, true)
			_capsule(s1 + sd * 38.0, s1 + sd * 46.0, 12.0, 10.0, ca, 3.0, 0.0)
		"volt":
			# shoulder pack
			var org := chest - r * 34.0 + u * 8.0
			var pts := PackedVector2Array([
				org - r * 8.0 + u * 32.0, org + r * 8.0 + u * 28.0, org + r * 5.0 - u * 46.0,
				org - r * 12.0 - u * 42.0, org - r * 18.0 + u * 6.0,
			])
			_plate(pts, csd, 5.5)
			for k in 2:
				var a := org - r * 3.0 + u * (18.0 - k * 22.0) - r * 2.0
				var b := org - r * 5.0 + u * (2.0 - k * 22.0) - r * 2.0
				draw_line(a, b, ca, 7.0, true)
				draw_line(a, b, Color(1, 1, 1, 0.55), 2.5, true)
			# exhaust vents on top
			for k in 2:
				var v0 := org + u * 28.0 - r * (2.0 + k * 10.0)
				_capsule(v0, v0 + u * 18.0 - r * 6.0, 9.0, 8.0, cmetal, 3.5, 0.0)
				draw_circle(v0 + u * 19.0 - r * 6.0, 4.0, Color(cg.r, cg.g, cg.b, 0.55 + 0.35 * sin(t * 7.0 + k)))
		"talon":
			var anchor := chest - r * 18.0 + u * 36.0
			_ribbon(anchor + Vector2(0.0, 2.0), 148.0, 36.0, cmd, 17.0, t * 4.0 + 2.1, 1.15, 30.0)
			_ribbon(anchor + Vector2(-2.0, 4.0), 128.0, 30.0, ccloth_d, 15.0, t * 4.0 + 1.0, 1.35, 24.0)
			_ribbon(anchor + Vector2(2.0, 4.0), 158.0, 34.0, cm, 20.0, t * 4.0, 1.25, 34.0)
			# gold feather pin
			var pin := anchor + Vector2(-16.0, 22.0)
			draw_line(pin, pin + Vector2(-52.0, 34.0), ca, 8.0, true)
			draw_line(pin, pin + Vector2(-52.0, 34.0), Color(1, 1, 1, 0.35), 2.0, true)
		"magma":
			# two geyser stacks / basalt slabs on the back
			var org := chest - r * 32.0 + u * 4.0
			_plate(PackedVector2Array([
				org - r * 12.0 + u * 34.0, org + r * 10.0 + u * 30.0, org + r * 12.0 - u * 44.0,
				org - r * 14.0 - u * 40.0, org - r * 20.0 + u * 2.0,
			]), csd, 6.0)
			for k in 2:
				var v0 := org + u * (10.0 - k * 34.0) - r * (4.0 + k * 8.0)
				var v1 := v0 - r * 4.0 + u * 26.0
				_capsule(v0, v1, 18.0, 15.0, cmetal, 4.5, 0.0)
				draw_circle(v1 + u * 3.0, 9.0 + sin(t * 8.0 + k) * 1.5, OUT)
				draw_circle(v1 + u * 3.0, 5.5, cg)
				draw_circle(v1 + u * 3.0, 2.8, Color(1.0, 0.95, 0.7, 0.9))
			# back shoulder rock plate
			var sh: Vector2 = p.sh_b
			_plate(PackedVector2Array([
				sh - u * 18.0 - r * 12.0, sh + u * 20.0 - r * 16.0, sh + u * 34.0 + r * 4.0,
				sh + u * 8.0 + r * 16.0, sh - u * 20.0 + r * 8.0,
			]), _dim(cmd), 5.5)


# ---------------------------------------------------------------------------
# legs
# ---------------------------------------------------------------------------
func _draw_leg(p: Dictionary, front: bool) -> void:
	var S := limb_scale
	var hip: Vector2 = p.hip_f if front else p.hip_b
	var knee: Vector2 = p.kn_f if front else p.kn_b
	var ankle: Vector2 = p.an_f if front else p.an_b
	var toe: Vector2 = p.toe_f if front else p.toe_b
	var thigh := cs
	var shin := cs.lightened(0.05)
	var boot := cmd
	var trim := ca
	var knee_col := cmd
	match style:
		"volt":
			shin = cmd
			boot = csd
			knee_col = cs
		"talon":
			shin = ccloth_d
			boot = cmd
			knee_col = ca
		"magma":
			thigh = cs
			shin = csd
			boot = cmd
			trim = cg
			knee_col = cmetal
		"kade":
			knee_col = cmd
	if not front:
		thigh = _dim(thigh)
		shin = _dim(shin)
		boot = _dim(boot)
		trim = _dim(trim)
		knee_col = _dim(knee_col)
	var tw := 38.0 * S
	var sw := 28.0 * S
	var bw := 29.0 * S
	var toe_w := 21.0 * S
	if style == "magma":
		tw += 5.0
		sw += 4.0
		bw += 4.0
	_capsule(hip, knee, tw, sw + 3.0, thigh, 6.5, 0.22)
	_capsule(knee, ankle, sw + 1.0, sw - 4.0, shin, 6.0, 0.24)
	_capsule(ankle, toe, bw, toe_w, boot, 6.0, 0.2)
	# sole
	var sd := (toe - ankle).normalized()
	if sd != Vector2.ZERO:
		var sn := Vector2(-sd.y, sd.x)
		draw_line(ankle + sd * 12.0 + sn * (bw * 0.42), toe - sd * 2.0 + sn * (toe_w * 0.42), _light_mul(boot, 0.6), 5.0, true)
	# shin accent
	var k2a := knee.lerp(ankle, 0.2)
	var k2b := knee.lerp(ankle, 0.82)
	var ad := (ankle - knee).normalized()
	var an := Vector2(-ad.y, ad.x)
	var off := an * sw * 0.16
	draw_line(k2a + off, k2b + off, Color(trim.r, trim.g, trim.b, 0.75 if front else 0.45), 3.5, true)
	# knee pad
	var kr := 11.5 * S
	_circle_out(knee, kr, knee_col, 4.2)
	if style == "volt" or style == "magma":
		draw_circle(knee, 3.2 * S, Color(cg.r, cg.g, cg.b, 0.85 if front else 0.5))
	# ankle cuff
	if style == "volt" or style == "talon" or style == "magma":
		var cuff := knee.lerp(ankle, 0.88)
		_capsule(cuff - an * sw * 0.42, cuff + an * sw * 0.42, 11.0, 11.0, trim if style == "talon" else boot.lightened(0.12), 3.5, 0.0)


# ---------------------------------------------------------------------------
# arms & hands
# ---------------------------------------------------------------------------
func _arm_palette() -> Dictionary:
	var S := limb_scale
	match style:
		"volt":
			return {"upper": cs, "fore": cmd, "hand": csd, "wrap": cs, "trim": ca,
				"uw": 27.0 * S, "fw": 23.0 * S, "hr": 16.0 * S}
		"talon":
			return {"upper": cm, "fore": ck, "hand": csd, "wrap": ccloth_d, "trim": ca,
				"uw": 27.0 * S, "fw": 23.0 * S, "hr": 17.0 * S}
		"magma":
			return {"upper": ckd, "fore": cmd, "hand": cmetal, "wrap": cmetal, "trim": cg,
				"uw": 33.0 * S, "fw": 34.0 * S, "hr": 22.0 * S}
		_:
			return {"upper": cm, "fore": ck, "hand": csd, "wrap": ccloth_d, "trim": ca,
				"uw": 28.0 * S, "fw": 24.0 * S, "hr": 17.5 * S}


func _draw_arm(p: Dictionary, front: bool) -> void:
	var S := limb_scale
	var pal := _arm_palette()
	var sh: Vector2 = p.sh_f if front else p.sh_b
	var el: Vector2 = p.el_f if front else p.el_b
	var ha: Vector2 = p.ha_f if front else p.ha_b
	var upper: Color = pal.upper
	var fore: Color = pal.fore
	var hand_c: Color = pal.hand
	var wrap: Color = pal.wrap
	var trim: Color = pal.trim
	if not front:
		upper = _dim(upper)
		fore = _dim(fore)
		hand_c = _dim(hand_c)
		wrap = _dim(wrap)
		trim = _dim(trim)
	var uw: float = pal.uw
	var fw: float = pal.fw
	var hr: float = pal.hr
	_capsule(sh, el, uw, uw * 0.84, upper, 6.5, 0.22)
	_capsule(el, ha, fw, fw * 0.8, fore, 6.0, 0.24)
	var fd := ha - el
	if fd.length() < 0.01:
		fd = Vector2(0.0, 1.0)
	var fdir := fd.normalized()
	var fperp := Vector2(-fdir.y, fdir.x)
	# forearm detail lines
	if style == "volt" or style == "magma":
		var g1 := el.lerp(ha, 0.3)
		var g2 := el.lerp(ha, 0.72)
		draw_line(g1 + fperp * fw * 0.16, g2 + fperp * fw * 0.16, Color(trim.r, trim.g, trim.b, 0.85 if front else 0.45), 4.0, true)
		if style == "magma":
			draw_line(g1 - fperp * fw * 0.12, g2 - fperp * fw * 0.12, Color(trim.r, trim.g, trim.b, 0.5 if front else 0.3), 3.0, true)
	# wrist wraps
	var wc := el.lerp(ha, 0.8)
	var wrap_w := 10.0 if style != "magma" else 14.0
	_capsule(wc - fperp * (fw * 0.42), wc + fperp * (fw * 0.42), wrap_w, wrap_w, wrap, 3.5, 0.0)
	if style == "talon":
		_capsule(el.lerp(ha, 0.55) - fperp * (fw * 0.4), el.lerp(ha, 0.55) + fperp * (fw * 0.4), 8.0, 8.0, wrap, 3.0, 0.0)
	# hand
	_circle_out(ha, hr, hand_c, 5.5)
	if style == "kade":
		draw_circle(ha + fdir * hr * 0.38, hr * 0.34, Color(trim.r, trim.g, trim.b, 0.9 if front else 0.5))
	elif style == "volt":
		draw_circle(ha + fdir * hr * 0.35, hr * 0.3, Color(trim.r, trim.g, trim.b, 0.95 if front else 0.55))
		draw_circle(ha + fdir * hr * 0.35, hr * 0.13, Color(1, 1, 1, 0.85 if front else 0.4))
	elif style == "magma":
		draw_circle(ha + fdir * hr * 0.28, hr * 0.34, Color(trim.r, trim.g, trim.b, 0.75 if front else 0.4))
		draw_circle(ha + fdir * hr * 0.28, hr * 0.16, Color(1.0, 0.95, 0.72, 0.8 if front else 0.4))
	elif style == "talon":
		var spines := [Vector2(-8.0, 32.0), Vector2(0.0, 44.0), Vector2(8.0, 32.0)]
		for sp in spines:
			var off: float = sp.x * S * (1.0 if front else 0.8)
			var ln: float = sp.y * S * (1.0 if front else 0.82)
			var c0 := ha + fperp * off * 0.45 + fdir * hr * 0.35
			var c1 := ha + fperp * off * 1.15 + fdir * (hr + ln)
			_capsule(c0, c1, 9.0 * S, 2.5 * S, cmetal if front else _dim(cmetal), 3.4, 0.08)
			if front:
				draw_line(c0, c1, Color(1, 1, 1, 0.5), 1.6, true)


# ---------------------------------------------------------------------------
# torso, belts and shoulder armor
# ---------------------------------------------------------------------------
func _draw_pauldron(sh: Vector2, front: bool, p: Dictionary) -> void:
	var u: Vector2 = p.up
	var r: Vector2 = p.rv
	match style:
		"volt":
			var pts := PackedVector2Array([
				sh - r * 14.0 + u * 14.0, sh + r * 18.0 + u * 14.0, sh + r * 30.0 - u * 2.0,
				sh + r * 16.0 - u * 20.0, sh - r * 14.0 - u * 10.0,
			])
			_plate(pts, cmd if front else _dim(cmd), 5.0)
			draw_line(sh - r * 4.0 + u * 8.0, sh + r * 18.0 + u * 6.0, Color(ca.r, ca.g, ca.b, 0.9 if front else 0.45), 4.0, true)
			draw_circle(sh + r * 19.0 - u * 2.0, 3.2, Color(cg.r, cg.g, cg.b, 0.9 if front else 0.45))
		"magma":
			var pts := PackedVector2Array([
				sh - r * 18.0 + u * 20.0, sh + r * 10.0 + u * 26.0, sh + r * 34.0 + u * 4.0,
				sh + r * 26.0 - u * 18.0, sh - r * 4.0 - u * 24.0, sh - r * 22.0 - u * 6.0,
			])
			_plate(pts, cmetal if front else _dim(cmetal), 6.0)
			draw_line(sh - r * 8.0 + u * 16.0, sh + r * 22.0 - u * 2.0, Color(cg.r, cg.g, cg.b, 0.9 if front else 0.4), 5.0, true)
			draw_line(sh - r * 2.0 + u * 6.0, sh + r * 14.0 - u * 14.0, Color(cg.r, cg.g, cg.b, 0.55 if front else 0.25), 3.0, true)
			draw_circle(sh + r * 30.0 + u * 4.0, 4.5, Color(cg.r, cg.g, cg.b, 0.85 if front else 0.4))
		"talon":
			var pts := PackedVector2Array([
				sh - r * 12.0 + u * 16.0, sh + r * 16.0 + u * 14.0, sh + r * 25.0 - u * 2.0,
				sh + r * 8.0 - u * 14.0, sh - r * 12.0 - u * 8.0,
			])
			_plate(pts, ca if front else _dim(ca), 4.8)
			draw_line(sh - r * 2.0 + u * 8.0, sh + r * 15.0 + u * 5.0, cmd if front else _dim(cmd), 4.0, true)
		_:
			var pts := PackedVector2Array([
				sh - r * 12.0 + u * 12.0, sh + r * 14.0 + u * 10.0, sh + r * 18.0 - u * 8.0,
				sh - r * 4.0 - u * 16.0, sh - r * 16.0 - u * 2.0,
			])
			_plate(pts, cmd if front else _dim(cmd), 4.8)
			draw_line(sh - r * 4.0 + u * 5.0, sh + r * 11.0 + u * 4.0, Color(ca.r, ca.g, ca.b, 0.8 if front else 0.4), 3.5, true)


func _draw_torso(p: Dictionary) -> void:
	var S := limb_scale
	var pelvis: Vector2 = p.pelvis
	var chest: Vector2 = p.chest
	var u: Vector2 = p.up
	var r: Vector2 = p.rv
	_draw_pauldron(p.sh_b, false, p)
	var waist_w := 42.0 * S
	var chest_w := 74.0 * S
	match style:
		"volt":
			waist_w = 40.0 * S
			chest_w = 70.0 * S
		"magma":
			waist_w = 56.0 * S
			chest_w = 90.0 * S
		"talon":
			waist_w = 42.0 * S
			chest_w = 72.0 * S
	_capsule(pelvis, chest, waist_w, chest_w, cm, 7.0, 0.16)
	# soft lower torso shading
	var shade_a := pelvis + u * 12.0 + r * waist_w * 0.34
	var shade_b := pelvis.lerp(chest, 0.42) + r * (waist_w * 0.36)
	draw_line(shade_a, shade_b, Color(0, 0, 0, 0.2), 9.0, true)

	match style:
		"kade":
			# crossed gi lapels
			var top_l := chest + r * 20.0 - u * 2.0
			var top_r := chest - r * 12.0 - u * 2.0
			var belt_l := pelvis + r * 4.0 + u * 24.0
			var belt_r := pelvis - r * 10.0 + u * 24.0
			draw_line(top_r, pelvis + r * 20.0 + u * 26.0, cmd.lightened(0.12), 12.0, true)
			draw_line(top_l, belt_r, cmd, 12.0, true)
			draw_line(top_r.lerp(pelvis + r * 20.0 + u * 26.0, 0.25), top_r.lerp(pelvis + r * 20.0 + u * 26.0, 0.85), Color(ca.r, ca.g, ca.b, 0.5), 3.0, true)
			# inner shirt V
			_plate(PackedVector2Array([chest - r * 12.0 - u * 4.0, chest - r * 2.0 - u * 34.0, chest + r * 12.0 - u * 6.0]), csd, 3.5)
		"volt":
			var pts := PackedVector2Array([
				chest + r * 24.0 + u * 2.0, chest + r * 32.0 - u * 18.0, chest + r * 16.0 - u * 58.0,
				chest - r * 4.0 - u * 68.0, chest - r * 22.0 - u * 44.0, chest - r * 18.0 - u * 6.0,
				chest - r * 2.0 - u * 2.0,
			])
			_plate(pts, csd, 5.0)
			var core := chest + r * 7.0 - u * 30.0
			draw_line(chest + r * 20.0 - u * 12.0, core + r * 10.0, Color(ca.r, ca.g, ca.b, 0.85), 4.0, true)
			draw_line(chest - r * 12.0 - u * 14.0, core - r * 10.0 + u * 2.0, Color(ca.r, ca.g, ca.b, 0.85), 4.0, true)
			_circle_out(core, 11.0 * S, cmetal, 4.5)
			var pulse := 0.72 + 0.22 * sin(t * 6.0)
			draw_circle(core, 7.0 * S, Color(cg.r, cg.g, cg.b, pulse))
			draw_circle(core, 3.2 * S, Color(1, 1, 1, 0.85))
		"talon":
			var sash_a := chest - r * 22.0 + u * 4.0
			var sash_b := pelvis + r * 20.0 + u * 22.0
			_capsule(sash_a, sash_b, 17.0, 17.0, ca, 4.2, 0.18)
			draw_line(sash_a.lerp(sash_b, 0.15) - r * 0.0, sash_a.lerp(sash_b, 0.85), Color(1, 0.95, 0.75, 0.35), 3.0, true)
			# leaf emblem
			var em := chest + r * 2.0 - u * 30.0
			_plate(PackedVector2Array([em + u * 16.0, em + r * 10.0 - u * 4.0, em - u * 15.0, em - r * 8.0 - u * 2.0]), ccloth, 3.5)
			draw_line(em + u * 14.0, em - u * 13.0, Color(1, 0.92, 0.7, 0.5), 2.5, true)
		"magma":
			var pts := PackedVector2Array([
				chest + r * 31.0 + u * 4.0, chest + r * 45.0 - u * 14.0, chest + r * 31.0 - u * 58.0,
				chest + r * 6.0 - u * 78.0, chest - r * 22.0 - u * 58.0, chest - r * 28.0 - u * 10.0,
				chest - r * 6.0 + u * 2.0,
			])
			_plate(pts, cm, 6.0)
			# magma cracks
			var cracks := [
				[chest + r * 16.0 - u * 8.0, chest + r * 8.0 - u * 26.0, chest + r * 18.0 - u * 38.0, chest + r * 6.0 - u * 54.0],
				[chest - r * 10.0 - u * 14.0, chest + r * 0.0 - u * 28.0, chest - r * 10.0 - u * 42.0],
				[chest + r * 8.0 - u * 26.0, chest - r * 2.0 - u * 34.0, chest - r * 6.0 - u * 52.0],
			]
			var pulse := 0.8 + 0.2 * sin(t * 5.0)
			for cr in cracks:
				var pts2 := PackedVector2Array(cr)
				draw_polyline(pts2, Color(1.0, 0.92, 0.62, 0.85), 6.0, true)
				draw_polyline(pts2, Color(cg.r, cg.g, cg.b, pulse), 3.2, true)
			# chest vents
			for k in 2:
				var v := chest + r * (26.0 - k * 12.0) - u * (20.0 + k * 16.0)
				draw_line(v - r * 5.0, v + r * 5.0, csd, 5.0, true)
	# belt
	var bc := pelvis + u * 10.0
	var belt_fill := ccloth_d
	var buckle_fill := ca
	match style:
		"volt":
			belt_fill = csd
			buckle_fill = cmetal
		"talon":
			belt_fill = ccloth_d
			buckle_fill = ca
		"magma":
			belt_fill = cmetal.darkened(0.35)
			buckle_fill = cmetal
		"kade":
			buckle_fill = ca
	_capsule(bc - r * waist_w * 0.56, bc + r * waist_w * 0.56, 21.0 * S, 21.0 * S, belt_fill, 4.5, 0.12)
	_circle_out(bc + r * 4.0, 11.0 * S, buckle_fill, 4.0)
	draw_circle(bc + r * 4.0, 4.2 * S, csd)
	if style == "volt" or style == "magma":
		draw_circle(bc + r * 4.0, 3.0 * S, ca if style == "volt" else cg)


# ---------------------------------------------------------------------------
# heads
# ---------------------------------------------------------------------------
func _oval_pts(center: Vector2, rf: float, ru: float, axis_f: Vector2, axis_u: Vector2, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(center + axis_f * cos(a) * rf + axis_u * sin(a) * ru)
	return pts


func _eye_glow(a: Vector2, b: Vector2, width: float) -> void:
	draw_line(a, b, Color(cg.r, cg.g, cg.b, 0.28), width * 2.8, true)
	draw_line(a, b, Color(ca.r, ca.g, ca.b, 0.9), width * 1.3, true)
	draw_line(a, b, Color(1, 1, 1, 0.95), width * 0.55, true)


func _draw_head(p: Dictionary) -> void:
	var S := limb_scale
	var hc: Vector2 = p.head
	var hr: Vector2 = p.hr
	var hd: Vector2 = p.hd
	var R := 35.0 * S
	var pt := func(x: float, y: float) -> Vector2:
		return hc + hr * (x * S) + hd * (y * S)
	match style:
		"kade":
			# cowl wrapping the neck
			_capsule(pt.call(-22.0, -28.0), pt.call(12.0, -32.0), 22.0 * S, 24.0 * S, ccloth_d, 5.5, 0.12)
			_circle_out(hc, R, cm, 7.0)
			# hood seam
			draw_line(pt.call(-16.0, 30.0), pt.call(8.0, 34.0), cmd.lightened(0.08), 5.0, true)
			# face
			var face := _oval_pts(pt.call(11.0, -1.0), 19.0 * S, 22.0 * S, hr, hd)
			draw_colored_polygon(face, ck)
			var face_o := face.duplicate(); face_o.append(face[0])
			draw_polyline(face_o, OUT, 4.5, true)
			# mask
			var mask := _oval_pts(pt.call(14.0, -17.0), 17.5 * S, 12.5 * S, hr, hd)
			draw_colored_polygon(mask, csd)
			var mask_o := mask.duplicate(); mask_o.append(mask[0])
			draw_polyline(mask_o, OUT, 4.0, true)
			draw_line(pt.call(6.0, -16.0), pt.call(25.0, -14.0), cmd.lightened(0.1), 3.0, true)
			# eye band + burning eye
			_capsule(pt.call(2.0, 8.0), pt.call(30.0, 6.0), 13.0 * S, 12.0 * S, Color("#0a0b14"), 0.0, 0.0)
			_eye_glow(pt.call(18.0, 8.5), pt.call(29.5, 4.5), 5.0 * S)
		"volt":
			# neck
			_capsule(pt.call(-4.0, -34.0), pt.call(2.0, -16.0), 30.0 * S, 30.0 * S, csd, 5.5, 0.1)
			# helmet shell
			_circle_out(hc, R, cs, 7.0)
			# top armour plate
			_plate(PackedVector2Array([pt.call(-24.0, 18.0), pt.call(-8.0, 34.0), pt.call(22.0, 28.0), pt.call(12.0, 14.0), pt.call(-8.0, 12.0)]), cmd, 4.8)
			# rear fin
			_plate(PackedVector2Array([pt.call(-12.0, 10.0), pt.call(-38.0, 30.0), pt.call(-30.0, 4.0), pt.call(-16.0, -4.0)]), cmetal.darkened(0.15), 4.5)
			draw_circle(pt.call(-36.0, 27.0), 4.2 * S, cg)
			# visor
			_plate(PackedVector2Array([pt.call(1.0, 9.0), pt.call(33.0, 5.0), pt.call(37.0, -8.0), pt.call(10.0, -16.0), pt.call(-3.0, 0.0)]), Color("#070b16"), 4.8)
			_eye_glow(pt.call(11.0, 0.0), pt.call(32.5, -3.5), 6.0 * S)
			draw_line(pt.call(20.0, -8.0), pt.call(28.0, -12.0), Color(cg.r, cg.g, cg.b, 0.65), 3.0, true)
			# rebreather
			_plate(PackedVector2Array([pt.call(2.0, -20.0), pt.call(28.0, -18.0), pt.call(24.0, -37.0), pt.call(5.0, -34.0)]), cmetal, 4.2)
			draw_line(pt.call(9.0, -25.0), pt.call(22.0, -26.0), csd, 3.5, true)
			draw_line(pt.call(9.0, -31.0), pt.call(20.0, -32.0), csd, 3.0, true)
		"talon":
			# feathers behind the hood
			_capsule(pt.call(-12.0, 25.0), pt.call(-46.0, 44.0), 15.0 * S, 9.0 * S, cmd, 4.2, 0.12)
			_capsule(pt.call(-46.0, 44.0), pt.call(-82.0, 40.0), 9.0 * S, 3.0 * S, ca, 3.4, 0.08)
			_capsule(pt.call(-14.0, 12.0), pt.call(-42.0, 18.0), 13.0 * S, 8.0 * S, cm, 4.0, 0.12)
			_capsule(pt.call(-42.0, 18.0), pt.call(-74.0, 6.0), 8.0 * S, 3.0 * S, ca.darkened(0.1), 3.2, 0.08)
			# hood
			_circle_out(hc, R, cm, 7.0)
			# pointed hood peak
			_plate(PackedVector2Array([pt.call(-20.0, 24.0), pt.call(-30.0, 46.0), pt.call(-4.0, 30.0)]), cm, 6.0)
			draw_line(pt.call(-22.0, 24.0), pt.call(-6.0, 30.0), cmd, 4.5, true)
			# face
			var face := _oval_pts(pt.call(11.0, -2.0), 19.0 * S, 21.0 * S, hr, hd)
			draw_colored_polygon(face, ck)
			var face_o := face.duplicate(); face_o.append(face[0])
			draw_polyline(face_o, OUT, 4.5, true)
			# gold beak mask
			_plate(PackedVector2Array([pt.call(1.0, -8.0), pt.call(36.0, -11.0), pt.call(12.0, -29.0), pt.call(0.0, -22.0)]), ca, 4.5)
			draw_line(pt.call(9.0, -17.0), pt.call(29.0, -13.0), cmd, 3.0, true)
			# eye band + eye
			_capsule(pt.call(2.0, 8.0), pt.call(29.0, 6.0), 13.0 * S, 12.0 * S, cs, 0.0, 0.0)
			_eye_glow(pt.call(17.0, 8.0), pt.call(28.5, 4.5), 5.0 * S)
			# hood rim
			draw_arc(hc, R - 5.0, -2.55, -1.0, 12, Color(cmd.r, cmd.g, cmd.b, 0.9), 5.0, true)
		"magma":
			# neck vents
			_capsule(pt.call(-14.0, -32.0), pt.call(6.0, -32.0), 34.0 * S, 34.0 * S, csd, 5.5, 0.12)
			# stubby basalt horns
			_plate(PackedVector2Array([pt.call(-14.0, 26.0), pt.call(-4.0, 46.0), pt.call(8.0, 30.0), pt.call(2.0, 18.0)]), cmetal, 5.0)
			_plate(PackedVector2Array([pt.call(-24.0, 16.0), pt.call(-42.0, 32.0), pt.call(-28.0, 6.0)]), cmetal, 4.8)
			# skull
			_circle_out(hc, R + 1.0, ckd, 7.5)
			# cracks
			draw_polyline(PackedVector2Array([pt.call(0.0, 28.0), pt.call(8.0, 18.0), pt.call(0.0, 10.0), pt.call(5.0, 2.0)]), Color(1.0, 0.93, 0.64, 0.9), 6.5, true)
			draw_polyline(PackedVector2Array([pt.call(0.0, 28.0), pt.call(8.0, 18.0), pt.call(0.0, 10.0), pt.call(5.0, 2.0)]), cg, 3.2, true)
			draw_polyline(PackedVector2Array([pt.call(-16.0, 22.0), pt.call(-10.0, 10.0), pt.call(-18.0, -2.0), pt.call(-12.0, -12.0)]), cg, 5.0, true)
			draw_polyline(PackedVector2Array([pt.call(-16.0, 22.0), pt.call(-10.0, 10.0), pt.call(-18.0, -2.0), pt.call(-12.0, -12.0)]), Color(1.0, 0.94, 0.68, 0.85), 2.2, true)
			# heavy jaw
			_plate(PackedVector2Array([pt.call(0.0, -20.0), pt.call(32.0, -17.0), pt.call(27.0, -38.0), pt.call(4.0, -36.0)]), cmetal, 5.0)
			for k in 3:
				draw_line(pt.call((6.0 + k * 8.0), -23.0), pt.call((6.0 + k * 8.0), -32.0), csd, 3.2, true)
			# brow plate
			_plate(PackedVector2Array([pt.call(3.0, 17.0), pt.call(29.0, 12.0), pt.call(35.0, 2.0), pt.call(8.0, 5.0)]), cmetal, 4.8)
			# burning eye
			var eye: Vector2 = pt.call(23.0, -1.0)
			draw_circle(eye, 11.0 * S, Color(cg.r, cg.g, cg.b, 0.28))
			draw_circle(eye, 6.8 * S, cg)
			draw_circle(eye, 3.6 * S, ceye)
			draw_circle(eye + hr * 1.2 * S, 1.7 * S, Color(1, 1, 1, 0.95))


# ---------------------------------------------------------------------------
# strike trails, hand charge FX, front armor
# ---------------------------------------------------------------------------
func _draw_strike_trail(p: Dictionary) -> void:
	if f.state != "attack" or f.move.is_empty() or bool(f.move.get("projectile", false)):
		return
	var st := float(f.move.get("startup", 0.1))
	var ae := st + float(f.move.get("active", 0.05))
	var mt: float = f.move_time
	if mt < st or mt > ae + 0.07:
		return
	var k := clampf((mt - st) / maxf(0.001, ae - st), 0.0, 1.0)
	var fade := 1.0 - clampf((mt - ae) / 0.07, 0.0, 1.0)
	var aa := Color(cg.r, cg.g, cg.b, 0.36 * fade)
	var bb := Color(1, 1, 1, 0.28 * fade)
	match f.move_name:
		"s_h":
			var sh: Vector2 = p.sh_f
			var d: Vector2 = p.ha_f - sh
			var ang := d.angle()
			var rad := d.length() * 0.86
			draw_arc(sh, rad, ang - 1.15 * k, ang + 0.12, 18, aa, 30.0 * limb_scale, true)
			draw_arc(sh, rad, ang - 0.8 * k, ang + 0.08, 14, bb, 9.0, true)
		"j_h", "c_h":
			var ha: Vector2 = p.ha_f
			var fin: Vector2 = p.an_f if f.move_name == "j_h" else p.toe_f
			var dirv := (fin - p.pelvis)
			if f.move_name == "c_h":
				dirv = (p.an_f - p.pelvis)
			dirv = dirv.normalized()
			for i in 4:
				var back := fin - dirv * (24.0 + i * 20.0)
				draw_circle(back, (24.0 - i * 4.5) * limb_scale, Color(aa.r, aa.g, aa.b, aa.a * (1.0 - i * 0.18)))
			if f.move_name == "j_h":
				draw_line(p.an_f - dirv * 70.0, p.an_f - dirv * 8.0, bb, 11.0, true)
		_:
			var hand: Vector2 = p.ha_f
			var el: Vector2 = p.el_f
			var fdir := (hand - el).normalized()
			for i in 3:
				var q := hand - fdir * (16.0 + i * 18.0)
				draw_circle(q, (16.0 - i * 3.0) * limb_scale, Color(aa.r, aa.g, aa.b, aa.a * (1.0 - i * 0.25)))


func _draw_hand_glow(p: Dictionary) -> void:
	if f.state != "attack" or f.move.is_empty():
		return
	if f.move_name != "special" and f.move_name != "super":
		return
	var st := float(f.move.get("startup", 0.2))
	var mt: float = f.move_time
	var is_super: bool = f.move_name == "super"
	var col: Color = Color(str(f.move.get("color", "#ff8a3a")))
	var glow: Color = Color(str(f.move.get("glow", "#fff0b0")))
	var strength := 0.0
	var burst := 0.0
	if mt <= st:
		strength = clampf(mt / st, 0.0, 1.0)
	elif mt < st + 0.28:
		burst = 1.0 - clampf((mt - st) / 0.28, 0.0, 1.0)
		strength = burst
	if strength <= 0.0:
		return
	var base_r := (15.0 + 22.0 * strength) * limb_scale * (1.35 if is_super else 1.0)
	for hand in [p.ha_f, p.ha_b]:
		var hc: Vector2 = hand
		draw_circle(hc, base_r * 2.0 + burst * 36.0, Color(col.r, col.g, col.b, 0.10 + 0.12 * strength))
		draw_circle(hc, base_r * 1.25 + burst * 18.0, Color(col.r, col.g, col.b, 0.22 + 0.2 * strength))
		draw_circle(hc, base_r * 0.68, Color(glow.r, glow.g, glow.b, 0.6 + 0.3 * strength))
		draw_circle(hc, base_r * 0.34, Color(1, 1, 1, 0.9))
		# orbiting sparks while charging
		if mt <= st:
			for i in 4:
				var a := t * 11.0 + float(i) * TAU / 4.0
				var orb := hc + Vector2(cos(a), sin(a) * 0.8) * (base_r * 1.4 + 8.0)
				draw_circle(orb, 3.8, Color(glow.r, glow.g, glow.b, 0.8 * strength))
	if burst > 0.0:
		var mid: Vector2 = (p.ha_f + p.ha_b) * 0.5
		draw_arc(mid, (40.0 + (1.0 - burst) * 120.0), 0.0, TAU, 28, Color(glow.r, glow.g, glow.b, 0.45 * burst), 7.0, true)


func _draw_front_bits(p: Dictionary) -> void:
	_draw_strike_trail(p)
	_draw_hand_glow(p)
	if f.state == "victory":
		var c: Vector2 = p.chest + Vector2(8.0, 10.0)
		for i in 3:
			var rr := 110.0 + i * 34.0 + sin(t * 4.0 + i) * 8.0
			draw_arc(c, rr, t * 0.8 + i, t * 0.8 + i + 2.2, 20, Color(cg.r, cg.g, cg.b, 0.22 - i * 0.05), 5.0, true)
		for i in 7:
			var a := t * 1.8 + float(i) * 0.9
			var q := c + Vector2(cos(a) * (110.0 + i * 14.0), sin(a * 1.3) * 150.0 - 60.0)
			draw_circle(q, 4.0, Color(ca.r, ca.g, ca.b, 0.55 + 0.3 * sin(t * 5.0 + i)))
	_draw_pauldron(p.sh_f, true, p)
