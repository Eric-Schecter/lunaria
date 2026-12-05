extends Node3D

const TRAIL = preload("res://fx/blade_trail.gdshader")
const AXE_TRAIL = preload("res://fx/axe_trail.gdshader")
const CONTACT = preload("res://fx/blade_contact.gdshader")
const SHIELD = preload("res://fx/shield_impact.gdshader")
const BLOOD_STAIN = preload("res://fx/blood_stain.gdshader")
const STAIN_DELAY := 0.48
const STAIN_HOLD := 4.0
const STAIN_FADE := 1.5

class GroundStain:
	var mesh: MeshInstance3D
	var material: ShaderMaterial
	var age := -1.0
const TAIL := 0.23
const AXE_TAIL := 0.36
const FLASH_TIME := 0.19
const COLORS := [Color("#64aaff"), Color("#bb8dff"), Color("#8ddcff"), Color("#9de1ff")]

@onready var ribbon := MeshInstance3D.new()
var flash: MeshInstance3D
var geometry := ImmediateMesh.new()
var trail_material := ShaderMaterial.new()
var flash_material := ShaderMaterial.new()
var spine: Array[Vector3] = []
var tips: Array[Vector3] = []
var ages: Array[float] = []
var speeds: Array[float] = []
var stroke := -1
var axe_only := false
var flash_age := FLASH_TIME
var flash_duration := FLASH_TIME
var blood_sprays: Array[CPUParticles3D] = []
var next_blood_spray := 0
var ground_stains: Array[GroundStain] = []
var next_ground_stain := 0

var water_material := ShaderMaterial.new()
var water_trail: CPUParticles3D
var water_contact: CPUParticles3D
var shield_spray: CPUParticles3D

func make_spray(drop_mesh: Mesh, amount: int, burst: bool) -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.emitting = false
	spray.mesh = drop_mesh
	spray.local_coords = false
	spray.one_shot = burst
	spray.explosiveness = 1.0 if burst else 0.0
	spray.amount = amount
	spray.lifetime = 0.48 if burst else 0.42
	spray.lifetime_randomness = 0.24
	spray.spread = 78.0 if burst else 48.0
	spray.gravity = Vector3.DOWN * 9.8
	spray.initial_velocity_min = 2.9 if burst else 1.15
	spray.initial_velocity_max = 6.2 if burst else 3.7
	spray.scale_amount_min = 0.49
	spray.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0,0.54,1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	spray.color_ramp = fade
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	return spray

func splash_at(point: Vector3, heading: Vector3, shield := false) -> void:
	var spray := shield_spray if shield else water_contact
	spray.global_position = point
	spray.direction = (heading.normalized() * 0.72 + Vector3.UP).normalized()
	spray.restart()
	spray.emitting = true

func _ready() -> void:
	trail_material.shader = TRAIL
	flash_material.shader = CONTACT
	ribbon.mesh = geometry
	ribbon.material_override = trail_material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)
	if axe_only:
		trail_material.shader = AXE_TRAIL
		return
	water_material.shader = preload("res://fx/water_blade.gdshader")
	var drops := preload("res://fx/ice_shard.tres")
	water_trail = make_spray(drops, 53, false)
	var impact_shards := drops.duplicate() as PrimitiveMesh
	var impact_ice := drops.material.duplicate() as ShaderMaterial
	impact_ice.set_shader_parameter("contact_glint", 0.78)
	impact_shards.material = impact_ice
	water_contact = make_spray(impact_shards, 96, true)
	shield_spray = make_spray(impact_shards, 60, true)
	flash = MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(0.92, 0.92)
	flash.mesh = plane
	flash.material_override = flash_material
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	flash.hide()
	build_blood_sprays()
	build_ground_stains()

func build_ground_stains() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.18, 0.81)
	for index in range(20):
		var stain := GroundStain.new()
		stain.mesh = MeshInstance3D.new()
		stain.mesh.mesh = plane
		stain.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stain.material = ShaderMaterial.new()
		stain.material.shader = BLOOD_STAIN
		stain.mesh.material_override = stain.material
		add_child(stain.mesh)
		stain.mesh.hide()
		ground_stains.append(stain)

func schedule_ground_stain(point: Vector3, direction: Vector3, heavy: bool) -> void:
	var along := direction.slide(Vector3.UP).normalized()
	var landing := point + along * (0.72 if heavy else 0.52)
	if absf(landing.x) > 9.6 or absf(landing.z) > 9.6:
		return
	var slot := next_ground_stain
	next_ground_stain = (slot + 1) % ground_stains.size()
	var stain := ground_stains[slot]
	stain.age = 0.0
	stain.mesh.hide()
	landing.y = 0.014 + slot * 0.0009
	stain.mesh.global_position = landing
	stain.mesh.rotation.y = atan2(-along.z, along.x)
	stain.mesh.scale = Vector3.ONE * (1.15 if heavy else 0.78)
	stain.material.set_shader_parameter("seed", slot * 0.73)

func step_ground_stains(delta: float) -> void:
	for stain in ground_stains:
		if stain.age < 0.0:
			continue
		stain.age += delta
		var visible_age := stain.age - STAIN_DELAY
		if visible_age < 0.0:
			continue
		if visible_age >= STAIN_HOLD + STAIN_FADE:
			stain.age = -1.0
			stain.mesh.hide()
			continue
		var opacity := smoothstep(0.0, 0.09, visible_age)
		opacity *= 1.0 - smoothstep(STAIN_HOLD, STAIN_HOLD + STAIN_FADE, visible_age)
		stain.material.set_shader_parameter("opacity", opacity)
		stain.mesh.show()

func build_blood_sprays() -> void:
	var droplet := SphereMesh.new()
	droplet.radius = 0.031
	droplet.height = 0.115
	droplet.radial_segments = 6
	droplet.rings = 3
	var blood := StandardMaterial3D.new()
	blood.roughness = 0.48
	blood.vertex_color_use_as_albedo = true
	blood.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	droplet.material = blood
	var palette := Gradient.new()
	palette.offsets = PackedFloat32Array([0.0, 0.27, 0.74, 1.0])
	palette.colors = PackedColorArray([Color("#a22b28"), Color("#711819"), Color("#461111d0"), Color("#36100d00")])
	for i in range(5):
		var spray := CPUParticles3D.new()
		spray.mesh = droplet
		spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spray.emitting = false
		spray.one_shot = true
		spray.explosiveness = 1.0
		spray.lifetime = 0.61
		spray.lifetime_randomness = 0.42
		spray.local_coords = false
		spray.particle_flag_align_y = true
		spray.gravity = Vector3.DOWN * 14.5
		spray.spread = 35.0
		spray.scale_amount_min = 0.24
		spray.scale_amount_max = 1.2
		spray.color_ramp = palette
		add_child(spray)
		blood_sprays.append(spray)

func spray_blood(point: Vector3, travel: Vector3, outward: Vector3, heavy := false) -> void:
	var spray := blood_sprays[next_blood_spray]
	next_blood_spray = (next_blood_spray + 1) % blood_sprays.size()
	spray.global_position = point + outward * 0.10
	var slash := travel.slide(Vector3.UP).normalized()
	spray.direction = (slash * 0.65 + outward * 0.62 + Vector3.UP * 0.72).normalized()
	spray.amount = 29 if heavy else 17
	spray.initial_velocity_min = 2.25 if heavy else 1.65
	spray.initial_velocity_max = 5.1 if heavy else 3.75
	spray.restart()
	spray.emitting = true
	schedule_ground_stain(point, spray.direction, heavy)

func clear_blood() -> void:
	for stain in ground_stains:
		stain.age = -1.0
		stain.mesh.hide()
	for spray in blood_sprays:
		spray.emitting = false
		spray.restart()
		spray.emitting = false

func hit_at(point: Vector3, strike: int, blocked := false) -> void:
	flash.global_position = point
	flash.scale = Vector3.ONE * (2.0 if blocked else (1.27 if strike == 2 else 1.0))
	flash_material.shader = SHIELD if blocked else CONTACT
	flash_duration = 0.31 if blocked else FLASH_TIME
	flash_age = 0.0

func clear_trail() -> void:
	spine.clear()
	tips.clear()
	ages.clear()
	speeds.clear()
	stroke = -1
	geometry.clear_surfaces()

func step(delta: float, swing: int, weapon: Node3D, camera: Camera3D, water := false, dash := false) -> void:
	if not axe_only:
		water_trail.emitting = water and swing >= 0
		if water_trail.emitting:
			water_trail.global_position = weapon.to_global(Vector3.UP * (0.46 if dash else 0.88))
			water_trail.direction = (-weapon.global_basis.y + Vector3.UP * 0.70).normalized() if dash else Vector3.UP

		step_ground_stains(delta)
	if swing >= 0:
		if swing != stroke:
			clear_trail()
			stroke = swing
			ribbon.material_override = water_material if water else trail_material
			trail_material.set_shader_parameter("tint", Color("#ffb45e") if axe_only else COLORS[swing])
			trail_material.set_shader_parameter("intensity", 1.7 if axe_only else (1.40 if swing == 2 else 1.15))
		var inner := Vector3(-0.42, 0.74, 0) if axe_only else Vector3(0, 0.19, 0)
		var outer := Vector3(1.29, 0.74, 0) if axe_only else Vector3(0, 1.34 if swing == 2 else 1.17, 0)
		spine.append(to_local(weapon.to_global(inner)))
		var tip := to_local(weapon.to_global(outer))
		if axe_only:
			var speed := 0.0 if tips.is_empty() else tip.distance_to(tips.back()) * Engine.time_scale / maxf(delta, 0.001)
			speeds.append(smoothstep(1.8, 9.0, speed))
		tips.append(tip)
		ages.append(0.0)
	for i in ages.size():
		ages[i] += delta
	var tail := AXE_TAIL if axe_only else TAIL
	while not ages.is_empty() and ages[0] >= tail:
		spine.pop_front()
		tips.pop_front()
		ages.pop_front()
		if axe_only:
			speeds.pop_front()
	if ages.is_empty():
		stroke = -1
	geometry.clear_surfaces()
	if ages.size() >= 2:
		geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		if axe_only:
			for i in range(ages.size() - 1):
				for sample in range(3):
					var weight := float(sample) / 3.0
					var age := lerpf(ages[i], ages[i + 1], weight) / tail
					var speed := lerpf(speeds[i], speeds[i + 1], weight)
					add_ribbon_pair(smooth_sample(spine, i, weight), smooth_sample(tips, i, weight), age, speed)
			add_ribbon_pair(spine.back(), tips.back(), float(ages.back()) / tail, speeds.back())
		else:
			for i in ages.size():
				add_ribbon_pair(spine[i], tips[i], ages[i] / tail, 0.0)
		geometry.surface_end()

	if axe_only:
		return
	flash.visible = flash_age < flash_duration
	if flash.visible:
		var toward := (camera.global_position - flash.global_position).normalized()
		flash.look_at(camera.global_position)
		# Bring the quad a little forward so the wooden surface does not hide it.
		flash.global_position = flash.global_position + toward * 0.015 if flash_age == 0.0 else flash.global_position
		flash_material.set_shader_parameter("progress", flash_age / flash_duration)
		flash_age += delta


func smooth_sample(points: Array[Vector3], index: int, weight: float) -> Vector3:
	return points[index].cubic_interpolate(points[index + 1], points[maxi(0, index - 1)],
		points[mini(points.size() - 1, index + 2)], weight)

func add_ribbon_pair(inner: Vector3, outer: Vector3, age: float, speed: float) -> void:
	geometry.surface_set_uv2(Vector2(speed, 0.0))
	geometry.surface_set_uv(Vector2(0, age))
	geometry.surface_add_vertex(inner)
	geometry.surface_set_uv2(Vector2(speed, 0.0))
	geometry.surface_set_uv(Vector2(1, age))
	geometry.surface_add_vertex(outer)
