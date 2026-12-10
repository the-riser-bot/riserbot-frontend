// Third-party software (GPL family) and bundled resources (fonts, icons) shown in Settings > Licences.
// `files` are the full licence texts, relative to the module root (see RESOURCES in CMakeLists.txt).
// To add an entry: append it here and ship its licence text under licenses/ (software) or
// fonts/licenses/ (fonts), then list that file in CMakeLists.txt. The licences of the two fonts shared
// with the desktop app are in external/ui-common/fonts/licenses/.
.pragma library

var software = [
    { name: "Mongoose 7.24", license: "GPL-2.0-only", holder: "Cesanta Software Limited",
      note: "riserbotd (Pi backend)", files: ["licenses/GPL-2.0.txt"] },
    { name: "Qt 6", license: "LGPL-3.0", holder: "The Qt Company",
      note: "Dynamically linked", files: ["licenses/LGPL-3.0.txt", "licenses/GPL-3.0.txt"] },
    { name: "Qt Quick Controls (Material style)", license: "LGPL-3.0", holder: "The Qt Company",
      note: "Buttons, switches, sliders", files: ["licenses/LGPL-3.0.txt", "licenses/GPL-3.0.txt"] }
]

var fonts = [
    { name: "Noto Sans CJK TC", license: "OFL-1.1", holder: "Adobe, Google",
      note: "Traditional Chinese text (system package)", files: ["licenses/NotoSansCJK_OFL.txt"] },
    { name: "Google Sans Flex", license: "OFL-1.1", holder: "The Google Sans Flex Authors",
      files: ["licenses/GoogleSansFlex_OFL.txt"] },
    { name: "TRS Million", license: "CC0-1.0", holder: "Raymond Larabie (Typodermic Fonts)",
      files: ["licenses/TRSMillion_CC0.txt"] },
    { name: "Press Start 2P", license: "OFL-1.1", holder: "The Press Start 2P Project Authors",
      files: ["licenses/PressStart2P_OFL.txt"] },
    { name: "Aldrich", license: "OFL-1.1", holder: "Matthew Desmond",
      files: ["licenses/Aldrich_OFL.txt"] },
    { name: "Bungee", license: "OFL-1.1", holder: "The Bungee Project Authors",
      files: ["licenses/Bungee_OFL.txt"] }
]

var icons = [
    { name: "Material Symbols Rounded", license: "Apache-2.0", holder: "Google LLC",
      note: "All UI and weather icons", files: ["licenses/MaterialSymbols_Apache2_LICENSE.txt"] }
]
