(* Tree-sitter binding semantics, round 6 (tools side).
   Upstream: codex-rs/Cargo.toml (tree-sitter 0.25.10,
   tree-sitter-bash 0.25, tree-sitter-powershell =0.26.4),
   shell-command/src/{bash,powershell,parse_command,
   shell_snapshot_literals,shell_snapshot_capture}.rs,
   shell-command/src/command_safety/{mod,is_dangerous_command,
   powershell_tree_sitter,windows_dangerous_commands}.rs,
   apply-patch/src/invocation.rs (the only Query user).
   ococ reuse: Codex_shell_spawn_environment.detect_shell_type (this
   library) for extract_bash/powershell_command shell identity;
   ococ lib/shell_analysis.ml is opencode-shaped and not reused,
   and ococ has no tree-sitter binding. Dangerous-command rules:
   POSIX wiring here, windows predicates copy-style reused into
   Codex_windows_dangerous_commands (fix round 9; sandbox-line
   original registered as overlap).
   No real C grammar is bound: the host parser produces the CST
   node model below (kind/named/byte range/fields/children,
   has_error), and every query/lowering decision upstream makes
   over that tree is transcribed here. A missing/unparseable tree
   is None upstream and stays opaque (fail closed) everywhere. *)

let tree_sitter_version = "0.25.10"
let tree_sitter_bash_version = "0.25"
let tree_sitter_powershell_version = "=0.26.4"

type grammar = Grammar_bash | Grammar_powershell

let grammar_language_name = function
  | Grammar_bash -> "bash"
  | Grammar_powershell -> "powershell"

(* Parser::set_language failure wording: bash.rs expect()s
   ("load bash grammar", a panic), powershell lowering maps it to
   "load grammar: {error}", apply-patch maps it to
   FailedToLoadBashGrammar. parse() returning None is likewise
   per-caller: bash try_parse_shell -> None, powershell ->
   "tree-sitter returned no tree", apply-patch ->
   FailedToParsePatchIntoAst. Incremental reparse (old_tree) is
   never used: every call parses from scratch. *)
let bash_grammar_load_panic = "load bash grammar"
let powershell_no_tree_error = "tree-sitter returned no tree"

(* ---- CST node model (tree_sitter::Node) ---- *)

type node = {
  kind : string;
  named : bool;
  start_byte : int;
  end_byte : int;
  field_name : string option; (* field in parent, if any *)
  has_error : bool; (* ERROR or missing node in subtree *)
  is_missing : bool;
  children : node list; (* all children, source order *)
}

let make_node ?(named = true) ?field_name ?(has_error = false)
    ?(is_missing = false) ~kind ~start_byte ~end_byte children =
  { kind; named; start_byte; end_byte; field_name; has_error; is_missing;
    children }

let node_is_error node = node.kind = "ERROR"
let named_children node = List.filter (fun c -> c.named) node.children
let named_child_count node = List.length (named_children node)

let named_child node index = List.nth_opt (named_children node) index

let child_by_field_name node field =
  List.find_opt (fun c -> c.field_name = Some field) node.children

let node_text src node =
  let len = String.length src in
  if node.start_byte < 0 || node.end_byte > len || node.start_byte > node.end_byte
  then None
  else Some (String.sub src node.start_byte (node.end_byte - node.start_byte))

(* Iterative stack walks: upstream keeps model-controlled nesting
   off the call stack (collect_command_nodes, word-only scan).
   Children are pushed in order, so pop order is reverse source
   order unless the caller re-sorts by start_byte. *)
let walk_stack root =
  let rec go acc = function
    | [] -> List.rev acc
    | node :: rest -> go (node :: acc) (node.children @ rest)
  in
  go [] [ root ]

let walk_named_stack root =
  let rec go acc = function
    | [] -> List.rev acc
    | node :: rest -> go (node :: acc) (named_children node @ rest)
  in
  go [] [ root ]

(* ---- Query semantics (apply-patch invocation.rs) ---- *)

(* S-expression query subset upstream actually uses: node patterns
   with field constraints, child sequences, the "." anchor,
   alternation [ ... ], anonymous token patterns, captures @name,
   and the (#eq? @cap "lit") / (#any-of? @cap "a" "b") predicates.
   capture_names() order is first-appearance order in the query
   text; QueryCursor::matches yields matches in tree order and
   upstream consumes only the first match. *)
type query_pattern =
  | Q_node of {
      kind : string; (* "_" wildcard matches any named node *)
      children : query_child list;
      capture : string option;
    }
  | Q_token of string (* anonymous node kind, e.g. "&&" *)
  | Q_alternation of query_pattern list

and query_child = {
  field : string option;
  anchor_before : bool; (* "." before this child *)
  pattern : query_pattern;
  anchor_after : bool; (* "." after this child *)
}

type query_predicate =
  | Pred_eq of string * string
  | Pred_any_of of string * string list

type query = {
  root_pattern : query_pattern;
  predicates : query_predicate list;
  capture_names : string list;
}

type query_capture = { capture_name : string; capture_node : node }

type query_match = { captures : query_capture list }

let rec pattern_capture_names acc = function
  | Q_token _ -> acc
  | Q_alternation patterns -> List.fold_left pattern_capture_names acc patterns
  | Q_node { children; capture; _ } ->
      let acc =
        match capture with
        | Some name when not (List.mem name acc) -> acc @ [ name ]
        | _ -> acc
      in
      List.fold_left
        (fun acc child -> pattern_capture_names acc child.pattern)
        acc children

(* Match one pattern against one node, returning capture sets.
   Child sequences match a subsequence of the node's children;
   anchor_before on the first child pins it to the first child,
   anchor_after / anchor_before between children pins adjacency,
   and a trailing anchor pins the last matched child to the last
   child. Field constraints compare the child's field_name. *)
let rec match_pattern pattern node =
  match pattern with
  | Q_token token -> if node.kind = token && not node.named then [ [] ] else []
  | Q_alternation patterns ->
      List.concat_map (fun p -> match_pattern p node) patterns
  | Q_node { kind; children; capture } ->
      if kind <> "_" && node.kind <> kind then []
      else if kind = "_" && not node.named then []
      else
        let own =
          match capture with
          | Some name -> [ { capture_name = name; capture_node = node } ]
          | None -> []
        in
        match_children children node.children
        |> List.map (fun caps -> own @ caps)

and match_children patterns children =
  let children = Array.of_list children in
  let n = Array.length children in
  let rec go pats start prev_index =
    match pats with
    | [] -> [ [] ]
    | child :: rest ->
        let first_candidate =
          if child.anchor_before then
            match prev_index with
            | None -> if n > 0 then [ 0 ] else []
            | Some prev -> if prev + 1 < n then [ prev + 1 ] else []
          else
            List.init (n - start) (fun i -> start + i)
        in
        List.concat_map
          (fun index ->
            let candidate = children.(index) in
            if
              (match child.field with
               | None -> true
               | Some field -> candidate.field_name = Some field)
              && ((not child.anchor_after) || rest <> [] || index = n - 1)
            then
              match_pattern child.pattern candidate
              |> List.concat_map (fun caps ->
                     go rest (index + 1) (Some index)
                     |> List.map (fun rest_caps -> caps @ rest_caps))
            else [])
          first_candidate
  in
  go patterns 0 None

let predicate_holds src captures = function
  | Pred_eq (name, literal) ->
      List.exists
        (fun cap ->
          cap.capture_name = name && node_text src cap.capture_node = Some literal)
        captures
  | Pred_any_of (name, literals) ->
      List.exists
        (fun cap ->
          cap.capture_name = name
          &&
          match node_text src cap.capture_node with
          | Some text -> List.mem text literals
          | None -> false)
        captures

(* QueryCursor::matches over the whole tree, source order *)
let query_matches query src root =
  walk_stack root
  |> List.concat_map (fun node ->
         match_pattern query.root_pattern node
         |> List.filter (fun captures ->
                List.for_all (predicate_holds src captures) query.predicates)
         |> List.map (fun captures -> { captures }))

(* The apply_patch heredoc query, transcribed node for node:
   (program . (redirected_statement
       body: [ (command name: (command_name (word)) @apply_name .) @apply
               (list . (command name: (command_name (word)) @cd_name .
                                  argument: (_) @cd_path .)
                     "&&"
                     . (command name: (command_name (word)) @apply_name)
                       @apply .) ]
       redirect: (heredoc_redirect . (heredoc_start)
                                   . (heredoc_body) @heredoc
                                   . (heredoc_end) .)
       (#eq? @cd_name "cd")
       (#any-of? @apply_name "apply_patch" "applypatch")) @statement .)
   Capture order: apply_name, apply, cd_name, cd_path, heredoc,
   statement (first appearance). *)
let q_node ?capture ?(children = []) kind =
  Q_node { kind; children; capture }

let q_child ?field ?(anchor_before = false) ?(anchor_after = false) pattern =
  { field; anchor_before; pattern; anchor_after }

let apply_patch_query =
  let apply_command =
    q_node ~capture:"apply"
      ~children:
        [ q_child ~field:"name" ~anchor_after:true
            (q_node "command_name"
               ~children:
                 [ q_child (q_node ~capture:"apply_name" "word") ]) ]
      "command"
  in
  let cd_list =
    q_node "list"
      ~children:
        [ q_child ~anchor_before:true
            (q_node "command"
               ~children:
                 [ q_child ~field:"name"
                     (q_node "command_name"
                        ~children:
                          [ q_child (q_node ~capture:"cd_name" "word") ]);
                   q_child ~field:"argument" ~anchor_after:true
                     (q_node ~capture:"cd_path" "_") ]);
          q_child (Q_token "&&");
          q_child ~anchor_before:true ~anchor_after:true apply_command ]
  in
  { root_pattern =
      q_node "program"
        ~children:
          [ q_child ~anchor_before:true ~anchor_after:true
              (q_node ~capture:"statement" "redirected_statement"
                 ~children:
                   [ q_child ~field:"body"
                       (Q_alternation [ apply_command; cd_list ]);
                     q_child ~field:"redirect"
                       (q_node "heredoc_redirect"
                          ~children:
                            [ q_child ~anchor_before:true (q_node "heredoc_start");
                              q_child ~anchor_before:true
                                (q_node ~capture:"heredoc" "heredoc_body");
                              q_child ~anchor_before:true ~anchor_after:true
                                (q_node "heredoc_end") ]) ]) ];
    predicates =
      [ Pred_eq ("cd_name", "cd");
        Pred_any_of ("apply_name", [ "apply_patch"; "applypatch" ]) ];
    capture_names =
      [ "apply_name"; "apply"; "cd_name"; "cd_path"; "heredoc"; "statement" ] }

(* extract_apply_patch_from_shell capture handling, in order:
   no match -> CommandDidNotStartWithApplyPatch (checked BEFORE
   has_error); has_error -> UnsupportedInvocation; statement with
   named_child_count <> 2 -> Unsupported; cd_name with a previous
   named sibling -> Unsupported; apply command carrying a redirect
   or argument field -> Unsupported; cd_path literal rules per
   shell flavour; heredoc text trimmed of trailing newlines. *)
type heredoc_extract_error =
  | Extract_failed_to_load_bash_grammar
  | Extract_failed_to_parse_patch_into_ast
  | Extract_command_did_not_start_with_apply_patch
  | Extract_unsupported_invocation
  | Extract_failed_to_find_heredoc_body

type apply_patch_shell = Patch_shell_unix | Patch_shell_windows

let trim_end_newlines s =
  let rec go i = if i > 0 && s.[i - 1] = '\n' then go (i - 1) else i in
  String.sub s 0 (go (String.length s))

(* ---- bash.rs lowering ---- *)

let bash_word_only_allowed_kinds =
  [ "program"; "list"; "pipeline"; "command"; "command_name"; "word";
    "string"; "string_content"; "raw_string"; "number"; "concatenation" ]

let bash_word_only_allowed_punct = [ "&&"; "||"; ";"; "|"; "\""; "'" ]

let contains_char s chars =
  let rec go i =
    i < String.length s && (List.mem s.[i] chars || go (i + 1))
  in
  go 0

(* is_literal_word_or_number: no named children, and the spelling
   undergoes no expansion/escape removal. Includes zsh equals
   expansion and extended glob characters. *)
let is_literal_word_or_number src node =
  (node.kind = "word" || node.kind = "number")
  && named_children node = []
  &&
  match node_text src node with
  | None -> false
  | Some word ->
      not (String.length word > 0 && word.[0] = '=')
      && not
           (contains_char word
              [ '{'; '}'; '*'; '?'; '['; ']'; '\\'; '~'; '^'; '#'; '$'; '`' ])

let strip_prefix_suffix ~prefix ~suffix s =
  let lp = String.length prefix and ls = String.length suffix in
  let ln = String.length s in
  if ln >= lp + ls && String.sub s 0 lp = prefix
     && String.sub s (ln - ls) ls = suffix
  then Some (String.sub s lp (ln - lp - ls))
  else None

(* parse_double_quoted_string: every named child must be
   string_content, and no backslash escape of dollar, backtick,
   quote, backslash or newline may appear (source spelling must
   already be the runtime value) *)
let parse_double_quoted_string src node =
  if node.kind <> "string" then None
  else if
    List.exists (fun part -> part.kind <> "string_content") (named_children node)
  then None
  else
    match node_text src node with
    | None -> None
    | Some raw -> (
        match strip_prefix_suffix ~prefix:"\"" ~suffix:"\"" raw with
        | None -> None
        | Some stripped ->
            let rec has_escape i =
              i + 1 < String.length stripped
              && ((stripped.[i] = '\\'
                   && List.mem stripped.[i + 1] [ '$'; '`'; '"'; '\\'; '\n' ])
                  || has_escape (i + 1))
            in
            if has_escape 0 then None else Some stripped)

let parse_raw_string src node =
  if node.kind <> "raw_string" then None
  else
    match node_text src node with
    | None -> None
    | Some raw -> strip_prefix_suffix ~prefix:"'" ~suffix:"'" raw

(* parse_literal_shell_word: concatenations join named children
   only and must be non-empty *)
let rec parse_literal_shell_word src node =
  match node.kind with
  | "word" | "number" ->
      if is_literal_word_or_number src node then node_text src node else None
  | "string" -> parse_double_quoted_string src node
  | "raw_string" -> parse_raw_string src node
  | "concatenation" ->
      let rec go acc = function
        | [] -> if acc = "" then None else Some acc
        | part :: rest -> (
            match parse_literal_shell_word src part with
            | None -> None
            | Some text -> go (acc ^ text) rest)
      in
      go "" (named_children node)
  | _ -> None

(* parse_plain_command_from_node: strict; command_name's first
   named child must be a word, every other named child must lower *)
let parse_plain_command_from_node src cmd =
  if cmd.kind <> "command" then None
  else
    let rec go words = function
      | [] -> Some (List.rev words)
      | child :: rest -> (
          let word =
            match child.kind with
            | "command_name" -> (
                match named_child child 0 with
                | Some word_node when word_node.kind = "word" ->
                    node_text src word_node
                | _ -> None)
            | "word" | "number" -> node_text src child
            | "string" -> parse_double_quoted_string src child
            | "raw_string" -> parse_raw_string src child
            | "concatenation" -> parse_literal_shell_word src child
            | _ -> None
          in
          match word with
          | None -> None
          | Some word -> go (word :: words) rest)
    in
    go [] (named_children cmd)

(* parse_literal_command_from_node: lenient; dynamic words and
   redirections omitted, words before the command name dropped,
   a non-literal command name drops the whole command. Suitable
   for spotting dangerous literals, never to prove safety. *)
let parse_literal_command_from_node src cmd =
  if cmd.kind <> "command" then None
  else
    let rec go words found_name = function
      | [] -> if found_name then Some (List.rev words) else None
      | child :: rest ->
          if child.kind = "command_name" then
            match named_child child 0 with
            | None -> None
            | Some name_node -> (
                match parse_literal_shell_word src name_node with
                | None -> None
                | Some name -> go (name :: words) true rest)
          else if found_name then
            match parse_literal_shell_word src child with
            | Some word -> go (word :: words) true rest
            | None -> go words true rest
          else go words false rest
    in
    go [] false (named_children cmd)

(* try_parse_word_only_commands_sequence: has_error rejects;
   every named kind must be allowlisted and every word/number
   literal; anonymous tokens must be allowed punctuation or
   whitespace (any other operator/paren/brace/redirect/backtick
   rejects); commands re-sorted by start_byte. *)
let try_parse_word_only_commands_sequence tree src =
  if tree.has_error then None
  else
    let nodes = walk_stack tree in
    let rec check command_nodes = function
      | [] -> Some command_nodes
      | node :: rest ->
          if node.named then
            if not (List.mem node.kind bash_word_only_allowed_kinds) then None
            else if
              (node.kind = "word" || node.kind = "number")
              && not (is_literal_word_or_number src node)
            then None
            else
              check
                (if node.kind = "command" then node :: command_nodes
                 else command_nodes)
                rest
          else if
            contains_char node.kind [ '&'; ';'; '|' ]
            && not (List.mem node.kind bash_word_only_allowed_punct)
          then None
          else if
            not
              (List.mem node.kind bash_word_only_allowed_punct
              || String.trim node.kind = "")
          then None
          else check command_nodes rest
    in
    match check [] nodes with
    | None -> None
    | Some command_nodes ->
        let sorted =
          List.sort
            (fun a b -> compare a.start_byte b.start_byte)
            command_nodes
        in
        let rec go commands = function
          | [] -> Some (List.rev commands)
          | node :: rest -> (
              match parse_plain_command_from_node src node with
              | None -> None
              | Some words -> go (words :: commands) rest)
        in
        go [] sorted

(* parse_shell_lc_literal_commands over a host tree: has_error ->
   None; every command node anywhere (control flow, substitutions)
   contributes its literal words. Note upstream collects via a
   stack over named children, so order is traversal order, not
   source order; callers only search for a match. *)
let literal_commands_of_tree tree src =
  if tree.has_error then None
  else
    Some
      (walk_named_stack tree
       |> List.filter_map (fun node ->
              if node.kind = "command" then
                parse_literal_command_from_node src node
              else None))

(* extract_bash_command: exactly [shell; -lc|-c; script] with
   zsh/bash/sh identity (Codex_shell_spawn_environment reuse) *)
let extract_bash_command command =
  match command with
  | [ shell; flag; script ] ->
      if
        (flag = "-lc" || flag = "-c")
        &&
        match Codex_shell_spawn_environment.detect_shell_type ~windows:false shell with
        | Some
            ( Codex_shell_spawn_environment.Shell_zsh | Codex_shell_spawn_environment.Shell_bash
            | Codex_shell_spawn_environment.Shell_sh ) ->
            true
        | _ -> false
      then Some (shell, script)
      else None
  | _ -> None

(* Host-parser injection points: [parse_bash] is try_parse_shell. *)
type bash_parser = string -> node option

let parse_shell_script_into_commands (parse_bash : bash_parser) script =
  match parse_bash script with
  | None -> None
  | Some tree -> try_parse_word_only_commands_sequence tree script

let parse_shell_lc_plain_commands parse_bash command =
  match extract_bash_command command with
  | None -> None
  | Some (_, script) -> parse_shell_script_into_commands parse_bash script

let parse_shell_lc_literal_commands parse_bash command =
  match extract_bash_command command with
  | None -> None
  | Some (_, script) -> (
      match parse_bash script with
      | None -> None
      | Some tree -> literal_commands_of_tree tree script)

(* apply-patch cd_path literal rules (invocation.rs capture arm) *)
let cd_path_of_capture ~shell ~kind ~text ~node src =
  let dir =
    match (kind, shell) with
    | "word", Patch_shell_windows ->
        if
          String.length text > 0
          && (let rec go i =
                i >= String.length text
                || ((let c = text.[i] in
                     (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                     || (c >= '0' && c <= '9')
                     || List.mem c [ '/'; '\\'; '.'; '_'; '-'; ':'; '@'; '+' ])
                    && go (i + 1))
              in
              go 0)
        then Some text
        else None
    | "string", Patch_shell_windows -> (
        match strip_prefix_suffix ~prefix:"\"" ~suffix:"\"" text with
        | Some inner
          when not
                 (contains_char inner
                    [ '"'; '$'; '`'; '%'; '!'; '*'; '?'; '['; ']' ]) ->
            Some inner
        | _ -> None)
    | ("word" | "string" | "raw_string"), _ ->
        parse_literal_shell_word src node
    | _ -> None
  in
  match dir with
  | Some dir
    when dir <> "" && dir.[0] <> '-'
         && not (contains_char dir [ '\t'; '\n'; '\r' ]) ->
      Some dir
  | _ -> None

(* Full capture evaluation; [cd_name_has_prev_named_sibling] is a
   host tree fact. Returns (heredoc, cd_path). *)
let evaluate_apply_patch_captures ~shell ~src ~has_error
    ~cd_name_has_prev_named_sibling captures =
  if has_error then Error Extract_unsupported_invocation
  else
    let rec go heredoc cd_path = function
      | [] -> (
          match heredoc with
          | None -> Error Extract_failed_to_find_heredoc_body
          | Some heredoc -> Ok (heredoc, cd_path))
      | cap :: rest -> (
          let node = cap.capture_node in
          let text = Option.value (node_text src node) ~default:"" in
          match cap.capture_name with
          | "heredoc" -> go (Some (trim_end_newlines text)) cd_path rest
          | "statement" when named_child_count node <> 2 ->
              Error Extract_unsupported_invocation
          | "cd_name" when cd_name_has_prev_named_sibling ->
              Error Extract_unsupported_invocation
          | "apply"
            when child_by_field_name node "redirect" <> None
                 || child_by_field_name node "argument" <> None ->
              Error Extract_unsupported_invocation
          | "cd_path" -> (
              match cd_path_of_capture ~shell ~kind:node.kind ~text ~node src with
              | None -> Error Extract_unsupported_invocation
              | Some dir -> go heredoc (Some dir) rest)
          | _ -> go heredoc cd_path rest)
    in
    go None None captures

let extract_apply_patch_from_shell ~shell ~parse_bash src =
  match parse_bash src with
  | None -> Error Extract_failed_to_parse_patch_into_ast
  | Some tree -> (
      match query_matches apply_patch_query src tree with
      | [] -> Error Extract_command_did_not_start_with_apply_patch
      | first :: _ ->
          (* upstream checks has_error only after a match exists;
             cd_name prev-sibling is approximated from the list
             shape: cd is the first named child, so no sibling *)
          evaluate_apply_patch_captures ~shell ~src ~has_error:tree.has_error
            ~cd_name_has_prev_named_sibling:false first.captures)

(* ---- powershell_tree_sitter.rs lowering ---- *)

(* UTF-8 codepoint view (Rust chars); invalid bytes decode as
   their byte value so lowering fails closed on structure checks *)
let utf8_chars s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) (b :: acc)
      else if b >= 0xc2 && b < 0xe0 && i + 1 < n then
        go (i + 2)
          (((b land 0x1f) lsl 6) lor (Char.code s.[i + 1] land 0x3f) :: acc)
      else if b >= 0xe0 && b < 0xf0 && i + 2 < n then
        go (i + 3)
          (((b land 0x0f) lsl 12)
           lor ((Char.code s.[i + 1] land 0x3f) lsl 6)
           lor (Char.code s.[i + 2] land 0x3f)
          :: acc)
      else if b >= 0xf0 && b < 0xf5 && i + 3 < n then
        go (i + 4)
          (((b land 0x07) lsl 18)
           lor ((Char.code s.[i + 1] land 0x3f) lsl 12)
           lor ((Char.code s.[i + 2] land 0x3f) lsl 6)
           lor (Char.code s.[i + 3] land 0x3f)
          :: acc)
      else go (i + 1) (b :: acc)
  in
  go 0 []

let utf8_encode_char buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end

let string_of_chars chars =
  let buf = Buffer.create 32 in
  List.iter (utf8_encode_char buf) chars;
  Buffer.contents buf

let char_is_whitespace cp =
  List.mem cp [ 0x09; 0x0a; 0x0b; 0x0c; 0x0d; 0x20; 0x85; 0xa0; 0x1680;
                0x2000; 0x2001; 0x2002; 0x2003; 0x2004; 0x2005; 0x2006;
                0x2007; 0x2008; 0x2009; 0x200a; 0x2028; 0x2029; 0x202f;
                0x205f; 0x3000 ]

(* Unicode syntax aliases PowerShell honours but tree-sitter may
   leave inside generic tokens: ‘ ’ “ ” – — ― *)
let powershell_unicode_aliases =
  [ 0x2018; 0x2019; 0x201c; 0x201d; 0x2013; 0x2014; 0x2015 ]

let has_powershell_unicode_alias script =
  List.exists (fun cp -> List.mem cp powershell_unicode_aliases) (utf8_chars script)

let powershell_allowed_named_kinds =
  [ "program"; "statement_list"; "pipeline"; "pipeline_chain";
    "pipeline_chain_tail"; "command"; "command_name"; "command_elements";
    "command_argument_sep"; "command_parameter"; "generic_token";
    "array_literal_expression"; "unary_expression"; "string_literal";
    "verbatim_string_characters"; "expandable_string_literal";
    "integer_literal"; "decimal_integer_literal"; "comment";
    "empty_statement"; "expression_with_unary_operator" ]

let first_unrecognized_named_kind root =
  walk_named_stack root
  |> List.find_opt (fun node ->
         not (List.mem node.kind powershell_allowed_named_kinds))
  |> Option.map (fun node -> node.kind)

(* collect_command_nodes: source order, never descends into a
   command node *)
let collect_command_nodes root =
  let rec go acc = function
    | [] -> List.rev acc
    | node :: rest ->
        if node.kind = "command" then go (node :: acc) rest
        else go acc (named_children node @ rest)
  in
  go [] [ root ]

(* #requires is a comment to tree-sitter but executes first *)
let has_requires_directive root script =
  walk_named_stack root
  |> List.exists (fun node ->
         node.kind = "comment"
         &&
         match node_text script node with
         | None -> false
         | Some comment ->
             let lowered =
               String.lowercase_ascii (String.trim comment)
             in
             String.length lowered >= 9
             && String.sub lowered 0 9 = "#requires")

let is_rejected_bare_character cp =
  List.mem cp
    (List.map Char.code [ '$'; '@'; '\''; '"'; '('; ')'; '{'; '}'; '['; ']';
                          ';'; '|'; '&'; '>'; '<'; ',' ])

(* inline --flag=value masking: only bare tokens with no rejected
   characters, '=' not adjacent to either end; the '=' byte is
   replaced by a space so CST byte ranges stay valid *)
let is_inline_parameter_token_separator cp =
  char_is_whitespace cp
  || List.mem cp (List.map Char.code [ '|'; '&'; ';'; '#'; '>'; '<'; '('; ')';
                                       '{'; '}' ])

let inline_double_dash_parameter_equals script =
  (* byte offsets, ASCII-only tokens qualify *)
  let n = String.length script in
  let equals = ref [] in
  let push start stop =
    let token = String.sub script start (stop - start) in
    if
      String.length token > 2
      && String.sub token 0 2 = "--"
      && (let rec clean i =
            i >= String.length token
            || ((not (char_is_whitespace (Char.code token.[i])))
                && (not (is_rejected_bare_character (Char.code token.[i])))
                && token.[i] <> '`' && token.[i] <> '#'
                && clean (i + 1))
          in
          clean 0)
    then
      match String.index_opt token '=' with
      | Some relative when relative > 2 && relative + 1 < String.length token ->
          equals := (start + relative) :: !equals
      | _ -> ()
  in
  let start = ref 0 in
  for i = 0 to n - 1 do
    if is_inline_parameter_token_separator (Char.code script.[i]) then begin
      push !start i;
      start := i + 1
    end
  done;
  push !start n;
  List.rev !equals

let mask_inline_double_dash_equals script =
  let bytes = Bytes.of_string script in
  List.iter
    (fun offset -> Bytes.set bytes offset ' ')
    (inline_double_dash_parameter_equals script);
  Bytes.to_string bytes

(* source_is_covered_by_commands: outside command ranges only
   whitespace/newlines, ';', balanced grouping parens before a
   command, '|' / '||' / '&&' chains after a command, and comments
   at a token boundary (line # and block <# #>) may appear *)
let source_is_covered_by_commands script ranges =
  let n = String.length script in
  let ranges = Array.of_list ranges in
  let rec go index range_index can_chain needs_command paren_depth =
    if index >= n then
      range_index = Array.length ranges && not needs_command && paren_depth = 0
    else if
      range_index < Array.length ranges && index = fst ranges.(range_index)
    then
      go (snd ranges.(range_index)) (range_index + 1) true false paren_depth
    else
      let ch = script.[index] in
      let next = index + 1 in
      if ch = '\r' || ch = '\n' then go next range_index false needs_command paren_depth
      else if char_is_whitespace (Char.code ch) then
        go next range_index can_chain needs_command paren_depth
      else if ch = ';' then
        if needs_command then false
        else go next range_index false needs_command paren_depth
      else if ch = '(' && not can_chain then
        go next range_index can_chain needs_command (paren_depth + 1)
      else if ch = ')' && paren_depth > 0 && not needs_command then
        go next range_index can_chain needs_command (paren_depth - 1)
      else if ch = '|' && can_chain then
        let next =
          if next < n && script.[next] = '|' then next + 1 else next
        in
        go next range_index false true paren_depth
      else if ch = '&' && can_chain && next < n && script.[next] = '&' then
        go (next + 1) range_index false true paren_depth
      else if ch = '#' && not needs_command then
        if
          index > 0
          && not
               (char_is_whitespace (Char.code script.[index - 1])
               || script.[index - 1] = ';')
        then false
        else
          let rec eol i =
            if i >= n || script.[i] = '\r' || script.[i] = '\n' then i
            else eol (i + 1)
          in
          go (eol next) range_index can_chain needs_command paren_depth
      else if
        ch = '<' && next < n && script.[next] = '#' && not needs_command
        && (index = 0
           || char_is_whitespace (Char.code script.[index - 1])
           || script.[index - 1] = ';')
      then
        let rec find_close i =
          if i + 1 >= n then None
          else if script.[i] = '#' && script.[i + 1] = '>' then Some (i + 2)
          else find_close (i + 1)
        in
        match find_close next with
        | None -> false
        | Some stop -> go stop range_index can_chain needs_command paren_depth
      else false
  in
  go 0 0 false false 0

(* lower_command_text: literal argv decoding only *)
let decode_backtick_escape cp =
  match Char.chr cp with
  | '0' -> 0
  | 'a' -> 7
  | 'b' -> 8
  | 'f' -> 12
  | 'n' -> 10
  | 'r' -> 13
  | 't' -> 9
  | 'v' -> 11
  | _ -> cp

let reject_unsupported_bare_word word =
  let chars = utf8_chars word in
  if word = "--%" then
    (* stop-parsing token: everything after it is literal
       text for the native command, not PowerShell argv *)
    Error "stop-parsing token"
  else if
    String.length word > 0 && word.[0] = '-'
    && not (String.length word > 1 && word.[1] = '-')
    && contains_char word [ ':'; '=' ]
  then Error "attached PowerShell parameter value"
  else if
    match chars with
    | first :: _ when first >= Char.code '0' && first <= Char.code '9' ->
        not
          (word = "0"
          || (word.[0] <> '0'
              && List.for_all
                   (fun cp -> cp >= Char.code '0' && cp <= Char.code '9')
                   chars))
    | _ -> false
  then Error "non-canonical numeric-leading bare word"
  else Ok ()

let lower_command_text command_text =
  let chars = Array.of_list (utf8_chars (String.trim command_text)) in
  let n = Array.length chars in
  let parse_single_quoted start =
    let rec go index acc =
      if index >= n then Error "unterminated single-quoted string"
      else if chars.(index) = Char.code '\'' then
        if index + 1 < n && chars.(index + 1) = Char.code '\'' then
          go (index + 2) (Char.code '\'' :: acc)
        else Ok (string_of_chars (List.rev acc), index + 1)
      else go (index + 1) (chars.(index) :: acc)
    in
    go (start + 1) []
  in
  let parse_double_quoted start =
    let rec go index acc =
      if index >= n then Error "unterminated double-quoted string"
      else
        match Char.chr chars.(index) with
        | '"' -> Ok (string_of_chars (List.rev acc), index + 1)
        | '$' -> Error "expandable string contains variable syntax"
        | '`' ->
            if index + 1 >= n then Error "trailing PowerShell escape"
            else
              let escaped = chars.(index + 1) in
              if escaped = Char.code 'e' then
                Error "PowerShell-version-dependent escape"
              else if
                escaped = Char.code 'u'
                && index + 2 < n && chars.(index + 2) = Char.code '{'
              then Error "PowerShell Unicode escape"
              else go (index + 2) (decode_backtick_escape escaped :: acc)
        | _ -> go (index + 1) (chars.(index) :: acc)
    in
    go (start + 1) []
  in
  let parse_bare_word start =
    let rec go index acc =
      if index >= n || char_is_whitespace chars.(index) then
        if acc = [] then Error "empty bare word"
        else Ok (string_of_chars (List.rev acc), index)
      else
        let cp = chars.(index) in
        if cp = Char.code '`' then
          if index + 1 >= n then Error "trailing PowerShell escape"
          else
            let escaped = chars.(index + 1) in
            if escaped = Char.code 'e' then
              Error "PowerShell-version-dependent escape"
            else go (index + 2) (decode_backtick_escape escaped :: acc)
        else if is_rejected_bare_character cp then
          Error
            (Printf.sprintf "dynamic or structural bare character: %s"
               (string_of_chars [ cp ]))
        else go (index + 1) (cp :: acc)
    in
    go start []
  in
  let rec go index words =
    let rec skip_ws i =
      if i < n && char_is_whitespace chars.(i) then skip_ws (i + 1) else i
    in
    let index = skip_ws index in
    if index >= n || chars.(index) = Char.code '#' then
      if words = [] then Error "command lowered to no words"
      else Ok (List.rev words)
    else
      let parsed =
        if chars.(index) = Char.code '\'' then
          Result.map (fun (w, next) -> (w, next, false)) (parse_single_quoted index)
        else if chars.(index) = Char.code '"' then
          Result.map (fun (w, next) -> (w, next, false)) (parse_double_quoted index)
        else
          Result.map (fun (w, next) -> (w, next, true)) (parse_bare_word index)
      in
      match parsed with
      | Error _ as e -> e
      | Ok (word, next, is_bare) ->
          if
            next < n
            && (not (char_is_whitespace chars.(next)))
            && chars.(next) <> Char.code '#'
          then Error "adjacent/concatenated command elements"
          else if word = "" then Error "empty word"
          else if is_bare then
            match reject_unsupported_bare_word word with
            | Error _ as e -> e
            | Ok () -> go next (word :: words)
          else go next (word :: words)
  in
  go 0 []

(* lower_with_tree_sitter over a host tree, error strings verbatim.
   [parse_powershell] receives the masked source. *)
type powershell_parser = string -> (node, string) result

let lower_powershell_with_tree (parse_powershell : powershell_parser) script =
  if has_powershell_unicode_alias script then
    Error "PowerShell Unicode syntax alias"
  else
    let parse_source = mask_inline_double_dash_equals script in
    match parse_powershell parse_source with
    | Error _ as e -> e
    | Ok root ->
        if root.has_error then Error "tree contains ERROR or missing nodes"
        else if has_requires_directive root script then
          Error "requires directives can execute before command lowering"
        else
          match first_unrecognized_named_kind root with
          | Some kind -> Error (Printf.sprintf "unrecognized named node: %s" kind)
          | None -> (
              let command_nodes = collect_command_nodes root in
              if command_nodes = [] then Error "no literal command nodes"
              else
                let rec lower_all commands ranges = function
                  | [] -> Ok (List.rev commands, List.rev ranges)
                  | node :: rest -> (
                      match node_text script node with
                      | None -> Error "command source is not UTF-8"
                      | Some text -> (
                          match lower_command_text text with
                          | Error _ as e -> e
                          | Ok words ->
                              lower_all (words :: commands)
                                ((node.start_byte, node.end_byte) :: ranges)
                                rest))
                in
                match lower_all [] [] command_nodes with
                | Error _ as e -> e
                | Ok (commands, ranges) ->
                    if not (source_is_covered_by_commands script ranges) then
                      Error "source outside literal command nodes"
                    else if
                      List.exists
                        (fun command ->
                          match command with
                          | first :: _ ->
                              String.lowercase_ascii first = "using"
                          | [] -> false)
                        commands
                    then
                      Error
                        "using declarations require the PowerShell AST oracle"
                    else if
                      List.exists
                        (fun command ->
                          command = [] || List.exists (fun w -> w = "") command)
                        commands
                    then Error "empty lowered command or word"
                    else Ok commands)

let try_parse_powershell_commands parse_powershell script =
  match lower_powershell_with_tree parse_powershell script with
  | Ok commands -> Some commands
  | Error _ -> None

(* powershell.rs entry points *)
let powershell_flags = [ "-nologo"; "-noprofile"; "-command"; "-c" ]
let powershell_utf8_output_prefix =
  "try { [Console]::OutputEncoding=[System.Text.Encoding]::UTF8 } catch {}\n"

let extract_powershell_command command =
  match command with
  | shell :: rest when List.length command >= 3 -> (
      match Codex_shell_spawn_environment.detect_shell_type ~windows:false shell with
      | Some Codex_shell_spawn_environment.Shell_powershell ->
          let rec go = function
            | flag :: script :: _
              when String.lowercase_ascii flag = "-command"
                   || String.lowercase_ascii flag = "-c" ->
                Some (shell, script)
            | flag :: rest
              when List.mem (String.lowercase_ascii flag) powershell_flags ->
                go rest
            | _ -> None
          in
          go rest
      | _ -> None)
  | _ -> None

let parse_powershell_command_into_plain_commands parse_powershell command =
  match extract_powershell_command command with
  | None -> None
  | Some (_, script) -> try_parse_powershell_commands parse_powershell script

let parse_powershell_script_into_plain_commands parse_powershell script =
  try_parse_powershell_commands parse_powershell script

(* Direct text lowering (no host CST): split the script on
   top-level &&/||/;/| chain operators outside quotes and
   lower each segment with lower_command_text, the same
   per-command rules the tree path applies, under the
   source-coverage rules of source_is_covered_by_commands:
   a [#] comment starts only at a token boundary (an
   embedded [#] ending a bare token before a separator is
   rejected, never dropped with the rest of the line),
   block comments [<# .. #>] at a boundary are skipped,
   [#requires] directives reject (they execute first),
   [;]/newline empty statements are allowed, but a chain
   operator with no command before or after it rejects.
   An unterminated quote, a unicode alias or a segment
   that does not lower rejects the whole script (opaque,
   never a guessed command list). *)
let parse_powershell_script_into_plain_commands_direct script =
  if has_powershell_unicode_alias script then None
  else
    let n = String.length script in
    let segments = ref [] in
    let current = Buffer.create 64 in
    let failed = ref false in
    (* a chain operator (&&/||/|) still needs its command *)
    let needs_command = ref false in
    let have_segment = ref false in
    let flush ~chain ~semicolon =
      let segment = Buffer.contents current in
      Buffer.clear current;
      if String.trim segment = "" then begin
        if chain && (not !have_segment || !needs_command) then
          failed := true;
        if semicolon && !needs_command then failed := true;
        if chain then needs_command := true
      end
      else begin
        segments := segment :: !segments;
        have_segment := true;
        needs_command := chain
      end
    in
    let at_boundary i =
      i = 0
      || (let previous = script.[i - 1] in
          previous = ' ' || previous = '\t' || previous = '\r'
          || previous = '\n' || previous = ';')
    in
    let rec go i =
      if i >= n then ()
      else
        match script.[i] with
        | '\'' ->
            let rec scan j =
              if j >= n then None
              else if script.[j] = '\'' then
                if j + 1 < n && script.[j + 1] = '\'' then scan (j + 2)
                else Some (j + 1)
              else scan (j + 1)
            in
            (match scan (i + 1) with
             | None -> failed := true
             | Some next ->
                 Buffer.add_substring current script i (next - i);
                 go next)
        | '"' ->
            let rec scan j =
              if j >= n then None
              else if script.[j] = '`' then scan (j + 2)
              else if script.[j] = '"' then Some (j + 1)
              else scan (j + 1)
            in
            (match scan (i + 1) with
             | None -> failed := true
             | Some next ->
                 Buffer.add_substring current script i (next - i);
                 go next)
        | '<' when i + 1 < n && script.[i + 1] = '#' && at_boundary i ->
            let rec find_close j =
              if j + 1 >= n then None
              else if script.[j] = '#' && script.[j + 1] = '>' then
                Some (j + 2)
              else find_close (j + 1)
            in
            (match find_close (i + 2) with
             | None -> failed := true
             | Some next ->
                 Buffer.add_char current ' ';
                 go next)
        | '#' when at_boundary i ->
            (* line comment; #requires executes before the body *)
            let rest =
              String.lowercase_ascii
                (String.sub script i (min 9 (n - i)))
            in
            if rest = "#requires" then failed := true
            else begin
              Buffer.add_char current ' ';
              let rec skip j =
                if j >= n || script.[j] = '\n' then j else skip (j + 1)
              in
              go (skip i)
            end
        | '#' ->
            (* embedded in a bare token: kept inside the word,
               but a [#] ending the token right before a
               separator or end of script is the tree-sitter
               recovery upstream rejects *)
            if
              i + 1 >= n
              || List.mem script.[i + 1] [ ';'; '|'; '&'; '\n'; '\r' ]
            then failed := true
            else begin
              Buffer.add_char current '#';
              go (i + 1)
            end
        | '&' when i + 1 < n && script.[i + 1] = '&' ->
            flush ~chain:true ~semicolon:false;
            go (i + 2)
        | '|' ->
            let width =
              if i + 1 < n && script.[i + 1] = '|' then 2 else 1
            in
            flush ~chain:true ~semicolon:false;
            go (i + width)
        | ';' ->
            flush ~chain:false ~semicolon:true;
            go (i + 1)
        | '\n' ->
            flush ~chain:false ~semicolon:false;
            go (i + 1)
        | c ->
            Buffer.add_char current c;
            go (i + 1)
    in
    go 0;
    flush ~chain:false ~semicolon:false;
    if !failed || !needs_command || !segments = [] then None
    else
      let rec lower_all acc = function
        | [] -> Some (List.rev acc)
        | segment :: rest -> (
            match lower_command_text segment with
            | Error _ -> None
            | Ok words ->
                if
                  words = []
                  || List.exists (fun w -> w = "") words
                  || (match words with
                      | first :: _ ->
                          String.lowercase_ascii first = "using"
                      | [] -> false)
                then None
                else lower_all (words :: acc) rest)
      in
      lower_all [] (List.rev !segments)

let parse_powershell_command_into_plain_commands_direct command =
  match extract_powershell_command command with
  | None -> None
  | Some (_, script) ->
      parse_powershell_script_into_plain_commands_direct script

let prefix_powershell_script_with_utf8 command =
  match extract_powershell_command command with
  | None -> command
  | Some (_, script) ->
      let trimmed = String.trim script in
      (* upstream trims only the start for the prefix check *)
      let starts =
        let t =
          let rec drop i =
            if i < String.length script
               && char_is_whitespace (Char.code script.[i])
            then drop (i + 1)
            else i
          in
          String.sub script (drop 0) (String.length script - drop 0)
        in
        String.length t >= String.length powershell_utf8_output_prefix
        && String.sub t 0 (String.length powershell_utf8_output_prefix)
           = powershell_utf8_output_prefix
      in
      let _ = trimmed in
      let script =
        if starts then script else powershell_utf8_output_prefix ^ script
      in
      let rec replace_last = function
        | [] -> [ script ]
        | [ _ ] -> [ script ]
        | x :: rest -> x :: replace_last rest
      in
      replace_last command

(* ---- dangerous-command wiring (is_dangerous_command.rs) ---- *)

type dangerous_platform = Platform_posix | Platform_windows
type dangerous_match = Match_forced_rm | Match_other

let max_dangerous_command_wrapper_depth = 8
let host_dangerous_platform = Platform_posix (* Linux-first build *)

let executable_name_lookup_key raw platform =
  let basename separators =
    let rec find i =
      if i < 0 then 0
      else if List.mem raw.[i] separators then i + 1
      else find (i - 1)
    in
    let start = find (String.length raw - 1) in
    String.sub raw start (String.length raw - start)
  in
  match platform with
  | Platform_posix ->
      let name = basename [ '/' ] in
      if name = "" then None else Some name
  | Platform_windows ->
      let name = basename [ '/'; '\\' ] in
      if name = "" then None
      else
        let name =
          if
            String.length name >= 2 && name.[1] = ':'
            && ((name.[0] >= 'a' && name.[0] <= 'z')
               || (name.[0] >= 'A' && name.[0] <= 'Z'))
          then String.sub name 2 (String.length name - 2)
          else name
        in
        let name = String.lowercase_ascii name in
        let rec strip = function
          | [] -> if name = "" then None else Some name
          | suffix :: rest ->
              let ln = String.length name and ls = String.length suffix in
              if ln > ls && String.sub name (ln - ls) ls = suffix then
                Some (String.sub name 0 (ln - ls))
              else strip rest
        in
        strip [ ".exe"; ".cmd"; ".bat"; ".com" ]

let rm_args_include_force_option args =
  let rec take = function
    | [] -> []
    | "--" :: _ -> []
    | arg :: rest -> arg :: take rest
  in
  List.exists
    (fun arg ->
      arg = "--force"
      ||
      (String.length arg > 1 && arg.[0] = '-'
       && not (String.length arg > 2 && arg.[1] = '-')
       && contains_char arg [ 'f' ]))
    (take args)

(* Rule predicates owned by the sandbox line / windows module,
   injected here so the wiring order is transcribed once:
   [windows_dangerous] is is_dangerous_command_windows. *)
type dangerous_rule_host = {
  windows_dangerous : string list -> bool;
  powershell_words_dangerous : string list -> bool;
  powershell_literal_words_dangerous : string list -> bool;
}

let default_dangerous_rule_host =
  { windows_dangerous =
      Codex_windows_dangerous_commands.is_dangerous_command_windows;
    powershell_words_dangerous =
      Codex_windows_dangerous_commands.is_dangerous_powershell_words;
    powershell_literal_words_dangerous =
      Codex_windows_dangerous_commands
      .is_dangerous_powershell_literal_words }

let rec dangerous_command_match_with_depth ~parse_bash ~host ~platform
    ~wrapper_depth command =
  if wrapper_depth > max_dangerous_command_wrapper_depth then
    Some Match_other (* deeply nested wrappers fail closed *)
  else
    match
      dangerous_command_match_for_exec ~parse_bash ~host ~platform
        ~wrapper_depth command
    with
    | Some _ as matched -> matched
    | None -> (
        (* literal commands nested in control flow/substitutions;
           with no host CST the direct text scan supplies them
           under the same acceptance rules, so a forced rm
           nested in a pipeline/if/for/substitution is still
           caught instead of silently passing *)
        let literal_commands =
          match parse_shell_lc_literal_commands parse_bash command with
          | Some _ as found -> found
          | None -> (
              match extract_bash_command command with
              | None -> None
              | Some (_, script) ->
                  Codex_shell_literal_command_scan
                  .literal_commands_of_script script)
        in
        let literal_match =
          match literal_commands with
          | None -> None
          | Some commands ->
              List.find_map
                (fun inner ->
                  dangerous_command_match_with_depth ~parse_bash ~host
                    ~platform ~wrapper_depth:(wrapper_depth + 1) inner)
                commands
        in
        match literal_match with
        | Some _ as matched -> matched
        | None ->
            if platform = Platform_windows && host.windows_dangerous command
            then Some Match_other
            else None)

and dangerous_command_match_for_exec ~parse_bash ~host ~platform
    ~wrapper_depth command =
  let cmd0 =
    match command with
    | [] -> None
    | first :: _ -> executable_name_lookup_key first platform
  in
  match (cmd0, command) with
  | Some "rm", _ :: args when rm_args_include_force_option args ->
      Some Match_forced_rm
  | Some "sudo", _ :: rest ->
      dangerous_command_match_with_depth ~parse_bash ~host ~platform
        ~wrapper_depth:(wrapper_depth + 1) rest
  | Some "env", _ ->
      dangerous_command_match_for_env ~parse_bash ~host ~platform
        ~wrapper_depth command
  | Some "trap", _ ->
      dangerous_command_match_for_trap ~parse_bash ~host ~platform
        ~wrapper_depth command
  | _ -> None

and dangerous_command_match_for_env ~parse_bash ~host ~platform ~wrapper_depth
    command =
  let rec skip = function
    | "--" :: rest -> rest
    | arg :: rest
      when arg = "-i" || arg = "--ignore-environment"
           ||
           (match String.index_opt arg '=' with
            | Some i -> i > 0 && arg.[0] <> '-'
            | None -> false) ->
        skip rest
    | rest -> rest
  in
  match command with
  | _ :: args ->
      dangerous_command_match_with_depth ~parse_bash ~host ~platform
        ~wrapper_depth:(wrapper_depth + 1) (skip args)
  | [] -> None

and dangerous_command_match_for_trap ~parse_bash ~host ~platform
    ~wrapper_depth command =
  let action =
    match command with
    | _ :: "--" :: action :: _ -> Some action
    | _ :: action :: _ -> Some action
    | _ -> None
  in
  match action with
  | Some action when action = "" || action.[0] <> '-' ->
      dangerous_command_match_with_depth ~parse_bash ~host ~platform
        ~wrapper_depth:(wrapper_depth + 1)
        [ "sh"; "-c"; action ]
  | _ -> None

let dangerous_command_match ~parse_bash ~host command =
  dangerous_command_match_with_depth ~parse_bash ~host
    ~platform:host_dangerous_platform ~wrapper_depth:0 command

let dangerous_command_match_for_platform ~parse_bash ~host ~platform command =
  dangerous_command_match_with_depth ~parse_bash ~host ~platform
    ~wrapper_depth:0 command

(* Production entry with no host parser: direct argv rules
   plus the direct literal-command scan for shell scripts. *)
let dangerous_command_match_direct ~host command =
  dangerous_command_match ~parse_bash:(fun _ -> None) ~host command

let dangerous_command_match_for_platform_direct ~host ~platform command =
  dangerous_command_match_for_platform ~parse_bash:(fun _ -> None) ~host
    ~platform command

let dangerous_powershell_words_match ~host ~platform command =
  if platform = Platform_windows && host.powershell_words_dangerous command
  then Some Match_other
  else None

let dangerous_powershell_literal_words_match ~host command =
  if host.powershell_literal_words_dangerous command then Some Match_other
  else None

(* ---- windows wiring (windows_dangerous_commands.rs) ---- *)

let executable_basename exe =
  let rec find i =
    if i < 0 then 0
    else if exe.[i] = '/' || exe.[i] = '\\' then i + 1
    else find (i - 1)
  in
  let start = find (String.length exe - 1) in
  let name = String.sub exe start (String.length exe - start) in
  if name = "" then None
  else
    let name =
      if
        String.length name >= 2 && name.[1] = ':'
        && ((name.[0] >= 'a' && name.[0] <= 'z')
           || (name.[0] >= 'A' && name.[0] <= 'Z'))
      then String.sub name 2 (String.length name - 2)
      else name
    in
    if name = "" then None else Some (String.lowercase_ascii name)

let is_powershell_executable exe =
  match executable_basename exe with
  | Some ("powershell" | "powershell.exe" | "pwsh" | "pwsh.exe") -> true
  | _ -> false

let is_browser_executable name =
  List.mem name
    [ "chrome"; "chrome.exe"; "msedge"; "msedge.exe"; "firefox";
      "firefox.exe"; "iexplore"; "iexplore.exe" ]

(* powershell_commands_are_independent: any pipe anywhere (even
   quoted) or alias/item rebinding or ShellExecute markers in
   argument words keeps classification on the opaque path *)
let powershell_commands_are_independent script commands =
  (not (contains_char script [ '|' ]))
  && List.for_all
       (fun words ->
         (match words with
          | first :: _ -> (
              match executable_basename first with
              | Some
                  ("set-alias" | "sal" | "new-alias" | "nal" | "set-item"
                  | "si" | "new-item" | "ni") ->
                  false
              | _ -> true)
          | [] -> true)
         &&
         match words with
         | _ :: args ->
             not
               (List.exists
                  (fun word ->
                    let word = String.lowercase_ascii word in
                    List.exists
                      (fun marker ->
                        let rec find i =
                          i + String.length marker <= String.length word
                          && (String.sub word i (String.length marker) = marker
                             || find (i + 1))
                        in
                        find 0)
                      [ "start-process"; "invoke-item"; "shellexecute";
                        "shell.application" ])
                  args)
         | [] -> true)
       commands

type powershell_command_kind = Ps_opaque | Ps_independent_literal

(* literal words from a shell/terminal wrapper stay opaque *)
let powershell_literal_kind words =
  match words with
  | first :: _
    when is_powershell_executable first
         ||
         (match executable_basename first with
          | Some ("cmd" | "cmd.exe" | "wt" | "wt.exe") -> true
          | _ -> false) ->
      Ps_opaque
  | _ -> Ps_independent_literal

(* parse_powershell_invocation: -command/-c/-command: forms must
   be last with exactly one script; known switch flags and any
   other dash flag are skipped; first non-flag starts opaque
   tokens. shlex splitting is host injection. *)
type parsed_powershell_invocation = {
  ps_tokens : string list;
  ps_script : string option;
}

let parse_powershell_invocation ~shlex_split args =
  let starts_with_ci prefix s =
    String.length s >= String.length prefix
    && String.lowercase_ascii (String.sub s 0 (String.length prefix)) = prefix
  in
  let rec go index = function
    | [] -> None
    | arg :: rest ->
        let lower = String.lowercase_ascii arg in
        if lower = "-command" || lower = "/command" || lower = "-c" then
          match rest with
          | [ script ] -> (
              match shlex_split script with
              | None -> None
              | Some tokens -> Some { ps_tokens = tokens; ps_script = Some script })
          | _ -> None
        else if starts_with_ci "-command:" lower || starts_with_ci "/command:" lower
        then
          if rest <> [] then None
          else
            match String.index_opt arg ':' with
            | None -> None
            | Some i ->
                let script =
                  String.sub arg (i + 1) (String.length arg - i - 1)
                in
                (match shlex_split script with
                 | None -> None
                 | Some tokens ->
                     Some { ps_tokens = tokens; ps_script = Some script })
        else if
          List.mem lower
            [ "-nologo"; "-noprofile"; "-noninteractive"; "-mta"; "-sta" ]
          || (String.length lower > 0 && lower.[0] = '-')
        then go (index + 1) rest
        else Some { ps_tokens = arg :: rest; ps_script = None }
  in
  if args = [] then None else go 0 args

(* is_dangerous_powershell wiring: structured literal lowering +
   independence wins; otherwise opaque token classification *)
let is_dangerous_powershell_wiring ~parse_powershell ~shlex_split
    ~literal_words_dangerous ~words_dangerous command =
  match command with
  | [] -> false
  | exe :: rest ->
      if not (is_powershell_executable exe) then false
      else
        match parse_powershell_invocation ~shlex_split rest with
        | None -> false
        | Some parsed -> (
            match parsed.ps_script with
            | Some script -> (
                match try_parse_powershell_commands parse_powershell script with
                | Some commands
                  when powershell_commands_are_independent script commands ->
                    List.exists literal_words_dangerous commands
                | _ -> words_dangerous parsed.ps_tokens)
            | None -> words_dangerous parsed.ps_tokens)

(* is_dangerous_command_windows order: powershell, cmd, GUI launch *)
let is_dangerous_command_windows_wiring ~powershell ~cmd ~direct_gui_launch
    command =
  powershell command || cmd command || direct_gui_launch command

(* ---- other tree consumers (wiring contracts) ---- *)

(* parse_command.rs parse_shell_script: word-only lowering first
   (non-empty), formatting helpers dropped, cd segments tracked;
   anything else falls back to non-tree summarisation. PowerShell
   is stripped separately, never bash-parsed. *)
let parse_command_uses_word_only tree script =
  match try_parse_word_only_commands_sequence tree script with
  | Some commands when commands <> [] -> Some commands
  | _ -> None

(* shell_snapshot_literals.rs node kinds the literal-word walk
   distinguishes; snapshot capture reads array values via the
   "value" field and rejects has_error trees. Deferred quoting
   modes: bash/sh -> Posix+LegacyBash, zsh -> Posix+ZshRcQuotes;
   backtick bodies are unescaped one layer and reparsed. *)
let snapshot_literal_node_kinds =
  [ "command"; "command_substitution"; "process_substitution"; "expansion";
    "concatenation"; "string"; "heredoc_body"; "heredoc_start";
    "heredoc_content"; "declaration_command"; "variable_assignment";
    "variable_name"; "ansi_c_string"; "raw_string"; "string_content";
    "command_name"; "word"; "array" ]

type snapshot_quoting = Quoting_posix | Quoting_legacy_bash | Quoting_zsh_rc

let snapshot_deferred_modes = function
  | Codex_shell_spawn_environment.Shell_bash | Codex_shell_spawn_environment.Shell_sh ->
      [ Quoting_posix; Quoting_legacy_bash ]
  | _ -> [ Quoting_posix; Quoting_zsh_rc ]

(* command_canonicalization / exec_policy / script_attribution all
   consume parse_shell_lc_plain_commands: only word-only sequences
   canonicalise; everything else stays an opaque shell invocation *)
let canonical_plain_commands = parse_shell_lc_plain_commands
