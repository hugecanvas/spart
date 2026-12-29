;;; ============================================================
;;; SPBolt.lsp  v1.5 - BOLT류(육각볼트/육각너트/렌치볼트/평와셔/스프링와셔/중길이볼트) 블록 생성기
;;;   v1.1 (2026-11-14) 스프링와셔 M3/M4/M5 바깥지름 5.5/7.0/8.5 -> 5.9/7.6/9.2
;;;        (KS B 1324 / JIS B 1251 2호 최대값. 옛 값은 너트 대변 5.5/7 과 같은 잘못 옮긴 값)
;;;   v1.2 (2026-11-15) View Type 대화상자 미리보기 + 안내 줄 (와셔·렌치볼트처럼 뷰 이름과 모양이 다른 경우 설명, SPPreview.lsp)
;;;   v1.3 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   v1.4 (2026-12-22) 중길이볼트(전산볼트·나사봉, 머리 없이 전체 나사, 1 m 제품) 품목 3-6 추가. 길이 기본 1000
;;;   v1.5 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*BLT-LTS*)
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPBOLT
;;; 파일   : SPBolt.lsp + SPBolt.dcl  (같은 폴더, APPLOAD 로 lsp 만 로드)
;;; 이름규칙: 함수 BLT:xxx / 전역변수 *BLT-xxx* / DCL 대화상자 blt_xxx
;;;           (SPPipe=PIPE:, SPProfile=STL: 와 완전히 독립 -> 로드 순서 무관)
;;;
;;; 도면형태 (3각법 : 끝면도(Top) - 정면(Front) 배치 기준)
;;;   Front : 축 방향 +X, 육각 3면이 보이는 방향 (높이 = 대각거리 e)
;;;   Side  : 육각 2면이 보이는 방향 (높이 = 대변거리 s) - 육각 품목만
;;;   Top   : 머리(또는 너트/와셔) 축 방향에서 본 모습 (육각 꼭짓점 상하)
;;;   볼트 기준점 = 머리 자리면 중심 (나사부 +X, 머리 -X)
;;;   너트/와셔 기준점 = 한쪽 면 중심 (두께 +X)
;;;   중길이볼트 기준점 = 한쪽 끝면 중심 (길이 +X), Side 없음(원형 단면)
;;;
;;; 작도 단순화 : 육각 머리 모따기 호, 너트 모따기 곡선, 렌치볼트 소켓 원뿔 바닥 생략
;;;               나사부는 제도 관례 (골지름 가는 실선 + 나사 끝 굵은 선)
;;;
;;; 주의: 규격값은 ISO/KS 대표값 정리본입니다 (육각 대변거리 s 는 ISO 값:
;;;       M10=16, M12=18, M14=21. 구 JIS/KS 계열 17/19/22 를 쓰려면 표 수정).
;;;       발주 등 정확도가 중요한 용도는 최신 표준 원문과 대조하세요.
;;;
;;; ※ AutoLISP 변수는 대소문자 구분이 없음 (d 와 D 같음, t 는 예약어 T)
;;;    -> 호칭경 dia, 피치 pch, 와셔 외경 dout, 두께 tk 로 이름 분리
;;; ============================================================

(vl-load-com)

(setq *BLT-FOLDER*   "D:\\설계자료\\LISP\\")  ; DCL 검색 보조 경로
(setq *BLT-BLKLAYER* "0")    ; 블록 내부 도형 레이어
(setq *BLT-CTRCOLOR* 1)      ; 중심선 색상 (1=적색)
(setq *BLT-HIDCOLOR* 2)      ; 은선 색상 (2=노랑)
(setq *BLT-THDCOLOR* 3)      ; 나사 골지름 가는 실선 색상 (3=녹색)
(setq *BLT-LS*       1.0)    ; 은선/중심선 패턴 배율 (작도 시 호칭경 기준 자동)

;; ------------------------------------------------------------
;; 1. 표준 규격 데이터
;; ------------------------------------------------------------

;; 육각볼트 - KS B 1002 / ISO 4014 : (호칭 d P s k)
(setq *BLT-HEXBOLT*
 '(
   ("M3"  3  0.5  5.5 2)    ("M4"  4  0.7  7  2.8)   ("M5"  5  0.8  8  3.5)
   ("M6"  6  1.0  10  4)    ("M8"  8  1.25 13 5.3)   ("M10" 10 1.5  16 6.4)
   ("M12" 12 1.75 18 7.5)   ("M14" 14 2.0  21 8.8)   ("M16" 16 2.0  24 10)
   ("M18" 18 2.5  27 11.5)  ("M20" 20 2.5  30 12.5)  ("M22" 22 2.5  34 14)
   ("M24" 24 3.0  36 15)    ("M27" 27 3.0  41 17)    ("M30" 30 3.5  46 18.7)
  )
)

;; 육각너트(1종) - KS B 1012 / ISO 4032 : (호칭 d P s m)
(setq *BLT-HEXNUT*
 '(
   ("M3"  3  0.5  5.5 2.4)  ("M4"  4  0.7  7  3.2)   ("M5"  5  0.8  8  4.7)
   ("M6"  6  1.0  10  5.2)  ("M8"  8  1.25 13 6.8)   ("M10" 10 1.5  16 8.4)
   ("M12" 12 1.75 18 10.8) ("M14" 14 2.0  21 12.8)  ("M16" 16 2.0  24 14.8)
   ("M18" 18 2.5  27 15.8)  ("M20" 20 2.5  30 18)    ("M22" 22 2.5  34 19.4)
   ("M24" 24 3.0  36 21.5)  ("M27" 27 3.0  41 23.8)  ("M30" 30 3.5  46 25.6)
  )
)

;; 렌치볼트(육각구멍붙이) - KS B 1003 / ISO 4762 : (호칭 d P dk k s t)
;;   dk 머리지름, k 머리높이, s 육각구멍 대변, t 육각구멍 깊이
(setq *BLT-WRENCH*
 '(
   ("M3"  3  0.5  5.5 3  2.5 1.3)  ("M4"  4  0.7  7  4  3  2)
   ("M5"  5  0.8  8.5 5  4   2.5)  ("M6"  6  1.0  10 6  5  3)
   ("M8"  8  1.25 13  8  6   4)    ("M10" 10 1.5  16 10 8  5)
   ("M12" 12 1.75 18  12 10  6)    ("M14" 14 2.0  21 14 12 7)
   ("M16" 16 2.0  24  16 14  8)    ("M20" 20 2.5  30 20 17 10)
   ("M24" 24 3.0  36  24 19  12)   ("M30" 30 3.5  45 30 22 15.5)
  )
)

;; 중길이볼트(전산볼트·중기리볼트·나사봉) : (호칭 d P)
;;   머리 없이 전체가 나사. 제품 길이 1 m (1000 mm), 인치는 1/2/3 m -> 도면형태 창 길이 기본 1000 (절단 길이 입력 가능)
;;   미터 보통나사 ISO 261 / KS B 0201 M6~M36 (유통 범위), 인치 W3/8·W1/2 (덕트·설비 행거용, 휘트워스 16·12 산/인치)
;;   골지름 선은 미터식 d - 1.22687P 로 그림 (W 는 실제 골지름보다 0.1 mm 정도 큼 - 제도 표현용)
(setq *BLT-THDROD*
 '(
   ("M6"  6  1.0)   ("M8"  8  1.25)  ("M10" 10 1.5)   ("M12" 12 1.75)  ("M14" 14 2.0)
   ("M16" 16 2.0)   ("M18" 18 2.5)   ("M20" 20 2.5)   ("M22" 22 2.5)   ("M24" 24 3.0)
   ("M27" 27 3.0)   ("M30" 30 3.5)   ("M33" 33 3.5)   ("M36" 36 4.0)
   ("W3/8" 9.525 1.5875)  ("W1/2" 12.7 2.1167)
  )
)

;; 평와셔(보통형) - KS B 1326 / ISO 7089 : (호칭 내경 외경 두께)
(setq *BLT-FWASHER*
 '(
   ("M3"  3.2 7  0.5)  ("M4"  4.3 9  0.8)  ("M5"  5.3 10 1)    ("M6"  6.4 12 1.6)
   ("M8"  8.4 16 1.6)  ("M10" 10.5 20 2)   ("M12" 13 24 2.5)   ("M14" 15 28 2.5)
   ("M16" 17 30 3)     ("M18" 19 34 3)     ("M20" 21 37 3)     ("M22" 23 39 3)
   ("M24" 25 44 4)     ("M27" 28 50 4)     ("M30" 31 56 4)
  )
)

;; 스프링와셔(2호) - KS B 1324 / JIS B 1251 : (호칭 내경 외경 두께)
;;   외경 = 규격표의 바깥지름 최대값 D. M3~M5 는 v1.1 에서 바로잡음 (v1 : 5.5/7.0/8.5)
(setq *BLT-SWASHER*
 '(
   ("M3"  3.1 5.9 0.7)   ("M4"  4.1 7.6 1.0)   ("M5"  5.1 9.2 1.3)
   ("M6"  6.1 12.2 1.5)  ("M8"  8.2 15.4 2.0)  ("M10" 10.2 18.4 2.5)
   ("M12" 12.2 21.5 3.0) ("M14" 14.2 24.5 3.5) ("M16" 16.2 28.0 4.0)
   ("M18" 18.2 31.0 4.6) ("M20" 20.2 33.8 5.1) ("M22" 22.5 37.7 5.6)
   ("M24" 24.5 40.3 5.9) ("M27" 27.5 45.3 6.8) ("M30" 30.5 49.9 7.5)
  )
)

;; ------------------------------------------------------------
;; 2. 공통 유틸리티
;; ------------------------------------------------------------

(defun BLT:Num->Str (v / s)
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

(defun BLT:Line (p1 p2 color)
  (entmake
    (append
      (list '(0 . "LINE") (cons 8 *BLT-BLKLAYER*)
            (cons 10 (list (car p1) (cadr p1) 0.0))
            (cons 11 (list (car p2) (cadr p2) 0.0)))
      (if color (list (cons 62 color)))
    )
  )
)

(defun BLT:Circle (r color)
  (entmake
    (append
      (list '(0 . "CIRCLE") (cons 8 *BLT-BLKLAYER*) '(10 0.0 0.0 0.0) (cons 40 r))
      (if color (list (cons 62 color)))
    )
  )
)

;; 원점 중심 호 (a1 -> a2 반시계, a2 < a1 이면 0도를 지나감)
(defun BLT:Arc (r a1 a2 color)
  (entmake
    (append
      (list '(0 . "ARC") (cons 8 *BLT-BLKLAYER*) '(10 0.0 0.0 0.0)
            (cons 40 r) (cons 50 a1) (cons 51 a2))
      (if color (list (cons 62 color)))
    )
  )
)

(defun BLT:Poly (ptlist closed / dxf)
  (setq dxf
    (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *BLT-BLKLAYER*)
          '(100 . "AcDbPolyline") (cons 90 (length ptlist)) (cons 70 (if closed 1 0)))
  )
  (foreach p ptlist
    (setq dxf (append dxf (list (cons 10 (list (car p) (cadr p))))))
  )
  (entmake dxf)
)

(defun BLT:Rect (x1 y1 x2 y2)
  (BLT:Poly (list (list x1 y1) (list x2 y1) (list x2 y2) (list x1 y2)) T)
)

;; 원점 중심 정육각형 : R = 외접원 반지름, a0 = 첫 꼭짓점 각도
(defun BLT:Hexagon (R a0 / pts i)
  (setq i 0)
  (repeat 6
    (setq pts (cons (polar '(0.0 0.0) (+ a0 (* i (/ pi 3.0))) R) pts) i (1+ i))
  )
  (BLT:Poly (reverse pts) T)
)

;; 선종류 패턴 (SPPipe/SPProfile 과 같은 방식)
(defun BLT:PatternRanges (len pat s0 / res s i n d a1 a2)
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

(defun BLT:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (BLT:PatternRanges (distance p1 p2) pat s0)
    (BLT:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color)
  )
)

(defun BLT:HiddenPat (p1 p2)
  (BLT:PatLine p1 p2 (list (* 4.0 *BLT-LS*) (* 2.0 *BLT-LS*)) 0.0 *BLT-HIDCOLOR*)
)

(defun BLT:CenterPat (p1 p2 / m pat s0)
  (setq m   (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *BLT-LS*)) (list 12.0 2.0 3.0 2.0))
        s0  (* -15.5 *BLT-LS*))
  (BLT:PatLine m p1 pat s0 *BLT-CTRCOLOR*)
  (BLT:PatLine m p2 pat s0 *BLT-CTRCOLOR*)
)
;; ---- 은선·중심선 한 줄 작도 (v1.3) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *BLT-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *BLT-LTS* 0.2)   ; v1.5 : 0.03 -> 0.2
(setq *BLT-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *BLT-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun BLT:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *BLT-CTRLAYER* 1 "CENTER") (list *BLT-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun BLT:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *BLT-LTS*)))) T))
)
(defun BLT:LtLine (p1 p2 lt lay)
  (BLT:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun BLT:Hidden (p1 p2)
  (if (not (BLT:LtLine p1 p2 "HIDDEN" *BLT-HIDLAYER*)) (BLT:HiddenPat p1 p2))
)
(defun BLT:Center (p1 p2)
  (if (not (BLT:LtLine p1 p2 "CENTER" *BLT-CTRLAYER*)) (BLT:CenterPat p1 p2))
)

;; 원점 십자 중심선 (가로 반폭 w, 세로 반높이 h)
(defun BLT:CrossCenter (w h)
  (BLT:Center (list (- w) 0.0) (list w 0.0))
  (BLT:Center (list 0.0 (- h)) (list 0.0 h))
)

;; ------------------------------------------------------------
;; 3. 작도 함수
;; ------------------------------------------------------------

;; 대변거리 s -> 대각거리 e (이론값)
(defun BLT:E (s) (* s 1.1547005))

;; 육각부 옆모습 (x1~x2 구간)
;;   face3 = T  : 3면 보임 -> 높이 e, 모서리선 +-e/4
;;   face3 = nil: 2면 보임 -> 높이 s, 모서리선 중앙
(defun BLT:HexSide (x1 x2 s face3 / e)
  (setq e (BLT:E s))
  (if face3
    (progn
      (BLT:Rect x1 (/ e -2.0) x2 (/ e 2.0))
      (BLT:Line (list x1 (/ e 4.0)) (list x2 (/ e 4.0)) nil)
      (BLT:Line (list x1 (/ e -4.0)) (list x2 (/ e -4.0)) nil)
    )
    (progn
      (BLT:Rect x1 (/ s -2.0) x2 (/ s 2.0))
      (BLT:Line (list x1 0.0) (list x2 0.0) nil)
    )
  )
)

;; 볼트 나사축 (x = 0 ~ L)
;;   ts = 나사 시작 위치 (여기에 나사 끝 굵은 선), 끝단 45도 모따기
;;   골지름 d3 = d - 1.22687P 를 가는 실선으로
(defun BLT:Shank (dia pch L ts / r r3 c)
  (setq r (/ dia 2.0) r3 (/ (- dia (* 1.22687 pch)) 2.0) c (- r r3))
  (BLT:Poly
    (list (list 0.0 r) (list (- L c) r) (list L r3) (list L (- r3))
          (list (- L c) (- r)) (list 0.0 (- r)))
    nil
  )
  (BLT:Line (list ts r3) (list L r3) *BLT-THDCOLOR*)
  (BLT:Line (list ts (- r3)) (list L (- r3)) *BLT-THDCOLOR*)
  (BLT:Line (list ts r) (list ts (- r)) nil)
)

;; 나사부 길이 b (ISO 4014 / 4762 기준 참고값)
(defun BLT:ThreadB (stype dia L)
  (cond
    ((= stype "WB") (+ (* 2.0 dia) 12.0))
    ((<= L 125.0)   (+ (* 2.0 dia) 6.0))
    ((<= L 200.0)   (+ (* 2.0 dia) 12.0))
    (T              (+ (* 2.0 dia) 25.0))
  )
)

;; 전체나사일 때 머리 밑 불완전나사부 길이 (약 3P, 최대 L 의 30%)
(defun BLT:RunOut (pch L) (min (* 3.0 pch) (* 0.3 L)))

;; 실제 전체나사 여부 : 사용자가 전체나사 선택 또는 b 가 L 에 거의 닿는 경우
(defun BLT:IsFull (stype dia pch L userFull)
  (or userFull (>= (BLT:ThreadB stype dia L) (- L (BLT:RunOut pch L))))
)

(defun BLT:ThreadStart (stype dia pch L full)
  (if full (BLT:RunOut pch L) (- L (BLT:ThreadB stype dia L)))
)

;; ---- 육각볼트 : dims (d P s k) ----
(defun BLT:DrawHexBolt (vt dims L full / dia pch s k e)
  (setq dia (nth 0 dims) pch (nth 1 dims) s (nth 2 dims) k (nth 3 dims) e (BLT:E s))
  (if (= vt "T2")
    (progn
      (BLT:Hexagon (/ e 2.0) (/ pi 2.0))
      (BLT:Circle (/ s 2.0) nil)                     ; 자리면 모따기 원
      (BLT:CrossCenter (/ s 2.0) (/ e 2.0))
    )
    (progn
      (BLT:HexSide (- k) 0.0 s (= vt "F"))
      (BLT:Shank dia pch L (BLT:ThreadStart "HB" dia pch L full))
      (BLT:Center (list (- k) 0.0) (list L 0.0))
    )
  )
)

;; ---- 렌치볼트 : dims (d P dk k s t) ----
(defun BLT:DrawWrenchBolt (vt dims L full / dia pch dk k s sd es)
  (setq dia (nth 0 dims) pch (nth 1 dims) dk (nth 2 dims) k (nth 3 dims)
        s (nth 4 dims) sd (nth 5 dims) es (BLT:E s))
  (if (= vt "T2")
    (progn
      (BLT:Circle (/ dk 2.0) nil)
      (BLT:Hexagon (/ es 2.0) (/ pi 2.0))            ; 육각구멍
      (BLT:CrossCenter (/ dk 2.0) (/ dk 2.0))
    )
    (progn
      (BLT:Rect (- k) (/ dk -2.0) 0.0 (/ dk 2.0))    ; 원통 머리
      ;; 육각구멍 (가려짐 -> 은선)
      (BLT:Hidden (list (- k) (/ es 2.0)) (list (+ (- k) sd) (/ es 2.0)))
      (BLT:Hidden (list (- k) (/ es -2.0)) (list (+ (- k) sd) (/ es -2.0)))
      (BLT:Hidden (list (+ (- k) sd) (/ es -2.0)) (list (+ (- k) sd) (/ es 2.0)))
      (BLT:Shank dia pch L (BLT:ThreadStart "WB" dia pch L full))
      (BLT:Center (list (- k) 0.0) (list L 0.0))
    )
  )
)

;; ---- 육각너트 : dims (d P s m) ----
(defun BLT:DrawHexNut (vt dims / dia pch s m e)
  (setq dia (nth 0 dims) pch (nth 1 dims) s (nth 2 dims) m (nth 3 dims) e (BLT:E s))
  (if (= vt "T2")
    (progn
      (BLT:Hexagon (/ e 2.0) (/ pi 2.0))
      (BLT:Circle (/ s 2.0) nil)                             ; 모따기 원
      (BLT:Circle (/ (- dia (* 1.0825 pch)) 2.0) nil)        ; 암나사 안지름 (굵은 선)
      (BLT:Arc (/ dia 2.0) 0.0 (* 1.5 pi) *BLT-THDCOLOR*)    ; 암나사 바깥지름 3/4 원 (가는 선)
      (BLT:CrossCenter (/ s 2.0) (/ e 2.0))
    )
    (progn
      (BLT:HexSide 0.0 m s (= vt "F"))
      (BLT:Hidden (list 0.0 (/ dia 2.0)) (list m (/ dia 2.0)))
      (BLT:Hidden (list 0.0 (/ dia -2.0)) (list m (/ dia -2.0)))
      (BLT:Center (list 0.0 0.0) (list m 0.0))
    )
  )
)

;; ---- 평와셔 / 스프링와셔 : dims (내경 외경 두께) ----
(defun BLT:DrawWasher (vt dims spring / din dout tk ro ri go gi)
  (setq din (nth 0 dims) dout (nth 1 dims) tk (nth 2 dims)
        ro (/ dout 2.0) ri (/ din 2.0))
  (if (= vt "T2")
    (if spring
      ;; 스프링와셔 : 위쪽에 두께만큼의 절단 틈
      (progn
        (setq go (atan (/ tk 2.0) (sqrt (- (* ro ro) (* 0.25 tk tk))))
              gi (atan (/ tk 2.0) (sqrt (- (* ri ri) (* 0.25 tk tk)))))
        (BLT:Arc ro (+ (/ pi 2.0) go) (- (/ pi 2.0) go) nil)
        (BLT:Arc ri (+ (/ pi 2.0) gi) (- (/ pi 2.0) gi) nil)
        (BLT:Line (polar '(0.0 0.0) (+ (/ pi 2.0) go) ro) (polar '(0.0 0.0) (+ (/ pi 2.0) gi) ri) nil)
        (BLT:Line (polar '(0.0 0.0) (- (/ pi 2.0) go) ro) (polar '(0.0 0.0) (- (/ pi 2.0) gi) ri) nil)
        (BLT:CrossCenter ro ro)
      )
      (progn
        (BLT:Circle ro nil)
        (BLT:Circle ri nil)
        (BLT:CrossCenter ro ro)
      )
    )
    (progn
      (BLT:Rect 0.0 (- ro) tk ro)
      (BLT:Hidden (list 0.0 ri) (list tk ri))
      (BLT:Hidden (list 0.0 (- ri)) (list tk (- ri)))
      (BLT:Center (list 0.0 0.0) (list tk 0.0))
    )
  )
)

;; ---- 중길이볼트(전산볼트) : dims (d P), 길이 L, 머리 없음 ----
;;   Front : 0~L 막대, 양 끝 45도 모따기(골지름까지), 골지름 가는 실선 전 길이 (나사 끝 굵은 선 없음 = 전체 나사)
;;   Top   : 끝면 - 바깥지름 원(굵은 선) + 골지름 3/4 호(가는 선, ISO 6410) + 십자 중심선
(defun BLT:DrawThreadRod (vt dims L / dia pch r r3 c ex)
  (setq dia (nth 0 dims) pch (nth 1 dims) r (/ dia 2.0)
        r3 (/ (- dia (* 1.22687 pch)) 2.0) c (- r r3) ex (max 2.0 (* 0.2 dia)))
  (if (= vt "T2")
    (progn
      (BLT:Circle r nil)
      (BLT:Arc r3 0.0 (* 1.5 pi) *BLT-THDCOLOR*)
      (BLT:CrossCenter (+ r ex) (+ r ex))
    )
    (progn
      (BLT:Poly
        (list (list 0.0 r3) (list c r) (list (- L c) r) (list L r3) (list L (- r3))
              (list (- L c) (- r)) (list c (- r)) (list 0.0 (- r3)))
        T
      )
      (BLT:Line (list 0.0 r3) (list L r3) *BLT-THDCOLOR*)
      (BLT:Line (list 0.0 (- r3)) (list L (- r3)) *BLT-THDCOLOR*)
      (BLT:Center (list (- ex) 0.0) (list (+ L ex) 0.0))
    )
  )
)

(defun BLT:DrawByType (stype vt dims L full)
  (setq *BLT-LS* (max 0.25 (/ (nth 0 dims) 10.0)))   ; 작은 볼트는 패턴도 촘촘하게
  (cond
    ((= stype "HB") (BLT:DrawHexBolt vt dims L full))
    ((= stype "WB") (BLT:DrawWrenchBolt vt dims L full))
    ((= stype "HN") (BLT:DrawHexNut vt dims))
    ((= stype "FW") (BLT:DrawWasher vt dims nil))
    ((= stype "SW") (BLT:DrawWasher vt dims T))
    ((= stype "TR") (BLT:DrawThreadRod vt dims L))
  )
)

;; ------------------------------------------------------------
;; 4. 블록 생성 및 삽입 (같은 이름이 있어도 항상 재정의)
;; ------------------------------------------------------------

(defun BLT:IsBolt (stype) (member stype (list "HB" "WB")))
;; 길이 L 을 받는 품목 (볼트 + 중길이볼트)
(defun BLT:HasLength (stype) (member stype (list "HB" "WB" "TR")))

;; 예) HBOLT-M10x40-PT-F / HBOLT-M10-T / HNUT-M10-S / FWSH-M10-T / TROD-M10x1000-F
(defun BLT:BuildBlockName (stype name vt L full)
  (strcat
    (cond ((= stype "HB") "HBOLT-") ((= stype "WB") "WBOLT-") ((= stype "HN") "HNUT-")
          ((= stype "FW") "FWSH-") ((= stype "TR") "TROD-") (T "SWSH-"))
    (vl-string-translate "/" "-" name)                  ; 블록 이름에 / 는 못 씀 (W3/8 -> W3-8)
    (if (and (= stype "TR") (/= vt "T2")) (strcat "x" (BLT:Num->Str L)) "")
    (if (and (BLT:IsBolt stype) (/= vt "T2"))
      (strcat "x" (BLT:Num->Str L) (if full "-FT" "-PT"))
      ""
    )
    (cond ((= vt "F") "-F") ((= vt "S2") "-S") (T "-T"))
  )
)

(defun BLT:MakeBlockAndInsert (blkname stype vt dims L full / pt scl rot)
  (if (tblsearch "BLOCK" blkname)
    (princ (strcat "\n[" blkname "] 기존 블록 정의를 현재 설정으로 갱신합니다."))
  )
  (entmake
    (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
          (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . ""))
  )
  (BLT:DrawByType stype vt dims L full)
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

(setq BLT:Tmp nil BLT:CurrentKeys nil BLT:CurType nil)

(defun BLT:GetDCLPath (fname)
  (cond ((findfile fname)) ((findfile (strcat *BLT-FOLDER* fname))))
)

(defun BLT:FindSelected (keys / k)
  (foreach ky keys
    (if (and (not k) (= (get_tile ky) "1")) (setq k ky))
  )
  k
)

;; (표시명 규격표 목록제목 필드태그 직접입력라벨)
(defun BLT:TypeInfo (stype)
  (cond
    ((= stype "HB")
     (list "3-1 HEX BOLT" *BLT-HEXBOLT* "HEX BOLT  KS B 1002 / ISO 4014"
           (list "d" "P" "s" "k")
           (list "Nominal dia. d :" "Pitch P :" "Across flats s :" "Head height k :" "" "")))
    ((= stype "HN")
     (list "3-2 HEX NUT" *BLT-HEXNUT* "HEX NUT  KS B 1012 / ISO 4032"
           (list "d" "P" "s" "m")
           (list "Nominal dia. d :" "Pitch P :" "Across flats s :" "Nut height m :" "" "")))
    ((= stype "WB")
     (list "3-3 WRENCH BOLT" *BLT-WRENCH* "WRENCH BOLT  KS B 1003 / ISO 4762"
           (list "d" "P" "dk" "k" "s" "t")
           (list "Nominal dia. d :" "Pitch P :" "Head dia. dk :" "Head height k :"
                 "Socket s :" "Socket depth t :")))
    ((= stype "FW")
     (list "3-4 FLAT WASHER" *BLT-FWASHER* "FLAT WASHER  KS B 1326 / ISO 7089"
           (list "ID" "OD" "h")
           (list "Inner dia. :" "Outer dia. :" "Thickness h :" "" "" "")))
    ((= stype "TR")
     (list "3-6 THREADED ROD (1 m)" *BLT-THDROD* "THREADED ROD  no head, full thread  M6-M36 (1 m), W3/8 W1/2 (1/2/3 m)"
           (list "d" "P")
           (list "Nominal dia. d :" "Pitch P :" "" "" "" "")))
    (T
     (list "3-5 SPRING WASHER" *BLT-SWASHER* "SPRING WASHER  KS B 1324 (No.2)"
           (list "ID" "OD" "t")
           (list "Inner dia. :" "Outer dia. :" "Thickness t :" "" "" "")))
  )
)

(defun BLT:RunChoiceDialog (dclid dlgname keys defKey caption / stat result)
  (setq BLT:CurrentKeys keys BLT:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (if caption (set_tile "selname" caption))
      (set_tile defKey "1")
      (action_tile "accept" "(setq BLT:Tmp (BLT:FindSelected BLT:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (BLT:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPBOLT] 대화상자 " dlgname " 를 열 수 없습니다 (DCL 확인)."))
  )
  result
)

;; 목록 표시 : "M10    d 10   P 1.5   s 16   k 6.4"
(defun BLT:RowLabel (row tags / s)
  (setq s (car row))
  (mapcar '(lambda (tg v) (setq s (strcat s "   " tg " " (BLT:Num->Str v)))) tags (cdr row))
  s
)

(defun BLT:RunListDialog (dclid tbl title tags / stat result)
  (setq BLT:Tmp nil)
  (if (new_dialog "blt_stdlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "sizelist")
      (foreach row tbl (add_list (BLT:RowLabel row tags)))
      (end_list)
      (set_tile "sizelist" "0")
      (action_tile "sizelist" "(if (= $reason 4) (progn (setq BLT:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq BLT:Tmp (get_tile \"sizelist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (nth (atoi (if (and BLT:Tmp (/= BLT:Tmp "")) BLT:Tmp "0")) tbl))
      )
    )
  )
  result
)

;; 직접입력 확인 : 사용하는 칸만 읽어 검증
(defun BLT:CustomAccept (/ n i v msg)
  (setq n (length (nth 3 (BLT:TypeInfo BLT:CurType))) i 1 v nil)
  (repeat n
    (setq v (cons (atof (get_tile (strcat "val" (itoa i)))) v) i (1+ i))
  )
  (setq v (reverse v))
  (setq msg
    (cond
      ((vl-some '(lambda (x) (<= x 0.0)) v) "All values must be greater than 0.")
      ((and (member BLT:CurType (list "HB" "HN" "WB" "TR")) (>= (nth 1 v) (/ (nth 0 v) 2.0)))
       "Pitch P is too large for diameter d.")
      ((and (member BLT:CurType (list "HB" "HN")) (<= (nth 2 v) (nth 0 v)))
       "Across flats s must be larger than d.")
      ((and (= BLT:CurType "WB") (<= (nth 2 v) (nth 0 v))) "Head dia. dk must be larger than d.")
      ((and (= BLT:CurType "WB") (>= (BLT:E (nth 4 v)) (nth 2 v))) "Socket s is too large for head dk.")
      ((and (= BLT:CurType "WB") (>= (nth 5 v) (nth 3 v))) "Socket depth t must be smaller than k.")
      ((and (member BLT:CurType (list "FW" "SW")) (<= (nth 1 v) (nth 0 v)))
       "Outer dia. must be larger than inner dia.")
    )
  )
  (if msg
    (set_tile "error" msg)
    (progn (setq BLT:Tmp v) (done_dialog 1))
  )
)

(defun BLT:RunCustomDialog (dclid / labels i stat result)
  (setq BLT:Tmp nil labels (nth 4 (BLT:TypeInfo BLT:CurType)))
  (if (new_dialog "blt_custom" dclid)
    (progn
      (setq i 1)
      (foreach lb labels
        (set_tile (strcat "lbl" (itoa i)) lb)
        (if (= lb "") (mode_tile (strcat "val" (itoa i)) 1))
        (setq i (1+ i))
      )
      (action_tile "accept" "(BLT:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result BLT:Tmp))
    )
  )
  result
)

;; 도면형태 창 활성/비활성
;;   Side : 육각 품목(육각볼트/너트)만
;;   길이 : 볼트류·중길이볼트이고 Top 이 아닐 때만 / 나사형태 : 볼트류(머리 있는 것)만
(defun BLT:UpdateViewMode (/ vt on)
  (setq vt (BLT:FindSelected (list "F" "S2" "T2")))
  (mode_tile "length" (if (and (BLT:HasLength BLT:CurType) (/= vt "T2")) 0 1))
  (setq on (if (and (BLT:IsBolt BLT:CurType) (/= vt "T2")) 0 1))
  (mode_tile "FT" on)
  (mode_tile "PT" on)
)

;; ---- 뷰 미리보기 : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; 최종 블록 작도 인자 (stype vt dims L full) = 흐름(블록 생성)과 미리보기가 같이 쓰는 함수
;;   볼트류이고 Top 이 아니면 길이 L 과 전체나사 판정, 아니면 L·full 없음
(defun BLT:DrawArgs (stype vt dims L fullReq)
  (cond
    ((= vt "T2") (list stype vt dims nil nil))
    ((= stype "TR") (list stype vt dims L T))            ; 중길이볼트 = 늘 전체 나사
    ((BLT:IsBolt stype) (list stype vt dims L (BLT:IsFull stype (nth 0 dims) (nth 1 dims) L fullReq)))
    (T (list stype vt dims nil nil))
  )
)
(defun BLT:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *BLT-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 미리보기 아래 안내 한 줄 : 뷰 라벨은 볼트 기준 문구라 와셔·렌치볼트에는 맞지 않아서, 지금 품목·뷰의 실제 모양을 적음
(defun BLT:PvNote (stype vt / tbl)
  (setq tbl
    (cond
      ((= stype "HB") '(("F" . "Front: hex bolt, 3 flats of the head seen") ("S2" . "Side: turned 30 deg, 2 flats of the head")
                        ("T2" . "Top: head seen along the axis (hexagon)")))
      ((= stype "HN") '(("F" . "Front: hex nut, 3 flats seen") ("S2" . "Side: turned 30 deg, 2 flats seen")
                        ("T2" . "Top: along the axis (hexagon + thread)")))
      ((= stype "WB") '(("F" . "Front: socket head bolt, side (round head)") ("T2" . "Top: round head with the hex socket")))
      ((= stype "FW") '(("F" . "Front: flat washer seen edge-on (thickness)") ("T2" . "Top: washer face (inner + outer circle)")))
      ((= stype "SW") '(("F" . "Front: spring washer seen edge-on") ("T2" . "Top: washer face (ring with the split)")))
      ((= stype "TR") '(("F" . "Front: threaded rod, no head, full thread (stock 1 m)") ("T2" . "Top: rod end (outer + 3/4 root circle)")))
    )
  )
  (cond ((cdr (assoc vt tbl))) (""))
)
;; 지금 선택(뷰 라디오, 나사형태, 길이)으로 "preview" 타일을 다시 그림. 볼트 길이가 0 이하면 빈 그림
(defun BLT:Preview (/ vt args why)
  (setq vt (BLT:FindSelected (list "F" "S2" "T2")))
  (vl-catch-all-apply 'set_tile (list "pvnote" (BLT:PvNote BLT:CurType vt)))
  (if (BLT:PvReady)
    (progn
      (setq args (if vt (BLT:DrawArgs BLT:CurType vt BLT:CurDims (atof (get_tile "length")) (= (get_tile "FT") "1"))))
      ;; 빈 그림 이유 : 길이가 0 이하(잘못된 입력), 그림이 너무 큼 (*SPV-MAXLEN*) -> 오류 칸에 보임, 정상이면 지움
      (setq why (cond ((not args) nil)
                      ((and (nth 3 args) (<= (nth 3 args) 0.0)) *SPV-MSG-LEN*)
                      ((SPV:TooLong (SPV:Extent args)) *SPV-MSG-LONG*)))
      (if (and args (not why))
        (SPV:Show "preview" 'BLT:DrawByType args)
        (SPV:Show "preview" nil nil)
      )
      (vl-catch-all-apply 'set_tile (list "error" (if why why "")))
    )
  )
)

(defun BLT:ViewAccept (/ vt L)
  (setq vt (BLT:FindSelected (list "F" "S2" "T2")) L (atof (get_tile "length")))
  (if (and (BLT:HasLength BLT:CurType) (/= vt "T2") (<= L 0.0))
    (set_tile "error" "Length L must be greater than 0.")
    (progn (setq BLT:Tmp (list vt L (= (get_tile "FT") "1"))) (done_dialog 1))
  )
)

(defun BLT:RunViewTypeDialog (dclid caption / stat result)
  (setq BLT:Tmp nil)
  (if (new_dialog "blt_viewtype" dclid)
    (progn
      (set_tile "selname2" caption)
      (set_tile "F" "1")
      (set_tile "PT" "1")
      (set_tile "length" (if (= BLT:CurType "TR") "1000" "30"))   ; 중길이볼트는 1 m 제품
      (if (member BLT:CurType (list "WB" "FW" "SW" "TR")) (mode_tile "S2" 1))
      (BLT:UpdateViewMode)
      (action_tile "F"  "(BLT:UpdateViewMode)(BLT:Preview)")
      (action_tile "S2" "(BLT:UpdateViewMode)(BLT:Preview)")
      (action_tile "T2" "(BLT:UpdateViewMode)(BLT:Preview)")
      (action_tile "PT" "(BLT:Preview)")
      (action_tile "FT" "(BLT:Preview)")
      (action_tile "length" "(BLT:Preview)")
      (action_tile "accept" "(BLT:ViewAccept)")
      (BLT:Preview)
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (and (= stat 1) BLT:Tmp (car BLT:Tmp)) (setq result BLT:Tmp))
    )
  )
  result
)

;; ------------------------------------------------------------
;; 6. 메인 흐름
;; ------------------------------------------------------------

(defun BLT:RunDialogFlow (dclfile / dclid go stype info imode row name dims vt L full blk args)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0)
    (progn (princ (strcat "\n[SPBOLT] DCL 로드 실패: " dclfile)) (setq go nil dclid nil))
  )
  ;; 1) 품목
  (if go
    (progn
      (setq stype (BLT:RunChoiceDialog dclid "blt_cat" (list "HB" "HN" "WB" "FW" "SW" "TR") "HB" nil))
      (if stype (setq BLT:CurType stype info (BLT:TypeInfo stype)) (setq go nil))
    )
  )
  ;; 2) 입력방식
  (if go
    (progn
      (setq imode (BLT:RunChoiceDialog dclid "blt_inputmode" (list "S" "D") "S" (car info)))
      (if (not imode) (setq go nil))
    )
  )
  ;; 3) 규격 / 치수
  (if go
    (progn
      (if (= imode "S")
        (if (setq row (BLT:RunListDialog dclid (nth 1 info) (nth 2 info) (nth 3 info)))
          (setq name (car row) dims (cdr row))
        )
        (if (setq dims (BLT:RunCustomDialog dclid))
          (progn
            (setq name "C")
            (foreach v dims
              (setq name (strcat name (if (= name "C") "" "-") (BLT:Num->Str v)))
            )
          )
        )
      )
      (if (not dims) (setq go nil))
    )
  )
  ;; 4) 도면형태 + 길이 + 나사형태 (마지막)
  (if go
    (progn
      (setq BLT:CurDims dims)       ; 미리보기용
      (setq vt (BLT:RunViewTypeDialog dclid (strcat (car info) "   [" name "]")))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  ;; 5) 블록 생성/삽입
  (if go
    (progn
      (setq args (BLT:DrawArgs stype (car vt) dims (cadr vt) (caddr vt)) L (nth 3 args) full (nth 4 args))
      (if (and full (BLT:IsBolt stype) (not (caddr vt)))
        (princ "\n[SPBOLT] 길이가 짧아 나사부가 머리 밑까지 오므로 전체나사로 작도합니다.")
      )
      (setq blk (BLT:BuildBlockName stype name (car vt) L full))
      (BLT:MakeBlockAndInsert blk stype (car vt) dims L full)
    )
    (princ "\n[SPBOLT] 종료되었습니다.")
  )
)

;; ------------------------------------------------------------
;; 7. 오류 처리 / 명령 진입점
;; ------------------------------------------------------------

(defun BLT:Restore ()
  (if BLT:OldCmdEcho (setvar "CMDECHO" BLT:OldCmdEcho))
  (setq *error* BLT:OldError)
)

(defun BLT:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPBOLT 오류] " msg))
  )
  (BLT:Restore)
  (princ)
)

(defun C:SPBOLT (/ dclfile)
  (setq BLT:OldError *error* *error* BLT:Error)
  (setq BLT:OldCmdEcho (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (vl-catch-all-apply 'BLT:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v1.3)
  (if (setq dclfile (BLT:GetDCLPath "SPBolt.dcl"))
    (BLT:RunDialogFlow dclfile)
    (princ "\n[SPBOLT] SPBolt.dcl 을 찾지 못했습니다. SPBolt.lsp 와 같은 폴더(지원 경로)에 두세요.")
  )
  (BLT:Restore)
  (princ)
)

(princ "\nSPBolt.lsp v1.5 로드 완료 - 명령어: SPBOLT (볼트/너트/와셔/중길이볼트, View Type 미리보기)")
(princ)
