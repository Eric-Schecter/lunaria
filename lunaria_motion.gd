extends Node3D

const MODEL = preload("res://assets/lunaria.glb")
const SCALE := 1.21
const LIMBS := [
	["LeftUpLeg", "LeftLeg", "leg_l", "knee_l"],
	["LeftLeg", "LeftFoot", "knee_l", "ankle_l"],
	["RightUpLeg", "RightLeg", "leg_r", "knee_r"],
	["RightLeg", "RightFoot", "knee_r", "ankle_r"],
	["LeftArm", "LeftForeArm", "arm_l", "elbow_l"],
	["LeftForeArm", "LeftHand", "elbow_l", "hand_l"],
	["RightArm", "RightForeArm", "arm_r", "elbow_r"],
	["RightForeArm", "RightHand", "elbow_r", "hand_r"],
]
var native_player: AnimationPlayer
var face: MeshInstance3D
var closed_eyes := ShaderMaterial.new()
var blink_index: int
var skeleton: Skeleton3D
var bones := {}
var reference_hip: float
var sole_points := {}
var body_support_points := {}
var boot_samples := {"Left": [], "Right": []}
var boot_bind_poses := {}
var flatten_low_pose_boots := true
var adjust_contacts := true
var sample_time := 0.0
var cape_follow := 0.0
const CAPE_CHAINS := [["Cape_Back_01", "Cape_Back_02"], ["Cape_L_01", "Cape_L_02"], ["Cape_R_01", "Cape_R_02"]]
var lock_preview_feet := true
var planted_feet := {}
var last_plant_clip: StringName
var last_plant_time := -1.0
var stance_offset := Vector3.ZERO

func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	native_player = model.get_node("AnimationPlayer")
	native_player.get_animation_library(&"").add_animation(&"Cheer", preload("res://assets/lunaria_cheer.res"))
	native_player.stop()
	native_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	model.rotation.y = PI
	model.scale = Vector3.ONE * SCALE
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	face = skeleton.find_child("Lunaria_Body", true, false)
	blink_index = face.find_blend_shape_by_name("Blink")
	closed_eyes.shader = preload("res://fx/closed_eyes.gdshader")
	var skin := face.get_active_material(1) as StandardMaterial3D
	closed_eyes.set_shader_parameter("complexion", skin.albedo_texture)
	skeleton.reset_bone_poses()
	for i in skeleton.get_bone_count():
		bones[String(skeleton.get_bone_name(i)).trim_prefix("mixamorig_")] = i
	for side in ["Left", "Right"]:
		for part in ["Foot", "ToeBase"]:
			var index: int = bones[side + part]
			var rest := skeleton.get_bone_global_rest(index)
			var sole := rest.origin
			sole.y = 0.0
			sole.z += -0.044 if part == "Foot" else 0.032
			sole_points[index] = rest.affine_inverse() * sole
	build_body_support()
	build_boot_samples()
	initialize_ual()

func sample_celebration(clip: StringName, time: float) -> void:
	if native_player.assigned_animation != clip:
		native_player.play(clip)
		native_player.pause()
	native_player.seek(minf(time, native_player.get_animation(clip).length - 0.001), true)

func close_eyes(weight: float) -> void:
	face.set_blend_shape_value(blink_index, weight)
	face.material_overlay = closed_eyes
	closed_eyes.set_shader_parameter("closure", weight)

func clear_result_pose() -> void:
	native_player.stop()
	face.material_overlay = null
	skeleton.reset_bone_poses()
	for i in face.get_blend_shape_count():
		face.set_blend_shape_value(i, 0.0)

func build_body_support() -> void:
	var body := skeleton.find_child("Lunaria_Body", true, false) as MeshInstance3D
	var core := [&"Hips", &"Spine", &"Spine1", &"Spine2", &"LeftUpLeg", &"RightUpLeg", &"Head", &"LeftHand", &"RightHand"]
	var used := {}
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		if vertices.is_empty() or weights.is_empty():
			continue
		var influences := binds.size() / vertices.size()
		for v in vertices.size():
			var point := vertices[v]
			# Exclude tall headwear and the loose skirt hem from body contact.
			if point.y > 1.49 or point.y < 0.58:
				continue
			var strongest := v * influences
			for offset in range(1, influences):
				if weights[v * influences + offset] > weights[strongest]:
					strongest = v * influences + offset
			if weights[strongest] < 0.60:
				continue
			var name := String(body.skin.get_bind_name(binds[strongest])).trim_prefix("mixamorig_")
			if name == "Head" and surface == 0:
				continue
			if name.begins_with("Spine") and absf(point.x) > 0.21:
				continue
			if StringName(name) not in core:
				continue
			var cell := Vector3i(roundi(point.x / 0.032), roundi(point.y / 0.032), roundi(point.z / 0.032))
			if used.has(cell):
				continue
			used[cell] = true
			var index: int = bones[name]
			if not body_support_points.has(index):
				body_support_points[index] = PackedVector3Array()
			var points: PackedVector3Array = body_support_points[index]
			points.append(body.skin.get_bind_pose(binds[strongest]) * point)
			body_support_points[index] = points

func build_boot_samples() -> void:
	var body := skeleton.find_child("Lunaria_Body", true, false) as MeshInstance3D
	var arrays := body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var influences := binds.size() / vertices.size()
	for v in vertices.size():
		var point := vertices[v]
		if point.y > 0.145:
			continue
		var side := "Left" if point.x > 0 else "Right"
		var joints := PackedInt32Array()
		var factors := PackedFloat32Array()
		for j in influences:
			var weight := weights[v * influences + j]
			if weight <= 0.0:
				continue
			var bind_index := binds[v * influences + j]
			var name := String(body.skin.get_bind_name(bind_index)).trim_prefix("mixamorig_")
			if not bones.has(name):
				continue
			boot_bind_poses[bind_index] = [bones[name], body.skin.get_bind_pose(bind_index)]
			joints.append(bind_index)
			factors.append(weight)
		if not joints.is_empty():
			boot_samples[side].append([point, joints, factors])

func boot_clearance(side: String, region := 0) -> float:
	var skin_transforms := {}
	for index in boot_bind_poses:
		var bind: Array = boot_bind_poses[index]
		skin_transforms[index] = skeleton.get_bone_global_pose(bind[0]) * bind[1]
	var minimum := INF
	for sample in boot_samples[side]:
		var point: Vector3 = sample[0]
		if (region < 0 and point.z > 0.025) or (region > 0 and point.z < 0.085):
			continue
		var height := 0.0
		for j in sample[1].size():
			var pose: Transform3D = skin_transforms[sample[1][j]]
			height += (pose * point).y * sample[2][j]
		minimum = minf(minimum, height)
	return minimum

func drive(joints: Dictionary) -> void:
	for chain in CAPE_CHAINS:
		for name in chain:
			var index: int = bones[name]
			skeleton.set_bone_pose_rotation(index, skeleton.get_bone_rest(index).basis.get_rotation_quaternion())
	for name in ["Spine", "Neck"]:
		turn(name, Vector3.ZERO)
	var hip: int = bones.Hips
	var resting := skeleton.get_bone_rest(hip)
	skeleton.set_bone_pose_position(hip, resting.origin + Vector3.UP * (joints.pelvis.position.y - reference_hip) / SCALE)
	turn("Hips", joints.pelvis.rotation)
	turn("Spine1", joints.torso.rotation)
	turn("Spine2", Vector3.ZERO)
	turn("Head", joints.head.rotation)
	var to_model := skeleton.global_basis.inverse()
	for limb in LIMBS:
		var start: Node3D = joints[limb[2]]
		var finish: Node3D = joints[limb[3]]
		aim(limb[0], limb[1], to_model * (finish.global_position - start.global_position))
	# Keep the boots approximately level while the thigh and shin swing.
	for side in ["Left", "Right"]:
		var foot: int = bones[side + "Foot"]
		var parent := skeleton.get_bone_parent(foot)
		var desired := skeleton.get_bone_global_rest(foot).basis.get_rotation_quaternion()
		var parent_rotation := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(foot, parent_rotation.inverse() * desired)
	for side in ["Left", "Right"]:
		var hand: int = bones[side + "Hand"]
		var source: Node3D = joints.hand_r if side == "Right" else joints.hand_l
		var source_rotation := source.rotation
		var rest := skeleton.get_bone_rest(hand).basis.get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(hand, rest * Quaternion.from_euler(source_rotation))
func turn(name: String, angles: Vector3) -> void:
	var index: int = bones[name]
	var rest_local := skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
	var rest_global := skeleton.get_bone_global_rest(index).basis.get_rotation_quaternion()
	var rotation := Quaternion.from_euler(Vector3(-angles.x, angles.y, -angles.z))
	skeleton.set_bone_pose_rotation(index, rest_local * rest_global.inverse() * rotation * rest_global)

func aim(name: String, child: String, direction: Vector3) -> void:
	var index: int = bones[name]
	var next: int = bones[child]
	var parent := skeleton.get_bone_parent(index)
	var parent_basis := skeleton.get_bone_global_pose(parent).basis
	var local_rest := skeleton.get_bone_rest(index).basis
	var rest_direction := local_rest * skeleton.get_bone_rest(next).origin
	var target := parent_basis.inverse() * direction
	var swing := Quaternion(rest_direction.normalized(), target.normalized())
	skeleton.set_bone_pose_rotation(index, swing * local_rest.get_rotation_quaternion())

func hand_position(name: String) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(bones[name]).origin)

# CMU Graphics Lab, subject 02 trial 07 (swordplay), sampled at 60 Hz.
const CAPTURE = preload("res://assets/sword_mocap.json")
const CAPTURE_LIMBS := [
	["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["LeftFoot", "LeftToeBase"],
	["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"], ["RightFoot", "RightToeBase"],
	["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["LeftHand", "LeftHandMiddle1"],
	["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"], ["RightHand", "RightHandMiddle1"],
]
const CAPTURE_DURATION := 1.2
const CAPTURE_CONTACT := 0.65

func capture_pose(time: float) -> float:
	var frames: Array = CAPTURE.data.frames
	var sample := clampf(time * float(CAPTURE.data.fps), 0, frames.size() - 1)
	var first: Array = frames[int(sample)]
	var second: Array = frames[mini(int(sample) + 1, frames.size() - 1)]
	var fraction := fposmod(sample, 1.0)
	var weight := smoothstep(0.0, 0.15, time) * (1.0 - smoothstep(0.95, CAPTURE_DURATION, time))
	var hip: int = bones.Hips
	var base := skeleton.get_bone_pose_position(hip)
	var floor := lowest_foot()
	var shift := sample_vector(first, 0).lerp(sample_vector(second, 0), fraction)
	skeleton.set_bone_pose_position(hip, base + Vector3(shift.x, 0, shift.z) * weight / SCALE)
	for i in 3:
		var pose_name: String = ["Hips", "Spine2", "Head"][i]
		var index: int = bones[pose_name]
		var rest := skeleton.get_bone_global_rest(index).basis.get_rotation_quaternion()
		var offset := 3 + i * 4
		var rotation := sample_quaternion(first, offset).slerp(sample_quaternion(second, offset), fraction)
		var desired := rotation * rest
		var parent := skeleton.get_bone_parent(index)
		if parent >= 0:
			desired = skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion().inverse() * desired
		var current := skeleton.get_bone_pose_rotation(index)
		skeleton.set_bone_pose_rotation(index, current.slerp(desired, weight))
	for i in CAPTURE_LIMBS.size():
		var limb: Array = CAPTURE_LIMBS[i]
		var offset := 15 + 3 * i
		var direction := sample_vector(first, offset).lerp(sample_vector(second, offset), fraction)
		var index: int = bones[limb[0]]
		var current := skeleton.get_bone_pose_rotation(index)
		aim(limb[0], limb[1], direction)
		skeleton.set_bone_pose_rotation(index, current.slerp(skeleton.get_bone_pose_rotation(index), weight))


	# Reconstruct hip height from the retargeted legs so a crouch does not lift both boots.
	var grounded := skeleton.get_bone_pose_position(hip)
	grounded.y += (floor - lowest_foot()) * weight
	skeleton.set_bone_pose_position(hip, grounded)
	return weight

func lowest_foot() -> float:
	var height := INF
	for name in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		var index: int = bones[name]
		var rest_height := skeleton.get_bone_global_rest(index).origin.y
		height = minf(height, skeleton.get_bone_global_pose(index).origin.y - rest_height)
	return height

func grip_with_left_hand(world_target: Vector3, weight: float, pole := Vector3.ZERO) -> void:
	var shoulder := skeleton.get_bone_global_pose(bones.LeftArm).origin
	var elbow := skeleton.get_bone_global_pose(bones.LeftForeArm).origin
	var wrist := skeleton.get_bone_global_pose(bones.LeftHand).origin
	var upper := shoulder.distance_to(elbow)
	var lower := elbow.distance_to(wrist)
	var target := wrist.lerp(skeleton.to_local(world_target), weight)
	var axis := (target - shoulder).normalized()
	var distance := clampf(shoulder.distance_to(target), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var along := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var outward := (elbow - shoulder).slide(axis).normalized()
	if outward.is_zero_approx():
		outward = axis.cross(Vector3.UP).normalized()
	var bend := outward * sqrt(maxf(0, upper * upper - along * along))
	var new_elbow := shoulder + axis * along + bend
	aim("LeftArm", "LeftForeArm", new_elbow - shoulder)
	aim("LeftForeArm", "LeftHand", shoulder + axis * distance - new_elbow)

func sample_vector(frame: Array, i: int) -> Vector3:
	return Vector3(frame[i], frame[i + 1], frame[i + 2])

func sample_quaternion(frame: Array, i: int) -> Quaternion:
	return Quaternion(frame[i], frame[i + 1], frame[i + 2], frame[i + 3]).normalized()

func hand_basis(name: String) -> Basis:
	return (skeleton.global_basis * skeleton.get_bone_global_pose(bones[name]).basis).orthonormalized()

const BAKED_LOCOMOTION = preload("res://assets/ual1_lunaria_baked.res")
const UAL1 = preload("res://assets/ual1_locomotion.glb")
const UAL2 = preload("res://assets/ual2_sword.glb")
const UAL_DURATION := 3.0
const UAL_TORSO := {
	"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02",
	"Spine2": "spine_03", "Neck": "neck_01", "Head": "Head",
}
const UAL_CHAINS := [
	["LeftUpLeg", "LeftLeg", "thigh_l", "calf_l"],
	["LeftLeg", "LeftFoot", "calf_l", "foot_l"],
	["LeftFoot", "LeftToeBase", "foot_l", "ball_l"],
	["RightUpLeg", "RightLeg", "thigh_r", "calf_r"],
	["RightLeg", "RightFoot", "calf_r", "foot_r"],
	["RightFoot", "RightToeBase", "foot_r", "ball_r"],
	["LeftArm", "LeftForeArm", "upperarm_l", "lowerarm_l"],
	["LeftForeArm", "LeftHand", "lowerarm_l", "hand_l"],
	["RightArm", "RightForeArm", "upperarm_r", "lowerarm_r"],
	["RightForeArm", "RightHand", "lowerarm_r", "hand_r"],
]
var ual_player: AnimationPlayer
var ual_skeleton: Skeleton3D
var ual_bones := {}
var ual_clip: StringName
var walk_player: AnimationPlayer
var walk_skeleton: Skeleton3D
var walk_bones := {}
var walk_clip: StringName

func initialize_ual() -> void:
	var source := UAL2.instantiate() as Node3D
	source.hide()
	add_child(source)
	ual_player = source.get_node("AnimationPlayer") as AnimationPlayer
	ual_skeleton = source.find_child("Skeleton3D", true, false) as Skeleton3D
	for i in ual_skeleton.get_bone_count():
		ual_bones[String(ual_skeleton.get_bone_name(i))] = i

	var walk_source := UAL1.instantiate() as Node3D
	walk_source.hide()
	add_child(walk_source)
	walk_player = walk_source.get_node("AnimationPlayer") as AnimationPlayer
	walk_skeleton = walk_source.find_child("Skeleton3D", true, false) as Skeleton3D
	for i in walk_skeleton.get_bone_count():
		walk_bones[String(walk_skeleton.get_bone_name(i))] = i

func baked_locomotion_pose(cycle: float, clip: StringName) -> void:
	var animation := BAKED_LOCOMOTION.get_animation(clip)
	var time := cycle * animation.length
	for i in animation.get_track_count():
		var bone_path := animation.track_get_path(i)
		var name := String(bone_path.get_subname(0)).trim_prefix("mixamorig_")
		var index: int = bones[name]
		match animation.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				skeleton.set_bone_pose_rotation(index, animation.rotation_track_interpolate(i, time))
			Animation.TYPE_POSITION_3D:
				skeleton.set_bone_pose_position(index, animation.position_track_interpolate(i, time))
			Animation.TYPE_SCALE_3D:
				skeleton.set_bone_pose_scale(index, animation.scale_track_interpolate(i, time))

func locomotion_pose(cycle: float, jogging: bool, weight: float, sprint := false) -> void:
	var clip := &"Sprint" if sprint else (&"Jog_Fwd" if jogging else &"Walk")
	apply_ual1_clip(clip, fposmod(cycle, 1.0), weight)

const SIDE_DODGES := preload("res://assets/lunaria_kaykit_dodges.res")

func sidestep_pose(clip: StringName, progress: float) -> void:
	var animation := SIDE_DODGES.get_animation(clip)
	var time := animation.length * progress
	var weight := smoothstep(0.0, 0.09, progress) * (1.0 - smoothstep(0.80, 1.0, progress))
	for track in animation.get_track_count():
		var index := skeleton.find_bone(animation.track_get_path(track).get_subname(0))
		if animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
			var position := animation.position_track_interpolate(track, time)
			skeleton.set_bone_pose_position(index, skeleton.get_bone_pose_position(index).lerp(position, weight))
		else:
			var rotation := animation.rotation_track_interpolate(track, time)
			skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(rotation, weight))

	# Keep a little lift at push-off, then bring the lowest sole onto the floor.
	var lift := maxf(0.0, lowest_foot())
	var hip: int = bones.Hips
	var allowed := 0.035 * (1.0 - smoothstep(0.32, 0.62, progress))
	var pelvis := skeleton.get_bone_pose_position(hip)
	pelvis.y -= maxf(0.0, lift - allowed) * weight
	skeleton.set_bone_pose_position(hip, pelvis)

func combat_ready_pose(breath: float, weight: float) -> void:
	ual_pose(0.08 + breath * 0.012, &"Sword_Regular_A", false, weight, true)

func level_salute_head(weight: float) -> void:
	# Remove sideways roll in character space, preserving the animated gaze and nod.
	for name in ["Neck", "Head"]:
		var index: int = bones[name]
		var rest := skeleton.get_bone_global_rest(index).basis.orthonormalized()
		var pose := skeleton.get_bone_global_pose(index).basis.orthonormalized()
		var axes := pose * rest.inverse()
		var roll := atan2(axes.x.y, axes.y.y)
		var leveled := Basis(axes.z, -roll) * pose
		set_global_bone_basis(index, leveled, weight * (0.5 if name == "Neck" else 1.0))

func aim_weighted_arm_salute(weight: float, lift: float) -> void:
	for chain in [["RightArm", "RightForeArm", Vector3(-0.29, -0.88, 0.12).lerp(Vector3(-0.26, -0.74, 0.61), lift)],
			["RightForeArm", "RightHand", Vector3(0.06, -0.44, 0.88).lerp(Vector3(0.63, 0.26, 0.60), lift)],
			["LeftArm", "LeftForeArm", Vector3(0.36, -0.87, 0.06)],
			["LeftForeArm", "LeftHand", Vector3(0.21, -0.44, 0.65)]]:
		var index: int = bones[chain[0]]
		var initial := skeleton.get_bone_pose_rotation(index)
		aim(chain[0], chain[1], chain[2])
		skeleton.set_bone_pose_rotation(index, initial.slerp(skeleton.get_bone_pose_rotation(index), weight))

func fit_combat_stance(weight: float, front_shift := Vector3.ZERO, rear_shift := Vector3.ZERO, stagger_scale := 1.0) -> void:
	# Lunaria's skeleton faces +Z before the model's scene rotation.
	for side in ["Left", "Right"]:
		var left: bool = side == "Left"
		var foot: String = side + "Foot"
		var index: int = bones[foot]
		var rest := skeleton.get_bone_global_rest(index)
		var target := rest.origin
		target.x *= 1.26
		target.z += (0.25 if left else -0.19) * stagger_scale / SCALE
		var turn_out := 0.12 if target.x > 0.0 else -0.12
		var pose := skeleton.get_bone_global_pose(index)
		var sole_basis := pose.basis.slerp(Basis(Vector3.UP, turn_out) * rest.basis, weight)
		set_global_bone_basis(index, sole_basis, 1.0)
		target.y = pose.origin.y - boot_clearance(side)
		target += skeleton.global_basis.inverse() * (front_shift if left else rear_shift)
		fit_limb(side + "UpLeg", side + "Leg", foot, target, weight, Vector3(turn_out, 0.15, 1.0))
		set_global_bone_basis(index, sole_basis, 1.0)

func guard_pose(time: float, weight: float) -> void:
	var clip := &"Idle_Shield"
	ual_pose(fmod(time, ual_player.get_animation(clip).length), clip, false, weight, true)

func apply_ual1_clip(clip: StringName, progress: float, weight: float) -> void:
	var primary_player := ual_player
	var primary_skeleton := ual_skeleton
	var primary_bones := ual_bones
	var primary_clip := ual_clip
	ual_player = walk_player
	ual_skeleton = walk_skeleton
	ual_bones = walk_bones
	ual_clip = walk_clip
	var time := progress * walk_player.get_animation(clip).length
	ual_pose(time, clip, false, weight)
	walk_clip = ual_clip
	ual_player = primary_player
	ual_skeleton = primary_skeleton
	ual_bones = primary_bones
	ual_clip = primary_clip

func ual_position(bone: String) -> Vector3:
	return ual_skeleton.get_bone_global_pose(ual_bones[bone]).origin

func ual_pose(time: float, clip: StringName = &"Sword_Regular_Combo", preview: bool = false, locomotion_weight := -1.0, upper_body_only := false) -> float:
	if ual_clip != clip:
		ual_clip = clip
		ual_player.play(clip)
		ual_player.advance(0)
		ual_player.pause()
	ual_player.seek(time, true)
	sample_time = time
	var weight := smoothstep(0.0, 0.08, time) * (1.0 - smoothstep(2.72, UAL_DURATION, time))
	if preview:
		weight = 1.0
	elif locomotion_weight >= 0:
		weight = locomotion_weight
	var floor := lowest_foot()
	for name in UAL_TORSO:
		if upper_body_only and name == "Hips":
			continue
		var source_index: int = ual_bones[UAL_TORSO[name]]
		var index: int = bones[name]
		var source_rest := ual_skeleton.get_bone_global_rest(source_index).basis
		var source_pose := ual_skeleton.get_bone_global_pose(source_index).basis
		var target_rest := skeleton.get_bone_global_rest(index).basis
		var desired := source_pose * source_rest.inverse() * target_rest
		var parent := skeleton.get_bone_parent(index)
		if parent >= 0:
			desired = skeleton.get_bone_global_pose(parent).basis.inverse() * desired
		var current := skeleton.get_bone_pose_rotation(index)
		skeleton.set_bone_pose_rotation(index, current.slerp(desired.get_rotation_quaternion(), weight))
	for limb in UAL_CHAINS:
		if upper_body_only and not limb[0].ends_with("Arm"):
			continue
		var index: int = bones[limb[0]]
		var current := skeleton.get_bone_pose_rotation(index)
		aim(limb[0], limb[1], ual_position(limb[3]) - ual_position(limb[2]))
		skeleton.set_bone_pose_rotation(index, current.slerp(skeleton.get_bone_pose_rotation(index), weight))
		if limb[1].ends_with("Hand"):
			aim_ual_hand(limb[1], "r" if limb[1] == "RightHand" else "l", weight)
	if upper_body_only:
		return weight
	var hip: int = bones.Hips
	var position := skeleton.get_bone_pose_position(hip)
	if preview and clip != &"A_TPose":
		var source_hip: int = ual_bones.pelvis
		var source_rest := ual_skeleton.get_bone_global_rest(source_hip).origin
		var offset := ual_position("pelvis") - source_rest
		position.x += offset.x / SCALE
		position.z += offset.z / SCALE
		position.y += preview_clearance(clip) - preview_support(clip)
	elif locomotion_weight >= 0:
		var clearance := source_foot_clearance() if clip == &"Sprint" else 0.0
		position.y += (clearance - preview_support(clip)) * weight
	elif not preview:
		position.y += floor - lowest_foot()
	skeleton.set_bone_pose_position(hip, position)
	if preview and lock_preview_feet and clip != CLIMB_CLIP and clip != &"A_TPose":
		lock_stance_feet(clip, time)
	return weight


func lock_stance_feet(clip: StringName, time: float) -> void:
	if clip != last_plant_clip or time < last_plant_time:
		planted_feet.clear()
		stance_offset = Vector3.ZERO
	last_plant_clip = clip
	last_plant_time = time
	var hip: int = bones.Hips
	var original_hip := skeleton.get_bone_pose_position(hip)
	skeleton.set_bone_pose_position(hip, original_hip + stance_offset)
	if preview_clearance(clip) > 0.025 or (uses_body_support(clip) if adjust_contacts else String(clip).begins_with("Slide_")):
		planted_feet.clear()
		return
	var support := ""
	var lowest := INF
	var weights := {}
	for side in ["Left", "Right"]:
		var lift := foot_clearance(side)
		if lift >= 0.075:
			planted_feet.erase(side)
		if not planted_feet.has(side) and lift <= 0.018:
			var anchor := skeleton.get_bone_global_pose(bones[side + "Foot"])
			anchor.origin.y -= lift
			planted_feet[side] = anchor
		if planted_feet.has(side):
			weights[side] = 1.0 - smoothstep(0.025, 0.075, lift)
			if lift < lowest:
				lowest = lift
				support = side
	if support.is_empty():
		return
	# Let the body travel over its planted foot, including in-place walk clips.
	var stance: Transform3D = planted_feet[support]
	var current := skeleton.get_bone_global_pose(bones[support + "Foot"])
	var adjustment := stance.origin - current.origin
	stance_offset += Vector3(adjustment.x, 0, adjustment.z) * float(weights[support])
	skeleton.set_bone_pose_position(hip, original_hip + stance_offset)
	for side in weights:
		var foot: String = side + "Foot"
		var index: int = bones[foot]
		var anchor: Transform3D = planted_feet[side]
		var orientation := skeleton.get_bone_global_pose(index).basis
		var amount: float = weights[side]
		if side != support:
			var thigh := skeleton.get_bone_global_pose(bones[side + "UpLeg"]).origin
			var upper := skeleton.get_bone_rest(bones[side + "Leg"]).origin.length()
			var lower := skeleton.get_bone_rest(index).origin.length()
			if thigh.distance_to(anchor.origin) >= upper + lower - 0.006:
				planted_feet.erase(side)
				continue
		var pole := Vector3(0.16 if side == "Left" else -0.16, 0.22, 1)
		fit_limb(side + "UpLeg", side + "Leg", foot, anchor.origin, amount, pole)
		set_global_bone_basis(index, orientation.slerp(anchor.basis, amount), 1.0)

func foot_clearance(side: String) -> float:
	var height := INF
	for part in ["Foot", "ToeBase"]:
		var index: int = bones[side + part]
		var point: Vector3 = skeleton.get_bone_global_pose(index) * sole_points[index]
		height = minf(height, point.y)
	return height

func preview_clearance(clip: StringName) -> float:
	var name := String(clip)
	if adjust_contacts and name.begins_with("Hit_Knockback"):
		return minf(0.24 / SCALE, source_foot_clearance()) * (1.0 - smoothstep(0.18, 0.34, sample_time))
	if not (name.begins_with("NinjaJump_") or name.begins_with("ClimbUp_") or name.begins_with("Hit_Knockback")):
		return 0.0
	return source_foot_clearance()

func source_foot_clearance() -> float:
	var clearance := INF
	for bone in ["foot_l", "foot_r", "ball_l", "ball_r"]:
		var rest := ual_skeleton.get_bone_global_rest(ual_bones[bone]).origin.y
		clearance = minf(clearance, ual_position(bone).y - rest)
	return maxf(0.0, clearance) / SCALE

func preview_support(clip: StringName) -> float:
	var clearance := INF
	for index in sole_points:
		var point: Vector3 = skeleton.get_bone_global_pose(index) * sole_points[index]
		clearance = minf(clearance, point.y)
	if adjust_contacts and uses_body_support(clip):
		for index in body_support_points:
			var transform := skeleton.get_bone_global_pose(index)
			for point in body_support_points[index]:
				clearance = minf(clearance, (transform * point).y)
	elif uses_body_support(clip):
		for contact in [["Hips", 0.16], ["Spine2", 0.15], ["Head", 0.10],
				["LeftHand", 0.035], ["RightHand", 0.035]]:
			var transform := skeleton.get_bone_global_pose(bones[contact[0]])
			clearance = minf(clearance, transform.origin.y - contact[1])
	return clearance

func uses_body_support(clip: StringName) -> bool:
	var name := String(clip)
	return name in ["LayToIdle", "Roll"] or name.begins_with("Slide") or name.begins_with("Hit_Knockback")

func fit_combo_support(time: float) -> void:
	# The left boot supports the wind-up, then the right boot supports the finish.
	var left_hold := smoothstep(0.67, 0.76, time) * (1.0 - smoothstep(1.02, 1.14, time))
	var right_hold := smoothstep(1.47, 1.56, time) * (1.0 - smoothstep(1.98, 2.10, time))
	fit_boot_to_floor("Left", left_hold)
	fit_boot_to_floor("Right", right_hold)

func fit_knockdown_boots(time: float) -> void:
	var settle := smoothstep(0.55, 0.75, time)
	fit_boot_to_floor("Left", settle)
	fit_boot_to_floor("Right", settle)

func fit_low_pose_boots(clip: StringName, time: float) -> void:
	for side in ["Left", "Right"]:
		var hold := 1.0 - smoothstep(0.024, 0.065, boot_clearance(side) * SCALE)
		if clip == &"Slide":
			hold = 1.0
		elif clip == &"LayToIdle" and side == "Right":
			# Release the right boot as it steps under the hips to stand up.
			hold *= 1.0 - smoothstep(0.90, 1.04, time) * (1.0 - smoothstep(1.22, 1.44, time))
		var flat := hold if flatten_low_pose_boots and (clip == &"Slide" or clip == &"LayToIdle") else 0.0
		if clip == &"LayToIdle":
			flat *= smoothstep(0.38, 0.65, time)
		fit_boot_to_floor(side, hold, flat)

func fit_boot_to_floor(side: String, hold: float, flat := 0.0) -> void:
	if hold <= 0:
		return
	var foot: int = bones[side + "Foot"]
	var pose := skeleton.get_bone_global_pose(foot)
	if flat > 0.0:
		var rest := skeleton.get_bone_global_rest(foot).basis
		var along := pose.basis * rest.inverse() * Vector3.BACK
		var yaw := atan2(along.x, along.z)
		var flat_basis := Basis(Vector3.UP, yaw) * rest
		set_global_bone_basis(foot, flat_basis, flat)
		var heel := boot_clearance(side, -1)
		var forefoot := boot_clearance(side, 1)
		if is_finite(heel) and is_finite(forefoot):
			var pitch := clampf(atan2(forefoot - heel, 0.13), -0.20, 0.20)
			var current := skeleton.get_bone_global_pose(foot).basis
			var axis := Basis(Vector3.UP, yaw) * Vector3.RIGHT
			set_global_bone_basis(foot, Basis(axis, pitch) * current, flat)
		pose = skeleton.get_bone_global_pose(foot)
	var lift := boot_clearance(side) + 0.010 / SCALE
	if not is_finite(lift) or absf(lift) < 0.0005:
		return
	var thigh := skeleton.get_bone_global_pose(bones[side + "UpLeg"]).origin
	var upper := skeleton.get_bone_rest(bones[side + "Leg"]).origin.length()
	var lower := skeleton.get_bone_rest(foot).origin.length()
	var ankle := pose.origin - Vector3.UP * lift
	var vertical := thigh.y - ankle.y
	var radius := sqrt(maxf(0, pow(upper + lower - 0.008, 2) - vertical * vertical))
	var planar := Vector3(ankle.x - thigh.x, 0, ankle.z - thigh.z).limit_length(radius)
	ankle.x = thigh.x + planar.x
	ankle.z = thigh.z + planar.z
	fit_limb(side + "UpLeg", side + "Leg", side + "Foot", ankle, hold)
	set_global_bone_basis(foot, pose.basis, 1.0)


func fit_cape(delta: float, travel: float, seated_or_down: bool) -> void:
	var spine: int = bones.Spine2
	var rest := skeleton.get_bone_global_rest(spine).basis
	var torso := skeleton.get_bone_global_pose(spine).basis * rest.inverse()
	var lean := (torso * Vector3.UP).z
	var target := smoothstep(0.16, 0.70, lean)
	if seated_or_down:
		target = 0.0
	cape_follow = lerpf(cape_follow, target, 1.0 - exp(-delta * 17.0))
	if cape_follow <= 0.001:
		return
	for chain in CAPE_CHAINS:
		var first: int = bones[chain[0]]
		var last: int = bones[chain[1]]
		var upper := skeleton.get_bone_global_rest(first).origin
		var lower := skeleton.get_bone_global_rest(last).origin
		var direction := (lower - upper).normalized()
		direction.z -= lerpf(0.13, 0.38, travel)
		blend_aim(chain[0], chain[1], direction, cape_follow * 0.72)
		var pose := skeleton.get_bone_global_pose(last).basis
		var loose := Vector3(direction.x * 0.50, -1, direction.z * 0.6).normalized()
		var adjusted := Basis(Quaternion(pose.y.normalized(), loose)) * pose
		set_global_bone_basis(last, adjusted, cape_follow * 0.92)


func palm(direction: Vector3, thumb_side: Vector3) -> Basis:
	var y := thumb_side.normalized()
	var z := direction.slide(y).normalized()
	return Basis(y.cross(z), y, z)

func ual_palm(side: String) -> Basis:
	var index := ual_position("index_01_" + side)
	var pinky := ual_position("pinky_01_" + side)
	return palm((index + pinky) * 0.5 - ual_position("hand_" + side), index - pinky)

func aim_ual_hand(name: String, side: String, weight: float) -> void:
	var hand: int = bones[name]
	var prefix := name
	var rest := skeleton.get_bone_global_rest(hand)
	var index := skeleton.get_bone_global_rest(bones[prefix + "Index1"]).origin
	var pinky := skeleton.get_bone_global_rest(bones[prefix + "Pinky1"]).origin
	var target_palm := palm((index + pinky) * 0.5 - rest.origin, index - pinky)
	var desired := ual_palm(side) * target_palm.inverse() * rest.basis
	var parent := skeleton.get_bone_parent(hand)
	var local := skeleton.get_bone_global_pose(parent).basis.inverse() * desired
	var current := skeleton.get_bone_pose_rotation(hand)
	skeleton.set_bone_pose_rotation(hand, current.slerp(local.get_rotation_quaternion(), weight))

# The handle crosses the palm from the little finger toward the index finger.
func grip_sword(blade: Basis) -> Vector3:
	var hand: int = bones.RightHand
	var rest := skeleton.get_bone_global_rest(hand)
	var index := skeleton.get_bone_global_rest(bones.RightHandIndex1).origin
	var pinky := skeleton.get_bone_global_rest(bones.RightHandPinky1).origin
	var rest_palm := palm((index + pinky) * 0.5 - rest.origin, index - pinky)
	var target := skeleton.global_basis.orthonormalized().inverse() * blade.orthonormalized()
	set_global_bone_basis(hand, target * rest_palm.inverse() * rest.basis, 1.0)
	for finger in ["Index", "Middle", "Ring", "Pinky"]:
		var root: String = "RightHand" + finger
		aim(root + "1", root + "2", target.z * 0.67 + target.x * 0.74)
		aim(root + "2", root + "3", target.x * 0.87 - target.z * 0.49)
		aim(root + "3", root + "4", -target.z * 0.96 - target.x * 0.27)
	aim("RightHandThumb1", "RightHandThumb2", target.y * 0.48 + target.x * 0.81 + target.z * 0.32)
	aim("RightHandThumb2", "RightHandThumb3", target.z * 0.88 - target.y * 0.46)
	aim("RightHandThumb3", "RightHandThumb4", target.z * 0.42 - target.y * 0.90)
	var knuckles := hand_position("RightHandIndex1").lerp(hand_position("RightHandPinky1"), 0.5)
	return knuckles + blade.x * 0.027 - blade.z * 0.004

func ual_weapon_basis() -> Basis:
	return skeleton.global_basis.orthonormalized() * ual_palm("r")

func ual_clips() -> PackedStringArray:
	var clips := ual_player.get_animation_list()
	var reset_index := clips.find("RESET")
	if reset_index >= 0:
		clips.remove_at(reset_index)
	return clips

const CLIMB_CLIP := &"ClimbUp_1m_RM"
const CLIMB_HEIGHT := 1.02
const CLIMB_FACE := -0.74

func fit_climb(time: float) -> void:
	# Constraints are authored in the preview actor's facing space.
	var left_grab := smoothstep(0.03, 0.15, time) * (1.0 - smoothstep(0.28, 0.40, time))
	var right_grab := smoothstep(0.01, 0.115, time) * (1.0 - smoothstep(0.18, 0.29, time))
	var wall_push := smoothstep(0.045, 0.12, time) * (1.0 - smoothstep(0.26, 0.33, time))
	var lift := smoothstep(0.17, 0.27, time)
	var hip: int = bones.Hips
	var pelvis := skeleton.get_bone_pose_position(hip)
	pelvis.y -= 0.12 * smoothstep(0.05, 0.12, time) * (1.0 - smoothstep(0.19, 0.33, time)) / SCALE
	if lock_preview_feet:
		pelvis.y -= 0.095 * smoothstep(0.40, 0.50, time) * (1.0 - 0.7 * smoothstep(0.55, 0.67, time)) / SCALE
	skeleton.set_bone_pose_position(hip, pelvis)
	var left_land := smoothstep(0.39, 0.50 if lock_preview_feet else 0.53, time)
	var right_land := smoothstep(0.43, 0.62 if lock_preview_feet else 0.65, time)
	fit_climb_hand("Left", -0.22, left_grab)
	fit_climb_hand("Right", 0.23, right_grab)
	fit_climb_foot("Right", Vector3(0.17, lerpf(0.73, 1.17, lift), CLIMB_FACE + 0.11), Vector3(0, -0.38, -1), wall_push)
	fit_climb_foot("Left", Vector3(-0.11, CLIMB_HEIGHT + 0.104141 * SCALE, -1.76 if lock_preview_feet else -1.92), Vector3(0, -0.83, -1), left_land, true)
	fit_climb_foot("Right", Vector3(0.15, CLIMB_HEIGHT + 0.104141 * SCALE, -1.63), Vector3(0, -0.83, -1), right_land, true)

func fit_climb_hand(side: String, x: float, weight: float) -> void:
	if weight <= 0.0:
		return
	var hand := side + "Hand"
	var target := get_parent_node_3d().to_global(Vector3(x, CLIMB_HEIGHT + 0.07, CLIMB_FACE + 0.055))
	fit_limb(side + "Arm", side + "ForeArm", hand, skeleton.to_local(target), weight)
	blend_aim(hand, hand + "Middle1", Vector3(0, -0.25, 1), weight)

func fit_climb_foot(side: String, ankle: Vector3, toe_direction: Vector3, weight: float, landing: bool = false) -> void:
	if weight <= 0.0:
		return
	var foot: String = side + "Foot"
	var target := get_parent_node_3d().to_global(ankle)
	var pole := Vector3(0.16 if side == "Left" else -0.16, 0.22, 1)
	fit_limb(side + "UpLeg", side + "Leg", foot, skeleton.to_local(target), weight, pole if landing else Vector3.ZERO)
	if landing:
		var index: int = bones[foot]
		var rotation := skeleton.get_bone_global_rest(index).basis
		set_global_bone_basis(index, rotation, weight)
	else:
		blend_aim(foot, side + "ToeBase", Vector3(-toe_direction.x, toe_direction.y, -toe_direction.z), weight)

func blend_aim(name: String, child: String, direction: Vector3, weight: float) -> void:
	var index: int = bones[name]
	var original := skeleton.get_bone_pose_rotation(index)
	aim(name, child, direction)
	skeleton.set_bone_pose_rotation(index, original.slerp(skeleton.get_bone_pose_rotation(index), weight))

func fit_limb(upper_name: String, lower_name: String, end_name: String, target: Vector3, weight: float, pole := Vector3.ZERO) -> void:
	var start := skeleton.get_bone_global_pose(bones[upper_name]).origin
	var joint := skeleton.get_bone_global_pose(bones[lower_name]).origin
	var end := skeleton.get_bone_global_pose(bones[end_name]).origin
	var upper := start.distance_to(joint)
	var lower := joint.distance_to(end)
	var reach := end.lerp(target, weight) - start
	if reach.length_squared() < 0.000001:
		return
	var axis := reach.normalized()
	var distance := clampf(reach.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var along := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var original_bend := (joint - start).slide(axis).normalized()
	var bend := original_bend
	if not pole.is_zero_approx():
		bend = original_bend.lerp(pole.slide(axis).normalized(), smoothstep(0.0, 0.45, weight)).normalized()
	if bend.is_zero_approx():
		bend = Vector3.RIGHT.slide(axis).normalized()
	var elbow := axis * along + bend * sqrt(maxf(0.0, upper * upper - along * along))
	var lower_direction := axis * distance - elbow
	if pole.is_zero_approx():
		aim(upper_name, lower_name, elbow)
		aim(lower_name, end_name, lower_direction)
	else:
		var hinge := bend.cross(axis).normalized()
		align_leg_bone(upper_name, lower_name, elbow, hinge)
		align_leg_bone(lower_name, end_name, lower_direction, hinge)

func align_leg_bone(name: String, child: String, direction: Vector3, hinge: Vector3) -> void:
	var index: int = bones[name]
	var rest := skeleton.get_bone_global_rest(index)
	var child_rest := skeleton.get_bone_global_rest(bones[child])
	var rest_segment := limb_frame(child_rest.origin - rest.origin, Vector3.RIGHT)
	var pose_segment := limb_frame(direction, hinge)
	set_global_bone_basis(index, pose_segment * rest_segment.inverse() * rest.basis, 1.0)

func limb_frame(direction: Vector3, hinge: Vector3) -> Basis:
	var y := direction.normalized()
	var x := hinge.slide(y).normalized()
	return Basis(x, y, x.cross(y))

func set_global_bone_basis(index: int, desired: Basis, weight: float) -> void:
	var parent := skeleton.get_bone_parent(index)
	var local := skeleton.get_bone_global_pose(parent).basis.inverse() * desired
	var current := skeleton.get_bone_pose_rotation(index)
	skeleton.set_bone_pose_rotation(index, current.slerp(local.get_rotation_quaternion(), weight))

var training_anchors := {}
var training_was_attacking := false
var training_was_directional := false
var directional_takeoffs := {}

func plant_roll_exit(direction: Vector3) -> float:
	training_anchors.clear()
	directional_takeoffs.clear()
	training_was_directional = true
	training_was_attacking = false
	var left := skeleton.get_bone_global_pose(bones.LeftFoot).origin
	var right := skeleton.get_bone_global_pose(bones.RightFoot).origin
	var support := "Left" if (left - right).dot(direction) > 0.0 else "Right"
	var index: int = bones[support + "Foot"]
	var foot := skeleton.get_bone_global_pose(index)
	foot.origin.y -= boot_clearance(support)
	training_anchors[support] = skeleton.global_transform * foot
	return 0.5 if support == "Left" else 0.0

func shift_over_support(side: String, weight: float) -> void:
	if not training_anchors.has(side):
		return
	var contact: Transform3D = training_anchors[side]
	var hip: int = bones.Hips
	var position := skeleton.get_bone_pose_position(hip)
	var hip_center := skeleton.get_bone_global_pose(hip).origin
	var toward := skeleton.to_local(contact.origin) - hip_center
	var shift := Vector3(clampf(toward.x * 0.58, -0.18 / SCALE, 0.18 / SCALE),
		-0.052 / SCALE, clampf(toward.z * 0.22, -0.055 / SCALE, 0.055 / SCALE))
	var parent := skeleton.get_bone_parent(hip)
	if parent >= 0:
		shift = skeleton.get_bone_global_pose(parent).basis.inverse() * shift
	skeleton.set_bone_pose_position(hip, position + shift * weight)

func fit_training_feet(phase: float, stride_weight: float, attacking: bool,
		step_direction := Vector3.ZERO, step_cycle := 0.0) -> void:
	var directional := not step_direction.is_zero_approx()
	if training_was_attacking != attacking or training_was_directional != directional:
		training_anchors.clear()
		training_was_attacking = attacking
		training_was_directional = directional
		directional_takeoffs.clear()
	for side in ["Left", "Right"]:
		var sign := 1.0 if side == "Left" else -1.0
		var foot: String = side + "Foot"
		var index: int = bones[foot]
		var current := skeleton.get_bone_global_pose(index)
		var rest := skeleton.get_bone_global_rest(index)
		var swing := maxf(0, cos(phase) * sign)
		var lift := foot_clearance(side) if attacking else swing * stride_weight * 0.15
		var amount := 1.0 - smoothstep(0.018, 0.085, lift)
		var free_target := current.origin
		if not attacking:
			free_target.y = rest.origin.y + lift
		var free_basis := current.basis if attacking else rest.basis
		if directional:
			var cycle := fposmod(step_cycle + (0.0 if side == "Left" else 0.5), 1.0)
			const SWING_END := 0.40
			var swinging := cycle < SWING_END
			var step_phase := cycle / SWING_END if swinging else (cycle - SWING_END) / (1.0 - SWING_END)
			var reach := 0.22 if swinging else lerpf(0.22, -0.22, step_phase)
			free_target = rest.origin + step_direction * reach / SCALE
			var lateral := smoothstep(0.30, 0.85, absf(step_direction.x))
			var outward := signf(rest.origin.x)
			free_target.x += rest.origin.x * 0.29 + outward * (0.075 / SCALE) * lateral
			var other := "Right" if side == "Left" else "Left"
			if lateral > 0.0 and training_anchors.has(other):
				var other_plant: Transform3D = training_anchors[other]
				var other_x := skeleton.to_local(other_plant.origin).x
				var gap := (free_target.x - other_x) * outward
				free_target.x += outward * maxf(0.0, 0.26 / SCALE - gap) * lateral
			free_target.z += (0.14 if side == "Left" else -0.11) / SCALE
			free_target.y = current.origin.y - boot_clearance(side)
			if swinging:
				if not directional_takeoffs.has(side):
					var grounded := current.origin
					grounded.y = free_target.y
					var takeoff: Transform3D = training_anchors.get(side, skeleton.global_transform * Transform3D(rest.basis, grounded))
					directional_takeoffs[side] = takeoff.origin
				var start := skeleton.to_local(directional_takeoffs[side])
				free_target = start.lerp(free_target, smoothstep(0.0, 1.0, step_phase))
				free_target.y += sin(PI * step_phase) * 0.15 / SCALE
			else:
				directional_takeoffs.erase(side)
			lift = 0.0
			amount = 0.0 if swinging else 1.0
		if amount <= 0.0:
			training_anchors.erase(side)
		elif not training_anchors.has(side):
			var ground := free_target
			ground.y -= lift
			training_anchors[side] = skeleton.global_transform * Transform3D(free_basis, ground)
		if training_anchors.has(side):
			var world_anchor: Transform3D = training_anchors[side]
			var anchor := skeleton.global_transform.affine_inverse() * world_anchor
			var thigh := skeleton.get_bone_global_pose(bones[side + "UpLeg"]).origin
			var upper := skeleton.get_bone_rest(bones[side + "Leg"]).origin.length()
			var lower := skeleton.get_bone_rest(index).origin.length()
			var twisted := free_basis.get_rotation_quaternion().angle_to(anchor.basis.get_rotation_quaternion())
			if thigh.distance_to(anchor.origin) < upper + lower - 0.008 and twisted < (0.92 if directional else 0.64):
				free_target = free_target.lerp(anchor.origin, amount)
				free_basis = free_basis.slerp(anchor.basis, amount)
			else:
				training_anchors.erase(side)
		var pole := Vector3(0.15 * sign, 0.20, 1)
		fit_limb(side + "UpLeg", side + "Leg", foot, free_target, 1.0, pole)
		set_global_bone_basis(index, free_basis, 1.0)
