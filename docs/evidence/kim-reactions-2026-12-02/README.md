# 김 팀장 표정·피격·착지 — Windows 비교

2026-12-02 KST. **IMPLEMENTED / 아래 범위 VERIFIED / 사용자 아트·손맛 승인 전.**

## 바로 비교

- [동일 입력·카메라 좌우 비교 MP4](kim-before-after.mp4): 왼쪽 PR15, 오른쪽 개선판. 26.30초, 30fps, 2560×772, 7,698,429 bytes.
- [같은 영상의 얼굴 확대 MP4](kim-face-before-after.mp4): 8.9–20.3초를 같은 영역으로 자르고 3배 확대. 11.40초, 30fps, 1920×772, 3,344,117 bytes.
- 두 영상은 무음이다. 실제 Windows Godot GPU 렌더를 프레임 순서대로 인코딩했으며 생성 영상·보간·속도 변경은 없다. 얼굴 확대는 별도 카메라 연기가 아니다.

절대 경로의 공통 루트: `C:/Users/Admin/orca/workspaces/another-shitty-day-windows-qa/kim-reactions/docs/evidence/kim-reactions-2026-12-02/`.

## 기준 복원과 소유 범위

기존 `../asd-windows-qa/validation/windows-pr14-pr15/REPORT.md`의 본문과 12/01 전면 수동 플레이 추가 기록을 읽었다. 특히 `foreground/kim-final-frames`의 몸 말림, 표정 부족, 실제 Q 입력 관찰과 잔여 바닥 관통을 구분했다. 기존 QA agent에게 자료·재현법도 질문했으나 이번 작업 동안 답변은 도착하지 않았다. Orca 세션 검색은 비활성화되어 최근 채팅을 검색하지 못했고, 실제 보고서/파일을 근거로 복원했다. 기존 workspace·미커밋 파일은 수정하지 않았다.

작업 시작 당시 GitHub 조회:

| PR | HEAD / base | 상태 |
|---|---|---|
| #14 | `aecd0f1354bddf93827263e8692c8d83b796e4f2` / main | OPEN, mergeable, Linux·Windows CI 성공, reviews 없음 |
| #15 | `daae4ad9a5e301550a2cf7f78c8870ae0d35faf1` / integration/submission-1126 | OPEN Draft, mergeable, 두 CI 실패, reviews 없음 |

#15는 #14의 후손이며 비행 중 본별 포즈, 발 모서리 캡슐·CCD, 착지 검사를 추가했다. 기존 wall 8초 정지 실패를 명시하고 있다. 이 작업은 새 `kim-reactions` workspace에서 PR15 HEAD를 fast-forward 기반으로 사용하며, 새 PR도 PR15 브랜치를 base로 둔다. #14/#15/main을 병합하거나 수정하지 않았다. 아래 wall 개선은 새 브랜치에서 관찰한 결과이며 PR15 자체가 수정됐다는 뜻이 아니다.

## 구현

런타임 커밋: **`49ceb319c56a88284e9b2c10dbc3f763ef4051a4`**.

- 50본 모델에는 턱·눈썹 본이 없어 기존 `_mouth_open` 등이 전달되지 않았다. 원래 GLB의 50본·피부 가중치·클립·기본 정점·재질을 보존하고, 연결된 얼굴 지오메트리별 Speak/Startle/Blink/Gaze morph를 추가했다. 신체의 표정 변형은 얼굴 위에만 제한한다.
- 빼꼼에서 눈썹/눈을 올리고, 접근에서는 강도를 낮춘다. 대사 입 제어를 부드럽게 연결하고, 주먹/발차기에는 빠른 놀람 뒤 회복, 다운 상태에는 눈을 낮추는 표현을 준다. 입 안은 머리 메시의 모델 좌표로 그리는 단순한 어두운 셰이더 영역이다. 개별 인스턴스 재질을 복제해 다른 캐릭터에 상태를 흘리지 않는다.
- 기존 머리 추적 목표를 짧게 보간한다. 박 대리 반응, 김 팀장 빼꼼/접근 경로·대사·세 손짓의 시작 시각은 유지한다.
- 50본 비행의 전방 머리 다이브를 뒤로 젖히는 반동으로 바꾸고, 가슴·목·다리 접힘을 줄이며 하강 시 더 연다. 인계 후 목·가슴·엉덩이 관절의 추가 느슨함을 줄였다. 낮은 속도의 남은 흔들림에는 감쇠를 높이되 몸체 위치를 고정/이동하거나 시간을 늘리지 않는다. 새 타격으로 속도가 커지면 원래 감쇠로 돌아간다.
- 31본·레거시 경로의 비행 곡선과 관절 값, 피해액·체력·공격력·충돌 레이어·발 충돌체·사무실 지오메트리는 유지한다.

모델 재현: `git show daae4ad:game/assets/rig_slice/boss_kim_game.glb`의 바이너리를 원본 파일로 보존한 뒤 `node tools/build-kim-expressions.cjs <원본.glb> game/assets/rig_slice/boss_kim_game.glb`. PowerShell 5의 `>`로 바이너리를 쓰지 말고 `git archive` 등으로 추출한다. Blender 원본은 기존 골격/메시 제작 원본으로 유지되며, 이 morph는 명시적인 후처리 단계다. morph가 이미 있는 파일을 입력하면 거부한다. 최종 GLB SHA256: `CABD39C15C70D54663BDDF42DC90A2FF6EE1FFA19B969542EB14C664DAEEFAE5`.

## 동일 조건 촬영과 실제 관찰

공식 Windows Godot **4.7.2.stable.official.ed1daf0bf**, GL Compatibility, GTX 1660 SUPER, 1280×720 창, `--fixed-fps 30`. `capture.gd`는 실제 본편 `main.tscn`을 열어 `_resume`, 플레이어의 기존 slam/punch/kick을 재생한다. NPC 위치·체력·물리 상태를 조작하지 않는다. 수동 OS 입력 시험은 이번 작업에서 새로 수행하지 않았다.

첫 변경 전에 원래 PR15의 788프레임 사무실 재생과 착지 계측을 보존했다. 최종 비교는 PR15 게임을 `git archive`로 이 workspace의 ignored `validation/kim-reactions/baseline-project/`에 별도로 추출한 뒤, **최종판과 같은 capture.gd로 다시 촬영**했다. 카메라는 양쪽 모두 같은 플레이어 초기 위치와 시선 스크립트이며, 발차기 뒤에는 동일한 고정 월드 목표를 본다. 이동·추적 카메라는 쓰지 않는다. 실제 충격 흔들림·물리 결과는 달라질 수 있다.

양쪽 로그가 같은 slam f30, punch f560, kick f605, peek f82, approach f156, question f268, admonish f365, insist f476, 실제 punch→concern/kick→down, 180프레임 다운 관찰과 `valid=true`를 보고한다. 각 789장의 실제 프레임을 30fps로 합쳐 행동 시작점을 맞췄다. 고정fps는 촬영용이며 성능 증거가 아니다.

관찰한 변화:

- 대사에서 고정된 입술만 있던 기준보다 입 열림/닫힘이 보인다. 빼꼼/피격 시 눈썹과 눈 영역이 변하고 다시 내려온다. 얼굴 확대 영상에서 확인 가능하다.
- 원래 앞쪽으로 숙여 머리가 무릎 아래에 숨던 낙하에 비해, 개선판은 뒤로 젖혀지고 다리가 앞으로 나오며 머리·몸통 실루엣이 분리된다.
- 잔소리의 팔 동작/접근 시각, 박 대리, 실제 주먹·발차기 연결과 최종 피해액 **$585,000**은 유지된다.

남은 어색함: 입 안은 단순한 검은 타원이며 음소별 입 모양/치아/턱 해부학 리그가 아니다. 강한 피격에 입이 과하게 커 보일 수 있다. 착지가 앉은 자세로 오래 남는 경우가 있고, 손/발이 몸통에 가려지는 구간도 있다. 모든 방향에서 자연스러운 자세나 최종 아트/손맛 승인을 주장하지 않는다.

재현:

```text
GODOT --path <기준또는개선 game> --fixed-fps 30 --script <절대경로>/capture.gd -- --capture-dir=<절대 프레임 폴더>
powershell -File encode.ps1 -FfmpegPath <ffmpeg.exe> -BeforeDir <기준 프레임 폴더> -AfterDir <개선 프레임 폴더>
```

## 회귀와 기존 결함

로컬 Windows: 기존 integration matrix **64/64 PASS** + 새 `kim_expression_regression` **1/1 PASS**. [실행별 결과](checks/matrix.json). 새 검사는 얼굴 외 정점 변형 금지, 표정 시작/회복, 재질 인스턴스 격리, 입 셰이더 연결을 검사하며 CI matrix에 추가했다.

| 범위 | 전후 근거와 결과 |
|---|---|
| 벽 충돌/정지 | 동일 Windows 60fps headless 원본 검사에서 PR15 wall은 8초 내 정지 FAIL. 최종판 ledge **2.77초**, wall **5.27초**에 전 본이 0.5초 동안 0.05m/s 미만: PASS. wall 끝은 crash, 벽 통과 없음, 인계 회전 차이 0°, 비행 관절 틈 0m. 이 시험 안에서 기존 실패가 해소됐음을 관찰했다. 모든 수동 방향의 완전 해결은 아님. [전](checks/flight-before.txt), [후](checks/flight-after.txt) |
| 바닥 관통 | 30fps 22개 위치 분산 검사 PASS. 인계 후 최악의 충돌체/신발: ledge 0/0cm, open **3.16/0.91cm**. 아래 바닥 법선 접촉 0. 기준 한도를 늘리지 않았다. 31본도 기존 검사 PASS. [원시 로그](checks/landing-after.txt) |
| 실제 내장 EXE 팩 렌더 | 최종 EXE의 내장 팩을 공식 Windows Godot `--main-pack`으로 열고 원래 `kim-landing.gd` 실행: valid=true, 실제 punch/kick, 179개 자세×3438개 신발 정점. 최고 침투 **0.0463cm**, 마지막 **0cm**. 작은 침투는 남는다. kick f620으로 촬영 영상의 f605와 다르므로 통제된 전후 수치 개선으로 해석하지 않는다. [로그](checks/packed-landing.txt) |
| 공격·회계·오프닝 | default/health-only/legacy에서 wall_throw, opening, approach, lecture, hands, NPC behavior, property/social damage, HUD, floor/CEO/police와 hit-feel 등 전체 PASS. 원본 첫 B/반복 A 보호는 해당 회귀 범위에서 확인. |
| 재시작·다른 모드 | default 실제 main reload, rig-31 물리, 장애물 비행, 두 모드 flight/landing PASS. |

첫 내부 시안은 wall 정지를 통과해도 ledge 침투가 7.05cm로 악화돼 폐기했다. 두 번째 시안의 늦은 정지도 발견해 수정했다. 실패 시안은 로컬 ignored `validation/kim-reactions/iteration*`와 로그에 보존했고 최종 영상/검사와 섞지 않았다.

## Windows 실행 빌드·성능

최종 로컬 release EXE: `validation/kim-reactions/build/DeskBreaker.exe`, **142,667,712 bytes**, SHA256 **`C86252ED3157AB35EA72AB55BD52905D0DE7D6D7CB72308D3C3226624A2164C6`**. 런타임 49ceb31의 동일 game 소스로 export. 바이너리는 커밋/공개 업로드하지 않는다. EXE 자체의 built-in `--capture-demo` 실행은 `DESK_BREAKER_CAPTURE_OK`를 반환했다. 공격·착지 계측은 별도로 같은 내장 EXE 팩을 사용했으며, EXE가 외부 `--script`를 실행했다고 주장하지 않는다.

기존 QA와 같은 Windows11 / i5-12400F / 32GiB / GTX1660 SUPER에서 새로 40초씩 비고정fps 렌더 재생했다. 첫 2초를 제외한 engine process-frame 간격이다. baseline은 추출한 원본 프로젝트, after는 최종 EXE 내장 팩. 두 실행 모두 실제 kick, down, $585,000을 확인했다.

| 런 | 평균 FPS | p50 / p95 / p99 ms | 최대 ms | >33.33ms |
|---|---:|---|---:|---:|
| before | 115.19 | 8.299 / 13.696 / 16.995 | 79.754 | 4 / 4378 |
| after | 143.67 | 6.934 / 9.287 / 11.662 | 20.812 | 0 / 5460 |

[전 원시 표본](checks/perf-before.json), [후 원시 표본](checks/perf-after.json). 화면 포커스/가림·다른 앱 부하는 통제하지 않았다. 데스크톱에는 다른 게임 앱도 실행 중이었다. 일부 인코딩/개발 작업이 baseline 구간과 겹칠 수 있어 **FPS가 개선됐다는 인과 비교나 전면 목표 PC 승인으로 쓰지 않는다**. 이번 구현에 따른 명백한 성능 붕괴는 이 두 표본에서 관찰하지 않았지만, 동일 전면 조건의 장시간 재시험은 남는다. 기존 12/01 수동 QA의 143–144FPS는 과거 자료로 유지하며 이번 빌드 결과로 승격하지 않는다.

## 최종 게이트

새 PR의 checks/reviews 상태는 PR 및 최종 보고를 참조한다. PR15·14 의존 관계를 유지하고 merge하지 않는다. 사용자 아트/손맛 승인, 새 빌드의 수동 OS 입력과 전면 성능, 1080p/전체화면, 10–15분 다수 NPC 스트레스, 모든 방향의 근접 관통은 미검증이다. 외부 배포/공개 링크는 만들지 않았다.
