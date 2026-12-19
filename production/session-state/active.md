# Active Session — 금쪽이 키우기

## 금쪽이 성장 도감 브랜치

- `prototypes/goldenkiss`에서 23개 애니메이션, 성장 도감 누적 해금, 후속 대화의 나이 제한, 21·30살 진로 두 개 표시, 공부·놀기 영향 2배를 적용했다. 25살은 네 진로를 유지한다.
- Godot 4.8 회귀 검사와 웹 ZIP 검사를 통과했다. 웹에서 레이스 전후 해금 수가 0에서 1로 변한 뒤 새로고침해도 유지됐다. 기존 공개 배포본은 유지한다.

## Documentation Impact

- Decision: updated
- Documents: production/session-state/active.md, prototypes/goldenkiss/README.md
- Reason: 성장 진로 및 저장 규칙, Aseprite 시트 내보내기와 검증 절차를 기록했다.

## 이전 M1 기록

날짜: 2026-12-01 · 상태: M1 0~8살 Godot 웹 프로토타입

## 이번 작업

- [프로토타입 소스와 실행 방법](../../prototypes/geumjjogi/README.md). Godot 4.4.1 단일 스레드 웹 빌드를 `prototypes/geumjjogi/export/`에 생성했다. 로컬 실행 주소는 http://127.0.0.1:8765/ 이다.
- 10초 출생 레이스, 공부·놀기, 반항과 자연 하락, 달걀 상점, 5·8살 사건 및 재설득, 분기 아이템 정리, 브라우저 저장과 8살 기록을 구현했다.
- 임시 픽셀 장면은 `room.gd`에서 그린다. 한글 UI에 Nanum Gothic Regular를 동봉했다. 5·8살 유료 경로의 인생 게이지 ±3은 플레이 검증용 초안이다.
- `godot --headless --path prototypes/geumjjogi --script res://tests/smoke.gd` 통과. 보상, 반항 증감, 사건 시계와 진입값, 비용 중복 방지, 아이템 정리, 8살 기록을 검사한다.
- Godot Web 릴리스 내보내기 성공. Chrome에서 레이스 성공, 공부·놀기, 상점 구매·사용, 5살 분기, 새로고침 후 5살부터 이어하기, 상점 교체, 8살 분기와 성장 기록까지 확인했다. Studio 검증 결과는 PASS 1,207 / FAIL 0이다.

## 다음 확인

몇 판 직접 플레이해 반항 빈도, 공부·놀기 클릭 피로, 상점과 사건의 가독성을 평가한다. M2의 12~15살 콘텐츠와 실제 플레이어 밸런스 검증은 후속 범위다.

## M0 기획 정리 기록

날짜: 2026-11-27 · 상태: 기획 패키지 v0.1 정리 완료 / Studio 검증 통과 · 모드: design

## Summary

사용자와 협의한 내용을 현재 GDD와 시스템·경제·시나리오·아트·UX·제작 계획으로 통합했다. 모순된 예전 제안은 보존본으로 분리했다. 추가 질문 대신 미정 수치와 콘텐츠를 작성자 설계 초안으로 채웠다.

## Latest change — 반항 수치 도입

사용자 요청으로 숨은 반복 압박을 독립된 반항 수치 0~100으로 통합했다. 반항 게이지는 화면에 표시하고 정확한 확률은 숨긴다. 같은 지시 반복 +3, 반대 지시 -5, 나이별 기본 확률 + 반항 수치당 0.3%p를 초기 밸런스로 기록했다. 첫 지시는 변화 없음, 분기·나이 상승에는 유지, 새 인생에는 0이다. 인생게이지·모범생/일진과 독립적이다.

GDD·결정 기록·시스템·플레이 흐름·콘텐츠 목록·시스템 지도·QA 계획·AGENTS 지침을 함께 갱신했다. 기존 반항 아이템 제외 규칙은 유지한다. `refresh-context` 갱신 후 Studio 검증 PASS 1,207개 / FAIL 0개. 이번 변경도 기획 문서 반영이며 게임 구현·플레이테스트는 아니다.

## Confirmed boundaries

분기에서도 게이지·달걀 유지, 아이템 효과·미사용품만 제거. 부모 지시와 아이 실제 선택을 구분한다. 모범생/일진, 확률적 반항, 15살 데이트 후 판정, 30살 이후 자동 결산, 픽셀아트·엔딩 8개가 기준이다.

## Changed files

- `GAME.md`, `AGENTS.md`: 게임 문서 진입점·에이전트 작업 기준.
- `design/gdd.md`, `design/decisions.md`, `design/systems.md`, `design/systems-index.md`: 통합 규칙·결정·입출력·상태 처리.
- `design/economy-items.md`, `design/narrative.md`: 달걀·아이템·경험치 초안과 나이별 사건·성인 진로·엔딩.
- `design/art/art-bible.md`, `design/player-journey.md`: 픽셀아트 명세·화면·한 회차 흐름.
- `design/entities/entity-inventory.md`, `tests/qa-plan.md`: 콘텐츠 인벤토리·후속 게임 검증 계획. 실행된 테스트가 아님.
- `design/archive/discussion-draft.md`: 정리 전 문서 보존. 현재 구현 기준이 아님.
- `production/timeline.md`, `production/session-state/active.md`, `docs/market-overview.md`, `docs/architecture/README.md`: 제작·상태·참고작·기술 초안.
- `.codex/studio.json`, `.codex/approvals.json`, `.codex/studio/config.json`, 컨텍스트 메타데이터, `src/project.godot`와 엔진 참고자료: Studio CLI의 표준 초기화 산출물.

## Verification evidence

- Node v24.20.0, npm 11.19.0 확인.
- 잠금 파일 의존성 설치 완료. 설치 스크립트 실행 안 함.
- `npm run build`: 통과. 이는 Studio 도구 빌드이지 게임 빌드가 아니다.
- 초기화: 완료. 한국어만으로 slug 생성이 불가능해 표시 이름에 `(Geumjjogi)`를 붙였고 slug는 `geumjjogi`다.
- `node dist/cli.js refresh-context`: 통과. 변경된 GDD·프로젝트 지침을 컨텍스트에 반영.
- `node dist/cli.js validate`: 종료 코드 0, PASS 1,207개 / FAIL 0개. 전체 로그는 `production/studio-validation.log`.
- 문서 파일 존재·GAME.md 상대 링크·현재 규칙과 폐기된 초기화 문구의 혼입을 정적으로 확인.
- `status`: design 모드와 Design consolidation 상태 확인. 워크플로가 문서 존재로 다음 단계 위치를 추정하는 것은 실제 게임 검증·독립 리뷰 완료를 뜻하지 않는다.
- 게임 실행·웹 내보내기·플레이테스트·완성 아트: 수행하지 않음.

## M0 Documentation Impact

Decision: update

Documents: `design/gdd.md`, 소유 설계 문서, `production/timeline.md`, `docs/architecture/README.md`.

Reason: 초기 기획을 통합하고 Studio Godot design 상태와 엔진 표식을 생성했으므로 설계·제작·기술 기본값을 문서화했다. 실제 기능 구현은 없다. ZIP 기반 폴더라 Git 비교 기준이 없으며 `docs-impact --base HEAD` 검증은 수행하지 않았다.

## Risks

수치·사고 조건·엔딩 대응·대사는 작성자 초안이다. 실제 플레이 검증이 필요하다. 엔진 버전은 번들 기본값이며 Godot 설치·웹 내보내기 적합성은 미검증이다. 상점·사건 하락에 따른 피로와 첫 8개 엔딩의 도달성을 우선 확인한다.

## Next owner and task

다음 작업: `design/systems.md`, `design/economy-items.md`, `design/narrative.md`의 0~8살만 사용하는 핵심 루프 프로토타입. 게임 구현을 시작하는 별도 작업에서 진행한다. 기존 Studio CLI·역할·스킬·워크플로를 재작성하거나 init을 다시 실행하지 않는다.
