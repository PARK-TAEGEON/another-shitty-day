extends "../../docs/evidence/kim-landing-followup-2026-12-02/capture.gd"
## Production office, original opening + punch + f605 kick, no placement hack.
func _write_measurement() -> void:
	var problems: Array[String] = []
	if rest_step < 0: problems.append("no rest within the 12 second review")
	if first_contact_step < 0: problems.append("no landing floor contact")
	var peak := {"L":0.0,"R":0.0}
	var at_rest := {}
	for row: Dictionary in physics_rows:
		if row.step < first_contact_step or (rest_step >= 0 and row.step > rest_step): continue
		for side in ["L","R"]: peak[side] = maxf(peak[side],row[side].depth_m)
		at_rest = row
	for side in ["L","R"]:
		if peak[side] > .0001: problems.append("%s actual shoe entered the floor by %.6f m" % [side,peak[side]])
	if not at_rest.is_empty() and at_rest.torso_vertical > .35:
		problems.append("torso remained too upright at rest: %.4f" % at_rest.torso_vertical)
	measurement_valid = problems.is_empty()
	print("KIM_LANDING_POSE ",JSON.stringify({"rest_step":rest_step,"landing_step":first_contact_step,"peak_m":peak,"torso_vertical":at_rest.get("torso_vertical",-1)}))
	for message in problems: push_error("KIM_LANDING_POSE_CHECK: "+message)
	print("KIM_LANDING_POSE_REGRESSION_OK" if measurement_valid else "KIM_LANDING_POSE_REGRESSION_FAILED")
