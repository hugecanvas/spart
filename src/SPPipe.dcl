//------------------------------------------------------------
// SPPipe.dcl v3.5 - Dialogs for SPPIPE command (SPPipe.lsp)
// Piping only : PIPE / PIPE FITTING (12 sub-types)
// v3.5 : pipe_schlist (schedule list after the size list)
// All dialog names start with "pipe_" (no clash with future stl_ / blt_ modules)
//------------------------------------------------------------

pipe_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

pipe_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

// ---- Step 1 : Pipe vs Fitting ----
pipe_cat1 : dialog {
  label = "SPPIPE Step 1 - Piping Type";
  : radio_column {
    key = "cat1col";
    label = "Select Type";
    : radio_button { key = "P";  label = "1-1. PIPE"; }
    : radio_button { key = "FT"; label = "1-2. PIPE Fitting"; }
  }
  spacer;
  pipe_nextcancel;
}

// ---- Step 2 : Fitting sub-type ----
pipe_cat2 : dialog {
  label = "SPPIPE Step 2 - Fitting Type";
  : radio_column {
    key = "cat2col";
    label = "Select Fitting";
    : radio_button { key = "EL90L"; label = "1-2-1. 90 Elbow Long Radius"; }
    : radio_button { key = "EL90S"; label = "1-2-2. 90 Elbow Short Radius"; }
    : radio_button { key = "EL45L"; label = "1-2-3. 45 Elbow Long Radius"; }
    : radio_button { key = "EL45S"; label = "1-2-4. 45 Elbow Short Radius"; }
    : radio_button { key = "TE";    label = "1-2-5. Equal Tee"; }
    : radio_button { key = "RT";    label = "1-2-6. Reducing Tee"; }
    : radio_button { key = "SL";    label = "1-2-7. Weld Sleeve"; }
    : radio_button { key = "EL180L"; label = "1-2-8. 180 Elbow(Return) Long"; }
    : radio_button { key = "EL180S"; label = "1-2-9. 180 Elbow(Return) Short"; }
    : radio_button { key = "CAP";    label = "1-2-10. Cap"; }
    : radio_button { key = "RED";    label = "1-2-11. Reducer (Concentric)"; }
    : radio_button { key = "ERED";   label = "1-2-12. Reducer (Eccentric)"; }
  }
  spacer;
  pipe_nextcancel;
}

// ---- Input mode ----
pipe_inputmode : dialog {
  label = "SPPIPE - Input Mode";
  : text { key = "selname"; width = 45; }
  : radio_row {
    key = "imoderow";
    label = "Input Mode";
    : radio_button { key = "S"; label = "Standard Size List"; }
    : radio_button { key = "D"; label = "Custom Dimension"; }
  }
  spacer;
  pipe_nextcancel;
}

// ---- Standard size list (double-click = OK) ----
pipe_stdlist : dialog {
  label = "SPPIPE - Select Standard Size";
  : text { key = "title"; width = 55; }
  : list_box {
    key = "sizelist";
    label = "Available Sizes (mm)";
    width = 55;
    height = 18;
    multiple_select = false;
  }
  spacer;
  pipe_okcancel;
}

// ---- Schedule (wall thickness) list : after the size list, v3.5 (double-click = OK) ----
// title up to 61 characters : "Reducing Tee  3/3 : SCHEDULE  (300A x 250A, t = run / branch)"
pipe_schlist : dialog {
  label = "SPPIPE - Select Schedule (Wall Thickness)";
  : text { key = "title"; width = 64; }
  : list_box {
    key = "schlist";
    label = "Available Schedules  (t = wall thickness, mm)";
    width = 55;
    height = 14;
    multiple_select = false;
  }
  spacer;
  pipe_okcancel;
}

// ---- Custom dimension entry ----
pipe_custom : dialog {
  label = "SPPIPE - Custom Dimensions (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { key = "lbl1"; width = 26; } : edit_box { key = "val1"; edit_width = 12; } }
    : row { : text { key = "lbl2"; width = 26; } : edit_box { key = "val2"; edit_width = 12; } }
    : row { : text { key = "lbl3"; width = 26; } : edit_box { key = "val3"; edit_width = 12; } }
  }
  spacer;
  pipe_okcancel;
  errtile;
}

// ---- View type (LAST step) : PIPE / SLEEVE ----
pipe_viewtype : dialog {
  label = "SPPIPE - Final Step : View Type";
  : text { key = "selname2"; width = 50; }
  : radio_row {
    key = "vtyperow";
    label = "View Type";
    : radio_button { key = "F";  label = "Front"; }
    : radio_button { key = "S2"; label = "Section"; }
    : radio_button { key = "T2"; label = "Top"; }
  }
  spacer;
  : edit_box { key = "length"; label = "Length L (mm)"; edit_width = 12; }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
  }
  spacer;
  pipe_okcancel;
  errtile;
}

// ---- View type (LAST step) : FITTING (elbow / tee) ----
pipe_viewtype_ft : dialog {
  label = "SPPIPE - Final Step : View Type (Fitting)";
  : text { key = "selname2"; width = 50; }
  : radio_column {
    key = "vtypecol";
    label = "View Type";
    : radio_button { key = "F";  label = "Front   - end view (leg + opening)"; }
    : radio_button { key = "S2"; label = "Side    - bend / branch profile"; }
    : radio_button { key = "T2"; label = "Section - pipe cross-section"; }
  }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
    : text { key = "pvnote"; width = 46; }
  }
  spacer;
  pipe_okcancel;
}
