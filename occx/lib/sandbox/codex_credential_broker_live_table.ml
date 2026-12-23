(* Credential-broker live table + configured-pattern regex engine
   (sandbox side). Transcription only: no credential is read from
   the host, no header is sent, no refresh runs, and the table
   below is exercised only over caller-supplied strings exactly as
   upstream's trust boundary passes them. 12h hard rule.
   Upstream (codex 52baeae) bodies no earlier sandbox module
   transcribed: network-proxy/src/credential_broker.rs (1973, the
   live CredentialBrokerState table: configure revision/clear/
   retain arms, discover_parent_credentials, virtualize_env
   carried-identity/stale reconciliation, restore_child_env,
   observe/remember owners, register + alias identities,
   safe_redaction_marker, is_dummy_value),
   credential_broker/configured.rs (611, compile validation order
   and verbatim wordings, candidates/dummy generation bounds,
   credential_matches longest-match discovery, known-value ranges,
   preserves_usable_auth_methods, translate_request_headers,
   prepare_credential_pattern HIR transforms),
   credential_broker/registry.rs (473, same_provider identity,
   select_credentials, value_match_ranges, prioritized order),
   credential_broker/matching.rs (548, known matches + masking),
   credential_broker/environment.rs (473, marker/dummy/binding
   env-key derivation). The regex crate surface those files
   consult (regex / regex-automata PikeVM longest match /
   regex-syntax HIR / rand_regex generation) is transcribed as
   the executable engine in section 1: parser, leftmost search,
   anchored longest match, full match, known-value context match,
   and bounded dummy generation with injected randomness
   (upstream draws from rand::rng()).
   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): normalize_host from Codex_domain_matcher
   for select_credentials destination hosts, provider/host-binding
   shapes and dummy shaping from Codex_credential_broker_policy,
   sha256_hex from Codex_linux_helper_mounts for generated-alias
   digests. ococ checked: no credential broker, no regex engine
   of this shape (sqrequest carries opencode transport semantics,
   CONTRACT section 6). Verbatim-copy registration: env keys,
   bounds, provider wordings and error strings below are copied
   1:1 from upstream; no secret value is copied. *)
module Dm = Codex_domain_matcher
(* ---- 0. constants (credential_broker.rs / configured.rs) ---- *)
let credential_broker_active_env_key = "CODEX_NETWORK_PROXY_CREDENTIAL_BROKER_ACTIVE"
let brokered_credentials_env_key = "CODEX_NETWORK_PROXY_BROKERED_CREDENTIALS"
let min_embedded_credential_length = 16
let brokered_credential_alias_marker_prefix = "@alias:"
let redacted_marker = "[redacted]"
let max_regex_bytes = 2048
let max_regex_repeat = 64
let max_dummy_attempts = 64
let min_distinctive_credential_prefix_length = 4
let max_dummy_value_bytes = 2048
let regex_size_limit = 1 lsl 20
let dfa_size_limit = 1 lsl 20
let nfa_size_limit = 1 lsl 20
let overlapping_env_source_warning provider = Printf.sprintf
    "ignoring credential provider with an overlapping environment \
     source (provider=%s)"
    provider
let invalid_provider_warning provider error =
  Printf.sprintf "ignoring invalid credential provider (provider=%s): %s"
    provider error
(* ---- small string helpers (shape copied from sibling modules) ---- *)
let starts_with ~prefix s = String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let ends_with ~suffix s = String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix
let contains_sub s sub = let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0
let find_sub_from s sub start = let n = String.length s and m = String.length sub in
  let rec go i = if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some start else go (max 0 start)
let replace_all s ~from ~into = if from = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let rec go i = match find_sub_from s from i with
      | None ->
          Buffer.add_string buf
            (String.sub s i (String.length s - i))
      | Some j ->
          Buffer.add_string buf (String.sub s i (j - i));
          Buffer.add_string buf into;
          go (j + String.length from)
    in
    go 0;
    Buffer.contents buf
let trim s = let n = String.length s in
  let ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)
let lower = String.lowercase_ascii
let eq_ignore_case a b = lower a = lower b
let is_word_char c = (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_'
let is_digit c = c >= '0' && c <= '9'
let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'
(* ---- 1. regex engine (regex / regex-syntax / regex-automata /
   rand_regex surface consulted by configured.rs) ---- *)
(* HIR-shaped AST: HirKind Empty/Literal/Class/Look/Repetition/
   Capture/Concat/Alternation, with the flag state regex-syntax
   folds into the HIR (case-insensitive literals/classes, dot-all,
   multi-line anchors, verbose mode already applied at parse). *)
type regex_class = {
  class_ranges : (char * char) list;
  class_negated : bool;
  class_case_insensitive : bool;
}
type regex_look =
  | Look_start
  | Look_end
  | Look_start_lf
  | Look_end_lf
  | Look_start_crlf
  | Look_end_crlf
  | Look_word_boundary
  | Look_word_boundary_negate
  | Look_word_start
  | Look_word_end
type regex_ast =
  | Ast_empty
  | Ast_fail
  | Ast_literal of string * bool (* bytes, case-insensitive *)
  | Ast_class of regex_class
  | Ast_dot of bool (* dot-all: (?s:.) matches \n too *)
  | Ast_look of regex_look
  | Ast_repeat of {
      repeat_min : int;
      repeat_max : int option;
      repeat_greedy : bool;
      repeat_sub : regex_ast;
    }
  | Ast_capture of string option * regex_ast
  | Ast_concat of regex_ast list
  | Ast_alternation of regex_ast list
type regex_flags = {
  flag_i : bool;
  flag_s : bool;
  flag_m : bool;
  flag_x : bool;
  flag_u : bool;
}
let default_flags = { flag_i = false; flag_s = false; flag_m = false; flag_x = false;
    flag_u = true }
exception Regex_parse_error of string
let regex_error msg = raise (Regex_parse_error msg)
type regex_parser = {
  pat : string;
  mutable pos : int;
}
let peek p = if p.pos < String.length p.pat then Some p.pat.[p.pos] else None
let peek_at p off = if p.pos + off < String.length p.pat then Some p.pat.[p.pos + off]
  else None
let bump p = match peek p with
  | Some c ->
      p.pos <- p.pos + 1;
      c
  | None -> regex_error "unexpected end of pattern"
let expect_char p c = if bump p <> c then
    regex_error (Printf.sprintf "expected %c" c)
let perl_class_ranges kind = match kind with
  | 'd' -> [ ('0', '9') ]
  | 'w' -> [ ('a', 'z'); ('A', 'Z'); ('0', '9'); ('_', '_') ]
  | 's' ->
      [ (' ', ' '); ('\t', '\t'); ('\n', '\n'); ('\r', '\r');
        ('\x0c', '\x0c'); ('\x0b', '\x0b') ]
  | _ -> regex_error "unknown perl class"
let posix_class_ranges name = match name with
  | "alnum" -> [ ('a', 'z'); ('A', 'Z'); ('0', '9') ]
  | "alpha" -> [ ('a', 'z'); ('A', 'Z') ]
  | "ascii" -> [ ('\x00', '\x7f') ]
  | "blank" -> [ (' ', ' '); ('\t', '\t') ]
  | "cntrl" -> [ ('\x00', '\x1f'); ('\x7f', '\x7f') ]
  | "digit" -> [ ('0', '9') ]
  | "graph" -> [ ('!', '~') ]
  | "lower" -> [ ('a', 'z') ]
  | "print" -> [ (' ', '~') ]
  | "punct" ->
      [ ('!', '/'); (':', '@'); ('[', '`'); ('{', '~') ]
  | "space" ->
      [ (' ', ' '); ('\t', '\t'); ('\n', '\n'); ('\r', '\r');
        ('\x0c', '\x0c'); ('\x0b', '\x0b') ]
  | "upper" -> [ ('A', 'Z') ]
  | "word" -> [ ('a', 'z'); ('A', 'Z'); ('0', '9'); ('_', '_') ]
  | "xdigit" -> [ ('0', '9'); ('a', 'f'); ('A', 'F') ]
  | _ -> regex_error ("unknown POSIX class " ^ name)
let hex_value c = if is_digit c then Char.code c - Char.code '0'
  else if c >= 'a' && c <= 'f' then 10 + Char.code c - Char.code 'a'
  else if c >= 'A' && c <= 'F' then 10 + Char.code c - Char.code 'A'
  else regex_error "invalid hex digit"
(* Escape decoding shared by literal and class contexts:
   \n \r \t \a \f \v \0, \xHH, \x{...}, \uXXXX, \UXXXXXXXX,
   and escaped punctuation as itself; unknown letter escapes are
   a regex-syntax parse error. *)
let parse_escape_char p = let c = bump p in
  match c with
  | 'n' -> '\n'
  | 'r' -> '\r'
  | 't' -> '\t'
  | 'a' -> '\x07'
  | 'f' -> '\x0c'
  | 'v' -> '\x0b'
  | '0' -> '\x00'
  | 'x' -> (
      match peek p with
      | Some '{' ->
          ignore (bump p);
          let v = ref 0 in
          let rec digits () = match peek p with
            | Some '}' -> ignore (bump p)
            | Some d ->
                v := (!v * 16) + hex_value d;
                ignore (bump p);
                digits ()
            | None -> regex_error "unclosed hex escape"
          in
          digits ();
          if !v > 255 then regex_error "hex escape out of byte range";
          Char.chr !v
      | _ ->
          let hi = hex_value (bump p) in
          let lo = hex_value (bump p) in
          Char.chr ((hi * 16) + lo))
  | 'u' | 'U' ->
      let count = if c = 'u' then 4 else 8 in
      let v = ref 0 in
      for _ = 1 to count do
        v := (!v * 16) + hex_value (bump p)
      done;
      if !v > 255 then regex_error "unicode escape out of byte range";
      Char.chr !v
  | 'A' | 'z' | 'b' | 'B' | 'd' | 'D' | 'w' | 'W' | 's' | 'S' ->
      regex_error "assertion/class escape in char position"
  | c when is_word_char c ->
      regex_error (Printf.sprintf "unrecognized escape \\%c" c)
  | c -> c
let rec parse_alternation p flags = let first = parse_concat p flags in
  let rec rest acc = match peek p with
    | Some '|' ->
        ignore (bump p);
        rest (parse_concat p flags :: acc)
    | _ -> List.rev acc
  in
  match rest [ first ] with
  | [ single ] -> single
  | branches -> Ast_alternation branches
and parse_concat p flags = let rec go acc =
    match peek p with
    | None | Some '|' | Some ')' ->
        (match List.rev acc with
         | [] -> Ast_empty
         | [ single ] -> single
         | items -> Ast_concat items)
    | Some (' ' | '\t' | '\n' | '\r') when flags.flag_x ->
        ignore (bump p);
        go acc
    | Some '#' when flags.flag_x ->
        while
          (match peek p with
           | Some '\n' | None -> false
           | Some _ -> true)
        do
          ignore (bump p)
        done;
        go acc
    | Some _ ->
        let atom = parse_atom p flags in
        let atom = parse_quantifier p flags atom in
        go (atom :: acc)
  in
  go []
and parse_quantifier p _flags atom = let repeat min max =
    let greedy = match peek p with
      | Some '?' ->
          ignore (bump p);
          false
      | Some '+' ->
          (* possessive: regex crate rejects it; keep the error *)
          regex_error "possessive quantifier not supported"
      | _ -> true
    in
    Ast_repeat
      { repeat_min = min; repeat_max = max; repeat_greedy = greedy;
        repeat_sub = atom }
  in
  match peek p with
  | Some '*' ->
      ignore (bump p);
      repeat 0 None
  | Some '+' ->
      ignore (bump p);
      repeat 1 None
  | Some '?' ->
      ignore (bump p);
      repeat 0 (Some 1)
  | Some '{' -> (
      (* {m}, {m,}, {m,n}; a malformed brace is a literal in the
         regex crate only when it cannot parse as a repetition. *)
      let save = p.pos in
      ignore (bump p);
      let read_int () = let start = p.pos in
        while
          (match peek p with Some c -> is_digit c | None -> false)
        do
          ignore (bump p)
        done;
        if p.pos = start then None
        else Some (int_of_string (String.sub p.pat start (p.pos - start)))
      in
      match read_int () with
      | None ->
          p.pos <- save;
          atom
      | Some min -> (
          match peek p with
          | Some '}' ->
              ignore (bump p);
              repeat min (Some min)
          | Some ',' -> (
              ignore (bump p);
              match peek p with
              | Some '}' ->
                  ignore (bump p);
                  repeat min None
              | _ -> (
                  match read_int () with
                  | Some max when peek p = Some '}' ->
                      ignore (bump p);
                      if max < min then
                        regex_error "repetition quantifier expects a \
                                     valid decimal";
                      repeat min (Some max)
                  | _ ->
                      p.pos <- save;
                      atom))
          | _ ->
              p.pos <- save;
              atom))
  | _ -> atom
and parse_atom p flags = match bump p with
  | '(' -> parse_group p flags
  | '[' -> parse_class p flags
  | '.' -> Ast_dot flags.flag_s
  | '^' ->
      Ast_look (if flags.flag_m then Look_start_lf else Look_start)
  | '$' -> Ast_look (if flags.flag_m then Look_end_lf else Look_end)
  | '\\' -> (
      match peek p with
      | Some 'A' ->
          ignore (bump p);
          Ast_look Look_start
      | Some 'z' ->
          ignore (bump p);
          Ast_look Look_end
      | Some 'b' ->
          ignore (bump p);
          Ast_look Look_word_boundary
      | Some 'B' ->
          ignore (bump p);
          Ast_look Look_word_boundary_negate
      | Some ('d' | 'w' | 's' as kind) ->
          ignore (bump p);
          Ast_class
            { class_ranges = perl_class_ranges kind;
              class_negated = false;
              class_case_insensitive = flags.flag_i }
      | Some ('D' | 'W' | 'S' as kind) ->
          ignore (bump p);
          Ast_class
            { class_ranges = perl_class_ranges (Char.lowercase_ascii kind);
              class_negated = true;
              class_case_insensitive = flags.flag_i }
      | _ ->
          let c = parse_escape_char p in
          Ast_literal (String.make 1 c, flags.flag_i))
  | c -> Ast_literal (String.make 1 c, flags.flag_i)
and parse_group p flags =
  (* (?...) flag groups, (?:...), (?P<name>...), (?<name>...),
     look-around is rejected by the regex crate exactly as
     upstream: configured patterns cannot use it. *)
  if peek p = Some '?' then begin
    ignore (bump p);
    match peek p with
    | Some ':' ->
        ignore (bump p);
        let inner = parse_alternation p flags in
        expect_char p ')';
        inner
    | Some 'P' ->
        ignore (bump p);
        expect_char p '<';
        let name = read_group_name p in
        let inner = parse_alternation p flags in
        expect_char p ')';
        Ast_capture (Some name, inner)
    | Some '<' -> (
        match peek_at p 1 with
        | Some ('=' | '!') ->
            regex_error "look-around is not supported"
        | _ ->
            ignore (bump p);
            let name = read_group_name p in
            let inner = parse_alternation p flags in
            expect_char p ')';
            Ast_capture (Some name, inner))
    | Some ('=' | '!') -> regex_error "look-around is not supported"
    | _ ->
        let negate = ref false in
        let inner_flags = ref flags in
        let rec read_flags () = match peek p with
          | Some ('i' | 's' | 'm' | 'x' | 'u' as f) ->
              ignore (bump p);
              let v = not !negate in
              inner_flags := (match f with
                 | 'i' -> { !inner_flags with flag_i = v }
                 | 's' -> { !inner_flags with flag_s = v }
                 | 'm' -> { !inner_flags with flag_m = v }
                 | 'x' -> { !inner_flags with flag_x = v }
                 | _ -> { !inner_flags with flag_u = v });
              read_flags ()
          | Some '-' ->
              ignore (bump p);
              negate := true;
              read_flags ()
          | Some ':' ->
              ignore (bump p);
              let inner = parse_alternation p !inner_flags in
              expect_char p ')';
              inner
          | Some ')' ->
              (* (?i) applies to the rest of the enclosing group;
                 the concat parser threads flags by value, so a
                 bare flag group is recorded as empty here and
                 callers use scoped (?i:...) forms, matching the
                 shapes configured patterns use. *)
              ignore (bump p);
              Ast_empty
          | _ -> regex_error "unrecognized flag"
        in
        read_flags ()
  end
  else begin
    let inner = parse_alternation p flags in
    expect_char p ')';
    Ast_capture (None, inner)
  end
and read_group_name p = let start = p.pos in
  while
    (match peek p with Some '>' | None -> false | Some _ -> true)
  do
    ignore (bump p)
  done;
  let name = String.sub p.pat start (p.pos - start) in
  expect_char p '>';
  if name = "" then regex_error "empty capture group name";
  name
and parse_class p flags = let negated =
    if peek p = Some '^' then begin
      ignore (bump p);
      true
    end
    else false
  in
  let ranges = ref [] in
  let first = ref true in
  let read_class_char () = match bump p with
    | '\\' -> (
        match peek p with
        | Some ('d' | 'w' | 's' as kind) ->
            ignore (bump p);
            `Ranges (perl_class_ranges kind)
        | Some ('D' | 'W' | 'S') ->
            regex_error "negated perl class inside class set"
        | _ -> `Char (parse_escape_char p))
    | c -> `Char c
  in
  let rec go () = match peek p with
    | None -> regex_error "unclosed character class"
    | Some ']' when not !first ->
        ignore (bump p)
    | Some '[' when peek_at p 1 = Some ':' ->
        (* [:alpha:] POSIX class, possibly negated [:^alpha:] *)
        ignore (bump p);
        ignore (bump p);
        let posix_negated = if peek p = Some '^' then begin
            ignore (bump p);
            true
          end
          else false
        in
        let start = p.pos in
        while
          (match peek p with
           | Some ':' | None -> false
           | Some _ -> true)
        do
          ignore (bump p)
        done;
        let name = String.sub p.pat start (p.pos - start) in
        expect_char p ':';
        expect_char p ']';
        if posix_negated then
          regex_error "negated POSIX class inside class set";
        ranges := posix_class_ranges name @ !ranges;
        first := false;
        go ()
    | Some _ -> (
        first := false;
        match read_class_char () with
        | `Ranges rs ->
            ranges := rs @ !ranges;
            go ()
        | `Char lo -> (
            match (peek p, peek_at p 1) with
            | Some '-', Some next when next <> ']' ->
                ignore (bump p);
                (match read_class_char () with
                 | `Char hi ->
                     if hi < lo then
                       regex_error "invalid character class range";
                     ranges := (lo, hi) :: !ranges
                 | `Ranges _ ->
                     regex_error "invalid character class range");
                go ()
            | _ ->
                ranges := (lo, lo) :: !ranges;
                go ()))
  in
  go ();
  Ast_class
    { class_ranges = List.rev !ranges;
      class_negated = negated;
      class_case_insensitive = flags.flag_i }
let parse_regex pattern = let p = { pat = pattern; pos = 0 } in
  try
    let ast = parse_alternation p default_flags in
    if p.pos <> String.length pattern then
      Error "unopened group"
    else Ok ast
  with Regex_parse_error msg -> Error msg
(* HIR properties consulted by configured.rs:
   properties().minimum_len() / maximum_len(). *)
let rec ast_min_len = function
  | Ast_empty | Ast_fail | Ast_look _ -> 0
  | Ast_literal (s, _) -> String.length s
  | Ast_class _ | Ast_dot _ -> 1
  | Ast_repeat r -> r.repeat_min * ast_min_len r.repeat_sub
  | Ast_capture (_, sub) -> ast_min_len sub
  | Ast_concat items ->
      List.fold_left (fun acc a -> acc + ast_min_len a) 0 items
  | Ast_alternation branches ->
      (match branches with
       | [] -> 0
       | first :: rest ->
           List.fold_left
             (fun acc a -> min acc (ast_min_len a))
             (ast_min_len first) rest)
let rec ast_max_len = function
  | Ast_empty | Ast_fail | Ast_look _ -> Some 0
  | Ast_literal (s, _) -> Some (String.length s)
  | Ast_class _ | Ast_dot _ -> Some 1
  | Ast_repeat r -> (
      match (r.repeat_max, ast_max_len r.repeat_sub) with
      | Some max, Some sub -> Some (max * sub)
      | _ -> None)
  | Ast_capture (_, sub) -> ast_max_len sub
  | Ast_concat items ->
      List.fold_left
        (fun acc a ->
          match (acc, ast_max_len a) with
          | Some x, Some y -> Some (x + y)
          | _ -> None)
        (Some 0) items
  | Ast_alternation branches ->
      List.fold_left
        (fun acc a ->
          match (acc, ast_max_len a) with
          | Some x, Some y -> Some (max x y)
          | _ -> None)
        (Some 0) branches
(* prepare_credential_pattern (configured.rs): Discovery forces
   greedy repetitions and keeps only non-anchor looks; dummy
   purposes strip every look, and AsciiDummy intersects classes
   with ' '..='~' and fails non-ASCII literals. Alternations drop
   branches whose minimum_len is unknown (fail) and sort by
   descending maximum_len in every purpose. *)
type pattern_purpose = Discovery | Ascii_dummy | Unicode_dummy
let rec prepare_credential_pattern purpose ast = match ast with
  | Ast_empty -> Ast_empty
  | Ast_fail -> Ast_fail
  | Ast_literal (s, ci) ->
      if purpose = Ascii_dummy
         && String.exists (fun c -> Char.code c > 127) s
      then Ast_fail
      else Ast_literal (s, ci)
  | Ast_class cls ->
      if purpose = Ascii_dummy then
        let intersected = List.filter_map
            (fun (lo, hi) ->
              let lo' = max lo ' ' and hi' = min hi '~' in
              if lo' <= hi' then Some (lo', hi') else None)
            cls.class_ranges
        in
        Ast_class { cls with class_ranges = intersected }
      else Ast_class cls
  | Ast_dot _ as dot -> dot
  | Ast_look look ->
      if purpose = Discovery
         && not
              (List.mem look
                 [ Look_start; Look_end; Look_start_lf; Look_end_lf;
                   Look_start_crlf; Look_end_crlf ])
      then Ast_look look
      else Ast_empty
  | Ast_repeat r ->
      Ast_repeat
        { r with
          repeat_greedy = (if purpose = Discovery then true else r.repeat_greedy);
          repeat_sub = prepare_credential_pattern purpose r.repeat_sub }
  | Ast_capture (name, sub) ->
      Ast_capture (name, prepare_credential_pattern purpose sub)
  | Ast_concat items ->
      Ast_concat (List.map (prepare_credential_pattern purpose) items)
  | Ast_alternation branches ->
      let prepared = List.map (prepare_credential_pattern purpose) branches
        |> List.filter (fun branch ->
               (* minimum_len().is_some(): Ast_fail branches drop *)
               branch <> Ast_fail)
      in
      let key branch = match ast_max_len branch with
        | Some n -> -n
        | None -> min_int
      in
      Ast_alternation
        (List.sort (fun a b -> compare (key a) (key b)) prepared)
(* Literal-prefix extraction (hir::literal::Extractor): the
   distinctive-prefix gate needs every extracted prefix to be at
   least MIN_DISTINCTIVE_CREDENTIAL_PREFIX_LENGTH bytes. *)
let rec literal_prefixes = function
  | Ast_literal (s, _) -> [ s ]
  | Ast_concat (first :: _) -> literal_prefixes first
  | Ast_alternation branches ->
      List.concat_map literal_prefixes branches
  | Ast_capture (_, sub) -> literal_prefixes sub
  | Ast_repeat r when r.repeat_min > 0 -> literal_prefixes r.repeat_sub
  | _ -> []
let has_distinctive_prefix ast = let prefixes = literal_prefixes ast in
  prefixes <> []
  && List.for_all
       (fun prefix ->
         String.length prefix >= min_distinctive_credential_prefix_length)
       prefixes
(* Matcher: backtracking with continuation. Greedy/lazy order is
   honored for leftmost-first search; the longest-match entry
   collects every reachable end, which is the PikeVM
   MatchKind::All behavior credential_matches relies on. *)
let class_matches cls c = let inside =
    List.exists (fun (lo, hi) -> c >= lo && c <= hi) cls.class_ranges
    || (cls.class_case_insensitive
        && List.exists
             (fun (lo, hi) ->
               let flipped = if c >= 'a' && c <= 'z' then Char.uppercase_ascii c
                 else if c >= 'A' && c <= 'Z' then
                   Char.lowercase_ascii c
                 else c
               in
               flipped >= lo && flipped <= hi)
             cls.class_ranges)
  in
  if cls.class_negated then not inside else inside
let look_holds look text pos = let n = String.length text in
  match look with
  | Look_start -> pos = 0
  | Look_end -> pos = n
  | Look_start_lf -> pos = 0 || text.[pos - 1] = '\n'
  | Look_end_lf -> pos = n || text.[pos] = '\n'
  | Look_start_crlf ->
      pos = 0 || text.[pos - 1] = '\n' || text.[pos - 1] = '\r'
  | Look_end_crlf -> pos = n || text.[pos] = '\n' || text.[pos] = '\r'
  | Look_word_boundary | Look_word_boundary_negate ->
      let before = pos > 0 && is_word_char text.[pos - 1] in
      let after = pos < n && is_word_char text.[pos] in
      let boundary = before <> after in
      if look = Look_word_boundary then boundary else not boundary
  | Look_word_start ->
      (pos = 0 || not (is_word_char text.[pos - 1]))
      && pos < n && is_word_char text.[pos]
  | Look_word_end ->
      pos > 0 && is_word_char text.[pos - 1]
      && (pos = n || not (is_word_char text.[pos]))
let rec match_ast ast text pos k = let n = String.length text in
  match ast with
  | Ast_empty -> k pos
  | Ast_fail -> false
  | Ast_literal (s, ci) ->
      let m = String.length s in
      pos + m <= n
      && (if ci then
            eq_ignore_case (String.sub text pos m) s
          else String.sub text pos m = s)
      && k (pos + m)
  | Ast_class cls ->
      pos < n && class_matches cls text.[pos] && k (pos + 1)
  | Ast_dot dot_all ->
      pos < n && (dot_all || text.[pos] <> '\n') && k (pos + 1)
  | Ast_look look -> look_holds look text pos && k pos
  | Ast_capture (_, sub) -> match_ast sub text pos k
  | Ast_concat items -> match_concat items text pos k
  | Ast_alternation branches ->
      List.exists (fun branch -> match_ast branch text pos k) branches
  | Ast_repeat r ->
      match_repeat r.repeat_min r.repeat_max r.repeat_greedy r.repeat_sub
        text pos 0 k
and match_concat items text pos k = match items with
  | [] -> k pos
  | first :: rest ->
      match_ast first text pos (fun next ->
          match_concat rest text next k)
and match_repeat repeat_min repeat_max repeat_greedy repeat_sub text pos
    count k =
  let can_more =
    match repeat_max with None -> true | Some max -> count < max
  in
  let try_more () = can_more
    && match_ast repeat_sub text pos (fun next ->
           (* empty iteration cannot progress: regex-automata
              epsilon-closure rule *)
           if next = pos then
             count + 1 >= repeat_min && k next
           else
             match_repeat repeat_min repeat_max repeat_greedy repeat_sub
               text next (count + 1) k)
  in
  let try_done () = count >= repeat_min && k pos in
  if repeat_greedy then try_more () || try_done ()
  else try_done () || try_more ()
(* Anchored match ending anywhere: Some end (first, honoring
   greedy/lazy order). *)
let match_anchored ast text start = let found = ref None in
  let ok = match_ast ast text start (fun end_pos ->
        found := Some end_pos;
        true)
  in
  if ok then !found else None
(* Anchored longest match: PikeVM MatchKind::All. *)
let match_anchored_longest ast text start = let best = ref None in
  let _ = match_ast ast text start (fun end_pos ->
        (match !best with
         | Some current when current >= end_pos -> ()
         | _ -> best := Some end_pos);
        false)
  in
  !best
(* Regex::find_at: leftmost start at or after offset. *)
let find_at ast text offset = let n = String.length text in
  let rec go start = if start > n then None
    else
      match match_anchored ast text start with
      | Some end_pos -> Some (start, end_pos)
      | None -> go (start + 1)
  in
  go (max 0 offset)
let is_match ast text = find_at ast text 0 <> None
let full_match ast text = match match_anchored_longest ast text 0 with
  | Some end_pos -> end_pos = String.length text
  | None -> false
(* rand_regex generation: bounded repetition (MAX_REGEX_REPEAT),
   class sampling over printable ranges for the dummy purposes,
   alternation/concat/capture structure preserved. Randomness is
   injected as a next-int function (upstream rand::rng()). *)
let class_sample_chars cls = let chars = ref [] in
  List.iter
    (fun (lo, hi) ->
      let lo = max lo ' ' and hi = min hi '~' in
      for code = Char.code lo to Char.code hi do
        chars := Char.chr code :: !chars
      done)
    cls.class_ranges;
  let chars = List.rev !chars in
  if cls.class_negated then
    List.filter
      (fun c -> c >= ' ' && c <= '~' && class_matches cls c)
      (List.init 95 (fun i -> Char.chr (32 + i)))
  else chars
let rec generate_ast next_int ast = match ast with
  | Ast_empty | Ast_look _ -> Some ""
  | Ast_fail -> None
  | Ast_literal (s, _) -> Some s
  | Ast_dot _ ->
      let alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
      in
      Some (String.make 1 alphabet.[next_int (String.length alphabet)])
  | Ast_class cls -> (
      match class_sample_chars cls with
      | [] -> None
      | chars ->
          Some (String.make 1 (List.nth chars (next_int (List.length chars)))))
  | Ast_capture (_, sub) -> generate_ast next_int sub
  | Ast_concat items ->
      let rec go acc = function
        | [] -> Some (String.concat "" (List.rev acc))
        | first :: rest -> (
            match generate_ast next_int first with
            | Some piece -> go (piece :: acc) rest
            | None -> None)
      in
      go [] items
  | Ast_alternation branches -> (
      match branches with
      | [] -> None
      | _ ->
          generate_ast next_int
            (List.nth branches (next_int (List.length branches))))
  | Ast_repeat r ->
      let cap = match r.repeat_max with
        | Some max -> min max max_regex_repeat
        | None -> max_regex_repeat
      in
      if cap < r.repeat_min then None
      else
        let count = r.repeat_min + next_int (cap - r.repeat_min + 1)
        in
        let rec go acc remaining = if remaining = 0 then Some (String.concat "" (List.rev acc))
          else
            match generate_ast next_int r.repeat_sub with
            | Some piece -> go (piece :: acc) (remaining - 1)
            | None -> None
        in
        go [] count
(* generator.is_utf8() && generator.capacity() <= MAX_REGEX_BYTES:
   capacity is the bounded maximum generated length. *)
let generator_capacity ast = match ast_max_len ast with
  | Some n -> min n max_regex_bytes
  | None -> (
      (* unbounded repeats are capped at MAX_REGEX_REPEAT by
         rand_regex::Regex::with_hir *)
      let rec bounded = function
        | Ast_empty | Ast_fail | Ast_look _ -> 0
        | Ast_literal (s, _) -> String.length s
        | Ast_class _ | Ast_dot _ -> 1
        | Ast_repeat r ->
            let cap = match r.repeat_max with
              | Some max -> min max max_regex_repeat
              | None -> max_regex_repeat
            in
            cap * bounded r.repeat_sub
        | Ast_capture (_, sub) -> bounded sub
        | Ast_concat items ->
            List.fold_left (fun acc a -> acc + bounded a) 0 items
        | Ast_alternation branches ->
            List.fold_left
              (fun acc a -> max acc (bounded a))
              0 branches
      in
      bounded ast)
(* ---- 2. configured provider (configured.rs) ---- *)
type auth_method = Bearer | Token | Basic | Header_auth
type provider_config = {
  config_env : string list;
  config_patterns : string list;
  config_url_prefixes : string list;
  config_url_prefix_from_env : string option;
  config_auth : auth_method list;
  config_header : string option;
  config_prefix : string option;
}
let auth_methods config = if config.config_auth = [] then [ Bearer ] else config.config_auth
let valid_environment_key key = String.length key > 0
  && (key.[0] = '_'
      || (key.[0] >= 'a' && key.[0] <= 'z')
      || (key.[0] >= 'A' && key.[0] <= 'Z'))
  && String.for_all (fun c -> c = '_' || is_word_char c) key
type compiled_pattern = {
  pattern_source : string;
  pattern_matcher : regex_ast; (* Discovery-prepared *)
  pattern_full : regex_ast;
  pattern_ascii_generator : regex_ast option;
  pattern_generator : regex_ast;
  pattern_distinctive_prefix : bool;
}
type configured_provider = {
  provider_id : string;
  provider_config : provider_config;
  provider_patterns : compiled_pattern list;
  provider_header : string option;
}
(* compile() validation order + verbatim wordings. Destination
   parsing and builtin-source overlap are injected predicates
   (destination.rs / environment.rs surfaces transcribed in
   Codex_credential_broker_policy); everything else is decided
   here, including the candidate-generation existence proof. *)
let compile_configured_provider ~next_int ~destination_ok
    ~is_builtin_source_key id config = let ensure cond msg = if cond then Ok () else Error msg in
  let ( >>= ) = Result.bind in
  ensure (id <> "") "credential provider name must not be empty"
  >>= fun () ->
  ensure (config.config_env <> [])
    (Printf.sprintf "credential provider `%s` has no environment keys" id)
  >>= fun () ->
  ensure (config.config_patterns <> [])
    (Printf.sprintf "credential provider `%s` has no credential patterns"
       id)
  >>= fun () ->
  ensure
    (config.config_url_prefixes <> []
     || config.config_url_prefix_from_env <> None)
    (Printf.sprintf
       "credential provider `%s` has no destination URL prefixes" id)
  >>= fun () ->
  ensure
    (List.for_all valid_environment_key config.config_env)
    (Printf.sprintf "credential provider `%s` has an invalid environment key"
       id)
  >>= fun () ->
  ensure
    (not (List.exists is_builtin_source_key config.config_env))
    (Printf.sprintf
       "credential provider `%s` overlaps a built-in credential source" id)
  >>= fun () ->
  (match config.config_url_prefix_from_env with
   | None -> Ok ()
   | Some key ->
       ensure
         (valid_environment_key key
          && not (List.mem key config.config_env))
         (Printf.sprintf
            "credential provider `%s` has an invalid host environment key"
            id))
  >>= fun () ->
  (match
     List.find_opt (fun d -> not (destination_ok d))
       config.config_url_prefixes
   with
   | Some _ ->
       Error
         (Printf.sprintf "invalid destination for credential provider `%s`"
            id)
   | None -> Ok ())
  >>= fun () ->
  let methods = auth_methods config in
  let header_ok = match config.config_header with
    | None -> true
    | Some header ->
        header <> ""
        && String.for_all
             (fun c -> is_word_char c || c = '-')
             header
  in
  ensure header_ok
    (Printf.sprintf "invalid header for credential provider `%s`" id)
  >>= fun () ->
  ensure
    (List.mem Header_auth methods = (config.config_header <> None))
    (Printf.sprintf
       "credential provider `%s` requires a header name exactly when \
        using header authentication"
       id)
  >>= fun () ->
  ensure
    (config.config_prefix = None || config.config_header <> None)
    (Printf.sprintf
       "credential provider `%s` requires header authentication to use a \
        header prefix"
       id)
  >>= fun () ->
  let compile_pattern pattern = if String.length pattern > max_regex_bytes then
      Error
        (Printf.sprintf "credential pattern exceeds %d bytes"
           max_regex_bytes)
    else
      match parse_regex pattern with
      | Error msg -> Error msg
      | Ok parsed ->
          let searchable = prepare_credential_pattern Discovery parsed in
          let ascii_generator = let prepared =
              prepare_credential_pattern Ascii_dummy parsed
            in
            if prepared = Ast_fail then None else Some prepared
          in
          let generator = prepare_credential_pattern Unicode_dummy parsed
          in
          if ast_min_len searchable = 0 then
            Error "credential pattern must not match an empty value"
          else if generator_capacity generator > max_regex_bytes then
            Error "credential pattern must generate bounded UTF-8 values"
          else
            let compiled = { pattern_source = pattern;
                pattern_matcher = searchable;
                pattern_full = parsed;
                pattern_ascii_generator = ascii_generator;
                pattern_generator = generator;
                pattern_distinctive_prefix = has_distinctive_prefix searchable }
            in
            (* candidates().next().is_some() existence proof *)
            let rec attempt remaining = if remaining = 0 then false
              else
                match generate_ast next_int generator with
                | Some candidate
                  when String.length candidate <= max_dummy_value_bytes
                       && not (String.contains candidate '\x00')
                       && full_match parsed candidate ->
                    true
                | _ -> attempt (remaining - 1)
            in
            if attempt max_dummy_attempts then Ok compiled
            else
              Error
                "credential pattern could not independently generate a \
                 matching dummy"
  in
  let rec compile_all acc = function
    | [] -> Ok (List.rev acc)
    | pattern :: rest -> (
        match compile_pattern pattern with
        | Ok compiled -> compile_all (compiled :: acc) rest
        | Error msg ->
            Error
              (Printf.sprintf
                 "invalid credential pattern for provider `%s`: %s" id msg))
  in
  compile_all [] config.config_patterns >>= fun patterns ->
  Ok
    { provider_id = id;
      provider_config = config;
      provider_patterns = patterns;
      provider_header = config.config_header }
(* candidates(): ascii generator first, then unicode, each up to
   MAX_DUMMY_ATTEMPTS, filtered by length / NUL / full match. *)
let pattern_candidates ~next_int pattern = let generators =
    (match pattern.pattern_ascii_generator with
     | Some ascii -> [ ascii ]
     | None -> [])
    @ [ pattern.pattern_generator ]
  in
  List.concat_map
    (fun generator ->
      List.init max_dummy_attempts (fun _ ->
          generate_ast next_int generator)
      |> List.filter_map (fun candidate -> candidate)
      |> List.filter (fun candidate ->
             String.length candidate <= max_dummy_value_bytes
             && not (String.contains candidate '\x00')
             && full_match pattern.pattern_full candidate))
    generators
let provider_matches_value provider value = List.exists
    (fun pattern -> full_match pattern.pattern_full value)
    provider.provider_patterns
(* credential_matches: leftmost start, anchored longest end,
   offset advances to match end; short matches survive only with
   a distinctive prefix. *)
let credential_matches provider value = List.concat_map
    (fun pattern ->
      let rec go offset acc = match find_at pattern.pattern_matcher value offset with
        | None -> List.rev acc
        | Some (start, _) -> (
            match
              match_anchored_longest pattern.pattern_matcher value start
            with
            | None -> List.rev acc
            | Some end_pos ->
                let keep = end_pos - start >= min_embedded_credential_length
                  || pattern.pattern_distinctive_prefix
                in
                go end_pos
                  (if keep then
                     (start, end_pos, pattern.pattern_distinctive_prefix)
                     :: acc
                   else acc))
      in
      go 0 [])
    provider.provider_patterns
(* find_discoverable_credentials: registration needs a complete
   token -- the byte after the match must not continue it. *)
let find_discoverable_credentials provider value = List.filter
    (fun (_, end_pos, _) ->
      end_pos >= String.length value
      || (let byte = value.[end_pos] in
          not
            ((byte >= 'a' && byte <= 'z')
             || (byte >= 'A' && byte <= 'Z')
             || is_digit byte || byte = '_' || byte = '-')))
    (credential_matches provider value)
(* credential_value_match_ranges: known span forced to match with
   one byte of context on each side (known_value_matcher
   \A(?s:.)(?:pattern)(?s:.)\z), NUL padding at the edges. *)
let credential_value_match_ranges provider text credential = if credential = "" then []
  else
    let rec go offset acc = match find_sub_from text credential offset with
      | None -> List.rev acc
      | Some start ->
          let end_pos = start + String.length credential in
          let before = if start = 0 then "\x00" else String.make 1 text.[start - 1]
          in
          let after = if end_pos >= String.length text then "\x00"
            else String.make 1 text.[end_pos]
          in
          let context = before ^ credential ^ after in
          let matches = List.exists
              (fun pattern ->
                (* context = 1 byte + credential + 1 byte; the
                   pattern must cover exactly the credential span *)
                match
                  match_anchored_longest pattern.pattern_matcher context 1
                with
                | Some matched_end ->
                    matched_end = 1 + String.length credential
                | None -> false)
              provider.provider_patterns
          in
          if matches then go end_pos ((start, end_pos) :: acc)
          else go (start + 1) acc
    in
    go 0 []
let contains_strictly_embedded_pattern_match provider value = List.exists
    (fun pattern ->
      let rec go offset = match find_at pattern.pattern_matcher value offset with
        | None -> false
        | Some (start, end_pos) ->
            start > 0 || end_pos < String.length value
            || go (start + 1)
      in
      go 0)
    provider.provider_patterns
(* check_context_matches: budget charged text.len()+1 per pattern
   plus each suffix search, before examining it. *)
let check_context_matches provider text budget accept = let budget = ref budget in
  let charge amount = if !budget < amount then false
    else begin
      budget := !budget - amount;
      true
    end
  in
  let rec per_pattern = function
    | [] -> Some !budget
    | pattern :: rest ->
        if not (charge (String.length text + 1)) then None
        else if
          full_match pattern.pattern_full text
          && not (accept (0, String.length text))
        then None
        else
          let rec scan offset = if offset >= String.length text then per_pattern rest
            else if not (charge (String.length text - offset)) then None
            else
              match find_at pattern.pattern_matcher text offset with
              | None -> per_pattern rest
              | Some (start, _) -> (
                  match
                    match_anchored_longest pattern.pattern_matcher text
                      start
                  with
                  | None -> None
                  | Some end_pos ->
                      if not (accept (start, end_pos)) then None
                      else scan (start + 1))
          in
          scan 0
  in
  per_pattern provider.provider_patterns
(* Header translation (configured.rs): Bearer/token/Basic
   spellings verbatim, Header with configured prefix. *)
let b64_alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
let b64_encode s = let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i = if i < n then begin
      let b0 = Char.code s.[i] in
      let b1 = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf b64_alphabet.[b0 lsr 2];
      Buffer.add_char buf b64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf
          b64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
      else Buffer.add_char buf '=';
      if i + 2 < n then Buffer.add_char buf b64_alphabet.[b2 land 63]
      else Buffer.add_char buf '=';
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf
let header_value_valid value = String.for_all
    (fun c -> c = '\t' || (c >= ' ' && c <= '~'))
    value
let request_header_value_for_method provider method_ value = let rendered =
    match method_ with
    | Bearer -> "Bearer " ^ value
    | Token -> "token " ^ value
    | Basic -> "Basic " ^ b64_encode value
    | Header_auth ->
        Option.value provider.provider_config.config_prefix ~default:""
        ^ value
  in
  if header_value_valid rendered then Some rendered else None
let request_header_value provider value = List.find_map
    (fun method_ -> request_header_value_for_method provider method_ value)
    (auth_methods provider.provider_config)
let translate_request_headers provider headers expected replacement = let translated = ref [] in
  let push name value = if not (List.exists (fun (n, _) -> eq_ignore_case n name) !translated)
    then translated := !translated @ [ (name, value) ]
  in
  List.iter
    (fun method_ ->
      match method_ with
      | Bearer | Token | Basic -> (
          match
            List.find_opt
              (fun (name, _) -> eq_ignore_case name "authorization")
              headers
          with
          | None -> ()
          | Some (_, header) -> (
              match String.index_opt header ' ' with
              | None -> ()
              | Some split ->
                  let scheme = String.sub header 0 split in
                  let expected_scheme = match method_ with
                    | Bearer -> "bearer"
                    | Token -> "token"
                    | Basic -> "basic"
                    | Header_auth -> ""
                  in
                  if eq_ignore_case scheme expected_scheme then
                    (* translate_standard_request_header shape:
                       exact dummy occurrence replaced once *)
                    match find_sub_from header expected 0 with
                    | Some at ->
                        push "authorization"
                          (String.sub header 0 at ^ replacement
                           ^ String.sub header
                               (at + String.length expected)
                               (String.length header - at
                                - String.length expected))
                    | None -> ()))
      | Header_auth -> (
          match provider.provider_header with
          | None -> ()
          | Some header_name -> (
              match
                List.find_opt
                  (fun (name, _) -> eq_ignore_case name header_name)
                  headers
              with
              | None -> ()
              | Some (_, value) ->
                  let prefix = Option.value provider.provider_config.config_prefix
                      ~default:""
                  in
                  if value = prefix ^ expected then
                    let rendered = prefix ^ replacement in
                    if header_value_valid rendered then
                      push header_name rendered)))
    (auth_methods provider.provider_config);
  !translated
(* preserves_usable_auth_methods + dummy_value selection. *)
let preserves_usable_auth_methods provider real dummy = List.for_all
    (fun method_ ->
      if method_ = Basic
         && String.contains real ':' <> String.contains dummy ':'
      then false
      else
        match request_header_value_for_method provider method_ real with
        | None -> true
        | Some real_header -> (
            match request_header_value_for_method provider method_ dummy with
            | None -> false
            | Some dummy_header ->
                trim dummy_header = dummy_header
                &&
                let header_name = match method_ with
                  | Header_auth ->
                      Option.value provider.provider_header
                        ~default:"authorization"
                  | _ -> "authorization"
                in
                List.mem (header_name, real_header)
                  (translate_request_headers provider
                     [ (header_name, dummy_header) ]
                     dummy real)))
    (auth_methods provider.provider_config)
let configured_dummy_value ~next_int provider real = match
    List.find_opt
      (fun pattern -> full_match pattern.pattern_full real)
      provider.provider_patterns
  with
  | None -> None
  | Some pattern ->
      List.find_opt
        (fun candidate ->
          candidate <> real
          && preserves_usable_auth_methods provider real candidate)
        (pattern_candidates ~next_int pattern)
(* ---- 3. live table (credential_broker.rs / registry.rs /
   matching.rs / environment.rs) ---- *)
type host_binding = {
  binding_hosts : string list;
  binding_label : string;
}
let binding_matches_host binding host = List.exists
    (fun candidate ->
      candidate = "*"
      || eq_ignore_case candidate host
      || (starts_with ~prefix:"*." candidate
          && ends_with
               ~suffix:
                 (String.sub candidate 1 (String.length candidate - 1))
               (lower host)))
    binding.binding_hosts
type credential_record = {
  record_env_var : string;
  record_provider_id : string;
  mutable record_host_binding : host_binding;
  mutable record_additional_bindings : host_binding list;
  mutable record_fallback_bindings : host_binding list;
  record_environment_id : string option;
  record_real_value : string;
  record_dummy_value : string;
  record_source_values : string list;
}
let record_host_bindings record = record.record_host_binding :: record.record_additional_bindings
let belongs_to_environment record environment_id = record.record_environment_id = environment_id
(* observe_host_binding: invalidated binding clears history;
   otherwise the previous primary is retained as additional so
   concurrent commands sharing the dummy keep working. *)
let observe_host_binding ~invalidates record binding = if invalidates then begin
    record.record_additional_bindings <- [];
    record.record_fallback_bindings <- [];
    record.record_host_binding <- binding
  end
  else if record.record_host_binding <> binding then begin
    record.record_additional_bindings <-
      List.filter
        (fun existing -> existing <> binding)
        record.record_additional_bindings
      @ [ record.record_host_binding ];
    record.record_host_binding <- binding
  end
type credential_owner = {
  owner_env_var : string;
  owner_real_value : string;
}
type credential_alias = {
  alias_env_var : string;
  alias_dummy_value : string;
}
type broker_state = {
  mutable state_config_revision : int;
  mutable state_enabled : bool;
  mutable state_allow_local_binding : bool;
  mutable state_openai_api_host : string option;
  mutable state_configured_providers : configured_provider list;
  mutable state_credentials : credential_record list;
  mutable state_owners : credential_owner list;
  mutable state_aliases : credential_alias list;
}
let new_broker_state ~enabled = { state_config_revision = 0;
    state_enabled = enabled;
    state_allow_local_binding = false;
    state_openai_api_host = None;
    state_configured_providers = [];
    state_credentials = [];
    state_owners = [];
    state_aliases = [] }
type broker_config = {
  broker_enabled : bool;
  broker_openai_api_host : string option;
  broker_allow_local_binding : bool;
  broker_configured_providers : configured_provider list;
  broker_reset_provider_ids : string list;
}
(* configure(): revision bumps on any tracked change; toggling
   enabled clears credentials/owners/aliases; openai host change
   retains only non-reset providers; configured-provider change
   retains records whose provider instance survives. *)
let configure_broker state config = let changed =
    state.state_enabled <> config.broker_enabled
    || state.state_openai_api_host <> config.broker_openai_api_host
    || state.state_allow_local_binding <> config.broker_allow_local_binding
    || List.map (fun p -> p.provider_id) state.state_configured_providers
       <> List.map (fun p -> p.provider_id) config.broker_configured_providers
  in
  if changed then
    state.state_config_revision <- state.state_config_revision + 1;
  state.state_allow_local_binding <- config.broker_allow_local_binding;
  if state.state_enabled <> config.broker_enabled then begin
    state.state_enabled <- config.broker_enabled;
    state.state_credentials <- [];
    state.state_owners <- [];
    state.state_aliases <- []
  end;
  if state.state_openai_api_host <> config.broker_openai_api_host then begin
    state.state_openai_api_host <- config.broker_openai_api_host;
    state.state_credentials <-
      List.filter
        (fun record ->
          not (List.mem record.record_provider_id
                 config.broker_reset_provider_ids))
        state.state_credentials
  end;
  let surviving_ids = List.map (fun p -> p.provider_id) config.broker_configured_providers
  in
  state.state_credentials <-
    List.filter
      (fun record ->
        (* builtin records (no configured provider) always survive *)
        List.mem record.record_provider_id surviving_ids
        || not
             (List.exists
                (fun p -> p.provider_id = record.record_provider_id)
                state.state_configured_providers))
      state.state_credentials;
  state.state_configured_providers <- config.broker_configured_providers
let env_key_matches ~on_windows candidate expected = if on_windows then eq_ignore_case candidate expected
  else candidate = expected
let env_value ~on_windows env key = List.find_map
    (fun (candidate, value) ->
      if env_key_matches ~on_windows candidate key then Some value
      else None)
    env
let set_env_value ~on_windows env key value = let env =
    if on_windows then
      List.filter
        (fun (candidate, _) ->
          not (env_key_matches ~on_windows candidate key))
        env
    else List.filter (fun (candidate, _) -> candidate <> key) env
  in
  env @ [ (key, value) ]
let remove_env_value ~on_windows key env = List.filter
    (fun (candidate, _) ->
      not (env_key_matches ~on_windows candidate key))
    env
let remember_credential_owner state env_var real_value = if
    not
      (List.exists
         (fun owner ->
           owner.owner_env_var = env_var
           && owner.owner_real_value = real_value)
         state.state_owners)
  then
    state.state_owners <-
      state.state_owners
      @ [ { owner_env_var = env_var; owner_real_value = real_value } ]
let observe_credential_owners state ~provider_env_keys env = List.iter
    (fun key ->
      match env_value ~on_windows:false env key with
      | Some value when value <> "" ->
          remember_credential_owner state key value
      | _ -> ())
    provider_env_keys
(* register(): same env/provider/real/environment identity reuses
   the existing dummy; a dummy colliding with another record's
   real or dummy value is refused. *)
let register_credential state record = match
    List.find_opt
      (fun existing ->
        existing.record_env_var = record.record_env_var
        && existing.record_provider_id = record.record_provider_id
        && existing.record_real_value = record.record_real_value
        && existing.record_environment_id
           = record.record_environment_id)
      state.state_credentials
  with
  | Some existing -> Ok existing.record_dummy_value
  | None ->
      if
        List.exists
          (fun existing ->
            existing.record_dummy_value = record.record_dummy_value
            || existing.record_real_value = record.record_dummy_value)
          state.state_credentials
      then Error "generated dummy collides with a registered credential"
      else begin
        state.state_credentials <-
          state.state_credentials @ [ record ];
        Ok record.record_dummy_value
      end
let is_dummy_value state value = List.exists
    (fun record -> record.record_dummy_value = value)
    state.state_credentials
  || List.exists
       (fun alias -> alias.alias_dummy_value = value)
       state.state_aliases
(* safe_redaction_marker: "[redacted]" unless a registered value
   is contained in it or a configured pattern matches inside it,
   in which case the empty marker fails closed. *)
let safe_redaction_marker state = let in_marker value =
    value <> "" && contains_sub redacted_marker value
  in
  let collides = List.exists (fun owner -> in_marker owner.owner_real_value)
      state.state_owners
    || List.exists
         (fun record ->
           in_marker record.record_real_value
           || in_marker record.record_dummy_value)
         state.state_credentials
    || List.exists
         (fun provider ->
           check_context_matches provider redacted_marker
             (String.length redacted_marker + 1)
             (fun _ -> false)
           = None)
         state.state_configured_providers
  in
  if collides then "" else redacted_marker
(* value_match_ranges (registry.rs): exact value, builtin-shaped
   embedded (>= MIN_EMBEDDED or builtin provider), configured
   known-value ranges with operational-path filtering injected,
   plus generated-alias dummy ranges sorted/deduped. *)
let value_match_ranges ~is_builtin_shaped ~is_operational_path record
    text value = let literal_ranges () =
    let rec go offset acc = match find_sub_from text value offset with
      | None -> List.rev acc
      | Some start -> go (start + 1) ((start, start + String.length value) :: acc)
    in
    if value = "" then [] else go 0 []
  in
  let ranges = if text = value then [ (0, String.length text) ]
    else if
      is_builtin_shaped record.record_real_value
      || String.length value >= min_embedded_credential_length
    then literal_ranges ()
    else
      List.filter
        (fun (start, end_pos) ->
          String.length value >= min_embedded_credential_length
          || not (is_operational_path text start end_pos))
        (literal_ranges ())
  in
  List.sort compare ranges
(* known_credential_matches + mask_known_credentials
   (matching.rs): longest spans win, overlaps dropped. *)
let mask_known_credentials state text = let spans =
    List.concat_map
      (fun record ->
        value_match_ranges ~is_builtin_shaped:(fun _ -> false)
          ~is_operational_path:(fun _ _ _ -> false)
          record text record.record_real_value
        |> List.map (fun span -> (span, record)))
      state.state_credentials
    |> List.sort (fun ((a_start, a_end), _) ((b_start, b_end), _) ->
           if a_start <> b_start then compare a_start b_start
           else compare (b_end - b_start) (a_end - a_start))
  in
  let marker = safe_redaction_marker state in
  let buf = Buffer.create (String.length text) in
  let cursor = ref 0 in
  List.iter
    (fun ((start, end_pos), _) ->
      if start >= !cursor then begin
        Buffer.add_string buf
          (String.sub text !cursor (start - !cursor));
        Buffer.add_string buf marker;
        cursor := end_pos
      end)
    spans;
  Buffer.add_string buf
    (String.sub text !cursor (String.length text - !cursor));
  Buffer.contents buf
(* virtualize_env core: disabled strips both marker keys;
   enabled sets ACTIVE=1, replaces registered real values with
   dummies in every env value, and rewrites the brokered marker
   as sorted/deduped JSON pairs incl. "@alias:" entries
   (environment.rs update_brokered_credentials_marker). *)
let json_escape s = let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 32 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf
let brokered_marker_json pairs = "["
  ^ String.concat ","
      (List.map
         (fun (key, value) ->
           Printf.sprintf "[\"%s\",\"%s\"]" (json_escape key)
             (json_escape value))
         pairs)
  ^ "]"
let update_brokered_credentials_marker state env = let present =
    List.filter
      (fun record ->
        List.exists
          (fun (key, value) ->
            key <> credential_broker_active_env_key
            && key <> brokered_credentials_env_key
            && (value = record.record_dummy_value
                || contains_sub value record.record_dummy_value))
          env)
      state.state_credentials
  in
  let pairs = List.map
      (fun record -> (record.record_env_var, record.record_dummy_value))
      present
    @ List.concat_map
        (fun alias ->
          List.filter_map
            (fun record ->
              if
                alias.alias_dummy_value = record.record_dummy_value
                || contains_sub alias.alias_dummy_value
                     record.record_dummy_value
              then
                Some
                  ( brokered_credential_alias_marker_prefix
                    ^ alias.alias_env_var,
                    record.record_dummy_value )
              else None)
            present)
        state.state_aliases
  in
  let pairs = List.sort_uniq compare pairs in
  set_env_value ~on_windows:false env brokered_credentials_env_key
    (brokered_marker_json pairs)
let virtualize_env state env = if not state.state_enabled then
    env
    |> remove_env_value ~on_windows:false credential_broker_active_env_key
    |> remove_env_value ~on_windows:false brokered_credentials_env_key
  else
    let env = set_env_value ~on_windows:false env
        credential_broker_active_env_key "1"
    in
    let env = List.map
        (fun (key, value) ->
          if
            key = credential_broker_active_env_key
            || key = brokered_credentials_env_key
          then (key, value)
          else
            ( key,
              List.fold_left
                (fun acc record ->
                  replace_all acc ~from:record.record_real_value
                    ~into:record.record_dummy_value)
                value state.state_credentials ))
        env
    in
    update_brokered_credentials_marker state env
(* restore_child_env: dummy -> real except alias-owned keys,
   which keep the dummy (the alias's own credential). *)
let restore_child_env state env = List.map
    (fun (key, value) ->
      if
        List.exists
          (fun alias ->
            alias.alias_env_var = key && alias.alias_dummy_value = value)
          state.state_aliases
      then (key, value)
      else
        ( key,
          List.fold_left
            (fun acc record ->
              replace_all acc ~from:record.record_dummy_value
                ~into:record.record_real_value)
            value state.state_credentials ))
    env
(* select_credentials (registry.rs): destination host normalized
   via Codex_domain_matcher, translated matches deduped, a second
   distinct translation for one header makes it ambiguous and
   drops it (Basic field merge is the one exception, injected
   here as merge_basic). *)
let select_credentials ~translate ~merge_basic state headers destination
    environment_id = let host =
    match find_sub_from destination "://" 0 with
    | Some at ->
        let rest = String.sub destination (at + 3)
            (String.length destination - at - 3)
        in
        let authority = match String.index_opt rest '/' with
          | Some slash -> String.sub rest 0 slash
          | None -> rest
        in
        Dm.normalize_host authority
    | None -> Dm.normalize_host destination
  in
  let matching = List.filter
      (fun record ->
        belongs_to_environment record environment_id
        && List.exists
             (fun binding -> binding_matches_host binding host)
             (record_host_bindings record))
      state.state_credentials
  in
  let translated = List.concat_map
      (fun record ->
        List.concat_map
          (fun candidate ->
            if
              candidate.record_provider_id = record.record_provider_id
              && candidate.record_real_value = record.record_real_value
            then
              translate headers candidate.record_dummy_value
                record.record_real_value
              |> List.map (fun (name, value) -> (record, name, value))
            else [])
          matching)
      matching
  in
  let selected = ref [] in
  let ambiguous = ref [] in
  List.iter
    (fun ((record, name, value) as entry) ->
      if List.mem name !ambiguous then ()
      else
        match
          List.find_opt (fun (_, n, _) -> n = name) !selected
        with
        | None -> selected := !selected @ [ entry ]
        | Some (existing_record, _, existing_value) ->
            if
              existing_record.record_provider_id
              = record.record_provider_id
              && existing_record.record_real_value
                 = record.record_real_value
              && existing_value = value
            then ()
            else
              match merge_basic headers existing_value value with
              | Some merged when eq_ignore_case name "authorization" ->
                  selected := List.map
                      (fun ((_r, n, _v) as e) ->
                        if n = name then (record, n, merged) else e)
                      !selected;
                  ignore existing_record
              | _ ->
                  selected := List.filter (fun (_, n, _) -> n <> name) !selected;
                  ambiguous := name :: !ambiguous)
    translated;
  !selected
(* ---- differential scan registry extension 360-374 ---- *)
type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}
let differential_surfaces_credential_broker_live = let entry surface_id surface_name surface_upstream =
    { surface_id;
      surface_name;
      surface_upstream;
      surface_module = "codex_credential_broker_live_table";
      surface_verdict = "not-run" }
  in
  [ entry 360 "regex parse classes escapes flags quantifier bounds" "network-proxy/src/credential_broker/configured.rs";
    entry 361 "regex leftmost search greedy lazy alternation order" "network-proxy/src/credential_broker/configured.rs";
    entry 362 "regex anchored longest match pikevm all kind" "network-proxy/src/credential_broker/configured.rs";
    entry 363 "prepare pattern discovery greedy anchor look stripping" "network-proxy/src/credential_broker/configured.rs";
    entry 364 "prepare pattern ascii dummy class intersect literal fail" "network-proxy/src/credential_broker/configured.rs";
    entry 365 "configured provider compile validation order wordings" "network-proxy/src/credential_broker/configured.rs";
    entry 366 "dummy candidates attempts length nul full match filter" "network-proxy/src/credential_broker/configured.rs";
    entry 367 "credential matches distinctive prefix complete token gate" "network-proxy/src/credential_broker/configured.rs";
    entry 368 "known value match ranges context byte boundaries" "network-proxy/src/credential_broker/configured.rs";
    entry 369 "check context matches budget charge before examine" "network-proxy/src/credential_broker/configured.rs";
    entry 370 "broker configure revision clear retain provider arms" "network-proxy/src/credential_broker.rs";
    entry 371 "virtualize env active marker dummy replacement alias pairs" "network-proxy/src/credential_broker/environment.rs";
    entry 372 "restore child env alias dummy retention" "network-proxy/src/credential_broker.rs";
    entry 373 "select credentials ambiguous header drop basic merge" "network-proxy/src/credential_broker/registry.rs";
    { surface_id = 374;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_credential_broker_live_table";
      surface_verdict = "not-run" } ]
let differential_credential_broker_live_count = List.length differential_surfaces_credential_broker_live
let credential_broker_live_table_hold = differential_credential_broker_live_count = 15
  && (match parse_regex "sk-[A-Za-z0-9]{8,}" with
      | Ok ast -> full_match ast "sk-abcdefgh"
      | Error _ -> false)
  && (match parse_regex "a|ab" with
      | Ok ast -> match_anchored_longest ast "ab" 0 = Some 2
      | Error _ -> false)
  && safe_redaction_marker (new_broker_state ~enabled:true)
     = redacted_marker
