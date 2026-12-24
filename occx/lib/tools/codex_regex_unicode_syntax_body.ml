(* Regex full-syntax body: the regex crate syntax beyond
   the upstream-used subset transcribed in
   Codex_diff_regex_quote_body (git apply patterns).
   User-supplied patterns reach this syntax through
   hooks/src/engine/matcher.rs (regex 1.12.3),
   core-plugins/src/marketplace_policy.rs host_pattern
   (regex), and config/src/mcp_requirements.rs value
   matchers (regex-lite 0.1.8, full-value wrap
   \A(?:expr)\z).  regex-syntax 0.8.8 is the grammar.

   Covered here: Unicode property classes \p{..}/\P{..}
   and \pL single-letter forms (general categories,
   Alphabetic/Uppercase/Lowercase/White_Space and kin,
   script names, gc=/sc= key forms), POSIX classes
   [:alpha:]..[:xdigit:] incl [:^..:] negation, nested
   character classes with && intersection / -- difference
   / ~~ symmetric difference, scoped flag groups
   (?flags:..) and (?flags) rest-of-group scoping for
   i/m/s/x/U (swap greedy)/u (unicode toggle)/R (CRLF
   line terminators), \b{start}/\b{end}/\b{start-half}/
   \b{end-half}, \A/\z, \xHH/\x{..}/\uFFFF/\u{..}/
   \UFFFFFFFF/\U{..} escapes, duplicate capture names,
   and the rejection surfaces regex-syntax is known for:
   look-around, backreferences (\1, \k<name>), octal,
   possessive/nested repetition, invalid repetition
   bounds, empty/invalid classes, unknown properties
   and flags.  Error wordings follow regex-syntax where
   known ("look-around, including look-ahead and
   look-behind, is not supported" verbatim); remaining
   wordings are registered for byte-verify in the
   effects/regex differential scan, not claimed exact.
   Fix round 9: regex-lite mode is transcribed from
   regex-lite 0.1.8 hir/parse.rs -- bare static error
   messages (its Error Display is the message alone, no
   span rendering), ASCII Perl classes / word boundaries
   / case folding, no \p classes, no class set
   operations or nested classes, flags i/m/s/R/U/x with
   'u' accepted as a no-op for regex-crate compatibility.

   Unicode range tables below are the major-block
   transcription; exact table byte-identity against
   regex-syntax's generated tables is registered, same
   status as the nucleo/unicode tables in
   Codex_unicode_nucleo_ansi_body.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_unicode_nucleo_ansi_body decode/encode_utf8 +
   fold_codepoint_wide, Codex_diff_regex_quote_body
   git_apply_patterns as the admitted-pattern inventory.
   ococ has no regex engine to carry. *)

module Uni = Codex_unicode_nucleo_ansi_body
module Diff = Codex_diff_regex_quote_body

(* ============================================================ *)
(* 1. Flags                                                     *)
(* ============================================================ *)

type regex_flags = {
  flag_i : bool; (* case-insensitive *)
  flag_m : bool; (* multi-line ^/$ *)
  flag_s : bool; (* . matches \n *)
  flag_x : bool; (* verbose: ignore whitespace, # comments *)
  flag_swap_greed : bool; (* U *)
  flag_unicode : bool; (* u, on by default *)
  flag_crlf : bool; (* R *)
}

let regex_flags_default =
  {
    flag_i = false;
    flag_m = false;
    flag_s = false;
    flag_x = false;
    flag_swap_greed = false;
    flag_unicode = true;
    flag_crlf = false;
  }

let apply_flag flags negated = function
  | 'i' -> Some { flags with flag_i = not negated }
  | 'm' -> Some { flags with flag_m = not negated }
  | 's' -> Some { flags with flag_s = not negated }
  | 'x' -> Some { flags with flag_x = not negated }
  | 'U' -> Some { flags with flag_swap_greed = not negated }
  | 'u' -> Some { flags with flag_unicode = not negated }
  | 'R' -> Some { flags with flag_crlf = not negated }
  | _ -> None

module Property = Codex_unicode_property_ranges_body

include Property

(* ============================================================ *)
(* 2. AST + parser (regex-syntax grammar)                       *)
(* ============================================================ *)

type anchor_kind =
  | Anchor_start_text (* \A *)
  | Anchor_end_text (* \z *)
  | Anchor_start_line of bool * bool (* ^ : multi, crlf *)
  | Anchor_end_line of bool * bool (* $ *)
  | Anchor_word_boundary of bool * bool (* \b/\B : want, unicode *)
  | Anchor_word_start of bool (* \b{start} : unicode *)
  | Anchor_word_end of bool
  | Anchor_word_start_half of bool
  | Anchor_word_end_half of bool

type regex_ast =
  | Ast_empty
  | Ast_char of int * bool (* codepoint, case-insensitive *)
  | Ast_any of bool * bool (* dotall, crlf *)
  | Ast_class of range_set * bool (* ranges, case-insensitive *)
  | Ast_concat of regex_ast list
  | Ast_alt of regex_ast list
  | Ast_repeat of regex_ast * int * int option * bool
  | Ast_group of int option * string option * regex_ast
  | Ast_anchor of anchor_kind

type regex_compiled = {
  pattern : string;
  ast : regex_ast;
  group_names : (int * string) list;
  group_count : int;
  lite : bool;
}

(* regex-syntax Error Display: message plus one or more
   spans (codepoint offsets into the pattern), rendered
   by [format_syntax_error] below exactly as upstream:
     regex parse error:
         <pattern>
         <caret line>
     error: <message>
   Pass5 oracle-verified via hooks matcher warnings. *)
exception Regex_syntax_error of string * (int * int) list

exception Flag_scope of regex_flags

let syntax_error message = raise (Regex_syntax_error (message, []))

let syntax_error_at start len message =
  raise (Regex_syntax_error (message, [ (start, len) ]))

let format_syntax_error pattern message spans =
  let cps = Uni.decode_utf8 pattern in
  let caret_line =
    let width =
      List.fold_left (fun acc (start, len) -> max acc (start + len)) 0 spans
    in
    let buf = Bytes.make (max width 1) ' ' in
    List.iter
      (fun (start, len) ->
        for i = start to start + max len 1 - 1 do
          if i < Bytes.length buf then Bytes.set buf i '^'
        done)
      spans;
    Bytes.to_string buf
  in
  ignore cps;
  Printf.sprintf "regex parse error:\n    %s\n    %s\nerror: %s"
    pattern caret_line message

let lookaround_error =
  "look-around, including look-ahead and look-behind, is not \
   supported"

let backreference_error =
  "backreferences are not supported"

(* Parser over pattern codepoints.  [lite] models
   regex-lite: no Unicode property classes, no U/R flags. *)
let parse_pattern ~lite pattern =
  let cps = Array.of_list (Uni.decode_utf8 pattern) in
  let len = Array.length cps in
  let pos = ref 0 in
  let group_count = ref 0 in
  let group_names = ref [] (* (index, name, name_start) *) in
  (* regex-lite errors are bare static messages; map the
     regex-syntax wording at each raise site to the
     regex-lite ERR_* constant for that branch. *)
  let lite_message_of message =
    match message with
    | "look-around, including look-ahead and look-behind, is not supported" ->
        "look-around is not supported"
    | "incomplete escape sequence, reached end of pattern prematurely" ->
        "saw start of escape sequence, but saw end of pattern before it finished"
    | "unclosed character class" -> "found unclosed character class"
    | "invalid character class range, the start must be <= the end" ->
        "invalid range in character class"
    | "invalid range boundary, must be a literal" ->
        "character class ranges must start and end with a single character"
    | "invalid escape sequence found in character class" ->
        "invalid escape sequence in character class"
    | "repetition operator missing expression" ->
        "uncounted repetition operator must be applied to a sub-expression"
    | "unclosed group" -> "found open group without closing ')'"
    | "unopened group" -> "found closing ')' without matching '('"
    | "empty capture group name" ->
        "empty capture group names are not allowed"
    | "invalid capture group character" -> "invalid group name"
    | "unclosed capture group name" ->
        "expected end of capture group name, but got end of pattern"
    | "duplicate flag" -> "duplicate inline flag is not allowed"
    | "flag negation operator repeated" ->
        "inline flag negation cannot be repeated"
    | "unrecognized flag" | "unrecognized flag or group syntax" ->
        "unrecognized inline flag"
    | "expected flag but got end of regex" ->
        "expected ':' or ')' to end inline flags, but got end of pattern"
    | "repetition quantifier expects a valid decimal" ->
        "expected decimal number, but found no digits"
    | "unclosed counted repetition" ->
        "found unclosed counted repetition operator"
    | "invalid repetition count range, the start must be <= the end" ->
        "found counted repetition with a min bigger than its max"
    | "hexadecimal literal empty" ->
        "expected hexadecimal number in braces, but got no digits"
    | "hexadecimal literal is not a Unicode scalar value"
    | "hexadecimal literal is too large" ->
        "got invalid hexadecimal number in braces"
    | "invalid hexadecimal digit" ->
        "expected fixed length hexadecimal number, but got non-hex digit"
    | "unclosed hexadecimal literal" ->
        "expected hexadecimal number, but saw end of pattern before closing brace"
    | _ ->
        if
          String.length message > 27
          && String.sub message 0 27 = "unrecognized word boundary:"
        then "special word boundary assertion is unrecognized"
        else message
  in
  let syntax_error message =
    if lite then
      raise (Regex_syntax_error (lite_message_of message, []))
    else syntax_error message
  in
  let syntax_error_at start len message =
    if lite then
      raise (Regex_syntax_error (lite_message_of message, []))
    else syntax_error_at start len message
  in
  let lite_error message =
    raise (Regex_syntax_error (message, []))
  in
  let peek () = if !pos < len then Some cps.(!pos) else None in
  let peek_at offset =
    if !pos + offset < len then Some cps.(!pos + offset)
    else None
  in
  let advance () =
    let cp = cps.(!pos) in
    incr pos;
    cp
  in
  let eat cp =
    match peek () with
    | Some c when c = cp ->
        incr pos;
        true
    | _ -> false
  in
  let expect cp message =
    if not (eat cp) then syntax_error message
  in
  let is_ascii_alpha cp =
    cp >= 0x41 && cp <= 0x5A || cp >= 0x61 && cp <= 0x7A
  in
  let is_ascii_digit cp = cp >= 0x30 && cp <= 0x39 in
  let hex_value cp =
    if is_ascii_digit cp then cp - 0x30
    else if cp >= 0x41 && cp <= 0x46 then cp - 0x41 + 10
    else if cp >= 0x61 && cp <= 0x66 then cp - 0x61 + 10
    else -1
  in
  (* Skip verbose-mode whitespace and # comments. *)
  let skip_verbose flags =
    if flags.flag_x then begin
      let rec go () =
        match peek () with
        | Some (0x20 | 0x09 | 0x0A | 0x0D | 0x0B | 0x0C) ->
            incr pos;
            go ()
        | Some 0x23 ->
            while
              match peek () with
              | Some 0x0A | None -> false
              | Some _ -> true
            do
              incr pos
            done;
            go ()
        | _ -> ()
      in
      go ()
    end
  in
  let read_braced_name () =
    (* pos after '{' *)
    let start = !pos in
    while
      match peek () with
      | Some 0x7D | None -> false
      | Some _ -> true
    do
      incr pos
    done;
    if peek () <> Some 0x7D then
      if lite then
        lite_error
          "special word boundary assertion is unclosed or has an invalid character"
      else
        syntax_error_at !pos 1
          "incomplete escape sequence, reached end of pattern \
           prematurely";
    let name =
      Uni.encode_utf8
        (Array.to_list (Array.sub cps start (!pos - start)))
    in
    incr pos;
    name
  in
  let property_class esc_start negated =
    if lite then
      lite_error "Unicode character classes are not supported";
    let name =
      match peek () with
      | Some 0x7B ->
          incr pos;
          read_braced_name ()
      | Some cp when is_ascii_alpha cp ->
          incr pos;
          Uni.encode_utf8 [ cp ]
      | _ -> syntax_error "missing Unicode property name"
    in
    match property_ranges name with
    | Some ranges ->
        if negated then range_complement ranges else ranges
    | None ->
        syntax_error_at esc_start (!pos - esc_start)
          (if String.contains name '=' || String.contains name ':'
           then "Unicode property value not found"
           else "Unicode property not found")
  in
  let read_hex_escape ~braced ~digits =
    if braced then begin
      expect 0x7B "missing { in hex escape";
      let value = ref 0 in
      let count = ref 0 in
      while
        match peek () with
        | Some cp when hex_value cp >= 0 -> true
        | _ -> false
      do
        value := (!value * 16) + hex_value (advance ());
        incr count;
        if !value > 0x7FFFFFFF then
          syntax_error "hexadecimal literal is too large"
      done;
      if !count = 0 then
        syntax_error_at (!pos - 1) 2 "hexadecimal literal empty";
      if !value > max_codepoint || (!value >= 0xD800 && !value <= 0xDFFF)
      then
        syntax_error_at (!pos - !count) !count
          "hexadecimal literal is not a Unicode scalar value";
      expect 0x7D "unclosed hexadecimal literal";
      !value
    end
    else begin
      let value = ref 0 in
      for _ = 1 to digits do
        match peek () with
        | Some cp when hex_value cp >= 0 ->
            value := (!value * 16) + hex_value (advance ())
        | None ->
            if lite then
              lite_error
                "expected fixed length hexadecimal number, but saw end of pattern first"
            else
              syntax_error_at !pos 1
                "incomplete escape sequence, reached end of pattern \
                 prematurely"
        | Some _ ->
            syntax_error_at !pos 1 "invalid hexadecimal digit"
      done;
      if !value > max_codepoint then
        syntax_error "hexadecimal literal is too large";
      !value
    end
  in
  (* Escape outside a class: returns an AST node. *)
  let rec parse_escape flags =
    (* pos after backslash *)
    let esc_start = !pos - 1 in
    match peek () with
    | None ->
        syntax_error_at esc_start 1
          "incomplete escape sequence, reached end of pattern \
           prematurely"
    | Some cp ->
        incr pos;
        (match cp with
         | 0x64 -> (* d *)
             Ast_class
               (perl_digit_ranges ~unicode:flags.flag_unicode,
                false)
         | 0x44 ->
             Ast_class
               ( range_complement
                   (perl_digit_ranges ~unicode:flags.flag_unicode),
                 false )
         | 0x73 ->
             Ast_class
               (perl_space_ranges ~unicode:flags.flag_unicode,
                false)
         | 0x53 ->
             Ast_class
               ( range_complement
                   (perl_space_ranges ~unicode:flags.flag_unicode),
                 false )
         | 0x77 ->
             Ast_class
               (perl_word_ranges ~unicode:flags.flag_unicode,
                false)
         | 0x57 ->
             Ast_class
               ( range_complement
                   (perl_word_ranges ~unicode:flags.flag_unicode),
                 false )
         | 0x70 -> Ast_class (property_class esc_start false, false)
         | 0x50 -> Ast_class (property_class esc_start true, false)
         | 0x62 -> (
             (* word boundary or braced boundary variants *)
             match peek () with
             | Some 0x7B ->
                 incr pos;
                 let name = read_braced_name () in
                 (match name with
                  | "start" ->
                      Ast_anchor
                        (Anchor_word_start flags.flag_unicode)
                  | "end" ->
                      Ast_anchor
                        (Anchor_word_end flags.flag_unicode)
                  | "start-half" ->
                      Ast_anchor
                        (Anchor_word_start_half flags.flag_unicode)
                  | "end-half" ->
                      Ast_anchor
                        (Anchor_word_end_half flags.flag_unicode)
                  | _ ->
                      syntax_error
                        (Printf.sprintf
                           "unrecognized word boundary: %s" name))
             | _ ->
                 Ast_anchor
                   (Anchor_word_boundary
                      (true, flags.flag_unicode)))
         | 0x42 ->
             Ast_anchor
               (Anchor_word_boundary (false, flags.flag_unicode))
         | 0x41 -> Ast_anchor Anchor_start_text
         | 0x7A -> Ast_anchor Anchor_end_text
         | 0x6E -> Ast_char (0x0A, flags.flag_i)
         | 0x72 -> Ast_char (0x0D, flags.flag_i)
         | 0x74 -> Ast_char (0x09, flags.flag_i)
         | 0x66 -> Ast_char (0x0C, flags.flag_i)
         | 0x76 -> Ast_char (0x0B, flags.flag_i)
         | 0x61 -> Ast_char (0x07, flags.flag_i)
         | 0x30 -> Ast_char (0, flags.flag_i)
         | 0x31 | 0x32 | 0x33 | 0x34 | 0x35 | 0x36 | 0x37
         | 0x38 | 0x39 ->
             syntax_error_at esc_start 2 backreference_error
         | 0x6B ->
             (* \k<name>: regex-syntax reports the escape
                itself as unrecognized (oracle-verified) *)
             syntax_error_at esc_start 2
               "unrecognized escape sequence"
         | 0x78 ->
             let value =
               match peek () with
               | Some 0x7B -> read_hex_escape ~braced:true ~digits:0
               | _ -> read_hex_escape ~braced:false ~digits:2
             in
             Ast_char (value, flags.flag_i)
         | 0x75 ->
             let value =
               match peek () with
               | Some 0x7B -> read_hex_escape ~braced:true ~digits:0
               | _ -> read_hex_escape ~braced:false ~digits:4
             in
             Ast_char (value, flags.flag_i)
         | 0x55 ->
             let value =
               match peek () with
               | Some 0x7B -> read_hex_escape ~braced:true ~digits:0
               | _ -> read_hex_escape ~braced:false ~digits:8
             in
             Ast_char (value, flags.flag_i)
         | _ when is_ascii_alpha cp ->
             syntax_error_at esc_start 2 "unrecognized escape sequence"
         | _ -> Ast_char (cp, flags.flag_i))
  and parse_class flags =
    (* pos after '[' *)
    let class_start = !pos - 1 in
    let negated = eat 0x5E in
    (* A ']' immediately after '[' or '[^' is a literal in
       some engines; regex-syntax treats [] as unclosed and
       []a] as class containing ] -- first ] is literal. *)
    let first = ref true in
    let rec parse_items acc =
      match peek () with
      | None ->
          (* span: '[' (+ '^') when nothing else consumed,
             else '[' alone (oracle: [] ^^, [^] ^^^, [a- ^) *)
          let span_len =
            let rec only_brackets i =
              i >= !pos
              || (List.mem cps.(i) [ 0x5B; 0x5E; 0x5D ]
                  && only_brackets (i + 1))
            in
            if only_brackets class_start then !pos - class_start
            else 1
          in
          if lite then
            lite_error
              (let consumed =
                 Array.to_list
                   (Array.sub cps class_start (!pos - class_start))
               in
               match consumed with
               | [ 0x5B ] -> "found unclosed character class"
               | [ 0x5B; 0x5E ] | [ 0x5B; 0x5E; 0x5D ] ->
                   "negated character class has no closing bracket"
               | [ 0x5B; 0x5D ] ->
                   "character class begins with literal ']' but has no closing bracket"
               | _ ->
                   if cps.(!pos - 1) = 0x2D then
                     "non-empty character class has no closing bracket after dash"
                   else
                     "non-empty character class has no closing bracket")
          else
            syntax_error_at class_start span_len
              "unclosed character class"
      | Some 0x5D when not !first ->
          incr pos;
          acc
      | Some 0x26 when peek_at 1 = Some 0x26 && not !first ->
          if lite then
            lite_error "character class intersection is not supported";
          (* && intersection with the following class/set *)
          incr pos;
          incr pos;
          (match parse_class_operand flags with
           | Some rhs -> parse_items (range_intersect acc rhs)
           | None -> parse_items acc)
      | Some 0x2D when peek_at 1 = Some 0x2D && not !first ->
          if lite then
            lite_error "character class difference is not supported";
          incr pos;
          incr pos;
          (match parse_class_operand flags with
           | Some rhs -> parse_items (range_difference acc rhs)
           | None -> parse_items acc)
      | Some 0x7E when peek_at 1 = Some 0x7E && not !first ->
          if lite then
            lite_error
              "character class symmetric difference is not supported";
          incr pos;
          incr pos;
          (match parse_class_operand flags with
           | Some rhs ->
               parse_items (range_symmetric_difference acc rhs)
           | None -> parse_items acc)
      | Some _ ->
          first := false;
          let item_start = !pos in
          let item = parse_class_item flags in
          (match item with
           | `Ranges ranges -> (
               match (peek (), peek_at 1) with
               | Some 0x2D, Some 0x2D ->
                   parse_items (range_union acc ranges)
               | Some 0x2D, Some next when next <> 0x5D ->
                   syntax_error_at item_start (!pos - item_start)
                     "invalid range boundary, must be a literal"
               | _ -> parse_items (range_union acc ranges))
           | `Char lo -> (
               (* possible range lo-hi, '-' not before ']';
                  '--' is the set-difference operator *)
               match (peek (), peek_at 1) with
               | Some 0x2D, Some 0x2D ->
                   parse_items (range_union acc [ (lo, lo) ])
               | Some 0x2D, Some next when next <> 0x5D ->
                   incr pos;
                   let hi_start = !pos in
                   (match parse_class_item flags with
                    | `Char hi ->
                        if hi < lo then
                          syntax_error_at item_start
                            (!pos - item_start)
                            "invalid character class range, the \
                             start must be <= the end";
                        parse_items
                          (range_union acc [ (lo, hi) ])
                    | `Ranges _ ->
                        syntax_error_at hi_start (!pos - hi_start)
                          "invalid range boundary, must be a literal")
               | _ -> parse_items (range_union acc [ (lo, lo) ])))
    and parse_class_operand flags =
      skip_verbose flags;
      match peek () with
      | Some 0x5D | None -> None
      | Some _ -> (
          match parse_class_item flags with
          | `Ranges ranges -> Some ranges
          | `Char cp -> Some [ (cp, cp) ])
    and parse_class_item flags =
      match peek () with
      | Some 0x5B when peek_at 1 = Some 0x3A -> (
          (* [:posix:] or [:^posix:] *)
          let save = !pos in
          incr pos;
          incr pos;
          let posix_negated = eat 0x5E in
          let start = !pos in
          while
            match peek () with
            | Some cp when is_ascii_alpha cp -> true
            | _ -> false
          do
            incr pos
          done;
          let name =
            Uni.encode_utf8
              (Array.to_list (Array.sub cps start (!pos - start)))
          in
          if peek () = Some 0x3A && peek_at 1 = Some 0x5D then begin
            incr pos;
            incr pos;
            match
              posix_class_ranges ~unicode:flags.flag_unicode name
            with
            | Some ranges ->
                `Ranges
                  (if posix_negated then range_complement ranges
                   else ranges)
            | None ->
                if lite then
                  lite_error "unrecognized POSIX character class";
                (* not a POSIX class: regex-syntax parses it
                   as a nested class of literal chars
                   (oracle: [[:foo:]] is valid) *)
                pos := save + 1;
                `Char 0x5B
          end
          else begin
            pos := save + 1;
            `Char 0x5B
          end)
      | Some 0x5B ->
          if lite then
            lite_error "nested character classes are not supported";
          (* nested class *)
          incr pos;
          `Ranges (parse_class flags)
      | Some 0x5C -> (
          incr pos;
          let esc_start = !pos - 1 in
          match parse_escape flags with
          | Ast_class (ranges, _) -> `Ranges ranges
          | Ast_char (cp, _) -> `Char cp
          | _ ->
              syntax_error_at esc_start (!pos - esc_start)
                "invalid escape sequence found in character class")
      | Some cp ->
          incr pos;
          `Char cp
      | None -> syntax_error "unclosed character class"
    in
    let ranges = parse_items [] in
    let ranges =
      if flags.flag_i then
        if flags.flag_unicode then expand_case_fold ranges
        else
          (* ASCII-only case folding (regex-lite, (?-u)) *)
          let ascii_fold lo hi =
            let part a b =
              let l = max lo a and h = min hi b in
              if l <= h then [ (l, h) ] else []
            in
            part 0x61 0x7A
            |> List.map (fun (l, h) -> (l - 32, h - 32))
            |> List.append
                 (part 0x41 0x5A
                  |> List.map (fun (l, h) -> (l + 32, h + 32)))
          in
          normalize_ranges
            (ranges
            @ List.concat_map (fun (lo, hi) -> ascii_fold lo hi) ranges)
      else ranges
    in
    if negated then range_complement ranges else ranges
  and parse_atom flags =
    skip_verbose flags;
    match peek () with
    | None -> syntax_error "unexpected end of pattern"
    | Some 0x28 -> parse_group flags
    | Some 0x5B ->
        incr pos;
        Ast_class (parse_class flags, flags.flag_i)
    | Some 0x2E ->
        incr pos;
        Ast_any (flags.flag_s, flags.flag_crlf)
    | Some 0x5E ->
        incr pos;
        Ast_anchor
          (Anchor_start_line (flags.flag_m, flags.flag_crlf))
    | Some 0x24 ->
        incr pos;
        Ast_anchor
          (Anchor_end_line (flags.flag_m, flags.flag_crlf))
    | Some 0x5C ->
        incr pos;
        parse_escape flags
    | Some (0x2A | 0x2B | 0x3F | 0x7B) ->
        syntax_error_at !pos 1
          "repetition operator missing expression"
    | Some cp ->
        incr pos;
        Ast_char (cp, flags.flag_i)
  and parse_group flags =
    (* pos at '(' *)
    let group_start = !pos in
    incr pos;
    let finish index name inner_flags =
      let inner = parse_alt inner_flags in
      if not (eat 0x29) then
        syntax_error_at group_start 1 "unclosed group";
      Ast_group (index, name, inner)
    in
    match peek () with
    | Some 0x3F -> (
        incr pos;
        match peek () with
        | Some 0x3A ->
            incr pos;
            finish None None flags
        | Some (0x3D | 0x21) ->
            syntax_error_at group_start 3 lookaround_error
        | Some 0x3C -> (
            incr pos;
            match peek () with
            | Some (0x3D | 0x21) ->
                syntax_error_at group_start 4 lookaround_error
            | _ ->
                let name, name_start = read_group_name () in
                incr group_count;
                (match
                   List.find_opt
                     (fun (_, n, _) -> n = name)
                     !group_names
                 with
                 | Some (_, _, prev_start) ->
                     raise
                       (Regex_syntax_error
                          ( "duplicate capture group name",
                            [
                              (prev_start, String.length name);
                              (name_start, String.length name);
                            ] ))
                 | None -> ());
                group_names :=
                  (!group_count, name, name_start) :: !group_names;
                finish (Some !group_count) (Some name) flags)
        | Some 0x50 -> (
            (* (?P<name>..) *)
            incr pos;
            match peek () with
            | Some 0x3C ->
                incr pos;
                let name, name_start = read_group_name () in
                incr group_count;
                (match
                   List.find_opt
                     (fun (_, n, _) -> n = name)
                     !group_names
                 with
                 | Some (_, _, prev_start) ->
                     raise
                       (Regex_syntax_error
                          ( "duplicate capture group name",
                            [
                              (prev_start, String.length name);
                              (name_start, String.length name);
                            ] ))
                 | None -> ());
                group_names :=
                  (!group_count, name, name_start) :: !group_names;
                finish (Some !group_count) (Some name) flags
            | _ ->
                syntax_error_at (!pos - 1) 1 "unrecognized flag")
        | Some _ ->
            (* (?flags) or (?flags:..) *)
            let scoped = parse_flag_list flags in
            (match peek () with
             | Some 0x3A ->
                 incr pos;
                 finish None None scoped
             | Some 0x29 ->
                 incr pos;
                 (* rest-of-group scoping: signal via a
                    dedicated node the concat parser folds *)
                 raise (Flag_scope scoped)
             | None ->
                 syntax_error_at !pos 1
                   "expected flag but got end of regex"
             | _ ->
                 syntax_error_at !pos 1
                   "unrecognized flag or group syntax")
        | None -> syntax_error_at group_start 1 "unclosed group")
    | _ ->
        incr group_count;
        finish (Some !group_count) None flags
  and read_group_name () =
    let start = !pos in
    if lite && peek () = None then
      lite_error "expected capture group name, but got end of pattern";
    while
      match peek () with
      | Some 0x3E | None -> false
      | Some _ -> true
    do
      incr pos
    done;
    if peek () <> Some 0x3E then
      syntax_error_at !pos 1 "unclosed capture group name";
    let name =
      Uni.encode_utf8
        (Array.to_list (Array.sub cps start (!pos - start)))
    in
    incr pos;
    if name = "" then
      syntax_error_at start 1 "empty capture group name";
    (* regex-syntax: [_0-9A-Za-z.\[\]]+, not starting digit *)
    let valid =
      let ok = ref true in
      String.iteri
        (fun i c ->
          let good =
            c = '_' || c = '.' || c = '[' || c = ']'
            || c >= 'a' && c <= 'z'
            || c >= 'A' && c <= 'Z'
            || i > 0 && c >= '0' && c <= '9'
          in
          if not good then ok := false)
        name;
      !ok
    in
    if not valid then begin
      let bad = ref start in
      String.iteri
        (fun i c ->
          let good =
            c = '_' || c = '.' || c = '[' || c = ']'
            || c >= 'a' && c <= 'z'
            || c >= 'A' && c <= 'Z'
            || i > 0 && c >= '0' && c <= '9'
          in
          if not good && !bad = start then bad := start + i)
        name;
      syntax_error_at !bad 1 "invalid capture group character"
    end;
    (name, start)
  and parse_flag_list flags =
    let current = ref flags in
    let negated = ref false in
    let seen = ref [] in
    let consumed = ref 0 in
    let negated_at_end = ref false in
    let rec go () =
      match peek () with
      | Some 0x2D ->
          if !negated then
            syntax_error_at (!pos - 1) 2
              "flag negation operator repeated";
          negated := true;
          negated_at_end := true;
          incr consumed;
          incr pos;
          go ()
      | Some cp when is_ascii_alpha cp -> (
          let c = Char.chr cp in
          (match List.assoc_opt c !seen with
           | Some prev ->
               raise
                 (Regex_syntax_error
                    ("duplicate flag", [ (prev, 1); (!pos, 1) ]))
           | None -> seen := (c, !pos) :: !seen);
          negated_at_end := false;
          incr consumed;
          if lite && c = 'u' then begin
            (* regex-lite accepts 'u' as a no-op for
               regex-crate compatibility; classes stay ASCII *)
            incr pos;
            go ()
          end
          else
            match apply_flag !current !negated c with
            | Some updated ->
                current := updated;
                incr pos;
                go ()
            | None -> syntax_error_at !pos 1 "unrecognized flag")
      | _ -> ()
    in
    go ();
    if !consumed = 0 then
      if lite then
        lite_error "empty flag directive '(?)' is not allowed"
      else syntax_error "empty flag directive";
    if !negated_at_end then
      if lite then
        lite_error "inline flags cannot end with negation directive"
      else syntax_error "dangling flag negation operator";
    !current
  and parse_repeat flags =
    let atom = parse_atom flags in
    let rec apply atom =
      skip_verbose flags;
      let bounds =
        match peek () with
        | Some 0x2A ->
            incr pos;
            Some (0, None)
        | Some 0x2B ->
            incr pos;
            Some (1, None)
        | Some 0x3F ->
            incr pos;
            Some (0, Some 1)
        | Some 0x7B ->
            (* { after an atom always opens a counted
               repetition in regex-syntax (oracle: a{x},
               a{,5} error; no literal-{ fallback) *)
            Some (parse_brace_bounds ())
        | _ -> None
      in
      match bounds with
      | None -> atom
      | Some (lo, hi) ->
          let lazy_ = eat 0x3F in
          let greedy =
            if flags.flag_swap_greed then lazy_ else not lazy_
          in
          (* stacked repetitions nest *)
          apply (Ast_repeat (atom, lo, hi, greedy))
    in
    apply atom
  and parse_brace_bounds () =
    (* pos at '{' *)
    let brace_start = !pos in
    incr pos;
    let read_number () =
      let value = ref None in
      while
        match peek () with
        | Some cp when is_ascii_digit cp -> true
        | _ -> false
      do
        let digit = advance () - 0x30 in
        value :=
          Some
            (min 1_000_000
               ((match !value with None -> 0 | Some v -> v * 10)
               + digit))
      done;
      !value
    in
    let lo =
      match read_number () with
      | Some lo -> lo
      | None ->
          syntax_error_at !pos 1
            "repetition quantifier expects a valid decimal"
    in
    match peek () with
    | Some 0x7D ->
        incr pos;
        (lo, Some lo)
    | Some 0x2C -> (
        incr pos;
        match read_number () with
        | None ->
            if not (eat 0x7D) then
              if lite then
                lite_error
                  (if peek () = None then
                     "found counted repetition operator with a comma that is unclosed"
                   else
                     "expected closing brace for counted repetition, but got something else")
              else
                syntax_error_at brace_start (!pos - brace_start)
                  "unclosed counted repetition";
            (lo, None)
        | Some hi ->
            if not (eat 0x7D) then
              if lite then
                lite_error
                  (if peek () = None then
                     "found counted repetition with min and max that is unclosed"
                   else
                     "expected closing brace for counted repetition, but got something else")
              else
                syntax_error_at brace_start (!pos - brace_start)
                  "unclosed counted repetition";
            if hi < lo then
              syntax_error_at brace_start (!pos - brace_start)
                "invalid repetition count range, the start must \
                 be <= the end";
            (lo, Some hi))
    | _ ->
        if lite then
          lite_error
            (if peek () = None then
               "found incomplete and unclosed counted repetition operator"
             else
               "expected closing brace for counted repetition, but got something else")
        else
          syntax_error_at brace_start (!pos - brace_start)
            "unclosed counted repetition"
  and parse_concat flags =
    let current = ref flags in
    let rec go acc =
      skip_verbose !current;
      match peek () with
      | None | Some 0x29 | Some 0x7C -> List.rev acc
      | Some _ -> (
          try go (parse_repeat !current :: acc)
          with Flag_scope scoped ->
            current := scoped;
            go acc)
    in
    (match go [] with
     | [] -> Ast_empty
     | [ single ] -> single
     | items -> Ast_concat items)
  and parse_alt flags =
    let first = parse_concat flags in
    let rec collect acc =
      if eat 0x7C then collect (parse_concat flags :: acc)
      else List.rev acc
    in
    (match collect [ first ] with
     | [ single ] -> single
     | options -> Ast_alt options)
  in
  let ast =
    parse_alt
      (if lite then
         { regex_flags_default with flag_unicode = false }
       else regex_flags_default)
  in
  if !pos <> len then
    if cps.(!pos) = 0x29 then
      syntax_error_at !pos 1 "unopened group"
    else
      syntax_error_at !pos 1
        (Printf.sprintf "unexpected character at position %d" !pos);
  {
    pattern;
    ast;
    group_names =
      List.rev_map (fun (i, n, _) -> (i, n)) !group_names;
    group_count = !group_count;
    lite;
  }


let compile_regex pattern =
  try Ok (parse_pattern ~lite:false pattern)
  with Regex_syntax_error (message, spans) ->
    Error (format_syntax_error pattern message spans)

(* regex-lite Error Display is the bare static message. *)
let compile_regex_lite pattern =
  try Ok (parse_pattern ~lite:true pattern)
  with Regex_syntax_error (message, _) ->
    (* direct-raise sites that bypass the lite mapping *)
    Error
      (if message = "duplicate flag" then
         "duplicate inline flag is not allowed"
       else message)

(* ============================================================ *)
(* 3. Matcher: backtracking, leftmost-first captures            *)
(* ============================================================ *)

type regex_match = {
  match_start : int;
  match_end : int;
  captures : (int * int) option array;
}

let is_word_codepoint ~unicode cp =
  range_set_contains (perl_word_ranges ~unicode) cp

let search_regex compiled input =
  let cps = Array.of_list (Uni.decode_utf8 input) in
  let n = Array.length cps in
  let captures = Array.make (compiled.group_count + 1) None in
  let ascii_fold cp =
    if cp >= 0x41 && cp <= 0x5A then cp + 32 else cp
  in
  let char_eq insensitive want got =
    want = got
    || insensitive
       && (if compiled.lite then
             ascii_fold want = ascii_fold got
           else
             Uni.fold_codepoint_wide want
             = Uni.fold_codepoint_wide got)
  in
  let class_matches ranges insensitive cp =
    range_set_contains ranges cp
    || insensitive
       && List.exists
            (range_set_contains ranges)
            (if compiled.lite then
               [ ascii_fold cp;
                 (if cp >= 0x61 && cp <= 0x7A then cp - 32 else cp) ]
             else Uni.fold_equivalents cp)
  in
  let line_terminator crlf cp =
    cp = 0x0A || crlf && cp = 0x0D
  in
  let anchor_matches kind pos =
    match kind with
    | Anchor_start_text -> pos = 0
    | Anchor_end_text -> pos = n
    | Anchor_start_line (multi, crlf) ->
        pos = 0
        || multi && pos > 0
           && line_terminator crlf cps.(pos - 1)
           && not (crlf && pos < n && cps.(pos - 1) = 0x0D
                   && cps.(pos) = 0x0A)
    | Anchor_end_line (multi, crlf) ->
        pos = n
        || pos = n - 1 && cps.(pos) = 0x0A
        || crlf && pos = n - 1 && cps.(pos) = 0x0D
        || crlf && pos = n - 2 && cps.(pos) = 0x0D
           && cps.(pos + 1) = 0x0A
        || multi && pos < n && line_terminator crlf cps.(pos)
           && not (crlf && pos > 0 && cps.(pos - 1) = 0x0D
                   && cps.(pos) = 0x0A)
    | Anchor_word_boundary (want, unicode) ->
        let before =
          pos > 0 && is_word_codepoint ~unicode cps.(pos - 1)
        in
        let after =
          pos < n && is_word_codepoint ~unicode cps.(pos)
        in
        (before <> after) = want
    | Anchor_word_start unicode ->
        (pos = 0
         || not (is_word_codepoint ~unicode cps.(pos - 1)))
        && pos < n && is_word_codepoint ~unicode cps.(pos)
    | Anchor_word_end unicode ->
        pos > 0 && is_word_codepoint ~unicode cps.(pos - 1)
        && (pos = n
            || not (is_word_codepoint ~unicode cps.(pos)))
    | Anchor_word_start_half unicode ->
        pos < n && is_word_codepoint ~unicode cps.(pos)
    | Anchor_word_end_half unicode ->
        pos > 0 && is_word_codepoint ~unicode cps.(pos - 1)
  in
  let rec matches ast pos k =
    match ast with
    | Ast_empty -> k pos
    | Ast_char (want, insensitive) ->
        pos < n && char_eq insensitive want cps.(pos)
        && k (pos + 1)
    | Ast_any (dotall, crlf) ->
        pos < n
        && (dotall || not (line_terminator crlf cps.(pos)))
        && k (pos + 1)
    | Ast_class (ranges, insensitive) ->
        pos < n && class_matches ranges insensitive cps.(pos)
        && k (pos + 1)
    | Ast_concat [] -> k pos
    | Ast_concat (head :: rest) ->
        matches head pos (fun pos' ->
            matches (Ast_concat rest) pos' k)
    | Ast_alt options ->
        List.exists (fun option -> matches option pos k) options
    | Ast_group (index, _, inner) -> (
        match index with
        | None -> matches inner pos k
        | Some i ->
            let saved = captures.(i) in
            let ok =
              matches inner pos (fun pos' ->
                  captures.(i) <- Some (pos, pos');
                  if k pos' then true
                  else begin
                    captures.(i) <- saved;
                    false
                  end)
            in
            if not ok then captures.(i) <- saved;
            ok)
    | Ast_anchor kind -> anchor_matches kind pos && k pos
    | Ast_repeat (inner, lo, hi, greedy) ->
        let rec repeat count pos =
          let can_more =
            match hi with
            | None -> true
            | Some max -> count < max
          in
          let try_more () =
            can_more
            && matches inner pos (fun pos' ->
                   if pos' = pos then count + 1 >= lo && k pos'
                   else repeat (count + 1) pos')
          in
          let try_done () = count >= lo && k pos in
          if greedy then try_more () || try_done ()
          else try_done () || try_more ()
        in
        repeat 0 pos
  in
  let rec search_from start =
    if start > n then None
    else begin
      Array.fill captures 0 (Array.length captures) None;
      let result = ref None in
      let ok =
        matches compiled.ast start (fun pos' ->
            result := Some pos';
            true)
      in
      match (ok, !result) with
      | true, Some stop ->
          captures.(0) <- Some (start, stop);
          Some
            {
              match_start = start;
              match_end = stop;
              captures = Array.copy captures;
            }
      | _ -> search_from (start + 1)
    end
  in
  search_from 0

let regex_is_match compiled input =
  Option.is_some (search_regex compiled input)

let regex_capture_text compiled input found name =
  let cps = Array.of_list (Uni.decode_utf8 input) in
  (* Duplicate names: regex crate resolves a name to the
     first group with that name that participated; the
     name lookup itself keeps every (index, name) pair. *)
  let indices =
    List.filter_map
      (fun (i, n) -> if n = name then Some i else None)
      compiled.group_names
  in
  List.find_map
    (fun i ->
      match found.captures.(i) with
      | None -> None
      | Some (start, stop) ->
          Some
            (Uni.encode_utf8
               (Array.to_list
                  (Array.sub cps start (stop - start)))))
    indices

(* ============================================================ *)
(* 4. Upstream consumers of user-supplied patterns              *)
(* ============================================================ *)

(* hooks/src/engine/matcher.rs, transcribed 1:1: empty or
   "*" is All, [A-Za-z0-9_|]+ is Exact (split on '|'),
   anything else compiles as regex.  Equality is by the
   original spelling. *)
type hook_matcher =
  | Hook_all of string
  | Hook_exact of string
  | Hook_regex of regex_compiled

let hook_matcher_new pattern =
  if pattern = "" || pattern = "*" then Ok (Hook_all pattern)
  else if
    let ok = ref (String.length pattern > 0) in
    String.iter
      (fun c ->
        let good =
          c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z'
          || c >= '0' && c <= '9' || c = '_' || c = '|'
        in
        if not good then ok := false)
      pattern;
    !ok
  then Ok (Hook_exact pattern)
  else
    match compile_regex pattern with
    | Ok compiled -> Ok (Hook_regex compiled)
    | Error message -> Error message

let hook_matcher_as_str = function
  | Hook_all pattern | Hook_exact pattern -> pattern
  | Hook_regex compiled -> compiled.pattern

let hook_matcher_matches matcher input =
  match matcher with
  | Hook_all _ -> true
  | Hook_exact pattern -> (
      match input with
      | None -> false
      | Some value ->
          List.mem value (String.split_on_char '|' pattern))
  | Hook_regex compiled -> (
      match input with
      | None -> false
      | Some value -> regex_is_match compiled value)

let hook_matcher_equal left right =
  hook_matcher_as_str left = hook_matcher_as_str right

(* config/src/mcp_requirements.rs, transcribed 1:1
   (regex-lite): validate compiles the expression, then
   the full-value wrap; matching recompiles the wrap and
   treats compile failure as no-match.  Error wordings
   verbatim. *)
let mcp_compile_full_regex expression =
  match compile_regex_lite ("\\A(?:" ^ expression ^ ")\\z") with
  | Ok compiled -> Ok compiled
  | Error err ->
      Error
        (Printf.sprintf
           "regex `%s` cannot be used for full-value matching: \
            %s"
           expression err)

let mcp_validate_regex_expression expression =
  match compile_regex_lite expression with
  | Error err ->
      Error
        (Printf.sprintf "invalid regex `%s`: %s" expression err)
  | Ok _ -> (
      match mcp_compile_full_regex expression with
      | Ok _ -> Ok ()
      | Error message -> Error message)

let mcp_regex_matches_value expression candidate =
  match mcp_compile_full_regex expression with
  | Ok compiled -> regex_is_match compiled candidate
  | Error _ -> false

(* core-plugins/src/marketplace_policy.rs HostPattern:
   trim, reject empty with "missing host_pattern", else
   Regex::new with the error passed through invalid(). *)
let marketplace_host_pattern_compile host_pattern =
  let trimmed = String.trim host_pattern in
  if trimmed = "" then Error "missing host_pattern"
  else compile_regex trimmed

(* Admitted-pattern inventory: every git apply pattern
   from Codex_diff_regex_quote_body must also compile
   under the full-syntax grammar (registered check, not
   executed under the hard rule). *)
let git_apply_pattern_names =
  List.map fst Diff.git_apply_patterns

let git_apply_patterns_compile_full =
  List.map
    (fun (name, pattern) ->
      (name, Result.is_ok (compile_regex ("(?i)" ^ pattern))))
    Diff.git_apply_patterns
