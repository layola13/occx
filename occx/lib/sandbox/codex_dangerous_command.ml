(* Dangerous-command classification (POSIX).

   Upstream: codex-rs/shell-command/src/command_safety/
   is_dangerous_command.rs. Baseline: openai/codex HEAD 52baeae.

   bash.rs lowers `bash -lc <script>` with tree-sitter-bash and
   checks every literal command, including nested control flow and
   substitutions. The tokeniser below mirrors that node walk:
   dynamic words and redirections are omitted, non-literal heads
   ($cmd) do not match, plain word-only sequences are validated
   separately. Heredoc bodies are stripped before the walk
   (Codex_mount_projection_policy.strip_heredoc_bodies); tree-sitter
   error recovery is registered in COVERAGE.md.
   windows_dangerous_commands.rs (PowerShell/CMD/GUI-launch
   rules) is transcribed in Codex_mount_projection_policy; the platform
   type and entry points here keep upstream shape. *)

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
                if ln > ls && String.sub name (ln - ls) ls = suffix then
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
   a zsh/bash/sh shell (detect_shell_type). *)
let extract_bash_command command =
  match command with
  | [ shell; flag; script ]
    when (flag = "-lc" || flag = "-c")
         && (match executable_name_lookup_key shell Posix with
             | Some ("zsh" | "bash" | "sh") -> true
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

type shell_word = { text : string; literal : bool }

(* Tokenise a script into literal commands. Dynamic words and
   redirections are omitted (parse_literal_command_from_node);
   command substitutions contribute their inner commands.
   [plain_ok] tracks try_parse_word_only_commands_sequence
   admissibility: only word-only commands joined by &&, ||, ;, |. *)
let tokenise_shell_script script =
  let n = String.length script in
  let commands = ref [] in
  let words = ref [] in
  let plain_ok = ref true in
  let word = Buffer.create 16 in
  let word_literal = ref true in
  let in_word = ref false in
  let redirect_next = ref false in
  let seen_command_name = ref false in
  let flush_word () =
    if !in_word then begin
      let text = Buffer.contents word in
      Buffer.clear word;
      in_word := false;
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
        words := !words @ [ { text; literal = !word_literal } ]
      end;
      word_literal := true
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
        if first.literal && is_literal_word first.text then
          commands :=
            !commands
            @ [ first.text
                :: List.filter_map
                     (fun w ->
                       if w.literal && is_literal_word w.text then
                         Some w.text
                       else begin
                         plain_ok := false;
                         None
                       end)
                     rest ]
        else plain_ok := false
  in
  let keywords =
    [ "if"; "then"; "else"; "elif"; "fi"; "for"; "do"; "done"; "while";
      "until"; "case"; "esac"; "function"; "select"; "time"; "coproc" ]
  in
  let i = ref 0 in
  let rec scan stop_at_paren =
    while !i < n do
      let c = script.[!i] in
      match c with
      | ')' when stop_at_paren ->
          flush_command ();
          incr i;
          raise Exit
      | '\'' ->
          (* raw_string: literal contents *)
          in_word := true;
          incr i;
          while !i < n && script.[!i] <> '\'' do
            Buffer.add_char word script.[!i];
            incr i
          done;
          if !i < n then incr i else plain_ok := false
      | '"' ->
          in_word := true;
          incr i;
          let closed = ref false in
          while !i < n && not !closed do
            match script.[!i] with
            | '"' ->
                closed := true;
                incr i
            | '$' | '`' ->
                (* expansion inside double quotes: not literal *)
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
          if not !closed then plain_ok := false
      | '\\' when !i + 1 < n ->
          in_word := true;
          word_literal := false;
          Buffer.add_char word script.[!i + 1];
          i := !i + 2
      | '$' when !i + 1 < n && script.[!i + 1] = '(' ->
          (* command substitution: inner commands are literal
             commands too; the word itself is dynamic *)
          plain_ok := false;
          word_literal := false;
          in_word := true;
          Buffer.add_string word "$()";
          i := !i + 2;
          let saved_words = !words in
          let saved_seen = !seen_command_name in
          words := [];
          seen_command_name := false;
          (try scan true with Exit -> ());
          words := saved_words;
          seen_command_name := saved_seen
      | '$' | '`' ->
          in_word := true;
          word_literal := false;
          plain_ok := false;
          Buffer.add_char word c;
          incr i
      | '#' when not !in_word ->
          plain_ok := false;
          while !i < n && script.[!i] <> '\n' do
            incr i
          done
      | ';' | '\n' ->
          flush_command ();
          incr i
      | '&' ->
          if !i + 1 < n && script.[!i + 1] = '&' then begin
            flush_command ();
            i := !i + 2
          end
          else begin
            plain_ok := false;
            flush_command ();
            incr i
          end
      | '|' ->
          flush_command ();
          if !i + 1 < n && script.[!i + 1] = '|' then i := !i + 2
          else incr i
      | '(' | ')' | '{' | '}' ->
          plain_ok := false;
          flush_command ();
          incr i
      | '>' | '<' ->
          plain_ok := false;
          flush_word ();
          redirect_next := true;
          incr i;
          if !i < n && (script.[!i] = '>' || script.[!i] = '<'
                         || script.[!i] = '&' || script.[!i] = '|')
          then incr i
      | ' ' | '\t' | '\r' ->
          flush_word ();
          incr i
      | _ ->
          in_word := true;
          Buffer.add_char word c;
          incr i
    done
  in
  (try scan false with Exit -> ());
  flush_command ();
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
  (commands, !plain_ok && commands <> [])

(* parse_shell_script_into_commands: plain commands joined by safe
   operators only. *)
let parse_shell_script_into_commands script =
  let commands, plain_ok = tokenise_shell_script script in
  if plain_ok then Some commands else None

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
      let commands, _ = tokenise_shell_script script in
      Some commands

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
