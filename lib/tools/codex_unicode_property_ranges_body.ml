(* Unicode property range tables + character-class range
   algebra for the regex full-syntax body
   (Codex_regex_unicode_syntax_body): general categories,
   Alphabetic/Uppercase/Lowercase/White_Space and kin,
   script names, gc=/sc=/scx=/age=/gcb=/wb=/sb= key
   forms (with ':' and '!=' separators), POSIX classes,
   and the Perl \d/\s/\w Unicode forms, as regex-syntax
   0.8.8 defines them.  Fix round 8: regex-syntax 0.8.8
   is Unicode 16.0.0, so category/script/boolean ranges
   are the exact UCD 15.1 tables in
   Codex_unicode_tables_body plus the Unicode 16 overlay
   in Codex_unicode_delta_body; name resolution follows
   regex-syntax (UAX44-LM3 canonicalization incl. the
   "is" prefix, canonical boolean-property aliases,
   cf/sc/lc as general categories, full ISO 15924 script
   codes).  Age is cumulative <= version (Age=Unassigned
   errors, bug-compatible with regex-syntax).  GCB/WB/SB
   ranges are UCD 15.1 auxiliary tables and
   Script_Extensions is 15.1; their Unicode 16 deltas
   for new-script characters are the remaining residual
   in this surface.  POSIX classes follow UTS #18
   Annex C compatibility properties. *)

(* ============================================================ *)
(* 2. Codepoint range sets (character-class algebra)            *)
(* ============================================================ *)

type range_set = (int * int) list (* sorted, disjoint, merged *)

let max_codepoint = 0x10FFFF

let normalize_ranges ranges =
  let sorted =
    List.sort compare
      (List.filter (fun (lo, hi) -> lo <= hi) ranges)
  in
  let rec merge acc = function
    | [] -> List.rev acc
    | (lo, hi) :: rest -> (
        match acc with
        | (plo, phi) :: tail when lo <= phi + 1 ->
            merge ((plo, max phi hi) :: tail) rest
        | _ -> merge ((lo, hi) :: acc) rest)
  in
  merge [] sorted

let range_union a b = normalize_ranges (a @ b)

let range_intersect a b =
  let rec go acc = function
    | [], _ | _, [] -> List.rev acc
    | (alo, ahi) :: arest, ((blo, bhi) :: brest as ball) ->
        let lo = max alo blo and hi = min ahi bhi in
        let acc = if lo <= hi then (lo, hi) :: acc else acc in
        if ahi < bhi then go acc (arest, ball)
        else go acc ((alo, ahi) :: arest, brest)
  in
  go [] (a, b)

let range_complement a =
  let rec go next acc = function
    | [] ->
        List.rev
          (if next <= max_codepoint then (next, max_codepoint) :: acc
           else acc)
    | (lo, hi) :: rest ->
        let acc =
          if next < lo then (next, lo - 1) :: acc else acc
        in
        go (max next (hi + 1)) acc rest
  in
  go 0 [] a

let range_difference a b = range_intersect a (range_complement b)

let range_symmetric_difference a b =
  range_union (range_difference a b) (range_difference b a)

let range_set_contains set cp =
  List.exists (fun (lo, hi) -> cp >= lo && cp <= hi) set

let range_set_is_empty set = set = []

(* ============================================================ *)
(* 3. Unicode property / POSIX range tables (UCD 15.1 + U16)    *)
(* ============================================================ *)

module Tables = Codex_unicode_tables_body
module Delta = Codex_unicode_delta_body

(* Unicode 16 overlay: (base + additions) - removals. *)
let apply_delta delta name base =
  match
    List.find_opt (fun (key, _, _) -> key = name) delta
  with
  | Some (_, additions, removals) ->
      range_difference (range_union base additions) removals
  | None -> base

let category name =
  let base =
    match List.assoc_opt name Tables.category_ranges with
    | Some ranges -> ranges
    | None -> []
  in
  apply_delta Delta.regex_category_delta name base

let boolean_property name =
  let base =
    match List.assoc_opt name Tables.property_ranges with
    | Some ranges -> ranges
    | None -> []
  in
  apply_delta Delta.regex_property_delta name base

let ascii_digit_ranges = [ (0x30, 0x39) ]
let ascii_space_ranges = [ (0x09, 0x0D); (0x20, 0x20) ]
let ascii_word_ranges =
  [ (0x30, 0x39); (0x41, 0x5A); (0x5F, 0x5F); (0x61, 0x7A) ]

let white_space_ranges = boolean_property "White_Space"
let decimal_digit_ranges = category "Nd"
let letter_ranges = category "L"
let mark_ranges = category "M"
let uppercase_ranges = category "Lu"
let lowercase_ranges = category "Ll"
let punctuation_ranges = category "P"
let symbol_ranges = category "S"
let separator_ranges = category "Z"
let control_ranges = category "Cc"
let number_ranges = category "N"
let alphabetic_ranges = boolean_property "Alphabetic"
let uppercase_property_ranges = boolean_property "Uppercase"
let lowercase_property_ranges = boolean_property "Lowercase"

(* Perl classes, Unicode forms (\d = \p{Nd}, \s =
   \p{White_Space}, \w = Alphabetic + M + Nd + Pc +
   Join_Control, per regex-syntax). *)
let perl_digit_ranges ~unicode =
  if unicode then decimal_digit_ranges else ascii_digit_ranges

let perl_space_ranges ~unicode =
  if unicode then white_space_ranges else ascii_space_ranges

let perl_word_ranges ~unicode =
  if unicode then
    normalize_ranges
      (alphabetic_ranges @ mark_ranges @ decimal_digit_ranges
       @ category "Pc" @ boolean_property "Join_Control")
  else ascii_word_ranges

(* Property name resolution.  regex-syntax canonicalizes
   names UAX44-LM3 style: whitespace, '-' and '_' are
   ignored, ASCII case is folded, non-ASCII bytes are
   dropped, and an "is" prefix is stripped (except the
   "isc" name itself). *)
let normalize_property_name name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      if
        c <> ' ' && c <> '-' && c <> '_'
        && Char.code c < 0x80
      then Buffer.add_char buf (Char.lowercase_ascii c))
    name;
  let key = Buffer.contents buf in
  if
    String.length key > 2
    && String.sub key 0 2 = "is"
    && key <> "isc"
  then String.sub key 2 (String.length key - 2)
  else key

let category_long_names =
  [
    ("l", "L"); ("letter", "L");
    ("lu", "Lu"); ("uppercaseletter", "Lu");
    ("ll", "Ll"); ("lowercaseletter", "Ll");
    ("lt", "Lt"); ("titlecaseletter", "Lt");
    ("lm", "Lm"); ("modifierletter", "Lm");
    ("lo", "Lo"); ("otherletter", "Lo");
    ("m", "M"); ("mark", "M"); ("combiningmark", "M");
    ("mn", "Mn"); ("nonspacingmark", "Mn");
    ("mc", "Mc"); ("spacingmark", "Mc");
    ("me", "Me"); ("enclosingmark", "Me");
    ("n", "N"); ("number", "N");
    ("nd", "Nd"); ("decimalnumber", "Nd");
    ("digit", "Nd");
    ("nl", "Nl"); ("letternumber", "Nl");
    ("no", "No"); ("othernumber", "No");
    ("p", "P"); ("punctuation", "P");
    ("pc", "Pc"); ("connectorpunctuation", "Pc");
    ("pd", "Pd"); ("dashpunctuation", "Pd");
    ("ps", "Ps"); ("openpunctuation", "Ps");
    ("pe", "Pe"); ("closepunctuation", "Pe");
    ("pi", "Pi"); ("initialpunctuation", "Pi");
    ("pf", "Pf"); ("finalpunctuation", "Pf");
    ("po", "Po"); ("otherpunctuation", "Po");
    ("s", "S"); ("symbol", "S");
    ("sm", "Sm"); ("mathsymbol", "Sm");
    ("sc", "Sc"); ("currencysymbol", "Sc");
    ("sk", "Sk"); ("modifiersymbol", "Sk");
    ("so", "So"); ("othersymbol", "So");
    ("z", "Z"); ("separator", "Z");
    ("zs", "Zs"); ("spaceseparator", "Zs");
    ("zl", "Zl"); ("lineseparator", "Zl");
    ("zp", "Zp"); ("paragraphseparator", "Zp");
    ("c", "C"); ("other", "C");
    ("cc", "Cc"); ("control", "Cc"); ("cntrl", "Cc");
    ("cf", "Cf"); ("format", "Cf");
    ("cs", "Cs"); ("surrogate", "Cs");
    ("co", "Co"); ("privateuse", "Co");
    ("cn", "Cn"); ("unassigned", "Cn");
    ("lc", "LC"); ("casedletter", "LC");
  ]

let category_by_name name =
  match normalize_property_name name with
  | "any" -> Some [ (0, max_codepoint) ]
  | "ascii" -> Some [ (0, 0x7F) ]
  | "assigned" -> Some (range_complement (category "Cn"))
  | key -> (
      match List.assoc_opt key category_long_names with
      | Some "LC" ->
          Some
            (normalize_ranges
               (category "Lu" @ category "Ll" @ category "Lt"))
      | Some cat -> Some (category cat)
      | None -> None)

(* Script lookup by long name (normalized) or full
   ISO 15924 code table (PropertyValueAliases plus the
   Unicode 16 scripts) in the delta module; ranges are
   the 15.1 script table plus the Unicode 16 overlay,
   which also introduces the seven new scripts. *)
let script_ranges name =
  let key = normalize_property_name name in
  let by_long_name long =
    let base =
      match List.assoc_opt long Tables.script_ranges with
      | Some ranges -> ranges
      | None -> []
    in
    let ranges =
      apply_delta Delta.regex_script_delta long base
    in
    if ranges = [] && base = [] then
      (* a script known only to the overlay, or unknown *)
      match
        List.find_opt
          (fun (script, _, _) -> script = long)
          Delta.regex_script_delta
      with
      | Some _ -> Some ranges
      | None -> None
    else Some ranges
  in
  let known_long =
    List.find_opt
      (fun (script, _) ->
        normalize_property_name script = key)
      Tables.script_ranges
  in
  match known_long with
  | Some (long, _) -> by_long_name long
  | None -> (
      match List.assoc_opt key Delta.script_codes with
      | Some "Katakana_Or_Hiragana" ->
          (* Hrkt: union of the two kana scripts *)
          (match (by_long_name "Hiragana", by_long_name "Katakana") with
           | Some a, Some b -> Some (range_union a b)
           | _ -> None)
      | Some long -> by_long_name long
      | None ->
          (* new-script long names live only in the overlay *)
          (match
             List.find_opt
               (fun (script, _, _) ->
                 normalize_property_name script = key)
               Delta.regex_script_delta
           with
           | Some (long, _, _) -> by_long_name long
           | None -> None))

(* Script_Extensions: scx(X) = sc(X) plus the
   ScriptExtensions.txt additions for X. *)
let script_extensions_ranges name =
  match script_ranges name with
  | None -> None
  | Some base ->
      let key = normalize_property_name name in
      let long =
        match
          List.find_opt
            (fun (script, _) ->
              normalize_property_name script = key)
            Tables.script_ranges
        with
        | Some (long, _) -> Some long
        | None -> List.assoc_opt key Delta.script_codes
      in
      (match long with
       | Some long -> (
           match
             List.assoc_opt long
               Delta.script_extensions_additions
           with
           | Some additions -> Some (range_union base additions)
           | None -> Some base)
       | None -> Some base)

(* Boolean properties: only the regex-syntax
   property_bool table (65 names in the delta module)
   resolves, by canonical name or PropertyAliases alias;
   InCB_Consonant/Linker/Extend are values, not boolean
   properties, and do not resolve here. *)
let boolean_by_name name =
  let key = normalize_property_name name in
  match List.assoc_opt key Delta.boolean_property_aliases with
  | Some canonical -> Some (boolean_property canonical)
  | None -> None

(* Age: cumulative ranges for codepoints assigned in
   or before the version.  Value aliases "16.0"/"v160"
   (and "1.1"/"v11" style).  Age=Unassigned is in
   regex-syntax's value table but its ages() lookup
   fails, so it errors here too (None). *)
let age_ranges value =
  let v =
    String.trim value |> String.lowercase_ascii
    |> String.map (fun c -> if c = '_' || c = '-' then '.' else c)
  in
  let v =
    if String.length v > 0 && v.[0] = 'v' then
      let digits = String.sub v 1 (String.length v - 1) in
      (* v160 -> 16.0, v11 -> 1.1, v151 -> 15.1 *)
      let n = String.length digits in
      if n >= 2 then
        String.sub digits 0 (n - 1) ^ "."
        ^ String.sub digits (n - 1) 1
      else digits
    else v
  in
  List.assoc_opt v Delta.age_ranges

(* Break-property values (GCB/WB/SB): canonical long
   names and PropertyValueAliases short codes, both
   normalized.  "Other" is the complement of the listed
   values.  GCB E_Base/E_Base_GAZ/E_Modifier are empty
   at Unicode 15.1/16. *)
let break_value_ranges table aliases value =
  let key = normalize_property_name value in
  match List.assoc_opt key aliases with
  | Some "Other" ->
      let listed =
        List.concat_map snd table |> normalize_ranges
      in
      Some (range_complement listed)
  | Some canonical -> (
      match List.assoc_opt canonical table with
      | Some ranges -> Some ranges
      | None -> Some [] (* known value, empty set *))
  | None -> None

let gcb_aliases =
  [
    ("cn", "Control"); ("control", "Control");
    ("cr", "CR"); ("eb", "E_Base"); ("ebase", "E_Base");
    ("ebg", "E_Base_GAZ"); ("ebasegaz", "E_Base_GAZ");
    ("em", "E_Modifier"); ("emodifier", "E_Modifier");
    ("ex", "Extend"); ("extend", "Extend");
    ("gaz", "Glue_After_Zwj");
    ("glueafterzwj", "Glue_After_Zwj"); ("l", "L");
    ("lf", "LF"); ("lv", "LV"); ("lvt", "LVT");
    ("other", "Other"); ("xx", "Other");
    ("pp", "Prepend"); ("prepend", "Prepend");
    ("ri", "Regional_Indicator");
    ("regionalindicator", "Regional_Indicator");
    ("sm", "SpacingMark"); ("spacingmark", "SpacingMark");
    ("t", "T"); ("v", "V"); ("zwj", "ZWJ");
  ]

let wb_aliases =
  [
    ("cr", "CR"); ("dq", "Double_Quote");
    ("doublequote", "Double_Quote"); ("eb", "E_Base");
    ("ebase", "E_Base"); ("ebg", "E_Base_GAZ");
    ("ebasegaz", "E_Base_GAZ"); ("em", "E_Modifier");
    ("emodifier", "E_Modifier"); ("ex", "ExtendNumLet");
    ("extendnumlet", "ExtendNumLet");
    ("extend", "Extend"); ("fo", "Format");
    ("format", "Format"); ("gaz", "Glue_After_Zwj");
    ("glueafterzwj", "Glue_After_Zwj");
    ("hl", "Hebrew_Letter"); ("hebrewletter", "Hebrew_Letter");
    ("ka", "Katakana"); ("katakana", "Katakana");
    ("le", "ALetter"); ("aletter", "ALetter");
    ("lf", "LF"); ("mb", "MidNumLet");
    ("midnumlet", "MidNumLet"); ("ml", "MidLetter");
    ("midletter", "MidLetter"); ("mn", "MidNum");
    ("midnum", "MidNum"); ("nl", "Newline");
    ("newline", "Newline"); ("nu", "Numeric");
    ("numeric", "Numeric"); ("ri", "Regional_Indicator");
    ("regionalindicator", "Regional_Indicator");
    ("sq", "Single_Quote"); ("singlequote", "Single_Quote");
    ("wsegspace", "WSegSpace"); ("other", "Other");
    ("xx", "Other"); ("zwj", "ZWJ");
  ]

let sb_aliases =
  [
    ("at", "ATerm"); ("aterm", "ATerm"); ("cl", "Close");
    ("close", "Close"); ("cr", "CR"); ("ex", "Extend");
    ("extend", "Extend"); ("fo", "Format");
    ("format", "Format"); ("le", "OLetter");
    ("oletter", "OLetter"); ("lf", "LF");
    ("lo", "Lower"); ("lower", "Lower"); ("nu", "Numeric");
    ("numeric", "Numeric"); ("sc", "SContinue");
    ("scontinue", "SContinue"); ("se", "Sep");
    ("sep", "Sep"); ("sp", "Sp"); ("st", "STerm");
    ("sterm", "STerm"); ("up", "Upper");
    ("upper", "Upper"); ("other", "Other"); ("xx", "Other");
  ]

let property_ranges name =
  (* key separator: '=', ':' or '!=' (negated value) *)
  let key_value =
    let len = String.length name in
    let rec find i =
      if i >= len then None
      else if
        name.[i] = '!' && i + 1 < len && name.[i + 1] = '='
      then
        Some
          ( String.sub name 0 i,
            String.sub name (i + 2) (len - i - 2),
            true )
      else if name.[i] = '=' || name.[i] = ':' then
        Some
          ( String.sub name 0 i,
            String.sub name (i + 1) (len - i - 1),
            false )
      else find (i + 1)
    in
    find 0
  in
  match key_value with
  | Some (key, value, negated) ->
      let value = String.trim value in
      let ranges =
        match normalize_property_name key with
        | "gc" | "generalcategory" -> category_by_name value
        | "sc" | "script" -> script_ranges value
        | "scx" | "scriptextensions" ->
            script_extensions_ranges value
        | "age" -> age_ranges value
        | "gcb" | "graphemeclusterbreak" ->
            break_value_ranges Tables.gcb_ranges gcb_aliases
              value
        | "wb" | "wordbreak" ->
            break_value_ranges Delta.word_break_ranges
              wb_aliases value
        | "sb" | "sentencebreak" ->
            break_value_ranges Delta.sentence_break_ranges
              sb_aliases value
        | _ -> None
      in
      (match (ranges, negated) with
       | Some ranges, true -> Some (range_complement ranges)
       | ranges, _ -> ranges)
  | None -> (
      (* binary form: canonical boolean property (alias
         table excludes cf/sc/lc, which are general
         categories), then general category, then script *)
      match boolean_by_name name with
      | Some _ as hit -> hit
      | None -> (
          match category_by_name name with
          | Some _ as hit -> hit
          | None -> script_ranges (String.trim name)))

(* POSIX classes, Unicode forms per UTS #18 Annex C
   (regex-syntax): alpha Alphabetic, alnum Alphabetic
   + Nd, blank Zs + tab, cntrl Cc, digit Nd, graph
   visible (not White_Space/Cc/Cf/Cs/Co/Cn), lower
   Lowercase, print graph + Zs, punct P, space
   White_Space, upper Uppercase, word \w, xdigit
   Hex_Digit.  ASCII forms under (?-u). *)
let rec posix_class_ranges ~unicode name =
  if unicode then
    match name with
    | "alpha" -> Some alphabetic_ranges
    | "alnum" ->
        Some
          (normalize_ranges (alphabetic_ranges @ decimal_digit_ranges))
    | "ascii" -> Some [ (0, 0x7F) ]
    | "blank" ->
        Some (normalize_ranges (category "Zs" @ [ (0x09, 0x09) ]))
    | "cntrl" -> Some control_ranges
    | "digit" -> Some decimal_digit_ranges
    | "graph" ->
        Some
          (range_complement
             (normalize_ranges
                (white_space_ranges @ category "Cc" @ category "Cf"
                 @ category "Cs" @ category "Co" @ category "Cn")))
    | "lower" -> Some lowercase_property_ranges
    | "print" ->
        Some
          (normalize_ranges
             ((match posix_class_ranges ~unicode:true "graph" with
               | Some ranges -> ranges
               | None -> [])
              @ category "Zs"))
    | "punct" -> Some punctuation_ranges
    | "space" -> Some white_space_ranges
    | "upper" -> Some uppercase_property_ranges
    | "word" -> Some (perl_word_ranges ~unicode:true)
    | "xdigit" -> property_ranges "Hex_Digit"
    | _ -> None
  else
    match name with
    | "alpha" ->
        Some (normalize_ranges [ (0x41, 0x5A); (0x61, 0x7A) ])
    | "alnum" ->
        Some
          (normalize_ranges
             [ (0x30, 0x39); (0x41, 0x5A); (0x61, 0x7A) ])
    | "ascii" -> Some [ (0, 0x7F) ]
    | "blank" -> Some [ (0x09, 0x09); (0x20, 0x20) ]
    | "cntrl" ->
        Some (normalize_ranges [ (0, 0x1F); (0x7F, 0x7F) ])
    | "digit" -> Some ascii_digit_ranges
    | "graph" -> Some [ (0x21, 0x7E) ]
    | "lower" -> Some [ (0x61, 0x7A) ]
    | "print" -> Some [ (0x20, 0x7E) ]
    | "punct" ->
        Some
          (normalize_ranges
             [ (0x21, 0x2F); (0x3A, 0x40); (0x5B, 0x5E);
               (0x60, 0x60); (0x7B, 0x7E) ])
    | "space" -> Some ascii_space_ranges
    | "upper" -> Some [ (0x41, 0x5A) ]
    | "word" -> Some ascii_word_ranges
    | "xdigit" -> property_ranges "ASCII_Hex_Digit"
    | _ -> None

let posix_class_names =
  [
    "alpha"; "alnum"; "ascii"; "blank"; "cntrl"; "digit";
    "graph"; "lower"; "print"; "punct"; "space"; "upper";
    "word"; "xdigit";
  ]

(* Case-fold closure of a range set (regex-syntax (?i)
   class expansion): if any member of a simple-fold
   equivalence class is present, all members are.
   Simple folding is the Unicode 15.1 table plus the
   Unicode 16 additions (Garay capitals, Cyrillic Tje,
   Latin Extended-D) from the delta module. *)
let expand_case_fold ranges =
  let additions = ref [] in
  let visit (k, v) =
    if range_set_contains ranges k || range_set_contains ranges v
    then additions := (k, k) :: (v, v) :: !additions
  in
  Array.iter visit Tables.simple_fold_table;
  Array.iter visit Delta.regex_simple_fold_additions;
  normalize_ranges (ranges @ !additions)
