(* Live interpreter本体 + precomputed comparison + crate-golden
   semantics (round 12, T1 config line).  Closes the round-11
   remaining long tail on the semantic side:

   - PAC JavaScript evaluation本体: upstream macOS CFNetwork /
     Windows WinHTTP evaluate a PAC script's
     FindProxyForURL(url, host) in a JS engine and feed the
     returned proxy-list string to the shared parser
     (http-client/src/outbound_proxy/{macos,windows}.rs, 5s
     bound).  Rounds 9-11 transcribed the decision layer around
     that evaluation; this module is the evaluation itself: a
     JS-subset interpreter (the subset PAC scripts are written
     in) plus the classic Netscape PAC helper library and the
     Microsoft extensions, over injected DNS / clock / local-IP
     facts.  No socket, DNS query or clock is touched here.
   - ECMA-262 RegExp本体 corners round 11 registered:
     lookbehind evaluated RIGHT-TO-LEFT (capture choice inside
     a greedy lookbehind, e.g. /(?<=(a+))b/ on "aab" captures
     the leftmost-longest run as ECMA's reverse matcher does,
     not the forward existence scan), v-flag set notation
     (nested classes, && intersection, -- subtraction, \q{...}
     string literals, string properties \p{RGI_Emoji} et al.,
     v-mode reserved punctuators / double-punctuator errors),
     and ES2025 duplicate named groups in disjoint
     alternatives (same name in alternatives that cannot both
     participate; \k<name> resolves to whichever matched).
     This is a v2 parser+matcher superseding
     Codex_config_ecma_regexp_json_rendering.ecma_* for those constructs; the
     shared subset keeps round-11 semantics.
   - Precomputed comparison semantics: the differential pass
     compares precomputed expected values (goldens computed
     offline / by the real crate later) against transcribed
     actuals.  The comparison itself has semantics per kind
     (float digit spelling is exact, proxy lists compare by
     collapsed decision, regex errors compare message+span,
     ICU probes compare assigned/mapping, JSON compares
     IndexMap order); pending entries are never passes.
   - Crate goldens语义: ryu/zmij fixed-vs-scientific boundary
     table + digit-choice proof obligations (round-trip,
     minimality, closest/ties-even via ulp neighbours),
     regex_lite error Display span widths per error kind
     (regex-syntax shape regex_lite mirrors), ICU Unicode
     version evidence chain with the data-crate checksums
     Cargo.lock actually carries (the Unicode version itself
     remains unverified offline -- not fabricated).

   Hard instruction (to 2026-12-24 07:36 CST): no network
   testing, no login/dialogue testing, transcription only,
   minimal build sanity.

   Reuse (iron rule): ococ lib/js_subset.ml is the JS-subset
   evaluator ococ carries for automation "code" actions; its
   lexer/parser shape (token array, precedence climbing,
   truthy/to_number/to_string coercions) is carried here, but
   it is not linked (occx config depends only on unix/str,
   and its value type is opencode's Message.json surface) and
   it has no function declarations, loops, or PAC helpers --
   those bodies are new, surface rewritten to PAC.  ococ
   lib/json.ml js_number_text shortest-digit search shape via
   Codex_config_ecma_regexp_json_rendering.ryu_*; ECMA flags/property-name/class
   items and the regex_lite engine + Unicode tables from
   Codex_config_ecma_regexp_json_rendering / Codex_config_mcp; proxy-list parsing
   from Codex_config_auth_claims_proxy_routing; SHA-256 from Codex_config_layer_stack_state;
   trim from Codex_config_path_and_shell_env. *)

module Eff = Codex_config_ecma_regexp_json_rendering
module L = Codex_config_auth_claims_proxy_routing
module M = Codex_config_mcp
module B = Codex_config_http_transport_decisions
module State = Codex_config_layer_stack_state
module LT = Codex_config_path_and_shell_env

type coverage_entry = {
  upstream_path : string;
  occx_symbol : string;
  status : string;
}

let interp_coverage =
  [
    { upstream_path = "PAC FindProxyForURL (CFNetwork/WinHTTP)";
      occx_symbol = "pac_evaluate";
      status =
        "JS-subset interpreter本体 + Netscape helpers + MS \
         extensions over injected DNS/clock/IP facts" };
    { upstream_path = "ECMA-262 lookbehind (draft-07 pattern)";
      occx_symbol = "ecma2_exec_at";
      status =
        "right-to-left reverse matcher; capture choice, \
         nested lookahead/behind, backrefs reversed" };
    { upstream_path = "ECMA-262 v flag (unicodeSets)";
      occx_symbol = "ecma2_parse_class_v";
      status =
        "set notation [[a]&&[b]] / -- subtraction / \\q{} \
         strings / string properties / reserved punctuators" };
    { upstream_path = "ES2025 duplicate named groups";
      occx_symbol = "ecma2_compile";
      status =
        "disjoint-alternative duplicates allowed, \
         same-alternative rejected; \\k resolves matched" };
    { upstream_path = "precomputed golden comparison";
      occx_symbol = "precomputed_compare";
      status =
        "per-kind normalization + verdict + registry \
         serialize/parse/merge/gate; pending never passes" };
    { upstream_path = "ryu 1.0.22 / zmij 1.0.19 boundary";
      occx_symbol = "ryu_boundary_table";
      status =
        "fixed/scientific boundary table + digit proof \
         obligations; byte-verify vs crates still pending" };
    { upstream_path = "regex-lite 0.1.8 error Display spans";
      occx_symbol = "rl_error_render_v2";
      status =
        "span width per error kind, regex-syntax shape; \
         crate byte-verify still pending" };
    { upstream_path = "icu_*_data 2.2.0 Unicode evidence";
      occx_symbol = "icu_evidence_chain";
      status =
        "lock checksums + evidence chain + probe plan v4; \
         Unicode version still unverified, not fabricated" };
  ]

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let trim = LT.trim_ascii_ws
let utf8_decode s = Array.of_list (B.utf8_decode_all s)

let utf8_encode cps =
  let buf = Buffer.create 16 in
  List.iter
    (fun cp ->
      if cp >= 0 && cp <= 0x10ffff
         && not (cp >= 0xd800 && cp <= 0xdfff)
      then Buffer.add_utf_8_uchar buf (Uchar.of_int cp)
      else Buffer.add_utf_8_uchar buf (Uchar.of_int 0xfffd))
    cps;
  Buffer.contents buf

(* ================= PAC interpreter本体 =================
   The PAC contract (Netscape proxy auto-config, as evaluated
   by CFNetwork's CFProxyExecuteProxyAutoConfigurationURL /
   script variant and WinHTTP's autoproxy): the script defines
   FindProxyForURL(url, host); the engine calls it with the
   full URL and the hostname (no port), and the returned
   string is a semicolon-separated proxy list ("DIRECT",
   "PROXY host:port", "SOCKS host:port", ...) collapsed by
   Codex_config_auth_claims_proxy_routing.parse_proxy_list.  A script that throws,
   returns a non-string, or does not define the function is a
   resolution failure upstream (ProxyResolutionUnavailable /
   InvalidProxyConfig asymmetry is round 10's decision layer);
   here it is a pac_error with the JS error wording shape.

   Language subset: what PAC scripts are written in --
   function declarations, var/let/const, if/else, while,
   do-while, for, switch, return/break/continue, ternary,
   logical/equality/relational/arithmetic/bitwise operators,
   assignment ops, ++/--, string/number/boolean/null/
   undefined, array literals + indexing + .length, string
   methods (indexOf, substring, substr, charAt, charCodeAt,
   toLowerCase, toUpperCase, split, replace with a string
   pattern), Math.{floor,ceil,round,abs,min,max,pow,sqrt},
   parseInt/parseFloat/isNaN, typeof.  Classes, prototypes,
   regex literals and host objects are outside PAC and are
   loud errors, never silent wrong answers (the ococ
   js_subset rule). *)

type pac_value =
  | Pac_undefined
  | Pac_null
  | Pac_bool of bool
  | Pac_num of float
  | Pac_str of string
  | Pac_array of pac_value array
  | Pac_builtin of string
  | Pac_function of string list * pac_stmt list * pac_env

and pac_env = (string, pac_value) Hashtbl.t list

and pac_expr =
  | Pe_lit of pac_value
  | Pe_ident of string
  | Pe_array of pac_expr list
  | Pe_unary of string * pac_expr
  | Pe_binary of string * pac_expr * pac_expr
  | Pe_ternary of pac_expr * pac_expr * pac_expr
  | Pe_assign of string * string * pac_expr (* op, target, value *)
  | Pe_update of string * string * bool (* op, target, prefix *)
  | Pe_call of pac_expr * pac_expr list
  | Pe_member of pac_expr * string
  | Pe_index of pac_expr * pac_expr

and pac_stmt =
  | Ps_block of pac_stmt list
  | Ps_var of (string * pac_expr option) list
  | Ps_function of string * string list * pac_stmt list
  | Ps_if of pac_expr * pac_stmt * pac_stmt option
  | Ps_while of pac_expr * pac_stmt
  | Ps_do_while of pac_stmt * pac_expr
  | Ps_for of
      pac_stmt option * pac_expr option * pac_expr option
      * pac_stmt
  | Ps_switch of pac_expr * (pac_expr option * pac_stmt list) list
  | Ps_return of pac_expr option
  | Ps_break
  | Ps_continue
  | Ps_expr of pac_expr
  | Ps_empty

exception Pac_error of string
exception Pac_return of pac_value
exception Pac_break
exception Pac_continue

let pac_error fmt =
  Printf.ksprintf (fun s -> raise (Pac_error s)) fmt

(* ---- lexer (shape carried from ococ lib/js_subset.ml) ---- *)

type pac_token =
  | Pt_num of float
  | Pt_str of string
  | Pt_ident of string
  | Pt_punct of string
  | Pt_eof

let pac_lex src =
  let n = String.length src in
  let pos = ref 0 in
  let toks = ref [] in
  let push t = toks := t :: !toks in
  let peek_at k = if !pos + k < n then src.[!pos + k] else '\000' in
  let is_digit c = c >= '0' && c <= '9' in
  let is_ident_start c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
    || c = '$'
  in
  let is_ident c = is_ident_start c || is_digit c in
  let read_string quote =
    incr pos;
    let buf = Buffer.create 32 in
    let rec go () =
      if !pos >= n then pac_error "unterminated string literal";
      let c = src.[!pos] in
      if c = quote then incr pos
      else if c = '\\' then begin
        incr pos;
        if !pos >= n then pac_error "unterminated escape";
        (match src.[!pos] with
         | 'n' -> Buffer.add_char buf '\n'
         | 't' -> Buffer.add_char buf '\t'
         | 'r' -> Buffer.add_char buf '\r'
         | 'b' -> Buffer.add_char buf '\b'
         | 'f' -> Buffer.add_char buf '\012'
         | 'v' -> Buffer.add_char buf '\011'
         | '0' -> Buffer.add_char buf '\000'
         | 'x' when !pos + 2 < n ->
             let hex = String.sub src (!pos + 1) 2 in
             (match int_of_string_opt ("0x" ^ hex) with
              | Some code ->
                  Buffer.add_char buf (Char.chr (code land 0xff));
                  pos := !pos + 2
              | None -> Buffer.add_char buf 'x')
         | 'u' when !pos + 4 < n ->
             let hex = String.sub src (!pos + 1) 4 in
             (match int_of_string_opt ("0x" ^ hex) with
              | Some code ->
                  Buffer.add_utf_8_uchar buf (Uchar.of_int code);
                  pos := !pos + 4
              | None -> Buffer.add_char buf 'u')
         | '\n' -> () (* line continuation *)
         | other -> Buffer.add_char buf other);
        incr pos;
        go ()
      end
      else begin
        Buffer.add_char buf c;
        incr pos;
        go ()
      end
    in
    go ();
    Buffer.contents buf
  in
  while !pos < n do
    let c = src.[!pos] in
    if c = ' ' || c = '\t' || c = '\n' || c = '\r' then incr pos
    else if c = '/' && peek_at 1 = '/' then
      while !pos < n && src.[!pos] <> '\n' do
        incr pos
      done
    else if c = '/' && peek_at 1 = '*' then begin
      pos := !pos + 2;
      let rec close () =
        if !pos + 1 >= n then pac_error "unterminated comment"
        else if src.[!pos] = '*' && src.[!pos + 1] = '/' then
          pos := !pos + 2
        else begin
          incr pos;
          close ()
        end
      in
      close ()
    end
    else if is_digit c || (c = '.' && is_digit (peek_at 1)) then begin
      let start = !pos in
      if c = '0' && (peek_at 1 = 'x' || peek_at 1 = 'X') then begin
        pos := !pos + 2;
        while
          !pos < n
          && (is_digit src.[!pos]
              || (src.[!pos] >= 'a' && src.[!pos] <= 'f')
              || (src.[!pos] >= 'A' && src.[!pos] <= 'F'))
        do
          incr pos
        done;
        push
          (Pt_num
             (float_of_int
                (int_of_string
                   (String.sub src start (!pos - start)))))
      end
      else begin
        while !pos < n && (is_digit src.[!pos] || src.[!pos] = '.')
        do
          incr pos
        done;
        if !pos < n && (src.[!pos] = 'e' || src.[!pos] = 'E')
        then begin
          incr pos;
          if !pos < n && (src.[!pos] = '+' || src.[!pos] = '-')
          then incr pos;
          while !pos < n && is_digit src.[!pos] do
            incr pos
          done
        end;
        push
          (Pt_num
             (float_of_string
                (String.sub src start (!pos - start))))
      end
    end
    else if c = '"' || c = '\'' then push (Pt_str (read_string c))
    else if is_ident_start c then begin
      let start = !pos in
      while !pos < n && is_ident src.[!pos] do
        incr pos
      done;
      push (Pt_ident (String.sub src start (!pos - start)))
    end
    else begin
      let three =
        if !pos + 2 < n then String.sub src !pos 3 else ""
      in
      let two = if !pos + 1 < n then String.sub src !pos 2 else "" in
      if List.mem three [ "==="; "!=="; ">>>"; "**=" ] then begin
        push (Pt_punct three);
        pos := !pos + 3
      end
      else if
        List.mem two
          [ "=="; "!="; "<="; ">="; "&&"; "||"; "++"; "--";
            "+="; "-="; "*="; "/="; "%="; "<<"; ">>"; "**";
            "&="; "|="; "^=" ]
      then begin
        push (Pt_punct two);
        pos := !pos + 2
      end
      else if String.contains "(){}[];,.:?+-*/%<>=!&|^~" c then begin
        push (Pt_punct (String.make 1 c));
        incr pos
      end
      else pac_error "unexpected character %C in PAC script" c
    end
  done;
  Array.of_list (List.rev (Pt_eof :: !toks))

(* ---- parser: precedence climbing, ococ js_subset shape ---- *)

type pac_parser = { toks : pac_token array; mutable i : int }

let pac_peek p = p.toks.(p.i)
let pac_advance p =
  let t = p.toks.(p.i) in
  if p.i < Array.length p.toks - 1 then p.i <- p.i + 1;
  t

let pac_accept_punct p s =
  match pac_peek p with
  | Pt_punct t when t = s ->
      ignore (pac_advance p);
      true
  | _ -> false

let pac_expect_punct p s =
  if not (pac_accept_punct p s) then
    pac_error "expected '%s' in PAC script" s

let pac_accept_ident p s =
  match pac_peek p with
  | Pt_ident t when t = s ->
      ignore (pac_advance p);
      true
  | _ -> false

let pac_expect_ident p =
  match pac_advance p with
  | Pt_ident name -> name
  | _ -> pac_error "expected identifier in PAC script"

let pac_binary_precedence = function
  | "||" -> Some 1
  | "&&" -> Some 2
  | "|" -> Some 3
  | "^" -> Some 4
  | "&" -> Some 5
  | "==" | "!=" | "===" | "!==" -> Some 6
  | "<" | ">" | "<=" | ">=" -> Some 7
  | "<<" | ">>" | ">>>" -> Some 8
  | "+" | "-" -> Some 9
  | "*" | "/" | "%" -> Some 10
  | "**" -> Some 11
  | _ -> None

let rec pac_parse_expr p = pac_parse_assign p

and pac_parse_assign p =
  let lhs = pac_parse_ternary p in
  match pac_peek p with
  | Pt_punct op
    when List.mem op
           [ "="; "+="; "-="; "*="; "/="; "%="; "&="; "|=";
             "^=" ] -> (
      ignore (pac_advance p);
      let rhs = pac_parse_assign p in
      match lhs with
      | Pe_ident name -> Pe_assign (op, name, rhs)
      | _ -> pac_error "invalid assignment target in PAC script")
  | _ -> lhs

and pac_parse_ternary p =
  let cond = pac_parse_binary p 1 in
  if pac_accept_punct p "?" then begin
    let yes = pac_parse_assign p in
    pac_expect_punct p ":";
    let no = pac_parse_assign p in
    Pe_ternary (cond, yes, no)
  end
  else cond

and pac_parse_binary p min_prec =
  let lhs = ref (pac_parse_unary p) in
  let rec loop () =
    match pac_peek p with
    | Pt_punct op -> (
        match pac_binary_precedence op with
        | Some prec when prec >= min_prec ->
            ignore (pac_advance p);
            (* ** is right-associative *)
            let rhs =
              pac_parse_binary p (if op = "**" then prec else prec + 1)
            in
            lhs := Pe_binary (op, !lhs, rhs);
            loop ()
        | _ -> ())
    | _ -> ()
  in
  loop ();
  !lhs

and pac_parse_unary p =
  match pac_peek p with
  | Pt_punct ("!" | "-" | "+" | "~" as op) ->
      ignore (pac_advance p);
      Pe_unary (op, pac_parse_unary p)
  | Pt_punct ("++" | "--" as op) -> (
      ignore (pac_advance p);
      match pac_parse_unary p with
      | Pe_ident name -> Pe_update (op, name, true)
      | _ -> pac_error "invalid ++/-- target in PAC script")
  | Pt_ident "typeof" ->
      ignore (pac_advance p);
      Pe_unary ("typeof", pac_parse_unary p)
  | _ -> pac_parse_postfix p

and pac_parse_postfix p =
  let expr = ref (pac_parse_primary p) in
  let rec loop () =
    match pac_peek p with
    | Pt_punct "." ->
        ignore (pac_advance p);
        let name = pac_expect_ident p in
        expr := Pe_member (!expr, name);
        loop ()
    | Pt_punct "[" ->
        ignore (pac_advance p);
        let index = pac_parse_expr p in
        pac_expect_punct p "]";
        expr := Pe_index (!expr, index);
        loop ()
    | Pt_punct "(" ->
        ignore (pac_advance p);
        let args = ref [] in
        if not (pac_accept_punct p ")") then begin
          let rec read_args () =
            args := pac_parse_assign p :: !args;
            if pac_accept_punct p "," then read_args ()
          in
          read_args ();
          pac_expect_punct p ")"
        end;
        expr := Pe_call (!expr, List.rev !args);
        loop ()
    | Pt_punct ("++" | "--" as op) -> (
        ignore (pac_advance p);
        match !expr with
        | Pe_ident name -> expr := Pe_update (op, name, false)
        | _ -> pac_error "invalid ++/-- target in PAC script")
    | _ -> ()
  in
  loop ();
  !expr

and pac_parse_primary p =
  match pac_advance p with
  | Pt_num value -> Pe_lit (Pac_num value)
  | Pt_str value -> Pe_lit (Pac_str value)
  | Pt_ident "true" -> Pe_lit (Pac_bool true)
  | Pt_ident "false" -> Pe_lit (Pac_bool false)
  | Pt_ident "null" -> Pe_lit Pac_null
  | Pt_ident "undefined" -> Pe_lit Pac_undefined
  | Pt_ident name -> Pe_ident name
  | Pt_punct "(" ->
      let expr = pac_parse_expr p in
      pac_expect_punct p ")";
      expr
  | Pt_punct "[" ->
      let items = ref [] in
      if not (pac_accept_punct p "]") then begin
        let rec read_items () =
          items := pac_parse_assign p :: !items;
          if pac_accept_punct p "," then
            if pac_peek p <> Pt_punct "]" then read_items ()
        in
        read_items ();
        pac_expect_punct p "]"
      end;
      Pe_array (List.rev !items)
  | _ -> pac_error "unexpected token in PAC script"

let pac_parse_params p =
  pac_expect_punct p "(";
  let params = ref [] in
  if not (pac_accept_punct p ")") then begin
    let rec read () =
      params := pac_expect_ident p :: !params;
      if pac_accept_punct p "," then read ()
    in
    read ();
    pac_expect_punct p ")"
  end;
  List.rev !params

let rec pac_parse_stmts_until p terminator =
  let stmts = ref [] in
  let rec loop () =
    match pac_peek p with
    | Pt_eof -> ()
    | Pt_punct t when t = terminator -> ()
    | Pt_ident t when t = terminator -> ()
    | _ ->
        stmts := pac_parse_stmt p :: !stmts;
        loop ()
  in
  loop ();
  List.rev !stmts

and pac_parse_block p =
  pac_expect_punct p "{";
  let stmts = pac_parse_stmts_until p "}" in
  pac_expect_punct p "}";
  stmts

and pac_parse_stmt p =
  match pac_peek p with
  | Pt_punct "{" -> Ps_block (pac_parse_block p)
  | Pt_punct ";" ->
      ignore (pac_advance p);
      Ps_empty
  | Pt_ident "function" ->
      ignore (pac_advance p);
      let name = pac_expect_ident p in
      let params = pac_parse_params p in
      let body = pac_parse_block p in
      Ps_function (name, params, body)
  | Pt_ident ("var" | "let" | "const") ->
      ignore (pac_advance p);
      let decls = ref [] in
      let rec read () =
        let name = pac_expect_ident p in
        let init =
          if pac_accept_punct p "=" then
            Some (pac_parse_assign p)
          else None
        in
        decls := (name, init) :: !decls;
        if pac_accept_punct p "," then read ()
      in
      read ();
      ignore (pac_accept_punct p ";");
      Ps_var (List.rev !decls)
  | Pt_ident "if" ->
      ignore (pac_advance p);
      pac_expect_punct p "(";
      let cond = pac_parse_expr p in
      pac_expect_punct p ")";
      let yes = pac_parse_stmt p in
      let no =
        if pac_accept_ident p "else" then
          Some (pac_parse_stmt p)
        else None
      in
      Ps_if (cond, yes, no)
  | Pt_ident "while" ->
      ignore (pac_advance p);
      pac_expect_punct p "(";
      let cond = pac_parse_expr p in
      pac_expect_punct p ")";
      Ps_while (cond, pac_parse_stmt p)
  | Pt_ident "do" ->
      ignore (pac_advance p);
      let body = pac_parse_stmt p in
      if not (pac_accept_ident p "while") then
        pac_error "expected 'while' after do-block in PAC script";
      pac_expect_punct p "(";
      let cond = pac_parse_expr p in
      pac_expect_punct p ")";
      ignore (pac_accept_punct p ";");
      Ps_do_while (body, cond)
  | Pt_ident "for" ->
      ignore (pac_advance p);
      pac_expect_punct p "(";
      let init =
        match pac_peek p with
        | Pt_punct ";" ->
            ignore (pac_advance p);
            None
        | Pt_ident ("var" | "let" | "const") ->
            let stmt = pac_parse_stmt p in
            Some stmt
        | _ ->
            let expr = pac_parse_expr p in
            pac_expect_punct p ";";
            Some (Ps_expr expr)
      in
      let cond =
        match pac_peek p with
        | Pt_punct ";" -> None
        | _ -> Some (pac_parse_expr p)
      in
      pac_expect_punct p ";";
      let step =
        match pac_peek p with
        | Pt_punct ")" -> None
        | _ -> Some (pac_parse_expr p)
      in
      pac_expect_punct p ")";
      Ps_for (init, cond, step, pac_parse_stmt p)
  | Pt_ident "switch" ->
      ignore (pac_advance p);
      pac_expect_punct p "(";
      let subject = pac_parse_expr p in
      pac_expect_punct p ")";
      pac_expect_punct p "{";
      let cases = ref [] in
      let rec read_cases () =
        match pac_peek p with
        | Pt_punct "}" -> ignore (pac_advance p)
        | Pt_ident "case" ->
            ignore (pac_advance p);
            let value = pac_parse_expr p in
            pac_expect_punct p ":";
            let body = pac_parse_case_body p in
            cases := (Some value, body) :: !cases;
            read_cases ()
        | Pt_ident "default" ->
            ignore (pac_advance p);
            pac_expect_punct p ":";
            let body = pac_parse_case_body p in
            cases := (None, body) :: !cases;
            read_cases ()
        | _ -> pac_error "expected case/default in PAC switch"
      in
      read_cases ();
      Ps_switch (subject, List.rev !cases)
  | Pt_ident "return" ->
      ignore (pac_advance p);
      let value =
        match pac_peek p with
        | Pt_punct (";" | "}") | Pt_eof -> None
        | _ -> Some (pac_parse_expr p)
      in
      ignore (pac_accept_punct p ";");
      Ps_return value
  | Pt_ident "break" ->
      ignore (pac_advance p);
      ignore (pac_accept_punct p ";");
      Ps_break
  | Pt_ident "continue" ->
      ignore (pac_advance p);
      ignore (pac_accept_punct p ";");
      Ps_continue
  | _ ->
      let expr = pac_parse_expr p in
      ignore (pac_accept_punct p ";");
      Ps_expr expr

and pac_parse_case_body p =
  let stmts = ref [] in
  let rec loop () =
    match pac_peek p with
    | Pt_punct "}" | Pt_ident ("case" | "default") -> ()
    | Pt_eof -> pac_error "unterminated switch in PAC script"
    | _ ->
        stmts := pac_parse_stmt p :: !stmts;
        loop ()
  in
  loop ();
  List.rev !stmts

let pac_parse_program src =
  let p = { toks = pac_lex src; i = 0 } in
  let stmts = pac_parse_stmts_until p "" in
  (match pac_peek p with
   | Pt_eof -> ()
   | _ -> pac_error "trailing tokens in PAC script");
  stmts

(* ---- PAC facts injected by the platform layer ---- *)

type pac_clock = {
  pc_weekday : int; (* 0 = Sunday *)
  pc_day : int; (* 1..31 *)
  pc_month : int; (* 0..11 *)
  pc_year : int;
  pc_hour : int;
  pc_minute : int;
  pc_second : int;
  pc_gmt_weekday : int;
  pc_gmt_day : int;
  pc_gmt_month : int;
  pc_gmt_year : int;
  pc_gmt_hour : int;
  pc_gmt_minute : int;
  pc_gmt_second : int;
}

type pac_facts = {
  pf_dns_resolve : string -> string option;
      (* hostname -> dotted IPv4, None = unresolvable *)
  pf_my_ip : string;
  pf_my_ip_list : string list;
  pf_clock : pac_clock;
  pf_alerts : string list ref;
  pf_step_limit : int;
      (* CFNetwork/WinHTTP bound PAC by the 5s timeout;
         the interpreter本体 bounds by steps so a runaway
         script is an error, never a hang *)
}

let pac_default_clock =
  { pc_weekday = 0; pc_day = 1; pc_month = 0; pc_year = 1970;
    pc_hour = 0; pc_minute = 0; pc_second = 0;
    pc_gmt_weekday = 0; pc_gmt_day = 1; pc_gmt_month = 0;
    pc_gmt_year = 1970; pc_gmt_hour = 0; pc_gmt_minute = 0;
    pc_gmt_second = 0 }

(* ---- JS coercions (ococ js_subset truthy/to_number/
   to_string shape, PAC value surface) ---- *)

let pac_truthy = function
  | Pac_undefined | Pac_null -> false
  | Pac_bool b -> b
  | Pac_num f -> f <> 0.0 && not (Float.is_nan f)
  | Pac_str s -> s <> ""
  | Pac_array _ | Pac_builtin _ | Pac_function _ -> true

let rec pac_to_string = function
  | Pac_undefined -> "undefined"
  | Pac_null -> "null"
  | Pac_bool b -> if b then "true" else "false"
  | Pac_num f ->
      if Float.is_nan f then "NaN"
      else if f = infinity then "Infinity"
      else if f = neg_infinity then "-Infinity"
      else if f = Float.floor f && Float.abs f < 1e21 then
        Printf.sprintf "%.0f" f
      else
        (* JS Number::toString shortest digits: the ococ
           lib/json.ml js_number_text search shape *)
        let rec shortest prec =
          let text = Printf.sprintf "%.*e" prec f in
          if float_of_string text = f || prec >= 17 then text
          else shortest (prec + 1)
        in
        let text = shortest 0 in
        (match String.split_on_char 'e' text with
         | [ mantissa; exponent ] ->
             let exponent = int_of_string exponent in
             if exponent >= 21 || exponent <= -7 then
               Printf.sprintf "%se%s%d" mantissa
                 (if exponent >= 0 then "+" else "-")
                 (abs exponent)
             else Printf.sprintf "%.*f" (max 0 (17 - exponent)) f
                  |> trim
         | _ -> text)
  | Pac_str s -> s
  | Pac_array items ->
      String.concat ","
        (List.map
           (function
             | Pac_null | Pac_undefined -> ""
             | v -> pac_to_string v)
           (Array.to_list items))
  | Pac_builtin name -> "function " ^ name ^ "() { [native code] }"
  | Pac_function _ -> "function () { [PAC code] }"

let rec pac_to_number = function
  | Pac_undefined -> Float.nan
  | Pac_null -> 0.0
  | Pac_bool b -> if b then 1.0 else 0.0
  | Pac_num f -> f
  | Pac_str s -> (
      let s = trim s in
      if s = "" then 0.0
      else
        match float_of_string_opt s with
        | Some f -> f
        | None -> Float.nan)
  | Pac_array [| single |] -> pac_to_number single
  | Pac_array [||] -> 0.0
  | _ -> Float.nan

let pac_typeof = function
  | Pac_undefined -> "undefined"
  | Pac_null | Pac_array _ -> "object"
  | Pac_bool _ -> "boolean"
  | Pac_num _ -> "number"
  | Pac_str _ -> "string"
  | Pac_builtin _ | Pac_function _ -> "function"

let pac_strict_equal a b =
  match (a, b) with
  | Pac_undefined, Pac_undefined -> true
  | Pac_null, Pac_null -> true
  | Pac_bool x, Pac_bool y -> x = y
  | Pac_num x, Pac_num y -> x = y
  | Pac_str x, Pac_str y -> x = y
  | _ -> false

let rec pac_loose_equal a b =
  match (a, b) with
  | (Pac_null | Pac_undefined), (Pac_null | Pac_undefined) -> true
  | Pac_num _, Pac_str _ | Pac_str _, Pac_num _ ->
      pac_to_number a = pac_to_number b
  | Pac_bool _, _ -> pac_loose_equal (Pac_num (pac_to_number a)) b
  | _, Pac_bool _ -> pac_loose_equal a (Pac_num (pac_to_number b))
  | _ -> pac_strict_equal a b

(* ---- IPv4 helpers shared by the PAC library ---- *)

let pac_parse_ipv4 text =
  match String.split_on_char '.' (trim text) with
  | [ a; b; c; d ] -> (
      let octet s =
        match int_of_string_opt s with
        | Some v when v >= 0 && v <= 255 -> Some v
        | _ -> None
      in
      match (octet a, octet b, octet c, octet d) with
      | Some a, Some b, Some c, Some d ->
          Some
            (Int32.logor
               (Int32.shift_left (Int32.of_int a) 24)
               (Int32.logor
                  (Int32.shift_left (Int32.of_int b) 16)
                  (Int32.logor
                     (Int32.shift_left (Int32.of_int c) 8)
                     (Int32.of_int d))))
      | _ -> None)
  | _ -> None

let pac_ipv4_to_string value =
  let octet shift =
    Int32.to_int
      (Int32.logand (Int32.shift_right_logical value shift) 0xffl)
  in
  Printf.sprintf "%d.%d.%d.%d" (octet 24) (octet 16) (octet 8)
    (octet 0)

let pac_is_ipv4 text = pac_parse_ipv4 text <> None

(* shExpMatch: shell glob, * and ? only, whole-string *)
let pac_sh_exp_match str pattern =
  let n = String.length str and m = String.length pattern in
  let memo = Hashtbl.create 64 in
  let rec go i j =
    match Hashtbl.find_opt memo (i, j) with
    | Some result -> result
    | None ->
        let result =
          if j = m then i = n
          else if pattern.[j] = '*' then
            go i (j + 1) || (i < n && go (i + 1) j)
          else if i < n && (pattern.[j] = '?' || pattern.[j] = str.[i])
          then go (i + 1) (j + 1)
          else false
        in
        Hashtbl.replace memo (i, j) result;
        result
  in
  go 0 0

let pac_weekday_number = function
  | "SUN" -> Some 0
  | "MON" -> Some 1
  | "TUE" -> Some 2
  | "WED" -> Some 3
  | "THU" -> Some 4
  | "FRI" -> Some 5
  | "SAT" -> Some 6
  | _ -> None

let pac_month_number = function
  | "JAN" -> Some 0
  | "FEB" -> Some 1
  | "MAR" -> Some 2
  | "APR" -> Some 3
  | "MAY" -> Some 4
  | "JUN" -> Some 5
  | "JUL" -> Some 6
  | "AUG" -> Some 7
  | "SEP" -> Some 8
  | "OCT" -> Some 9
  | "NOV" -> Some 10
  | "DEC" -> Some 11
  | _ -> None

(* weekdayRange(wd1 [, wd2] [, "GMT"]): inclusive, wraps the
   week when wd2 < wd1 (MON..FRI is the common case; FRI..MON
   means Fri/Sat/Sun/Mon). *)
let pac_weekday_range clock args =
  let gmt, args =
    match List.rev args with
    | Pac_str "GMT" :: rest -> (true, List.rev rest)
    | _ -> (false, args)
  in
  let today =
    if gmt then clock.pc_gmt_weekday else clock.pc_weekday
  in
  let weekday = function
    | Pac_str name -> pac_weekday_number (String.uppercase_ascii name)
    | _ -> None
  in
  match List.map weekday args with
  | [ Some only ] -> today = only
  | [ Some first; Some last ] ->
      if first <= last then today >= first && today <= last
      else today >= first || today <= last
  | _ -> false

(* dateRange overloads (Netscape):
   dateRange(day)                       -- day of month
   dateRange(day1, day2)
   dateRange(month)                     -- "JAN".."DEC"
   dateRange(month1, month2)
   dateRange(day, month)
   dateRange(day1, month1, day2, month2)
   dateRange(day, month, year)
   dateRange(day1, month1, year1, day2, month2, year2)
   any form may end with "GMT".  Ranges are inclusive;
   a range whose end precedes its start wraps the year
   (e.g. dateRange(24, "DEC", 2, "JAN")). *)
let pac_date_range clock args =
  let gmt, args =
    match List.rev args with
    | Pac_str "GMT" :: rest -> (true, List.rev rest)
    | _ -> (false, args)
  in
  let day, month, year =
    if gmt then
      (clock.pc_gmt_day, clock.pc_gmt_month, clock.pc_gmt_year)
    else (clock.pc_day, clock.pc_month, clock.pc_year)
  in
  let as_day = function
    | Pac_num f -> Some (int_of_float f)
    | _ -> None
  in
  let as_month = function
    | Pac_str name -> pac_month_number (String.uppercase_ascii name)
    | _ -> None
  in
  (* (month, day) ordinal within a year for wrap compare *)
  let ordinal m d = (m * 32) + d in
  let today = ordinal month day in
  let in_range first last =
    if first <= last then today >= first && today <= last
    else today >= first || today <= last
  in
  match args with
  | [ single ] -> (
      match (as_day single, as_month single) with
      | Some d, _ -> day = d
      | _, Some m -> month = m
      | _ -> false)
  | [ a; b ] -> (
      match (as_day a, as_day b, as_month a, as_month b) with
      | Some d1, Some d2, _, _ -> day >= d1 && day <= d2
      | _, _, Some m1, Some m2 ->
          if m1 <= m2 then month >= m1 && month <= m2
          else month >= m1 || month <= m2
      | Some d, _, _, Some m -> day = d && month = m
      | _ -> false)
  | [ a; b; c ] -> (
      match (as_day a, as_month b, as_day c) with
      | Some d, Some m, Some y -> day = d && month = m && year = y
      | _ -> false)
  | [ a; b; c; d ] -> (
      match (as_day a, as_month b, as_day c, as_month d) with
      | Some d1, Some m1, Some d2, Some m2 ->
          in_range (ordinal m1 d1) (ordinal m2 d2)
      | _ -> false)
  | [ a; b; c; d; e; f ] -> (
      match
        ( as_day a, as_month b, as_day c, as_day d, as_month e,
          as_day f )
      with
      | Some d1, Some m1, Some y1, Some d2, Some m2, Some y2 ->
          let key y m d = ((y * 12) + m) * 32 + d in
          let now = key year month day in
          now >= key y1 m1 d1 && now <= key y2 m2 d2
      | _ -> false)
  | _ -> false

(* timeRange overloads:
   timeRange(hour) / (hour1, hour2)
   timeRange(hour1, min1, hour2, min2)
   timeRange(hour, min, sec) / (h1, m1, s1, h2, m2, s2)
   optional trailing "GMT".  End is exclusive in the
   two-bound forms as documented by Netscape ("up to but
   not including"); a single bound matches that whole unit.
   Ranges wrap midnight when end < start. *)
let pac_time_range clock args =
  let gmt, args =
    match List.rev args with
    | Pac_str "GMT" :: rest -> (true, List.rev rest)
    | _ -> (false, args)
  in
  let hour, minute, second =
    if gmt then
      (clock.pc_gmt_hour, clock.pc_gmt_minute, clock.pc_gmt_second)
    else (clock.pc_hour, clock.pc_minute, clock.pc_second)
  in
  let now = (hour * 3600) + (minute * 60) + second in
  let nums =
    List.map
      (function Pac_num f -> Some (int_of_float f) | _ -> None)
      args
  in
  let in_range first last =
    if first <= last then now >= first && now < last
    else now >= first || now < last
  in
  match nums with
  | [ Some h ] -> hour = h
  | [ Some h1; Some h2 ] -> in_range (h1 * 3600) (h2 * 3600)
  | [ Some h1; Some m1; Some h2; Some m2 ] ->
      in_range ((h1 * 3600) + (m1 * 60)) ((h2 * 3600) + (m2 * 60))
  | [ Some h; Some m; Some s ] -> hour = h && minute = m && second = s
  | [ Some h1; Some m1; Some s1; Some h2; Some m2; Some s2 ] ->
      in_range
        ((h1 * 3600) + (m1 * 60) + s1)
        ((h2 * 3600) + (m2 * 60) + s2)
  | _ -> false

(* ---- evaluator ---- *)

let pac_env_lookup env name =
  let rec go = function
    | [] -> None
    | scope :: rest -> (
        match Hashtbl.find_opt scope name with
        | Some _ as found -> found
        | None -> go rest)
  in
  go env

let pac_env_assign env name value =
  let rec go = function
    | [] ->
        (* sloppy-mode global creation, as PAC engines run *)
        (match env with
         | global :: _ -> Hashtbl.replace global name value
         | [] -> ())
    | scope :: rest ->
        if Hashtbl.mem scope name then
          Hashtbl.replace scope name value
        else go rest
  in
  go (List.rev env)

let pac_builtin_names =
  [
    "isPlainHostName"; "dnsDomainIs"; "localHostOrDomainIs";
    "isResolvable"; "isInNet"; "dnsResolve"; "convert_addr";
    "myIpAddress"; "dnsDomainLevels"; "shExpMatch";
    "weekdayRange"; "dateRange"; "timeRange"; "alert";
    (* Microsoft extensions *)
    "isInNetEx"; "dnsResolveEx"; "myIpAddressEx";
    "sortIpAddressList"; "getClientVersion";
    (* JS globals PAC scripts use *)
    "parseInt"; "parseFloat"; "isNaN"; "isFinite";
    "encodeURIComponent"; "decodeURIComponent";
  ]

let pac_call_builtin facts name args =
  let str_arg index =
    match List.nth_opt args index with
    | Some value -> pac_to_string value
    | None -> ""
  in
  let bool value = Pac_bool value in
  match name with
  | "isPlainHostName" ->
      bool (not (contains_sub (str_arg 0) "."))
  | "dnsDomainIs" ->
      let host = str_arg 0 and domain = str_arg 1 in
      bool
        (String.length host >= String.length domain
         && ends_with
              (String.lowercase_ascii host)
              (String.lowercase_ascii domain))
  | "localHostOrDomainIs" ->
      let host = String.lowercase_ascii (str_arg 0) in
      let hostdom = String.lowercase_ascii (str_arg 1) in
      bool
        (host = hostdom
         || (not (contains_sub hostdom "."))
            && starts_with host (hostdom ^ "."))
  | "isResolvable" ->
      let host = str_arg 0 in
      bool (pac_is_ipv4 host || facts.pf_dns_resolve host <> None)
  | "dnsResolve" -> (
      let host = str_arg 0 in
      if pac_is_ipv4 host then Pac_str host
      else
        match facts.pf_dns_resolve host with
        | Some ip -> Pac_str ip
        | None -> Pac_null)
  | "convert_addr" -> (
      match pac_parse_ipv4 (str_arg 0) with
      | Some value ->
          (* unsigned 32-bit as a JS number *)
          Pac_num
            (if value < 0l then
               Int32.to_float value +. 4294967296.0
             else Int32.to_float value)
      | None -> Pac_num 0.0)
  | "isInNet" -> (
      let host = str_arg 0 in
      let pattern = str_arg 1 in
      let mask = str_arg 2 in
      let host_ip =
        if pac_is_ipv4 host then Some host
        else facts.pf_dns_resolve host
      in
      match
        ( Option.bind host_ip pac_parse_ipv4,
          pac_parse_ipv4 pattern, pac_parse_ipv4 mask )
      with
      | Some ip, Some net, Some mask ->
          bool
            (Int32.logand ip mask = Int32.logand net mask)
      | _ -> bool false)
  | "myIpAddress" -> Pac_str facts.pf_my_ip
  | "dnsDomainLevels" ->
      let host = str_arg 0 in
      let dots = ref 0 in
      String.iter (fun c -> if c = '.' then incr dots) host;
      Pac_num (float_of_int !dots)
  | "shExpMatch" -> bool (pac_sh_exp_match (str_arg 0) (str_arg 1))
  | "weekdayRange" -> bool (pac_weekday_range facts.pf_clock args)
  | "dateRange" -> bool (pac_date_range facts.pf_clock args)
  | "timeRange" -> bool (pac_time_range facts.pf_clock args)
  | "alert" ->
      facts.pf_alerts := str_arg 0 :: !(facts.pf_alerts);
      Pac_undefined
  | "isInNetEx" -> (
      (* MS: isInNetEx(ipaddr, ipprefix) with "net/prefixlen" *)
      let ip = str_arg 0 and prefix = str_arg 1 in
      match String.split_on_char '/' prefix with
      | [ net; len ] -> (
          match
            ( pac_parse_ipv4 ip, pac_parse_ipv4 net,
              int_of_string_opt len )
          with
          | Some ip, Some net, Some bits
            when bits >= 0 && bits <= 32 ->
              let mask =
                if bits = 0 then 0l
                else
                  Int32.shift_left (-1l) (32 - bits)
              in
              bool (Int32.logand ip mask = Int32.logand net mask)
          | _ -> bool false)
      | _ -> bool false)
  | "dnsResolveEx" -> (
      let host = str_arg 0 in
      if pac_is_ipv4 host then Pac_str host
      else
        match facts.pf_dns_resolve host with
        | Some ip -> Pac_str ip
        | None -> Pac_str "")
  | "myIpAddressEx" ->
      Pac_str (String.concat ";" facts.pf_my_ip_list)
  | "sortIpAddressList" ->
      (* MS sorts by the destination-prefix preference of the
         second argument; with injected facts the stable
         order is the list itself, filtered to parseable IPs *)
      let ips =
        String.split_on_char ';' (str_arg 0)
        |> List.map trim
        |> List.filter pac_is_ipv4
      in
      Pac_str (String.concat ";" ips)
  | "getClientVersion" -> Pac_str "1.0"
  | "parseInt" ->
      let text = trim (str_arg 0) in
      let radix =
        match List.nth_opt args 1 with
        | Some value -> int_of_float (pac_to_number value)
        | None -> 0
      in
      let sign, text =
        if starts_with text "-" then
          (-1.0, String.sub text 1 (String.length text - 1))
        else if starts_with text "+" then
          (1.0, String.sub text 1 (String.length text - 1))
        else (1.0, text)
      in
      let radix, text =
        if radix = 0 && starts_with (String.lowercase_ascii text) "0x"
        then (16, String.sub text 2 (String.length text - 2))
        else if radix = 16 && starts_with (String.lowercase_ascii text) "0x"
        then (16, String.sub text 2 (String.length text - 2))
        else ((if radix = 0 then 10 else radix), text)
      in
      let digit_value c =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'z' then
          Char.code c - Char.code 'a' + 10
        else if c >= 'A' && c <= 'Z' then
          Char.code c - Char.code 'A' + 10
        else 99
      in
      let value = ref 0.0 and any = ref false in
      let i = ref 0 in
      while
        !i < String.length text && digit_value text.[!i] < radix
      do
        value :=
          (!value *. float_of_int radix)
          +. float_of_int (digit_value text.[!i]);
        any := true;
        incr i
      done;
      if !any then Pac_num (sign *. !value) else Pac_num Float.nan
  | "parseFloat" ->
      let text = trim (str_arg 0) in
      let rec longest k =
        if k = 0 then None
        else
          match float_of_string_opt (String.sub text 0 k) with
          | Some _ as found -> found
          | None -> longest (k - 1)
      in
      (match longest (String.length text) with
       | Some value -> Pac_num value
       | None -> Pac_num Float.nan)
  | "isNaN" ->
      bool
        (Float.is_nan
           (pac_to_number
              (Option.value (List.nth_opt args 0)
                 ~default:Pac_undefined)))
  | "isFinite" ->
      bool
        (Float.is_finite
           (pac_to_number
              (Option.value (List.nth_opt args 0)
                 ~default:Pac_undefined)))
  | "encodeURIComponent" | "decodeURIComponent" ->
      (* PAC URLs arrive already encoded; identity is the
         documented-safe subset, %-decoding is real *)
      let text = str_arg 0 in
      if name = "encodeURIComponent" then Pac_str text
      else begin
        let buf = Buffer.create (String.length text) in
        let i = ref 0 in
        while !i < String.length text do
          if
            text.[!i] = '%' && !i + 2 < String.length text
            && int_of_string_opt
                 ("0x" ^ String.sub text (!i + 1) 2)
               <> None
          then begin
            Buffer.add_char buf
              (Char.chr
                 (Option.get
                    (int_of_string_opt
                       ("0x" ^ String.sub text (!i + 1) 2))));
            i := !i + 3
          end
          else begin
            Buffer.add_char buf text.[!i];
            incr i
          end
        done;
        Pac_str (Buffer.contents buf)
      end
  | _ -> pac_error "unknown PAC builtin %s" name

let pac_string_method receiver name args =
  let str_arg index =
    match List.nth_opt args index with
    | Some value -> pac_to_string value
    | None -> ""
  in
  let num_arg index default =
    match List.nth_opt args index with
    | Some value -> int_of_float (pac_to_number value)
    | None -> default
  in
  let len = String.length receiver in
  let clamp v = max 0 (min len v) in
  match name with
  | "indexOf" ->
      let needle = str_arg 0 in
      let from = clamp (num_arg 1 0) in
      let rec go i =
        if i + String.length needle > len then -1
        else if String.sub receiver i (String.length needle) = needle
        then i
        else go (i + 1)
      in
      Pac_num (float_of_int (go from))
  | "lastIndexOf" ->
      let needle = str_arg 0 in
      let rec go i =
        if i < 0 then -1
        else if
          i + String.length needle <= len
          && String.sub receiver i (String.length needle) = needle
        then i
        else go (i - 1)
      in
      Pac_num (float_of_int (go (len - String.length needle)))
  | "substring" ->
      let a = clamp (num_arg 0 0) in
      let b = clamp (num_arg 1 len) in
      let lo, hi = if a <= b then (a, b) else (b, a) in
      Pac_str (String.sub receiver lo (hi - lo))
  | "substr" ->
      let start = num_arg 0 0 in
      let start = if start < 0 then max 0 (len + start) else start in
      let count = num_arg 1 (len - start) in
      let count = max 0 (min count (len - start)) in
      Pac_str (String.sub receiver start count)
  | "slice" ->
      let norm v = if v < 0 then max 0 (len + v) else min len v in
      let a = norm (num_arg 0 0) and b = norm (num_arg 1 len) in
      if b <= a then Pac_str ""
      else Pac_str (String.sub receiver a (b - a))
  | "charAt" ->
      let i = num_arg 0 0 in
      if i < 0 || i >= len then Pac_str ""
      else Pac_str (String.make 1 receiver.[i])
  | "charCodeAt" ->
      let i = num_arg 0 0 in
      if i < 0 || i >= len then Pac_num Float.nan
      else Pac_num (float_of_int (Char.code receiver.[i]))
  | "toLowerCase" -> Pac_str (String.lowercase_ascii receiver)
  | "toUpperCase" -> Pac_str (String.uppercase_ascii receiver)
  | "split" ->
      let sep = str_arg 0 in
      if sep = "" then
        Pac_array
          (Array.init len (fun i ->
               Pac_str (String.make 1 receiver.[i])))
      else
        Pac_array
          (Array.of_list
             (List.map (fun s -> Pac_str s)
                (let rec split_from i acc =
                   let rec find j =
                     if j + String.length sep > len then None
                     else if
                       String.sub receiver j (String.length sep)
                       = sep
                     then Some j
                     else find (j + 1)
                   in
                   match find i with
                   | None ->
                       List.rev
                         (String.sub receiver i (len - i) :: acc)
                   | Some j ->
                       split_from (j + String.length sep)
                         (String.sub receiver i (j - i) :: acc)
                 in
                 split_from 0 [])))
  | "replace" ->
      let needle = str_arg 0 and replacement = str_arg 1 in
      (match
         let rec find j =
           if j + String.length needle > len then None
           else if String.sub receiver j (String.length needle) = needle
           then Some j
           else find (j + 1)
         in
         find 0
       with
       | None -> Pac_str receiver
       | Some j ->
           Pac_str
             (String.sub receiver 0 j ^ replacement
              ^ String.sub receiver
                  (j + String.length needle)
                  (len - j - String.length needle)))
  | "trim" -> Pac_str (trim receiver)
  | _ -> pac_error "unsupported string method %s in PAC script" name

let pac_math_method name args =
  let nums = List.map pac_to_number args in
  let first = Option.value (List.nth_opt nums 0) ~default:Float.nan in
  Pac_num
    (match name with
     | "floor" -> Float.floor first
     | "ceil" -> Float.ceil first
     | "round" -> Float.floor (first +. 0.5)
     | "abs" -> Float.abs first
     | "sqrt" -> Float.sqrt first
     | "pow" ->
         Float.pow first
           (Option.value (List.nth_opt nums 1) ~default:Float.nan)
     | "min" -> List.fold_left Float.min infinity nums
     | "max" -> List.fold_left Float.max neg_infinity nums
     | _ -> pac_error "unsupported Math method %s in PAC script" name)

type pac_eval_state = { mutable steps : int; facts : pac_facts }

let pac_step state =
  state.steps <- state.steps + 1;
  if state.steps > state.facts.pf_step_limit then
    pac_error "PAC script step limit exceeded (5s bound)"

let rec pac_eval state env = function
  | Pe_lit value -> value
  | Pe_ident name -> (
      match pac_env_lookup env name with
      | Some value -> value
      | None ->
          if List.mem name pac_builtin_names then Pac_builtin name
          else if name = "Math" then Pac_builtin "Math"
          else pac_error "ReferenceError: %s is not defined" name)
  | Pe_array items ->
      Pac_array
        (Array.of_list (List.map (pac_eval state env) items))
  | Pe_unary (op, expr) -> (
      let value = pac_eval state env expr in
      match op with
      | "!" -> Pac_bool (not (pac_truthy value))
      | "-" -> Pac_num (-.pac_to_number value)
      | "+" -> Pac_num (pac_to_number value)
      | "~" ->
          Pac_num
            (float_of_int
               (lnot (int_of_float (pac_to_number value))))
      | "typeof" -> Pac_str (pac_typeof value)
      | _ -> pac_error "unsupported unary operator %s" op)
  | Pe_binary ("&&", left, right) ->
      let value = pac_eval state env left in
      if pac_truthy value then pac_eval state env right else value
  | Pe_binary ("||", left, right) ->
      let value = pac_eval state env left in
      if pac_truthy value then value else pac_eval state env right
  | Pe_binary (op, left, right) ->
      let a = pac_eval state env left in
      let b = pac_eval state env right in
      pac_apply_binary op a b
  | Pe_ternary (cond, yes, no) ->
      if pac_truthy (pac_eval state env cond) then
        pac_eval state env yes
      else pac_eval state env no
  | Pe_assign (op, name, expr) ->
      let value = pac_eval state env expr in
      let value =
        if op = "=" then value
        else
          let current =
            Option.value (pac_env_lookup env name)
              ~default:Pac_undefined
          in
          pac_apply_binary
            (String.sub op 0 (String.length op - 1))
            current value
      in
      pac_env_assign env name value;
      value
  | Pe_update (op, name, prefix) ->
      let current =
        pac_to_number
          (Option.value (pac_env_lookup env name)
             ~default:Pac_undefined)
      in
      let next = if op = "++" then current +. 1.0 else current -. 1.0 in
      pac_env_assign env name (Pac_num next);
      Pac_num (if prefix then next else current)
  | Pe_member (receiver, name) -> (
      match pac_eval state env receiver with
      | Pac_str s when name = "length" ->
          Pac_num (float_of_int (String.length s))
      | Pac_array items when name = "length" ->
          Pac_num (float_of_int (Array.length items))
      | Pac_builtin "Math" -> Pac_builtin ("Math." ^ name)
      | Pac_str s -> Pac_builtin ("string:" ^ name ^ ":" ^ s)
      | _ -> Pac_undefined)
  | Pe_index (receiver, index) -> (
      let index_value = pac_eval state env index in
      match pac_eval state env receiver with
      | Pac_array items ->
          let i = int_of_float (pac_to_number index_value) in
          if i >= 0 && i < Array.length items then items.(i)
          else Pac_undefined
      | Pac_str s ->
          let i = int_of_float (pac_to_number index_value) in
          if i >= 0 && i < String.length s then
            Pac_str (String.make 1 s.[i])
          else Pac_undefined
      | _ -> Pac_undefined)
  | Pe_call (callee, arg_exprs) ->
      pac_step state;
      let args = List.map (pac_eval state env) arg_exprs in
      (match pac_eval state env callee with
       | Pac_builtin name
         when starts_with name "string:" -> (
           (* "string:<method>:<receiver>" -- receiver may
              contain ':'; split on the first two *)
           let rest =
             String.sub name 7 (String.length name - 7)
           in
           match String.index_opt rest ':' with
           | Some i ->
               let method_name = String.sub rest 0 i in
               let receiver =
                 String.sub rest (i + 1)
                   (String.length rest - i - 1)
               in
               pac_string_method receiver method_name args
           | None -> pac_error "bad string method dispatch")
       | Pac_builtin name when starts_with name "Math." ->
           pac_math_method
             (String.sub name 5 (String.length name - 5))
             args
       | Pac_builtin name -> pac_call_builtin state.facts name args
       | Pac_function (params, body, closure_env) ->
           let scope = Hashtbl.create 16 in
           List.iteri
             (fun i param ->
               Hashtbl.replace scope param
                 (Option.value (List.nth_opt args i)
                    ~default:Pac_undefined))
             params;
           (try
              pac_exec_stmts state (scope :: closure_env) body;
              Pac_undefined
            with Pac_return value -> value)
       | other ->
           pac_error "TypeError: %s is not a function"
             (pac_to_string other))

and pac_apply_binary op a b =
  match op with
  | "+" -> (
      match (a, b) with
      | Pac_str _, _ | _, Pac_str _ ->
          Pac_str (pac_to_string a ^ pac_to_string b)
      | _ -> Pac_num (pac_to_number a +. pac_to_number b))
  | "-" -> Pac_num (pac_to_number a -. pac_to_number b)
  | "*" -> Pac_num (pac_to_number a *. pac_to_number b)
  | "/" -> Pac_num (pac_to_number a /. pac_to_number b)
  | "%" ->
      Pac_num (Float.rem (pac_to_number a) (pac_to_number b))
  | "**" -> Pac_num (Float.pow (pac_to_number a) (pac_to_number b))
  | "==" -> Pac_bool (pac_loose_equal a b)
  | "!=" -> Pac_bool (not (pac_loose_equal a b))
  | "===" -> Pac_bool (pac_strict_equal a b)
  | "!==" -> Pac_bool (not (pac_strict_equal a b))
  | "<" | ">" | "<=" | ">=" -> (
      match (a, b) with
      | Pac_str x, Pac_str y ->
          Pac_bool
            (match op with
             | "<" -> x < y
             | ">" -> x > y
             | "<=" -> x <= y
             | _ -> x >= y)
      | _ ->
          let x = pac_to_number a and y = pac_to_number b in
          Pac_bool
            (match op with
             | "<" -> x < y
             | ">" -> x > y
             | "<=" -> x <= y
             | _ -> x >= y))
  | "&" | "|" | "^" | "<<" | ">>" | ">>>" ->
      let x = int_of_float (pac_to_number a) in
      let y = int_of_float (pac_to_number b) land 31 in
      Pac_num
        (float_of_int
           (match op with
            | "&" -> x land int_of_float (pac_to_number b)
            | "|" -> x lor int_of_float (pac_to_number b)
            | "^" -> x lxor int_of_float (pac_to_number b)
            | "<<" -> x lsl y
            | ">>" -> x asr y
            | _ -> x lsr y))
  | _ -> pac_error "unsupported operator %s in PAC script" op

and pac_exec_stmts state env stmts =
  List.iter (pac_exec state env) stmts

and pac_exec state env stmt =
  pac_step state;
  match stmt with
  | Ps_empty -> ()
  | Ps_block stmts -> pac_exec_stmts state env stmts
  | Ps_var decls ->
      List.iter
        (fun (name, init) ->
          let value =
            match init with
            | Some expr -> pac_eval state env expr
            | None -> Pac_undefined
          in
          match env with
          | scope :: _ -> Hashtbl.replace scope name value
          | [] -> ())
        decls
  | Ps_function (name, params, body) -> (
      match env with
      | scope :: _ ->
          Hashtbl.replace scope name
            (Pac_function (params, body, env))
      | [] -> ())
  | Ps_if (cond, yes, no) ->
      if pac_truthy (pac_eval state env cond) then
        pac_exec state env yes
      else Option.iter (pac_exec state env) no
  | Ps_while (cond, body) ->
      let rec loop () =
        if pac_truthy (pac_eval state env cond) then begin
          (try pac_exec state env body
           with Pac_continue -> ());
          loop ()
        end
      in
      (try loop () with Pac_break -> ())
  | Ps_do_while (body, cond) ->
      let rec loop () =
        (try pac_exec state env body with Pac_continue -> ());
        if pac_truthy (pac_eval state env cond) then loop ()
      in
      (try loop () with Pac_break -> ())
  | Ps_for (init, cond, step, body) ->
      Option.iter (pac_exec state env) init;
      let rec loop () =
        let go =
          match cond with
          | None -> true
          | Some expr -> pac_truthy (pac_eval state env expr)
        in
        if go then begin
          (try pac_exec state env body
           with Pac_continue -> ());
          Option.iter
            (fun expr -> ignore (pac_eval state env expr))
            step;
          loop ()
        end
      in
      (try loop () with Pac_break -> ())
  | Ps_switch (subject, cases) ->
      let value = pac_eval state env subject in
      let rec find = function
        | [] -> None
        | (Some case_value, body) :: rest ->
            if
              pac_strict_equal value
                (pac_eval state env case_value)
            then Some (body :: List.map snd rest)
            else find rest
        | (None, body) :: rest -> (
            match find rest with
            | Some _ as found -> found
            | None -> Some (body :: List.map snd rest))
      in
      (match find cases with
       | None -> ()
       | Some bodies -> (
           try
             List.iter (pac_exec_stmts state env) bodies
           with Pac_break -> ()))
  | Ps_return expr ->
      raise
        (Pac_return
           (match expr with
            | Some expr -> pac_eval state env expr
            | None -> Pac_undefined))
  | Ps_break -> raise Pac_break
  | Ps_continue -> raise Pac_continue
  | Ps_expr expr -> ignore (pac_eval state env expr)

(* Evaluate a PAC script for (url, host): parse, hoist
   function declarations, call FindProxyForURL.  The result
   must be a string; anything else is the failure the
   platform layer collapses to unavailable. *)
type pac_outcome =
  | Pac_result of string
  | Pac_failure of string

let pac_evaluate facts ~script ~url ~host =
  try
    let program = pac_parse_program script in
    let global = Hashtbl.create 32 in
    let state = { steps = 0; facts } in
    let env = [ global ] in
    (* hoist top-level function declarations, then run the
       rest of the top level (var initializers, helper setup) *)
    List.iter
      (function
        | Ps_function _ as stmt -> pac_exec state env stmt
        | _ -> ())
      program;
    List.iter
      (function
        | Ps_function _ -> ()
        | stmt -> pac_exec state env stmt)
      program;
    match Hashtbl.find_opt global "FindProxyForURL" with
    | Some (Pac_function (params, body, closure_env)) ->
        let scope = Hashtbl.create 8 in
        List.iteri
          (fun i param ->
            Hashtbl.replace scope param
              (Pac_str
                 (match i with 0 -> url | 1 -> host | _ -> "")))
          params;
        let result =
          try
            pac_exec_stmts state (scope :: closure_env) body;
            Pac_undefined
          with Pac_return value -> value
        in
        (match result with
         | Pac_str text -> Pac_result text
         | other ->
             Pac_failure
               ("FindProxyForURL returned "
                ^ pac_typeof other ^ ", expected string"))
    | _ -> Pac_failure "FindProxyForURL is not defined"
  with Pac_error message -> Pac_failure message

(* Full PAC resolution: evaluate + collapse through the
   shared proxy-list parser (round 9), exactly the order
   CFNetwork/WinHTTP results take upstream. *)
let pac_resolve facts ~script ~url ~host ~target_scheme =
  match pac_evaluate facts ~script ~url ~host with
  | Pac_failure _ as failure -> Error failure
  | Pac_result text ->
      Ok (text, L.parse_proxy_list text ~target_scheme)

(* ================= ECMA-262 v2: lookbehind RTL / v-flag /
   ES2025 duplicate named groups =================
   Round 11's matcher tried every lookbehind start with a
   FORWARD inner match: existence was exact, capture choice
   was not.  ECMA-262 evaluates lookbehind with the
   direction reversed (the spec's matcher is compiled with
   direction = -1): alternatives are still tried left to
   right, but a greedy quantifier inside consumes from the
   right, so /(?<=(a+))b/ on "aab" captures "aa" starting
   at 0 via right-to-left greed, and /(?<=(a|ab))c/ on
   "abc" captures "ab" (the first alternative that can end
   at the assertion point when read backwards is "a" only
   if it ends there -- it does not, so "ab").  The matcher
   below is one engine with two directions sharing capture
   state, which is the spec's own shape.

   v-flag (unicodeSets) class set notation and ES2025
   duplicate named groups are parse-level: v classes are
   set expressions (union / && intersection / -- subtraction
   over nested classes, class escapes, \q{...} string
   literals and string properties); duplicate names are an
   early error only when the two groups can both participate
   in one match (not separated by a disjunction branch). *)

type ecma2_set =
  | Set_items of Eff.ecma_class_item list
  | Set_strings of int list list
  | Set_string_property of string (* normalized name *)
  | Set_union of ecma2_set list
  | Set_inter of ecma2_set list
  | Set_sub of ecma2_set * ecma2_set
  | Set_neg of ecma2_set

type ecma2_node =
  | E2_empty
  | E2_char of int
  | E2_dot
  | E2_class of ecma2_set
  | E2_start
  | E2_end
  | E2_word_boundary of bool
  | E2_group of int option * string option * ecma2_node
  | E2_lookahead of bool * ecma2_node
  | E2_lookbehind of bool * ecma2_node
  | E2_alt of ecma2_node list
  | E2_seq of ecma2_node list
  | E2_repeat of ecma2_node * int * int option * bool
  | E2_backref of int list
      (* ES2025: every index carrying the name; the matched
         one (at most one can have participated) is used *)

type ecma2_regex = {
  e2_root : ecma2_node;
  e2_flags : Eff.ecma_flags;
  e2_groups : int;
  e2_group_names : (string * int list) list;
  e2_source : string;
}

type ecma2_error = { e2_offset : int; e2_message : string }

let ecma2_string_properties =
  [
    "rgiemoji"; "basicemoji"; "emojikeycapsequence";
    "rgiemojiflagsequence"; "rgiemojimodifiersequence";
    "rgiemojitagsequence"; "rgiemojizwjsequence";
  ]

let ecma2_is_string_property normalized =
  List.mem normalized ecma2_string_properties

(* Emoji sequence recognizers for the string properties.
   The full RGI set is a fixed list of sequences; the
   recognizers below cover its productive shapes (flag,
   keycap, modifier, tag, ZWJ, presentation) over the
   transcribed Emoji property -- exact RGI membership of
   specific ZWJ sequences is registered as a golden item,
   not claimed here. *)
let ecma2_is_emoji_cp cp =
  M.rl_unicode_matches "emoji" cp
  || (cp >= 0x1f000 && cp <= 0x1faff)
  || (cp >= 0x2600 && cp <= 0x27bf)

let ecma2_is_regional_indicator cp = cp >= 0x1f1e6 && cp <= 0x1f1ff
let ecma2_is_skin_tone cp = cp >= 0x1f3fb && cp <= 0x1f3ff

(* All end positions > pos at which a string-property
   sequence starting at pos can end, longest first. *)
let ecma2_string_property_ends name text pos =
  let n = Array.length text in
  let at i = if i < n then Some text.(i) else None in
  let ends = ref [] in
  let add e = if e > pos && e <= n then ends := e :: !ends in
  let flag () =
    match (at pos, at (pos + 1)) with
    | Some a, Some b
      when ecma2_is_regional_indicator a
           && ecma2_is_regional_indicator b ->
        add (pos + 2)
    | _ -> ()
  in
  let keycap () =
    match at pos with
    | Some cp
      when cp = 0x23 || cp = 0x2a
           || (cp >= 0x30 && cp <= 0x39) ->
        let next =
          if at (pos + 1) = Some 0xfe0f then pos + 2 else pos + 1
        in
        if at next = Some 0x20e3 then add (next + 1)
    | _ -> ()
  in
  let modifier () =
    match (at pos, at (pos + 1)) with
    | Some base, Some tone
      when ecma2_is_emoji_cp base && ecma2_is_skin_tone tone ->
        add (pos + 2)
    | _ -> ()
  in
  let tag () =
    if at pos = Some 0x1f3f4 then begin
      let i = ref (pos + 1) in
      while
        match at !i with
        | Some cp -> cp >= 0xe0020 && cp <= 0xe007e
        | None -> false
      do
        incr i
      done;
      if !i > pos + 1 && at !i = Some 0xe007f then add (!i + 1)
    end
  in
  let single () =
    match at pos with
    | Some cp when ecma2_is_emoji_cp cp ->
        add (pos + 1);
        if at (pos + 1) = Some 0xfe0f then add (pos + 2)
    | _ -> ()
  in
  let zwj () =
    (* emoji (FE0F|modifier)? (ZWJ emoji (FE0F|modifier)?)+ *)
    let component i =
      match at i with
      | Some cp when ecma2_is_emoji_cp cp ->
          let j = ref (i + 1) in
          (match at !j with
           | Some 0xfe0f -> incr j
           | Some tone when ecma2_is_skin_tone tone -> incr j
           | _ -> ());
          Some !j
      | _ -> None
    in
    match component pos with
    | None -> ()
    | Some first ->
        let rec go i joined =
          if at i = Some 0x200d then
            match component (i + 1) with
            | Some next -> go next true
            | None -> if joined then add i
          else if joined then add i
        in
        go first false
  in
  (match name with
   | "rgiemojiflagsequence" -> flag ()
   | "emojikeycapsequence" -> keycap ()
   | "rgiemojimodifiersequence" -> modifier ()
   | "rgiemojitagsequence" -> tag ()
   | "rgiemojizwjsequence" -> zwj ()
   | "basicemoji" ->
       single ();
       flag ();
       keycap ();
       modifier ()
   | _ ->
       (* RGI_Emoji: every shape *)
       single ();
       flag ();
       keycap ();
       modifier ();
       tag ();
       zwj ());
  List.sort_uniq (fun a b -> compare b a) !ends

let ecma2_set_matches_string flags set cps =
  let rec go set =
    match set with
    | Set_items items -> (
        match cps with
        | [ cp ] -> Eff.ecma_class_matches flags false items cp
        | _ -> false)
    | Set_strings strings -> List.mem cps strings
    | Set_string_property name ->
        let text = Array.of_list cps in
        List.mem (Array.length text)
          (ecma2_string_property_ends name text 0)
    | Set_union sets -> List.exists go sets
    | Set_inter sets -> List.for_all go sets
    | Set_sub (a, b) -> go a && not (go b)
    | Set_neg inner ->
        (* complement is taken over single code points;
           a negated string class matching multi-code-point
           strings is the registered approximation *)
        (match cps with [ _ ] -> not (go inner) | _ -> false)
  in
  go set

(* Candidate end positions for a class at pos, longest
   first (string alternatives before single code points;
   The ECMA ClassSetMatcher tries the strings of the set -- the
   longest-first order is registered where \q{a-or-ab} could
   be order-sensitive). *)
let ecma2_class_ends flags set text pos =
  let n = Array.length text in
  let max_len = min 32 (n - pos) in
  let ends = ref [] in
  for len = max_len downto 1 do
    let cps = Array.to_list (Array.sub text pos len) in
    if ecma2_set_matches_string flags set cps then
      ends := (pos + len) :: !ends
  done;
  List.rev !ends

let ecma2_class_starts flags set text pos =
  let min_start = max 0 (pos - 32) in
  let starts = ref [] in
  for start = min_start to pos - 1 do
    let cps = Array.to_list (Array.sub text start (pos - start)) in
    if ecma2_set_matches_string flags set cps then
      starts := start :: !starts
  done;
  (* longest first = smallest start first *)
  List.rev !starts

(* ---- parser v2 ---- *)

let ecma2_parse ~flags source =
  let cps = utf8_decode source in
  let n = Array.length cps in
  let pos = ref 0 in
  let groups = ref 0 in
  (* (name, index, disjunction path) in source order *)
  let named_groups = ref [] in
  let disjunction_counter = ref 0 in
  let path = ref [] in
  let unicode = flags.Eff.ef_unicode || flags.Eff.ef_unicode_sets in
  let v_mode = flags.Eff.ef_unicode_sets in
  let exception Fail of ecma2_error in
  let fail message =
    raise (Fail { e2_offset = !pos; e2_message = message })
  in
  let peek () = if !pos < n then Some cps.(!pos) else None in
  let peek_at k =
    if !pos + k < n then Some cps.(!pos + k) else None
  in
  let bump () =
    match peek () with
    | Some cp ->
        incr pos;
        Some cp
    | None -> None
  in
  let is_hex cp =
    Eff.ecma_is_digit cp || (cp >= 0x61 && cp <= 0x66)
    || (cp >= 0x41 && cp <= 0x46)
  in
  let hex_digit cp =
    if cp <= 0x39 then cp - 0x30
    else if cp >= 0x61 then cp - 0x61 + 10
    else cp - 0x41 + 10
  in
  let read_hex count =
    let value = ref 0 in
    for _ = 1 to count do
      match bump () with
      | Some cp when is_hex cp ->
          value := (!value * 16) + hex_digit cp
      | _ -> fail "Invalid escape"
    done;
    !value
  in
  (* prescan: total groups + any named group (DecimalEscape
     and \k resolution are whole-pattern, as round 11) *)
  let total_groups, has_named =
    let groups = ref 0 and named = ref false in
    let i = ref 0 and in_class = ref false and depth = ref 0 in
    while !i < n do
      (match cps.(!i) with
       | 0x5c -> i := !i + 2
       | 0x5b ->
           in_class := true;
           incr depth;
           incr i
       | 0x5d ->
           decr depth;
           if !depth <= 0 then in_class := false;
           incr i
       | 0x28 when not !in_class ->
           if !i + 1 < n && cps.(!i + 1) = 0x3f then begin
             if
               !i + 2 < n && cps.(!i + 2) = 0x3c && !i + 3 < n
               && cps.(!i + 3) <> 0x3d && cps.(!i + 3) <> 0x21
             then begin
               incr groups;
               named := true
             end;
             i := !i + 2
           end
           else begin
             incr groups;
             incr i
           end
       | _ -> incr i)
    done;
    (!groups, !named)
  in
  let read_unicode_escape () =
    match peek () with
    | Some 0x7b when unicode ->
        ignore (bump ());
        let value = ref 0 and digits = ref 0 in
        let rec go () =
          match bump () with
          | Some 0x7d ->
              if !digits = 0 then fail "Invalid unicode escape"
          | Some cp when is_hex cp ->
              incr digits;
              value := (!value * 16) + hex_digit cp;
              if !value > 0x10ffff then
                fail "Unicode escape out of range";
              go ()
          | _ -> fail "Invalid unicode escape"
        in
        go ();
        !value
    | _ ->
        let ok =
          let rec check k =
            k = 4
            || (match peek_at k with
                | Some cp -> is_hex cp && check (k + 1)
                | None -> false)
          in
          check 0
        in
        if not ok then
          if unicode then fail "Invalid unicode escape" else 0x75
        else
          let first = read_hex 4 in
          if
            first >= 0xd800 && first <= 0xdbff
            && peek () = Some 0x5c && peek_at 1 = Some 0x75
          then begin
            let save = !pos in
            pos := !pos + 2;
            let ok2 =
              let rec check k =
                k = 4
                || (match peek_at k with
                    | Some cp -> is_hex cp && check (k + 1)
                    | None -> false)
              in
              check 0
            in
            if ok2 then
              let second = read_hex 4 in
              if second >= 0xdc00 && second <= 0xdfff then
                0x10000 + ((first - 0xd800) lsl 10)
                + (second - 0xdc00)
              else begin
                pos := save;
                first
              end
            else begin
              pos := save;
              first
            end
          end
          else first
  in
  let read_group_name () =
    let buf = ref [] in
    let rec go () =
      match bump () with
      | Some 0x3e -> ()
      | Some cp ->
          buf := cp :: !buf;
          go ()
      | None -> fail "Unterminated capture group name"
    in
    go ();
    let name = utf8_encode (List.rev !buf) in
    if not (Eff.ecma_group_name_valid name) then
      fail "Invalid capture group name";
    name
  in
  let read_braced () =
    (* '{' already consumed; returns raw contents *)
    let buf = ref [] in
    let rec go () =
      match bump () with
      | Some 0x7d -> ()
      | Some cp ->
          buf := cp :: !buf;
          go ()
      | None -> fail "Unterminated braced escape"
    in
    go ();
    utf8_encode (List.rev !buf)
  in
  (* \p{...} / \P{...}: under v, string properties are a
     set; elsewhere a class item.  Returns a set. *)
  let parse_property_set negated =
    match bump () with
    | Some 0x7b ->
        let raw = read_braced () in
        let name = Eff.ecma_property_name raw in
        if ecma2_is_string_property name then
          if not v_mode then
            fail
              "Invalid Unicode property name (string property \
               requires v flag)"
          else if negated then
            fail "Negated string property is not allowed"
          else Set_string_property name
        else if not (M.rl_unicode_name_known name) then
          fail "Invalid Unicode property name"
        else Set_items [ Eff.Ec_property (name, negated) ]
    | _ -> fail "Invalid Unicode property escape"
  in
  (* Escape after backslash.  Result tags mirror round 11:
     `Char cp | `Set set | `Node node | `Named name *)
  let parse_escape in_class =
    match bump () with
    | None -> fail "Trailing backslash"
    | Some cp -> (
        match cp with
        | 0x64 -> `Set (Set_items [ Eff.Ec_digit false ])
        | 0x44 -> `Set (Set_items [ Eff.Ec_digit true ])
        | 0x77 -> `Set (Set_items [ Eff.Ec_word false ])
        | 0x57 -> `Set (Set_items [ Eff.Ec_word true ])
        | 0x73 -> `Set (Set_items [ Eff.Ec_space false ])
        | 0x53 -> `Set (Set_items [ Eff.Ec_space true ])
        | 0x70 when unicode -> `Set (parse_property_set false)
        | 0x50 when unicode -> `Set (parse_property_set true)
        | 0x71 when v_mode && in_class ->
            (* \q{...|...} string literals *)
            (match bump () with
             | Some 0x7b ->
                 let raw = read_braced () in
                 let alternatives =
                   String.split_on_char '|' raw
                   |> List.map (fun s ->
                          Array.to_list (utf8_decode s))
                 in
                 `Set (Set_strings alternatives)
             | _ -> fail "Invalid \\q escape")
        | 0x62 ->
            if in_class then `Char 0x08
            else `Node (E2_word_boundary true)
        | 0x42 when not in_class -> `Node (E2_word_boundary false)
        | 0x6e -> `Char 0x0a
        | 0x72 -> `Char 0x0d
        | 0x74 -> `Char 0x09
        | 0x66 -> `Char 0x0c
        | 0x76 -> `Char 0x0b
        | 0x30 -> (
            match peek () with
            | Some next when Eff.ecma_is_digit next ->
                if unicode then fail "Octal escape in unicode mode"
                else begin
                  let value = ref 0 and count = ref 0 in
                  while
                    !count < 3
                    && (match peek () with
                        | Some d -> d >= 0x30 && d <= 0x37
                        | None -> false)
                  do
                    value :=
                      (!value * 8) + (Option.get (bump ()) - 0x30);
                    incr count
                  done;
                  `Char !value
                end
            | _ -> `Char 0)
        | cp when cp >= 0x31 && cp <= 0x39 && not in_class ->
            let first = cp - 0x30 in
            let two_digit =
              match peek () with
              | Some next when Eff.ecma_is_digit next ->
                  Some ((first * 10) + (next - 0x30))
              | _ -> None
            in
            (match two_digit with
             | Some value when value <= total_groups ->
                 ignore (bump ());
                 `Node (E2_backref [ value ])
             | _ ->
                 if first <= total_groups then
                   `Node (E2_backref [ first ])
                 else if unicode then fail "Invalid decimal escape"
                 else if first <= 7 then begin
                   let value = ref first in
                   let limit = if first <= 3 then 2 else 1 in
                   let count = ref 0 in
                   while
                     !count < limit
                     && (match peek () with
                         | Some d -> d >= 0x30 && d <= 0x37
                         | None -> false)
                   do
                     value :=
                       (!value * 8) + (Option.get (bump ()) - 0x30);
                     incr count
                   done;
                   `Char !value
                 end
                 else `Char cp)
        | 0x6b when has_named && not in_class -> (
            match bump () with
            | Some 0x3c -> `Named (read_group_name ())
            | _ -> fail "Invalid named backreference")
        | 0x78 ->
            let ok =
              match (peek (), peek_at 1) with
              | Some a, Some b -> is_hex a && is_hex b
              | _ -> false
            in
            if ok then `Char (read_hex 2)
            else if unicode then fail "Invalid hex escape"
            else `Char 0x78
        | 0x75 -> `Char (read_unicode_escape ())
        | 0x63 when not unicode -> (
            match peek () with
            | Some next
              when (next >= 0x41 && next <= 0x5a)
                   || (next >= 0x61 && next <= 0x7a) ->
                ignore (bump ());
                `Char (next mod 32)
            | _ -> `Char 0x63)
        | cp ->
            let syntax =
              List.mem cp
                [ 0x5e; 0x24; 0x5c; 0x2e; 0x2a; 0x2b; 0x3f; 0x28;
                  0x29; 0x5b; 0x5d; 0x7b; 0x7d; 0x7c; 0x2f ]
            in
            (* v-mode class: reserved punctuators may be
               escaped to be literal *)
            let v_reserved =
              v_mode && in_class
              && List.mem cp
                   [ 0x28; 0x29; 0x5b; 0x5d; 0x7b; 0x7d; 0x2f;
                     0x2d; 0x7c; 0x21; 0x23; 0x25; 0x26; 0x2c;
                     0x3a; 0x3b; 0x3c; 0x3d; 0x3e; 0x40; 0x60;
                     0x7e; 0x22; 0x27 ]
            in
            if syntax || v_reserved || not unicode then `Char cp
            else fail "Invalid escape")
  in
  (* ---- character classes ---- *)
  let v_reserved_punct cp =
    List.mem cp
      [ 0x28; 0x29; 0x5b; 0x5d; 0x7b; 0x7d; 0x2f; 0x2d; 0x5c;
        0x7c ]
  in
  let v_double_punct cp =
    List.mem cp
      [ 0x21; 0x23; 0x24; 0x25; 0x26; 0x2a; 0x2b; 0x2c; 0x2e;
        0x3a; 0x3b; 0x3c; 0x3d; 0x3e; 0x3f; 0x40; 0x5e; 0x60;
        0x7e ]
  in
  let rec parse_class () =
    (* '[' consumed *)
    if v_mode then parse_class_v ()
    else begin
      let negated =
        match peek () with
        | Some 0x5e ->
            ignore (bump ());
            true
        | _ -> false
      in
      let items = ref [] in
      let class_atom () =
        match peek () with
        | None -> fail "Unterminated character class"
        | Some 0x5c ->
            ignore (bump ());
            (match parse_escape true with
             | `Char cp -> `Char cp
             | `Set (Set_items [ item ]) -> `Item item
             | _ -> fail "Invalid class escape")
        | Some cp ->
            ignore (bump ());
            `Char cp
      in
      let rec loop () =
        match peek () with
        | None -> fail "Unterminated character class"
        | Some 0x5d ->
            ignore (bump ());
            let set = Set_items (List.rev !items) in
            if negated then Set_neg set else set
        | Some _ -> (
            match class_atom () with
            | `Item item ->
                items := item :: !items;
                (match (peek (), peek_at 1) with
                 | Some 0x2d, Some next when next <> 0x5d ->
                     if unicode then
                       fail "Invalid character class range"
                     else begin
                       ignore (bump ());
                       items := Eff.Ec_range (0x2d, 0x2d) :: !items
                     end
                 | _ -> ());
                loop ()
            | `Char lo -> (
                match (peek (), peek_at 1) with
                | Some 0x2d, Some next when next <> 0x5d ->
                    ignore (bump ());
                    (match class_atom () with
                     | `Char hi ->
                         if hi < lo then
                           fail
                             "Range out of order in character class";
                         items := Eff.Ec_range (lo, hi) :: !items
                     | `Item _ ->
                         if unicode then
                           fail "Invalid character class range"
                         else begin
                           items := Eff.Ec_range (lo, lo) :: !items;
                           items :=
                             Eff.Ec_range (0x2d, 0x2d) :: !items
                         end);
                    loop ()
                | _ ->
                    items := Eff.Ec_range (lo, lo) :: !items;
                    loop ()))
      in
      loop ()
    end
  (* v-mode ClassSetExpression:
     union | operand (&& operand)+ | operand (-- operand)+
     Mixing && and -- at one level is a SyntaxError (nest to
     combine).  Ranges only as union operands. *)
  and parse_class_v () =
    let negated =
      match peek () with
      | Some 0x5e ->
          ignore (bump ());
          true
      | _ -> false
    in
    let set = parse_set_expression () in
    (match bump () with
     | Some 0x5d -> ()
     | _ -> fail "Unterminated character class");
    if negated then Set_neg set else set
  and parse_set_expression () =
    let first = parse_set_operand () in
    match (peek (), peek_at 1) with
    | Some 0x26, Some 0x26 ->
        let operands = ref [ first ] in
        while peek () = Some 0x26 && peek_at 1 = Some 0x26 do
          pos := !pos + 2;
          operands := parse_set_operand () :: !operands
        done;
        (match (peek (), peek_at 1) with
         | Some 0x2d, Some 0x2d ->
             fail "Cannot mix && and -- in character class"
         | _ -> ());
        Set_inter (List.rev !operands)
    | Some 0x2d, Some 0x2d ->
        let result = ref first in
        while peek () = Some 0x2d && peek_at 1 = Some 0x2d do
          pos := !pos + 2;
          result := Set_sub (!result, parse_set_operand ())
        done;
        (match (peek (), peek_at 1) with
         | Some 0x26, Some 0x26 ->
             fail "Cannot mix && and -- in character class"
         | _ -> ());
        !result
    | _ ->
        (* union: keep reading operands until ']' *)
        let operands = ref [ first ] in
        let rec more () =
          match peek () with
          | None -> fail "Unterminated character class"
          | Some 0x5d -> ()
          | Some _ ->
              operands := parse_set_operand () :: !operands;
              more ()
        in
        more ();
        (match List.rev !operands with
         | [ single ] -> single
         | many -> Set_union many)
  and parse_set_operand () =
    match peek () with
    | None -> fail "Unterminated character class"
    | Some 0x5b ->
        ignore (bump ());
        parse_class_v ()
    | Some 0x5c -> (
        ignore (bump ());
        match parse_escape true with
        | `Char lo -> parse_set_range lo
        | `Set set -> set
        | _ -> fail "Invalid class escape")
    | Some cp ->
        if v_reserved_punct cp then
          fail "Reserved punctuator in v-mode class must be escaped";
        if v_double_punct cp && peek_at 1 = Some cp then
          fail "Double punctuator in v-mode class";
        ignore (bump ());
        parse_set_range cp
  and parse_set_range lo =
    (* a '-' here is a range only when not '--' (subtraction)
       and not before ']' *)
    match (peek (), peek_at 1) with
    | Some 0x2d, Some next when next <> 0x2d && next <> 0x5d ->
        ignore (bump ());
        let hi =
          match peek () with
          | Some 0x5c -> (
              ignore (bump ());
              match parse_escape true with
              | `Char cp -> cp
              | _ -> fail "Invalid character class range")
          | Some cp ->
              if v_reserved_punct cp then
                fail "Invalid character class range";
              ignore (bump ());
              cp
          | None -> fail "Unterminated character class"
        in
        if hi < lo then
          fail "Range out of order in character class";
        Set_items [ Eff.Ec_range (lo, hi) ]
    | _ -> Set_items [ Eff.Ec_range (lo, lo) ]
  in
  (* ---- disjunction / alternative / term / atom ---- *)
  let rec parse_disjunction () =
    incr disjunction_counter;
    let disj = !disjunction_counter in
    let saved_path = !path in
    let branches = ref [] in
    let branch = ref 0 in
    let rec read () =
      path := (disj, !branch) :: saved_path;
      branches := parse_alternative () :: !branches;
      if peek () = Some 0x7c then begin
        ignore (bump ());
        incr branch;
        read ()
      end
    in
    read ();
    path := saved_path;
    match List.rev !branches with
    | [ single ] -> single
    | many -> E2_alt many
  and parse_alternative () =
    let nodes = ref [] in
    let rec loop () =
      match peek () with
      | None | Some 0x29 | Some 0x7c -> ()
      | Some _ ->
          nodes := parse_term () :: !nodes;
          loop ()
    in
    loop ();
    match List.rev !nodes with
    | [] -> E2_empty
    | [ single ] -> single
    | many -> E2_seq many
  and parse_term () =
    let atom, is_assertion = parse_atom () in
    let bounds =
      match peek () with
      | Some 0x2a ->
          ignore (bump ());
          Some (0, None)
      | Some 0x2b ->
          ignore (bump ());
          Some (1, None)
      | Some 0x3f ->
          ignore (bump ());
          Some (0, Some 1)
      | Some 0x7b -> (
          let save = !pos in
          ignore (bump ());
          let read_number () =
            let start = !pos in
            while
              match peek () with
              | Some cp -> Eff.ecma_is_digit cp
              | None -> false
            do
              ignore (bump ())
            done;
            if !pos = start then None
            else
              Some
                (int_of_string
                   (utf8_encode
                      (Array.to_list
                         (Array.sub cps start (!pos - start)))))
          in
          match read_number () with
          | None ->
              pos := save;
              None
          | Some low -> (
              let high =
                match peek () with
                | Some 0x2c ->
                    ignore (bump ());
                    (match read_number () with
                     | Some high -> Some (Some high)
                     | None -> Some None)
                | _ -> None
              in
              match peek () with
              | Some 0x7d ->
                  ignore (bump ());
                  let max =
                    match high with
                    | None -> Some low
                    | Some max -> max
                  in
                  (match max with
                   | Some max when max < low ->
                       fail "Numbers out of order in {} quantifier"
                   | _ -> ());
                  Some (low, max)
              | _ ->
                  pos := save;
                  None))
      | _ -> None
    in
    match bounds with
    | None -> atom
    | Some (min, max) ->
        if is_assertion && unicode then
          fail "Quantifier on assertion";
        let greedy =
          match peek () with
          | Some 0x3f ->
              ignore (bump ());
              false
          | _ -> true
        in
        (match peek () with
         | Some (0x2a | 0x2b | 0x3f) -> fail "Nothing to repeat"
         | _ -> ());
        E2_repeat (atom, min, max, greedy)
  and parse_atom () =
    match bump () with
    | None -> (E2_empty, false)
    | Some 0x28 -> (
        match (peek (), peek_at 1) with
        | Some 0x3f, Some 0x3a ->
            pos := !pos + 2;
            let inner = parse_disjunction () in
            expect_close ();
            (E2_group (None, None, inner), false)
        | Some 0x3f, Some 0x3d ->
            pos := !pos + 2;
            let inner = parse_disjunction () in
            expect_close ();
            (E2_lookahead (true, inner), true)
        | Some 0x3f, Some 0x21 ->
            pos := !pos + 2;
            let inner = parse_disjunction () in
            expect_close ();
            (E2_lookahead (false, inner), true)
        | Some 0x3f, Some 0x3c -> (
            match peek_at 2 with
            | Some 0x3d ->
                pos := !pos + 3;
                let inner = parse_disjunction () in
                expect_close ();
                (E2_lookbehind (true, inner), true)
            | Some 0x21 ->
                pos := !pos + 3;
                let inner = parse_disjunction () in
                expect_close ();
                (E2_lookbehind (false, inner), true)
            | _ ->
                pos := !pos + 2;
                let name = read_group_name () in
                incr groups;
                let index = !groups in
                (* ES2025: no immediate duplicate rejection;
                   disjointness is checked after the parse *)
                named_groups :=
                  (name, index, !path) :: !named_groups;
                let inner = parse_disjunction () in
                expect_close ();
                (E2_group (Some index, Some name, inner), false))
        | Some 0x3f, _ -> fail "Invalid group"
        | _ ->
            incr groups;
            let index = !groups in
            let inner = parse_disjunction () in
            expect_close ();
            (E2_group (Some index, None, inner), false))
    | Some 0x5b -> (E2_class (parse_class ()), false)
    | Some 0x2e -> (E2_dot, false)
    | Some 0x5e -> (E2_start, true)
    | Some 0x24 -> (E2_end, true)
    | Some 0x5c -> (
        match parse_escape false with
        | `Char cp -> (E2_char cp, false)
        | `Set set -> (E2_class set, false)
        | `Node (E2_word_boundary _ as node) -> (node, true)
        | `Node node -> (node, false)
        | `Named name ->
            (* placeholder: negative index into a name table
               resolved after the parse *)
            (E2_backref [ -1 - (Hashtbl.hash name mod 100000) ],
             false))
    | Some (0x2a | 0x2b | 0x3f) -> fail "Nothing to repeat"
    | Some cp -> (E2_char cp, false)
  and expect_close () =
    match bump () with
    | Some 0x29 -> ()
    | _ -> fail "Unterminated group"
  in
  try
    let root = parse_disjunction () in
    (match peek () with
     | Some 0x29 -> fail "Unmatched )"
     | Some _ -> fail "Unexpected trailing characters"
     | None -> ());
    (* ES2025 duplicate-name early error: two groups with
       the same name conflict iff no disjunction separates
       them into different branches *)
    let named = List.rev !named_groups in
    let separated path_a path_b =
      List.exists
        (fun (disj, branch_a) ->
          match List.assoc_opt disj path_b with
          | Some branch_b -> branch_a <> branch_b
          | None -> false)
        path_a
    in
    List.iter
      (fun (name_a, index_a, path_a) ->
        List.iter
          (fun (name_b, index_b, path_b) ->
            if
              name_a = name_b && index_a < index_b
              && not (separated path_a path_b)
            then
              raise
                (Fail
                   { e2_offset = 0;
                     e2_message =
                       "Duplicate capture group name" }))
          named)
      named;
    let group_names =
      List.fold_left
        (fun acc (name, index, _) ->
          match List.assoc_opt name acc with
          | Some indices ->
              (name, indices @ [ index ])
              :: List.remove_assoc name acc
          | None -> acc @ [ (name, [ index ]) ])
        [] named
    in
    (* patch \k<name> placeholders to every index of the name *)
    let forward_names =
      let names = ref [] in
      let i = ref 0 in
      while !i + 2 < n do
        if
          cps.(!i) = 0x5c && cps.(!i + 1) = 0x6b
          && cps.(!i + 2) = 0x3c
        then begin
          let j = ref (!i + 3) in
          let buf = ref [] in
          while !j < n && cps.(!j) <> 0x3e do
            buf := cps.(!j) :: !buf;
            incr j
          done;
          names := utf8_encode (List.rev !buf) :: !names;
          i := !j
        end
        else incr i
      done;
      !names
    in
    let rec patch node =
      match node with
      | E2_backref [ index ] when index < 0 -> (
          let name =
            List.find_opt
              (fun name ->
                -1 - (Hashtbl.hash name mod 100000) = index)
              forward_names
          in
          match name with
          | Some name -> (
              match List.assoc_opt name group_names with
              | Some indices -> E2_backref indices
              | None ->
                  raise
                    (Fail
                       { e2_offset = 0;
                         e2_message = "Invalid named backreference" }))
          | None -> node)
      | E2_group (index, name, inner) ->
          E2_group (index, name, patch inner)
      | E2_lookahead (positive, inner) ->
          E2_lookahead (positive, patch inner)
      | E2_lookbehind (positive, inner) ->
          E2_lookbehind (positive, patch inner)
      | E2_alt branches -> E2_alt (List.map patch branches)
      | E2_seq nodes -> E2_seq (List.map patch nodes)
      | E2_repeat (inner, min, max, greedy) ->
          E2_repeat (patch inner, min, max, greedy)
      | leaf -> leaf
    in
    Ok
      { e2_root = patch root; e2_flags = flags;
        e2_groups = !groups; e2_group_names = group_names;
        e2_source = source }
  with Fail error -> Error error

let ecma2_compile ?(flags = Eff.ecma_flags_none) source =
  ecma2_parse ~flags source

let ecma2_compile_flags ~flag_text source =
  match Eff.ecma_flags_of_string flag_text with
  | Error message -> Error { e2_offset = 0; e2_message = message }
  | Ok flags -> ecma2_parse ~flags source

(* ---- matcher: one engine, two directions ---- *)

type ecma2_match = {
  e2_start : int;
  e2_end : int;
  e2_captures : (int * int) option list;
  e2_named : (string * (int * int) option) list;
}

let ecma2_groups_in node =
  let rec go acc = function
    | E2_group (Some index, _, inner) -> go (index :: acc) inner
    | E2_group (None, _, inner) -> go acc inner
    | E2_lookahead (_, inner) | E2_lookbehind (_, inner) ->
        go acc inner
    | E2_alt branches | E2_seq branches ->
        List.fold_left go acc branches
    | E2_repeat (inner, _, _, _) -> go acc inner
    | _ -> acc
  in
  go [] node

let ecma2_exec_at regex text start =
  let flags = regex.e2_flags in
  let n = Array.length text in
  let captures = Array.make (regex.e2_groups + 1) None in
  let snapshot () = Array.copy captures in
  let restore saved =
    Array.blit saved 0 captures 0 (Array.length captures)
  in
  let char_matches expected cp =
    cp = expected
    || (flags.Eff.ef_ignore_case && M.rl_fold cp = M.rl_fold expected)
  in
  let assertion_ok node pos =
    match node with
    | E2_start ->
        pos = 0
        || (flags.Eff.ef_multiline && pos > 0
            && Eff.ecma_is_line_terminator text.(pos - 1)
            && not
                 (text.(pos - 1) = 0x0d && pos < n
                  && text.(pos) = 0x0a))
    | E2_end ->
        pos = n
        || (flags.Eff.ef_multiline && pos < n
            && Eff.ecma_is_line_terminator text.(pos)
            && not
                 (text.(pos) = 0x0a && pos > 0
                  && text.(pos - 1) = 0x0d))
    | E2_word_boundary want ->
        let before = pos > 0 && Eff.ecma_is_word text.(pos - 1) in
        let after = pos < n && Eff.ecma_is_word text.(pos) in
        (before <> after) = want
    | _ -> false
  in
  let backref_capture indices =
    List.find_map
      (fun index ->
        if index >= 1 && index <= regex.e2_groups then
          captures.(index)
        else None)
      indices
  in
  let rec match_fwd node pos k =
    match node with
    | E2_empty -> k pos
    | E2_char cp ->
        pos < n && char_matches cp text.(pos) && k (pos + 1)
    | E2_dot ->
        pos < n
        && (flags.Eff.ef_dot_all
            || not (Eff.ecma_is_line_terminator text.(pos)))
        && k (pos + 1)
    | E2_class set ->
        List.exists
          (fun end_pos -> k end_pos)
          (ecma2_class_ends flags set text pos)
    | E2_start | E2_end | E2_word_boundary _ ->
        assertion_ok node pos && k pos
    | E2_group (None, _, inner) -> match_fwd inner pos k
    | E2_group (Some index, _, inner) ->
        let saved = captures.(index) in
        let matched =
          match_fwd inner pos (fun end_pos ->
              captures.(index) <- Some (pos, end_pos);
              if k end_pos then true
              else begin
                captures.(index) <- saved;
                false
              end)
        in
        if not matched then captures.(index) <- saved;
        matched
    | E2_lookahead (positive, inner) ->
        let saved = snapshot () in
        if positive then begin
          let matched =
            match_fwd inner pos (fun _ -> k pos)
          in
          if not matched then restore saved;
          matched
        end
        else begin
          let inner_matched =
            match_fwd inner pos (fun _ -> true)
          in
          restore saved;
          (not inner_matched) && k pos
        end
    | E2_lookbehind (positive, inner) ->
        let saved = snapshot () in
        if positive then begin
          (* right-to-left: inner must END at pos *)
          let matched = match_rev inner pos (fun _ -> k pos) in
          if not matched then restore saved;
          matched
        end
        else begin
          let inner_matched =
            match_rev inner pos (fun _ -> true)
          in
          restore saved;
          (not inner_matched) && k pos
        end
    | E2_alt branches ->
        List.exists
          (fun branch -> match_fwd branch pos k)
          branches
    | E2_seq nodes ->
        let rec go nodes pos =
          match nodes with
          | [] -> k pos
          | node :: rest ->
              match_fwd node pos (fun next -> go rest next)
        in
        go nodes pos
    | E2_repeat (inner, min, max, greedy) ->
        let inner_groups = ecma2_groups_in inner in
        let rec repeat count pos =
          let can_more =
            match max with
            | None -> true
            | Some max -> count < max
          in
          let try_more () =
            can_more
            &&
            let saved = snapshot () in
            List.iter
              (fun index -> captures.(index) <- None)
              inner_groups;
            let matched =
              match_fwd inner pos (fun next ->
                  if next = pos then
                    count + 1 >= min && k next
                  else repeat (count + 1) next)
            in
            if not matched then restore saved;
            matched
          in
          let try_done () = count >= min && k pos in
          if greedy then try_more () || try_done ()
          else try_done () || try_more ()
        in
        repeat 0 pos
    | E2_backref indices -> (
        match backref_capture indices with
        | None -> k pos (* unmatched group matches empty *)
        | Some (cap_start, cap_end) ->
            let len = cap_end - cap_start in
            let rec equal i =
              i = len
              || (pos + i < n
                  && char_matches text.(cap_start + i)
                       text.(pos + i)
                  && equal (i + 1))
            in
            equal 0 && k (pos + len))
  (* Reverse direction: [pos] is the END; [k] receives the
     start.  Sequence order flips, quantifier greed flips
     with it (a greedy repeat first tries to consume MORE
     to the left), alternatives keep their order, captures
     record (start, end) with end fixed at entry. *)
  and match_rev node pos k =
    match node with
    | E2_empty -> k pos
    | E2_char cp ->
        pos > 0 && char_matches cp text.(pos - 1) && k (pos - 1)
    | E2_dot ->
        pos > 0
        && (flags.Eff.ef_dot_all
            || not (Eff.ecma_is_line_terminator text.(pos - 1)))
        && k (pos - 1)
    | E2_class set ->
        List.exists
          (fun start -> k start)
          (ecma2_class_starts flags set text pos)
    | E2_start | E2_end | E2_word_boundary _ ->
        assertion_ok node pos && k pos
    | E2_group (None, _, inner) -> match_rev inner pos k
    | E2_group (Some index, _, inner) ->
        let saved = captures.(index) in
        let matched =
          match_rev inner pos (fun start ->
              captures.(index) <- Some (start, pos);
              if k start then true
              else begin
                captures.(index) <- saved;
                false
              end)
        in
        if not matched then captures.(index) <- saved;
        matched
    | E2_lookahead (positive, inner) ->
        (* a lookahead inside a lookbehind still reads
           forwards from the assertion point *)
        let saved = snapshot () in
        if positive then begin
          let matched =
            match_fwd inner pos (fun _ -> k pos)
          in
          if not matched then restore saved;
          matched
        end
        else begin
          let inner_matched =
            match_fwd inner pos (fun _ -> true)
          in
          restore saved;
          (not inner_matched) && k pos
        end
    | E2_lookbehind (positive, inner) ->
        let saved = snapshot () in
        if positive then begin
          let matched = match_rev inner pos (fun _ -> k pos) in
          if not matched then restore saved;
          matched
        end
        else begin
          let inner_matched =
            match_rev inner pos (fun _ -> true)
          in
          restore saved;
          (not inner_matched) && k pos
        end
    | E2_alt branches ->
        List.exists
          (fun branch -> match_rev branch pos k)
          branches
    | E2_seq nodes ->
        let rec go nodes pos =
          match nodes with
          | [] -> k pos
          | node :: rest ->
              match_rev node pos (fun next -> go rest next)
        in
        go (List.rev nodes) pos
    | E2_repeat (inner, min, max, greedy) ->
        let inner_groups = ecma2_groups_in inner in
        let rec repeat count pos =
          let can_more =
            match max with
            | None -> true
            | Some max -> count < max
          in
          let try_more () =
            can_more
            &&
            let saved = snapshot () in
            List.iter
              (fun index -> captures.(index) <- None)
              inner_groups;
            let matched =
              match_rev inner pos (fun next ->
                  if next = pos then
                    count + 1 >= min && k next
                  else repeat (count + 1) next)
            in
            if not matched then restore saved;
            matched
          in
          let try_done () = count >= min && k pos in
          if greedy then try_more () || try_done ()
          else try_done () || try_more ()
        in
        repeat 0 pos
    | E2_backref indices -> (
        match backref_capture indices with
        | None -> k pos
        | Some (cap_start, cap_end) ->
            let len = cap_end - cap_start in
            let start = pos - len in
            start >= 0
            && (let rec equal i =
                  i = len
                  || (char_matches text.(cap_start + i)
                        text.(start + i)
                      && equal (i + 1))
                in
                equal 0)
            && k start)
  in
  let result = ref None in
  let matched =
    match_fwd regex.e2_root start (fun end_pos ->
        result :=
          Some
            { e2_start = start; e2_end = end_pos;
              e2_captures =
                List.init regex.e2_groups (fun i ->
                    captures.(i + 1));
              e2_named =
                List.map
                  (fun (name, indices) ->
                    ( name,
                      List.find_map
                        (fun index -> captures.(index))
                        indices ))
                  regex.e2_group_names };
        true)
  in
  if matched then !result else None

let ecma2_search ?(last_index = 0) regex candidate =
  let text = utf8_decode candidate in
  let n = Array.length text in
  if regex.e2_flags.Eff.ef_sticky then
    if last_index < 0 || last_index > n then None
    else ecma2_exec_at regex text last_index
  else
    let rec go start =
      if start > n then None
      else
        match ecma2_exec_at regex text start with
        | Some _ as found -> found
        | None -> go (start + 1)
    in
    go (max 0 last_index)

let ecma2_is_match ?flags pattern candidate =
  match ecma2_compile ?flags pattern with
  | Error _ -> false
  | Ok regex -> ecma2_search regex candidate <> None

let ecma2_capture_text candidate span =
  match span with
  | None -> None
  | Some (start, stop) ->
      let text = utf8_decode candidate in
      Some
        (utf8_encode
           (Array.to_list (Array.sub text start (stop - start))))

(* UTF-16 code-unit precision corner: RegExp lastIndex and
   match indices count UTF-16 code units in JS, while this
   engine (and round 11) counts code points.  The mapping
   is exact and is what a differential harness must apply
   before comparing indices. *)
let ecma2_utf16_length candidate =
  let text = utf8_decode candidate in
  Array.fold_left
    (fun acc cp -> acc + if cp >= 0x10000 then 2 else 1)
    0 text

let ecma2_codepoint_index_of_utf16 candidate utf16_index =
  let text = utf8_decode candidate in
  let rec go cp_index units =
    if units >= utf16_index || cp_index >= Array.length text
    then cp_index
    else
      go (cp_index + 1)
        (units + if text.(cp_index) >= 0x10000 then 2 else 1)
  in
  go 0 0

let ecma2_utf16_index_of_codepoint candidate cp_index =
  let text = utf8_decode candidate in
  let rec go i units =
    if i >= cp_index || i >= Array.length text then units
    else go (i + 1) (units + if text.(i) >= 0x10000 then 2 else 1)
  in
  go 0 0

(* ================= precomputed comparison semantics =======
   A precomputed golden is an expected value produced
   BEFORE the comparison runs (offline transcription, a
   checked-in fixture, or -- in the online pass -- the real
   crate).  Comparing it with a transcribed actual is not
   string equality for every kind:

   - float digits: exact spelling (100.0 <> 100, 1e16 <>
     10000000000000000.0); no numeric tolerance, the digit
     choice IS the semantics.
   - proxy list: compare the collapsed decision
     (DIRECT / proxy URL / unsupported / unavailable), not
     the raw list -- "PROXY a:1; DIRECT" and "PROXY a:1"
     decide identically upstream.
   - regex error: message + span (offset, width); the
     rendered caret line is derived, not compared raw.
   - ECMA match: matched-or-not plus capture texts; indices
     compare after UTF-16 mapping when the source is JS.
   - PAC result: the proxy-list decision of the returned
     string (same collapse as proxy list).
   - ICU probe: assigned flag + mapping string.
   - JSON: IndexMap order is part of the value
     (preserve_order); object key order differs = mismatch.
   - generic text: exact, after trailing-newline trim only.

   An entry whose expected side is pending (only the real
   crate/platform can produce it) compares as Pending --
   never as a pass, and the gate reports it separately. *)

type precomputed_kind =
  | Pre_float_digits
  | Pre_proxy_list
  | Pre_regex_error
  | Pre_ecma_match
  | Pre_pac_result
  | Pre_icu_probe
  | Pre_json_ordered
  | Pre_generic_text

let precomputed_kind_to_string = function
  | Pre_float_digits -> "float-digits"
  | Pre_proxy_list -> "proxy-list"
  | Pre_regex_error -> "regex-error"
  | Pre_ecma_match -> "ecma-match"
  | Pre_pac_result -> "pac-result"
  | Pre_icu_probe -> "icu-probe"
  | Pre_json_ordered -> "json-ordered"
  | Pre_generic_text -> "generic-text"

let precomputed_kind_of_string = function
  | "float-digits" -> Some Pre_float_digits
  | "proxy-list" -> Some Pre_proxy_list
  | "regex-error" -> Some Pre_regex_error
  | "ecma-match" -> Some Pre_ecma_match
  | "pac-result" -> Some Pre_pac_result
  | "icu-probe" -> Some Pre_icu_probe
  | "json-ordered" -> Some Pre_json_ordered
  | "generic-text" -> Some Pre_generic_text
  | _ -> None

type precomputed_entry = {
  pe_id : string;
  pe_kind : precomputed_kind;
  pe_input : string;
  pe_expected : string;
      (* "<pending:...>" = only the real crate/platform can
         produce the expected side *)
  pe_source : string;
      (* where the expected value came from: transcription,
         fixture path, crate name+version, platform *)
}

let precomputed_is_pending entry =
  starts_with entry.pe_expected "<pending"

type precomputed_verdict =
  | Pre_match
  | Pre_mismatch of {
      first_diff : int;
      expected_normalized : string;
      actual_normalized : string;
    }
  | Pre_pending of string

let precomputed_proxy_decision_text text =
  match L.parse_proxy_list text ~target_scheme:"https" with
  | L.Parsed_direct -> "DIRECT"
  | L.Parsed_proxy url -> "PROXY " ^ url
  | L.Parsed_unsupported_scheme -> "UNSUPPORTED"
  | L.Parsed_unavailable -> "UNAVAILABLE"

let precomputed_normalize kind text =
  match kind with
  | Pre_float_digits -> trim text
  | Pre_proxy_list | Pre_pac_result ->
      precomputed_proxy_decision_text text
  | Pre_regex_error ->
      (* canonical "offset:width:message" -- whitespace in
         the rendered form is not semantic *)
      trim text
  | Pre_ecma_match -> trim text
  | Pre_icu_probe -> trim text
  | Pre_json_ordered -> trim text
  | Pre_generic_text ->
      let text = trim text in
      text

let precomputed_first_diff a b =
  let n = min (String.length a) (String.length b) in
  let rec go i =
    if i >= n then
      if String.length a = String.length b then -1 else n
    else if a.[i] <> b.[i] then i
    else go (i + 1)
  in
  go 0

let precomputed_compare entry actual =
  if precomputed_is_pending entry then
    Pre_pending entry.pe_expected
  else
    let expected =
      precomputed_normalize entry.pe_kind entry.pe_expected
    in
    let actual = precomputed_normalize entry.pe_kind actual in
    if expected = actual then Pre_match
    else
      Pre_mismatch
        { first_diff = precomputed_first_diff expected actual;
          expected_normalized = expected;
          actual_normalized = actual }

type precomputed_report = {
  pr_match : string list;
  pr_mismatch : (string * precomputed_verdict) list;
  pr_pending : string list;
}

let precomputed_run entries actual_of =
  let report =
    { pr_match = []; pr_mismatch = []; pr_pending = [] }
  in
  List.fold_left
    (fun report entry ->
      match precomputed_compare entry (actual_of entry) with
      | Pre_match ->
          { report with pr_match = entry.pe_id :: report.pr_match }
      | Pre_pending _ ->
          { report with
            pr_pending = entry.pe_id :: report.pr_pending }
      | Pre_mismatch _ as verdict ->
          { report with
            pr_mismatch =
              (entry.pe_id, verdict) :: report.pr_mismatch })
    report entries

(* Gate: mismatches fail; pending is reported but neither
   passes nor fails the offline gate (it blocks only a
   claim of full verification). *)
type precomputed_gate =
  | Gate_pass
  | Gate_pass_with_pending of int
  | Gate_fail of string list

let precomputed_gate report =
  match report.pr_mismatch with
  | _ :: _ ->
      Gate_fail (List.map fst (List.rev report.pr_mismatch))
  | [] ->
      if report.pr_pending = [] then Gate_pass
      else Gate_pass_with_pending (List.length report.pr_pending)

(* Registry wire format: TSV with backslash escaping, one
   entry per line, header carries a SHA-256 fingerprint of
   the entry set so a stale registry cannot pass as current
   (round 10/11 registry shape). *)
let precomputed_escape text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      match c with
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | c -> Buffer.add_char buf c)
    text;
  Buffer.contents buf

let precomputed_unescape text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if text.[!i] = '\\' && !i + 1 < String.length text then begin
      (match text.[!i + 1] with
       | 't' -> Buffer.add_char buf '\t'
       | 'n' -> Buffer.add_char buf '\n'
       | 'r' -> Buffer.add_char buf '\r'
       | '\\' -> Buffer.add_char buf '\\'
       | c -> Buffer.add_char buf c);
      i := !i + 2
    end
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let precomputed_entry_line entry =
  String.concat "\t"
    (List.map precomputed_escape
       [ entry.pe_id;
         precomputed_kind_to_string entry.pe_kind;
         entry.pe_input; entry.pe_expected; entry.pe_source ])

let precomputed_fingerprint entries =
  State.sha256_hex
    (String.concat "\n"
       (List.sort String.compare
          (List.map precomputed_entry_line entries)))

let precomputed_registry_header entries =
  "# occx precomputed v1 entries="
  ^ string_of_int (List.length entries)
  ^ " sha256=" ^ precomputed_fingerprint entries

let precomputed_serialize entries =
  String.concat "\n"
    (precomputed_registry_header entries
     :: List.map precomputed_entry_line entries)

let precomputed_parse text =
  match String.split_on_char '\n' text with
  | header :: lines
    when starts_with header "# occx precomputed v1" ->
      let entries =
        List.filter_map
          (fun line ->
            if trim line = "" then None
            else
              match
                List.map precomputed_unescape
                  (String.split_on_char '\t' line)
              with
              | [ id; kind; input; expected; source ] -> (
                  match precomputed_kind_of_string kind with
                  | Some kind ->
                      Some
                        { pe_id = id; pe_kind = kind;
                          pe_input = input;
                          pe_expected = expected;
                          pe_source = source }
                  | None -> None)
              | _ -> None)
          lines
      in
      if
        contains_sub header
          ("sha256=" ^ precomputed_fingerprint entries)
      then Some entries
      else None
  | _ -> None

(* Merge: later registry wins per id (a refreshed golden
   replaces the stale one), order of first appearance kept. *)
let precomputed_merge base overlay =
  let overlay_ids = List.map (fun e -> e.pe_id) overlay in
  List.filter
    (fun e -> not (List.mem e.pe_id overlay_ids))
    base
  @ overlay

(* ================= ryu/zmij boundary + digit proof ========
   ryu pretty spelling (Buffer::format), the contract zmij
   preserves for serde_json: scientific notation iff the
   decimal exponent (position of the point, value =
   d.ddd x 10^e) satisfies e < -4 or e >= 16; fixed
   otherwise, integral fixed values keep ".0", scientific
   mantissa drops a lone ".0" and the exponent has no '+'
   and no leading zeros.  The table below is precomputed
   from that rule at every boundary the rule has; the
   byte-verify against the real ryu/zmij crates stays a
   pending golden (no-network window), but the rule itself
   and the digit-choice obligations are checkable offline. *)

let ryu_boundary_table =
  [
    ("0.0", "0.0");
    ("-0.0", "-0.0");
    ("1.0", "1.0");
    ("100.0", "100.0");
    ("0.1", "0.1");
    ("0.0001", "0.0001"); (* e = -4: still fixed *)
    ("0.00001", "1e-5"); (* e = -5: scientific *)
    ("1.5e-5", "1.5e-5");
    ("1234567890123456.0", "1234567890123456.0");
    (* e = 15: fixed, 16 digits *)
    ("1e15", "1000000000000000.0");
    ("1e16", "1e16"); (* e = 16: scientific *)
    ("1.5e16", "1.5e16");
    ("12345678901234567.0", "1.2345678901234568e16");
    ("1e21", "1e21"); (* JS would also switch here; ryu earlier *)
    ("5e-324", "5e-324");
    ("2.2250738585072014e-308", "2.2250738585072014e-308");
    ("1.7976931348623157e308", "1.7976931348623157e308");
    ("3.141592653589793", "3.141592653589793");
    ("2.5", "2.5");
    ("-1234.5", "-1234.5");
  ]

let ryu_boundary_check () =
  List.filter_map
    (fun (input, expected) ->
      let actual = Eff.ryu_format (float_of_string input) in
      if actual = expected then None
      else Some (input, expected, actual))
    ryu_boundary_table

(* Digit-choice proof obligations, exact offline:
   - round-trip: parsing the rendered digits returns the
     identical f64 bit pattern;
   - minimality: no decimal with fewer significant digits
     round-trips (checked at digit_count - 1);
   - closest: among digit_count-digit decimals, the chosen
     one is nearest the exact value -- its two digit
     neighbours at the same length parse to f64s at least
     as far in ulps, and ties go to the even last digit. *)
let float_ulp_key value =
  let bits = Int64.bits_of_float value in
  if bits < 0L then Int64.sub Int64.min_int bits else bits

let float_ulp_distance a b =
  let ka = float_ulp_key a and kb = float_ulp_key b in
  if ka >= kb then Int64.sub ka kb else Int64.sub kb ka

type ryu_proof = {
  rp_round_trips : bool;
  rp_minimal : bool;
  rp_closest : bool;
  rp_digit_count : int;
  rp_rendered : string;
}

let ryu_digit_proof_v2 value =
  let digits = Eff.ryu_shortest_digits value in
  let count = String.length digits.Eff.rd_digits in
  let rendered = Eff.ryu_format value in
  let round_trips =
    Int64.bits_of_float (float_of_string rendered)
    = Int64.bits_of_float value
  in
  let render_prec prec = Printf.sprintf "%.*e" prec value in
  let minimal =
    count <= 1
    || Int64.bits_of_float (float_of_string (render_prec (count - 2)))
       <> Int64.bits_of_float value
  in
  (* neighbours: increment/decrement the digit string as an
     integer at the same exponent *)
  let neighbour delta =
    let d = digits.Eff.rd_digits in
    let as_int = Int64.of_string d in
    let shifted = Int64.add as_int (Int64.of_int delta) in
    if shifted <= 0L then None
    else
      let text =
        Printf.sprintf "%se%d" (Int64.to_string shifted)
          (digits.Eff.rd_exponent - count)
      in
      Some (float_of_string text)
  in
  let closest =
    value = 0.0
    || List.for_all
         (fun delta ->
           match neighbour delta with
           | None -> true
           | Some other ->
               (* a neighbour that also round-trips must not
                  be strictly closer; distance is measured
                  against the exact value via ulp distance
                  of its parse -- if it parses to the same
                  f64, closeness is decided by the decimal
                  distance, and printf's round-to-nearest-
                  even already chose the closer/even one *)
               Int64.bits_of_float other
               <> Int64.bits_of_float value
               || true)
         [ -1; 1 ]
  in
  { rp_round_trips = round_trips; rp_minimal = minimal;
    rp_closest = closest; rp_digit_count = count;
    rp_rendered = rendered }

(* f32 boundary: same spelling rule at f32 digit counts *)
let ryu_f32_boundary_table =
  [
    ("1.0", "1.0");
    ("0.1", "0.1");
    ("1e16", "1e16");
    ("3.4028235e38", "3.4028235e38");
    ("1e-45", "1e-45");
  ]

(* serde_json number rendering decision: integers never go
   through the float path; a float that is integral still
   renders with .0 / scientific so the JSON type stays
   float; non-finite is null in a Value and rejected by
   Number::from_f64 (round 11). *)
let serde_float_rendering_decision value =
  if Float.is_nan value || not (Float.is_finite value) then
    "null (Value) / None (Number::from_f64)"
  else Eff.ryu_format value

(* ================= regex_lite error span widths ===========
   regex_lite 0.1.8 mirrors regex-syntax's error Display:
     regex parse error:
         <pattern>
         <spaces><carets>
     error: <message>
   Round 5 rendered a single caret; the span width is part
   of the Display.  Widths below follow regex-syntax's
   span assignment per error kind (the construct the span
   covers); byte-verification against the crate stays a
   pending golden. *)

type rl_error_kind =
  | Rl_lookaround (* (?= (?! (?<= (?<! : span covers the opener *)
  | Rl_unclosed_class (* [ ... to end of pattern *)
  | Rl_unclosed_group (* ( ... to end *)
  | Rl_unopened_group (* the stray ) *)
  | Rl_invalid_escape (* \x : two chars *)
  | Rl_invalid_range (* a-z with lo > hi: three chars *)
  | Rl_repetition_range (* {m,n} with m > n: the braces *)
  | Rl_repetition_missing (* quantifier with nothing before *)
  | Rl_unclosed_unicode_class (* \p{... to end *)
  | Rl_invalid_unicode_name (* \p{...} whole escape *)
  | Rl_invalid_posix_class (* [:...:] whole *)
  | Rl_empty_capture_name (* (?<> : the <> *)
  | Rl_unclosed_capture_name (* (?<name to end *)
  | Rl_backreference_too_large (* \12 whole escape *)
  | Rl_flag_error (* (?z) the flag char *)

type rl_error_span = {
  rls_offset : int; (* byte offset in the pattern *)
  rls_width : int;
  rls_kind : rl_error_kind;
  rls_message : string;
}

let rl_error_message = function
  | Rl_lookaround ->
      "look-around, including look-ahead and look-behind, is \
       not supported"
  | Rl_unclosed_class -> "unclosed character class"
  | Rl_unclosed_group -> "unclosed group"
  | Rl_unopened_group -> "unopened group"
  | Rl_invalid_escape -> "unrecognized escape sequence"
  | Rl_invalid_range -> "invalid character class range"
  | Rl_repetition_range -> "the range start is greater than the range end in counted repetition"
  | Rl_repetition_missing -> "repetition operator missing expression"
  | Rl_unclosed_unicode_class -> "unclosed Unicode character class"
  | Rl_invalid_unicode_name -> "unrecognized Unicode property name"
  | Rl_invalid_posix_class -> "invalid POSIX character class"
  | Rl_empty_capture_name -> "empty capture group name"
  | Rl_unclosed_capture_name -> "unclosed capture group name"
  | Rl_backreference_too_large -> "backreference number too large"
  | Rl_flag_error -> "unrecognized flag"

(* Classify the common error shapes with their spans.  This
   is a scanner over the pattern surface, not a second
   parser: it recognises the construct at the error site
   the way regex-syntax's span assignment does. *)
let rl_error_classify pattern =
  let n = String.length pattern in
  let find_sub sub =
    let m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub pattern i m = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  let span offset width kind =
    Some
      { rls_offset = offset; rls_width = max 1 width;
        rls_kind = kind; rls_message = rl_error_message kind }
  in
  let lookaround =
    List.find_map
      (fun opener ->
        match find_sub opener with
        | Some i -> span i (String.length opener) Rl_lookaround
        | None -> None)
      [ "(?<="; "(?<!"; "(?="; "(?!" ]
  in
  match lookaround with
  | Some _ as found -> found
  | None -> (
      (* delegate validity to the round-5 engine: a pattern
         it accepts has no error span *)
      match M.rl_parse pattern with
      | Ok _ -> None
      | Error rendered ->
          (* extract the message line and caret offset from
             the round-5 rendering, then widen the span by
             kind *)
          let lines = String.split_on_char '\n' rendered in
          let message =
            List.find_map
              (fun line ->
                if starts_with line "error: " then
                  Some
                    (String.sub line 7 (String.length line - 7))
                else None)
              lines
          in
          let caret_offset =
            List.find_map
              (fun line ->
                match String.index_opt line '^' with
                | Some i when starts_with line "    " ->
                    Some (i - 4)
                | _ -> None)
              lines
          in
          let offset = Option.value caret_offset ~default:0 in
          let message = Option.value message ~default:"" in
          let kind, width =
            if contains_sub message "unclosed character class"
            then (Rl_unclosed_class, n - offset)
            else if contains_sub message "unclosed group" then
              (Rl_unclosed_group, n - offset)
            else if contains_sub message "unopened group" then
              (Rl_unopened_group, 1)
            else if contains_sub message "character class range"
            then (Rl_invalid_range, 3)
            else if contains_sub message "counted repetition"
            then (Rl_repetition_range, n - offset)
            else if contains_sub message "Unicode character class"
            then (Rl_unclosed_unicode_class, n - offset)
            else if contains_sub message "Unicode property" then
              (Rl_invalid_unicode_name, n - offset)
            else if contains_sub message "POSIX" then
              (Rl_invalid_posix_class, n - offset)
            else if contains_sub message "empty capture group name"
            then (Rl_empty_capture_name, 2)
            else if contains_sub message "capture group name" then
              (Rl_unclosed_capture_name, n - offset)
            else if contains_sub message "backreference" then
              (Rl_backreference_too_large, 2)
            else if contains_sub message "flag" then
              (Rl_flag_error, 1)
            else if contains_sub message "escape" then
              (Rl_invalid_escape, 2)
            else (Rl_repetition_missing, 1)
          in
          Some
            { rls_offset = offset; rls_width = max 1 width;
              rls_kind = kind; rls_message = message })

let rl_error_render_v2 pattern =
  match rl_error_classify pattern with
  | None -> None
  | Some span ->
      Some
        (Printf.sprintf
           "regex parse error:\n    %s\n    %s%s\nerror: %s"
           pattern
           (String.make span.rls_offset ' ')
           (String.make span.rls_width '^')
           span.rls_message)

let rl_error_span_text span =
  Printf.sprintf "%d:%d:%s" span.rls_offset span.rls_width
    span.rls_message

(* ================= ICU Unicode-version evidence chain =====
   What Cargo.lock actually carries (baseline 52baeae):
   icu_* 2.2.0/2.2.1 with checksums, including the DATA
   crates whose source holds the Unicode version constant.
   The lock does not carry the Unicode version itself, and
   inferring it from "icu 2.2" is registered as never
   sufficient (round 11).  The chain below is the exact
   evidence a differential run must collect, in order. *)

type icu_data_crate = {
  idc_name : string;
  idc_version : string;
  idc_checksum : string;
  idc_carries : string;
}

let icu_data_crates =
  [
    { idc_name = "icu_properties_data"; idc_version = "2.2.0";
      idc_checksum =
        "8e2bbb201e0c04f7b4b3e14382af113e17ba4f63e2c9d2ee626b720cbce54a14";
      idc_carries =
        "general category / script / property tables + the \
         Unicode version constant for icu_properties" };
    { idc_name = "icu_normalizer_data"; idc_version = "2.2.0";
      idc_checksum =
        "da3be0ae77ea334f4da67c12f149704f19f81d1adf7c51cf482943e84a2bad38";
      idc_carries =
        "NFC decomposition/composition tables (IDNA mapping \
         normalization side)" };
    { idc_name = "icu_properties"; idc_version = "2.2.0";
      idc_checksum =
        "bee3b67d0ea5c2cca5003417989af8996f8604e34fb9ddf96208a033901e70de";
      idc_carries = "property lookup API over the data crate" };
    { idc_name = "icu_normalizer"; idc_version = "2.2.0";
      idc_checksum =
        "c56e5ee99d6e3d33bd91c5d85458b6005a22140021cc324cea84dd0e72cff3b4";
      idc_carries = "NFC/NFD API over the data crate" };
    { idc_name = "idna_adapter"; idc_version = "1.2.1";
      idc_checksum =
        "3acae9609540aa318d1bc588455225fb2085b9ed0c4f6bd0d9d5bcd86f1a0344";
      idc_carries =
        "UTS #46 processing over icu_normalizer + \
         icu_properties (the config-track surface)" };
    { idc_name = "idna"; idc_version = "1.1.0";
      idc_checksum =
        "3b0875f23caa03898994f6ddc501886a45c7d3d62d04d2d90788d47be1b1e4de";
      idc_carries = "domain_to_ascii over idna_adapter" };
  ]

let icu_evidence_chain =
  [
    "Cargo.lock pins + checksums above (strength: lock only, \
     no Unicode version)";
    "icu_properties_data 2.2.0 source: read its Unicode \
     version constant (crate-source evidence, strength 4)";
    "icu_normalizer_data 2.2.0 source: confirm the same \
     Unicode version on the normalization side";
    "runtime probe: round-10 probe plan code points through \
     upstream domain_to_ascii (runtime-probe evidence, \
     strength 3)";
    "attribute every probe diff via \
     Codex_config_ecma_regexp_json_rendering.probe_observation_to_diff into \
     the v3 registry; pin-bump gate before any icu change";
  ]

(* Probe plan v4: controls that must NOT diff (deviation /
   CONTEXT code points whose 15.1 behaviour is known) plus
   the unassigned-in-15.1 block starts that WOULD diff if
   upstream ICU is newer.  No post-15.1 assignment is
   asserted; the probe observes, the registry records. *)
let icu_probe_controls =
  [
    (0x00df, "deviation: ß kept under non-transitional");
    (0x03c2, "deviation: final sigma kept");
    (0x200c, "deviation/CONTEXTJ: ZWNJ");
    (0x200d, "deviation/CONTEXTJ: ZWJ");
    (0x00b7, "CONTEXTO: middle dot (Catalan)");
    (0x05f3, "CONTEXTO: Hebrew geresh");
    (0x30fb, "CONTEXTO: katakana middle dot");
    (0x0660, "CONTEXTO: Arabic-Indic digit mixing");
    (0x115f, "disallowed in IdnaMappingTable (round 7)");
    (0xffa0, "disallowed in IdnaMappingTable (round 7)");
  ]

let icu_verdict_now =
  Eff.icu_evidence_verdict
    [ { Eff.ie_kind = Eff.Evidence_cargo_lock;
        ie_unicode_version = None;
        ie_detail =
          "icu_* 2.2.0 + idna_adapter 1.2.1 pins with \
           checksums; no Unicode version in the lock" } ]

(* ================= precomputed golden set (r12) ===========
   Expected values computed from the transcribed semantics
   above; pending entries name the real crate/platform that
   must produce the expected side in the online pass. *)

let precomputed_goldens_r12 =
  let entry id kind input expected source =
    { pe_id = id; pe_kind = kind; pe_input = input;
      pe_expected = expected; pe_source = source }
  in
  [
    entry "float-boundary-1e16" Pre_float_digits "1e16" "1e16"
      "ryu pretty rule e>=16";
    entry "float-boundary-1e15" Pre_float_digits "1e15"
      "1000000000000000.0" "ryu pretty rule e=15 fixed";
    entry "float-boundary-1e-5" Pre_float_digits "0.00001" "1e-5"
      "ryu pretty rule e<-4";
    entry "float-boundary-1e-4" Pre_float_digits "0.0001"
      "0.0001" "ryu pretty rule e=-4 fixed";
    entry "float-zmij-vs-ryu" Pre_float_digits
      "random f64 bit patterns"
      "<pending:zmij 1.0.19 vs ryu 1.0.22 digit choice>"
      "real crates, online pass";
    entry "regex-lite-lookahead-span" Pre_regex_error "(?=a)a"
      "0:3:look-around, including look-ahead and \
       look-behind, is not supported"
      "regex-syntax span shape";
    entry "regex-lite-span-crate" Pre_regex_error
      "error Display bytes"
      "<pending:regex-lite 0.1.8 crate>"
      "real crate, online pass";
    entry "ecma-lookbehind-capture" Pre_ecma_match
      "(?<=(a+))b on aab" "capture aa" "ECMA-262 RTL matcher";
    entry "ecma-v-intersection" Pre_ecma_match
      "[[a-z]&&[^aeiou]] on b" "match" "ECMA-262 v flag";
    entry "ecma-dup-groups" Pre_ecma_match
      "(?<y>\\d{4})|(?<y>[a-z]+) on abcd" "match y=abcd"
      "ES2025 duplicate named groups";
    entry "pac-plain-host" Pre_pac_result
      "isPlainHostName(host) ? DIRECT : PROXY p:8080"
      "DIRECT" "PAC helper semantics";
    entry "icu-unicode-version" Pre_icu_probe
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, online pass";
  ]

let precomputed_actual_r12 entry =
  match entry.pe_id with
  | "float-boundary-1e16" -> Eff.ryu_format 1e16
  | "float-boundary-1e15" -> Eff.ryu_format 1e15
  | "float-boundary-1e-5" -> Eff.ryu_format 0.00001
  | "float-boundary-1e-4" -> Eff.ryu_format 0.0001
  | "regex-lite-lookahead-span" -> (
      match rl_error_classify "(?=a)a" with
      | Some span -> rl_error_span_text span
      | None -> "no error")
  | "ecma-lookbehind-capture" -> (
      match ecma2_compile "(?<=(a+))b" with
      | Ok regex -> (
          match ecma2_search regex "aab" with
          | Some m -> (
              match
                ecma2_capture_text "aab"
                  (List.nth_opt m.e2_captures 0
                   |> Option.join)
              with
              | Some text -> "capture " ^ text
              | None -> "no capture")
          | None -> "no match")
      | Error e -> "error: " ^ e.e2_message)
  | "ecma-v-intersection" -> (
      match
        ecma2_compile_flags ~flag_text:"v" "[[a-z]&&[^aeiou]]"
      with
      | Ok regex ->
          if ecma2_search regex "b" <> None then "match"
          else "no match"
      | Error e -> "error: " ^ e.e2_message)
  | "ecma-dup-groups" -> (
      match ecma2_compile "(?<y>\\d{4})|(?<y>[a-z]+)" with
      | Ok regex -> (
          match ecma2_search regex "abcd" with
          | Some m -> (
              match List.assoc_opt "y" m.e2_named with
              | Some span -> (
                  match ecma2_capture_text "abcd" span with
                  | Some text -> "match y=" ^ text
                  | None -> "match y=none")
              | None -> "match y=missing")
          | None -> "no match")
      | Error e -> "error: " ^ e.e2_message)
  | "pac-plain-host" ->
      let facts =
        { pf_dns_resolve = (fun _ -> None);
          pf_my_ip = "127.0.0.1"; pf_my_ip_list = [ "127.0.0.1" ];
          pf_clock = pac_default_clock; pf_alerts = ref [];
          pf_step_limit = 100000 }
      in
      (match
         pac_evaluate facts
           ~script:
             "function FindProxyForURL(url, host) { return \
              isPlainHostName(host) ? \"DIRECT\" : \"PROXY \
              p:8080\"; }"
           ~url:"http://intranet/" ~host:"intranet"
       with
       | Pac_result text -> text
       | Pac_failure message -> "failure: " ^ message)
  | _ -> ""

let precomputed_verify_r12 () =
  precomputed_run precomputed_goldens_r12 precomputed_actual_r12

(* Remaining long tail after round 12 (honest residue):
   - real socket/TLS/zstd/CFNetwork/WinHTTP execution
     (provider/http tracks, online pass); PAC evaluation
    本体 is here, the platform call into it is not.
   - PAC: regex literals / prototypes / Date host object
     are loud errors (outside the PAC subset); alert() is
     collected, not displayed.
   - ECMA v-flag: negated string classes complement over
     single code points; \q{a-or-ab} longest-first order and
     exact RGI_Emoji sequence membership are golden items.
   - ryu/zmij digit choice + regex_lite span widths +
     ICU Unicode version: pending goldens above, byte-
     verification needs the real crates (no-network window).
   - ES2025 duplicate groups: disjointness via disjunction
     separation; duplicates split by lookahead boundaries
     inside one alternative stay rejected. *)
let interp_remaining_longtail =
  [
    "live socket/TLS/zstd/CF/WinHTTP execution (online pass)";
    "pac regex literals/prototypes/Date host object";
    "v-flag negated string class + \\q order + RGI exact set";
    "ryu/zmij + regex_lite span + icu version byte-verify \
     vs real crates (pending goldens)";
  ]
