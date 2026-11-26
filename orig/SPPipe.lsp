;;; ============================================================
;;; SPPipe.lsp  v2.9 - 배관류(PIPE / PIPE 이음) 표준부품 블록 생성기
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPPIPE
;;; 파일   : SPPipe.lsp + SPPipe.dcl  (같은 폴더, APPLOAD 로 lsp 만 로드)
;;; 이름규칙: 함수 PIPE:xxx / 전역변수 *PIPE-xxx* / DCL 대화상자 pipe_xxx
;;;           -> 추후 SPSteel.lsp(STL:), SPBolt.lsp(BLT:) 와 이름이 겹치지 않음
;;;
;;; 주의: 규격 데이터는 공개 참고자료를 정리한 대표값입니다.
;;;       발주/구조계산 등 정확도가 중요한 용도는 최신 표준 원문과 대조하세요.
;;; ============================================================

(vl-load-com)

(setq *PIPE-FOLDER*   "D:\\설계자료\\LISP\\")  ; DCL 검색 보조 경로
(setq *PIPE-BLKLAYER* "0")    ; 블록 내부 도형 레이어 (0 = 삽입 레이어 속성 따름)
(setq *PIPE-LS*       1.0)    ; 은선/중심선 패턴 배율 (작도 시 OD 기준 자동 설정)
(setq *PIPE-CTRCOLOR* 1)      ; 중심선 색상 (1=적색) - 바꾸려면 이 값만 수정
(setq *PIPE-DEBUG*    nil)    ; T 로 바꾸면 디버그 메시지 출력

;; ------------------------------------------------------------
;; 1. 표준 규격 데이터
;; ------------------------------------------------------------

;; 파이프/슬리브 - KS D 3507 : (호칭 OD t)
(setq *PIPE-DATA*
 '(
   ("15A"  21.7  2.65) ("20A"  27.2  2.65) ("25A"  34.0  3.25)
   ("32A"  42.7  3.25) ("40A"  48.6  3.25) ("50A"  60.5  3.65)
   ("65A"  76.3  3.65) ("80A"  89.1  4.05) ("90A"  101.6 4.05)
   ("100A" 114.3 4.5)  ("125A" 139.8 4.85) ("150A" 165.2 4.85)
   ("175A" 190.7 5.3)  ("200A" 216.3 5.85) ("225A" 241.8 6.2)
   ("250A" 267.4 6.6)  ("300A" 318.5 6.9)
  )
)

;; 용접 슬리브 : (호칭 OD t L)  - 관이음류이므로 길이 L 도 규격값으로 고정
;; ※ L 은 임시값입니다. 사내/발주 기준 길이로 이 표의 4번째 값만 수정하세요.
(setq *PIPE-SLEEVE*
 '(
   ("15A"  21.7  2.65 100.0) ("20A"  27.2  2.65 100.0) ("25A"  34.0  3.25 100.0)
   ("32A"  42.7  3.25 100.0) ("40A"  48.6  3.25 100.0) ("50A"  60.5  3.65 100.0)
   ("65A"  76.3  3.65 150.0) ("80A"  89.1  4.05 150.0) ("90A"  101.6 4.05 150.0)
   ("100A" 114.3 4.5  150.0) ("125A" 139.8 4.85 150.0) ("150A" 165.2 4.85 150.0)
   ("175A" 190.7 5.3  200.0) ("200A" 216.3 5.85 200.0) ("225A" 241.8 6.2  200.0)
   ("250A" 267.4 6.6  200.0) ("300A" 318.5 6.9  200.0)
  )
)

;; 90도 롱 엘보 - ASME B16.9/KS B 1522, KS B 1541/JIS B 2311 F(롱) 대조 확인 완료 : (호칭 OD t A)
(setq *PIPE-ELBOW-90LR*
 '(
   ("15A"  21.7  2.65 38.1) ("20A"  27.2  2.65 38.1) ("25A"  34.0  3.25 38.1)
   ("32A"  42.7  3.25 47.6) ("40A"  48.6  3.25 57.2) ("50A"  60.5  3.65 76.2)
   ("65A"  76.3  3.65 95.3) ("80A"  89.1  4.05 114.3) ("90A"  101.6 4.05 133.4)
   ("100A" 114.3 4.5  152.4) ("125A" 139.8 4.85 190.5) ("150A" 165.2 4.85 228.6)
   ("200A" 216.3 5.85 304.8) ("250A" 267.4 6.6  381.0) ("300A" 318.5 6.9  457.2)
  )
)

;; 90도 숏 엘보 - ASME B16.9, KS B 1541/JIS B 2311 F(쇼트) 대조 확인 완료 : (호칭 OD t A)
(setq *PIPE-ELBOW-90SR*
 '(
   ("25A"  34.0  3.25 25.4) ("32A"  42.7  3.25 31.8) ("40A"  48.6  3.25 38.1)
   ("50A"  60.5  3.65 50.8) ("65A"  76.3  3.65 63.5) ("80A"  89.1  4.05 76.2)
   ("90A"  101.6 4.05 88.9) ("100A" 114.3 4.5  101.6) ("125A" 139.8 4.85 127.0)
   ("150A" 165.2 4.85 152.4) ("200A" 216.3 5.85 203.2) ("250A" 267.4 6.6  254.0)
   ("300A" 318.5 6.9  304.8)
  )
)

;; 45도 롱 엘보 - KS B 1541-92 / JIS B 2311-1991 실측 카탈로그값 (H 컬럼) : (호칭 OD t B)
(setq *PIPE-ELBOW-45LR*
 '(
   ("15A"  21.7  2.65 15.8) ("20A"  27.2  2.65 15.8) ("25A"  34.0  3.25 15.8)
   ("32A"  42.7  3.25 19.7) ("40A"  48.6  3.25 23.7) ("50A"  60.5  3.65 31.6)
   ("65A"  76.3  3.65 39.5) ("80A"  89.1  4.05 47.3) ("90A"  101.6 4.05 55.3)
   ("100A" 114.3 4.5  63.1) ("125A" 139.8 4.85 78.9) ("150A" 165.2 4.85 94.7)
   ("200A" 216.3 5.85 126.3) ("250A" 267.4 6.6  157.8) ("300A" 318.5 6.9  189.4)
  )
)

;; 45도 숏 엘보 - 근사값(참고용, R=1.0D 기준) : (호칭 OD t B)
(setq *PIPE-ELBOW-45SR*
 '(
   ("25A"  34.0  3.25 10.5) ("32A"  42.7  3.25 13.2) ("40A"  48.6  3.25 15.8)
   ("50A"  60.5  3.65 21.0) ("65A"  76.3  3.65 26.3) ("80A"  89.1  4.05 31.6)
   ("90A"  101.6 4.05 36.8) ("100A" 114.3 4.5  42.1) ("125A" 139.8 4.85 52.6)
   ("150A" 165.2 4.85 63.1) ("200A" 216.3 5.85 84.2) ("250A" 267.4 6.6  105.2)
   ("300A" 318.5 6.9  126.3)
  )
)

;; 동등 티 - ASME B16.9/KS B 1522 : (호칭 OD t C)
(setq *PIPE-TEE-EQUAL*
 '(
   ("15A"  21.7  2.65 25.0) ("20A"  27.2  2.65 29.0) ("25A"  34.0  3.25 38.0)
   ("32A"  42.7  3.25 48.0) ("40A"  48.6  3.25 57.0) ("50A"  60.5  3.65 64.0)
   ("65A"  76.3  3.65 76.0) ("80A"  89.1  4.05 86.0) ("90A"  101.6 4.05 95.0)
   ("100A" 114.3 4.5  105.0) ("125A" 139.8 4.85 124.0) ("150A" 165.2 4.85 143.0)
   ("200A" 216.3 5.85 178.0) ("250A" 267.4 6.6  216.0) ("300A" 318.5 6.9  254.0)
  )
)


;; 캡(관 끝마개) - 근사식 E = 0.5*OD+5 (돔 깊이, 참고용: 실제 카탈로그 미대조)
(setq *PIPE-CAP*
 '(
   ("15A"  21.7  2.65 15.8) ("20A"  27.2  2.65 18.6) ("25A"  34.0  3.25 22.0)
   ("32A"  42.7  3.25 26.4) ("40A"  48.6  3.25 29.3) ("50A"  60.5  3.65 35.2)
   ("65A"  76.3  3.65 43.1) ("80A"  89.1  4.05 49.5) ("90A"  101.6 4.05 55.8)
   ("100A" 114.3 4.5  62.1) ("125A" 139.8 4.85 74.9) ("150A" 165.2 4.85 87.6)
   ("200A" 216.3 5.85 113.2) ("250A" 267.4 6.6  138.7) ("300A" 318.5 6.9  164.2)
  )
)

;; ------------------------------------------------------------
;; 2. 공통 유틸리티
;; ------------------------------------------------------------

(defun PIPE:Dbg (s) (if *PIPE-DEBUG* (princ (strcat "\n[DEBUG] " s))))

;; AutoLISP 에는 tan 함수가 없으므로 직접 정의 (v1 의 45도 정면도 오류 원인)
(defun PIPE:Tan (a) (/ (sin a) (cos a)))

(defun PIPE:Num->Str (v / s)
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

(defun PIPE:IsFitting (ptype)
  (member ptype (list "EL90L" "EL90S" "EL45L" "EL45S" "EL180L" "EL180S" "TE" "RT" "CAP" "RED" "ERED"))
)

;; ---- 기본 도형 (블록 내부 레이어 *PIPE-BLKLAYER*, color=nil 이면 ByLayer) ----
(defun PIPE:Line (p1 p2 color)
  (entmake
    (append
      (list '(0 . "LINE") (cons 8 *PIPE-BLKLAYER*)
            (cons 10 (list (car p1) (cadr p1) 0.0))
            (cons 11 (list (car p2) (cadr p2) 0.0)))
      (if color (list (cons 62 color)))
    )
  )
)

(defun PIPE:Circle (ctr r color)
  (entmake
    (append
      (list '(0 . "CIRCLE") (cons 8 *PIPE-BLKLAYER*)
            (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r))
      (if color (list (cons 62 color)))
    )
  )
)

;; ARC 는 50(시작각) -> 51(끝각) 반시계 방향, 각도는 라디안
(defun PIPE:Arc (ctr r a1 a2 color)
  (entmake
    (append
      (list '(0 . "ARC") (cons 8 *PIPE-BLKLAYER*)
            (cons 10 (list (car ctr) (cadr ctr) 0.0)) (cons 40 r)
            (cons 50 a1) (cons 51 a2))
      (if color (list (cons 62 color)))
    )
  )
)

;; ptbList : ((점 . bulge) ...)  / bulge 0 이면 직선 구간
(defun PIPE:MakeLWPolyBulge (ptbList closed / dxf item)
  (setq dxf
    (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 *PIPE-BLKLAYER*)
          '(100 . "AcDbPolyline") (cons 90 (length ptbList)) (cons 70 (if closed 1 0)))
  )
  (foreach item ptbList
    (setq dxf (append dxf (list (cons 10 (list (car (car item)) (cadr (car item))))
                                (cons 42 (cdr item)))))
  )
  dxf
)

(defun PIPE:MakeLWPoly (ptlist closed)
  (PIPE:MakeLWPolyBulge (mapcar '(lambda (p) (cons p 0.0)) ptlist) closed)
)

;; ---- 선종류 패턴 (선종류 파일 없이 짧은 선/호 조각으로 직접 표현) ----
;; pat = (대시 간격 대시 간격 ...) 반복, s0 = 패턴 시작 오프셋(음수 가능)
;; 반환 : 0~len 구간으로 잘린 대시 구간 리스트 ((a b) ...)
(defun PIPE:PatternRanges (len pat s0 / res s i n d a b)
  (setq res nil s s0 i 0 n (length pat))
  (if (> len 1e-6)
    (while (< s len)
      (setq d (nth i pat))
      (if (= (rem i 2) 0)
        (progn
          (setq a (max 0.0 s) b (min len (+ s d)))
          (if (> (- b a) 1e-6) (setq res (cons (list a b) res)))
        )
      )
      (setq s (+ s d) i (rem (1+ i) n))
    )
  )
  (reverse res)
)

(defun PIPE:HidPat () (list (* 4.0 *PIPE-LS*) (* 2.0 *PIPE-LS*)))
(defun PIPE:CtrPat () (mapcar '(lambda (x) (* x *PIPE-LS*)) (list 12.0 2.0 3.0 2.0)))
;; 중심선을 가운데서 양쪽으로 그릴 때, 짧은 대시가 정확히 중앙에 오도록 하는 오프셋
(defun PIPE:CtrS0 () (* -15.5 *PIPE-LS*))

(defun PIPE:PatLine (p1 p2 pat s0 color / ang r)
  (setq ang (angle p1 p2))
  (foreach r (PIPE:PatternRanges (distance p1 p2) pat s0)
    (PIPE:Line (polar p1 ang (car r)) (polar p1 ang (cadr r)) color)
  )
)

;; a1 -> a2 방향으로 패턴 배치 (a2 < a1 허용)
(defun PIPE:PatArc (ctr rad a1 a2 pat s0 color / r sgn b1 b2)
  (setq sgn (if (< a2 a1) -1.0 1.0))
  (foreach r (PIPE:PatternRanges (* rad (abs (- a2 a1))) pat s0)
    (setq b1 (+ a1 (* sgn (/ (car r) rad)))
          b2 (+ a1 (* sgn (/ (cadr r) rad))))
    (PIPE:Arc ctr rad (min b1 b2) (max b1 b2) color)
  )
)

;; 은선(노랑 2) / 중심선(적색 1, *PIPE-CTRCOLOR*)
(defun PIPE:Hidden (p1 p2) (PIPE:PatLine p1 p2 (PIPE:HidPat) 0.0 2))

(defun PIPE:Center (p1 p2 / m)
  (setq m (list (/ (+ (car p1) (car p2)) 2.0) (/ (+ (cadr p1) (cadr p2)) 2.0)))
  (PIPE:PatLine m p1 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
  (PIPE:PatLine m p2 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
)

(defun PIPE:HiddenArc (ctr rad a1 a2) (PIPE:PatArc ctr rad a1 a2 (PIPE:HidPat) 0.0 2))

(defun PIPE:CenterArc (ctr rad a1 a2 / m)
  (setq m (/ (+ a1 a2) 2.0))
  (PIPE:PatArc ctr rad m a1 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
  (PIPE:PatArc ctr rad m a2 (PIPE:CtrPat) (PIPE:CtrS0) *PIPE-CTRCOLOR*)
)

;; ------------------------------------------------------------
;; 3. 작도 함수 (모든 형상은 원점 기준, 블록 기준점 = 0,0)
;; ------------------------------------------------------------

;; 파이프 단면 : 외경/내경 원 + 십자 중심선
(defun PIPE:DrawPipeSection (OD th / r1)
  (setq r1 (/ OD 2.0))
  (PIPE:Circle '(0.0 0.0) r1 nil)
  (PIPE:Circle '(0.0 0.0) (- r1 th) nil)
  (PIPE:Center (list (- r1) 0.0) (list r1 0.0))
  (PIPE:Center (list 0.0 (- r1)) (list 0.0 r1))
)

;; 파이프 정면/평면 : 외곽 사각형 + 내경 은선 + 축 중심선 (기준점 = 좌측 끝 중심)
(defun PIPE:DrawPipeFront (OD th L / h)
  (setq h (/ OD 2.0))
  (entmake (PIPE:MakeLWPoly (list (list 0.0 (- h)) (list L (- h)) (list L h) (list 0.0 h)) T))
  (PIPE:Hidden (list 0.0 (- h th)) (list L (- h th)))
  (PIPE:Hidden (list 0.0 (- th h)) (list L (- th h)))
  (PIPE:Center (list 0.0 0.0) (list L 0.0))
)

;; 엘보 측면(굽은 형상) : 굽힘 중심 = 원점, 0도 ~ ang 까지
;; CtE : 90도=A, 45도=B (중심-단면 거리)  ->  굽힘반경 R = CtE / tan(ang/2)
(defun PIPE:DrawElbowPlan (OD th CtE angDeg / ang Rc ro ri bulge)
  (setq ang   (* angDeg (/ pi 180.0))
        ;; 180도는 tan(ang/2)=tan(90도) 가 발산하므로 별도 처리 : 이 각도에서는
        ;; CtE 자체가 이미 굽힘반경 R 과 같음 (롱/숏 반경값을 그대로 사용)
        Rc    (if (>= angDeg 179.9) CtE (/ CtE (PIPE:Tan (/ ang 2.0))))
        ro    (/ OD 2.0)
        ri    (- ro th)
        bulge (PIPE:Tan (/ ang 4.0)))
  ;; 외곽 : 바깥 호 -> 끝단면 -> 안쪽 호 -> 시작단면  (v1 은 안쪽 호가 내경 기준이라 비대칭이었음)
  (entmake
    (PIPE:MakeLWPolyBulge
      (list
        (cons (list (+ Rc ro) 0.0) bulge)
        (cons (polar '(0.0 0.0) ang (+ Rc ro)) 0.0)
        (cons (polar '(0.0 0.0) ang (- Rc ro)) (- bulge))
        (cons (list (- Rc ro) 0.0) 0.0)
      )
      T
    )
  )
  ;; 관 내면 은선 + 굽힘 중심선
  (PIPE:HiddenArc '(0.0 0.0) (+ Rc ri) 0.0 ang)
  (PIPE:HiddenArc '(0.0 0.0) (- Rc ri) 0.0 ang)
  (PIPE:CenterArc '(0.0 0.0) Rc 0.0 ang)
)

;; 엘보 정면 : 측면도(굽은 형상)를 옆에서 본 투상. 기준점 = 시작 단면 중심
;; leg   = 끝단면 중심 높이 = R*sin(굴곡각)  -> 측면도 끝단 중심과 같은 높이
;; ratio = nil 이면 원(90도), 0~1 이면 타원 세로비 sin(굴곡각) (45도 = 0.7071)
;;         -> 타원 위/아래 끝이 측면도 끝단의 바깥/안쪽 모서리 높이와 일치
(defun PIPE:DrawElbowFront (OD leg ratio / h vr)
  (setq h (/ OD 2.0) vr (if ratio (* h ratio) h))
  (PIPE:Line (list (- h) 0.0) (list (- h) leg) nil)
  (PIPE:Line (list (- h) 0.0) (list h 0.0) nil)
  (PIPE:Line (list h 0.0) (list h leg) nil)
  (if ratio
    (entmake
      (list
        '(0 . "ELLIPSE") '(100 . "AcDbEntity") (cons 8 *PIPE-BLKLAYER*)
        '(100 . "AcDbEllipse")
        (cons 10 (list 0.0 leg 0.0))
        (cons 11 (list h 0.0 0.0))
        (cons 40 ratio) (cons 41 0.0) (cons 42 (* 2.0 pi))
      )
    )
    (PIPE:Circle (list 0.0 leg) h nil)
  )
  (PIPE:Center (list 0.0 0.0) (list 0.0 (+ leg vr)))
  (PIPE:Center (list (- h) leg) (list h leg))
)

;; 티 측면(T자 형상) : 본관 가로, 분기관 위쪽, 원점 = 본관/분기관 축 교점
(defun PIPE:DrawTeePlan (ODrun Crun ODbr M th / ro rb ri rbi)
  (setq ro (/ ODrun 2.0) rb (/ ODbr 2.0))
  (setq ri (- ro th) rbi (- rb th))
  (entmake
    (PIPE:MakeLWPoly
      (list
        (list (- Crun) (- ro)) (list Crun (- ro)) (list Crun ro)
        (list rb ro) (list rb M) (list (- rb) M)
        (list (- rb) ro) (list (- Crun) ro)
      )
      T
    )
  )
  ;; 관 내면 은선 (벽두께) - 본관은 분기부를 피해서 좌우로만, 분기관은 목 부분 전체 높이
  ;; v2.9 : 분기관 안지름 은선을 본관 바깥면(ro)이 아니라 본관 안지름(ri)까지 내려서
  ;; 그려야 분기관 보어가 본관 유로와 이어진 것처럼 보임(그전까지는 ro~ri 구간이 붕
  ;; 뜬 것처럼 끊겨 보여서 "측면도가 단면도처럼 안 보인다"는 문제의 원인이었음)
  (PIPE:Hidden (list (- Crun) (- ri)) (list Crun (- ri)))
  (PIPE:Hidden (list (- Crun) ri) (list (- rb) ri))
  (PIPE:Hidden (list rb ri) (list Crun ri))
  (PIPE:Hidden (list (- rbi) ri) (list (- rbi) M))
  (PIPE:Hidden (list rbi ri) (list rbi M))
  (PIPE:Center (list (- Crun) 0.0) (list Crun 0.0))
  (PIPE:Center (list 0.0 (- ro)) (list 0.0 M))
)

;; 티 정면(분기관 축 방향에서 본 모습) : 본관 사각형 + 분기관 개구부 원(중앙)
;; (v1 은 원이 본관 밖 M 위치에 떠 있었음 -> 분기 축은 본관 중심을 지나므로 원점으로 수정)
(defun PIPE:DrawTeeFront (ODrun Crun ODbr / ro)
  (setq ro (/ ODrun 2.0))
  (PIPE:Line (list (- Crun) (- ro)) (list Crun (- ro)) nil)
  (PIPE:Line (list Crun (- ro)) (list Crun ro) nil)
  (PIPE:Line (list Crun ro) (list (- Crun) ro) nil)
  (PIPE:Line (list (- Crun) ro) (list (- Crun) (- ro)) nil)
  (PIPE:Circle '(0.0 0.0) (/ ODbr 2.0) nil)
  (PIPE:Center (list (- Crun) 0.0) (list Crun 0.0))
  (PIPE:Center (list 0.0 (- ro)) (list 0.0 ro))
)

;; 캡(관마개) 측면 : 직관부(용접단) + 반구형 돔. 기준점 = 용접단면 중심
;; 돔 깊이는 파이프 반경(ro)으로 근사 (실측 R 값 없음 - 근사값)
(defun PIPE:DrawCapSide (OD th E / ro ri dStart)
  (setq ro (/ OD 2.0) ri (- ro th) dStart (max 0.0 (- E ro)))
  (if (> dStart 0.01)
    (progn
      (PIPE:Line (list 0.0 (- ro)) (list dStart (- ro)) nil)
      (PIPE:Line (list 0.0 ro) (list dStart ro) nil)
      (PIPE:Line (list 0.0 (- ro)) (list 0.0 ro) nil)
      (PIPE:Hidden (list 0.0 (- ri)) (list dStart (- ri)))
      (PIPE:Hidden (list 0.0 ri) (list dStart ri))
    )
  )
  (PIPE:Arc (list dStart 0.0) ro (- (/ pi 2.0)) (/ pi 2.0) nil)
  (PIPE:Center (list 0.0 0.0) (list (+ dStart ro) 0.0))
)

;; 180도 엘보(리턴벼드) 정면 : 양쪽 파이프 열림구(진입/배출단)를 나란히 표시
;; 중심 간격 = 2*Rc (P(180)=2R, S2/측면과 같은 Rc 사용) - 각 열림구는 외경/내경 원 + 중심선,
;; 상단은 벤드가 이어주는 연결부(외경 실선 / 내경은 은선)로 간략 표현
(defun PIPE:DrawEl180Front (OD th Rc / ro ri cx)
  (setq ro (/ OD 2.0) ri (- ro th) cx (* 2.0 Rc))
  (PIPE:Circle (list 0.0 0.0) ro nil)
  (PIPE:Circle (list 0.0 0.0) ri nil)
  (PIPE:Center (list (- ro) 0.0) (list ro 0.0))
  (PIPE:Center (list 0.0 (- ro)) (list 0.0 ro))
  (PIPE:Circle (list cx 0.0) ro nil)
  (PIPE:Circle (list cx 0.0) ri nil)
  (PIPE:Center (list (- cx ro) 0.0) (list (+ cx ro) 0.0))
  (PIPE:Center (list cx (- ro)) (list cx ro))
  (PIPE:Line (list 0.0 ro) (list cx ro) nil)
  (PIPE:Hidden (list 0.0 ri) (list cx ri))
)

;; 레듀서(동심) 테이퍼 측면 : 원점 = 대구경측(입구) 중심, x축 방향으로 HL만큼 테이퍼
;; 대구경(OD1,th1)에서 소구경(OD2,th2)까지 직선 테이퍼로 간략화(실제는 완만한 콘 형상)
(defun PIPE:DrawReducerSide (OD1 th1 OD2 th2 HL / ro1 ri1 ro2 ri2)
  (setq ro1 (/ OD1 2.0) ri1 (- ro1 th1) ro2 (/ OD2 2.0) ri2 (- ro2 th2))
  (entmake
    (PIPE:MakeLWPoly
      (list (list 0.0 (- ro1)) (list HL (- ro2)) (list HL ro2) (list 0.0 ro1))
      T
    )
  )
  (PIPE:Hidden (list 0.0 (- ri1)) (list HL (- ri2)))
  (PIPE:Hidden (list 0.0 ri1) (list HL ri2))
  (PIPE:Center (list 0.0 0.0) (list HL 0.0))
)

;; 레듀서(편심) 테이퍼 측면 : 바닥면(Flat On Bottom) 기준 - 바닥선은 평행 유지,
;; 소구경측 중심이 (OD1-OD2)/2 만큼 아래로 이동한 형상(현장에서 흔한 FOB 배관 기준)
(defun PIPE:DrawEccReducerSide (OD1 th1 OD2 th2 HL / ro1 ri1 ro2 ri2 topEnd cyEnd)
  (setq ro1 (/ OD1 2.0) ri1 (- ro1 th1) ro2 (/ OD2 2.0) ri2 (- ro2 th2))
  (setq topEnd (+ (- ro1) (* 2.0 ro2)) cyEnd (- ro2 ro1))
  (entmake
    (PIPE:MakeLWPoly
      (list (list 0.0 (- ro1)) (list HL (- ro1)) (list HL topEnd) (list 0.0 ro1))
      T
    )
  )
  (PIPE:Hidden (list 0.0 (+ (- ro1) th1)) (list HL (+ (- ro1) th2)))
  (PIPE:Hidden (list 0.0 (- ro1 th1)) (list HL (- topEnd th2)))
  (PIPE:Center (list 0.0 0.0) (list HL cyEnd))
)

;; 엘보 굴곡각 (라디안)
(defun PIPE:ElbowAng (ptype)
  (if (member ptype (list "EL45L" "EL45S")) (/ pi 4.0) (/ pi 2.0))
)

(defun PIPE:DrawByType (ptype vtype dims L / OD th C is45)
  (setq OD (nth 0 dims) th (nth 1 dims) C (nth 2 dims))
  (setq *PIPE-LS* (max 1.0 (/ OD 60.0)))   ; 큰 관일수록 은선/중심선 대시를 길게
  (setq is45 (member ptype (list "EL45L" "EL45S")))
  (cond
    ((member ptype (list "P" "SL"))
     (if (= vtype "S2") (PIPE:DrawPipeSection OD th) (PIPE:DrawPipeFront OD th L))
    )
    ((member ptype (list "EL90L" "EL90S" "EL45L" "EL45S"))
     (cond
       ((= vtype "F")
        ;; 측면도와 높이 일치 : 끝단면 중심 높이 = R*sin(ang), 끝단 타원 세로비 = sin(ang)
        ;; (R = C / tan(ang/2) , 90도는 sin=1 -> 높이 R(=A), 원)
        (PIPE:DrawElbowFront OD
          (* (/ C (PIPE:Tan (/ (PIPE:ElbowAng ptype) 2.0))) (sin (PIPE:ElbowAng ptype)))
          (if is45 (sin (PIPE:ElbowAng ptype)) nil)
        )
       )
       ((= vtype "S2") (PIPE:DrawElbowPlan OD th C (if is45 45.0 90.0)))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ((= ptype "TE")
     (cond
       ((= vtype "F")  (PIPE:DrawTeeFront OD C OD))
       ((= vtype "S2") (PIPE:DrawTeePlan OD C OD C th))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ((= ptype "RT")
     (cond
       ((= vtype "F")  (PIPE:DrawTeeFront OD C (nth 3 dims)))
       ((= vtype "S2") (PIPE:DrawTeePlan OD C (nth 3 dims) (nth 4 dims) th))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 180도 엘보(리턴벤드) : 평면(U자 곡선)이 Front/Side 모두에 해당 - U자 벤드는
    ;; 평면 형상 하나로 정면·측면이 같은 모습이 되므로(대칭), 두 view 모두 같은
    ;; 곡선을 그림. C = 굽힘반경 R (90도 롱/숏과 동일한 반경값을 그대로 사용)
    ((member ptype (list "EL180L" "EL180S"))
     (cond
       ((= vtype "F")  (PIPE:DrawEl180Front OD th C))
       ((= vtype "S2") (PIPE:DrawElbowPlan OD th C 180.0))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 캡(관마개) : Front/Section = 용접단 파이프 단면, Side = 직관부+돔 프로파일
    ((= ptype "CAP")
     (cond
       ((= vtype "S2") (PIPE:DrawCapSide OD th C))
       (T (PIPE:DrawPipeSection OD th))
     )
    )
    ;; 레듀서(동심) : Front = 대구경측 단면, Side = 테이퍼 외형, Section = 소구경측 단면
    ;; dims = (OD1 th1 OD2 th2 HL)
    ((= ptype "RED")
     (cond
       ((= vtype "F")  (PIPE:DrawPipeSection (nth 0 dims) (nth 1 dims)))
       ((= vtype "S2") (PIPE:DrawReducerSide (nth 0 dims) (nth 1 dims) (nth 2 dims) (nth 3 dims) (nth 4 dims)))
       (T (PIPE:DrawPipeSection (nth 2 dims) (nth 3 dims)))
     )
    )
    ;; 레듀서(편심) : Front = 대구경측 단면, Side = FOB 테이퍼 외형, Section = 소구경측 단면
    ((= ptype "ERED")
     (cond
       ((= vtype "F")  (PIPE:DrawPipeSection (nth 0 dims) (nth 1 dims)))
       ((= vtype "S2") (PIPE:DrawEccReducerSide (nth 0 dims) (nth 1 dims) (nth 2 dims) (nth 3 dims) (nth 4 dims)))
       (T (PIPE:DrawPipeSection (nth 2 dims) (nth 3 dims)))
     )
    )
  )
)

;; ------------------------------------------------------------
;; 4. 블록 생성 및 삽입 (명령행 BLOCK 미사용 -> DCL/참조편집 중에도 안전)
;; ------------------------------------------------------------

(defun PIPE:CreateBlockDef (blkname ptype vtype dims L)
  ;; 같은 이름이 있어도 항상 현재 코드로 다시 정의 (entmake BLOCK 은 기존 정의를 덮어씀)
  ;; -> 색상·형상 수정이 기존 도면의 같은 규격 블록에도 반영됨
  (entmake
    (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
          (cons 2 blkname) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 blkname) '(1 . ""))
  )
  (PIPE:DrawByType ptype vtype dims L)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd")))
)

;; 블록 재정의 후 화면 갱신 (이미 삽입된 같은 블록도 새 정의로 표시)
(defun PIPE:Regen ()
  (vl-catch-all-apply 'vla-regen (list (vla-get-activedocument (vlax-get-acad-object)) 1))
)

(defun PIPE:MakeBlockAndInsert (blkname ptype vtype dims L / pt scl rot)
  (if (tblsearch "BLOCK" blkname)
    (princ (strcat "\n[" blkname "] 기존 블록 정의를 현재 설정으로 갱신합니다."))
  )
  (PIPE:CreateBlockDef blkname ptype vtype dims L)
  (PIPE:Regen)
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

(defun PIPE:BuildBlockName (ptype name vtype L)
  (strcat
    (cond
      ((= ptype "P") "PIPE-")      ((= ptype "SL") "SLV-")
      ((= ptype "EL90L") "EL90L-") ((= ptype "EL90S") "EL90S-")
      ((= ptype "EL45L") "EL45L-") ((= ptype "EL45S") "EL45S-")
      ((= ptype "TE") "TEE-")      ((= ptype "RT") "RTEE-")
      ((= ptype "EL180L") "EL180L-") ((= ptype "EL180S") "EL180S-")
      ((= ptype "CAP") "CAP-")
      ((= ptype "RED") "RED-")      ((= ptype "ERED") "ERED-")
      (T "PART-")
    )
    name
    (cond
      ((PIPE:IsFitting ptype)
       (cond ((= vtype "F") "-F") ((= vtype "S2") "-SIDE") (T "-SEC")))
      ((= vtype "S2") "-S")
      ;; 길이를 이름에 넣어야 L 이 다른 파이프가 기존 블록으로 잘못 재사용되지 않음
      (T (strcat (if (= vtype "F") "-F" "-T") "-L" (PIPE:Num->Str L)))
    )
  )
)

;; ------------------------------------------------------------
;; 5. DCL 대화상자 구동
;; ------------------------------------------------------------

(setq PIPE:Tmp nil PIPE:CurrentKeys nil PIPE:CurPtype nil PIPE:CurFixL nil PIPE:Col4 "C")

(defun PIPE:GetDCLPath (fname)
  (cond ((findfile fname)) ((findfile (strcat *PIPE-FOLDER* fname))))
)

(defun PIPE:FindSelected (keys / k)
  (foreach ky keys
    (if (and (not k) (= (get_tile ky) "1")) (setq k ky))
  )
  k
)

(defun PIPE:PtypeName (ptype)
  (cond
    ((= ptype "P")     "1-1 PIPE")
    ((= ptype "EL90L") "1-2-1 90 Elbow Long Radius")
    ((= ptype "EL90S") "1-2-2 90 Elbow Short Radius")
    ((= ptype "EL45L") "1-2-3 45 Elbow Long Radius")
    ((= ptype "EL45S") "1-2-4 45 Elbow Short Radius")
    ((= ptype "TE")    "1-2-5 Equal Tee")
    ((= ptype "RT")    "1-2-6 Reducing Tee")
    ((= ptype "SL")    "1-2-7 Weld Sleeve")
    ((= ptype "EL180L") "1-2-8 180 Elbow(Return Bend) Long")
    ((= ptype "EL180S") "1-2-9 180 Elbow(Return Bend) Short")
    ((= ptype "CAP")    "1-2-10 Cap")
    ((= ptype "RED")    "1-2-11 Reducer (Concentric)")
    ((= ptype "ERED")   "1-2-12 Reducer (Eccentric)")
    (T ptype)
  )
)

;; 라디오 버튼 1개 선택형 (pipe_cat1 / pipe_cat2 / pipe_inputmode 공용)
(defun PIPE:RunChoiceDialog (dclid dlgname keys defKey caption / stat result)
  (setq PIPE:CurrentKeys keys PIPE:Tmp nil)
  (if (new_dialog dlgname dclid)
    (progn
      (if caption (set_tile "selname" caption))
      (set_tile defKey "1")
      (action_tile "accept" "(setq PIPE:Tmp (PIPE:FindSelected PIPE:CurrentKeys))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (PIPE:Dbg (strcat dlgname " stat=" (itoa stat)))
      (if (= stat 1) (setq result (cond (PIPE:Tmp) (T defKey))))
    )
    (princ (strcat "\n[SPPIPE] 대화상자 " dlgname " 를 열 수 없습니다 (DCL 확인)."))
  )
  result
)

;; 목록 표시용 문자열 : "100A   OD 114.3   t 4.5   C 152.4"
(defun PIPE:RowLabel (row)
  (strcat (car row)
          "   OD " (PIPE:Num->Str (nth 1 row))
          "   t " (PIPE:Num->Str (nth 2 row))
          (if (nth 3 row) (strcat "   " PIPE:Col4 " " (PIPE:Num->Str (nth 3 row))) ""))
)

(defun PIPE:RunListDialog (dclid tbl title / stat result)
  (setq PIPE:Tmp nil)
  (if (new_dialog "pipe_stdlist" dclid)
    (progn
      (set_tile "title" title)
      (start_list "sizelist")
      (mapcar 'add_list (mapcar 'PIPE:RowLabel tbl))
      (end_list)
      (set_tile "sizelist" "0")
      (action_tile "sizelist" "(if (= $reason 4) (progn (setq PIPE:Tmp $value) (done_dialog 1)))")
      (action_tile "accept" "(setq PIPE:Tmp (get_tile \"sizelist\"))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1)
        (setq result (nth (atoi (if (and PIPE:Tmp (/= PIPE:Tmp "")) PIPE:Tmp "0")) tbl))
      )
    )
  )
  result
)

;; 직접입력 확인 버튼 : 값 검증 후 문제 있으면 창을 닫지 않고 오류 표시
(defun PIPE:CustomAccept (/ v1 v2 v3 msg)
  (setq v1 (atof (get_tile "val1")) v2 (atof (get_tile "val2")) v3 (atof (get_tile "val3")))
  (setq msg
    (cond
      ((member PIPE:CurPtype (list "RED" "ERED"))
       (cond
         ((<= v1 0.0) "Large OD must be greater than 0.")
         ((or (<= v2 0.0) (>= v2 v1)) "Small OD must be 0 < Small OD < Large OD.")
       )
      )
      ((<= v1 0.0) "OD must be greater than 0.")
      ((or (<= v2 0.0) (>= v2 (/ v1 2.0))) "Thickness must be 0 < t < OD/2.")
      ((and (= PIPE:CurPtype "RT") (or (<= v3 0.0) (> v3 v1))) "Branch OD must be 0 < Branch <= Run OD.")
      ((and (= PIPE:CurPtype "SL") (<= v3 0.0)) "Sleeve length L must be greater than 0.")
      ((< v3 0.0) "Center-to-End must be 0 (auto) or positive.")
    )
  )
  (if msg
    (set_tile "error" msg)
    (progn (setq PIPE:Tmp (list v1 v2 v3)) (done_dialog 1))
  )
)

(defun PIPE:RunCustomDialog (dclid ptype / labels stat result)
  (setq PIPE:CurPtype ptype PIPE:Tmp nil)
  (setq labels
    (cond
      ((= ptype "RT") (list "Run OD :" "Run thickness t :" "Branch OD :"))
      ((= ptype "SL") (list "Outer dia. OD :" "Thickness t :" "Sleeve length L :"))
      ((= ptype "P") (list "Outer dia. OD :" "Thickness t :" ""))
      ((member ptype (list "EL180L" "EL180S")) (list "Outer dia. OD :" "Thickness t :" "Bend radius R (0=auto) :"))
      ((= ptype "CAP") (list "Outer dia. OD :" "Thickness t :" "Cap depth E (0=auto) :"))
      ((member ptype (list "RED" "ERED")) (list "Large OD (OD1) :" "Small OD (OD2) :" ""))
      (T (list "Outer dia. OD :" "Thickness t :" "Center-to-End (0=auto) :"))
    )
  )
  (if (new_dialog "pipe_custom" dclid)
    (progn
      (set_tile "lbl1" (nth 0 labels))
      (set_tile "lbl2" (nth 1 labels))
      (set_tile "lbl3" (nth 2 labels))
      (if (= (nth 2 labels) "")
        (mode_tile "val3" 1)
        (if (not (member ptype (list "RT" "SL" "RED" "ERED"))) (set_tile "val3" "0"))
      )
      (action_tile "accept" "(PIPE:CustomAccept)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq result PIPE:Tmp))
    )
  )
  result
)

;; 파이프/슬리브용 : Section 이면 길이 입력 비활성
(defun PIPE:UpdateLengthMode ()
  ;; 슬리브(관이음류)는 규격 길이 고정 -> 항상 비활성, 파이프는 Section 일 때만 비활성
  (mode_tile "length"
    (if (or PIPE:CurFixL (= (PIPE:FindSelected (list "F" "S2" "T2")) "S2")) 1 0))
)

(defun PIPE:ViewAccept (/ vt L)
  (setq vt (PIPE:FindSelected (list "F" "S2" "T2")))
  (setq L (if PIPE:CurFixL PIPE:CurFixL (atof (get_tile "length"))))
  (if (and (/= vt "S2") (<= L 0.0))
    (set_tile "error" "Length L must be greater than 0.")
    (progn (setq PIPE:Tmp (list vt L)) (done_dialog 1))
  )
)

(defun PIPE:ViewAcceptFt ()
  (setq PIPE:Tmp (list (PIPE:FindSelected (list "F" "S2" "T2")) nil))
  (done_dialog 1)
)

;; 도면형태 선택 (마지막 단계)
;;   파이프/슬리브 -> pipe_viewtype    : Front / Section / Top + 길이
;;   엘보/티       -> pipe_viewtype_ft : Front(끝단 방향) / Side(굽은·분기 형상) / Section
;; (v1 은 set_tile 로 라디오 버튼 라벨을 바꾸려 했으나 DCL 은 실행 중 라벨 변경이 안 되어
;;  화면 표시와 실제 작도 형태가 어긋났음 -> 대화상자를 분리)
(defun PIPE:RunViewTypeDialog (dclid ptype caption fixL / fit stat result)
  (setq PIPE:CurPtype ptype PIPE:Tmp nil PIPE:CurFixL fixL fit (PIPE:IsFitting ptype))
  (if (new_dialog (if fit "pipe_viewtype_ft" "pipe_viewtype") dclid)
    (progn
      (set_tile "selname2" caption)
      (if fit
        (progn
          (set_tile "F" "1")
          (if (= ptype "CAP") (mode_tile "T2" 1))
          (action_tile "accept" "(PIPE:ViewAcceptFt)")
        )
        (progn
          (set_tile "S2" "1")
          (set_tile "length" (if fixL (PIPE:Num->Str fixL) "1000"))
          (PIPE:UpdateLengthMode)
          (action_tile "F"  "(PIPE:UpdateLengthMode)")
          (action_tile "S2" "(PIPE:UpdateLengthMode)")
          (action_tile "T2" "(PIPE:UpdateLengthMode)")
          (action_tile "accept" "(PIPE:ViewAccept)")
        )
      )
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (and (= stat 1) PIPE:Tmp (car PIPE:Tmp)) (setq result PIPE:Tmp))
    )
  )
  result
)

;; ------------------------------------------------------------
;; 6. 치수 수집 / 메인 흐름
;; ------------------------------------------------------------

;; (규격표 제목 직접입력계수a 직접입력계수b)  ->  직접입력 자동 CtE = a*OD + b
(defun PIPE:TypeInfo (ptype)
  (cond
    ((= ptype "P")  (list *PIPE-DATA* "Pipe - KS D 3507" nil nil))
    ((= ptype "SL") (list *PIPE-SLEEVE* "Weld Sleeve - OD/t KS D 3507, L = sleeve length" nil nil))
    ((= ptype "EL90L") (list *PIPE-ELBOW-90LR* "90 Elbow Long - ASME B16.9 (C = A)" 1.5 0.0))
    ((= ptype "EL90S") (list *PIPE-ELBOW-90SR* "90 Elbow Short - ASME B16.9 (C = A)" 1.0 0.0))
    ((= ptype "EL45L") (list *PIPE-ELBOW-45LR* "45 Elbow Long - ASME B16.9 (C = B)" 0.6213 0.0))
    ((= ptype "EL45S") (list *PIPE-ELBOW-45SR* "45 Elbow Short - approx. (C = B)" 0.4142 0.0))
    ((= ptype "EL180L") (list *PIPE-ELBOW-90LR* "180 Elbow(Return Bend) Long - reuse 90 Elbow LR bend radius R" 1.5 0.0))
    ((= ptype "EL180S") (list *PIPE-ELBOW-90SR* "180 Elbow(Return Bend) Short - reuse 90 Elbow SR bend radius R" 1.0 0.0))
    ((= ptype "CAP") (list *PIPE-CAP* "Cap - approx. formula E=0.5*OD+5 (dome depth, reference only)" 0.5 5.0))
    ((= ptype "RED")  (list *PIPE-DATA* "Reducer(Concentric) - HL approx. formula, reference only" nil nil))
    ((= ptype "ERED") (list *PIPE-DATA* "Reducer(Eccentric) - HL approx. formula, reference only" nil nil))
    (T (list *PIPE-TEE-EQUAL* "Tee - ASME B16.9 (C)" 0.757 8.9))
  )
)

(defun PIPE:SmallerRows (tbl OD / out)
  (foreach r tbl (if (< (nth 1 r) (- OD 0.01)) (setq out (cons r out))))
  (reverse out)
)

;; 직접입력 CtE 가 형상 성립 가능한지 (굽힘반경 > OD/2)
(defun PIPE:CtEOK (ptype OD X)
  (cond
    ((member ptype (list "EL45L" "EL45S"))
     (> (/ X (PIPE:Tan (/ pi 8.0))) (/ OD 2.0)))
    ((= ptype "CAP") (> X 0.0))
    (T (> X (/ OD 2.0)))
  )
)

;; 축소티 분기관 중심-단면 거리 M 근사값
;; ASME B16.9 축소티의 M 은 본관 C 보다 약간 작은 값이므로 0.9*C 로 근사 (참고용)
(defun PIPE:ApproxM (Crun ODrun) (max (* 0.9 Crun) (+ (/ ODrun 2.0) 1.0)))

;; 임의 OD 에 대한 관 두께 근사(직접입력 레듀서용) : *PIPE-DATA* 표에서 선형보간
(defun PIPE:ApproxThFromOD (OD / below above r)
  (foreach r *PIPE-DATA*
    (cond
      ((<= (nth 1 r) OD) (setq below r))
      ((and (not above) (> (nth 1 r) OD)) (setq above r))
    )
  )
  (cond
    ((and below above)
     (+ (nth 2 below)
        (* (/ (- OD (nth 1 below)) (- (nth 1 above) (nth 1 below)))
           (- (nth 2 above) (nth 2 below)))))
    (below (nth 2 below))
    (above (nth 2 above))
    (T (* OD 0.04))
  )
)

;; 레듀서 전체길이 HL 근사식(참고용) - ASME B16.9 값과 유사한 범위가 되도록 회귀
(defun PIPE:ApproxReducerHL (OD1 OD2) (* 0.75 (+ OD1 OD2)))

(defun PIPE:GatherDims (dclid ptype imode / info row br c OD th X Cr th2 name dims)
  (setq info (PIPE:TypeInfo ptype))
  (setq PIPE:Col4 (cond ((= ptype "SL") "L") ((member ptype (list "EL180L" "EL180S")) "R") ((= ptype "CAP") "E") (T "C")))
  (cond
    ;; 축소티 - 표준 : 본관 -> (본관보다 작은 것만) 분기관
    ((and (= ptype "RT") (= imode "S"))
     ;; v2.8 : 목록에서 가장 작은 규격("15A")은 분기관을 고를 수 없으므로 처음부터 제외
     (setq row (PIPE:RunListDialog dclid (cdr *PIPE-TEE-EQUAL*) "Reducing Tee  1/2 : RUN size"))
     (if row
       (if (not (setq br (PIPE:SmallerRows *PIPE-TEE-EQUAL* (nth 1 row))))
         (alert (strcat "[SPPIPE] " (car row) " 보다 작은 분기관 규격이 없습니다.\n다른 RUN 규격을 선택하세요."))
         (progn
           (setq br (PIPE:RunListDialog dclid br
                      (strcat "Reducing Tee  2/2 : BRANCH size  (Run " (car row) ")")))
           (if br
             (setq name (strcat (car row) "x" (car br))
                   dims (list (nth 1 row) (nth 2 row) (nth 3 row) (nth 1 br)
                              (PIPE:ApproxM (nth 3 row) (nth 1 row))))
           )
         )
       )
     )
    )
    ;; 축소티 - 직접입력
    ((= ptype "RT")
     (if (setq c (PIPE:RunCustomDialog dclid ptype))
       (progn
         (setq OD (nth 0 c) th (nth 1 c) X (nth 2 c))
         (setq Cr (+ (* 0.757 OD) 8.9))
         (setq name (strcat "OD" (PIPE:Num->Str OD) "xOD" (PIPE:Num->Str X) "-T" (PIPE:Num->Str th))
               dims (list OD th Cr X (PIPE:ApproxM Cr OD)))
       )
     )
    )
    ;; 레듀서(동심/편심) - 표준 : 대구경 -> (대구경보다 작은 것만) 소구경
    ;; RT 와 동일한 이유로 목록에서 가장 작은 규격("15A")은 처음부터 제외
    ((and (member ptype (list "RED" "ERED")) (= imode "S"))
     (setq row (PIPE:RunListDialog dclid (cdr *PIPE-DATA*) "Reducer  1/2 : LARGE size"))
     (if row
       (if (not (setq br (PIPE:SmallerRows *PIPE-DATA* (nth 1 row))))
         (alert (strcat "[SPPIPE] " (car row) " 보다 작은 규격이 없습니다.\n다른 LARGE 규격을 선택하세요."))
         (progn
           (setq br (PIPE:RunListDialog dclid br
                      (strcat "Reducer  2/2 : SMALL size  (Large " (car row) ")")))
           (if br
             (setq name (strcat (car row) "x" (car br))
                   dims (list (nth 1 row) (nth 2 row) (nth 1 br) (nth 2 br)
                              (PIPE:ApproxReducerHL (nth 1 row) (nth 1 br))))
           )
         )
       )
     )
    )
    ;; 레듀서(동심/편심) - 직접입력 : 두께는 표준표 선형보간으로 자동 산출
    ((member ptype (list "RED" "ERED"))
     (if (setq c (PIPE:RunCustomDialog dclid ptype))
       (progn
         (setq OD (nth 0 c) X (nth 1 c))
         (setq th (PIPE:ApproxThFromOD OD) th2 (PIPE:ApproxThFromOD X))
         (setq name (strcat "OD" (PIPE:Num->Str OD) "xOD" (PIPE:Num->Str X))
               dims (list OD th X th2 (PIPE:ApproxReducerHL OD X)))
       )
     )
    )
    ;; 그 외 - 표준 목록
    ((= imode "S")
     (if (setq row (PIPE:RunListDialog dclid (nth 0 info) (nth 1 info)))
       (setq name (car row) dims (cdr row))
     )
    )
    ;; 그 외 - 직접입력
    (T
     (if (setq c (PIPE:RunCustomDialog dclid ptype))
       (progn
         (setq OD (nth 0 c) th (nth 1 c) X (nth 2 c))
         (setq name (strcat "OD" (PIPE:Num->Str OD) "-T" (PIPE:Num->Str th)))
         (cond
           ((= ptype "P") (setq dims (list OD th)))
           ((= ptype "SL")
            (setq dims (list OD th X)))   ; 길이는 블록이름 끝 -L 로 붙음
           (T
           (progn
             (if (<= X 0.0) (setq X (+ (* (nth 2 info) OD) (nth 3 info))))
             (if (PIPE:CtEOK ptype OD X)
               (setq name (strcat name "-C" (PIPE:Num->Str X)) dims (list OD th X))
               (princ "\n[SPPIPE] Center-to-End 값이 너무 작아 형상을 만들 수 없습니다.")
             )
           )
          )
         )
       )
     )
    )
  )
  (list name dims)
)

(defun PIPE:RunDialogFlow (dclfile / dclid go ptype dispName imode gd name dims vt L blk)
  (setq dclid (load_dialog dclfile) go T)
  (PIPE:Dbg (strcat "load_dialog -> " (itoa dclid)))
  (if (< dclid 0)
    (progn (princ (strcat "\n[SPPIPE] DCL 로드 실패: " dclfile)) (setq go nil dclid nil))
  )
  ;; 1) 분류 : PIPE / FITTING -> 세분류
  (if go
    (progn
      (setq ptype (PIPE:RunChoiceDialog dclid "pipe_cat1" (list "P" "FT") "P" nil))
      (if (= ptype "FT")
        (setq ptype (PIPE:RunChoiceDialog dclid "pipe_cat2"
                      (list "EL90L" "EL90S" "EL45L" "EL45S" "EL180L" "EL180S" "TE" "RT" "SL" "CAP") "EL90L" nil))
      )
      (if (not ptype) (setq go nil))
    )
  )
  ;; 2) 입력방식
  (if go
    (progn
      (setq dispName (PIPE:PtypeName ptype))
      (setq imode (PIPE:RunChoiceDialog dclid "pipe_inputmode" (list "S" "D") "S" dispName))
      (if (not imode) (setq go nil))
    )
  )
  ;; 3) 규격 / 치수
  (if go
    (progn
      (setq gd (PIPE:GatherDims dclid ptype imode) name (car gd) dims (cadr gd))
      (if (not dims) (setq go nil))
    )
  )
  ;; 4) 도면형태 (마지막)
  (if go
    (progn
      (setq vt (PIPE:RunViewTypeDialog dclid ptype (strcat dispName "   [" name "]")
                  (if (= ptype "SL") (nth 2 dims) nil)))
      (if (not vt) (setq go nil))
    )
  )
  (if dclid (unload_dialog dclid))
  ;; 5) 블록 생성/삽입
  (if go
    (progn
      (setq L (if (and (not (PIPE:IsFitting ptype)) (/= (car vt) "S2")) (cadr vt) nil))
      (setq blk (PIPE:BuildBlockName ptype name (car vt) L))
      (PIPE:MakeBlockAndInsert blk ptype (car vt) dims L)
    )
    (princ "\n[SPPIPE] 종료되었습니다.")
  )
)

;; ------------------------------------------------------------
;; 7. 오류 처리 / 명령 진입점
;; ------------------------------------------------------------

(defun PIPE:Restore ()
  (if PIPE:OldCmdEcho (setvar "CMDECHO" PIPE:OldCmdEcho))
  (setq *error* PIPE:OldError)
)

(defun PIPE:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPPIPE 오류] " msg))
  )
  (PIPE:Restore)
  (princ)
)

(defun C:SPPIPE (/ dclfile)
  (setq PIPE:OldError *error* *error* PIPE:Error)
  (setq PIPE:OldCmdEcho (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (if (setq dclfile (PIPE:GetDCLPath "SPPipe.dcl"))
    (PIPE:RunDialogFlow dclfile)
    (princ "\n[SPPIPE] SPPipe.dcl 을 찾지 못했습니다. SPPipe.lsp 와 같은 폴더(지원 경로)에 두세요.")
  )
  (PIPE:Restore)
  (princ)
)

(princ "\nSPPipe.lsp v2.9 로드 완료 - 명령어: SPPIPE (축소티 측면도 내부 은선 연결 수정)")
(princ)
