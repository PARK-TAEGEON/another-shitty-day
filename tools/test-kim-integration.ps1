[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$GodotPath, [string]$EvidencePath='validation/kim-integration')
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'godot-common.ps1')
$executable=Resolve-DeskBreakerGodot -GodotPath $GodotPath
$projectPath=Join-Path (Split-Path -Parent $PSScriptRoot) 'game'
$null=New-Item -ItemType Directory -Force $EvidencePath
$summary=@()
$null=Invoke-DeskBreakerGodot -Executable $executable -Arguments @('--headless','--path',$projectPath,'--editor','--import')
$checks=@('wall_throw_regression','opening_reaction_regression','boss_approach_regression','boss_lecture_regression','hand_motion_regression','npc_office_behavior_regression','property_damage_regression','social_damage_regression','office_layout_regression','floor_transition_regression','minimal_hud_regression','ui_stars_result_regression','star_pill_alignment_regression','ceo_hold_regression','police_hold_regression','police_arrival_regression','police_arrival_damage_regression','kim_demo_integration','hit_feel_regression')
foreach($mode in @('default','health-only','legacy')) {
    $flags=@()
    if($mode -eq 'health-only') {$flags=@('--kim-health-only')}
    if($mode -eq 'legacy') {$flags=@('--kim-legacy')}
    foreach($test in $checks) {
        Write-Host ("RUN {0} {1}" -f $mode, $test)
        $result=Invoke-DeskBreakerGodot -Executable $executable -Arguments (@('--headless','--fixed-fps','60','--path',$projectPath,'--script',(Join-Path $PSScriptRoot "tests/$test.gd"),'--')+$flags)
        $result | Set-Content -LiteralPath (Join-Path $EvidencePath "$mode-$test.txt") -Encoding utf8
        $marker=$test.ToUpper()+'_OK'
        if($result -notmatch $marker) {throw "Missing marker $marker in $mode"}
        $summary+=@{mode=$mode;test=$test;result='PASS'}
    }
}
foreach($test in @('kim_rig_regression','kim_restart_regression','hit_flight_obstacle_regression','kim_expression_regression','kim_shoe_floor_regression','kim_landing_pose_regression')) {
    $mode='default'
    $flags=@()
    if($test -eq 'kim_rig_regression') {
        $mode='rig-31'
        $flags=@('--kim-rig')
    }
    Write-Host ("RUN {0} {1}" -f $mode, $test)
    $testFps=if($test -eq 'kim_landing_pose_regression') {'30'} else {'60'}
    $result=Invoke-DeskBreakerGodot -Executable $executable -Arguments (@('--headless','--fixed-fps',$testFps,'--path',$projectPath,'--script',(Join-Path $PSScriptRoot "tests/$test.gd"),'--','--report',(Join-Path $EvidencePath 'physics.json'))+$flags)
    $result | Set-Content -LiteralPath (Join-Path $EvidencePath "$test.txt") -Encoding utf8
    if($result -notmatch ($test.ToUpper()+'_OK')) {throw "Missing marker $test"}
    $summary+=@{mode=$mode;test=$test;result='PASS'}
}
# Kick flight pose and landing. Two explicit modes, not the 3-mode loop: the
# 50-bone default and the 31-bone rig. The procedural --kim-legacy model has no
# scripted pose to check. The office landing test runs at 30 fps, the frame rate
# of the flight-pose evidence captures it reproduces. All four runs execute even
# when one fails; the block then fails with the list.
$poseFailures=@()
foreach($run in @(@{mode='default';flags=@()}, @{mode='rig-31';flags=@('--kim-rig')})) {
    foreach($case in @(@{test='kim_flight_pose_regression';fps='60'}, @{test='kim_landing_floor_regression';fps='30'})) {
        $test=$case.test
        Write-Host ("RUN {0} {1}" -f $run.mode, $test)
        try {
            $result=Invoke-DeskBreakerGodot -Executable $executable -Arguments (@('--headless','--fixed-fps',$case.fps,'--path',$projectPath,'--script',(Join-Path $PSScriptRoot "tests/$test.gd"),'--')+$run.flags)
            $result | Set-Content -LiteralPath (Join-Path $EvidencePath ("{0}-{1}.txt" -f $run.mode, $test)) -Encoding utf8
            if($result -notmatch ($test.ToUpper()+'_OK')) {throw "Missing marker $test in $($run.mode)"}
            $summary+=@{mode=$run.mode;test=$test;result='PASS'}
        } catch {
            Write-Host ("FAIL {0} {1}: {2}" -f $run.mode, $test, $_)
            $summary+=@{mode=$run.mode;test=$test;result='FAIL'}
            $poseFailures+=("{0} {1}" -f $run.mode, $test)
        }
    }
}
$summary | ConvertTo-Json | Set-Content (Join-Path $EvidencePath 'summary.json') -Encoding utf8
if($poseFailures.Count -gt 0) {throw ("Flight-pose/landing checks failed: " + ($poseFailures -join ', '))}
Write-Host ("KIM_INTEGRATION_MATRIX_OK: 3 modes x {0} regressions, plus rig, reload, flight, flight-pose and office landing-floor (50-bone, 31-bone) checks" -f $checks.Count)
