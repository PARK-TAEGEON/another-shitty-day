extends SceneTree
## One uninterrupted replay in the production office. Run with --fixed-fps 30.
## The replay looks around through the player's normal yaw/pitch controls.
const MAIN = preload("res://scenes/main.tscn")
const MODEL := "res://assets/rig_slice/boss_kim_game.glb"
const CAPTURE_FPS := 30
const DOWN_REVIEW_FRAMES := 12 * CAPTURE_FPS
const EXPECTED_CLIPS := ["Idle", "Walk", "Idle_Talking"]
const OPENING_LINES := ["왜 그래?", "뭐야 무슨 소리야?", "이게 무슨 짓이지?"]

var _review_target := Vector3.ZERO
var output := ""
var frame_number := 0
var probe = preload("shoe-probe.gd").new()
var physics_rows: Array = []
var render_rows: Array = []
var measure_output := ""
var first_contact_step := -1
var rest_step := -1
var stable_steps := 0
var previous_step := 0
var saw_flight := false
var handoff_step := -1
var shoe_view: SubViewport
var shoe_camera: Camera3D
var measurement_valid := true
var player
var kim
var rig
var contacts: Array[String] = []
var post_hit_states: Array[String] = []
var lines: Array[String] = []
var gestures: Dictionary = {}
var clips: Dictionary = {}
var states: Dictionary = {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): output = arg.trim_prefix("--capture-dir=")
		if arg.begins_with("--measure-output="): measure_output = arg.trim_prefix("--measure-output=")
	if output != "": DirAccess.make_dir_recursive_absolute(output)
	physics_frame.connect(_measure_physics)
	process_frame.connect(_save_frame)
	call_deferred("_capture")

func _look_towards(target: Vector3, weight: float) -> void:
	var d: Vector3 = target - player.camera.global_position
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-d.x, -d.z), weight)
	player._pitch = lerpf(player._pitch, atan2(d.y, Vector2(d.x, d.z).length()), weight)

func _capture() -> void:
	if false:
		push_error("Capturing the office requires a renderer.")
		quit(1)
		return
	change_scene_to_packed(MAIN)
	await scene_changed
	var game = current_scene
	var world = game.world
	player = game.player
	kim = world.opening_boss
	rig = kim._rig_adapter
	await physics_frame
	probe.setup(rig,player)
	if is_nan(probe.floor_top):
		push_error("Missing physical floor")
		quit(1)
		return
	rig.simulator.modification_processed.connect(_measure_render)
	if output != "" and DisplayServer.get_name() != "headless":
		shoe_view = SubViewport.new()
		shoe_view.size = Vector2i(960,540)
		shoe_view.world_3d = rig.get_world_3d()
		shoe_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(shoe_view)
		shoe_camera = Camera3D.new()
		shoe_camera.fov = 55
		shoe_camera.near = .02
		shoe_view.add_child(shoe_camera)
		shoe_camera.make_current()
	var model: Node3D
	if is_instance_valid(rig):
		for child: Node in rig.get_children():
			if child.scene_file_path == MODEL:
				model = child
	if model == null or rig.skeleton.get_bone_count() != 50 or not model.is_visible_in_tree():
		push_error("Office capture requires the visible 50-bone boss_kim_game.glb. Pass -- --kim-v2.")
		quit(1)
		return
	var punch_frame := -1
	var kick_frame := -1
	var down_frames := 0
	var sidestep_frames := 0
	game._automated_run = true
	game._resume()
	world.scene_dialogue.connect(func(_who, line, _duration, _source): lines.append(line))
	player.contact_finished.connect(func(kind, target):
		if target == kim:
			contacts.append(kind)
			post_hit_states.append(kim.state))
	for frame in range(45 * CAPTURE_FPS):
		if frame == CAPTURE_FPS:
			player.perform_action("slam")
		var t: float = world.opening_elapsed
		if world.opening_started:
			if t < 1.1:
				_look_towards(world.opening_coworker.global_position + Vector3.UP * 1.25, 0.14)
			elif kim.state == "down":
				_look_towards(_review_target, 0.24)
			else:
				var level := 1.50 if punch_frame < 0 else 1.20
				_look_towards(kim.global_position + Vector3.UP * level, 0.18)
		if world.boss_lecture_finished and punch_frame < 0 and gestures.size() == 3:
			punch_frame = frame
			player.perform_action("punch")
		if frame == 605:
			kick_frame = frame
			_review_target = kim.global_position - player.global_basis.z * 2.5 + Vector3.UP * .6
			if is_instance_valid(shoe_camera):
				var ground: Vector3 = _review_target - Vector3.UP * .6 - player.global_basis.z * 1.4
				shoe_camera.global_position = ground + player.global_basis.x * 2.2 + player.global_basis.z * .5 + Vector3.UP * .35
				shoe_camera.look_at(ground + Vector3.UP*.3,Vector3.UP)
			player.perform_action("kick")
		var motion: String = rig.animation.current_animation
		if motion != "" and not clips.has(motion):
			clips[motion] = frame
		if kim.boss_lecture_gesture != "" and not gestures.has(kim.boss_lecture_gesture):
			gestures[kim.boss_lecture_gesture] = frame
		if not states.has(kim.opening_phase):
			states[kim.opening_phase] = frame
		if kim.state == "down" and rig.ragdoll_active:
			down_frames += 1
			if down_frames >= DOWN_REVIEW_FRAMES:
				break
		await process_frame

	Input.action_release("move_forward")
	Input.action_release("move_right")
	var valid: bool = (lines.slice(0, 3) == OPENING_LINES and gestures.size() == 3
		and clips.has_all(EXPECTED_CLIPS) and states.has_all(["peek", "approach"])
		and contacts == ["punch", "kick"] and post_hit_states[0] != "down"
		and post_hit_states[1] == "down" and down_frames >= DOWN_REVIEW_FRAMES)
	print("KIM_OFFICE_CAPTURE ", JSON.stringify({"model": model.scene_file_path,
		"bones": rig.skeleton.get_bone_count(), "clip_first_frame": clips,
		"phase_first_frame": states, "gesture_first_frame": gestures, "dialogue": lines,
		"punch_frame": punch_frame, "kick_frame": kick_frame, "kim_hit_by": contacts,
		"post_hit_states": post_hit_states, "ragdoll_frames": down_frames, "valid": valid}))
	_write_measurement()
	game.sound.stop_all()
	quit(0 if valid and measurement_valid else 1)

func _save_frame() -> void:
	frame_number += 1
	if frame_number < 590: return
	if output == "" or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(output.path_join("f%05d.jpg" % frame_number), .92)
	if is_instance_valid(shoe_view) and frame_number >= 600:
		shoe_view.get_texture().get_image().save_jpg(output.path_join("s%05d.jpg" % frame_number), .95)

func _measure_physics() -> void:
	if not is_instance_valid(rig) or not rig.ragdoll_active or rig._starting: return
	var row: Dictionary = probe.measure(false)
	physics_rows.append(row)
	if row.flying: saw_flight = true
	if saw_flight and not row.flying and handoff_step < 0: handoff_step = row.step
	if handoff_step >= 0 and first_contact_step < 0 and row.floor_contact: first_contact_step = row.step
	var dt_steps: int = maxi(1,int(row.step)-previous_step)
	previous_step = row.step
	if first_contact_step >= 0 and not row.flying and row.max_linear_m_s < .05 and row.max_angular_rad_s < .10:
		stable_steps += dt_steps
	else: stable_steps = 0
	if rest_step < 0 and stable_steps >= 30: rest_step = row.step

func _measure_render() -> void:
	if is_instance_valid(rig) and rig.ragdoll_active and not rig._starting: render_rows.append(probe.measure(true))

func _write_measurement() -> void:
	var report := {"floor_top_m":probe.floor_top,"floor_path":probe.floor_path,"vertices":{"L":probe.samples.L.size(),"R":probe.samples.R.size()},"handoff_step":handoff_step,"first_contact_step":first_contact_step,"rest_step":rest_step,"physics_hz":Engine.physics_ticks_per_second,"physics":physics_rows,"render":render_rows}
	var f := FileAccess.open(measure_output,FileAccess.WRITE)
	f.store_string(JSON.stringify(report))
	print("LANDING_MEASUREMENT ",JSON.stringify(report.merged({"physics":[],"render":[]},true)))
