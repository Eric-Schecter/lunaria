extends CharacterBody3D

const LunariaMotion = preload("res://lunaria_motion.gd")

var model := LunariaMotion.new()
var upright_salute := true
var victory_clip: StringName = &"Sword_Regular_A_Rec"
var celebrating := false
var celebration_time := 0.0
var weapon: Node3D
var use_capture := false
var use_ual := false
var lock_training_feet := true
const RUN_PLANT_TIME := 0.16
var run_cut := false
var run_plant_remaining := 0.0
var run_support := "Left"
var run_anchor := Vector3.ZERO
var last_step_side := ""
signal footstep(right: bool)
var last_run_input := Vector3.ZERO
var turn_stride := 0.0
var use_ual1 := false
var ual1_speed := false
var ual1_weight := 0.0
var ual1_cycle := 0.0
var ual1_jogging := false
var bake_live_ual1 := false
var bake_ual1_sprint := false
var use_sprint := false
var compare_previous_jog := false
var fit_knockdown_boots := true
var gait_clip: StringName
var gait_blend_time := 0.12
var gait_transition: Array[Quaternion] = []
var gait_hip := Vector3.ZERO
const WALK_SPEED := 2.10
const JOG_SPEED := 4.40
const SPRINT_SPEED := 5.60
const SPRINT_CYCLE_METERS := 3.65
const WALK_CYCLE_METERS := 1.55
const JOG_CYCLE_METERS := 2.60
var preview_clip: StringName
var preview_time := 0.0
var shield_grip: Basis
var weapon_grip: Basis
var shield: Node3D
var visual := Node3D.new()
var joints: Dictionary
var bind: Dictionary
var phase := 0.0
var attack_time := -1.0
var combo := 0
# Boundaries between the four authored contact windows in Sword_Regular_Combo.
const CUT_ENDS := [0.53, 0.95, 1.38, 1.96]
const FOLLOWUP_BUFFER := 0.35
const FIRST_CUT_GRACE := 0.20
var first_cut_grace := 0.0
var resumed_second_cut := false
var keyed_combo := false
var queued := false
var guarded := false
const STAR_DRIVE_END := 0.115
const STAR_CONTACT := Vector2(0.065, 0.19)
var star_thrust := false
var star_direction := Vector3.ZERO
const DODGE_INVULNERABLE_TIME := 0.32
var star_evade_remaining := 0.0
var star_travel := 0.0

func start_star_thrust(offset: Vector3) -> void:
	star_evade_remaining = maxf(0.0, DODGE_INVULNERABLE_TIME - roll_time) if roll_time >= 0 else 0.0
	roll_time = -1.0
	star_thrust = true
	star_direction = offset.slide(Vector3.UP).normalized()
	star_travel = clampf(offset.length() - 0.98, 0.0, 1.65)
	facing = atan2(-star_direction.x, -star_direction.z)
	begin_attack()

var arc_charge_pose := -1.0
var arc_release_pose := -1.0
var moon_counter := false
var counter_direction := Vector3.ZERO
var counter_travel := 0.0
const COUNTER_START := 1.34
const COUNTER_END := 2.05

func start_moon_counter(offset: Vector3) -> void:
	moon_counter = true
	counter_direction = offset.slide(Vector3.UP).normalized()
	counter_travel = clampf(offset.length() - 0.98, 0.0, 0.52)
	facing = atan2(-counter_direction.x, -counter_direction.z)
	begin_attack()
	attack_time = COUNTER_START

var combat_ready := false
var ready_weight := 0.0
var ready_phase := 0.0
var guard_weight := 0.0
var guard_time := 0.0
var guard_impact := 0.0
const BODY_RADIUS := 0.42
const KNOCKDOWN_FALL := 0.84
const KNOCKDOWN_END := 1.98
var thrust_knockdown := false
var hurt_time := -1.0
var hurt_origin := Vector3.ZERO
var hurt_direction := Vector3.ZERO
var hurt_distance := 0.0
const HURT_DURATION := 0.55
var sidestep_clip: StringName
var roll_time := -1.0
var dodge_origin := Vector3.ZERO
var roll_direction := Vector3.ZERO
const ARENA_LIMIT := 9.4
var dodge_progress := 0.0
const ROLL_DURATION := 0.36
const SIDESTEP_LENGTH := 2.55
const ROLL_LANDING_TIME := 0.24
var running := false
var mode := "Idle"
var target_lock := false
var directional_step := Vector3.ZERO
var directional_cycle := 0.0
var direction_brake := 0.0
var brake_contact := 0.0
const DIRECTION_BRAKE := 0.125
const DIRECTION_TRANSFER := 0.045
var support_transfer := 0.0
var movement := Vector3.ZERO
var facing := 0.0
var contact_sent := false
signal contact(attack_index: int)
signal roll_sound(landing: bool)

const DURATIONS := [0.64, 0.68, 0.88]
const CONTACTS := [0.26, 0.28, 0.35]

func _ready() -> void:
	add_child(visual)
	var pelvis := joint("pelvis", visual, Vector3(0, 1.01, 0))
	var torso := joint("torso", pelvis, Vector3(0, 0.12, 0))
	joint("head", torso, Vector3(0, 0.56, 0))
	for side in [-1, 1]:
		var suffix := "l" if side < 0 else "r"
		var arm := joint("arm_" + suffix, torso, Vector3(side * 0.34, 0.40, 0))
		var elbow := joint("elbow_" + suffix, arm, Vector3(0, -0.33, 0))
		joint("hand_" + suffix, elbow, Vector3(0, -0.28, 0))
		var thigh := joint("leg_" + suffix, pelvis, Vector3(side * 0.16, -0.07, 0))
		var knee := joint("knee_" + suffix, thigh, Vector3(0, -0.44, 0))
		joint("ankle_" + suffix, knee, Vector3(0, -0.39, 0))
	var sword := joint("sword", joints.hand_r, Vector3(0, 0, -0.06))
	sword.rotation.x = -PI / 2
	sword.add_child(preload("res://assets/lunaria_moonblade.glb").instantiate())
	shield = preload("res://assets/lunaria_starshield.glb").instantiate()
	joints.elbow_l.add_child(shield)
	shield.top_level = true
	weapon = sword
	weapon.top_level = true
	model.reference_hip = bind.pelvis.y
	visual.add_child(model)
	model.drive(joints)
	shield_grip = model.hand_basis("LeftForeArm").inverse() * (joints.elbow_l as Node3D).global_basis
	weapon_grip = model.hand_basis("RightHand").inverse() * Basis.from_euler(Vector3(0.85, 0, -0.22)) * Basis(Vector3.BACK, PI)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = BODY_RADIUS
	collision.shape = capsule
	collision.position.y = 0.90
	add_child(collision)

func joint(label: String, parent: Node3D, offset: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = offset
	parent.add_child(node)
	joints[label] = node
	bind[label] = offset
	return node

func part(parent: Node3D, size: Vector3, offset: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.27
	material.roughness = 0.48
	box.material = material
	instance.name = "Armor"
	instance.mesh = box
	instance.position = offset
	parent.add_child(instance)
	return instance

func request_attack(keyed := false) -> void:
	if star_thrust or moon_counter or roll_time >= 0.0 or hurt_time >= 0.0:
		return
	if attack_time < 0:
		var resume := keyed and use_ual and first_cut_grace > 0.0
		begin_attack()
		keyed_combo = keyed and use_ual
		combo = 1 if resume else 0
		if resume:
			resumed_second_cut = true
			attack_time = CUT_ENDS[0]
	elif keyed_combo and keyed and combo < CUT_ENDS.size() - 1:
		if attack_time >= float(CUT_ENDS[combo]) - FOLLOWUP_BUFFER:
			queued = true
	elif not use_capture and not use_ual and attack_time >= CONTACTS[combo] and combo < DURATIONS.size() - 1:
		queued = true

func begin_attack() -> void:
	first_cut_grace = 0.0
	resumed_second_cut = false
	keyed_combo = false
	attack_time = 0
	queued = false
	contact_sent = false

func request_dodge(direction: Vector3, reference_yaw: float) -> bool:
	if roll_time >= 0 or hurt_time >= 0.0 or attack_time >= 0 or not preview_clip.is_empty():
		return false
	direction_brake = 0.0
	support_transfer = 0.0
	first_cut_grace = 0.0
	dodge_origin = global_position
	dodge_progress = 0.0
	roll_direction = direction.normalized() if direction.length_squared() > 0.01 else -visual.global_basis.z
	var local_step := roll_direction.rotated(Vector3.UP, -reference_yaw)
	facing = reference_yaw
	if absf(local_step.x) > absf(local_step.z):
		sidestep_clip = &"Dodge_Left" if local_step.x < 0 else &"Dodge_Right"
	else:
		sidestep_clip = &"Dodge_Forward" if local_step.z < 0 else &"Dodge_Backward"
	directional_step = Vector3.ZERO
	roll_time = 0.0
	roll_sound.emit(false)
	model.training_anchors.clear()
	return true

func dodge_invulnerable() -> bool:
	return (roll_time >= 0.0 and roll_time <= DODGE_INVULNERABLE_TIME) or (star_thrust and attack_time < star_evade_remaining)

func react_to_block() -> void:
	guard_impact = 1.0

func react_to_hit(away: Vector3, damage: int, knockdown := false) -> void:
	# Further damage still resolves in the arena while the recovery pose finishes.
	if thrust_knockdown and hurt_time >= 0.0 and not knockdown:
		return
	thrust_knockdown = knockdown
	first_cut_grace = 0.0
	moon_counter = false
	star_thrust = false
	direction_brake = 0.0
	support_transfer = 0.0
	attack_time = -1.0
	roll_time = -1.0
	guard_weight = 0.0
	guard_impact = 0.0
	hurt_time = 0.0
	hurt_origin = global_position
	hurt_direction = Vector3(away.x, 0.0, away.z).normalized()
	hurt_distance = 0.68 if knockdown else minf(0.32, 0.012 * damage)
	model.training_anchors.clear()

func roll_distance(progress: float) -> float:
	return progress * (1.55 - 0.55 * progress)

func update_run_support(delta: float) -> void:
	var free_run := running and use_ual1 and lock_training_feet and not target_lock and not guarded and attack_time < 0 and hurt_time < 0 and roll_time < 0 and preview_clip.is_empty() and arc_charge_pose < 0 and arc_release_pose < 0
	if not free_run:
		run_plant_remaining = 0.0
		last_run_input = Vector3.ZERO
		return
	run_plant_remaining = move_toward(run_plant_remaining, 0.0, delta)
	var turning := not last_run_input.is_zero_approx() and last_run_input.dot(movement) < 0.74
	var starting := last_run_input.is_zero_approx() and not movement.is_zero_approx()
	if (turning and velocity.length() > 1.4) or starting:
		run_cut = turning and not movement.is_zero_approx()
		run_support = "Left" if model.foot_clearance("Left") <= model.foot_clearance("Right") else "Right"
		var foot := model.skeleton.get_bone_global_pose(model.bones[run_support + "Foot"])
		foot.origin.y -= model.boot_clearance(run_support)
		run_anchor = model.skeleton.to_global(foot.origin)
		run_plant_remaining = RUN_PLANT_TIME
	last_run_input = movement

func step(delta: float) -> void:
	first_cut_grace = move_toward(first_cut_grace, 0.0, delta)
	update_run_support(delta)
	if arc_release_pose >= 0.0:
		arc_release_pose += delta
		if arc_release_pose >= 0.42:
			arc_release_pose = -1.0
	if hurt_time >= 0.0:
		var old_distance := smoothstep(0.0, 0.26, hurt_time)
		var duration := KNOCKDOWN_END if thrust_knockdown else HURT_DURATION
		hurt_time = minf(hurt_time + delta, duration)
		var new_distance := smoothstep(0.0, 0.26, hurt_time)
		velocity = hurt_direction * hurt_distance * (new_distance - old_distance) / delta
		move_and_slide()
		animate(delta, 0.0)
		if hurt_time >= duration:
			thrust_knockdown = false
			hurt_time = -1.0
			velocity = Vector3.ZERO
		return
	if roll_time >= 0.0:
		var previous := roll_time
		roll_time = minf(roll_time + delta, ROLL_DURATION)
		var requested := SIDESTEP_LENGTH * (roll_distance(roll_time / ROLL_DURATION) - dodge_progress)
		var distance := requested
		for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			var component: float = roll_direction[axis]
			if absf(component) > 0.0001:
				var edge := signf(component) * ARENA_LIMIT
				distance = minf(distance, maxf(0.0, (edge - global_position[axis]) / component))
		var step_origin := global_position
		var collision := move_and_collide(roll_direction * distance)
		var lateral_dodge := sidestep_clip == &"Dodge_Left" or sidestep_clip == &"Dodge_Right"
		if collision and lateral_dodge and collision.get_collider() is StaticBody3D:
			var normal := collision.get_normal()
			var tangent := roll_direction.slide(normal).slide(Vector3.UP)
			# At a shallow wall contact, spend the remaining step along the open side.
			if absf(normal.y) < 0.15 and tangent.length() > 0.82:
				roll_direction = tangent.normalized()
				var remaining := collision.get_remainder().length()
				collision = move_and_collide(roll_direction * remaining) if remaining > 0.00001 else null
		var blocked := collision != null or distance < requested - 0.00001
		dodge_progress = minf(1.0, dodge_progress + global_position.distance_to(step_origin) / SIDESTEP_LENGTH)
		visual.rotation.y = lerp_angle(visual.rotation.y, facing, 1.0 - exp(-delta * 20.0))
		var finished := blocked or dodge_progress >= 0.99999 or roll_time >= ROLL_DURATION
		if previous < ROLL_LANDING_TIME and (finished or roll_time >= ROLL_LANDING_TIME):
			roll_sound.emit(true)
		if finished:
			roll_time = -1.0
			velocity = Vector3.ZERO if blocked else movement * 1.10
			if target_lock and absf(movement.rotated(Vector3.UP, -facing).x) > 0.55 and not blocked:
				directional_step = velocity.rotated(Vector3.UP, -facing)
				var model_direction := model.skeleton.global_basis.orthonormalized().inverse() * movement
				directional_cycle = model.plant_roll_exit(model_direction)
		else:
			velocity = roll_direction * distance / delta
		animate(delta, 0.0)
		return
	if attack_time >= 0:
		attack_time += delta
		var contact_time: float = model.CAPTURE_CONTACT if use_capture or use_ual else CONTACTS[combo]
		var duration: float = model.UAL_DURATION if use_ual else (model.CAPTURE_DURATION if use_capture else DURATIONS[combo])
		if keyed_combo:
			duration = CUT_ENDS[combo]
		if moon_counter:
			duration = COUNTER_END
		elif star_thrust:
			duration = 0.46
		if not moon_counter and not star_thrust and not use_ual and attack_time >= contact_time and not contact_sent:
			contact_sent = true
			contact.emit(combo)
		if attack_time >= duration:
			star_thrust = false
			moon_counter = false
			if keyed_combo and queued:
				combo += 1
				queued = false
			elif queued:
				combo += 1
				begin_attack()
			else:
				if keyed_combo and combo == 0:
					first_cut_grace = FIRST_CUT_GRACE
				attack_time = -1
	var speed := 5.4 if running else 3.1
	if ual1_speed and attack_time < 0:
		speed = (SPRINT_SPEED if use_sprint else JOG_SPEED) if running else WALK_SPEED
	if attack_time >= 0:
		speed *= 0.24
	elif guarded:
		speed *= 0.40
	var local_input := movement.rotated(Vector3.UP, -facing)
	var directional_input := target_lock and (absf(local_input.x) > 0.35 or local_input.z > 0.28)
	if directional_input and attack_time < 0:
		speed = minf(speed, 1.45 if local_input.z > 0.55 else 1.75)
	var previous_step := directional_step
	var opposing := (directional_input and previous_step.length_squared() > 0.04
		and local_input.dot(previous_step.normalized()) < -0.50)
	if opposing and direction_brake <= 0.0:
		direction_brake = DIRECTION_BRAKE
		brake_contact = (floorf(directional_cycle * 2.0) + 1.0) * 0.5
	if not directional_input or attack_time >= 0.0:
		direction_brake = 0.0
	var braking := direction_brake > 0.0
	var desired := Vector3.ZERO if braking else movement * speed
	var acceleration := 44.0 if braking else lerpf(23.0, 20.0, support_transfer)
	var planting := run_plant_remaining > 0.0
	var push := 1.0 - run_plant_remaining / RUN_PLANT_TIME
	if planting:
		var drive := smoothstep(0.20, 0.88, push)
		acceleration = 38.0
		if run_cut:
			drive = smoothstep(0.10, 0.62, push)
			acceleration = lerpf(42.0, 70.0, drive)
		desired *= lerpf(0.18, 1.0, drive)
	var planar := Vector3(velocity.x, 0, velocity.z).move_toward(desired, delta * acceleration)
	if moon_counter:
		var stride := smoothstep(COUNTER_START, 1.56, attack_time) - smoothstep(COUNTER_START, 1.56, attack_time - delta)
		planar = counter_direction * counter_travel * stride / delta
	if star_thrust:
		var stride := smoothstep(0.0, STAR_DRIVE_END, attack_time) - smoothstep(0.0, STAR_DRIVE_END, attack_time - delta)
		planar = star_direction * star_travel * stride / delta
	velocity = Vector3(planar.x, 0, planar.z)
	move_and_slide()
	var turn := absf(angle_difference(visual.rotation.y, facing))
	var turn_end := 0.62 if run_cut else 0.85
	var turn_rate := lerpf(3.0, 22.0, smoothstep(0.15, turn_end, push)) if planting else 14.0
	visual.rotation.y = lerp_angle(visual.rotation.y, facing, 1.0 - exp(-delta * turn_rate))
	var amount := clampf(planar.length() / speed, 0, 1)
	if lock_training_feet and preview_clip.is_empty() and attack_time < 0:
		var stride_length := 2.25 if running else 1.55
		turn_stride = lerpf(turn_stride, smoothstep(0.07, 0.60, turn) * 0.58, 1.0 - exp(-delta * 14))
		phase += delta * (TAU * planar.length() / stride_length + turn_stride * 5.5)
	else:
		turn_stride = 0.0
		phase += delta * (10.8 if running else 7.6) * amount
	var wants_ual1 := use_ual1 and preview_clip.is_empty() and attack_time < 0 and not guarded
	ual1_weight = 1.0 if wants_ual1 and amount > 0.08 else 0.0
	ual1_jogging = running and (not use_sprint or planar.length() >= 3.1)
	var cycle_meters := WALK_CYCLE_METERS
	if ual1_jogging:
		cycle_meters = SPRINT_CYCLE_METERS if use_sprint else JOG_CYCLE_METERS
	ual1_cycle = fposmod(ual1_cycle + planar.length() * delta / cycle_meters, 1.0)
	var actual_planar := get_real_velocity().slide(Vector3.UP)
	var local_velocity := actual_planar.rotated(Vector3.UP, -facing)
	var coasting := movement.is_zero_approx() and not directional_step.is_zero_approx()
	var needs_directional_step := target_lock and attack_time < 0.0 and local_velocity.length() > 0.14 and (directional_input or coasting)
	if not braking and needs_directional_step != (not directional_step.is_zero_approx()):
		model.training_anchors.clear()
		if needs_directional_step:
			directional_cycle = 0.0
	if braking:
		var landing := maxf(direction_brake - DIRECTION_TRANSFER, delta)
		directional_cycle = lerpf(directional_cycle, brake_contact - 0.012, clampf(delta / landing, 0.0, 1.0))
		direction_brake = move_toward(direction_brake, 0.0, delta)
		support_transfer = 1.0 - smoothstep(0.0, DIRECTION_TRANSFER, direction_brake)
		if direction_brake <= 0.0:
			# Keep the next support foot planted while the new step starts.
			directional_step = local_input * 0.18
			directional_cycle = fposmod(brake_contact, 1.0)
	else:
		support_transfer = move_toward(support_transfer, 0.0, delta * 6.0)
		directional_step = local_velocity if needs_directional_step else Vector3.ZERO
		directional_cycle = fposmod(directional_cycle + directional_step.length() * delta / 0.86, 1.0)
	animate(delta, amount)
	if running and wants_ual1 and not needs_directional_step and actual_planar.length() > 1.5:
		var difference := model.foot_clearance("Left") - model.foot_clearance("Right")
		if absf(difference) > 0.025:
			var side := "Right" if difference > 0 else "Left"
			if side != last_step_side:
				last_step_side = side
				footstep.emit(side == "Right")
	else:
		last_step_side = ""

func animate(delta: float, amount: float) -> void:
	var pose_clip := preview_clip
	var pose_time := preview_time
	var falling := thrust_knockdown and hurt_time >= 0.0
	if falling:
		pose_clip = &"Hit_Knockback" if hurt_time < KNOCKDOWN_FALL else &"LayToIdle"
		var clip_length := model.ual_player.get_animation(pose_clip).length - 0.001
		pose_time = minf(hurt_time, clip_length) if hurt_time < KNOCKDOWN_FALL else clip_length * inverse_lerp(KNOCKDOWN_FALL, KNOCKDOWN_END, hurt_time)
	var stride_weight := maxf(amount, turn_stride)
	var stride := sin(phase) * stride_weight
	var pace := 0.79 if running else 0.46
	var pose := {
		"pelvis": Vector3(0, stride * 0.12, -stride * 0.035),
		"torso": Vector3(-amount * (0.22 if running else 0.09), -stride * 0.16, stride * 0.05),
		"head": Vector3(amount * 0.07, stride * 0.06, 0),
		"leg_l": Vector3(stride * pace, 0, 0),
		"leg_r": Vector3(-stride * pace, 0, 0),
		"knee_l": Vector3(maxf(stride, 0) * 0.83, 0, 0),
		"knee_r": Vector3(maxf(-stride, 0) * 0.83, 0, 0),
		"arm_l": Vector3(-stride * 0.46 - 0.12, 0, -0.17),
		"arm_r": Vector3(stride * 0.33 - 0.23, 0, 0.20),
		"elbow_l": Vector3(-0.37, 0, 0),
		"elbow_r": Vector3(-0.40, 0, 0),
		"hand_r": Vector3.ZERO
	}
	var bob := absf(sin(phase)) * amount * 0.055 + sin(float(Time.get_ticks_msec()) * 0.003) * 0.012
	var blend_speed := 16.0
	mode = ("Sprint" if use_sprint and use_ual1 else "Run") if running and amount > 0.07 else ("Walk" if amount > 0.07 else "Idle")
	var raising_guard := hurt_time < 0.0 and guarded and attack_time < 0 and roll_time < 0 and pose_clip.is_empty()
	guard_weight = move_toward(guard_weight, 1.0 if raising_guard else 0.0, delta / 0.15)
	guard_impact = move_toward(guard_impact, 0.0, delta / 0.24)
	guard_time = guard_time + delta if raising_guard else 0.0
	if raising_guard:
		mode = "Guard"
	if guard_weight > 0.0:
		var brace := smoothstep(0.0, 1.0, guard_weight)
		pose.torso.x = lerpf(pose.torso.x, -0.15 + guard_impact * 0.25, brace)
		bob -= (0.055 + guard_impact * 0.035) * brace
	var ready_target := (1.0 - smoothstep(0.03, 0.25, amount)) if combat_ready and pose_clip.is_empty() else 0.0
	ready_weight = move_toward(ready_weight, ready_target, delta * 8.0)
	ready_phase = fposmod(ready_phase + delta * 2.9, TAU)
	var breath := sin(ready_phase)
	if ready_weight > 0.0:
		pose.pelvis = pose.pelvis.lerp(Vector3(0, -0.18, -0.045), ready_weight)
		pose.torso = pose.torso.lerp(Vector3(-0.12 + breath * 0.016, -0.24, 0.07), ready_weight)
		pose.head = pose.head.lerp(Vector3(0.05, 0.24, -0.04), ready_weight)
		pose.leg_l = pose.leg_l.lerp(Vector3(0.31, -0.10, -0.11), ready_weight)
		pose.leg_r = pose.leg_r.lerp(Vector3(-0.11, 0.11, 0.12), ready_weight)
		pose.knee_l = pose.knee_l.lerp(Vector3(0.38, 0, 0), ready_weight)
		pose.knee_r = pose.knee_r.lerp(Vector3(0.26, 0, 0), ready_weight)
		bob += (-0.075 + breath * 0.008) * ready_weight
		if not raising_guard and attack_time < 0 and roll_time < 0.0 and amount < 0.07:
			mode = "Sword Ready"
	if hurt_time >= 0.0:
		var recoil := smoothstep(0.0, 0.075, hurt_time) * (1.0 - smoothstep(0.16, 0.51, hurt_time))
		pose.torso += Vector3(0.43, 0.28, -0.20) * recoil
		pose.head += Vector3(0.20, -0.20, 0.12) * recoil
		pose.arm_l += Vector3(0.22, -0.18, -0.25) * recoil
		pose.arm_r += Vector3(0.40, 0.30, 0.34) * recoil
		pose.knee_l.x += recoil * 0.22
		pose.knee_r.x += recoil * 0.32
		bob -= recoil * 0.09
		blend_speed = 37.0
		mode = "Staggered"
	if attack_time >= 0 and not use_capture and not use_ual:
		mode = "Combo %s / 3" % (combo + 1)
		var hit: float = CONTACTS[combo]
		var wind := sin(clampf(attack_time / hit, 0, 1) * PI)
		var slash := smoothstep(hit - 0.09, hit + 0.04, attack_time) * (1.0 - smoothstep(hit + 0.10, DURATIONS[combo], attack_time))
		var side := -1.0 if combo == 1 else 1.0
		pose.torso = Vector3(-slash * 0.24, side * (wind * -0.63 + slash * 0.67), slash * side * 0.12)
		pose.pelvis = Vector3(0, pose.torso.y * 0.32, 0)
		pose.arm_r = Vector3(-0.55 - (1.68 if combo == 2 else 0.93) * wind - 1.02 * slash, -side * (wind * 0.63 - slash * 0.93), wind * 0.74 + slash * (0.23 if combo == 2 else -side * 0.58))
		pose.elbow_r = Vector3(-0.36 - wind * 1.22 + slash * 0.27, 0, 0)
		pose.hand_r = Vector3(-wind * 0.48 + slash * 0.40, slash * 0.35 * side, 0)
		pose.arm_l = Vector3(-0.42 - slash * 0.30, 0, -0.34)
		bob -= slash * 0.055
		blend_speed = 35.0
	# Positive arm pitch raises the hands forward in the arena's -Z convention.
	for key in ["arm_l", "arm_r", "elbow_l", "elbow_r", "hand_r", "knee_l", "knee_r"]:
		var angles: Vector3 = pose[key]
		angles.x = -angles.x
		pose[key] = angles
	var weight := 1.0 - exp(-delta * blend_speed)
	for key in pose:
		var node: Node3D = joints[key]
		node.rotation = node.rotation.lerp(pose[key], weight)
	var base: Vector3 = bind.pelvis
	joints.pelvis.position.y = lerpf(joints.pelvis.position.y, base.y + bob, weight)

	var directional_gait := (target_lock and not directional_step.is_zero_approx() and hurt_time < 0.0
		and attack_time < 0.0 and roll_time < 0.0 and pose_clip.is_empty())
	var ual1_active := not directional_gait and use_ual1 and pose_clip.is_empty() and attack_time < 0 and not guarded and roll_time < 0.0 and ual1_weight > 0.001
	var next_gait: StringName = &""
	if ual1_active:
		next_gait = &"T35_UAL_Walk"
		if ual1_jogging:
			next_gait = &"T35_UAL_JogRaw" if compare_previous_jog else &"T35_UAL_Jog"
			if use_sprint:
				next_gait = &"T35_UAL_Sprint"
	if next_gait != gait_clip and not bake_live_ual1:
		gait_blend_time = 0.0
		gait_transition.clear()
		for i in model.skeleton.get_bone_count():
			gait_transition.append(model.skeleton.get_bone_pose_rotation(i))
		gait_hip = model.skeleton.get_bone_pose_position(model.bones.Hips)
		gait_clip = next_gait

	model.drive(joints)
	if ual1_active:
		if bake_live_ual1:
			model.locomotion_pose(ual1_cycle, ual1_jogging, 1.0, bake_ual1_sprint)
		else:
			model.baked_locomotion_pose(ual1_cycle, gait_clip)
	if gait_blend_time < 0.12 and not bake_live_ual1 and attack_time < 0 and pose_clip.is_empty():
		gait_blend_time += delta
		var blend := smoothstep(0.0, 0.12, gait_blend_time)
		for i in gait_transition.size():
			var destination := model.skeleton.get_bone_pose_rotation(i)
			model.skeleton.set_bone_pose_rotation(i, gait_transition[i].slerp(destination, blend))
		var destination := model.skeleton.get_bone_pose_position(model.bones.Hips)
		model.skeleton.set_bone_pose_position(model.bones.Hips, gait_hip.lerp(destination, blend))
	var ready_arms := ready_weight * (1.0 - guard_weight)
	if hurt_time >= 0.0:
		ready_arms *= 1.0 - smoothstep(0.0, 0.08, hurt_time) * (1.0 - smoothstep(0.26, HURT_DURATION, hurt_time))
	if ready_arms > 0.0 and not ual1_active and pose_clip.is_empty():
		model.combat_ready_pose(breath, ready_arms)
	var captured := use_capture and not moon_counter and not star_thrust and attack_time >= 0
	var knocked_down := String(pose_clip).begins_with("Hit_Knockback")
	shield.visible = falling or knocked_down or (not use_capture and (pose_clip.is_empty() or String(pose_clip).contains("Shield")))
	weapon.visible = falling or knocked_down or pose_clip.is_empty() or String(pose_clip).begins_with("Sword_")
	var sword_basis := (joints.hand_r as Node3D).global_basis * Basis(Vector3.RIGHT, -PI / 2)
	if ready_arms > 0.0 and not ual1_active and pose_clip.is_empty():
		var edge := visual.global_basis * Vector3(0.22, 0.47, -0.86).normalized()
		var crossguard := visual.global_basis.x.slide(edge).normalized()
		var ready_basis := Basis(crossguard, edge, crossguard.cross(edge))
		sword_basis = sword_basis.slerp(ready_basis, ready_arms)
	var capture_weight := 0.0
	if captured:
		mode = "Mocap Sword Swing"
		capture_weight = model.capture_pose(attack_time)
		var desired_basis := model.hand_basis("RightHand") * weapon_grip
		sword_basis = sword_basis.slerp(desired_basis, capture_weight)
	
	if not pose_clip.is_empty() or ((use_ual or moon_counter) and attack_time >= 0):
		var ual_weight: float
		if pose_clip.is_empty():
			mode = "UAL2 Combo"
			var cut_weight := -1.0
			if keyed_combo:
				var start: float = CUT_ENDS[0] if resumed_second_cut else 0.0
				cut_weight = smoothstep(start, start + 0.08, attack_time)
				if not queued:
					var end: float = CUT_ENDS[combo]
					cut_weight *= 1.0 - smoothstep(end - 0.10, end, attack_time)
			ual_weight = model.ual_pose(attack_time, &"Sword_Regular_Combo", false, cut_weight)
		else:
			mode = ("Knocked Down" if hurt_time < KNOCKDOWN_FALL else "Getting Up") if falling else "Animation Preview"
			var salute := celebrating and victory_clip == &"Sword_Regular_A_Rec"
			ual_weight = model.ual_pose(pose_time, pose_clip, true, -1.0, salute)
			if pose_clip == model.CLIMB_CLIP:
				model.fit_climb(pose_time)
		var palm_basis := model.ual_weapon_basis()
		sword_basis = sword_basis.slerp(palm_basis, ual_weight)
	var stance_feet := ready_weight * (1.0 - smoothstep(0.015, 0.10, amount))
	if hurt_time >= 0.0 and not falling:
		var plant := 1.0 - smoothstep(0.30, HURT_DURATION, hurt_time)
		var reach := smoothstep(0.07, 0.24, hurt_time)
		var front_shift := (hurt_origin - global_position) * plant
		var rear_shift := front_shift.lerp(hurt_direction * 0.12 * plant, reach)
		rear_shift.y += 0.14 * sin(PI * reach)
		model.fit_combat_stance(1.0, front_shift, rear_shift)
	elif directional_gait:
		var world_direction := directional_step.normalized().rotated(Vector3.UP, facing)
		var model_direction := model.skeleton.global_basis.orthonormalized().inverse() * world_direction
		if support_transfer > 0.0:
			var support := "Right" if posmod(roundi(brake_contact * 2.0), 2) == 0 else "Left"
			model.shift_over_support(support, support_transfer)
		model.fit_training_feet(phase, stride_weight, false, model_direction, directional_cycle)
		mode = "Locked Strafe" if absf(directional_step.x) > absf(directional_step.z) else "Locked Backstep"
	elif stance_feet > 0.0 and attack_time < 0.0 and not ual1_active and pose_clip.is_empty():
		model.training_anchors.clear()
		model.fit_combat_stance(stance_feet)
	elif lock_training_feet and pose_clip.is_empty() and not ual1_active and roll_time < 0.0:
		model.fit_training_feet(phase, stride_weight, attack_time >= 0)
	else:
		model.training_anchors.clear()
	if run_plant_remaining > 0.0:
		var plant_weight := smoothstep(0.0, RUN_PLANT_TIME * 0.45, run_plant_remaining)
		var anchor := model.skeleton.to_local(run_anchor)
		var foot := run_support + "Foot"
		var boot_pose := model.skeleton.get_bone_global_pose(model.bones[foot])
		var reach := anchor - boot_pose.origin
		var shin := model.skeleton.get_bone_rest(model.bones[foot]).origin.length()
		# Release before the planted boot is dragged across the turning leg.
		plant_weight *= 1.0 - smoothstep(shin * 0.22, shin * 0.58, reach.length())
		model.fit_limb(run_support + "UpLeg", run_support + "Leg", foot, anchor, plant_weight)
		model.set_global_bone_basis(model.bones[foot], boot_pose.basis.orthonormalized(), 1.0)
	if model.adjust_contacts:
		if use_ual and attack_time >= 0:
			model.fit_combo_support(attack_time)
		elif pose_clip == &"Sword_Regular_Combo":
			model.fit_combo_support(pose_time)
		if fit_knockdown_boots and String(pose_clip).begins_with("Hit_Knockback"):
			model.fit_knockdown_boots(pose_time)
		if pose_clip == &"LayToIdle" or String(pose_clip).begins_with("Slide"):
			model.fit_low_pose_boots(pose_clip, pose_time)
	if ready_arms > 0.0 and roll_time < 0.0 and attack_time < 0 and not ual1_active and pose_clip.is_empty():
		var raised_wrist := model.hand_position("LeftHand") + Vector3.UP * 0.14
		model.grip_with_left_hand(raised_wrist, ready_arms)
	if guard_weight > 0.0 and roll_time < 0.0 and attack_time < 0 and pose_clip.is_empty():
		var brace := smoothstep(0.0, 1.0, guard_weight)
		model.guard_pose(guard_time, brace)
		model.grip_with_left_hand(visual.to_global(Vector3(-0.21, 1.28, -0.42 + guard_impact * 0.15)), brace)
	if roll_time >= 0.0:
		model.sidestep_pose(sidestep_clip, dodge_progress)
		mode = String(sidestep_clip)
	if arc_charge_pose >= 0.0 or arc_release_pose >= 0.0:
		var sample_time := 0.10 + minf(arc_charge_pose, 1.1) * 0.06 if arc_charge_pose >= 0.0 else 0.17 + arc_release_pose * 1.25
		model.ual_pose(sample_time, &"Sword_Regular_A", false, 1.0, true)
		sword_basis = model.ual_weapon_basis()
		var gather_weight := smoothstep(0.0, 0.18, arc_charge_pose) if arc_charge_pose >= 0.0 else 1.0 - smoothstep(0.0, 0.14, arc_release_pose)
		model.aim_weighted_arm_salute(gather_weight, 0.64)
		var axis := visual.global_basis * Vector3(0.72, 0.66, -0.24).normalized()
		var palm_forward := (model.hand_position("RightHand") - model.hand_position("RightForeArm")).slide(axis).normalized()
		sword_basis = sword_basis.slerp(Basis(axis.cross(palm_forward), axis, palm_forward), gather_weight)
	elif star_thrust:
		mode = "Star Step"
		var reach := smoothstep(0.0, 0.10, attack_time) * (1.0 - smoothstep(0.20, 0.45, attack_time))
		model.aim("RightArm", "RightForeArm", Vector3(-0.42, -0.60, 0.20).lerp(Vector3(-0.12, -0.17, 0.98), reach))
		model.aim("RightForeArm", "RightHand", Vector3(0.35, 0.35, 0.65).lerp(Vector3(0.20, 0.02, 0.98), reach))
		var edge := visual.global_basis * Vector3(-0.12, 0.035, -1.0).normalized()
		var guard_axis := visual.global_basis.x.slide(edge).normalized()
		sword_basis = Basis(guard_axis, edge, guard_axis.cross(edge))
	elif celebrating and victory_clip == &"Sword_Regular_A_Rec":
		var settle := smoothstep(0.26, 1.22, celebration_time)
		var bow := smoothstep(1.16, 1.67, celebration_time) - smoothstep(2.08, 2.77, celebration_time)
		var head: int = model.bones["Head"]
		var rotation := model.skeleton.get_bone_pose_rotation(head)
		model.skeleton.set_bone_pose_rotation(head, rotation * Quaternion(Vector3.RIGHT, 0.23 * bow))
		model.level_salute_head(smoothstep(0.0, 0.18, celebration_time))
		model.fit_combat_stance(1.0, Vector3.ZERO, Vector3.ZERO, 0.12)
		var lift := 0.0
		if upright_salute:
			lift = smoothstep(0.35, 1.10, celebration_time)
		model.aim_weighted_arm_salute(settle, lift)
		var blade_axis := Vector3(0.66, -0.64, -0.39).normalized().slerp(Vector3.UP, lift)
		var edge := visual.global_basis * blade_axis
		# Roll the hilt along with the forearm so the back of the hand follows the wrist.
		var forearm := model.hand_position("RightHand") - model.hand_position("RightForeArm")
		var palm_forward := forearm.slide(edge).normalized()
		var crossguard := edge.cross(palm_forward).normalized()
		sword_basis = sword_basis.slerp(Basis(crossguard, edge, palm_forward), settle)
		shield.show()
	elif celebrating:
		model.sample_celebration(victory_clip, celebration_time)
	if model.adjust_contacts and (not ual1_active or bake_live_ual1):
		model.fit_cape(1.0 / 60.0 if bake_live_ual1 else delta, clampf(velocity.length() / SPRINT_SPEED, 0, 1),
			roll_time >= 0.0 or model.uses_body_support(pose_clip))
	var lying_weight := smoothstep(0.16, 0.78, pose_time) if knocked_down else 0.0
	if lying_weight > 0.0:
		var along_body := (model.hand_position("Hips") - model.hand_position("Head")).slide(Vector3.UP)
		if along_body.length_squared() > 0.001:
			var edge := (along_body.normalized() + Vector3.UP * 0.025).normalized()
			var crossguard := Vector3.UP.cross(edge).normalized()
			sword_basis = sword_basis.slerp(Basis(crossguard, edge, crossguard.cross(edge)), lying_weight)
	if weapon.visible:
		var grip := model.grip_sword(sword_basis)
		if celebrating and upright_salute and victory_clip == &"Sword_Regular_A_Rec":
			var chest := visual.to_local(model.hand_position("Spine2"))
			var goal := visual.to_local(grip)
			goal.x = chest.x
			goal.z = chest.z - 0.30
			var wrist := model.hand_position("RightHand") + visual.to_global(goal) - grip
			var center_weight := smoothstep(0.35, 1.10, celebration_time)
			model.fit_limb("RightArm", "RightForeArm", "RightHand", model.skeleton.to_local(wrist), center_weight)
			grip = model.grip_sword(sword_basis)
		weapon.global_transform = Transform3D(sword_basis, grip)
	if captured:
		model.grip_with_left_hand(weapon.to_global(Vector3(0, -0.14, 0)), capture_weight)
	var rest_shield := (joints.elbow_l as Node3D).global_basis
	if knocked_down:
		rest_shield = model.hand_basis("LeftForeArm") * shield_grip
		var outward := (model.hand_position("LeftHand") - model.hand_position("Hips")).slide(Vector3.UP).normalized()
		if outward.length_squared() > 0.001:
			var flat := Basis(outward.cross(Vector3.DOWN), outward, Vector3.DOWN)
			rest_shield = rest_shield.slerp(flat, lying_weight)
	var raised_shield := visual.global_basis * Basis(Vector3.RIGHT, -0.10 - guard_impact * 0.36)
	var shield_weight := smoothstep(0.0, 1.0, guard_weight) if roll_time < 0.0 else 0.0
	shield.global_basis = rest_shield.slerp(raised_shield, shield_weight)
	shield.global_position = model.hand_position("LeftHand") + shield.global_basis * Vector3(0, lerpf(-0.09, 0.105, lying_weight), -0.06)
