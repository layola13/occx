(* Dangerous-command classification (POSIX).

   Upstream: codex-rs/shell-command/src/command_safety/
   is_dangerous_command.rs. Baseline: openai/codex HEAD 52baeae.

   bash.rs lowers `bash -lc <script>` with tree-sitter-bash and
   checks every literal command, including nested control flow and
   substitutions. The tokeniser below mirrors that node walk:
   dynamic words and redirections are omitted, non-literal heads
   ($cmd) do not match, plain word-only sequences are validated
   separately. Round 48 negative probes (adversarial forbidden
   commands) found and fixed bypasses in this walk: substitutions
   inside double quotes and backticks were not scanned, the inner
   head of a substitution inherited the outer word buffer/literal
   flag, process substitution and `!` negation hid the command,
   an fd-number redirect prefix (`2>/dev/null rm -f`) became the
   command name, heredoc bodies were walked as commands, and
   extract_bash_command used basename equality where upstream
   detect_shell_type recurses on file_stem (`bash.exe`, `bash.sh`).
   tree-sitter error recovery is registered in COVERAGE.md.
   windows_dangerous_commands.rs (PowerShell/CMD/GUI-launch
   rules) is transcribed in Codex_mount_projection_policy; the
   Windows arm of dangerous_command_match_with_depth is composed
   in Codex_guardian_denial_enforcement_semantics (this module
   cannot reference the mount policy: approval -> dangerous and
   mount -> approval would cycle). platform_verified = false. *)

type platform = Posix | Windows

let host_platform = Posix

type dangerous_command_match =
  | Forced_rm (* an `rm` invocation includes the force option *)
  | Other (* another dangerous-command rule matched *)

let max_dangerous_command_wrapper_depth = 8

let executable_name_lookup_key raw platform =
  match platform with
  | Posix -> (
      match String.rindex_opt raw '/' with
      | Some i ->
          let name = String.sub raw (i + 1) (String.length raw - i - 1) in
          if name = "" then None else Some name
      | None -> if raw = "" then None else Some raw)
  | Windows ->
      let cut =
        max
          (match String.rindex_opt raw '/' with Some i -> i | None -> -1)
          (match String.rindex_opt raw '\\' with Some i -> i | None -> -1)
      in
      let name =
        if cut >= 0 then String.sub raw (cut + 1) (String.length raw - cut - 1)
        else raw
      in
      let name =
        if
          String.length name >= 2
          && name.[1] = ':'
          && ((name.[0] >= 'a' && name.[0] <= 'z')
              || (name.[0] >= 'A' && name.[0] <= 'Z'))
        then String.sub name 2 (String.length name - 2)
        else name
      in
      let name = String.lowercase_ascii name in
      let suffixes = [ ".exe"; ".cmd"; ".bat"; ".com" ] in
      let stripped =
        List.fold_left
          (fun acc suffix ->
            match acc with
            | Some _ -> acc
            | None ->
                let ls = String.length suffix and ln = String.length name in
                (* strip_suffix: an empty stem is still a match
                   (".exe" -> Some ""), upstream returns it. *)
                if ln >= ls && String.sub name (ln - ls) ls = suffix then
                  Some (String.sub name 0 (ln - ls))
                else None)
          None suffixes
      in
      (match stripped with
       | Some s -> Some s
       | None -> if name = "" then None else Some name)

let rm_args_include_force_option args =
  let rec take_until_double_dash = function
    | [] -> []
    | "--" :: _ -> []
    | a :: rest -> a :: take_until_double_dash rest
  in
  List.exists
    (fun arg ->
      arg = "--force"
      || (String.length arg > 1
          && arg.[0] = '-'
          && arg.[1] <> '-'
          && String.contains arg 'f'))
    (take_until_double_dash args)

(* ---- shell -c literal lowering (bash.rs) ---- *)

(* extract_bash_command: exactly [shell; "-lc"|"-c"; script] with
   a zsh/bash/sh shell (detect_shell_type, reused from
   Codex_shell_detection_semantics: exact names, else file_stem
   recursion, so bash.exe / /bin/bash.sh / bash. all detect). *)
let posix_shell_detect_host : Codex_shell_detection_semantics.host =
  { on_windows = false;
    on_macos = false;
    on_unix = true;
    getuid = (fun () -> 0);
    sysconf_getpw_r_size_max = (fun () -> 0);
    getpwuid_r =
      (fun ~uid:_ ~buffer_len:_ ~field:_ ->
        { Codex_shell_detection_semantics.status = 0;
          result_present = false;
          field_value = None });
    metadata_is_file = (fun _ -> false);
    canonicalize = (fun _ -> None);
    which = (fun _ -> None);
    which_all = (fun _ -> None);
    env_var_os = (fun _ -> None);
    open_file = (fun _ -> None);
    create_file_mapping_image = (fun _ -> None);
    close_handle = (fun _ -> false) }

let extract_bash_command command =
  match command with
  | [ shell; flag; script ]
    when (flag = "-lc" || flag = "-c")
         && (match
               Codex_shell_detection_semantics.detect_shell_type
                 posix_shell_detect_host shell
             with
             | Some
                 ( Codex_shell_detection_semantics.Zsh
                 | Codex_shell_detection_semantics.Bash
                 | Codex_shell_detection_semantics.Sh ) ->
                 true
             | _ -> false) ->
      Some (shell, script)
  | _ -> None

(* is_literal_word_or_number: a tree-sitter word can still undergo
   shell expansion or escape removal. Do not use its source
   spelling as proof of runtime argv. Include Zsh's equals
   expansion and extended glob syntax because this parser is also
   used for Zsh commands. *)
let is_literal_word word =
  word <> ""
  && word.[0] <> '='
  && not
       (String.exists
          (fun c ->
            List.mem c [ '{'; '}'; '*'; '?'; '['; ']'; '\\'; '~'; '^';
                         '#'; '$'; '`' ])
          word)

type shell_word = {
  text : string;
  literal : bool;
  (* parse_plain_command_from_node admissibility for this word:
     a bare literal word, a quoted string, or a concatenation of
     those (glob characters inside quotes stay plain). *)
  plain : bool;
  (* The plain sequence additionally requires the command name
     itself to be a bare word node, never a string/concatenation. *)
  head_plain : bool;
}

(* Heredoc bodies are data, not commands (tree-sitter heredoc_body
   nodes contain no command nodes): strip body + delimiter lines
   before the walk. Copy-style reuse of
   Codex_mount_projection_policy.strip_heredoc_bodies (referencing
   it would cycle via approval), with the delimiter search made
   quote-aware so `echo "<<EOF"` does not swallow following lines.
   One pending heredoc at a time; `cat <<A <<B` sequential bodies
   stay a registered approximation. *)
let strip_heredoc_bodies script =
  let heredoc_delimiter line =
    let n = String.length line in
    let rec find i quote =
      if i + 1 >= n then None
      else
        match quote with
        | Some q ->
            if line.[i] = q then find (i + 1) None else find (i + 1) quote
        | None -> (
            match line.[i] with
            | '\'' | '"' -> find (i + 1) (Some line.[i])
            | '<'
              when line.[i + 1] = '<'
                   && not (i + 2 < n && line.[i + 2] = '<') ->
                let j = ref (i + 2) in
                let strip_tabs =
                  if !j < n && line.[!j] = '-' then begin
                    incr j;
                    true
                  end
                  else false
                in
                while !j < n && List.mem line.[!j] [ ' '; '\t' ] do
                  incr j
                done;
                let quote_char =
                  if !j < n && List.mem line.[!j] [ '\''; '"' ] then begin
                    let q = line.[!j] in
                    incr j;
                    Some q
                  end
                  else None
                in
                let start = !j in
                while
                  !j < n
                  && ((line.[!j] >= 'a' && line.[!j] <= 'z')
                      || (line.[!j] >= 'A' && line.[!j] <= 'Z')
                      || (line.[!j] >= '0' && line.[!j] <= '9')
                      || line.[!j] = '_')
                do
                  incr j
                done;
                if !j = start then find (i + 2) None
                else
                  Some
                    ( String.sub line start (!j - start),
                      strip_tabs,
                      quote_char )
            | _ -> find (i + 1) None)
    in
    find 0 None
  in
  let lines = String.split_on_char '\n' script in
  let rec go acc pending = function
    | [] -> List.rev acc
    | line :: rest -> (
        match pending with
        | Some (delimiter, strip_tabs, _) ->
            let candidate =
              if strip_tabs then
                let i = ref 0 in
                while !i < String.length line && line.[!i] = '\t' do
                  incr i
                done;
                String.sub line !i (String.length line - !i)
              else line
            in
            if candidate = delimiter then go acc None rest
            else go acc pending rest
        | None -> go (line :: acc) (heredoc_delimiter line) rest)
  in
  String.concat "\n" (go [] None lines)

(* Tokenise a script into literal commands. Dynamic words and
   redirections are omitted (parse_literal_command_from_node);
   command substitutions contribute their inner commands.
   [plain_ok] tracks try_parse_word_only_commands_sequence
   admissibility: only word-only commands joined by &&, ||, ;, |. *)
let tokenise_shell_script script =
  let script = strip_heredoc_bodies script in
  let n = String.length script in
  let commands = ref [] in
  let words = ref [] in
  let plain_ok = ref true in
  let word = Buffer.create 16 in
  let word_literal = ref true in
  let word_quoted = ref false in
  let word_bare_nonliteral = ref false in
  let in_word = ref false in
  let redirect_next = ref false in
  let seen_command_name = ref false in
  (* tree-sitter root.has_error(): a script with a syntax error
     yields no literal commands at all upstream, so an rm inside
     one stays unflagged. Tracked for the error classes this
     tokeniser can decide: unterminated quotes/substitutions,
     dangling redirects, leading/doubled/trailing binary
     operators, and reserved-word misuse (keyword stack below).
     Full tree-sitter error recovery stays registered. *)
  let syntax_error = ref false in
  let prev_token = ref `Start in
  let reset_word_flags () =
    word_literal := true;
    word_quoted := false;
    word_bare_nonliteral := false
  in
  let flush_word () =
    if !in_word then begin
      let text = Buffer.contents word in
      Buffer.clear word;
      in_word := false;
      prev_token := `Word;
      if !redirect_next then begin
        plain_ok := false;
        redirect_next := false
      end
      else if
        (not !seen_command_name)
        && (match String.index_opt text '=' with
            | Some i ->
                i > 0
                && String.for_all
                     (fun c ->
                       (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                       || (c >= '0' && c <= '9') || c = '_')
                     (String.sub text 0 i)
            | None -> false)
      then plain_ok := false (* variable assignment prefix *)
      else begin
        if not !seen_command_name then seen_command_name := true;
        let plain = !word_literal && not !word_bare_nonliteral in
        words :=
          !words
          @ [ { text;
                literal = !word_literal;
                plain;
                head_plain = plain && not !word_quoted } ]
      end;
      reset_word_flags ()
    end
  in
  let flush_command () =
    flush_word ();
    redirect_next := false;
    seen_command_name := false;
    match !words with
    | [] -> ()
    | first :: rest ->
        words := [];
        if not first.head_plain then plain_ok := false;
        if first.literal && (first.plain || is_literal_word first.text)
        then
          commands :=
            !commands
            @ [ first.text
                :: List.filter_map
                     (fun w ->
                       if not w.plain then plain_ok := false;
                       if w.literal && (w.plain || is_literal_word w.text)
                       then Some w.text
                       else None)
                     rest ]
        else plain_ok := false
  in
  let keywords =
    [ "if"; "then"; "else"; "elif"; "fi"; "for"; "do"; "done"; "while";
      "until"; "case"; "esac"; "function"; "select"; "time"; "coproc" ]
  in
  let i = ref 0 in
  (* Substitution terminators: $(...) / <(...) / >(...) end at the
     matching ')', `...` at the closing backtick. *)
  let module Stop = struct
    type t = Eof | Paren | Backtick
  end in
  let rec scan stop =
    while !i < n do
      let c = script.[!i] in
      match c with
      | ')' when stop = Stop.Paren ->
          flush_command ();
          incr i;
          raise Exit
      | '`' when stop = Stop.Backtick ->
          flush_command ();
          incr i;
          raise Exit
      | '\'' ->
          (* raw_string: literal contents *)
          in_word := true;
          word_quoted := true;
          incr i;
          while !i < n && script.[!i] <> '\'' do
            Buffer.add_char word script.[!i];
            incr i
          done;
          if !i < n then incr i
          else begin
            plain_ok := false;
            syntax_error := true
          end
      | '"' ->
          in_word := true;
          word_quoted := true;
          incr i;
          let closed = ref false in
          while !i < n && not !closed do
            match script.[!i] with
            | '"' ->
                closed := true;
                incr i
            | '$' when !i + 1 < n && script.[!i + 1] = '(' ->
                (* command substitution inside double quotes: the
                   inner commands are literal commands too *)
                i := !i + 2;
                scan_substitution Stop.Paren
            | '`' ->
                incr i;
                scan_substitution Stop.Backtick
            | '$' ->
                word_literal := false;
                plain_ok := false;
                Buffer.add_char word script.[!i];
                incr i
            | '\\' when !i + 1 < n ->
                let next = script.[!i + 1] in
                if List.mem next [ '$'; '`'; '"'; '\\'; '\n' ] then
                  word_literal := false;
                Buffer.add_char word '\\';
                Buffer.add_char word next;
                i := !i + 2
            | c ->
                Buffer.add_char word c;
                incr i
          done;
          if not !closed then begin
            plain_ok := false;
            syntax_error := true
          end
      | '\\' when !i + 1 < n ->
          in_word := true;
          word_literal := false;
          word_bare_nonliteral := true;
          Buffer.add_char word script.[!i + 1];
          i := !i + 2
      | '$' when !i + 1 < n && script.[!i + 1] = '(' ->
          i := !i + 2;
          scan_substitution Stop.Paren
      | '`' ->
          incr i;
          scan_substitution Stop.Backtick
      | ('>' | '<') when !i + 1 < n && script.[!i + 1] = '(' ->
          (* process substitution: inner commands execute *)
          i := !i + 2;
          scan_substitution Stop.Paren
      | '!'
        when (not !in_word) && !i + 1 < n
             && List.mem script.[!i + 1] [ ' '; '\t'; '(' ] ->
          (* negated_command: the command after ! still runs *)
          plain_ok := false;
          incr i
      | '$' ->
          in_word := true;
          word_literal := false;
          word_bare_nonliteral := true;
          plain_ok := false;
          Buffer.add_char word c;
          incr i
      | '#' when not !in_word ->
          plain_ok := false;
          while !i < n && script.[!i] <> '\n' do
            incr i
          done
      | ';' ->
          flush_command ();
          (match !prev_token with
           | `Start | `Newline | `Binary | `Lparen | `Lbrace ->
               syntax_error := true
           | `Word | `Semi | `Rparen | `Rbrace | `Redirect -> ());
          prev_token := `Semi;
          incr i
      | '\n' ->
          flush_command ();
          (match !prev_token with
           | `Binary | `Redirect -> ()
           | _ -> prev_token := `Newline);
          incr i
      | '&' when !i + 1 < n && script.[!i + 1] = '>' ->
          (* &> / &>> redirect both streams; not a command break *)
          plain_ok := false;
          flush_word ();
          redirect_next := true;
          prev_token := `Redirect;
          i := !i + 2;
          if !i < n && script.[!i] = '>' then incr i
      | '&' ->
          if !i + 1 < n && script.[!i + 1] = '&' then begin
            flush_command ();
            (match !prev_token with
             | `Word | `Rparen | `Rbrace -> ()
             | _ -> syntax_error := true);
            prev_token := `Binary;
            i := !i + 2
          end
          else begin
            plain_ok := false;
            flush_command ();
            (match !prev_token with
             | `Word | `Rparen | `Rbrace | `Semi -> ()
             | _ -> syntax_error := true);
            prev_token := `Semi;
            incr i
          end
      | '|' ->
          flush_command ();
          (match !prev_token with
           | `Word | `Rparen | `Rbrace -> ()
           | _ -> syntax_error := true);
          prev_token := `Binary;
          if !i + 1 < n && script.[!i + 1] = '|' then i := !i + 2
          else begin
            if !i + 1 < n && script.[!i + 1] = '&' then i := !i + 2
            else incr i
          end
      | '(' | ')' | '{' | '}' ->
          plain_ok := false;
          flush_command ();
          prev_token :=
            (match c with
             | '(' -> `Lparen
             | ')' -> `Rparen
             | '{' -> `Lbrace
             | _ -> `Rbrace);
          incr i
      | '>' | '<' ->
          plain_ok := false;
          (* an all-digit word glued to the redirect operator is
             the fd number (2>/dev/null rm -f), not a command *)
          let buffer_text = Buffer.contents word in
          if
            !in_word && buffer_text <> ""
            && String.for_all (fun ch -> ch >= '0' && ch <= '9') buffer_text
          then begin
            Buffer.clear word;
            in_word := false;
            reset_word_flags ()
          end
          else flush_word ();
          redirect_next := true;
          prev_token := `Redirect;
          incr i;
          if
            !i < n
            && (script.[!i] = '>' || script.[!i] = '<' || script.[!i] = '&'
               || script.[!i] = '|')
          then incr i
      | ' ' | '\t' | '\r' ->
          flush_word ();
          incr i
      | _ ->
          in_word := true;
          if
            List.mem c
              [ '{'; '}'; '*'; '?'; '['; ']'; '~'; '^'; '#'; '`' ]
            || (c = '=' && Buffer.length word = 0)
          then word_bare_nonliteral := true;
          Buffer.add_char word c;
          incr i
    done
  and scan_substitution stop =
    (* The outer word is dynamic; inner commands are literal
       commands. Save/restore the whole outer word state: the
       inner head must not inherit the outer buffer, literal flag
       or a pending redirect target. *)
    plain_ok := false;
    let saved_words = !words in
    let saved_seen = !seen_command_name in
    let saved_redirect = !redirect_next in
    let saved_prev = !prev_token in
    let saved_buffer = Buffer.contents word in
    let saved_quoted = !word_quoted in
    let saved_bare = !word_bare_nonliteral in
    words := [];
    seen_command_name := false;
    redirect_next := false;
    prev_token := `Start;
    Buffer.clear word;
    in_word := false;
    reset_word_flags ();
    let closed = ref false in
    (try scan stop with Exit -> closed := true);
    if not !closed then syntax_error := true;
    flush_command ();
    words := saved_words;
    seen_command_name := saved_seen;
    redirect_next := saved_redirect;
    prev_token := saved_prev;
    Buffer.clear word;
    Buffer.add_string word saved_buffer;
    Buffer.add_string word "$()";
    in_word := true;
    word_literal := false;
    word_quoted := saved_quoted;
    word_bare_nonliteral := saved_bare
  in
  (try scan Stop.Eof with Exit -> ());
  flush_command ();
  (* Trailing binary operator / dangling redirect target. *)
  (match !prev_token with
   | `Binary | `Redirect -> syntax_error := true
   | _ -> ());
  if !redirect_next then syntax_error := true;
  (* Reserved-word balance over command heads, in source order:
     then/else/elif/fi need an open if (then before fi), do/done
     an open for/while/until/select, esac an open case. A
     condition keyword immediately followed by then/do in the
     same command (if then ...) has no condition command. *)
  let keyword_stack = ref [] in
  List.iter
    (fun words ->
      match words with
      | [] -> ()
      | head :: rest -> (
          match head with
          | "if" ->
              if List.mem "then" rest then syntax_error := true;
              keyword_stack := `If_needs_then :: !keyword_stack
          | "then" -> (
              match !keyword_stack with
              | `If_needs_then :: tail -> keyword_stack := `If_body :: tail
              | _ -> syntax_error := true)
          | "elif" | "else" -> (
              match !keyword_stack with
              | `If_body :: _ -> ()
              | _ -> syntax_error := true)
          | "fi" -> (
              match !keyword_stack with
              | `If_body :: tail -> keyword_stack := tail
              | _ -> syntax_error := true)
          | "for" | "while" | "until" | "select" ->
              if List.mem "do" rest then syntax_error := true;
              keyword_stack := `Loop_needs_do :: !keyword_stack
          | "do" -> (
              match !keyword_stack with
              | `Loop_needs_do :: tail ->
                  keyword_stack := `Loop_body :: tail
              | _ -> syntax_error := true)
          | "done" -> (
              match !keyword_stack with
              | `Loop_body :: tail -> keyword_stack := tail
              | _ -> syntax_error := true)
          | "case" -> keyword_stack := `Case :: !keyword_stack
          | "esac" -> (
              match !keyword_stack with
              | `Case :: tail -> keyword_stack := tail
              | _ -> syntax_error := true)
          | _ -> ()))
    !commands;
  if !keyword_stack <> [] then syntax_error := true;
  let commands =
    List.filter_map
      (fun words ->
        let rec strip = function
          | w :: rest when List.mem w keywords ->
              plain_ok := false;
              strip rest
          | ws -> ws
        in
        match strip words with [] -> None | ws -> Some ws)
      !commands
  in
  (commands, !plain_ok && commands <> [], !syntax_error)

(* parse_shell_script_into_commands: plain commands joined by safe
   operators only. *)
let parse_shell_script_into_commands script =
  let commands, plain_ok, syntax_error = tokenise_shell_script script in
  if plain_ok && not syntax_error then Some commands else None

(* parse_shell_lc_plain_commands *)
let parse_shell_lc_plain_commands command =
  match extract_bash_command command with
  | None -> None
  | Some (_, script) -> parse_shell_script_into_commands script

(* parse_shell_lc_literal_commands: accepts complex shell syntax
   and returns the statically known words from every command.
   Dynamic words and redirections are omitted. This is suitable
   for identifying dangerous literal commands, but must not be
   used to prove that a command is safe.
   No tree-sitter-bash in OCaml; the tokeniser above mirrors
   the node-walk semantics for the constructs registered in
   COVERAGE.md. *)
let parse_shell_lc_literal_commands command =
  match extract_bash_command command with
  | None -> None
  | Some (_, script) ->
      let commands, _, syntax_error = tokenise_shell_script script in
      (* root.has_error() upstream: no literal commands at all. *)
      if syntax_error then None else Some commands

let rec dangerous_command_match_with_depth command wrapper_depth platform =
  if wrapper_depth > max_dangerous_command_wrapper_depth then Some Other
  else
    match dangerous_command_match_for_exec command wrapper_depth platform with
    | Some _ as m -> m
    | None -> (
        (* Support shell scripts where any literal command might be
           dangerous, including commands nested in control flow or
           substitutions. *)
        match parse_shell_lc_literal_commands command with
        | Some commands ->
            List.find_map
              (fun cmd ->
                dangerous_command_match_with_depth cmd (wrapper_depth + 1)
                  platform)
              commands
        | None ->
            (* Windows check: Codex_mount_projection_policy
               .is_dangerous_command_windows. *)
            None)

and dangerous_command_match_for_exec command wrapper_depth platform =
  let cmd0 =
    match command with
    | [] -> None
    | first :: _ -> executable_name_lookup_key first platform
  in
  match (cmd0, command) with
  | Some "rm", _ :: args ->
      if rm_args_include_force_option args then Some Forced_rm else None
  | Some "sudo", _ :: rest ->
      (* For sudo <cmd>, simply check <cmd>. *)
      dangerous_command_match_with_depth rest (wrapper_depth + 1) platform
  | Some "env", _ ->
      dangerous_command_match_for_env command wrapper_depth platform
  | Some "trap", _ ->
      dangerous_command_match_for_trap command wrapper_depth platform
  | _ -> None

and dangerous_command_match_for_env command wrapper_depth platform =
  (* Skip environment assignments before checking the command run by
     env. *)
  let args = match command with _ :: rest -> rest | [] -> [] in
  let rec skip = function
    | "--" :: rest -> rest
    | arg :: rest
      when arg = "-i" || arg = "--ignore-environment"
           || (match String.index_opt arg '=' with
               | Some i -> i > 0 && arg.[0] <> '-'
               | None -> false) ->
        skip rest
    | rest -> rest
  in
  dangerous_command_match_with_depth (skip args) (wrapper_depth + 1) platform

and dangerous_command_match_for_trap command wrapper_depth platform =
  (* A trap action is shell source stored in the first operand. *)
  let args = match command with _ :: rest -> rest | [] -> [] in
  let args = match args with "--" :: rest -> rest | rest -> rest in
  match args with
  | action :: _ when action = "" || action.[0] <> '-' ->
      dangerous_command_match_with_depth
        [ "sh"; "-c"; action ]
        (wrapper_depth + 1) platform
  | _ -> None

let dangerous_command_match_for_platform command platform =
  dangerous_command_match_with_depth command 0 platform

let dangerous_command_match command =
  dangerous_command_match_for_platform command host_platform

let is_dangerous_command command = dangerous_command_match command <> None
