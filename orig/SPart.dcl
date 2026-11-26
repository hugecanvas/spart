//------------------------------------------------------------
// SPart.dcl v1 - Dialog for SPART command (SPart.lsp)
//------------------------------------------------------------

spa_menu : dialog {
  label = "SPART - Select Module";
  : radio_column {
    key = "menucol";
    label = "표준부품 모듈 선택 / Select Module";
    : radio_button { key = "k1"; label = "1. 배관류        (SPPIPE)"; }
    : radio_button { key = "k2"; label = "2. 형강류        (SPPROFILE)"; }
    : radio_button { key = "k3"; label = "3. BOLT류        (SPBOLT)"; }
    : radio_button { key = "k4"; label = "4. TAP류         (SPTAP)"; }
    : radio_button { key = "k5"; label = "5. GEAR류        (SPGEAR)"; }
    : radio_button { key = "k6"; label = "6. SPROCKET류    (SPSPROCKET)"; }
    : radio_button { key = "k7"; label = "7. BEARING류     (SPBEARING)"; }
    : radio_button { key = "k8"; label = "8. CHAIN류       (SPCHAIN)"; }
  }
  spacer;
  : row {
    alignment = centered;
    : button { key = "accept"; label = "  실행 >  "; is_default = true; fixed_width = true; width = 14; }
    : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
  }
}
