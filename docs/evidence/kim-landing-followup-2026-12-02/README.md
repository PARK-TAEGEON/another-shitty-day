# 김 팀장 착지·신발 후속 — PR16 기준 전후 검증

2026-12-02 KST. **IMPLEMENTED / 아래 Windows·회귀 범위 VERIFIED / 최종 아트·손맛 승인 전.**

## 영상과 실행 기준

- [착지~정지 좌우 비교 MP4](kim-landing-before-after.mp4): **12.666667초, 30fps, 2,099,886 bytes**, 왼쪽 PR16 `81d6ec2`, 오른쪽 최종 `183e650`.
- [같은 영상의 착지·신발 확대 MP4](kim-shoes-before-after.mp4): **11.066667초, 30fps, 710,378 bytes**. 위 영상을 같은 영역으로 자르고 확대했다. 별도 입력·다른 착지 영상이 아니다.
- 절대 공통 경로: `C:/Users/Admin/orca/workspaces/another-shitty-day-windows-qa/kim-reactions/docs/evidence/kim-landing-followup-2026-12-02/`.

시작 시 PR16은 **OPEN, HEAD `81d6ec251906e7dd5fcc5ee033efd99e3d5f1c76`, CI 두 개 성공, 미병합**이었다. 따라서 새 PR을 만들지 않고 같은 PR16 브랜치에 후속 커밋 `7fb842d`와 최종 런타임 **`183e650`**을 추가했다. PR14/15 의존 관계와 기존 표정 개선·과거 증거는 보존했다. 기존 `asd-windows-qa` workspace는 읽기만 했으며 병합·공개 공유 링크 생성은 하지 않았다.

## 같은 조건의 촬영

공식 Windows Godot **4.7.2.stable.official.ed1daf0bf**, GTX1660 SUPER / GL Compatibility, 본편 1280×720, `--fixed-fps 30`. 원래 PR16 영상의 `main.tscn`, 초기 위치, 플레이어 시선 제어, slam f30 → punch f560 → kick **f605**, 세 잔소리와 실제 공격 판정을 그대로 사용했다. NPC 위치·체력·바닥 높이는 바꾸지 않았다. 발차기 이후의 주 카메라는 같은 월드 목표를 본다. 좌우는 같은 프레임 번호를 맞췄으며 속도 변경·보간·생성 프레임은 없다. 무음 영상이다.

왼쪽은 PR16 게임을 `git archive 81d6ec2 game`으로 이 작업 공간의 ignored `validation/kim-landing-followup/before-project/`에 추출한 뒤 촬영했다. 원본 adapter가 PR16 blob과 바이트 단위로 같은 것도 확인했다. 새 추출본의 첫 import가 폰트 처리 중 종료되어, 같은 PR16 game 소스로 이미 검증된 로컬 `.godot` import cache를 복사해 실행했다. 기존 QA workspace의 캐시는 수정하지 않았다.

영상 왼쪽의 원본은 **`before-camera/` 프레임과 `before-final.json`**, 오른쪽은 **`after-final95/` 프레임과 `after-final95.json`**이다. 저장소에서는 이 두 JSON을 각각 [before-main.json](checks/before-main.json), [after-main.json](checks/after-main.json)으로 보존한다. 로그의 f605 kick, punch→concern/kick→down, 360프레임 관찰, `valid=true`를 확인했다. 확대 영상은 이 주 영상에서만 파생한다. 실험용 별도 저각 카메라의 서로 다른 구도를 좌우 비교에 섞지 않았다.

원본의 앉은 자세는 반복 재생마다 항상 같지는 않았다. 같은 입력에서도 원본이 더 뒤로 눕거나 관통이 0인 실행이 있었다. 히트스톱이 벽시계로 끝나 렌더 readback/부하에 따라 일부 물리 시점이 달라지는 기존 특성이다. 이번 영상은 실제로 앉은 구간을 재현한 원본과 최종판의 **동일 장면·주 카메라·입력·속도** 비교이며, 모든 실행이 결정적으로 같은 궤적을 따른다는 주장은 아니다. 다른 실행의 큰 침투를 주 영상 수치로 대체하지 않았다.

## 측정 방법과 정의

- 기준은 사무실의 **실제 StaticBody3D 바닥 상자 윗면**: `y = -0.0199999958276749 m`. 플레이어 발 아래의 ray hit 및 충돌 상자 변환/높이로 찾았다. 단순히 y=0을 가정하지 않는다. 각 JSON에 바닥 path를 기록했다.
- 각 신발 **1,719개, 총 3,438개 원본 메시 정점**과 해당 Skin bind/가중치를 사용한다. 표시된 Skeleton의 물리 modifier 완료 콜백에서 모든 정점을 스키닝해 실제 렌더 포즈의 최저점을 구한다. 가려진 면과 뒤쪽 면도 포함한 메시 지오메트리 계측이며, 픽셀 색상이나 이상화한 8개 밑창 모서리 계측이 아니다. 표정 morph는 얼굴에만 있어 신발 위치에 영향을 주지 않는다.
- 매 **60Hz 물리 상태**에서도 동일 정점을 실제 물리 본 변환으로 스키닝해 별도 기록한다. 두 스트림을 구분하며 서로 다른 값 중 유리한 값을 고르지 않는다. 각 JSON은 프레임/스텝, L/R 최저 높이·깊이, 비행 여부, 속도, 몸통 방향을 모두 남긴다.
- 깊이: `max(0, 바닥 윗면 - 신발 최저 정점 높이)`, 원시 단위 **m**, 아래 표는 **mm**. 음수 깊이를 0보다 좋은 성적으로 사용하지 않는다. 별도로 양의 바닥 이격도 공개한다.
- **착지 시작**: scripted flight를 실제로 거친 뒤 물리 인계가 끝나고, 김 팀장의 어느 물리 본이든 그 바닥에 처음 접촉한 물리 스텝. 비행 전에 발이 바닥에 닿은 상태는 제외한다.
- **정지**: 모든 15개 본의 선속도 <0.05m/s 및 각속도 <0.10rad/s가 **연속 30 물리 스텝(0.5초)** 유지된 마지막 스텝. 가장 가까운 직전 렌더 표본을 정지 렌더 값으로 쓴다. 영상은 정지 뒤에도 계속 관찰한다.
- 수치 허용오차는 **0.1mm (`0.0001m`)**다. 이는 부동소수/콜백 시점 차이를 위한 새 엄격 검사이며 기존 cm 단위 한도를 올리지 않았다. 원값은 반올림 전 JSON에 있다. 0은 표본에서 양의 침투가 검출되지 않았다는 뜻이지 모든 가능한 조건의 완전한 수학적 0 보증이 아니다.

## 주 비교 영상의 신발별 원값과 실제 감소량

**이 표의 전후는 위 MP4를 만든 두 실행의 렌더 포즈 계측이다.** 감소량은 전−후이며, 값이 같으면 그대로 0이다.

| 신발 / 구분 | 수정 전 원값 (mm) | 수정 후 원값 (mm) | 실제 감소량 전−후 (mm) |
|---|---:|---:|---:|
| 왼발 최대, 착지~정지 | 0.0956505537033081 | 0 | **+0.0956505537033081** |
| 왼발 정지 시 | 0 | 0 | **0 — 감소 없음** |
| 오른발 최대, 착지~정지 | 0 | 0 | **0 — 감소 없음** |
| 오른발 정지 시 | 0 | 0 | **0 — 감소 없음** |

왼발 최대 차이는 **0.1mm 허용오차 안**이다. 따라서 이 사무실 영상에서 cm 단위 침투가 크게 개선됐다고 주장하지 않는다. 별도 60Hz 물리 정점 스트림의 왼발 최대는 전 `0.101014971733093mm` → 후 `0mm`, 오른발은 전후 `0mm`다. 렌더와 물리 값 차이도 숨기지 않는다. [재계산 요약](checks/summary.json), [측정·표 생성 코드](analyse.cjs), [스키닝 probe](shoe-probe.gd).

정지 시 실제 신발 최저점의 **바닥 위 이격**은 전 L `0.00429mm` / R `13.04273mm`, 후 L `20.95875mm` / R `15.30609mm`다. 다리를 뻗어 누운 자세에서 신발이 모두 바닥에 밀착하는 것은 아니다. 이 잔여 이격을 관통 감소량에 합산하거나 완전한 발 접지로 표현하지 않는다. 루트/시각 모델을 일괄 올리는 코드는 추가하지 않았다.

## 별도의 동일 벽 fixture — 큰 침투 재현과 회귀 방지

같은 테스트 무대·초기 위치·`Vector3(13,2,0)` kick·60Hz에서 새 `kim_shoe_floor_regression`을 PR16 원본과 최종판에 동일하게 적용했다. 실제 신발 정점을 **인계 직후부터 첫 바닥 충돌·정지 관찰 끝까지 매 물리 상태**에서 검사한다. 기존 검사는 8개 모서리와 착지 후 늦은 구간 위주여서 첫 순간을 놓칠 수 있었다.

| 벽 fixture 최대 / 실제 정점 | PR16 전 (mm) | 최종 후 (mm) | 실제 감소량 (mm) |
|---|---:|---:|---:|
| 왼발 | 21.1222097277641 | 0 | **+21.1222097277641** |
| 오른발 | 3.04248183965683 | 0 | **+3.04248183965683** |

[원본 실패 로그](checks/shoe-wall-before.txt), [최종 로그](checks/shoe-wall-after.txt). 원본 wall은 기존 8초 정지 검사도 실패하므로 그 끝의 깊이를 ‘원본 정지 시 깊이’로 부르지 않는다. 이 표는 주 영상의 장면/입력과 다른 **독립된 동일 조건 fixture 쌍**이며, 위 사무실 영상 표에 이 수치를 섞지 않았다.

## 수정과 자세 관찰

1. 물리 인계 때 scripted body의 각속도가 0으로 남고 공통 선속도만 주던 것을 고쳤다. 비행 회전의 변화율과 각 본 중심의 회전 속도를 이어 넘긴다. 하강 후반에는 뒤로 젖히는 회전을 계속해 몸통이 누운 방향으로 바닥을 받는다. 좁은 가구에 아주 일찍 충돌한 경우에는 이미 충격이 회전을 멈췄으므로 추가 회전을 넘기지 않는다. 그 경계는 기존 ledge +0.10m 정지 회귀를 발견하고 검사하며 정했다.
2. 50본 발의 기존 box/edge capsule 중 **접촉 edge 반경을 15→27mm**로 바꿨다. Jolt의 20mm 접촉 slop과 기울어진 신발의 첫 충격을 실제 신발 정점으로 검증한 contact skin이다. 질량·상자 크기·메시 좌표·바닥·전역 Jolt slop/CCD 설정은 바꾸지 않았고, 캐릭터 루트나 신발 메시를 띄우는 위치 보정은 넣지 않았다. 커진 접촉 외피가 일부 정지 자세에서 신발 이격을 남기는 한계는 위에 공개한다.
3. 저속에서 남는 흔들림 감쇠를 조정했다. 몸체를 고정하거나 속도를 0으로 강제하지 않는다. 새 타격의 큰 속도에서는 기존 이동 감쇠로 돌아간다.
4. 신발 밑면을 볼 때 culling으로 일부 면이 사라져 선처럼 보이던 것을 확인했다. 김 팀장의 Leather/eyes 재질 인스턴스만 양면 렌더 shader로 바꿨다. 얼굴의 공통 palette/입 표현 코드는 shader include로 공유하며, 표정 동작은 유지한다.

주 영상에서 원본의 오래 기대 앉은 모습에 비해 최종판은 몸통과 머리가 뒤로 내려와 등을 바닥 쪽으로 받는다. 정지 시 몸통 중심 축의 수직 성분 절댓값은 **0.446253→0.024183**(0=수평, 1=수직)이었다. 이 실행의 착지→정지는 **7.4333→6.5667초**, 인계→정지는 **7.5000→6.7333초**였다. 이 시간 차이를 모든 실행의 속도 개선으로 일반화하지 않는다.

## 검사·Windows 빌드와 남은 범위

로컬 최종 런타임의 **67/67 matrix PASS**: 기존 3모드 57개, rig/restart/obstacle/표정, 두 모드 flight/landing, 새 실제 신발 및 본편 착지 자세 검사. [실행별 결과](checks/matrix.json). 22개 위치 분산 검사에서 인계 이후 실제 shoe hull 침투 **모두 0cm**, 엄격 한도 `0.01cm=0.1mm` 통과. 기존 pre-flight 한도는 그대로 유지했다. [분산 원시 로그](checks/landing-floor.txt).

벽 근처 기존 비행/정지 검사도 PASS, wall 정지 **5.07초**, 비행 관절 틈 0m·인계 pose jump 0°. 새 본편 자세 검사는 원래 오프닝/주먹/f605 발차기에서 정지, 실제 신발, 몸통 수평성까지 검사한다. 입·눈썹 기존 검사도 PASS. 31본·레거시의 기존 물리 경로는 유지한다.

최종 로컬 Windows release: `C:/Users/Admin/orca/workspaces/another-shitty-day-windows-qa/kim-reactions/validation/kim-landing-followup/build/DeskBreaker.exe`, **142,669,240 bytes**, SHA256 **`46C2B05558DED27DE8DB8BDF66850DB4FF6CE380761F21E3F54AC8229622BAF3`**, source runtime `183e650`. EXE 자체 built-in GPU capture가 `DESK_BREAKER_CAPTURE_OK`였으며, 같은 EXE 내장 pack으로 새 착지 자세 검사를 실행해 PASS했다. [native 로그](checks/native-smoke.txt), [내장 pack 로그](checks/packed-landing-pose.txt), [export 로그](checks/export.txt). 빌드 바이너리는 커밋/공개 업로드하지 않았다.

새 수동 OS 입력, 전면 장시간 성능, 1080p/fullscreen, 다수 NPC·재타격의 장시간 접지 품질은 미검증이다. 팔·머리/다리의 매우 큰 만화형 충돌체와 접촉 외피 때문에 일부 부위가 떠 보일 수 있고, 모든 방향의 최종 자세 승인은 남는다. 손/의복의 관통까지 해결했다고 주장하지 않는다. Git status의 기존 geometry.json은 EOL 표시만 남으며 raw hash가 HEAD blob과 같은지 최종 확인한다. CI/reviews와 merge 준비 상태는 PR16 및 최종 보고를 참조한다.

재현 명령:

```text
GODOT --path <원본 또는 최종 game> --fixed-fps 30 --script <절대경로>/capture.gd -- --capture-dir=<프레임 폴더> --measure-output=<JSON>
node analyse.cjs checks/before-main.json checks/after-main.json
GODOT --headless --fixed-fps 60 --path game --script ../tools/tests/kim_shoe_floor_regression.gd
GODOT --headless --fixed-fps 30 --path game --script ../tools/tests/kim_landing_pose_regression.gd
```
