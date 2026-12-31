class_name AIController
extends RefCounted
## CPU opponent. Produces the same virtual input dictionary as a human.
## difficulty: 0 = Rookie, 1 = Fighter, 2 = Master.

var difficulty := 1
var rng := RandomNumberGenerator.new()
var clock := 0.0
var think_timer := 0.0
var move_timer := 0.0
var move_dir := 0
var block_timer := 0.0
var block_low := false
var attack_cooldown := 0.0
var combo: Array = []
var combo_wait := 0.0
var chain_delay := 0.1
var react_cache: Dictionary = {}
var _flip := false


func _init(p_difficulty: int = 1, p_seed: int = 0) -> void:
	difficulty = clampi(p_difficulty, 0, 2)
	rng.seed = (p_seed if p_seed != 0 else int(Time.get_ticks_usec())) & 0x7fffffff
	chain_delay = [0.17, 0.12, 0.075][difficulty]
	think_timer = rng.randf_range(0.05, 0.25)


func _empty() -> Dictionary:
	var d := {}
	for a in GameInput.ACTIONS:
		d[a] = false
	return d


func get_input(f, delta: float) -> Dictionary:
	var out := _empty()
	if f == null or f.opponent == null or f.game == null:
		return out
	if f.hit_stop > 0.0:
		return out
	var opp = f.opponent
	clock += delta
	block_timer = maxf(0.0, block_timer - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)

	# ---- in the middle of our own attack: drive chain cancels ----
	if f.state == "attack":
		combo_wait = maxf(0.0, combo_wait - delta)
		if not combo.is_empty() and f.can_cancel and combo_wait <= 0.0:
			var step: Dictionary = combo.pop_front()
			out[step.btn] = true
			if bool(step.get("down", false)):
				out["down"] = true
			combo_wait = chain_delay
		return out
	if f.state == "jump":
		combo.clear()
		_air_offense(f, opp, out)
		return out
	if f.state in ["hitstun", "blockstun", "knockdown", "wakeup", "landing", "ko", "victory"]:
		combo.clear()
		# keep holding guard through block-stun / recovery
		if block_timer > 0.0 and f.state in ["blockstun", "hitstun", "landing"]:
			_apply_block(f, opp, out)
		return out

	# ---- standing / walking / crouching ----
	combo.clear()
	if _threat_detected(f, opp):
		combo.clear()
		_apply_block(f, opp, out)
		return out
	if block_timer > 0.0 and f.is_holding_away():
		# finish the guard hold unless we are free to act
		if _will_block("hold"):
			_apply_block(f, opp, out)
			return out

	think_timer -= delta
	move_timer -= delta
	if move_timer <= 0.0:
		move_dir = 0

	var dx: float = opp.position.x - f.position.x
	var dist := absf(dx)
	var sign_x := 1.0 if dx >= 0.0 else -1.0

	if think_timer > 0.0:
		_apply_move(out, sign_x)
		return out
	think_timer = rng.randf_range(0.15, 0.3) + (0.08 if difficulty == 0 else 0.0)

	# ---- emergency / high value options ----
	if f.meter >= GameData.MAX_METER and dist < 1050.0:
		var super_chance: float = [0.55, 0.72, 0.9][difficulty]
		if rng.randf() < super_chance and not _own_projectile_on_screen(f, opp):
			out["super"] = true
			move_dir = 0
			think_timer = rng.randf_range(0.35, 0.55)
			return out

	# ---- opponent is down: press the advantage ----
	if opp.state in ["knockdown", "wakeup"]:
		if dist > 205.0:
			move_dir = int(sign_x)
			move_timer = 0.16
			_apply_move(out, sign_x)
		else:
			move_dir = 0
		return out
	if opp.state == "ko":
		return out

	# ---- jump-in offence ----
	if difficulty >= 1 and dist > 250.0 and dist < 470.0 and rng.randf() < (0.16 + difficulty * 0.1):
		out["up"] = true
		out["right" if sign_x > 0.0 else "left"] = true
		move_dir = 0
		think_timer = rng.randf_range(0.35, 0.5)
		return out

	# ---- close range combos ----
	if attack_cooldown <= 0.0 and dist <= 252.0:
		_start_combo(f, out, sign_x, dist)
		return out
	if attack_cooldown <= 0.0 and dist <= 315.0 and rng.randf() < 0.45:
		# poke with a heavy or a long sweep
		if rng.randf() < 0.45:
			out["down"] = true
			combo = []
			out["heavy"] = true
		else:
			_start_combo(f, out, sign_x, dist)
		return out

	# ---- projectile zoning ----
	var special_chance: float = [0.3, 0.45, 0.58][difficulty]
	if dist > 300.0 and attack_cooldown <= 0.0 and rng.randf() < special_chance and not _own_projectile_on_screen(f, opp):
		out["special"] = true
		move_dir = 0
		think_timer = rng.randf_range(0.4, 0.7)
		attack_cooldown = [0.9, 0.6, 0.42][difficulty]
		return out

	# ---- movement footsies ----
	if dist > 235.0:
		move_dir = int(sign_x)
		move_timer = rng.randf_range(0.14, 0.3)
	elif dist < 132.0:
		# create a little breathing room, sometimes hold ground
		if rng.randf() < 0.45:
			move_dir = -int(sign_x)
			move_timer = rng.randf_range(0.1, 0.2)
		else:
			move_dir = 0
	else:
		# shimmy in neutral
		var r := rng.randf()
		if r < 0.35:
			move_dir = int(sign_x)
			move_timer = 0.12
		elif r < 0.6:
			move_dir = -int(sign_x)
			move_timer = 0.14
		else:
			move_dir = 0
	_apply_move(out, sign_x)
	return out


func _start_combo(f, out: Dictionary, sign_x: float, dist: float) -> void:
	think_timer = rng.randf_range(0.28, 0.48)
	attack_cooldown = [0.75, 0.48, 0.33][difficulty] + rng.randf_range(0.0, 0.18)
	move_dir = 0
	var options: Array = [
		[["light"], 3.0],
		[["light", "heavy"], 3.0],
		[["light", "light", "heavy"], 2.2],
		[["down_light", "down_light", "down_heavy"], 2.4],
		[["down_heavy"], 1.6],
		[["heavy"], 1.4],
		[["light", "heavy", "special"], 1.3 if difficulty >= 1 else 0.3],
		[["down_light", "down_heavy"], 1.2],
	]
	var total := 0.0
	for o in options:
		total += float(o[1])
	var roll := rng.randf() * total
	var chosen: Array = options[0][0]
	for o in options:
		roll -= float(o[1])
		if roll <= 0.0:
			chosen = o[0]
			break
	combo = []
	for i in chosen.size():
		var nm: String = chosen[i]
		var down := nm.begins_with("down_")
		var btn := "light" if nm.ends_with("light") else ("heavy" if nm.ends_with("heavy") else "special")
		if i == 0:
			out[btn] = true
			if down:
				out["down"] = true
		else:
			combo.append({"btn": btn, "down": down})
	combo_wait = chain_delay


func _air_offense(f, opp, out: Dictionary) -> void:
	if f.air_attack_used:
		return
	if f.vel.y > -140.0:
		var dist: float = absf(opp.position.x - f.position.x)
		if dist < 275.0:
			var roll := rng.randf()
			if roll < 0.6:
				out["heavy"] = true
			elif roll < 0.9:
				out["light"] = true
			else:
				out["down"] = true
				out["heavy"] = true


func _apply_move(out: Dictionary, sign_x: float) -> void:
	if move_dir > 0:
		out["right" if sign_x > 0.0 else "left"] = true
	elif move_dir < 0:
		out["left" if sign_x > 0.0 else "right"] = true


func _apply_block(f, opp, out: Dictionary) -> void:
	var dx: float = opp.position.x - f.position.x
	var away := "left" if dx > 0.0 else "right"
	out[away] = true
	out["down"] = block_low
	move_dir = 0


func _own_projectile_on_screen(f, opp) -> bool:
	for p in f.game.projectiles:
		if is_instance_valid(p) and p.owner_fighter == f:
			return true
	return false


func _roll(key: String, chance: float) -> bool:
	if react_cache.has(key):
		return bool(react_cache[key])
	var result := rng.randf() < chance
	if react_cache.size() > 24:
		react_cache.clear()
	react_cache[key] = result
	return result


func _will_block(_key: String) -> bool:
	return block_timer > 0.0


func _threat_detected(f, opp) -> bool:
	var dx_opp: float = opp.position.x - f.position.x
	var dist := absf(dx_opp)
	var base_chance: float = [0.42, 0.68, 0.92][difficulty]

	# melee threat
	if opp.state == "attack" and not opp.move.is_empty() and not bool(opp.move.get("projectile", false)):
		var st := float(opp.move.get("startup", 0.1))
		var ae := st + float(opp.move.get("active", 0.05))
		var reach_cap := 330.0
		if opp.move_time <= ae + 0.03 and dist <= reach_cap:
			if _roll("a_%d" % opp.attack_serial, base_chance):
				var lvl := str(opp.move.get("level", "mid"))
				var dur := maxf(0.16, float(opp.move.get("blockstun", 0.2)))
				# how long until the active frames begin
				var eta := maxf(0.0, st - opp.move_time)
				block_timer = maxf(block_timer, eta + dur + 0.1)
				if lvl == "low":
					block_low = true
				elif lvl == "overhead":
					block_low = false
				else:
					block_low = rng.randf() < 0.35
				return true
	# projectile threat
	for pr in f.game.projectiles:
		if not is_instance_valid(pr) or pr.owner_fighter == f:
			continue
		if pr.is_dead():
			continue
		var to_me: float = f.position.x - pr.position.x
		if pr.velocity.x * to_me <= 0.0:
			continue
		var d := absf(to_me)
		if d > 620.0:
			continue
		var speed := maxf(100.0, absf(pr.velocity.x))
		var eta := maxf(0.0, (d - 40.0) / speed)
		if eta > 0.55:
			continue
		if _roll("p_%d" % pr.serial, base_chance):
			block_timer = maxf(block_timer, eta + float(pr.move.get("blockstun", 0.25)) + 0.14)
			block_low = str(pr.move.get("level", "mid")) == "low"
			return true
	return false
