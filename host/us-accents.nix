# U.S. layout where Option+vowel types the accented letter directly (no dead keys)
lib:
let
  # [ keycode base shift option shift+option ]
  rows = [
    [ 0 "a" "A" "à" "À" ]   [ 1 "s" "S" "ß" "Í" ]   [ 2 "d" "D" "∂" "Î" ]   [ 3 "f" "F" "ƒ" "Ï" ]
    [ 4 "h" "H" "˙" "Ó" ]   [ 5 "g" "G" "©" "˝" ]   [ 6 "z" "Z" "Ω" "¸" ]   [ 7 "x" "X" "≈" "˛" ]
    [ 8 "c" "C" "ç" "Ç" ]   [ 9 "v" "V" "√" "◊" ]   [ 11 "b" "B" "∫" "ı" ]  [ 12 "q" "Q" "œ" "Œ" ]
    [ 13 "w" "W" "∑" "„" ]  [ 14 "e" "E" "è" "È" ]  [ 15 "r" "R" "®" "‰" ]  [ 16 "y" "Y" "¥" "Á" ]
    [ 17 "t" "T" "†" "ˇ" ]  [ 31 "o" "O" "ò" "Ò" ]  [ 32 "u" "U" "ù" "Ù" ]  [ 34 "i" "I" "ì" "Ì" ]
    [ 35 "p" "P" "π" "∏" ]  [ 37 "l" "L" "¬" "Ò" ]  [ 38 "j" "J" "∆" "Ô" ]  [ 40 "k" "K" "˚" "&#xF8FF;" ]
    [ 45 "n" "N" "ñ" "Ñ" ]  [ 46 "m" "M" "µ" "Â" ]
    [ 10 "§" "±" "§" "±" ]  [ 18 "1" "!" "¡" "⁄" ]  [ 19 "2" "@" "™" "€" ]  [ 20 "3" "#" "£" "‹" ]
    [ 21 "4" "$" "¢" "›" ]  [ 23 "5" "%" "∞" "ﬁ" ]  [ 22 "6" "^" "§" "ﬂ" ]  [ 26 "7" "&" "¶" "‡" ]
    [ 28 "8" "*" "•" "°" ]  [ 25 "9" "(" "ª" "·" ]  [ 29 "0" ")" "º" "‚" ]  [ 27 "-" "_" "–" "—" ]
    [ 24 "=" "+" "≠" "±" ]  [ 33 "[" "{" "“" "”" ]  [ 30 "]" "}" "‘" "’" ]  [ 42 "\\" "|" "«" "»" ]
    [ 41 ";" ":" "…" "Ú" ]  [ 39 "'" "\"" "é" "É" ] [ 43 "," "<" "≤" "¯" ]  [ 47 "." ">" "≥" "˘" ]
    [ 44 "/" "?" "÷" "¿" ]  [ 50 "`" "~" "`" "`" ]
  ];
  # same output on every layer: controls, arrows, F-keys, keypad
  fkeys = [ 122 120 99 118 96 97 98 100 101 109 103 111 105 107 113 106 64 79 80 90 ];
  specials = [
    [ 36 "&#x000D;" ] [ 48 "&#x0009;" ] [ 49 " " ] [ 51 "&#x0008;" ] [ 52 "&#x0003;" ] [ 53 "&#x001B;" ]
    [ 71 "&#x001B;" ] [ 76 "&#x0003;" ] [ 114 "&#x0005;" ] [ 115 "&#x0001;" ] [ 116 "&#x000B;" ]
    [ 117 "&#x007F;" ] [ 119 "&#x0004;" ] [ 121 "&#x000C;" ] [ 123 "&#x001C;" ] [ 124 "&#x001D;" ]
    [ 125 "&#x001F;" ] [ 126 "&#x001E;" ]
    [ 65 "." ] [ 67 "*" ] [ 69 "+" ] [ 75 "/" ] [ 78 "-" ] [ 81 "=" ] [ 82 "0" ] [ 83 "1" ] [ 84 "2" ]
    [ 85 "3" ] [ 86 "4" ] [ 87 "5" ] [ 88 "6" ] [ 89 "7" ] [ 91 "8" ] [ 92 "9" ]
  ] ++ map (c: [ c "&#x0010;" ]) fkeys;

  esc = c: { "&" = "&#x0026;"; "<" = "&#x003C;"; ">" = "&#x003E;"; "\"" = "&#x0022;"; "'" = "&#x0027;"; }.${c} or c;
  isLetter = r: builtins.match "[a-z]" (builtins.elemAt r 1) != null;
  ctrl = c: let n = lib.lists.findFirstIndex (x: x == c) 0 lib.strings.lowerChars + 1;
            in "&#x00${lib.fixedWidthString 2 "0" (lib.toHexString n)};";
  # layer: 0 base, 1 shift, 2 caps, 3 option, 4 shift+option, 5 control
  out = layer: r: let at = builtins.elemAt r; in
    if layer == 2 then esc (at (if isLetter r then 2 else 1))
    else if layer == 5 then (if isLetter r then ctrl (at 1) else esc (at 1))
    else esc (at ({ "0" = 1; "1" = 2; "3" = 3; "4" = 4; }.${toString layer}));
  key = code: o: ''      <key code="${toString code}" output="${o}"/>'';
  keyMap = layer: ''
    <keyMap index="${toString layer}">
${lib.concatMapStringsSep "\n" (r: key (builtins.head r) (out layer r)) rows}
${lib.concatMapStringsSep "\n" (s: key (builtins.head s) (builtins.elemAt s 1)) specials}
    </keyMap>'';
in ''
<?xml version="1.1" encoding="UTF-8"?>
<!DOCTYPE keyboard SYSTEM "file://localhost/System/Library/DTDs/KeyboardLayout.dtd">
<keyboard group="126" id="-24601" name="U.S. Accents" maxout="1">
  <layouts>
    <layout first="0" last="254" mapSet="ANSI" modifiers="Mods"/>
  </layouts>
  <modifierMap id="Mods" defaultIndex="0">
    <keyMapSelect mapIndex="0"><modifier keys="command?"/></keyMapSelect>
    <keyMapSelect mapIndex="1"><modifier keys="anyShift caps? command?"/></keyMapSelect>
    <keyMapSelect mapIndex="2"><modifier keys="caps command?"/></keyMapSelect>
    <keyMapSelect mapIndex="3"><modifier keys="anyOption caps? command?"/></keyMapSelect>
    <keyMapSelect mapIndex="4"><modifier keys="anyShift anyOption caps? command?"/></keyMapSelect>
    <keyMapSelect mapIndex="5"><modifier keys="anyControl anyShift? anyOption? caps? command?"/></keyMapSelect>
  </modifierMap>
  <keyMapSet id="ANSI">
${lib.concatMapStringsSep "\n" keyMap [ 0 1 2 3 4 5 ]}
  </keyMapSet>
</keyboard>
''
