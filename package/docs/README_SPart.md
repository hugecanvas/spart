# SPart 표준부품 LISP 모음 v1.1 — GstarCAD Mechanical 2026

분류별로 독립된 LISP 모듈입니다. 필요한 모듈의 lsp 만 APPLOAD 하면 되고, 로드 순서는 상관없습니다.
자동 설치(`SPart_Setup.exe` 또는 `install.bat`)를 쓰면 아래 파일이 모두 설치 폴더에 복사되고 GstarCAD 에 등록됩니다.

## 파일 목록 (모두 같은 폴더, 권장 `D:\설계자료\LISP\`)

| 모듈 | 로드할 파일 | 함께 둘 파일 | 설명서 | 명령어 | 판 |
|---|---|---|---|---|---|
| 1. 배관류 | SPPipe.lsp | SPPipe.dcl | README_SPPipe.md | `SPPIPE` | v3.6 |
| 2. 형강류 | SPProfile.lsp | SPProfile.dcl | README_SPProfile.md | `SPPROFILE` | v1.7 |
| 3. BOLT류 | SPBolt.lsp | SPBolt.dcl | README_SPBolt.md | `SPBOLT` | v1.5 |
| 4. 나사 TAP류 | SPTap.lsp | SPTap.dcl | README_SPTap.md | `SPTAP` | v1.5 |
| 5. GEAR류 | SPGear.lsp | SPGear.dcl | README_SPGear.md | `SPGEAR` | v1.4 |
| 6. SPROCKET류 | SPSprocket.lsp | SPSprocket.dcl | README_SPSprocket.md | `SPSPROCKET` | v1.4 |
| 7. BEARING류 | SPBearing.lsp | SPBearing.dcl | README_SPBearing.md | `SPBEARING` | v3.8 |
| 8. CHAIN류 | SPChain.lsp | SPChain.dcl | README_SPChain.md | `SPCHAIN` | v1.4 |
| 통합 실행 | SPart.lsp | SPart.dcl | 이 문서 §통합 실행 | `SPART` | v1.1 |
| 뷰 미리보기 | (로드 안 함) SPPreview.lsp | — | 이 문서 §View Type 미리보기 | — | v1 |
| 자동 로드 | gcaddoc.lsp | — | 이 문서, README_Install.md | — | 설치기가 만듦 |

README 파일은 설명용일 뿐 LISP 로드·실행과는 무관합니다.
설치된 판은 도면을 열 때 명령 기록(`F2`)에 나오는 `SPxxx.lsp vX.X 로드 완료` 로 확인할 수 있습니다.

## 통합 실행

명령어를 따로 외우지 않고 **`SPART`** 하나로 8개 모듈을 메뉴에서 골라 실행할 수
있습니다. `SPart.lsp` + `SPart.dcl` 을 다른 모듈과 같은 폴더에 두면 됩니다
(자동 설치 스크립트에 이미 포함되어 있습니다).

- 고른 모듈의 명령(예: `C:SPPIPE`)이 이미 정의돼 있으면 바로 실행
- 아직 로드되지 않았으면 `SPart.lsp` 가 `findfile` 로 해당 lsp 를 찾아 로드한 뒤 **딱 한 번** 실행
  (v1.1: 예전에는 하위 명령을 ESC 로 취소하거나 오류가 나면 '미로드'로 보고 파일을 다시 로드해 명령이 두 번 실행됐음)
- 8개 모듈과 이름이 겹치지 않도록 함수는 `SPA:`, 전역변수는 `*SPA-…*`, 대화상자는 `spa_…` 접두사를 씁니다

## View Type 미리보기 (2026-11-14 추가)

8개 모듈의 마지막 "View Type" 대화상자 10개(SPPIPE·SPBEARING 은 2개씩)에 "Preview (selected view)" 그림 칸이 있습니다.
뷰 버튼, 옵션(볼트 나사), 길이 칸을 바꿀 때마다 **OK 를 누르면 만들어질 블록**을 그 칸에 그립니다.

- 공통 파일 `SPPreview.lsp` (함수 `SPV:`, 전역변수 `*SPV-…*`)
  - 모듈이 미리보기를 처음 그릴 때 지원 경로(`findfile`)에서 찾고, 없으면 모듈의 `*XXX-FOLDER*` 에서 찾아 로드합니다.
  - `gcaddoc.lsp` 자동 로드 목록에는 넣지 않습니다. 파일이 없으면 미리보기 칸만 비고 모듈은 그대로 동작합니다.
- 그리는 방법 : 모듈의 블록 작도 함수를 **최종 블록과 같은 인자**(`XXX:DrawArgs`, 흐름과 미리보기가 같이 씀)로
  이름 없는 임시 블록(*U)에 그린 뒤 → 선분으로 바꿔 DCL image 타일에 맞춰 그리고 → 임시 블록을 지웁니다. 도면에는 아무것도 남지 않습니다.
- 크기 : 뷰마다 칸(46 × 16, GstarCAD 에서 322 × 192 px)에 맞춰 키웁니다. 색은 도면 색 그대로입니다.
- 20 m 를 넘는 그림은 생략합니다(`*SPV-MAXLEN*` 20000). 체인은 피치 수 × 10, 탭은 실제 구멍 깊이(해칭이 있으면 4배)로 판단합니다.
  - 이유 문구 "No preview: over 20 m (block made as typed)" 는 볼트·형강·관·체인에서는 맨 아래 오류 칸에, 관이음·탭에서는 안내 줄에 나옵니다.
  - 기어·스프로킷·베어링은 이유 문구 없이 그림만 비웁니다.
- 검증 : 작업 폴더의 `tools/preview` 하네스(대화상자 흐름 모의 + 독립 렌더러 대조 + GstarCAD 실기 재생)로 130가지 경우 317회 실행 실패 0, 실기 297건 일치

## 자동 로드 (GstarCAD 실행·도면 열 때마다)

### 방법 A — 자동 설치 (권장)
`SPart_Setup.exe` 또는 `install.bat` 이 설치 폴더를 지원 파일 검색 경로에 등록하고 `gcaddoc.lsp` 를 준비합니다.
자세한 동작은 `README_Install.md` 를 보세요.

### 방법 B — gcaddoc.lsp 를 손으로 (도면을 열 때마다 자동 실행)
1. `gcaddoc.lsp` 를 SPart 파일들과 같은 폴더에 복사
2. `OPTIONS` → 파일 → **지원 파일 검색 경로** 에 그 폴더 추가 → 맨 위로 이동 → 확인
3. 재시작 후 `F2`(명령 기록)에서 `[SPart] gcaddoc.lsp start` 확인
   - gcaddoc.lsp 는 인코딩 문제를 피하려고 **영문(ASCII)만** 사용, 파일 탐색도 지원 경로로만 함

### 방법 C — APPLOAD 시작 세트 (파일 수정 없이)
`AP` → 시작 세트 **내용** → **추가** → SPPipe / SPProfile / SPBolt / SPTap / SPGear / SPSprocket / SPBearing / SPChain / SPart 의 `.lsp` 선택 → 닫기
(`SPPreview.lsp` 는 넣지 않아도 됩니다. 방법 A·B 와 같이 쓰면 중복 로드되므로 하나만 사용)

### 안 될 때 확인 (명령줄에 입력)
| 입력 | 정상 결과 | nil 이면 |
|---|---|---|
| `(findfile "gcaddoc.lsp")` | 방금 둔 파일 경로 | 지원 경로 미등록 → 2번 다시 |
| `(findfile "SPPipe.lsp")` | SPPipe.lsp 경로 | 모듈이 지원 경로 밖에 있음 |
| `(findfile "SPPreview.lsp")` | SPPreview.lsp 경로 | 미리보기 파일이 없음 (미리보기 칸이 검게만 보임) |
| `(getvar "LISPSYS")` | 숫자 | 참고용 (인코딩 설정) |

- 경로가 다른 gcaddoc.lsp 로 나오면 그 파일이 먼저 실행되는 것 → 그 파일에 `(load "SPPipe.lsp")` 등을 추가
- 폴더 이름의 한글이 원인일 수 있으므로, 계속 안 되면 `D:\LISP` 처럼 영문 폴더로 옮겨 시험

## 모듈 구성 및 공통 규칙

각 모듈은 **단독으로 로드되어도 동작**하도록 공통 함수까지 자체 포함합니다.
로드 순서 의존성이 없고, 한 모듈의 오류가 다른 모듈에 영향을 주지 않습니다.

| 분류 | 파일 | 명령어 | 함수 접두사 | 전역변수 | DCL 대화상자 |
|---|---|---|---|---|---|
| 1. 배관류 | SPPipe.lsp / .dcl | `SPPIPE` | `PIPE:` | `*PIPE-…*` | `pipe_…` |
| 2. 형강류 | SPProfile.lsp / .dcl | `SPPROFILE` | `STL:` | `*STL-…*` | `stl_…` |
| 3. BOLT류 | SPBolt.lsp / .dcl | `SPBOLT` | `BLT:` | `*BLT-…*` | `blt_…` |
| 4. TAP류 | SPTap.lsp / .dcl | `SPTAP` | `TAP:` | `*TAP-…*` | `tap_…` |
| 5. GEAR류 | SPGear.lsp / .dcl | `SPGEAR` | `GER:` | `*GER-…*` | `ger_…` |
| 6. SPROCKET류 | SPSprocket.lsp / .dcl | `SPSPROCKET` | `SPK:` | `*SPK-…*` | `spk_…` |
| 7. BEARING류 | SPBearing.lsp / .dcl | `SPBEARING` | `BRG:` | `*BRG-…*` | `brg_…` |
| 8. CHAIN류 | SPChain.lsp / .dcl | `SPCHAIN` | `CHN:` | `*CHN-…*` | `chn_…` |
| 통합 실행 | SPart.lsp / .dcl | `SPART` | `SPA:` | `*SPA-…*` | `spa_…` |
| 뷰 미리보기 | SPPreview.lsp | — | `SPV:` | `*SPV-…*` | (각 모듈 View Type 대화상자의 `preview` 타일) |

- 은선·중심선 : 레이어 03_HIDDEN / 02_CENTER 의 선 하나 (색·선종류 ByLayer, 선종류 축척 0.2 — 2026-12-29, 그 전 0.03. 각 lsp 의 `*XXX-LTS*`)
- 선 색상 통일 : 외곽 ByLayer(0 레이어) / 피치원 등 적색(1) / 가는 실선 녹색(3 — 나사 골지름·나사 바깥지름·이뿌리원) /
  해칭 회색(8, SPTap·SPChain) — 각 lsp 상단 `*XXX-…COLOR*` 로 변경
- 같은 이름 블록은 재사용하지 않고 실행 시마다 재정의 → 코드 수정 사항이 기존 도면 블록에도 반영 (PURGE 불필요)
- **블록 이름에는 작도에 쓰는 값을 모두 넣습니다** — 같은 이름 = 같은 형상.
  (2026-11-13 수정 : 예전에는 기어 이폭·축구멍, 탭 모따기·해칭, 체인 직접입력 치수 등이 이름에 빠져, 다른 부품을 넣으면 기존 삽입 블록이 바뀌었음)
- DCL 라벨·키는 영문(ASCII)만 사용 (한글은 lsp 주석/명령줄 메시지에만)
- 파일 인코딩은 CP949 (GstarCAD 가 읽는 그대로). 고칠 때도 CP949 로 저장하세요
- 새 모듈은 SPPipe.lsp 를 복사한 뒤 접두사를 일괄 치환하고 데이터·작도부만 교체. 미리보기를 붙이려면 다른 모듈의 `XXX:DrawArgs` / `XXX:Preview` 를 참고

## 판 이력 (묶음)

- **v1.1 (2026-11-15)** : 투상·ISO·설치 오류 수정(2026-11-13~14), CADMAS 대조 표 수정(스프링와셔 M3~M5, 유니트 베어링 21칸, 관 두께 250A/300A),
  View Type 미리보기, 설치기 v1.1(GstarCAD 2026 `GCAD` 경로 값, gcaddoc.lsp 보존), `SPart_Setup.exe`
- **v1 (2026-10-06)** : 첫 배포 묶음
