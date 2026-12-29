;;; ============================================================
;;; SPBearing.lsp  v3.8 - BEARING류 블록 생성기
;;;   v3.4 (2026-11-13) 유닛 베어링 투상 수정: UCP Side/Top 방향, UCP 전체높이 H2,
;;;        UCF 볼트구멍 (+-J/2,+-J/2), UCFL Side(H)/Top(L) 교정, 직접입력 근사비 조정
;;;   v3.5 (2026-11-14) 유닛 표 21칸 바로잡음 (v3.3 때 옆 행/옆 칸 값을 옮겨 적은 곳)
;;;        UCP205 H1, UCP206 A·J, UCF205~216 볼트구멍 N 등, UCFL205~218 N·A1
;;;        - CADMAS 표준부품 표, FYH 카탈로그, Schaeffler·NSK·Koyo 데이터와 대조
;;;   v3.6 (2026-11-15) View Type 대화상자 미리보기 (볼베어링·유니트 대화상자, SPPreview.lsp)
;;;   v3.7 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   v3.8 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*BRG-LTS*)
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPBEARING
;;; 파일   : SPBearing.lsp + SPBearing.dcl (같은 폴더, lsp 만 로드)
;;; 이름규칙: 함수 BRG:xxx / 전역변수 *BRG-xxx* / DCL 대화상자 brg_xxx
;;;
;;; 중분류
;;;   7-1 BALL BEARING : 단열 깊은홈 볼베어링 6000/6200/6300 계열 (KS B 2023 / ISO 15)
;;;   7-2 UNIT BEARING  : 마운트 베어링 유닛 - 세분류 3종
;;;        UCP  : 필로우블록(2볼트, 바닥면 장착)
;;;        UCF  : 원형 4볼트 플랜지(수직 평면 장착)
;;;        UCFL : 타원 2볼트 플랜지(수직 평면 장착, 축 방향으로 긴 플랜지)
;;;
;;; 도면형태
;;;   BALL      : Front(축 방향, 원형) / Section(축단면, KS/ISO 간략 표시기호)
;;;   UNIT(UCP/UCF/UCFL) : Front(축 방향) / Side(우측면, 축이 가로) / Top(평면, 축이 세로)
;;;     3각법 배치 시 Front-Side 높이, Front-Top 가로가 일치
;;;
;;; 주의
;;;   - UCP/UCF/UCFL 표 치수는 사용자 제공 카탈로그 실측값(v3.3)이고, v3.5 에서 잘못 옮긴 21칸을 고쳤습니다.
;;;     볼트구멍 N 은 볼트 크기에 맞춤 (M10 12, M12 14, M14 16, M16 19, M20 23, M22 25. UCP 는 장공 폭).
;;;     플랜지 두께 A1, 베이스 두께 H1, 전체높이 H2, 장공 길이 N1 은 제조사마다 1~2mm 다릅니다
;;;     (이 표 = CADMAS·Schaeffler 계열. NSK·Koyo·FYH 는 A1 이 1~2mm 작음). 구매품 도면은 그 제조사 값과 대조하세요.
;;;   - 카탈로그에 없는 형상(인서트 외경 1.9d, 보스/내륜 지름, UCP 몸통 폭 min(A,B))은
;;;     근사값입니다. 하우징 라운드/필렛은 생략했습니다.
;;; ============================================================

(vl-load-com)

(setq *BRG-FOLDER*   "D:\\설계자료\\LISP\\")
(setq *BRG-BLKLAYER* "0")
(setq *BRG-CTRCOLOR* 1)
(setq *BRG-HIDCOLOR* 2)
(setq *BRG-LS*       1.0)

;; ---- 7-1 BALL BEARING : (호칭 bore(d) OD(D) width(B)) ----
(setq *BRG-6000*
 '(
   ("6000" 10 26 8) ("6001" 12 28 8) ("6002" 15 32 9) ("6003" 17 35 10)
   ("6004" 20 42 12) ("6005" 25 47 12) ("6006" 30 55 13) ("6007" 35 62 14)
   ("6008" 40 68 15) ("6009" 45 75 16) ("6010" 50 80 16)
  )
)
(setq *BRG-6200*
 '(
   ("6200" 10 30 9) ("6201" 12 32 10) ("6202" 15 35 11) ("6203" 17 40 12)
   ("6204" 20 47 14) ("6205" 25 52 15) ("6206" 30 62 16) ("6207" 35 72 17)
   ("6208" 40 80 18) ("6209" 45 85 19) ("6210" 50 90 20)
  )
)
(setq *BRG-6300*
 '(
   ("6300" 10 35 11) ("6301" 12 37 12) ("6302" 15 42 13) ("6303" 17 47 14)
   ("6304" 20 52 15) ("6305" 25 62 17) ("6306" 30 72 19) ("6307" 35 80 21)
   ("6308" 40 90 23) ("6309" 45 100 25) ("6310" 50 110 27)
  )
)

;; ---- UCP : 2볼트 필로우 블록 (사용자 제공 카탈로그 실측값 반영, v3.3) ----
;; (호칭 bore L A J H1 H N N1 H2 B S)  *  N x N1 = 볼트 장공(슬롯홍, 원형이 아님)
(setq *BRG-UCP*
 '(
   ("UCP201" 12 127 38 95  15 30.2 13 19 62  31   12.7)
   ("UCP202" 15 127 38 95  15 30.2 13 19 62  31   12.7)
   ("UCP203" 17 127 38 95  15 30.2 13 19 62  31   12.7)
   ("UCP204" 20 127 38 95  15 33.3 13 19 65  31   12.7)
   ("UCP205" 25 140 38 105 16 36.5 13 19 70  34.1 14.3)   ; v3.5 H1 18->16
   ("UCP206" 30 165 48 121 18 42.9 17 21 83  38.1 15.9)   ; v3.5 A 42->48, J 128->121
   ("UCP207" 35 167 48 127 19 47.6 17 21 94  42.9 17.5)
   ("UCP208" 40 184 54 137 19 49.2 17 23 100 49.2 19.0)
   ("UCP209" 45 190 54 146 20 54.0 17 23 108 49.2 19.0)
   ("UCP210" 50 206 60 159 22 57.2 20 25 114 51.6 19.0)
   ("UCP211" 55 219 60 171 22 63.5 20 25 126 55.6 22.2)
   ("UCP212" 60 241 70 184 25 69.5 20 25 138 65.1 25.4)
   ("UCP213" 65 265 70 203 27 76.2 25 29 150 65.1 25.4)
   ("UCP214" 70 266 72 210 27 79.4 25 31 156 74.6 30.2)
   ("UCP215" 75 275 74 217 28 82.6 25 31 163 77.8 33.3)
   ("UCP216" 80 292 78 232 30 88.9 25 31 175 82.6 33.3)
   ("UCP217" 85 310 83 247 32 95.2 25 31 187 85.7 34.1)
   ("UCP218" 90 327 88 262 34 101.6 27 33 200 96.0 39.7)
  )
)

;; ---- UCF : 각플랜지형 4볼트 유니트 (사용자 제공 카탈로그 실측값 반영, v3.3) ----
;; (호칭 bore L A J A1 A2 N A3 B S)  *  N = 볼트 구멍 지름(원형)
(setq *BRG-UCF*
 '(
   ("UCF201" 12 86  25.5 64  12 15 12 33.3 31   12.7)
   ("UCF202" 15 86  25.5 64  12 15 12 33.3 31   12.7)
   ("UCF203" 17 86  25.5 64  12 15 12 33.3 31   12.7)
   ("UCF204" 20 86  25.5 64  12 15 12 33.3 31   12.7)
   ("UCF205" 25 95  27.0 70  14 16 12 35.7 34.1 14.3)   ; v3.5 A2 18->16, N 14->12
   ("UCF206" 30 108 31.0 83  14 18 12 40.2 38.1 15.9)   ; v3.5 N 14->12
   ("UCF207" 35 117 34.0 92  16 19 14 44.4 42.9 17.5)
   ("UCF208" 40 130 36.0 102 16 21 16 51.2 49.2 19.0)   ; v3.5 A 38->36, N 14->16
   ("UCF209" 45 137 38.0 105 18 22 16 52.2 49.2 19.0)   ; v3.5 A1 16->18, A2 21->22, N 14->16
   ("UCF210" 50 143 40.0 111 18 22 16 54.6 51.6 19.0)   ; v3.5 N 14->16
   ("UCF211" 55 162 43.0 130 20 25 19 58.4 55.6 22.2)
   ("UCF212" 60 175 48.0 143 20 29 19 68.7 65.1 25.4)
   ("UCF213" 65 187 50.0 149 20 30 19 69.7 65.1 25.4)
   ("UCF214" 70 193 54.0 152 24 31 19 75.4 74.6 30.2)
   ("UCF215" 75 200 56.0 159 24 34 19 78.5 77.8 33.3)   ; v3.5 N 25->19
   ("UCF216" 80 208 58.0 165 24 34 23 83.3 82.6 33.3)   ; v3.5 A 59->58, N 25->23
   ("UCF217" 85 220 63.0 175 26 36 23 87.6 85.7 34.1)
   ("UCF218" 90 235 68.0 187 26 40 23 96.3 96.0 39.7)
  )
)

;; ---- UCFL : 타원플랜지형 2볼트 유니트 (사용자 제공 카탈로그 실측값 반영, v3.3) ----
;; (호칭 bore H L A J A1 A2 N A6 B S)  *  H=짧은축(폭) L=긴축(길이), N=볼트 구멍 지름(원형)
(setq *BRG-UCFL*
 '(
   ("UCFL201" 12 60  113 25.5 90  12 15 12 33.3 31   12.7)
   ("UCFL202" 15 60  113 25.5 90  12 15 12 33.3 31   12.7)
   ("UCFL203" 17 60  113 25.5 90  12 15 12 33.3 31   12.7)
   ("UCFL204" 20 60  113 25.5 90  12 15 12 33.3 31   12.7)
   ("UCFL205" 25 68  130 27.0 99  14 16 16 35.7 34.1 14.3)   ; v3.5 N 14->16
   ("UCFL206" 30 80  148 31.0 117 14 18 16 40.2 38.1 15.9)
   ("UCFL207" 35 90  161 34.0 130 16 19 16 44.4 42.9 17.5)
   ("UCFL208" 40 100 175 36.0 144 16 21 16 51.2 49.2 19.0)
   ("UCFL209" 45 108 188 38.0 148 18 22 19 52.2 49.2 19.0)   ; v3.5 A1 16->18
   ("UCFL210" 50 115 197 40.0 157 18 22 19 54.6 51.6 19.0)
   ("UCFL211" 55 130 224 43.0 184 20 25 19 58.4 55.6 22.2)
   ("UCFL212" 60 140 250 48.0 202 20 29 23 68.7 65.1 25.4)
   ("UCFL213" 65 155 258 50.0 210 24 30 23 69.7 65.1 25.4)
   ("UCFL214" 70 160 265 54.0 216 24 31 23 75.4 74.6 30.2)
   ("UCFL215" 75 165 275 56.0 225 24 34 23 78.5 77.8 33.3)   ; v3.5 N 25->23
   ("UCFL216" 80 180 290 58.0 233 24 34 25 83.3 82.6 33.3)   ; v3.5 A1 25->24
   ("UCFL217" 85 190 305 63.0 248 26 36 25 87.6 85.7 34.1)   ; v3.5 N 23->25
   ("UCFL218" 90 205 320 68.0 265 26 40 25 96.3 96.0 39.7)   ; v3.5 N 23->25
  )
)

(defun BRG:Num->Str (v / s)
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

(defun BRG:Line (p1 p2 color)
  (entmake (append (list '(0 . "LINE") (cons 8 *BRG-BLKLAYER*)
    (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0)))
    (if color (list (cons 62 color)))))
)
(defun BRG:Circle (ctr r color)
  (entmake (append (list '(0 . "CIRCLE") (cons 8 *BRG-BLKLAYER*)
    (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r))
    (if color (list (cons 62 color)))))
)
(defun BRG:Rect (x1 y1 x2 y2)
  (entmake (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *BRG-BLKLAYER*)
    '(100 . "AcDbPolyline") '(90 . 4) '(70 . 1)
    (cons 10 (list x1 y1)) (cons 10 (list x2 y1)) (cons 10 (list x2 y2)) (cons 10 (list x1 y2))))
)
(defun BRG:Poly (pts / e)
  (setq e (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *BRG-BLKLAYER*)
    '(100 . "AcDbPolyline") (cons 90 (length pts)) '(70 . 1)))
  (foreach p pts (setq e (append e (list (cons 10 p)))))
  (entmake e)
)
(defun BRG:Arc (ctr r a1 a2)
  (entmake (list '(0 . "ARC") (cons 8 *BRG-BLKLAYER*)
    (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r)
    (cons 50 a1) (cons 51 a2)))
)
(defun BRG:PatRanges (len pat s0 / res s i n d a1 a2)
  (setq res nil s s0 i 0 n (length pat))
  (if (> len 1e-6)
    (while (< s len)
      (setq d (nth i pat))
      (if (= (rem i 2) 0)
        (progn (setq a1 (max 0.0 s) a2 (min len (+ s d)))
          (if (> (- a2 a1) 1e-6) (setq res (cons (list a1 a2) res))))
      )
      (setq s (+ s d) i (rem (1+ i) n))
    )
  )
  (reverse res)
)
(defun BRG:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (BRG:PatRanges (distance p1 p2) pat s0)
    (BRG:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color))
)
(defun BRG:HiddenPat (p1 p2) (BRG:PatLine p1 p2 (list (* 4.0 *BRG-LS*) (* 2.0 *BRG-LS*)) 0.0 *BRG-HIDCOLOR*))
(defun BRG:CenterPat (p1 p2 / m pat s0)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *BRG-LS*)) (list 12.0 2.0 3.0 2.0))
        s0 (* -15.5 *BRG-LS*))
  (BRG:PatLine m p1 pat s0 *BRG-CTRCOLOR*)
  (BRG:PatLine m p2 pat s0 *BRG-CTRCOLOR*)
)
;; ---- 은선·중심선 한 줄 작도 (v3.7) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *BRG-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *BRG-LTS* 0.2)   ; v3.8 : 0.03 -> 0.2
(setq *BRG-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *BRG-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun BRG:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *BRG-CTRLAYER* 1 "CENTER") (list *BRG-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun BRG:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *BRG-LTS*)))) T))
)
(defun BRG:LtLine (p1 p2 lt lay)
  (BRG:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun BRG:Hidden (p1 p2)
  (if (not (BRG:LtLine p1 p2 "HIDDEN" *BRG-HIDLAYER*)) (BRG:HiddenPat p1 p2))
)
(defun BRG:Center (p1 p2)
  (if (not (BRG:LtLine p1 p2 "CENTER" *BRG-CTRLAYER*)) (BRG:CenterPat p1 p2))
)
(defun BRG:CrossCenter (w h) (BRG:Center (list (- w) 0.0) (list w 0.0)) (BRG:Center (list 0.0 (- h)) (list 0.0 h)))

;; ------------------------------------------------------------
;; 7-1 BALL BEARING 작도 : dims = (bore outd wid)
;; ------------------------------------------------------------
(defun BRG:DrawFront (dims / bore outd)
  (setq bore (nth 0 dims) outd (nth 1 dims))
  (BRG:Circle '(0.0 0.0) (/ outd 2.0) nil)
  (BRG:Circle '(0.0 0.0) (/ (+ bore outd) 4.0) *BRG-CTRCOLOR*)
  (BRG:Circle '(0.0 0.0) (/ bore 2.0) nil)
  (BRG:CrossCenter (/ outd 2.0) (/ outd 2.0))
)
(defun BRG:DrawSection (dims / bore outd wid r1 r2 bt gi go)
  (setq bore (nth 0 dims) outd (nth 1 dims) wid (nth 2 dims))
  (setq r1 (/ bore 2.0) r2 (/ outd 2.0) bt (* 0.32 (- r2 r1)))
  (setq gi (+ r1 bt) go (- r2 bt))
  (foreach sgn (list 1.0 -1.0)
    (BRG:Rect 0.0 (* sgn r1)  wid (* sgn gi))
    (BRG:Rect 0.0 (* sgn go)  wid (* sgn r2))
    (BRG:Line (list 0.0 (* sgn gi)) (list wid (* sgn go)) nil)
    (BRG:Line (list 0.0 (* sgn go)) (list wid (* sgn gi)) nil)
  )
  (BRG:Center (list 0.0 0.0) (list wid 0.0))
)

;; ------------------------------------------------------------
;; 7-2 UNIT BEARING 작도 (v3.4 투상 수정)
;;   투상 기준 (3각법) : Front = 축 방향에서 본 모습 (축 구멍이 원으로 보임)
;;     Side (우측면) : x = 깊이(축 방향), y = Front 의 y 와 같은 높이
;;     Top  (평면)   : x = Front 의 x 와 같은 가로, y = 깊이(축 방향)
;;   -> Front 높이 = Side 높이, Front 가로 = Top 가로, Side 가로 = Top 세로
;;   v3.3 까지의 오류 : UCP Side 에 축 구멍을 원으로 그림, UCP Top 하우징이 90도
;;   돌아감, UCF 볼트구멍을 J/2 반지름 대각 위치에 그림, UCFL Side/Top 이 서로 바뀜
;; ------------------------------------------------------------
;; 슬롯(장공) 볼트 구멍 평면 모양 : 중심 (cx,cy), 긴 방향=X축, 전체길이 lenTot, 폭 wid
(defun BRG:SlotX (cx cy lenTot wid / r half)
  (setq r (/ wid 2.0) half (/ (- lenTot wid) 2.0))
  (if (< half 0.0) (setq half 0.0))
  (BRG:Line (list (- cx half) (+ cy r)) (list (+ cx half) (+ cy r)) nil)
  (BRG:Line (list (- cx half) (- cy r)) (list (+ cx half) (- cy r)) nil)
  (BRG:Arc (list (+ cx half) cy) r (- (/ pi 2.0)) (/ pi 2.0))
  (BRG:Arc (list (- cx half) cy) r (/ pi 2.0) (* 1.5 pi))
)

;; 인서트(베어링) 외경 근사 : 카탈로그 표에 없으므로 1.9 x d 로 표시 (형상 참고용)
(defun BRG:InsOD (bore) (* 1.9 bore))

;; ---- UCP : dims = (bore L A J H1 H N N1 H2 B S) / 기준점 = 베이스 바닥면 중심 ----
;; 하우징 반지름 Rh = H2 - H (축 중심에서 하우징 꼭대기까지, 카탈로그 전체높이 H2 반영)
;; 하우징 몸통 축방향 폭 = min(A, B) (카탈로그에 몸통 폭이 없어 근사)
(defun BRG:UcpRh (dims / bore H H2)
  (setq bore (nth 0 dims) H (nth 5 dims) H2 (nth 8 dims))
  (max (- H2 H) (* 0.55 (BRG:InsOD bore)))
)
(defun BRG:UcpWh (dims) (min (nth 2 dims) (if (> (nth 9 dims) 0.0) (nth 9 dims) (nth 2 dims))))

(defun BRG:DrawUcpFront (dims / bore L J H1 H N1 insOD Rh xh)
  (setq bore (nth 0 dims) L (nth 1 dims) J (nth 3 dims) H1 (nth 4 dims) H (nth 5 dims)
        N1 (nth 7 dims))
  (setq insOD (BRG:InsOD bore) Rh (BRG:UcpRh dims))
  ;; 베이스 : 폭 L, 두께 H1
  (BRG:Rect (/ L -2.0) 0.0 (/ L 2.0) H1)
  ;; 볼트 장공 : 정면에서는 베이스를 수직으로 관통하는 구멍 -> 은선 (장공 길이 N1 방향이 가로)
  (foreach xh (list (/ J -2.0) (/ J 2.0))
    (BRG:Hidden (list (- xh (/ N1 2.0)) 0.0) (list (- xh (/ N1 2.0)) H1))
    (BRG:Hidden (list (+ xh (/ N1 2.0)) 0.0) (list (+ xh (/ N1 2.0)) H1))
  )
  ;; 하우징 : 베이스 상면에서 축 중심까지 수직선 + 꼭대기 반원 (전체높이 = H + Rh = H2)
  (BRG:Line (list (- Rh) H1) (list (- Rh) H) nil)
  (BRG:Line (list Rh H1) (list Rh H) nil)
  (BRG:Arc (list 0.0 H) Rh 0.0 pi)
  ;; 인서트 외경 / 볼 피치원 / 축 구멍
  (BRG:Circle (list 0.0 H) (/ insOD 2.0) nil)
  (BRG:Circle (list 0.0 H) (/ (+ bore insOD) 4.0) *BRG-CTRCOLOR*)
  (BRG:Circle (list 0.0 H) (/ bore 2.0) nil)
  (BRG:Center (list (/ L -2.0) H) (list (/ L 2.0) H))
  (BRG:Center (list 0.0 0.0) (list 0.0 (+ H Rh)))
)

;; Side : 축이 가로(깊이 방향)로 보임 - 베이스 폭 A, 하우징 몸통 폭 Wh, 축 구멍은 은선
(defun BRG:DrawUcpSide (dims / bore A H1 H N Rh Wh)
  (setq bore (nth 0 dims) A (nth 2 dims) H1 (nth 4 dims) H (nth 5 dims) N (nth 6 dims))
  (setq Rh (BRG:UcpRh dims) Wh (BRG:UcpWh dims))
  (BRG:Rect (/ A -2.0) 0.0 (/ A 2.0) H1)
  ;; 두 볼트 구멍이 이 방향에서는 겹쳐 보임 (장공 폭 N) -> 은선 2줄
  (BRG:Hidden (list (/ N -2.0) 0.0) (list (/ N -2.0) H1))
  (BRG:Hidden (list (/ N 2.0) 0.0) (list (/ N 2.0) H1))
  ;; 하우징 몸통 : 베이스 상면 ~ 꼭대기(H + Rh)
  (BRG:Rect (/ Wh -2.0) H1 (/ Wh 2.0) (+ H Rh))
  ;; 축 구멍 (은선)
  (BRG:Hidden (list (/ Wh -2.0) (+ H (/ bore 2.0))) (list (/ Wh 2.0) (+ H (/ bore 2.0))))
  (BRG:Hidden (list (/ Wh -2.0) (- H (/ bore 2.0))) (list (/ Wh 2.0) (- H (/ bore 2.0))))
  (BRG:Center (list (* -0.6 A) H) (list (* 0.6 A) H))
  (BRG:Center (list 0.0 0.0) (list 0.0 (+ H Rh)))
)

;; Top : 가로 = L (Front 와 같음), 세로 = 축 방향(깊이) - 베이스 L x A, 하우징 2Rh x Wh
(defun BRG:DrawUcpTop (dims / bore L A J N N1 Rh Wh)
  (setq bore (nth 0 dims) L (nth 1 dims) A (nth 2 dims) J (nth 3 dims)
        N (nth 6 dims) N1 (nth 7 dims))
  (setq Rh (BRG:UcpRh dims) Wh (BRG:UcpWh dims))
  (BRG:Rect (/ L -2.0) (/ A -2.0) (/ L 2.0) (/ A 2.0))
  (BRG:SlotX (/ J -2.0) 0.0 N1 N)
  (BRG:SlotX (/ J  2.0) 0.0 N1 N)
  (BRG:Rect (- Rh) (/ Wh -2.0) Rh (/ Wh 2.0))
  ;; 축 구멍 (축 방향 = 세로, 은선)
  (BRG:Hidden (list (/ bore -2.0) (/ Wh -2.0)) (list (/ bore -2.0) (/ Wh 2.0)))
  (BRG:Hidden (list (/ bore 2.0) (/ Wh -2.0)) (list (/ bore 2.0) (/ Wh 2.0)))
  (BRG:Center (list (/ L -2.0) 0.0) (list (/ L 2.0) 0.0))
  (BRG:Center (list 0.0 (* -0.6 A)) (list 0.0 (* 0.6 A)))
)

;; ---- 플랜지형 공통 측면 프로파일 (UCF / UCFL) ----
;; *BRG-SWAP* = nil : Side (x=깊이, y=가로)   T : Top (x=가로, y=깊이)
;; 깊이 0 = 플랜지 면. 플랜지 판 두께 A1, 하우징 보스 끝 A, 인서트 내륜 끝 A3(전체폭)
;; 내륜 폭 Bw : 내륜은 A3 - Bw ~ A3 구간 (A3 > A 이면 보스 밖으로 나온 부분이 보임)
(setq *BRG-SWAP* nil)
(defun BRG:P (dep lat) (if *BRG-SWAP* (list lat dep) (list dep lat)))
(defun BRG:RectDL (d1 l1 d2 l2 / p q)
  (setq p (BRG:P d1 l1) q (BRG:P d2 l2))
  (BRG:Rect (car p) (cadr p) (car q) (cadr q))
)
(defun BRG:FlangeProfile (latHalf bore A A1 A3 Bw / insOD Rb Rr d0)
  (setq insOD (BRG:InsOD bore)
        Rb (min (* 0.575 insOD) (* 0.95 latHalf))          ; 보스 반지름 (근사)
        Rr (+ (/ bore 2.0) (* 0.15 (- insOD bore)))         ; 내륜 바깥 반지름 (근사)
        d0 (max 0.0 (- A3 Bw)))
  (BRG:RectDL 0.0 (- latHalf) A1 latHalf)                    ; 플랜지 판
  (if (> A A1) (BRG:RectDL A1 (- Rb) A Rb))                  ; 하우징 보스
  (if (> A3 A) (BRG:RectDL A (- Rr) A3 Rr))                  ; 보스 밖으로 나온 내륜
  ;; 축 구멍 (은선) : 내륜 전체 폭
  (BRG:Hidden (BRG:P d0 (/ bore 2.0)) (BRG:P (max A A3) (/ bore 2.0)))
  (BRG:Hidden (BRG:P d0 (/ bore -2.0)) (BRG:P (max A A3) (/ bore -2.0)))
  (BRG:Center (BRG:P (* -0.1 (max A A3)) 0.0) (BRG:P (* 1.1 (max A A3)) 0.0))
)
(defun BRG:FlangeBw (Bw A3) (if (and Bw (> Bw 0.0)) Bw (* 0.93 A3)))

;; ---- UCF : dims = (bore L A J A1 A2 N A3 B S) / 기준점 = 플랜지 면 중심 ----
;; J = 볼트 구멍 중심 간격(정사각 배치의 한 변) -> 구멍 중심 (+-J/2, +-J/2)
;; 모서리 컷 : 구멍 바깥으로 N/2 이상 살이 남도록 x+y = J + 1.414N 선에서 자름
(defun BRG:DrawUcfFront (dims / bore L J N insOD half cc hc sx sy)
  (setq bore (nth 0 dims) L (nth 1 dims) J (nth 3 dims) N (nth 6 dims))
  (setq insOD (BRG:InsOD bore) half (/ L 2.0) cc (+ J (* 1.4142 N)) hc (- cc half))
  (if (< cc L)
    (BRG:Poly (list
      (list hc half) (list half hc) (list half (- hc)) (list hc (- half))
      (list (- hc) (- half)) (list (- half) (- hc)) (list (- half) hc) (list (- hc) half)))
    (BRG:Rect (- half) (- half) half half)
  )
  (foreach sx (list -1.0 1.0)
    (foreach sy (list -1.0 1.0)
      (BRG:Circle (list (* sx (/ J 2.0)) (* sy (/ J 2.0))) (/ N 2.0) nil)
    )
  )
  (BRG:Circle '(0.0 0.0) (/ insOD 2.0) nil)
  (BRG:Circle '(0.0 0.0) (/ bore 2.0) nil)
  (BRG:CrossCenter half half)
)
(defun BRG:DrawUcfSide (dims)
  (setq *BRG-SWAP* nil)
  (BRG:FlangeProfile (/ (nth 1 dims) 2.0) (nth 0 dims) (nth 2 dims) (nth 4 dims) (nth 7 dims)
                     (BRG:FlangeBw (nth 8 dims) (nth 7 dims)))
)
;; 정사각 플랜지 : Top 은 Side 와 같은 형상을 가로/세로만 바꿔 그림
(defun BRG:DrawUcfTop (dims)
  (setq *BRG-SWAP* T)
  (BRG:FlangeProfile (/ (nth 1 dims) 2.0) (nth 0 dims) (nth 2 dims) (nth 4 dims) (nth 7 dims)
                     (BRG:FlangeBw (nth 8 dims) (nth 7 dims)))
  (setq *BRG-SWAP* nil)
)

;; ---- UCFL : dims = (bore H L A J A1 A2 N A6 B S) ----
;;   Front : 긴축 L 가로, 짧은축 H 세로 / Side : 높이 H / Top : 가로 L
(defun BRG:DrawUcflFront (dims / bore H L J N insOD r hs)
  (setq bore (nth 0 dims) H (nth 1 dims) L (nth 2 dims) J (nth 4 dims) N (nth 7 dims))
  (setq insOD (BRG:InsOD bore) r (/ H 2.0) hs (/ (- L H) 2.0))
  (BRG:Line (list (- hs) r) (list hs r) nil)
  (BRG:Line (list (- hs) (- r)) (list hs (- r)) nil)
  (BRG:Arc (list hs 0.0) r (- (/ pi 2.0)) (/ pi 2.0))
  (BRG:Arc (list (- hs) 0.0) r (/ pi 2.0) (* 1.5 pi))
  (BRG:Circle (list (/ J -2.0) 0.0) (/ N 2.0) nil)
  (BRG:Circle (list (/ J  2.0) 0.0) (/ N 2.0) nil)
  (BRG:Circle '(0.0 0.0) (/ insOD 2.0) nil)
  (BRG:Circle '(0.0 0.0) (/ bore 2.0) nil)
  (BRG:Center (list (/ L -2.0) 0.0) (list (/ L 2.0) 0.0))
  (BRG:Center (list 0.0 (/ H -2.0)) (list 0.0 (/ H 2.0)))
)
(defun BRG:DrawUcflSide (dims)
  (setq *BRG-SWAP* nil)
  (BRG:FlangeProfile (/ (nth 1 dims) 2.0) (nth 0 dims) (nth 3 dims) (nth 5 dims) (nth 8 dims)
                     (BRG:FlangeBw (nth 9 dims) (nth 8 dims)))
)
(defun BRG:DrawUcflTop (dims)
  (setq *BRG-SWAP* T)
  (BRG:FlangeProfile (/ (nth 2 dims) 2.0) (nth 0 dims) (nth 3 dims) (nth 5 dims) (nth 8 dims)
                     (BRG:FlangeBw (nth 9 dims) (nth 8 dims)))
  (setq *BRG-SWAP* nil)
)

;; ------------------------------------------------------------
;; 직접입력(간이) 모드용 : 6개 입력값 -> 전체 dims 로 확장 (표 값의 평균 비율로 근사)
;; ------------------------------------------------------------
;; UCP 입력 (bore L A N H B) : J=0.75L, H1=0.45H, N1=1.4N, H2=H+max(0.9H, 1.1d)
(defun BRG:ExpandUcpCustom (v / bore L A N H B J H1 N1 H2 S)
  (setq bore (nth 0 v) L (nth 1 v) A (nth 2 v) N (nth 3 v) H (nth 4 v) B (nth 5 v))
  (setq J (* 0.75 L) H1 (* 0.45 H) N1 (* 1.4 N) H2 (+ H (max (* 0.9 H) (* 1.1 bore))) S (* 0.4 B))
  (list bore L A J H1 H N N1 H2 B S)
)
;; UCF 입력 (bore L J N A A2) : A1=0.47A, A3=1.3A (내륜 포함 전체폭)
(defun BRG:ExpandUcfCustom (v / bore L J N A A2 A1 A3)
  (setq bore (nth 0 v) L (nth 1 v) J (nth 2 v) N (nth 3 v) A (nth 4 v) A2 (nth 5 v))
  (setq A1 (* 0.47 A) A3 (* 1.3 A))
  (list bore L A J A1 A2 N A3 0.0 0.0)
)
;; UCFL 입력 (bore L H N J A) : A1=0.47A, A2=0.6A, A6=1.3A
(defun BRG:ExpandUcflCustom (v / bore L H N J A A2 A1 A6)
  (setq bore (nth 0 v) L (nth 1 v) H (nth 2 v) N (nth 3 v) J (nth 4 v) A (nth 5 v))
  (setq A1 (* 0.47 A) A2 (* 0.6 A) A6 (* 1.3 A))
  (list bore H L A J A1 A2 N A6 0.0 0.0)
)

;; ------------------------------------------------------------
;; kind : "BALL" | "UCP" | "UCF" | "UCFL"
;; ------------------------------------------------------------
(defun BRG:DrawByType (kind vt dims)
  (setq *BRG-LS* (max 1.0 (/ (nth 0 dims) 15.0)))   ; bore 기준 순숝/은선 크기
  (cond
    ((= kind "BALL")
     (if (= vt "F") (BRG:DrawFront dims) (BRG:DrawSection dims))
    )
    ((= kind "UCP")
     (cond
       ((= vt "F")  (BRG:DrawUcpFront dims))
       ((= vt "T2") (BRG:DrawUcpTop dims))
       (T           (BRG:DrawUcpSide dims))
     )
    )
    ((= kind "UCF")
     (cond
       ((= vt "F")  (BRG:DrawUcfFront dims))
       ((= vt "T2") (BRG:DrawUcfTop dims))
       (T           (BRG:DrawUcfSide dims))
     )
    )
    ((= kind "UCFL")
     (cond
       ((= vt "F")  (BRG:DrawUcflFront dims))
       ((= vt "T2") (BRG:DrawUcflTop dims))
       (T           (BRG:DrawUcflSide dims))
     )
    )
  )
)

;; 직접입력 값 목록 -> "25-140-38-13-36.5-34.1"
(defun BRG:CustomTag (vals / s)
  (setq s (BRG:Num->Str (car vals)))
  (foreach v (cdr vals) (setq s (strcat s "-" (BRG:Num->Str v))))
  s
)
(defun BRG:BuildBlockName (name vt)
  (strcat "BRG-" name (cond ((= vt "F") "-F") ((= vt "T2") "-T") (T "-S")))
)

(defun BRG:MakeBlockAndInsert (blkname kind vt dims / pt scl rot)
  (if (tblsearch "BLOCK" blkname) (princ (strcat "\n[" blkname "] 기존 블록을 현재 설정으로 갱신합니다.")))
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
    (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . "")))
  (BRG:DrawByType kind vt dims)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd")))
  (vl-catch-all-apply 'vla-regen (list (vla-get-activedocument (vlax-get-acad-object)) 1))
  (setq pt (getpoint "\n삽입 위치 지정: "))
  (if pt
    (progn
      (initget 6) (setq scl (getreal "\n축척 <1>: ")) (if (not scl) (setq scl 1.0))
      (setq rot (getangle pt "\n회전각 <0>: ")) (if (not rot) (setq rot 0.0))
      (entmake (list '(0 . "INSERT") '(100 . "AcDbEntity") (cons 8 (getvar "CLAYER"))
        '(100 . "AcDbBlockReference") (cons 2 blkname)
        (cons 10 (list (car pt) (cadr pt) 0.0)) (cons 41 scl) (cons 42 scl) (cons 43 scl) (cons 50 rot)))
      (princ (strcat "\n[" blkname "] 삽입 완료."))
    )
    (princ (strcat "\n[" blkname "] 블록 정의만 생성되었습니다."))
  )
)

;; ------------------------------------------------------------
;; 대화상자 구동
;; ------------------------------------------------------------
(setq BRG:Tmp nil BRG:CurrentKeys nil)
(defun BRG:GetDCLPath (fname) (cond ((findfile fname)) ((findfile (strcat *BRG-FOLDER* fname)))))
(defun BRG:FindSelected (keys / k) (foreach ky keys (if (and (not k) (= (get_tile ky) "1")) (setq k ky))) k)

(defun BRG:SeriesTable (s) (cond ((= s "62") *BRG-6200*) ((= s "63") *BRG-6300*) (T *BRG-6000*)))
(defun BRG:SeriesName (s) (cond ((= s "62") "6200") ((= s "63") "6300") (T "6000")))

(defun BRG:RunChoiceDialog (dclid dlgname keys defKey / stat result)
  (setq BRG:CurrentKeys keys BRG:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (set_tile defKey "1")
      (action_tile "accept" "(setq BRG:Tmp (BRG:FindSelected BRG:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (BRG:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPBEARING] 대화상자 " dlgname " 를 열 수 없습니다."))
  )
  result
)

(defun BRG:RunListDialog (dclid tbl title tags / stat result)
  (setq BRG:Tmp nil)
  (if (new_dialog "brg_stdlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "sizelist")
      (foreach r tbl
        (add_list
          (strcat (car r)
            (apply 'strcat
              (mapcar '(lambda (tg v) (strcat "   " tg " " (BRG:Num->Str v))) tags (cdr r))))))
      (end_list)
      (set_tile "sizelist" "0")
      (action_tile "sizelist" "(if (= $reason 4) (progn (setq BRG:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq BRG:Tmp (get_tile \"sizelist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (nth (atoi (if (and BRG:Tmp (/= BRG:Tmp "")) BRG:Tmp "0")) tbl)))
    )
  )
  result
)

;; ---- BALL BEARING 직접입력 ----
(defun BRG:CustomAccept (/ bore outd wid msg)
  (setq bore (atof (get_tile "val1")) outd (atof (get_tile "val2")) wid (atof (get_tile "val3")))
  (setq msg
    (cond
      ((<= bore 0.0) "Bore d must be greater than 0.")
      ((<= outd bore) "Outer dia. D must be larger than bore d.")
      ((<= wid 0.0) "Width B must be greater than 0.")
    )
  )
  (if msg (set_tile "error" msg) (progn (setq BRG:Tmp (list bore outd wid)) (done_dialog 1)))
)
(defun BRG:RunCustomDialog (dclid / stat result)
  (setq BRG:Tmp nil)
  (if (new_dialog "brg_custom" dclid)
    (progn
      (action_tile "accept" "(BRG:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result BRG:Tmp))
    )
  )
  result
)

;; ---- 공용 6필드 직접입력 (UCP/UCF/UCFL 공용 대화상자, 라벨만 다름) ----
(defun BRG:UnitCustomAccept (/ v1 v2 v3 v4 v5 v6 msg)
  (setq v1 (atof (get_tile "u1")) v2 (atof (get_tile "u2")) v3 (atof (get_tile "u3"))
        v4 (atof (get_tile "u4")) v5 (atof (get_tile "u5")) v6 (atof (get_tile "u6")))
  (setq msg
    (cond
      ((<= v1 0.0) "Bore d must be greater than 0.")
      ((<= v2 0.0) "Dimension 2 must be greater than 0.")
      ((or (<= v3 0.0) (>= v3 v2)) "Dimension 3 must be 0 < value < dimension 2.")
      ((<= v4 0.0) "Bolt hole dia. must be greater than 0.")
      ((<= v5 0.0) "Height H must be greater than 0.")
      ((<= v6 0.0) "Depth must be greater than 0.")
    )
  )
  (if msg (set_tile "error" msg) (progn (setq BRG:Tmp (list v1 v2 v3 v4 v5 v6)) (done_dialog 1)))
)
(defun BRG:RunUnitCustomDialog (dclid dlgname labels / stat result i)
  (setq BRG:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (setq i 1)
      (foreach lb labels (set_tile (strcat "lbl" (itoa i)) lb) (setq i (1+ i)))
      (action_tile "accept" "(BRG:UnitCustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result BRG:Tmp))
    )
  )
  result
)

;; ---- 뷰 미리보기 : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; 블록 작도 인자 = (kind vt dims), BRG:CurKind / BRG:CurDims 는 흐름이 대화상자 전에 넣음
(defun BRG:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *BRG-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 치수 가운데 가장 큰 수가 *SPV-MAXLEN* 을 넘으면 빈 그림 (직접입력 오타로 대화상자가 오래 멈추지 않게)
(defun BRG:Preview (keys / vt)
  (if (BRG:PvReady)
    (if (and (setq vt (BRG:FindSelected keys)) (not (SPV:TooLong (SPV:Extent BRG:CurDims))))
      (SPV:Show "preview" 'BRG:DrawByType (list BRG:CurKind vt BRG:CurDims))
      (SPV:Show "preview" nil nil)
    )
  )
)

(defun BRG:RunViewDialog (dclid caption / stat result)
  (setq BRG:Tmp nil)
  (if (new_dialog "brg_view" dclid)
    (progn
      (set_tile "selname2" caption) (set_tile "F" "1")
      (action_tile "F"  "(BRG:Preview (list \"F\" \"S2\"))")
      (action_tile "S2" "(BRG:Preview (list \"F\" \"S2\"))")
      (BRG:Preview (list "F" "S2"))
      (action_tile "accept" "(setq BRG:Tmp (BRG:FindSelected (list \"F\" \"S2\")))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result BRG:Tmp))
    )
  )
  result
)
(defun BRG:RunUcpViewDialog (dclid caption / stat result)
  (setq BRG:Tmp nil)
  (if (new_dialog "brg_view_ucp" dclid)
    (progn
      (set_tile "selname3" caption) (set_tile "F" "1")
      (action_tile "F"  "(BRG:Preview (list \"F\" \"S2\" \"T2\"))")
      (action_tile "S2" "(BRG:Preview (list \"F\" \"S2\" \"T2\"))")
      (action_tile "T2" "(BRG:Preview (list \"F\" \"S2\" \"T2\"))")
      (BRG:Preview (list "F" "S2" "T2"))
      (action_tile "accept" "(setq BRG:Tmp (BRG:FindSelected (list \"F\" \"S2\" \"T2\")))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result BRG:Tmp))
    )
  )
  result
)
(defun BRG:RunFlangeViewDialog (dclid caption / stat result)
  (setq BRG:Tmp nil)
  (if (new_dialog "brg_view_flange" dclid)
    (progn
      (set_tile "selname4" caption) (set_tile "F" "1")
      (action_tile "accept" "(setq BRG:Tmp (BRG:FindSelected (list \"F\" \"S2\")))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result BRG:Tmp))
    )
  )
  result
)

;; ------------------------------------------------------------
;; 메인 흐름
;; ------------------------------------------------------------
(defun BRG:RunDialogFlow
  (dclfile / dclid go cat unittype series imode row name dims vt kind blk labels tbl tags title)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0) (progn (princ (strcat "\n[SPBEARING] DCL 로드 실패: " dclfile)) (setq go nil dclid nil)))

  ;; 0) 중분류
  (if go (progn (setq cat (BRG:RunChoiceDialog dclid "brg_cat" (list "BALL" "UNIT") "BALL")) (if (not cat) (setq go nil))))

  (cond
    ;; ================= BALL BEARING =================
    ((and go (= cat "BALL"))
     (progn
       (setq series (BRG:RunChoiceDialog dclid "brg_series" (list "60" "62" "63") "62"))
       (if (not series) (setq go nil))
       (if go (setq imode (BRG:RunChoiceDialog dclid "brg_inputmode" (list "S" "D") "S")))
       (if (not imode) (setq go nil))
       (if go
         (if (= imode "S")
           (progn
             (setq row (BRG:RunListDialog dclid (BRG:SeriesTable series) (strcat (BRG:SeriesName series) " series  KS B 2023") (list "d" "D" "B")))
             (if row (setq name (car row) dims (cdr row)))
           )
           (progn
             (setq dims (BRG:RunCustomDialog dclid))
             ;; 폭 B 까지 이름에 넣음 (v3.3 은 d x D 만 넣어 폭이 다른 직접입력이 기존 블록을 덮었음)
             (if dims (setq name (strcat "C" (BRG:Num->Str (nth 0 dims)) "x" (BRG:Num->Str (nth 1 dims))
                                         "x" (BRG:Num->Str (nth 2 dims)))))
           )
         )
       )
       (if (not dims) (setq go nil))
       (setq kind "BALL")
       (setq BRG:CurKind kind BRG:CurDims dims)   ; 미리보기용
       (if go (setq vt (BRG:RunViewDialog dclid name)))
       (if (not vt) (setq go nil))
     )
    )
    ;; ================= UNIT BEARING =================
    ((and go (= cat "UNIT"))
     (progn
       (setq unittype (BRG:RunChoiceDialog dclid "brg_unittype" (list "UCP" "UCF" "UCFL") "UCP"))
       (if (not unittype) (setq go nil))
       (if go (setq imode (BRG:RunChoiceDialog dclid "brg_inputmode" (list "S" "D") "S")))
       (if (not imode) (setq go nil))
       (cond
         ((= unittype "UCP")
          (setq tbl *BRG-UCP* tags (list "d" "L" "A" "J" "H") title "UCP Pillow Block  (KS/JIS 계열 실측 카탈로그)"
                labels (list "Bore d :" "Length L :" "Width A :" "Hole dia. N (근사) :" "Height H :" "Boss width B :"))
         )
         ((= unittype "UCF")
          (setq tbl *BRG-UCF* tags (list "d" "L" "J" "N" "A") title "UCF Square Flange  (KS/JIS 계열 실측 카탈로그)"
                labels (list "Bore d :" "Flange L :" "Bolt pitch J (square) :" "Hole dia. N :" "Depth A :" "Boss end A2 :"))
         )
         (T
          (setq tbl *BRG-UCFL* tags (list "d" "H" "L" "J" "N") title "UCFL Oval Flange  (KS/JIS 계열 실측 카탈로그)"
                labels (list "Bore d :" "Flange L(긴축) :" "Flange H(짧은축) :" "Hole dia. N :" "Bolt spacing J :" "Depth A :"))
         )
       )
       (if go
         (if (= imode "S")
           (progn
             (setq row (BRG:RunListDialog dclid tbl title tags))
             (if row (setq name (car row) dims (cdr row)))
           )
           (progn
             (setq dims (BRG:RunUnitCustomDialog dclid "brg_unitcustom" labels))
             (if dims
               (progn
                 ;; 이름 = 입력 6개 전부 (나머지 치수는 이 6개에서 계산되므로 같은 이름 = 같은 형상)
                 ;; v3.3 은 UCP-C25 처럼 bore 만 넣어 다른 직접입력 유닛이 기존 블록을 덮었음
                 (setq name (strcat unittype "-C" (BRG:CustomTag dims)))
                 (setq dims
                   (cond
                     ((= unittype "UCP") (BRG:ExpandUcpCustom dims))
                     ((= unittype "UCF") (BRG:ExpandUcfCustom dims))
                     (T (BRG:ExpandUcflCustom dims))
                   )
                 )
               )
             )
           )
         )
       )
       (if (not dims) (setq go nil))
       (setq kind unittype)
       (setq BRG:CurKind kind BRG:CurDims dims)   ; 미리보기용
       (if go (setq vt (BRG:RunUcpViewDialog dclid name)))
       (if (not vt) (setq go nil))
     )
    )
    (T (setq go nil))
  )

  (if dclid (unload_dialog dclid))
  (if go
    (progn
      (setq blk (BRG:BuildBlockName name vt))
      (BRG:MakeBlockAndInsert blk kind vt dims)
    )
    (princ "\n[SPBEARING] 종료되었습니다.")
  )
)

(defun BRG:Restore () (if BRG:OldCmdEcho (setvar "CMDECHO" BRG:OldCmdEcho)) (setq *error* BRG:OldError))
(defun BRG:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPBEARING 오류] " msg)))
  (BRG:Restore) (princ)
)
(defun C:SPBEARING (/ dclfile)
  (setq BRG:OldError *error* *error* BRG:Error)
  (setq BRG:OldCmdEcho (getvar "CMDECHO")) (setvar "CMDECHO" 0)
  (vl-catch-all-apply 'BRG:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v3.7)
  (if (setq dclfile (BRG:GetDCLPath "SPBearing.dcl"))
    (BRG:RunDialogFlow dclfile)
    (princ "\n[SPBEARING] SPBearing.dcl 을 찾지 못했습니다.")
  )
  (BRG:Restore) (princ)
)
(princ "\nSPBearing.lsp v3.8 로드 완료 - 명령어: SPBEARING (UCP/UCF/UCFL 3뷰, View Type 미리보기)")
(princ)
