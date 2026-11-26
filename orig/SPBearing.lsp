;;; ============================================================
;;; SPBearing.lsp  v3.3 - BEARING류 블록 생성기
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
;;;   UCP       : Front(하우징 정면) / Top(베이스 평면, 볼트구멍 2개)
;;;   UCF/UCFL  : Front(플랜지 정면, 볼트구멍 표시) / Side(측면 프로파일)
;;;
;;; 주의
;;;   - UCP 치수는 여러 제조사(Asahi/FYH/NTN 계열) 카탈로그의 공통 대표값입니다.
;;;   - UCF/UCFL 치수는 UCP보다 신뢰도가 낮은 **근사식 기반 참고값**입니다
;;;     (플랜지 외경/볼트간격을 보어 지름에 비례하는 경험식으로 추정한 것으로,
;;;     실제 제조사 치수와 다를 수 있습니다). 발주 전 반드시 카탈로그 대조 필요.
;;;   - 하우징 형상은 라운드/필렛 없이 사각+원 간략 형태로 단순화했습니다.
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
   ("UCP205" 25 140 38 105 18 36.5 13 19 70  34.1 14.3)
   ("UCP206" 30 165 42 128 18 42.9 17 21 83  38.1 15.9)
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
   ("UCF205" 25 95  27.0 70  14 18 14 35.7 34.1 14.3)
   ("UCF206" 30 108 31.0 83  14 18 14 40.2 38.1 15.9)
   ("UCF207" 35 117 34.0 92  16 19 14 44.4 42.9 17.5)
   ("UCF208" 40 130 38.0 102 16 21 14 51.2 49.2 19.0)
   ("UCF209" 45 137 38.0 105 16 21 14 52.2 49.2 19.0)
   ("UCF210" 50 143 40.0 111 18 22 14 54.6 51.6 19.0)
   ("UCF211" 55 162 43.0 130 20 25 19 58.4 55.6 22.2)
   ("UCF212" 60 175 48.0 143 20 29 19 68.7 65.1 25.4)
   ("UCF213" 65 187 50.0 149 20 30 19 69.7 65.1 25.4)
   ("UCF214" 70 193 54.0 152 24 31 19 75.4 74.6 30.2)
   ("UCF215" 75 200 56.0 159 24 34 25 78.5 77.8 33.3)
   ("UCF216" 80 208 59.0 165 24 34 25 83.3 82.6 33.3)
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
   ("UCFL205" 25 68  130 27.0 99  14 16 14 35.7 34.1 14.3)
   ("UCFL206" 30 80  148 31.0 117 14 18 16 40.2 38.1 15.9)
   ("UCFL207" 35 90  161 34.0 130 16 19 16 44.4 42.9 17.5)
   ("UCFL208" 40 100 175 36.0 144 16 21 16 51.2 49.2 19.0)
   ("UCFL209" 45 108 188 38.0 148 16 22 19 52.2 49.2 19.0)
   ("UCFL210" 50 115 197 40.0 157 18 22 19 54.6 51.6 19.0)
   ("UCFL211" 55 130 224 43.0 184 20 25 19 58.4 55.6 22.2)
   ("UCFL212" 60 140 250 48.0 202 20 29 23 68.7 65.1 25.4)
   ("UCFL213" 65 155 258 50.0 210 24 30 23 69.7 65.1 25.4)
   ("UCFL214" 70 160 265 54.0 216 24 31 23 75.4 74.6 30.2)
   ("UCFL215" 75 165 275 56.0 225 24 34 25 78.5 77.8 33.3)
   ("UCFL216" 80 180 290 58.0 233 25 34 25 83.3 82.6 33.3)
   ("UCFL217" 85 190 305 63.0 248 26 36 23 87.6 85.7 34.1)
   ("UCFL218" 90 205 320 68.0 265 26 40 23 96.3 96.0 39.7)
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
(defun BRG:Hidden (p1 p2) (BRG:PatLine p1 p2 (list (* 4.0 *BRG-LS*) (* 2.0 *BRG-LS*)) 0.0 *BRG-HIDCOLOR*))
(defun BRG:Center (p1 p2 / m pat s0)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *BRG-LS*)) (list 12.0 2.0 3.0 2.0))
        s0 (* -15.5 *BRG-LS*))
  (BRG:PatLine m p1 pat s0 *BRG-CTRCOLOR*)
  (BRG:PatLine m p2 pat s0 *BRG-CTRCOLOR*)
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
;; 7-2a UCP 작도 : dims = (bore L Bw H A boltDia)
;;   기준점 : 베이스 밑면 중심
;; ------------------------------------------------------------
;; 슬롯(장공) 볼트 구멍 : 중심 (cx,cy), 긴 방향=X축, 전체길이 lenTot, 폭 wid
(defun BRG:SlotX (cx cy lenTot wid / r half)
  (setq r (/ wid 2.0) half (/ (- lenTot wid) 2.0))
  (if (< half 0.0) (setq half 0.0))
  (BRG:Line (list (- cx half) (+ cy r)) (list (+ cx half) (+ cy r)) nil)
  (BRG:Line (list (- cx half) (- cy r)) (list (+ cx half) (- cy r)) nil)
  (BRG:Arc (list (+ cx half) cy) r (- (/ pi 2.0)) (/ pi 2.0))
  (BRG:Arc (list (- cx half) cy) r (/ pi 2.0) (* 1.5 pi))
)

;; ------------------------------------------------------------
;; 7-2a UCP 작도 : dims = (bore L A J H1 H N N1 H2 B S)
;;   기준점 : 베이스 바닥면 중심
;; ------------------------------------------------------------
(defun BRG:DrawUcpFront (dims / bore L J H1 H N N1 insOD)
  (setq bore (nth 0 dims) L (nth 1 dims) J (nth 3 dims) H1 (nth 4 dims) H (nth 5 dims)
        N (nth 6 dims) N1 (nth 7 dims))
  (setq insOD (* 1.9 bore))
  ;; 베이스 : 폭 L, 높이 H1 (카탈로그 실측값)
  (BRG:Rect (/ L -2.0) 0.0 (/ L 2.0) H1)
  ;; 볼트 장공(슬롯) : 중심간격 J, 긴방향(N1) x 폭(N)
  (BRG:SlotX (/ J -2.0) (* 0.5 H1) N1 N)
  (BRG:SlotX (/ J  2.0) (* 0.5 H1) N1 N)
  ;; 하우징 넥 : 베이스 상면(H1)에서 축중심(H)까지
  (BRG:Rect (/ insOD -2.0) H1 (/ insOD 2.0) H)
  (BRG:Circle (list 0.0 H) (/ insOD 2.0) nil)
  (BRG:Circle (list 0.0 H) (/ (+ bore insOD) 4.0) *BRG-CTRCOLOR*)
  (BRG:Circle (list 0.0 H) (/ bore 2.0) nil)
  (BRG:Center (list (/ L -2.0) H) (list (/ L 2.0) H))
)
(defun BRG:DrawUcpTop (dims / bore L A J N N1 B insOD)
  (setq bore (nth 0 dims) L (nth 1 dims) A (nth 2 dims) J (nth 3 dims)
        N (nth 6 dims) N1 (nth 7 dims) B (nth 9 dims))
  (setq insOD (* 1.9 bore))
  (BRG:Rect (/ L -2.0) (/ A -2.0) (/ L 2.0) (/ A 2.0))
  (BRG:SlotX (/ J -2.0) 0.0 N1 N)
  (BRG:SlotX (/ J  2.0) 0.0 N1 N)
  ;; 하우징(보스) 평면 : 축방향(가로) 폭 B, 지름 insOD
  (BRG:Rect (/ B -2.0) (/ insOD -2.0) (/ B 2.0) (/ insOD 2.0))
  (BRG:Hidden (list (/ B -2.0) (/ bore -2.0)) (list (/ B 2.0) (/ bore -2.0)))
  (BRG:Hidden (list (/ B -2.0) (/ bore 2.0)) (list (/ B 2.0) (/ bore 2.0)))
  (BRG:Center (list (/ L -2.0) 0.0) (list (/ L 2.0) 0.0))
  (BRG:Center (list 0.0 (/ A -2.0)) (list 0.0 (/ A 2.0)))
)
(defun BRG:DrawUcpSide (dims / bore A H1 H N1 H2 B S insOD)
  (setq bore (nth 0 dims) A (nth 2 dims) H1 (nth 4 dims) H (nth 5 dims)
        H2 (nth 8 dims) B (nth 9 dims) S (nth 10 dims))
  (setq insOD (* 1.9 bore))
  ;; 베이스 : 폭 A(축방향에 수직한 베이스 폭), 높이 H1
  (BRG:Rect (/ A -2.0) 0.0 (/ A 2.0) H1)
  ;; 두 볼트가 이 방향에서는 겹쳐 보임 -> 은선 1개
  (BRG:Hidden (list 0.0 0.0) (list 0.0 H1))
  (BRG:Rect (/ B -2.0) H1 (/ B 2.0) H)
  (BRG:Circle (list 0.0 H) (/ insOD 2.0) nil)
  (BRG:Circle (list 0.0 H) (/ (+ bore insOD) 4.0) *BRG-CTRCOLOR*)
  (BRG:Circle (list 0.0 H) (/ bore 2.0) nil)
  ;; 상단 캐/그리스니플 자리(S 치수) 개략 표시
  (if (and S (> S 0.0) (> H2 H)) (BRG:Rect (/ S -2.0) H (/ S 2.0) H2))
  (BRG:Center (list (/ A -2.0) H) (list (/ A 2.0) H))
)

;; ------------------------------------------------------------
;; 7-2b UCF 작도 : dims = (bore L A J A1 A2 N A3 B S)
;;   기준점 : 플랜지 면 중심(축 중심) / 측면럌협 깊이방향 왼쪽 끝
;; ------------------------------------------------------------
(defun BRG:DrawUcfFront (dims / bore L J N insOD half hc i ang)
  (setq bore (nth 0 dims) L (nth 1 dims) J (nth 3 dims) N (nth 6 dims))
  (setq insOD (* 1.9 bore) half (/ L 2.0) hc (- half (* 0.30 L)))
  ;; 사각(모서 컷) 플랜지 외곽선 - 실제 UCF는 정사각형에 가깜운 형태
  (BRG:Poly (list
    (list hc half) (list half hc) (list half (- hc)) (list hc (- half))
    (list (- hc) (- half)) (list (- half) (- hc)) (list (- half) hc) (list (- hc) half)
  ))
  (setq i 0)
  (repeat 4
    (setq ang (+ (/ pi 4.0) (* i (/ pi 2.0))))
    (BRG:Circle (polar '(0.0 0.0) ang (/ J 2.0)) (/ N 2.0) nil)
    (setq i (1+ i))
  )
  (BRG:Circle '(0.0 0.0) (/ insOD 2.0) nil)
  (BRG:Circle '(0.0 0.0) (/ bore 2.0) nil)
  (BRG:CrossCenter half half)
)
(defun BRG:DrawUcfSide (dims / bore L A A1 A2 A3 insOD plateT)
  (setq bore (nth 0 dims) L (nth 1 dims) A (nth 2 dims) A1 (nth 4 dims) A2 (nth 5 dims) A3 (nth 7 dims))
  (setq insOD (* 1.9 bore) plateT (* 0.35 A1))
  ;; 플랜지 판(폭 L) - 칼라(폭 A3) - 보스(지름 insOD) 순으로 단계 형상
  (BRG:Rect 0.0 (/ L -2.0) plateT (/ L 2.0))
  (BRG:Rect plateT (/ A3 -2.0) A1 (/ A3 2.0))
  (BRG:Rect A1 (/ insOD -2.0) A2 (/ insOD 2.0))
  (BRG:Hidden (list 0.0 0.0) (list A 0.0))
  (BRG:Center (list (* -0.1 A) 0.0) (list (* 1.1 A) 0.0))
)
;; 정사각(4줄 대칭) 플랜지는 어느 쪽에서 봐도 측면 형상이 같아야 정상입니다(Top=Side)
(defun BRG:DrawUcfTop (dims) (BRG:DrawUcfSide dims))

;; ------------------------------------------------------------
;; 7-2c UCFL 작도 : dims = (bore H L A J A1 A2 N A6 B S)
;;   H=짧은축(폭), L=긴축(길이) - Side(H방향)와 Top(L방향)이 서로 다릅(타원이라 비대칭)
;; ------------------------------------------------------------
(defun BRG:DrawUcflFront (dims / bore H L J N insOD r hs)
  (setq bore (nth 0 dims) H (nth 1 dims) L (nth 2 dims) J (nth 4 dims) N (nth 7 dims))
  (setq insOD (* 1.9 bore) r (/ H 2.0) hs (/ (- L H) 2.0))
  ;; 오벌(스타디움) 플랜지 외곽선 : 직선 2개 + 양끝 반원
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
(defun BRG:DrawUcflSide (dims / bore L A A1 A2 A6 insOD plateT)
  (setq bore (nth 0 dims) L (nth 2 dims) A (nth 3 dims) A1 (nth 5 dims) A2 (nth 6 dims) A6 (nth 8 dims))
  (setq insOD (* 1.9 bore) plateT (* 0.35 A1))
  ;; 긴축(L) 방향에서 보므로 플랜지 판 폭 = L로 보임
  (BRG:Rect 0.0 (/ L -2.0) plateT (/ L 2.0))
  (BRG:Rect plateT (/ A6 -2.0) A1 (/ A6 2.0))
  (BRG:Rect A1 (/ insOD -2.0) A2 (/ insOD 2.0))
  (BRG:Hidden (list 0.0 0.0) (list A 0.0))
  (BRG:Center (list (* -0.1 A) 0.0) (list (* 1.1 A) 0.0))
)
(defun BRG:DrawUcflTop (dims / bore H A A1 A2 A6 insOD plateT)
  (setq bore (nth 0 dims) H (nth 1 dims) A (nth 3 dims) A1 (nth 5 dims) A2 (nth 6 dims) A6 (nth 8 dims))
  (setq insOD (* 1.9 bore) plateT (* 0.35 A1))
  ;; 짧은축(H) 방향에서 보므로 플랜지 판 폭 = H로 보임 (Side와 구별되는 포인트)
  (BRG:Rect 0.0 (/ H -2.0) plateT (/ H 2.0))
  (BRG:Rect plateT (/ A6 -2.0) A1 (/ A6 2.0))
  (BRG:Rect A1 (/ insOD -2.0) A2 (/ insOD 2.0))
  (BRG:Hidden (list 0.0 0.0) (list A 0.0))
  (BRG:Center (list (* -0.1 A) 0.0) (list (* 1.1 A) 0.0))
)

;; ------------------------------------------------------------
;; 직접입력(간이) 모드용 : 6개 입력값 -> 전체 dims 로 확장(근사 비율)
;; ------------------------------------------------------------
(defun BRG:ExpandUcpCustom (v / bore L A N H B J H1 N1 H2 S)
  (setq bore (nth 0 v) L (nth 1 v) A (nth 2 v) N (nth 3 v) H (nth 4 v) B (nth 5 v))
  (setq J (* 0.75 L) H1 (* 0.30 H) N1 (* 1.4 N) H2 (+ H (* 0.30 H1)) S (* 0.5 N))
  (list bore L A J H1 H N N1 H2 B S)
)
(defun BRG:ExpandUcfCustom (v / bore L J N A A2 A1 A3)
  (setq bore (nth 0 v) L (nth 1 v) J (nth 2 v) N (nth 3 v) A (nth 4 v) A2 (nth 5 v))
  (setq A1 (* 0.35 A) A3 (* 0.9 J))
  (list bore L A J A1 A2 N A3 0.0 0.0)
)
(defun BRG:ExpandUcflCustom (v / bore L H N J A A2 A1 A6)
  (setq bore (nth 0 v) L (nth 1 v) H (nth 2 v) N (nth 3 v) J (nth 4 v) A (nth 5 v))
  (setq A1 (* 0.35 A) A2 (* 0.75 A) A6 (* 0.9 H))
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

(defun BRG:RunViewDialog (dclid caption / stat result)
  (setq BRG:Tmp nil)
  (if (new_dialog "brg_view" dclid)
    (progn
      (set_tile "selname2" caption) (set_tile "F" "1")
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
             (if dims (setq name (strcat "C" (BRG:Num->Str (nth 0 dims)) "x" (BRG:Num->Str (nth 1 dims)))))
           )
         )
       )
       (if (not dims) (setq go nil))
       (setq kind "BALL")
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
                labels (list "Bore d :" "Flange L :" "Bolt circle J :" "Hole dia. N :" "Depth A :" "Boss end A2 :"))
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
                 (setq dims
                   (cond
                     ((= unittype "UCP") (BRG:ExpandUcpCustom dims))
                     ((= unittype "UCF") (BRG:ExpandUcfCustom dims))
                     (T (BRG:ExpandUcflCustom dims))
                   )
                 )
                 (setq name (strcat unittype "-C" (BRG:Num->Str (nth 0 dims))))
               )
             )
           )
         )
       )
       (if (not dims) (setq go nil))
       (setq kind unittype)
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
  (if (setq dclfile (BRG:GetDCLPath "SPBearing.dcl"))
    (BRG:RunDialogFlow dclfile)
    (princ "\n[SPBEARING] SPBearing.dcl 을 찾지 못했습니다.")
  )
  (BRG:Restore) (princ)
)
(princ "\nSPBearing.lsp v3.3 로드 완료 - 명령어: SPBEARING (UCP/UCF/UCFL 실측 카탈로그 반영, 3뷰(Front/Side/Top), UCP 볼트 장공 반영)")
(princ)
