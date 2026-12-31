class_name TouchControls
extends Control
## Mobile-first on-screen controls.
##  - 1P mode: floating joystick on the left, 4 action buttons on the right.
##  - Split mode (local 2P on one device): mirrored compact control sets so
##    each player uses two thumbs (P1 on the left half, P2 on the right half).
## Also accepts mouse input so the layout can be tested on desktop.

signal pause_requested

const ACTIONS := ["light", "heavy", "special", "super"]
const BTN_COLORS := {
	"light": Color("#ffd166"),
	"heavy": Color("#ff5a36"),
	"special": Color("#4fd8ff"),
	"super": Color("#c38bff"),
}
const BTN_LABELS := {"light": "LIGHT", "heavy": "HEAVY", "special": "SPECIAL", "super": "SUPER"}
const MOUSE_ID := -9001

var game
var split_mode := false
var active := false
var _touches: Dictionary = {}
var _press_flash: Dictionary = {"light": 0.0, "heavy": 0.0, "special": 0.0, "super": 0.0}
var _t := 0.0
var _native_touch := false
var _stick_hint_t := 0.0
var _btn_scale_1p := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_native_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	set_process_input(false)
	set_process(true)


func setup(p_game, p_split: bool) -> void:
	game = p_game
	split_mode = p_split


func set_active(v: bool) -> void:
	active = v
	visible = v
	set_process_input(v)
	if not v:
		_touches.clear()
		GameInput.clear_touch(0)
		GameInput.clear_touch(1)


func _process(delta: float) -> void:
	_t += delta
	for k in _press_flash.keys():
		_press_flash[k] = maxf(0.0, float(_press_flash[k]) - delta * 4.5)
	_stick_hint_t += delta
	queue_redraw()


# ---------------------------------------------------------------------------
# input events
# ---------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			_on_down(ev.index, ev.position)
		else:
			_on_up(ev.index)
	elif event is InputEventScreenDrag:
		var ed := event as InputEventScreenDrag
		_on_drag(ed.index, ed.position)
	elif event is InputEventMouseButton and not _native_touch:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_on_down(MOUSE_ID, mb.position)
			else:
				_on_up(MOUSE_ID)
	elif event is InputEventMouseMotion and not _native_touch:
		var mm := event as InputEventMouseMotion
		if _touches.has(MOUSE_ID):
			_on_drag(MOUSE_ID, mm.position)


func _on_down(id: int, pos: Vector2) -> void:
	var lay := _layout()
	if pos.distance_to(lay.pause) <= 46.0:
		_touches[id] = {"kind": "pause"}
		pause_requested.emit()
		return
	# buttons first (they may sit inside a joystick zone in split mode)
	for b in lay.buttons:
		if pos.distance_to(b.pos) <= b.r + 18.0:
			_touches[id] = {"kind": "button", "player": b.player, "action": b.action, "center": b.pos}
			_press_flash[b.action] = 1.0
			_sync_inputs()
			return
	if split_mode:
		if pos.x <= 345.0 and pos.y >= lay.vh * 0.34:
			_touches[id] = {"kind": "stick", "player": 0, "origin": pos, "offset": Vector2.ZERO}
		elif pos.x >= lay.vw - 345.0 and pos.y >= lay.vh * 0.34:
			_touches[id] = {"kind": "stick", "player": 1, "origin": pos, "offset": Vector2.ZERO}
		else:
			# tapping empty space in either half picks up the nearest stick for that player
			var pl := 0 if pos.x < lay.vw * 0.5 else 1
			_touches[id] = {"kind": "stick", "player": pl, "origin": pos, "offset": Vector2.ZERO}
	else:
		if pos.x <= lay.vw * 0.44 and pos.y >= lay.vh * 0.2:
			_touches[id] = {"kind": "stick", "player": 0, "origin": pos, "offset": Vector2.ZERO}
	_sync_inputs()


func _on_drag(id: int, pos: Vector2) -> void:
	if not _touches.has(id):
		return
	var e: Dictionary = _touches[id]
	if e.kind == "stick":
		e.offset = pos - (e.origin as Vector2)
		_sync_inputs()
	elif e.kind == "button":
		var lay := _layout()
		for b in lay.buttons:
			if b.player == int(e.player) and pos.distance_to(b.pos) <= b.r + 20.0:
				if b.action != e.action:
					e.action = b.action
					_press_flash[b.action] = 1.0
					_sync_inputs()
				break


func _on_up(id: int) -> void:
	if _touches.has(id):
		_touches.erase(id)
		_sync_inputs()


func _sync_inputs() -> void:
	var p := {"p1": _empty_state(), "p2": _empty_state()}
	for id in _touches.keys():
		var e: Dictionary = _touches[id]
		if e.kind == "button":
			var key := "p1" if int(e.player) == 0 else "p2"
			p[key][e.action] = true
		elif e.kind == "stick":
			var offset: Vector2 = e.offset
			var max_r := 86.0 if not split_mode else 64.0
			var nr := offset / max_r
			var dz := 0.24
			if nr.x > dz:
				p["p1" if int(e.player) == 0 else "p2"]["right"] = true
			elif nr.x < -dz:
				p["p1" if int(e.player) == 0 else "p2"]["left"] = true
			if nr.y > dz:
				p["p1" if int(e.player) == 0 else "p2"]["down"] = true
			elif nr.y < -dz:
				p["p1" if int(e.player) == 0 else "p2"]["up"] = true
	var p2 := p.p2 if split_mode else _empty_state()
	GameInput.p1_touch = p.p1
	GameInput.p2_touch = p2


func _empty_state() -> Dictionary:
	var d := {}
	for a in GameInput.ACTIONS:
		d[a] = false
	return d


# ---------------------------------------------------------------------------
# layout
# ---------------------------------------------------------------------------
func _layout() -> Dictionary:
	var vp := get_viewport_rect().size
	var vw: float = vp.x
	var vh: float = vp.y
	var sl: float = GameStyle.safe_left
	var sr: float = GameStyle.safe_right
	var st: float = GameStyle.safe_top
	var sb: float = GameStyle.safe_bottom
	var base_y := vh - sb
	var pause_pos := Vector2(vw - sr - 56.0, st + 58.0)
	var buttons: Array = []
	var sticks: Array = []
	if split_mode:
		var r := 48.0
		var dx := 60.0
		var dy := 62.0
		var c1 := Vector2(vw * 0.25, base_y - 165.0)
		var c2 := Vector2(vw * 0.75, base_y - 165.0)
		for pl in 2:
			var c := c1 if pl == 0 else c2
			buttons.append({"player": pl, "action": "light", "pos": c + Vector2(-dx, -dy), "r": r})
			buttons.append({"player": pl, "action": "heavy", "pos": c + Vector2(dx, -dy), "r": r})
			buttons.append({"player": pl, "action": "special", "pos": c + Vector2(-dx, dy), "r": r})
			buttons.append({"player": pl, "action": "super", "pos": c + Vector2(dx, dy), "r": r})
		sticks.append({"player": 0, "default": Vector2(sl + 112.0, base_y - 160.0), "base_r": 88.0, "max_r": 64.0, "knob_r": 31.0})
		sticks.append({"player": 1, "default": Vector2(vw - sr - 112.0, base_y - 160.0), "base_r": 88.0, "max_r": 64.0, "knob_r": 31.0})
	else:
		var s := _btn_scale_1p
		var right := vw - sr
		buttons.append({"player": 0, "action": "heavy", "pos": Vector2(right - 170.0 * s, base_y - 156.0 * s), "r": 78.0 * s})
		buttons.append({"player": 0, "action": "light", "pos": Vector2(right - 158.0 * s, base_y - 330.0 * s), "r": 62.0 * s})
		buttons.append({"player": 0, "action": "special", "pos": Vector2(right - 356.0 * s, base_y - 146.0 * s), "r": 62.0 * s})
		buttons.append({"player": 0, "action": "super", "pos": Vector2(right - 332.0 * s, base_y - 316.0 * s), "r": 62.0 * s})
		sticks.append({"player": 0, "default": Vector2(sl + 168.0, base_y - 168.0), "base_r": 118.0, "max_r": 86.0, "knob_r": 43.0})
	return {"vw": vw, "vh": vh, "pause": pause_pos, "buttons": buttons, "sticks": sticks}


func _find_stick(lay: Dictionary, player: int, preferred_id: int) -> Dictionary:
	# returns the active touch entry (if any) driving this player's stick
	for id in _touches.keys():
		var e: Dictionary = _touches[id]
		if e.kind == "stick" and int(e.player) == player:
			return e
	return {}


func _active_stick_player() -> int:
	for id in _touches.keys():
		var e: Dictionary = _touches[id]
		if e.kind == "stick":
			return int(e.player)
	return -1


# ---------------------------------------------------------------------------
# drawing
# ---------------------------------------------------------------------------
func _draw() -> void:
	if not active:
		return
	var lay := _layout()
	var vw: float = lay.vw
	var vh: float = lay.vh
	# subtle bottom vignette so controls read against bright stages
	var grad_h := 250.0
	draw_rect(Rect2(-80.0, vh - grad_h, vw + 160.0, grad_h + 80.0), Color(0.02, 0.025, 0.06, 0.14))
	for st in lay.sticks:
		_draw_stick(lay, st)
	for b in lay.buttons:
		_draw_button(lay, b)
	_draw_pause(lay.pause)


func _draw_stick(lay: Dictionary, st: Dictionary) -> void:
	var player: int = st.player
	var accent := GameStyle.ORANGE if player == 0 else GameStyle.CYAN
	var active_touch := _find_stick(lay, player, -1)
	var base: Vector2 = st.default
	var knob := base
	var is_active := not active_touch.is_empty()
	if is_active:
		base = active_touch.origin
		var off: Vector2 = active_touch.offset
		var max_r: float = st.max_r
		if off.length() > max_r:
			off = off.normalized() * max_r
		knob = base + off
	var base_r: float = st.base_r
	var knob_r: float = st.knob_r
	var idle_alpha := 0.62 if not is_active else 0.9
	if not is_active:
		# idle hint: soft pulse on the ring
		base_r *= 1.0 + 0.015 * sin(_t * 2.2)
	# outer glow + base disc
	draw_circle(base, base_r + 8.0, Color(0.02, 0.03, 0.08, 0.28))
	draw_circle(base, base_r, Color(0.04, 0.055, 0.11, 0.32 if not is_active else 0.42))
	draw_circle(base, base_r, Color(accent.r, accent.g, accent.b, 0.05 if not is_active else 0.10))
	draw_arc(base, base_r, 0.0, TAU, 56, Color(accent.r, accent.g, accent.b, 0.5 * idle_alpha), 4.0, true)
	draw_arc(base, base_r - 12.0, 0.0, TAU, 48, Color(1, 1, 1, 0.10 * idle_alpha), 2.0, true)
	# directional chevrons
	var state: Dictionary = GameInput.get_touch(player)
	var dirs := [
		["left", Vector2(-1, 0)], ["right", Vector2(1, 0)], ["up", Vector2(0, -1)], ["down", Vector2(0, 1)],
	]
	for d in dirs:
		var lit: bool = bool(state.get(d[0], false))
		var dv: Vector2 = d[1]
		var cp := base + dv * (base_r - 29.0)
		var perp := Vector2(-dv.y, dv.x)
		var sz := 11.0 if not is_active else 12.0
		var pts := PackedVector2Array([
			cp + dv * sz, cp - dv * sz * 0.55 + perp * sz * 0.85, cp - dv * sz * 0.55 - perp * sz * 0.85,
		])
		var cc := Color(1, 0.97, 0.9, 0.86) if lit else Color(accent.r, accent.g, accent.b, 0.42 * idle_alpha)
		draw_colored_polygon(pts, cc)
	# knob
	if is_active:
		draw_circle(knob, knob_r + 20.0, Color(accent.r, accent.g, accent.b, 0.10))
		draw_circle(knob, knob_r + 9.0, Color(0.02, 0.03, 0.08, 0.4))
		draw_circle(knob, knob_r, Color(accent.r, accent.g, accent.b, 0.34))
		draw_circle(knob, knob_r, Color(0.08, 0.1, 0.18, 0.35))
		draw_arc(knob, knob_r, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.95), 4.5, true)
		draw_circle(knob + Vector2(-knob_r * 0.28, -knob_r * 0.32), knob_r * 0.22, Color(1, 1, 1, 0.28))
		# bright direction tick
		var off2: Vector2 = knob - base
		if off2.length() > 6.0:
			var dv2 := off2.normalized()
			draw_line(knob - dv2 * knob_r * 0.25, knob + dv2 * knob_r * 0.55, Color(1, 1, 1, 0.75), 5.0, true)
	else:
		draw_circle(knob, knob_r, Color(0.07, 0.09, 0.16, 0.55))
		draw_arc(knob, knob_r, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.7), 4.0, true)
		draw_circle(knob, 7.0, Color(accent.r, accent.g, accent.b, 0.55))
		GameStyle.spaced_center(self, GameStyle.UI_BOLD, base.x, base.y + base_r + 34.0, "MOVE" if not split_mode else ("P1 MOVE" if player == 0 else "P2 MOVE"), 21, Color(0.92, 0.93, 0.98, 0.62), 3.0, 3, Color(0, 0, 0, 0.4))


func _draw_button(lay: Dictionary, b: Dictionary) -> void:
	var player: int = b.player
	var action: String = b.action
	var col: Color = BTN_COLORS[action]
	var r: float = b.r
	var c: Vector2 = b.pos
	var pressed := false
	var press_k: float = _press_flash.get(action, 0.0)
	for id in _touches.keys():
		var e: Dictionary = _touches[id]
		if e.kind == "button" and int(e.player) == player and e.action == action:
			pressed = true
			break
	var drawn_r := r * (0.94 if pressed else 1.0)
	var center := c + Vector2(0.0, 3.0 if pressed else 0.0)
	var meter_frac := 0.0
	var meter_ready := false
	if action == "super" and game != null and player < game.fighters.size():
		var fighter = game.fighters[player]
		if fighter != null:
			meter_frac = clampf(fighter.meter / GameData.MAX_METER, 0.0, 1.0)
			meter_ready = fighter.meter >= GameData.MAX_METER
	if meter_ready:
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		draw_circle(center, drawn_r + 18.0 + pulse * 5.0, Color(col.r, col.g, col.b, 0.10 + 0.08 * pulse))
		col = col.lerp(Color(1.0, 0.9, 0.55), 0.35)
	# drop shadow + base
	draw_circle(center + Vector2(0.0, 7.0), drawn_r + 7.0, Color(0.0, 0.0, 0.02, 0.34))
	draw_circle(center, drawn_r + 5.0, Color(0.02, 0.03, 0.07, 0.62))
	# glassy face
	var face_alpha := 0.58 if not pressed else 0.80
	draw_circle(center, drawn_r, Color(0.045, 0.06, 0.12, face_alpha))
	draw_circle(center, drawn_r - 2.0, Color(col.r, col.g, col.b, 0.17 if not pressed else 0.42))
	draw_circle(center + Vector2(0.0, drawn_r * 0.35), drawn_r * 0.72, Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.22))
	# ring
	draw_arc(center, drawn_r, 0.0, TAU, 48, Color(col.r, col.g, col.b, 0.92), 5.0, true)
	if pressed:
		draw_arc(center, drawn_r - 7.0, 0.0, TAU, 40, Color(1, 1, 1, 0.32), 3.0, true)
	if press_k > 0.01:
		draw_arc(center, drawn_r + 6.0 + (1.0 - press_k) * 16.0, 0.0, TAU, 48, Color(col.r, col.g, col.b, press_k * 0.55), 5.0, true)
	# icon
	_draw_icon(center + Vector2(0.0, -drawn_r * 0.17), drawn_r * 0.5, action, col, pressed, meter_ready)
	# label
	var label: String = BTN_LABELS[action]
	if action == "super" and meter_ready:
		label = "SUPER!"
	var fs := int(clampf(drawn_r * 0.33, 17.0, 26.0))
	GameStyle.text_center(self, GameStyle.UI_BOLD, center.x, center.y + drawn_r * 0.6, label, fs, Color(0.98, 0.96, 0.92, 0.96), 4, Color(0.02, 0.02, 0.05, 0.75))
	# super meter ring
	if action == "super":
		var ring_r := drawn_r + 11.0
		draw_arc(center, ring_r, 0.0, TAU, 52, Color(0.02, 0.03, 0.08, 0.55), 9.0, true)
		if meter_frac > 0.001:
			var end_ang := -PI * 0.5 + TAU * meter_frac
			var ring_col := Color(1.0, 0.84, 0.38) if meter_ready else Color(col.r, col.g, col.b, 0.9)
			draw_arc(center, ring_r, -PI * 0.5, end_ang, 40, ring_col, 7.0, true)
		if meter_ready:
			draw_arc(center, ring_r, -PI * 0.5, -PI * 0.5 + TAU, 52, Color(1, 0.98, 0.86, 0.85), 3.0, true)
		else:
			GameStyle.text_center(self, GameStyle.UI_BOLD, center.x, center.y + drawn_r * 0.9 + 22.0, "%d%%" % int(round(meter_frac * 100.0)), 17, Color(0.92, 0.9, 0.95, 0.62), 3, Color(0, 0, 0, 0.5))
	# split mode player tag
	if split_mode:
		var tag_col := GameStyle.ORANGE if player == 0 else GameStyle.CYAN
		GameStyle.text_center(self, GameStyle.UI_BOLD, center.x + (drawn_r - 2.0) * 0.0, center.y - drawn_r - 12.0, "P%d" % (player + 1), 18, Color(tag_col.r, tag_col.g, tag_col.b, 0.85), 3, Color(0, 0, 0, 0.55))


func _draw_icon(c: Vector2, s: float, action: String, col: Color, pressed: bool, ready: bool) -> void:
	var bright := Color(1.0, 0.98, 0.92, 0.96) if pressed else Color(col.r, col.g, col.b, 0.96)
	match action:
		"light":
			# fast four-point spark with speed lines
			for i in 2:
				var y := c.y - s * 0.28 + i * s * 0.56
				draw_line(c + Vector2(-s * 1.25 - i * 4.0, y), c + Vector2(-s * 0.55, y), Color(col.r, col.g, col.b, 0.7), maxf(3.0, s * 0.16), true)
			_star(c + Vector2(s * 0.22, 0.0), s * 0.92, s * 0.3, 4, -PI * 0.5, bright)
			draw_circle(c + Vector2(s * 0.22, 0.0), s * 0.2, Color(1, 1, 1, 0.95))
		"heavy":
			_star(c, s * 1.08, s * 0.52, 8, 0.2, bright)
			_star(c, s * 0.62, s * 0.34, 8, PI / 8.0, Color(1.0, 0.96, 0.86, 0.95))
			draw_circle(c, s * 0.26, Color(1, 1, 1, 0.96))
		"special":
			# orb with a tail and orbit ring
			draw_arc(c, s * 0.95, -1.1, 1.9, 20, Color(col.r, col.g, col.b, 0.75), maxf(3.0, s * 0.15), true)
			for i in 3:
				var x := c.x - s * (0.55 + i * 0.42)
				var rr := s * (0.26 - i * 0.05)
				draw_circle(Vector2(x, c.y + sin(i * 1.7) * 2.0), rr, Color(col.r, col.g, col.b, 0.85 - i * 0.22))
			draw_circle(c + Vector2(s * 0.3, 0.0), s * 0.55, bright)
			draw_circle(c + Vector2(s * 0.3, 0.0), s * 0.3, Color(1, 1, 1, 0.95))
		"super":
			_star(c, s * 1.08, s * 0.46, 5, -PI * 0.5, bright)
			_star(c, s * 0.62, s * 0.28, 5, -PI * 0.5, Color(1.0, 0.97, 0.86, 0.96))
			if ready:
				draw_arc(c, s * 1.3, _t * 3.0, _t * 3.0 + 4.2, 18, Color(1, 0.95, 0.75, 0.85), 3.5, true)


func _star(center: Vector2, outer: float, inner: float, points: int, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := rot + float(i) * PI / float(points)
		var r := outer if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)


func _draw_pause(pos: Vector2) -> void:
	var hot := false
	for id in _touches.keys():
		if str(_touches[id].kind) == "pause":
			hot = true
	draw_circle(pos, 33.0, Color(0.02, 0.03, 0.07, 0.6))
	draw_circle(pos, 27.0, Color(0.06, 0.08, 0.15, 0.72 if not hot else 0.9))
	draw_arc(pos, 27.0, 0.0, TAU, 32, Color(1.0, 0.95, 0.9, 0.55 if not hot else 0.95), 3.5, true)
	var bar := Color(1.0, 0.95, 0.9, 0.9)
	draw_rect(Rect2(pos.x - 9.0, pos.y - 11.0, 6.0, 22.0), bar)
	draw_rect(Rect2(pos.x + 3.0, pos.y - 11.0, 6.0, 22.0), bar)
