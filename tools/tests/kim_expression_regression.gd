extends SceneTree
## The v2 asset must deform the face without changing the body, and each
## instance owns its material state. Exercise notice, speech, hit and recovery.
const MAIN = preload("res://scenes/main.tscn")
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error("KIM_EXPRESSION_CHECK: " + message)
func run() -> void:
	var game = MAIN.instantiate()
	root.add_child(game)
	game._automated_run = true
	game._resume()
	var boss = game.world.opening_boss
	var rig = boss._rig_adapter
	var mesh: ArrayMesh = rig._face_mesh.mesh
	check(mesh.get_blend_shape_count() == 4, "missing facial morphs")
	var changed := 0
	for surface in mesh.get_surface_count():
		var base: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for shape: Array in mesh.surface_get_blend_shape_arrays(surface):
			var positions: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
			for i in base.size():
				if positions[i].distance_to(base[i]) > .00001:
					changed += 1
					check(base[i].y > 1.77, "expression deforms body below face")
	check(changed > 100, "morphs have no face movement")
	var source := mesh.surface_get_material(0) as ShaderMaterial
	check(rig._face_material != source, "shared source material mutated")
	boss.opening_phase = "peek"
	for i in 10: rig._update_face(1.0/60.0)
	check(rig._face_mesh.get_blend_shape_value(1) > .7, "notice not visible")
	boss.opening_phase = "work"
	boss._talk_time = 1.0
	boss._mouth_open = .7
	for i in 10: rig._update_face(1.0/60.0)
	check(rig._face_mesh.get_blend_shape_value(0) > .7, "speech not visible")
	check(float(rig._face_material.get_shader_parameter("mouth_open")) > .7, "mouth interior not driven")
	var shared_value = source.get_shader_parameter("mouth_open")
	check(shared_value == null or shared_value == 0.0, "shared material state leaked")
	boss._talk_time = 0.0
	rig.react_to_hit(Vector3(0,0,7), boss.global_position + Vector3.UP*1.8)
	for i in 5: rig._update_face(1.0/60.0)
	check(rig._face_mesh.get_blend_shape_value(1) > .5, "hit expression missing")
	for i in 120: rig._update_face(1.0/60.0)
	check(rig._face_mesh.get_blend_shape_value(1) < .01 and rig._face_mesh.get_blend_shape_value(0) < .01, "expression stuck after recovery")
	game.sound.stop_all()
	print("KIM_EXPRESSION_REGRESSION_OK" if failures.is_empty() else "KIM_EXPRESSION_REGRESSION_FAILED")
	quit(0 if failures.is_empty() else 1)
