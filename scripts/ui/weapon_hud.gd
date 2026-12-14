extends Control

# Retícula dinâmica, marcador de acerto e luneta do sniper.

var visible_crosshair := false
var spread := 0.0          # meio-ângulo atual (rad)
var camera_fov := 85.0
var circle_style := false  # escopeta
var ads_blend := 0.0
var scope_alpha := 0.0

var _hit_time := 0.0
var _hit_color := Color.WHITE

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_hit(headshot: bool, killed: bool) -> void:
	_hit_time = 0.28 if killed else 0.14
	_hit_color = Color(1.0, 0.22, 0.18) if killed else (Color(1.0, 0.75, 0.2) if headshot else Color(0.97, 0.98, 1.0))

func _process(delta: float) -> void:
	_hit_time = maxf(_hit_time - delta, 0.0)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	if scope_alpha > 0.0:
		_draw_scope(center)
	elif visible_crosshair:
		# Converte o cone de dispersão em pixels na tela.
		var gap := tan(spread) / tan(deg_to_rad(camera_fov) * 0.5) * center.y
		var alpha := 1.0 - ads_blend
		if alpha > 0.01:
			var color := Color(0.55, 1.0, 0.65, alpha)
			var shadow := Color(0, 0, 0, alpha * 0.7)
			if circle_style:
				draw_arc(center, gap, 0.0, TAU, 48, shadow, 4.0, true)
				draw_arc(center, gap, 0.0, TAU, 48, color, 2.0, true)
			else:
				gap = maxf(gap, 3.0)
				for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_line(center + direction * (gap - 1.0), center + direction * (gap + 9.0), shadow, 4.0)
					draw_line(center + direction * gap, center + direction * (gap + 8.0), color, 2.0)
			draw_rect(Rect2(center - Vector2.ONE, Vector2(2, 2)), color)

	if _hit_time > 0.0:
		for direction: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(center + direction * 6.0, center + direction * 13.0, Color(0, 0, 0, 0.7), 4.5, true)
			draw_line(center + direction * 6.5, center + direction * 12.5, _hit_color, 2.2, true)

func _draw_scope(center: Vector2) -> void:
	var radius := size.y * 0.46
	var black := Color(0, 0, 0, scope_alpha)
	# Máscara preta em volta da lente.
	var width := size.length()
	draw_arc(center, radius + width * 0.5, 0.0, TAU, 128, black, width, false)
	draw_arc(center, radius - 6.0, 0.0, TAU, 128, Color(0, 0, 0, scope_alpha * 0.45), 12.0, true)
	draw_arc(center, radius, 0.0, TAU, 128, black, 3.0, true)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + direction * 70.0, center + direction * radius, black, 5.0)
		draw_line(center, center + direction * 70.0, black, 1.2)
		for i in range(1, 5):
			var tick := center + direction * (i * 14.0)
			var side := direction.orthogonal() * 4.0
			draw_line(tick - side, tick + side, black, 1.0)
	draw_circle(center, 2.0, Color(1.0, 0.15, 0.1, scope_alpha))
