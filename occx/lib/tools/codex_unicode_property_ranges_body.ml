(* Unicode property range tables + character-class range
   algebra for the regex full-syntax body
   (Codex_regex_unicode_syntax_body): general categories,
   Alphabetic/Uppercase/Lowercase/White_Space and kin,
   script names, gc=/sc= key forms, POSIX classes, and
   the Perl \d/\s/\w Unicode forms, as regex-syntax
   0.8.8 defines them.  Fix round 7: ranges are the
   exact UCD 15.1 tables in Codex_unicode_tables_body
   (all general categories, all scripts, derived/prop
   boolean properties); residual is the pinned
   regex-syntax Unicode version delta.  POSIX classes
   follow UTS #18 Annex C compatibility properties. *)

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
(* 3. Unicode property / POSIX range tables (UCD 15.1)          *)
(* ============================================================ *)

module Tables = Codex_unicode_tables_body

let category name =
  match List.assoc_opt name Tables.category_ranges with
  | Some ranges -> ranges
  | None -> []

let boolean_property name =
  match List.assoc_opt name Tables.property_ranges with
  | Some ranges -> ranges
  | None -> []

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

(* Property name resolution.  regex-syntax accepts
   canonical names, general-category abbreviations and
   long names, script names and 4-letter codes, boolean
   property names, and gc=/sc= key=value forms;
   whitespace, '-' and '_' in names are ignored and
   case is folded for the long forms. *)
let normalize_property_name name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '-' && c <> '_' then
        Buffer.add_char buf (Char.lowercase_ascii c))
    name;
  Buffer.contents buf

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
  match List.assoc_opt (normalize_property_name name)
          category_long_names with
  | Some "LC" ->
      Some
        (normalize_ranges
           (category "Lu" @ category "Ll" @ category "Lt"))
  | Some cat -> Some (category cat)
  | None -> None

(* Script lookup by long name (normalized) or ISO 15924
   code for the common scripts; Tables.script_ranges
   carries every script by long name. *)
let script_codes =
  [
    ("latn", "Latin"); ("grek", "Greek"); ("cyrl", "Cyrillic");
    ("armn", "Armenian"); ("hebr", "Hebrew"); ("arab", "Arabic");
    ("deva", "Devanagari"); ("beng", "Bengali"); ("thai", "Thai");
    ("geor", "Georgian"); ("ethi", "Ethiopic");
    ("mong", "Mongolian"); ("tibt", "Tibetan"); ("hani", "Han");
    ("hira", "Hiragana"); ("kana", "Katakana");
    ("hang", "Hangul"); ("zyyy", "Common");
    ("zinh", "Inherited"); ("qaai", "Inherited");
    ("zzzz", "Unknown"); ("hira", "Hiragana");
    ("jpan", "Han"); ("kore", "Hangul");
  ]

let script_ranges name =
  let key = normalize_property_name name in
  let by_long =
    List.find_opt
      (fun (script, _) -> normalize_property_name script = key)
      Tables.script_ranges
  in
  match by_long with
  | Some (_, ranges) -> Some ranges
  | None -> (
      match List.assoc_opt key script_codes with
      | Some script -> List.assoc_opt script Tables.script_ranges
      | None -> None)

let boolean_by_name name =
  let key = normalize_property_name name in
  match
    List.find_opt
      (fun (prop, _) -> normalize_property_name prop = key)
      Tables.property_ranges
  with
  | Some (_, ranges) -> Some ranges
  | None -> None

let property_ranges name =
  let key_value =
    match String.index_opt name '=' with
    | Some i ->
        Some
          ( normalize_property_name (String.sub name 0 i),
            String.sub name (i + 1) (String.length name - i - 1) )
    | None -> None
  in
  match key_value with
  | Some (("gc" | "generalcategory"), value) ->
      category_by_name (String.trim value)
  | Some (("sc" | "script"), value) ->
      script_ranges (String.trim value)
  | Some _ -> None
  | None -> (
      match normalize_property_name name with
      | "alphabetic" | "alpha" -> Some alphabetic_ranges
      | "uppercase" -> Some uppercase_property_ranges
      | "lowercase" -> Some lowercase_property_ranges
      | "whitespace" -> Some white_space_ranges
      | "ascii" -> Some [ (0, 0x7F) ]
      | "any" -> Some [ (0, max_codepoint) ]
      | "assigned" ->
          Some (range_complement (category "Cn"))
      | _ -> (
          match boolean_by_name name with
          | Some _ as hit -> hit
          | None -> (
              match category_by_name name with
              | Some _ as hit -> hit
              | None -> script_ranges (String.trim name))))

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
   equivalence class is present, all members are. *)
let expand_case_fold ranges =
  let additions = ref [] in
  Array.iter
    (fun (k, v) ->
      if range_set_contains ranges k || range_set_contains ranges v
      then additions := (k, k) :: (v, v) :: !additions)
    Tables.simple_fold_table;
  normalize_ranges (ranges @ !additions)
