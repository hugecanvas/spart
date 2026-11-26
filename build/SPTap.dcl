//------------------------------------------------------------
// SPTap.dcl v1 - Dialogs for SPTAP command (SPTap.lsp)
// TAP holes : Metric Coarse/Fine, G(PF) parallel, Rc(PT) taper
// All dialog names start with "tap_"
//------------------------------------------------------------

tap_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

tap_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

// ---- Step 1 : Item ----
tap_cat : dialog {
  label = "SPTAP Step 1 - Tap Thread Type";
  : radio_column {
    key = "catcol";
    label = "Select Type";
    : radio_button { key = "MC"; label = "4-1. METRIC COARSE  (M)"; }
    : radio_button { key = "MF"; label = "4-2. METRIC FINE    (M x P)"; }
    : radio_button { key = "G";  label = "4-3. PARALLEL PIPE  G (PF)"; }
    : radio_button { key = "RC"; label = "4-4. TAPER PIPE     Rc (PT)"; }
  }
  spacer;
  tap_nextcancel;
}

// ---- Input mode ----
tap_inputmode : dialog {
  label = "SPTAP - Input Mode";
  : text { key = "selname"; width = 45; }
  : radio_row {
    key = "imoderow";
    label = "Input Mode";
    : radio_button { key = "S"; label = "Standard Size List"; }
    : radio_button { key = "D"; label = "Custom Dimension"; }
  }
  spacer;
  tap_nextcancel;
}

// ---- Standard size list ----
tap_stdlist : dialog {
  label = "SPTAP - Select Standard Size";
  : text { key = "title"; width = 50; }
  : list_box {
    key = "sizelist";
    label = "Available Sizes (mm)";
    width = 50;
    height = 16;
    multiple_select = false;
  }
  spacer;
  tap_okcancel;
}

// ---- Custom dimension ----
tap_custom : dialog {
  label = "SPTAP - Custom Thread (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { width = 24; label = "Major dia. d :"; } : edit_box { key = "val1"; edit_width = 12; } }
    : row { : text { width = 24; label = "Pitch P :"; } : edit_box { key = "val2"; edit_width = 12; } }
    : row { : text { width = 24; label = "Tap drill (0=auto) :"; } : edit_box { key = "val3"; edit_width = 12; } }
  }
  spacer;
  tap_okcancel;
  errtile;
}

// ---- Hole type + depth + options ----
tap_hole : dialog {
  label = "SPTAP - Hole Type";
  : text { key = "selname2"; width = 50; }
  : radio_row {
    key = "holerow";
    label = "Hole Type";
    : radio_button { key = "BLIND"; label = "Blind (¸·Èû)"; }
    : radio_button { key = "THRU";  label = "Through (°üÅë)"; }
  }
  : edit_box { key = "length"; label = "Through length L (mm)"; edit_width = 10; }
  : radio_row {
    key = "engrow";
    label = "Engagement Depth";
    : radio_button { key = "EAUTO";   label = "Auto (1.5D, Rc = ISO 7 gauge length)"; }
    : radio_button { key = "ECUSTOM"; label = "Custom :"; }
  }
  : edit_box { key = "engage"; label = "Depth (mm)"; edit_width = 10; }
  : boxed_row {
    label = "Options";
    : toggle { key = "CHAMF"; label = "90 deg chamfer at entry"; }
    : toggle { key = "HATCH"; label = "Section hatch"; }
  }
  spacer;
  tap_okcancel;
  errtile;
}

// ---- View type (LAST step) ----
tap_viewtype : dialog {
  label = "SPTAP - Final Step : View Type";
  : text { key = "selname3"; width = 50; }
  : radio_row {
    key = "vtyperow";
    label = "View Type";
    : radio_button { key = "S2"; label = "Section (axial)"; }
    : radio_button { key = "T2"; label = "Top (end view)"; }
  }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
    : text { key = "pvnote"; width = 46; }
  }
  spacer;
  tap_okcancel;
}
