# 금쪽이 키우기 · 성장 도감과 Aseprite 애니메이션

[기존 3.3 배포본](https://brachi0sourus-ops.github.io/goldenkiss-play/) · [Godot 프로젝트](src/project.godot) · [게임 규칙](src/scripts/life.gd) · [테스트](tests/)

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
| 눈이나 손 위치가 어긋남 | [idle.gd](src/scripts/idle.gd)와 [성장 시트 좌표](src/assets/export/growth.json) | 태그 이름, 시트 행, 프레임별 누적 시간 |
| 음악이 끊기거나 바뀌지 않음 | [music.gd](src/scripts/music.gd) `update` | 나이, 메뉴, 창 활성화, 음소거 상태 |

## 성장 장면 내보내기

게임과 도감은 64×64 픽셀 프레임을 태그별로 한 행씩 읽는다. `growth.png`와 `growth.json`이 있으면 Aseprite 없이 실행할 수 있다. 기존 Godot 호흡·눈 깜빡임·클릭 점프를 제거했다. 30살 유학은 여행 가방, 장사는 상인 그림을 사용한다.

편집용 원본을 수정했다면 Aseprite CLI와 Pillow가 설치된 환경에서 다음 명령을 실행한다. 입력 파일은 저장소 외부에 보관한다.

```sh
cd prototypes/goldenkiss
python3 tools/export_growth.py "/path/to/final_merged.aseprite" --aseprite "/path/to/aseprite"
python3 tools/rebuild.py
```

이번 통합본은 `fixedLabel.aseprite` 17장면과 `add.aseprite` 6장면을 합친 파일이다. 23개 태그의 203프레임을 원본 두 파일과 대조해 픽셀과 지속 시간이 일치하는지 확인했다. JSON 값은 시트 행, 첫 프레임의 왼쪽·위쪽 좌표와 폭·높이, 프레임별 누적 종료 시각(ms) 순이다. 그림 순서나 길이를 편집하면 [재생 검사](tests/idle_test.gd)의 예상값도 확인한다.

## 이 브랜치의 규칙

- 21살은 수능 준비 후 대학원·입대, 배달 알바 후 취업 준비·기술 교육 중에서 고른다.
- 25살에는 석박사 준비·휴대폰 판매·회사 취업·창업 준비가 모두 나온다.
- 30살은 석박사 준비·회사 취업 후 유학·취직, 휴대폰 판매·창업 준비 후 장사·건설 현장 노동 중에서 고른다.
- 이전에 아이가 실제로 택한 진로를 기준으로 한다. 두 선택지 중 둘째는 항상 무료다. 반항으로 바뀌는 진로도 같은 두 가지 안에서 결정한다.
- 공부·놀기의 기본 인생도 변화는 ±10이다. 연속 6·11·16회부터 각각 14·20·30으로 커진다. 반복하면 반항도 +6, 전환하면 -10이다. 아이템, 대화, 자연 하락은 기존 수치를 유지한다.
- 일반 이벤트는 한 인생에 한 번만 나온다. 후속 대화는 선행 사건과 같은 성장 단계에서만 나온다. 후보가 없으면 10회 뒤 다시 검사한다. 디버그 출력에서 `wish_id`, 나이, 단계, 진로를 확인할 수 있다.
- 성장 앨범은 출생과 실제 진로만 누적 해금한다. 미해금 카드는 나이와 물음표로 표시한다. 이전 저장본은 남아 있는 현재 인생 및 엔딩 기록으로 복구한다.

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
