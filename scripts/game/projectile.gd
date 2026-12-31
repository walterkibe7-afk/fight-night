class_name Projectile
extends Node2D
## A special / super projectile. All visuals are procedurally drawn each frame.

var game
var owner_fighter
var owner_index := 0
var move: Dictionary = {}
var style := "fire"
var is_super := false
var serial := 0
var velocity := Vector2.ZERO
var radius := 30.0
var age := 0.0
var max_life := 4.5
var dead := false
var level := "mid"
var damage := 0.0
var chip := 0.0
var color := Color(\"#ff7a2a\")
var glow := Color(\"#fff0a8\")
var facing := 1


func setup(p_game, p_owner, p_move: Dictionary, p_serial: int, speed_mul: float = 1.0) -> void:
	game = p_game
	owner_fighter = p_owner
	owner_index = p_owner.index
	move = p_move
	serial = p_serial
	style = str(p_owner.data.get("style", "fire"))
	is_super = bool(p_move.get("is_super", false))
	facing = p_owner.facing
	radius = float(p_move.get("radius", 30.0))
	level = str(p_move.get("level", "mid"))
	damage = float(p_move.get("damage", 50.0))
	chip = float(p_move.get("chip", 8.0))
	color = Color(str(p_move.get("color", "#ff7a2a")))
	glow = Color(str(p_move.get("glow", "#fff0a8")))
	velocity = Vector2(facing * float(p_move.get("speed", 900.0)) * speed_mul, 0.0)
	z_index = 14 if is_super else 12
	if style == "magma" and not is_super:
		position = p_owner.position + Vector2(facing * 96.0, -74.0)
	else:
		position = p_owner.position + Vector2(facing * 96.0, -250.0)
	age = 0.0


func tick(delta: float) -> void:
	if dead:
		return
	age += delta
	position += velocity * delta
	queue_redraw()
	if age > max_life:
		dead = true
		return
	if game != null:
		if position.x < -180.0 or position.x > game.view_w + 180.0:
			dead = true


func is_dead() -> bool:
	return dead


func kill() -> void:
	dead = true


## Returns true if the projectile's body overlaps the defender's hurtbox.
func hits(defender) -> bool:
	if dead or defender == null:
		return false
	var half_w := 54.0 * float(defender.data.get("build", 1.0))
	var dx: float = absf(defender.position.x - position.x)
	if dx > radius + half_w:
		return false
	var height := 400.0 * float(defender.data.get("build", 1.0))
	if defender.state in ["crouch", "blockstun"] and defender.grounded:
		if defender.state == "crouch" or defender.block_crouching:
			height = 255.0
	elif defender.state in ["knockdown", "ko"] and defender.grounded:
		height = 110.0
	var top: float = defender.position.y - height
	var bottom: float = defender.position.y
	return position.y + radius * 0.7 >= top and position.y - radius * 0.7 <= bottom


func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))


func _draw() -> void:
	match style:
		"bolt":
			_draw_bolt()
		"blade":
			_draw_blade()
		"magma":
			_draw_magma()
		_:
			_draw_fire()


func _draw_fire() -> void:
	var r := radius
	var d := float(facing)
	var flick := sin(age * 24.0 + serial) * 0.5 + 0.5
	# trailing embers
	for i in 7:
		var k := float(i) / 7.0
		var p := Vector2(-d * r * (0.8 + k * 3.4), sin(age * 17.0 + i * 1.7 + serial) * r * 0.3 * k)
		draw_circle(p, r * (0.36 * (1.0 - k * 0.8) + 0.06), _c(color.lerp(glow, 0.25), 0.26 * (1.0 - k)))
		draw_circle(p, r * 0.16 * (1.0 - k * 0.7), _c(glow, 0.4 * (1.0 - k)))
	# halo
	draw_circle(Vector2.ZERO, r * 2.2, _c(color, 0.10))
	draw_circle(Vector2.ZERO, r * 1.55, _c(color, 0.22))
	draw_circle(Vector2.ZERO, r * 1.1, _c(color.lerp(glow, 0.35), 0.65))
	# comet flame body
	var fl := func(x: float, y: float) -> Vector2:
		return Vector2(x * d, y)
	var pts := PackedVector2Array([
		fl.call(-r * 2.15, 0.0), fl.call(-r * 1.15, -r * (0.62 + 0.12 * flick)),
		fl.call(-r * 0.2, -r * (0.92 + 0.08 * flick)), fl.call(r * 0.72, -r * (0.55 + 0.1 * flick)),
		fl.call(r * 1.12, 0.0), fl.call(r * 0.72, r * (0.55 + 0.1 * (1.0 - flick))),
		fl.call(-r * 0.2, r * (0.92 + 0.08 * (1.0 - flick))), fl.call(-r * 1.15, r * (0.62 + 0.12 * (1.0 - flick))),
	])
	draw_colored_polygon(pts, _c(color.lerp(glow, 0.18), 0.96))
	var inner := PackedVector2Array([
		fl.call(-r * 1.25, 0.0), fl.call(-r * 0.4, -r * 0.6), fl.call(r * 0.45, -r * 0.5),
		fl.call(r * 0.8, 0.0), fl.call(r * 0.45, r * 0.5), fl.call(-r * 0.4, r * 0.6),
	])
	draw_colored_polygon(inner, _c(glow, 0.96))
	draw_circle(Vector2(d * r * 0.24, 0.0), r * 0.42, Color(1.0, 0.98, 0.9, 0.95))
	# flying sparks
	for i in 5:
		var a := age * 9.0 + i * 1.7 + serial
		var q := Vector2(cos(a) * r * (1.3 + 0.3 * sin(i * 2.0)), sin(a) * r * 0.95) - Vector2(d * r * 0.5, 0.0)
		draw_circle(q, r * 0.09 + 1.5, _c(glow, 0.75))
	if is_super:
		for k in 6:
			var a2 := age * 7.0 * d + float(k) * TAU / 6.0
			var c2 := Vector2(cos(a2), sin(a2) * 0.85) * r * 1.25
			draw_circle(c2, r * 0.3, _c(color.lerp(glow, 0.3), 0.55))
			draw_circle(c2, r * 0.14, _c(glow, 0.85))
		draw_arc(Vector2.ZERO, r * 1.72, age * 3.0, age * 3.0 + 4.4, 28, _c(glow, 0.4), 5.0, true)


func _draw_bolt() -> void:
	var r := radius
	var d := float(facing)
	var n := 8
	var pts: Array[Vector2] = []
	for i in n + 1:
		var k := float(i) / float(n)
		var x := lerpf(-r * 2.6, r * 1.0, k) * d
		var amp := sin(age * 70.0 + i * 2.4 + serial) * r * 0.58 * sin(k * PI)
		pts.append(Vector2(x, amp))
	var packed := PackedVector2Array(pts)
	# rear sparks
	for i in 6:
		var q := Vector2(-d * r * (1.2 + i * 0.55), sin(age * 33.0 + i * 2.1) * r * 0.4 * (0.4 + i * 0.1))
		draw_circle(q, r * 0.2 * (1.0 - i * 0.1), _c(color, 0.35))
	# halo
	draw_circle(Vector2.ZERO, r * 2.1, _c(color, 0.10))
	draw_circle(Vector2(d * r * 0.5, 0.0), r * 1.25, _c(color, 0.24))
	# main bolt
	draw_polyline(packed, _c(color, 0.3), r * 0.9, true)
	draw_polyline(packed, _c(color.lerp(glow, 0.25), 0.9), r * 0.42, true)
	draw_polyline(packed, Color(1, 1, 1, 0.95), r * 0.16, true)
	# forked arcs
	for f in 2:
		var fork: Array[Vector2] = []
		var base_i := 5 if f == 0 else 6
		var start: Vector2 = pts[base_i]
		fork.append(start)
		for j in 3:
			var k := float(j + 1)
			fork.append(start + Vector2(d * r * 0.28 * k, (f * 2.0 - 1.0) * k * r * 0.3 + sin(age * 55.0 + j * 2.5 + f + serial) * r * 0.14))
		var fp := PackedVector2Array(fork)
		draw_polyline(fp, _c(color, 0.55), r * 0.16, true)
		draw_polyline(fp, Color(1, 1, 1, 0.8), r * 0.06, true)
	# bright head
	draw_circle(Vector2(d * r * 0.82, 0.0), r * 0.62, _c(color.lerp(glow, 0.4), 0.85))
	draw_circle(Vector2(d * r * 0.82, 0.0), r * 0.32, Color(1, 1, 1, 0.96))
	if is_super:
		draw_circle(Vector2.ZERO, r * 1.9, _c(color, 0.16))
		draw_arc(Vector2.ZERO, r * 1.7, age * 5.0, age * 5.0 + 4.8, 26, _c(glow, 0.5), 5.0, true)
		for k in 4:
			var a := age * 6.0 + k * TAU / 4.0
			var c2 := Vector2(cos(a), sin(a)) * r * 1.3
			draw_circle(c2, r * 0.16, Color(1, 1, 1, 0.8))


func _draw_blade() -> void:
	var r := radius
	var d := float(facing)
	# wind streak behind
	for i in 6:
		var k := float(i) / 6.0
		var p := Vector2(-d * r * (0.8 + k * 3.2), sin(age * 12.0 + i * 1.3 + serial) * r * 0.5 * k)
		draw_arc(p, r * (0.8 - k * 0.4), 0.0, TAU, 18, _c(color, 0.26 * (1.0 - k)), r * 0.2, true)
	# glow
	draw_circle(Vector2.ZERO, r * 2.0, _c(color, 0.08))
	draw_circle(Vector2.ZERO, r * 1.35, _c(color, 0.16))
	# crescent blades (spin around the travel axis)
	var blades := 3 if is_super else 2
	for b in blades:
		var spin := age * 15.0 * d + float(b) * TAU / float(blades) + serial * 0.7
		_crescent(Vector2.ZERO, r * (1.18 if not is_super else 1.35), r * 0.72, spin, 0.25, _c(color.lerp(glow, 0.14 + b * 0.04), 0.95))
		_crescent(Vector2.ZERO, r * 0.95, r * 0.7, spin, 0.22, _c(glow, 0.9))
		_crescent(Vector2.ZERO, r * 0.74, r * 0.64, spin, 0.17, Color(1, 1, 1, 0.86))
	# bright slash core
	draw_circle(Vector2.ZERO, r * 0.28, Color(1, 1, 1, 0.9))
	if is_super:
		draw_arc(Vector2.ZERO, r * 1.62, age * 6.0, age * 6.0 + 4.6, 28, _c(color, 0.5), 5.0, true)
		draw_arc(Vector2.ZERO, r * 1.3, -age * 7.0, -age * 7.0 + 3.8, 24, _c(glow, 0.5), 4.0, true)


func _crescent(center: Vector2, outer: float, inner: float, rot: float, span: float, col: Color) -> void:
	var steps := 12
	var pts := PackedVector2Array()
	for i in steps + 1:
		var k := float(i) / float(steps)
		var a := rot - span + k * span * 2.0
		pts.append(center + Vector2(cos(a), sin(a) * 0.86) * outer)
	for i in steps + 1:
		var k := float(i) / float(steps)
		var a := rot + span - k * span * 2.0
		var taper := 0.55 + 0.45 * sin(k * PI)
		pts.append(center + Vector2(cos(a), sin(a) * 0.86) * lerpf(inner, outer, 1.0 - taper))
	draw_colored_polygon(pts, col)


func _draw_magma() -> void:
	var r := radius
	var d := float(facing)
	# ground glow
	for i in 3:
		GameStyle.ellipse(self, Vector2(d * r * 0.15, r * 0.72 - i * 10.0), r * (1.75 - i * 0.32), r * (0.42 - i * 0.07), _c(color, 0.07 + i * 0.06))
	# trailing lava globs along the ground
	for i in 6:
		var k := float(i) / 6.0
		var p := Vector2(-d * r * (1.2 + k * 3.2), r * (0.5 - 0.2 * sin(k * PI)) + sin(age * 14.0 + i * 1.9 + serial) * 4.0)
		draw_circle(p, r * (0.36 * (1.0 - k * 0.75) + 0.08), _c(color.darkened(0.25), 0.65 * (1.0 - k * 0.6)))
		draw_circle(p + Vector2(0, -r * 0.12), r * 0.17 * (1.0 - k * 0.6), _c(glow, 0.55 * (1.0 - k)))
	# rolling rock shell
	var hull := _blob_points(r * 0.95, r * 0.86, age * 6.5 * d, 14, 0.1, serial)
	draw_colored_polygon(hull, Color(\"#070912\"))
	var inner_hull := _blob_points(r * 0.84, r * 0.76, age * 6.5 * d, 14, 0.1, serial)
	draw_colored_polygon(inner_hull, color.darkened(0.42))
	# glowing cracks across the shell
	for i in 3:
		var a := age * 6.5 * d + float(i) * 2.1 + serial
		var base := Vector2(cos(a), sin(a)) * r * 0.3
		var crack := PackedVector2Array([
			base, base + Vector2(cos(a + 0.7), sin(a + 0.7)) * r * 0.28,
			base + Vector2(cos(a + 0.3), sin(a + 0.3)) * r * 0.6,
		])
		draw_polyline(crack, _c(glow, 0.85), 5.0, true)
		draw_polyline(crack, _c(color, 0.95), 2.4, true)
	# molten crest flames
	var fl := sin(age * 20.0 + serial) * 0.5 + 0.5
	var crest := PackedVector2Array([
		Vector2(-r * 1.35 * d, -r * 0.1), Vector2(-r * 0.85 * d, -r * (0.72 + 0.2 * fl)),
		Vector2(-r * 0.45 * d, -r * 0.42), Vector2(-r * 0.1 * d, -r * (1.02 + 0.28 * (1.0 - fl))),
		Vector2(r * 0.25 * d, -r * 0.5), Vector2(r * 0.62 * d, -r * (0.9 + 0.22 * fl)),
		Vector2(r * 0.95 * d, -r * 0.32), Vector2(r * 1.25 * d, r * 0.05), Vector2(r * 0.25 * d, r * 0.22),
		Vector2(-r * 0.5 * d, r * 0.18),
	])
	draw_colored_polygon(crest, _c(color, 0.95))
	var crest_in := PackedVector2Array([
		Vector2(-r * 0.8 * d, -r * 0.12), Vector2(-r * 0.35 * d, -r * 0.62), Vector2(-r * 0.05 * d, -r * 0.32),
		Vector2(r * 0.18 * d, -r * 0.74), Vector2(r * 0.48 * d, -r * 0.28), Vector2(r * 0.8 * d, -r * 0.42),
		Vector2(r * 0.86 * d, r * 0.04), Vector2(r * 0.05 * d, r * 0.12),
	])
	draw_colored_polygon(crest_in, _c(glow, 0.95))
	draw_circle(Vector2(r * 0.3 * d, -r * 0.05), r * 0.2, Color(1.0, 0.98, 0.86, 0.95))
	# flying embers
	for i in 5:
		var a2 := age * 4.0 + float(i) * 1.3 + serial
		var q := Vector2(-d * r * (0.4 + i * 0.35), -r * (0.85 + 0.45 * sin(a2) + 0.2 * i))
		draw_circle(q, 4.0 + 1.5 * sin(a2 * 2.0), _c(glow, 0.7))
	if is_super:
		draw_arc(Vector2(0.0, -r * 0.1), r * 1.55, age * 4.0, age * 4.0 + 4.2, 28, _c(glow, 0.4), 6.0, true)
		draw_circle(Vector2(d * r * 0.2, -r * 0.2), r * 0.95, _c(color, 0.14))


func _blob_points(rx: float, ry: float, rot: float, n: int, wobble: float, seed_: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		var rad := 1.0 + sin(a * 3.0 + rot * 0.6 + seed_) * wobble * 0.6 + cos(a * 5.0 - rot + seed_ * 0.3) * wobble * 0.4
		pts.append(Vector2(cos(a + rot * 0.25), sin(a + rot * 0.25)) * Vector2(rx * rad, ry * rad))
	return pts
