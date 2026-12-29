;;; ============================================================
;;; SPGear.lsp  v1.4 - GEAR류(평기어, 간략도법) 표준부품 블록 생성기
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPGEAR
;;; 파일   : SPGear.lsp + SPGear.dcl  (같은 폴더, APPLOAD 로 lsp 만 로드)
;;; 이름규칙: 함수 GER:xxx / 전역변수 *GER-xxx* / DCL 대화상자 ger_xxx
;;;           (다른 모듈과 완전히 독립 -> 로드 순서 무관)
;;;
;;; 대상 : 평기어(spur gear) 1종만 (헬리컬/베벨/웜은 미포함)
;;; 압력각 20도 고정, 어덴덤 1.0m, 디덴덤 1.25m (표준 전위 없음 기준)
;;;
;;; 도면형태 : KS B 0002 / ISO 2203 기어 간략도법 - 실제 이(치형) 형상을 그리지 않음
;;;   Front(축 방향, 원형)      : 이끝원(굵은 실선) / 피치원(적색 1점쇄선) / 이뿌리원(가는 실선, 녹색)
;;;   Side(측면, 단면하지 않음) : 외형(굵은 실선) / 피치선(적색 1점쇄선) / 이뿌리선(가는 실선, 녹색)
;;;
;;; 주의 : 실제 인벌류트 치형/전위계수/키홈은 포함하지 않습니다.
;;;        발주·가공 도면에는 정식 치형 계산과 키홈 규격을 별도 반영하세요.
;;;
;;; v1.1 (2026-11-13) : 측면도 피치선 추가, 이뿌리원/이뿌리선을 외형선과 같은 굵은 선에서
;;;   가는 실선으로 (ISO 2203)
;;; v1.2 (2026-11-15) : View Type 대화상자 미리보기 (SPPreview.lsp)
;;;   v1.3 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   v1.4 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*GER-LTS*)
;;; ============================================================

(vl-load-com)

(setq *GER-FOLDER*   "D:\\설계자료\\LISP\\")
(setq *GER-BLKLAYER* "0")
(setq *GER-CTRCOLOR* 1)   ; 중심선 적색
(setq *GER-HIDCOLOR* 2)   ; 은선 노랑
(setq *GER-THNCOLOR* 3)   ; 가는 실선(이뿌리원) 녹색 - SPBolt/SPTap/SPSprocket 과 같음
(setq *GER-LS*       1.0)

;; 표준 모듈 - KS B 0102 (1계열)
(setq *GER-MODULE*
 '(("0.5" 0.5) ("0.8" 0.8) ("1" 1.0) ("1.25" 1.25) ("1.5" 1.5) ("2" 2.0)
   ("2.5" 2.5) ("3" 3.0) ("4" 4.0) ("5" 5.0) ("6" 6.0) ("8" 8.0)
   ("10" 10.0) ("12" 12.0) ("16" 16.0) ("20" 20.0)
  )
)

(defun GER:Num->Str (v / s)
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

(defun GER:Line (p1 p2 color)
  (entmake (append (list '(0 . "LINE") (cons 8 *GER-BLKLAYER*)
    (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0)))
    (if color (list (cons 62 color)))))
)
(defun GER:Circle (r color)
  (entmake (append (list '(0 . "CIRCLE") (cons 8 *GER-BLKLAYER*) '(10 0.0 0.0 0.0) (cons 40 r))
    (if color (list (cons 62 color)))))
)
(defun GER:Rect (x1 y1 x2 y2)
  (entmake (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *GER-BLKLAYER*)
    '(100 . "AcDbPolyline") '(90 . 4) '(70 . 1)
    (cons 10 (list x1 y1)) (cons 10 (list x2 y1)) (cons 10 (list x2 y2)) (cons 10 (list x1 y2))))
)
(defun GER:PatRanges (len pat s0 / res s i n d a1 a2)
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
(defun GER:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (GER:PatRanges (distance p1 p2) pat s0)
    (GER:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color))
)
(defun GER:HiddenPat (p1 p2) (GER:PatLine p1 p2 (list (* 4.0 *GER-LS*) (* 2.0 *GER-LS*)) 0.0 *GER-HIDCOLOR*))
(defun GER:CenterPat (p1 p2 / m pat s0)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *GER-LS*)) (list 12.0 2.0 3.0 2.0))
        s0 (* -15.5 *GER-LS*))
  (GER:PatLine m p1 pat s0 *GER-CTRCOLOR*)
  (GER:PatLine m p2 pat s0 *GER-CTRCOLOR*)
)
;; ---- 은선·중심선 한 줄 작도 (v1.3) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *GER-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *GER-LTS* 0.2)   ; v1.4 : 0.03 -> 0.2
(setq *GER-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *GER-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun GER:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *GER-CTRLAYER* 1 "CENTER") (list *GER-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun GER:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *GER-LTS*)))) T))
)
(defun GER:LtLine (p1 p2 lt lay)
  (GER:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun GER:Hidden (p1 p2)
  (if (not (GER:LtLine p1 p2 "HIDDEN" *GER-HIDLAYER*)) (GER:HiddenPat p1 p2))
)
(defun GER:Center (p1 p2)
  (if (not (GER:LtLine p1 p2 "CENTER" *GER-CTRLAYER*)) (GER:CenterPat p1 p2))
)
(defun GER:CrossCenter (w h) (GER:Center (list (- w) 0.0) (list w 0.0)) (GER:Center (list 0.0 (- h)) (list 0.0 h)))

;; dims = (m z b bore)
(defun GER:DrawFront (dims / m z d da df bore)
  (setq m (nth 0 dims) z (nth 1 dims) bore (nth 3 dims))
  (setq d (* m z) da (+ d (* 2.0 m)) df (- d (* 2.5 m)))
  (GER:Circle (/ da 2.0) nil)
  (GER:Circle (/ d 2.0) *GER-CTRCOLOR*)
  (GER:Circle (/ df 2.0) *GER-THNCOLOR*)
  (if (> bore 0.0) (GER:Circle (/ bore 2.0) nil))
  (GER:CrossCenter (/ da 2.0) (/ da 2.0))
)
;; 측면도(단면하지 않음) : 외형 굵은 선, 피치선 1점쇄선, 이뿌리선 가는 실선
(defun GER:DrawSide (dims / m z d da df b bore h2)
  (setq m (nth 0 dims) z (nth 1 dims) b (nth 2 dims) bore (nth 3 dims))
  (setq d (* m z) da (+ d (* 2.0 m)) df (- d (* 2.5 m)))
  (setq h2 (/ da 2.0))
  (GER:Rect 0.0 (- h2) b h2)
  (GER:Center (list 0.0 (/ d 2.0)) (list b (/ d 2.0)))
  (GER:Center (list 0.0 (/ d -2.0)) (list b (/ d -2.0)))
  (GER:Line (list 0.0 (/ df 2.0)) (list b (/ df 2.0)) *GER-THNCOLOR*)
  (GER:Line (list 0.0 (/ df -2.0)) (list b (/ df -2.0)) *GER-THNCOLOR*)
  (if (> bore 0.0)
    (progn
      (GER:Hidden (list 0.0 (/ bore 2.0)) (list b (/ bore 2.0)))
      (GER:Hidden (list 0.0 (/ bore -2.0)) (list b (/ bore -2.0)))
    )
  )
  (GER:Center (list 0.0 0.0) (list b 0.0))
)
(defun GER:DrawByType (vt dims)
  (setq *GER-LS* (max 1.0 (/ (* (nth 0 dims) (nth 1 dims)) 60.0)))
  (if (= vt "F") (GER:DrawFront dims) (GER:DrawSide dims))
)

;; 이름에 작도에 쓰이는 값(m z b bore)을 모두 넣는다 - 같은 이름 = 같은 형상
;; (v1 은 b, bore 가 빠져 같은 m/z 의 다른 기어를 넣으면 기존 삽입 블록이 바뀌었음)
;; 예) GEAR-M2-Z20-B20-F , 축구멍 있으면 GEAR-M2-Z20-B20-H15-F
(defun GER:BuildBlockName (dims vt)
  (strcat "GEAR-M" (GER:Num->Str (nth 0 dims)) "-Z" (itoa (fix (nth 1 dims)))
          "-B" (GER:Num->Str (nth 2 dims))
          (if (> (nth 3 dims) 0.0) (strcat "-H" (GER:Num->Str (nth 3 dims))) "")
          (if (= vt "F") "-F" "-T"))
)

(defun GER:MakeBlockAndInsert (blkname vt dims / pt scl rot)
  (if (tblsearch "BLOCK" blkname) (princ (strcat "\n[" blkname "] 기존 블록을 현재 설정으로 갱신합니다.")))
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
    (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . "")))
  (GER:DrawByType vt dims)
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

(setq GER:Tmp nil GER:CurrentKeys nil)
(defun GER:GetDCLPath (fname) (cond ((findfile fname)) ((findfile (strcat *GER-FOLDER* fname)))))
(defun GER:FindSelected (keys / k) (foreach ky keys (if (and (not k) (= (get_tile ky) "1")) (setq k ky))) k)

(defun GER:RunChoiceDialog (dclid dlgname keys defKey / stat result)
  (setq GER:CurrentKeys keys GER:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (set_tile defKey "1")
      (action_tile "accept" "(setq GER:Tmp (GER:FindSelected GER:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result (cond (GER:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPGEAR] 대화상자 " dlgname " 를 열 수 없습니다."))
  )
  result
)

(defun GER:RunModuleListDialog (dclid / stat result)
  (setq GER:Tmp nil)
  (if (new_dialog "ger_modlist" dclid)
    (progn
      (start_list "modlist")
      (foreach r *GER-MODULE* (add_list (car r)))
      (end_list)
      (set_tile "modlist" "0")
      (action_tile "modlist" "(if (= $reason 4) (progn (setq GER:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq GER:Tmp (get_tile \"modlist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (cadr (nth (atoi (if (and GER:Tmp (/= GER:Tmp "")) GER:Tmp "0")) *GER-MODULE*))))
    )
  )
  result
)

;; 치수 입력(공통) : m 은 이미 정해졌거나 여기서 직접입력, z/b/bore 는 항상 입력
(defun GER:DimAccept (/ mv z b bore msg)
  (setq mv (atof (get_tile "modval")) z (atof (get_tile "teeth"))
        b (atof (get_tile "face")) bore (atof (get_tile "bore")))
  (setq msg
    (cond
      ((<= mv 0.0) "Module m must be greater than 0.")
      ((< z 5.0) "Teeth count z must be 5 or more (권장 최소).")
      ((<= b 0.0) "Face width b must be greater than 0.")
      ((and (> bore 0.0) (>= bore (- (* mv z) (* 2.5 mv)))) "Bore is too large for the root circle.")
    )
  )
  (if msg (set_tile "error" msg)
    (progn (setq GER:Tmp (list mv (fix (+ z 0.5)) b bore)) (done_dialog 1)))
)

(defun GER:RunDimDialog (dclid mFixed caption / stat result)
  (setq GER:Tmp nil)
  (if (new_dialog "ger_dims" dclid)
    (progn
      (set_tile "selname" caption)
      (if mFixed
        (progn (set_tile "modval" (GER:Num->Str mFixed)) (mode_tile "modval" 1))
        (set_tile "modval" "2")
      )
      (set_tile "teeth" "20") (set_tile "face" "20") (set_tile "bore" "0")
      (action_tile "accept" "(GER:DimAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result GER:Tmp))
    )
  )
  result
)

;; ---- 뷰 미리보기 : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; 블록 작도 인자 = (vt dims), GER:CurDims 는 흐름이 대화상자 전에 넣음
(defun GER:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *GER-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 치수 가운데 가장 큰 수(이폭·잇수 ...)가 *SPV-MAXLEN* 을 넘으면 빈 그림 (오타로 대화상자가 오래 멈추지 않게)
(defun GER:Preview (/ vt)
  (if (GER:PvReady)
    (if (and (setq vt (GER:FindSelected (list "F" "S2"))) (not (SPV:TooLong (SPV:Extent GER:CurDims))))
      (SPV:Show "preview" 'GER:DrawByType (list vt GER:CurDims))
      (SPV:Show "preview" nil nil)
    )
  )
)

(defun GER:RunViewDialog (dclid caption / stat result)
  (setq GER:Tmp nil)
  (if (new_dialog "ger_view" dclid)
    (progn
      (set_tile "selname2" caption) (set_tile "F" "1")
      (action_tile "F" "(GER:Preview)") (action_tile "S2" "(GER:Preview)")
      (GER:Preview)
      (action_tile "accept" "(setq GER:Tmp (GER:FindSelected (list \"F\" \"S2\")))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result GER:Tmp))
    )
  )
  result
)

(defun GER:RunDialogFlow (dclfile / dclid go imode mFixed dims vt blk)
  (setq dclid (load_dialog dclfile) go T)
  (if (< dclid 0) (progn (princ (strcat "\n[SPGEAR] DCL 로드 실패: " dclfile)) (setq go nil dclid nil)))
  (if go
    (progn
      (setq imode (GER:RunChoiceDialog dclid "ger_inputmode" (list "S" "D") "S"))
      (if (not imode) (setq go nil))
    )
  )
  (if go
    (progn
      (if (= imode "S")
        (setq mFixed (GER:RunModuleListDialog dclid))
        (setq mFixed nil)
      )
      (if (and (= imode "S") (not mFixed)) (setq go nil))
    )
  )
  (if go
    (progn
      (setq dims (GER:RunDimDialog dclid mFixed "SPUR GEAR - 20 deg, addendum 1.0m"))
      (if (not dims) (setq go nil))
    )
  )
  (if go
    (progn
      (setq GER:CurDims dims)       ; 미리보기용
      (setq vt (GER:RunViewDialog dclid (strcat "m" (GER:Num->Str (nth 0 dims)) " z" (itoa (nth 1 dims)))))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  (if go
    (progn
      (setq blk (GER:BuildBlockName dims vt))
      (GER:MakeBlockAndInsert blk vt dims)
    )
    (princ "\n[SPGEAR] 종료되었습니다.")
  )
)

(defun GER:Restore () (if GER:OldCmdEcho (setvar "CMDECHO" GER:OldCmdEcho)) (setq *error* GER:OldError))
(defun GER:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPGEAR 오류] " msg)))
  (GER:Restore) (princ)
)
(defun C:SPGEAR (/ dclfile)
  (setq GER:OldError *error* *error* GER:Error)
  (setq GER:OldCmdEcho (getvar "CMDECHO")) (setvar "CMDECHO" 0)
  (vl-catch-all-apply 'GER:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v1.3)
  (if (setq dclfile (GER:GetDCLPath "SPGear.dcl"))
    (GER:RunDialogFlow dclfile)
    (princ "\n[SPGEAR] SPGear.dcl 을 찾지 못했습니다.")
  )
  (GER:Restore) (princ)
)
(princ "\nSPGear.lsp v1.4 로드 완료 - 명령어: SPGEAR (GEAR류, View Type 미리보기)")
(princ)
