//------------------------------------------------------------
// SPChain.dcl v1.1 - Dialogs for SPCHAIN command (SPChain.lsp)
// All dialog names start with "chn_"
//------------------------------------------------------------

chn_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}
chn_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

chn_inputmode : dialog {
  label = "SPCHAIN - Input Mode";
  : radio_row {
    key = "imoderow"; label = "Chain Spec";
    : radio_button { key = "S"; label = "Standard Chain No."; }
    : radio_button { key = "D"; label = "Custom Value"; }
  }
  spacer;
  chn_nextcancel;
}

chn_chainlist : dialog {
  label = "SPCHAIN - Select Standard Roller Chain (KS B 1407)";
  : list_box { key = "chainlist"; label = "Chain No. / pitch p / roller dia dr (mm)"; width = 40; height = 12; }
  spacer;
  chn_okcancel;
}

chn_custom : dialog {
  label = "SPCHAIN - Custom Chain Dimensions (mm)";
  : boxed_column {
    label = "Dimensions";
    : row { : text { width = 24; label = "Pitch p :"; } : edit_box { key = "pitch"; edit_width = 10; } }
    : row { : text { width = 24; label = "Roller dia. dr :"; } : edit_box { key = "roller"; edit_width = 10; } }
    : row { : text { width = 24; label = "Pin dia. :"; } : edit_box { key = "pindia"; edit_width = 10; } }
    : row { : text { width = 24; label = "Plate height h :"; } : edit_box { key = "platewidth"; edit_width = 10; } }
    : row { : text { width = 24; label = "Inner width b1 :"; } : edit_box { key = "innerwidth"; edit_width = 10; } }
    : row { : text { width = 24; label = "Plate thickness T :"; } : edit_box { key = "platethk"; edit_width = 10; } }
    : row { : text { width = 24; label = "Pin length (overall) :"; } : edit_box { key = "pinlen"; edit_width = 10; } }
  }
  spacer;
  chn_okcancel;
  errtile;
}

chn_view : dialog {
  label = "SPCHAIN - Final Step : View Type";
  : text { key = "selname2"; width = 40; }
  : radio_row {
    key = "vtyperow"; label = "View Type";
    : radio_button { key = "T2"; label = "Side (repeating pattern)"; }
    : radio_button { key = "S2"; label = "Section (across chain at a pin)"; }
  }
  : edit_box { key = "length"; label = "Length L (mm)"; edit_width = 10; }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
  }
  spacer;
  chn_okcancel;
  errtile;
}
