class_name GameStyle
extends RefCounted
## Shared fonts, palette and small custom-drawing helpers.

const DISPLAY := preload("res://assets/fonts/Anton-Regular.ttf")
const UI_BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const UI_SEMI := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const UI_MED := preload("res://assets/fonts/Rajdhani-Medium.ttf")

const INK := Color("#05060c")
const BG := Color("#070912")
const BG2 := Color("#101424")
const PANEL := Color("#0c1020")
const PANEL_HI := Color("#161d36")
const LINE := Color("#2a3354")
const CREAM := Color("#fff3e4")
const MUTED := Color("#9aa4c0")
const RED := Color("#ff4738")
const ORANGE := Color("#ff9438")
const GOLD := Color("#ffcf5a")
const CYAN := Color("#3fd8ff")
const GREEN := Color("#48e08c")
const VIOLET := Color("#8a62ff")


static func tw(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func text(c: CanvasItem, font: Font, pos: Vector2, txt: String, size: int, color: Color,
		outline_w: int = 0, outline_color: Color = INK) -> void:
	if outline_w > 0:
		c.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline_w, outline_color)
	c.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func text_center(c: CanvasItem, font: Font, cx: float, baseline: float, txt: String, size: int,
		color: Color, outline_w: int = 0, outline_color: Color = INK) -> float:
	var w := tw(font, txt, size)
	var pos := Vector2(cx - w * 0.5, baseline)
	text(c, font, pos, txt, size, color, outline_w, outline_color)
	return w


static func text_right(c: CanvasItem, font: Font, rx: float, baseline: float, txt: String, size: int,
		color: Color, outline_w: int = 0, outline_color: Color = INK) -> float:
	var w := tw(font, txt, size)
	text(c, font, Vector2(rx - w, baseline), txt, size, color, outline_w, outline_color)
	return w


static func spaced_width(font: Font, txt: String, size: int, spacing: float) -> float:
	var total := 0.0
	for i in txt.length():
		total += tw(font, txt[i], size)
		if i < txt.length() - 1:
			total += spacing
	return total


static func spaced(c: CanvasItem, font: Font, x: float, baseline: float, txt: String, size: int,
		color: Color, spacing: float, outline_w: int = 0, outline_color: Color = INK) -> float:
	var cur := x
	for i in txt.length():
		var ch := txt[i]
		text(c, font, Vector2(cur, baseline), ch, size, color, outline_w, outline_color)
		cur += tw(font, ch, size) + spacing
	return cur - x - spacing


static func spaced_center(c: CanvasItem, font: Font, cx: float, baseline: float, txt: String, size: int,
		color: Color, spacing: float, outline_w: int = 0, outline_color: Color = INK) -> void:
	var w := spaced_width(font, txt, size, spacing)
	spaced(c, font, cx - w * 0.5, baseline, txt, size, color, spacing, outline_w, outline_color)


static func ellipse(c: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, width: float = -1.0, filled: bool = true) -> void:
	var pts := PackedVector2Array()
	var n := 40
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	if filled:
		c.draw_colored_polygon(pts, color)
	else:
		pts.append(pts[0])
		c.draw_polyline(pts, color, width, true)


static func panel(c: CanvasItem, rect: Rect2, fill: Color, border: Color = Color(0, 0, 0, 0), border_w: float = 0.0, cut: float = 0.0, radius: float = 0.0) -> void:
	if cut > 0.0:
		# rectangle with two opposite cut corners
		var pts := PackedVector2Array([
			rect.position + Vector2(cut, 0),
			rect.position + Vector2(rect.size.x, 0),
			rect.position + Vector2(rect.size.x, rect.size.y - cut),
			rect.position + Vector2(rect.size.x - cut, rect.size.y),
			rect.position + Vector2(0, rect.size.y),
			rect.position + Vector2(0, cut),
		])
		c.draw_colored_polygon(pts, fill)
		if border_w > 0.0:
			pts.append(pts[0])
			c.draw_polyline(pts, border, border_w, true)
	else:
		if radius > 0.0:
			c.draw_style_box(_box(fill, border, border_w, radius), rect)
		else:
			c.draw_rect(rect, fill)
			if border_w > 0.0:
				c.draw_rect(rect, border, false, border_w)


static func _box(fill: Color, border: Color, border_w: float, radius: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(int(border_w))
	sb.set_corner_radius_all(int(radius))
	return sb


static func draw_arrow(c: CanvasItem, center: Vector2, size: float, dir: float, color: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(-size * 0.45 * dir, -size),
		center + Vector2(size * 0.55 * dir, 0),
		center + Vector2(-size * 0.45 * dir, size),
		center + Vector2(-size * 0.1 * dir, 0),
	])
	c.draw_colored_polygon(pts, color)
