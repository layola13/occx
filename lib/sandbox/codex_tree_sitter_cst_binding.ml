(* Tree-sitter CST binding semantics (sandbox side).
   The grammar is compiled as the OCaml recursive-descent parsers
   at the end of this module (bash_grammar_parse /
   powershell_grammar_parse): they project the same CST node
   kinds, byte ranges, named/anonymous children and fields the
   upstream consumers read, with ERROR nodes fail-closed on
   syntax the subset cannot shape. No parser.c table is
   extracted; full-grammar error-recovery tree shapes outside
   the consumer subset are registered in VERDICT.md. Parser
   lifecycle,
   Tree/Node/Cursor surface, byte ranges, named/anonymous
   children, fields, ERROR/missing-node fail-closed rule, and
   the two upstream consumers' walks over that surface.
   Upstream (codex 52baeae): shell-command/src/bash.rs (563,
   try_parse_shell with tree_sitter_bash::LANGUAGE, word-only
   sequence, literal commands), shell-command/src/command_
   safety/powershell_tree_sitter.rs (482, lower_with_tree_sitter
   with tree_sitter_powershell::LANGUAGE, unicode-alias refusal,
   --flag=value masking, #requires, allowed-kind allowlist,
   command collection, source coverage, using/empty refusals),
   shell-command/src/shell_snapshot_literals.rs CST reads
   (seam pinned in Codex_shell_snapshot_literals). The grammar
   itself enters as the injected [grammar_parse] function:
   source -> CST projection, exactly the shape Node exposes.
   Reuse (iron rule, copy-style): bash/ps allowlists and literal
   rules from Codex_shell_lowering, CST node shape from
   Codex_shell_snapshot_literals. ococ checked: no tree-sitter
   binding. Verbatim copy: node-kind tables, error wordings. *)
module Sl = Codex_shell_lowering
(* ---- language registry (Cargo workspace grammars) ---- *)
type grammar_language = Bash_grammar | Power_shell_grammar
let language_name = function
  | Bash_grammar -> "tree-sitter-bash"
  | Power_shell_grammar -> "tree-sitter-powershell"
let load_grammar_panic = function
  | Bash_grammar -> "load bash grammar"
  | Power_shell_grammar -> "load grammar"
(* ---- Node projection (tree_sitter::Node surface read) ---- *)
type cst_node = {
  node_kind : string;
  node_named : bool;
  node_start_byte : int;
  node_end_byte : int;
  node_children : cst_node list;
  node_fields : (string * cst_node) list;
  node_missing : bool;
}
let make_node ~kind ?(named = true) ~start_byte ~end_byte
    ?(children = []) ?(fields = []) ?(missing = false) () = { node_kind = kind; node_named = named;
    node_start_byte = start_byte; node_end_byte = end_byte;
    node_children = children; node_fields = fields;
    node_missing = missing }
let is_named node = node.node_named
let is_missing node = node.node_missing
let is_error node = node.node_kind = "ERROR"
let named_children node = List.filter (fun child -> child.node_named) node.node_children
let named_child node index = List.nth_opt (named_children node) index
let named_child_count node = List.length (named_children node)
let child_count node = List.length node.node_children
let child_by_field_name node field = List.assoc_opt field node.node_fields
(* Node::utf8_text: byte range must lie inside the source and on
   UTF-8 boundaries; upstream maps Err to None/fail-closed. *)
let utf8_boundary source index = index = 0 || index = String.length source
  || Char.code source.[index] land 0xC0 <> 0x80
let utf8_text source node = let n = String.length source in
  if
    node.node_start_byte < 0 || node.node_end_byte > n
    || node.node_start_byte > node.node_end_byte
    || not (utf8_boundary source node.node_start_byte)
    || not (utf8_boundary source node.node_end_byte)
  then None
  else
    Some
      (String.sub source node.node_start_byte
         (node.node_end_byte - node.node_start_byte))
(* has_error: ERROR or missing node anywhere in the subtree.
   Iterative stack: script nesting is model-controlled. *)
let has_error root = let rec go = function
    | [] -> false
    | node :: rest ->
        is_error node || node.node_missing
        || go (node.node_children @ rest)
  in
  go [ root ]
(* TreeCursor walk order: preorder over all children. *)
let preorder root = let rec go acc = function
    | [] -> List.rev acc
    | node :: rest -> go (node :: acc) (node.node_children @ rest)
  in
  go [] [ root ]
let preorder_named root = let rec go acc = function
    | [] -> List.rev acc
    | node :: rest -> go (node :: acc) (named_children node @ rest)
  in
  go [] [ root ]
(* ---- Parser lifecycle ---- *)
type parser = {
  parser_language : grammar_language option;
  parser_grammar : (string -> cst_node option) option;
}
let new_parser () = { parser_language = None; parser_grammar = None }
(* set_language: bash arm expect()s (panic wording above),
   powershell arm maps to "load grammar: {error}". *)
let set_language parser language grammar =
  { parser_language = Some language; parser_grammar = Some grammar }
  |> fun p -> ignore parser; p
(* parse(source, old_tree): upstream always passes None for
   old_tree (no incremental reparse); None tree is possible. *)
let parse parser source = match parser.parser_grammar with
  | None -> None
  | Some grammar -> grammar source
(* try_parse_shell (bash.rs): fresh parser per call. *)
let try_parse_shell ~grammar source = let parser = set_language (new_parser ()) Bash_grammar grammar in
  parse parser source
(* ---- bash consumer walks (bash.rs) ---- *)
let bash_allowed_named_kinds = Sl.bash_allowed_named_kinds
let bash_allowed_punct_tokens = Sl.bash_allowed_punct_tokens
let is_literal_word_node source node = List.mem node.node_kind [ "word"; "number" ]
  && named_children node = []
  && (match utf8_text source node with
      | Some word -> Sl.is_literal_word_or_number word
      | None -> false)
let parse_double_quoted_node source node = if node.node_kind <> "string" then None
  else if
    List.exists
      (fun part -> part.node_kind <> "string_content")
      (named_children node)
  then None
  else
    match utf8_text source node with
    | Some raw
      when String.length raw >= 2 && raw.[0] = '"'
           && raw.[String.length raw - 1] = '"' ->
        let stripped = String.sub raw 1 (String.length raw - 2) in
        Sl.parse_double_quoted_literal stripped
    | _ -> None
let parse_raw_string_node source node = if node.node_kind <> "raw_string" then None
  else
    match utf8_text source node with
    | Some raw
      when String.length raw >= 2 && raw.[0] = '\''
           && raw.[String.length raw - 1] = '\'' ->
        Some (String.sub raw 1 (String.length raw - 2))
    | _ -> None
let rec parse_literal_shell_word source node = match node.node_kind with
  | "word" | "number" ->
      if is_literal_word_node source node then utf8_text source node
      else None
  | "string" -> parse_double_quoted_node source node
  | "raw_string" -> parse_raw_string_node source node
  | "concatenation" ->
      let rec go acc = function
        | [] ->
            let joined = String.concat "" (List.rev acc) in
            if joined = "" then None else Some joined
        | part :: rest -> (
            match parse_literal_shell_word source part with
            | Some word -> go (word :: acc) rest
            | None -> None)
      in
      go [] (named_children node)
  | _ -> None
let parse_plain_command_from_node source node = if node.node_kind <> "command" then None
  else
    let rec go acc = function
      | [] -> Some (List.rev acc)
      | child :: rest -> (
          let word = match child.node_kind with
            | "command_name" -> (
                match named_child child 0 with
                | Some word_node when word_node.node_kind = "word" ->
                    utf8_text source word_node
                | _ -> None)
            | "word" | "number" -> utf8_text source child
            | "string" -> parse_double_quoted_node source child
            | "raw_string" -> parse_raw_string_node source child
            | "concatenation" -> parse_literal_shell_word source child
            | _ -> None
          in
          match word with
          | Some word -> go (word :: acc) rest
          | None -> None)
    in
    go [] (named_children node)
(* try_parse_word_only_commands_sequence: has_error rejects,
   named kinds allowlisted, punctuation allowlisted (whitespace
   tokens allowed), command nodes re-sorted by start_byte
   because the stack walk is LIFO. *)
let try_parse_word_only_commands_sequence source root = if has_error root then None
  else
    let nodes = preorder root in
    let rejected = List.exists
        (fun node ->
          if node.node_named then
            (not (List.mem node.node_kind bash_allowed_named_kinds))
            || (List.mem node.node_kind [ "word"; "number" ]
                && not (is_literal_word_node source node))
          else
            let kind = node.node_kind in
            (String.exists
               (fun c -> c = '&' || c = ';' || c = '|')
               kind
             && not (List.mem kind bash_allowed_punct_tokens))
            || not
                 (List.mem kind bash_allowed_punct_tokens
                  || String.trim kind = ""))
        nodes
    in
    if rejected then None
    else
      let command_nodes = List.filter (fun n -> n.node_kind = "command") nodes
        |> List.sort (fun a b ->
               compare a.node_start_byte b.node_start_byte)
      in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | node :: rest -> (
            match parse_plain_command_from_node source node with
            | Some words -> go (words :: acc) rest
            | None -> None)
      in
      go [] command_nodes
(* parse_shell_lc_literal_commands walk: literal words only,
   dynamic words/redirections omitted, never a safety proof. *)
let literal_commands source root = if has_error root then None
  else
    let commands = List.filter_map
        (fun node ->
          if node.node_kind <> "command" then None
          else
            let rec go acc found = function
              | [] -> if found then Some (List.rev acc) else None
              | child :: rest ->
                  if child.node_kind = "command_name" then
                    match named_child child 0 with
                    | Some name_node -> (
                        match parse_literal_shell_word source name_node with
                        | Some name -> go (name :: acc) true rest
                        | None -> None)
                    | None -> None
                  else if found then
                    match parse_literal_shell_word source child with
                    | Some word -> go (word :: acc) found rest
                    | None -> go acc found rest
                  else go acc found rest
            in
            go [] false (named_children node))
        (preorder_named root)
    in
    Some commands
(* ---- PowerShell consumer (powershell_tree_sitter.rs) ---- *)
let powershell_unicode_aliases = [ "\xe2\x80\x98"; "\xe2\x80\x99"; "\xe2\x80\x9c"; "\xe2\x80\x9d";
    "\xe2\x80\x93"; "\xe2\x80\x94"; "\xe2\x80\x95" ]
let has_unicode_syntax_alias script = List.exists
    (fun alias ->
      let rec find i = i + String.length alias <= String.length script
        && (String.sub script i (String.length alias) = alias
            || find (i + 1))
      in
      find 0)
    powershell_unicode_aliases
let powershell_allowed_named_kinds = [ "program"; "statement_list"; "pipeline"; "pipeline_chain";
    "pipeline_chain_tail"; "command"; "command_name";
    "command_elements"; "command_argument_sep"; "command_parameter";
    "generic_token"; "array_literal_expression"; "unary_expression";
    "string_literal"; "verbatim_string_characters";
    "expandable_string_literal"; "integer_literal";
    "decimal_integer_literal"; "comment"; "empty_statement";
    "expression_with_unary_operator" ]
let first_unrecognized_named_kind root = List.find_map
    (fun node ->
      if
        node.node_named
        && not (List.mem node.node_kind powershell_allowed_named_kinds)
      then Some node.node_kind
      else None)
    (preorder_named root)
(* #requires is a comment node but executes before the body. *)
let has_requires_directive source root = List.exists
    (fun node ->
      node.node_kind = "comment"
      && (match utf8_text source node with
          | Some comment ->
              let trimmed = let rec drop i =
                  if
                    i < String.length comment
                    && (comment.[i] = ' ' || comment.[i] = '\t')
                  then drop (i + 1)
                  else i
                in
                let start = drop 0 in
                String.sub comment start (String.length comment - start)
              in
              String.length trimmed >= 9
              && String.lowercase_ascii (String.sub trimmed 0 9)
                 = "#requires"
          | None -> false))
    (preorder_named root)
(* collect_command_nodes: iterative, command subtrees not
   descended into, source order preserved. *)
let collect_command_nodes root = let rec go acc = function
    | [] -> List.rev acc
    | node :: rest ->
        if node.node_kind = "command" then go (node :: acc) rest
        else go acc (named_children node @ rest)
  in
  go [] [ root ]
(* --flag=value masking: one-byte replacement keeps CST ranges
   valid for the original script. *)
let inline_double_dash_parameter_equals script = let is_separator c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r'
    || List.mem c [ '|'; '&'; ';'; '#'; '>'; '<'; '('; ')'; '{'; '}' ]
  in
  let equals = ref [] in
  let push start end_ = let token = String.sub script start (end_ - start) in
    if
      String.length token > 2
      && String.sub token 0 2 = "--"
      && not
           (String.exists
              (fun c ->
                c = ' ' || c = '\t' || c = '`' || c = '#'
                || c = '"' || c = '\'' || c = '$')
              token)
    then
      match String.index_opt token '=' with
      | Some relative
        when relative > 2 && relative + 1 < String.length token ->
          equals := (start + relative) :: !equals
      | _ -> ()
  in
  let start = ref 0 in
  for i = 0 to String.length script - 1 do
    if is_separator script.[i] then begin
      push !start i;
      start := i + 1
    end
  done;
  push !start (String.length script);
  List.rev !equals
let mask_inline_parameter_equals script = let bytes = Bytes.of_string script in
  List.iter
    (fun at -> Bytes.set bytes at ' ')
    (inline_double_dash_parameter_equals script);
  Bytes.to_string bytes
(* source_is_covered_by_commands: only whitespace/semicolons
   may live outside literal command ranges. *)
let source_is_covered_by_commands script ranges =
  let covered = Array.make (String.length script) false in
  List.iter
    (fun (start, end_) ->
      for i = max 0 start to min (String.length script - 1) (end_ - 1) do
        covered.(i) <- true
      done)
    ranges;
  let rec go i = i >= String.length script
    || ((covered.(i)
         || List.mem script.[i] [ ' '; '\t'; '\n'; '\r'; ';' ])
        && go (i + 1))
  in
  go 0
(* lower_with_tree_sitter order + verbatim failure reasons;
   lower_command_text is the injected lexical lowerer
   (Codex_windows_unified_exec_shell / Codex_shell_lowering). *)
let rec lower_with_tree_sitter ~grammar ~lower_command_text script = if has_unicode_syntax_alias script then
    Error "PowerShell Unicode syntax alias"
  else
    let parse_source = mask_inline_parameter_equals script in
    let parser = set_language (new_parser ()) Power_shell_grammar grammar
    in
    match parse parser parse_source with
    | None -> Error "tree-sitter returned no tree"
    | Some root ->
        if has_error root then
          Error "tree contains ERROR or missing nodes"
        else if has_requires_directive script root then
          Error "requires directives can execute before command lowering"
        else
          match first_unrecognized_named_kind root with
          | Some kind -> Error ("unrecognized named node: " ^ kind)
          | None -> (
              match collect_command_nodes root with
              | [] -> Error "no literal command nodes"
              | command_nodes ->
                  let rec lower acc ranges = function
                    | [] -> Ok (List.rev acc, List.rev ranges)
                    | node :: rest -> (
                        match utf8_text script node with
                        | None -> Error "command source is not UTF-8"
                        | Some text -> (
                            match lower_command_text text with
                            | Error msg -> Error msg
                            | Ok words ->
                                lower (words :: acc)
                                  ((node.node_start_byte,
                                    node.node_end_byte)
                                   :: ranges)
                                  rest))
                  in
                  match lower [] [] command_nodes with
                  | Error msg -> Error msg
                  | Ok (commands, ranges) ->
                      if not (source_is_covered_by_commands script ranges)
                      then Error "source outside literal command nodes"
                      else if
                        List.exists
                          (fun command ->
                            match command with
                            | first :: _ -> eq_first first
                            | [] -> false)
                          commands
                      then
                        Error
                          "using declarations require the PowerShell \
                           AST oracle"
                      else if
                        List.exists
                          (fun command ->
                            command = []
                            || List.exists (fun w -> w = "") command)
                          commands
                      then Error "empty lowered command or word"
                      else Ok commands)
and eq_first word = String.lowercase_ascii word = "using"
let try_parse_powershell_commands ~grammar ~lower_command_text script =
  match lower_with_tree_sitter ~grammar ~lower_command_text script with
  | Ok commands -> Some commands
  | Error _ -> None
(* ---- compiled grammars (tree-sitter-bash / tree-sitter-powershell
   CST projection, consumer subset) ----

   Recursive-descent equivalents of the two grammars for the
   shapes the upstream consumers read: literal word-only command
   sequences, literal-command extraction, and the PowerShell
   allowlist/coverage walk. Dynamic constructs (expansions,
   substitutions, redirects, assignments, variables, script
   blocks) produce their upstream node kinds, which the
   allowlists reject / literal extraction omits; syntax outside
   the subset produces ERROR nodes, fail-closed exactly as
   has_error requires. Byte ranges are source offsets. *)

type grammar_cursor = { g_source : string; g_pos : int ref }

let g_peek cur =
  if !(cur.g_pos) < String.length cur.g_source then
    Some cur.g_source.[!(cur.g_pos)]
  else None

let g_starts cur text =
  let n = String.length text in
  !(cur.g_pos) + n <= String.length cur.g_source
  && String.sub cur.g_source !(cur.g_pos) n = text

let g_node kind start_byte end_byte children =
  make_node ~kind ~start_byte ~end_byte ~children ()

let g_anon kind start_byte end_byte =
  make_node ~kind ~named:false ~start_byte ~end_byte ()

let g_error cur start_byte =
  g_node "ERROR" start_byte !(cur.g_pos) []

let g_skip_inline_space cur =
  while
    match g_peek cur with Some (' ' | '\t' | '\r') -> true | _ -> false
  do
    incr cur.g_pos
  done

(* ---- bash grammar ---- *)

let bash_is_word_char c =
  not
    (List.mem c
       [ ' '; '\t'; '\n'; '\r'; '|'; '&'; ';'; '('; ')'; '<'; '>' ])

let bash_is_name_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let bash_is_name_char c =
  bash_is_name_start c || (c >= '0' && c <= '9')

let rec bash_parse_program cur terminators =
  let start = !(cur.g_pos) in
  let children = ref [] in
  let rec loop () =
    g_skip_inline_space cur;
    match g_peek cur with
    | None -> ()
    | Some c when List.mem c terminators -> ()
    | Some (('\n' | ';' | '&') as c) ->
        let at = !(cur.g_pos) in
        incr cur.g_pos;
        (* && is a list operator, handled inside a statement; a
           bare & here is the background terminator. *)
        children :=
          g_anon (String.make 1 c) at !(cur.g_pos) :: !children;
        loop ()
    | Some _ ->
        let before = !(cur.g_pos) in
        let statement = bash_parse_list cur terminators in
        if !(cur.g_pos) = before then incr cur.g_pos;
        children := statement :: !children;
        loop ()
  in
  loop ();
  g_node "program" start !(cur.g_pos) (List.rev !children)

and bash_parse_list cur terminators =
  let start = !(cur.g_pos) in
  let first = bash_parse_pipeline cur terminators in
  let children = ref [ first ] in
  let rec loop () =
    let save = !(cur.g_pos) in
    g_skip_inline_space cur;
    if g_starts cur "&&" || g_starts cur "||" then begin
      let op = String.sub cur.g_source !(cur.g_pos) 2 in
      let at = !(cur.g_pos) in
      cur.g_pos := !(cur.g_pos) + 2;
      g_skip_inline_space cur;
      (match g_peek cur with Some '\n' -> incr cur.g_pos | _ -> ());
      children := g_anon op at (at + 2) :: !children;
      children := bash_parse_pipeline cur terminators :: !children;
      loop ()
    end
    else cur.g_pos := save
  in
  loop ();
  match List.rev !children with
  | [ single ] -> single
  | many -> g_node "list" start !(cur.g_pos) many

and bash_parse_pipeline cur terminators =
  let start = !(cur.g_pos) in
  let first = bash_parse_command cur terminators in
  let children = ref [ first ] in
  let rec loop () =
    let save = !(cur.g_pos) in
    g_skip_inline_space cur;
    if g_starts cur "|" && not (g_starts cur "||") then begin
      let at = !(cur.g_pos) in
      incr cur.g_pos;
      g_skip_inline_space cur;
      (match g_peek cur with Some '\n' -> incr cur.g_pos | _ -> ());
      children := g_anon "|" at (at + 1) :: !children;
      children := bash_parse_command cur terminators :: !children;
      loop ()
    end
    else cur.g_pos := save
  in
  loop ();
  match List.rev !children with
  | [ single ] -> single
  | many -> g_node "pipeline" start !(cur.g_pos) many

and bash_at_statement_end cur terminators =
  match g_peek cur with
  | None -> true
  | Some c ->
      List.mem c terminators
      || List.mem c [ '\n'; ';'; '|'; '&'; ')'; '}' ]

and bash_parse_command cur terminators =
  let start = !(cur.g_pos) in
  (* Compound keywords and test brackets are outside the literal
     subset: one ERROR node for the statement, fail-closed. *)
  let keyword =
    List.find_opt
      (fun kw ->
        g_starts cur kw
        &&
        let after = !(cur.g_pos) + String.length kw in
        after >= String.length cur.g_source
        || List.mem cur.g_source.[after] [ ' '; '\t'; '\n'; ';'; '(' ])
      [ "if"; "for"; "while"; "until"; "case"; "function"; "select";
        "time"; "[["; "!" ]
  in
  match keyword with
  | Some _ ->
      while not (bash_at_statement_end cur terminators) do
        incr cur.g_pos
      done;
      g_error cur start
  | None -> (
      match g_peek cur with
      | Some '(' ->
          incr cur.g_pos;
          let inner = bash_parse_program cur [ ')' ] in
          (match g_peek cur with
           | Some ')' -> incr cur.g_pos
           | _ -> ());
          g_node "subshell" start !(cur.g_pos) [ inner ]
      | Some '{' ->
          incr cur.g_pos;
          let inner = bash_parse_program cur [ '}' ] in
          (match g_peek cur with
           | Some '}' -> incr cur.g_pos
           | _ -> ());
          g_node "compound_statement" start !(cur.g_pos) [ inner ]
      | _ ->
          let elements = ref [] in
          let seen_name = ref false in
          let rec loop () =
            g_skip_inline_space cur;
            if bash_at_statement_end cur terminators then ()
            else begin
              let element =
                bash_parse_command_element cur ~seen_name:!seen_name
              in
              (match element.node_kind with
               | "variable_assignment" | "file_redirect"
               | "heredoc_redirect" | "comment" ->
                   ()
               | _ ->
                   if not !seen_name then begin
                     seen_name := true;
                     elements :=
                       g_node "command_name" element.node_start_byte
                         element.node_end_byte [ element ]
                       :: !elements
                   end
                   else elements := element :: !elements);
              if
                List.mem element.node_kind
                  [ "variable_assignment"; "file_redirect";
                    "heredoc_redirect"; "comment" ]
              then elements := element :: !elements;
              loop ()
            end
          in
          loop ();
          if !elements = [] then begin
            (* Empty command position (leading operator etc.). *)
            (match g_peek cur with
             | Some _ when not (bash_at_statement_end cur terminators) ->
                 incr cur.g_pos
             | _ -> ());
            g_error cur start
          end
          else
            g_node "command" start !(cur.g_pos) (List.rev !elements))

and bash_parse_command_element cur ~seen_name =
  let start = !(cur.g_pos) in
  match g_peek cur with
  | Some '#' ->
      while
        match g_peek cur with Some '\n' | None -> false | Some _ -> true
      do
        incr cur.g_pos
      done;
      g_node "comment" start !(cur.g_pos) []
  | Some ('<' | '>') when bash_redirect_ahead cur ->
      bash_parse_redirect cur
  | Some c when c >= '0' && c <= '9' && bash_fd_redirect_ahead cur ->
      bash_parse_redirect cur
  | Some c when (not seen_name) && bash_is_name_start c
                && bash_assignment_ahead cur ->
      bash_parse_assignment cur
  | _ -> bash_parse_word cur

and bash_redirect_ahead cur =
  g_starts cur ">" || g_starts cur "<"

and bash_fd_redirect_ahead cur =
  let rec digits i =
    if
      i < String.length cur.g_source
      && cur.g_source.[i] >= '0' && cur.g_source.[i] <= '9'
    then digits (i + 1)
    else i
  in
  let after = digits !(cur.g_pos) in
  after < String.length cur.g_source
  && (cur.g_source.[after] = '>' || cur.g_source.[after] = '<')

and bash_assignment_ahead cur =
  let rec name i =
    if i < String.length cur.g_source && bash_is_name_char cur.g_source.[i]
    then name (i + 1)
    else i
  in
  let after = name !(cur.g_pos) in
  after < String.length cur.g_source
  && (cur.g_source.[after] = '='
      || (cur.g_source.[after] = '+'
          && after + 1 < String.length cur.g_source
          && cur.g_source.[after + 1] = '='))

and bash_parse_assignment cur =
  let start = !(cur.g_pos) in
  while
    match g_peek cur with
    | Some c when bash_is_name_char c -> true
    | _ -> false
  do
    incr cur.g_pos
  done;
  let name =
    g_node "variable_name" start !(cur.g_pos) []
  in
  let op_start = !(cur.g_pos) in
  if g_starts cur "+=" then cur.g_pos := !(cur.g_pos) + 2
  else incr cur.g_pos;
  let children = ref [ name; g_anon "=" op_start !(cur.g_pos) ] in
  (match g_peek cur with
   | Some c when bash_is_word_char c || c = '\'' || c = '"' || c = '$' ->
       children := bash_parse_word cur :: !children
   | _ -> ());
  g_node "variable_assignment" start !(cur.g_pos) (List.rev !children)

and bash_parse_redirect cur =
  let start = !(cur.g_pos) in
  while
    match g_peek cur with
    | Some c when c >= '0' && c <= '9' -> true
    | _ -> false
  do
    incr cur.g_pos
  done;
  let heredoc = g_starts cur "<<" && not (g_starts cur "<<<") in
  let op_start = !(cur.g_pos) in
  let ops = [ "<<<"; "<<-"; "<<"; ">>"; ">&"; "<&"; ">|"; ">"; "<" ] in
  (match List.find_opt (g_starts cur) ops with
   | Some op -> cur.g_pos := !(cur.g_pos) + String.length op
   | None -> incr cur.g_pos);
  let children = ref [ g_anon ">" op_start !(cur.g_pos) ] in
  g_skip_inline_space cur;
  (match g_peek cur with
   | Some c when bash_is_word_char c || c = '\'' || c = '"' || c = '$' ->
       let dest = bash_parse_word cur in
       children := dest :: !children;
       if heredoc then begin
         (* Consume to end of line, then body lines up to the
            delimiter word. *)
         let delimiter =
           match utf8_text cur.g_source dest with
           | Some raw ->
               String.concat ""
                 (String.split_on_char '\'' raw
                  |> List.concat_map (String.split_on_char '"'))
           | None -> ""
         in
         while
           match g_peek cur with
           | Some '\n' | None -> false
           | Some _ -> true
         do
           incr cur.g_pos
         done;
         let rec body () =
           match g_peek cur with
           | None -> ()
           | Some '\n' ->
               incr cur.g_pos;
               let line_start = !(cur.g_pos) in
               while
                 match g_peek cur with
                 | Some '\n' | None -> false
                 | Some _ -> true
               do
                 incr cur.g_pos
               done;
               let line =
                 String.trim
                   (String.sub cur.g_source line_start
                      (!(cur.g_pos) - line_start))
               in
               if line <> delimiter then body ()
           | Some _ -> ()
         in
         body ()
       end
   | _ -> ());
  g_node
    (if heredoc then "heredoc_redirect" else "file_redirect")
    start !(cur.g_pos) (List.rev !children)

and bash_parse_word cur =
  let start = !(cur.g_pos) in
  let parts = ref [] in
  let rec loop () =
    match g_peek cur with
    | Some '\'' ->
        parts := bash_parse_raw_string cur :: !parts;
        loop ()
    | Some '"' ->
        parts := bash_parse_string cur :: !parts;
        loop ()
    | Some '$' ->
        parts := bash_parse_expansion cur :: !parts;
        loop ()
    | Some '`' ->
        parts := bash_parse_backquote cur :: !parts;
        loop ()
    | Some ('<' | '>') when g_starts cur "<(" || g_starts cur ">(" ->
        parts := bash_parse_process_substitution cur :: !parts;
        loop ()
    | Some c when bash_is_word_char c ->
        parts := bash_parse_plain_run cur :: !parts;
        loop ()
    | _ -> ()
  in
  loop ();
  match List.rev !parts with
  | [] ->
      incr cur.g_pos;
      g_error cur start
  | [ single ] -> single
  | many -> g_node "concatenation" start !(cur.g_pos) many

and bash_parse_plain_run cur =
  let start = !(cur.g_pos) in
  let rec loop () =
    match g_peek cur with
    | Some '\\' ->
        cur.g_pos := min (String.length cur.g_source) (!(cur.g_pos) + 2);
        loop ()
    | Some c
      when bash_is_word_char c && c <> '\'' && c <> '"' && c <> '$'
           && c <> '`' ->
        incr cur.g_pos;
        loop ()
    | _ -> ()
  in
  loop ();
  let text =
    String.sub cur.g_source start (!(cur.g_pos) - start)
  in
  let all_digits =
    text <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') text
  in
  g_node (if all_digits then "number" else "word") start !(cur.g_pos) []

and bash_parse_raw_string cur =
  let start = !(cur.g_pos) in
  incr cur.g_pos;
  while
    match g_peek cur with Some '\'' | None -> false | Some _ -> true
  do
    incr cur.g_pos
  done;
  match g_peek cur with
  | Some '\'' ->
      incr cur.g_pos;
      g_node "raw_string" start !(cur.g_pos)
        [ g_anon "'" start (start + 1);
          g_anon "'" (!(cur.g_pos) - 1) !(cur.g_pos) ]
  | _ -> g_error cur start

and bash_parse_string cur =
  let start = !(cur.g_pos) in
  incr cur.g_pos;
  let children = ref [ g_anon "\"" start (start + 1) ] in
  let rec loop () =
    match g_peek cur with
    | None -> false
    | Some '"' ->
        let at = !(cur.g_pos) in
        incr cur.g_pos;
        children := g_anon "\"" at !(cur.g_pos) :: !children;
        true
    | Some '$' ->
        children := bash_parse_expansion cur :: !children;
        loop ()
    | Some '`' ->
        children := bash_parse_backquote cur :: !children;
        loop ()
    | Some _ ->
        let content_start = !(cur.g_pos) in
        while
          match g_peek cur with
          | Some ('"' | '$' | '`') | None -> false
          | Some '\\' ->
              cur.g_pos :=
                min (String.length cur.g_source) (!(cur.g_pos) + 2);
              true
          | Some _ ->
              incr cur.g_pos;
              true
        do
          ()
        done;
        children :=
          g_node "string_content" content_start !(cur.g_pos) []
          :: !children;
        loop ()
  in
  if loop () then
    g_node "string" start !(cur.g_pos) (List.rev !children)
  else g_error cur start

and bash_parse_expansion cur =
  let start = !(cur.g_pos) in
  if g_starts cur "$((" then begin
    cur.g_pos := !(cur.g_pos) + 3;
    bash_skip_balanced cur '(' ')';
    g_node "arithmetic_expansion" start !(cur.g_pos) []
  end
  else if g_starts cur "$(" then begin
    cur.g_pos := !(cur.g_pos) + 2;
    let inner = bash_parse_program cur [ ')' ] in
    (match g_peek cur with Some ')' -> incr cur.g_pos | _ -> ());
    g_node "command_substitution" start !(cur.g_pos) [ inner ]
  end
  else if g_starts cur "${" then begin
    cur.g_pos := !(cur.g_pos) + 2;
    bash_skip_balanced cur '{' '}';
    g_node "expansion" start !(cur.g_pos) []
  end
  else if g_starts cur "$\"" || g_starts cur "$'" then begin
    incr cur.g_pos;
    if g_peek cur = Some '"' then bash_parse_string cur
    else bash_parse_raw_string cur
  end
  else begin
    incr cur.g_pos;
    (match g_peek cur with
     | Some c when bash_is_name_start c ->
         while
           match g_peek cur with
           | Some c when bash_is_name_char c -> true
           | _ -> false
         do
           incr cur.g_pos
         done
     | Some _ -> incr cur.g_pos
     | None -> ());
    g_node "simple_expansion" start !(cur.g_pos)
      [ g_node "variable_name" (start + 1) !(cur.g_pos) [] ]
  end

and bash_skip_balanced cur open_c close_c =
  let depth = ref 1 in
  while !depth > 0 && !(cur.g_pos) < String.length cur.g_source do
    let c = cur.g_source.[!(cur.g_pos)] in
    if c = open_c then incr depth
    else if c = close_c then decr depth;
    incr cur.g_pos
  done

and bash_parse_backquote cur =
  let start = !(cur.g_pos) in
  incr cur.g_pos;
  while
    match g_peek cur with Some '`' | None -> false | Some _ -> true
  do
    incr cur.g_pos
  done;
  (match g_peek cur with Some '`' -> incr cur.g_pos | _ -> ());
  g_node "command_substitution" start !(cur.g_pos) []

and bash_parse_process_substitution cur =
  let start = !(cur.g_pos) in
  cur.g_pos := !(cur.g_pos) + 2;
  let inner = bash_parse_program cur [ ')' ] in
  (match g_peek cur with Some ')' -> incr cur.g_pos | _ -> ());
  g_node "process_substitution" start !(cur.g_pos) [ inner ]

let bash_grammar_parse source =
  let cur = { g_source = source; g_pos = ref 0 } in
  Some (bash_parse_program cur [])

let try_parse_shell_default source =
  try_parse_shell ~grammar:bash_grammar_parse source

(* ---- PowerShell grammar ---- *)

let ps_is_separator c = List.mem c [ ' '; '\t'; '\r'; '\n'; ';'; '|' ]

let rec ps_parse_program cur =
  let start = !(cur.g_pos) in
  let statements = ps_parse_statement_list cur [] in
  g_node "program" start !(cur.g_pos) [ statements ]

and ps_parse_statement_list cur terminators =
  let start = !(cur.g_pos) in
  let children = ref [] in
  let rec loop () =
    g_skip_inline_space cur;
    match g_peek cur with
    | None -> ()
    | Some c when List.mem c terminators -> ()
    | Some ('\n' | ';') ->
        incr cur.g_pos;
        loop ()
    | Some '#' ->
        children := ps_parse_comment cur :: !children;
        loop ()
    | Some _ ->
        let before = !(cur.g_pos) in
        children := ps_parse_pipeline_chain cur terminators :: !children;
        if !(cur.g_pos) = before then incr cur.g_pos;
        loop ()
  in
  loop ();
  g_node "statement_list" start !(cur.g_pos) (List.rev !children)

and ps_parse_comment cur =
  let start = !(cur.g_pos) in
  while
    match g_peek cur with Some '\n' | None -> false | Some _ -> true
  do
    incr cur.g_pos
  done;
  g_node "comment" start !(cur.g_pos) []

and ps_parse_pipeline_chain cur terminators =
  let start = !(cur.g_pos) in
  let first = ps_parse_pipeline cur terminators in
  let children = ref [ first ] in
  let rec loop () =
    let save = !(cur.g_pos) in
    g_skip_inline_space cur;
    if g_starts cur "&&" || g_starts cur "||" then begin
      let at = !(cur.g_pos) in
      cur.g_pos := !(cur.g_pos) + 2;
      g_skip_inline_space cur;
      let tail_start = !(cur.g_pos) in
      let tail = ps_parse_pipeline cur terminators in
      children :=
        g_node "pipeline_chain_tail" tail_start !(cur.g_pos) [ tail ]
        :: g_anon "&&" at (at + 2) :: !children;
      loop ()
    end
    else cur.g_pos := save
  in
  loop ();
  match List.rev !children with
  | [ single ] -> single
  | many -> g_node "pipeline_chain" start !(cur.g_pos) many

and ps_parse_pipeline cur terminators =
  let start = !(cur.g_pos) in
  let first = ps_parse_command cur terminators in
  let children = ref [ first ] in
  let rec loop () =
    let save = !(cur.g_pos) in
    g_skip_inline_space cur;
    if g_starts cur "|" && not (g_starts cur "||") then begin
      let at = !(cur.g_pos) in
      incr cur.g_pos;
      g_skip_inline_space cur;
      children := g_anon "|" at (at + 1) :: !children;
      children := ps_parse_command cur terminators :: !children;
      loop ()
    end
    else cur.g_pos := save
  in
  loop ();
  match List.rev !children with
  | [ single ] -> single
  | many -> g_node "pipeline" start !(cur.g_pos) many

and ps_at_command_end cur terminators =
  match g_peek cur with
  | None -> true
  | Some c ->
      List.mem c terminators
      || List.mem c [ '\n'; ';'; '|'; '}'; ')' ]
      || g_starts cur "&&" || g_starts cur "||"

and ps_parse_command cur terminators =
  let start = !(cur.g_pos) in
  let elements = ref [] in
  let rec loop () =
    g_skip_inline_space cur;
    if ps_at_command_end cur terminators then ()
    else if g_peek cur = Some '#' then begin
      elements := ps_parse_comment cur :: !elements;
      loop ()
    end
    else begin
      elements := ps_parse_element cur terminators :: !elements;
      loop ()
    end
  in
  loop ();
  match List.rev !elements with
  | [] -> g_error cur start
  | first :: rest ->
      (* Assignment shape: name = value... is not a literal
         command; its kind is outside the allowlist. *)
      if
        first.node_kind = "generic_token"
        &&
        match rest with
        | eq :: _ ->
            (match utf8_text cur.g_source eq with
             | Some "=" -> true
             | _ -> false)
        | [] -> false
      then
        g_node "assignment_expression" start !(cur.g_pos)
          (first :: rest)
      else
        let name =
          g_node "command_name" first.node_start_byte first.node_end_byte
            [ first ]
        in
        let children =
          if rest = [] then [ name ]
          else
            [ name;
              g_node "command_elements"
                (List.hd rest).node_start_byte !(cur.g_pos) rest ]
        in
        g_node "command" start !(cur.g_pos) children

and ps_parse_element cur terminators =
  let start = !(cur.g_pos) in
  let element =
    match g_peek cur with
    | Some '\'' -> ps_parse_string_literal cur
    | Some '"' -> ps_parse_expandable_string cur
    | Some '$' -> ps_parse_variable cur
    | Some '@' when g_starts cur "@(" || g_starts cur "@{" ->
        ps_parse_array_or_hashtable cur
    | Some '{' ->
        incr cur.g_pos;
        let inner = ps_parse_statement_list cur [ '}' ] in
        (match g_peek cur with Some '}' -> incr cur.g_pos | _ -> ());
        g_node "script_block" start !(cur.g_pos) [ inner ]
    | Some '(' ->
        incr cur.g_pos;
        let inner = ps_parse_statement_list cur [ ')' ] in
        (match g_peek cur with Some ')' -> incr cur.g_pos | _ -> ());
        g_node "parenthesized_expression" start !(cur.g_pos) [ inner ]
    | Some '-' when ps_parameter_ahead cur -> ps_parse_parameter cur
    | Some c when c >= '0' && c <= '9' -> ps_parse_number cur
    | _ -> ps_parse_generic_token cur
  in
  (* a,b array literal (no intervening space). *)
  if g_peek cur = Some ',' then begin
    let items = ref [ element ] in
    while g_peek cur = Some ',' do
      incr cur.g_pos;
      g_skip_inline_space cur;
      items := ps_parse_element cur terminators :: !items
    done;
    g_node "array_literal_expression" start !(cur.g_pos)
      (List.rev !items)
  end
  else element

and ps_parameter_ahead cur =
  let after = !(cur.g_pos) + 1 in
  after < String.length cur.g_source
  && (bash_is_name_start cur.g_source.[after]
      || cur.g_source.[after] = '-')

and ps_parse_parameter cur =
  let start = !(cur.g_pos) in
  while
    match g_peek cur with
    | Some c when bash_is_name_char c || c = '-' -> true
    | _ -> false
  do
    incr cur.g_pos
  done;
  (* -Name:value and -Name=value stay one parameter token. *)
  (match g_peek cur with
   | Some (':' | '=') ->
       incr cur.g_pos;
       ignore (ps_parse_generic_token cur)
   | _ -> ());
  g_node "command_parameter" start !(cur.g_pos) []

and ps_parse_number cur =
  let start = !(cur.g_pos) in
  while
    match g_peek cur with
    | Some c when (c >= '0' && c <= '9') || c = '.' -> true
    | _ -> false
  do
    incr cur.g_pos
  done;
  g_node "integer_literal" start !(cur.g_pos)
    [ g_node "decimal_integer_literal" start !(cur.g_pos) [] ]

and ps_parse_string_literal cur =
  let start = !(cur.g_pos) in
  incr cur.g_pos;
  let content_start = !(cur.g_pos) in
  let rec loop () =
    match g_peek cur with
    | None -> false
    | Some '\'' ->
        if g_starts cur "''" then begin
          cur.g_pos := !(cur.g_pos) + 2;
          loop ()
        end
        else true
    | Some _ ->
        incr cur.g_pos;
        loop ()
  in
  if loop () then begin
    let content_end = !(cur.g_pos) in
    incr cur.g_pos;
    g_node "string_literal" start !(cur.g_pos)
      [ g_node "verbatim_string_characters" content_start content_end [] ]
  end
  else g_error cur start

and ps_parse_expandable_string cur =
  let start = !(cur.g_pos) in
  incr cur.g_pos;
  let rec loop () =
    match g_peek cur with
    | None -> false
    | Some '"' -> true
    | Some '`' ->
        cur.g_pos := min (String.length cur.g_source) (!(cur.g_pos) + 2);
        loop ()
    | Some _ ->
        incr cur.g_pos;
        loop ()
  in
  if loop () then begin
    incr cur.g_pos;
    g_node "expandable_string_literal" start !(cur.g_pos) []
  end
  else g_error cur start

and ps_parse_variable cur =
  let start = !(cur.g_pos) in
  incr cur.g_pos;
  (match g_peek cur with
   | Some '{' ->
       incr cur.g_pos;
       bash_skip_balanced cur '{' '}'
   | Some '(' ->
       incr cur.g_pos;
       bash_skip_balanced cur '(' ')'
   | _ ->
       while
         match g_peek cur with
         | Some c when bash_is_name_char c || c = ':' -> true
         | _ -> false
       do
         incr cur.g_pos
       done);
  g_node "variable" start !(cur.g_pos) []

and ps_parse_array_or_hashtable cur =
  let start = !(cur.g_pos) in
  let kind = if g_starts cur "@{" then "hashtable" else "array_expression" in
  cur.g_pos := !(cur.g_pos) + 2;
  bash_skip_balanced cur '(' ')';
  g_node kind start !(cur.g_pos) []

and ps_parse_generic_token cur =
  let start = !(cur.g_pos) in
  let rec loop () =
    match g_peek cur with
    | Some '`' ->
        cur.g_pos := min (String.length cur.g_source) (!(cur.g_pos) + 2);
        loop ()
    | Some c
      when not (ps_is_separator c) && c <> ',' && c <> '{' && c <> '}'
           && c <> '(' && c <> ')' ->
        incr cur.g_pos;
        loop ()
    | _ -> ()
  in
  loop ();
  if !(cur.g_pos) = start then begin
    incr cur.g_pos;
    g_error cur start
  end
  else g_node "generic_token" start !(cur.g_pos) []

let powershell_grammar_parse source =
  let cur = { g_source = source; g_pos = ref 0 } in
  Some (ps_parse_program cur)

let lower_with_tree_sitter_default ~lower_command_text script =
  lower_with_tree_sitter ~grammar:powershell_grammar_parse
    ~lower_command_text script

(* ---- differential scan registry extension 390-399 ---- *)
type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}
let differential_surfaces_tree_sitter_binding = let entry surface_id surface_name surface_upstream =
    { surface_id; surface_name; surface_upstream;
      surface_module = "codex_tree_sitter_cst_binding";
      surface_verdict = "not-run" }
  in
  [ entry 390 "parser lifecycle set language parse no old tree" "shell-command/src/bash.rs";
    entry 391 "node named children fields byte range utf8 text" "shell-command/src/bash.rs";
    entry 392 "has error missing node fail closed subtree scan" "shell-command/src/bash.rs";
    entry 393 "bash word only sequence allowlists command sort order" "shell-command/src/bash.rs";
    entry 394 "bash literal commands dynamic word omission" "shell-command/src/bash.rs";
    entry 395 "powershell unicode alias refusal requires directive" "shell-command/src/command_safety/powershell_tree_sitter.rs";
    entry 396 "powershell allowed named kinds first unrecognized" "shell-command/src/command_safety/powershell_tree_sitter.rs";
    entry 397 "powershell inline double dash equals masking ranges" "shell-command/src/command_safety/powershell_tree_sitter.rs";
    entry 398 "powershell source coverage using empty word refusals" "shell-command/src/command_safety/powershell_tree_sitter.rs";
    { surface_id = 399;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_tree_sitter_cst_binding";
      surface_verdict = "not-run" } ]
let differential_tree_sitter_binding_count = List.length differential_surfaces_tree_sitter_binding
let tree_sitter_cst_binding_hold = differential_tree_sitter_binding_count = 10
  && mask_inline_parameter_equals "git log --format=oneline"
     = "git log --format oneline"
  && has_unicode_syntax_alias "echo \xe2\x80\x9chi\xe2\x80\x9d"
  && not (has_error (make_node ~kind:"program" ~start_byte:0 ~end_byte:0 ()))
