(* Execpolicy rules: decision, prefix/network rules, evaluation,
   .rules file parsing, and amendment appending.

   Upstream: codex-rs/execpolicy-rules/src/{decision,error,
   executable_name,rule,policy}.rs, codex-rs/execpolicy/src/
   {parser,amend,error}.rs. Baseline: openai/codex HEAD 52baeae.

   parser.rs evaluates the .rules file as Starlark (extended
   dialect, f-strings) with three builtins: prefix_rule /
   network_rule / host_executable. Transcribed subset: literals,
   variables + assignment/augmented assignment, f-strings,
   list comprehensions (for/if clauses), string/list concatenation
   and repetition, indexing/slicing, comparisons, and/or/not,
   conditional expressions, len/str/list/int/bool builtins, tuples
   and dict literals, def/lambda, load(), for/if/elif/else
   statement suites (indentation), return/break/continue/pass,
   string/list/dict methods, and the GlobalsBuilder::standard
   globals used by .rules files.
   Validation wording is transcribed verbatim.
   canonical_key (rule.rs) is NFD + full case folding + NFD with
   Latin/Greek/Cyrillic tables; other scripts pass through.
   Round 7 corners (see Codex_starlark_value_semantics for the full
   specification): floor division/modulo, bitwise operators,
   not-in, slice step, hex/octal/binary literals, triple-quoted
   and raw strings, extra escapes, codepoint len, method corners
   (split maxsplit/multi-char, strip chars, replace count,
   startswith tuple, removeprefix/suffix, partition), augmented
   assignment operators, keyword arguments in calls. *)

(* ---- error.rs ---- *)

type text_position = { line : int; column : int }
type text_range = { start : text_position; end_ : text_position }
type error_location = { path : string; range : text_range }

type rule_error =
  | Invalid_decision of string
  | Invalid_pattern of string
  | Invalid_example of string
  | Invalid_rule of string
  | Example_did_not_match of {
      rules : string list;
      examples : string list;
      location : error_location option;
    }
  | Example_did_match of {
      rule : string;
      example : string;
      location : error_location option;
    }

(* Rust Debug for String / Vec<String>: quoted, with escapes. *)
let debug_string text =
  let buf = Buffer.create (String.length text + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\x00' -> Buffer.add_string buf "\\0"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf

let debug_string_list items =
  "[" ^ String.concat ", " (List.map debug_string items) ^ "]"

let rule_error_to_string = function
  | Invalid_decision s -> "invalid decision: " ^ s
  | Invalid_pattern s -> "invalid pattern element: " ^ s
  | Invalid_example s -> "invalid example: " ^ s
  | Invalid_rule s -> "invalid rule: " ^ s
  | Example_did_not_match { rules; examples; _ } ->
      Printf.sprintf
        "expected every example to match at least one rule. rules: %s; \
         unmatched examples: %s"
        (debug_string_list rules) (debug_string_list examples)
  | Example_did_match { rule; example; _ } ->
      Printf.sprintf "expected example to not match rule `%s`: %s" rule example

let rule_error_location = function
  | Example_did_not_match { location; _ } -> location
  | Example_did_match { location; _ } -> location
  | _ -> None

let rule_error_with_location err location =
  match err with
  | Example_did_not_match ({ location = None; _ } as r) ->
      Example_did_not_match { r with location = Some location }
  | Example_did_match ({ location = None; _ } as r) ->
      Example_did_match { r with location = Some location }
  | other -> other

(* execpolicy/src/error.rs: Error::Starlark / Error::Rule *)
type error = Starlark of string | Rule of rule_error

let error_to_string = function
  | Starlark s -> "starlark error: " ^ s
  | Rule e -> rule_error_to_string e

(* ---- decision.rs ---- *)

(* Ord order matters: Evaluation takes the max. *)
type decision =
  | Allow (* command may run without further approval *)
  | Prompt (* request approval; rejected with approval_policy="never" *)
  | Prompt_user (* fresh human decision; serde "prompt-user" *)
  | Forbidden (* blocked without further consideration *)

let decision_rank = function
  | Allow -> 0
  | Prompt -> 1
  | Prompt_user -> 2
  | Forbidden -> 3

let decision_to_string = function
  | Allow -> "allow"
  | Prompt -> "prompt"
  | Prompt_user -> "prompt-user"
  | Forbidden -> "forbidden"

let decision_parse raw =
  match raw with
  | "allow" -> Ok Allow
  | "prompt" -> Ok Prompt
  | "forbidden" -> Ok Forbidden
  | other -> Error (Invalid_decision other)

(* ---- executable_name.rs (non-Windows) ---- *)

let executable_lookup_key raw = raw

(* Path::file_name + OsStr::to_str: trailing separators and
   trailing "." components are ignored ("a/." names "a"), root,
   ".", "..", and a final ".." component have no file name, and
   a non-UTF-8 file name yields None. *)
let is_valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then cont (i + 1) && go (i + 2)
      else if c = 0xE0 then
        i + 1 < n && Char.code s.[i + 1] >= 0xA0 && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if (c >= 0xE1 && c <= 0xEC) || c = 0xEE || c = 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xED then
        i + 1 < n && Char.code s.[i + 1] >= 0x80 && Char.code s.[i + 1] <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if c = 0xF0 then
        i + 1 < n && Char.code s.[i + 1] >= 0x90 && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xF1 && c <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xF4 then
        i + 1 < n && Char.code s.[i + 1] >= 0x80 && Char.code s.[i + 1] <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

let executable_path_lookup_key path =
  let parts =
    String.split_on_char '/' path |> List.filter (fun part -> part <> "")
  in
  let rec drop_trailing_curdir = function
    | [] -> []
    | [ "." ] -> []
    | part :: rest -> (
        match drop_trailing_curdir rest with
        | [] when part = "." -> []
        | rest -> part :: rest)
  in
  match List.rev (drop_trailing_curdir parts) with
  | [] | ".." :: _ -> None
  | name :: _ ->
      if is_valid_utf8 name then Some (executable_lookup_key name)
      else None

(* ---- rule.rs ---- *)

(* canonical_key: NFD + full case folding + NFD (rule.rs). The
   fold/decomposition tables cover ASCII, Latin-1 Supplement and
   Latin Extended-A precomposed letters, Greek and Cyrillic case
   pairs, and the special full-fold mappings (ß -> ss, İ -> i̇,
   ﬀ-ﬆ ligatures); codepoints outside the tables pass through
   unchanged, which keeps equality exact for scripts without case. *)
let utf8_decode s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1) (c :: acc)
      else if c land 0xE0 = 0xC0 && i + 1 < n then
        go (i + 2)
          (((c land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F)
           :: acc)
      else if c land 0xF0 = 0xE0 && i + 2 < n then
        go (i + 3)
          (((c land 0x0F) lsl 12)
           lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
           lor (Char.code s.[i + 2] land 0x3F)
           :: acc)
      else if c land 0xF8 = 0xF0 && i + 3 < n then
        go (i + 4)
          (((c land 0x07) lsl 18)
           lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
           lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
           lor (Char.code s.[i + 3] land 0x3F)
           :: acc)
      else go (i + 1) (c :: acc)
  in
  go 0 []

let utf8_encode codepoints =
  let buf = Buffer.create 32 in
  List.iter
    (fun cp ->
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else if cp < 0x10000 then begin
        Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else begin
        Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end)
    codepoints;
  Buffer.contents buf

(* NFD for Latin-1/Latin Extended-A precomposed letters:
   base letter + combining mark(s). *)
let nfd_decompose cp =
  let grave = 0x0300 and acute = 0x0301 and circum = 0x0302 in
  let tilde = 0x0303 and macron = 0x0304 and breve = 0x0306 in
  let dot_above = 0x0307 and diaeresis = 0x0308 and ring = 0x030A in
  let dbl_acute = 0x030B and caron = 0x030C and cedilla = 0x0327 in
  let ogonek = 0x0328 in
  match cp with
  | 0xC0 -> [ 0x41; grave ] | 0xC1 -> [ 0x41; acute ]
  | 0xC2 -> [ 0x41; circum ] | 0xC3 -> [ 0x41; tilde ]
  | 0xC4 -> [ 0x41; diaeresis ] | 0xC5 -> [ 0x41; ring ]
  | 0xC7 -> [ 0x43; cedilla ]
  | 0xC8 -> [ 0x45; grave ] | 0xC9 -> [ 0x45; acute ]
  | 0xCA -> [ 0x45; circum ] | 0xCB -> [ 0x45; diaeresis ]
  | 0xCC -> [ 0x49; grave ] | 0xCD -> [ 0x49; acute ]
  | 0xCE -> [ 0x49; circum ] | 0xCF -> [ 0x49; diaeresis ]
  | 0xD1 -> [ 0x4E; tilde ]
  | 0xD2 -> [ 0x4F; grave ] | 0xD3 -> [ 0x4F; acute ]
  | 0xD4 -> [ 0x4F; circum ] | 0xD5 -> [ 0x4F; tilde ]
  | 0xD6 -> [ 0x4F; diaeresis ]
  | 0xD9 -> [ 0x55; grave ] | 0xDA -> [ 0x55; acute ]
  | 0xDB -> [ 0x55; circum ] | 0xDC -> [ 0x55; diaeresis ]
  | 0xDD -> [ 0x59; acute ]
  | 0xE0 -> [ 0x61; grave ] | 0xE1 -> [ 0x61; acute ]
  | 0xE2 -> [ 0x61; circum ] | 0xE3 -> [ 0x61; tilde ]
  | 0xE4 -> [ 0x61; diaeresis ] | 0xE5 -> [ 0x61; ring ]
  | 0xE7 -> [ 0x63; cedilla ]
  | 0xE8 -> [ 0x65; grave ] | 0xE9 -> [ 0x65; acute ]
  | 0xEA -> [ 0x65; circum ] | 0xEB -> [ 0x65; diaeresis ]
  | 0xEC -> [ 0x69; grave ] | 0xED -> [ 0x69; acute ]
  | 0xEE -> [ 0x69; circum ] | 0xEF -> [ 0x69; diaeresis ]
  | 0xF1 -> [ 0x6E; tilde ]
  | 0xF2 -> [ 0x6F; grave ] | 0xF3 -> [ 0x6F; acute ]
  | 0xF4 -> [ 0x6F; circum ] | 0xF5 -> [ 0x6F; tilde ]
  | 0xF6 -> [ 0x6F; diaeresis ]
  | 0xF9 -> [ 0x75; grave ] | 0xFA -> [ 0x75; acute ]
  | 0xFB -> [ 0x75; circum ] | 0xFC -> [ 0x75; diaeresis ]
  | 0xFD -> [ 0x79; acute ] | 0xFF -> [ 0x79; diaeresis ]
  | 0x100 -> [ 0x41; macron ] | 0x101 -> [ 0x61; macron ]
  | 0x102 -> [ 0x41; breve ] | 0x103 -> [ 0x61; breve ]
  | 0x104 -> [ 0x41; ogonek ] | 0x105 -> [ 0x61; ogonek ]
  | 0x106 -> [ 0x43; acute ] | 0x107 -> [ 0x63; acute ]
  | 0x108 -> [ 0x43; circum ] | 0x109 -> [ 0x63; circum ]
  | 0x10A -> [ 0x43; dot_above ] | 0x10B -> [ 0x63; dot_above ]
  | 0x10C -> [ 0x43; caron ] | 0x10D -> [ 0x63; caron ]
  | 0x10E -> [ 0x44; caron ] | 0x10F -> [ 0x64; caron ]
  | 0x112 -> [ 0x45; macron ] | 0x113 -> [ 0x65; macron ]
  | 0x114 -> [ 0x45; breve ] | 0x115 -> [ 0x65; breve ]
  | 0x116 -> [ 0x45; dot_above ] | 0x117 -> [ 0x65; dot_above ]
  | 0x118 -> [ 0x45; ogonek ] | 0x119 -> [ 0x65; ogonek ]
  | 0x11A -> [ 0x45; caron ] | 0x11B -> [ 0x65; caron ]
  | 0x11C -> [ 0x47; circum ] | 0x11D -> [ 0x67; circum ]
  | 0x11E -> [ 0x47; breve ] | 0x11F -> [ 0x67; breve ]
  | 0x120 -> [ 0x47; dot_above ] | 0x121 -> [ 0x67; dot_above ]
  | 0x124 -> [ 0x48; circum ] | 0x125 -> [ 0x68; circum ]
  | 0x128 -> [ 0x49; tilde ] | 0x129 -> [ 0x69; tilde ]
  | 0x12A -> [ 0x49; macron ] | 0x12B -> [ 0x69; macron ]
  | 0x12C -> [ 0x49; breve ] | 0x12D -> [ 0x69; breve ]
  | 0x12E -> [ 0x49; ogonek ] | 0x12F -> [ 0x69; ogonek ]
  | 0x134 -> [ 0x4A; circum ] | 0x135 -> [ 0x6A; circum ]
  | 0x136 -> [ 0x4B; cedilla ] | 0x137 -> [ 0x6B; cedilla ]
  | 0x139 -> [ 0x4C; acute ] | 0x13A -> [ 0x6C; acute ]
  | 0x13B -> [ 0x4C; cedilla ] | 0x13C -> [ 0x6C; cedilla ]
  | 0x13D -> [ 0x4C; caron ] | 0x13E -> [ 0x6C; caron ]
  | 0x143 -> [ 0x4E; acute ] | 0x144 -> [ 0x6E; acute ]
  | 0x145 -> [ 0x4E; cedilla ] | 0x146 -> [ 0x6E; cedilla ]
  | 0x147 -> [ 0x4E; caron ] | 0x148 -> [ 0x6E; caron ]
  | 0x14C -> [ 0x4F; macron ] | 0x14D -> [ 0x6F; macron ]
  | 0x14E -> [ 0x4F; breve ] | 0x14F -> [ 0x6F; breve ]
  | 0x150 -> [ 0x4F; dbl_acute ] | 0x151 -> [ 0x6F; dbl_acute ]
  | 0x154 -> [ 0x52; acute ] | 0x155 -> [ 0x72; acute ]
  | 0x156 -> [ 0x52; cedilla ] | 0x157 -> [ 0x72; cedilla ]
  | 0x158 -> [ 0x52; caron ] | 0x159 -> [ 0x72; caron ]
  | 0x15A -> [ 0x53; acute ] | 0x15B -> [ 0x73; acute ]
  | 0x15C -> [ 0x53; circum ] | 0x15D -> [ 0x73; circum ]
  | 0x15E -> [ 0x53; cedilla ] | 0x15F -> [ 0x73; cedilla ]
  | 0x160 -> [ 0x53; caron ] | 0x161 -> [ 0x73; caron ]
  | 0x162 -> [ 0x54; cedilla ] | 0x163 -> [ 0x74; cedilla ]
  | 0x164 -> [ 0x54; caron ] | 0x165 -> [ 0x74; caron ]
  | 0x168 -> [ 0x55; tilde ] | 0x169 -> [ 0x75; tilde ]
  | 0x16A -> [ 0x55; macron ] | 0x16B -> [ 0x75; macron ]
  | 0x16C -> [ 0x55; breve ] | 0x16D -> [ 0x75; breve ]
  | 0x16E -> [ 0x55; ring ] | 0x16F -> [ 0x75; ring ]
  | 0x170 -> [ 0x55; dbl_acute ] | 0x171 -> [ 0x75; dbl_acute ]
  | 0x172 -> [ 0x55; ogonek ] | 0x173 -> [ 0x75; ogonek ]
  | 0x174 -> [ 0x59; circum ] | 0x175 -> [ 0x79; circum ]
  | 0x176 -> [ 0x59; diaeresis ]
  | 0x179 -> [ 0x5A; acute ] | 0x17A -> [ 0x7A; acute ]
  | 0x17B -> [ 0x5A; dot_above ] | 0x17C -> [ 0x7A; dot_above ]
  | 0x17D -> [ 0x5A; caron ] | 0x17E -> [ 0x7A; caron ]
  (* Greek tonos/dialytika precomposed (NFD) *)
  | 0x386 -> [ 0x391; acute ] | 0x388 -> [ 0x395; acute ]
  | 0x389 -> [ 0x397; acute ] | 0x38A -> [ 0x399; acute ]
  | 0x38C -> [ 0x39F; acute ] | 0x38E -> [ 0x3A5; acute ]
  | 0x38F -> [ 0x3A9; acute ]
  | 0x390 -> [ 0x3CA; acute ] | 0x3B0 -> [ 0x3CB; acute ]
  | 0x3AA -> [ 0x399; diaeresis ] | 0x3AB -> [ 0x3A5; diaeresis ]
  | 0x3AC -> [ 0x3B1; acute ] | 0x3AD -> [ 0x3B5; acute ]
  | 0x3AE -> [ 0x3B7; acute ] | 0x3AF -> [ 0x3B9; acute ]
  | 0x3CA -> [ 0x3B9; diaeresis ] | 0x3CB -> [ 0x3C5; diaeresis ]
  | 0x3CC -> [ 0x3BF; acute ] | 0x3CD -> [ 0x3C5; acute ]
  | 0x3CE -> [ 0x3C9; acute ]
  | _ ->
      (* Hangul syllable decomposition is algorithmic in NFD. *)
      if cp >= 0xAC00 && cp <= 0xD7A3 then
        let s_index = cp - 0xAC00 in
        let lead = 0x1100 + (s_index / 588) in
        let vowel = 0x1161 + ((s_index mod 588) / 28) in
        let tail_index = s_index mod 28 in
        if tail_index = 0 then [ lead; vowel ]
        else [ lead; vowel; 0x11A7 + tail_index ]
      else [ cp ]

(* Full case folding (CaseFolding.txt common + full mappings) for
   the covered ranges. *)
let case_fold cp =
  match cp with
  | 0xDF -> [ 0x73; 0x73 ] (* ß -> ss *)
  | 0x17F -> [ 0x73 ] (* ſ long s -> s *)
  | 0x345 -> [ 0x3B9 ] (* combining ypogegrammeni -> spacing iota *)
  | 0x130 -> [ 0x69; 0x0307 ] (* İ -> i + combining dot above *)
  | 0x212A -> [ 0x6B ] (* Kelvin sign -> k *)
  | 0x212B -> [ 0xE5 ] (* Angstrom -> å, NFD after folding *)
  | 0xFB00 -> [ 0x66; 0x66 ]
  | 0xFB01 -> [ 0x66; 0x69 ]
  | 0xFB02 -> [ 0x66; 0x6C ]
  | 0xFB03 -> [ 0x66; 0x66; 0x69 ]
  | 0xFB04 -> [ 0x66; 0x66; 0x6C ]
  | 0xFB05 | 0xFB06 -> [ 0x73; 0x74 ]
  | _ ->
      if cp >= 0x41 && cp <= 0x5A then [ cp + 32 ]
      else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then [ cp + 32 ]
      else if cp >= 0x100 && cp <= 0x12F && cp mod 2 = 0 then [ cp + 1 ]
      else if cp >= 0x132 && cp <= 0x137 && cp mod 2 = 0 then [ cp + 1 ]
      else if cp >= 0x139 && cp <= 0x148 && cp mod 2 = 1 then [ cp + 1 ]
      else if cp >= 0x14A && cp <= 0x177 && cp mod 2 = 0 then [ cp + 1 ]
      else if cp = 0x178 then [ 0xFF ]
      else if cp >= 0x179 && cp <= 0x17E && cp mod 2 = 1 then [ cp + 1 ]
      else if cp >= 0x391 && cp <= 0x3A1 then [ cp + 32 ]
      else if cp >= 0x3A3 && cp <= 0x3AB then [ cp + 32 ]
      else if cp = 0x3C2 then [ 0x3C3 ] (* final sigma -> sigma *)
      else if cp >= 0x400 && cp <= 0x40F then [ cp + 80 ]
      else if cp >= 0x410 && cp <= 0x42F then [ cp + 32 ]
      else [ cp ]

(* Canonical ordering: stable-sort each run of combining marks
   by canonical combining class (NFD step). Classes for the
   marks the decomposition table emits plus ypogegrammeni
   (240, so an acute 230 reorders before it and stays attached
   to its base before folding -- the upstream α+0345+0301 case). *)
let combining_class cp =
  match cp with
  | 0x327 | 0x328 -> 202 (* cedilla, ogonek *)
  | 0x345 -> 240
  | cp when cp >= 0x300 && cp <= 0x36F -> 230
  | _ -> 0

let canonical_order codepoints =
  let rec take_marks acc = function
    | cp :: rest when combining_class cp > 0 ->
        take_marks (cp :: acc) rest
    | rest -> (List.rev acc, rest)
  in
  let rec go acc = function
    | [] -> List.rev acc
    | cp :: rest when combining_class cp = 0 ->
        let marks, rest = take_marks [] rest in
        let marks =
          List.stable_sort
            (fun a b -> compare (combining_class a) (combining_class b))
            marks
        in
        go (List.rev_append (cp :: marks) acc) rest
    | cp :: rest -> go (cp :: acc) rest
  in
  go [] codepoints

let canonical_key token =
  token |> utf8_decode
  |> List.concat_map nfd_decompose
  |> canonical_order
  |> List.concat_map case_fold
  |> List.concat_map nfd_decompose
  |> canonical_order
  |> utf8_encode

type pattern_token = Single of string | Alts of string list

let pattern_token_alternatives = function
  | Single expected -> [ expected ]
  | Alts alternatives -> alternatives

type prefix_pattern = {
  canonical_matching : bool;
  first : string;
  rest : pattern_token list;
}

let tokens_equal pattern a b =
  if pattern.canonical_matching then canonical_key a = canonical_key b
  else a = b

let matches_prefix pattern cmd =
  let pattern_length = List.length pattern.rest + 1 in
  if List.length cmd < pattern_length then None
  else
    match cmd with
    | [] -> None
    | first :: _ ->
        if not (tokens_equal pattern first pattern.first) then None
        else
          let cmd_rest =
            List.filteri (fun i _ -> i >= 1 && i < pattern_length) cmd
          in
          let ok =
            List.for_all2
              (fun pattern_token cmd_token ->
                List.exists
                  (fun alt -> tokens_equal pattern alt cmd_token)
                  (pattern_token_alternatives pattern_token))
              pattern.rest cmd_rest
          in
          if ok then
            Some (List.filteri (fun i _ -> i < pattern_length) cmd)
          else None

type rule_match =
  | Prefix_rule_match of {
      matched_prefix : string list;
      decision : decision;
      resolved_program : string option;
      justification : string option;
    }
  | Heuristics_rule_match of { command : string list; decision : decision }

let rule_match_decision = function
  | Prefix_rule_match { decision; _ } -> decision
  | Heuristics_rule_match { decision; _ } -> decision

let rule_match_with_resolved_program m resolved_program =
  match m with
  | Prefix_rule_match r ->
      Prefix_rule_match { r with resolved_program = Some resolved_program }
  | other -> other

type prefix_rule = {
  pattern : prefix_pattern;
  decision : decision;
  justification : string option;
}

type network_rule_protocol = Http | Https | Socks5_tcp | Socks5_udp

let network_rule_protocol_parse raw =
  match raw with
  | "http" -> Ok Http
  | "https" | "https_connect" | "http-connect" -> Ok Https
  | "socks5_tcp" -> Ok Socks5_tcp
  | "socks5_udp" -> Ok Socks5_udp
  | other ->
      Error
        (Invalid_rule
           (Printf.sprintf
              "network_rule protocol must be one of http, https, socks5_tcp, \
               socks5_udp (got %s)"
              other))

let network_rule_protocol_to_policy_string = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

type network_rule = {
  host : string;
  protocol : network_rule_protocol;
  decision : decision;
  justification : string option;
}

(* Unicode White_Space (char::is_whitespace / str::trim). *)
let unicode_whitespace_prefix_len s i =
  let n = String.length s in
  if i >= n then 0
  else
    match s.[i] with
    | ' ' | '\t' | '\n' | '\x0b' | '\x0c' | '\r' -> 1
    | '\xc2' when i + 1 < n && (s.[i + 1] = '\x85' || s.[i + 1] = '\xa0') ->
        2 (* U+0085, U+00A0 *)
    | '\xe1' when i + 2 < n && s.[i + 1] = '\x9a' && s.[i + 2] = '\x80' ->
        3 (* U+1680 *)
    | '\xe2'
      when i + 2 < n && s.[i + 1] = '\x80'
           && ((s.[i + 2] >= '\x80' && s.[i + 2] <= '\x8a')
              || s.[i + 2] = '\xa8' || s.[i + 2] = '\xa9'
              || s.[i + 2] = '\xaf') ->
        3 (* U+2000..U+200A, U+2028, U+2029, U+202F *)
    | '\xe2' when i + 2 < n && s.[i + 1] = '\x81' && s.[i + 2] = '\x9f' ->
        3 (* U+205F *)
    | '\xe3' when i + 2 < n && s.[i + 1] = '\x80' && s.[i + 2] = '\x80' ->
        3 (* U+3000 *)
    | _ -> 0

let trim s =
  let n = String.length s in
  let i = ref 0 in
  let rec skip_prefix () =
    let len = unicode_whitespace_prefix_len s !i in
    if len > 0 then begin
      i := !i + len;
      skip_prefix ()
    end
  in
  skip_prefix ();
  let j = ref n in
  let rec skip_suffix () =
    let rec try_len len =
      if len = 0 then 0
      else if
        !j - len >= !i && unicode_whitespace_prefix_len s (!j - len) = len
      then len
      else try_len (len - 1)
    in
    let len = try_len 3 in
    if len > 0 then begin
      j := !j - len;
      skip_suffix ()
    end
  in
  skip_suffix ();
  if !j <= !i then "" else String.sub s !i (!j - !i)

let contains_unicode_whitespace s =
  let rec go i =
    i < String.length s
    && (unicode_whitespace_prefix_len s i > 0 || go (i + 1))
  in
  go 0

let is_all_digits s =
  s <> ""
  && (let rec go i =
        i >= String.length s || (s.[i] >= '0' && s.[i] <= '9' && go (i + 1))
      in
      go 0)

(* rule.rs::normalize_network_rule_host *)
let normalize_network_rule_host raw =
  let host = trim raw in
  if host = "" then Error (Invalid_rule "network_rule host cannot be empty")
  else if
    Codex_bwrap.contains host "://" || String.contains host '/'
    || String.contains host '?' || String.contains host '#'
  then
    Error
      (Invalid_rule
         "network_rule host must be a hostname or IP literal (without scheme \
          or path)")
  else
    let host_result =
      if String.length host > 0 && host.[0] = '[' then
        match String.index_opt host ']' with
        | None ->
            Error
              (Invalid_rule
                 "network_rule host has an invalid bracketed IPv6 literal")
        | Some close ->
            let inside = String.sub host 1 (close - 1) in
            let rest =
              String.sub host (close + 1) (String.length host - close - 1)
            in
            let port_ok =
              String.length rest > 1
              && rest.[0] = ':'
              && is_all_digits (String.sub rest 1 (String.length rest - 1))
            in
            if rest <> "" && not port_ok then
              Error
                (Invalid_rule
                   (Printf.sprintf
                      "network_rule host contains an unsupported suffix: %s"
                      raw))
            else Ok inside
      else
        let colons =
          String.fold_left (fun n c -> if c = ':' then n + 1 else n) 0 host
        in
        if colons = 1 then
          match String.rindex_opt host ':' with
          | Some i ->
              let candidate = String.sub host 0 i in
              let port =
                String.sub host (i + 1) (String.length host - i - 1)
              in
              if candidate <> "" && is_all_digits port then Ok candidate
              else Ok host
          | None -> Ok host
        else Ok host
    in
    match host_result with
    | Error _ as e -> e
    | Ok host ->
        let rec strip_trailing_dots s =
          if s <> "" && s.[String.length s - 1] = '.' then
            strip_trailing_dots (String.sub s 0 (String.length s - 1))
          else s
        in
        let normalized =
          String.lowercase_ascii (trim (strip_trailing_dots host))
        in
        if normalized = "" then
          Error (Invalid_rule "network_rule host cannot be empty")
        else if String.contains normalized '*' then
          Error
            (Invalid_rule
               "network_rule host must be a specific host; wildcards are not \
                allowed")
        else if contains_unicode_whitespace normalized
        then
          Error (Invalid_rule "network_rule host cannot contain whitespace")
        else Ok normalized

let prefix_rule_matches rule cmd =
  match matches_prefix rule.pattern cmd with
  | None -> None
  | Some matched_prefix ->
      Some
        (Prefix_rule_match
           { matched_prefix;
             decision = rule.decision;
             resolved_program = None;
             justification = rule.justification })

let render_pattern_token = function
  | Single value -> value
  | Alts alternatives -> "[" ^ String.concat "|" alternatives ^ "]"

let decision_debug = function
  | Allow -> "Allow"
  | Prompt -> "Prompt"
  | Prompt_user -> "PromptUser"
  | Forbidden -> "Forbidden"

let pattern_token_debug = function
  | Single value -> Printf.sprintf "Single(%s)" (debug_string value)
  | Alts alternatives ->
      Printf.sprintf "Alts(%s)" (debug_string_list alternatives)

(* Derived Rust Debug for PrefixRule / RuleMatch, used inside
   example-validation error text. *)
let prefix_rule_debug rule =
  Printf.sprintf
    "PrefixRule { pattern: PrefixPattern { canonical_matching: %b, \
     first: %s, rest: [%s] }, decision: %s, justification: %s }"
    rule.pattern.canonical_matching
    (debug_string rule.pattern.first)
    (String.concat ", " (List.map pattern_token_debug rule.pattern.rest))
    (decision_debug rule.decision)
    (match rule.justification with
     | None -> "None"
     | Some text -> "Some(" ^ debug_string text ^ ")")

let rule_match_debug = function
  | Prefix_rule_match { matched_prefix; decision; resolved_program;
                        justification } ->
      Printf.sprintf
        "PrefixRuleMatch { matched_prefix: %s, decision: %s, \
         resolved_program: %s, justification: %s }"
        (debug_string_list matched_prefix)
        (decision_debug decision)
        (match resolved_program with
         | None -> "None"
         | Some path -> "Some(" ^ debug_string path ^ ")")
        (match justification with
         | None -> "None"
         | Some text -> "Some(" ^ debug_string text ^ ")")
  | Heuristics_rule_match { command; decision } ->
      Printf.sprintf "HeuristicsRuleMatch { command: %s, decision: %s }"
        (debug_string_list command) (decision_debug decision)

(* shlex::try_join for example rendering: a NUL byte in any
   argument is the only failure; callers render that as
   "unable to render example" (rule.rs). *)
let shlex_try_join args =
  if List.exists (fun arg -> String.contains arg '\000') args then None
  else
    let needs_quote s =
      s = ""
      || String.exists
           (fun c ->
             not
               ((c >= 'a' && c <= 'z')
                || (c >= 'A' && c <= 'Z')
                || (c >= '0' && c <= '9')
                || String.contains "_@%+=:,./-" c))
           s
    in
    Some
      (String.concat " "
         (List.map
            (fun s ->
              if needs_quote s then
                "'"
                ^ String.concat "'\\''" (String.split_on_char '\'' s)
                ^ "'"
              else s)
            args))

let shlex_join args =
  match shlex_try_join args with
  | Some rendered -> rendered
  | None -> String.concat " " args

let render_example args =
  match shlex_try_join args with
  | Some rendered -> rendered
  | None -> "unable to render example"

(* ---- policy.rs ---- *)

type match_options = { resolve_host_executables : bool }

let default_match_options = { resolve_host_executables = false }

type policy = {
  rules : prefix_rule list; (* insertion order, keyed by pattern.first *)
  network_rules : network_rule list;
  host_executables_by_name : (string * string list) list;
}

let empty_policy =
  { rules = []; network_rules = []; host_executables_by_name = [] }

let policy_of_parts ~rules ~network_rules ~host_executables_by_name =
  { rules; network_rules; host_executables_by_name }

let get_allowed_prefixes policy =
  let prefixes =
    List.filter_map
      (fun (rule : prefix_rule) ->
        if rule.decision <> Allow then None
        else
          Some
            (rule.pattern.first
             :: List.map render_pattern_token rule.pattern.rest))
      policy.rules
  in
  let sorted = List.sort compare prefixes in
  let rec dedup = function
    | a :: (b :: _ as rest) -> if a = b then dedup rest else a :: dedup rest
    | l -> l
  in
  dedup sorted

let add_prefix_rule policy prefix decision =
  match prefix with
  | [] -> Error (Invalid_pattern "prefix cannot be empty")
  | first_token :: rest ->
      let rule =
        { pattern =
            { canonical_matching = false;
              first = first_token;
              rest = List.map (fun t -> Single t) rest };
          decision;
          justification = None }
      in
      Ok { policy with rules = policy.rules @ [ rule ] }

let add_network_rule policy ~host ~protocol ~decision ~justification =
  match normalize_network_rule_host host with
  | Error _ as e -> e
  | Ok host -> (
      match justification with
      | Some raw when trim raw = "" ->
          Error (Invalid_rule "justification cannot be empty")
      | _ ->
          Ok
            { policy with
              network_rules =
                policy.network_rules
                @ [ { host; protocol; decision; justification } ] })

let set_host_executable_paths policy name paths =
  { policy with
    host_executables_by_name =
      (name, paths)
      :: List.remove_assoc name policy.host_executables_by_name }

let merge_overlay policy overlay =
  { rules = policy.rules @ overlay.rules;
    network_rules = policy.network_rules @ overlay.network_rules;
    host_executables_by_name =
      List.fold_left
        (fun acc (name, paths) -> (name, paths) :: List.remove_assoc name acc)
        policy.host_executables_by_name overlay.host_executables_by_name }

let compiled_network_domains policy =
  let upsert entries host =
    List.filter (fun e -> e <> host) entries @ [ host ]
  in
  List.fold_left
    (fun (allowed, denied) rule ->
      match rule.decision with
      | Allow -> (upsert allowed rule.host, List.filter (fun e -> e <> rule.host) denied)
      | Forbidden -> (List.filter (fun e -> e <> rule.host) allowed, upsert denied rule.host)
      | Prompt | Prompt_user -> (allowed, denied))
    ([], []) policy.network_rules

(* candidates(): exact-program rules first, then
   canonical-matching rules under other spellings of the folded
   program. *)
let candidates policy program =
  let exact =
    List.filter (fun rule -> rule.pattern.first = program) policy.rules
  in
  let insensitive =
    List.filter
      (fun rule ->
        rule.pattern.canonical_matching && rule.pattern.first <> program
        && canonical_key rule.pattern.first = canonical_key program)
      policy.rules
  in
  exact @ insensitive

let match_exact_rules policy cmd =
  match cmd with
  | [] -> []
  | first :: _ ->
      List.filter_map
        (fun rule -> prefix_rule_matches rule cmd)
        (candidates policy first)

(* AbsolutePathBuf::try_from / from_absolute_path: ~ and ~/
   expand against the home directory, a relative path resolves
   against the process cwd, and the result is lexically
   normalized (. / .. / duplicate separators). Host-executable
   declarations and command programs both pass through it
   upstream, so /usr/bin/../bin/git and ./git name the same
   resolved program as their normalized spellings. *)
let absolutize_path raw =
  let expanded = Codex_sandbox_policy.maybe_expand_home_directory raw in
  let absolute =
    if Codex_sandbox_policy.is_absolute expanded then expanded
    else
      let cwd = try Sys.getcwd () with _ -> "/" in
      Codex_sandbox_policy.join cwd expanded
  in
  Codex_sandbox_policy.normalize_absolute_path absolute

let match_host_executable_rules policy cmd =
  match cmd with
  | [] -> []
  | first :: rest ->
      let first = absolutize_path first in
      (match executable_path_lookup_key first with
        | None -> []
        | Some basename -> (
            match List.assoc_opt basename policy.host_executables_by_name with
            | Some paths
              when not (List.mem first (List.map absolutize_path paths)) ->
              []
            | _ ->
                let rules =
                  List.filter
                    (fun rule ->
                      rule.pattern.first = basename
                      ||
                      match
                        List.assoc_opt
                          (executable_lookup_key rule.pattern.first)
                          policy.host_executables_by_name
                      with
                      | None -> true
                      | Some paths ->
                          List.mem first (List.map absolutize_path paths))
                    (candidates policy basename)
                in
                List.filter_map
                  (fun rule ->
                    match prefix_rule_matches rule (basename :: rest) with
                    | None -> None
                    | Some m -> Some (rule_match_with_resolved_program m first))
                  rules))

let matches_for_command_with_options policy cmd ~heuristics_fallback options =
  let matched = match_exact_rules policy cmd in
  let matched =
    if matched <> [] then matched
    else if options.resolve_host_executables then
      match_host_executable_rules policy cmd
    else []
  in
  if matched = [] then
    match heuristics_fallback with
    | Some fallback ->
        [ Heuristics_rule_match { command = cmd; decision = fallback cmd } ]
    | None -> []
  else matched

let matches_for_command policy cmd ~heuristics_fallback =
  matches_for_command_with_options policy cmd ~heuristics_fallback
    default_match_options

type evaluation = { decision : decision; matched_rules : rule_match list }

let evaluation_is_match ev =
  List.exists
    (function Heuristics_rule_match _ -> false | Prefix_rule_match _ -> true)
    ev.matched_rules

let evaluation_from_matches matched_rules =
  match matched_rules with
  | [] ->
      invalid_arg "invariant failed: matched_rules must be non-empty"
  | _ ->
      let decision =
        List.fold_left
          (fun acc m ->
            let d = rule_match_decision m in
            if decision_rank d > decision_rank acc then d else acc)
          Allow matched_rules
      in
      { decision; matched_rules }

let check_with_options policy cmd ~heuristics_fallback options =
  evaluation_from_matches
    (matches_for_command_with_options policy cmd
       ~heuristics_fallback:(Some heuristics_fallback) options)

let check policy cmd ~heuristics_fallback =
  check_with_options policy cmd ~heuristics_fallback default_match_options

let check_multiple_with_options policy commands ~heuristics_fallback options =
  evaluation_from_matches
    (List.concat_map
       (fun cmd ->
         matches_for_command_with_options policy cmd
           ~heuristics_fallback:(Some heuristics_fallback) options)
       commands)

(* rule.rs example validation *)
let validate_match_examples policy rules matches =
  let options = { resolve_host_executables = true } in
  let unmatched =
    List.filter
      (fun example ->
        matches_for_command_with_options policy example
          ~heuristics_fallback:None options
        = [])
      matches
  in
  if unmatched = [] then Ok ()
  else
    Error
      (Example_did_not_match
         { rules = List.map prefix_rule_debug rules;
           examples = List.map render_example unmatched;
           location = None })

let validate_not_match_examples policy not_matches =
  let options = { resolve_host_executables = true } in
  let rec go = function
    | [] -> Ok ()
    | example :: rest -> (
        match
          matches_for_command_with_options policy example
            ~heuristics_fallback:None options
        with
        | [] -> go rest
        | rule :: _ ->
            Error
              (Example_did_match
                 { rule = rule_match_debug rule;
                   example = render_example example;
                   location = None }))
  in
  go not_matches

(* ---- parser.rs (.rules Starlark, see header) ---- *)

type value =
  | VString of string
  | VBool of bool
  | VInt of int
  | VList of value list
  | VTuple of value list
  | VDict of (value * value) list
  | VNone
  | VFunction of starlark_function

(* def/lambda value: parameter names with optional defaults
   (evaluated at definition), body source (a statement suite, or
   a single expression for lambda), captured environment. *)
and starlark_function = {
  fn_name : string;
  fn_params : (string * value option) list;
  fn_body : string;
  fn_lambda : bool;
  fn_captured : (string * value) list;
}

exception Return_value of value
exception Break_loop
exception Continue_loop

(* Statement-suite executor installed by parse_into (the builder
   type is defined below the expression evaluator): runs [src]
   as statements over [env], returns the return value or VNone. *)
let exec_suite_ref :
    (string -> (string * value) list ref -> value) ref =
  ref (fun _ _ -> raise (Failure "function call outside policy parse"))

exception Parse_error of string

type lexer = {
  src : string;
  mutable pos : int;
  mutable line : int;
  env : (string * value) list ref;
}

let lexer_peek lx =
  if lx.pos < String.length lx.src then Some lx.src.[lx.pos] else None

let rec skip_ws_comments lx =
  match lexer_peek lx with
  | Some (' ' | '\t' | '\r') ->
      lx.pos <- lx.pos + 1;
      skip_ws_comments lx
  | Some '\n' ->
      lx.pos <- lx.pos + 1;
      lx.line <- lx.line + 1;
      skip_ws_comments lx
  | Some '#' ->
      while
        (match lexer_peek lx with Some '\n' | None -> false | Some _ -> true)
      do
        lx.pos <- lx.pos + 1
      done;
      skip_ws_comments lx
  | _ -> ()

let expect_char lx c =
  skip_ws_comments lx;
  match lexer_peek lx with
  | Some c' when c' = c -> lx.pos <- lx.pos + 1
  | _ ->
      raise
        (Parse_error
           (Printf.sprintf "expected `%c` at line %d" c lx.line))

let parse_ident lx =
  skip_ws_comments lx;
  let start = lx.pos in
  while
    (match lexer_peek lx with
     | Some c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '_'
     | None -> false)
  do
    lx.pos <- lx.pos + 1
  done;
  if lx.pos = start then
    raise (Parse_error (Printf.sprintf "expected identifier at line %d" lx.line));
  String.sub lx.src start (lx.pos - start)

let parse_string_literal lx =
  skip_ws_comments lx;
  match lexer_peek lx with
  | Some ('"' | '\'' as quote)
    when lx.pos + 2 < String.length lx.src
         && lx.src.[lx.pos + 1] = quote
         && lx.src.[lx.pos + 2] = quote ->
      (* Triple-quoted: newlines literal, escapes still processed
         by the shared loop via a sentinel: collect raw span then
         decode escapes with the corner decoder shape. *)
      lx.pos <- lx.pos + 3;
      let buf = Buffer.create 64 in
      let rec go () =
        if lx.pos + 2 < String.length lx.src
           && lx.src.[lx.pos] = quote
           && lx.src.[lx.pos + 1] = quote
           && lx.src.[lx.pos + 2] = quote
        then lx.pos <- lx.pos + 3
        else
          match lexer_peek lx with
          | None -> raise (Parse_error "unterminated string literal")
          | Some '\\' ->
              lx.pos <- lx.pos + 1;
              (match lexer_peek lx with
               | Some 'n' -> Buffer.add_char buf '\n'; lx.pos <- lx.pos + 1
               | Some 't' -> Buffer.add_char buf '\t'; lx.pos <- lx.pos + 1
               | Some 'r' -> Buffer.add_char buf '\r'; lx.pos <- lx.pos + 1
               | Some '\\' -> Buffer.add_char buf '\\'; lx.pos <- lx.pos + 1
               | Some c -> Buffer.add_char buf c; lx.pos <- lx.pos + 1
               | None -> raise (Parse_error "unterminated string literal"));
              go ()
          | Some c ->
              if c = '\n' then lx.line <- lx.line + 1;
              Buffer.add_char buf c;
              lx.pos <- lx.pos + 1;
              go ()
      in
      go ();
      Buffer.contents buf
  | Some ('"' | '\'' as quote) ->
      lx.pos <- lx.pos + 1;
      let buf = Buffer.create 32 in
      let rec go () =
        match lexer_peek lx with
        | None -> raise (Parse_error "unterminated string literal")
        | Some c when c = quote -> lx.pos <- lx.pos + 1
        | Some '\\' -> (
            lx.pos <- lx.pos + 1;
            match lexer_peek lx with
            | None -> raise (Parse_error "unterminated string literal")
            | Some e ->
                lx.pos <- lx.pos + 1;
                (match e with
                 | 'n' -> Buffer.add_char buf '\n'
                 | 't' -> Buffer.add_char buf '\t'
                 | 'r' -> Buffer.add_char buf '\r'
                 | 'a' -> Buffer.add_char buf '\007'
                 | 'b' -> Buffer.add_char buf '\008'
                 | 'f' -> Buffer.add_char buf '\012'
                 | 'v' -> Buffer.add_char buf '\011'
                 | 'x' ->
                     let hex =
                       String.sub lx.src lx.pos
                         (min 2 (String.length lx.src - lx.pos))
                     in
                     lx.pos <- lx.pos + String.length hex;
                     let code =
                       try int_of_string ("0x" ^ hex) with _ -> 0xfffd
                     in
                     Buffer.add_utf_8_uchar buf (Uchar.of_int code)
                 | '\\' -> Buffer.add_char buf '\\'
                 | '"' -> Buffer.add_char buf '"'
                 | '\'' -> Buffer.add_char buf '\''
                 | 'u' ->
                     (* \u{XXXX} / \uXXXX, BMP only *)
                     let hex =
                       if lexer_peek lx = Some '{' then begin
                         lx.pos <- lx.pos + 1;
                         let s = ref "" in
                         while
                           (match lexer_peek lx with
                            | Some '}' | None -> false
                            | Some _ -> true)
                         do
                           s := !s ^ String.make 1 lx.src.[lx.pos];
                           lx.pos <- lx.pos + 1
                         done;
                         lx.pos <- lx.pos + 1;
                         !s
                       end
                       else begin
                         let s =
                           String.sub lx.src lx.pos
                             (min 4 (String.length lx.src - lx.pos))
                         in
                         lx.pos <- lx.pos + String.length s;
                         s
                       end
                     in
                     let code =
                       try int_of_string ("0x" ^ hex) with _ -> 0xfffd
                     in
                     Buffer.add_utf_8_uchar buf (Uchar.of_int code)
                 | other -> Buffer.add_char buf other);
                go ())
        | Some c ->
            if c = '\n' then lx.line <- lx.line + 1;
            Buffer.add_char buf c;
            lx.pos <- lx.pos + 1;
            go ()
      in
      go ();
      Buffer.contents buf
  | _ ->
      raise
        (Parse_error (Printf.sprintf "expected string at line %d" lx.line))

let value_type_name = function
  | VString _ -> "string"
  | VBool _ -> "bool"
  | VInt _ -> "int"
  | VList _ -> "list"
  | VTuple _ -> "tuple"
  | VDict _ -> "dict"
  | VFunction _ -> "function"
  | VNone -> "NoneType"

(* Starlark expression evaluator (Dialect::Extended + f-strings,
   subset registered in the module header). [parse_value] is the
   entry point the call parser uses for every argument. *)

let value_truthy = function
  | VNone | VBool false -> false
  | VInt 0 -> false
  | VString "" -> false
  | VList [] | VTuple [] | VDict [] -> false
  | _ -> true

let rec value_to_string = function
  | VString s -> s
  | VBool b -> if b then "True" else "False"
  | VInt n -> string_of_int n
  | VNone -> "None"
  | VFunction fn -> Printf.sprintf "<function %s>" fn.fn_name
  | VList items ->
      "[" ^ String.concat ", " (List.map value_repr items) ^ "]"
  | VTuple items ->
      "(" ^ String.concat ", " (List.map value_repr items)
      ^ (if List.length items = 1 then "," else "") ^ ")"
  | VDict pairs ->
      "{"
      ^ String.concat ", "
          (List.map
             (fun (k, v) -> value_repr k ^ ": " ^ value_repr v)
             pairs)
      ^ "}"

and value_repr = function
  | VString s -> "\"" ^ s ^ "\""
  | other -> value_to_string other

let lexer_starts_with lx text =
  let n = String.length text in
  lx.pos + n <= String.length lx.src
  && String.sub lx.src lx.pos n = text

(* Consume a bare keyword if present (word boundary after). *)
let eat_keyword lx keyword =
  skip_ws_comments lx;
  if lexer_starts_with lx keyword then
    let after = lx.pos + String.length keyword in
    let boundary =
      after >= String.length lx.src
      ||
      let c = lx.src.[after] in
      not
        ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '_')
    in
    if boundary then begin
      lx.pos <- after;
      true
    end
    else false
  else false

let peek_keyword lx keyword =
  let save = lx.pos and save_line = lx.line in
  let found = eat_keyword lx keyword in
  lx.pos <- save;
  lx.line <- save_line;
  found

let rec parse_expr lx = parse_conditional lx

and parse_conditional lx =
  let value = parse_or lx in
  if eat_keyword lx "if" then begin
    let cond = parse_or lx in
    if not (eat_keyword lx "else") then
      raise
        (Parse_error
           (Printf.sprintf "expected `else` in conditional at line %d"
              lx.line));
    let other = parse_conditional lx in
    if value_truthy cond then value else other
  end
  else value

and parse_or lx =
  let rec go left =
    if eat_keyword lx "or" then begin
      let right = parse_and lx in
      go (if value_truthy left then left else right)
    end
    else left
  in
  go (parse_and lx)

and parse_and lx =
  let rec go left =
    if eat_keyword lx "and" then begin
      let right = parse_not lx in
      go (if value_truthy left then right else left)
    end
    else left
  in
  go (parse_not lx)

and parse_not lx =
  if eat_keyword lx "not" then VBool (not (value_truthy (parse_not lx)))
  else parse_comparison lx

and parse_comparison lx =
  let left = parse_bitwise_or lx in
  skip_ws_comments lx;
  let op =
    List.find_opt (lexer_starts_with lx) [ "=="; "!="; "<="; ">="; "<"; ">" ]
  in
  match op with
  | Some op ->
      lx.pos <- lx.pos + String.length op;
      let right = parse_bitwise_or lx in
      let cmp =
        match (left, right) with
        | VInt a, VInt b -> compare a b
        | VString a, VString b -> String.compare a b
        | _ -> if left = right then 0 else 1
      in
      VBool
        (match op with
         | "==" -> left = right
         | "!=" -> left <> right
         | "<" -> cmp < 0
         | "<=" -> cmp <= 0
         | ">" -> cmp > 0
         | _ -> cmp >= 0)
  | None ->
      let not_in =
        let save = lx.pos and save_line = lx.line in
        if eat_keyword lx "not" && eat_keyword lx "in" then true
        else begin
          lx.pos <- save;
          lx.line <- save_line;
          false
        end
      in
      if not_in || eat_keyword lx "in" then begin
        let right = parse_bitwise_or lx in
        let found =
          (match right with
           | VList items | VTuple items -> List.mem left items
           | VString haystack -> (
               match left with
               | VString needle ->
                   let n = String.length needle
                   and m = String.length haystack in
                   let rec find i =
                     i + n <= m
                     && (String.sub haystack i n = needle || find (i + 1))
                   in
                   n = 0 || find 0
               | _ -> false)
           | VDict pairs -> List.exists (fun (k, _) -> k = left) pairs
           | _ -> false)
        in
        VBool (if not_in then not found else found)
      end
      else left

(* Bitwise precedence: | < ^ < & < << >> < additive. *)
and parse_bitwise_or lx =
  let rec go left =
    skip_ws_comments lx;
    if lexer_peek lx = Some '|' && not (lexer_starts_with lx "||") then begin
      lx.pos <- lx.pos + 1;
      let right = parse_bitwise_xor lx in
      go
        (match (left, right) with
         | VInt a, VInt b -> VInt (a lor b)
         | _ ->
             raise
               (Parse_error
                  (Printf.sprintf "unsupported operands for |: %s and %s"
                     (value_type_name left) (value_type_name right))))
    end
    else left
  in
  go (parse_bitwise_xor lx)

and parse_bitwise_xor lx =
  let rec go left =
    skip_ws_comments lx;
    if lexer_peek lx = Some '^' then begin
      lx.pos <- lx.pos + 1;
      let right = parse_bitwise_and lx in
      go
        (match (left, right) with
         | VInt a, VInt b -> VInt (a lxor b)
         | _ ->
             raise
               (Parse_error
                  (Printf.sprintf "unsupported operands for ^: %s and %s"
                     (value_type_name left) (value_type_name right))))
    end
    else left
  in
  go (parse_bitwise_and lx)

and parse_bitwise_and lx =
  let rec go left =
    skip_ws_comments lx;
    if lexer_peek lx = Some '&' && not (lexer_starts_with lx "&&") then begin
      lx.pos <- lx.pos + 1;
      let right = parse_shift lx in
      go
        (match (left, right) with
         | VInt a, VInt b -> VInt (a land b)
         | _ ->
             raise
               (Parse_error
                  (Printf.sprintf "unsupported operands for &: %s and %s"
                     (value_type_name left) (value_type_name right))))
    end
    else left
  in
  go (parse_shift lx)

and parse_shift lx =
  let rec go left =
    skip_ws_comments lx;
    if lexer_starts_with lx "<<" || lexer_starts_with lx ">>" then begin
      let is_left = lexer_starts_with lx "<<" in
      lx.pos <- lx.pos + 2;
      let right = parse_additive lx in
      go
        (match (left, right) with
         | VInt _, VInt n when n < 0 ->
             raise (Parse_error "negative shift count")
         | VInt a, VInt b -> VInt (if is_left then a lsl b else a asr b)
         | _ ->
             raise
               (Parse_error
                  (Printf.sprintf "unsupported operands for shift: %s and %s"
                     (value_type_name left) (value_type_name right))))
    end
    else left
  in
  go (parse_additive lx)

and parse_additive lx =
  let rec go left =
    skip_ws_comments lx;
    match lexer_peek lx with
    | Some '+' ->
        lx.pos <- lx.pos + 1;
        let right = parse_multiplicative lx in
        go
          (match (left, right) with
           | VString a, VString b -> VString (a ^ b)
           | VList a, VList b -> VList (a @ b)
           | VTuple a, VTuple b -> VTuple (a @ b)
           | VInt a, VInt b -> VInt (a + b)
           | _ ->
               raise
                 (Parse_error
                    (Printf.sprintf
                       "unsupported operands for +: %s and %s at line %d"
                       (value_type_name left) (value_type_name right)
                       lx.line)))
    | Some '-' ->
        lx.pos <- lx.pos + 1;
        let right = parse_multiplicative lx in
        go
          (match (left, right) with
           | VInt a, VInt b -> VInt (a - b)
           | _ ->
               raise
                 (Parse_error
                    (Printf.sprintf
                       "unsupported operands for -: %s and %s at line %d"
                       (value_type_name left) (value_type_name right)
                       lx.line)))
    | _ -> left
  in
  go (parse_multiplicative lx)

and parse_multiplicative lx =
  let rec go left =
    skip_ws_comments lx;
    match lexer_peek lx with
    | Some '*' ->
        lx.pos <- lx.pos + 1;
        let right = parse_unary lx in
        go
          (match (left, right) with
           | VInt a, VInt b -> VInt (a * b)
           | VString s, VInt n | VInt n, VString s ->
               if n <= 0 then VString ""
               else
                 VString
                   (String.concat "" (List.init n (fun _ -> s)))
           | VList items, VInt n | VInt n, VList items ->
               if n <= 0 then VList []
               else
                 VList
                   (List.concat (List.init n (fun _ -> items)))
           | _ ->
               raise
                 (Parse_error
                    (Printf.sprintf
                       "unsupported operands for *: %s and %s at line %d"
                       (value_type_name left) (value_type_name right)
                       lx.line)))
    | Some '/' ->
        lx.pos <- lx.pos + 1;
        if lexer_peek lx = Some '/' then lx.pos <- lx.pos + 1;
        let right = parse_unary lx in
        go
          (match (left, right) with
           | VInt _, VInt 0 ->
               raise (Parse_error "integer division by zero")
           | VInt a, VInt b ->
               (* Starlark / and // are floor division. *)
               let q = a / b in
               VInt (if a mod b <> 0 && (a < 0) <> (b < 0) then q - 1 else q)
           | _ ->
               raise
                 (Parse_error
                    (Printf.sprintf
                       "unsupported operands for /: %s and %s at line %d"
                       (value_type_name left) (value_type_name right)
                       lx.line)))
    | Some '%' ->
        lx.pos <- lx.pos + 1;
        let right = parse_unary lx in
        go
          (match (left, right) with
           | VInt _, VInt 0 -> raise (Parse_error "integer modulo by zero")
           | VInt a, VInt b ->
               (* Starlark % takes the divisor's sign. *)
               let r = a mod b in
               VInt (if r <> 0 && (r < 0) <> (b < 0) then r + b else r)
           | VString fmt, arg ->
               (* %-formatting, single %s/%d subset *)
               let args =
                 match arg with VTuple items -> items | single -> [ single ]
               in
               let buf = Buffer.create (String.length fmt) in
               let remaining = ref args in
               let i = ref 0 in
               while !i < String.length fmt do
                 if fmt.[!i] = '%' && !i + 1 < String.length fmt then begin
                   (match fmt.[!i + 1] with
                    | '%' -> Buffer.add_char buf '%'
                    | 's' | 'd' | 'r' -> (
                        match !remaining with
                        | [] ->
                            raise
                              (Parse_error "not enough arguments for format")
                        | value :: rest ->
                            remaining := rest;
                            Buffer.add_string buf (value_to_string value))
                    | other ->
                        Buffer.add_char buf '%';
                        Buffer.add_char buf other);
                   i := !i + 2
                 end
                 else begin
                   Buffer.add_char buf fmt.[!i];
                   incr i
                 end
               done;
               VString (Buffer.contents buf)
           | _ ->
               raise
                 (Parse_error
                    (Printf.sprintf
                       "unsupported operands for %%: %s and %s at line %d"
                       (value_type_name left) (value_type_name right)
                       lx.line)))
    | _ -> left
  in
  go (parse_unary lx)

and parse_unary lx =
  skip_ws_comments lx;
  match lexer_peek lx with
  | Some '~' ->
      lx.pos <- lx.pos + 1;
      (match parse_unary lx with
       | VInt n -> VInt (lnot n)
       | other ->
           raise
             (Parse_error
                (Printf.sprintf "unsupported operand for ~: %s at line %d"
                   (value_type_name other) lx.line)))
  | Some '-' ->
      lx.pos <- lx.pos + 1;
      (match parse_unary lx with
       | VInt n -> VInt (-n)
       | other ->
           raise
             (Parse_error
                (Printf.sprintf "unsupported operand for -: %s at line %d"
                   (value_type_name other) lx.line)))
  | Some '+' ->
      lx.pos <- lx.pos + 1;
      parse_unary lx
  | _ -> parse_postfix lx

and parse_postfix lx =
  let rec go value =
    skip_ws_comments lx;
    match lexer_peek lx with
    | Some '[' ->
        lx.pos <- lx.pos + 1;
        skip_ws_comments lx;
        let slice_or_index =
          let parse_bound () =
            skip_ws_comments lx;
            if lexer_peek lx = Some ']' || lexer_peek lx = Some ':' then None
            else Some (parse_expr lx)
          in
          if lexer_peek lx = Some ':' then begin
            lx.pos <- lx.pos + 1;
            let stop = parse_bound () in
            skip_ws_comments lx;
            let step =
              if lexer_peek lx = Some ':' then begin
                lx.pos <- lx.pos + 1;
                parse_bound ()
              end
              else None
            in
            `Slice (None, stop, step)
          end
          else begin
            let first = parse_expr lx in
            skip_ws_comments lx;
            if lexer_peek lx = Some ':' then begin
              lx.pos <- lx.pos + 1;
              let stop = parse_bound () in
              skip_ws_comments lx;
              let step =
                if lexer_peek lx = Some ':' then begin
                  lx.pos <- lx.pos + 1;
                  parse_bound ()
                end
                else None
              in
              `Slice (Some first, stop, step)
            end
            else `Index first
          end
        in
        expect_char lx ']';
        go (apply_index lx value slice_or_index)
    | Some '.' ->
        lx.pos <- lx.pos + 1;
        let method_name = parse_ident lx in
        skip_ws_comments lx;
        if lexer_peek lx <> Some '(' then
          raise
            (Parse_error
               (Printf.sprintf "expected `(` after method at line %d"
                  lx.line));
        lx.pos <- lx.pos + 1;
        let args = ref [] in
        skip_ws_comments lx;
        if lexer_peek lx = Some ')' then lx.pos <- lx.pos + 1
        else begin
          let rec loop () =
            args := !args @ [ parse_expr lx ];
            skip_ws_comments lx;
            match lexer_peek lx with
            | Some ',' ->
                lx.pos <- lx.pos + 1;
                skip_ws_comments lx;
                if lexer_peek lx = Some ')' then lx.pos <- lx.pos + 1
                else loop ()
            | Some ')' -> lx.pos <- lx.pos + 1
            | _ ->
                raise
                  (Parse_error
                     (Printf.sprintf "expected `,` or `)` at line %d"
                        lx.line))
          in
          loop ()
        end;
        go (apply_method lx value method_name !args)
    | _ -> value
  in
  go (parse_primary lx)

and apply_index lx value = function
  | `Index (VInt index) -> (
      let nth items =
        let n = List.length items in
        let i = if index < 0 then n + index else index in
        if i < 0 || i >= n then
          raise (Parse_error "index out of range")
        else List.nth items i
      in
      match value with
      | VList items | VTuple items -> nth items
      | VString s ->
          let n = String.length s in
          let i = if index < 0 then n + index else index in
          if i < 0 || i >= n then raise (Parse_error "index out of range")
          else VString (String.make 1 s.[i])
      | _ ->
          raise
            (Parse_error
               (Printf.sprintf "value of type %s is not indexable at line %d"
                  (value_type_name value) lx.line)))
  | `Index key -> (
      match value with
      | VDict pairs -> (
          match List.find_opt (fun (k, _) -> k = key) pairs with
          | Some (_, v) -> v
          | None -> raise (Parse_error "key not found in dictionary"))
      | _ ->
          raise
            (Parse_error
               (Printf.sprintf "value of type %s is not indexable at line %d"
                  (value_type_name value) lx.line)))
  | `Slice (start, stop, step) ->
      let bound_opt = function
        | None -> None
        | Some (VInt n) -> Some n
        | Some other ->
            raise
              (Parse_error
                 (Printf.sprintf "slice bound must be int (got %s)"
                    (value_type_name other)))
      in
      let start = bound_opt start and stop = bound_opt stop in
      let step =
        match bound_opt step with
        | None -> 1
        | Some 0 -> raise (Parse_error "slice step cannot be zero")
        | Some n -> n
      in
      (* Python/Starlark slice normalization (see corners module). *)
      let indices length =
        if step > 0 then
          let clamp i =
            let i = if i < 0 then length + i else i in
            max 0 (min length i)
          in
          let lo = clamp (Option.value start ~default:0) in
          let hi = clamp (Option.value stop ~default:length) in
          let rec go i acc =
            if i < hi then go (i + step) (i :: acc) else List.rev acc
          in
          go lo []
        else
          let clamp i =
            let i = if i < 0 then length + i else i in
            max (-1) (min (length - 1) i)
          in
          let hi = clamp (Option.value start ~default:(length - 1)) in
          let lo = clamp (Option.value stop ~default:(-length - 1)) in
          let rec go i acc =
            if i > lo then go (i + step) (i :: acc) else List.rev acc
          in
          go hi []
      in
      (match value with
       | VList items | VTuple items ->
           let sliced = List.map (List.nth items) (indices (List.length items)) in
           (match value with VList _ -> VList sliced | _ -> VTuple sliced)
       | VString s ->
           let points =
             let n = String.length s in
             let rec go i acc =
               if i >= n then List.rev acc
               else
                 let b = Char.code s.[i] in
                 let len =
                   if b < 0x80 then 1 else if b < 0xE0 then 2
                   else if b < 0xF0 then 3 else 4
                 in
                 let len = min len (n - i) in
                 go (i + len) (String.sub s i len :: acc)
             in
             go 0 []
           in
           VString
             (String.concat ""
                (List.map (List.nth points) (indices (List.length points))))
       | _ ->
           raise
             (Parse_error
                (Printf.sprintf "value of type %s is not sliceable"
                   (value_type_name value))))

and call_function lx fn args =
  call_function_kwargs lx fn args []

and call_function_kwargs lx fn args kwargs =
  (* Binding: positionals fill left to right, keywords match by
     name (duplicate/unknown are errors), defaults fill the rest
     (see Codex_starlark_value_semantics.bind_arguments). *)
  let rec fill bound params args =
    match (params, args) with
    | _, [] -> (bound, params)
    | (name, _) :: params, arg :: args ->
        fill ((name, arg) :: bound) params args
    | [], _ :: _ ->
        raise
          (Parse_error
             (Printf.sprintf
                "function %s called with wrong number of arguments at line %d"
                fn.fn_name lx.line))
  in
  let bound, remaining = fill [] fn.fn_params args in
  let bound =
    List.fold_left
      (fun bound (name, value) ->
        if List.mem_assoc name bound then
          raise
            (Parse_error
               (Printf.sprintf
                  "function %s: argument %s given by position and by name"
                  fn.fn_name name))
        else if not (List.exists (fun (n, _) -> n = name) fn.fn_params) then
          raise
            (Parse_error
               (Printf.sprintf
                  "function %s: unexpected keyword argument %s" fn.fn_name
                  name))
        else (name, value) :: bound)
      bound kwargs
  in
  let bound =
    List.fold_left
      (fun bound (name, default) ->
        if List.mem_assoc name bound then bound
        else
          match default with
          | Some value -> (name, value) :: bound
          | None ->
              raise
                (Parse_error
                   (Printf.sprintf "function %s: missing argument %s"
                      fn.fn_name name)))
      bound remaining
  in
  let env = ref (bound @ fn.fn_captured) in
  if fn.fn_lambda then
    let sub = { src = fn.fn_body; pos = 0; line = lx.line; env } in
    parse_expr sub
  else !exec_suite_ref fn.fn_body env

(* Starlark string/list/dict methods (GlobalsBuilder::standard
   value methods), the subset .rules files use. *)
and apply_method lx value method_name args =
  let str_arg = function
    | VString s -> s
    | other ->
        raise
          (Parse_error
             (Printf.sprintf "method %s argument must be string (got %s)"
                method_name (value_type_name other)))
  in
  match (value, method_name, args) with
  | VString s, "upper", [] -> VString (String.uppercase_ascii s)
  | VString s, "lower", [] -> VString (String.lowercase_ascii s)
  | VString s, "title", [] ->
      VString
        (String.mapi
           (fun i c ->
             if i = 0 || s.[i - 1] = ' ' then Char.uppercase_ascii c
             else Char.lowercase_ascii c)
           s)
  | VString s, "capitalize", [] ->
      VString
        (if s = "" then s
         else
           String.make 1 (Char.uppercase_ascii s.[0])
           ^ String.lowercase_ascii
               (String.sub s 1 (String.length s - 1)))
  | VString s, "strip", [] -> VString (String.trim s)
  | VString s, "lstrip", [] ->
      let i = ref 0 in
      while !i < String.length s && List.mem s.[!i] [ ' '; '\t'; '\n'; '\r' ] do
        incr i
      done;
      VString (String.sub s !i (String.length s - !i))
  | VString s, "rstrip", [] ->
      let i = ref (String.length s) in
      while !i > 0 && List.mem s.[!i - 1] [ ' '; '\t'; '\n'; '\r' ] do
        decr i
      done;
      VString (String.sub s 0 !i)
  | VString s, "split", [] ->
      VList
        (List.map (fun w -> VString w)
           (List.filter (fun w -> w <> "")
              (String.split_on_char ' ' (String.trim s))))
  | VString s, "split", [ sep ] ->
      let sep = str_arg sep in
      if sep = "" then raise (Parse_error "empty separator")
      else if String.length sep = 1 then
        VList (List.map (fun w -> VString w) (String.split_on_char sep.[0] s))
      else
        let n = String.length s and m = String.length sep in
        let rec go i acc =
          let rec find j =
            if j + m > n then None
            else if String.sub s j m = sep then Some j
            else find (j + 1)
          in
          match find i with
          | None -> List.rev (String.sub s i (n - i) :: acc)
          | Some j -> go (j + m) (String.sub s i (j - i) :: acc)
        in
        VList (List.map (fun w -> VString w) (go 0 []))
  | VString sep, "join", [ VList items ] ->
      VString
        (String.concat sep
           (List.map
              (function
                | VString s -> s
                | other -> value_to_string other)
              items))
  | VString s, "replace", [ old; new_ ] ->
      let old = str_arg old and new_ = str_arg new_ in
      if old = "" then VString s
      else
        let buf = Buffer.create (String.length s) in
        let i = ref 0 in
        while !i < String.length s do
          if !i + String.length old <= String.length s
             && String.sub s !i (String.length old) = old
          then begin
            Buffer.add_string buf new_;
            i := !i + String.length old
          end
          else begin
            Buffer.add_char buf s.[!i];
            incr i
          end
        done;
        VString (Buffer.contents buf)
  | VString s, "startswith", [ VString prefix ] ->
      VBool
        (String.length s >= String.length prefix
         && String.sub s 0 (String.length prefix) = prefix)
  | VString s, "endswith", [ VString suffix ] ->
      VBool
        (String.length s >= String.length suffix
         && String.sub s (String.length s - String.length suffix)
              (String.length suffix)
            = suffix)
  | VString s, ("find" | "index"), [ needle ] ->
      let needle = str_arg needle in
      let rec find i =
        if i + String.length needle > String.length s then -1
        else if String.sub s i (String.length needle) = needle then i
        else find (i + 1)
      in
      VInt (find 0)
  | VString s, "count", [ needle ] ->
      let needle = str_arg needle in
      if needle = "" then VInt (String.length s + 1)
      else
        let count = ref 0 in
        let i = ref 0 in
        while !i + String.length needle <= String.length s do
          if String.sub s !i (String.length needle) = needle then begin
            incr count;
            i := !i + String.length needle
          end
          else incr i
        done;
        VInt !count
  | VList items, "append", [ item ] -> VList (items @ [ item ])
  | VList items, "extend", [ VList more ] -> VList (items @ more)
  | (VList items | VTuple items), "index", [ needle ] ->
      let rec find i = function
        | [] -> -1
        | x :: rest -> if x = needle then i else find (i + 1) rest
      in
      VInt (find 0 items)
  | VDict pairs, "get", [ key ] -> (
      match List.find_opt (fun (k, _) -> k = key) pairs with
      | Some (_, v) -> v
      | None -> VNone)
  | VDict pairs, "get", [ key; default ] -> (
      match List.find_opt (fun (k, _) -> k = key) pairs with
      | Some (_, v) -> v
      | None -> default)
  | VDict pairs, "keys", [] -> VList (List.map fst pairs)
  | VDict pairs, "values", [] -> VList (List.map snd pairs)
  | VDict pairs, "items", [] ->
      VList (List.map (fun (k, v) -> VTuple [ k; v ]) pairs)
  | VString s, "strip", [ chars ] ->
      let chars = str_arg chars in
      let set =
        List.init (String.length chars) (fun i -> chars.[i])
      in
      let i = ref 0 and j = ref (String.length s) in
      while !i < !j && List.mem s.[!i] set do incr i done;
      while !j > !i && List.mem s.[!j - 1] set do decr j done;
      VString (String.sub s !i (!j - !i))
  | VString s, "split", [ sep; VInt maxsplit ] ->
      let sep = str_arg sep in
      if sep = "" then raise (Parse_error "empty separator")
      else
        let n = String.length s and m = String.length sep in
        let rec go i splits acc =
          if maxsplit >= 0 && splits >= maxsplit then
            List.rev (String.sub s i (n - i) :: acc)
          else
            let rec find j =
              if j + m > n then None
              else if String.sub s j m = sep then Some j
              else find (j + 1)
            in
            match find i with
            | None -> List.rev (String.sub s i (n - i) :: acc)
            | Some j -> go (j + m) (splits + 1) (String.sub s i (j - i) :: acc)
        in
        VList (List.map (fun w -> VString w) (go 0 0 []))
  | VString s, "replace", [ old; new_; VInt count ] ->
      let old = str_arg old and new_ = str_arg new_ in
      if old = "" then VString s
      else
        let buf = Buffer.create (String.length s) in
        let i = ref 0 and done_ = ref 0 in
        while !i < String.length s do
          if
            (count < 0 || !done_ < count)
            && !i + String.length old <= String.length s
            && String.sub s !i (String.length old) = old
          then begin
            Buffer.add_string buf new_;
            i := !i + String.length old;
            incr done_
          end
          else begin
            Buffer.add_char buf s.[!i];
            incr i
          end
        done;
        VString (Buffer.contents buf)
  | VString s, "startswith", [ VTuple prefixes ] ->
      VBool
        (List.exists
           (function
             | VString prefix ->
                 String.length s >= String.length prefix
                 && String.sub s 0 (String.length prefix) = prefix
             | _ -> false)
           prefixes)
  | VString s, "endswith", [ VTuple suffixes ] ->
      VBool
        (List.exists
           (function
             | VString suffix ->
                 String.length s >= String.length suffix
                 && String.sub s (String.length s - String.length suffix)
                      (String.length suffix)
                    = suffix
             | _ -> false)
           suffixes)
  | VString s, "removeprefix", [ prefix ] ->
      let prefix = str_arg prefix in
      VString
        (if
           String.length s >= String.length prefix
           && String.sub s 0 (String.length prefix) = prefix
         then
           String.sub s (String.length prefix)
             (String.length s - String.length prefix)
         else s)
  | VString s, "removesuffix", [ suffix ] ->
      let suffix = str_arg suffix in
      VString
        (if
           String.length s >= String.length suffix
           && String.sub s (String.length s - String.length suffix)
                (String.length suffix)
              = suffix
         then String.sub s 0 (String.length s - String.length suffix)
         else s)
  | VString s, ("partition" | "rpartition"), [ sep ] ->
      let sep = str_arg sep in
      if sep = "" then raise (Parse_error "empty separator")
      else
        let n = String.length s and m = String.length sep in
        let found =
          if method_name = "partition" then
            let rec find j =
              if j + m > n then None
              else if String.sub s j m = sep then Some j
              else find (j + 1)
            in
            find 0
          else
            let rec find j =
              if j < 0 then None
              else if String.sub s j m = sep then Some j
              else find (j - 1)
            in
            find (n - m)
        in
        (match found with
         | None ->
             if method_name = "partition" then
               VTuple [ VString s; VString ""; VString "" ]
             else VTuple [ VString ""; VString ""; VString s ]
         | Some j ->
             VTuple
               [ VString (String.sub s 0 j);
                 VString sep;
                 VString (String.sub s (j + m) (n - j - m)) ])
  | _ ->
      raise
        (Parse_error
           (Printf.sprintf "value of type %s has no method %s at line %d"
              (value_type_name value) method_name lx.line))

and parse_primary lx =
  skip_ws_comments lx;
  match lexer_peek lx with
  | Some ('"' | '\'') -> VString (parse_string_literal lx)
  | Some '[' -> parse_list_or_comprehension lx
  | Some '(' ->
      lx.pos <- lx.pos + 1;
      skip_ws_comments lx;
      if lexer_peek lx = Some ')' then begin
        lx.pos <- lx.pos + 1;
        VTuple []
      end
      else begin
        let first = parse_expr lx in
        skip_ws_comments lx;
        if lexer_peek lx = Some ',' then begin
          let rec collect acc =
            skip_ws_comments lx;
            match lexer_peek lx with
            | Some ',' ->
                lx.pos <- lx.pos + 1;
                skip_ws_comments lx;
                if lexer_peek lx = Some ')' then begin
                  lx.pos <- lx.pos + 1;
                  List.rev acc
                end
                else collect (parse_expr lx :: acc)
            | Some ')' ->
                lx.pos <- lx.pos + 1;
                List.rev acc
            | _ ->
                raise
                  (Parse_error
                     (Printf.sprintf "expected `,` or `)` at line %d"
                        lx.line))
          in
          VTuple (collect [ first ])
        end
        else begin
          expect_char lx ')';
          first
        end
      end
  | Some '{' ->
      lx.pos <- lx.pos + 1;
      skip_ws_comments lx;
      if lexer_peek lx = Some '}' then begin
        lx.pos <- lx.pos + 1;
        VDict []
      end
      else begin
        let rec collect acc =
          let key = parse_expr lx in
          expect_char lx ':';
          let value = parse_expr lx in
          skip_ws_comments lx;
          match lexer_peek lx with
          | Some ',' ->
              lx.pos <- lx.pos + 1;
              skip_ws_comments lx;
              if lexer_peek lx = Some '}' then begin
                lx.pos <- lx.pos + 1;
                List.rev ((key, value) :: acc)
              end
              else collect ((key, value) :: acc)
          | Some '}' ->
              lx.pos <- lx.pos + 1;
              List.rev ((key, value) :: acc)
          | _ ->
              raise
                (Parse_error
                   (Printf.sprintf "expected `,` or `}` at line %d" lx.line))
        in
        VDict (collect [])
      end
  | Some c when c >= '0' && c <= '9' ->
      let start = lx.pos in
      while
        (match lexer_peek lx with
         | Some c ->
             (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z')
             || (c >= 'A' && c <= 'Z') || c = '_'
         | None -> false)
      do
        lx.pos <- lx.pos + 1
      done;
      let text =
        String.concat ""
          (String.split_on_char '_'
             (String.sub lx.src start (lx.pos - start)))
      in
      (* 0x / 0o / 0b literals; OCaml int_of_string accepts the
         same prefixes. *)
      VInt
        (try int_of_string text
         with _ ->
           raise
             (Parse_error
                (Printf.sprintf "invalid int literal: %s" text)))
  | Some _ ->
      (* f-string / raw-string prefixes *)
      if
        (lexer_starts_with lx "f\"" || lexer_starts_with lx "f'"
         || lexer_starts_with lx "F\"" || lexer_starts_with lx "F'")
      then parse_fstring lx
      else if
        lexer_starts_with lx "r\"" || lexer_starts_with lx "r'"
      then begin
        (* Raw string: backslashes are literal (a backslash still
           prevents quote termination and is kept). *)
        lx.pos <- lx.pos + 1;
        let quote = lx.src.[lx.pos] in
        lx.pos <- lx.pos + 1;
        let buf = Buffer.create 32 in
        let rec go () =
          match lexer_peek lx with
          | None -> raise (Parse_error "unterminated string literal")
          | Some c when c = quote -> lx.pos <- lx.pos + 1
          | Some '\\' ->
              Buffer.add_char buf '\\';
              lx.pos <- lx.pos + 1;
              (match lexer_peek lx with
               | Some c ->
                   Buffer.add_char buf c;
                   lx.pos <- lx.pos + 1
               | None -> raise (Parse_error "unterminated string literal"));
              go ()
          | Some c ->
              Buffer.add_char buf c;
              lx.pos <- lx.pos + 1;
              go ()
        in
        go ();
        VString (Buffer.contents buf)
      end
      else begin
        let ident = parse_ident lx in
        match ident with
        | "lambda" ->
            let params = ref [] in
            skip_ws_comments lx;
            if lexer_peek lx <> Some ':' then begin
              let rec loop () =
                let param = parse_ident lx in
                skip_ws_comments lx;
                let default =
                  if lexer_peek lx = Some '='
                     && not (lexer_starts_with lx "==")
                  then begin
                    lx.pos <- lx.pos + 1;
                    Some (parse_expr lx)
                  end
                  else None
                in
                params := !params @ [ (param, default) ];
                skip_ws_comments lx;
                if lexer_peek lx = Some ',' then begin
                  lx.pos <- lx.pos + 1;
                  loop ()
                end
              in
              loop ()
            end;
            expect_char lx ':';
            skip_ws_comments lx;
            let body_start = lx.pos in
            let depth = ref 0 in
            while
              lx.pos < String.length lx.src
              && (!depth > 0
                  || not
                       (List.mem lx.src.[lx.pos]
                          [ ','; ')'; ']'; '}'; '\n'; ';' ]))
            do
              (match lx.src.[lx.pos] with
               | '(' | '[' | '{' -> incr depth
               | ')' | ']' | '}' -> decr depth
               | _ -> ());
              lx.pos <- lx.pos + 1
            done;
            VFunction
              { fn_name = "lambda";
                fn_params = !params;
                fn_body =
                  String.sub lx.src body_start (lx.pos - body_start);
                fn_lambda = true;
                fn_captured = !(lx.env)
              }
        | "True" -> VBool true
        | "False" -> VBool false
        | "None" -> VNone
        | name -> (
            skip_ws_comments lx;
            if lexer_peek lx = Some '(' then begin
              (* builtin calls: len/str/list/tuple/int/bool/range *)
              lx.pos <- lx.pos + 1;
              let args = ref [] in
              let kwargs = ref [] in
              skip_ws_comments lx;
              if lexer_peek lx = Some ')' then lx.pos <- lx.pos + 1
              else begin
                let rec loop () =
                  (* keyword argument: ident = expr (not ==) *)
                  let save = lx.pos and save_line = lx.line in
                  let kwarg =
                    try
                      let ident = parse_ident lx in
                      skip_ws_comments lx;
                      if
                        lexer_peek lx = Some '='
                        && not (lexer_starts_with lx "==")
                      then begin
                        lx.pos <- lx.pos + 1;
                        Some (ident, parse_expr lx)
                      end
                      else begin
                        lx.pos <- save;
                        lx.line <- save_line;
                        None
                      end
                    with Parse_error _ ->
                      lx.pos <- save;
                      lx.line <- save_line;
                      None
                  in
                  (match kwarg with
                   | Some pair -> kwargs := !kwargs @ [ pair ]
                   | None -> args := !args @ [ parse_expr lx ]);
                  skip_ws_comments lx;
                  match lexer_peek lx with
                  | Some ',' ->
                      lx.pos <- lx.pos + 1;
                      skip_ws_comments lx;
                      if lexer_peek lx = Some ')' then
                        lx.pos <- lx.pos + 1
                      else loop ()
                  | Some ')' -> lx.pos <- lx.pos + 1
                  | _ ->
                      raise
                        (Parse_error
                           (Printf.sprintf "expected `,` or `)` at line %d"
                              lx.line))
                in
                loop ()
              end;
              (match List.assoc_opt name !(lx.env) with
               | Some (VFunction fn) ->
                   call_function_kwargs lx fn !args !kwargs
               | _ -> apply_builtin_kwargs lx name !args !kwargs)
            end
            else
              match List.assoc_opt name !(lx.env) with
              | Some value -> value
              | None ->
                  raise
                    (Parse_error
                       (Printf.sprintf
                          "Variable %s not found at line %d" name lx.line)))
      end
  | None -> raise (Parse_error "unexpected end of policy file")

and apply_builtin_kwargs lx name args kwargs =
  (* Keyword corners for standard globals; others reject kwargs. *)
  match (name, args, kwargs) with
  | "sorted", [ VList items ], [ ("reverse", VBool reverse) ] ->
      let sorted =
        List.sort
          (fun a b ->
            match (a, b) with
            | VString x, VString y -> String.compare x y
            | VInt x, VInt y -> compare x y
            | _ -> String.compare (value_to_string a) (value_to_string b))
          items
      in
      VList (if reverse then List.rev sorted else sorted)
  | "enumerate", [ VList items ], [ ("start", VInt start) ] ->
      VList
        (List.mapi (fun i item -> VTuple [ VInt (start + i); item ]) items)
  | _, _, [] -> apply_builtin lx name args
  | _ ->
      raise
        (Parse_error
           (Printf.sprintf "unsupported keyword arguments for `%s` at line %d"
              name lx.line))

and apply_builtin lx name args =
  match (name, args) with
  | "len", [ VString s ] ->
      (* Codepoints, not bytes: count non-continuation bytes. *)
      VInt
        (let count = ref 0 in
         String.iter
           (fun c -> if Char.code c land 0xC0 <> 0x80 then incr count)
           s;
         !count)
  | "len", [ (VList items | VTuple items) ] -> VInt (List.length items)
  | "len", [ VDict pairs ] -> VInt (List.length pairs)
  | "str", [ value ] -> VString (value_to_string value)
  | "repr", [ value ] -> VString (value_repr value)
  | "list", [ VList items ] -> VList items
  | "list", [ VTuple items ] -> VList items
  | "list", [ VString s ] ->
      VList (List.init (String.length s) (fun i -> VString (String.make 1 s.[i])))
  | "tuple", [ VList items ] -> VTuple items
  | "int", [ VInt n ] -> VInt n
  | "int", [ VString s ] -> (
      match int_of_string_opt (String.trim s) with
      | Some n -> VInt n
      | None -> raise (Parse_error (Printf.sprintf "invalid int literal: %s" s)))
  | "bool", [ value ] -> VBool (value_truthy value)
  | "range", [ VInt stop ] ->
      VList (List.init (max 0 stop) (fun i -> VInt i))
  | "range", [ VInt start; VInt stop ] ->
      VList
        (List.init (max 0 (stop - start)) (fun i -> VInt (start + i)))
  | "range", [ VInt start; VInt stop; VInt step ] ->
      if step = 0 then raise (Parse_error "range step cannot be zero")
      else begin
        let rec go acc i =
          if (step > 0 && i < stop) || (step < 0 && i > stop) then
            go (VInt i :: acc) (i + step)
          else List.rev acc
        in
        VList (go [] start)
      end
  | "sorted", [ VList items ] ->
      VList
        (List.sort
           (fun a b ->
             match (a, b) with
             | VString x, VString y -> String.compare x y
             | VInt x, VInt y -> compare x y
             | _ -> String.compare (value_to_string a) (value_to_string b))
           items)
  | "reversed", [ VList items ] -> VList (List.rev items)
  | "reversed", [ VString s ] ->
      VString (String.init (String.length s) (fun i -> s.[String.length s - 1 - i]))
  | "min", [ VList items ] | "max", [ VList items ] ->
      let pick =
        if name = "min" then fun a b -> a <= b else fun a b -> a >= b
      in
      (match items with
       | [] -> raise (Parse_error (name ^ " of empty list"))
       | first :: rest ->
           List.fold_left
             (fun acc item ->
               match (acc, item) with
               | VInt x, VInt y -> if pick x y then acc else item
               | VString x, VString y ->
                   if pick (String.compare x y) 0 then acc else item
               | _ -> acc)
             first rest)
  | "abs", [ VInt n ] -> VInt (abs n)
  | "type", [ value ] -> VString (value_type_name value)
  | "fail", [ VString msg ] -> raise (Parse_error msg)
  | "fail", [] -> raise (Parse_error "fail() called")
  | "print", _ -> VNone
  | "hasattr", [ _; VString _ ] -> VBool false
  | "getattr", [ _; VString _; default ] -> default
  | "zip", [ VList a; VList b ] ->
      let rec go acc = function
        | x :: xs, y :: ys -> go (VTuple [ x; y ] :: acc) (xs, ys)
        | _ -> VList (List.rev acc)
      in
      go [] (a, b)
  | "enumerate", [ VList items ] ->
      VList (List.mapi (fun i item -> VTuple [ VInt i; item ]) items)
  | "all", [ VList items ] -> VBool (List.for_all value_truthy items)
  | "any", [ VList items ] -> VBool (List.exists value_truthy items)
  | "dir", [ _ ] -> VList []
  | _ ->
      raise
        (Parse_error
           (Printf.sprintf "unsupported function `%s` at line %d" name
              lx.line))

and parse_fstring lx =
  lx.pos <- lx.pos + 1 (* f prefix *);
  let quote = lx.src.[lx.pos] in
  lx.pos <- lx.pos + 1;
  let buf = Buffer.create 32 in
  let rec go () =
    match lexer_peek lx with
    | None -> raise (Parse_error "unterminated f-string literal")
    | Some c when c = quote -> lx.pos <- lx.pos + 1
    | Some '{' ->
        lx.pos <- lx.pos + 1;
        if lexer_peek lx = Some '{' then begin
          lx.pos <- lx.pos + 1;
          Buffer.add_char buf '{';
          go ()
        end
        else begin
          let value = parse_expr lx in
          skip_ws_comments lx;
          (* format spec / conversion: accepted, not applied *)
          if lexer_peek lx = Some '!' then begin
            lx.pos <- lx.pos + 1;
            ignore (parse_ident lx)
          end;
          skip_ws_comments lx;
          if lexer_peek lx = Some ':' then begin
            while
              (match lexer_peek lx with
               | Some '}' | None -> false
               | Some _ -> true)
            do
              lx.pos <- lx.pos + 1
            done
          end;
          expect_char lx '}';
          Buffer.add_string buf (value_to_string value);
          go ()
        end
    | Some '}' ->
        lx.pos <- lx.pos + 1;
        if lexer_peek lx = Some '}' then lx.pos <- lx.pos + 1;
        Buffer.add_char buf '}';
        go ()
    | Some '\\' ->
        (* reuse plain-string escape handling via a one-char parse *)
        let save = lx.pos in
        lx.pos <- lx.pos + 1;
        (match lexer_peek lx with
         | Some 'n' -> Buffer.add_char buf '\n'; lx.pos <- lx.pos + 1
         | Some 't' -> Buffer.add_char buf '\t'; lx.pos <- lx.pos + 1
         | Some 'r' -> Buffer.add_char buf '\r'; lx.pos <- lx.pos + 1
         | Some '\\' -> Buffer.add_char buf '\\'; lx.pos <- lx.pos + 1
         | Some c when c = quote ->
             Buffer.add_char buf quote;
             lx.pos <- lx.pos + 1
         | _ ->
             lx.pos <- save + 1;
             Buffer.add_char buf '\\');
        go ()
    | Some c ->
        if c = '\n' then lx.line <- lx.line + 1;
        Buffer.add_char buf c;
        lx.pos <- lx.pos + 1;
        go ()
  in
  go ();
  VString (Buffer.contents buf)

and parse_list_or_comprehension lx =
  lx.pos <- lx.pos + 1 (* [ *);
  skip_ws_comments lx;
  if lexer_peek lx = Some ']' then begin
    lx.pos <- lx.pos + 1;
    VList []
  end
  else begin
    (* Comprehension bodies re-evaluate per element, so capture the
       body source span when a [for] clause follows. *)
    let body_start = lx.pos in
    let first = parse_expr lx in
    if peek_keyword lx "for" then begin
      let body_end = lx.pos in
      let body_src = String.sub lx.src body_start (body_end - body_start) in
      let clauses = parse_comprehension_clauses lx in
      expect_char lx ']';
      let results = ref [] in
      let rec run env = function
        | [] ->
            let sub =
              { src = body_src; pos = 0; line = lx.line; env = ref env }
            in
            results := parse_expr sub :: !results
        | `For (var, iterable) :: rest ->
            let items =
              match eval_in_env lx env iterable with
              | VList items | VTuple items -> items
              | VString s ->
                  List.init (String.length s) (fun i ->
                      VString (String.make 1 s.[i]))
              | other ->
                  raise
                    (Parse_error
                       (Printf.sprintf
                          "value of type %s is not iterable at line %d"
                          (value_type_name other) lx.line))
            in
            List.iter
              (fun item -> run ((var, item) :: env) rest)
              items
        | `If cond :: rest ->
            if value_truthy (eval_in_env lx env cond) then run env rest
      in
      run !(lx.env) clauses;
      VList (List.rev !results)
    end
    else begin
      let items = ref [ first ] in
      let rec loop () =
        skip_ws_comments lx;
        match lexer_peek lx with
        | Some ',' ->
            lx.pos <- lx.pos + 1;
            skip_ws_comments lx;
            if lexer_peek lx = Some ']' then lx.pos <- lx.pos + 1
            else begin
              items := !items @ [ parse_expr lx ];
              loop ()
            end
        | Some ']' -> lx.pos <- lx.pos + 1
        | _ ->
            raise
              (Parse_error
                 (Printf.sprintf "expected `,` or `]` at line %d" lx.line))
      in
      loop ();
      VList !items
    end
  end

(* Clauses captured as source spans, re-evaluated per element. *)
and parse_comprehension_clauses lx =
  let capture_until stops =
    skip_ws_comments lx;
    let start = lx.pos in
    let depth = ref 0 in
    let rec scan () =
      if lx.pos < String.length lx.src then begin
        let save = lx.pos in
        let at_stop =
          !depth = 0
          && (List.exists (fun kw -> peek_keyword lx kw) stops
              || lx.src.[lx.pos] = ']')
        in
        lx.pos <- save;
        if not at_stop then begin
          (match lx.src.[lx.pos] with
           | '[' | '(' | '{' -> incr depth
           | ']' | ')' | '}' -> decr depth
           | '"' | '\'' ->
               let quote = lx.src.[lx.pos] in
               lx.pos <- lx.pos + 1;
               while
                 lx.pos < String.length lx.src && lx.src.[lx.pos] <> quote
               do
                 if lx.src.[lx.pos] = '\\' then lx.pos <- lx.pos + 1;
                 lx.pos <- lx.pos + 1
               done
           | _ -> ());
          lx.pos <- lx.pos + 1;
          scan ()
        end
      end
    in
    scan ();
    String.sub lx.src start (lx.pos - start)
  in
  let rec go acc =
    if eat_keyword lx "for" then begin
      let var = parse_ident lx in
      if not (eat_keyword lx "in") then
        raise
          (Parse_error
             (Printf.sprintf "expected `in` in comprehension at line %d"
                lx.line));
      let iterable = capture_until [ "for"; "if" ] in
      go (`For (var, iterable) :: acc)
    end
    else if eat_keyword lx "if" then begin
      let cond = capture_until [ "for"; "if" ] in
      go (`If cond :: acc)
    end
    else List.rev acc
  in
  go []

and eval_in_env lx env src =
  let sub = { src; pos = 0; line = lx.line; env = ref env } in
  parse_expr sub

let parse_value lx = parse_expr lx


(* parser.rs::parse_pattern_token *)
let parse_pattern_token value =
  match value with
  | VString s -> Ok (Single s)
  | VList items -> (
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | VString s :: rest -> collect (s :: acc) rest
        | other :: _ ->
            Error
              (Invalid_pattern
                 (Printf.sprintf
                    "pattern alternative must be a string (got %s)"
                    (value_type_name other)))
      in
      match collect [] items with
      | Error _ as e -> e
      | Ok [] ->
          Error (Invalid_pattern "pattern alternatives cannot be empty")
      | Ok [ single ] -> Ok (Single single)
      | Ok tokens -> Ok (Alts tokens))
  | other ->
      Error
        (Invalid_pattern
           (Printf.sprintf
              "pattern element must be a string or list of strings (got %s)"
              (value_type_name other)))

let parse_pattern value =
  match value with
  | VList items -> (
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | v :: rest -> (
            match parse_pattern_token v with
            | Ok t -> collect (t :: acc) rest
            | Error _ as e -> e)
      in
      match collect [] items with
      | Ok [] -> Error (Invalid_pattern "pattern cannot be empty")
      | other -> other)
  | other ->
      Error
        (Invalid_pattern
           (Printf.sprintf "pattern must be a list (got %s)"
              (value_type_name other)))

(* shlex::split approximation for string examples. *)
let shlex_split raw =
  let words = ref [] in
  let word = Buffer.create 16 in
  let in_word = ref false in
  let flush () =
    if !in_word then begin
      words := !words @ [ Buffer.contents word ];
      Buffer.clear word;
      in_word := false
    end
  in
  let n = String.length raw in
  let i = ref 0 in
  let ok = ref true in
  while !i < n && !ok do
    let ws_len = unicode_whitespace_prefix_len raw !i in
    if ws_len > 0 then begin
      (* shlex splits on char::is_whitespace, not just ASCII
         space/tab/newline. *)
      flush ();
      i := !i + ws_len
    end
    else
    match raw.[!i] with
    | '\'' ->
        in_word := true;
        incr i;
        while !i < n && raw.[!i] <> '\'' do
          Buffer.add_char word raw.[!i];
          incr i
        done;
        if !i >= n then ok := false else incr i
    | '"' ->
        in_word := true;
        incr i;
        while !i < n && raw.[!i] <> '"' do
          if raw.[!i] = '\\' && !i + 1 < n then incr i;
          Buffer.add_char word raw.[!i];
          incr i
        done;
        if !i >= n then ok := false else incr i
    | '\\' when !i + 1 < n ->
        in_word := true;
        Buffer.add_char word raw.[!i + 1];
        i := !i + 2
    | '\\' ->
        (* Trailing backslash: shlex::split returns None. *)
        ok := false;
        incr i
    | c ->
        in_word := true;
        Buffer.add_char word c;
        incr i
  done;
  flush ();
  if !ok then Some !words else None

let parse_example value =
  match value with
  | VString raw -> (
      match shlex_split raw with
      | None ->
          Error (Invalid_example "example string has invalid shell syntax")
      | Some [] -> Error (Invalid_example "example cannot be an empty string")
      | Some tokens -> Ok tokens)
  | VList items -> (
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | VString s :: rest -> collect (s :: acc) rest
        | other :: _ ->
            Error
              (Invalid_example
                 (Printf.sprintf "example tokens must be strings (got %s)"
                    (value_type_name other)))
      in
      match collect [] items with
      | Ok [] -> Error (Invalid_example "example cannot be an empty list")
      | other -> other)
  | other ->
      Error
        (Invalid_example
           (Printf.sprintf
              "example must be a string or list of strings (got %s)"
              (value_type_name other)))

let parse_examples value =
  match value with
  | VList items ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | v :: rest -> (
            match parse_example v with
            | Ok e -> collect (e :: acc) rest
            | Error _ as e -> e)
      in
      collect [] items
  | other ->
      Error
        (Invalid_example
           (Printf.sprintf "examples must be a list (got %s)"
              (value_type_name other)))

let validate_host_executable_name name =
  if name = "" then
    Error (Invalid_rule "host_executable name cannot be empty")
  else if
    String.contains name '/' || name = "." || name = ".."
    (* Path::components count / file_name: "." has no
       components, ".." has no file_name (parser.rs). *)
  then
    Error
      (Invalid_rule
         (Printf.sprintf
            "host_executable name must be a bare executable name (got %s)"
            name))
  else Ok ()

let parse_network_rule_decision raw =
  match raw with "deny" -> Ok Forbidden | other -> decision_parse other

type pending_validation = {
  rules : prefix_rule list;
  matches : string list list;
  not_matches : string list list;
  location : error_location option;
}

type policy_builder = {
  mutable b_rules : prefix_rule list;
  mutable b_network_rules : network_rule list;
  mutable b_host_executables : (string * string list) list;
  mutable b_pending : pending_validation list;
}

let new_policy_builder () =
  { b_rules = []; b_network_rules = []; b_host_executables = []; b_pending = [] }

let builder_build b =
  { rules = b.b_rules;
    network_rules = b.b_network_rules;
    host_executables_by_name = b.b_host_executables }

let validate_pending_from b start =
  let pending = List.filteri (fun i _ -> i >= start) b.b_pending in
  let rec go = function
    | [] -> Ok ()
    | v :: rest ->
        let policy =
          { rules = v.rules;
            network_rules = [];
            host_executables_by_name = b.b_host_executables }
        in
        let attach err =
          match v.location with
          | Some loc -> rule_error_with_location err loc
          | None -> err
        in
        (match validate_not_match_examples policy v.not_matches with
         | Error e -> Error (attach e)
         | Ok () -> (
             match validate_match_examples policy v.rules v.matches with
             | Error e -> Error (attach e)
             | Ok () -> go rest))
  in
  go pending

let justification_of_value = function
  | None | Some VNone -> Ok None
  | Some (VString raw) ->
      if trim raw = "" then
        Error (Invalid_rule "justification cannot be empty")
      else Ok (Some raw)
  | Some other ->
      Error
        (Invalid_rule
           (Printf.sprintf "justification must be a string (got %s)"
              (value_type_name other)))

let string_arg name = function
  | VString s -> Ok s
  | other ->
      Error
        (Invalid_rule
           (Printf.sprintf "%s must be a string (got %s)" name
              (value_type_name other)))

(* One top-level call: name(args...) with positional/keyword args. *)
let parse_call lx =
  let name = parse_ident lx in
  expect_char lx '(';
  let positional = ref [] in
  let keyword = ref [] in
  skip_ws_comments lx;
  if lexer_peek lx = Some ')' then lx.pos <- lx.pos + 1
  else begin
    let rec loop () =
      skip_ws_comments lx;
      let save = lx.pos in
      let is_keyword =
        try
          let _ident = parse_ident lx in
          skip_ws_comments lx;
          if
            lexer_peek lx = Some '='
            && not (lexer_starts_with lx "==")
          then true
          else begin
            lx.pos <- save;
            false
          end
        with Parse_error _ ->
          lx.pos <- save;
          false
      in
      if is_keyword then begin
        lx.pos <- save;
        let key = parse_ident lx in
        expect_char lx '=';
        keyword := !keyword @ [ (key, parse_value lx) ]
      end
      else positional := !positional @ [ parse_value lx ];
      skip_ws_comments lx;
      match lexer_peek lx with
      | Some ',' ->
          lx.pos <- lx.pos + 1;
          skip_ws_comments lx;
          if lexer_peek lx = Some ')' then lx.pos <- lx.pos + 1 else loop ()
      | Some ')' -> lx.pos <- lx.pos + 1
      | _ ->
          raise
            (Parse_error
               (Printf.sprintf "expected `,` or `)` at line %d" lx.line))
    in
    loop ()
  end;
  (name, !positional, !keyword)

(* Starlark builtin call shape: unknown/duplicate keywords,
   a keyword also given positionally, or extra positional
   arguments are call errors upstream, never silently
   ignored (parser.rs policy_builtins signatures).  Wording
   is the local Invalid_rule shape; the starlark wording is
   registered residual. *)
let validate_builtin_args name params positional keyword =
  let rec check_keywords seen = function
    | [] -> Ok ()
    | (key, _) :: rest ->
        if not (List.mem key params) then
          Error
            (Invalid_rule
               (Printf.sprintf "%s got an unexpected keyword argument `%s`"
                  name key))
        else if List.mem key seen then
          Error
            (Invalid_rule
               (Printf.sprintf "%s got multiple values for argument `%s`"
                  name key))
        else
          let index =
            let rec find i = function
              | [] -> -1
              | param :: _ when param = key -> i
              | _ :: tail -> find (i + 1) tail
            in
            find 0 params
          in
          if index < List.length positional then
            Error
              (Invalid_rule
                 (Printf.sprintf
                    "%s got multiple values for argument `%s`" name key))
          else check_keywords (key :: seen) rest
  in
  if List.length positional > List.length params then
    Error
      (Invalid_rule
         (Printf.sprintf "%s takes at most %d arguments (%d given)" name
            (List.length params) (List.length positional)))
  else check_keywords [] keyword

let arg_value positional keyword index name =
  match List.assoc_opt name keyword with
  | Some _ as v -> v
  | None -> List.nth_opt positional index

let apply_prefix_rule b ~location positional keyword =
  let ( let* ) = Result.bind in
  let* () =
    validate_builtin_args "prefix_rule"
      [ "pattern"; "decision"; "match"; "not_match"; "justification";
        "canonical_matching" ]
      positional keyword
  in
  let* pattern_value =
    match arg_value positional keyword 0 "pattern" with
    | Some v -> Ok v
    | None -> Error (Invalid_pattern "pattern cannot be empty")
  in
  let* decision =
    match arg_value positional keyword 1 "decision" with
    | None | Some VNone -> Ok Allow
    | Some (VString raw) -> decision_parse raw
    | Some other ->
        Error
          (Invalid_decision
             (Printf.sprintf "(got %s)" (value_type_name other)))
  in
  let* justification =
    justification_of_value (arg_value positional keyword 4 "justification")
  in
  let* pattern_tokens = parse_pattern pattern_value in
  let* matches =
    match arg_value positional keyword 2 "match" with
    | None | Some VNone -> Ok []
    | Some v -> parse_examples v
  in
  let* not_matches =
    match arg_value positional keyword 3 "not_match" with
    | None | Some VNone -> Ok []
    | Some v -> parse_examples v
  in
  let* canonical_matching =
    match arg_value positional keyword 5 "canonical_matching" with
    | None | Some VNone -> Ok false
    | Some (VBool v) -> Ok v
    | Some other ->
        Error
          (Invalid_rule
             (Printf.sprintf "canonical_matching must be a bool (got %s)"
                (value_type_name other)))
  in
  match pattern_tokens with
  | [] -> Error (Invalid_pattern "pattern cannot be empty")
  | first_token :: rest ->
      let rules =
        List.map
          (fun head ->
            { pattern =
                { canonical_matching; first = head; rest };
              decision;
              justification })
          (pattern_token_alternatives first_token)
      in
      b.b_pending <-
        b.b_pending @ [ { rules; matches; not_matches; location } ];
      b.b_rules <- b.b_rules @ rules;
      Ok ()

let apply_network_rule b positional keyword =
  let ( let* ) = Result.bind in
  let* () =
    validate_builtin_args "network_rule"
      [ "host"; "protocol"; "decision"; "justification" ] positional keyword
  in
  let* host =
    match arg_value positional keyword 0 "host" with
    | Some v -> string_arg "host" v
    | None -> Error (Invalid_rule "network_rule host cannot be empty")
  in
  let* protocol =
    match arg_value positional keyword 1 "protocol" with
    | Some (VString raw) -> network_rule_protocol_parse raw
    | Some other ->
        Error
          (Invalid_rule
             (Printf.sprintf "protocol must be a string (got %s)"
                (value_type_name other)))
    | None -> Error (Invalid_rule "network_rule protocol is required")
  in
  let* decision =
    match arg_value positional keyword 2 "decision" with
    | Some (VString raw) -> parse_network_rule_decision raw
    | Some other ->
        Error (Invalid_decision (value_type_name other))
    | None -> Error (Invalid_rule "network_rule decision is required")
  in
  let* justification =
    justification_of_value (arg_value positional keyword 3 "justification")
  in
  let* host = normalize_network_rule_host host in
  b.b_network_rules <-
    b.b_network_rules @ [ { host; protocol; decision; justification } ];
  Ok ()

let apply_host_executable b positional keyword =
  let ( let* ) = Result.bind in
  let* () =
    validate_builtin_args "host_executable" [ "name"; "paths" ] positional
      keyword
  in
  let* name =
    match arg_value positional keyword 0 "name" with
    | Some v -> string_arg "name" v
    | None -> Error (Invalid_rule "host_executable name cannot be empty")
  in
  let* () = validate_host_executable_name name in
  let* paths =
    match arg_value positional keyword 1 "paths" with
    | Some (VList items) ->
        let rec collect acc = function
          | [] -> Ok (List.rev acc)
          | VString raw :: rest ->
              if not (Codex_sandbox_policy.is_absolute raw) then
                Error
                  (Invalid_rule
                     (Printf.sprintf
                        "host_executable paths must be absolute (got %s)" raw))
              else
                (* parse_literal_absolute_path absolutizes before
                   the basename check and storage. *)
                let path = absolutize_path raw in
                if
                  executable_path_lookup_key path
                  <> Some (executable_lookup_key name)
                then
                  Error
                    (Invalid_rule
                       (Printf.sprintf
                          "host_executable path `%s` must have basename `%s`"
                          raw name))
                else if List.mem path acc then collect acc rest
                else collect (path :: acc) rest
          | other :: _ ->
              Error
                (Invalid_rule
                   (Printf.sprintf
                      "host_executable paths must be strings (got %s)"
                      (value_type_name other)))
        in
        collect [] items
    | Some other ->
        Error
          (Invalid_rule
             (Printf.sprintf "host_executable paths must be a list (got %s)"
                (value_type_name other)))
    | None ->
        Error (Invalid_rule "host_executable paths is required")
  in
  b.b_host_executables <-
    (executable_lookup_key name, paths)
    :: List.remove_assoc (executable_lookup_key name) b.b_host_executables;
  Ok ()

(* Capture a Starlark suite after the ':' of def/for/if: either a
   single-line suite, or the following indented block (dedented).
   Leaves the lexer at the first dedented line. *)
let capture_suite lx =
  let src = lx.src in
  let n = String.length src in
  let line_end i =
    let rec go j = if j >= n || src.[j] = '\n' then j else go (j + 1) in
    go i
  in
  let indent_of i =
    let rec go j =
      if j < n && (src.[j] = ' ' || src.[j] = '\t') then go (j + 1)
      else j - i
    in
    go i
  in
  (* rest of the header line *)
  let i = ref lx.pos in
  while !i < n && (src.[!i] = ' ' || src.[!i] = '\t' || src.[!i] = '\r') do
    incr i
  done;
  if !i < n && src.[!i] <> '\n' && src.[!i] <> '#' then begin
    let stop = line_end !i in
    let suite = String.sub src !i (stop - !i) in
    lx.pos <- (if stop < n then stop + 1 else stop);
    lx.line <- lx.line + 1;
    suite
  end
  else begin
    (* consume to end of header line, then the indented block *)
    let stop = line_end !i in
    lx.pos <- (if stop < n then stop + 1 else stop);
    lx.line <- lx.line + 1;
    let lines = ref [] in
    let suite_indent = ref None in
    let rec collect () =
      if lx.pos < n then begin
        let start = lx.pos in
        let stop = line_end start in
        let text = String.sub src start (stop - start) in
        let indent = indent_of start in
        let blank =
          (let trimmed = String.trim text in trimmed = "" || trimmed.[0] = '#')
        in
        if blank then begin
          lines := "" :: !lines;
          lx.pos <- (if stop < n then stop + 1 else stop);
          lx.line <- lx.line + 1;
          collect ()
        end
        else
          match !suite_indent with
          | None ->
              suite_indent := Some indent;
              lines :=
                String.sub text indent (String.length text - indent)
                :: !lines;
              lx.pos <- (if stop < n then stop + 1 else stop);
              lx.line <- lx.line + 1;
              collect ()
          | Some base when indent >= base ->
              lines :=
                String.sub text base (String.length text - base)
                :: !lines;
              lx.pos <- (if stop < n then stop + 1 else stop);
              lx.line <- lx.line + 1;
              collect ()
          | Some _ -> ()
      end
    in
    collect ();
    String.concat "\n" (List.rev !lines)
  end

(* PolicyParser::parse: statement executor over one lexer.
   Handles def/for/if/elif/else/return/pass/break/continue/load
   suites in addition to assignments and the three policy
   builtins. *)
let rec exec_statements b ~policy_identifier lx =
    let rec loop () =
      skip_ws_comments lx;
      match lexer_peek lx with
      | None -> Ok ()
      | Some ';' ->
          lx.pos <- lx.pos + 1;
          loop ()
      | Some _ ->
          let line = lx.line in
          (* error_location_from_file_span is one-based; the
             start column is the call's column in its line.
             The end span stays registered shallow (the call
             end is not tracked by this lexer). *)
          let column =
            let rec back j =
              if j <= 0 || lx.src.[j - 1] = '\n' then lx.pos - j + 1
              else back (j - 1)
            in
            back lx.pos
          in
          let location =
            Some
              { path = policy_identifier;
                range =
                  { start = { line; column };
                    end_ = { line; column } } }
          in
          (* Compound statements. *)
          let compound =
            if peek_keyword lx "def" then begin
              ignore (eat_keyword lx "def");
              let name = parse_ident lx in
              expect_char lx '(';
              let params = ref [] in
              skip_ws_comments lx;
              if lexer_peek lx = Some ')' then lx.pos <- lx.pos + 1
              else begin
                let rec ploop () =
                  let param = parse_ident lx in
                  skip_ws_comments lx;
                  let default =
                    if lexer_peek lx = Some '='
                       && not (lexer_starts_with lx "==")
                    then begin
                      lx.pos <- lx.pos + 1;
                      Some (parse_expr lx)
                    end
                    else None
                  in
                  params := !params @ [ (param, default) ];
                  skip_ws_comments lx;
                  match lexer_peek lx with
                  | Some ',' ->
                      lx.pos <- lx.pos + 1;
                      skip_ws_comments lx;
                      if lexer_peek lx = Some ')' then
                        lx.pos <- lx.pos + 1
                      else ploop ()
                  | Some ')' -> lx.pos <- lx.pos + 1
                  | _ ->
                      raise
                        (Parse_error
                           (Printf.sprintf
                              "expected `,` or `)` in def at line %d"
                              lx.line))
                in
                ploop ()
              end;
              expect_char lx ':';
              let body = capture_suite lx in
              let fn =
                { fn_name = name;
                  fn_params = !params;
                  fn_body = body;
                  fn_lambda = false;
                  fn_captured = !(lx.env)
                }
              in
              (* Self-reference for recursion. *)
              let fn =
                { fn with
                  fn_captured = (name, VFunction fn) :: fn.fn_captured
                }
              in
              lx.env :=
                (name, VFunction fn) :: List.remove_assoc name !(lx.env);
              Some (Ok ())
            end
            else if peek_keyword lx "for" then begin
              ignore (eat_keyword lx "for");
              let var = parse_ident lx in
              if not (eat_keyword lx "in") then
                raise
                  (Parse_error
                     (Printf.sprintf "expected `in` in for at line %d"
                        lx.line));
              let iterable = parse_expr lx in
              expect_char lx ':';
              let body = capture_suite lx in
              let items =
                match iterable with
                | VList items | VTuple items -> items
                | VString text ->
                    List.init (String.length text) (fun i ->
                        VString (String.make 1 text.[i]))
                | VDict pairs -> List.map fst pairs
                | other ->
                    raise
                      (Parse_error
                         (Printf.sprintf
                            "value of type %s is not iterable at line %d"
                            (value_type_name other) lx.line))
              in
              let result = ref (Ok ()) in
              (try
                 List.iter
                   (fun item ->
                     if !result = Ok () then begin
                       lx.env :=
                         (var, item) :: List.remove_assoc var !(lx.env);
                       let sub =
                         { src = body; pos = 0; line; env = lx.env }
                       in
                       try
                         result :=
                           exec_statements b ~policy_identifier sub
                       with Continue_loop -> ()
                     end)
                   items
               with Break_loop -> ());
              Some !result
            end
            else if peek_keyword lx "if" then begin
              let rec branches () =
                ignore (eat_keyword lx "if" || eat_keyword lx "elif");
                let cond = parse_expr lx in
                expect_char lx ':';
                let body = capture_suite lx in
                let save = lx.pos and save_line = lx.line in
                if peek_keyword lx "elif" then begin
                  lx.pos <- save;
                  lx.line <- save_line;
                  if value_truthy cond then `Run body
                  else branches ()
                end
                else if peek_keyword lx "else" then begin
                  ignore (eat_keyword lx "else");
                  expect_char lx ':';
                  let else_body = capture_suite lx in
                  if value_truthy cond then `Run body else `Run else_body
                end
                else begin
                  lx.pos <- save;
                  lx.line <- save_line;
                  if value_truthy cond then `Run body else `Skip
                end
              in
              (match branches () with
               | `Skip -> Some (Ok ())
               | `Run body ->
                   let sub = { src = body; pos = 0; line; env = lx.env } in
                   Some (exec_statements b ~policy_identifier sub))
            end
            else if peek_keyword lx "return" then begin
              ignore (eat_keyword lx "return");
              skip_ws_comments lx;
              let value =
                match lexer_peek lx with
                | None | Some ('\n' | ';') -> VNone
                | Some _ -> parse_expr lx
              in
              raise (Return_value value)
            end
            else if peek_keyword lx "pass" then begin
              ignore (eat_keyword lx "pass");
              Some (Ok ())
            end
            else if peek_keyword lx "break" then begin
              ignore (eat_keyword lx "break");
              raise Break_loop
            end
            else if peek_keyword lx "continue" then begin
              ignore (eat_keyword lx "continue");
              raise Continue_loop
            end
            else None
          in
          match compound with
          | Some (Ok ()) -> loop ()
          | Some (Error _ as e) -> e
          | None ->
          (* Starlark assignment / augmented assignment statements:
             NAME = expr | NAME += expr *)
          let assigned =
            let save = lx.pos and save_line = lx.line in
            try
              let var = parse_ident lx in
              skip_ws_comments lx;
              if
                lexer_peek lx = Some '='
                && not (lexer_starts_with lx "==")
              then begin
                lx.pos <- lx.pos + 1;
                let value = parse_value lx in
                lx.env := (var, value) :: List.remove_assoc var !(lx.env);
                true
              end
              else if
                List.exists (lexer_starts_with lx)
                  [ "//="; "<<="; ">>="; "+="; "-="; "*="; "/="; "%=";
                    "|="; "^="; "&=" ]
              then begin
                let aug_op =
                  List.find (lexer_starts_with lx)
                    [ "//="; "<<="; ">>="; "+="; "-="; "*="; "/="; "%=";
                      "|="; "^="; "&=" ]
                in
                lx.pos <- lx.pos + String.length aug_op;
                let rhs = parse_value lx in
                let current =
                  match List.assoc_opt var !(lx.env) with
                  | Some v -> v
                  | None ->
                      raise
                        (Parse_error
                           (Printf.sprintf "Variable %s not found" var))
                in
                let combined =
                  match (aug_op, current, rhs) with
                  | "+=", VList a, VList b -> VList (a @ b)
                  | "+=", VString a, VString b -> VString (a ^ b)
                  | "+=", VInt a, VInt b -> VInt (a + b)
                  | "-=", VInt a, VInt b -> VInt (a - b)
                  | "*=", VInt a, VInt b -> VInt (a * b)
                  | "*=", VString a, VInt n ->
                      if n <= 0 then VString ""
                      else VString (String.concat "" (List.init n (fun _ -> a)))
                  | "*=", VList a, VInt n ->
                      if n <= 0 then VList []
                      else VList (List.concat (List.init n (fun _ -> a)))
                  | ("/=" | "//="), VInt _, VInt 0 ->
                      raise (Parse_error "integer division by zero")
                  | ("/=" | "//="), VInt a, VInt b ->
                      let q = a / b in
                      VInt
                        (if a mod b <> 0 && (a < 0) <> (b < 0) then q - 1
                         else q)
                  | "%=", VInt _, VInt 0 ->
                      raise (Parse_error "integer modulo by zero")
                  | "%=", VInt a, VInt b ->
                      let r = a mod b in
                      VInt (if r <> 0 && (r < 0) <> (b < 0) then r + b else r)
                  | "|=", VInt a, VInt b -> VInt (a lor b)
                  | "^=", VInt a, VInt b -> VInt (a lxor b)
                  | "&=", VInt a, VInt b -> VInt (a land b)
                  | "<<=", VInt a, VInt b ->
                      if b < 0 then raise (Parse_error "negative shift count")
                      else VInt (a lsl b)
                  | ">>=", VInt a, VInt b ->
                      if b < 0 then raise (Parse_error "negative shift count")
                      else VInt (a asr b)
                  | _ ->
                      raise
                        (Parse_error
                           (Printf.sprintf
                              "unsupported operands for %s: %s and %s" aug_op
                              (value_type_name current)
                              (value_type_name rhs)))
                in
                lx.env :=
                  (var, combined) :: List.remove_assoc var !(lx.env);
                true
              end
              else begin
                lx.pos <- save;
                lx.line <- save_line;
                false
              end
            with Parse_error _ ->
              lx.pos <- save;
              lx.line <- save_line;
              false
          in
          if assigned then loop ()
          else
          let name, positional, keyword = parse_call lx in
          let result =
            match name with
            | "prefix_rule" ->
                apply_prefix_rule b ~location positional keyword
            | "network_rule" -> apply_network_rule b positional keyword
            | "host_executable" ->
                apply_host_executable b positional keyword
            | "load" -> (
                (* load("path", "symbol", alias = "symbol"): the
                   loaded file's rules join this builder and the
                   named symbols enter the environment. *)
                match positional with
                | VString path :: symbols ->
                    let full_path =
                      if String.length path > 0 && path.[0] = '/' then
                        path
                      else
                        Filename.concat
                          (Filename.dirname policy_identifier)
                          path
                    in
                    (match
                       (try
                          let ic = open_in_bin full_path in
                          let contents =
                            really_input_string ic
                              (in_channel_length ic)
                          in
                          close_in ic;
                          Ok contents
                        with Sys_error msg -> Error msg)
                     with
                     | Error msg ->
                         Error
                           (Invalid_rule
                              (Printf.sprintf "cannot load %s: %s" path
                                 msg))
                     | Ok contents -> (
                         let sub_lx =
                           { src = contents;
                             pos = 0;
                             line = 1;
                             env = ref []
                           }
                         in
                         match
                           exec_statements b
                             ~policy_identifier:full_path sub_lx
                         with
                         | Error (Rule e) -> Error e
                         | Error (Starlark msg) ->
                             Error (Invalid_rule msg)
                         | Ok () ->
                             let import name alias =
                               match
                                 List.assoc_opt name !(sub_lx.env)
                               with
                               | Some value ->
                                   lx.env :=
                                     (alias, value)
                                     :: List.remove_assoc alias !(lx.env);
                                   Ok ()
                               | None ->
                                   Error
                                     (Invalid_rule
                                        (Printf.sprintf
                                           "load: %s has no symbol %s"
                                           path name))
                             in
                             let rec imports = function
                               | [] -> Ok ()
                               | VString name :: rest -> (
                                   match import name name with
                                   | Ok () -> imports rest
                                   | Error _ as e -> e)
                               | _ :: _ ->
                                   Error
                                     (Invalid_rule
                                        "load symbols must be strings")
                             in
                             (match imports symbols with
                              | Error _ as e -> e
                              | Ok () ->
                                  let rec aliases = function
                                    | [] -> Ok ()
                                    | (alias, VString name) :: rest -> (
                                        match import name alias with
                                        | Ok () -> aliases rest
                                        | Error _ as e -> e)
                                    | _ :: _ ->
                                        Error
                                          (Invalid_rule
                                             "load aliases must be                                               strings")
                                  in
                                  aliases keyword)))
                | _ ->
                    Error
                      (Invalid_rule
                         "load requires a path and symbol names"))
            | other ->
                Error
                  (Invalid_rule
                     (Printf.sprintf "unknown function `%s`" other))
          in
          (match result with
           | Ok () -> loop ()
           | Error e -> Error (Rule e))
    in
    loop ()

let parse_into b ~policy_identifier contents =
  let pending_start = List.length b.b_pending in
  let lx = { src = contents; pos = 0; line = 1; env = ref [] } in
  (* Install the suite executor for def/lambda calls. *)
  exec_suite_ref :=
    (fun src env ->
      let sub = { src; pos = 0; line = 1; env } in
      try
        match exec_statements b ~policy_identifier sub with
        | Ok () -> VNone
        | Error (Starlark msg) -> raise (Parse_error msg)
        | Error (Rule e) ->
            raise (Parse_error (rule_error_to_string e))
      with Return_value value -> value);
  try
    match exec_statements b ~policy_identifier lx with
    | Error _ as e -> e
    | Ok () -> (
        match validate_pending_from b pending_start with
        | Ok () -> Ok ()
        | Error e -> Error (Rule e))
  with
  | Parse_error msg -> Error (Starlark msg)
  | Return_value _ -> Error (Starlark "return outside function")

let parse_policy ~policy_identifier contents =
  let b = new_policy_builder () in
  match parse_into b ~policy_identifier contents with
  | Ok () -> Ok (builder_build b)
  | Error _ as e -> e

(* ---- amend.rs ---- *)

type amend_error =
  | Empty_prefix
  | Invalid_network_rule of string
  | Missing_parent of string
  | Create_policy_dir of { dir : string; source : string }
  | Serialize_prefix of string
  | Serialize_network_rule of string
  | Open_policy_file of { path : string; source : string }
  | Write_policy_file of { path : string; source : string }
  | Lock_policy_file of { path : string; source : string }
  | Seek_policy_file of { path : string; source : string }
  | Read_policy_file of { path : string; source : string }
  | Policy_metadata of { path : string; source : string }

let amend_error_to_string = function
  | Empty_prefix -> "prefix rule requires at least one token"
  | Invalid_network_rule s -> "invalid network rule: " ^ s
  | Missing_parent path -> "policy path has no parent: " ^ path
  | Create_policy_dir { dir; source } ->
      Printf.sprintf "failed to create policy directory %s: %s" dir source
  | Serialize_prefix source ->
      Printf.sprintf "failed to format prefix tokens: %s" source
  | Serialize_network_rule source ->
      Printf.sprintf "failed to serialize network rule field: %s" source
  | Open_policy_file { path; source } ->
      Printf.sprintf "failed to open policy file %s: %s" path source
  | Write_policy_file { path; source } ->
      Printf.sprintf "failed to write to policy file %s: %s" path source
  | Lock_policy_file { path; source } ->
      Printf.sprintf "failed to lock policy file %s: %s" path source
  | Seek_policy_file { path; source } ->
      Printf.sprintf "failed to seek policy file %s: %s" path source
  | Read_policy_file { path; source } ->
      Printf.sprintf "failed to read policy file %s: %s" path source
  | Policy_metadata { path; source } ->
      Printf.sprintf "failed to read metadata for policy file %s: %s" path
        source

(* io::Error Display: "<strerror> (os error <errno>)". *)
let io_error_display error =
  let errno =
    match error with
    | Unix.EPERM -> 1
    | Unix.ENOENT -> 2
    | Unix.EINTR -> 4
    | Unix.EIO -> 5
    | Unix.EBADF -> 9
    | Unix.EAGAIN -> 11
    | Unix.ENOMEM -> 12
    | Unix.EACCES -> 13
    | Unix.EEXIST -> 17
    | Unix.ENODEV -> 19
    | Unix.ENOTDIR -> 20
    | Unix.EISDIR -> 21
    | Unix.EINVAL -> 22
    | Unix.ENOSPC -> 28
    | Unix.EROFS -> 30
    | Unix.ENAMETOOLONG -> 36
    | Unix.ELOOP -> 40
    | _ -> 0
  in
  if errno = 0 then Unix.error_message error
  else Printf.sprintf "%s (os error %d)" (Unix.error_message error) errno

(* serde_json::to_string for one string token. *)
let json_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\x08' -> Buffer.add_string buf "\\b"
      | '\x0c' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let render_allow_prefix_rule prefix =
  let pattern =
    "[" ^ String.concat ", " (List.map json_string prefix) ^ "]"
  in
  Printf.sprintf "prefix_rule(pattern=%s, decision=\"allow\")" pattern

let render_network_rule ~host ~protocol ~decision ~justification =
  let ( let* ) = Result.bind in
  let* host =
    match normalize_network_rule_host host with
    | Ok h -> Ok h
    | Error e -> Error (Invalid_network_rule (rule_error_to_string e))
  in
  let* () =
    match justification with
    | Some raw when trim raw = "" ->
        Error (Invalid_network_rule "justification cannot be empty")
    | _ -> Ok ()
  in
  let* decision_str =
    match decision with
    | Allow -> Ok "allow"
    | Prompt -> Ok "prompt"
    | Prompt_user ->
        Error
          (Invalid_network_rule
             "prompt-user is only supported in managed command rules")
    | Forbidden -> Ok "deny"
  in
  let args =
    [ "host=" ^ json_string host;
      "protocol="
      ^ json_string (network_rule_protocol_to_policy_string protocol);
      "decision=" ^ json_string decision_str ]
    @ (match justification with
       | Some j -> [ "justification=" ^ json_string j ]
       | None -> [])
  in
  Ok (Printf.sprintf "network_rule(%s)" (String.concat ", " args))

(* Path::parent (Rust): "/" and "" have no parent; a bare
   file name's parent is ""; trailing separators are ignored
   and the parent itself carries none. *)
let parent_dir path =
  let n = String.length path in
  let rec strip_end i =
    if i > 1 && path.[i - 1] = '/' then strip_end (i - 1) else i
  in
  let stop = strip_end n in
  if stop = 0 then None
  else if stop = 1 && path.[0] = '/' then None
  else
    let trimmed = String.sub path 0 stop in
    match String.rindex_opt trimmed '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some i ->
        let parent = String.sub trimmed 0 i in
        let rec strip_parent j =
          if j > 1 && parent.[j - 1] = '/' then strip_parent (j - 1)
          else j
        in
        Some (String.sub parent 0 (strip_parent (String.length parent)))

(* read_to_string rejects invalid UTF-8 (io InvalidData). *)
let valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then cont (i + 1) && go (i + 2)
      else if c = 0xE0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xA0
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if c = 0xED then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if c >= 0xE1 && c <= 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xF0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xF4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xF1 && c <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* append_locked_line (amend.rs): open create+read+append,
   advisory lock held across seek/read/check/append; each
   step has its own AmendError variant. *)
let append_locked_line policy_path line =
  let open_result =
    try
      Ok
        (Unix.openfile policy_path
           [ Unix.O_RDWR; Unix.O_CREAT; Unix.O_APPEND ]
           0o666)
    with Unix.Unix_error (error, _, _) ->
      Error
        (Open_policy_file
           { path = policy_path; source = io_error_display error })
  in
  match open_result with
  | Error _ as e -> e
  | Ok fd ->
      let finish result =
        (try Unix.close fd with _ -> ());
        result
      in
      let lock_result =
        try
          Unix.lockf fd Unix.F_LOCK 0;
          Ok ()
        with Unix.Unix_error (error, _, _) ->
          Error
            (Lock_policy_file
               { path = policy_path; source = io_error_display error })
      in
      (match lock_result with
       | Error _ as e -> finish e
       | Ok () -> (
           let seek_result =
             try
               ignore (Unix.lseek fd 0 Unix.SEEK_SET);
               Ok ()
             with Unix.Unix_error (error, _, _) ->
               Error
                 (Seek_policy_file
                    { path = policy_path; source = io_error_display error })
           in
           match seek_result with
           | Error _ as e -> finish e
           | Ok () -> (
               let read_result =
                 try
                   let buf = Buffer.create 1024 in
                   let chunk = Bytes.create 4096 in
                   let rec loop () =
                     let read = Unix.read fd chunk 0 (Bytes.length chunk) in
                     if read > 0 then begin
                       Buffer.add_subbytes buf chunk 0 read;
                       loop ()
                     end
                   in
                   loop ();
                   let contents = Buffer.contents buf in
                   if valid_utf8 contents then Ok contents
                   else
                     Error
                       (Read_policy_file
                          { path = policy_path;
                            source = "stream did not contain valid UTF-8" })
                 with Unix.Unix_error (error, _, _) ->
                   Error
                     (Read_policy_file
                        { path = policy_path;
                          source = io_error_display error })
               in
               match read_result with
               | Error _ as e -> finish e
               | Ok contents ->
                   (* str::lines strips a trailing \r per line. *)
                   let existing_lines =
                     List.map
                       (fun existing ->
                         let len = String.length existing in
                         if len > 0 && existing.[len - 1] = '\r' then
                           String.sub existing 0 (len - 1)
                         else existing)
                       (String.split_on_char '\n' contents)
                   in
                   if List.mem line existing_lines then finish (Ok ())
                   else
                     let payload =
                       (if
                          contents <> ""
                          && contents.[String.length contents - 1] <> '\n'
                        then "\n"
                        else "")
                       ^ line ^ "\n"
                     in
                     let write_result =
                       try
                         let rec write_all offset =
                           if offset < String.length payload then
                             let written =
                               Unix.write_substring fd payload offset
                                 (String.length payload - offset)
                             in
                             write_all (offset + written)
                         in
                         write_all 0;
                         Ok ()
                       with Unix.Unix_error (error, _, _) ->
                         Error
                           (Write_policy_file
                              { path = policy_path;
                                source = io_error_display error })
                     in
                     finish write_result)))

(* append_rule_line (amend.rs): create_dir is single-level;
   AlreadyExists (even a plain file) proceeds to the open,
   a missing grandparent is CreatePolicyDir, never a
   recursive mkdir. *)
let append_rule_line policy_path rule =
  match parent_dir policy_path with
  | None -> Error (Missing_parent policy_path)
  | Some dir -> (
      let create_result =
        try
          Unix.mkdir dir 0o777;
          Ok ()
        with
        | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
        | Unix.Unix_error (error, _, _) ->
            Error
              (Create_policy_dir { dir; source = io_error_display error })
      in
      match create_result with
      | Error _ as e -> e
      | Ok () -> append_locked_line policy_path rule)

let blocking_append_allow_prefix_rule ~policy_path prefix =
  if prefix = [] then Error Empty_prefix
  else append_rule_line policy_path (render_allow_prefix_rule prefix)

let blocking_append_network_rule ~policy_path ~host ~protocol ~decision
    ~justification =
  match render_network_rule ~host ~protocol ~decision ~justification with
  | Error _ as e -> e
  | Ok rule -> append_rule_line policy_path rule
