//------------------------------------------------------------
// SPSprocket.dcl v1 - Dialogs for SPSPROCKET command (SPSprocket.lsp)
// All dialog names start with "spk_"
//------------------------------------------------------------

spk_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}
spk_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

spk_inputmode : dialog {
  label = "SPSPROCKET - Chain Input Mode";
  : radio_row {
    key = "imoderow"; label = "Chain pitch / roller dia.";
    : radio_button { key = "S"; label = "Standard Chain No."; }
    : radio_button { key = "D"; label = "Custom Value"; }
  }
  spacer;
  spk_nextcancel;
}

spk_chainlist : dialog {
  label = "SPSPROCKET - Select Standard Roller Chain (KS B 1407)";
  : list_box { key = "chainlist"; label = "Chain No. / pitch p / roller dia dr (mm)"; width = 40; height = 12; }
  spacer;
  spk_okcancel;
}

spk_dims : dialog {
  label = "SPSPROCKET - Sprocket Dimensions (mm)";
  : text { key = "selname"; width = 45; }
  : boxed_column {
    label = "Dimensions";
    : row { : text { width = 24; label = "Chain pitch p :"; } : edit_box { key = "pitch"; edit_width = 10; } }
    : row { : text { width = 24; label = "Roller dia. dr :"; } : edit_box { key = "roller"; edit_width = 10; } }
    : row { : text { width = 24; label = "Teeth N :"; } : edit_box { key = "teeth"; edit_width = 10; } }
    : row { : text { width = 24; label = "Face width b :"; } : edit_box { key = "face"; edit_width = 10; } }
    : row { : text { width = 24; label = "Bore dia. (0=none) :"; } : edit_box { key = "bore"; edit_width = 10; } }
  }
  spacer;
  spk_okcancel;
  errtile;
}

spk_view : dialog {
  label = "SPSPROCKET - Final Step : View Type";
  : text { key = "selname2"; width = 40; }
  : radio_row {
    key = "vtyperow"; label = "View Type";
    : radio_button { key = "F";  label = "Front (axial, circular)"; }
    : radio_button { key = "S2"; label = "Side (face width)"; }
  }
  : boxed_column {
    label = "Preview (selected view)";
    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }
  }
  spacer;
  spk_okcancel;
}
