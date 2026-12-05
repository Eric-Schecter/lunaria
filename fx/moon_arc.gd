extends Node3D

const FULL_CHARGE := 1.1
var frost_set := AudioStreamPlayer.new()
var charge := -1.0
var remaining := 0.0
var strength := 0.0
var hit_mark := MeshInstance3D.new()
var hit_material := ShaderMaterial.new()
var hit_age := 1.0
var hit_offset := Vector3.ZERO
const MARK_TIME := 0.36
var direction := Vector3.ZERO
var wave := MeshInstance3D.new()
var material := ShaderMaterial.new()
var spray_wings: Array[CPUParticles3D] = []
var impact_spray := CPUParticles3D.new()
var sparks := MultiMeshInstance3D.new()
var blade_light := OmniLight3D.new()
var charge_material := ShaderMaterial.new()
var charge_audio := AudioStreamPlayer.new()
var release_audio := AudioStreamPlayer.new()

func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	plane.subdivide_width = 24
	wave.mesh = plane
	material.shader = preload("res://fx/moon_arc.gdshader")
	wave.material_override = material
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wave)
	var cut := QuadMesh.new()
	cut.size = Vector2(2.15, 1.52)
	hit_material.shader = preload("res://fx/moon_hit.gdshader")
	hit_mark.mesh = cut
	hit_mark.material_override = hit_material
	hit_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hit_mark)
	hit_mark.hide()
	var shard := preload("res://fx/ice_shard.tres")
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.48, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color(1,1,1,0.74), Color.TRANSPARENT])
	for side in [-1, 1]:
		var spray := CPUParticles3D.new()
		spray.emitting = false
		spray.local_coords = false
		spray.mesh = shard
		spray.amount = 86
		spray.lifetime = 0.57
		spray.spread = 34.0
		spray.randomness = 0.76
		spray.lifetime_randomness = 0.34
		spray.gravity = Vector3.DOWN * 10.8
		spray.initial_velocity_min = 2.35
		spray.initial_velocity_max = 3.85
		spray.scale_amount_min = 0.55
		spray.scale_amount_max = 1.35
		spray.color_ramp = fade
		spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spray)
		spray_wings.append(spray)
	impact_spray.mesh = shard
	impact_spray.emitting = false
	impact_spray.one_shot = true
	impact_spray.explosiveness = 0.94
	impact_spray.local_coords = false
	impact_spray.amount = 38
	impact_spray.lifetime = 0.53
	impact_spray.spread = 71.0
	impact_spray.gravity = Vector3.DOWN * 10.0
	impact_spray.initial_velocity_min = 1.4
	impact_spray.initial_velocity_max = 4.6
	impact_spray.scale_amount_min = 0.48
	impact_spray.scale_amount_max = 1.65
	impact_spray.color_ramp = fade
	impact_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(impact_spray)
	sparks.multimesh = MultiMesh.new()
	sparks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	sparks.multimesh.mesh = shard
	sparks.multimesh.instance_count = 16
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	var shell := CylinderMesh.new()
	shell.height = 0.91
	shell.top_radius = 0.105
	shell.bottom_radius = 0.135
	shell.radial_segments = 32
	shell.rings = 12
	shell.cap_top = false
	shell.cap_bottom = false
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = shell
	ribbon.position.y = 0.56
	charge_material.shader = preload("res://fx/moon_arc_charge.gdshader")
	ribbon.material_override = charge_material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.add_child(ribbon)
	blade_light.light_color = Color("#8ed7ff")
	blade_light.omni_range = 2.5
	blade_light.position.y = 0.42
	sparks.add_child(blade_light)
	frost_set.stream = preload("res://fx/audio/moon_arc_frost_lock.wav")
	frost_set.volume_db = -5.5
	add_child(frost_set)
	add_child(charge_audio)
	add_child(release_audio)
	charge_audio.stream = preload("res://fx/audio/moon_arc_frost_draw.wav")
	release_audio.stream = preload("res://fx/audio/moon_arc_blade_pass.wav")
	charge_audio.volume_db = -7
	clear()

func begin() -> void:
	charge = 0.0
	sparks.show()
	charge_audio.play()

func cancel_charge() -> void:
	charge = -1.0
	sparks.hide()
	charge_audio.stop()

func clear() -> void:
	cancel_charge()
	remaining = 0.0
	for spray in spray_wings:
		spray.emitting = false
		spray.hide()
	wave.hide()
	release_audio.stop()
	frost_set.stop()

func gather(delta: float, sword: Node3D) -> void:
	var previous := charge
	charge += delta
	var power := minf(charge / FULL_CHARGE, 1.0)
	if previous < FULL_CHARGE and charge >= FULL_CHARGE:
		frost_set.play()
	sparks.global_transform = sword.global_transform
	charge_material.set_shader_parameter("power", power)
	charge_material.set_shader_parameter("age", charge)
	blade_light.light_energy = power * 0.12 + 0.18 * exp(-pow((charge - 1.16) * 11.0, 2))
	for i in sparks.multimesh.instance_count:
		var travel := fposmod(i * 0.38197 + charge * (0.85 + 0.028 * i), 1.0)
		var angle := i * 2.40 + travel * 2.6
		var radius := lerpf(0.37 + 0.08 * sin(i * 2.1), 0.045, travel)
		var point := Vector3(cos(angle) * radius, 0.13 + travel * (0.24 + power * 0.57), sin(angle) * radius)
		var size := (0.65 + 0.32 * sin(i * 3.0)) * smoothstep(0.0, 0.12, travel) * (1.0 - smoothstep(0.85, 1.0, travel))
		sparks.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(size, 0.001)), point))

func launch(origin: Vector3, heading: Vector3) -> void:
	strength = clampf(charge / FULL_CHARGE, 0.0, 1.0)
	cancel_charge()
	direction = heading.slide(Vector3.UP).normalized()
	remaining = lerpf(3.0, 8.0, strength)
	wave.position = origin + Vector3.UP * lerpf(0.54, 0.83, strength)
	wave.look_at(wave.global_position + direction)
	wave.scale = Vector3(0.65 + strength * 0.64 + smoothstep(0.45, 1.0, strength) * 1.12, 1, 0.87 + 0.35 * strength * strength)
	material.set_shader_parameter("strength", strength)
	wave.show()
	var lateral := direction.cross(Vector3.UP)
	for i in spray_wings.size():
		var spray := spray_wings[i]
		var outward := lateral * (-1.0 if i == 0 else 1.0)
		spray.direction = (outward + Vector3.UP * 1.85 - direction * 0.49).normalized()
		spray.global_position = origin + outward * wave.scale.x * 0.79 - direction * 0.24 + Vector3.UP * 0.12
		if strength >= 0.62:
			spray.show()
			spray.emitting = true
	release_audio.volume_db = lerpf(-5.5, -2.0, strength)
	release_audio.pitch_scale = lerpf(1.0, 0.93, strength)
	release_audio.play()

func mark_hit(contact: Vector3, target: Vector3, camera_basis: Basis) -> void:
	impact_spray.global_position = contact
	impact_spray.direction = (Vector3.UP - direction * 0.75).normalized()
	impact_spray.restart()
	impact_spray.emitting = true
	hit_offset = contact - target
	hit_age = 0.0
	hit_mark.global_transform = Transform3D(camera_basis.orthonormalized(), contact)
	hit_material.set_shader_parameter("age", 0.0)
	hit_mark.show()

func advance(delta: float, target: Vector3) -> bool:
	if hit_mark.visible:
		hit_age += delta
		hit_mark.global_position = target + hit_offset
		hit_material.set_shader_parameter("age", hit_age / MARK_TIME)
		hit_mark.visible = hit_age < MARK_TIME
	if remaining <= 0.0:
		return false
	var distance := minf(remaining, delta * lerpf(8.0, 12.0, strength))
	var offset := (target - wave.global_position).slide(Vector3.UP)
	var width := wave.scale.x
	var lateral := absf(offset.dot(direction.cross(Vector3.UP)))
	var normalized_x := clampf(lateral / width, 0.0, 1.0)
	var crest := (0.56 - 1.18 * normalized_x * normalized_x) * wave.scale.z
	var along := offset.dot(direction) - crest
	var hit := lateral <= width + 0.28 and along >= -0.32 and along <= distance + 0.32
	wave.position += direction * distance
	for spray in spray_wings:
		spray.position += direction * distance
	remaining -= distance
	if hit or remaining <= 0.0:
		remaining = 0.0
		for spray in spray_wings:
			spray.emitting = false
		wave.hide()
	return hit
