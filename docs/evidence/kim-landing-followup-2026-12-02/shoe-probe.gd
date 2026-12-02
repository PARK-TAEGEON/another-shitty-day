extends RefCounted
## Full skinned shoe vertices, not collision-box corners or an idealised sole.
var rig
var floor_body: StaticBody3D
var floor_top := NAN
var floor_path := ""
var samples := {"L": [], "R": []}
var bind_bones: Array[int] = []
var bind_poses: Array[Transform3D] = []
var physical := {}

func setup(adapter, player = null, reference_floor: StaticBody3D = null) -> void:
	rig = adapter
	var sk: Skeleton3D = rig.skeleton
	for body: PhysicalBone3D in rig.bodies:
		physical[sk.find_bone(body.bone_name)] = body
	var mesh_node := rig.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skin := mesh_node.skin
	for i in skin.get_bind_count():
		bind_bones.append(sk.find_bone(skin.get_bind_name(i)))
		bind_poses.append(skin.get_bind_pose(i))
	for surface in mesh_node.mesh.get_surface_count():
		if mesh_node.mesh.surface_get_material(surface).resource_name != "Leather and eyes": continue
		var arrays := mesh_node.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var stride := joints.size() / vertices.size()
		for i in vertices.size():
			if vertices[i].y > .18: continue
			var best := 0
			for k in stride:
				if weights[i*stride+k] > weights[i*stride+best]: best = k
			var bone := sk.get_bone_name(bind_bones[joints[i*stride+best]])
			if bone in ["Foot.L", "Foot.R"]:
				samples[bone.get_slice(".",1)].append({"point":vertices[i], "binds":joints.slice(i*stride,(i+1)*stride), "weights":weights.slice(i*stride,(i+1)*stride)})
	if reference_floor != null:
		floor_body = reference_floor
		var cs := floor_body.get_child(0) as CollisionShape3D
		floor_top = (floor_body.global_transform * cs.transform * Vector3(0,(cs.shape as BoxShape3D).size.y*.5,0)).y
		floor_path = str(floor_body.get_path())
		return
	var at: Vector3 = player.global_position
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.2, at+Vector3.DOWN*3.0, 1)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not hit.collider is StaticBody3D: return
	floor_body = hit.collider
	for child in floor_body.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			var box: Transform3D = floor_body.global_transform * child.transform
			var top: float = (box * Vector3(0,child.shape.size.y*.5,0)).y
			if absf(top-hit.position.y) < .00001:
				floor_top = top
				floor_path = str(floor_body.get_path())

func measure(render_pose: bool) -> Dictionary:
	var sk: Skeleton3D = rig.skeleton
	var transforms: Array[Transform3D] = []
	for i in bind_bones.size():
		var bone := bind_bones[i]
		var world_pose: Transform3D = sk.global_transform * sk.get_bone_global_pose(bone)
		if not render_pose and physical.has(bone):
			var body: PhysicalBone3D = physical[bone]
			var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
			world_pose = state.transform * body.body_offset.affine_inverse()
		transforms.append(world_pose * bind_poses[i])
	var result := {"frame":Engine.get_process_frames(),"step":Engine.get_physics_frames(),"floor_contact":false,"max_linear_m_s":0.0,"max_angular_rad_s":0.0,"flying":rig._flight_active,"flight_u":rig._flight_elapsed/rig._flight_duration}
	for side in ["L","R"]:
		var low := INF
		for sample: Dictionary in samples[side]:
			var point := Vector3.ZERO
			for k in sample.binds.size():
				if sample.weights[k] > 0.0: point += (transforms[sample.binds[k]] * sample.point) * sample.weights[k]
			low = minf(low,point.y)
		result[side] = {"lowest_m":low,"depth_m":maxf(0.0,floor_top-low)}
	for body: PhysicalBone3D in rig.bodies:
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		result.max_linear_m_s = maxf(result.max_linear_m_s,state.linear_velocity.length())
		result.max_angular_rad_s = maxf(result.max_angular_rad_s,state.angular_velocity.length())
		for k in state.get_contact_count():
			if state.get_contact_collider_id(k) == floor_body.get_instance_id(): result.floor_contact = true
	var pelvis: PhysicalBone3D = rig.bodies[0]
	var chest: PhysicalBone3D = rig.bodies[1]
	var axis: Vector3 = (chest.global_position-pelvis.global_position).normalized()
	result.torso_vertical = absf(axis.dot(Vector3.UP))
	result.pelvis_y_m = pelvis.global_position.y
	return result
