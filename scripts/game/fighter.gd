class_name Fighter
extends Node2D
## A combatant. Owns health, meter, the move/state state machine and physics.
## FightScene calls tick() every physics frame, then resolves hits.

const GRAVITY := 3000.0
const BUFFER_TIME := 0.15
const INPUT_KEYS := ["left", "right", "up", "down", "light", "heavy", "special", "super"]

var game
var index := 0
var char_index := 0
var data: Dictionary = {}
var controller
var visual: FighterVisual
var opponent: Fighter

var state := "idle"
var state_time := 0.0
var facing := 1
var health := 1000.0
var meter := 0.0
var input: Dictionary = {}
var prev_input: Dictionary = {}
var walk_dir := 0
var vel := Vector2.ZERO
var grounded := true
var anim_t := 0.0
var move_name := ""
var move: Dictionary = {}
var move_time := 0.0
var move_hit_done := false
var move_spawned := false
var can_cancel := false
var chain_len := 0
var hit_stop := 0.0
var invuln := 0.0
var hit_flash := 0.0
var buffer_action := ""
var buffer_time := 0.0
var stun_time := 0.0
var block_crouching := false
var down_timer := 0.0
var down_duration := 0.5
var air_attack_used := false
var attack_serial := 0
var visual_paused := false
var dash_tap := 0.0
var hit_count_this_move := 0
var debug_name := ""


func setup(p_index: int, p_char_index: int, game_ref, ctrl) -> void:
	index = p_index
	char_index = p_char_index
	data = GameData.character(char_index)
	game = game_ref
	controller = ctrl
	debug_name = "P%d_%s" % [index + 1, data.id]
	position = Vector2.ZERO
	visual = FighterVisual.new()
	visual.name = "Visual"
	add_child(visual)
	visual.setup(self)
	input = _zero()
	prev_input = _zero()
	health = GameData.MAX_HEALTH


func _zero() -> Dictionary:
	var d := {}
	for k in INPUT_KEYS:
		d[k] = false
	return d


func _fill(d: Dictionary) -> Dictionary:
	var out := _zero()
	if d != null:
		for k in INPUT_KEYS:
			out[k] = bool(d.get(k, false))
	return out


# ---------------------------------------------------------------------------
# round / match setup
# ---------------------------------------------------------------------------
func reset_round(pos: Vector2, face: int) -> void:
	position = pos
	facing = face
	grounded = true
	vel = Vector2.ZERO
	health = GameData.MAX_HEALTH
	state = "idle"
	state_time = 0.0
	walk_dir = 0
	move_name = ""
	move = {}
	move_time = 0.0
	move_hit_done = false
	move_spawned = false
	can_cancel = false
	chain_len = 0
	hit_stop = 0.0
	invuln = 0.0
	hit_flash = 0.0
	buffer_action = ""
	buffer_time = 0.0
	stun_time = 0.0
	block_crouching = false
	down_timer = 0.0
	air_attack_used = false
	dash_tap = 0.0
	input = _zero()
	prev_input = _zero()
	if visual:
		visual.position = Vector2.ZERO


func reset_match(pos: Vector2, face: int) -> void:
	meter = 0.0
	reset_round(pos, face)


func add_meter(amount: float) -> void:
	var was := meter
	meter = clampf(meter + amount, 0.0, GameData.MAX_METER)
	if was < GameData.MAX_METER and meter >= GameData.MAX_METER and game != null:
		game.on_meter_full(self)


func add_health(amount: float) -> void:
	health = clampf(health + amount, 0.0, GameData.MAX_HEALTH)


func arena_left() -> float:
	return game.arena_left if game != null else GameData.ARENA_EDGE


func arena_right() -> float:
	return game.arena_right if game != null else 1920.0 - GameData.ARENA_EDGE


func clamp_to_arena() -> void:
	position.x = clampf(position.x, arena_left(), arena_right())


# ---------------------------------------------------------------------------
# input helpers
# ---------------------------------------------------------------------------
func is_holding_away() -> bool:
	if not grounded or input.is_empty():
		return false
	var l: bool = input.get("left", false)
	var r: bool = input.get("right", false)
	if facing == 1:
		return l and not r
	return r and not l


func is_blocking() -> bool:
	if not grounded:
		return false
	if state in ["attack", "jump", "hitstun", "knockdown", "wakeup", "ko", "landing", "victory"]:
		return false
	return is_holding_away()


func blocks_correctly(level: String) -> bool:
	if not is_blocking():
		return false
	var low: bool = input.get("down", false)
	if level == "low":
		return low
	if level == "overhead":
		return not low
	return true


func _pressed_action(just: Dictionary) -> String:
	for a in ["super", "special", "heavy", "light"]:
		if just.get(a, false):
			return a
	return ""


func _run_controller(delta: float) -> Dictionary:
	if controller != null and game != null and game.state == "fighting" and not (state in ["ko", "victory"]):
		return _fill(controller.get_input(self, delta))
	return _zero()


# ---------------------------------------------------------------------------
# main tick
# ---------------------------------------------------------------------------
func tick(delta: float) -> void:
	invuln = maxf(0.0, invuln - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	var new_input := _run_controller(delta)
	input = new_input
	if hit_stop > 0.0:
		hit_stop -= delta
		prev_input = input.duplicate()
		return
	state_time += delta

	var just := {}
	for k in ["light", "heavy", "special", "super", "up"]:
		just[k] = bool(input[k]) and not bool(prev_input.get(k, false))

	# input buffer (does not age during hit-stop because we return above)
	var pressed := _pressed_action(just)
	if pressed != "":
		buffer_action = pressed
		buffer_time = BUFFER_TIME
	elif buffer_time > 0.0:
		buffer_time -= delta
		if buffer_time <= 0.0:
			buffer_action = ""
			buffer_time = 0.0

	match state:
		"idle", "walk", "crouch", "landing":
			_tick_neutral(delta, just)
		"jump":
			_tick_air(delta)
		"attack":
			_tick_attack(delta, just)
		"blockstun":
			_tick_blockstun(delta)
		"hitstun":
			_tick_hitstun(delta)
		"knockdown":
			_tick_knockdown(delta)
		"wakeup":
			if state_time >= 0.28:
				_to_neutral_from_held()
		"ko":
			_tick_ko(delta)
		"victory":
			pass
	prev_input = input.duplicate()


func _update_facing() -> void:
	if opponent == null:
		return
	var dx: float = opponent.position.x - position.x
	if absf(dx) > 2.0 and grounded:
		facing = 1 if dx > 0.0 else -1


func _to_neutral_from_held() -> void:
	if grounded and bool(input.get("down", false)):
		state = "crouch"
	else:
		state = "idle"
	state_time = 0.0
	walk_dir = 0
	if grounded:
		vel.x = 0.0


func _clear_move() -> void:
	move_name = ""
	move = {}
	move_time = 0.0
	move_hit_done = false
	move_spawned = false
	can_cancel = false


# ---------------------------------------------------------------------------
# neutral movement
# ---------------------------------------------------------------------------
func _tick_neutral(delta: float, just: Dictionary) -> void:
	_clear_move()
	_update_facing()
	if state == "landing" and state_time < 0.085:
		vel.x = 0.0
		return
	# jump (fresh press)
	if just.get("up", false) and grounded:
		_start_jump()
		return
	# attack from buffer
	if buffer_action != "" and _try_start_attack(buffer_action):
		buffer_action = ""
		buffer_time = 0.0
		return
	# crouch
	if bool(input.get("down", false)):
		state = "crouch"
		walk_dir = 0
		vel.x = 0.0
		return
	var wdir := 0
	if bool(input.get("right", false)) and not bool(input.get("left", false)):
		wdir = 1
	elif bool(input.get("left", false)) and not bool(input.get("right", false)):
		wdir = -1
	if wdir == 0:
		state = "idle"
		walk_dir = 0
		vel.x = 0.0
		return
	state = "walk"
	walk_dir = wdir * facing
	var spd: float = float(data.get("walk", 330.0)) * (1.0 if walk_dir > 0 else 0.82)
	position.x += wdir * spd * delta
	clamp_to_arena()


func _start_jump() -> void:
	state = "jump"
	state_time = 0.0
	grounded = false
	walk_dir = 0
	air_attack_used = false
	var side := 0
	if bool(input.get("right", false)) and not bool(input.get("left", false)):
		side = 1
	elif bool(input.get("left", false)) and not bool(input.get("right", false)):
		side = -1
	vel.x = side * float(data.get("walk", 330.0)) * 0.92
	vel.y = -float(data.get("jump", 1170.0))
	AudioDirector.play_sfx("jump", -7.0, randf_range(0.95, 1.06))
	if game:
		game.on_jump(self)


# ---------------------------------------------------------------------------
# air
# ---------------------------------------------------------------------------
func _tick_air(delta: float) -> void:
	vel.y += GRAVITY * delta
	position += vel * delta
	clamp_to_arena()
	if buffer_action != "" and not air_attack_used:
		var key := ""
		if buffer_action == "light":
			key = "j_l"
		elif buffer_action == "heavy":
			key = "j_h"
		if key != "" and _start_move(key):
			air_attack_used = true
			buffer_action = ""
			buffer_time = 0.0
			return
	if position.y >= game.ground_y and vel.y > 0.0:
		_land()


func _land() -> void:
	position.y = game.ground_y
	grounded = true
	vel = Vector2.ZERO
	_clear_move()
	state = "landing"
	state_time = 0.0
	air_attack_used = false
	AudioDirector.play_sfx("land", -8.0, randf_range(0.95, 1.06))
	if game:
		game.on_land(self)


# ---------------------------------------------------------------------------
# attacks
# ---------------------------------------------------------------------------
func _try_start_attack(action: String) -> bool:
	if action == "" or not grounded:
		return false
	var down: bool = bool(input.get("down", false)) or state == "crouch"
	var key := ""
	match action:
		"light":
			key = "c_l" if down else "s_l"
		"heavy":
			key = "c_h" if down else "s_h"
		"special":
			key = "special"
		"super":
			if meter < GameData.MAX_METER:
				if game:
					game.on_super_denied(self)
				buffer_action = ""
				buffer_time = 0.0
				return false
			key = "super"
	if key == "":
		return false
	return _start_move(key, false)


func _start_move(key: String, chained: bool) -> bool:
	var mv := GameData.get_move(data, key)
	if mv.is_empty():
		return false
	if key == "super":
		if meter < GameData.MAX_METER:
			if game:
				game.on_super_denied(self)
			buffer_action = ""
			buffer_time = 0.0
			return false
		meter = 0.0
	var prev_key := move_name
	move = mv
	move_name = key
	move_time = 0.0
	move_hit_done = false
	move_spawned = false
	can_cancel = false
	state = "attack"
	state_time = 0.0
	walk_dir = 0
	attack_serial += 1
	chain_len = (chain_len + 1) if chained else 0
	if not chained:
		chain_len = 0
	if not bool(move.get("air", false)):
		vel.x = 0.0
	if move.has("invuln"):
		invuln = maxf(invuln, float(move["invuln"]))
	if not bool(move.get("projectile", false)):
		AudioDirector.play_sfx(str(move.get("sfx", "whoosh_light")), -7.0, randf_range(0.94, 1.06))
	if key == "super" and game:
		game.on_super_started(self, move)
	if prev_key != "" and chained and game:
		game.on_chain(self, prev_key, key)
	return true


func _tick_attack(delta: float, just: Dictionary) -> void:
	if move.is_empty():
		_to_neutral_from_held()
		return
	move_time += delta
	var st := float(move.get("startup", 0.1))
	var ae := st + float(move.get("active", 0.05))
	var is_air: bool = bool(move.get("air", false))

	# projectile release at the first active frame
	if bool(move.get("projectile", false)) and not move_spawned and move_time >= st:
		move_spawned = true
		if game:
			game.spawn_projectile(self, move)

	# chain cancel on a fresh button press after connecting
	if can_cancel and not bool(move.get("projectile", false)):
		var pressed := _pressed_action(just)
		if pressed != "" and _try_chain(pressed):
			return

	var dur := st + float(move.get("active", 0.05)) + float(move.get("recovery", 0.2))
	if is_air:
		vel.y += GRAVITY * delta
		position += vel * delta
		clamp_to_arena()
		if position.y >= game.ground_y and vel.y > 0.0:
			_land()
			return
		if move_time >= dur:
			# still airborne: return to normal jump state with current momentum
			_clear_move()
			state = "jump"
			state_time = 0.0
		return
	# grounded attack
	if move_time >= dur:
		_clear_move()
		_to_neutral_from_held()


func _try_chain(action: String) -> bool:
	if move.is_empty() or bool(move.get("projectile", false)):
		return false
	var chain: Array = move.get("chain", [])
	if chain.is_empty():
		return false
	var down: bool = bool(input.get("down", false))
	var next_key := ""
	match action:
		"light":
			next_key = "c_l" if down else "s_l"
		"heavy":
			next_key = "c_h" if down else "s_h"
		"special":
			next_key = "special"
		"super":
			if meter < GameData.MAX_METER:
				if game:
					game.on_super_denied(self)
				buffer_action = ""
				buffer_time = 0.0
				return false
			next_key = "super"
	if next_key == "" or not chain.has(next_key):
		return false
	if chain_len >= 4:
		return false
	if next_key == move_name and chain_len >= 1:
		# allow only one repeat of a light normal (light-light-heavy)
		return false
	if not _start_move(next_key, true):
		return false
	# keep buffered inputs from firing an unintended extra attack immediately
	buffer_action = ""
	buffer_time = 0.0
	return true


# ---------------------------------------------------------------------------
# stun / knockdown / KO
# ---------------------------------------------------------------------------
func _tick_blockstun(delta: float) -> void:
	stun_time -= delta
	vel.x = move_toward(vel.x, 0.0, 2400.0 * delta)
	position.x += vel.x * delta
	clamp_to_arena()
	if stun_time <= 0.0:
		_to_neutral_from_held()


func _tick_hitstun(delta: float) -> void:
	stun_time -= delta
	vel.x = move_toward(vel.x, 0.0, 2100.0 * delta)
	position.x += vel.x * delta
	clamp_to_arena()
	if stun_time <= 0.0:
		_to_neutral_from_held()


func _tick_knockdown(delta: float) -> void:
	if not grounded:
		vel.y += GRAVITY * delta
		position += vel * delta
		vel.x = move_toward(vel.x, 0.0, 240.0 * delta)
		clamp_to_arena()
		if position.y >= game.ground_y and vel.y > 0.0:
			position.y = game.ground_y
			grounded = true
			vel = Vector2.ZERO
			state_time = 0.0
			down_timer = down_duration
			if game:
				game.on_knockdown_land(self)
		return
	down_timer -= delta
	if down_timer <= 0.0:
		state = "wakeup"
		state_time = 0.0
		invuln = maxf(invuln, 0.3)
		if game:
			game.on_wakeup(self)


func _tick_ko(delta: float) -> void:
	if not grounded:
		vel.y += GRAVITY * delta
		position += vel * delta
		vel.x = move_toward(vel.x, 0.0, 160.0 * delta)
		clamp_to_arena()
		if position.y >= game.ground_y and vel.y > 0.0:
			position.y = game.ground_y
			grounded = true
			vel = Vector2.ZERO
			state_time = 0.0
			if game:
				game.on_ko_land(self)


## Called by FightScene after it has computed the final damage and block result.
func receive_hit(mv: Dictionary, attacker: Fighter, blocked: bool, dmg: float) -> void:
	if state == "ko":
		return
	var dir := float(attacker.facing)
	if blocked:
		hit_flash = 0.0
		_clear_move()
		block_crouching = bool(input.get("down", false))
		state = "blockstun"
		state_time = 0.0
		stun_time = maxf(0.12, float(mv.get("blockstun", 0.2)))
		vel.x = dir * float(mv.get("push", 200.0)) * 0.42
		hit_stop = maxf(hit_stop, float(mv.get("hitstop", 0.05)))
		return
	# clean unblocked hit
	health = maxf(0.0, health - dmg)
	hit_flash = 0.1
	_clear_move()
	hit_stop = maxf(hit_stop, float(mv.get("hitstop", 0.05)))
	if health <= 0.0:
		_enter_ko(dir, mv)
		return
	var knockdown: bool = bool(mv.get("knockdown", false)) or not grounded
	if knockdown:
		var was_air := not grounded
		state = "knockdown"
		state_time = 0.0
		grounded = false
		block_crouching = false
		walk_dir = 0
		vel.x = dir * float(mv.get("push", 260.0)) * 1.28
		var launch := float(mv.get("launch", 0.0))
		if launch > 0.0:
			vel.y = -launch
		elif was_air:
			vel.y = -360.0
		else:
			vel.y = -300.0
		vel.x = dir * maxf(absf(vel.x), 300.0)
		down_duration = 0.52 + clampf(launch / 2600.0, 0.0, 0.32) + (0.18 if bool(mv.get("is_super", false)) else 0.0)
		invuln = 999.0
	else:
		state = "hitstun"
		state_time = 0.0
		stun_time = maxf(0.12, float(mv.get("hitstun", 0.3)))
		grounded = true
		vel.x = dir * float(mv.get("push", 220.0))
		vel.y = 0.0


func _enter_ko(dir: float, mv: Dictionary) -> void:
	var launch := float(mv.get("launch", 0.0))
	var is_super := bool(mv.get("is_super", false))
	state = "ko"
	state_time = 0.0
	grounded = false
	invuln = 999.0
	block_crouching = false
	walk_dir = 0
	vel.x = dir * maxf(480.0, 380.0 + float(mv.get("push", 0.0)))
	vel.y = -maxf(470.0, launch * 0.86) if launch > 0.0 else -560.0
	if is_super:
		vel.x *= 1.2
		vel.y -= 90.0
	hit_stop = maxf(hit_stop, 0.14 if is_super else 0.1)


func force_ko() -> void:
	if state == "ko":
		return
	health = 0.0
	_clear_move()
	state = "ko"
	state_time = 0.0
	grounded = true
	down_timer = 0.0
	vel = Vector2.ZERO
	invuln = 999.0
	hit_flash = 0.0


func start_victory() -> void:
	_clear_move()
	vel = Vector2.ZERO
	if not grounded:
		position.y = game.ground_y
		grounded = true
	state = "victory"
	state_time = 0.0
	input = _zero()
	buffer_action = ""
