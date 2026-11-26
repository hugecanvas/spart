;;; ============================================================
;;; SPart.lsp  v1.1 - 통합 실행 런처  (v1.1 2026-11-13: ESC/오류 시 하위 명령 재실행 수정)
;;; GstarCAD Mechanical 2026
;;;
;;; 명령어 : SPART
;;; 파일   : SPart.lsp + SPart.dcl (같은 폴더, lsp 만 로드)
;;; 이름규칙: 함수 SPA:xxx / 전역변수 *SPA-xxx* / DCL 대화상자 spa_xxx
;;;
;;; 역할 : 분류 선택창 1개를 띄워 사용자가 고른 하위 모듈의 실제 명령
;;;        (C:SPPIPE, C:SPPROFILE, ...) 을 그대로 호출합니다.
;;;        하위 모듈이 아직 로드되지 않았다면(=gcaddoc.lsp 자동 로드를
;;;        안 쓰거나, SPart.lsp 만 먼저 로드한 경우) 이 파일이 대신
;;;        findfile 로 찾아서 로드한 뒤 실행합니다.
;;;
;;; 이 파일은 8개 모듈과 완전히 독립적입니다. 8개 모듈 lsp 를 먼저
;;; 로드해 둘 필요가 없고, SPart.lsp 하나만 APPLOAD 해도 동작합니다.
;;; ============================================================

(vl-load-com)

(setq *SPA-FOLDER* "D:\\설계자료\\LISP\\")

;; (번호 이름 한글설명 명령문자열 파일명)
(setq *SPA-MENU*
 '(
   ("1" "SPPIPE"     "1. 배관류"      "C:SPPIPE"     "SPPipe.lsp")
   ("2" "SPPROFILE"  "2. 형강류"      "C:SPPROFILE"  "SPProfile.lsp")
   ("3" "SPBOLT"     "3. BOLT류"      "C:SPBOLT"     "SPBolt.lsp")
   ("4" "SPTAP"      "4. TAP류"       "C:SPTAP"      "SPTap.lsp")
   ("5" "SPGEAR"     "5. GEAR류"      "C:SPGEAR"     "SPGear.lsp")
   ("6" "SPSPROCKET" "6. SPROCKET류"  "C:SPSPROCKET" "SPSprocket.lsp")
   ("7" "SPBEARING"  "7. BEARING류"   "C:SPBEARING"  "SPBearing.lsp")
   ("8" "SPCHAIN"    "8. CHAIN류"     "C:SPCHAIN"    "SPChain.lsp")
  )
)

(defun SPA:GetDCLPath (fname) (cond ((findfile fname)) ((findfile (strcat *SPA-FOLDER* fname)))))

;; 해당 lsp 파일을 찾아 로드 (findfile 로 못 찾으면 안내만 하고 nil 반환)
(defun SPA:LoadFile (fname / f r)
  (setq f (SPA:GetDCLPath fname))
  (cond
    ((not f)
     (princ (strcat "\n[SPART] " fname " 파일을 찾지 못했습니다. 지원 파일 검색 경로를 확인하세요."))
     nil
    )
    ((vl-catch-all-error-p (setq r (vl-catch-all-apply 'load (list f))))
     (princ (strcat "\n[SPART] " fname " 로드 오류: " (vl-catch-all-error-message r)))
     nil
    )
    (T T)
  )
)

;; cmdStr(예: "C:SPPIPE") 를 심볼로 바꿔 직접 호출. 정의돼 있지 않으면
;; fname 을 로드한 뒤 한 번 더 시도.
;; v1.1 : 정의돼 있는지 먼저 확인하고, 없을 때만 로드한 뒤 딱 한 번 실행.
;;   (v1 은 첫 실행의 모든 오류 - ESC 취소 포함 - 를 '미로드'로 보고 파일을 다시
;;    로드해 명령을 한 번 더 실행했음. ESC 를 누르면 같은 명령이 처음부터 다시 뜸)
;;   하위 명령의 오류는 vl-catch-all-apply 가 잡고, 시스템변수/*error* 복원은
;;   C:SPART 의 SPA:Restore 가 맡는다.
(defun SPA:RunSub (cmdStr fname / sym r msg)
  (setq sym (read cmdStr))
  (if (not (eval sym)) (SPA:LoadFile fname))
  (cond
    ((not (eval sym))
     (princ (strcat "\n[SPART] " cmdStr " 명령을 찾지 못했습니다 (" fname " 확인)."))
    )
    ((vl-catch-all-error-p (setq r (vl-catch-all-apply sym nil)))
     (setq msg (vl-catch-all-error-message r))
     (if (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*"))
       (princ (strcat "\n[SPART] " cmdStr " 실행 오류: " msg))
     )
    )
  )
  (princ)
)

;; ------------------------------------------------------------
;; 메뉴 대화상자
;; ------------------------------------------------------------
(setq SPA:Tmp nil)
(defun SPA:FindSelected (/ k)
  (foreach row *SPA-MENU*
    (if (and (not k) (= (get_tile (strcat "k" (car row))) "1")) (setq k (car row)))
  )
  k
)

(defun SPA:RunMenuDialog (dclid / stat idx)
  (setq SPA:Tmp nil)
  (if (new_dialog "spa_menu" dclid)
    (progn
      (set_tile "k1" "1")
      (action_tile "accept" "(setq SPA:Tmp (SPA:FindSelected))(done_dialog 1)")
      (action_tile "cancel" "(done_dialog 0)")
      (setq stat (start_dialog))
      (if (= stat 1) (setq idx SPA:Tmp))
    )
    (princ "\n[SPART] 대화상자 spa_menu 를 열 수 없습니다.")
  )
  idx
)

(defun SPA:Restore () (if SPA:OldCmdEcho (setvar "CMDECHO" SPA:OldCmdEcho)) (setq *error* SPA:OldError))
(defun SPA:Error (msg)
  (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*,*BREAK*,*취소*")))
    (princ (strcat "\n[SPART 오류] " msg)))
  (SPA:Restore) (princ)
)

(defun C:SPART (/ dclfile dclid idx row)
  (setq SPA:OldError *error* *error* SPA:Error)
  (setq SPA:OldCmdEcho (getvar "CMDECHO")) (setvar "CMDECHO" 0)
  (setq dclfile (SPA:GetDCLPath "SPart.dcl"))
  (if (not dclfile)
    (princ "\n[SPART] SPart.dcl 을 찾지 못했습니다. SPart.lsp 와 같은 폴더(지원 경로)에 두세요.")
    (progn
      (setq dclid (load_dialog dclfile))
      (if (< dclid 0)
        (princ (strcat "\n[SPART] DCL 로드 실패: " dclfile))
        (progn
          (setq idx (SPA:RunMenuDialog dclid))
          (unload_dialog dclid)
          (if idx
            (progn
              (setq row (assoc idx *SPA-MENU*))
              (princ (strcat "\n[SPART] " (nth 2 row) " (" (nth 1 row) ") 실행"))
              (SPA:RunSub (nth 3 row) (nth 4 row))
            )
            (princ "\n[SPART] 종료되었습니다.")
          )
        )
      )
    )
  )
  (SPA:Restore) (princ)
)

(princ "\nSPart.lsp v1.1 로드 완료 - 명령어: SPART (통합 실행 메뉴)")
(princ)
