extends Control

const GOLD := Color("#d0ad78")
const ICE := Color("#a4eafa")
const INK := Color("#111927ec")
var arena: Node3D

func diamond(center: Vector2, radius: float, fill: Color, rim: Color) -> void:
	var points := PackedVector2Array([center + Vector2.UP * radius, center + Vector2.RIGHT * radius,
		center + Vector2.DOWN * radius, center + Vector2.LEFT * radius])
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, rim, 1.5, true)

func shape(origin: Vector2, vertices: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for vertex: Vector2 in vertices:
		points.append(origin + vertex)
	draw_colored_polygon(points, color)

func _draw() -> void:
	if not is_instance_valid(arena) or arena.result_time >= 0:
		return
	var center := Vector2(50, size.y - 52)
	diamond(center, 25, INK, GOLD)
	shape(center, [Vector2(0,-16),Vector2(3,-3),Vector2(12,0),Vector2(3,3),Vector2(0,16),Vector2(-3,3),Vector2(-12,0),Vector2(-3,-3)], ICE)
	var bar := Rect2(center + Vector2(91, 16), Vector2(110, 5))
	var reserve: float = arena.stamina / arena.STAMINA_MAX
	draw_string(ThemeDB.fallback_font, center + Vector2(32, 24), "Stamina", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	draw_rect(bar.grow(1.5), INK)
	draw_rect(bar, Color("#464656"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * reserve, bar.size.y)), GOLD if reserve > 0.4 else Color("#fd805e"))
	var camera: Camera3D = arena.camera
	if arena.shield_arc_time > 0.0:
		var shield: MeshInstance3D = arena.shield_glint
		var shield_center := shield.to_global(shield.get_aabb().get_center())
		if not camera.is_position_behind(shield_center):
			var pivot := camera.unproject_position(shield_center)
			var life: float = arena.shield_arc_time / 0.19
			var radius := pivot.distance_to(camera.unproject_position(shield_center + camera.global_basis.y * 0.39))
			radius *= lerpf(1.14, 0.94, life)
			draw_arc(pivot, radius, -2.7, 1.05, 36, Color(1.0,0.52,0.08,life*0.65), 11, true)
			draw_arc(pivot, radius, -2.7, 1.05, 36, Color(1.0,0.91,0.55,sqrt(life)), 4, true)
	var moon_ready: bool = arena.can_moon_counter()
	if moon_ready or arena.can_star_step():
		var shoulder: Vector3 = arena.player.model.hand_position("RightArm")
		if not camera.is_position_behind(shoulder):
			var anchor := camera.unproject_position(shoulder)
			var boss_screen := camera.unproject_position(arena.enemy.global_position + Vector3.UP)
			var side := -1.0 if boss_screen.x > anchor.x else 1.0
			var p := (anchor + Vector2(56 * side,-12)).clamp(Vector2(36,36),size-Vector2(36,36))
			var duration: float = arena.COUNTER_WINDOW_DURATION if moon_ready else arena.STAR_WINDOW_DURATION
			var remaining: float = arena.counter_window if moon_ready else arena.star_window
			var fraction := clampf(remaining / duration, 0.0, 1.0)
			var radius := 24.0 + 5.0 * (1.0 - smoothstep(0.0, 0.15, duration - remaining))
			var accent := Color("#ffcf72") if moon_ready else Color("#d7beff")
			draw_circle(p,radius,INK,true,-1,true)
			draw_arc(p,radius,0,TAU,64,Color("#505365"),4,true)
			draw_arc(p,radius,-PI/2,-PI/2+TAU*fraction,64,accent,4,true)
			draw_string(ThemeDB.fallback_font,p+Vector2(-20,9),"J",HORIZONTAL_ALIGNMENT_CENTER,40,27,Color.WHITE)

	if arena.boss_camera_locked():
		var p := Vector2(size.x * 0.5 + 291, 46)
		draw_arc(p,5,0,TAU,20,ICE,1.5,true)
		draw_circle(p,1.5,ICE)
