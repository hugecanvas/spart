//------------------------------------------------------------
// SPProfile.dcl v1 - Dialogs for SPPROFILE command (SPProfile.lsp)
// Steel shapes : ANGLE / CHANNEL / H-BEAM / I-BEAM / SQ-TUBE
// All dialog names start with "stl_"
//------------------------------------------------------------

stl_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

stl_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

// ---- Step 1 : Shape type ----
stl_cat : dialog {
  label = "SPPROFILE Step 1 - Steel Shape";
  : radio_column {
    key = "catcol";
    label = "Select Shape";
    : radio_button { key = "AN"; label = "2-1. ANGLE   (L)"; }
    : radio_button { key = "CH"; label = "2-2. CHANNEL (C)"; }
    : radio_button { key = "HB"; label = "2-3. H-BEAM  (H)"; }
    : radio_button { key = "IB"; label = "2-4. I-BEAM  (I)"; }
    : radio_button { key = "SQ"; label = "2-5. SQUARE/RECT TUBE (STKR)"; }
  }
  spacer;
  stl_nextcancel;
}

// ---- Input mode ----
stl_inputmode : dialog {
  label = "SPPROFILE - Input Mode";
  : text { key = "selname"; width = 45; }
  : radio_row {
    key = "imoderow";
    label = "Input Mode";
    : radio_button { key = "S"; label = "Standard Size List"; }
    : radio_button { key = "D"; label = "Custom Dimension"; }
  }
  spacer;
  stl_nextcancel;
}

// ---- Standard size list (double-click = OK) ----
stl_stdlist : dialog {
  label = "SPPROFILE - Select Standard Size";
  : text { key = "title"; width = 50; }
  : list_box {
    key = "sizelist";
    label = "Available Sizes (mm)   ~kg/m = approx. (no fillet)";
    width = 50;
    height = 20;
    multiple_select = false;
  }
  spacer;
  stl_okcancel;
}

// ---- Custom dimension entry ----
stl_custom : dialog {
  label = "SPPROFILE - Custom Dimensions (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { key = "lbl1"; width = 22; } : edit_box { key = "val1"; edit_width = 12; } }
    : row { : text { key = "lbl2"; width = 22; } : edit_box { key = "val2"; edit_width = 12; } }
    : row { : text { key = "lbl3"; width = 22; } : edit_box { key = "val3"; edit_width = 12; } }
    : row { : text { key = "lbl4"; width = 22; } : edit_box { key = "val4"; edit_width = 12; } }
  }
  spacer;
  stl_okcancel;
  errtile;
}

// ---- View type (LAST step) + length ----
stl_viewtype : dialog {
  label = "SPPROFILE - Final Step : View Type";
  : text { key = "selname2"; width = 50; }
  : radio_row {
    key = "vtyperow";
    label = "View Type";
    : radio_button { key = "F";  label = "Front (elevation)"; }
    : radio_button { key = "S2"; label = "Section"; }
    : radio_button { key = "T2"; label = "Top (plan)"; }
  }
  spacer;
  : edit_box { key = "length"; label = "Length L (mm)"; edit_width = 12; }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
  }
  spacer;
  stl_okcancel;
  errtile;
}
