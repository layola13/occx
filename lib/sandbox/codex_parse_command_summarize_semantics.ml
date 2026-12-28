(* Completeness deepening round 17 (companion): parse_command.rs
   summarize_main_tokens, parse_shell_script, parse_shell_lc_
   commands, parse_command_impl, parse_command, simplify_once,
   is_abs_like / join_paths. Semantic 1:1 against upstream
   52baeae; operand helpers and powershell.rs live in
   Codex_parse_command_summary_semantics. try_parse_shell +
   try_parse_word_only_commands_sequence are reused from
   Codex_shell_lowering's fail-closed scan (tree-sitter CST
   shapes registered there and in Codex_tree_sitter_cst_binding);
   PathBuf join is modelled by string join with the upstream
   is_abs_like arms (POSIX absolute, drive-letter, UNC).
   Windows drive/UNC and PowerShell-wrapper arms remain
   unverified on this Linux host (platform_verified = false;
   on_windows is a parameter). ococ overlap registered only. *)

let platform_verified = false

module S = Codex_parse_command_summary_semantics
module D = Codex_dangerous_command
module L = Codex_shell_lowering

open S

let read_of main_cmd path =
  Read
    { cmd = shlex_join main_cmd; name = short_display_path path; path }

let unknown_of main_cmd = Unknown { cmd = shlex_join main_cmd }

let non_flags_of candidates =
  List.filter (fun p -> not (starts_with ~prefix:"-" p)) candidates

(* head/tail -n candidate walk shared shape *)
let numeric_flag_candidates tail =
  let arr = Array.of_list tail in
  let len = Array.length arr in
  let out = ref [] in
  let rec go i =
    if i >= len then ()
    else if
      i = 0 && arr.(i) = "-n" && i + 1 < len
      && String.for_all is_ascii_digit arr.(i + 1)
    then go (i + 2)
    else begin
      out := arr.(i) :: !out;
      go (i + 1)
    end
  in
  go 0;
  List.rev !out

let tail_numeric_candidates tail =
  let valid n =
    let s =
      if starts_with ~prefix:"+" n then
        String.sub n 1 (String.length n - 1)
      else n
    in
    s <> "" && String.for_all is_ascii_digit s
  in
  let arr = Array.of_list tail in
  let len = Array.length arr in
  let out = ref [] in
  let rec go i =
    if i >= len then ()
    else if i = 0 && arr.(i) = "-n" && i + 1 < len && valid arr.(i + 1)
    then go (i + 2)
    else begin
      out := arr.(i) :: !out;
      go (i + 1)
    end
  in
  go 0;
  List.rev !out

let first_non_flag tokens =
  List.find_opt (fun p -> not (starts_with ~prefix:"-" p)) tokens

(* summarize_main_tokens *)
let summarize_main_tokens main_cmd =
  match main_cmd with
  | [] -> unknown_of main_cmd
  | head :: tail -> (
      match head with
      | "ls" | "eza" | "exa" ->
          let flags_with_vals =
            if head = "ls" then
              [ "-I"; "-w"; "--block-size"; "--format"; "--time-style";
                "--color"; "--quoting-style" ]
            else
              [ "-I"; "--ignore-glob"; "--color"; "--sort";
                "--time-style"; "--time" ]
          in
          List_files
            { cmd = shlex_join main_cmd;
              path =
                Option.map short_display_path
                  (first_non_flag_operand tail flags_with_vals) }
      | "tree" ->
          List_files
            { cmd = shlex_join main_cmd;
              path =
                Option.map short_display_path
                  (first_non_flag_operand tail
                     [ "-L"; "-P"; "-I"; "--charset"; "--filelimit";
                       "--sort" ]) }
      | "du" ->
          List_files
            { cmd = shlex_join main_cmd;
              path =
                Option.map short_display_path
                  (first_non_flag_operand tail
                     [ "-d"; "--max-depth"; "-B"; "--block-size";
                       "--exclude"; "--time-style" ]) }
      | "rg" | "rga" | "ripgrep-all" ->
          let args_no_connector = trim_at_connector tail in
          let has_files_flag =
            List.exists (fun a -> a = "--files") args_no_connector
          in
          let candidates =
            skip_flag_values args_no_connector
              [ "-g"; "--glob"; "--iglob"; "-t"; "--type"; "--type-add";
                "--type-not"; "-m"; "--max-count"; "-A"; "-B"; "-C";
                "--context"; "--max-depth" ]
          in
          let non_flags = non_flags_of candidates in
          if has_files_flag then
            List_files
              { cmd = shlex_join main_cmd;
                path =
                  (match non_flags with
                   | first :: _ -> Some (short_display_path first)
                   | [] -> None) }
          else
            Search
              { cmd = shlex_join main_cmd;
                query =
                  (match non_flags with
                   | first :: _ -> Some first
                   | [] -> None);
                path =
                  (match non_flags with
                   | _ :: second :: _ -> Some (short_display_path second)
                   | _ -> None) }
      | "git" -> (
          match tail with
          | "grep" :: sub_tail -> parse_grep_like main_cmd sub_tail
          | "ls-files" :: sub_tail ->
              List_files
                { cmd = shlex_join main_cmd;
                  path =
                    Option.map short_display_path
                      (first_non_flag_operand sub_tail
                         [ "--exclude"; "--exclude-from";
                           "--pathspec-from-file" ]) }
          | _ -> unknown_of main_cmd)
      | "fd" ->
          let query, path = parse_fd_query_and_path tail in
          if query <> None then
            Search { cmd = shlex_join main_cmd; query; path }
          else List_files { cmd = shlex_join main_cmd; path }
      | "find" ->
          let query, path = parse_find_query_and_path tail in
          if query <> None then
            Search { cmd = shlex_join main_cmd; query; path }
          else List_files { cmd = shlex_join main_cmd; path }
      | "grep" | "egrep" | "fgrep" -> parse_grep_like main_cmd tail
      | "ag" | "ack" | "pt" ->
          let args_no_connector = trim_at_connector tail in
          let candidates =
            skip_flag_values args_no_connector
              [ "-G"; "-g"; "--file-search-regex"; "--ignore-dir";
                "--ignore-file"; "--path-to-ignore" ]
          in
          let non_flags = non_flags_of candidates in
          Search
            { cmd = shlex_join main_cmd;
              query =
                (match non_flags with
                 | first :: _ -> Some first
                 | [] -> None);
              path =
                (match non_flags with
                 | _ :: second :: _ -> Some (short_display_path second)
                 | _ -> None) }
      | _ when head = "cat" || eq_ignore_case head "Get-Content" ->
          let path =
            if head = "cat" then single_non_flag_operand tail []
            else
              (if
                 List.for_all
                   (fun argument ->
                     (not (starts_with ~prefix:"-" argument))
                     || List.exists
                          (eq_ignore_case argument)
                          [ "-Raw"; "-Path"; "-LiteralPath" ])
                   tail
               then single_non_flag_operand tail []
               else None)
              |> (fun opt ->
                   match opt with
                   | Some path
                     when (fun path ->
                     path <> ""
                     && (not (starts_with ~prefix:"-" path))
                     && String.for_all
                          (fun c ->
                            (c >= 'a' && c <= 'z')
                            || (c >= 'A' && c <= 'Z')
                            || (c >= '0' && c <= '9')
                            || c = ' ' || c = '/' || c = '\\' || c = '.'
                            || c = '-' || c = '_' || c = ':'
                            || Char.code c >= 128)
                          path) path ->
                       Some path
                   | _ -> None)
          in
          (match path with
           | Some path -> read_of main_cmd path
           | None -> unknown_of main_cmd)
      | "bat" | "batcat" -> (
          match
            single_non_flag_operand tail
              [ "--theme"; "--language"; "--style"; "--terminal-width";
                "--tabs"; "--line-range"; "--map-syntax" ]
          with
          | Some path -> read_of main_cmd path
          | None -> unknown_of main_cmd)
      | "less" -> (
          match
            single_non_flag_operand tail
              [ "-p"; "-P"; "-x"; "-y"; "-z"; "-j"; "--pattern";
                "--prompt"; "--tabs"; "--shift"; "--jump-target" ]
          with
          | Some path -> read_of main_cmd path
          | None -> unknown_of main_cmd)
      | "more" -> (
          match single_non_flag_operand tail [] with
          | Some path -> read_of main_cmd path
          | None -> unknown_of main_cmd)
      | "head" ->
          let has_valid_n =
            match tail with
            | "-n" :: n :: _ -> String.for_all is_ascii_digit n
            | first :: _
              when starts_with ~prefix:"-n" first
                   && String.length first > 2 ->
                String.for_all is_ascii_digit
                  (String.sub first 2 (String.length first - 2))
            | _ -> false
          in
          let from_candidates =
            if has_valid_n then
              first_non_flag (numeric_flag_candidates tail)
            else None
          in
          (match from_candidates with
           | Some path -> read_of main_cmd path
           | None -> (
               match tail with
               | [ path ] when not (starts_with ~prefix:"-" path) ->
                   read_of main_cmd path
               | _ -> unknown_of main_cmd))
      | "tail" ->
          let valid_n n =
            let s =
              if starts_with ~prefix:"+" n then
                String.sub n 1 (String.length n - 1)
              else n
            in
            s <> "" && String.for_all is_ascii_digit s
          in
          let has_valid_n =
            match tail with
            | "-n" :: n :: _ -> valid_n n
            | first :: _
              when starts_with ~prefix:"-n" first
                   && String.length first > 2 ->
                valid_n
                  (String.sub first 2 (String.length first - 2))
            | _ -> false
          in
          let from_candidates =
            if has_valid_n then
              first_non_flag (tail_numeric_candidates tail)
            else None
          in
          (match from_candidates with
           | Some path -> read_of main_cmd path
           | None -> (
               match tail with
               | [ path ] when not (starts_with ~prefix:"-" path) ->
                   read_of main_cmd path
               | _ -> unknown_of main_cmd))
      | "awk" -> (
          match awk_data_file_operand tail with
          | Some path -> read_of main_cmd path
          | None -> unknown_of main_cmd)
      | "nl" -> (
          let candidates =
            skip_flag_values tail [ "-s"; "-w"; "-v"; "-i"; "-b" ]
          in
          match first_non_flag candidates with
          | Some path -> read_of main_cmd path
          | None -> unknown_of main_cmd)
      | "sed" -> (
          match sed_read_path tail with
          | Some path -> read_of main_cmd path
          | None -> unknown_of main_cmd)
      | _ when is_python_command head ->
          if python_walks_files tail then
            List_files { cmd = shlex_join main_cmd; path = None }
          else unknown_of main_cmd
      | _ -> unknown_of main_cmd)

(* is_abs_like / join_paths *)
let is_abs_like path =
  if starts_with ~prefix:"/" path then true
  else if
    String.length path >= 3
    && ((path.[0] >= 'a' && path.[0] <= 'z')
       || (path.[0] >= 'A' && path.[0] <= 'Z'))
    && path.[1] = ':' && path.[2] = '\\'
  then true
  else starts_with ~prefix:"\\\\" path

let join_paths base rel =
  if is_abs_like rel then rel
  else if base = "" then rel
  else if
    base.[String.length base - 1] = '/'
    || base.[String.length base - 1] = '\\'
  then base ^ rel
  else base ^ "/" ^ rel

let find_index pred lst =
  let rec go i = function
    | [] -> None
    | x :: rest -> if pred x then Some i else go (i + 1) rest
  in
  go 0 lst

(* simplify_once *)
let remove_at idx commands =
  List.filteri (fun i _ -> i <> idx) commands

let simplify_once commands =
  if List.length commands <= 1 then None
  else
    let first_is_echo =
      match commands with
      | Unknown { cmd } :: _ -> (
          match shlex_split cmd with
          | Some ("echo" :: _) -> true
          | _ -> false)
      | _ -> false
    in
    if first_is_echo then Some (List.tl commands)
    else
      let cd_idx =
        find_index
          (function
            | Unknown { cmd } -> (
                match shlex_split cmd with
                | Some ("cd" :: _) -> true
                | _ -> false)
            | _ -> false)
          commands
      in
      match cd_idx with
      | Some idx when List.length commands > idx + 1 ->
          Some (remove_at idx commands)
      | _ -> (
          let true_idx =
            find_index
              (function Unknown { cmd } -> cmd = "true" | _ -> false)
              commands
          in
          match true_idx with
          | Some idx -> Some (remove_at idx commands)
          | None -> (
              let nl_idx =
                find_index
                  (function
                    | Unknown { cmd } -> (
                        match shlex_split cmd with
                        | Some ("nl" :: rest) ->
                            List.for_all
                              (starts_with ~prefix:"-")
                              rest
                        | _ -> false)
                    | _ -> false)
                  commands
              in
              match nl_idx with
              | Some idx -> Some (remove_at idx commands)
              | None -> None))

let rec simplify_all commands =
  match simplify_once commands with
  | Some next -> simplify_all next
  | None -> commands

(* cd-tracking fold shared by impl and script drivers *)
let summarize_parts parts =
  let commands = ref [] in
  let cwd = ref None in
  List.iter
    (fun tokens ->
      match tokens with
      | "cd" :: tail -> (
          match cd_target tail with
          | Some dir ->
              cwd :=
                Some
                  (match !cwd with
                   | Some base -> join_paths base dir
                   | None -> dir)
          | None -> ())
      | _ ->
          let parsed = summarize_main_tokens tokens in
          let parsed =
            match (parsed, !cwd) with
            | Read { cmd; name; path }, Some base ->
                Read { cmd; name; path = join_paths base path }
            | other, _ -> other
          in
          commands := parsed :: !commands)
    parts;
  List.rev !commands

(* parse_shell_script *)
let parse_shell_script script =
  match L.parse_shell_script_into_commands script with
  | Some all_commands when all_commands <> [] ->
      let script_tokens =
        match shlex_split script with
        | Some tokens -> tokens
        | None -> [ script ]
      in
      let had_multiple_commands = List.length all_commands > 1 in
      let filtered = drop_small_formatting_commands all_commands in
      if filtered = [] then [ Unknown { cmd = script } ]
      else
        let commands = summarize_parts filtered in
        let commands =
          if List.length commands > 1 then
            let commands =
              List.filter
                (function
                  | Unknown { cmd } -> cmd <> "true" | _ -> true)
                commands
            in
            simplify_all commands
          else commands
        in
        if List.length commands = 1 then
          let had_connectors =
            had_multiple_commands
            || List.exists
                 (fun t -> t = "|" || t = "&&" || t = "||" || t = ";")
                 script_tokens
          in
          List.map
            (function
              | Read { name; cmd; path } ->
                  if had_connectors then
                    let has_pipe =
                      List.exists (fun t -> t = "|") script_tokens
                    in
                    let rec has_sed_n = function
                      | "sed" :: "-n" :: _ -> true
                      | _ :: rest -> has_sed_n rest
                      | [] -> false
                    in
                    if has_pipe && has_sed_n script_tokens then
                      Read { cmd = script; name; path }
                    else Read { cmd; name; path }
                  else
                    Read
                      { cmd = shlex_join script_tokens; name; path }
              | List_files { path; cmd } ->
                  if had_connectors then List_files { cmd; path }
                  else
                    List_files
                      { cmd = shlex_join script_tokens; path }
              | Search { query; path; cmd } ->
                  if had_connectors then Search { cmd; query; path }
                  else
                    Search
                      { cmd = shlex_join script_tokens; query; path }
              | other -> other)
            commands
        else commands
  | _ -> [ Unknown { cmd = script } ]

(* parse_shell_lc_commands *)
let parse_shell_lc_commands original =
  match D.extract_bash_command original with
  | None -> None
  | Some (_, script) -> Some (parse_shell_script script)

(* parse_command_impl *)
let rec parse_command_impl ~on_windows command =
  match parse_shell_lc_commands command with
  | Some commands -> commands
  | None -> (
      let powershell_command =
        match command with
        | shell :: rest when String.contains shell '\\' ->
            let base =
              let rec last_sep i acc =
                if i >= String.length shell then acc
                else if shell.[i] = '/' || shell.[i] = '\\' then
                  last_sep (i + 1) (i + 1)
                else last_sep (i + 1) acc
              in
              let start = last_sep 0 0 in
              String.sub shell start (String.length shell - start)
            in
            base :: rest
        | _ -> command
      in
      match
        extract_powershell_command ~on_windows powershell_command
      with
      | Some (_, script) ->
          let tokens = tokenize_powershell_command script in
          (match tokens with
           | "Get-Content" :: _ -> (
               match parse_command_impl ~on_windows tokens with
               | [ Read { name; path; _ } ] ->
                   [ Read { cmd = script; name; path } ]
               | _ -> [ Unknown { cmd = script } ])
           | _ -> [ Unknown { cmd = script } ])
      | None ->
          let normalized = normalize_tokens command in
          let parts =
            if contains_connectors normalized then
              split_on_connectors normalized
            else [ normalized ]
          in
          simplify_all (summarize_parts parts))

(* parse_command: dedupe consecutive, any Unknown collapses *)
let parse_command ~on_windows command =
  let parsed = parse_command_impl ~on_windows command in
  let deduped =
    List.fold_left
      (fun acc cmd ->
        match List.rev acc with
        | prev :: _ when prev = cmd -> acc
        | _ -> acc @ [ cmd ])
      [] parsed
  in
  if
    List.exists (function Unknown _ -> true | _ -> false) deduped
  then [ single_unknown_for_command ~on_windows command ]
  else deduped

let deepened_bodies =
  [ "parse_command::parse_command";
    "parse_command::parse_command_impl";
    "parse_command::simplify_once";
    "parse_command::parse_shell_lc_commands";
    "parse_command::parse_shell_script";
    "parse_command::summarize_main_tokens";
    "parse_command::is_abs_like"; "parse_command::join_paths" ]

let deepened_count = List.length deepened_bodies
