# Loads the deployed SP*.lsp into a NEW drawing of the running background GstarCAD
# and evaluates the block-name builders, so the real AutoLISP reader/evaluator is used.
$ErrorActionPreference = 'Stop'
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
foreach ($f in 'SPGear', 'SPSprocket', 'SPChain', 'SPTap', 'SPBearing') { Send "(load `"$f.lsp`")" }
$exprs = [ordered]@{
  'gear'      = '(GER:BuildBlockName (list 2.0 20 20.0 15.0) "F")'
  'gear0'     = '(GER:BuildBlockName (list 2.5 30 10.0 0.0) "S2")'
  'spk-std'   = '(SPK:BuildBlockName "No40" (list 12.7 7.92 20 10.0 0.0) "F")'
  'spk-cust'  = '(SPK:BuildBlockName "CUSTOM" (list 15.875 10.16 20 10.0 20.0) "S2")'
  'chn-std'   = '(CHN:BuildBlockName "No40" (list 12.7 7.92 3.97 12.0) "F" 100.0)'
  'chn-cust'  = '(CHN:BuildBlockName "CUSTOM" (list 15.875 10.16 5.09 15.0) "S2" 100.0)'
  'tap-blind' = '(TAP:BuildBlockName "M10" "S2" 30.0 T 15.0 T nil)'
  'tap-thru'  = '(TAP:BuildBlockName "G1/2" "S2" 30.0 nil 15.0 T T)'
  'tap-top'   = '(TAP:BuildBlockName "M10" "T2" 30.0 T 15.0 nil nil)'
  'brg-tag'   = '(BRG:BuildBlockName (strcat "UCP-C" (BRG:CustomTag (list 25 140 38 13 36.5 34.1))) "F")'
}
$i = 1
foreach ($k in $exprs.Keys) {
  Send "(setvar `"USERS$i`" $($exprs[$k]))"
  "{0,-10} {1}" -f $k, $doc.GetVariable("USERS$i")
  $i++; if ($i -gt 5) { $i = 1 }
}
$doc.Close($false)
'closed test doc'
