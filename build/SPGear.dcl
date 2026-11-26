//------------------------------------------------------------
// SPGear.dcl v1 - Dialogs for SPGEAR command (SPGear.lsp)
// All dialog names start with "ger_"
//------------------------------------------------------------

ger_okcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  OK  "; is_default = true; fixed_width = true; width = 12; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}
ger_nextcancel : row {
  alignment = centered;
  : button { key = "accept"; label = "  Next >  "; is_default = true; fixed_width = true; width = 14; }
  : button { key = "cancel"; label = "Cancel"; is_cancel = true; fixed_width = true; width = 12; }
}

ger_inputmode : dialog {
  label = "SPGEAR - Module Input Mode";
  : radio_row {
    key = "imoderow"; label = "Module m";
    : radio_button { key = "S"; label = "Standard List"; }
    : radio_button { key = "D"; label = "Custom Value"; }
  }
  spacer;
  ger_nextcancel;
}

ger_modlist : dialog {
  label = "SPGEAR - Select Standard Module (KS B 0102)";
  : list_box { key = "modlist"; label = "Module m (mm)"; width = 30; height = 14; }
  spacer;
  ger_okcancel;
}

ger_dims : dialog {
  label = "SPGEAR - Spur Gear Dimensions (mm)";
  : text { key = "selname"; width = 45; }
  : boxed_column {
    label = "Dimensions";
    : row { : text { width = 22; label = "Module m :"; } : edit_box { key = "modval"; edit_width = 10; } }
    : row { : text { width = 22; label = "Teeth z :"; } : edit_box { key = "teeth"; edit_width = 10; } }
    : row { : text { width = 22; label = "Face width b :"; } : edit_box { key = "face"; edit_width = 10; } }
    : row { : text { width = 22; label = "Bore dia. (0=none) :"; } : edit_box { key = "bore"; edit_width = 10; } }
  }
  spacer;
  ger_okcancel;
  errtile;
}

ger_view : dialog {
  label = "SPGEAR - Final Step : View Type";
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
  ger_okcancel;
}
