# 금쪽이 키우기 · 0–8살 웹 프로토타입

## 플레이

이 PC에서 [웹 프로토타입](http://127.0.0.1:8765/)을 연다. 서버가 꺼져 있으면 `Play-Web.cmd`를 탐색기에서 실행한다. 실행 파일은 Python 3으로 `export/` 폴더를 제공하고 기본 브라우저를 연다. Godot 에디터 설치는 재빌드할 때 필요하다.

- 레이스를 시작한 뒤 10초 안에 전진 버튼을 30번 이상 누른다. 30번 이후에도 클릭하면 시작 달걀이 늘어난다.
- 공부·놀기를 눌러 성장한다. 5살까지 100회, 5살에서 8살까지 추가 120회다.
- 상점에서 지속형·일회형 아이템을 사거나 사용한다. 분기에서는 부모가 권하고 아이가 실제로 선택한다.
- 제목 화면에서 이어하거나, 8살 성장 기록을 본 뒤 새 인생을 시작한다. 저장은 이 브라우저의 로컬 저장소에 유지된다.

## 소스와 빌드

Godot 4.4.1 및 같은 버전의 공식 웹 템플릿을 사용한다. 단일 스레드 GL Compatibility 빌드다. 저장소 루트에서 다음을 실행한다.

```powershell
New-Item -ItemType Directory -Force prototypes/geumjjogi/export
New-Item -ItemType File -Force prototypes/geumjjogi/export/.gdignore
godot --headless --path prototypes/geumjjogi --editor --import
godot --headless --path prototypes/geumjjogi --script res://tests/smoke.gd
$webOutput = (Join-Path (Resolve-Path prototypes/geumjjogi/export) index.html)
godot --headless --path prototypes/geumjjogi --export-release Web $webOutput
Copy-Item prototypes/geumjjogi/fonts/OFL.txt prototypes/geumjjogi/export/NanumGothic-OFL.txt
python prototypes/geumjjogi/play_web.py --open
```

`life.gd`에 육성·상점·사건·저장 규칙을, `main.gd`에 화면과 입력을, `room.gd`에 임시 픽셀 장면을 둔다. 5·8살의 등록 결과에는 경로 방향에 따른 인생 게이지 ±3을 초기 테스트값으로 적용한다. 8살 이후 콘텐츠는 이후 마일스톤에서 다룬다. Godot 프로젝트와 생성물은 이 폴더 안에 있다.

Nanum Gothic Regular는 SIL Open Font License 1.1에 따라 동봉했다. [글꼴 라이선스](fonts/OFL.txt)
