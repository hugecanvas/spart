//------------------------------------------------------------
// SPBearing.dcl v3 - Dialogs for SPBEARING command (SPBearing.lsp)
// All dialog names start with "brg_"
//------------------------------------------------------------

brg_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}
brg_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

// ---- Step 0 : 중분류 ----
brg_cat : dialog {
  label = "SPBEARING Step 1 - Category";
  : radio_column {
    key = "catcol";
    label = "Select Category";
    : radio_button { key = "BALL"; label = "7-1. BALL BEARING (Deep Groove, 6000/6200/6300)"; }
    : radio_button { key = "UNIT"; label = "7-2. UNIT BEARING (Mounted Bearing Unit)"; }
  }
  spacer;
  brg_nextcancel;
}

brg_series : dialog {
  label = "SPBEARING Step 2 - Series (Deep Groove Ball Bearing)";
  : radio_column {
    key = "seriescol";
    label = "Select Series";
    : radio_button { key = "60"; label = "6000 series (light, narrow)"; }
    : radio_button { key = "62"; label = "6200 series (light)"; }
    : radio_button { key = "63"; label = "6300 series (medium)"; }
  }
  spacer;
  brg_nextcancel;
}

// ---- Unit bearing 세분류 ----
brg_unittype : dialog {
  label = "SPBEARING Step 2 - Unit Bearing Type";
  : radio_column {
    key = "unittypecol";
    label = "Select Type";
    : radio_button { key = "UCP";  label = "UCP  - Pillow Block (2-bolt, base mount)"; }
    : radio_button { key = "UCF";  label = "UCF  - Round Flange (4-bolt, flat surface mount)"; }
    : radio_button { key = "UCFL"; label = "UCFL - Oval Flange (2-bolt, flat surface mount)"; }
  }
  spacer;
  brg_nextcancel;
}

brg_inputmode : dialog {
  label = "SPBEARING - Input Mode";
  : radio_row {
    key = "imoderow"; label = "Input Mode";
    : radio_button { key = "S"; label = "Standard Size List"; }
    : radio_button { key = "D"; label = "Custom Dimension"; }
  }
  spacer;
  brg_nextcancel;
}

brg_stdlist : dialog {
  label = "SPBEARING - Select Standard Size";
  : text { key = "title"; width = 50; }
  : list_box { key = "sizelist"; label = "Sizes (mm)"; width = 55; height = 14; }
  spacer;
  brg_okcancel;
}

// ---- BALL BEARING 직접입력 ----
brg_custom : dialog {
  label = "SPBEARING - Custom Ball Bearing (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { width = 20; label = "Bore d :"; } : edit_box { key = "val1"; edit_width = 10; } }
    : row { : text { width = 20; label = "Outer dia. D :"; } : edit_box { key = "val2"; edit_width = 10; } }
    : row { : text { width = 20; label = "Width B :"; } : edit_box { key = "val3"; edit_width = 10; } }
  }
  spacer;
  brg_okcancel;
  errtile;
}

// ---- UNIT BEARING 직접입력 (UCP/UCF/UCFL 공용 - 라벨은 lsp 에서 채움) ----
brg_unitcustom : dialog {
  label = "SPBEARING - Custom Unit Bearing (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { key = "lbl1"; width = 24; } : edit_box { key = "u1"; edit_width = 10; } }
    : row { : text { key = "lbl2"; width = 24; } : edit_box { key = "u2"; edit_width = 10; } }
    : row { : text { key = "lbl3"; width = 24; } : edit_box { key = "u3"; edit_width = 10; } }
    : row { : text { key = "lbl4"; width = 24; } : edit_box { key = "u4"; edit_width = 10; } }
    : row { : text { key = "lbl5"; width = 24; } : edit_box { key = "u5"; edit_width = 10; } }
    : row { : text { key = "lbl6"; width = 24; } : edit_box { key = "u6"; edit_width = 10; } }
  }
  spacer;
  brg_okcancel;
  errtile;
}

// ---- 도면형태 : BALL BEARING (Front/Section) ----
brg_view : dialog {
  label = "SPBEARING - Final Step : View Type";
  : text { key = "selname2"; width = 40; }
  : radio_row {
    key = "vtyperow"; label = "View Type";
    : radio_button { key = "F";  label = "Front (axial, circular)"; }
    : radio_button { key = "S2"; label = "Section (simplified symbol)"; }
  }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
  }
  spacer;
  brg_okcancel;
}

// ---- 도면형태 : UCP (Front/Top) ----
brg_view_ucp : dialog {
  label = "SPBEARING - Final Step : View Type (Unit Bearing)";
  : text { key = "selname3"; width = 40; }
  : radio_column {
    key = "vtyperow2"; label = "View Type";
    : radio_button { key = "F";  label = "Front"; }
    : radio_button { key = "S2"; label = "Side"; }
    : radio_button { key = "T2"; label = "Top"; }
  }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
  }
  spacer;
  brg_okcancel;
}

// ---- 도면형태 : UCF / UCFL (Front/Side) ----
brg_view_flange : dialog {
  label = "SPBEARING - Final Step : View Type (Flange Unit)";
  : text { key = "selname4"; width = 40; }
  : radio_row {
    key = "vtyperow3"; label = "View Type";
    : radio_button { key = "F";  label = "Front (flange face, bolt pattern)"; }
    : radio_button { key = "S2"; label = "Side (profile)"; }
  }
  spacer;
  brg_okcancel;
}
