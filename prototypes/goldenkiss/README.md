# 금쪽이 키우기 · Proto 3.3

[웹에서 플레이](https://brachi0sourus-ops.github.io/goldenkiss-play/) · [Godot 프로젝트](src/project.godot) · [게임 규칙](src/scripts/life.gd) · [테스트](tests/)

## Godot에서 디버깅하기

1. Godot **4.8 표준판**에서 저장소의 `prototypes/goldenkiss/src/project.godot`를 가져온다. 첫 가져오기가 끝나면 F5로 실행한다.
2. [room.gd](src/scripts/room.gd)의 `activate`에 중단점을 두면 어떤 버튼을 눌렀는지 확인할 수 있다. 연령과 상태는 `game.age`, `game.phase`, `game.history`에서 확인한다.
3. 빠른 성장을 고르면 레이스 통과 후 한 살당 지시 4회로 분기를 재현할 수 있다. 첫 클릭부터 10초 안에 30회 이상 클릭해야 출생한다.

| 증상 | 중단점을 둘 곳 | 확인할 값 |
|---|---|---|
| 달걀·게이지·반항이 예상과 다름 | [life.gd](src/scripts/life.gd) `act`, `earn`, `tick` | `cmd`, `roll`, `kind`, `fraction`, `gauge`, `rebel` |
| 선택과 다른 진로로 감 | [life.gd](src/scripts/life.gd) `recommend`, `resolve` | `snapshot`, `proposed`, `actual`, `history` |
| 대화가 안 뜨거나 다른 답이 적용됨 | [wishes.gd](src/scripts/wishes.gd) `eligible`, `pick`, `for_age`와 `life.gd`의 `respond` | `wish_id`, `flipped`, `journal` |
| 클릭 위치·표시·이어하기 오류 | [room.gd](src/scripts/room.gd)와 [pixels.gd](src/scripts/pixels.gd) | `target`, `menu`, `save`, `restore` |
| 눈이나 손 위치가 어긋남 | [idle.gd](src/scripts/idle.gd)와 [성장 시트 좌표](src/assets/export/growth.json) | 레이어 17개와 장면 23개의 연결, `RIG` |
| 음악이 끊기거나 바뀌지 않음 | [music.gd](src/scripts/music.gd) `update` | 나이, 메뉴, 창 활성화, 음소거 상태 |

게임 원본의 동작을 그대로 비교할 수 있도록 3.3의 코드와 런타임 에셋을 함께 넣었다. 그림은 변환된 PNG와 JSON으로 읽고 대기 동작은 Godot에서 만든다. 편집용 Aseprite는 없어도 된다. 기존 [0~8살 프로토타입](../geumjjogi/)과 [기존 페이지](../../docs/play/)는 별도로 유지한다.

## 웹에서 같은 버그 비교하기

아래 명령은 **저장소 루트**에서 시작한다. Python 3.9 이상을 사용한다. Windows에서는 `python3` 대신 `py -3`을 쓸 수 있다.

```sh
cd prototypes/goldenkiss
python3 tools/serve.py
```

[배포 기준본 열기](http://127.0.0.1:8133/) · `web/`에 담긴 공개 배포본을 실행한다. Godot 설치 없이 가능하다. 종료하려면 터미널에서 Ctrl+C를 누른다.

다른 터미널에서 `prototypes/goldenkiss`로 이동한 뒤 실행한다. Godot이 PATH에 없으면 명령에 실행 파일 경로를 지정한다. 웹 내보내기에는 Godot과 같은 버전의 내보내기 템플릿이 필요하다.

```sh
python3 tools/rebuild.py --debug
python3 tools/serve.py --built
```

[로컬 수정본 열기](http://127.0.0.1:8134/) · `build/web/`에서 마지막으로 내보낸 버전을 연다. 코드를 바꾼 뒤에는 다시 빌드하고 새로고침한다. 브라우저 개발자 도구의 Console과 Network에서 오류, WASM과 PCK 응답을 확인한다. 두 주소는 포트가 달라 저장 기록을 공유하지 않는다. 추가로 분리하려면 `--port 8135`를 쓴다. 네이티브 실행은 `user://life_v3.dat`를 사용하므로 기존 3.x 저장본이 있으면 먼저 백업한다.

## 검사와 패키징

```sh
python3 tools/rebuild.py --test-only
python3 tools/rebuild.py
```

첫 줄은 가져오기와 [게임](tests/life_test.gd), [음악](tests/music_test.gd), [동작](tests/idle_test.gd) 검사만 수행한다. 둘째 줄은 같은 검사 후 릴리스 파일과 `build/goldenkiss-web.zip`을 만든다. 디버그와 릴리스는 같은 로컬 출력 폴더를 사용한다. `--debug`는 릴리스 ZIP을 갱신하지 않는다. 빌드가 실패하면 이전 결과가 남아 있을 수 있으니 PASS 로그를 확인한다.

- Mac 예시　`python3 tools/rebuild.py "/Applications/Godot.app/Contents/MacOS/Godot" --debug`
- Windows 예시　`py -3 tools/rebuild.py "C:\Godot\Godot.exe" --debug`
- `web/`은 비교용으로 고정한 3.3 배포 파일 9개다. 로컬 빌드는 이 폴더와 공개 사이트를 변경하지 않는다.
- `src/assets/`에는 방, 아이콘, 성장·엔딩 시트, 스티커, 글꼴과 BGM 6곡이 있다. [Godot](licenses/Godot-LICENSE.txt)과 [Galmuri](licenses/Galmuri-LICENSE.txt) 고지를 웹판에도 포함한다.
- 버그를 공유할 때는 커밋, 브라우저 또는 Godot 버전, 일반·빠른 성장, 나이, 직전 선택과 재현 순서, 예상 결과와 실제 결과를 남긴다.
