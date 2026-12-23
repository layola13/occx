(* ECMA-262 pattern engine completion (T2 protocol, round 10).
   JSON Schema draft-07 "pattern" is an unanchored ECMA-262
   regular expression; no upstream schema document uses it
   (round-9 census: 0), so this is completeness of the
   validator surface, transcribed from ECMA-262 RegExp
   semantics. Round 9 (Codex_json_schema_validator_codecs.pattern_matches)
   covered literals, '.', anchors, classes, \d\D\w\W\s\S,
   greedy/lazy quantifiers, (?:...) groups, alternation.
   This module completes: capturing groups with backreferences
   \1..\9 and named groups (?<name>...) / \k<name>, lookahead
   (?=...) (?!...), lookbehind (?<=...) (?<!...), word
   boundaries \b \B, escapes \xHH \uHHHH \u{H...} \cX and
   legacy octal \0..\377 (non-unicode mode), negated class
   escapes inside classes ([\D], [^\D] set semantics),
   unicode property escapes \p{...} / \P{...} for the
   general categories and common binary properties, and the
   i (case-insensitive, simple case folding), m (multiline
   ^/$), s (dotAll) and y (sticky) flags. Matching is over
   Unicode code points (Codex_json_schema_validator_codecs.utf8_decode,
   reused). \w and \b keep the ECMA ASCII definition
   [A-Za-z0-9_] even in unicode mode. Step budget as round 9.
   Honest subset: property tables cover the major general
   categories by range approximation for common scripts;
   unknown property names are a SyntaxError-shaped error,
   matching ECMA. Class set notation (v flag, &&, nested
   classes) is not implemented; upstream uses no pattern.
   Reuse: utf8_decode / re_class_matches from round 9; ococ
   has no ECMA regexp engine (lib/ regex use is opencode
   tool semantics). *)

module Sem = Codex_json_schema_validator_codecs

type flags = {
  fl_ignore_case : bool;
  fl_multiline : bool;
  fl_dot_all : bool;
  fl_unicode : bool;
  fl_sticky : bool;
  fl_global : bool; (* affects lastIndex bookkeeping only *)
}

let no_flags =
  { fl_ignore_case = false; fl_multiline = false; fl_dot_all = false;
    fl_unicode = false; fl_sticky = false; fl_global = false }

let flags_of_string s =
  let f = ref no_flags in
  let seen = ref [] in
  let err = ref None in
  String.iter
    (fun c ->
      if List.mem c !seen then
        err := Some ("Duplicate flag '" ^ String.make 1 c ^ "'")
      else (
        seen := c :: !seen;
        match c with
        | 'i' -> f := { !f with fl_ignore_case = true }
        | 'm' -> f := { !f with fl_multiline = true }
        | 's' -> f := { !f with fl_dot_all = true }
        | 'u' -> f := { !f with fl_unicode = true }
        | 'y' -> f := { !f with fl_sticky = true }
        | 'g' -> f := { !f with fl_global = true }
        | 'd' -> () (* hasIndices: match indices, no match change *)
        | _ -> err := Some ("Invalid flag '" ^ String.make 1 c ^ "'")))
    s;
  match !err with Some e -> Error e | None -> Ok !f

(* Simple case folding (ECMA Canonicalize, non-unicode and
   unicode simple folding agree on these ranges). *)
let fold_cp cp =
  if cp >= 0x41 && cp <= 0x5A then cp + 32
  else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then cp + 32
  else if cp = 0x130 then cp (* dotted capital I folds to itself *)
  else if cp = 0x212A then 0x6B (* Kelvin sign -> k *)
  else if cp = 0x212B then 0xE5 (* Angstrom -> a-ring *)
  else cp

(* Unicode property ranges: general categories (major ranges)
   and binary properties used by schema-style patterns. *)
let property_ranges name =
  match name with
  | "Lu" | "Uppercase_Letter" ->
      Some [ (0x41, 0x5A); (0xC0, 0xDE); (0x100, 0x12E); (0x391, 0x3AB);
             (0x410, 0x42F); (0x531, 0x556); (0x10A0, 0x10C5);
             (0x1F88, 0x1FFC); (0x2100, 0x212F); (0xFF21, 0xFF3A) ]
  | "Ll" | "Lowercase_Letter" ->
      Some [ (0x61, 0x7A); (0xAA, 0xAA); (0xB5, 0xB5); (0xBA, 0xBA);
             (0xDF, 0xFF); (0x101, 0x148); (0x3B1, 0x3CB);
             (0x430, 0x44F); (0x561, 0x586); (0x1F00, 0x1F7D);
             (0xFF41, 0xFF5A) ]
  | "L" | "Letter" | "Alphabetic" | "Alpha" ->
      Some [ (0x41, 0x5A); (0x61, 0x7A); (0xAA, 0xAA); (0xB5, 0xB5);
             (0xBA, 0xBA); (0xC0, 0xFF); (0x100, 0x24F); (0x370, 0x373);
             (0x375, 0x377); (0x37B, 0x37D); (0x37F, 0x37F);
             (0x386, 0x386); (0x388, 0x38A); (0x38C, 0x38C);
             (0x38E, 0x3A1); (0x3A3, 0x3F5); (0x3F7, 0x481);
             (0x48A, 0x52F); (0x531, 0x556); (0x561, 0x587);
             (0x5D0, 0x5EA); (0x621, 0x64A); (0x66E, 0x6D3);
             (0x6FA, 0x6FC); (0x6FF, 0x6FF); (0x710, 0x74A);
             (0x74D, 0x7B1); (0x7C0, 0x7EA); (0x800, 0x815);
             (0x840, 0x858); (0x860, 0x86A); (0x8A0, 0x8B4);
             (0x904, 0x939); (0x93D, 0x93D); (0x950, 0x950);
             (0x958, 0x961); (0x971, 0x980); (0x985, 0x98C);
             (0x4E00, 0x9FFF); (0x3041, 0x3096); (0x30A1, 0x30FA);
             (0xAC00, 0xD7A3); (0xF900, 0xFAFF); (0xFF21, 0xFF3A);
             (0xFF41, 0xFF5A); (0x20000, 0x2FA1F) ]
  | "Nd" | "Decimal_Number" ->
      Some [ (0x30, 0x39); (0x660, 0x669); (0x6F0, 0x6F9);
             (0x7C0, 0x7C9); (0x966, 0x96F); (0x9E6, 0x9EF);
             (0xA66, 0xA6F); (0xAE6, 0xAEF); (0xB66, 0xB6F);
             (0xBE6, 0xBEF); (0xC66, 0xC6F); (0xCE6, 0xCEF);
             (0xD66, 0xD6F); (0xE50, 0xE59); (0xED0, 0xED9);
             (0xF20, 0xF29); (0x1040, 0x1049); (0x1090, 0x1099);
             (0x17E0, 0x17E9); (0x1810, 0x1819); (0x1946, 0x194F);
             (0x19D0, 0x19D9); (0x1A80, 0x1A89); (0x1A90, 0x1A99);
             (0x1B50, 0x1B59); (0x1BB0, 0x1BB9); (0x1C40, 0x1C49);
             (0x1C50, 0x1C59); (0xA620, 0xA629); (0xA8D0, 0xA8D9);
             (0xA900, 0xA909); (0xA9D0, 0xA9D9); (0xA9F0, 0xA9F9);
             (0xAA50, 0xAA59); (0xABF0, 0xABF9); (0xFF10, 0xFF19) ]
  | "N" | "Number" ->
      Some [ (0x30, 0x39); (0xB2, 0xB3); (0xBC, 0xBE); (0x660, 0x669);
             (0x6F0, 0x6F9); (0x966, 0x96F); (0x9E6, 0x9EF);
             (0x16EE, 0x16F0); (0x17E0, 0x17E9); (0x1810, 0x1819);
             (0x2070, 0x2079); (0x2080, 0x2089); (0x2150, 0x2189);
             (0x2460, 0x249B); (0x2474, 0x2487); (0xFF10, 0xFF19) ]
  | "White_Space" | "space" ->
      Some [ (0x09, 0x0D); (0x20, 0x20); (0xA0, 0xA0); (0x1680, 0x1680);
             (0x2000, 0x200A); (0x2028, 0x2029); (0x202F, 0x202F);
             (0x205F, 0x205F); (0x3000, 0x3000); (0xFEFF, 0xFEFF) ]
  | "ASCII" -> Some [ (0x00, 0x7F) ]
  | "ASCII_Hex_Digit" | "Hex_Digit" ->
      Some [ (0x30, 0x39); (0x41, 0x46); (0x61, 0x66);
             (0xFF10, 0xFF19); (0xFF21, 0xFF26); (0xFF41, 0xFF46) ]
  | "P" | "Punctuation" ->
      Some [ (0x21, 0x23); (0x25, 0x2A); (0x2C, 0x2F); (0x3A, 0x3B);
             (0x3F, 0x40); (0x5B, 0x5D); (0x5F, 0x5F); (0x7B, 0x7D);
             (0xA1, 0xA1); (0xAB, 0xAB); (0xB7, 0xB7); (0xBB, 0xBB);
             (0xBF, 0xBF); (0x2010, 0x2027); (0x2030, 0x205E);
             (0x3001, 0x3003); (0x3008, 0x3011); (0x3014, 0x301F);
             (0xFF01, 0xFF03); (0xFF05, 0xFF0A); (0xFF0C, 0xFF0F);
             (0xFF1A, 0xFF1B); (0xFF1F, 0xFF20); (0xFF3B, 0xFF3D);
             (0xFF3F, 0xFF3F); (0xFF5B, 0xFF5D) ]
  | "S" | "Symbol" ->
      Some [ (0x24, 0x24); (0x2B, 0x2B); (0x3C, 0x3E); (0x5E, 0x5E);
             (0x60, 0x60); (0x7C, 0x7C); (0x7E, 0x7E); (0xA2, 0xA9);
             (0xAC, 0xAC); (0xAE, 0xB1); (0xB4, 0xB4); (0xB6, 0xB8);
             (0xD7, 0xD7); (0xF7, 0xF7); (0x2190, 0x2BFF);
             (0x1F000, 0x1FAFF) ]
  | "Z" | "Separator" ->
      Some [ (0x20, 0x20); (0xA0, 0xA0); (0x1680, 0x1680);
             (0x2000, 0x200A); (0x2028, 0x2029); (0x202F, 0x202F);
             (0x205F, 0x205F); (0x3000, 0x3000) ]
  | "M" | "Mark" ->
      Some [ (0x300, 0x36F); (0x483, 0x489); (0x591, 0x5BD);
             (0x610, 0x61A); (0x64B, 0x65F); (0x1AB0, 0x1AFF);
             (0x1DC0, 0x1DFF); (0x20D0, 0x20FF); (0xFE20, 0xFE2F) ]
  | "C" | "Other" ->
      Some [ (0x00, 0x1F); (0x7F, 0x9F); (0xAD, 0xAD);
             (0x600, 0x605); (0x61C, 0x61C); (0x6DD, 0x6DD);
             (0xE000, 0xF8FF); (0xFFF0, 0xFFFF) ]
  | "Uppercase" ->
      Some [ (0x41, 0x5A); (0xC0, 0xDE); (0x100, 0x12E);
             (0x391, 0x3AB); (0x410, 0x42F); (0x2160, 0x216F);
             (0xFF21, 0xFF3A) ]
  | "Lowercase" ->
      Some [ (0x61, 0x7A); (0xAA, 0xAA); (0xB5, 0xB5); (0xBA, 0xBA);
             (0xDF, 0xFF); (0x3B1, 0x3CB); (0x430, 0x44F);
             (0x2170, 0x217F); (0xFF41, 0xFF5A) ]
  | _ -> None

(* \p{General_Category=Lu} / \p{gc=Lu} / \p{sc=...} forms:
   category values resolve through the table; script values
   resolve for the common scripts by block range. *)
let property_of_spec spec =
  let strip_ws s =
    String.concat "" (String.split_on_char ' ' s)
    |> String.split_on_char '_' |> String.concat ""
    |> String.split_on_char '-' |> String.concat ""
  in
  match String.index_opt spec '=' with
  | None -> property_ranges spec
  | Some i ->
      let name = String.sub spec 0 i in
      let value =
        String.sub spec (i + 1) (String.length spec - i - 1)
      in
      (match strip_ws name with
       | "GeneralCategory" | "gc" -> property_ranges value
       | "Script" | "sc" | "ScriptExtensions" | "scx" -> (
           match value with
           | "Latin" | "Latn" ->
               Some [ (0x41, 0x5A); (0x61, 0x7A); (0xAA, 0xAA);
                      (0xBA, 0xBA); (0xC0, 0xFF); (0x100, 0x24F);
                      (0x1E00, 0x1EFF); (0x2C60, 0x2C7F);
                      (0xA720, 0xA7FF); (0xAB30, 0xAB6F);
                      (0xFF21, 0xFF3A); (0xFF41, 0xFF5A) ]
           | "Greek" | "Grek" -> Some [ (0x370, 0x3FF); (0x1F00, 0x1FFF) ]
           | "Cyrillic" | "Cyrl" -> Some [ (0x400, 0x4FF); (0x500, 0x52F) ]
           | "Han" | "Hani" ->
               Some [ (0x4E00, 0x9FFF); (0x3400, 0x4DBF);
                      (0xF900, 0xFAFF); (0x20000, 0x2FA1F) ]
           | "Hiragana" | "Hira" -> Some [ (0x3040, 0x309F) ]
           | "Katakana" | "Kana" -> Some [ (0x30A0, 0x30FF) ]
           | "Hangul" | "Hang" ->
               Some [ (0xAC00, 0xD7AF); (0x1100, 0x11FF);
                      (0x3130, 0x318F) ]
           | "Hebrew" | "Hebr" -> Some [ (0x590, 0x5FF) ]
           | "Arabic" | "Arab" -> Some [ (0x600, 0x6FF); (0x750, 0x77F) ]
           | "Common" | "Zyyy" ->
               Some [ (0x00, 0x40); (0x5B, 0x60); (0x7B, 0xBF);
                      (0x2000, 0x2BFF); (0x3000, 0x303F) ]
           | _ -> None)
       | _ -> None)

type class_pred =
  | Pred_ranges of (int * int) list
  | Pred_kind of Sem.re_class_kind * bool (* kind, negated *)
  | Pred_property of (int * int) list * bool

type node =
  | N_empty
  | N_char of int
  | N_any
  | N_class of bool * class_pred list (* outer negation *)
  | N_anchor_start
  | N_anchor_end
  | N_word_boundary of bool (* true = \b, false = \B *)
  | N_seq of node list
  | N_alt of node list
  | N_repeat of node * int * int option * bool
  | N_capture of int * node (* 1-based group index *)
  | N_backref of int
  | N_lookahead of bool * node (* positive *)
  | N_lookbehind of bool * node

exception Pattern_error of string

let parse ~flags pattern =
  let cps = Sem.utf8_decode pattern in
  let n = Array.length cps in
  let pos = ref 0 in
  let group_count = ref 0 in
  let group_names : (string * int) list ref = ref [] in
  let peek () = if !pos < n then Some cps.(!pos) else None in
  let peek_at k = if !pos + k < n then Some cps.(!pos + k) else None in
  let next () =
    match peek () with
    | Some c -> incr pos; c
    | None -> raise (Pattern_error "unexpected end of pattern")
  in
  let expect c =
    if next () <> c then raise (Pattern_error "unexpected character")
  in
  let is_digit c = c >= 0x30 && c <= 0x39 in
  let hex_val c =
    if is_digit c then c - 0x30
    else if c >= 0x41 && c <= 0x46 then c - 0x41 + 10
    else if c >= 0x61 && c <= 0x66 then c - 0x61 + 10
    else -1
  in
  let read_hex count =
    let v = ref 0 in
    for _ = 1 to count do
      match peek () with
      | Some c when hex_val c >= 0 ->
          v := (!v * 16) + hex_val c; incr pos
      | _ -> raise (Pattern_error "invalid hexadecimal escape")
    done;
    !v
  in
  let class_kind_of = function
    | 0x64 -> Some (Sem.Re_digit, false)
    | 0x44 -> Some (Sem.Re_digit, true)
    | 0x77 -> Some (Sem.Re_word, false)
    | 0x57 -> Some (Sem.Re_word, true)
    | 0x73 -> Some (Sem.Re_space, false)
    | 0x53 -> Some (Sem.Re_space, true)
    | _ -> None
  in
  (* \p{...} body, pos is just after '{' *)
  let read_property negated =
    let start = !pos in
    while match peek () with Some c -> c <> 0x7D | None -> false do
      incr pos
    done;
    if peek () <> Some 0x7D then
      raise (Pattern_error "unterminated unicode property escape");
    let spec =
      String.init (!pos - start) (fun i -> Char.chr cps.(start + i))
    in
    incr pos;
    match property_of_spec spec with
    | Some ranges -> Pred_property (ranges, negated)
    | None ->
        raise (Pattern_error ("Invalid unicode property: " ^ spec))
  in
  (* escape after backslash, outside class: `Node or `Pred *)
  let rec escape_node () =
    match next () with
    | 0x6E -> N_char 0x0A
    | 0x72 -> N_char 0x0D
    | 0x74 -> N_char 0x09
    | 0x66 -> N_char 0x0C
    | 0x76 -> N_char 0x0B
    | 0x62 -> N_word_boundary true
    | 0x42 -> N_word_boundary false
    | 0x78 -> N_char (read_hex 2) (* \xHH *)
    | 0x75 -> (* \uHHHH or \u{H...} *)
        if peek () = Some 0x7B then (
          incr pos;
          let v = ref 0 in
          let digits = ref 0 in
          while
            match peek () with
            | Some c -> hex_val c >= 0
            | None -> false
          do
            v := (!v * 16) + hex_val (next ());
            incr digits
          done;
          expect 0x7D;
          if !digits = 0 || !v > 0x10FFFF then
            raise (Pattern_error "invalid unicode escape");
          N_char !v)
        else N_char (read_hex 4)
    | 0x63 -> (* \cX control letter *)
        let c = next () in
        if (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) then
          N_char (c mod 32)
        else if flags.fl_unicode then
          raise (Pattern_error "invalid control escape")
        else N_seq [ N_char 0x5C; N_char 0x63; N_char c ]
    | 0x70 -> N_class (false, [ read_property_brace false ]) (* \p *)
    | 0x50 -> N_class (false, [ read_property_brace true ]) (* \P *)
    | 0x6B -> (* \k<name> *)
        if peek () = Some 0x3C then (
          incr pos;
          let name = read_group_name () in
          match List.assoc_opt name !group_names with
          | Some idx -> N_backref idx
          | None ->
              raise (Pattern_error ("unknown group name: " ^ name)))
        else if flags.fl_unicode then
          raise (Pattern_error "invalid escape \\k")
        else N_char 0x6B
    | c when c >= 0x31 && c <= 0x39 -> N_backref (c - 0x30)
    | 0x30 ->
        (* \0 not followed by digit is NUL; legacy octal below *)
        (match peek () with
         | Some d when is_digit d && not flags.fl_unicode ->
             N_char (read_octal 0)
         | _ -> N_char 0)
    | c when c >= 0x30 && c <= 0x37 && not flags.fl_unicode ->
        N_char (read_octal (c - 0x30))
    | c -> (
        match class_kind_of c with
        | Some (kind, negated) ->
            N_class (false, [ Pred_kind (kind, negated) ])
        | None ->
            if flags.fl_unicode
               && not
                    (List.mem c
                       [ 0x5E; 0x24; 0x5C; 0x2E; 0x2A; 0x2B; 0x3F;
                         0x28; 0x29; 0x5B; 0x5D; 0x7B; 0x7D; 0x7C;
                         0x2F ])
            then raise (Pattern_error "invalid escape in unicode mode")
            else N_char c)
  and read_property_brace negated =
    expect 0x7B;
    read_property negated
  and read_octal first =
    let v = ref first in
    let count = ref 1 in
    while
      !count < 3
      && (match peek () with
          | Some c -> c >= 0x30 && c <= 0x37
          | None -> false)
    do
      v := (!v * 8) + (next () - 0x30);
      incr count
    done;
    !v
  and read_group_name () =
    let start = !pos in
    while match peek () with Some c -> c <> 0x3E | None -> false do
      incr pos
    done;
    if peek () <> Some 0x3E || !pos = start then
      raise (Pattern_error "invalid group name");
    let name =
      String.init (!pos - start) (fun i -> Char.chr cps.(start + i))
    in
    incr pos;
    name
  and parse_alt () =
    let first = parse_seq () in
    let rec more acc =
      match peek () with
      | Some 0x7C -> incr pos; more (parse_seq () :: acc)
      | _ -> List.rev acc
    in
    match more [ first ] with
    | [ single ] -> single
    | branches -> N_alt branches
  and parse_seq () =
    let rec go acc =
      match peek () with
      | None | Some 0x7C | Some 0x29 -> List.rev acc
      | Some _ -> go (parse_repeat () :: acc)
    in
    match go [] with
    | [] -> N_empty
    | [ single ] -> single
    | xs -> N_seq xs
  and parse_repeat () =
    let atom = parse_atom () in
    let quantified min max =
      let greedy =
        match peek () with
        | Some 0x3F -> incr pos; false
        | _ -> true
      in
      N_repeat (atom, min, max, greedy)
    in
    match peek () with
    | Some 0x2A -> incr pos; quantified 0 None
    | Some 0x2B -> incr pos; quantified 1 None
    | Some 0x3F -> incr pos; quantified 0 (Some 1)
    | Some 0x7B -> (
        let save = !pos in
        incr pos;
        let read_int () =
          let start = !pos in
          while
            match peek () with Some c -> is_digit c | None -> false
          do incr pos done;
          if !pos = start then None
          else
            Some
              (int_of_string
                 (String.init (!pos - start) (fun i ->
                      Char.chr cps.(start + i))))
        in
        match read_int () with
        | None -> pos := save; atom
        | Some min -> (
            match peek () with
            | Some 0x7D -> incr pos; quantified min (Some min)
            | Some 0x2C -> (
                incr pos;
                match peek () with
                | Some 0x7D -> incr pos; quantified min None
                | _ -> (
                    match read_int () with
                    | Some max when peek () = Some 0x7D ->
                        if max < min then
                          raise
                            (Pattern_error
                               "numbers out of order in {} quantifier");
                        incr pos; quantified min (Some max)
                    | _ -> pos := save; atom))
            | _ -> pos := save; atom))
    | _ -> atom
  and parse_atom () =
    match next () with
    | 0x28 -> (* ( *)
        if peek () = Some 0x3F then (
          incr pos;
          match next () with
          | 0x3A ->
              let inner = parse_alt () in
              expect 0x29; inner
          | 0x3D ->
              let inner = parse_alt () in
              expect 0x29; N_lookahead (true, inner)
          | 0x21 ->
              let inner = parse_alt () in
              expect 0x29; N_lookahead (false, inner)
          | 0x3C -> (
              match peek () with
              | Some 0x3D ->
                  incr pos;
                  let inner = parse_alt () in
                  expect 0x29; N_lookbehind (true, inner)
              | Some 0x21 ->
                  incr pos;
                  let inner = parse_alt () in
                  expect 0x29; N_lookbehind (false, inner)
              | _ ->
                  let name = read_group_name () in
                  incr group_count;
                  let idx = !group_count in
                  if List.mem_assoc name !group_names then
                    raise
                      (Pattern_error ("duplicate group name: " ^ name));
                  group_names := (name, idx) :: !group_names;
                  let inner = parse_alt () in
                  expect 0x29; N_capture (idx, inner))
          | _ -> raise (Pattern_error "unsupported group construct"))
        else (
          incr group_count;
          let idx = !group_count in
          let inner = parse_alt () in
          expect 0x29; N_capture (idx, inner))
    | 0x5B -> parse_class ()
    | 0x2E -> N_any
    | 0x5E -> N_anchor_start
    | 0x24 -> N_anchor_end
    | 0x5C -> escape_node ()
    | c -> N_char c
  and parse_class () =
    let negated =
      match peek () with
      | Some 0x5E -> incr pos; true
      | _ -> false
    in
    (* ECMA: [] is the empty class (never matches), [^] matches
       any code point; a ']' first is not a literal here. *)
    let preds = ref [] in
    let read_item () : [ `Cp of int | `Pred of class_pred ] =
      match next () with
      | 0x5C -> (
          match next () with
          | 0x6E -> `Cp 0x0A
          | 0x72 -> `Cp 0x0D
          | 0x74 -> `Cp 0x09
          | 0x66 -> `Cp 0x0C
          | 0x76 -> `Cp 0x0B
          | 0x62 -> `Cp 0x08 (* [\b] is backspace *)
          | 0x78 -> `Cp (read_hex 2)
          | 0x75 ->
              if peek () = Some 0x7B then (
                incr pos;
                let v = ref 0 in
                while
                  match peek () with
                  | Some c -> hex_val c >= 0
                  | None -> false
                do v := (!v * 16) + hex_val (next ()) done;
                expect 0x7D; `Cp !v)
              else `Cp (read_hex 4)
          | 0x70 -> `Pred (read_property_brace false)
          | 0x50 -> `Pred (read_property_brace true)
          | c -> (
              match class_kind_of c with
              | Some (kind, neg) -> `Pred (Pred_kind (kind, neg))
              | None -> `Cp c))
      | c -> `Cp c
    in
    let rec go () =
      match peek () with
      | None -> raise (Pattern_error "unterminated character class")
      | Some 0x5D -> incr pos
      | Some _ -> (
          match read_item () with
          | `Pred p -> preds := p :: !preds; go ()
          | `Cp lo -> (
              match (peek (), peek_at 1) with
              | Some 0x2D, Some c when c <> 0x5D ->
                  incr pos;
                  (match read_item () with
                   | `Cp hi ->
                       if hi < lo then
                         raise
                           (Pattern_error
                              "range out of order in character class");
                       preds := Pred_ranges [ (lo, hi) ] :: !preds
                   | `Pred _ ->
                       raise (Pattern_error "class range endpoint"));
                  go ()
              | _ ->
                  preds := Pred_ranges [ (lo, lo) ] :: !preds;
                  go ()))
    in
    go ();
    N_class (negated, List.rev !preds)
  in
  let node = parse_alt () in
  if !pos <> n then raise (Pattern_error "trailing characters");
  (node, !group_count, List.rev !group_names)

type match_result = {
  mr_start : int; (* code-point index *)
  mr_end : int;
  mr_captures : (int * int) option list; (* per group, 1-based *)
  mr_group_names : (string * int) list;
}

let is_line_terminator cp = List.mem cp [ 0x0A; 0x0D; 0x2028; 0x2029 ]
let is_word cp = Sem.re_class_matches Sem.Re_word cp

let exec_from ~flags ~start pattern subject =
  try
    let node, group_count, group_names = parse ~flags pattern in
    let cps = Sem.utf8_decode subject in
    let len = Array.length cps in
    let steps = ref 0 in
    let captures : (int * int) option array =
      Array.make (group_count + 1) None
    in
    let cp_eq a b =
      a = b || (flags.fl_ignore_case && fold_cp a = fold_cp b)
    in
    let pred_matches pred cp =
      match pred with
      | Pred_ranges ranges ->
          List.exists
            (fun (lo, hi) ->
              (cp >= lo && cp <= hi)
              || (flags.fl_ignore_case
                  && fold_cp cp >= fold_cp lo
                  && fold_cp cp <= fold_cp hi
                  && lo <= 0xFFFF))
            ranges
      | Pred_kind (kind, negated) ->
          Sem.re_class_matches kind cp <> negated
      | Pred_property (ranges, negated) ->
          List.exists (fun (lo, hi) -> cp >= lo && cp <= hi) ranges
          <> negated
    in
    let rec matches node i k =
      incr steps;
      if !steps > 1_000_000 then
        raise (Pattern_error "pattern step budget");
      match node with
      | N_empty -> k i
      | N_char cp -> i < len && cp_eq cps.(i) cp && k (i + 1)
      | N_any ->
          i < len
          && (flags.fl_dot_all || not (is_line_terminator cps.(i)))
          && k (i + 1)
      | N_class (negated, preds) ->
          i < len
          && (List.exists (fun p -> pred_matches p cps.(i)) preds
              <> negated)
          && k (i + 1)
      | N_anchor_start ->
          (i = 0
           || (flags.fl_multiline && i > 0
               && is_line_terminator cps.(i - 1)))
          && k i
      | N_anchor_end ->
          (i = len
           || (flags.fl_multiline && i < len
               && is_line_terminator cps.(i)))
          && k i
      | N_word_boundary positive ->
          let before = i > 0 && is_word cps.(i - 1) in
          let after = i < len && is_word cps.(i) in
          (before <> after) = positive && k i
      | N_seq nodes ->
          let rec go nodes i =
            match nodes with
            | [] -> k i
            | x :: rest -> matches x i (fun i' -> go rest i')
          in
          go nodes i
      | N_alt branches -> List.exists (fun b -> matches b i k) branches
      | N_repeat (inner, min, max, greedy) ->
          let rec rep count i =
            let can_more =
              match max with None -> true | Some m -> count < m
            in
            let try_more () =
              can_more
              && matches inner i (fun i' ->
                     if i' = i then count + 1 >= min && k i
                     else rep (count + 1) i')
            in
            let try_done () = count >= min && k i in
            if greedy then try_more () || try_done ()
            else try_done () || try_more ()
          in
          rep 0 i
      | N_capture (idx, inner) ->
          let saved = captures.(idx) in
          let ok =
            matches inner i (fun i' ->
                captures.(idx) <- Some (i, i');
                if k i' then true
                else (captures.(idx) <- saved; false))
          in
          if not ok then captures.(idx) <- saved;
          ok
      | N_backref idx -> (
          match
            if idx <= group_count then captures.(idx) else None
          with
          | None -> k i (* unmatched group: matches empty *)
          | Some (s, e) ->
              let width = e - s in
              i + width <= len
              && (let rec cmp j =
                    j >= width || (cp_eq cps.(i + j) cps.(s + j)
                                   && cmp (j + 1))
                  in
                  cmp 0)
              && k (i + width))
      | N_lookahead (positive, inner) ->
          let saved = Array.copy captures in
          let hit = matches inner i (fun _ -> true) in
          if hit <> positive then Array.blit saved 0 captures 0
              (Array.length captures);
          hit = positive && k i
      | N_lookbehind (positive, inner) ->
          (* try every start <= i; inner must end exactly at i *)
          let saved = Array.copy captures in
          let rec try_start s =
            s <= i
            && (matches inner s (fun e -> e = i) || try_start (s + 1))
          in
          let hit = try_start 0 in
          if hit <> positive then Array.blit saved 0 captures 0
              (Array.length captures);
          hit = positive && k i
    in
    let attempt start =
      Array.fill captures 0 (Array.length captures) None;
      let end_pos = ref None in
      if matches node start (fun e -> end_pos := Some e; true) then
        match !end_pos with
        | Some e ->
            Some
              { mr_start = start; mr_end = e;
                mr_captures =
                  List.init group_count (fun j -> captures.(j + 1));
                mr_group_names = group_names }
        | None -> None
      else None
    in
    if flags.fl_sticky then Ok (attempt start)
    else
      let rec search s =
        if s > len then None
        else match attempt s with Some _ as hit -> hit
          | None -> search (s + 1)
      in
      Ok (search start)
  with Pattern_error msg -> Error msg

(* JSON Schema pattern: unanchored, no flags. *)
let pattern_matches pattern subject =
  match exec_from ~flags:no_flags ~start:0 pattern subject with
  | Ok (Some _) -> Ok true
  | Ok None -> Ok false
  | Error e -> Error e

let pattern_matches_flags ~flags pattern subject =
  match exec_from ~flags ~start:0 pattern subject with
  | Ok (Some _) -> Ok true
  | Ok None -> Ok false
  | Error e -> Error e
