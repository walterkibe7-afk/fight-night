class_name FxLayer
extends Node2D
## Lightweight procedural VFX: hit sparks, rings, shockwaves, dust, shards,
## screen flashes and KO bursts. Everything is particles drawn in _draw().

var game
var view := Vector2(1920.0, 1080.0)
var parts: Array = []
var paused := false
var t := 0.0
var flash_col := Color.WHITE
var flash_a := 0.0
var flash_decay := 0.0
var rng := RandomNumberGenerator.new()


func setup(p_game, p_view: Vector2) -> void:
	game = p_game
	view = p_view
	z_index = 30
	rng.seed = 90210


func _process(delta: float) -> void:
	if paused:
		return
	t += delta
	var i := 0
	while i < parts.size():
		var p: Dictionary = parts[i]
		p.life -= delta
		if p.life <= 0.0:
			parts.remove_at(i)
			continue
		var v: Vector2 = p.vel
		v.y += float(p.grav) * delta
		v *= pow(float(p.drag), delta * 60.0)
		p.vel = v
		p.pos += v * delta
		p.rot += float(p.spin) * delta
		i += 1
	if flash_a > 0.0:
		flash_a = maxf(0.0, flash_a - flash_decay * delta)
	queue_redraw()


func _add(kind: String, pos: Vector2, vel: Vector2, life: float, size: float, color: Color, o: Dictionary = {}) -> Dictionary:
	if parts.size() > 420:
		return {}
	var p := {
		"kind": kind, "pos": pos, "vel": vel, "life": life, "max_life": life, "size": size,
		"color": color, "grav": float(o.get("grav", 0.0)), "drag": float(o.get("drag", 0.985)),
		"spin": float(o.get("spin", 0.0)), "rot": float(o.get("rot", rng.randf_range(0.0, TAU))),
		"end_size": float(o.get("end_size", size)), "width": float(o.get("width", 4.0)),
		"grow": float(o.get("grow", 0.0)), "aspect": float(o.get("aspect", 1.0)),
	}
	parts.append(p)
	return p


func flash(color: Color, alpha: float, duration: float) -> void:
	flash_col = color
	flash_a = maxf(flash_a, alpha)
	flash_decay = alpha / maxf(0.02, duration)


func _col(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))


# ---------------------------------------------------------------------------
# public spawners
# ---------------------------------------------------------------------------
func hit(pos: Vector2, main: Color, glow: Color, strength: float = 1.0, heavy: bool = false, blocked: bool = false, is_super: bool = false) -> void:
	var s := strength
	if blocked:
		# guard spark: cool blue-white ring + short sparks
		var guard_col := Color(0.55, 0.82, 1.0)
		_add("shield", pos, Vector2.ZERO, 0.2, 46.0 * s, guard_col, {"end_size": 78.0 * s, "width": 6.0})
		_add("ring", pos, Vector2.ZERO, 0.22, 12.0, guard_col, {"end_size": 64.0 * s, "width": 5.0})
		for i in 6:
			var a := rng.randf_range(-1.2, 1.2) + (0.0 if i % 2 == 0 else PI)
			var v := Vector2(cos(a), sin(a)) * rng.randf_range(260.0, 520.0) * s
			_add("spark", pos, v, rng.randf_range(0.16, 0.28), rng.randf_range(5.0, 9.0), Color(0.8, 0.93, 1.0), {"grav": 500.0, "drag": 0.95})
		_add("burst", pos, Vector2.ZERO, 0.12, 26.0 * s, Color(0.9, 0.97, 1.0))
		return
	# impact flash
	_add("burst", pos, Vector2.ZERO, 0.13, 42.0 * s, Color(1.0, 0.97, 0.86), {"spin": rng.randf_range(-6.0, 6.0)})
	_add("burst", pos, Vector2.ZERO, 0.16, 26.0 * s, glow, {"spin": rng.randf_range(-9.0, 9.0)})
	_add("ring", pos, Vector2.ZERO, 0.24, 14.0, glow, {"end_size": 86.0 * s, "width": 6.0})
	_add("circle", pos, Vector2.ZERO, 0.2, 46.0 * s, main, {"end_size": 10.0})
	# sparks
	var n := int(6 + 5 * s) if not heavy else int(9 + 6 * s)
	if is_super:
		n += 8
	for i in n:
		var a := rng.randf_range(0.0, TAU)
		var sp := rng.randf_range(260.0, 760.0) * (0.7 + 0.4 * s)
		var v := Vector2(cos(a), sin(a) * 0.85) * sp + Vector2(0.0, -170.0)
		var c := glow if i % 3 == 0 else (main if i % 3 == 1 else Color(1.0, 0.96, 0.8))
		_add("spark", pos, v, rng.randf_range(0.22, 0.46), rng.randf_range(6.0, 12.0) * s, c, {"grav": 980.0, "drag": 0.975})
	if heavy or is_super:
		for i in int(3 + 3 * s):
			var a2 := rng.randf_range(-PI, 0.0)
			var v2 := Vector2(cos(a2), sin(a2)) * rng.randf_range(300.0, 700.0) * s
			_add("shard", pos, v2, rng.randf_range(0.3, 0.55), rng.randf_range(7.0, 13.0) * s, main.lerp(Color.WHITE, 0.2), {"grav": 1200.0, "spin": rng.randf_range(-10.0, 10.0), "drag": 0.98})
	if is_super:
		_add("ring", pos, Vector2.ZERO, 0.42, 40.0, main, {"end_size": 230.0, "width": 10.0})
		_add("ring", pos, Vector2.ZERO, 0.5, 20.0, glow, {"end_size": 170.0, "width": 5.0})
		flash(Color(1.0, 0.95, 0.85), 0.5, 0.22)


func clash(pos: Vector2, col_a: Color, col_b: Color) -> void:
	_add("burst", pos, Vector2.ZERO, 0.2, 58.0, Color(1, 1, 1))
	_add("ring", pos, Vector2.ZERO, 0.32, 20.0, col_a, {"end_size": 150.0, "width": 8.0})
	_add("ring", pos, Vector2.ZERO, 0.36, 10.0, col_b, {"end_size": 110.0, "width": 6.0})
	_add("circle", pos, Vector2.ZERO, 0.28, 80.0, col_a.lerp(col_b, 0.5), {"end_size": 16.0})
	for i in 18:
		var a := rng.randf_range(0.0, TAU)
		var v := Vector2(cos(a), sin(a)) * rng.randf_range(300.0, 900.0)
		var c := col_a if i % 2 == 0 else col_b
		_add("spark", pos, v, rng.randf_range(0.25, 0.55), rng.randf_range(6.0, 13.0), c, {"grav": 700.0, "drag": 0.97})
	flash(Color(0.95, 0.97, 1.0), 0.24, 0.16)
	if game:
		game.add_shake(9.0, 0.22)


func dust(pos: Vector2, dir: float = 0.0, color: Color = Color(\"#cdd6ea\"), strength: float = 1.0) -> void:
	for i in 7:
		var side := -1.0 if i % 2 == 0 else 1.0
		var v := Vector2(side * rng.randf_range(40.0, 150.0) + dir * 60.0, -rng.randf_range(12.0, 70.0))
		_add("circle", pos + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-3.0, 4.0)), v, rng.randf_range(0.25, 0.46),
			rng.randf_range(10.0, 20.0) * strength, Color(color.r, color.g, color.b, 0.35), {"end_size": 34.0 * strength, "drag": 0.93, "grav": -20.0})
	_add("ring", pos, Vector2.ZERO, 0.26, 16.0, Color(color.r, color.g, color.b, 0.55), {"end_size": 72.0 * strength, "width": 4.0, "aspect": 0.3})


func cast(pos: Vector2, col: Color, glow: Color, super: bool = false) -> void:
	var s := 1.5 if super else 1.0
	_add("ring", pos, Vector2.ZERO, 0.3, 16.0, glow, {"end_size": 92.0 * s, "width": 6.0})
	_add("ring", pos, Vector2.ZERO, 0.24, 8.0, col, {"end_size": 62.0 * s, "width": 9.0})
	_add("burst", pos, Vector2.ZERO, 0.16, 34.0 * s, glow)
	for i in 9:
		var a := rng.randf_range(0.0, TAU)
		var v := Vector2(cos(a), sin(a)) * rng.randf_range(120.0, 330.0) * s
		_add("circle", pos, v, rng.randf_range(0.25, 0.45), rng.randf_range(7.0, 13.0) * s, col, {"end_size": 2.0, "drag": 0.94})


func super_freeze(center: Vector2, col: Color, glow: Color) -> void:
	flash(glow, 0.32, 0.25)
	_add("ring", center, Vector2.ZERO, 0.6, 40.0, col, {"end_size": 520.0, "width": 14.0})
	_add("ring", center, Vector2.ZERO, 0.7, 20.0, glow, {"end_size": 360.0, "width": 6.0})
	for i in 16:
		var a := rng.randf_range(0.0, TAU)
		var v := Vector2(cos(a), sin(a)) * rng.randf_range(350.0, 900.0)
		_add("spark", center, v, rng.randf_range(0.35, 0.65), rng.randf_range(8.0, 15.0), glow, {"grav": 0.0, "drag": 0.94})
	for i in 10:
		var a2 := rng.randf_range(0.0, TAU)
		var p := center + Vector2(cos(a2), sin(a2) * 0.72) * rng.randf_range(130.0, 420.0)
		_add("circle", p, Vector2(0.0, -rng.randf_range(20.0, 70.0)), rng.randf_range(0.5, 0.9), rng.randf_range(4.0, 9.0), glow, {"end_size": 1.0, "drag": 0.95})


func ko(pos: Vector2, col: Color, glow: Color) -> void:
	flash(Color(1.0, 0.9, 0.86), 0.62, 0.42)
	_add("burst", pos, Vector2.ZERO, 0.3, 130.0, Color(1, 1, 1))
	_add("ring", pos, Vector2.ZERO, 0.6, 30.0, glow, {"end_size": 460.0, "width": 18.0})
	_add("ring", pos, Vector2.ZERO, 0.75, 16.0, col, {"end_size": 320.0, "width": 10.0})
	_add("ring", pos, Vector2.ZERO, 0.55, 20.0, Color(1.0, 0.95, 0.85), {"end_size": 210.0, "width": 6.0})
	for i in 28:
		var a := rng.randf_range(0.0, TAU)
		var sp := rng.randf_range(420.0, 1250.0)
		var v := Vector2(cos(a), sin(a) * 0.9) * sp
		var c := glow if i % 3 == 0 else col
		if i % 5 == 0:
			_add("shard", pos, v, rng.randf_range(0.5, 0.9), rng.randf_range(10.0, 20.0), c, {"grav": 900.0, "spin": rng.randf_range(-12.0, 12.0), "drag": 0.975})
		else:
			_add("spark", pos, v, rng.randf_range(0.4, 0.8), rng.randf_range(8.0, 16.0), c, {"grav": 300.0, "drag": 0.965})
	for i in 5:
		_add("circle", pos, Vector2(rng.randf_range(-90.0, 90.0), -rng.randf_range(40.0, 130.0)), rng.randf_range(0.6, 1.0),
			rng.randf_range(30.0, 55.0), Color(0.12, 0.1, 0.16, 0.4), {"end_size": 90.0, "drag": 0.95, "grav": -30.0})


func super_ready(pos: Vector2, col: Color, glow: Color) -> void:
	_add("ring", pos, Vector2.ZERO, 0.5, 20.0, glow, {"end_size": 130.0, "width": 6.0})
	_add("ring", pos, Vector2.ZERO, 0.65, 10.0, col, {"end_size": 190.0, "width": 4.0})
	for i in 10:
		var a := t * 2.0 + float(i) * TAU / 10.0
		var p := pos + Vector2(cos(a), sin(a) * 0.8) * rng.randf_range(50.0, 100.0)
		_add("circle", p, Vector2(0.0, -rng.randf_range(40.0, 110.0)), rng.randf_range(0.4, 0.8), rng.randf_range(4.0, 8.0), glow, {"end_size": 1.0, "drag": 0.95})


func wake_ring(pos: Vector2, col: Color) -> void:
	_add("ring", pos, Vector2.ZERO, 0.35, 20.0, col, {"end_size": 120.0, "width": 5.0, "aspect": 0.3})


# ---------------------------------------------------------------------------
# drawing
# ---------------------------------------------------------------------------
func _draw() -> void:
	for p in parts:
		var k: float = clampf(float(p.life) / float(p.max_life), 0.0, 1.0)
		var pos: Vector2 = p.pos
		var col: Color = p.color
		var size: float = p.size
		match str(p.kind):
			"spark":
				var v: Vector2 = p.vel
				var tail := pos - v * 0.045
				draw_line(tail, pos, _col(col, col.a * k ** 0.5), size * (0.4 + 0.6 * k), true)
				draw_circle(pos, size * 0.42 * k, _col(Color(1, 1, 1), k * 0.9))
			"circle":
				var r := lerpf(float(p.end_size), size, k ** 0.6)
				draw_circle(pos, r * 1.55, _col(col, col.a * k * 0.22))
				draw_circle(pos, r, _col(col, col.a * k * 0.75))
			"ring":
				var end_s: float = p.end_size
				var rr := lerpf(size, end_s, 1.0 - k ** 1.8)
				var w: float = p.width
				var aspect: float = p.aspect
				if aspect >= 0.99:
					draw_arc(pos, rr, 0.0, TAU, 40, _col(col, col.a * k ** 0.8), w * (0.35 + 0.65 * k), true)
				else:
					GameStyle.ellipse(self, pos, rr, rr * aspect, _col(col, col.a * k ** 0.8), w * (0.35 + 0.65 * k), false)
			"burst":
				var sc := 1.0 + (1.0 - k) * 0.9
				var R := size * sc
				var pts := PackedVector2Array()
				var spikes := 8
				for i in spikes * 2:
					var a2 := float(i) * PI / float(spikes) + float(p.rot)
					var rad := R if i % 2 == 0 else R * 0.34
					pts.append(pos + Vector2(cos(a2), sin(a2)) * rad)
				draw_colored_polygon(pts, _col(col, col.a * k ** 0.7))
				draw_circle(pos, R * 0.42, _col(Color(1, 1, 1), k ** 0.8))
			"shard":
				var R2 := size * (0.5 + 0.5 * k)
				var rot: float = p.rot
				var p0 := pos + Vector2(cos(rot), sin(rot)) * R2
				var p1 := pos + Vector2(cos(rot + PI * 0.5), sin(rot + PI * 0.5)) * R2 * 0.45
				var p2 := pos + Vector2(cos(rot + PI), sin(rot + PI)) * R2
				var p3 := pos + Vector2(cos(rot - PI * 0.5), sin(rot - PI * 0.5)) * R2 * 0.45
				draw_colored_polygon(PackedVector2Array([p0, p1, p2, p3]), _col(col, col.a * k ** 0.6))
			"shield":
				var s0 := lerpf(float(p.end_size), size, k)
				var w2: float = p.width
				for seg in 6:
					var a3 := float(seg) * TAU / 6.0 + (1.0 - k) * 0.6
					draw_arc(pos, s0, a3, a3 + TAU / 6.0 * 0.62, 8, _col(col, col.a * k), w2, true)
				draw_arc(pos, s0 * 0.62, -PI * 0.5, PI * 0.5, 12, _col(Color(1, 1, 1), col.a * k * 0.8), w2 * 0.6, true)
	if flash_a > 0.002:
		draw_rect(Rect2(-90.0, -90.0, view.x + 180.0, view.y + 180.0), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))
