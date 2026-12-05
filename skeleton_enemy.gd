extends CharacterBody3D

const WARRIOR = preload("res://assets/kaykit/warrior.glb")
const AXE = preload("res://assets/kaykit/Skeleton_Axe.gltf")
const SWING := &"1H_Melee_Attack_Slice_Horizontal"
const SPIN := 3
const GRAVE_FIRE := 4
const GHOST_BOLT := 5
const THRUST := 6
const THRUST_DISTANCE := 2.85
const THRUST_REACH := 0.82
const THRUST_WIDTH := 1.42
const THRUST_END := 0.76
const JUMP_CHOP := 2
const JUMP_RADIUS := 2.65
const JUMP_APEX := 0.46
const JUMP_LANDING := 0.72
const ATTACKS := [SWING, &"1H_Melee_Attack_Chop", &"1H_Melee_Attack_Jump_Chop",
	&"2H_Melee_Attack_Spin", &"Spellcast_Raise", &"Spellcast_Shoot", &"1H_Melee_Attack_Stab"]
const MIN_CAST_DISTANCE := 3.5
const AREA_RADII := [2.45, 2.25]
const SPIN_RETURN := 1.22
const GUARD_SEQUENCE := [0, 1, 2, GRAVE_FIRE, 0, GHOST_BOLT, SPIN, 1, THRUST]
const RAGE_SEQUENCE := [SPIN, GRAVE_FIRE, GHOST_BOLT, THRUST, 1, 2]
const RELEASES := [0.18, 0.53, 0.65, 0.86, 1.10, 0.0, 0.58]
const WINDOWS := [Vector2(0.22, 0.70), Vector2(0.54, 0.78), Vector2(0.65, 0.91), Vector2(0.86, 1.42), Vector2(1.10, 1.38), Vector2(0.0, 0.17), Vector2(0.58, THRUST_END)]
const RECOVERY := [1.28, 1.46, 1.74, 2.40, 2.10, 0.87, 1.66]
const STAGGER_DISTANCE := [0.065, 0.085, 0.32, 0.035]
const BODY := AABB(Vector3(-0.41, 0.58, -0.24), Vector3(0.82, 1.02, 0.48))
const PLAYER_BODY := AABB(Vector3(-0.25, 0.36, -0.24), Vector3(0.50, 1.12, 0.48))
signal axe_hit(point: Vector3)
signal axe_release
signal jump_apex
signal jump_landed(point: Vector3, direction: Vector3)
signal area_windup(kind: int)
signal thrust_release(direction: Vector3)
signal bolt_release(origin: Vector3, direction: Vector3)
signal area_release(kind: int, center: Vector3, hit: bool)

var boss_poise := false
var stagger_spent := false
var varied_attacks := false
var enraged := false
var rage_attacks := 0
var area_center := Vector3.ZERO
var thrust_origin := Vector3.ZERO
var thrust_direction := Vector3.FORWARD
var attack_count := 0
var attack_kind := 0
var animator: AnimationPlayer
var axe: Node3D
var elapsed := 0.0
var state := ""
var consumed := false
var previous_edge := PackedVector3Array()
var stagger_motion := Vector3.ZERO
var stagger_duration := 0.0
var collision := CollisionShape3D.new()

func _ready() -> void:
	var appearance := WARRIOR.instantiate() as Node3D
	appearance.scale = Vector3.ONE * 1.16
	add_child(appearance)
	animator = appearance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animator.get_animation(&"Running_A").loop_mode = Animation.LOOP_LINEAR
	animator.get_animation(&"Idle_Combat").loop_mode = Animation.LOOP_LINEAR
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	var skeleton := appearance.find_child("Skeleton3D", true, false) as Skeleton3D
	var hand := BoneAttachment3D.new()
	hand.bone_name = "handslot.r"
	skeleton.add_child(hand)
	axe = AXE.instantiate() as Node3D
	axe.scale = Vector3.ONE * 0.67
	hand.add_child(axe)
	var capsule := CapsuleShape3D.new()
	capsule.height = 2.05
	capsule.radius = 0.55
	collision.shape = capsule
	collision.position.y = capsule.height * 0.5
	add_child(collision)
	restart(Vector3.ZERO)
	set_active(false)

func set_active(active: bool) -> void:
	visible = active
	collision.set_deferred("disabled", not active)
	animator.active = active

func restart(at: Vector3) -> void:
	stagger_spent = false
	attack_count = 0
	rage_attacks = 0
	attack_kind = 0
	state = ""
	stagger_motion = Vector3.ZERO
	velocity = Vector3.ZERO
	position = at
	rotation.y = 0.0
	collision.set_deferred("disabled", false)
	change_state("idle", &"Idle_Combat")

func change_state(next: String, animation: StringName) -> void:
	if state == next:
		return
	state = next
	elapsed = 0
	consumed = false
	previous_edge.clear()
	animator.play(animation, 0.085)

func take_hit(lethal: bool, away: Vector3, strike: int) -> void:
	if not lethal:
		if boss_poise:
			# A committed attack must finish its damaging phase. Only a heavy
			# finisher can stagger the boss between commitments or in recovery.
			if strike != 2 or stagger_spent or (state == "attack" and elapsed <= WINDOWS[attack_kind].y):
				return
			stagger_spent = true
		elif state == "attack" and attack_kind >= SPIN and elapsed <= WINDOWS[attack_kind].y:
			return
	var heavy := strike == 2
	stagger_duration = 0.31 if heavy else 0.17
	stagger_motion = Vector3.ZERO if lethal else away.normalized() * STAGGER_DISTANCE[strike]
	if lethal:
		change_state("dead", &"Death_C_Skeletons")
		collision.set_deferred("disabled", true)
	else:
		state = ""
		change_state("hurt", &"Hit_B" if heavy or strike == 1 else &"Hit_A")

func step(delta: float, target: Node3D, dodge_body_offset := Vector3.ZERO) -> void:
	var previous := elapsed
	elapsed += delta
	if state == "hurt" and previous < stagger_duration:
		var start := smoothstep(0.0, stagger_duration, previous)
		var finish := smoothstep(0.0, stagger_duration, elapsed)
		velocity = stagger_motion * (finish - start) / delta
		move_and_slide()
		velocity = Vector3.ZERO
	if state == "dead":
		return
	var offset := target.global_position - global_position
	offset.y = 0
	if state == "hurt":
		if elapsed >= (stagger_duration + 0.12 if boss_poise else (1.22 if varied_attacks else 0.55)):
			change_state("idle", &"Idle_Combat")
		return
	if state == "attack":
		var release: float = RELEASES[attack_kind]
		if elapsed >= release and previous < release:
			if attack_kind == THRUST:
				thrust_release.emit(thrust_direction)
			elif attack_kind >= SPIN:
				var area_offset := target.global_position - area_center
				area_offset.y = 0.0
				var hit := area_offset.length_squared() <= pow(AREA_RADII[attack_kind - SPIN], 2.0)
				area_release.emit(attack_kind, area_center, hit)
			else:
				axe_release.emit()
		if attack_kind == SPIN and previous < SPIN_RETURN and elapsed >= SPIN_RETURN:
			var distance_to_target := (target.global_position - area_center).slide(Vector3.UP).length()
			axe_release.emit()
			if distance_to_target <= AREA_RADII[0]:
				axe_hit.emit(target.global_position + Vector3.UP * 0.95)
		if attack_kind == 2:
			if previous < JUMP_APEX and elapsed >= JUMP_APEX:
				jump_apex.emit()
			if previous < JUMP_LANDING and elapsed >= JUMP_LANDING:
				var forward := global_basis.z.normalized()
				var ground_offset := (target.global_position - area_center).slide(Vector3.UP)
				if ground_offset.length_squared() <= JUMP_RADIUS * JUMP_RADIUS:
					axe_hit.emit(target.global_position + Vector3.UP * 0.85)
				jump_landed.emit(area_center, forward)
		if attack_kind < JUMP_CHOP:
			check_axe(target, dodge_body_offset)
		elif attack_kind == THRUST and elapsed >= release and previous <= THRUST_END:
			step_thrust(previous, target)
		if elapsed >= RECOVERY[attack_kind]:
			change_state("idle", &"Idle_Combat")
		return
	var heading := atan2(offset.x, offset.z)
	rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-delta * 14))
	var distance := offset.length()
	var next_kind: int = attack_count % 3 if varied_attacks else 0
	if boss_poise:
		next_kind = GUARD_SEQUENCE[attack_count % GUARD_SEQUENCE.size()]
	if enraged:
		next_kind = RAGE_SEQUENCE[rage_attacks % RAGE_SEQUENCE.size()]
	if boss_poise and distance < MIN_CAST_DISTANCE:
		if next_kind == GHOST_BOLT:
			next_kind = 2
		elif next_kind == GRAVE_FIRE:
			next_kind = SPIN
	var attack_range := 1.18
	if next_kind == SPIN:
		attack_range = 2.0
	elif next_kind in [GRAVE_FIRE, GHOST_BOLT]:
		attack_range = 7.5
	elif next_kind == THRUST:
		attack_range = 3.25
	if distance <= attack_range and absf(angle_difference(rotation.y, heading)) < 0.38:
		if state == "chase" or elapsed >= (0.42 if varied_attacks else 0.24):
			attack_kind = next_kind
			rotation.y = heading + [0.0, 0.57, 0.38, 0.0, 0.0, 0.0, 0.0][attack_kind]
			attack_count += 1
			stagger_spent = false
			if enraged:
				rage_attacks += 1
			area_center = target.global_position if attack_kind in [GRAVE_FIRE, GHOST_BOLT] else global_position
			if attack_kind == JUMP_CHOP:
				area_center += global_basis.z.normalized() * 0.95
				area_center.y = 0.017
			if attack_kind == THRUST:
				thrust_origin = global_position
				thrust_direction = offset.normalized()
			change_state("attack", ATTACKS[attack_kind])
			if attack_kind == GHOST_BOLT:
				var direction := Vector3(sin(heading), 0.0, cos(heading))
				bolt_release.emit(global_position + Vector3.UP * 1.06 + direction * 0.48, direction)
			elif attack_kind >= SPIN:
				area_windup.emit(attack_kind)
	elif distance > attack_range:
		change_state("chase", &"Running_A")
		velocity = offset.normalized() * (3.15 if enraged else 2.4)
		move_and_slide()

func step_thrust(previous: float, target: Node3D) -> void:
	var origin := global_position
	var release: float = RELEASES[THRUST]
	var start := smoothstep(release, THRUST_END, previous)
	var finish := smoothstep(release, THRUST_END, elapsed)
	var motion := thrust_direction * THRUST_DISTANCE * (finish - start)
	# Leave room for contact recovery when the target is backed against a wall.
	var clearance := 0.035
	if target is CharacterBody3D and target.test_move(target.global_transform, thrust_direction * 0.12):
		clearance = 0.12
	var hit := move_and_collide(motion + thrust_direction * clearance, true)
	if hit:
		var travel_limit := maxf(0.0, hit.get_travel().dot(thrust_direction) - clearance)
		motion = thrust_direction * minf(motion.length(), travel_limit)
	if not motion.is_zero_approx():
		move_and_collide(motion)
	velocity = Vector3.ZERO
	if consumed:
		return
	var feet := target.global_position
	feet.y = origin.y
	var travel := (feet - origin).dot(thrust_direction)
	var lateral := (feet - origin - thrust_direction * travel).length()
	var forward_edge := (global_position - origin).dot(thrust_direction) + THRUST_REACH
	# Intersect the swept strike with the player's capsule footprint. Body
	# collision can stop the dash before the player's center enters the strike.
	var beyond_end := maxf(maxf(-0.12 - travel, travel - forward_edge), 0.0)
	var beyond_side := maxf(lateral - THRUST_WIDTH * 0.5, 0.0)
	var body_radius := preload("res://fighter.gd").BODY_RADIUS
	if beyond_end * beyond_end + beyond_side * beyond_side <= body_radius * body_radius:
		consumed = true
		axe_hit.emit(target.global_position + Vector3.UP * 0.91)

func check_axe(target: Node3D, dodge_body_offset: Vector3) -> void:
	var edge := PackedVector3Array([
		axe.to_global(Vector3(-0.38, 0.74, 0)),
		axe.to_global(Vector3(0.38, 0.74, 0)),
	])
	if previous_edge.is_empty():
		previous_edge = edge
	var window: Vector2 = WINDOWS[attack_kind]
	if not consumed and elapsed >= window.x and elapsed <= window.y:
		for i in range(1, 6):
			var weight := i / 5.0
			var a := target.to_local(previous_edge[0].lerp(edge[0], weight))
			var b := target.to_local(previous_edge[1].lerp(edge[1], weight))
			var point: Variant = PLAYER_BODY.intersects_segment(a, b)
			if point == null and not dodge_body_offset.is_zero_approx():
				# A last-moment dodge can clear the blade before it crosses the original stance.
				point = AABB(PLAYER_BODY.position + dodge_body_offset, PLAYER_BODY.size).intersects_segment(a, b)
			if point is Vector3:
				consumed = true
				axe_hit.emit(target.to_global(point))
				break
	previous_edge = edge
