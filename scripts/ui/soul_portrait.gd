extends Control

var soul_seed := 1

func _draw() -> void:
	var center := size * 0.5
	var scale_factor := minf(size.x / 340.0, size.y / 142.0)
	draw_set_transform(center, 0, Vector2.ONE * scale_factor)
	var random := RandomNumberGenerator.new()
	random.seed = soul_seed * 741
	var halo_radius := random.randf_range(29, 42)
	draw_line(Vector2(-165, 44), Vector2(165, 44), Color("#262626"), 1, true)
	for y: int in range(49, 71, 5):
		draw_line(Vector2(-165, y), Vector2(165, y), Color("#202020"), 1, true)
	for point: int in range(90):
		var position := Vector2(random.randf_range(-163, 163), random.randf_range(-62, 65))
		draw_circle(position, random.randf_range(0.35, 0.9), Color(1, 1, 1, random.randf_range(0.12, 0.40)), true, -1, true)
	draw_arc(Vector2(0, -5), halo_radius + 13, 0, TAU, 100, Color("#363636"), 1, true)
	draw_arc(Vector2(0, -5), halo_radius, -2.95, -0.19, 60, Color("#9a9a9a"), 1, true)
	var head_offset := random.randf_range(-7, 7)
	var shoulder := random.randf_range(30, 51)
	var body := PackedVector2Array([
		Vector2(-shoulder, 64), Vector2(-shoulder * 0.65, 35), Vector2(-14, 23), Vector2(14, 23),
		Vector2(shoulder * 0.72, 36), Vector2(shoulder, 64)
	])
	draw_colored_polygon(body, Color("#343434"))
	draw_polyline(body, Color("#838383"), 1, true)
	draw_circle(Vector2(head_offset, -3), 20, Color("#4a4a4a"), true, -1, true)
	draw_arc(Vector2(head_offset, -3), 20, -2.9, 0.2, 45, Color("#d0d0d0"), 1, true)
	draw_circle(Vector2(head_offset + 5, -1), 1.8, Color("#c7c7c7"), true, -1, true)
	draw_line(Vector2(-165, -55), Vector2(-145, -55), Color("#797979"), 1, true)
	draw_line(Vector2(-165, -55), Vector2(-165, -39), Color("#797979"), 1, true)
	draw_line(Vector2(165, 58), Vector2(145, 58), Color("#797979"), 1, true)
	draw_line(Vector2(165, 58), Vector2(165, 42), Color("#797979"), 1, true)
