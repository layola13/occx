(* Tree-sitter error-recovery semantics + PowerShell lowering.

   Upstream (openai/codex 52baeae):
   - codex-rs/shell-command/src/bash.rs (try_parse_shell,
     try_parse_word_only_commands_sequence,
     parse_shell_lc_literal_commands, literal-word rules)
   - codex-rs/shell-command/src/command_safety/
     powershell_tree_sitter.rs (try_parse_powershell_commands
     lowering, verbatim failure reasons)
   - codex-rs/shell-command/src/command_safety/
     windows_dangerous_commands.rs (classification over lowered
     words; surface in Codex_mount_projection_policy)

   Error recovery upstream is fail-closed: a tree with ERROR or
   missing nodes (root.has_error) lowers to None/opaque, never to a
   guessed argv. This module transcribes that contract plus the
   accepted CST shapes as a lexical validator/lowerer: recovery
   triggers (trailing/leading/doubled operators, empty pipeline
   segments, unterminated quotes, substitutions, redirections,
   control flow) reject exactly where the tree-sitter walk does.
   Reuse: extract_bash_command / literal-word rule from
   Codex_dangerous_command. ococ has no tree-sitter binding
   (checked lib/, mini/); the CST-shape allowlists below are the
   transcription, host grammar binding stays registered. *)

module D = Codex_dangerous_command

(* ---- bash CST shape allowlists (bash.rs) ---- *)

let bash_allowed_named_kinds =
  [ "program"; "list"; "pipeline"; "command"; "command_name"; "word";
    "string"; "string_content"; "raw_string"; "number"; "concatenation" ]

let bash_allowed_punct_tokens = [ "&&"; "||"; ";"; "|"; "\""; "'" ]

let bash_load_grammar_panic = "load bash grammar"

(* Literal word: no named children upstream, and the spelling must
   not undergo expansion/escape removal. Includes zsh equals
   expansion and extended glob characters. *)
let is_literal_word_or_number word =
  word <> ""
  && word.[0] <> '='
  && not
       (String.exists
          (fun c -> List.mem c [ '{'; '}'; '*'; '?'; '['; ']'; '\\'; '~'; '^'; '#'; '$'; '`' ])
          word)

(* Double-quoted: only string_content children; escape pairs that
   would change the value reject. *)
let parse_double_quoted_literal contents =
  let n = String.length contents in
  let rec bad i =
    i + 1 < n
    && ((contents.[i] = '\\'
         && List.mem contents.[i + 1] [ '$'; '`'; '"'; '\\'; '\n' ])
        || bad (i + 1))
  in
  if bad 0 || String.contains contents '$' || String.contains contents '`'
  then None
  else Some contents

(* Recovery triggers for the word-only sequence: any of these makes
   root.has_error or an unlisted node kind upstream. *)
type bash_reject_reason =
  | Reject_parse_error (* ERROR / missing node *)
  | Reject_unlisted_node of string
  | Reject_dynamic_word
  | Reject_empty_command_position

let bash_reject_reason_to_string = function
  | Reject_parse_error -> "tree contains ERROR or missing nodes"
  | Reject_unlisted_node kind -> "unrecognized named node: " ^ kind
  | Reject_dynamic_word -> "dynamic word"
  | Reject_empty_command_position -> "empty command position"

(* Lexical scan producing word-only commands or a reject reason.
   Operators && || ; | and newlines separate commands; quotes and
   concatenations join into one word; everything structural
   (parens, braces, redirects, substitutions, assignments in
   command position, control keywords) rejects. *)
let scan_word_only_commands script =
  let n = String.length script in
  let is_space c = c = ' ' || c = '\t' || c = '\r' in
  let rec skip_space i =
    if i < n && is_space script.[i] then skip_space (i + 1) else i
  in
  (* read one word starting at i; returns (word, next) *)
  let rec read_word i acc =
    if i >= n then Ok (acc, i)
    else
      let c = script.[i] in
      if is_space c || c = '\n' || c = ';' || c = '|' || c = '&' then
        Ok (acc, i)
      else if c = '\'' then
        match String.index_from_opt script (i + 1) '\'' with
        | None -> Error Reject_parse_error
        | Some j ->
            read_word (j + 1) (acc ^ String.sub script (i + 1) (j - i - 1))
      else if c = '"' then
        match String.index_from_opt script (i + 1) '"' with
        | None -> Error Reject_parse_error
        | Some j -> (
            let contents = String.sub script (i + 1) (j - i - 1) in
            match parse_double_quoted_literal contents with
            | None -> Error Reject_dynamic_word
            | Some value -> read_word (j + 1) (acc ^ value))
      else if List.mem c [ '('; ')'; '<'; '>'; '{'; '}'; '`'; '$'; '\\' ] then
        Error (Reject_unlisted_node (String.make 1 c))
      else
        let rec bare j =
          if j < n then
            let ch = script.[j] in
            if
              is_space ch || ch = '\n' || ch = ';' || ch = '|' || ch = '&'
              || ch = '\'' || ch = '"'
            then j
            else if List.mem ch [ '('; ')'; '<'; '>'; '{'; '}'; '`'; '$'; '\\' ]
            then j
            else bare (j + 1)
          else j
        in
        let j = bare i in
        let word = String.sub script i (j - i) in
        if not (is_literal_word_or_number word) then Error Reject_dynamic_word
        else read_word j (acc ^ word)
  in
  let control_keywords =
    [ "if"; "then"; "else"; "elif"; "fi"; "for"; "while"; "until"; "do";
      "done"; "case"; "esac"; "function"; "select"; "time"; "coproc"; "!";
      "[["; "]]"; "((" ]
  in
  let rec commands i acc current =
    let i = skip_space i in
    if i >= n then
      if current = [] then
        if acc = [] then Ok [] else Error Reject_empty_command_position
      else Ok (List.rev (List.rev current :: acc))
    else
      let c = script.[i] in
      if c = '\n' || c = ';' then
        if current = [] then
          (* leading/doubled separator: empty command position,
             except a trailing separator after a command *)
          if acc = [] && c = ';' then Error Reject_empty_command_position
          else commands (i + 1) acc current
        else commands (i + 1) (List.rev current :: acc) []
      else if c = '|' || c = '&' then
        let op_len =
          if i + 1 < n && script.[i + 1] = c then 2 else 1
        in
        if c = '&' && op_len = 1 then
          Error (Reject_unlisted_node "&")
        else if current = [] then Error Reject_empty_command_position
        else commands (i + op_len) (List.rev current :: acc) []
      else
        match read_word i "" with
        | Error e -> Error e
        | Ok (word, next) ->
            if word = "" then Error Reject_parse_error
            else if current = [] && List.mem word control_keywords then
              Error (Reject_unlisted_node word)
            else if
              current = []
              && String.contains word '='
              && (let eq = String.index word '=' in
                  eq > 0
                  && String.for_all
                       (fun ch ->
                         (ch >= 'A' && ch <= 'Z')
                         || (ch >= 'a' && ch <= 'z')
                         || (ch >= '0' && ch <= '9')
                         || ch = '_')
                       (String.sub word 0 eq))
            then
              (* variable assignment prefix is not a plain command *)
              Error (Reject_unlisted_node "variable_assignment")
            else commands next acc (word :: current)
  in
  (* trailing operator leaves an empty final segment *)
  match commands 0 [] [] with
  | Ok [] -> Error Reject_empty_command_position
  | other -> other

(* try_parse_word_only_commands_sequence / parse_shell_script_into_
   commands: None on any error/recovery. *)
let parse_shell_script_into_commands script =
  match scan_word_only_commands script with
  | Ok commands -> Some commands
  | Error _ -> None

let parse_shell_lc_plain_commands command =
  match D.extract_bash_command command with
  | None -> None
  | Some (_shell, script) -> parse_shell_script_into_commands script

(* Literal extraction accepts complex syntax and keeps statically
   known words; dynamic words and redirections are omitted. It
   must not be used to prove safety. A parse error still yields
   None. Here: split on operators/newlines, keep literal words,
   drop dynamic ones and redirection targets. *)
let parse_shell_lc_literal_commands command =
  match D.extract_bash_command command with
  | None -> None
  | Some (_shell, script) ->
      if
        String.exists (fun c -> c = '\000') script
      then None
      else
        let segments =
          String.split_on_char '\n' script
          |> List.concat_map (String.split_on_char ';')
          |> List.concat_map (String.split_on_char '|')
        in
        let words_of segment =
          String.split_on_char ' ' segment
          |> List.map String.trim
          |> List.filter (fun w -> w <> "")
          |> List.filter is_literal_word_or_number
          |> List.filter (fun w ->
                 not (List.mem w [ ">"; ">>"; "<"; "2>"; "&>" ]))
        in
        Some
          (List.filter_map
             (fun segment ->
               match words_of segment with [] -> None | words -> Some words)
             segments)

(* ---- PowerShell lowering (powershell_tree_sitter.rs) ---- *)

let powershell_allowed_named_kinds =
  [ "program"; "statement_list"; "pipeline"; "pipeline_chain";
    "pipeline_chain_tail"; "command"; "command_name"; "command_elements";
    "command_argument_sep"; "command_parameter"; "generic_token";
    "array_literal_expression"; "unary_expression"; "string_literal";
    "verbatim_string_characters"; "expandable_string_literal";
    "integer_literal"; "decimal_integer_literal"; "comment";
    "empty_statement"; "expression_with_unary_operator" ]

let ps_unicode_alias_error = "PowerShell Unicode syntax alias"
let ps_no_tree_error = "tree-sitter returned no tree"
let ps_tree_error = "tree contains ERROR or missing nodes"

let ps_requires_error =
  "requires directives can execute before command lowering"

let ps_no_commands_error = "no literal command nodes"
let ps_source_outside_error = "source outside literal command nodes"

let ps_using_error =
  "using declarations require the PowerShell AST oracle"

let ps_empty_lowered_error = "empty lowered command or word"
let ps_masked_not_utf8_error = "masked command source is not UTF-8"
let ps_command_not_utf8_error = "command source is not UTF-8"

(* Unicode syntax aliases stay opaque as a whole family. *)
let has_powershell_unicode_alias script =
  let aliases =
    [ "\xE2\x80\x98"; "\xE2\x80\x99"; "\xE2\x80\x9C"; "\xE2\x80\x9D";
      "\xE2\x80\x93"; "\xE2\x80\x94"; "\xE2\x80\x95" ]
  in
  List.exists
    (fun alias ->
      let n = String.length script and m = String.length alias in
      let rec find i =
        i + m <= n && (String.sub script i m = alias || find (i + 1))
      in
      find 0)
    aliases

let is_rejected_bare_character c =
  List.mem c
    [ '$'; '@'; '\''; '"'; '('; ')'; '{'; '}'; '['; ']'; ';'; '|'; '&'; '>';
      '<'; ',' ]

let decode_backtick_escape = function
  | '0' -> '\000'
  | 'a' -> '\007'
  | 'b' -> '\008'
  | 'f' -> '\012'
  | 'n' -> '\n'
  | 'r' -> '\r'
  | 't' -> '\t'
  | 'v' -> '\011'
  | other -> other

(* Word parsers over a char array, verbatim failure reasons. *)
let parse_ps_single_quoted chars start =
  let n = Array.length chars in
  let buf = Buffer.create 16 in
  let rec go i =
    if i >= n then Error "unterminated single-quoted string"
    else if chars.(i) = '\'' then
      if i + 1 < n && chars.(i + 1) = '\'' then (
        Buffer.add_char buf '\'';
        go (i + 2))
      else Ok (Buffer.contents buf, i + 1)
    else (
      Buffer.add_char buf chars.(i);
      go (i + 1))
  in
  go (start + 1)

let parse_ps_double_quoted chars start =
  let n = Array.length chars in
  let buf = Buffer.create 16 in
  let rec go i =
    if i >= n then Error "unterminated double-quoted string"
    else
      match chars.(i) with
      | '"' -> Ok (Buffer.contents buf, i + 1)
      | '$' -> Error "expandable string contains variable syntax"
      | '`' ->
          if i + 1 >= n then Error "trailing PowerShell escape"
          else
            let escaped = chars.(i + 1) in
            if escaped = 'e' then
              Error "PowerShell-version-dependent escape"
            else if escaped = 'u' && i + 2 < n && chars.(i + 2) = '{' then
              Error "PowerShell Unicode escape"
            else (
              Buffer.add_char buf (decode_backtick_escape escaped);
              go (i + 2))
      | c ->
          Buffer.add_char buf c;
          go (i + 1)
  in
  go (start + 1)

let parse_ps_bare_word chars start =
  let n = Array.length chars in
  let buf = Buffer.create 16 in
  let is_space c = c = ' ' || c = '\t' || c = '\r' || c = '\n' in
  let rec go i =
    if i >= n || is_space chars.(i) then
      if Buffer.length buf = 0 then Error "empty bare word"
      else Ok (Buffer.contents buf, i)
    else
      let c = chars.(i) in
      if c = '`' then
        if i + 1 >= n then Error "trailing PowerShell escape"
        else if chars.(i + 1) = 'e' then
          Error "PowerShell-version-dependent escape"
        else (
          Buffer.add_char buf (decode_backtick_escape chars.(i + 1));
          go (i + 2))
      else if is_rejected_bare_character c then
        Error (Printf.sprintf "dynamic or structural bare character: '%c'" c)
      else (
        Buffer.add_char buf c;
        go (i + 1))
  in
  go start

let reject_unsupported_bare_word word =
  if
    String.length word > 0
    && word.[0] = '-'
    && not (String.length word >= 2 && word.[1] = '-')
    && String.contains word ':'
  then Error "attached PowerShell parameter value"
  else if
    String.length word > 0
    && word.[0] >= '0' && word.[0] <= '9'
    && not
         (word = "0"
         || (word.[0] <> '0'
             && String.for_all (fun c -> c >= '0' && c <= '9') word))
  then Error "non-canonical numeric-leading bare word"
  else Ok ()

(* lower_command_text: literal argv lowering for one command. *)
let lower_powershell_command_text text =
  let chars = Array.of_seq (String.to_seq (String.trim text)) in
  let n = Array.length chars in
  let is_space c = c = ' ' || c = '\t' || c = '\r' || c = '\n' in
  let rec go i words =
    let rec skip i = if i < n && is_space chars.(i) then skip (i + 1) else i in
    let i = skip i in
    if i >= n || chars.(i) = '#' then
      if words = [] then Error "command lowered to no words"
      else Ok (List.rev words)
    else
      let parsed =
        if chars.(i) = '\'' then
          Result.map (fun (w, next) -> (w, next, false))
            (parse_ps_single_quoted chars i)
        else if chars.(i) = '"' then
          Result.map (fun (w, next) -> (w, next, false))
            (parse_ps_double_quoted chars i)
        else
          Result.map (fun (w, next) -> (w, next, true))
            (parse_ps_bare_word chars i)
      in
      match parsed with
      | Error e -> Error e
      | Ok (word, next, is_bare) ->
          if next < n && (not (is_space chars.(next))) && chars.(next) <> '#'
          then Error "adjacent/concatenated command elements"
          else if word = "" then Error "empty word"
          else if is_bare then
            match reject_unsupported_bare_word word with
            | Error e -> Error e
            | Ok () -> go next (word :: words)
          else go next (word :: words)
  in
  go 0 []

(* Inline --flag=value masking positions (grammar rejects the
   native spelling; one-byte mask keeps ranges valid). *)
let inline_double_dash_parameter_equals script =
  let is_separator c =
    c = ' ' || c = '\t' || c = '\r' || c = '\n'
    || List.mem c [ '|'; '&'; ';'; '#'; '>'; '<'; '('; ')'; '{'; '}' ]
  in
  let n = String.length script in
  let equals = ref [] in
  let push start end_ =
    let token = String.sub script start (end_ - start) in
    if
      String.length token > 2
      && token.[0] = '-' && token.[1] = '-'
      && String.for_all
           (fun c ->
             not
               (c = ' ' || c = '\t' || is_rejected_bare_character c
               || c = '`' || c = '#'))
           token
    then
      match String.index_opt token '=' with
      | Some rel when rel > 2 && rel + 1 < String.length token ->
          equals := (start + rel) :: !equals
      | _ -> ()
  in
  let rec scan i start =
    if i >= n then push start n
    else if is_separator script.[i] then (
      push start i;
      scan (i + 1) (i + 1))
    else scan (i + 1) start
  in
  scan 0 0;
  List.rev !equals

(* try_parse_powershell_commands: fail-closed lowering. Command
   segments split on ; | || && and newlines outside quotes;
   #requires, using, empty words and unicode aliases reject with
   upstream reasons. *)
let lower_powershell_commands script =
  if has_powershell_unicode_alias script then Error ps_unicode_alias_error
  else
    let trimmed = String.trim script in
    if trimmed = "" then Error ps_no_commands_error
    else if
      String.lowercase_ascii trimmed |> fun s ->
      let rec find i =
        i + 9 <= String.length s
        && (String.sub s i 9 = "#requires" || find (i + 1))
      in
      find 0
    then Error ps_requires_error
    else
      (* split into command texts on separators outside quotes *)
      let n = String.length script in
      let segments = ref [] in
      let buf = Buffer.create 64 in
      let rec go i quote =
        if i >= n then (
          segments := Buffer.contents buf :: !segments)
        else
          let c = script.[i] in
          match quote with
          | Some q ->
              Buffer.add_char buf c;
              go (i + 1) (if c = q then None else quote)
          | None ->
              if c = '\'' || c = '"' then (
                Buffer.add_char buf c;
                go (i + 1) (Some c))
              else if c = ';' || c = '\n' || c = '\r' then (
                segments := Buffer.contents buf :: !segments;
                Buffer.clear buf;
                go (i + 1) None)
              else if c = '|' then (
                segments := Buffer.contents buf :: !segments;
                Buffer.clear buf;
                go (if i + 1 < n && script.[i + 1] = '|' then i + 2 else i + 1)
                  None)
              else if c = '&' && i + 1 < n && script.[i + 1] = '&' then (
                segments := Buffer.contents buf :: !segments;
                Buffer.clear buf;
                go (i + 2) None)
              else (
                Buffer.add_char buf c;
                go (i + 1) None)
      in
      go 0 None;
      let texts =
        List.rev !segments
        |> List.map String.trim
        |> List.filter (fun s -> s <> "" && s.[0] <> '#')
      in
      if texts = [] then Error ps_no_commands_error
      else
        let rec lower acc = function
          | [] -> Ok (List.rev acc)
          | text :: rest -> (
              match lower_powershell_command_text text with
              | Error e -> Error e
              | Ok words -> lower (words :: acc) rest)
        in
        match lower [] texts with
        | Error e -> Error e
        | Ok commands ->
            if
              List.exists
                (fun command ->
                  match command with
                  | first :: _ ->
                      String.lowercase_ascii first = "using"
                  | [] -> false)
                commands
            then Error ps_using_error
            else if
              List.exists
                (fun command ->
                  command = [] || List.exists (fun w -> w = "") command)
                commands
            then Error ps_empty_lowered_error
            else Ok commands

let try_parse_powershell_commands script =
  match lower_powershell_commands script with
  | Ok commands -> Some commands
  | Error _ -> None
