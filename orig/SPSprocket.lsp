;;; ============================================================
;;; SPSprocket.lsp  v1 - SPROCKET류(체인 스프로킷, 간략도법) 블록 생성기
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPSPROCKET
;;; 파일   : SPSprocket.lsp + SPSprocket.dcl (같은 폴더, lsp 만 로드)
;;; 이름규칙: 함수 SPK:xxx / 전역변수 *SPK-xxx* / DCL 대화상자 spk_xxx
;;;
;;; 대상 : 롤러체인용 스프로킷 (KS B 1407 / ISO 606 롤러체인 규격 기준 피치 사용)
;;;
;;; 도면형태 : 기어와 같은 간략도법 - 이끝원(굵은 실선) / 피치원(적색 중심선)
;;;   / 이뿌리원(가는 실선) 3원. 실제 스프로킷 치형(ISO 606)은 그리지 않습니다.
;;;
;;; 계산 : 피치원지름 D = p / sin(180/N)  (표준식, N=잇수)
;;;        이끝원(근사) Da = D + 0.8p, 이뿌리원(근사) Df = D - 롤러지름
;;;        ※ Da/Df 는 근사값입니다. 정밀 치형은 ISO 606 계산식을 별도 확인하세요.
;;; ============================================================

(vl-load-com)

(setq *SPK-FOLDER*   "D:\\설계자료\\LISP\\")
(setq *SPK-BLKLAYER* "0")
(setq *SPK-CTRCOLOR* 1)
(setq *SPK-HIDCOLOR* 2)
(setq *SPK-LS*       1.0)

;; 롤러체인 표준 - KS B 1407 : (호칭 피치p 롤러지름dr)
(setq *SPK-CHAIN*
 '(
   ("25" 6.35  3.30) ("35" 9.525 5.08) ("40" 12.70 7.92) ("50" 15.875 10.16)
   ("60" 19.05 11.91) ("80" 25.40 15.88) ("100" 31.75 19.05) ("120" 38.10 22.23)
   ("140" 44.45 25.40)
  )
)

(defun SPK:Num->Str (v / s)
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

(defun SPK:Line (p1 p2 color)
  (entmake (append (list '(0 . "LINE") (cons 8 *SPK-BLKLAYER*)
    (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0)))
    (if color (list (cons 62 color)))))
)
(defun SPK:Circle (r color)
  (entmake (append (list '(0 . "CIRCLE") (cons 8 *SPK-BLKLAYER*) '(10 0.0 0.0 0.0) (cons 40 r))
    (if color (list (cons 62 color)))))
)
(defun SPK:Rect (x1 y1 x2 y2)
  (entmake (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *SPK-BLKLAYER*)
    '(100 . "AcDbPolyline") '(90 . 4) '(70 . 1)
    (cons 10 (list x1 y1)) (cons 10 (list x2 y1)) (cons 10 (list x2 y2)) (cons 10 (list x1 y2))))
)
(defun SPK:PatRanges (len pat s0 / res s i n d a1 a2)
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
(defun SPK:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (SPK:PatRanges (distance p1 p2) pat s0)
    (SPK:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color))
)
(defun SPK:Hidden (p1 p2) (SPK:PatLine p1 p2 (list (* 4.0 *SPK-LS*) (* 2.0 *SPK-LS*)) 0.0 *SPK-HIDCOLOR*))
(defun SPK:Center (p1 p2 / m pat s0)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *SPK-LS*)) (list 12.0 2.0 3.0 2.0))
        s0 (* -15.5 *SPK-LS*))
  (SPK:PatLine m p1 pat s0 *SPK-CTRCOLOR*)
  (SPK:PatLine m p2 pat s0 *SPK-CTRCOLOR*)
)
(defun SPK:CrossCenter (w h) (SPK:Center (list (- w) 0.0) (list w 0.0)) (SPK:Center (list 0.0 (- h)) (list 0.0 h)))

;; dims = (p dr N b bore) ; D/Da/Df 는 작도 시 계산
(defun SPK:Calc (dims / p dr N)
  (setq p (nth 0 dims) dr (nth 1 dims) N (nth 2 dims))
  (list (/ p (sin (/ pi N))) (+ (/ p (sin (/ pi N))) (* 0.8 p)) (- (/ p (sin (/ pi N))) dr))
)
(defun SPK:DrawFront (dims / c D Da Df bore)
  (setq c (SPK:Calc dims) D (nth 0 c) Da (nth 1 c) Df (nth 2 c) bore (nth 4 dims))
  (SPK:Circle (/ Da 2.0) nil)
  (SPK:Circle (/ D 2.0) *SPK-CTRCOLOR*)
  (SPK:Circle (/ Df 2.0) nil)
  (if (> bore 0.0) (SPK:Circle (/ bore 2.0) nil))
  (SPK:CrossCenter (/ Da 2.0) (/ Da 2.0))
)
(defun SPK:DrawSide (dims / c Da Df b bore h2)
  (setq c (SPK:Calc dims) Da (nth 1 c) Df (nth 2 c) b (nth 3 dims) bore (nth 4 dims))
  (setq h2 (/ Da 2.0))
  (SPK:Rect 0.0 (- h2) b h2)
  (SPK:Line (list 0.0 (/ Df 2.0)) (list b (/ Df 2.0)) nil)
  (SPK:Line (list 0.0 (/ Df -2.0)) (list b (/ Df -2.0)) nil)
  (if (> bore 0.0)
    (progn
      (SPK:Hidden (list 0.0 (/ bore 2.0)) (list b (/ bore 2.0)))
      (SPK:Hidden (list 0.0 (/ bore -2.0)) (list b (/ bore -2.0)))
    )
  )
  (SPK:Center (list 0.0 0.0) (list b 0.0))
)
(defun SPK:DrawByType (vt dims)
  (setq *SPK-LS* (max 1.0 (/ (nth 0 (SPK:Calc dims)) 60.0)))
  (if (= vt "F") (SPK:DrawFront dims) (SPK:DrawSide dims))
)

(defun SPK:BuildBlockName (chainName dims vt)
  (strcat "SPK-" chainName "-Z" (itoa (fix (nth 2 dims))) (if (= vt "F") "-F" "-T"))
)

(defun SPK:MakeBlockAndInsert (blkname vt dims / pt scl rot)
  (if (tblsearch "BLOCK" blkname) (princ (strcat "\n[" blkname "] 기존 블록을 현재 설정으로 갱신합니다.")))
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
    (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . "")))
  (SPK:DrawByType vt dims)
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

(setq SPK:Tmp nil SPK:CurrentKeys nil)
(defun SPK:GetDCLPath (fname) (cond ((findfile fname)) ((findfile (strcat *SPK-FOLDER* fname)))))
(defun SPK:FindSelected (keys / k) (foreach ky keys (if (and (not k) (= (get_tile ky) "1")) (setq k ky))) k)

(defun SPK:RunChoiceDialog (dclid dlgname keys defKey / stat result)
  (setq SPK:CurrentKeys keys SPK:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (set_tile defKey "1")
      (action_tile "accept" "(setq SPK:Tmp (SPK:FindSelected SPK:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (SPK:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPSPROCKET] 대화상자 " dlgname " 를 열 수 없습니다."))
  )
  result
)

(defun SPK:RunChainListDialog (dclid / stat result)
  (setq SPK:Tmp nil)
  (if (new_dialog "spk_chainlist" dclid)
    (progn
      (start_list "chainlist")
      (foreach r *SPK-CHAIN*
        (add_list (strcat "No." (car r) "   p " (SPK:Num->Str (nth 1 r)) "   dr " (SPK:Num->Str (nth 2 r)))))
      (end_list)
      (set_tile "chainlist" "0")
      (action_tile "chainlist" "(if (= $reason 4) (progn (setq SPK:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq SPK:Tmp (get_tile \"chainlist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (nth (atoi (if (and SPK:Tmp (/= SPK:Tmp "")) SPK:Tmp "0")) *SPK-CHAIN*)))
    )
  )
  result
)

(defun SPK:DimAccept (/ p dr N b bore msg D)
  (setq p (atof (get_tile "pitch")) dr (atof (get_tile "roller"))
        N (atof (get_tile "teeth")) b (atof (get_tile "face")) bore (atof (get_tile "bore")))
  (setq D (if (> N 0.0) (/ p (sin (/ pi N))) 0.0))
  (setq msg
    (cond
      ((<= p 0.0) "Chain pitch p must be greater than 0.")
      ((<= dr 0.0) "Roller diameter must be greater than 0.")
      ((< N 9.0) "Teeth count N must be 9 or more (권장 최소).")
      ((<= b 0.0) "Face width b must be greater than 0.")
      ((and (> bore 0.0) (>= bore (- D dr))) "Bore is too large for the root circle.")
    )
  )
  (if msg (set_tile "error" msg)
    (progn (setq SPK:Tmp (list p dr (fix (+ N 0.5)) b bore)) (done_dialog 1)))
)

(defun SPK:RunDimDialog (dclid pFixed drFixed caption / stat result)
  (setq SPK:Tmp nil)
  (if (new_dialog "spk_dims" dclid)
    (progn
      (set_tile "selname" caption)
      (if pFixed
        (progn (set_tile "pitch" (SPK:Num->Str pFixed)) (set_tile "roller" (SPK:Num->Str drFixed))
               (mode_tile "pitch" 1) (mode_tile "roller" 1))
        (progn (set_tile "pitch" "15.875") (set_tile "roller" "10.16"))
      )
      (set_tile "teeth" "20") (set_tile "face" "10") (set_tile "bore" "0")
      (action_tile "accept" "(SPK:DimAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result SPK:Tmp))
    )
  )
  result
)

(defun SPK:RunViewDialog (dclid caption / stat result)
  (setq SPK:Tmp nil)
  (if (new_dialog "spk_view" dclid)
    (progn
      (set_tile "selname2" caption) (set_tile "F" "1")
      (action_tile "accept" "(setq SPK:Tmp (SPK:FindSelected (list \"F\" \"S2\")))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result SPK:Tmp))
    )
  )
  result
)

(defun SPK:RunDialogFlow (dclfile / dclid go imode row chainName dims vt blk)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0) (progn (princ (strcat "\n[SPSPROCKET] DCL 로드 실패: " dclfile)) (setq go nil dclid nil)))
  (if go
    (progn
      (setq imode (SPK:RunChoiceDialog dclid "spk_inputmode" (list "S" "D") "S"))
      (if (not imode) (setq go nil))
    )
  )
  (if go
    (progn
      (if (= imode "S")
        (progn
          (setq row (SPK:RunChainListDialog dclid))
          (if row (setq chainName (strcat "No" (car row))))
        )
        (setq row nil chainName "CUSTOM")
      )
      (if (and (= imode "S") (not row)) (setq go nil))
    )
  )
  (if go
    (progn
      (setq dims (SPK:RunDimDialog dclid (if row (nth 1 row)) (if row (nth 2 row)) "ROLLER CHAIN SPROCKET"))
      (if (not dims) (setq go nil))
    )
  )
  (if go
    (progn
      (setq vt (SPK:RunViewDialog dclid (strcat chainName " Z" (itoa (nth 2 dims)))))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  (if go
    (progn
      (setq blk (SPK:BuildBlockName chainName dims vt))
      (SPK:MakeBlockAndInsert blk vt dims)
    )
    (princ "\n[SPSPROCKET] 종료되었습니다.")
  )
)

(defun SPK:Restore () (if SPK:OldCmdEcho (setvar "CMDECHO" SPK:OldCmdEcho)) (setq *error* SPK:OldError))
(defun SPK:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPSPROCKET 오류] " msg)))
  (SPK:Restore) (princ)
)
(defun C:SPSPROCKET (/ dclfile)
  (setq SPK:OldError *error* *error* SPK:Error)
  (setq SPK:OldCmdEcho (getvar "CMDECHO")) (setvar "CMDECHO" 0)
  (if (setq dclfile (SPK:GetDCLPath "SPSprocket.dcl"))
    (SPK:RunDialogFlow dclfile)
    (princ "\n[SPSPROCKET] SPSprocket.dcl 을 찾지 못했습니다.")
  )
  (SPK:Restore) (princ)
)
(princ "\nSPSprocket.lsp v1 로드 완료 - 명령어: SPSPROCKET (SPROCKET류)")
(princ)
