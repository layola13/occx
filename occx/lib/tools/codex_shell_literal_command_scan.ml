(* Literal-command extraction directly over shell script text.
   Upstream: shell-command/src/bash.rs
   parse_shell_lc_literal_commands over a tree-sitter CST:
   every command node in a valid syntax tree contributes its
   statically known words (parse_literal_command_from_node);
   dynamic words and redirections are omitted, a command
   whose name is not literal contributes nothing, and a
   syntax error makes the whole extraction None.  No C
   grammar is bound in this partition (the CST producer is
   the registered tree-sitter residual), so the same
   acceptance rules are implemented over the script text:
   quotes/concatenations follow parse_literal_shell_word,
   expansions are dynamic (their nested scripts are still
   scanned for literal commands), control-flow keywords put
   the following words in command position, and the
   structural errors that make tree-sitter report has_error
   for the shapes below (unterminated quote/substitution,
   trailing &&/||/|, empty command positions, mismatched
   if/for/while/case keywords) reject the whole script.
   This is suitable for identifying dangerous literal
   commands; it must not be used to prove a command safe. *)

type word = {
  literal : string option;
  plain : string option; (* whole word is one plain chunk *)
  assignment : bool; (* NAME= prefix in a plain chunk *)
  subcommands : string list list;
}

type token =
  | Word of word
  | Operator of string
  | Redirect of string (* operator; target word follows unless attached *)
  | Redirect_attached
  | Heredoc of string * bool (* delimiter, quoted delimiter *)
  | Newline

let literal_chunk_ok chunk =
  chunk <> ""
  && chunk.[0] <> '='
  && not
       (String.exists
          (fun c ->
            List.mem c
              [ '{'; '}'; '*'; '?'; '['; ']'; '\\'; '~'; '^'; '#'; '$'; '`' ])
          chunk)

let is_name_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_name_char c = is_name_start c || (c >= '0' && c <= '9')

let assignment_prefix chunk =
  let n = String.length chunk in
  if n = 0 || not (is_name_start chunk.[0]) then false
  else
    let rec go i =
      if i >= n then false
      else if chunk.[i] = '=' then i > 0
      else if is_name_char chunk.[i] then go (i + 1)
      else false
    in
    go 1

(* Extract the inside of a parenthesized group starting just
   after the opening paren; quotes, escapes and nested parens
   are honored.  Returns (inner, index after closing paren). *)
let extract_balanced script start =
  let n = String.length script in
  let rec go i depth =
    if i >= n then None
    else
      match script.[i] with
      | '\\' -> go (i + 2) depth
      | '\'' -> (
          match String.index_from_opt script (i + 1) '\'' with
          | None -> None
          | Some closing -> go (closing + 1) depth)
      | '"' -> go_double (i + 1) depth
      | '`' -> go_backtick (i + 1) depth
      | '(' -> go (i + 1) (depth + 1)
      | ')' ->
          if depth = 1 then
            Some (String.sub script start (i - start), i + 1)
          else go (i + 1) (depth - 1)
      | _ -> go (i + 1) depth
  and go_double i depth =
    if i >= n then None
    else
      match script.[i] with
      | '\\' -> go_double (i + 2) depth
      | '"' -> go (i + 1) depth
      | '$' when i + 1 < n && script.[i + 1] = '(' -> go (i + 2) (depth + 1)
      | '`' -> go_backtick_in_double (i + 1) depth
      | _ -> go_double (i + 1) depth
  and go_backtick i depth =
    if i >= n then None
    else if script.[i] = '\\' then go_backtick (i + 2) depth
    else if script.[i] = '`' then go (i + 1) depth
    else go_backtick (i + 1) depth
  and go_backtick_in_double i depth =
    if i >= n then None
    else if script.[i] = '\\' then go_backtick_in_double (i + 2) depth
    else if script.[i] = '`' then go_double (i + 1) depth
    else go_backtick_in_double (i + 1) depth
  in
  go start 1

let extract_braced script start =
  (* start is just after ${ ; nested braces and quotes honored *)
  let n = String.length script in
  let rec go i depth =
    if i >= n then None
    else
      match script.[i] with
      | '\\' -> go (i + 2) depth
      | '\'' -> (
          match String.index_from_opt script (i + 1) '\'' with
          | None -> None
          | Some closing -> go (closing + 1) depth)
      | '"' -> go_double (i + 1) depth
      | '{' -> go (i + 1) (depth + 1)
      | '}' ->
          if depth = 1 then
            Some (String.sub script start (i - start), i + 1)
          else go (i + 1) (depth - 1)
      | _ -> go (i + 1) depth
  and go_double i depth =
    if i >= n then None
    else
      match script.[i] with
      | '\\' -> go_double (i + 2) depth
      | '"' -> go (i + 1) depth
      | _ -> go_double (i + 1) depth
  in
  go start 1

let rec literal_commands_of_script ?(depth = 0) script =
  if depth > 64 then None
  else
    let n = String.length script in
    let invalid = ref false in
    let commands = ref [] in
    let emit command = commands := !commands @ [ command ] in
    (* Scan a nested script (substitution body); a syntax
       error inside invalidates the whole extraction, as
       has_error does upstream. *)
    let scan_nested inner =
      match literal_commands_of_script ~depth:(depth + 1) inner with
      | None ->
          invalid := true;
          []
      | Some nested -> nested
    in
    (* Find $( / ` substitutions inside a text span (heredoc
       body, ${} default value) and scan them. *)
    let scan_expansions_in text =
      let m = String.length text in
      let found = ref [] in
      let rec go i =
        if i < m && not !invalid then
          if text.[i] = '$' && i + 1 < m && text.[i + 1] = '(' then
            if i + 2 < m && text.[i + 2] = '(' then go (i + 3)
            else
              match extract_balanced text (i + 2) with
              | None -> invalid := true
              | Some (inner, next) ->
                  found := !found @ scan_nested inner;
                  go next
          else if text.[i] = '`' then
            match String.index_from_opt text (i + 1) '`' with
            | None -> invalid := true
            | Some closing ->
                found :=
                  !found
                  @ scan_nested
                      (String.sub text (i + 1) (closing - i - 1));
                go (closing + 1)
          else go (i + 1)
      in
      go 0;
      !found
    in
    (* ---- word lexer ---- *)
    let lex_word start =
      let parts = ref 0 in
      let literal = Buffer.create 16 in
      let dynamic = ref false in
      let subcommands = ref [] in
      let plain = ref None in
      let assignment = ref false in
      let add_literal text = Buffer.add_string literal text in
      let rec go i =
        if i >= n then i
        else
          match script.[i] with
          | ' ' | '\t' | '\r' | '\n' | ';' | '&' | '|' | '(' | ')' -> i
          | '<' | '>' ->
              if i + 1 < n && script.[i + 1] = '(' then begin
                (* process substitution: dynamic word part *)
                incr parts;
                dynamic := true;
                match extract_balanced script (i + 2) with
                | None ->
                    invalid := true;
                    n
                | Some (inner, next) ->
                    subcommands := !subcommands @ scan_nested inner;
                    go next
              end
              else i
          | '\'' -> (
              incr parts;
              match String.index_from_opt script (i + 1) '\'' with
              | None ->
                  invalid := true;
                  n
              | Some closing ->
                  add_literal
                    (String.sub script (i + 1) (closing - i - 1));
                  go (closing + 1))
          | '"' -> (
              incr parts;
              let rec scan j =
                if j >= n then None
                else
                  match script.[j] with
                  | '"' -> Some j
                  | '\\'
                    when j + 1 < n
                         && List.mem script.[j + 1]
                              [ '$'; '`'; '"'; '\\'; '\n' ] ->
                      dynamic := true;
                      scan (j + 2)
                  | '$' when j + 1 < n && script.[j + 1] = '(' -> (
                      dynamic := true;
                      if j + 2 < n && script.[j + 2] = '(' then
                        match extract_balanced script (j + 2) with
                        | None -> None
                        | Some (_, next) -> scan next
                      else
                        match extract_balanced script (j + 2) with
                        | None -> None
                        | Some (inner, next) ->
                            subcommands :=
                              !subcommands @ scan_nested inner;
                            scan next)
                  | '$' when j + 1 < n && script.[j + 1] = '{' -> (
                      dynamic := true;
                      match extract_braced script (j + 2) with
                      | None -> None
                      | Some (inner, next) ->
                          subcommands :=
                            !subcommands @ scan_expansions_in inner;
                          scan next)
                  | '$' ->
                      dynamic := true;
                      scan (j + 1)
                  | '`' -> (
                      dynamic := true;
                      match String.index_from_opt script (j + 1) '`' with
                      | None -> None
                      | Some closing ->
                          subcommands :=
                            !subcommands
                            @ scan_nested
                                (String.sub script (j + 1)
                                   (closing - j - 1));
                          scan (closing + 1))
                  | c ->
                      if not !dynamic then Buffer.add_char literal c;
                      scan (j + 1)
              in
              match scan (i + 1) with
              | None ->
                  invalid := true;
                  n
              | Some closing -> go (closing + 1))
          | '$' when i + 1 < n && script.[i + 1] = '(' -> (
              incr parts;
              dynamic := true;
              if i + 2 < n && script.[i + 2] = '(' then
                match extract_balanced script (i + 2) with
                | None ->
                    invalid := true;
                    n
                | Some (_, next) -> go next
              else
                match extract_balanced script (i + 2) with
                | None ->
                    invalid := true;
                    n
                | Some (inner, next) ->
                    subcommands := !subcommands @ scan_nested inner;
                    go next)
          | '$' when i + 1 < n && script.[i + 1] = '{' -> (
              incr parts;
              dynamic := true;
              match extract_braced script (i + 2) with
              | None ->
                  invalid := true;
                  n
              | Some (inner, next) ->
                  subcommands :=
                    !subcommands @ scan_expansions_in inner;
                  go next)
          | '$' when i + 1 < n && script.[i + 1] = '\'' -> (
              (* $'...' ANSI-C quoting: escape removal, dynamic *)
              incr parts;
              dynamic := true;
              let rec scan j =
                if j >= n then None
                else if script.[j] = '\\' then scan (j + 2)
                else if script.[j] = '\'' then Some j
                else scan (j + 1)
              in
              match scan (i + 2) with
              | None ->
                  invalid := true;
                  n
              | Some closing -> go (closing + 1))
          | '$' when i + 1 < n && script.[i + 1] = '"' ->
              (* $"..." locale string: same rules as double quotes *)
              go (i + 1)
          | '`' -> (
              incr parts;
              dynamic := true;
              match String.index_from_opt script (i + 1) '`' with
              | None ->
                  invalid := true;
                  n
              | Some closing ->
                  subcommands :=
                    !subcommands
                    @ scan_nested
                        (String.sub script (i + 1) (closing - i - 1));
                  go (closing + 1))
          | _ ->
              (* plain chunk until a delimiter; backslash escapes
                 the next character (escape removal: dynamic) *)
              let rec run j =
                if j >= n then j
                else
                  match script.[j] with
                  | ' ' | '\t' | '\r' | '\n' | ';' | '&' | '|' | '('
                  | ')' | '<' | '>' | '\'' | '"' | '`' ->
                      j
                  | '$'
                    when j + 1 < n
                         && List.mem script.[j + 1] [ '('; '{'; '\''; '"' ] ->
                      j
                  | '\\' -> run (min n (j + 2))
                  | _ -> run (j + 1)
              in
              let stop = run i in
              let chunk = String.sub script i (stop - i) in
              incr parts;
              if !parts = 1 && stop >= n || !parts = 1 then
                plain := Some chunk;
              if assignment_prefix chunk then assignment := true;
              if literal_chunk_ok chunk then add_literal chunk
              else dynamic := true;
              go stop
      in
      let stop = go start in
      let literal_value =
        if !dynamic then None
        else if !parts > 1 && Buffer.length literal = 0 then None
        else Some (Buffer.contents literal)
      in
      ( {
          literal = literal_value;
          plain =
            (if !parts = 1 then !plain else None);
          assignment = !assignment;
          subcommands = !subcommands;
        },
        stop )
    in
    (* ---- tokenizer ---- *)
    let heredocs = ref [] in
    let rec lex i =
      if !invalid || i >= n then []
      else
        match script.[i] with
        | ' ' | '\t' | '\r' -> lex (i + 1)
        | '\\' when i + 1 < n && script.[i + 1] = '\n' -> lex (i + 2)
        | '#' ->
            (* comment to end of line *)
            let rec skip j =
              if j >= n || script.[j] = '\n' then j else skip (j + 1)
            in
            lex (skip i)
        | '\n' ->
            let rest = consume_heredocs (i + 1) in
            Newline :: rest
        | ';' ->
            if i + 2 < n && script.[i + 1] = ';' && script.[i + 2] = '&'
            then Operator ";;&" :: lex (i + 3)
            else if i + 1 < n && script.[i + 1] = ';' then
              Operator ";;" :: lex (i + 2)
            else if i + 1 < n && script.[i + 1] = '&' then
              Operator ";&" :: lex (i + 2)
            else Operator ";" :: lex (i + 1)
        | '&' ->
            if i + 1 < n && script.[i + 1] = '&' then
              Operator "&&" :: lex (i + 2)
            else if i + 1 < n && script.[i + 1] = '>' then
              if i + 2 < n && script.[i + 2] = '>' then
                Redirect "&>>" :: lex (i + 3)
              else Redirect "&>" :: lex (i + 2)
            else if i + 1 < n && script.[i + 1] = '|' then begin
              (* |& is lexed at the pipe; a bare &| is invalid *)
              invalid := true;
              []
            end
            else Operator "&" :: lex (i + 1)
        | '|' ->
            if i + 1 < n && script.[i + 1] = '|' then
              Operator "||" :: lex (i + 2)
            else if i + 1 < n && script.[i + 1] = '&' then
              Operator "|&" :: lex (i + 2)
            else Operator "|" :: lex (i + 1)
        | '(' -> Operator "(" :: lex (i + 1)
        | ')' -> Operator ")" :: lex (i + 1)
        | '<' | '>' -> lex_redirect i i
        | c when c >= '0' && c <= '9' ->
            (* fd redirect like 2> or 2>> *)
            let rec digits j =
              if j < n && script.[j] >= '0' && script.[j] <= '9' then
                digits (j + 1)
              else j
            in
            let stop = digits i in
            if stop < n && (script.[stop] = '<' || script.[stop] = '>')
            then lex_redirect i stop
            else lex_word_token i
        | _ -> lex_word_token i
    and lex_word_token i =
      let word, stop = lex_word i in
      if stop = i then begin
        invalid := true;
        []
      end
      else Word word :: lex stop
    and lex_redirect _start op_start =
      let i = op_start in
      let two = if i + 1 < n then String.sub script i 2 else "" in
      let three = if i + 2 < n then String.sub script i 3 else "" in
      if three = "<<<" then Redirect "<<<" :: lex (i + 3)
      else if two = "<<" then begin
        (* heredoc: optional -, then delimiter word *)
        let j = ref (i + 2) in
        if !j < n && script.[!j] = '-' then incr j;
        while !j < n && (script.[!j] = ' ' || script.[!j] = '\t') do
          incr j
        done;
        if !j >= n then begin
          invalid := true;
          []
        end
        else
          let word, stop = lex_word !j in
          match word.literal with
          | Some delimiter when delimiter <> "" ->
              heredocs := !heredocs @ [ (delimiter, word.plain = None) ];
              Heredoc (delimiter, word.plain = None) :: lex stop
          | _ ->
              invalid := true;
              []
      end
      else if two = ">>" || two = "<>" || two = ">|" then
        Redirect two :: lex (i + 2)
      else if two = ">&" || two = "<&" then begin
        (* attached fd target or - *)
        let j = i + 2 in
        if j < n && (script.[j] = '-' || (script.[j] >= '0' && script.[j] <= '9'))
        then
          let rec digits k =
            if k < n && script.[k] >= '0' && script.[k] <= '9' then
              digits (k + 1)
            else k
          in
          Redirect_attached :: lex (digits (j + 1))
        else Redirect two :: lex (i + 2)
      end
      else Redirect (String.make 1 script.[i]) :: lex (i + 1)
    and consume_heredocs i =
      match !heredocs with
      | [] -> lex i
      | pending ->
          heredocs := [];
          let rec consume pos = function
            | [] -> lex pos
            | (delimiter, quoted) :: rest ->
                let rec lines pos body_start =
                  if pos >= n then begin
                    invalid := true;
                    []
                  end
                  else
                    let line_end =
                      match String.index_from_opt script pos '\n' with
                      | Some e -> e
                      | None -> n
                    in
                    let line = String.sub script pos (line_end - pos) in
                    let trimmed =
                      let rec drop k =
                        if k < String.length line && line.[k] = '\t' then
                          drop (k + 1)
                        else k
                      in
                      String.sub line (drop 0)
                        (String.length line - drop 0)
                    in
                    if trimmed = delimiter then begin
                      if not quoted then
                        List.iter emit
                          (scan_expansions_in
                             (String.sub script body_start
                                (pos - body_start)));
                      consume (min n (line_end + 1)) rest
                    end
                    else lines (min n (line_end + 1)) body_start
                in
                lines pos pos
          in
          consume i pending
    in
    let tokens = lex 0 in
    if !invalid then None
    else begin
      (* ---- command-position parser ---- *)
      let at_command = ref true in
      let current = ref None in
      (* literal words of the command being built; None when
         the name was dynamic or no command has started *)
      let started = ref false in
      let pending_redirect = ref false in
      let last_was_separator = ref false in
      let condition_commands = ref 0 in
      (* commands seen since if/elif/while/until *)
      let stack = ref [] in
      (* structure frames: `If_cond `If_body `Loop_cond
         `Loop_body `For_header `Case_subject `Case_pattern
         `Case_body *)
      let mode = ref `Normal in
      let flush () =
        (match !current with
         | Some words when words <> [] -> emit words
         | _ -> ());
        current := None;
        started := false
      in
      let separator ~needs_command =
        flush ();
        if needs_command && !at_command && !last_was_separator then
          invalid := true;
        at_command := true;
        pending_redirect := false
      in
      let rec process = function
        | [] ->
            flush ();
            if !pending_redirect then invalid := true;
            if !stack <> [] then invalid := true
        | Newline :: rest ->
            (match !mode with
             | `For_header ->
                 (* newline ends the header; do must follow *)
                 mode := `For_expect_do
             | `Case_subject | `Case_pattern -> ()
             | _ ->
                 if !last_was_separator && not !at_command then ();
                 flush ();
                 at_command := true;
                 pending_redirect := false;
                 last_was_separator := false);
            process rest
        | Heredoc _ :: rest ->
            (* delimiter word already consumed by the lexer *)
            last_was_separator := false;
            process rest
        | Redirect _ :: rest ->
            pending_redirect := true;
            last_was_separator := false;
            process rest
        | Redirect_attached :: rest ->
            last_was_separator := false;
            process rest
        | Operator op :: rest -> process_operator op rest
        | Word word :: rest -> process_word word rest
      and process_operator op rest =
        (match (!mode, op) with
         | `Case_pattern, ")" ->
             mode := `Case_body;
             at_command := true
         | `Case_body, (";;" | ";&" | ";;&") ->
             flush ();
             mode := `Case_pattern;
             at_command := false
         | _, "(" ->
             if !started && !current <> None then begin
               (* function definition name() or array assignment:
                  the single word before ( is not a command *)
               match !current with
               | Some [ _ ] ->
                   current := None;
                   started := false
               | _ -> ()
             end;
             flush ();
             at_command := true;
             last_was_separator := false
         | _, ")" ->
             flush ();
             at_command := false;
             last_was_separator := false
         | _, ("&&" | "||" | "|" | "|&") ->
             if !at_command then invalid := true;
             separator ~needs_command:true;
             last_was_separator := true
         | _, ";" -> (
             match !mode with
             | `For_header -> mode := `For_expect_do
             | `Case_subject | `Case_pattern -> ()
             | _ ->
                 if !at_command && !last_was_separator then
                   invalid := true;
                 separator ~needs_command:false;
                 last_was_separator := true)
         | _, "&" ->
             separator ~needs_command:false;
             last_was_separator := false
         | _, (";;" | ";&" | ";;&") -> invalid := true
         | _ -> invalid := true);
        process rest
      and process_word word rest =
        List.iter emit word.subcommands;
        if !pending_redirect then begin
          pending_redirect := false;
          last_was_separator := false;
          process rest
        end
        else
          match !mode with
          | `For_header ->
              (* header words are not commands; [do] after a
                 separator is handled in `For_expect_do *)
              last_was_separator := false;
              process rest
          | `For_expect_do -> (
              match word.plain with
              | Some "do" ->
                  mode := `Normal;
                  stack :=
                    (match !stack with
                     | `For_header :: tail -> `Loop_body :: tail
                     | other -> other);
                  at_command := true;
                  last_was_separator := true;
                  condition_commands := 0;
                  process rest
              | _ ->
                  invalid := true;
                  process rest)
          | `Case_subject -> (
              match word.plain with
              | Some "in" ->
                  mode := `Case_pattern;
                  process rest
              | _ -> process rest)
          | `Case_pattern -> (
              match word.plain with
              | Some "esac" ->
                  mode := `Normal;
                  stack :=
                    (match !stack with
                     | `Case :: tail -> tail
                     | other -> other);
                  at_command := false;
                  process rest
              | _ -> process rest)
          | `Test ->
              (match word.plain with
               | Some "]]" ->
                   mode := `Normal;
                   at_command := false
               | _ -> ());
              last_was_separator := false;
              process rest
          | `Normal | `Case_body -> process_normal_word word rest
      and process_normal_word word rest =
        let keyword =
          if !at_command && not !started then word.plain else None
        in
        match keyword with
        | Some "if" ->
            stack := `If_cond :: !stack;
            condition_commands := 0;
            at_command := true;
            last_was_separator := true;
            process rest
        | Some "elif" -> (
            match !stack with
            | `If_body :: tail ->
                stack := `If_cond :: tail;
                condition_commands := 0;
                at_command := true;
                last_was_separator := true;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some "then" -> (
            match !stack with
            | `If_cond :: tail when !condition_commands > 0 ->
                stack := `If_body :: tail;
                at_command := true;
                last_was_separator := true;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some "else" -> (
            match !stack with
            | `If_body :: tail ->
                stack := `If_body :: tail;
                at_command := true;
                last_was_separator := true;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some "fi" -> (
            match !stack with
            | `If_body :: tail ->
                stack := tail;
                at_command := false;
                last_was_separator := false;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some ("while" | "until") ->
            stack := `Loop_cond :: !stack;
            condition_commands := 0;
            at_command := true;
            last_was_separator := true;
            process rest
        | Some "do" -> (
            match !stack with
            | `Loop_cond :: tail when !condition_commands > 0 ->
                stack := `Loop_body :: tail;
                at_command := true;
                last_was_separator := true;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some "done" -> (
            match !stack with
            | `Loop_body :: tail ->
                stack := tail;
                at_command := false;
                last_was_separator := false;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some "for" ->
            stack := `For_header :: !stack;
            mode := `For_header;
            at_command := false;
            last_was_separator := false;
            process rest
        | Some "select" ->
            stack := `For_header :: !stack;
            mode := `For_header;
            at_command := false;
            last_was_separator := false;
            process rest
        | Some "case" ->
            stack := `Case :: !stack;
            mode := `Case_subject;
            at_command := false;
            last_was_separator := false;
            process rest
        | Some "esac" -> (
            match !stack with
            | `Case :: tail ->
                stack := tail;
                mode := `Normal;
                at_command := false;
                last_was_separator := false;
                process rest
            | _ ->
                invalid := true;
                process rest)
        | Some ("!" | "time" | "{" | "coproc") ->
            at_command := true;
            last_was_separator := false;
            process rest
        | Some "}" ->
            flush ();
            at_command := false;
            last_was_separator := false;
            process rest
        | Some "function" ->
            (* function name [()] { ...; } : name is not a command *)
            at_command := false;
            started := true;
            current := None;
            last_was_separator := false;
            process rest
        | Some "[[" ->
            mode := `Test;
            started := true;
            current := None;
            at_command := false;
            last_was_separator := false;
            process rest
        | _ ->
            if !at_command && not !started && word.assignment then begin
              (* assignment prefix: stays in command position;
                 a standalone assignment is a command for
                 condition purposes *)
              condition_commands := !condition_commands + 1;
              last_was_separator := false;
              process rest
            end
            else begin
              if not !started then begin
                started := true;
                condition_commands := !condition_commands + 1;
                current :=
                  (match word.literal with
                   | Some name -> Some [ name ]
                   | None -> None)
              end
              else
                (match (!current, word.literal) with
                 | Some words, Some literal ->
                     current := Some (words @ [ literal ])
                 | _ -> ());
              at_command := false;
              last_was_separator := false;
              process rest
            end
      in
      process tokens;
      (* trailing &&/||/| with no following command *)
      if !last_was_separator && !at_command && tokens <> [] then begin
        match List.rev tokens with
        | Operator ("&&" | "||" | "|" | "|&") :: _ -> invalid := true
        | _ -> ()
      end;
      if !invalid then None else Some !commands
    end
