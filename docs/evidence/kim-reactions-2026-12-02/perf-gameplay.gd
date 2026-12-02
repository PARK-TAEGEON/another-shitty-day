extends SceneTree
var times: Array[float] = []
var game
var started := 0
var last := 0
var slam := false
var kicked := false
var output := ""
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--perf-output="): output = arg.trim_prefix("--perf-output=")
	call_deferred("run")
func run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game = current_scene
	game._automated_run = true
	game._resume()
	started = Time.get_ticks_usec()
	last = started
	process_frame.connect(tick)
func tick() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := float(now - started) / 1000000.0
	if elapsed > 2.0: times.append(float(now - last) / 1000.0)
	last = now
	if elapsed > 3.0 and not slam:
		slam = true
		game.player.perform_action("slam")
	if game.world.boss_lecture_finished:
		var kim = game.world.opening_boss
		var d: Vector3 = kim.global_position + Vector3.UP * 1.2 - game.player.camera.global_position
		game.player.rotation.y = atan2(-d.x, -d.z)
		game.player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
		if not kicked:
			kicked = true
			game.player.perform_action("kick")
	if elapsed < 40.0: return
	process_frame.disconnect(tick)
	var sum := 0.0
	for x in times: sum += x
	var sorted := times.duplicate()
	sorted.sort()
	var report := {"duration_s": elapsed,"sample_frames": times.size(),"mean_fps": times.size()*1000.0/sum,"p50_ms":sorted[int(sorted.size()*0.5)],"p95_ms":sorted[int(sorted.size()*0.95)],"p99_ms":sorted[int(sorted.size()*0.99)],"max_ms":sorted[-1],"frames_over_33ms":times.filter(func(x):return x>33.333).size(),"renderer":RenderingServer.get_video_adapter_name(),"viewport":str(root.size),"vsync":DisplayServer.window_get_vsync_mode(),"max_fps":Engine.max_fps,"kick_input":kicked,"kim_state":game.world.opening_boss.state,"damage":game.score,"samples_ms":times}
	var f := FileAccess.open(output, FileAccess.WRITE)
	f.store_string(JSON.stringify(report,"  "))
	print("WINDOWS_REALTIME_PERF ",JSON.stringify(report.merged({"samples_ms":[]},true)))
	quit()
