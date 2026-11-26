;;; ============================================================
;;; SPChain.lsp  v1 - CHAIN류(롤러체인, 간략 반복 패턴) 블록 생성기
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPCHAIN
;;; 파일   : SPChain.lsp + SPChain.dcl (같은 폴더, lsp 만 로드)
;;; 이름규칙: 함수 CHN:xxx / 전역변수 *CHN-xxx* / DCL 대화상자 chn_xxx
;;;
;;; 대상 : 롤러체인 (KS B 1407 / ISO 606) - 단열 기준, 복열/삼열은 미포함
;;;
;;; 도면형태
;;;   Side(측면, 길이 L) : 피치 간격으로 롤러(원) + 링크 플레이트(상하 실선)를
;;;                        반복 작도 (SPPipe 의 길이 패턴 방식과 동일한 원리)
;;;   Section(단면)      : 롤러 1개 + 핀(은선 원)만 간략 표시
;;;
;;; 주의 : 실제 부시/핀 치수, 내·외 링크판 정밀 외형은 단순화했습니다.
;;;        전동 설계용 상세 도면에는 제조사 카탈로그 치수를 반영하세요.
;;; ============================================================

(vl-load-com)

(setq *CHN-FOLDER*   "D:\\설계자료\\LISP\\")
(setq *CHN-BLKLAYER* "0")
(setq *CHN-CTRCOLOR* 1)
(setq *CHN-HIDCOLOR* 2)
(setq *CHN-LS*       1.0)

;; 롤러체인 표준 - KS B 1407 : (호칭 피치p 롤러지름dr 핀지름(근사) 플레이트높이(근사))
(setq *CHN-CHAIN*
 '(
   ("25" 6.35  3.30 2.31 6.0)   ("35" 9.525 5.08 3.59 9.0)
   ("40" 12.70 7.92 3.97 12.0)  ("50" 15.875 10.16 5.09 15.0)
   ("60" 19.05 11.91 5.96 18.0) ("80" 25.40 15.88 7.94 24.0)
   ("100" 31.75 19.05 9.54 30.0) ("120" 38.10 22.23 11.11 36.0)
   ("140" 44.45 25.40 12.71 42.0)
  )
)

(defun CHN:Num->Str (v / s)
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

(defun CHN:Line (p1 p2 color)
  (entmake (append (list '(0 . "LINE") (cons 8 *CHN-BLKLAYER*)
    (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0)))
    (if color (list (cons 62 color)))))
)
(defun CHN:Circle (ctr r color)
  (entmake (append (list '(0 . "CIRCLE") (cons 8 *CHN-BLKLAYER*)
    (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r))
    (if color (list (cons 62 color)))))
)
(defun CHN:PatRanges (len pat s0 / res s i n d a1 a2)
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
(defun CHN:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (CHN:PatRanges (distance p1 p2) pat s0)
    (CHN:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color))
)
(defun CHN:Hidden (p1 p2) (CHN:PatLine p1 p2 (list (* 4.0 *CHN-LS*) (* 2.0 *CHN-LS*)) 0.0 *CHN-HIDCOLOR*))
(defun CHN:Center (p1 p2 / m pat s0)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *CHN-LS*)) (list 12.0 2.0 3.0 2.0))
        s0 (* -15.5 *CHN-LS*))
  (CHN:PatLine m p1 pat s0 *CHN-CTRCOLOR*)
  (CHN:PatLine m p2 pat s0 *CHN-CTRCOLOR*)
)

;; dims = (p dr pin h)
;; Side : 롤러(원) 반복 + 상하 링크 플레이트 실선 + 중심선
(defun CHN:DrawSide (dims L / p dr h n i x)
  (setq p (nth 0 dims) dr (nth 1 dims) h (nth 3 dims))
  (setq n (max 1 (fix (+ (/ L p) 0.5))))
  (CHN:Line (list 0.0 (/ h 2.0)) (list (* n p) (/ h 2.0)) nil)
  (CHN:Line (list 0.0 (/ h -2.0)) (list (* n p) (/ h -2.0)) nil)
  (setq i 0)
  (while (<= i n)
    (setq x (* i p))
    (CHN:Circle (list x 0.0) (/ dr 2.0) nil)
    (setq i (1+ i))
  )
  (CHN:Center (list 0.0 0.0) (list (* n p) 0.0))
)

;; Section : 롤러 1개 + 핀(은선 원)
(defun CHN:DrawSection (dims / dr pin)
  (setq dr (nth 1 dims) pin (nth 2 dims))
  (CHN:Circle (list 0.0 0.0) (/ dr 2.0) nil)
  (CHN:Circle (list 0.0 0.0) (/ pin 2.0) *CHN-HIDCOLOR*)
  (CHN:Center (list (/ dr -2.0) 0.0) (list (/ dr 2.0) 0.0))
  (CHN:Center (list 0.0 (/ dr -2.0)) (list 0.0 (/ dr 2.0)))
)

(defun CHN:DrawByType (vt dims L)
  (setq *CHN-LS* (max 0.5 (/ (nth 0 dims) 20.0)))
  (if (= vt "S2") (CHN:DrawSection dims) (CHN:DrawSide dims L))
)

(defun CHN:BuildBlockName (name vt L)
  (strcat "CHN-" name (if (= vt "S2") "-SEC" (strcat "-L" (CHN:Num->Str L))))
)

(defun CHN:MakeBlockAndInsert (blkname vt dims L / pt scl rot)
  (if (tblsearch "BLOCK" blkname) (princ (strcat "\n[" blkname "] 기존 블록을 현재 설정으로 갱신합니다.")))
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
    (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . "")))
  (CHN:DrawByType vt dims L)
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

(setq CHN:Tmp nil CHN:CurrentKeys nil)
(defun CHN:GetDCLPath (fname) (cond ((findfile fname)) ((findfile (strcat *CHN-FOLDER* fname)))))
(defun CHN:FindSelected (keys / k) (foreach ky keys (if (and (not k) (= (get_tile ky) "1")) (setq k ky))) k)

(defun CHN:RunChoiceDialog (dclid dlgname keys defKey / stat result)
  (setq CHN:CurrentKeys keys CHN:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (set_tile defKey "1")
      (action_tile "accept" "(setq CHN:Tmp (CHN:FindSelected CHN:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (CHN:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPCHAIN] 대화상자 " dlgname " 를 열 수 없습니다."))
  )
  result
)

(defun CHN:RunChainListDialog (dclid / stat result)
  (setq CHN:Tmp nil)
  (if (new_dialog "chn_chainlist" dclid)
    (progn
      (start_list "chainlist")
      (foreach r *CHN-CHAIN*
        (add_list (strcat "No." (car r) "   p " (CHN:Num->Str (nth 1 r)) "   dr " (CHN:Num->Str (nth 2 r)))))
      (end_list)
      (set_tile "chainlist" "0")
      (action_tile "chainlist" "(if (= $reason 4) (progn (setq CHN:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq CHN:Tmp (get_tile \"chainlist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (nth (atoi (if (and CHN:Tmp (/= CHN:Tmp "")) CHN:Tmp "0")) *CHN-CHAIN*)))
    )
  )
  result
)

(defun CHN:CustomAccept (/ p dr pin h msg)
  (setq p (atof (get_tile "pitch")) dr (atof (get_tile "roller"))
        pin (atof (get_tile "pindia")) h (atof (get_tile "platewidth")))
  (setq msg
    (cond
      ((<= p 0.0) "Pitch p must be greater than 0.")
      ((or (<= dr 0.0) (>= dr p)) "Roller dia. must be 0 < dr < p.")
      ((or (<= pin 0.0) (>= pin dr)) "Pin dia. must be 0 < pin < roller dia.")
      ((<= h 0.0) "Plate width must be greater than 0.")
    )
  )
  (if msg (set_tile "error" msg)
    (progn (setq CHN:Tmp (list p dr pin h)) (done_dialog 1)))
)
(defun CHN:RunCustomDialog (dclid / stat result)
  (setq CHN:Tmp nil)
  (if (new_dialog "chn_custom" dclid)
    (progn
      (set_tile "pitch" "15.875") (set_tile "roller" "10.16")
      (set_tile "pindia" "5.09") (set_tile "platewidth" "15")
      (action_tile "accept" "(CHN:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result CHN:Tmp))
    )
  )
  result
)

(defun CHN:ViewAccept (/ vt L)
  (setq vt (CHN:FindSelected (list "T2" "S2")) L (atof (get_tile "length")))
  (if (and (= vt "T2") (<= L 0.0))
    (set_tile "error" "Length L must be greater than 0.")
    (progn (setq CHN:Tmp (list vt L)) (done_dialog 1))
  )
)
(defun CHN:UpdateLenMode () (mode_tile "length" (if (= (CHN:FindSelected (list "T2" "S2")) "S2") 1 0)))
(defun CHN:RunViewDialog (dclid caption / stat result)
  (setq CHN:Tmp nil)
  (if (new_dialog "chn_view" dclid)
    (progn
      (set_tile "selname2" caption) (set_tile "T2" "1") (set_tile "length" "300")
      (CHN:UpdateLenMode)
      (action_tile "T2" "(CHN:UpdateLenMode)")
      (action_tile "S2" "(CHN:UpdateLenMode)")
      (action_tile "accept" "(CHN:ViewAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (and (= stat 1) CHN:Tmp (car CHN:Tmp)) (setq result CHN:Tmp))
    )
  )
  result
)

(defun CHN:RunDialogFlow (dclfile / dclid go imode row name dims vt L blk)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0) (progn (princ (strcat "\n[SPCHAIN] DCL 로드 실패: " dclfile)) (setq go nil dclid nil)))
  (if go
    (progn
      (setq imode (CHN:RunChoiceDialog dclid "chn_inputmode" (list "S" "D") "S"))
      (if (not imode) (setq go nil))
    )
  )
  (if go
    (progn
      (if (= imode "S")
        (progn
          (setq row (CHN:RunChainListDialog dclid))
          (if row (setq name (strcat "No" (car row)) dims (cdr row)))
        )
        (progn
          (setq dims (CHN:RunCustomDialog dclid))
          (if dims (setq name "CUSTOM"))
        )
      )
      (if (not dims) (setq go nil))
    )
  )
  (if go
    (progn
      (setq vt (CHN:RunViewDialog dclid name))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  (if go
    (progn
      (setq L (if (= (car vt) "S2") nil (cadr vt)))
      (setq blk (CHN:BuildBlockName name (car vt) L))
      (CHN:MakeBlockAndInsert blk (car vt) dims L)
    )
    (princ "\n[SPCHAIN] 종료되었습니다.")
  )
)

(defun CHN:Restore () (if CHN:OldCmdEcho (setvar "CMDECHO" CHN:OldCmdEcho)) (setq *error* CHN:OldError))
(defun CHN:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPCHAIN 오류] " msg)))
  (CHN:Restore) (princ)
)
(defun C:SPCHAIN (/ dclfile)
  (setq CHN:OldError *error* *error* CHN:Error)
  (setq CHN:OldCmdEcho (getvar "CMDECHO")) (setvar "CMDECHO" 0)
  (if (setq dclfile (CHN:GetDCLPath "SPChain.dcl"))
    (CHN:RunDialogFlow dclfile)
    (princ "\n[SPCHAIN] SPChain.dcl 을 찾지 못했습니다.")
  )
  (CHN:Restore) (princ)
)
(princ "\nSPChain.lsp v1 로드 완료 - 명령어: SPCHAIN (CHAIN류)")
(princ)
