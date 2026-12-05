extends Node3D

const DURATION := 3.25
const CRACK := preload("res://fx/jump_crack.gdshader")

var slabs: Array[MeshInstance3D] = []
var age := DURATION
var decal := MeshInstance3D.new()
var stone := CPUParticles3D.new()
var material := ShaderMaterial.new()

func _ready() -> void:
	decal.mesh = build_fissures()
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader = CRACK
	decal.material_override = material
	add_child(decal)

	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.vertex_color_is_srgb = true
	rock.roughness = 0.96
	stone.mesh = fractured_stone(101, Vector3(0.14, 0.063, 0.11), rock)
	stone.emitting = false
	stone.one_shot = true
	stone.amount = 156
	stone.explosiveness = 0.97
	stone.lifetime = 0.67
	stone.lifetime_randomness = 0.22
	stone.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	stone.emission_sphere_radius = 0.34
	stone.direction = Vector3.UP
	stone.spread = 59.0
	stone.gravity = Vector3.DOWN * 15.0
	stone.initial_velocity_min = 1.9
	stone.initial_velocity_max = 4.7
	stone.angular_velocity_min = -270.0
	stone.angular_velocity_max = 270.0
	stone.scale_amount_min = 0.25
	stone.scale_amount_max = 1.35
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.66, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	stone.scale_amount_curve = shrink
	stone.position.y = 0.16
	add_child(stone)
	# A broken crown of stone lifts at the impact front, then settles back down.
	for i in 46:
		var slab := MeshInstance3D.new()
		slab.mesh = fractured_stone(317 + i, Vector3(0.43 + 0.08 * sin(i), 0.19 + 0.05 * cos(i), 0.56), rock)
		add_child(slab)
		slabs.append(slab)
	clear()

# A cross-section runs from the raised broken lip down each wall to the dark seam.
func build_fissures() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7328
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var angle := TAU * (i + rng.randf_range(-0.23, 0.23)) / 8.0
		var heading := Vector3(sin(angle), 0, cos(angle))
		var length := preload("res://skeleton_enemy.gd").JUMP_RADIUS * rng.randf_range(0.86, 1.28)
		var spine := fissure_path(Vector3.ZERO, heading, length, 9, rng)
		add_fissure(surface, spine, rng.randf_range(0.07, 0.105), true)
		for fork in [3, 6]:
			var turn := rng.randf_range(0.48, 0.94) * (-1 if (fork + i) % 2 else 1)
			var twig := fissure_path(spine[fork], heading.rotated(Vector3.UP, turn), length * rng.randf_range(0.20, 0.39), 4, rng)
			add_fissure(surface, twig, 0.043)
	return surface.commit()

func fissure_path(start: Vector3, heading: Vector3, length: float, segments: int, rng: RandomNumberGenerator) -> PackedVector3Array:
	var points := PackedVector3Array([start])
	for i in segments:
		var step_dir := heading.rotated(Vector3.UP, rng.randf_range(-0.61, 0.61))
		points.append(points[-1] + step_dir * length / segments)
	return points

func add_fissure(surface: SurfaceTool, points: PackedVector3Array, width: float, main_crack := false) -> void:
	var previous := PackedVector3Array()
	var profile := [-1.32, -0.95, -0.35, 0.28, 0.88, 1.13]
	var heights := [0.006, 0.054, 0.009, 0.009, 0.036, 0.006]
	for i in points.size():
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(0, i - 1)]).normalized()
		var side := tangent.cross(Vector3.UP)
		var taper := 1.0 - pow(float(i) / (points.size() - 1), 1.7)
		var inner := 1.0 - smoothstep(0.32, 1.85, points[i].length()) if main_crack else 0.0
		var opening := width * (1.0 + 1.25 * inner)
		var relief := 1.0 + 1.9 * inner
		var row := PackedVector3Array()
		for j in profile.size():
			row.append(points[i] + side * opening * profile[j] * taper + Vector3.UP * heights[j] * relief * taper)
		if i > 0:
			for j in profile.size() - 1:
				for vertex in [previous[j], row[j], row[j + 1], previous[j], row[j + 1], previous[j + 1]]:
					surface.set_uv(Vector2(vertex.length(), float(j)))
					surface.add_vertex(vertex)
		previous = row

# Each rim has a chipped bevel above a darker fresh fracture.
func fractured_stone(shape_seed: int, size: Vector3, rock: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = shape_seed
	var count := rng.randi_range(7, 11)
	var crown := Vector3(size.x * rng.randf_range(-0.12, 0.12), size.y * 0.51, size.z * rng.randf_range(-0.15, 0.15))
	var lip := PackedVector3Array()
	var rim := PackedVector3Array()
	var foot := PackedVector3Array()
	for i in count:
		var angle := TAU * (i + rng.randf_range(-0.18, 0.18)) / count
		var edge := Vector3(cos(angle) * size.x, 0, sin(angle) * size.z) * rng.randf_range(0.35, 0.58)
		lip.append(edge * rng.randf_range(0.71, 0.91) + Vector3.UP * size.y * rng.randf_range(0.29, 0.48))
		rim.append(edge + Vector3.UP * size.y * rng.randf_range(-0.03, 0.22))
		foot.append(edge * rng.randf_range(0.56, 0.94) + Vector3.DOWN * size.y * rng.randf_range(0.34, 0.60))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(rock)
	for i in count:
		var j := (i + 1) % count
		var face := Color("#a59885").darkened(rng.randf_range(0.0, 0.13))
		var bevel := face.lightened(0.13)
		var cleft := face.darkened(rng.randf_range(0.17, 0.35))
		stone_triangle(surface, crown, lip[i], lip[j], face)
		stone_triangle(surface, lip[i], rim[i], rim[j], bevel)
		stone_triangle(surface, lip[i], rim[j], lip[j], bevel)
		stone_triangle(surface, rim[i], foot[i], foot[j], cleft)
		stone_triangle(surface, rim[i], foot[j], rim[j], cleft)
		stone_triangle(surface, Vector3.DOWN * size.y * 0.55, foot[j], foot[i], cleft)
	return surface.commit()

func stone_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.set_normal((c - a).cross(b - a).normalized())
	for vertex in [a, b, c]:
		surface.add_vertex(vertex)

func burst(point: Vector3) -> void:
	global_position = point
	age = 0.0
	material.set_shader_parameter("age", age)
	update_slabs()
	show()
	stone.restart()
	stone.emitting = true

func step(delta: float) -> void:
	if age >= DURATION:
		return
	age += delta
	material.set_shader_parameter("age", age)
	update_slabs()
	visible = age < DURATION

func update_slabs() -> void:
	for i in slabs.size():
		var slab := slabs[i]
		var outer := i % 3
		var angle := i * 2.39996
		var t := age - outer * 0.034
		var lift := maxf(0.0, t * (5.8 + 0.9 * sin(i)) - 8.8 * t * t)
		var distance := 0.28 + outer * 0.31 + 0.15 * sin(i * 3.1) + clampf(t * 1.55, 0.0, 0.48)
		slab.visible = t >= 0.0 and lift > 0.0
		slab.position = Vector3(sin(angle) * distance, lift - 0.10, cos(angle) * distance)
		slab.rotation = Vector3(-lift * 0.68, angle, sin(i * 1.8) * lift)
		slab.scale = Vector3.ONE * (0.83 + 0.23 * cos(i))

func clear() -> void:
	age = DURATION
	stone.emitting = false
	hide()
