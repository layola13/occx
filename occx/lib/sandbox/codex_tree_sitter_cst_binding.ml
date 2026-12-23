(* Tree-sitter CST binding semantics (sandbox side).
   Transcription only: no grammar is compiled and no parser.c
   table is extracted here; this module is the executable
   binding contract the C grammar plugs into -- Parser lifecycle,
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
