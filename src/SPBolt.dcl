//------------------------------------------------------------
// SPBolt.dcl v1 - Dialogs for SPBOLT command (SPBolt.lsp)
// HEX BOLT / HEX NUT / WRENCH BOLT / FLAT WASHER / SPRING WASHER
// All dialog names start with "blt_"
//------------------------------------------------------------

blt_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

blt_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

// ---- Step 1 : Item ----
blt_cat : dialog {
  label = "SPBOLT Step 1 - Bolt / Nut / Washer";
  : radio_column {
    key = "catcol";
    label = "Select Item";
    : radio_button { key = "HB"; label = "3-1. HEX BOLT"; }
    : radio_button { key = "HN"; label = "3-2. HEX NUT"; }
    : radio_button { key = "WB"; label = "3-3. WRENCH BOLT (Socket head)"; }
    : radio_button { key = "FW"; label = "3-4. FLAT WASHER"; }
    : radio_button { key = "SW"; label = "3-5. SPRING WASHER"; }
    : radio_button { key = "TR"; label = "3-6. THREADED ROD (no head, 1 m)"; }
  }
  spacer;
  blt_nextcancel;
}

// ---- Input mode ----
blt_inputmode : dialog {
  label = "SPBOLT - Input Mode";
  : text { key = "selname"; width = 45; }
  : radio_row {
    key = "imoderow";
    label = "Input Mode";
    : radio_button { key = "S"; label = "Standard Size List"; }
    : radio_button { key = "D"; label = "Custom Dimension"; }
  }
  spacer;
  blt_nextcancel;
}

// ---- Standard size list (double-click = OK) ----
blt_stdlist : dialog {
  label = "SPBOLT - Select Standard Size";
  : text { key = "title"; width = 55; }
  : list_box {
    key = "sizelist";
    label = "Available Sizes (mm)";
    width = 55;
    height = 16;
    multiple_select = false;
  }
  spacer;
  blt_okcancel;
}

// ---- Custom dimension entry (unused rows are disabled) ----
blt_custom : dialog {
  label = "SPBOLT - Custom Dimensions (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { key = "lbl1"; width = 22; } : edit_box { key = "val1"; edit_width = 12; } }
    : row { : text { key = "lbl2"; width = 22; } : edit_box { key = "val2"; edit_width = 12; } }
    : row { : text { key = "lbl3"; width = 22; } : edit_box { key = "val3"; edit_width = 12; } }
    : row { : text { key = "lbl4"; width = 22; } : edit_box { key = "val4"; edit_width = 12; } }
    : row { : text { key = "lbl5"; width = 22; } : edit_box { key = "val5"; edit_width = 12; } }
    : row { : text { key = "lbl6"; width = 22; } : edit_box { key = "val6"; edit_width = 12; } }
  }
  spacer;
  blt_okcancel;
  errtile;
}

// ---- View type (LAST step) + thread + length ----
blt_viewtype : dialog {
  label = "SPBOLT - Final Step : View Type";
  : text { key = "selname2"; width = 50; }
  : radio_column {
    key = "vtypecol";
    label = "View Type";
    : radio_button { key = "F";  label = "Front - 3 flats visible (height = across corners)"; }
    : radio_button { key = "S2"; label = "Side  - 2 flats visible (height = across flats)"; }
    : radio_button { key = "T2"; label = "Top   - head / axial end view"; }
  }
  : radio_row {
    key = "thdrow";
    label = "Thread (bolt only)";
    : radio_button { key = "PT"; label = "Partial Thread"; }
    : radio_button { key = "FT"; label = "Full Thread"; }
  }
  : edit_box { key = "length"; label = "Length L under head (mm)"; edit_width = 10; }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
    : text { key = "pvnote"; width = 46; }
  }
  spacer;
  blt_okcancel;
  errtile;
}
