class_name Stage
extends Node2D
## Draws the cover-stretched stage artwork plus live ambient particles
## (rain on Neon District, embers on Ember Temple).

const BG_PATHS := [
	"res://assets/backgrounds/neon_district.png",
	"res://assets/backgrounds/ember_temple.png",
]
const PAD := 64.0
const FLOOR_RATIO := 862.0 / 1080.0

var game
var stage_index := 0
var view := Vector2(1920.0, 1080.0)
var tex: Texture2D
var t := 0.0
var particles: Array = []
var paused := false
var rng := RandomNumberGenerator.new()


func setup(p_game, p_stage: int, p_view: Vector2) -> void:
	game = p_game
	stage_index = p_stage % BG_PATHS.size()
	view = p_view
	z_index = -100
	tex = load(BG_PATHS[stage_index]) as Texture2D
	rng.seed = 1234 + stage_index * 77
	particles.clear()
	var count := 150 if stage_index == 0 else 110
	for i in count:
		particles.append(_make_particle())


func _make_particle() -> Dictionary:
	if stage_index == 0:
		return {
			"x": rng.randf(), "y": rng.randf(), "speed": rng.randf_range(820.0, 1500.0),
			"len": rng.randf_range(18.0, 52.0), "alpha": rng.randf_range(0.07, 0.24),
			"w": rng.randf_range(1.2, 2.4), "kind": 0,
		}
	return {
		"x": rng.randf_range(0.0, 1.0), "y": rng.randf_range(0.0, 1.0), "speed": rng.randf_range(28.0, 92.0),
		"drift": rng.randf_range(16.0, 58.0), "freq": rng.randf_range(0.8, 2.2), "phase": rng.randf_range(0.0, TAU),
		"size": rng.randf_range(1.6, 4.6), "alpha": rng.randf_range(0.3, 0.85),
		"kind": 1 if rng.randf() < 0.8 else 2, "hue": rng.randf_range(0.0, 1.0),
	}


func set_view(p_view: Vector2) -> void:
	view = p_view


func floor_line() -> float:
	return -PAD + FLOOR_RATIO * (view.y + PAD * 2.0)


func ground_offset() -> float:
	return 68.0 * ((view.y + PAD * 2.0) / 1080.0)


func _process(delta: float) -> void:
	if not paused:
		t += delta
	queue_redraw()


func _draw() -> void:
	var vw := view.x
	var vh := view.y
	if tex != null:
		draw_texture_rect(tex, Rect2(-PAD, -PAD, vw + PAD * 2.0, vh + PAD * 2.0), false)
	else:
		draw_rect(Rect2(-PAD, -PAD, vw + PAD * 2.0, vh + PAD * 2.0), Color(\"#0a0c1c\"))
	if stage_index == 0:
		_draw_rain(vw, vh)
	else:
		_draw_embers(vw, vh)


func _draw_rain(vw: float, vh: float) -> void:
	# faint drifting mist near the ground
	var fy := floor_line()
	for i in 5:
		var mx := fposmod(t * (9.0 + i * 3.0) + i * 470.0, vw + 700.0) - 350.0
		GameStyle.ellipse(self, Vector2(mx, fy + 40.0 + i * 16.0), 420.0, 46.0, Color(0.42, 0.55, 0.95, 0.035))
	# distant lightning flicker
	var flick := pow(maxf(0.0, sin(t * 0.41 + 1.3) * sin(t * 0.17 + 0.4)), 26.0)
	if flick > 0.01:
		draw_rect(Rect2(-PAD, -PAD, vw + PAD * 2.0, vh * 0.72), Color(0.62, 0.82, 1.0, 0.055 * flick))
	for p in particles:
		var y := fposmod(float(p.y) * (vh + 180.0) + t * float(p.speed), vh + 180.0) - 90.0
		var x := fposmod(float(p.x) * (vw + 220.0) - y * 0.22, vw + 220.0) - 110.0
		var ln: float = p.len
		var col := Color(0.68, 0.82, 1.0, p.alpha)
		if y > fy - 30.0 and y < fy + 60.0:
			# little splash glints where rain hits the rooftop
			draw_circle(Vector2(x, fy + 20.0 + fposmod(float(p.x) * 90.0, 60.0)), 1.6, Color(0.75, 0.9, 1.0, float(p.alpha) * 1.4))
		draw_line(Vector2(x, y), Vector2(x - ln * 0.22, y + ln), col, p.w, true)


func _draw_embers(vw: float, vh: float) -> void:
	# warm haze drifting across the courtyard
	var fy := floor_line()
	for i in 4:
		var mx := fposmod(t * (14.0 + i * 5.0) + i * 560.0, vw + 800.0) - 400.0
		GameStyle.ellipse(self, Vector2(mx, fy - 60.0 - i * 20.0), 460.0, 54.0, Color(1.0, 0.62, 0.3, 0.03))
	# slow golden god-rays from the setting sun
	var sx := vw * 0.682
	var sy := vh * 0.56
	for i in 4:
		var a := 0.62 + i * 0.11 + sin(t * 0.4 + i) * 0.02
		var wdt := 0.055 + i * 0.012
		var ln := vh * 1.05
		var p0 := Vector2(sx, sy)
		var p1 := p0 + Vector2(-cos(a - wdt), sin(a - wdt)) * ln
		var p2 := p0 + Vector2(-cos(a + wdt), sin(a + wdt)) * ln
		draw_colored_polygon(PackedVector2Array([p0, p1, p2]), Color(1.0, 0.72, 0.42, 0.028))
	for p in particles:
		var rise := fposmod(t * float(p.speed) + float(p.y) * (vh * 0.82), vh * 0.82)
		var y := vh + 40.0 - rise
		var x := fposmod(float(p.x) * (vw + 80.0) + sin(t * float(p.freq) + float(p.phase)) * float(p.drift) - 40.0, vw + 80.0) - 40.0
		var col := Color(1.0, 0.62 + 0.25 * float(p.hue), 0.28, p.alpha)
		var size := float(p.size)
		if int(p.kind) == 1:
			var a2 := float(p.alpha) * (0.65 + 0.35 * sin(t * 7.0 + float(p.phase) * 3.0)) * clampf(rise / 140.0, 0.0, 1.0)
			draw_circle(Vector2(x, y), size * 2.8, Color(col.r, col.g, col.b, a2 * 0.16))
			draw_circle(Vector2(x, y), size, Color(col.r, col.g, col.b, a2))
		else:
			# tiny glowing sparks streaking upward
			draw_line(Vector2(x, y), Vector2(x + sin(t * 3.0 + float(p.phase)), y + 7.0 + size), Color(col.r, col.g, col.b, float(p.alpha) * 0.8), size * 0.7, true)
	# soft warm foreground wash at the very bottom
	var bottom := Rect2(-PAD, vh - 130.0, vw + PAD * 2.0, 130.0 + PAD)
	draw_rect(bottom, Color(0.05, 0.02, 0.04, 0.25))
