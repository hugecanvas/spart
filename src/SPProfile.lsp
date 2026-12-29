;;; ============================================================
;;; SPProfile.lsp  v1.7 - 형강류(ANGLE / CHANNEL / H-BEAM / I-BEAM) 표준부품 블록 생성기
;;;   v1.5 (2026-11-15) View Type 대화상자 미리보기 (SPPreview.lsp)
;;;   v1.6 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   v1.7 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*STL-LTS*)
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPPROFILE
;;; 파일   : SPProfile.lsp + SPProfile.dcl  (같은 폴더, APPLOAD 로 lsp 만 로드)
;;; 이름규칙: 함수 STL:xxx / 전역변수 *STL-xxx* / DCL 대화상자 stl_xxx
;;;           (SPPipe.lsp 의 PIPE: 와 완전히 독립 -> 로드 순서 무관)
;;;
;;; 작도 단순화 : 필렛(r1, r2) 생략, I형강/채널의 플랜지 테이퍼는 평행 플랜지로 표현
;;; 목록의 kg/m 은 필렛 제외 단면적 x 7.85 로 계산한 근사값 (규격표 단위중량보다 약간 작음)
;;;
;;; 주의: 규격 데이터는 KS D 3502 대표 규격을 정리한 참고값입니다.
;;;       발주/구조계산 등 정확도가 중요한 용도는 최신 표준 원문과 대조하세요.
;;;
;;; ※ AutoLISP 변수는 대소문자 구분이 없음 (H 와 h 는 같은 변수, t 는 예약어 T)
;;;    -> 치수 변수는 H B t1 t2 tk, 반치수는 h2 b2 w2 로 이름을 분리함
;;; ============================================================

(vl-load-com)

(setq *STL-FOLDER*   "D:\\설계자료\\LISP\\")  ; DCL 검색 보조 경로
(setq *STL-BLKLAYER* "0")    ; 블록 내부 도형 레이어
(setq *STL-CTRCOLOR* 1)       ; 중심선 색상 (1=적색) - 바꾸려면 이 값만 수정
(setq *STL-LS*       1.0)    ; 은선/중심선 패턴 배율 (작도 시 자동 설정)

;; ------------------------------------------------------------
;; 1. 표준 규격 데이터 (KS D 3502)  - 숫자만 저장, 이름은 자동 생성
;; ------------------------------------------------------------

;; H형강 : (H B t1 t2)
(setq *STL-HBEAM*
 '(
   (100 50 5 7)     (100 100 6 8)    (125 60 6 8)     (125 125 6.5 9)
   (148 100 6 9)    (150 75 5 7)     (150 150 7 10)   (175 90 5 8)
   (175 175 7.5 11) (194 150 6 9)    (198 99 4.5 7)   (200 100 5.5 8)
   (200 200 8 12)   (244 175 7 11)   (248 124 5 8)    (250 125 6 9)
   (250 250 9 14)   (294 200 8 12)   (298 149 5.5 8)  (300 150 6.5 9)
   (300 300 10 15)  (340 250 9 14)   (346 174 6 9)    (350 175 7 11)
   (350 350 12 19)  (390 300 10 16)  (396 199 7 11)   (400 200 8 13)
   (400 400 13 21)  (440 300 11 18)  (446 199 8 12)   (450 200 9 14)
   (482 300 11 15)  (488 300 11 18)  (496 199 9 14)   (500 200 10 16)
   (582 300 12 17)  (588 300 12 20)  (596 199 10 15)  (600 200 11 17)
   (700 300 13 24)  (800 300 14 26)  (900 300 16 28)
  )
)

;; I형강 : (H B t1 t2)
(setq *STL-IBEAM*
 '(
   (100 75 5 8)       (125 75 5.5 9.5)   (150 75 5.5 9.5)   (150 125 8.5 14)
   (180 100 6 10)     (200 100 7 10)     (200 150 9 16)     (250 125 7.5 12.5)
   (250 125 10 19)    (300 150 8 13)     (300 150 10 18.5)  (300 150 11.5 22)
   (350 150 9 15)     (350 150 12 24)    (400 150 10 18)    (400 150 12.5 25)
   (450 175 11 20)    (450 175 13 26)    (600 190 13 25)    (600 190 16 35)
  )
)

;; ㄷ형강(채널) : (H B t1 t2)
(setq *STL-CHANNEL*
 '(
   (75 40 5 7)        (100 50 5 7.5)     (125 65 6 8)       (150 75 6.5 10)
   (150 75 9 12.5)    (180 75 7 10.5)    (200 70 7 10)      (200 80 7.5 11)
   (200 90 8 13.5)    (250 90 9 13)      (250 90 11 14.5)   (300 90 9 13)
   (300 90 10 15.5)   (300 90 12 16)     (380 100 10.5 16)  (380 100 13 16.5)
   (380 100 13 20)
  )
)

;; ㄱ형강(앵글) : (A B t)   A = 세로 변(긴 변), B = 가로 변  / 등변 + 부등변
(setq *STL-ANGLE*
 '(
   (25 25 3)    (30 30 3)    (40 40 3)    (40 40 5)    (45 45 4)    (45 45 5)
   (50 50 4)    (50 50 5)    (50 50 6)    (60 60 4)    (60 60 5)    (65 65 5)
   (65 65 6)    (65 65 8)    (70 70 6)    (75 75 6)    (75 75 9)    (75 75 12)
   (80 80 6)    (90 90 6)    (90 90 7)    (90 90 10)   (90 90 13)   (100 100 7)
   (100 100 10) (100 100 13) (120 120 8)  (130 130 9)  (130 130 12) (130 130 15)
   (150 150 12) (150 150 15) (150 150 19) (175 175 12) (175 175 15) (200 200 15)
   (200 200 20) (200 200 25) (250 250 25) (250 250 35)
   (90 75 9)    (100 75 7)   (100 75 10)  (125 75 7)   (125 75 10)  (125 75 13)
   (125 90 10)  (125 90 13)  (150 90 9)   (150 90 12)  (150 100 9)  (150 100 12)
   (150 100 15)
  )
)

;; 각형강관(STKR, 정사각+직사각) : (A B t)   A = 세로(높이), B = 가로(폭)
;; KS D 3568-91 / JIS G 3466-1988 - 사용자 제공 카탈로그 이미지 기준 (정사각 53종 + 직사각 59종)
(setq *STL-SQTUBE*
 '(
    (40 40 1.6)   (40 40 2.3)   (50 50 1.6)   (50 50 2.3)   (50 50 3.2)   (60 60 1.6)
    (60 60 2.3)   (60 60 3.2)   (75 75 1.6)   (75 75 2.3)   (75 75 3.2)   (75 75 4.5)
    (80 80 2.3)   (80 80 3.2)   (80 80 4.5)   (90 90 2.3)   (90 90 3.2)   (100 100 2.3)
    (100 100 3.2) (100 100 4)   (100 100 4.5) (100 100 6)   (100 100 9)   (100 100 12)
    (125 125 3.2) (125 125 4.5) (125 125 5)   (125 125 6)   (125 125 9)   (125 125 12)
    (150 150 4.5) (150 150 5)   (150 150 6)   (150 150 9)   (175 175 4.5) (175 175 5)
    (175 175 6)   (200 200 4.5) (200 200 6)   (200 200 8)   (200 200 9)   (200 200 12)
    (250 250 5)   (250 250 6)   (250 250 8)   (250 250 9)   (250 250 12)  (300 300 4.5)
    (300 300 6)   (300 300 9)   (300 300 12)  (350 350 9)   (350 350 12)  (50 20 1.6)
    (50 20 2.3)   (50 30 1.6)   (50 30 2.3)   (60 30 1.6)   (60 30 2.3)   (60 30 3.2)
    (75 20 1.6)   (75 20 2.3)   (75 45 1.6)   (75 45 2.3)   (75 45 3.2)   (80 40 1.6)
    (80 40 2.3)   (80 40 3.2)   (90 45 2.3)   (90 45 3.2)   (100 20 1.6)  (100 20 2.3)
    (100 40 1.6)  (100 40 2.3)  (100 40 4.2)  (100 50 1.6)  (100 50 2.3)  (100 50 3.2)
    (100 50 4.5)  (125 40 1.6)  (125 40 2.3)  (125 75 2.3)  (125 75 3.2)  (125 75 4)
    (125 75 4.5)  (125 75 6)    (150 75 3.2)  (150 80 4.5)  (150 80 5)    (150 80 6)
    (150 100 3.2) (150 100 4.5) (150 100 6)   (150 100 9)   (200 100 4.5) (200 100 6)
    (200 100 9)   (200 150 4.5) (200 150 6)   (200 150 9)   (250 150 6)   (250 150 9)
    (250 150 12)  (300 200 6)   (300 200 9)   (300 200 12)  (350 150 6)   (350 150 9)
    (350 150 12)  (400 200 6)   (400 200 9)   (400 200 12)
  )
)

;; ------------------------------------------------------------
;; 2. 공통 유틸리티
;; ------------------------------------------------------------

(defun STL:Num->Str (v / s)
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

;; (200 200 8 12) -> "200x200x8x12"
(defun STL:DimName (d / s)
  (setq s (STL:Num->Str (car d)))
  (foreach v (cdr d) (setq s (strcat s "x" (STL:Num->Str v))))
  s
)

;; 단위중량 근사 (kg/m, 필렛 제외)
(defun STL:KgPerM (stype d / tk)
  (* 0.00785
     (cond
       ((= stype "AN")
        (* (nth 2 d) (- (+ (nth 0 d) (nth 1 d)) (nth 2 d))))
       ;; 각관 : 코너 R(바깥 2t, 안쪽 t) 반영 - 카탈로그 단위중량과 2% 이내 일치(전 규격 검증)
       ((= stype "SQ")
        (setq tk (nth 2 d))
        (- (* tk (- (* 2.0 (+ (nth 0 d) (nth 1 d))) (* 4.0 tk)))
           (* (- 4.0 pi) 3.0 tk tk)))
       (T
        (+ (* 2.0 (nth 1 d) (nth 3 d)) (* (- (nth 0 d) (* 2.0 (nth 3 d))) (nth 2 d))))
     )
  )
)

(defun STL:Line (p1 p2 color)
  (entmake
    (append
      (list '(0 . "LINE") (cons 8 *STL-BLKLAYER*)
            (cons 10 (list (car p1) (cadr p1) 0.0))
            (cons 11 (list (car p2) (cadr p2) 0.0)))
      (if color (list (cons 62 color)))
    )
  )
)

(defun STL:Poly (ptlist / dxf)
  (setq dxf
    (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *STL-BLKLAYER*)
          '(100 . "AcDbPolyline") (cons 90 (length ptlist)) '(70 . 1))
  )
  (foreach p ptlist
    (setq dxf (append dxf (list (cons 10 (list (car p) (cadr p))))))
  )
  (entmake dxf)
)

;; 두 점을 대각 모서리로 하는 닫힌 사각형
(defun STL:Rect (x1 y1 x2 y2)
  (STL:Poly (list (list x1 y1) (list x2 y1) (list x2 y2) (list x1 y2)))
)

;; 모서리가 둥근 닫힌 사각형(코너 반지름 r) : 직선 4 + 1/4 원호 4 (LWPOLYLINE bulge)
(defun STL:RRect (x1 y1 x2 y2 r / b dxf p)
  (if (< r 0.01)
    (STL:Rect x1 y1 x2 y2)
    (progn
      (setq b (/ (sin (/ pi 8.0)) (cos (/ pi 8.0))))
      (setq dxf
        (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *STL-BLKLAYER*)
              '(100 . "AcDbPolyline") '(90 . 8) '(70 . 1)))
      (foreach p
        (list
          (list (+ x1 r) y1 0.0)  (list (- x2 r) y1 b)
          (list x2 (+ y1 r) 0.0)  (list x2 (- y2 r) b)
          (list (- x2 r) y2 0.0)  (list (+ x1 r) y2 b)
          (list x1 (- y2 r) 0.0)  (list x1 (+ y1 r) b))
        (setq dxf (append dxf (list (cons 10 (list (car p) (cadr p))) (cons 42 (caddr p)))))
      )
      (entmake dxf)
    )
  )
)

;; 선종류 패턴 (SPPipe 와 같은 방식)
(defun STL:PatternRanges (len pat s0 / res s i n d a1 a2)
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

(defun STL:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (STL:PatternRanges (distance p1 p2) pat s0)
    (STL:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color)
  )
)

;; 은선(노랑 2)
(defun STL:HiddenPat (p1 p2)
  (STL:PatLine p1 p2 (list (* 4.0 *STL-LS*) (* 2.0 *STL-LS*)) 0.0 2)
)

;; 중심선(적색 1, *STL-CTRCOLOR*) : 가운데서 양쪽으로, 짧은 대시가 중앙에 오도록
(defun STL:CenterPat (p1 p2 / m pat s0)
  (setq m   (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *STL-LS*)) (list 12.0 2.0 3.0 2.0))
        s0  (* -15.5 *STL-LS*))
  (STL:PatLine m p1 pat s0 *STL-CTRCOLOR*)
  (STL:PatLine m p2 pat s0 *STL-CTRCOLOR*)
)
;; ---- 은선·중심선 한 줄 작도 (v1.6) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *STL-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *STL-LTS* 0.2)   ; v1.7 : 0.03 -> 0.2
(setq *STL-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *STL-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun STL:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *STL-CTRLAYER* 1 "CENTER") (list *STL-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun STL:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *STL-LTS*)))) T))
)
(defun STL:LtLine (p1 p2 lt lay)
  (STL:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun STL:Hidden (p1 p2)
  (if (not (STL:LtLine p1 p2 "HIDDEN" *STL-HIDLAYER*)) (STL:HiddenPat p1 p2))
)
(defun STL:Center (p1 p2)
  (if (not (STL:LtLine p1 p2 "CENTER" *STL-CTRLAYER*)) (STL:CenterPat p1 p2))
)

;; ------------------------------------------------------------
;; 3. 작도 함수
;;   Section : 단면 형상
;;   Front   : 입면 (웨브 면에 수직으로 본 모습, 높이 방향 = H 또는 A), 길이 L
;;   Top     : 평면 (위에서 본 모습, 폭 방향 = B), 길이 L
;;   Front/Top 기준점 = 좌측 끝 (H/I/채널 Front 는 높이 중심, 앵글·채널 Top 은 앞쪽 모서리)
;;
;;   투상 기준 (3각법, 사용자 도면 기준) : 단면(좌측면) - 입면(정면) - 평면(정면 위)
;;     단면의 +X 쪽 = 보는 사람 쪽(앞)  ->  평면에서는 아래쪽 모서리(Y0)가 앞
;;     따라서 단면 X=0 에 있는 앵글 세로 변 / 채널 웨브는 평면의 위쪽(Y=B)에 표시
;; ------------------------------------------------------------

;; ---- H형강 / I형강 (대칭) : 단면 기준점 = 도심 ----
(defun STL:SecHI (H B t1 t2 / h2 b2 w2)
  (setq h2 (/ H 2.0) b2 (/ B 2.0) w2 (/ t1 2.0))
  (STL:Poly
    (list
      (list (- b2) (- h2)) (list b2 (- h2)) (list b2 (- t2 h2)) (list w2 (- t2 h2))
      (list w2 (- h2 t2)) (list b2 (- h2 t2)) (list b2 h2) (list (- b2) h2)
      (list (- b2) (- h2 t2)) (list (- w2) (- h2 t2)) (list (- w2) (- t2 h2))
      (list (- b2) (- t2 h2))
    )
  )
  (STL:Center (list (- b2) 0.0) (list b2 0.0))
  (STL:Center (list 0.0 (- h2)) (list 0.0 h2))
)

;; 입면 : 외곽 + 플랜지 안쪽면(보이는 선) + 축 중심선
(defun STL:FrontHI (H t2 L / h2)
  (setq h2 (/ H 2.0))
  (STL:Rect 0.0 (- h2) L h2)
  (STL:Line (list 0.0 (- h2 t2)) (list L (- h2 t2)) nil)
  (STL:Line (list 0.0 (- t2 h2)) (list L (- t2 h2)) nil)
  (STL:Center (list 0.0 0.0) (list L 0.0))
)

;; 평면 : 플랜지 폭 외곽 + 웨브(윗 플랜지에 가려짐 -> 은선) + 축 중심선
(defun STL:TopHI (B t1 L / b2 w2)
  (setq b2 (/ B 2.0) w2 (/ t1 2.0))
  (STL:Rect 0.0 (- b2) L b2)
  (STL:Hidden (list 0.0 w2) (list L w2))
  (STL:Hidden (list 0.0 (- w2)) (list L (- w2)))
  (STL:Center (list 0.0 0.0) (list L 0.0))
)

;; ---- ㄷ형강(채널) : 단면 기준점 = 웨브 등면, 높이 중심 / 플랜지는 +X 방향 ----
(defun STL:SecCH (H B t1 t2 / h2)
  (setq h2 (/ H 2.0))
  (STL:Poly
    (list
      (list 0.0 (- h2)) (list B (- h2)) (list B (- t2 h2)) (list t1 (- t2 h2))
      (list t1 (- h2 t2)) (list B (- h2 t2)) (list B h2) (list 0.0 h2)
    )
  )
  (STL:Center (list 0.0 0.0) (list B 0.0))
)

;; 채널 입면 : 플랜지 끝 쪽에서 본 모습 (플랜지 안쪽면 보임) -> H형강 입면과 동일
;; 채널 평면 : Y0 = 플랜지 끝(앞), Y=B = 웨브 등면(뒤)
;;             웨브 안쪽면(Y = B - t1)은 윗 플랜지에 가려짐 -> 은선
(defun STL:TopCH (B t1 L)
  (STL:Rect 0.0 0.0 L B)
  (STL:Hidden (list 0.0 (- B t1)) (list L (- B t1)))
)

;; ---- ㄱ형강(앵글) : 단면 기준점 = 힐(바깥 모서리), 세로 변 A = +Y, 가로 변 B = +X ----
(defun STL:SecAN (A B tk)
  (STL:Poly
    (list (list 0.0 0.0) (list B 0.0) (list B tk) (list tk tk) (list tk A) (list 0.0 A))
  )
)

;; 앵글 입면 : 가로 변 끝(앞)에서 세로 변 쪽을 본 모습, 높이 A
;;             가로 변 윗면 모서리 = 아래쪽 Y = t 에 실선
(defun STL:FrontAN (A tk L)
  (STL:Rect 0.0 0.0 L A)
  (STL:Line (list 0.0 tk) (list L tk) nil)
)

;; 앵글 평면 : 위에서 본 모습, 폭 B, Y0 = 가로 변 끝(앞), Y=B = 세로 변 등면(뒤)
;;             세로 변 두께 경계 = 위쪽 Y = B - t 에 실선
;; (v1 은 입면과 같은 함수를 써서 평면에도 선이 아래쪽에 그려져 두 형상이 같아 보였음)
(defun STL:TopAN (B tk L)
  (STL:Rect 0.0 0.0 L B)
  (STL:Line (list 0.0 (- B tk)) (list L (- B tk)) nil)
)

;; ---- 각형강관(STKR) : 단면 기준점 = 도심, A = 세로(Y), B = 가로(X) ----
;; 코너 반지름 : 바깥 R = 2t, 안쪽 R = t  (카탈로그 단위중량과 역산해 검증한 값)
(defun STL:SecSQ (A B tk / a2 b2 ro ri)
  (setq a2 (/ A 2.0) b2 (/ B 2.0) ro (* 2.0 tk) ri tk)
  (STL:RRect (- b2) (- a2) b2 a2 ro)
  (STL:RRect (- tk b2) (- tk a2) (- b2 tk) (- a2 tk) ri)
  (STL:Center (list (- b2) 0.0) (list b2 0.0))
  (STL:Center (list 0.0 (- a2)) (list 0.0 a2))
)

;; 각관 입면(높이 A) / 평면(폭 W=B) : 외곽 + 내면 은선(속이 빈 관) + 축 중심선
;; 코너 R 의 접선(모서리선)은 실선으로 표시 (ro = 2t)
(defun STL:FrontSQ (W tk L / w2 ro)
  (setq w2 (/ W 2.0) ro (* 2.0 tk))
  (STL:Rect 0.0 (- w2) L w2)
  (STL:Line (list 0.0 (- ro w2)) (list L (- ro w2)) nil)
  (STL:Line (list 0.0 (- w2 ro)) (list L (- w2 ro)) nil)
  (STL:Hidden (list 0.0 (- tk w2)) (list L (- tk w2)))
  (STL:Hidden (list 0.0 (- w2 tk)) (list L (- w2 tk)))
  (STL:Center (list 0.0 0.0) (list L 0.0))
)

;; dims : H/I/채널 (H B t1 t2) , 앵글·각관 (A B t)
(defun STL:DrawByType (stype vtype dims L / d1 d2 d3 d4)
  (setq d1 (nth 0 dims) d2 (nth 1 dims) d3 (nth 2 dims) d4 (nth 3 dims))
  (setq *STL-LS* (max 1.0 (/ (max d1 d2) 100.0)))
  (cond
    ((member stype (list "HB" "IB"))
     (cond ((= vtype "S2") (STL:SecHI d1 d2 d3 d4))
           ((= vtype "T2") (STL:TopHI d2 d3 L))
           (T (STL:FrontHI d1 d4 L))))
    ((= stype "CH")
     (cond ((= vtype "S2") (STL:SecCH d1 d2 d3 d4))
           ((= vtype "T2") (STL:TopCH d2 d3 L))
           (T (STL:FrontHI d1 d4 L))))
    ((= stype "AN")
     (cond ((= vtype "S2") (STL:SecAN d1 d2 d3))
           ((= vtype "T2") (STL:TopAN d2 d3 L))
           (T (STL:FrontAN d1 d3 L))))
    ((= stype "SQ")
     (cond ((= vtype "S2") (STL:SecSQ d1 d2 d3))
           ((= vtype "T2") (STL:FrontSQ d2 d3 L))
           (T (STL:FrontSQ d1 d3 L))))
  )
)

;; ------------------------------------------------------------
;; 4. 블록 생성 및 삽입
;; ------------------------------------------------------------

(defun STL:BuildBlockName (stype dims vtype L)
  (strcat
    (cond ((= stype "HB") "H-") ((= stype "IB") "I-") ((= stype "CH") "C-") ((= stype "SQ") "SQ-") (T "L-"))
    (STL:DimName dims)
    (cond ((= vtype "S2") "-S")
          (T (strcat (if (= vtype "F") "-F" "-T") "-L" (STL:Num->Str L))))
  )
)

(defun STL:MakeBlockAndInsert (blkname stype vtype dims L / pt scl rot)
  ;; 같은 이름이 있어도 항상 현재 코드로 다시 정의 -> 색상·형상 수정이 기존 블록에도 반영
  (if (tblsearch "BLOCK" blkname)
    (princ (strcat "\n[" blkname "] 기존 블록 정의를 현재 설정으로 갱신합니다."))
  )
  (entmake
    (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
          (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . ""))
  )
  (STL:DrawByType stype vtype dims L)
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

(setq STL:Tmp nil STL:CurrentKeys nil STL:CurType nil)

(defun STL:GetDCLPath (fname)
  (cond ((findfile fname)) ((findfile (strcat *STL-FOLDER* fname))))
)

(defun STL:FindSelected (keys / k)
  (foreach ky keys
    (if (and (not k) (= (get_tile ky) "1")) (setq k ky))
  )
  k
)

(defun STL:TypeName (stype)
  (cond
    ((= stype "AN") "2-1 ANGLE")
    ((= stype "CH") "2-2 CHANNEL")
    ((= stype "HB") "2-3 H-BEAM")
    ((= stype "IB") "2-4 I-BEAM")
    ((= stype "SQ") "2-5 SQUARE/RECT TUBE (STKR)")
    (T stype)
  )
)

;; (규격표 목록제목)
(defun STL:TypeInfo (stype)
  (cond
    ((= stype "AN") (list *STL-ANGLE*   "ANGLE  KS D 3502   A x B x t"))
    ((= stype "CH") (list *STL-CHANNEL* "CHANNEL  KS D 3502   H x B x t1 x t2"))
    ((= stype "SQ") (list *STL-SQTUBE*  "STKR Square/Rect Tube  KS D 3568   A x B x t"))
    ((= stype "HB") (list *STL-HBEAM*   "H-BEAM  KS D 3502   H x B x t1 x t2"))
    (T              (list *STL-IBEAM*   "I-BEAM  KS D 3502   H x B x t1 x t2"))
  )
)

(defun STL:RunChoiceDialog (dclid dlgname keys defKey caption / stat result)
  (setq STL:CurrentKeys keys STL:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (if caption (set_tile "selname" caption))
      (set_tile defKey "1")
      (action_tile "accept" "(setq STL:Tmp (STL:FindSelected STL:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (STL:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPPROFILE] 대화상자 " dlgname " 를 열 수 없습니다 (DCL 확인)."))
  )
  result
)

(defun STL:RunListDialog (dclid tbl title / stat result)
  (setq STL:Tmp nil)
  (if (new_dialog "stl_stdlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "sizelist")
      (foreach d tbl
        (add_list (strcat (STL:DimName d) "      ~" (rtos (STL:KgPerM STL:CurType d) 2 1) " kg/m"))
      )
      (end_list)
      (set_tile "sizelist" "0")
      (action_tile "sizelist" "(if (= $reason 4) (progn (setq STL:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq STL:Tmp (get_tile \"sizelist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (nth (atoi (if (and STL:Tmp (/= STL:Tmp "")) STL:Tmp "0")) tbl))
      )
    )
  )
  result
)

;; 직접입력 확인 : 값 검증 (문제 있으면 창 유지 + 오류 표시)
(defun STL:CustomAccept (/ v1 v2 v3 v4 msg)
  (setq v1 (atof (get_tile "val1")) v2 (atof (get_tile "val2"))
        v3 (atof (get_tile "val3")) v4 (atof (get_tile "val4")))
  (setq msg
    (cond
      ((or (<= v1 0.0) (<= v2 0.0) (<= v3 0.0)) "All values must be greater than 0.")
      ((= STL:CurType "AN")
       (if (or (>= v3 v1) (>= v3 v2)) "Thickness t must be smaller than both legs."))
      ((= STL:CurType "SQ")
       (if (>= (* 2.0 v3) (min v1 v2)) "Thickness t must be less than half of the shorter side."))
      ((<= v4 0.0) "Flange t2 must be greater than 0.")
      ((>= (* 2.0 v4) v1) "2 x t2 must be smaller than H.")
      ((>= v3 v2) "Web t1 must be smaller than B.")
    )
  )
  (if msg
    (set_tile "error" msg)
    (progn
      (setq STL:Tmp (if (member STL:CurType (list "AN" "SQ")) (list v1 v2 v3) (list v1 v2 v3 v4)))
      (done_dialog 1)
    )
  )
)

(defun STL:RunCustomDialog (dclid stype / labels stat result)
  (setq STL:Tmp nil)
  (setq labels
    (cond
      ((= stype "AN") (list "Leg A (vertical) :" "Leg B (horizontal) :" "Thickness t :" ""))
      ((= stype "SQ") (list "Height A :" "Width B :" "Thickness t :" ""))
      (T (list "Height H :" "Width B :" "Web t1 :" "Flange t2 :"))
    )
  )
  (if (new_dialog "stl_custom" dclid)
    (progn
      (set_tile "lbl1" (nth 0 labels)) (set_tile "lbl2" (nth 1 labels))
      (set_tile "lbl3" (nth 2 labels)) (set_tile "lbl4" (nth 3 labels))
      (if (member stype (list "AN" "SQ")) (mode_tile "val4" 1))
      (action_tile "accept" "(STL:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result STL:Tmp))
    )
  )
  result
)

(defun STL:UpdateLengthMode ()
  (mode_tile "length" (if (= (STL:FindSelected (list "F" "S2" "T2")) "S2") 1 0))
)

;; ---- 뷰 미리보기 : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; 최종 블록 작도 인자 = 흐름(블록 생성)과 미리보기가 같이 쓰는 함수 -> 미리보기 모양 = 만들어질 블록 모양
(defun STL:DrawArgs (stype vt dims L) (list stype vt dims (if (= vt "S2") nil L)))
(defun STL:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *STL-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 지금 선택(뷰 라디오, 길이)으로 "preview" 타일을 다시 그림. 길이가 0 이하면 빈 그림
(defun STL:Preview (/ vt args why)
  (if (STL:PvReady)
    (progn
      (setq vt (STL:FindSelected (list "F" "S2" "T2"))
            args (if vt (STL:DrawArgs STL:CurType vt STL:CurDims (atof (get_tile "length")))))
      ;; 빈 그림 이유 : 길이가 0 이하(잘못된 입력), 그림이 너무 큼 (*SPV-MAXLEN*) -> 오류 칸에 보임, 정상이면 지움
      (setq why (cond ((not args) nil)
                      ((and (nth 3 args) (<= (nth 3 args) 0.0)) *SPV-MSG-LEN*)
                      ((SPV:TooLong (SPV:Extent args)) *SPV-MSG-LONG*)))
      (if (and args (not why))
        (SPV:Show "preview" 'STL:DrawByType args)
        (SPV:Show "preview" nil nil)
      )
      (vl-catch-all-apply 'set_tile (list "error" (if why why "")))
    )
  )
)

(defun STL:ViewAccept (/ vt L)
  (setq vt (STL:FindSelected (list "F" "S2" "T2")) L (atof (get_tile "length")))
  (if (and (/= vt "S2") (<= L 0.0))
    (set_tile "error" "Length L must be greater than 0.")
    (progn (setq STL:Tmp (list vt L)) (done_dialog 1))
  )
)

(defun STL:RunViewTypeDialog (dclid caption / stat result)
  (setq STL:Tmp nil)
  (if (new_dialog "stl_viewtype" dclid)
    (progn
      (set_tile "selname2" caption)
      (set_tile "S2" "1")
      (set_tile "length" "1000")
      (STL:UpdateLengthMode)
      (action_tile "F"  "(STL:UpdateLengthMode)(STL:Preview)")
      (action_tile "S2" "(STL:UpdateLengthMode)(STL:Preview)")
      (action_tile "T2" "(STL:UpdateLengthMode)(STL:Preview)")
      (action_tile "length" "(STL:Preview)")
      (action_tile "accept" "(STL:ViewAccept)")
      (STL:Preview)
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (and (= stat 1) STL:Tmp (car STL:Tmp)) (setq result STL:Tmp))
    )
  )
  result
)

;; ------------------------------------------------------------
;; 6. 메인 흐름
;; ------------------------------------------------------------

(defun STL:RunDialogFlow (dclfile / dclid go stype dispName imode info dims vt L blk)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0)
    (progn (princ (strcat "\n[SPPROFILE] DCL 로드 실패: " dclfile)) (setq go nil dclid nil))
  )
  ;; 1) 품목
  (if go
    (progn
      (setq stype (STL:RunChoiceDialog dclid "stl_cat" (list "AN" "CH" "HB" "IB" "SQ") "HB" nil))
      (if stype (setq STL:CurType stype) (setq go nil))
    )
  )
  ;; 2) 입력방식
  (if go
    (progn
      (setq dispName (STL:TypeName stype))
      (setq imode (STL:RunChoiceDialog dclid "stl_inputmode" (list "S" "D") "S" dispName))
      (if (not imode) (setq go nil))
    )
  )
  ;; 3) 규격 / 치수
  (if go
    (progn
      (setq info (STL:TypeInfo stype))
      (setq dims
        (if (= imode "S")
          (STL:RunListDialog dclid (car info) (cadr info))
          (STL:RunCustomDialog dclid stype)
        )
      )
      (if (not dims) (setq go nil))
    )
  )
  ;; 4) 도면형태 + 길이 (마지막)
  (if go
    (progn
      (setq STL:CurDims dims)       ; 미리보기용
      (setq vt (STL:RunViewTypeDialog dclid (strcat dispName "   [" (STL:DimName dims) "]")))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  ;; 5) 블록 생성/삽입
  (if go
    (progn
      (setq L (nth 3 (STL:DrawArgs stype (car vt) dims (cadr vt))))
      (setq blk (STL:BuildBlockName stype dims (car vt) L))
      (STL:MakeBlockAndInsert blk stype (car vt) dims L)
    )
    (princ "\n[SPPROFILE] 종료되었습니다.")
  )
)

;; ------------------------------------------------------------
;; 7. 오류 처리 / 명령 진입점
;; ------------------------------------------------------------

(defun STL:Restore ()
  (if STL:OldCmdEcho (setvar "CMDECHO" STL:OldCmdEcho))
  (setq *error* STL:OldError)
)

(defun STL:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPPROFILE 오류] " msg))
  )
  (STL:Restore)
  (princ)
)

(defun C:SPPROFILE (/ dclfile)
  (setq STL:OldError *error* *error* STL:Error)
  (setq STL:OldCmdEcho (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (vl-catch-all-apply 'STL:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v1.6)
  (if (setq dclfile (STL:GetDCLPath "SPProfile.dcl"))
    (STL:RunDialogFlow dclfile)
    (princ "\n[SPPROFILE] SPProfile.dcl 을 찾지 못했습니다. SPProfile.lsp 와 같은 폴더(지원 경로)에 두세요.")
  )
  (STL:Restore)
  (princ)
)

(princ "\nSPProfile.lsp v1.7 로드 완료 - 명령어: SPPROFILE (형강류 + 각형강관 STKR, View Type 미리보기)")
(princ)
