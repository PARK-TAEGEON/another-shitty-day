extends "kim_flight_pose_regression.gd"
## Actual skinned shoe vertices at every physics state, including the first
## impact after hand-off. Complements the older conservative 8-corner test.
const PROBE = preload("../../docs/evidence/kim-landing-followup-2026-12-02/shoe-probe.gd")
const SHOE_TOLERANCE_M := .0001 # 0.1 mm numerical tolerance, not centimetre slop.
var stage: Node3D
var probes := {}
var seen_flight := {}
var peaks := {"L":0.0,"R":0.0}
var label := ""
func run() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	_solid(stage,Vector3(0,-.15,0),Vector3(80,.3,80))
	physics_frame.connect(_sample_actual_shoes)
	for fixture in ["ledge","wall"]:
		label = fixture
		peaks = {"L":0.0,"R":0.0}
		await _case(stage,fixture,true)
		print("KIM_SHOE_FLOOR ",JSON.stringify({"case":fixture,"peak_m":peaks,"tolerance_m":SHOE_TOLERANCE_M}))
		for side in ["L","R"]: check(peaks[side] <= SHOE_TOLERANCE_M,"%s %s shoe below physical floor by %.6f m" % [fixture,side,peaks[side]])
	print("KIM_SHOE_FLOOR_REGRESSION_OK" if failures.is_empty() else "KIM_SHOE_FLOOR_REGRESSION_FAILED")
	quit(0 if failures.is_empty() else 1)
func _sample_actual_shoes() -> void:
	for actor in stage.get_children():
		if not actor is CharacterBody3D: continue
		var rig = actor._rig_adapter
		if not is_instance_valid(rig) or not rig.ragdoll_active or rig._starting: continue
		var id: int = rig.get_instance_id()
		if not probes.has(id):
			var probe = PROBE.new()
			probe.setup(rig,null,stage.get_child(0))
			probes[id] = probe
		if rig._flight_active:
			seen_flight[id] = true
			return
		if not seen_flight.has(id): return
		var row: Dictionary = probes[id].measure(false)
		for side in ["L","R"]: peaks[side] = maxf(peaks[side],row[side].depth_m)
