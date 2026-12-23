(* Dangerous-command classification (POSIX).

   Upstream: codex-rs/shell-command/src/command_safety/
   is_dangerous_command.rs. Baseline: openai/codex HEAD 52baeae.

   STUB(shell-command/src/bash.rs parse_shell_lc_literal_commands):
   upstream lowers `bash -lc <script>` with a real shell parser and
   checks every literal command, including nested control flow and
   substitutions. Here a small quote-aware splitter extracts simple
   commands separated by ; | & and newlines, plus $(...) bodies;
   non-literal heads ($cmd) simply do not match, as upstream.
   STUB(shell-command/src/command_safety/
   windows_dangerous_commands.rs): Windows/PowerShell rules are out
   of scope for the Linux-first pass; the platform type and entry
   points keep upstream shape and return None on Posix. *)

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

(* ---- shell -c literal lowering (STUB, see header) ---- *)

let split_shell_words script =
  (* Split into simple commands: list of word lists. Quote-aware;
     separators ; | & newline and $( ) boundaries. Redirect targets
     stay as words (upstream drops them; harmless for rm -f scan
     unless a target literally is -f after rm, matching upstream's
     own argv scan for direct rm). *)
  let commands = ref [] in
  let words = ref [] in
  let word = Buffer.create 16 in
  let in_word = ref false in
  let flush_word () =
    if !in_word then begin
      words := !words @ [ Buffer.contents word ];
      Buffer.clear word;
      in_word := false
    end
  in
  let flush_command () =
    flush_word ();
    if !words <> [] then begin
      commands := !commands @ [ !words ];
      words := []
    end
  in
  let n = String.length script in
  let i = ref 0 in
  let quote = ref None in
  while !i < n do
    let c = script.[!i] in
    match !quote with
    | Some q ->
        if c = q then quote := None
        else if c = '\\' && q = '"' && !i + 1 < n then begin
          incr i;
          Buffer.add_char word script.[!i]
        end
        else Buffer.add_char word c;
        in_word := true;
        incr i
    | None -> (
        match c with
        | '\'' | '"' ->
            quote := Some c;
            in_word := true;
            incr i
        | '\\' when !i + 1 < n ->
            Buffer.add_char word script.[!i + 1];
            in_word := true;
            i := !i + 2
        | ';' | '|' | '&' | '\n' | '(' | ')' ->
            flush_command ();
            incr i
        | '$' when !i + 1 < n && script.[!i + 1] = '(' ->
            flush_command ();
            i := !i + 2
        | ' ' | '\t' | '\r' ->
            flush_word ();
            incr i
        | _ ->
            Buffer.add_char word c;
            in_word := true;
            incr i)
  done;
  flush_command ();
  (* Drop shell keywords that prefix a simple command. *)
  let keywords =
    [ "if"; "then"; "else"; "elif"; "fi"; "for"; "do"; "done"; "while";
      "until"; "{"; "}"; "!" ]
  in
  List.filter_map
    (fun words ->
      let rec strip = function
        | w :: rest when List.mem w keywords -> strip rest
        | ws -> ws
      in
      match strip words with [] -> None | ws -> Some ws)
    !commands

(* parse_shell_lc_literal_commands shape: Some commands when argv is
   a shell -c/-lc invocation. *)
let parse_shell_lc_literal_commands command =
  match command with
  | shell :: flag :: script :: _
    when (match executable_name_lookup_key shell Posix with
          | Some ("sh" | "bash" | "zsh" | "dash" | "ksh" | "fish") -> true
          | _ -> false)
         && (flag = "-c" || flag = "-lc" || flag = "-cl") ->
      Some (split_shell_words script)
  | _ -> None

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
            (* STUB(windows_dangerous_commands.rs): Windows check. *)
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
