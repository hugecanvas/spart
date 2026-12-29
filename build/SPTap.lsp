;;; ============================================================
;;; SPTap.lsp  v1.5 - 나사 TAP류(암나사 가공 구멍) 표준부품 블록 생성기
;;; GstarCAD Mechanical 2026
;;;   v1.2 (2026-11-13) 막힘구멍 118도 원뿔/불완전나사부, 완전나사부 끝 굵은 선, 해칭 골지름까지,
;;;        끝면도 모따기 원 삭제(ISO 6410), Rc 자동깊이 = ISO 7 기준길이, 블록이름에 옵션 반영
;;;   v1.3 (2026-11-15) View Type 대화상자 미리보기 (SPPreview.lsp). 로드 메시지 판 번호를 머리말과 맞춤
;;;        (v1.2 때 로드 메시지가 v1.1 로 남아 있었음)
;;;   v1.4 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   v1.5 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*TAP-LTS*)
;;;
;;; 명령어 : SPTAP
;;; 파일   : SPTap.lsp + SPTap.dcl  (같은 폴더, APPLOAD 로 lsp 만 로드)
;;; 이름규칙: 함수 TAP:xxx / 전역변수 *TAP-xxx* / DCL 대화상자 tap_xxx
;;;           (SPPipe=PIPE:, SPProfile=STL:, SPBolt=BLT: 와 완전히 독립)
;;;
;;; 분류
;;;   4-1. 미터 보통나사 M     (KS B 0201 / ISO 261)
;;;   4-2. 미터 가는나사 M x P (KS B 0204)
;;;   4-3. 관용 평행나사 G(PF) (KS B 0221 / ISO 228)
;;;   4-4. 관용 테이퍼나사 Rc(PT) (KS B 0222 / ISO 7)  -> 단순화 : 평행 구멍으로 표현,
;;;        기준길이(나사물림길이)만 참고 표기 (실제 1/16 테이퍼 형상은 생략)
;;;
;;; 도면형태 : 구멍이라 3각법(Front/Side) 대신 KS B 0001 암나사 표기 관례에 따라
;;;   Section(축단면) / Top(구멍 입구 쪽에서 본 끝면) 두 가지만 제공
;;;   기준점 = 구멍 입구(가공 시작면) 중심, 깊이 방향 +X
;;;
;;; 구멍 형태
;;;   관통(THRU) : 길이 L 전체를 나사 표시로 관통
;;;   막힘(BLIND): 나사 유효깊이(기본 1.5D, 직접입력 가능) + 불완전나사부(3P)
;;;                + 드릴 끝 원뿔(약 0.3D, 120도) 을 자동 계산해 드릴깊이까지 표시
;;;
;;; 표현 : 골지름(탭드릴, 실제 가공경) 굵은 선 / 나사 바깥지름 가는 선(녹색) + 입구 45도 모따기
;;;   옵션 : 단면 해칭 (구멍 주변 소재부를 보스 형태로 간단 해칭 표시)
;;;
;;; 주의 : 규격값은 KS/ISO 참고자료를 정리한 대표값입니다. 탭드릴은 호칭경 - 피치
;;;        근사식과 표준표를 함께 정리했습니다. 발주/가공 기준으로 확정 전 원문 대조 필요.
;;;        Rc(테이퍼)는 단순화하여 평행 구멍 형상으로 표시합니다 (실제는 1/16 테이퍼).
;;; ============================================================

(vl-load-com)

(setq *TAP-FOLDER*   "D:\\설계자료\\LISP\\")  ; DCL 검색 보조 경로
(setq *TAP-BLKLAYER* "0")    ; 블록 내부 도형 레이어
(setq *TAP-CTRCOLOR* 1)      ; 중심선 색상 (1=적색)
(setq *TAP-THDCOLOR* 3)      ; 나사 바깥지름 가는 선 색상 (3=녹색)
(setq *TAP-HATCOLOR* 8)      ; 해칭 색상 (8=회색)
(setq *TAP-LS*       1.0)    ; 중심선 패턴 배율 (호칭경 기준 자동)

;; ------------------------------------------------------------
;; 1. 표준 규격 데이터
;; ------------------------------------------------------------

;; 미터 보통나사 - KS B 0201 : (호칭 d P 탭드릴)
(setq *TAP-MC*
 '(
   ("M3"  3  0.5  2.5)   ("M4"  4  0.7  3.3)   ("M5"  5  0.8  4.2)
   ("M6"  6  1.0  5.0)   ("M8"  8  1.25 6.8)   ("M10" 10 1.5  8.5)
   ("M12" 12 1.75 10.2)  ("M14" 14 2.0  12.0)  ("M16" 16 2.0  14.0)
   ("M18" 18 2.5  15.5)  ("M20" 20 2.5  17.5)  ("M22" 22 2.5  19.5)
   ("M24" 24 3.0  21.0)  ("M27" 27 3.0  24.0)  ("M30" 30 3.5  26.5)
   ("M36" 36 4.0  32.0)
  )
)

;; 미터 가는나사 - KS B 0204 (자주 쓰는 조합) : (호칭 d P 탭드릴)
(setq *TAP-MF*
 '(
   ("M8x1"    8  1.0  7.0)   ("M10x1.25" 10 1.25 8.8)  ("M10x1"   10 1.0  9.0)
   ("M12x1.5" 12 1.5  10.5)  ("M12x1.25" 12 1.25 10.8)  ("M14x1.5" 14 1.5  12.5)
   ("M16x1.5" 16 1.5  14.5)  ("M18x1.5"  18 1.5  16.5)  ("M20x1.5" 20 1.5  18.5)
   ("M22x1.5" 22 1.5  20.5)  ("M24x2"    24 2.0  22.0)  ("M27x2"   27 2.0  25.0)
   ("M30x2"   30 2.0  28.0)  ("M36x3"    36 3.0  33.0)
  )
)

;; 관용 평행나사 G(PF) - KS B 0221 : (호칭 산수/25.4 바깥지름 탭드릴)  P = 25.4/산수
(setq *TAP-G*
 '(
   ("G1/8"   28 9.728  8.8)   ("G1/4"   19 13.157 11.8)  ("G3/8"   19 16.662 15.25)
   ("G1/2"   14 20.955 19.0)  ("G3/4"   14 26.441 24.5)  ("G1"     11 33.249 30.75)
   ("G1-1/4" 11 41.910 39.5)  ("G1-1/2" 11 47.803 45.25) ("G2"     11 59.614 57.0)
  )
)

;; 관용 테이퍼나사 Rc(PT) - KS B 0222 : (호칭 산수 바깥지름(기준) 탭드릴 기준길이)
(setq *TAP-RC*
 '(
   ("Rc1/8"   28 9.728  8.4  4.0)   ("Rc1/4"   19 13.157 11.2 6.0)
   ("Rc3/8"   19 16.662 14.75 6.4)  ("Rc1/2"   14 20.955 18.25 8.2)
   ("Rc3/4"   14 26.441 23.75 9.5)  ("Rc1"     11 33.249 30.0  10.4)
   ("Rc1-1/4" 11 41.910 38.5  12.7) ("Rc1-1/2" 11 47.803 44.5  12.7)
   ("Rc2"     11 59.614 56.0  15.9)
  )
)

;; ------------------------------------------------------------
;; 2. 공통 유틸리티
;; ------------------------------------------------------------

(defun TAP:Num->Str (v / s)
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

;; 블록 이름에 못 쓰는 문자(/) 치환
(defun TAP:San (s / i c out)
  (setq out "" i 0)
  (while (< i (strlen s))
    (setq c (substr s (1+ i) 1))
    (setq out (strcat out (if (= c "/") "_" c)))
    (setq i (1+ i))
  )
  out
)

(defun TAP:Line (p1 p2 color)
  (entmake
    (append
      (list '(0 . "LINE") (cons 8 *TAP-BLKLAYER*)
            (cons 10 (list (car p1) (cadr p1) 0.0))
            (cons 11 (list (car p2) (cadr p2) 0.0)))
      (if color (list (cons 62 color)))
    )
  )
)

(defun TAP:Circle (r color)
  (entmake
    (append
      (list '(0 . "CIRCLE") (cons 8 *TAP-BLKLAYER*) '(10 0.0 0.0 0.0) (cons 40 r))
      (if color (list (cons 62 color)))
    )
  )
)

(defun TAP:Arc (r a1 a2 color)
  (entmake
    (append
      (list '(0 . "ARC") (cons 8 *TAP-BLKLAYER*) '(10 0.0 0.0 0.0)
            (cons 40 r) (cons 50 a1) (cons 51 a2))
      (if color (list (cons 62 color)))
    )
  )
)

(defun TAP:Poly (ptlist closed / dxf)
  (setq dxf
    (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *TAP-BLKLAYER*)
          '(100 . "AcDbPolyline") (cons 90 (length ptlist)) (cons 70 (if closed 1 0)))
  )
  (foreach p ptlist
    (setq dxf (append dxf (list (cons 10 (list (car p) (cadr p))))))
  )
  (entmake dxf)
)

;; 선종류 패턴 (다른 모듈과 같은 방식)
(defun TAP:PatternRanges (len pat s0 / res s i n d a1 a2)
  (setq res nil s s0 i 0 n (length pat))
  (if (> len 1e-6)
    (while (< s len)
      (setq d (nth i pat))
      (if (= (rem i 2) 0)
        (progn
          (setq a1 (max 0.0 s) a2 (min len (+ s d)))
          (if (> (- a2 a1) 1e-6) (setq res (cons (list a1 a2) res)))
        )
      )
      (setq s (+ s d) i (rem (1+ i) n))
    )
  )
  (reverse res)
)

(defun TAP:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (TAP:PatternRanges (distance p1 p2) pat s0)
    (TAP:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color)
  )
)

(defun TAP:CenterPat (p1 p2 / m pat s0)
  (setq m   (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *TAP-LS*)) (list 12.0 2.0 3.0 2.0))
        s0  (* -15.5 *TAP-LS*))
  (TAP:PatLine m p1 pat s0 *TAP-CTRCOLOR*)
  (TAP:PatLine m p2 pat s0 *TAP-CTRCOLOR*)
)
;; ---- 은선·중심선 한 줄 작도 (v1.4) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *TAP-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *TAP-LTS* 0.2)   ; v1.5 : 0.03 -> 0.2
(setq *TAP-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *TAP-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun TAP:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *TAP-CTRLAYER* 1 "CENTER") (list *TAP-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun TAP:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *TAP-LTS*)))) T))
)
(defun TAP:LtLine (p1 p2 lt lay)
  (TAP:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun TAP:Center (p1 p2)
  (if (not (TAP:LtLine p1 p2 "CENTER" *TAP-CTRLAYER*)) (TAP:CenterPat p1 p2))
)

;; 45도 해칭선 (x1~x2, y1~y2 범위, 간격 gap)
;;   선 위치를 원점 기준 (X - Y = gap 의 정수배) 로 맞춰, 붙어 있는 두 구간의 해칭선이 이어지게 함
(defun TAP:Hatch45 (x1 y1 x2 y2 gap / h x sx sy ex ey k)
  (setq h (- y2 y1) k (/ (- x1 h y1) gap))
  (setq k (if (< k (fix k)) (1- (fix k)) (fix k)))
  (setq x (+ y1 (* k gap)))
  (while (< x x2)
    (setq sx (max x1 x) sy (+ y1 (max 0.0 (- sx x)))
          ex (min x2 (+ x h)) ey (+ y1 (min h (- ex x))))
    (if (< sx ex) (TAP:Line (list sx sy) (list ex ey) *TAP-HATCOLOR*))
    (setq x (+ x gap))
  )
)

;; ------------------------------------------------------------
;; 3. 작도 함수
;;   기준점 = 구멍 입구 중심 (가공 시작면), +X = 깊이 방향
;; ------------------------------------------------------------

;; 막힘탭 깊이 (v1.2) :
;;   나사 유효깊이 engage -> 불완전나사부 3P (드릴 지름 그대로) -> 드릴 끝 118도 원뿔
;;   원뿔 길이 = (드릴반경) / tan(59도) = 0.3 x 드릴지름
;;   (v1.1 은 원뿔을 engage 에서 바로 시작해 원뿔각이 58~99도로 그려지고,
;;    드릴 벽선도 원뿔 끝까지 이어져 선이 겹쳤음)
(defun TAP:DrillBody (engage pch) (+ engage (* 3.0 pch)))
(defun TAP:DrillDepth (engage pch drillDia)
  (+ (TAP:DrillBody engage pch) (* 0.3 drillDia))
)

;; 단면(Section) - ISO 6410 / KS B 0002 암나사 표시
;;   골지름(탭드릴) 굵은 선, 바깥지름 가는 선, 완전나사부 끝 = 굵은 선(바깥지름 폭)
;;   해칭은 굵은 선(골지름)까지 (가는 바깥지름 선을 지나서 그림)
(defun TAP:DrawSection (Dmaj Ddr pch L blind engage chamf hatchOn
                        / rMaj rDr c dBody dEnd tEnd outer gap)
  (setq rMaj (/ Dmaj 2.0) rDr (/ Ddr 2.0) c (if chamf (* 0.5 (- Dmaj Ddr)) 0.0))
  (setq dBody (if blind (TAP:DrillBody engage pch) L)
        dEnd  (if blind (TAP:DrillDepth engage pch Ddr) L)
        tEnd  (if blind engage L))
  ;; 골지름(드릴 벽) - 굵은 선 : 입구(모따기 끝) ~ 드릴 몸통 끝
  (TAP:Line (list c rDr) (list dBody rDr) nil)
  (TAP:Line (list c (- rDr)) (list dBody (- rDr)) nil)
  (if chamf
    (progn
      (TAP:Line (list 0.0 rMaj) (list c rDr) nil)
      (TAP:Line (list 0.0 (- rMaj)) (list c (- rDr)) nil)
    )
  )
  ;; 나사 바깥지름 - 가는 선(녹색), 완전나사부만
  (TAP:Line (list c rMaj) (list tEnd rMaj) *TAP-THDCOLOR*)
  (TAP:Line (list c (- rMaj)) (list tEnd (- rMaj)) *TAP-THDCOLOR*)
  (if blind
    (progn
      ;; 완전나사부 끝 경계 - 굵은 선, 바깥지름 폭 전체
      (TAP:Line (list engage rMaj) (list engage (- rMaj)) nil)
      ;; 드릴 끝 118도 원뿔
      (TAP:Line (list dBody rDr) (list dEnd 0.0) nil)
      (TAP:Line (list dBody (- rDr)) (list dEnd 0.0) nil)
    )
    (TAP:Line (list L rDr) (list L (- rDr)) nil)  ; 관통 끝단면
  )
  (TAP:Center (list 0.0 0.0) (list (+ dEnd (* 0.1 Dmaj)) 0.0))
  (if hatchOn
    (progn
      (setq outer (+ rMaj (max 4.0 (* 0.3 Dmaj))) gap (max 1.0 (* 0.12 Dmaj)))
      ;; 위쪽 : 모따기 구간은 바깥지름부터, 그 뒤는 골지름(굵은 선)부터
      (if chamf (TAP:Hatch45 0.0 rMaj c outer gap))
      (TAP:Hatch45 c rDr dEnd outer gap)
      ;; 아래쪽 (대칭)
      (if chamf (TAP:Hatch45 0.0 (- outer) c (- rMaj) gap))
      (TAP:Hatch45 c (- outer) dEnd (- rDr) gap)
    )
  )
)

;; 끝면(Top) : 입구 쪽에서 본 모습 - ISO 6410 : 골지름 굵은 완전원 + 바깥지름 가는 3/4 원
;;   모따기 원은 끝면도에 그리지 않음 (v1.1 은 굵은 완전원을 그려 3/4 가는 원을 덮었음)
(defun TAP:DrawTop (Dmaj Ddr chamf / rMaj rDr)
  (setq rMaj (/ Dmaj 2.0) rDr (/ Ddr 2.0))
  (TAP:Circle rDr nil)
  (TAP:Arc rMaj 0.0 (* 1.5 pi) *TAP-THDCOLOR*)
  (TAP:Center (list (- rMaj) 0.0) (list rMaj 0.0))
  (TAP:Center (list 0.0 (- rMaj)) (list 0.0 rMaj))
)

(defun TAP:DrawByType (vt dims L blind engage chamf hatchOn / Dmaj pch Ddr)
  (setq Dmaj (nth 0 dims) pch (nth 1 dims) Ddr (nth 2 dims))
  (setq *TAP-LS* (max 0.5 (/ Dmaj 15.0)))
  (if (= vt "T2")
    (TAP:DrawTop Dmaj Ddr chamf)
    (TAP:DrawSection Dmaj Ddr pch L blind engage chamf hatchOn)
  )
)

;; ------------------------------------------------------------
;; 4. 블록 생성 및 삽입 (같은 이름이 있어도 항상 재정의)
;; ------------------------------------------------------------

;; 이름에 작도 옵션(모따기 CH, 해칭 HT)까지 넣는다 - 같은 이름 = 같은 형상
;; (v1.1 은 모따기/해칭이 빠져 옵션만 다른 탭을 넣으면 기존 삽입 블록이 바뀌었음)
;; 끝면도(T)는 모따기/깊이와 무관(ISO 6410 : 모따기 원 미표시)하므로 호칭만
;; 예) TAP-M10-BLIND15-CH-S  TAP-M10-THRU30-CH-HT-S  TAP-G1_2-T
(defun TAP:BuildBlockName (name vt L blind engage chamf hatchOn)
  (strcat
    "TAP-" (TAP:San name) "-"
    (if (= vt "T2")
      "T"
      (strcat (if blind (strcat "BLIND" (TAP:Num->Str engage)) (strcat "THRU" (TAP:Num->Str L)))
              (if chamf "-CH" "") (if hatchOn "-HT" "") "-S")
    )
  )
)

(defun TAP:MakeBlockAndInsert (blkname vt dims L blind engage chamf hatchOn / pt scl rot)
  (if (tblsearch "BLOCK" blkname)
    (princ (strcat "\n[" blkname "] 기존 블록 정의를 현재 설정으로 갱신합니다."))
  )
  (entmake
    (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
          (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . ""))
  )
  (TAP:DrawByType vt dims L blind engage chamf hatchOn)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd")))
  (vl-catch-all-apply 'vla-regen (list (vla-get-activedocument (vlax-get-acad-object)) 1))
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

;; ------------------------------------------------------------
;; 5. DCL 대화상자 구동
;; ------------------------------------------------------------

(setq TAP:Tmp nil TAP:CurrentKeys nil TAP:CurType nil)

(defun TAP:GetDCLPath (fname)
  (cond ((findfile fname)) ((findfile (strcat *TAP-FOLDER* fname))))
)

(defun TAP:FindSelected (keys / k)
  (foreach ky keys
    (if (and (not k) (= (get_tile ky) "1")) (setq k ky))
  )
  k
)

;; (표시명 규격표 목록제목)
(defun TAP:TypeInfo (stype)
  (cond
    ((= stype "MC") (list "4-1 미터 보통나사" *TAP-MC* "METRIC COARSE  KS B 0201"))
    ((= stype "MF") (list "4-2 미터 가는나사" *TAP-MF* "METRIC FINE  KS B 0204"))
    ((= stype "G")  (list "4-3 관용 평행나사 G(PF)" *TAP-G*  "PARALLEL PIPE THREAD  KS B 0221"))
    (T              (list "4-4 관용 테이퍼나사 Rc(PT)" *TAP-RC* "TAPER PIPE THREAD  KS B 0222 (평행 구멍으로 단순화)"))
  )
)

(defun TAP:RunChoiceDialog (dclid dlgname keys defKey caption / stat result)
  (setq TAP:CurrentKeys keys TAP:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (if caption (set_tile "selname" caption))
      (set_tile defKey "1")
      (action_tile "accept" "(setq TAP:Tmp (TAP:FindSelected TAP:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (TAP:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPTAP] 대화상자 " dlgname " 를 열 수 없습니다 (DCL 확인)."))
  )
  result
)

;; 목록 표시 : 품목별로 다른 열 구성
(defun TAP:RowLabel (stype row)
  (cond
    ((member stype (list "MC" "MF"))
     (strcat (car row) "   d " (TAP:Num->Str (nth 1 row)) "   P " (TAP:Num->Str (nth 2 row))
             "   Drill " (TAP:Num->Str (nth 3 row))))
    ((= stype "G")
     (strcat (car row) "   OD " (TAP:Num->Str (nth 2 row)) "   Drill " (TAP:Num->Str (nth 3 row))))
    (T
     (strcat (car row) "   OD " (TAP:Num->Str (nth 2 row)) "   Drill " (TAP:Num->Str (nth 3 row))
             "   L1 " (TAP:Num->Str (nth 4 row))))
  )
)

(defun TAP:RunListDialog (dclid tbl title / stat result)
  (setq TAP:Tmp nil)
  (if (new_dialog "tap_stdlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "sizelist")
      (foreach row tbl (add_list (TAP:RowLabel TAP:CurType row)))
      (end_list)
      (set_tile "sizelist" "0")
      (action_tile "sizelist" "(if (= $reason 4) (progn (setq TAP:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq TAP:Tmp (get_tile \"sizelist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (nth (atoi (if (and TAP:Tmp (/= TAP:Tmp "")) TAP:Tmp "0")) tbl))
      )
    )
  )
  result
)

;; 직접입력 확인 (호칭경 d, 피치 P, 탭드릴 은 자동/수동 선택)
(defun TAP:CustomAccept (/ d p dr msg)
  (setq d (atof (get_tile "val1")) p (atof (get_tile "val2")) dr (atof (get_tile "val3")))
  (if (<= dr 0.0) (setq dr (- d p)))  ; 탭드릴 미입력 시 근사식 d-P 자동 계산
  (setq msg
    (cond
      ((<= d 0.0) "Major diameter d must be greater than 0.")
      ((or (<= p 0.0) (>= p (/ d 3.0))) "Pitch P is invalid for this diameter.")
      ((or (<= dr 0.0) (>= dr d)) "Tap drill must be 0 < drill < d.")
    )
  )
  (if msg
    (set_tile "error" msg)
    (progn (setq TAP:Tmp (list d p dr)) (done_dialog 1))
  )
)

(defun TAP:RunCustomDialog (dclid / stat result)
  (setq TAP:Tmp nil)
  (if (new_dialog "tap_custom" dclid)
    (progn
      (action_tile "accept" "(TAP:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result TAP:Tmp))
    )
  )
  result
)

;; 구멍형태(관통/막힘) + 깊이/유효깊이 + 모따기/해칭 옵션 - 마지막 단계
(defun TAP:UpdateHoleMode (/ blind)
  (setq blind (= (get_tile "BLIND") "1"))
  (mode_tile "length" (if blind 1 0))
  (TAP:UpdateEngMode)
)

(defun TAP:UpdateEngMode ()
  (mode_tile "engage" (if (= (get_tile "EAUTO") "1") 1 0))
)

;; 자동 나사깊이 : 미터/G = 1.5 x 호칭경, Rc = ISO 7 기준길이(표 5번째 값)
;;   (v1.1 은 Rc 도 1.5D 로 잡아 Rc1/2 이 기준길이 8.2 대신 31.4 로 그려졌음)
(setq TAP:CurGauge nil)
(defun TAP:AutoEngage (Dmaj gauge) (if gauge gauge (* 1.5 Dmaj)))

(defun TAP:ViewAccept (/ blind L eng auto)
  (setq blind (= (get_tile "BLIND") "1"))
  (setq auto (= (get_tile "EAUTO") "1"))
  (setq L (atof (get_tile "length")) eng (atof (get_tile "engage")))
  (cond
    ((and (not blind) (<= L 0.0)) (set_tile "error" "Through length L must be greater than 0."))
    ((and blind (not auto) (<= eng 0.0)) (set_tile "error" "Engagement depth must be greater than 0."))
    (T
     (setq TAP:Tmp
       (list blind L (if auto (TAP:AutoEngage TAP:CurDmaj TAP:CurGauge) eng)
             (= (get_tile "CHAMF") "1") (= (get_tile "HATCH") "1"))
     )
     (done_dialog 1)
    )
  )
)

(defun TAP:RunHoleDialog (dclid caption Dmaj / stat result)
  (setq TAP:Tmp nil TAP:CurDmaj Dmaj)
  (if (new_dialog "tap_hole" dclid)
    (progn
      (set_tile "selname2" caption)
      (set_tile "BLIND" "1")
      (set_tile "EAUTO" "1")
      (set_tile "engage" (TAP:Num->Str (TAP:AutoEngage Dmaj TAP:CurGauge)))
      (set_tile "length" (TAP:Num->Str (* 3.0 Dmaj)))
      (set_tile "CHAMF" "1")
      (TAP:UpdateHoleMode)
      (action_tile "BLIND" "(TAP:UpdateHoleMode)")
      (action_tile "THRU"  "(TAP:UpdateHoleMode)")
      (action_tile "EAUTO" "(TAP:UpdateEngMode)")
      (action_tile "ECUSTOM" "(TAP:UpdateEngMode)")
      (action_tile "accept" "(TAP:ViewAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result TAP:Tmp))
    )
  )
  result
)

;; ---- 뷰 미리보기 : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; TAP:CurArgs = 최종 블록 작도 인자에서 뷰를 뺀 (dims L blind engage chamf hatchOn) - 흐름이 대화상자 전에 넣음
(defun TAP:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *TAP-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 그림 크기 가늠 : 실제로 그리는 깊이 (막힘 = 드릴 깊이 TAP:DrillDepth, 관통 = L. 막힘이면 L 칸 값은 쓰지 않음),
;; 해칭은 도형이 많아 4배로 봄, 그리고 치수 표의 수
(defun TAP:PvExtent (/ dims L blind engage hatchOn depth)
  (setq dims (nth 0 TAP:CurArgs) L (nth 1 TAP:CurArgs) blind (nth 2 TAP:CurArgs)
        engage (nth 3 TAP:CurArgs) hatchOn (nth 5 TAP:CurArgs))
  (setq depth (if blind (TAP:DrillDepth engage (nth 1 dims) (nth 2 dims)) L))
  (max (SPV:Extent dims) (* (if hatchOn 4.0 1.0) (if (numberp depth) depth 0.0)))
)
(defun TAP:Preview (/ vt why)
  (if (TAP:PvReady)
    (progn
      (setq vt (TAP:FindSelected (list "S2" "T2"))
            why (if (SPV:TooLong (TAP:PvExtent)) *SPV-MSG-LONG*))
      (if (and vt (not why))
        (SPV:Show "preview" 'TAP:DrawByType (cons vt TAP:CurArgs))
        (SPV:Show "preview" nil nil)
      )
      ;; 빈 그림 이유는 안내 줄에 (구멍 깊이는 앞 대화상자에서 정해서 여기서는 못 바꿈)
      (vl-catch-all-apply 'set_tile (list "pvnote" (if why why "")))
    )
  )
)

(defun TAP:RunViewTypeDialog (dclid caption / stat result)
  (setq TAP:Tmp nil)
  (if (new_dialog "tap_viewtype" dclid)
    (progn
      (set_tile "selname3" caption)
      (set_tile "S2" "1")
      (action_tile "S2" "(TAP:Preview)")
      (action_tile "T2" "(TAP:Preview)")
      (TAP:Preview)
      (action_tile "accept" "(setq TAP:Tmp (TAP:FindSelected (list \"S2\" \"T2\")))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result TAP:Tmp))
    )
  )
  result
)

;; ------------------------------------------------------------
;; 6. 치수 수집 / 메인 흐름
;; ------------------------------------------------------------

(defun TAP:GatherDims (dclid stype imode / info row dims name)
  (setq info (TAP:TypeInfo stype))
  (cond
    ((= imode "S")
     (if (setq row (TAP:RunListDialog dclid (nth 1 info) (nth 2 info)))
       (setq name (car row)
             dims
             (cond
               ((member stype (list "MC" "MF")) (list (nth 1 row) (nth 2 row) (nth 3 row)))
               (T (list (nth 2 row) (/ 25.4 (float (nth 1 row))) (nth 3 row) (nth 4 row)))   ; Rc 는 4번째에 ISO 7 기준길이
             )
       )
     )
    )
    (T
     (if (setq dims (TAP:RunCustomDialog dclid))
       (setq name (strcat "C" (TAP:Num->Str (nth 0 dims)) "-P" (TAP:Num->Str (nth 1 dims)) "-D" (TAP:Num->Str (nth 2 dims))))
     )
    )
  )
  (list name dims)
)

(defun TAP:RunDialogFlow (dclfile / dclid go stype imode gd name dims vt hd L blind engage chamf hatchOn blk)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0)
    (progn (princ (strcat "\n[SPTAP] DCL 로드 실패: " dclfile)) (setq go nil dclid nil))
  )
  ;; 1) 품목
  (if go
    (progn
      (setq stype (TAP:RunChoiceDialog dclid "tap_cat" (list "MC" "MF" "G" "RC") "MC" nil))
      (if stype (setq TAP:CurType stype) (setq go nil))
    )
  )
  ;; 2) 입력방식
  (if go
    (progn
      (setq imode (TAP:RunChoiceDialog dclid "tap_inputmode" (list "S" "D") "S" (car (TAP:TypeInfo stype))))
      (if (not imode) (setq go nil))
    )
  )
  ;; 3) 규격 / 치수
  (if go
    (progn
      (setq gd (TAP:GatherDims dclid stype imode) name (car gd) dims (cadr gd))
      (if (not dims) (setq go nil))
    )
  )
  ;; 4) 구멍형태(관통/막힘) + 깊이 + 옵션
  (if go
    (progn
      (setq TAP:CurGauge (nth 3 dims))   ; Rc 기준길이 (그 밖은 nil)
      (setq hd (TAP:RunHoleDialog dclid (strcat (car (TAP:TypeInfo stype)) "   [" name "]") (nth 0 dims)))
      (if hd
        (setq blind (nth 0 hd) L (nth 1 hd) engage (nth 2 hd) chamf (nth 3 hd) hatchOn (nth 4 hd))
        (setq go nil)
      )
    )
  )
  ;; 5) 도면형태 (마지막)
  (if go
    (progn
      (setq TAP:CurArgs (list dims L blind engage chamf hatchOn))   ; 미리보기용 (블록 작도 인자와 같은 순서)
      (setq vt (TAP:RunViewTypeDialog dclid (strcat name "   " (if blind "(막힘)" "(관통)"))))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  ;; 6) 블록 생성/삽입
  (if go
    (progn
      (setq blk (TAP:BuildBlockName name vt L blind engage chamf hatchOn))
      (TAP:MakeBlockAndInsert blk vt dims L blind engage chamf hatchOn)
    )
    (princ "\n[SPTAP] 종료되었습니다.")
  )
)

;; ------------------------------------------------------------
;; 7. 오류 처리 / 명령 진입점
;; ------------------------------------------------------------

(defun TAP:Restore ()
  (if TAP:OldCmdEcho (setvar "CMDECHO" TAP:OldCmdEcho))
  (setq *error* TAP:OldError)
)

(defun TAP:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPTAP 오류] " msg))
  )
  (TAP:Restore)
  (princ)
)

(defun C:SPTAP (/ dclfile)
  (setq TAP:OldError *error* *error* TAP:Error)
  (setq TAP:OldCmdEcho (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (vl-catch-all-apply 'TAP:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v1.4)
  (if (setq dclfile (TAP:GetDCLPath "SPTap.dcl"))
    (TAP:RunDialogFlow dclfile)
    (princ "\n[SPTAP] SPTap.dcl 을 찾지 못했습니다. SPTap.lsp 와 같은 폴더(지원 경로)에 두세요.")
  )
  (TAP:Restore)
  (princ)
)

(princ "\nSPTap.lsp v1.5 로드 완료 - 명령어: SPTAP (나사 TAP류, View Type 미리보기)")
(princ)
