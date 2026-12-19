# 금쪽이 키우기

부모 뜻대로만 자라지 않는 아이를 키우는 PC 웹 클릭 육성 게임. 공부·놀기 두 지시, 확률적 반항, 모범생·일진, 나이별 인생 분기가 핵심이다.

## Proto 3.3 디버깅

[실행과 디버깅 안내](prototypes/goldenkiss/README.md) · [웹에서 플레이](https://brachi0sourus-ops.github.io/goldenkiss-play/)

Godot 4.8에서 `prototypes/goldenkiss/src/project.godot`를 열면 30살까지의 진로 선택과 생애 결산을 확인할 수 있다. 배포 기준본과 수정본은 각각 8133, 8134 포트에서 비교한다. 이전 프로토타입과 서버 경로는 그대로 유지한다.

## 초기 프로토타입

기획 정리 v0.1. 사용자 확정 규칙과 작성자 초안이 문서에 구분되어 있다. Godot 4.4.1로 0~8살 웹 프로토타입을 만들었다. 실행과 재빌드 방법은 [프로토타입 안내](prototypes/geumjjogi/README.md)에 있다. 완성 아트와 플레이어 밸런스 평가는 후속 작업이다.

## 읽는 순서

1. [통합 GDD](design/gdd.md)
2. [사용자 결정](design/decisions.md)
3. [시스템](design/systems.md) · [경제·아이템](design/economy-items.md)
4. [시나리오·엔딩](design/narrative.md)
5. [픽셀아트](design/art/art-bible.md) · [플레이 흐름](design/player-journey.md)
6. [마일스톤](production/timeline.md) · [현재 작업 상태](production/session-state/active.md)
7. [콘텐츠 목록](design/entities/entity-inventory.md) · [게임 QA 계획](tests/qa-plan.md)

## Studio 명령 — PowerShell

프로젝트 루트에서 실행한다. 원래 Studio 설명서는 `README.md`에 보존되어 있다.

```powershell
npm run build
node dist/cli.js status
node dist/cli.js context studio
node dist/cli.js refresh-context
node dist/cli.js validate
```

`src/project.godot`는 Studio 초기화 표식이다. `src/*.ts`는 Studio 도구 소스다. 실행 가능한 Godot 프로토타입은 `prototypes/geumjjogi/project.godot`에서 연다.

초기 ZIP은 상위 폴더에 그대로 보존했다. `design/archive/discussion-draft.md`는 역사 기록이며 최종 규칙은 현재 GDD가 소유한다.
