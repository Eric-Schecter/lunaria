extends Node3D

const AREA := preload("res://fx/boss_area.gdshader")
const BURST_TIME := 0.48
const FLAME_TIME := 0.72
const PLUME := preload("res://fx/grave_fire.gdshader")
const THRUST_WAKE := preload("res://fx/thrust_wake.gdshader")
const THRUST_WAKE_TIME := 0.54
const WARNING_RED := Color("#ff252d")
const AMBER := Color("#ff9f45")
const VIOLET := Color("#c477ff")
var aura := MeshInstance3D.new()
var cast_light := OmniLight3D.new()
var aura_material := ShaderMaterial.new()
var warning := MeshInstance3D.new()
var wave := MeshInstance3D.new()
var warning_material := ShaderMaterial.new()
var wave_material := ShaderMaterial.new()
var eruption := CPUParticles3D.new()
var burst_age := BURST_TIME
var flame_age := FLAME_TIME
var flames := Node3D.new()
var flame_material := ShaderMaterial.new()
var flame_light := OmniLight3D.new()
var thrust_wake := Node3D.new()
var thrust_material := ShaderMaterial.new()
var thrust_dust_material := ShaderMaterial.new()
var thrust_age := THRUST_WAKE_TIME
var thrust_start := Vector3.ZERO
var thrust_forward := Vector3.FORWARD

func _ready() -> void:
	var shell := CylinderMesh.new()
	shell.top_radius = 0.92
	shell.bottom_radius = 0.87
	shell.height = 2.45
	shell.radial_segments = 64
	shell.rings = 12
	shell.cap_top = false
	shell.cap_bottom = false
	aura.mesh = shell
	aura_material.shader = preload("res://fx/cast_aura.gdshader")
	aura.material_override = aura_material
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura)
	cast_light.omni_range = 3.0
	cast_light.position.y = -0.48
	aura.add_child(cast_light)
	aura.hide()
	var disc := PlaneMesh.new()
	disc.size = Vector2(2, 2)
	warning_material.shader = AREA
	wave_material.shader = AREA
	wave_material.set_shader_parameter("released", true)
	for item in [warning, wave]:
		item.mesh = disc
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		item.hide()
	warning.material_override = warning_material
	wave.material_override = wave_material
	var mote := SphereMesh.new()
	mote.radius = 0.045
	mote.height = 0.31
	mote.radial_segments = 6
	mote.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	mote.material = material
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.24, 0.70, 1.0])
	colors.colors = PackedColorArray([Color("#edb9ff"), Color("#ad61f9"), Color("#7436b1a0"), Color("#57197900")])
	eruption.mesh = mote
	eruption.emitting = false
	eruption.one_shot = true
	eruption.explosiveness = 0.91
	eruption.lifetime = 0.58
	eruption.lifetime_randomness = 0.37
	eruption.amount = 64
	eruption.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	eruption.emission_sphere_radius = 0.98
	eruption.direction = Vector3.UP
	eruption.spread = 23.0
	eruption.gravity = Vector3.DOWN * 5.0
	eruption.initial_velocity_min = 2.3
	eruption.initial_velocity_max = 6.1
	eruption.particle_flag_align_y = true
	eruption.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eruption.color_ramp = colors
	add_child(eruption)
	eruption.hide()
	flame_material.shader = PLUME
	add_child(flames)
	var flame_quad := QuadMesh.new()
	flame_quad.size = Vector2(2.60, 2.95)
	for yaw in [0.0, PI * 0.5]:
		var plane := MeshInstance3D.new()
		plane.mesh = flame_quad
		plane.position.y = flame_quad.size.y * 0.5
		plane.rotation.y = yaw
		plane.material_override = flame_material
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.add_child(plane)
	flame_light.light_color = Color("#b953ff")
	flame_light.omni_range = 3.65
	flame_light.position.y = 0.95
	flames.add_child(flame_light)
	flames.hide()
	thrust_material.shader = THRUST_WAKE
	thrust_dust_material.shader = preload("res://fx/thrust_dust.gdshader")
	add_child(thrust_wake)
	var wake_strip := PlaneMesh.new()
	wake_strip.size = Vector2.ONE
	for turn in [0.0, -PI * 0.24, PI * 0.24]:
		var sheet := MeshInstance3D.new()
		sheet.mesh = wake_strip
		sheet.rotation.z = turn
		sheet.position.y = 0.05 if turn == 0.0 else 0.82
		sheet.material_override = thrust_dust_material if turn == 0.0 else thrust_material
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thrust_wake.add_child(sheet)
	thrust_wake.hide()

func start_thrust_wake(origin: Vector3, direction: Vector3) -> void:
	thrust_start = origin
	thrust_forward = direction
	thrust_age = 0.0
	thrust_wake.rotation.y = atan2(direction.x, direction.z)

func step_thrust_wake(delta: float, thrust_position: Vector3) -> void:
	thrust_wake.visible = thrust_age < THRUST_WAKE_TIME
	if not thrust_wake.visible:
		return
	var reach := maxf(0.35, (thrust_position - thrust_start).dot(thrust_forward))
	var overhang := 1.1 * smoothstep(0.0, 0.12, thrust_age)
	thrust_wake.position = thrust_start + thrust_forward * (reach - overhang) * 0.5
	thrust_wake.scale = Vector3(2.45, 1.14, reach + overhang + 0.48)
	thrust_material.set_shader_parameter("age", thrust_age / THRUST_WAKE_TIME)
	thrust_dust_material.set_shader_parameter("age", thrust_age / THRUST_WAKE_TIME)
	thrust_age += delta

func cast_aura(active: bool, origin: Vector3, progress: float, magical: bool) -> void:
	aura.visible = active
	if active:
		aura.global_position = origin + Vector3.UP * 1.225
		aura_material.set_shader_parameter("charge", progress)
		var color := VIOLET if magical else AMBER
		aura_material.set_shader_parameter("glow", color)
		cast_light.light_color = color
		cast_light.light_energy = smoothstep(0.0, 0.85, progress) * 1.55

func telegraph(active: bool, center: Vector3, radius: float, progress: float) -> void:
	warning.visible = active
	if active:
		warning.global_position = Vector3(center.x, 0.038, center.z)
		warning.scale = Vector3(radius, 1.0, radius)
		warning_material.set_shader_parameter("progress", progress)
		warning_material.set_shader_parameter("tint", WARNING_RED)

func burst(center: Vector3, radius: float, magical: bool) -> void:
	wave.global_position = Vector3(center.x, 0.055, center.z)
	wave.scale = Vector3(radius, 1.0, radius)
	wave_material.set_shader_parameter("tint", VIOLET if magical else AMBER)
	burst_age = 0.0
	if magical:
		flame_age = 0.0
		flames.scale = Vector3(radius / 1.46, 1.0, radius / 1.46)
		eruption.emission_sphere_radius = radius * 0.67
		flames.global_position = Vector3(center.x, 0.04, center.z)
		eruption.global_position = Vector3(center.x, 0.18, center.z)
		eruption.restart()
		eruption.show()
		eruption.emitting = true

func step(delta: float, thrust_position: Vector3) -> void:
	step_thrust_wake(delta, thrust_position)
	flames.visible = flame_age < FLAME_TIME
	if flames.visible:
		var phase := flame_age / FLAME_TIME
		flame_material.set_shader_parameter("progress", phase)
		flame_light.light_energy = 3.6 * pow(1.0 - phase, 1.7)
		flame_age += delta
	wave.visible = burst_age < BURST_TIME
	if wave.visible:
		wave_material.set_shader_parameter("progress", burst_age / BURST_TIME)
		burst_age += delta

func clear() -> void:
	aura.hide()
	thrust_age = THRUST_WAKE_TIME
	thrust_wake.hide()
	burst_age = BURST_TIME
	warning.hide()
	wave.hide()
	flame_age = FLAME_TIME
	flames.hide()
	eruption.hide()
	eruption.emitting = false
