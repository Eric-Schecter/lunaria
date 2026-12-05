extends Node3D

const CRYPT_FLOOR = preload("res://fx/crypt_floor.gdshader")

var basalt := stone(Color("#342d39"))
var stone_trim := stone(Color("#695966"))
var masonry := stone(Color("#4c404e"))
var aged_brass := stone(Color("#8e6749"), 0.48)
var cloth := stone(Color("#612735"))
var shadow := stone(Color("#151322"))
var ember := stone(Color("#ff8951"))
var distant_stone := stone(Color("#403a50"))
var distant_trim := stone(Color("#605467"))
var iron := stone(Color("#3b3442"), 0.55)
var bone := stone(Color("#ad937c"))
var wax := stone(Color("#cbaa79"))
var hearths: Array[OmniLight3D] = []
# Static world bounds avoid rebuilding geometry for every camera sample.
var props: Array[GeometryInstance3D] = []
var prop_bounds: Array[AABB] = []
var original_materials: Array[StandardMaterial3D] = []
var fade_materials: Dictionary[int, StandardMaterial3D] = {}
var fire_clock := 0.0

func _ready() -> void:
	ember.emission_enabled = true
	ember.emission = Color("#ff4d23")
	ember.emission_energy_multiplier = 1.6
	build_floor()
	build_gate()
	build_outer_crypt()
	build_gate_relief()
	for side in [-1.0, 1.0]:
		build_gallery(side)
		build_brazier(Vector3(side * 4.4, 0.0, -5.25))
		build_sarcophagus(Vector3(side * 6.15, 0.0, -6.55))
		build_memorial(Vector3(side * 5.64, 0.0, -7.2))
		build_candles(Vector3(side * 5.20, 0.0, -6.93))

	for child in get_children():
		if child is MeshInstance3D and child.material_override is StandardMaterial3D:
			props.append(child)
			prop_bounds.append(child.global_transform * child.get_aabb())
			original_materials.append(child.material_override)
		elif child is CPUParticles3D:
			props.append(child)
			prop_bounds.append(AABB(child.global_position - Vector3(0.5,0.25,0.5), Vector3(1,1.65,1)))
			original_materials.append(child.mesh.material)

func update_occlusion(eye: Vector3, player_focus: Vector3, boss_focus: Vector3, delta: float) -> void:
	for i in props.size():
		var bounds := prop_bounds[i].grow(0.65)
		var blocked := bounds.grow(0.35).has_point(eye) or bounds.intersects_segment(eye, player_focus) != null or bounds.intersects_segment(eye, boss_focus) != null
		var material: StandardMaterial3D = fade_materials.get(i)
		if material == null:
			if not blocked:
				continue
			material = original_materials[i].duplicate()
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			props[i].material_override = material
			fade_materials[i] = material
		var alpha := move_toward(material.albedo_color.a, 0.0 if blocked else 1.0, delta * (12.0 if blocked else 4.0))
		material.albedo_color.a = alpha
		props[i].visible = alpha > 0.001
		if alpha >= 1.0:
			props[i].material_override = null if props[i] is CPUParticles3D else original_materials[i]
			fade_materials.erase(i)

func _process(delta: float) -> void:
	fire_clock += delta
	for index in hearths.size():
		var pulse := sin(fire_clock * 13.0 + index * 2.5) * 0.17 + sin(fire_clock * 23.0 + index) * 0.10
		hearths[index].light_energy = 2.45 + pulse

func stone(color: Color, metal := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = 0.83
	return material

func block(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return place_mesh(box, at, material)

func place_mesh(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	item.position = at
	add_child(item)
	return item

func cylinder(top: float, base: float, height: float, at: Vector3, material: Material, sides := 12) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = base
	shape.height = height
	shape.radial_segments = sides
	place_mesh(shape, at, material)

func barrier(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	body.position = at
	body.add_child(collider)
	add_child(body)

func build_floor() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(20.0, 20.0)
	var material := ShaderMaterial.new()
	material.shader = CRYPT_FLOOR
	var floor := place_mesh(floor_mesh, Vector3.DOWN * 0.011, material)
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_gallery(side: float) -> void:
	var x := side * 7.5
	for bay in range(3):
		var z := -7.0 + bay * 2.70
		var height: float = [2.25, 1.58, 0.66][bay]
		block(Vector3(0.92, 0.24, 2.70), Vector3(x, 0.11, z), basalt)
		barrier(Vector3(x, height * 0.5, z), Vector3(0.55, height, 2.58))
		for row in range(int(ceil(height / 0.38))):
			var shift := 0.12 * (1.0 if row % 2 == 0 else -1.0)
			block(Vector3(0.55, 0.35, 1.33), Vector3(x, 0.20 + row * 0.38, z - 0.65 + shift), masonry)
			block(Vector3(0.55, 0.35, 1.18), Vector3(x, 0.20 + row * 0.38, z + 0.65 + shift), basalt)
		block(Vector3(0.74, 0.12, 2.50), Vector3(x, ceil(height / 0.38) * 0.38, z), stone_trim)
	for z in [-6.15, -2.78, 0.42]:
		var at := Vector3(side * 6.76, 0.0, z)
		cylinder(0.48, 0.53, 0.18, at + Vector3.UP * 0.09, basalt, 8)
		cylinder(0.29, 0.36, 2.48, at + Vector3.UP * 1.40, masonry, 8)
		cylinder(0.47, 0.30, 0.24, at + Vector3.UP * 2.75, stone_trim, 8)
		cylinder(0.43, 0.43, 0.065, at + Vector3.UP * 2.90, aged_brass, 8)
		barrier(at + Vector3.UP * 1.42, Vector3(0.60, 2.85, 0.60))
	for index in range(5):
		var at := Vector3(side * (5.85 + 0.22 * sin(index * 2.3)), 0.075, 0.65 + float(index) * 0.39)
		var rubble := block(Vector3(0.18 + 0.08 * (index % 3), 0.14, 0.27), at, stone_trim if index % 2 == 0 else masonry)
		rubble.rotation = Vector3(0.20, side * index * 0.73, 0.18)

func build_gate() -> void:
	barrier(Vector3(0, 2.0, -8.35), Vector3(17.0, 4.0, 0.45))
	for row in range(7):
		for bay in range(-3, 4):
			var stagger := 0.18 if row % 2 == 0 else -0.18
			var material := basalt if (row + bay) % 3 == 0 else masonry
			block(Vector3(2.06, 0.53, 0.55), Vector3(bay * 2.10 + stagger, 0.26 + row * 0.56, -8.72), material)
	block(Vector3(15.4, 0.19, 0.76), Vector3(0, 3.96, -8.66), stone_trim)
	block(Vector3(15.2, 0.10, 0.62), Vector3(0, 4.10, -8.67), aged_brass)
	block(Vector3(2.72, 1.92, 0.10), Vector3(0, 0.97, -8.39), shadow)
	var door := CylinderMesh.new()
	door.top_radius = 1.36
	door.bottom_radius = 1.36
	door.height = 0.11
	door.radial_segments = 28
	place_mesh(door, Vector3(0, 1.92, -8.39), shadow).rotation.x = PI / 2.0
	for index in range(5):
		var x := (index - 2) * 0.43
		block(Vector3(0.034, 2.60 - absf(x) * 0.32, 0.046), Vector3(x, 1.42, -8.30), aged_brass)
	for index in range(13):
		var angle := PI * index / 12.0
		var edge := Vector3(cos(angle) * 1.51, 1.92 + sin(angle) * 1.51, -8.12)
		var trim := block(Vector3(0.38, 0.33, 0.42), edge, stone_trim)
		trim.rotation.z = angle - PI * 0.5
	var badge := block(Vector3(0.55, 0.55, 0.12), Vector3(0, 2.09, -8.18), aged_brass)
	badge.rotation.z = PI / 4.0
	for x in [-6.0, -3.22, -1.51, 1.51, 3.22, 6.0]:
		var doorway_post := absf(x) < 2.0
		var height := 1.92 if doorway_post else 3.86
		block(Vector3(0.44, height, 0.48), Vector3(x, height * 0.50, -8.13), stone_trim)
		block(Vector3(0.68, 0.18, 0.58), Vector3(x, 0.13, -8.12), basalt)
		block(Vector3(0.60, 0.16, 0.57), Vector3(x, height, -8.12), aged_brass)
	for x in [-4.64, 4.64]:
		block(Vector3(1.36, 0.065, 0.22), Vector3(x, 3.34, -8.07), aged_brass)
		block(Vector3(0.93, 1.64, 0.055), Vector3(x, 2.50, -8.07), cloth)
		block(Vector3(0.92, 0.06, 0.063), Vector3(x, 1.72, -8.06), aged_brass)
		for offset in [-0.36, 0.36]:
			block(Vector3(0.036, 1.51, 0.066), Vector3(x + offset, 2.50, -8.06), aged_brass)
		var crest := block(Vector3(0.25, 0.25, 0.069), Vector3(x, 2.62, -8.05), aged_brass)
		crest.rotation.z = PI / 4.0

func build_outer_crypt() -> void:
	# Place the outer colonnade behind the existing play-space barriers.
	for side in [-1.0, 1.0]:
		var x: float = side * 10.45
		for bay in range(5):
			var at := Vector3(x, 0, -7.0 + bay * 3.65)
			build_outer_arch(at, true)
		block(Vector3(0.28, 0.2, 18.7), Vector3(x, 3.72, 0.3), distant_trim)
	for bay in range(5):
		build_outer_arch(Vector3(-7.3 + bay * 3.65, 0, 11.1), false)
	block(Vector3(18.7, 0.2, 0.28), Vector3(0, 3.72, 11.1), distant_trim)

func build_outer_arch(at: Vector3, sideways: bool) -> void:
	var basis := Basis(Vector3.UP, PI * 0.5 if sideways else 0.0)
	for side in [-1.0, 1.0]:
		var pier := at + basis * Vector3(side * 1.56, 0, 0)
		block(Vector3(0.54, 2.44, 0.54), pier + Vector3.UP * 1.18, distant_stone)
		block(Vector3(0.69, 0.16, 0.69), pier + Vector3.UP * 0.27, distant_trim)
		block(Vector3(0.66, 0.15, 0.66), pier + Vector3.UP * 2.34, distant_trim)
	for index in range(9):
		var angle := PI * (float(index) + 0.5) / 9.0
		var arch := block(Vector3(0.62, 0.33, 0.43),
			at + basis * Vector3(cos(angle) * 1.55, 2.40 + sin(angle) * 1.25, 0), distant_trim)
		arch.basis = basis * Basis(Vector3.BACK, angle - PI * 0.5)
	# Upright iron ribs let the recess stay dark without leaving a blank sky.
	for index in range(-3, 4):
		var x := float(index) * 0.35
		var top := 2.35 + sqrt(maxf(0, 1.0 - pow(x / 1.45, 2.0))) * 0.97
		block(Vector3(0.055, top, 0.055), at + basis * Vector3(x, top * 0.5, 0), iron)
	var brace := block(Vector3(2.72, 0.065, 0.075), at + Vector3.UP * 1.04, iron)
	brace.basis = basis

func build_gate_relief() -> void:
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 2.47, 2.58, -8.19)
		block(Vector3(0.90, 1.71, 0.17), at, basalt)
		block(Vector3(0.94, 0.13, 0.21), at + Vector3.UP * 0.85, stone_trim)
		block(Vector3(0.94, 0.13, 0.21), at - Vector3.UP * 0.85, stone_trim)
		var rim := block(Vector3(0.48, 0.48, 0.14), at + Vector3(0, 0.27, 0.12), aged_brass)
		rim.rotation.z = PI / 4.0
		var relief := block(Vector3(0.26, 0.26, 0.16), at + Vector3(0, 0.27, 0.19), bone)
		relief.rotation.z = PI / 4.0
		for offset in [-0.16, 0.16]:
			block(Vector3(0.034, 0.38, 0.05), at + Vector3(offset, -0.38, 0.11), aged_brass)

func build_memorial(at: Vector3) -> void:
	block(Vector3(1.02, 0.22, 0.79), at + Vector3.UP * 0.11, basalt)
	block(Vector3(0.65, 1.25, 0.36), at + Vector3.UP * 0.81, masonry)
	block(Vector3(0.72, 0.15, 0.48), at + Vector3.UP * 1.48, stone_trim)
	var skull := SphereMesh.new()
	skull.radius = 0.24
	skull.height = 0.47
	skull.radial_segments = 8
	skull.rings = 4
	place_mesh(skull, at + Vector3(0, 1.75, 0.04), bone)
	block(Vector3(0.28, 0.14, 0.21), at + Vector3(0, 1.57, 0.15), bone)
	for side in [-1.0, 1.0]:
		var socket := block(Vector3(0.107, 0.084, 0.032), at + Vector3(side * 0.09, 1.76, 0.245), shadow)
		socket.rotation.z = -side * 0.16

func build_candles(at: Vector3) -> void:
	for index in range(5):
		var height := 0.13 + 0.052 * (index % 3)
		var base := at + Vector3(cos(index * 2.4) * 0.32, 0.03, sin(index * 2.4) * 0.24)
		cylinder(0.045, 0.056, height, base + Vector3.UP * height * 0.5, wax, 7)
		var flame := SphereMesh.new()
		flame.radius = 0.026
		flame.height = 0.085
		flame.radial_segments = 6
		flame.rings = 3
		var wick := place_mesh(flame, base + Vector3.UP * (height + 0.044), ember)
		wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_sarcophagus(at: Vector3) -> void:
	block(Vector3(1.16, 0.19, 2.05), at + Vector3.UP * 0.095, basalt)
	block(Vector3(0.93, 0.53, 1.81), at + Vector3.UP * 0.36, masonry)
	block(Vector3(1.04, 0.14, 1.94), at + Vector3.UP * 0.66, stone_trim)
	block(Vector3(0.66, 0.026, 1.26), at + Vector3.UP * 0.742, basalt)
	block(Vector3(0.07, 0.033, 0.63), at + Vector3.UP * 0.76, aged_brass)
	block(Vector3(0.30, 0.033, 0.075), at + Vector3(0.0, 0.76, -0.13), aged_brass)
	barrier(at + Vector3.UP * 0.34, Vector3(1.05, 0.68, 1.91))

func build_brazier(at: Vector3) -> void:
	cylinder(0.38, 0.47, 0.20, at + Vector3.UP * 0.10, basalt, 8)
	cylinder(0.24, 0.30, 0.75, at + Vector3.UP * 0.49, masonry, 8)
	cylinder(0.46, 0.27, 0.26, at + Vector3.UP * 0.98, aged_brass)
	cylinder(0.40, 0.36, 0.064, at + Vector3.UP * 1.11, ember)
	barrier(at + Vector3.UP * 0.56, Vector3(0.76, 1.12, 0.76))
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3.UP * 1.55
	lamp.light_color = Color("#ff9a58")
	lamp.omni_range = 5.8
	add_child(lamp)
	hearths.append(lamp)
	var fire := CPUParticles3D.new()
	var particle := SphereMesh.new()
	particle.radius = 0.090
	particle.height = 0.37
	particle.radial_segments = 6
	particle.rings = 3
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.vertex_color_use_as_albedo = true
	flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle.material = flame
	fire.mesh = particle
	fire.position = at + Vector3.UP * 1.14
	fire.amount = 44
	fire.lifetime = 0.69
	fire.preprocess = 1.0
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.23
	fire.direction = Vector3.UP
	fire.spread = 23.0
	fire.gravity = Vector3.UP * 0.92
	fire.initial_velocity_min = 0.45
	fire.initial_velocity_max = 0.98
	fire.scale_amount_min = 0.34
	fire.scale_amount_max = 1.05
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.32, 0.72, 1.0])
	colors.colors = PackedColorArray([Color("#ffd682"), Color("#f77a3adb"), Color("#a62c20a0"), Color("#66271800")])
	fire.color_ramp = colors
	add_child(fire)
