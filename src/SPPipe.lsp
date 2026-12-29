;;; ============================================================
;;; SPPipe.lsp  v3.6 - 배관류(PIPE / PIPE 이음) 표준부품 블록 생성기
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPPIPE
;;; 파일   : SPPipe.lsp + SPPipe.dcl  (같은 폴더, APPLOAD 로 lsp 만 로드)
;;; 이름규칙: 함수 PIPE:xxx / 전역변수 *PIPE-xxx* / DCL 대화상자 pipe_xxx
;;;           -> 추후 SPSteel.lsp(STL:), SPBolt.lsp(BLT:) 와 이름이 겹치지 않음
;;;
;;; 주의: 규격 데이터는 공개 참고자료를 정리한 대표값입니다.
;;;       발주/구조계산 등 정확도가 중요한 용도는 최신 표준 원문과 대조하세요.
;;;
;;; 관이음 치수 기준 : KS B 1541 / JIS B 2311 (KS D 3507 관과 같은 A 호칭 계열)
;;;   ASME B16.9 와는 45도 롱 엘보(3인치 이하)와 mm 반올림 방식이 달라 섞어 쓰지 않음
;;;
;;; v3.0 (2026-11-14)
;;;   - 180도 엘보 정면도 : 빠져 있던 아래쪽 외곽선과 내경 은선 추가 (위아래 대칭)
;;;   - 캡 E : 근사식 0.5*OD+5 -> KS/JIS 표값 (15A 15.8 -> 25.4, 300A 164.2 -> 152.4)
;;;            측면도 = 직관부 + 2:1 반타원 돔, 전체 길이 = E, 돔 안쪽면 은선 추가
;;;            (직접입력 E 가 OD/2 보다 작으면 길이가 E 와 다르고 용접단면 선이 빠지던 문제 해결)
;;;            직접입력 자동 E = OD 가 가장 가까운 표 규격의 E
;;;   - 동등 티 C : ASME mm 반올림값 -> KS/JIS 값 (15A 25.0 -> 25.4, 20A 29.0 -> 28.6 등)
;;;   - 표 주석과 대화상자 제목의 규격 표기를 KS/JIS 로 정리
;;;
;;; v3.1 (2026-11-14)
;;;   - 2단계 대화상자에서 Reducer(동심/편심)를 골라도 90도 롱 엘보가 그려지던 문제 수정
;;;     (선택 결과를 읽는 키 목록에 RED / ERED 가 빠져 있었음)
;;;   - 레듀서 H : 근사식 0.75*(OD1+OD2) -> KS/JIS 표값 (대구경 호칭으로 정해짐.
;;;     25Ax15A 41.8 -> 50.8, 300Ax250A 439.4 -> 203.2). 편심도 같은 H
;;;   - 축소티 M : 근사식 max(0.9C, OD/2+1) -> KS/JIS 표값 (50Ax20A 57.2 -> 44.5 등)
;;;   - 레듀서·축소티 표준 목록은 KS/JIS 에 있는 조합만 (175A / 225A 는 관이음 규격에 없어 제외)
;;;   - 직접입력 자동값 : 레듀서 H, 티·축소티 C, 축소티 M 을 OD 가 가장 가까운 표 규격 값으로
;;;     (티 C 는 v3.0 까지 근사식 0.757*OD+8.9)
;;;
;;; v3.2 (2026-11-14)
;;;   - 관 두께 250A 6.6 -> 6.4, 300A 6.9 -> 7.0 (현행 KS D 3507. 옛 값은 JIS G 3452 값이 섞인 것)
;;;     같은 두께를 쓰는 관·슬리브·엘보·동경티·캡 표 8곳 모두. 15A~225A 는 원래 현행 KS 값
;;;
;;; v3.3 (2026-11-15)
;;;   v3.4 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   - View Type 대화상자 미리보기 (관·관이음 대화상자, SPPreview.lsp). 관이음은 안내 줄로 뷰별 모양 설명
;;;
;;; v3.5 (2026-12-11)
;;;   - 스케줄(관 두께) 선택 : 표준 목록에서 관경(호칭)을 고른 다음 스케줄을 고름 (관·슬리브·관이음 전부)
;;;     SPP(KS D 3507, v3.4 까지의 두께) / SCH20~80(KS D 3562) / SCH100~160(KS D 3564) / SCH5S~20S(KS D 3576 STS)
;;;     레듀서·축소티는 두 호칭을 고른 뒤, 두 호칭에 모두 있는 스케줄만 목록에 나옴
;;;   - 관이음 치수(F·H·C·E·M)는 스케줄과 관계없이 KS B 1541 / JIS B 2311 표값 그대로, 두께 t 만 바뀜
;;;   - 블록 이름 : SPP 는 v3.4 이름 그대로, 스케줄이면 호칭 뒤에 붙임 (PIPE-50A-SCH40-F-L1000, EL90L-50A-SCH80-SIDE)
;;;   - 축소티 분기관 두께 = 분기관 호칭의 두께 (v3.4 까지는 본관 두께를 분기관에도 썼음)
;;; v3.6 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*PIPE-LTS*)
;;; ============================================================

(vl-load-com)

(setq *PIPE-FOLDER*   "D:\\설계자료\\LISP\\")  ; DCL 검색 보조 경로
(setq *PIPE-BLKLAYER* "0")    ; 블록 내부 도형 레이어 (0 = 삽입 레이어 속성 따름)
(setq *PIPE-LS*       1.0)    ; 은선/중심선 패턴 배율 (작도 시 OD 기준 자동 설정)
(setq *PIPE-CTRCOLOR* 1)      ; 중심선 색상 (1=적색) - 바꾸려면 이 값만 수정
(setq *PIPE-DEBUG*    nil)    ; T 로 바꾸면 디버그 메시지 출력

;; ------------------------------------------------------------
;; 1. 표준 규격 데이터
;; ------------------------------------------------------------

;; 파이프/슬리브 - KS D 3507 : (호칭 OD t)
;;   t = 현행 KS D 3507 두께 (15A 2.65 ... 300A 7.0). JIS G 3452(SGP) 는 두께가 다름
;;   (15A 2.8, 32A 3.5, 65A 4.2, 250A 6.6, 300A 6.9 등) - JIS 관으로 그리려면 이 표와 아래 관이음 표의 t 를 함께 바꿈
(setq *PIPE-DATA*
 '(
   ("15A"  21.7  2.65) ("20A"  27.2  2.65) ("25A"  34.0  3.25)
   ("32A"  42.7  3.25) ("40A"  48.6  3.25) ("50A"  60.5  3.65)
   ("65A"  76.3  3.65) ("80A"  89.1  4.05) ("90A"  101.6 4.05)
   ("100A" 114.3 4.5)  ("125A" 139.8 4.85) ("150A" 165.2 4.85)
   ("175A" 190.7 5.3)  ("200A" 216.3 5.85) ("225A" 241.8 6.2)
   ("250A" 267.4 6.4)  ("300A" 318.5 7.0)
  )
)

;; 용접 슬리브 : (호칭 OD t L)  - 관이음류이므로 길이 L 도 규격값으로 고정
;; ※ L 은 임시값입니다. 사내/발주 기준 길이로 이 표의 4번째 값만 수정하세요.
(setq *PIPE-SLEEVE*
 '(
   ("15A"  21.7  2.65 100.0) ("20A"  27.2  2.65 100.0) ("25A"  34.0  3.25 100.0)
   ("32A"  42.7  3.25 100.0) ("40A"  48.6  3.25 100.0) ("50A"  60.5  3.65 100.0)
   ("65A"  76.3  3.65 150.0) ("80A"  89.1  4.05 150.0) ("90A"  101.6 4.05 150.0)
   ("100A" 114.3 4.5  150.0) ("125A" 139.8 4.85 150.0) ("150A" 165.2 4.85 150.0)
   ("175A" 190.7 5.3  200.0) ("200A" 216.3 5.85 200.0) ("225A" 241.8 6.2  200.0)
   ("250A" 267.4 6.4  200.0) ("300A" 318.5 7.0  200.0)
  )
)

;; 90도 롱 엘보 - KS B 1541 / JIS B 2311 F(롱), 사용자 카탈로그 15A~300A 대조 완료
;;   (20A 도 38.1 - JIS 표기. ASME B16.9 3/4" 와 다름) : (호칭 OD t F)
(setq *PIPE-ELBOW-90LR*
 '(
   ("15A"  21.7  2.65 38.1) ("20A"  27.2  2.65 38.1) ("25A"  34.0  3.25 38.1)
   ("32A"  42.7  3.25 47.6) ("40A"  48.6  3.25 57.2) ("50A"  60.5  3.65 76.2)
   ("65A"  76.3  3.65 95.3) ("80A"  89.1  4.05 114.3) ("90A"  101.6 4.05 133.4)
   ("100A" 114.3 4.5  152.4) ("125A" 139.8 4.85 190.5) ("150A" 165.2 4.85 228.6)
   ("200A" 216.3 5.85 304.8) ("250A" 267.4 6.4  381.0) ("300A" 318.5 7.0  457.2)
  )
)

;; 90도 숏 엘보 - KS B 1541 / JIS B 2311 F(쇼트), 사용자 카탈로그 대조 완료 : (호칭 OD t F)
(setq *PIPE-ELBOW-90SR*
 '(
   ("25A"  34.0  3.25 25.4) ("32A"  42.7  3.25 31.8) ("40A"  48.6  3.25 38.1)
   ("50A"  60.5  3.65 50.8) ("65A"  76.3  3.65 63.5) ("80A"  89.1  4.05 76.2)
   ("90A"  101.6 4.05 88.9) ("100A" 114.3 4.5  101.6) ("125A" 139.8 4.85 127.0)
   ("150A" 165.2 4.85 152.4) ("200A" 216.3 5.85 203.2) ("250A" 267.4 6.4  254.0)
   ("300A" 318.5 7.0  304.8)
  )
)

;; 45도 롱 엘보 - KS B 1541-92 / JIS B 2311-1991 카탈로그값 (H 컬럼) : (호칭 OD t H)
;;   H = F(롱) x tan22.5 를 0.1mm 로 반올림한 값. 15A~50A 는 일본 JIS 카탈로그와도 일치.
;;   ASME B16.9 의 B 는 3인치 이하에서 이 값보다 큼(25A 22 등) - 기준은 KS/JIS (v3.0 사용자 결정)
(setq *PIPE-ELBOW-45LR*
 '(
   ("15A"  21.7  2.65 15.8) ("20A"  27.2  2.65 15.8) ("25A"  34.0  3.25 15.8)
   ("32A"  42.7  3.25 19.7) ("40A"  48.6  3.25 23.7) ("50A"  60.5  3.65 31.6)
   ("65A"  76.3  3.65 39.5) ("80A"  89.1  4.05 47.3) ("90A"  101.6 4.05 55.3)
   ("100A" 114.3 4.5  63.1) ("125A" 139.8 4.85 78.9) ("150A" 165.2 4.85 94.7)
   ("200A" 216.3 5.85 126.3) ("250A" 267.4 6.4  157.8) ("300A" 318.5 7.0  189.4)
  )
)

;; 45도 숏 엘보 - 근사값(참고용, R=1.0D 기준) : (호칭 OD t B)
(setq *PIPE-ELBOW-45SR*
 '(
   ("25A"  34.0  3.25 10.5) ("32A"  42.7  3.25 13.2) ("40A"  48.6  3.25 15.8)
   ("50A"  60.5  3.65 21.0) ("65A"  76.3  3.65 26.3) ("80A"  89.1  4.05 31.6)
   ("90A"  101.6 4.05 36.8) ("100A" 114.3 4.5  42.1) ("125A" 139.8 4.85 52.6)
   ("150A" 165.2 4.85 63.1) ("200A" 216.3 5.85 84.2) ("250A" 267.4 6.4  105.2)
   ("300A" 318.5 7.0  126.3)
  )
)

;; 동등 티 - KS B 1541 / JIS B 2311 C : (호칭 OD t C)
;;   인치 치수를 0.1mm 로 환산한 JIS 표기값 (15A~300A 전체가 Awaji 카탈로그(MISUMI 수록) 동경 T 치수표와 일치, v3.1 확인).
;;   v2.9 까지는 ASME B16.9 의 mm 반올림값(25/29/38/48 ...)이었음
(setq *PIPE-TEE-EQUAL*
 '(
   ("15A"  21.7  2.65 25.4) ("20A"  27.2  2.65 28.6) ("25A"  34.0  3.25 38.1)
   ("32A"  42.7  3.25 47.6) ("40A"  48.6  3.25 57.2) ("50A"  60.5  3.65 63.5)
   ("65A"  76.3  3.65 76.2) ("80A"  89.1  4.05 85.7) ("90A"  101.6 4.05 95.3)
   ("100A" 114.3 4.5  104.8) ("125A" 139.8 4.85 123.8) ("150A" 165.2 4.85 142.9)
   ("200A" 216.3 5.85 177.8) ("250A" 267.4 6.4  215.9) ("300A" 318.5 7.0  254.0)
  )
)


;; 캡(관 끝마개) - KS B 1541 / JIS B 2311 E (용접단면 ~ 돔 끝 전체 길이) : (호칭 OD t E)
;;   15A 25.4 / 20A 25.4 / 25A 38.1 은 일본 JIS 카탈로그와 일치, 나머지는 같은 인치 치수
;;   (ASME B16.9 E 25/38/51/64/76/89/102/127/152)의 0.1mm 환산. v2.9 까지는 근사식 0.5*OD+5
(setq *PIPE-CAP*
 '(
   ("15A"  21.7  2.65 25.4) ("20A"  27.2  2.65 25.4) ("25A"  34.0  3.25 38.1)
   ("32A"  42.7  3.25 38.1) ("40A"  48.6  3.25 38.1) ("50A"  60.5  3.65 38.1)
   ("65A"  76.3  3.65 38.1) ("80A"  89.1  4.05 50.8) ("90A"  101.6 4.05 63.5)
   ("100A" 114.3 4.5  63.5) ("125A" 139.8 4.85 76.2) ("150A" 165.2 4.85 88.9)
   ("200A" 216.3 5.85 101.6) ("250A" 267.4 6.4  127.0) ("300A" 318.5 7.0  152.4)
  )
)

;; 레듀서(동심·편심 공통) - KS B 1541 / JIS B 2311 : (대구경 H 소구경 ...)
;;   H = 끝면 사이 전체 길이. 대구경 호칭만으로 정해짐. 소구경은 규격에 있는 조합만
;;   (Awaji 카탈로그(MISUMI 수록) 레듀서 치수표와 대조. ASME B16.9 H 의 인치값 0.1mm 환산과 같음)
;;   OD / t 는 *PIPE-DATA* 에서 가져옴. v3.0 까지는 근사식 0.75*(OD1+OD2) 에 모든 작은 호칭 허용
(setq *PIPE-REDUCER*
 '(
   ("20A"  38.1  "15A")
   ("25A"  50.8  "20A" "15A")
   ("32A"  50.8  "25A" "20A" "15A")
   ("40A"  63.5  "32A" "25A" "20A" "15A")
   ("50A"  76.2  "40A" "32A" "25A" "20A")
   ("65A"  88.9  "50A" "40A" "32A" "25A")
   ("80A"  88.9  "65A" "50A" "40A" "32A")
   ("90A"  101.6 "80A" "65A" "50A" "40A" "32A")
   ("100A" 101.6 "90A" "80A" "65A" "50A" "40A")
   ("125A" 127.0 "100A" "90A" "80A" "65A" "50A")
   ("150A" 139.7 "125A" "100A" "90A" "80A" "65A")
   ("200A" 152.4 "150A" "125A" "100A" "90A")
   ("250A" 177.8 "200A" "150A" "125A" "100A")
   ("300A" 203.2 "250A" "200A" "150A" "125A")
  )
)

;; 축소티 - KS B 1541 / JIS B 2311 : (본관 (분기 M) ...)
;;   본관 C 는 같은 호칭 동등 티(*PIPE-TEE-EQUAL*)의 C, M = 본관 중심 ~ 분기관 끝면
;;   (Awaji 카탈로그(MISUMI 수록) 축소티 치수표와 대조. 레듀서와 조합이 다름 : 90A x 32A 는 없음)
;;   v3.0 까지는 근사식 M = max(0.9*C, OD/2+1) 에 모든 작은 호칭 허용
(setq *PIPE-TEE-REDUCING*
 '(
   ("20A"  ("15A" 28.6))
   ("25A"  ("20A" 38.1) ("15A" 38.1))
   ("32A"  ("25A" 47.6) ("20A" 47.6) ("15A" 47.6))
   ("40A"  ("32A" 57.2) ("25A" 57.2) ("20A" 57.2) ("15A" 57.2))
   ("50A"  ("40A" 60.3) ("32A" 57.2) ("25A" 50.8) ("20A" 44.5))
   ("65A"  ("50A" 69.9) ("40A" 66.7) ("32A" 63.5) ("25A" 57.2))
   ("80A"  ("65A" 82.6) ("50A" 76.2) ("40A" 73.0) ("32A" 69.9))
   ("90A"  ("80A" 92.1) ("65A" 88.9) ("50A" 82.6) ("40A" 79.4))
   ("100A" ("90A" 101.6) ("80A" 98.4) ("65A" 95.3) ("50A" 88.9) ("40A" 85.7))
   ("125A" ("100A" 117.5) ("90A" 114.3) ("80A" 111.1) ("65A" 108.0) ("50A" 104.8))
   ("150A" ("125A" 136.5) ("100A" 130.2) ("90A" 127.0) ("80A" 123.8) ("65A" 120.7))
   ("200A" ("150A" 168.3) ("125A" 161.9) ("100A" 155.6) ("90A" 152.4))
   ("250A" ("200A" 203.2) ("150A" 193.7) ("125A" 190.5) ("100A" 184.2))
   ("300A" ("250A" 241.3) ("200A" 228.6) ("150A" 219.1) ("125A" 215.9))
  )
)

;; 스케줄(관 두께) - v3.5 : 관경을 고른 다음 스케줄을 고르면 관·관이음을 그 두께로 그림
;;   OD 는 호칭별 *PIPE-DATA* 그대로 (KS D 3507 / 3562 / 3564 / 3576 의 A 호칭 외경이 같음)
;;   SCH20~80   : KS D 3562 압력 배관용 탄소 강관(SPPS) = JIS G 3454 (STPG)
;;   SCH100~160 : KS D 3564 고압 배관용 탄소 강관(SPPH) = JIS G 3455. KS D 3570(SPHT) 도 같은 값
;;   SCH5S~20S  : KS D 3576 배관용 스테인리스 강관 = JIS G 3459. STS 의 SCH40·80·120·160 은 위 탄소강 값과 같음
;;   CADMAS 표준부품 도움말의 STPG(KS D 3562-89)·STPT 표와 스테인리스 관이음 두께 표에서 옮김 (v3.5 대조)
;;   SCH10 은 KS D 3562 에서 350A 부터라 이 표(15A~300A)에 없음. 175A·225A 는 스케줄 규격에 없는 호칭 -> SPP 만
;;   관이음은 이어지는 관과 같은 스케줄 두께로 그림 (KS B 1541 / JIS B 2312 관이음 두께 = 관 두께)
;; 열 이름과 목록에 함께 보이는 규격 : (스케줄 . 규격)
(setq *PIPE-SCH-COLS*
 '(("SCH20" . "KS D 3562")  ("SCH30" . "KS D 3562")  ("SCH40" . "KS D 3562")  ("SCH60" . "KS D 3562")
   ("SCH80" . "KS D 3562")  ("SCH100" . "KS D 3564") ("SCH120" . "KS D 3564") ("SCH140" . "KS D 3564")
   ("SCH160" . "KS D 3564") ("SCH5S" . "KS D 3576 STS") ("SCH10S" . "KS D 3576 STS") ("SCH20S" . "KS D 3576 STS"))
)
;; (호칭 t...) : t 순서 = *PIPE-SCH-COLS*, 0 = 그 호칭에 없는 스케줄
(setq *PIPE-SCHEDULE*
 '(
   ;; 호칭  SCH20 SCH30 SCH40 SCH60 SCH80 SCH100 SCH120 SCH140 SCH160  SCH5S SCH10S SCH20S
   ("15A"   0     0     2.8   3.2   3.7   0      0      0      4.7     1.65  2.1    2.5)
   ("20A"   0     0     2.9   3.4   3.9   0      0      0      5.5     1.65  2.1    2.5)
   ("25A"   0     0     3.4   3.9   4.5   0      0      0      6.4     1.65  2.8    3.0)
   ("32A"   0     0     3.6   4.5   4.9   0      0      0      6.4     1.65  2.8    3.0)
   ("40A"   0     0     3.7   4.5   5.1   0      0      0      7.1     1.65  2.8    3.0)
   ("50A"   3.2   0     3.9   4.9   5.5   0      0      0      8.7     1.65  2.8    3.5)
   ("65A"   4.5   0     5.2   6.0   7.0   0      0      0      9.5     2.1   3.0    3.5)
   ("80A"   4.5   0     5.5   6.6   7.6   0      0      0      11.1    2.1   3.0    4.0)
   ("90A"   4.5   0     5.7   7.0   8.1   0      0      0      12.7    2.1   3.0    4.0)
   ("100A"  4.9   0     6.0   7.1   8.6   0      11.1   0      13.5    2.1   3.0    4.0)
   ("125A"  5.1   0     6.6   8.1   9.5   0      12.7   0      15.9    2.8   3.4    5.0)
   ("150A"  5.5   0     7.1   9.3   11.0  0      14.3   0      18.2    2.8   3.4    5.0)
   ("200A"  6.4   7.0   8.2   10.3  12.7  15.1   18.2   20.6   23.0    2.8   4.0    6.5)
   ("250A"  6.4   7.8   9.3   12.7  15.1  18.2   21.4   25.4   28.6    3.4   4.0    6.5)
   ("300A"  6.4   8.4   10.3  14.3  17.4  21.4   25.4   28.6   33.3    4.0   4.5    6.5)
  )
)

;; ------------------------------------------------------------
;; 2. 공통 유틸리티
;; ------------------------------------------------------------

(defun PIPE:Dbg (s) (if *PIPE-DEBUG* (princ (strcat "\n[DEBUG] " s))))

;; AutoLISP 에는 tan 함수가 없으므로 직접 정의 (v1 의 45도 정면도 오류 원인)
(defun PIPE:Tan (a) (/ (sin a) (cos a)))

(defun PIPE:Num->Str (v / s)
  (setq s (rtos (float v) 2 4))
  ;; 지역설정이 소수점 쉼표(1,6)인 PC 대비 : 블록 이름에 쉼표 불가 -> 점으로 통일
  (while (vl-string-search "," s)
    (setq s (strcat (substr s 1 (vl-string-search "," s)) "." (substr s (+ 2 (vl-string-search "," s)))))
  )
  ;; 소수점이 있을 때만 뒤쪽 0 제거 (정수 40 -> "4" 로 잘리던 버그 수정)
  (if (vl-string-search "." s)
    (progn
      (while (and (> (strlen s) 1) (= (substr s (strlen s) 1) "0"))
        (setq s (substr s 1 (1- (strlen s))))
      )
      (if (= (substr s (strlen s) 1) ".")
        (setq s (substr s 1 (1- (strlen s))))
      )
    )
  )
  s
)

(defun PIPE:IsFitting (ptype)
  (member ptype (list "EL90L" "EL90S" "EL45L" "EL45S" "EL180L" "EL180S" "TE" "RT" "CAP" "RED" "ERED"))
)

;; ---- 기본 도형 (블록 내부 레이어 *PIPE-BLKLAYER*, color=nil 이면 ByLayer) ----
(defun PIPE:Line (p1 p2 color)
  (entmake
    (append
      (list '(0 . "LINE") (cons 8 *PIPE-BLKLAYER*)
            (cons 10 (list (car p1) (cadr p1) 0.0))
            (cons 11 (list (car p2) (cadr p2) 0.0)))
      (if color (list (cons 62 color)))
    )
  )
)

(defun PIPE:Circle (ctr r color)
  (entmake
    (append
      (list '(0 . "CIRCLE") (cons 8 *PIPE-BLKLAYER*)
            (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r))
      (if color (list (cons 62 color)))
    )
  )
)

;; ARC 는 50(시작각) -> 51(끝각) 반시계 방향, 각도는 라디안
(defun PIPE:Arc (ctr r a1 a2 color)
  (entmake
    (append
      (list '(0 . "ARC") (cons 8 *PIPE-BLKLAYER*)
            (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r)
            (cons 50 a1) (cons 51 a2))
      (if color (list (cons 62 color)))
    )
  )
)

;; ptbList : ((점 . bulge) ...)  / bulge 0 이면 직선 구간
(defun PIPE:MakeLWPolyBulge (ptbList closed / dxf item)
  (setq dxf
    (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *PIPE-BLKLAYER*)
          '(100 . "AcDbPolyline") (cons 90 (length ptbList)) (cons 70 (if closed 1 0)))
  )
  (foreach item ptbList
    (setq dxf (append dxf (list (cons 10 (list (car (car item)) (cadr (car item))))
                                (cons 42 (cdr item)))))
  )
  dxf
)

(defun PIPE:MakeLWPoly (ptlist closed)
  (PIPE:MakeLWPolyBulge (mapcar '(lambda (p) (cons p 0.0)) ptlist) closed)
)

;; ---- 선종류 패턴 (선종류 파일 없이 짧은 선/호 조각으로 직접 표현) ----
;; pat = (대시 간격 대시 간격 ...) 반복, s0 = 패턴 시작 오프셋(음수 가능)
;; 반환 : 0~len 구간으로 잘린 대시 구간 리스트 ((a b) ...)
(defun PIPE:PatternRanges (len pat s0 / res s i n d a b)
  (setq res nil s s0 i 0 n (length pat))
  (if (> len 1e-6)
    (while (< s len)
      (setq d (nth i pat))
      (if (= (rem i 2) 0)
        (progn
          (setq a (max 0.0 s) b (min len (+ s d)))
          (if (> (- b a) 1e-6) (setq res (cons (list a b) res)))
        )
      )
      (setq s (+ s d) i (rem (1+ i) n))
    )
  )
  (reverse res)
)

(defun PIPE:HidPat () (list (* 4.0 *PIPE-LS*) (* 2.0 *PIPE-LS*)))
(defun PIPE:CtrPat () (mapcar '(lambda (x) (* x *PIPE-LS*)) (list 12.0 2.0 3.0 2.0)))
;; 중심선을 가운데서 양쪽으로 그릴 때, 짧은 대시가 정확히 중앙에 오도록 하는 오프셋
(defun PIPE:CtrS0 () (* -15.5 *PIPE-LS*))

(defun PIPE:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (PIPE:PatternRanges (distance p1 p2) pat s0)
    (PIPE:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color)
  )
)

;; a1 -> a2 방향으로 패턴 배치 (a2 < a1 허용)
(defun PIPE:PatArc (ctr rad a1 a2 pat s0 color / r sgn b1 b2)
  (setq sgn (if (< a2 a1) -1.0 1.0))
  (foreach r (PIPE:PatternRanges (* rad (abs (- a2 a1))) pat s0)
    (setq b1 (+ a1 (* sgn (/ (car r) rad)))
          b2 (+ a1 (* sgn (/ (cadr r) rad))))
    (PIPE:Arc ctr rad (min b1 b2) (max b1 b2) color)
  )
)

;; 은선(노랑 2) / 중심선(적색 1, *PIPE-CTRCOLOR*)
(defun PIPE:HiddenPat (p1 p2) (PIPE:PatLine p1 p2 (PIPE:HidPat) 0.0 2))

(defun PIPE:CenterPat (p1 p2 / m)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0)))
  (PIPE:PatLine m p1 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
  (PIPE:PatLine m p2 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
)

(defun PIPE:HiddenArcPat (ctr rad a1 a2) (PIPE:PatArc ctr rad a1 a2 (PIPE:HidPat) 0.0 2))

(defun PIPE:CenterArcPat (ctr rad a1 a2 / m)
  (setq m (/ (+ a1 a2) 2.0))
  (PIPE:PatArc ctr rad m a1 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
  (PIPE:PatArc ctr rad m a2 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
)

;; ---- 반타원 (캡 돔, v3.0) : 중심 ctr, 세로 반폭 a(y 방향), +x 방향 깊이 b (0 < b <= a) ----
;; ELLIPSE 장축 벡터를 (0,-a) 로 두면 매개변수 0 -> pi 가 (0,-a) -> (b,0) -> (0,a) 를 지남
(defun PIPE:EllPt (ctr a b p)
  (list (+ (car ctr) (* b (sin p))) (- (cadr ctr) (* a (cos p))))
)

(defun PIPE:EllArc (ctr a b p1 p2 color)
  (entmake
    (append
      (list '(0 . "ELLIPSE") '(100 . "AcDbEntity") (cons 8 *PIPE-BLKLAYER*))
      (if color (list (cons 62 color)))
      (list '(100 . "AcDbEllipse")
            (cons 10 (list (car ctr) (cadr ctr) 0.0))
            (cons 11 (list 0.0 (- a) 0.0))
            (cons 40 (/ b a)) (cons 41 p1) (cons 42 p2))
    )
  )
)

;; 반타원 둘레 길이 -> 매개변수 변환표 ((누적길이 . 매개변수) ...) : 90 등분 꺾은선 근사
(defun PIPE:EllTable (ctr a b / n i p q prev acc tbl)
  (setq n 90 i 0 acc 0.0 prev (PIPE:EllPt ctr a b 0.0) tbl (list (cons 0.0 0.0)))
  (while (< i n)
    (setq i    (1+ i)
          p    (* pi (/ (float i) n))
          q    (PIPE:EllPt ctr a b p)
          acc  (+ acc (distance prev q))
          prev q
          tbl  (cons (cons acc p) tbl))
  )
  (reverse tbl)
)

(defun PIPE:EllParam (tbl d / prev res)
  (setq prev (car tbl))
  (foreach r (cdr tbl)
    (if (and (not res) (<= d (car r)))
      (setq res (+ (cdr prev)
                   (* (- (cdr r) (cdr prev))
                      (/ (- d (car prev)) (max 1e-12 (- (car r) (car prev)))))))
    )
    (setq prev r)
  )
  (if res res (cdr prev))
)

;; 반타원 은선 : 길이 기준 은선 패턴(노랑 2)을 매개변수 구간으로 바꿔 ELLIPSE 조각으로 작도
(defun PIPE:HiddenEllPat (ctr a b / tbl)
  (setq tbl (PIPE:EllTable ctr a b))
  (foreach r (PIPE:PatternRanges (car (last tbl)) (PIPE:HidPat) 0.0)
    (PIPE:EllArc ctr a b (PIPE:EllParam tbl (car r)) (PIPE:EllParam tbl (cadr r)) 2)
  )
)
;; ---- 은선·중심선 한 줄 작도 (v3.4) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *PIPE-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *PIPE-LTS* 0.2)   ; v3.6 : 0.03 -> 0.2
(setq *PIPE-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *PIPE-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun PIPE:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *PIPE-CTRLAYER* 1 "CENTER") (list *PIPE-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun PIPE:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *PIPE-LTS*)))) T))
)
(defun PIPE:LtLine (p1 p2 lt lay)
  (PIPE:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun PIPE:Hidden (p1 p2)
  (if (not (PIPE:LtLine p1 p2 "HIDDEN" *PIPE-HIDLAYER*)) (PIPE:HiddenPat p1 p2))
)
(defun PIPE:Center (p1 p2)
  (if (not (PIPE:LtLine p1 p2 "CENTER" *PIPE-CTRLAYER*)) (PIPE:CenterPat p1 p2))
)
;; 호·반타원 (v3.4) : ARC / ELLIPSE 하나
(defun PIPE:LtArc (ctr rad a1 a2 lt lay)
  (PIPE:LtMake (list '(0 . "ARC") (cons 8 lay)
      (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 rad)
      (cons 50 (min a1 a2)) (cons 51 (max a1 a2))) lt)
)
(defun PIPE:HiddenArc (ctr rad a1 a2)
  (if (not (PIPE:LtArc ctr rad a1 a2 "HIDDEN" *PIPE-HIDLAYER*)) (PIPE:HiddenArcPat ctr rad a1 a2))
)
(defun PIPE:CenterArc (ctr rad a1 a2)
  (if (not (PIPE:LtArc ctr rad a1 a2 "CENTER" *PIPE-CTRLAYER*)) (PIPE:CenterArcPat ctr rad a1 a2))
)
(defun PIPE:HiddenEll (ctr a b)
  (if (not (PIPE:LtMake (list '(0 . "ELLIPSE") '(100 . "AcDbEntity") (cons 8 *PIPE-HIDLAYER*)
             '(100 . "AcDbEllipse") (cons 10 (list (car ctr) (cadr ctr) 0.0))
             (cons 11 (list 0.0 (- a) 0.0)) (cons 40 (/ b a)) (cons 41 0.0) (cons 42 pi)) "HIDDEN"))
    (PIPE:HiddenEllPat ctr a b))
)

;; ------------------------------------------------------------
;; 3. 작도 함수 (모든 형상은 원점 기준, 블록 기준점 = 0,0)
;; ------------------------------------------------------------

;; 파이프 단면 : 외경/내경 원 + 십자 중심선
(defun PIPE:DrawPipeSection (OD th / r1)
  (setq r1 (/ OD 2.0))
  (PIPE:Circle '(0.0 0.0) r1 nil)
  (PIPE:Circle '(0.0 0.0) (- r1 th) nil)
  (PIPE:Center (list (- r1) 0.0) (list r1 0.0))
  (PIPE:Center (list 0.0 (- r1)) (list 0.0 r1))
)

;; 파이프 정면/평면 : 외곽 사각형 + 내경 은선 + 축 중심선 (기준점 = 좌측 끝 중심)
(defun PIPE:DrawPipeFront (OD th L / h)
  (setq h (/ OD 2.0))
  (entmake (PIPE:MakeLWPoly (list (list 0.0 (- h)) (list L (- h)) (list L h) (list 0.0 h)) T))
  (PIPE:Hidden (list 0.0 (- h th)) (list L (- h th)))
  (PIPE:Hidden (list 0.0 (- th h)) (list L (- th h)))
  (PIPE:Center (list 0.0 0.0) (list L 0.0))
)

;; 엘보 측면(굽은 형상) : 굽힘 중심 = 원점, 0도 ~ ang 까지
;; CtE : 90도=A, 45도=B (중심-단면 거리)  ->  굽힘반경 R = CtE / tan(ang/2)
(defun PIPE:DrawElbowPlan (OD th CtE angDeg / ang Rc ro ri bulge)
  (setq ang   (* angDeg (/ pi 180.0))
        ;; 180도는 tan(ang/2)=tan(90도) 가 발산하므로 별도 처리 : 이 각도에서는
        ;; CtE 자체가 이미 굽힘반경 R 과 같음 (롱/숏 반경값을 그대로 사용)
        Rc    (if (>= angDeg 179.9) CtE (/ CtE (PIPE:Tan (/ ang 2.0))))
        ro    (/ OD 2.0)
        ri    (- ro th)
        bulge (PIPE:Tan (/ ang 4.0)))
  ;; 외곽 : 바깥 호 -> 끝단면 -> 안쪽 호 -> 시작단면  (v1 은 안쪽 호가 내경 기준이라 비대칭이었음)
  (entmake
    (PIPE:MakeLWPolyBulge
      (list
        (cons (list (+ Rc ro) 0.0) bulge)
        (cons (polar '(0.0 0.0) ang (+ Rc ro)) 0.0)
        (cons (polar '(0.0 0.0) ang (- Rc ro)) (- bulge))
        (cons (list (- Rc ro) 0.0) 0.0)
      )
      T
    )
  )
  ;; 관 내면 은선 + 굽힘 중심선
  (PIPE:HiddenArc '(0.0 0.0) (+ Rc ri) 0.0 ang)
  (PIPE:HiddenArc '(0.0 0.0) (- Rc ri) 0.0 ang)
  (PIPE:CenterArc '(0.0 0.0) Rc 0.0 ang)
)

;; 엘보 정면 : 측면도(굽은 형상)를 옆에서 본 투상. 기준점 = 시작 단면 중심
;; leg   = 끝단면 중심 높이 = R*sin(굴곡각)  -> 측면도 끝단 중심과 같은 높이
;; ratio = nil 이면 원(90도), 0~1 이면 타원 세로비 sin(굴곡각) (45도 = 0.7071)
;;         -> 타원 위/아래 끝이 측면도 끝단의 바깥/안쪽 모서리 높이와 일치
(defun PIPE:DrawElbowFront (OD leg ratio / h vr)
  (setq h (/ OD 2.0) vr (if ratio (* h ratio) h))
  (PIPE:Line (list (- h) 0.0) (list (- h) leg) nil)
  (PIPE:Line (list (- h) 0.0) (list h 0.0) nil)
  (PIPE:Line (list h 0.0) (list h leg) nil)
  (if ratio
    (entmake
      (list
        '(0 . "ELLIPSE") '(100 . "AcDbEntity") (cons 8 *PIPE-BLKLAYER*)
        '(100 . "AcDbEllipse")
        (cons 10 (list 0.0 leg 0.0))
        (cons 11 (list h 0.0 0.0))
        (cons 40 ratio) (cons 41 0.0) (cons 42 (* 2.0 pi))
      )
    )
    (PIPE:Circle (list 0.0 leg) h nil)
  )
  (PIPE:Center (list 0.0 0.0) (list 0.0 (+ leg vr)))
  (PIPE:Center (list (- h) leg) (list h leg))
)

;; 티 측면(T자 형상) : 본관 가로, 분기관 위쪽, 원점 = 본관/분기관 축 교점
;; th = 본관 두께, thb = 분기관 두께 (v3.5 : 축소티는 분기관 호칭의 두께. nil 이면 본관 두께)
(defun PIPE:DrawTeePlan (ODrun Crun ODbr M th thb / ro rb ri rbi)
  (setq ro (/ ODrun 2.0) rb (/ ODbr 2.0))
  (setq ri (- ro th) rbi (- rb (if thb thb th)))
  (entmake
    (PIPE:MakeLWPoly
      (list
        (list (- Crun) (- ro)) (list Crun (- ro)) (list Crun ro)
        (list rb ro) (list rb M) (list (- rb) M)
        (list (- rb) ro) (list (- Crun) ro)
      )
      T
    )
  )
  ;; 관 내면 은선 (벽두께) - 본관은 분기부를 피해서 좌우로만, 분기관은 목 부분 전체 높이
  ;; v2.9 : 분기관 안지름 은선을 본관 바깥면(ro)이 아니라 본관 안지름(ri)까지 내려서
  ;; 그려야 분기관 보어가 본관 유로와 이어진 것처럼 보임(그전까지는 ro~ri 구간이 붕
  ;; 뜬 것처럼 끊겨 보여서 "측면도가 단면도처럼 안 보인다"는 문제의 원인이었음)
  (PIPE:Hidden (list (- Crun) (- ri)) (list Crun (- ri)))
  (PIPE:Hidden (list (- Crun) ri) (list (- rb) ri))
  (PIPE:Hidden (list rb ri) (list Crun ri))
  (PIPE:Hidden (list (- rbi) ri) (list (- rbi) M))
  (PIPE:Hidden (list rbi ri) (list rbi M))
  (PIPE:Center (list (- Crun) 0.0) (list Crun 0.0))
  (PIPE:Center (list 0.0 (- ro)) (list 0.0 M))
)

;; 티 정면(분기관 축 방향에서 본 모습) : 본관 사각형 + 분기관 개구부 원(중앙)
;; (v1 은 원이 본관 밖 M 위치에 떠 있었음 -> 분기 축은 본관 중심을 지나므로 원점으로 수정)
(defun PIPE:DrawTeeFront (ODrun Crun ODbr / ro)
  (setq ro (/ ODrun 2.0))
  (PIPE:Line (list (- Crun) (- ro)) (list Crun (- ro)) nil)
  (PIPE:Line (list Crun (- ro)) (list Crun ro) nil)
  (PIPE:Line (list Crun ro) (list (- Crun) ro) nil)
  (PIPE:Line (list (- Crun) ro) (list (- Crun) (- ro)) nil)
  (PIPE:Circle '(0.0 0.0) (/ ODbr 2.0) nil)
  (PIPE:Center (list (- Crun) 0.0) (list Crun 0.0))
  (PIPE:Center (list 0.0 (- ro)) (list 0.0 ro))
)

;; 캡(관마개) 측면 : 직관부(용접단) + 2:1 반타원 돔. 기준점 = 용접단면 중심, 돔은 +x 방향
;; 전체 길이 = E (KS/JIS 표값). 돔 깊이 dd = OD/4 (2:1 반타원), E 가 더 짧으면 E 로 제한
;; 관벽 안쪽은 은선 : 직관부 +-ri 직선 + 돔 안쪽 반타원(반폭 ri, 깊이 dd-t)
;; (v2.9 는 반구 돔(반경 ro)이라 E < OD/2 이면 길이가 E 와 달랐고 용접단면 선도 빠졌음)
(defun PIPE:DrawCapSide (OD th E / ro ri dd s)
  (setq ro (/ OD 2.0) ri (- ro th)
        dd (min (/ OD 4.0) E)
        s  (- E dd))
  (PIPE:Line (list 0.0 (- ro)) (list 0.0 ro) nil)          ; 용접단면
  (if (> s 0.01)
    (progn
      (PIPE:Line (list 0.0 (- ro)) (list s (- ro)) nil)
      (PIPE:Line (list 0.0 ro) (list s ro) nil)
      (PIPE:Hidden (list 0.0 (- ri)) (list s (- ri)))
      (PIPE:Hidden (list 0.0 ri) (list s ri))
    )
  )
  (PIPE:EllArc (list s 0.0) ro dd 0.0 pi nil)              ; 바깥 돔
  (if (> (- dd th) 0.01) (PIPE:HiddenEll (list s 0.0) ri (- dd th)))
  (PIPE:Center (list 0.0 0.0) (list E 0.0))
)

;; 180도 엘보(리턴벼드) 정면 : 양쪽 파이프 열림구(진입/배출단)를 나란히 표시
;; 중심 간격 = 2*Rc (P(180)=2R, S2/측면과 같은 Rc 사용) - 각 열림구는 외경/내경 원 + 중심선,
;; 벤드 몸통은 두 원의 위/아래 접선(외경 실선)과 내경 은선으로 표현
;; (v3.0 : 아래쪽 외곽선과 은선이 빠져 있던 것 추가 - 끝단 방향 투상은 위아래 대칭)
(defun PIPE:DrawEl180Front (OD th Rc / ro ri cx)
  (setq ro (/ OD 2.0) ri (- ro th) cx (* 2.0 Rc))
  (PIPE:Circle (list 0.0 0.0) ro nil)
  (PIPE:Circle (list 0.0 0.0) ri nil)
  (PIPE:Center (list (- ro) 0.0) (list ro 0.0))
  (PIPE:Center (list 0.0 (- ro)) (list 0.0 ro))
  (PIPE:Circle (list cx 0.0) ro nil)
  (PIPE:Circle (list cx 0.0) ri nil)
  (PIPE:Center (list (- cx ro) 0.0) (list (+ cx ro) 0.0))
  (PIPE:Center (list cx (- ro)) (list cx ro))
  (PIPE:Line (list 0.0 ro) (list cx ro) nil)
  (PIPE:Line (list 0.0 (- ro)) (list cx (- ro)) nil)
  (PIPE:Hidden (list 0.0 ri) (list cx ri))
  (PIPE:Hidden (list 0.0 (- ri)) (list cx (- ri)))
)

;; 레듀서(동심) 테이퍼 측면 : 원점 = 대구경측(입구) 중심, x축 방향으로 HL만큼 테이퍼
;; 대구경(OD1,th1)에서 소구경(OD2,th2)까지 직선 테이퍼로 간략화(실제는 완만한 콘 형상)
(defun PIPE:DrawReducerSide (OD1 th1 OD2 th2 HL / ro1 ri1 ro2 ri2)
  (setq ro1 (/ OD1 2.0) ri1 (- ro1 th1) ro2 (/ OD2 2.0) ri2 (- ro2 th2))
  (entmake
    (PIPE:MakeLWPoly
      (list (list 0.0 (- ro1)) (list HL (- ro2)) (list HL ro2) (list 0.0 ro1))
      T
    )
  )
  (PIPE:Hidden (list 0.0 (- ri1)) (list HL (- ri2)))
  (PIPE:Hidden (list 0.0 ri1) (list HL ri2))
  (PIPE:Center (list 0.0 0.0) (list HL 0.0))
)

;; 레듀서(편심) 테이퍼 측면 : 바닥면(Flat On Bottom) 기준 - 바닥선은 평행 유지,
;; 소구경측 중심이 (OD1-OD2)/2 만큼 아래로 이동한 형상(현장에서 흔한 FOB 배관 기준)
(defun PIPE:DrawEccReducerSide (OD1 th1 OD2 th2 HL / ro1 ri1 ro2 ri2 topEnd cyEnd)
  (setq ro1 (/ OD1 2.0) ri1 (- ro1 th1) ro2 (/ OD2 2.0) ri2 (- ro2 th2))
  (setq topEnd (+ (- ro1) (* 2.0 ro2)) cyEnd (- ro2 ro1))
  (entmake
    (PIPE:MakeLWPoly
      (list (list 0.0 (- ro1)) (list HL (- ro1)) (list HL topEnd) (list 0.0 ro1))
      T
    )
  )
  (PIPE:Hidden (list 0.0 (+ (- ro1) th1)) (list HL (+ (- ro1) th2)))
  (PIPE:Hidden (list 0.0 (- ro1 th1)) (list HL (- topEnd th2)))
  (PIPE:Center (list 0.0 0.0) (list HL cyEnd))
)

;; 엘보 굴곡각 (라디안)
(defun PIPE:ElbowAng (ptype)
  (if (member ptype (list "EL45L" "EL45S")) (/ pi 4.0) (/ pi 2.0))
)

(defun PIPE:DrawByType (ptype vtype dims L / OD th C is45)
  (setq OD (nth 0 dims) th (nth 1 dims) C (nth 2 dims))
  (setq *PIPE-LS* (max 1.0 (/ OD 60.0)))   ; 큰 관일수록 은선/중심선 대시를 길게
  (setq is45 (member ptype (list "EL45L" "EL45S")))
  (cond
    ((member ptype (list "P" "SL"))
     (if (= vtype "S2") (PIPE:DrawPipeSection OD th) (PIPE:DrawPipeFront OD th L))
    )
    ((member ptype (list "EL90L" "EL90S" "EL45L" "EL45S"))
     (cond
       ((= vtype "F")
        ;; 측면도와 높이 일치 : 끝단면 중심 높이 = R*sin(ang), 끝단 타원 세로비 = sin(ang)
        ;; (R = C / tan(ang/2) , 90도는 sin=1 -> 높이 R(=A), 원)
        (PIPE:DrawElbowFront OD
          (* (/ C (PIPE:Tan (/ (PIPE:ElbowAng ptype) 2.0))) (sin (PIPE:ElbowAng ptype)))
          (if is45 (sin (PIPE:ElbowAng ptype)) nil)
        )
       )
       ((= vtype "S2") (PIPE:DrawElbowPlan OD th C (if is45 45.0 90.0)))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ((= ptype "TE")
     (cond
       ((= vtype "F")  (PIPE:DrawTeeFront OD C OD))
       ((= vtype "S2") (PIPE:DrawTeePlan OD C OD C th th))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 축소티 dims = (본관OD 본관t C 분기OD M 분기t) - 분기t 는 표준 목록에서만 (직접입력은 5개, 분기t = 본관t)
    ((= ptype "RT")
     (cond
       ((= vtype "F")  (PIPE:DrawTeeFront OD C (nth 3 dims)))
       ((= vtype "S2") (PIPE:DrawTeePlan OD C (nth 3 dims) (nth 4 dims) th (nth 5 dims)))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 180도 엘보(리턴벤드) : 평면(U자 곡선)이 Front/Side 모두에 해당 - U자 벤드는
    ;; 평면 형상 하나로 정면·측면이 같은 모습이 되므로(대칭), 두 view 모두 같은
    ;; 곡선을 그림. C = 굽힘반경 R (90도 롱/숏과 동일한 반경값을 그대로 사용)
    ((member ptype (list "EL180L" "EL180S"))
     (cond
       ((= vtype "F")  (PIPE:DrawEl180Front OD th C))
       ((= vtype "S2") (PIPE:DrawElbowPlan OD th C 180.0))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 캡(관마개) : Front/Section = 용접단 파이프 단면, Side = 직관부+돔 프로파일
    ((= ptype "CAP")
     (cond
       ((= vtype "S2") (PIPE:DrawCapSide OD th C))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 레듀서(동심) : Front = 대구경측 단면, Side = 테이퍼 외형, Section = 소구경측 단면
    ;; dims = (OD1 th1 OD2 th2 HL)
    ((= ptype "RED")
     (cond
       ((= vtype "F")  (PIPE:DrawPipeSection (nth 0 dims) (nth 1 dims)))
       ((= vtype "S2") (PIPE:DrawReducerSide (nth 0 dims) (nth 1 dims) (nth 2 dims) (nth 3 dims) (nth 4 dims)))
       (T (PIPE:DrawPipeSection (nth 2 dims) (nth 3 dims)))
     )
    )
    ;; 레듀서(편심) : Front = 대구경측 단면, Side = FOB 테이퍼 외형, Section = 소구경측 단면
    ((= ptype "ERED")
     (cond
       ((= vtype "F")  (PIPE:DrawPipeSection (nth 0 dims) (nth 1 dims)))
       ((= vtype "S2") (PIPE:DrawEccReducerSide (nth 0 dims) (nth 1 dims) (nth 2 dims) (nth 3 dims) (nth 4 dims)))
       (T (PIPE:DrawPipeSection (nth 2 dims) (nth 3 dims)))
     )
    )
  )
)

;; ------------------------------------------------------------
;; 4. 블록 생성 및 삽입 (명령행 BLOCK 미사용 -> DCL/참조편집 중에도 안전)
;; ------------------------------------------------------------

(defun PIPE:CreateBlockDef (blkname ptype vtype dims L)
  ;; 같은 이름이 있어도 항상 현재 코드로 다시 정의 (entmake BLOCK 은 기존 정의를 덮어씀)
  ;; -> 색상·형상 수정이 기존 도면의 같은 규격 블록에도 반영됨
  (entmake
    (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
          (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . ""))
  )
  (PIPE:DrawByType ptype vtype dims L)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd")))
)

;; 블록 재정의 후 화면 갱신 (이미 삽입된 같은 블록도 새 정의로 표시)
(defun PIPE:Regen ()
  (vl-catch-all-apply 'vla-regen (list (vla-get-activedocument (vlax-get-acad-object)) 1))
)

(defun PIPE:MakeBlockAndInsert (blkname ptype vtype dims L / pt scl rot)
  (if (tblsearch "BLOCK" blkname)
    (princ (strcat "\n[" blkname "] 기존 블록 정의를 현재 설정으로 갱신합니다."))
  )
  (PIPE:CreateBlockDef blkname ptype vtype dims L)
  (PIPE:Regen)
  (setq pt (getpoint "\n삽입 위치 지정: "))
  (if pt
    (progn
      (initget 6)
      (setq scl (getreal "\n축척 <1>: "))
      (if (not scl) (setq scl 1.0))
      (setq rot (getangle pt "\n회전각 <0>: "))
      (if (not rot) (setq rot 0.0))
      (entmake
        (list '(0 . "INSERT") '(100 . "AcDbEntity") (cons 8 (getvar "CLAYER"))
              '(100 . "AcDbBlockReference") (cons 2 blkname)
              (cons 10 (list (car pt) (cadr pt) 0.0))
              (cons 41 scl) (cons 42 scl) (cons 43 scl) (cons 50 rot))
      )
      (princ (strcat "\n[" blkname "] 삽입 완료."))
    )
    (princ (strcat "\n[" blkname "] 블록 정의만 생성되었습니다 (INSERT 로 삽입 가능)."))
  )
)

(defun PIPE:BuildBlockName (ptype name vtype L)
  (strcat
    (cond
      ((= ptype "P") "PIPE-")      ((= ptype "SL") "SLV-")
      ((= ptype "EL90L") "EL90L-") ((= ptype "EL90S") "EL90S-")
      ((= ptype "EL45L") "EL45L-") ((= ptype "EL45S") "EL45S-")
      ((= ptype "TE") "TEE-")      ((= ptype "RT") "RTEE-")
      ((= ptype "EL180L") "EL180L-") ((= ptype "EL180S") "EL180S-")
      ((= ptype "CAP") "CAP-")
      ((= ptype "RED") "RED-")      ((= ptype "ERED") "ERED-")
      (T "PART-")
    )
    name
    (cond
      ((PIPE:IsFitting ptype)
       (cond ((= vtype "F") "-F") ((= vtype "S2") "-SIDE") (T "-SEC")))
      ((= vtype "S2") "-S")
      ;; 길이를 이름에 넣어야 L 이 다른 파이프가 기존 블록으로 잘못 재사용되지 않음
      (T (strcat (if (= vtype "F") "-F" "-T") "-L" (PIPE:Num->Str L)))
    )
  )
)

;; ------------------------------------------------------------
;; 5. DCL 대화상자 구동
;; ------------------------------------------------------------

(setq PIPE:Tmp nil PIPE:CurrentKeys nil PIPE:CurPtype nil PIPE:CurFixL nil PIPE:Col4 "C")
;; *PIPE-LASTSCH* : 마지막으로 고른 스케줄 이름 (PIPE:RunSchDialog 가 기억, 처음엔 nil -> 목록 첫 줄 SPP)

(defun PIPE:GetDCLPath (fname)
  (cond ((findfile fname)) ((findfile (strcat *PIPE-FOLDER* fname))))
)

(defun PIPE:FindSelected (keys / k)
  (foreach ky keys
    (if (and (not k) (= (get_tile ky) "1")) (setq k ky))
  )
  k
)

(defun PIPE:PtypeName (ptype)
  (cond
    ((= ptype "P")     "1-1 PIPE")
    ((= ptype "EL90L") "1-2-1 90 Elbow Long Radius")
    ((= ptype "EL90S") "1-2-2 90 Elbow Short Radius")
    ((= ptype "EL45L") "1-2-3 45 Elbow Long Radius")
    ((= ptype "EL45S") "1-2-4 45 Elbow Short Radius")
    ((= ptype "TE")    "1-2-5 Equal Tee")
    ((= ptype "RT")    "1-2-6 Reducing Tee")
    ((= ptype "SL")    "1-2-7 Weld Sleeve")
    ((= ptype "EL180L") "1-2-8 180 Elbow(Return Bend) Long")
    ((= ptype "EL180S") "1-2-9 180 Elbow(Return Bend) Short")
    ((= ptype "CAP")    "1-2-10 Cap")
    ((= ptype "RED")    "1-2-11 Reducer (Concentric)")
    ((= ptype "ERED")   "1-2-12 Reducer (Eccentric)")
    (T ptype)
  )
)

;; 라디오 버튼 1개 선택형 (pipe_cat1 / pipe_cat2 / pipe_inputmode 공용)
(defun PIPE:RunChoiceDialog (dclid dlgname keys defKey caption / stat result)
  (setq PIPE:CurrentKeys keys PIPE:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (if caption (set_tile "selname" caption))
      (set_tile defKey "1")
      (action_tile "accept" "(setq PIPE:Tmp (PIPE:FindSelected PIPE:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (PIPE:Dbg (strcat dlgname " stat=" (itoa stat)))
      (if (= stat 1) (setq result (cond (PIPE:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPPIPE] 대화상자 " dlgname " 를 열 수 없습니다 (DCL 확인)."))
  )
  result
)

;; 관경 목록 표시용 문자열 : "100A   OD 114.3   C 152.4"
;; (v3.5 : 두께 t 는 다음 스케줄 목록에서 고르므로 관경 목록에는 넣지 않음)
(defun PIPE:RowLabel (row)
  (strcat (car row)
          "   OD " (PIPE:Num->Str (nth 1 row))
          (if (nth 3 row) (strcat "   " PIPE:Col4 " " (PIPE:Num->Str (nth 3 row))) ""))
)

(defun PIPE:RunListDialog (dclid tbl title / stat result)
  (setq PIPE:Tmp nil)
  (if (new_dialog "pipe_stdlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "sizelist")
      (mapcar 'add_list (mapcar 'PIPE:RowLabel tbl))
      (end_list)
      (set_tile "sizelist" "0")
      (action_tile "sizelist" "(if (= $reason 4) (progn (setq PIPE:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq PIPE:Tmp (get_tile \"sizelist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (nth (atoi (if (and PIPE:Tmp (/= PIPE:Tmp "")) PIPE:Tmp "0")) tbl))
      )
    )
  )
  result
)

;; ---- 스케줄 (v3.5) ----
;; 호칭 nm 의 스케줄 sch 관 두께. "SPP" = *PIPE-DATA* (KS D 3507). 그 호칭에 없는 스케줄이면 nil
(defun PIPE:SchT (nm sch / row i th)
  (if (= sch "SPP")
    (nth 2 (assoc nm *PIPE-DATA*))
    (progn
      (setq row (cdr (assoc nm *PIPE-SCHEDULE*)) i 0)
      (foreach c *PIPE-SCH-COLS*
        (if (and (= (car c) sch) (nth i row) (> (nth i row) 0)) (setq th (nth i row)))
        (setq i (1+ i))
      )
      th
    )
  )
)

;; 스케줄 목록 : 호칭 목록 names 모두에 있는 스케줄만, 맨 앞은 SPP. 행 = (스케줄 (호칭별 두께 ...) 규격)
(defun PIPE:SchRows (names / out ths)
  (foreach c (cons (cons "SPP" "KS D 3507") *PIPE-SCH-COLS*)
    (setq ths (mapcar '(lambda (nm) (PIPE:SchT nm (car c))) names))
    (if (not (member nil ths)) (setq out (cons (list (car c) ths (cdr c)) out)))
  )
  (reverse out)
)

;; 스케줄 목록 표시용 문자열 : "SCH40   t 3.9   KS D 3562", 두 호칭이면 "SCH40   t 6 / 3.9   KS D 3562"
(defun PIPE:SchLabel (row / s)
  (setq s "")
  (foreach th (cadr row)
    (setq s (strcat s (if (= s "") "" " / ") (PIPE:Num->Str th)))
  )
  (strcat (car row) "   t " s "   " (caddr row))
)

;; 블록 이름에 쓰는 규격 이름 : SPP 는 호칭 그대로 (v3.4 까지의 블록 이름과 같음), 스케줄이면 "50A-SCH40"
(defun PIPE:SchName (nm schrow)
  (if (= (car schrow) "SPP") nm (strcat nm "-" (car schrow)))
)

;; 스케줄 목록 대화상자 (더블클릭 = OK). 결과 = PIPE:SchRows 의 행 하나
;; 처음 선택 = 이번 작업에서 마지막으로 고른 스케줄 (이 목록에 있으면), 없으면 SPP
;; 옛 SPPipe.dcl(v3.4, pipe_schlist 없음)이면 SPP 로 진행 (v3.4 와 같은 두께)
(defun PIPE:RunSchDialog (dclid names title / rows i def stat result)
  (setq PIPE:Tmp nil rows (PIPE:SchRows names) i 0 def 0)
  (foreach r rows
    (if (= (car r) *PIPE-LASTSCH*) (setq def i))
    (setq i (1+ i))
  )
  (if (new_dialog "pipe_schlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "schlist")
      (mapcar 'add_list (mapcar 'PIPE:SchLabel rows))
      (end_list)
      (set_tile "schlist" (itoa def))
      (action_tile "schlist" "(if (= $reason 4) (progn (setq PIPE:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq PIPE:Tmp (get_tile \"schlist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (nth (atoi (if (and PIPE:Tmp (/= PIPE:Tmp "")) PIPE:Tmp (itoa def))) rows)
              *PIPE-LASTSCH* (car result))
      )
    )
    (progn
      (princ "\n[SPPIPE] 스케줄 대화상자(pipe_schlist)가 없는 옛 SPPipe.dcl 입니다. SPP 두께로 그립니다 (SPPipe.dcl 을 v3.5 로 바꾸세요).")
      (setq result (car rows))
    )
  )
  result
)

;; 직접입력 확인 버튼 : 값 검증 후 문제 있으면 창을 닫지 않고 오류 표시
(defun PIPE:CustomAccept (/ v1 v2 v3 msg)
  (setq v1 (atof (get_tile "val1")) v2 (atof (get_tile "val2")) v3 (atof (get_tile "val3")))
  (setq msg
    (cond
      ((member PIPE:CurPtype (list "RED" "ERED"))
       (cond
         ((<= v1 0.0) "Large OD must be greater than 0.")
         ((or (<= v2 0.0) (>= v2 v1)) "Small OD must be 0 < Small OD < Large OD.")
       )
      )
      ((<= v1 0.0) "OD must be greater than 0.")
      ((or (<= v2 0.0) (>= v2 (/ v1 2.0))) "Thickness must be 0 < t < OD/2.")
      ((and (= PIPE:CurPtype "RT") (or (<= v3 0.0) (> v3 v1))) "Branch OD must be 0 < Branch <= Run OD.")
      ((and (= PIPE:CurPtype "SL") (<= v3 0.0)) "Sleeve length L must be greater than 0.")
      ((< v3 0.0) "Center-to-End must be 0 (auto) or positive.")
    )
  )
  (if msg
    (set_tile "error" msg)
    (progn (setq PIPE:Tmp (list v1 v2 v3)) (done_dialog 1))
  )
)

(defun PIPE:RunCustomDialog (dclid ptype / labels stat result)
  (setq PIPE:CurPtype ptype PIPE:Tmp nil)
  (setq labels
    (cond
      ((= ptype "RT") (list "Run OD :" "Run thickness t :" "Branch OD :"))
      ((= ptype "SL") (list "Outer dia. OD :" "Thickness t :" "Sleeve length L :"))
      ((= ptype "P") (list "Outer dia. OD :" "Thickness t :" ""))
      ((member ptype (list "EL180L" "EL180S")) (list "Outer dia. OD :" "Thickness t :" "Bend radius R (0=auto) :"))
      ((= ptype "CAP") (list "Outer dia. OD :" "Thickness t :" "Cap length E (0=auto) :"))
      ((member ptype (list "RED" "ERED")) (list "Large OD (OD1) :" "Small OD (OD2) :" ""))
      (T (list "Outer dia. OD :" "Thickness t :" "Center-to-End (0=auto) :"))
    )
  )
  (if (new_dialog "pipe_custom" dclid)
    (progn
      (set_tile "lbl1" (nth 0 labels))
      (set_tile "lbl2" (nth 1 labels))
      (set_tile "lbl3" (nth 2 labels))
      (if (= (nth 2 labels) "")
        (mode_tile "val3" 1)
        (if (not (member ptype (list "RT" "SL" "RED" "ERED"))) (set_tile "val3" "0"))
      )
      (action_tile "accept" "(PIPE:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result PIPE:Tmp))
    )
  )
  result
)

;; 파이프/슬리브용 : Section 이면 길이 입력 비활성
(defun PIPE:UpdateLengthMode ()
  ;; 슬리브(관이음류)는 규격 길이 고정 -> 항상 비활성, 파이프는 Section 일 때만 비활성
  (mode_tile "length"
    (if (or PIPE:CurFixL (= (PIPE:FindSelected (list "F" "S2" "T2")) "S2")) 1 0))
)

(defun PIPE:ViewAccept (/ vt L)
  (setq vt (PIPE:FindSelected (list "F" "S2" "T2")))
  (setq L (if PIPE:CurFixL PIPE:CurFixL (atof (get_tile "length"))))
  (if (and (/= vt "S2") (<= L 0.0))
    (set_tile "error" "Length L must be greater than 0.")
    (progn (setq PIPE:Tmp (list vt L)) (done_dialog 1))
  )
)

(defun PIPE:ViewAcceptFt ()
  (setq PIPE:Tmp (list (PIPE:FindSelected (list "F" "S2" "T2")) nil))
  (done_dialog 1)
)

;; ---- 뷰 미리보기 (v3.3) : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; 최종 블록 작도 인자 = 흐름(블록 생성)과 미리보기가 같이 쓰는 함수 -> 미리보기 모양 = 만들어질 블록 모양
(defun PIPE:DrawArgs (ptype vt dims L)
  (list ptype vt dims (if (and (not (PIPE:IsFitting ptype)) (/= vt "S2")) L nil))
)
(defun PIPE:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *PIPE-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 관이음 대화상자 미리보기 아래 안내 한 줄 : 뷰 라벨은 엘보 기준 문구라 캡·레듀서·티에는 맞지 않아서,
;; 지금 품목·뷰의 실제 모양을 적음 (레듀서는 Front = 대구경 끝, Section = 소구경 끝)
(defun PIPE:PvNote (ptype vt / tbl)
  (setq tbl
    (cond
      ((member ptype (list "EL90L" "EL90S"))
       '(("F" . "Front: one opening (circle) + the other leg") ("S2" . "Side: 90 deg bend profile") ("T2" . "Section: pipe cross-section (ring)")))
      ((member ptype (list "EL45L" "EL45S"))
       '(("F" . "Front: opening seen as an ellipse + the leg") ("S2" . "Side: 45 deg bend profile") ("T2" . "Section: pipe cross-section (ring)")))
      ((member ptype (list "EL180L" "EL180S"))
       '(("F" . "Front: both openings seen from the end") ("S2" . "Side: U-bend (180 deg) profile") ("T2" . "Section: pipe cross-section (ring)")))
      ((= ptype "TE")
       '(("F" . "Front: branch opening (circle) + run pipe") ("S2" . "Side: run + branch profile") ("T2" . "Section: run pipe cross-section")))
      ((= ptype "RT")
       '(("F" . "Front: branch opening (circle) + run pipe") ("S2" . "Side: run + branch profile") ("T2" . "Section: run pipe cross-section")))
      ((= ptype "CAP")
       '(("F" . "Front: cap seen from the open end (ring)") ("S2" . "Side: dome profile, length E")))
      ((= ptype "RED")
       '(("F" . "Front: large end (OD1 ring)") ("S2" . "Side: concentric taper, length H") ("T2" . "Section: small end (OD2 ring)")))
      ((= ptype "ERED")
       '(("F" . "Front: large end (OD1 ring)") ("S2" . "Side: eccentric taper (flat side), length H") ("T2" . "Section: small end (OD2 ring)")))
    )
  )
  (cond ((cdr (assoc vt tbl))) (""))
)
;; 대화상자의 지금 선택(뷰 라디오, 길이)으로 "preview" 타일을 다시 그림. 길이가 0 이하면 빈 그림
(defun PIPE:Preview (/ vt L args why)
  (setq vt (PIPE:FindSelected (list "F" "S2" "T2")))
  (if (PIPE:IsFitting PIPE:CurPtype)
    (vl-catch-all-apply 'set_tile (list "pvnote" (PIPE:PvNote PIPE:CurPtype vt)))
  )
  (if (PIPE:PvReady)
    (progn
      (setq L (cond (PIPE:CurFixL) ((PIPE:IsFitting PIPE:CurPtype) nil) (T (atof (get_tile "length"))))
            args (if vt (PIPE:DrawArgs PIPE:CurPtype vt PIPE:CurDims L)))
      ;; 빈 그림 이유 : 길이가 0 이하(잘못된 입력), 그림이 너무 큼 (블록 인자 가운데 가장 큰 수가 *SPV-MAXLEN* 넘음)
      (setq why (cond ((not args) nil)
                      ((and (nth 3 args) (<= (nth 3 args) 0.0)) *SPV-MSG-LEN*)
                      ((SPV:TooLong (SPV:Extent args)) *SPV-MSG-LONG*)))
      (if (and args (not why))
        (SPV:Show "preview" 'PIPE:DrawByType args)
        (SPV:Show "preview" nil nil)
      )
      ;; 이유 표시 : 관/슬리브 대화상자는 오류 칸 (정상이면 지움), 관이음 대화상자는 안내 줄
      (if (PIPE:IsFitting PIPE:CurPtype)
        (if why (vl-catch-all-apply 'set_tile (list "pvnote" why)))
        (vl-catch-all-apply 'set_tile (list "error" (if why why "")))
      )
    )
  )
)

;; 도면형태 선택 (마지막 단계)
;;   파이프/슬리브 -> pipe_viewtype    : Front / Section / Top + 길이
;;   엘보/티       -> pipe_viewtype_ft : Front(끝단 방향) / Side(굽은·분기 형상) / Section
;; (v1 은 set_tile 로 라디오 버튼 라벨을 바꾸려 했으나 DCL 은 실행 중 라벨 변경이 안 되어
;;  화면 표시와 실제 작도 형태가 어긋났음 -> 대화상자를 분리)
(defun PIPE:RunViewTypeDialog (dclid ptype caption fixL / fit stat result)
  (setq PIPE:CurPtype ptype PIPE:Tmp nil PIPE:CurFixL fixL fit (PIPE:IsFitting ptype))
  (if (new_dialog (if fit "pipe_viewtype_ft" "pipe_viewtype") dclid)
    (progn
      (set_tile "selname2" caption)
      (if fit
        (progn
          (set_tile "F" "1")
          (if (= ptype "CAP") (mode_tile "T2" 1))
          (action_tile "F"  "(PIPE:Preview)")
          (action_tile "S2" "(PIPE:Preview)")
          (action_tile "T2" "(PIPE:Preview)")
          (action_tile "accept" "(PIPE:ViewAcceptFt)")
        )
        (progn
          (set_tile "S2" "1")
          (set_tile "length" (if fixL (PIPE:Num->Str fixL) "1000"))
          (PIPE:UpdateLengthMode)
          (action_tile "F"  "(PIPE:UpdateLengthMode)(PIPE:Preview)")
          (action_tile "S2" "(PIPE:UpdateLengthMode)(PIPE:Preview)")
          (action_tile "T2" "(PIPE:UpdateLengthMode)(PIPE:Preview)")
          (action_tile "length" "(PIPE:Preview)")
          (action_tile "accept" "(PIPE:ViewAccept)")
        )
      )
      (PIPE:Preview)
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (and (= stat 1) PIPE:Tmp (car PIPE:Tmp)) (setq result PIPE:Tmp))
    )
  )
  result
)

;; ------------------------------------------------------------
;; 6. 치수 수집 / 메인 흐름
;; ------------------------------------------------------------

;; (규격표 관경목록제목 직접입력계수a 직접입력계수b 짧은이름)  ->  직접입력 자동 CtE = a*OD + b
;; 관경 목록(1/2) 다음에 스케줄 목록(2/2, 제목 = 짧은이름 + 호칭)이 나옴 (v3.5)
(defun PIPE:TypeInfo (ptype)
  (cond
    ((= ptype "P")  (list *PIPE-DATA* "Pipe  1/2 : SIZE  (OD: KS D 3507/3562/3564/3576)" nil nil "Pipe"))
    ((= ptype "SL") (list *PIPE-SLEEVE* "Weld Sleeve  1/2 : SIZE  (L = sleeve length)" nil nil "Weld Sleeve"))
    ((= ptype "EL90L") (list *PIPE-ELBOW-90LR* "90 Elbow Long  1/2 : SIZE - KS/JIS  (C = F)" 1.5 0.0 "90 Elbow Long"))
    ((= ptype "EL90S") (list *PIPE-ELBOW-90SR* "90 Elbow Short  1/2 : SIZE - KS/JIS  (C = F)" 1.0 0.0 "90 Elbow Short"))
    ((= ptype "EL45L") (list *PIPE-ELBOW-45LR* "45 Elbow Long  1/2 : SIZE - KS/JIS  (C = H)" 0.6213 0.0 "45 Elbow Long"))
    ((= ptype "EL45S") (list *PIPE-ELBOW-45SR* "45 Elbow Short  1/2 : SIZE - approx. R=1.0D  (C = H)" 0.4142 0.0 "45 Elbow Short"))
    ((= ptype "EL180L") (list *PIPE-ELBOW-90LR* "180 Elbow Long  1/2 : SIZE  (R = 90 Elbow LR)" 1.5 0.0 "180 Elbow Long"))
    ((= ptype "EL180S") (list *PIPE-ELBOW-90SR* "180 Elbow Short  1/2 : SIZE  (R = 90 Elbow SR)" 1.0 0.0 "180 Elbow Short"))
    ;; 캡 직접입력 자동 E 는 계수식이 아니라 PIPE:ApproxCapE (가장 가까운 표 규격)
    ((= ptype "CAP") (list *PIPE-CAP* "Cap  1/2 : SIZE - KS/JIS  (E = overall length)" nil nil "Cap"))
    ;; 레듀서·축소티는 GatherDims 에서 전용 표(*PIPE-REDUCER* / *PIPE-TEE-REDUCING*)로 3단계 선택 (두 호칭 + 스케줄)
    ((= ptype "RED")  (list *PIPE-DATA* "Reducer(Concentric) - KS/JIS (H = overall length)" nil nil "Reducer"))
    ((= ptype "ERED") (list *PIPE-DATA* "Reducer(Eccentric) - KS/JIS (H = overall length)" nil nil "Reducer"))
    ;; 티 직접입력 자동 C 는 계수식이 아니라 PIPE:ApproxTeeC (가장 가까운 표 규격). v3.0 까지 0.757*OD+8.9
    (T (list *PIPE-TEE-EQUAL* "Equal Tee  1/2 : SIZE - KS/JIS  (C)" nil nil "Equal Tee"))
  )
)

;; 직접입력 CtE 가 형상 성립 가능한지 (굽힘반경 > OD/2)
(defun PIPE:CtEOK (ptype OD X)
  (cond
    ((member ptype (list "EL45L" "EL45S"))
     (> (/ X (PIPE:Tan (/ pi 8.0))) (/ OD 2.0)))
    ((= ptype "CAP") (> X 0.0))
    (T (> X (/ OD 2.0)))
  )
)

;; ---- 레듀서 / 축소티 표준 목록 (KS/JIS 조합만) ----
;; 레듀서 1단계 : 표에 있는 대구경 (호칭 OD t H) - 목록에 H 가 보이도록 4번째 값 = H
(defun PIPE:ReducerLargeRows (/ out d)
  (foreach r *PIPE-REDUCER*
    (if (setq d (assoc (car r) *PIPE-DATA*))
      (setq out (cons (list (car d) (nth 1 d) (nth 2 d) (nth 1 r)) out))))
  (reverse out)
)
;; 레듀서 2단계 : 그 대구경의 규격 소구경 (호칭 OD t), 표 순서(한 치수 작은 것부터)
(defun PIPE:ReducerSmallRows (large / out d)
  (foreach nm (cddr (assoc large *PIPE-REDUCER*))
    (if (setq d (assoc nm *PIPE-DATA*)) (setq out (cons d out))))
  (reverse out)
)
;; 축소티 1단계 : 표에 있는 본관 (호칭 OD t C)
(defun PIPE:TeeRunRows (/ out d)
  (foreach r *PIPE-TEE-REDUCING*
    (if (setq d (assoc (car r) *PIPE-TEE-EQUAL*)) (setq out (cons d out))))
  (reverse out)
)
;; 축소티 2단계 : 그 본관의 규격 분기관 (호칭 OD t M) - 목록에 M 이 보이도록 4번째 값 = M
(defun PIPE:TeeBranchRows (run / out d)
  (foreach b (cdr (assoc run *PIPE-TEE-REDUCING*))
    (if (setq d (assoc (car b) *PIPE-TEE-EQUAL*))
      (setq out (cons (list (car d) (nth 1 d) (nth 2 d) (cadr b)) out))))
  (reverse out)
)

;; ---- 직접입력 자동값 : OD 가 가장 가까운 표 규격 ----
;; rows = (호칭 OD ...) 목록. 결과 = (가장 가까운 행  배율)
;; 표의 마지막 규격보다 반 간격 이상 크면 (ASME 12" 323.8 은 300A 로 봄) 마지막 행을 OD 비율로 키움
(defun PIPE:NearestRow (rows OD / best prevr lastr)
  (foreach r rows
    (if (or (not best) (< (abs (- (nth 1 r) OD)) (abs (- (nth 1 best) OD)))) (setq best r))
    (setq prevr lastr lastr r)
  )
  (if (and prevr (> OD (+ (nth 1 lastr) (/ (- (nth 1 lastr) (nth 1 prevr)) 2.0))))
    (list lastr (/ OD (nth 1 lastr)))
    (list best 1.0)
  )
)

;; 티·축소티 본관 C
(defun PIPE:ApproxTeeC (OD / nr)
  (setq nr (PIPE:NearestRow *PIPE-TEE-EQUAL* OD))
  (* (nth 3 (car nr)) (cadr nr))
)

;; 축소티 (C M) : 본관 = OD 가 가장 가까운 규격, 분기 M = 그 본관의 후보 중 분기 OD 가 가장 가까운 것
;; 후보 = 동등(분기 = 본관, M = C) + 표의 규격 분기관. 표 범위를 넘는 큰 본관은 배율로 비례
(defun PIPE:ApproxTeeCM (OD ODb / nr run s best)
  (setq nr (PIPE:NearestRow *PIPE-TEE-EQUAL* OD) run (car nr) s (cadr nr))
  (foreach c (cons run (PIPE:TeeBranchRows (car run)))
    (if (or (not best) (< (abs (- (* s (nth 1 c)) ODb)) (abs (- (* s (nth 1 best)) ODb)))) (setq best c))
  )
  (list (* s (nth 3 run)) (* s (nth 3 best)))
)

;; 임의 OD 에 대한 관 두께 근사(직접입력 레듀서용) : *PIPE-DATA* 표에서 선형보간
(defun PIPE:ApproxThFromOD (OD / below above r)
  (foreach r *PIPE-DATA*
    (cond
      ((<= (nth 1 r) OD) (setq below r))
      ((and (not above) (> (nth 1 r) OD)) (setq above r))
    )
  )
  (cond
    ((and below above)
     (+ (nth 2 below)
        (* (/ (- OD (nth 1 below)) (- (nth 1 above) (nth 1 below)))
           (- (nth 2 above) (nth 2 below)))))
    (below (nth 2 below))
    (above (nth 2 above))
    (T (* OD 0.04))
  )
)

;; 직접입력 캡의 자동 E : OD 가 가장 가까운 표(*PIPE-CAP*) 규격의 E
;; (ASME 관 OD 21.3 / 33.4 / 60.3 ... 을 넣어도 같은 호칭의 E 가 나옴, 표보다 큰 OD 는 비례)
(defun PIPE:ApproxCapE (OD / nr)
  (setq nr (PIPE:NearestRow *PIPE-CAP* OD))
  (* (nth 3 (car nr)) (cadr nr))
)

;; 직접입력 레듀서의 자동 H : 대구경 OD 가 가장 가까운 표 규격의 H (KS/JIS 는 대구경으로만 정해짐)
;; v3.0 까지는 근사식 0.75*(OD1+OD2)
(defun PIPE:ApproxReducerHL (OD1 / nr)
  (setq nr (PIPE:NearestRow (PIPE:ReducerLargeRows) OD1))
  (* (nth 3 (car nr)) (cadr nr))
)

(defun PIPE:GatherDims (dclid ptype imode / info row br c OD th X cm th2 name dims sch)
  (setq info (PIPE:TypeInfo ptype))
  (setq PIPE:Col4 (cond ((= ptype "SL") "L") ((member ptype (list "EL180L" "EL180S")) "R") ((= ptype "CAP") "E")
                        ((member ptype (list "RED" "ERED")) "H") (T "C")))
  (cond
    ;; 축소티 - 표준 : 본관 -> 그 본관의 KS/JIS 분기관 (*PIPE-TEE-REDUCING*) -> 스케줄 (두 호칭에 모두 있는 것)
    ;; dims = (본관OD 본관t C 분기OD M 분기t)   t = 고른 스케줄의 호칭별 두께 (v3.5)
    ((and (= ptype "RT") (= imode "S"))
     (setq row (PIPE:RunListDialog dclid (PIPE:TeeRunRows) "Reducing Tee  1/3 : RUN size - KS/JIS"))
     (if row
       (progn
         (setq PIPE:Col4 "M")
         (setq br (PIPE:RunListDialog dclid (PIPE:TeeBranchRows (car row))
                    (strcat "Reducing Tee  2/3 : BRANCH size  (Run " (car row) ", C " (PIPE:Num->Str (nth 3 row)) ")")))
         (if (and br
                  (setq sch (PIPE:RunSchDialog dclid (list (car row) (car br))
                              (strcat "Reducing Tee  3/3 : SCHEDULE  (" (car row) " x " (car br) ", t = run / branch)"))))
           (setq name (PIPE:SchName (strcat (car row) "x" (car br)) sch)
                 dims (list (nth 1 row) (car (cadr sch)) (nth 3 row) (nth 1 br) (nth 3 br) (cadr (cadr sch))))
         )
       )
     )
    )
    ;; 축소티 - 직접입력 : C 와 M 은 OD 가 가장 가까운 표 규격 값 (PIPE:ApproxTeeCM)
    ((= ptype "RT")
     (if (setq c (PIPE:RunCustomDialog dclid ptype))
       (progn
         (setq OD (nth 0 c) th (nth 1 c) X (nth 2 c))
         (setq cm (PIPE:ApproxTeeCM OD X))
         (setq name (strcat "OD" (PIPE:Num->Str OD) "xOD" (PIPE:Num->Str X) "-T" (PIPE:Num->Str th))
               dims (list OD th (car cm) X (cadr cm)))
       )
     )
    )
    ;; 레듀서(동심/편심) - 표준 : 대구경 -> 그 대구경의 KS/JIS 소구경 (*PIPE-REDUCER*) -> 스케줄 (두 호칭에 모두 있는 것)
    ;; dims = (OD1 t1 OD2 t2 H)   t1·t2 = 고른 스케줄의 대·소구경 두께 (v3.5)
    ((and (member ptype (list "RED" "ERED")) (= imode "S"))
     (setq row (PIPE:RunListDialog dclid (PIPE:ReducerLargeRows) "Reducer  1/3 : LARGE size - KS/JIS"))
     (if row
       (progn
         (setq br (PIPE:RunListDialog dclid (PIPE:ReducerSmallRows (car row))
                    (strcat "Reducer  2/3 : SMALL size  (Large " (car row) ", H " (PIPE:Num->Str (nth 3 row)) ")")))
         (if (and br
                  (setq sch (PIPE:RunSchDialog dclid (list (car row) (car br))
                              (strcat "Reducer  3/3 : SCHEDULE  (" (car row) " x " (car br) ", t = large / small)"))))
           (setq name (PIPE:SchName (strcat (car row) "x" (car br)) sch)
                 dims (list (nth 1 row) (car (cadr sch)) (nth 1 br) (cadr (cadr sch)) (nth 3 row)))
         )
       )
     )
    )
    ;; 레듀서(동심/편심) - 직접입력 : 두께는 표준표 선형보간, H 는 대구경 OD 가 가장 가까운 표 규격 값
    ((member ptype (list "RED" "ERED"))
     (if (setq c (PIPE:RunCustomDialog dclid ptype))
       (progn
         (setq OD (nth 0 c) X (nth 1 c))
         (setq th (PIPE:ApproxThFromOD OD) th2 (PIPE:ApproxThFromOD X))
         (setq name (strcat "OD" (PIPE:Num->Str OD) "xOD" (PIPE:Num->Str X))
               dims (list OD th X th2 (PIPE:ApproxReducerHL OD)))
       )
     )
    )
    ;; 그 외 - 표준 목록 : 관경(호칭) -> 스케줄 (v3.5)
    ;; dims = 표의 (OD t ...) 에서 t 만 고른 스케줄의 두께로 (관 (OD t), 슬리브 (OD t L), 관이음 (OD t C))
    ((= imode "S")
     (if (and (setq row (PIPE:RunListDialog dclid (nth 0 info) (nth 1 info)))
              (setq sch (PIPE:RunSchDialog dclid (list (car row))
                          (strcat (nth 4 info) "  2/2 : SCHEDULE  (" (car row) ", OD " (PIPE:Num->Str (nth 1 row)) ")"))))
       (setq name (PIPE:SchName (car row) sch)
             dims (cons (nth 1 row) (cons (car (cadr sch)) (cdr (cddr row)))))
     )
    )
    ;; 그 외 - 직접입력
    (T
     (if (setq c (PIPE:RunCustomDialog dclid ptype))
       (progn
         (setq OD (nth 0 c) th (nth 1 c) X (nth 2 c))
         (setq name (strcat "OD" (PIPE:Num->Str OD) "-T" (PIPE:Num->Str th)))
         (cond
           ((= ptype "P") (setq dims (list OD th)))
           ((= ptype "SL")
            (setq dims (list OD th X)))   ; 길이는 블록이름 끝 -L 로 붙음
           (T
           (progn
             (if (<= X 0.0)
               (setq X (cond
                         ((= ptype "CAP") (PIPE:ApproxCapE OD))
                         ((= ptype "TE")  (PIPE:ApproxTeeC OD))
                         (T (+ (* (nth 2 info) OD) (nth 3 info))))))
             (if (PIPE:CtEOK ptype OD X)
               (setq name (strcat name "-C" (PIPE:Num->Str X)) dims (list OD th X))
               (princ "\n[SPPIPE] Center-to-End 값이 너무 작아 형상을 만들 수 없습니다.")
             )
           )
          )
         )
       )
     )
    )
  )
  (list name dims)
)

(defun PIPE:RunDialogFlow (dclfile / dclid go ptype dispName imode gd name dims vt L blk)
  (setq dclid (load_dialog dclfile) go T)
  (PIPE:Dbg (strcat "load_dialog -> " (itoa dclid)))
  (if (< dclid 0)
    (progn (princ (strcat "\n[SPPIPE] DCL 로드 실패: " dclfile)) (setq go nil dclid nil))
  )
  ;; 1) 분류 : PIPE / FITTING -> 세분류
  (if go
    (progn
      (setq ptype (PIPE:RunChoiceDialog dclid "pipe_cat1" (list "P" "FT") "P" nil))
      (if (= ptype "FT")
        (setq ptype (PIPE:RunChoiceDialog dclid "pipe_cat2"
                      ;; 키 목록 = SPPipe.dcl pipe_cat2 의 radio_button 전부 (빠지면 골라도 기본값이 됨)
                      (list "EL90L" "EL90S" "EL45L" "EL45S" "EL180L" "EL180S" "TE" "RT" "SL" "CAP" "RED" "ERED") "EL90L" nil))
      )
      (if (not ptype) (setq go nil))
    )
  )
  ;; 2) 입력방식
  (if go
    (progn
      (setq dispName (PIPE:PtypeName ptype))
      (setq imode (PIPE:RunChoiceDialog dclid "pipe_inputmode" (list "S" "D") "S" dispName))
      (if (not imode) (setq go nil))
    )
  )
  ;; 3) 규격 / 치수
  (if go
    (progn
      (setq gd (PIPE:GatherDims dclid ptype imode) name (car gd) dims (cadr gd))
      (if (not dims) (setq go nil))
    )
  )
  ;; 4) 도면형태 (마지막)
  (if go
    (progn
      (setq PIPE:CurDims dims)       ; 미리보기용
      (setq vt (PIPE:RunViewTypeDialog dclid ptype (strcat dispName "   [" name "]")
                  (if (= ptype "SL") (nth 2 dims) nil)))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  ;; 5) 블록 생성/삽입
  (if go
    (progn
      (setq L (nth 3 (PIPE:DrawArgs ptype (car vt) dims (cadr vt))))
      (setq blk (PIPE:BuildBlockName ptype name (car vt) L))
      (PIPE:MakeBlockAndInsert blk ptype (car vt) dims L)
    )
    (princ "\n[SPPIPE] 종료되었습니다.")
  )
)

;; ------------------------------------------------------------
;; 7. 오류 처리 / 명령 진입점
;; ------------------------------------------------------------

(defun PIPE:Restore ()
  (if PIPE:OldCmdEcho (setvar "CMDECHO" PIPE:OldCmdEcho))
  (setq *error* PIPE:OldError)
)

(defun PIPE:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPPIPE 오류] " msg))
  )
  (PIPE:Restore)
  (princ)
)

(defun C:SPPIPE (/ dclfile)
  (setq PIPE:OldError *error* *error* PIPE:Error)
  (setq PIPE:OldCmdEcho (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (vl-catch-all-apply 'PIPE:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v3.4)
  (if (setq dclfile (PIPE:GetDCLPath "SPPipe.dcl"))
    (PIPE:RunDialogFlow dclfile)
    (princ "\n[SPPIPE] SPPipe.dcl 을 찾지 못했습니다. SPPipe.lsp 와 같은 폴더(지원 경로)에 두세요.")
  )
  (PIPE:Restore)
  (princ)
)

(princ "\nSPPipe.lsp v3.6 로드 완료 - 명령어: SPPIPE (관경 -> 스케줄 선택, KS/JIS 관이음 치수, View Type 미리보기)")
(princ)
