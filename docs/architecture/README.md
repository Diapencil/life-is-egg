# 금쪽이 키우기 — 기술 구조 초안

상태: 구현 전. PC 웹은 사용자 확정, Godot design 트랙은 작성자 작업 기본값이다. `.codex/studio.json`의 엔진 버전은 번들 기본값으로 실제 설치·웹 출력 검증은 하지 않았다.

## 모듈 경계 초안

| 모듈 | 책임 | 기획 근거 |
|---|---|---|
| GameState | 현재 나이·달걀·게이지·이력 | design/systems.md |
| ActiveClock | 활성 게임 시간·자연 하락 | design/systems.md |
| CommandResolver | 지시·반항·보상 | design/systems.md |
| EventRunner | snapshot·권유·재설득·최종 정산 | design/narrative.md |
| ItemShop | 가격·나이·효과·분기 제거 | design/economy-items.md |
| LifeResolver | 학력·복무·전향·수명·도감 | design/narrative.md |
| SaveStore | 저장 버전·미완료 사건·RNG | design/systems.md |
| GameUI | 아이 동작·대사·게이지·상점 | design/player-journey.md |

루트 `src/*.ts`는 Studio CLI다. 게임은 `src/scenes/`, `src/scripts/`, `src/data/` 등 Godot 하위 경로를 사용하고 CLI 파일을 게임 로직으로 바꾸지 않는다. `src/project.godot`는 초기화 표식이며 메인 씬·게임 코드가 없다.

## 데이터 초안

이벤트·아이템·엔딩은 고유 ID가 있는 데이터로 구성한다. 상태 변경은 실제 행동 결과에만 적용하며 UI는 상태를 직접 수정하지 않는다. 최종 결과 정산을 하나의 저장 단계로 처리해 재접속 시 중복 차감을 막는다. 네트워크·계정·서버 저장은 첫 버전에 추가하지 않는다.

## 다음 기술 검증

Godot 설치·웹 내보내기·한글 폰트·로컬 저장·비활성 탭 시간 처리를 작은 프로토타입에서 확인한다. 이 문서가 엔진 실행 또는 브라우저 호환 검증을 대신하지 않는다.
