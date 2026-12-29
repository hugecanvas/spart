;;; ============================================================
;;; SPChain.lsp  v1.4 - CHAIN류(롤러체인, 간략 반복 패턴) 블록 생성기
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
;;;   Section(단면)      : 핀 축을 지나고 진행 방향에 수직인 단면 (진행 방향에서 봄)
;;;                        롤러 폭(= 안쪽 링크 내폭) · 안쪽/바깥쪽 링크판 두께 · 핀 길이,
;;;                        잘린 롤러와 링크판은 해칭, 핀은 길이 방향 단면이라 해칭 안 함
;;;
;;; 주의 : 부시는 롤러와 한 덩어리로, 링크판은 허리 없는 직사각형(최대 높이)으로 단순화했습니다.
;;;        전동 설계용 상세 도면에는 제조사 카탈로그 치수를 반영하세요.
;;;
;;; v1.1 (2026-11-14)
;;;   - 단면도가 측면도와 같은 방향(롤러 원 + 핀 원)으로 그려지던 문제 수정
;;;     -> 진행 방향에서 본 폭 방향 단면 (내폭 b1, 판 두께 T, 핀 길이, 롤러 지름, 판 높이)
;;;   - 체인 표에 내폭 b1 · 판 두께 T · 핀 길이 추가, 판 높이 h 를 같은 카탈로그 값으로 (25 는 -0.16, 60~140 은 +0.1~0.2)
;;;   - 직접입력에 내폭 · 판 두께 · 핀 길이 칸 추가, "Plate width" 칸 이름을 "Plate height h" 로
;;;
;;; v1.2 (2026-11-15)
;;;   - View Type 대화상자 미리보기 (SPPreview.lsp). 길이 칸을 바꾸면 바로 다시 그림
;;;   v1.3 (2026-11-17) 은선·중심선을 대시 조각 대신 레이어 03_HIDDEN/02_CENTER 위 한 줄로 작도 (색·선종류 ByLayer, 선종류 축척 0.03)
;;;   v1.4 (2026-12-29) 은선·중심선 선종류 축척 기본값 0.03 -> 0.2 (*CHN-LTS*)
;;; ============================================================

(vl-load-com)

(setq *CHN-FOLDER*   "D:\\설계자료\\LISP\\")
(setq *CHN-BLKLAYER* "0")
(setq *CHN-CTRCOLOR* 1)
(setq *CHN-HIDCOLOR* 2)
(setq *CHN-HATCOLOR* 8)      ; 단면 해칭 색상 (8=회색, 다른 모듈과 같음)
(setq *CHN-LS*       1.0)

;; 롤러체인 표준 - KS B 1407 (ISO 606 A 계열 = ANSI 호칭) 단열
;;   (호칭 피치p 롤러지름dr 핀지름 판높이h 내폭b1 판두께T 핀길이)
;;   값 : 쓰바키 RS 롤러체인 단열 표 (tsubaki.eu "Standard Roller Chain ANSI G8", 내폭은 일본 쓰바키 제품표와 같음)
;;        dr = 롤러지름 d1 (25·35 는 롤러 없는 부시 체인 -> 부시 지름), 핀지름 = d2, h = 판 높이 H(max),
;;        핀길이 = 2 x L1 (L1 = 체인 중심 ~ 리벳 쪽 핀 끝). v1 의 h 는 반올림 근사(6/18/24/30/36/42)
(setq *CHN-CHAIN*
 '(
   ("25"  6.35   3.30  2.31  5.84  3.18  0.74  7.6)
   ("35"  9.525  5.08  3.59  9.00  4.78  1.25 11.7)
   ("40"  12.70  7.92  3.97 12.00  7.95  1.50 16.5)
   ("50"  15.875 10.16 5.09 15.00  9.53  2.00 20.6)
   ("60"  19.05 11.91  5.96 18.10 12.70  2.40 25.7)
   ("80"  25.40 15.88  7.94 24.10 15.88  3.20 32.5)
   ("100" 31.75 19.05  9.54 30.10 19.05  4.00 39.5)
   ("120" 38.10 22.23 11.11 36.20 25.40  4.80 49.8)
   ("140" 44.45 25.40 12.71 42.20 25.40  5.60 53.8)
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
(defun CHN:HiddenPat (p1 p2) (CHN:PatLine p1 p2 (list (* 4.0 *CHN-LS*) (* 2.0 *CHN-LS*)) 0.0 *CHN-HIDCOLOR*))
(defun CHN:CenterPat (p1 p2 / m pat s0)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0))
        pat (mapcar '(lambda (x) (* x *CHN-LS*)) (list 12.0 2.0 3.0 2.0))
        s0 (* -15.5 *CHN-LS*))
  (CHN:PatLine m p1 pat s0 *CHN-CTRCOLOR*)
  (CHN:PatLine m p2 pat s0 *CHN-CTRCOLOR*)
)
;; ---- 은선·중심선 한 줄 작도 (v1.3) ----
;;   레이어 02_CENTER / 03_HIDDEN 위에 도형 하나로 그린다. 색·선종류는 ByLayer(레이어 설정을 따름),
;;   선종류 축척(DXF 48) = *CHN-LTS*. 레이어가 없으면 명령 시작에 CENTER / HIDDEN 선종류로 만든다
;;   레이어를 만들지 못했으면 옛 방식(대시 조각 LINE)으로 그린다
(setq *CHN-LTS* 0.2)   ; v1.4 : 0.03 -> 0.2
(setq *CHN-CTRLAYER* "02_CENTER")   ; 중심선 레이어 (색 ByLayer)
(setq *CHN-HIDLAYER* "03_HIDDEN")   ; 은선 레이어 (색 ByLayer)

;; 도면에 HIDDEN / CENTER 선종류가 없으면 .lin 에서 불러온다. 명령 시작에서 부른다
;;   (블록 정의 entmake BLOCK~ENDBLK 도중에는 부르지 않는다)
(defun CHN:LtLoad (/ lts files f)
  (setq lts (vla-get-Linetypes (vla-get-ActiveDocument (vlax-get-acad-object)))
        files (if (= (getvar "MEASUREMENT") 1)
                  '("gcadiso.lin" "acadiso.lin" "gcad.lin" "acad.lin")
                  '("gcad.lin" "acad.lin" "gcadiso.lin" "acadiso.lin")))
  (foreach lt '("HIDDEN" "CENTER")
    (foreach f files
      (if (and (not (tblsearch "LTYPE" lt)) (findfile f))
        (vl-catch-all-apply 'vla-Load (list lts lt (findfile f))))))
  ;; 레이어가 없으면 만든다 (중심선 빨강 1·CENTER, 은선 노랑 2·HIDDEN). 있으면 그대로 둔다
  (foreach r (list (list *CHN-CTRLAYER* 1 "CENTER") (list *CHN-HIDLAYER* 2 "HIDDEN"))
    (if (not (tblsearch "LAYER" (car r)))
      (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
        (cons 2 (car r)) '(70 . 0) (cons 62 (cadr r))
        (cons 6 (if (tblsearch "LTYPE" (caddr r)) (caddr r) "Continuous"))))))
  (and (tblsearch "LTYPE" "HIDDEN") (tblsearch "LTYPE" "CENTER"))
)
;; 도형 목록 ed 의 레이어(8)가 도면에 있으면 선종류 축척을 붙여 entmake 하고 T, 없으면 nil
;;   lt 는 그 레이어에 기대하는 선종류 이름 (기록용, 도형에는 넣지 않음 = ByLayer)
(defun CHN:LtMake (ed lt)
  (if (tblsearch "LAYER" (cdr (assoc 8 ed)))
    (progn (entmake (append ed (list (cons 48 *CHN-LTS*)))) T))
)
(defun CHN:LtLine (p1 p2 lt lay)
  (CHN:LtMake (list '(0 . "LINE") (cons 8 lay)
      (cons 10 (list (car p1) (cadr p1) 0.0)) (cons 11 (list (car p2) (cadr p2) 0.0))) lt)
)
(defun CHN:Hidden (p1 p2)
  (if (not (CHN:LtLine p1 p2 "HIDDEN" *CHN-HIDLAYER*)) (CHN:HiddenPat p1 p2))
)
(defun CHN:Center (p1 p2)
  (if (not (CHN:LtLine p1 p2 "CENTER" *CHN-CTRLAYER*)) (CHN:CenterPat p1 p2))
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

;; 해칭선 (x1~x2, y1~y2 직사각형, 간격 gap) dir 1 = 45도(/), -1 = 135도(\)
;;   선 위치를 원점 기준(y -+ x = gap 의 정수배)으로 맞춰, 붙어 있는 같은 방향 구간의 해칭이 이어지게 함
(defun CHN:Hatch (x1 y1 x2 y2 gap dir / c cEnd k xs xe)
  (setq c (/ (if (= dir 1) (- y1 x2) (+ x1 y1)) gap) k (fix c))
  (if (< k c) (setq k (1+ k)))
  (setq c (* k gap) cEnd (if (= dir 1) (- y2 x1) (+ x2 y2)))
  (while (<= c cEnd)
    (if (= dir 1)
      (setq xs (max x1 (- y1 c)) xe (min x2 (- y2 c)))
      (setq xs (max x1 (- c y2)) xe (min x2 (- c y1)))
    )
    (if (> (- xe xs) 1e-9)
      (CHN:Line (list xs (if (= dir 1) (+ xs c) (- c xs))) (list xe (if (= dir 1) (+ xe c) (- c xe))) *CHN-HATCOLOR*)
    )
    (setq c (+ c gap))
  )
)

;; Section (v1.1) : 핀 축을 지나고 진행 방향에 수직인 단면 - 진행 방향에서 본 폭 방향 형상
;;   원점 = 체인 폭 중앙의 핀 축, x = 폭 방향(핀 축), y = 판 높이 방향 (측면도의 y 와 같음)
;;   dims = (p dr pin h b1 T 핀길이)
;;   롤러(부시와 한 덩어리) : 안쪽 링크판 사이 x = -b1/2 ~ b1/2, 높이 dr
;;   안쪽 링크판 b1/2 ~ b1/2+T, 바깥쪽 링크판 b1/2+T ~ b1/2+2T, 높이 h
;;   핀 : 지름 pin, 전체 길이 (양 끝 리벳 머리까지). 핀은 해칭 안 함 -> 링크판 선은 핀 윤곽에서 끊음
;;   해칭 방향 : 롤러 45도, 안쪽판 135도, 바깥쪽판 45도 (맞닿는 부품끼리 다르게)
;;   (v1 은 롤러 원 + 핀 은선 원 = 측면도와 같은 방향이었음)
(defun CHN:DrawSection (dims / p rr rp hh a1 a2 a3 lp gap s x)
  (setq p (nth 0 dims) rr (/ (nth 1 dims) 2.0) rp (/ (nth 2 dims) 2.0) hh (/ (nth 3 dims) 2.0)
        a1 (/ (nth 4 dims) 2.0) a2 (+ a1 (nth 5 dims)) a3 (+ a2 (nth 5 dims)) lp (/ (nth 6 dims) 2.0)
        gap (/ p 16.0))
  (foreach s (list 1.0 -1.0)
    ;; 링크판 옆면 3개 (안쪽판 안쪽면 / 두 판 사이 / 바깥쪽판 바깥면) - 핀 위아래로만
    (foreach x (list a1 a2 a3)
      (CHN:Line (list (* s x) rp) (list (* s x) hh) nil)
      (CHN:Line (list (* s x) (- rp)) (list (* s x) (- hh)) nil)
    )
    ;; 링크판 위·아래면
    (CHN:Line (list (* s a1) hh) (list (* s a3) hh) nil)
    (CHN:Line (list (* s a1) (- hh)) (list (* s a3) (- hh)) nil)
    ;; 롤러가 링크판보다 큰 직접입력 체인 : 판 위·아래로 나온 롤러 옆면
    (if (> rr hh)
      (progn
        (CHN:Line (list (* s a1) hh) (list (* s a1) rr) nil)
        (CHN:Line (list (* s a1) (- hh)) (list (* s a1) (- rr)) nil)
      )
    )
    ;; 핀 끝면
    (CHN:Line (list (* s lp) (- rp)) (list (* s lp) rp) nil)
    ;; 해칭 : 안쪽판 135도, 바깥쪽판 45도 (핀 위·아래)
    (CHN:Hatch (min (* s a1) (* s a2)) rp (max (* s a1) (* s a2)) hh gap -1)
    (CHN:Hatch (min (* s a1) (* s a2)) (- hh) (max (* s a1) (* s a2)) (- rp) gap -1)
    (CHN:Hatch (min (* s a2) (* s a3)) rp (max (* s a2) (* s a3)) hh gap 1)
    (CHN:Hatch (min (* s a2) (* s a3)) (- hh) (max (* s a2) (* s a3)) (- rp) gap 1)
  )
  ;; 롤러 바깥면 (안쪽판 사이) + 해칭 45도
  (CHN:Line (list (- a1) rr) (list a1 rr) nil)
  (CHN:Line (list (- a1) (- rr)) (list a1 (- rr)) nil)
  (CHN:Hatch (- a1) rp a1 rr gap 1)
  (CHN:Hatch (- a1) (- rr) a1 (- rp) gap 1)
  ;; 핀 윤곽 (전체 길이)
  (CHN:Line (list (- lp) rp) (list lp rp) nil)
  (CHN:Line (list (- lp) (- rp)) (list lp (- rp)) nil)
  ;; 중심선 : 핀 축(가로), 체인 폭 중앙(세로)
  (CHN:Center (list (- lp) 0.0) (list lp 0.0))
  (CHN:Center (list 0.0 (- hh)) (list 0.0 hh))
)

(defun CHN:DrawByType (vt dims L)
  (setq *CHN-LS* (max 0.5 (/ (nth 0 dims) 20.0)))
  (if (= vt "S2") (CHN:DrawSection dims) (CHN:DrawSide dims L))
)

;; 직접입력(CUSTOM)은 치수(p dr pin h)를 이름에 넣는다 - 같은 이름 = 같은 형상
;; (v1 은 CHN-CUSTOM-L.. 로 직접입력 체인끼리 이름이 겹쳐 기존 블록이 바뀌었음)
;; v1.1 : 단면은 내폭 W · 판두께 T · 핀길이 PL 도 형상에 들어가므로 단면 이름에만 추가
;; 예) CHN-No40-L100 , CHN-P15.875-R10.16-D5.09-H15-L300 , CHN-P15.875-R10.16-D5.09-H15-W9.53-T2-PL20.6-SEC
(defun CHN:BuildBlockName (name dims vt L)
  (strcat "CHN-"
          (if (= name "CUSTOM")
            (strcat "P" (CHN:Num->Str (nth 0 dims)) "-R" (CHN:Num->Str (nth 1 dims))
                    "-D" (CHN:Num->Str (nth 2 dims)) "-H" (CHN:Num->Str (nth 3 dims))
                    (if (= vt "S2")
                      (strcat "-W" (CHN:Num->Str (nth 4 dims)) "-T" (CHN:Num->Str (nth 5 dims))
                              "-PL" (CHN:Num->Str (nth 6 dims)))
                      ""))
            name)
          (if (= vt "S2") "-SEC" (strcat "-L" (CHN:Num->Str L))))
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

;; v1.1 : 단면용 내폭 b1 · 판두께 T · 핀길이 추가 (기본값 = No.50)
;;   핀은 네 장의 링크판을 다 지나야 하므로 핀길이 >= b1 + 4T, 판 높이 > 핀지름
(defun CHN:CustomAccept (/ p dr pin h b1 tk lp msg)
  (setq p (atof (get_tile "pitch")) dr (atof (get_tile "roller"))
        pin (atof (get_tile "pindia")) h (atof (get_tile "platewidth"))
        b1 (atof (get_tile "innerwidth")) tk (atof (get_tile "platethk")) lp (atof (get_tile "pinlen")))
  (setq msg
    (cond
      ((<= p 0.0) "Pitch p must be greater than 0.")
      ((or (<= dr 0.0) (>= dr p)) "Roller dia. must be 0 < dr < p.")
      ((or (<= pin 0.0) (>= pin dr)) "Pin dia. must be 0 < pin < roller dia.")
      ((<= h pin) "Plate height h must be greater than pin dia.")
      ((<= b1 0.0) "Inner width b1 must be greater than 0.")
      ((<= tk 0.0) "Plate thickness T must be greater than 0.")
      ((< lp (+ b1 (* 4.0 tk))) "Pin length must be at least b1 + 4T (it passes all four plates).")
    )
  )
  (if msg (set_tile "error" msg)
    (progn (setq CHN:Tmp (list p dr pin h b1 tk lp)) (done_dialog 1)))
)
(defun CHN:RunCustomDialog (dclid / stat result)
  (setq CHN:Tmp nil)
  (if (new_dialog "chn_custom" dclid)
    (progn
      (set_tile "pitch" "15.875") (set_tile "roller" "10.16")
      (set_tile "pindia" "5.09") (set_tile "platewidth" "15")
      (set_tile "innerwidth" "9.53") (set_tile "platethk" "2") (set_tile "pinlen" "20.6")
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

;; ---- 뷰 미리보기 : SPPreview.lsp 가 지원 경로에 없으면 미리보기 없이 그대로 진행 ----
;; 최종 블록 작도 인자 = 흐름(블록 생성)과 미리보기가 같이 쓰는 함수 -> 미리보기 모양 = 만들어질 블록 모양
(defun CHN:DrawArgs (vt dims L) (list vt dims (if (= vt "S2") nil L)))
(defun CHN:PvReady (/ f)
  (if (and (not SPV:Show) (not *SPV-TRIED*))
    (progn
      (setq *SPV-TRIED* T)
      ;; 지원 경로에 없으면 이 모듈의 보조 폴더(DCL 찾을 때와 같은 곳)
      (if (setq f (cond ((findfile "SPPreview.lsp")) ((findfile (strcat *CHN-FOLDER* "SPPreview.lsp")))))
        (vl-catch-all-apply 'load (list f))
      )
    )
  )
  SPV:Show
)
;; 지금 선택(뷰 라디오, 길이)으로 "preview" 타일을 다시 그림. 길이가 0 이하면 빈 그림
(defun CHN:Preview (/ vt args why p)
  (if (CHN:PvReady)
    (progn
      (setq vt (CHN:FindSelected (list "T2" "S2"))
            args (if vt (CHN:DrawArgs vt CHN:CurDims (atof (get_tile "length"))))
            p (car CHN:CurDims))
      ;; 빈 그림 이유 : 길이가 0 이하(잘못된 입력), 그림이 너무 큼 - 가장 큰 수 또는 피치 수 x 10 (피치마다 도형 약 10개)
      ;; 이 *SPV-MAXLEN* 을 넘음 -> 오류 칸에 보임, 정상이면 지움
      (setq why (cond ((not args) nil)
                      ((and (nth 2 args) (<= (nth 2 args) 0.0)) *SPV-MSG-LEN*)
                      ((SPV:TooLong (max (SPV:Extent args)
                                         (if (and (nth 2 args) (numberp p) (> p 0.0)) (* 10.0 (/ (nth 2 args) p)) 0.0)))
                       *SPV-MSG-LONG*)))
      (if (and args (not why))
        (SPV:Show "preview" 'CHN:DrawByType args)
        (SPV:Show "preview" nil nil)
      )
      (vl-catch-all-apply 'set_tile (list "error" (if why why "")))
    )
  )
)
(defun CHN:RunViewDialog (dclid caption / stat result)
  (setq CHN:Tmp nil)
  (if (new_dialog "chn_view" dclid)
    (progn
      (set_tile "selname2" caption) (set_tile "T2" "1") (set_tile "length" "300")
      (CHN:UpdateLenMode)
      (action_tile "T2" "(CHN:UpdateLenMode)(CHN:Preview)")
      (action_tile "S2" "(CHN:UpdateLenMode)(CHN:Preview)")
      (action_tile "length" "(CHN:Preview)")
      (action_tile "accept" "(CHN:ViewAccept)")
      (CHN:Preview)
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
      (setq CHN:CurDims dims)       ; 미리보기용
      (setq vt (CHN:RunViewDialog dclid name))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  (if go
    (progn
      (setq L (nth 2 (CHN:DrawArgs (car vt) dims (cadr vt))))
      (setq blk (CHN:BuildBlockName name dims (car vt) L))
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
  (vl-catch-all-apply 'CHN:LtLoad nil)   ; 은선·중심선 선종류·레이어 (v1.3)
  (if (setq dclfile (CHN:GetDCLPath "SPChain.dcl"))
    (CHN:RunDialogFlow dclfile)
    (princ "\n[SPCHAIN] SPChain.dcl 을 찾지 못했습니다.")
  )
  (CHN:Restore) (princ)
)
(princ "\nSPChain.lsp v1.4 로드 완료 - 명령어: SPCHAIN (CHAIN류, View Type 미리보기)")
(princ)
