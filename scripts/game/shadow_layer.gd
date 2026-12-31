class_name ShadowLayer
extends Node2D
## Soft blob shadows beneath the fighters; they shrink as fighters jump.

var game


func setup(p_game) -> void:
	game = p_game
	z_index = 4


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	for f in game.fighters:
		if f == null:
			continue
		var build: float = float(f.data.get("build", 1.0))
		var h := maxf(0.0, game.ground_y - f.position.y)
		var s := clampf(1.0 - h / 640.0, 0.28, 1.0)
		var rx := 58.0 * build * s
		var ry := 15.0 * s
		if f.grounded and f.state in ["knockdown", "ko"]:
			rx = 98.0 * build
			ry = 18.0
		var center := Vector2(f.position.x, game.ground_y + 5.0)
		for i in 3:
			var k := 1.0 - i * 0.22
			GameStyle.ellipse(self, center, rx * k, ry * k, Color(0.01, 0.015, 0.04, 0.22))
