;;; ============================================================
;;; SPPreview.lsp  v1.1 - SPart 뷰 미리보기 (View Type 대화상자 image 타일)
;;; GstarCAD Mechanical 2026
;;;
;;; 쓰는 곳 : SPBolt / SPProfile / SPPipe / SPTap / SPGear / SPSprocket / SPBearing / SPChain 의
;;;           마지막 "View Type" 대화상자. 각 모듈이 미리보기가 필요할 때 지원 경로에서
;;;           이 파일을 찾아 로드한다 (없으면 미리보기 없이 그대로 동작).
;;; 하는 일 : 고른 뷰를 최종 블록과 같은 작도 함수, 같은 인자로 이름 없는 임시 블록(*U) 안에 그리고
;;;           -> 블록 안 도형을 선분으로 바꿔 -> image 타일 크기에 맞춰 vector_image 로 그린 뒤
;;;           -> 임시 블록을 지운다. 도면에는 아무것도 남지 않는다.
;;; 이름규칙: 함수 SPV:xxx / 전역변수 *SPV-xxx* (다른 모듈 접두어와 겹치지 않음)
;;;
;;; 읽는 도형 : LINE, CIRCLE, ARC, LWPOLYLINE(볼록 42 포함), ELLIPSE (SPart 모듈이 만드는 전부)
;;; 색        : 색 지정이 없으면(ByLayer/ByBlock) 흰색, 그 밖은 도면 색 그대로
;;;             (1 중심선 빨강, 2 은선 노랑, 8 해칭 회색). 배경은 검정
;;;   v1.1 (2026-11-17) ByLayer 도형은 레이어 색으로 (은선·중심선이 03_HIDDEN/02_CENTER 레이어 ByLayer 가 됨). 점선은 그리지 않고 실선
;;; ============================================================

(vl-load-com)

(setq *SPV-BG*     0)              ; 배경색 (0 = 검정)
(setq *SPV-FG*     7)              ; 색 지정이 없는 선의 색 (7 = 흰색)
(setq *SPV-MARGIN* 6)              ; 그림 둘레 여백 (px)
(setq *SPV-STEP*   (/ pi 36.0))    ; 원/호/타원을 선분으로 나누는 각도 (5도)
(setq *SPV-MAXLEN* 20000.0)        ; 이보다 긴 길이(mm)는 미리보기를 그리지 않음 (빈 그림)
                                   ; 은선·중심선을 점선 조각으로 그려서 길이에 비례해 도형이 늘어남
                                   ; (관 1m 약 440 개, 1km 약 44만 개 -> 대화상자가 오래 멈춤). 블록은 입력대로 만들어짐

;; 길이 L 이 미리보기로 그리기에 너무 긴가
(defun SPV:TooLong (L) (and (numberp L) (> L *SPV-MAXLEN*)))

;; 블록 인자(중첩 목록 포함)의 수 가운데 가장 큰 절댓값 : 그림이 얼마나 커지는지 가늠
;;   길이 L 만이 아니라 관이음 C·E·R·H, 기어·스프로킷 이폭·잇수, 볼트 머리높이 등 오타로 큰 값이 들어간 경우도 잡음
(defun SPV:Extent (x / m)
  (setq m 0.0)
  (cond
    ((numberp x) (abs x))
    ((listp x) (foreach v x (setq m (max m (SPV:Extent v)))) m)
    (T 0.0)
  )
)

;; 빈 그림일 때 대화상자에 보이는 이유 (오류 칸 또는 안내 줄, 46자 이내)
(setq *SPV-MSG-LONG* "No preview: over 20 m (block made as typed)")
(setq *SPV-MSG-LEN*  "Length L must be greater than 0.")

;; ------------------------------------------------------------
;; key 타일에 (apply fn args) 로 그린 모양을 보여 준다
;;   fn 이 nil 이면 빈 그림 (작도할 수 없는 입력일 때)
;;   반환 : 그린 벡터 수. 미리보기 안에서 무슨 오류가 나도 대화상자는 그대로 진행한다
;;   (오류는 SPV:Err 에 남김. 예: 새 lsp 와 미리보기 타일이 없는 옛 dcl 이 섞인 경우)
;; ------------------------------------------------------------
(defun SPV:Show (key fn args / r)
  (setq r (vl-catch-all-apply 'SPV:Draw (list key fn args)))
  (if (vl-catch-all-error-p r) (progn (setq SPV:Err r) 0) r)
)
(defun SPV:Draw (key fn args) (SPV:Paint key (if fn (SPV:Capture fn args))))

;; 임시 블록에 작도 -> 선분 목록 ((색 (x y) (x y) ...) ...) -> 임시 블록 삭제
;;   블록 첫 도형은 빈 블록이 되지 않게 넣는 표시점(POINT) 이라 읽지 않는다
;;   작도 중 오류는 SPV:Err 에 남기고 그때까지 그린 도형만 보여 준다
(defun SPV:Capture (fn args / nm e ed out)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
                 '(2 . "*U") '(70 . 1) '(10 0.0 0.0 0.0)))
  (entmake (list '(0 . "POINT") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbPoint") '(10 0.0 0.0 0.0)))
  (setq SPV:Err (vl-catch-all-apply fn args))
  (if (not (vl-catch-all-error-p SPV:Err)) (setq SPV:Err nil))
  (setq nm (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
  (setq SPV:LastTemp nm)                        ; 시험용 : 지운 뒤 (tblobjname "BLOCK" 이름) = nil 확인
  (if (and nm (setq e (tblobjname "BLOCK" nm)))
    (progn
      (setq e (entnext e))                       ; 표시점 건너뜀
      (while (and e (setq e (entnext e)))
        (setq ed (entget e))
        (if (/= (cdr (assoc 0 ed)) "ENDBLK")
          (setq out (append out (SPV:EntPolys ed)))
        )
      )
      (vl-catch-all-apply 'SPV:DelBlock (list nm))
    )
  )
  out
)

(defun SPV:DelBlock (nm)
  (vla-delete (vla-item (vla-get-blocks (vla-get-activedocument (vlax-get-acad-object))) nm))
)

;; ------------------------------------------------------------
;; 도형 하나 -> 선분열 목록
;; ------------------------------------------------------------
(defun SPV:Col (ed / c l)
  (setq c (cdr (assoc 62 ed)))
  ;; v1.1 : ByLayer 이고 레이어가 0 이 아니면 그 레이어 색 (은선 03_HIDDEN·중심선 02_CENTER 구별)
  (if (and (or (not c) (= c 256)) (/= (strcase (cond ((cdr (assoc 8 ed))) ("0"))) "0")
           (setq l (tblsearch "LAYER" (cdr (assoc 8 ed)))))
    (setq c (abs (cdr (assoc 62 l)))))
  (if (or (not c) (= c 0) (= c 256)) *SPV-FG* c)
)

(defun SPV:EntPolys (ed / typ c ctr)
  (setq typ (cdr (assoc 0 ed)) c (SPV:Col ed))
  (cond
    ((= typ "LINE")
     (list (list c (SPV:Pt2 (cdr (assoc 10 ed))) (SPV:Pt2 (cdr (assoc 11 ed))))))
    ((= typ "CIRCLE")
     (setq ctr (cdr (assoc 10 ed)))
     (list (cons c (SPV:ArcPts (car ctr) (cadr ctr) (cdr (assoc 40 ed)) 0.0 (* 2.0 pi)))))
    ((= typ "ARC")
     (setq ctr (cdr (assoc 10 ed)))
     (list (cons c (SPV:ArcPts (car ctr) (cadr ctr) (cdr (assoc 40 ed)) (cdr (assoc 50 ed)) (cdr (assoc 51 ed))))))
    ((= typ "LWPOLYLINE") (list (cons c (SPV:PlinePts ed))))
    ((= typ "ELLIPSE") (list (cons c (SPV:EllipsePts ed))))
    (T nil)
  )
)

(defun SPV:Pt2 (p) (list (car p) (cadr p)))

;; 각도 수 -> 나눌 선분 수 (5도마다, 최소 1)
(defun SPV:NSeg (sweep) (max 1 (fix (+ 0.999 (/ (abs sweep) *SPV-STEP*)))))

;; 중심 (cx cy), 반지름 r, a1 -> a2 반시계, 양 끝점 포함
(defun SPV:ArcPts (cx cy r a1 a2 / n i da pts)
  (if (< a2 a1) (setq a2 (+ a2 (* 2.0 pi))))
  (setq n (SPV:NSeg (- a2 a1)) da (/ (- a2 a1) n) i 0)
  (repeat (1+ n)
    (setq pts (cons (list (+ cx (* r (cos (+ a1 (* i da))))) (+ cy (* r (sin (+ a1 (* i da)))))) pts)
          i (1+ i))
  )
  (reverse pts)
)

;; 볼록값 b 인 p1 -> p2 호의 점 (p1 은 빼고 p2 까지)
;;   중심 = 현의 중점에서 왼쪽 수직 방향으로 (1-b^2)/(4b) x 현 벡터, 회전각 = 4 atan(b) (+ 반시계)
(defun SPV:BulgePts (p1 p2 b / x1 y1 dx dy k cx cy r a1 th n i pts)
  (setq x1 (car p1) y1 (cadr p1) dx (- (car p2) x1) dy (- (cadr p2) y1)
        k (/ (- 1.0 (* b b)) (* 4.0 b))
        cx (- (+ x1 (/ dx 2.0)) (* dy k))
        cy (+ (+ y1 (/ dy 2.0)) (* dx k))
        r (distance (list cx cy) (list x1 y1))
        a1 (atan (- y1 cy) (- x1 cx))
        th (* 4.0 (atan b))
        n (SPV:NSeg th) i 1)
  (repeat n
    (setq pts (cons (list (+ cx (* r (cos (+ a1 (* th (/ (float i) n))))))
                          (+ cy (* r (sin (+ a1 (* th (/ (float i) n)))))))
                    pts)
          i (1+ i))
  )
  (reverse pts)
)

(defun SPV:PlinePts (ed / vs bs g closed n i p1 p2 b out)
  (foreach g ed
    (cond
      ((= (car g) 10) (setq vs (cons (SPV:Pt2 (cdr g)) vs) bs (cons 0.0 bs)))
      ((and (= (car g) 42) bs) (setq bs (cons (cdr g) (cdr bs))))
    )
  )
  (setq vs (reverse vs) bs (reverse bs) n (length vs)
        closed (= 1 (logand 1 (cond ((cdr (assoc 70 ed))) (0)))))
  (if (> n 0) (setq out (list (car vs))))
  (setq i 0)
  (repeat (if closed n (max 0 (1- n)))
    (setq p1 (nth i vs) p2 (nth (rem (1+ i) n) vs) b (nth i bs))
    (setq out (append out (if (and b (/= b 0.0)) (SPV:BulgePts p1 p2 b) (list p2))))
    (setq i (1+ i))
  )
  out
)

;; 점(p) = 중심 + cos(p) x 장축 + sin(p) x 단축,  단축 = 비율 x (장축을 +90도 돌린 것)
(defun SPV:EllipsePts (ed / ctr mj k p1 p2 mnx mny n i pp pts)
  (setq ctr (cdr (assoc 10 ed)) mj (cdr (assoc 11 ed)) k (cdr (assoc 40 ed))
        p1 (cond ((cdr (assoc 41 ed))) (0.0)) p2 (cond ((cdr (assoc 42 ed))) ((* 2.0 pi))))
  (if (<= p2 p1) (setq p2 (+ p2 (* 2.0 pi))))
  (setq mnx (* -1.0 k (cadr mj)) mny (* k (car mj)) n (SPV:NSeg (- p2 p1)) i 0)
  (repeat (1+ n)
    (setq pp (+ p1 (* (- p2 p1) (/ (float i) n)))
          pts (cons (list (+ (car ctr) (* (car mj) (cos pp)) (* mnx (sin pp)))
                          (+ (cadr ctr) (* (cadr mj) (cos pp)) (* mny (sin pp))))
                    pts)
          i (1+ i))
  )
  (reverse pts)
)

;; ------------------------------------------------------------
;; 선분 목록 -> image 타일 (가운데 맞춤, 같은 배율로 가로세로, y 뒤집기)
;;   마지막에 그린 벡터 (x1 y1 x2 y2 색) 는 SPV:LastVecs, 타일 크기는 SPV:LastSize 에 남김 (시험용)
;; ------------------------------------------------------------
(defun SPV:Scale (bw bh aw ah)
  (cond
    ((and (> bw 1e-9) (> bh 1e-9)) (min (/ aw bw) (/ ah bh)))
    ((> bw 1e-9) (/ aw bw))
    ((> bh 1e-9) (/ ah bh))
    (T 1.0)
  )
)

(defun SPV:Paint (key polys / w h m minx miny maxx maxy s ox oy n px py qx qy vecs v)
  (setq w (dimx_tile key) h (dimy_tile key) m *SPV-MARGIN* n 0)
  ;; 타일이 없거나 크기가 0 이면 그리지 않음 (미리보기 타일이 없는 옛 dcl)
  (if (and (numberp w) (numberp h) (> w (* 2 m)) (> h (* 2 m)))
    (progn
      ;; 계산을 먼저 끝냄 : start_image ~ end_image 사이에는 그리기만 (도중 오류로 타일이 열린 채 남지 않게)
      (foreach pl polys
        (foreach p (cdr pl)
          (if minx
            (setq minx (min minx (car p)) miny (min miny (cadr p))
                  maxx (max maxx (car p)) maxy (max maxy (cadr p)))
            (setq minx (car p) miny (cadr p) maxx (car p) maxy (cadr p))
          )
        )
      )
      (if minx
        (progn
          (setq s (SPV:Scale (- maxx minx) (- maxy miny) (- w m m) (- h m m)))
          (setq ox (- (/ (- w (* s (- maxx minx))) 2.0) (* s minx))
                oy (+ (/ (+ h (* s (- maxy miny))) 2.0) (* s miny)))
          (foreach pl polys
            (setq px nil py nil)
            (foreach p (cdr pl)
              (setq qx (fix (+ 0.5 ox (* s (car p))))
                    qy (fix (+ 0.5 (- oy (* s (cadr p))))))
              (if (and px (or (/= px qx) (/= py qy)))
                (setq vecs (cons (list px py qx qy (car pl)) vecs))
              )
              (setq px qx py qy)
            )
          )
        )
      )
      (setq vecs (reverse vecs))
      (start_image key)
      (fill_image 0 0 w h *SPV-BG*)
      (foreach v vecs (vector_image (nth 0 v) (nth 1 v) (nth 2 v) (nth 3 v) (nth 4 v)))
      (end_image)
      (setq n (length vecs))
    )
  )
  (setq SPV:LastVecs vecs SPV:LastSize (list w h))
  n
)

;; 시험용 : 마지막 미리보기 벡터를 파일 끝에 덧붙임 (첫 줄 = "# tag w h n")
(defun SPV:SaveVecs (path tag / f)
  (if (setq f (open path "a"))
    (progn
      (write-line (strcat "# " tag " " (itoa (car SPV:LastSize)) " " (itoa (cadr SPV:LastSize))
                          " " (itoa (length SPV:LastVecs))) f)
      (foreach v SPV:LastVecs
        (write-line (strcat (itoa (nth 0 v)) " " (itoa (nth 1 v)) " " (itoa (nth 2 v)) " "
                            (itoa (nth 3 v)) " " (itoa (nth 4 v))) f)
      )
      (close f)
    )
  )
)

(princ "\nSPPreview.lsp v1.1 로드 완료 - SPart View Type 미리보기")
(princ)
