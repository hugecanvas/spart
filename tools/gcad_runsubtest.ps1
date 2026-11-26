# Counts how many times SPA:RunSub runs a sub-command that is cancelled (ESC = exit),
# that fails with an error, and that is not defined yet. Uses the SPart.lsp on the
# GstarCAD support path, in a NEW drawing of the running background GstarCAD.
$ErrorActionPreference = 'Stop'
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 500 }
function Get1($expr) { Send "(setvar `"USERS1`" (vl-princ-to-string $expr))"; $doc.GetVariable('USERS1') }

Send '(load "SPart.lsp")'
Send '(setq T34:n 0)'
# 1) cancelled sub-command (user presses ESC -> exit/quit error)
Send '(defun C:T34ESC () (setq T34:n (1+ T34:n)) (exit))'
Send '(SPA:RunSub "C:T34ESC" "SPart.lsp")'
"ESC case      : ran {0} time(s)" -f (Get1 'T34:n')
# 2) sub-command with a real error
Send '(setq T34:n 0)'
Send '(defun C:T34ERR () (setq T34:n (1+ T34:n)) (/ 1 0))'
Send '(SPA:RunSub "C:T34ERR" "SPart.lsp")'
"error case    : ran {0} time(s)" -f (Get1 'T34:n')
# 3) undefined command -> RunSub loads the file and runs it once
Send '(setq T34:n 0)'
Send '(setq C:T34LATE nil)'
Send '(SPA:RunSub "C:T34LATE" "SPart.lsp")'
"undefined case: ran {0} time(s) (no such command anywhere, should print not-found)" -f (Get1 'T34:n')
# 4) normal command
Send '(setq T34:n 0)'
Send '(defun C:T34OK () (setq T34:n (1+ T34:n)) (princ))'
Send '(SPA:RunSub "C:T34OK" "SPart.lsp")'
"normal case  : ran {0} time(s)" -f (Get1 'T34:n')
"*error* after : {0}" -f (Get1 '(if (= *error* SPA:Error) "SPA:Error" "restored")')
$doc.Close($false)
'closed test doc'
