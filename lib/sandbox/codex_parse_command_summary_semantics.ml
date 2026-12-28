(* Completeness deepening round 17: shell-command summary
   parsing bodies. Semantic 1:1 transcription against upstream
   52baeae of files earlier rounds only reached through the
   differential-goldens registry (no sandbox module named them):
   - shell-command/src/parse_command.rs (2787; non-test bodies
     here: shlex_join, tokenize_powershell_command,
     extract_shell_command, simplify helpers, sed/grep/awk/
     python/cd/fd/find operand extraction, connector handling,
     small-formatting and xargs classification; summarize and
     the impl/script drivers are in the companion module);
   - shell-command/src/powershell.rs (291): UTF-8 prefix,
     extract_powershell_command, plain-command lowering entry,
     pwsh/powershell discovery order.
   Host effects enter as injected inputs: PATH resolution
   (which::which), the $PSHOME cmd probe and the
   "-Write-Output ok" availability probe; no process is spawned
   here. Windows path/PSHOME arms remain unverified on this
   Linux host (platform_verified = false; on_windows is a
   parameter). Approximations registered: shlex split/join
   reused copy-style from Codex_execpolicy (POSIX quoting);
   try_parse_shell + word-only sequence reused from
   Codex_shell_lowering's fail-closed scan; detect_shell_type
   reused from Codex_windows_unified_exec_shell;
   extract_bash_command from Codex_dangerous_command;
   try_parse_powershell_commands from Codex_shell_lowering.
   ococ overlap registered only: no ococ command-summary
   parser. *)

let platform_verified = false

module D = Codex_dangerous_command
module L = Codex_shell_lowering
module W = Codex_windows_unified_exec_shell

(* protocol/src/parse_command.rs ParsedCommand shape *)
type parsed_command =
  | Read of { cmd : string; name : string; path : string }
  | List_files of { cmd : string; path : string option }
  | Search of {
      cmd : string;
      query : string option;
      path : string option;
    }
  | Unknown of { cmd : string }

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let is_ascii_digit c = c >= '0' && c <= '9'
let all_ascii_digits s = s <> "" && String.for_all is_ascii_digit s

(* shlex_join: try_join fails only on a NUL byte upstream. *)
let shlex_join tokens =
  if List.exists (fun t -> String.contains t '\000') tokens then
    "<command included NUL byte>"
  else Codex_execpolicy.shlex_join tokens

let shlex_split = Codex_execpolicy.shlex_split

(* ---- powershell.rs ---- *)

let powershell_flags = [ "-nologo"; "-noprofile"; "-command"; "-c" ]

let utf8_output_prefix =
  "try { [Console]::OutputEncoding=[System.Text.Encoding]::UTF8 } \
   catch {}\n"

let is_powershell_shell ~on_windows shell =
  W.detect_shell_type ~windows:on_windows shell = Some W.Power_shell

(* extract_powershell_command *)
let extract_powershell_command ~on_windows command =
  let arr = Array.of_list command in
  let len = Array.length arr in
  if len < 3 then None
  else
    let shell = arr.(0) in
    if not (is_powershell_shell ~on_windows shell) then None
    else
      let rec go i =
        if i + 1 >= len then None
        else
          let flag = arr.(i) in
          if
            not
              (List.mem (String.lowercase_ascii flag) powershell_flags)
          then None
          else if
            eq_ignore_case flag "-Command"
            || eq_ignore_case flag "-c"
          then Some (shell, arr.(i + 1))
          else go (i + 1)
      in
      go 1

(* prefix_powershell_script_with_utf8 *)
let prefix_powershell_script_with_utf8 ~on_windows command =
  match extract_powershell_command ~on_windows command with
  | None -> command
  | Some (_, script) ->
      let trimmed =
        let n = String.length script in
        let rec skip i =
          if
            i < n
            && (script.[i] = ' ' || script.[i] = '\t'
              || script.[i] = '\n' || script.[i] = '\r')
          then skip (i + 1)
          else i
        in
        String.sub script (skip 0) (n - skip 0)
      in
      let script =
        if starts_with ~prefix:utf8_output_prefix trimmed then script
        else utf8_output_prefix ^ script
      in
      let rec drop_last = function
        | [] -> []
        | [ _ ] -> []
        | x :: rest -> x :: drop_last rest
      in
      drop_last command @ [ script ]

(* parse_powershell_command_into_plain_commands /
   parse_powershell_script_into_plain_commands *)
let parse_powershell_script_into_plain_commands script =
  L.try_parse_powershell_commands script

let parse_powershell_command_into_plain_commands ~on_windows command =
  match extract_powershell_command ~on_windows command with
  | None -> None
  | Some (_, script) -> L.try_parse_powershell_commands script

(* Discovery: which + availability probe injected.  AbsolutePathBuf
   construction fails on a relative resolved path upstream. *)
type powershell_discovery_ops = {
  which : string -> string option;
  is_available : string -> bool;
  pshome_probe : unit -> string option;
    (* cmd /C pwsh -NoProfile -Command $PSHOME, trimmed stdout on
       success; None on spawn failure / nonzero / empty *)
}

let is_absolute_path path =
  starts_with ~prefix:"/" path
  || (String.length path >= 3
     && path.[1] = ':'
     && (path.[2] = '\\' || path.[2] = '/')
     && ((path.[0] >= 'a' && path.[0] <= 'z')
        || (path.[0] >= 'A' && path.[0] <= 'Z')))
  || starts_with ~prefix:"\\\\" path

let resolve_against_base name base =
  if is_absolute_path name then name
  else if base = "" then name
  else
    let sep =
      if String.contains base '\\' && not (String.contains base '/')
      then "\\"
      else "/"
    in
    let trimmed =
      let n = String.length base in
      let rec cut i =
        if i > 0 && (base.[i - 1] = '/' || base.[i - 1] = '\\') then
          cut (i - 1)
        else i
      in
      String.sub base 0 (cut n)
    in
    trimmed ^ sep ^ name

let try_find_powershellish_executable_in_path ops candidates =
  List.find_map
    (fun candidate ->
      match ops.which candidate with
      | None -> None
      | Some resolved ->
          if not (ops.is_available resolved) then None
          else if is_absolute_path resolved then Some resolved
          else None)
    candidates

let try_find_powershell_executable_blocking ops =
  try_find_powershellish_executable_in_path ops [ "powershell.exe" ]

let try_find_pwsh_executable_blocking ops =
  let from_pshome =
    match ops.pshome_probe () with
    | None -> None
    | Some ps_home ->
        let candidate = resolve_against_base "pwsh.exe" ps_home in
        if ops.is_available candidate then Some candidate else None
  in
  match from_pshome with
  | Some _ as found -> found
  | None -> try_find_powershellish_executable_in_path ops [ "pwsh.exe" ]

(* is_powershellish_executable_available argv, verbatim *)
let powershell_availability_argv exe =
  [ exe; "-NoLogo"; "-NoProfile"; "-Command"; "Write-Output ok" ]

let pshome_probe_argv =
  [ "cmd"; "/C"; "pwsh"; "-NoProfile"; "-Command"; "$PSHOME" ]

(* ---- parse_command.rs entry helpers ---- *)

(* tokenize_powershell_command *)
let tokenize_powershell_command command =
  let normalized =
    String.map (fun c -> if c = '\\' then '/' else c) command
  in
  let tokens =
    match shlex_split normalized with
    | Some tokens -> tokens
    | None ->
        String.split_on_char ' ' normalized
        |> List.concat_map (String.split_on_char '\t')
        |> List.concat_map (String.split_on_char '\n')
        |> List.concat_map (String.split_on_char '\r')
        |> List.filter (fun s -> s <> "")
  in
  match tokens with
  | first :: rest
    when List.mem (String.lowercase_ascii first)
           [ "get-content"; "gc"; "type" ] ->
      if
        List.exists
          (fun argument -> not (contains_sub normalized argument))
          rest
      then []
      else "Get-Content" :: rest
  | _ -> tokens

(* extract_shell_command *)
let extract_shell_command ~on_windows command =
  match D.extract_bash_command command with
  | Some _ as found -> found
  | None -> extract_powershell_command ~on_windows command

let single_unknown_for_command ~on_windows command =
  match extract_shell_command ~on_windows command with
  | Some (_, shell_command) -> Unknown { cmd = shell_command }
  | None -> Unknown { cmd = shlex_join command }

(* ---- connector / operand helpers ---- *)

let is_connector t = t = "&&" || t = "||" || t = "|" || t = ";"

let contains_connectors tokens = List.exists is_connector tokens

let split_on_connectors tokens =
  let out = ref [] and cur = ref [] in
  List.iter
    (fun t ->
      if is_connector t then begin
        if !cur <> [] then begin
          out := List.rev !cur :: !out;
          cur := []
        end
      end
      else cur := t :: !cur)
    tokens;
  if !cur <> [] then out := List.rev !cur :: !out;
  List.rev !out

let trim_at_connector tokens =
  let rec go acc = function
    | [] -> List.rev acc
    | t :: _ when is_connector t -> List.rev acc
    | t :: rest -> go (t :: acc) rest
  in
  go [] tokens

(* normalize_tokens *)
let normalize_tokens cmd =
  match cmd with
  | first :: "|" :: rest when first = "yes" || first = "y" -> rest
  | first :: "|" :: rest when first = "no" || first = "n" -> rest
  | [ shell; flag; script ]
    when (shell = "bash" || shell = "zsh")
         && (flag = "-c" || flag = "-lc") -> (
      match shlex_split script with
      | Some tokens -> tokens
      | None -> cmd)
  | _ -> cmd

(* short_display_path *)
let short_display_path path =
  let normalized =
    String.map (fun c -> if c = '\\' then '/' else c) path
  in
  let trimmed =
    let n = String.length normalized in
    let rec cut i =
      if i > 0 && normalized.[i - 1] = '/' then cut (i - 1) else i
    in
    String.sub normalized 0 (cut n)
  in
  let parts =
    String.split_on_char '/' trimmed
    |> List.rev
    |> List.filter (fun p ->
           p <> "" && p <> "build" && p <> "dist"
           && p <> "node_modules" && p <> "src")
  in
  match parts with first :: _ -> first | [] -> trimmed

(* skip_flag_values *)
let skip_flag_values args flags_with_vals =
  let arr = Array.of_list args in
  let len = Array.length arr in
  let out = ref [] in
  let rec go i skip_next =
    if i >= len then ()
    else if skip_next then go (i + 1) false
    else
      let a = arr.(i) in
      if a = "--" then
        for j = i + 1 to len - 1 do
          out := arr.(j) :: !out
        done
      else if starts_with ~prefix:"--" a && String.contains a '=' then
        go (i + 1) false
      else if List.mem a flags_with_vals then
        go (i + 1) (i + 1 < len)
      else begin
        out := a :: !out;
        go (i + 1) false
      end
  in
  go 0 false;
  List.rev !out

(* positional_operands *)
let positional_operands args takes_value =
  let arr = Array.of_list args in
  let len = Array.length arr in
  let out = ref [] in
  let rec go i after_double_dash skip_next =
    if i >= len then ()
    else if skip_next then go (i + 1) after_double_dash false
    else
      let arg = arr.(i) in
      if after_double_dash then begin
        out := arg :: !out;
        go (i + 1) true false
      end
      else if arg = "--" then go (i + 1) true false
      else if starts_with ~prefix:"--" arg && String.contains arg '='
      then go (i + 1) false false
      else if takes_value arg then go (i + 1) false (i + 1 < len)
      else if starts_with ~prefix:"-" arg then go (i + 1) false false
      else begin
        out := arg :: !out;
        go (i + 1) false false
      end
  in
  go 0 false false;
  List.rev !out

let first_non_flag_operand args flags_with_vals =
  match
    positional_operands args (fun arg -> List.mem arg flags_with_vals)
  with
  | first :: _ -> Some first
  | [] -> None

let single_non_flag_operand args flags_with_vals =
  match
    positional_operands args (fun arg -> List.mem arg flags_with_vals)
  with
  | [ only ] -> Some only
  | _ -> None

(* parse_grep_like *)
let parse_grep_like main_cmd args =
  let args_no_connector = trim_at_connector args in
  let operands = ref [] in
  let pattern = ref None in
  let rec go after_double_dash = function
    | [] -> ()
    | arg :: rest ->
        if after_double_dash then begin
          operands := arg :: !operands;
          go true rest
        end
        else if arg = "--" then go true rest
        else if arg = "-e" || arg = "--regexp" || arg = "-f"
                || arg = "--file" then begin
          (match rest with
           | pat :: _ ->
               if !pattern = None then pattern := Some pat
           | [] -> ());
          go false (match rest with _ :: tail -> tail | [] -> [])
        end
        else if
          List.mem arg
            [ "-m"; "--max-count"; "-C"; "--context"; "-A";
              "--after-context"; "-B"; "--before-context" ]
        then go false (match rest with _ :: tail -> tail | [] -> [])
        else if starts_with ~prefix:"-" arg then go false rest
        else begin
          operands := arg :: !operands;
          go false rest
        end
  in
  go false args_no_connector;
  let operands = List.rev !operands in
  let has_pattern = !pattern <> None in
  let query =
    match !pattern with
    | Some _ as p -> p
    | None -> ( match operands with first :: _ -> Some first | [] -> None)
  in
  let path_index = if has_pattern then 0 else 1 in
  let path =
    match List.nth_opt operands path_index with
    | Some p -> Some (short_display_path p)
    | None -> None
  in
  Search { cmd = shlex_join main_cmd; query; path }

(* awk_data_file_operand *)
let awk_data_file_operand args =
  if args = [] then None
  else
    let args_no_connector = trim_at_connector args in
    let has_script_file =
      List.exists (fun a -> a = "-f" || a = "--file") args_no_connector
    in
    let candidates =
      skip_flag_values args_no_connector
        [ "-F"; "-v"; "-f"; "--field-separator"; "--assign"; "--file" ]
    in
    let non_flags =
      List.filter (fun a -> not (starts_with ~prefix:"-" a)) candidates
    in
    if has_script_file then
      match non_flags with first :: _ -> Some first | [] -> None
    else
      match non_flags with
      | _ :: second :: _ -> Some second
      | _ -> None

(* python_walks_files / is_python_command *)
let python_walks_files args =
  let args_no_connector = trim_at_connector args in
  let rec go = function
    | [] -> false
    | "-c" :: script :: _ ->
        List.exists (contains_sub script)
          [ "os.walk"; "os.listdir"; "os.scandir"; "glob.glob";
            "glob.iglob"; "pathlib.Path"; ".rglob(" ]
    | _ :: rest -> go rest
  in
  go args_no_connector

let is_python_command cmd =
  cmd = "python" || cmd = "python2" || cmd = "python3"
  || starts_with ~prefix:"python2." cmd
  || starts_with ~prefix:"python3." cmd

(* cd_target *)
let cd_target args =
  if args = [] then None
  else
    let arr = Array.of_list args in
    let len = Array.length arr in
    let rec go i target =
      if i >= len then target
      else
        let arg = arr.(i) in
        if arg = "--" then
          if i + 1 < len then Some arr.(i + 1) else None
        else if arg = "-L" || arg = "-P" then go (i + 1) target
        else if starts_with ~prefix:"-" arg then go (i + 1) target
        else go (i + 1) (Some arg)
    in
    go 0 None

(* is_pathish *)
let is_pathish s =
  s = "." || s = ".." || starts_with ~prefix:"./" s
  || starts_with ~prefix:"../" s || String.contains s '/'
  || String.contains s '\\'

(* parse_fd_query_and_path *)
let parse_fd_query_and_path tail =
  let args = trim_at_connector tail in
  let operands =
    positional_operands args (fun arg ->
        if starts_with ~prefix:"--" arg then
          let long = String.sub arg 2 (String.length arg - 2) in
          List.mem long
            [ "type"; "extension"; "exclude"; "max-depth"; "maxdepth";
              "min-depth"; "mindepth"; "exact-depth"; "search-path" ]
        else if starts_with ~prefix:"-" arg && String.length arg > 1
        then
          let short = String.sub arg 1 (String.length arg - 1) in
          let rec trim i =
            if
              i < String.length short
              && String.contains "HIusigFalLp01q" short.[i]
            then trim (i + 1)
            else i
          in
          let option =
            String.sub short (trim 0) (String.length short - trim 0)
          in
          List.mem option [ "d"; "t"; "e"; "E" ]
        else false)
  in
  match operands with
  | [ one ] ->
      if is_pathish one then (None, Some (short_display_path one))
      else (Some one, None)
  | q :: p :: _ -> (Some q, Some (short_display_path p))
  | [] -> (None, None)

(* parse_find_query_and_path *)
let parse_find_query_and_path tail =
  let args_no_connector = trim_at_connector tail in
  let path =
    List.find_opt
      (fun a ->
        (not (starts_with ~prefix:"-" a)) && a <> "!" && a <> "("
        && a <> ")")
      args_no_connector
    |> Option.map short_display_path
  in
  let rec query = function
    | [] -> None
    | a :: next :: _
      when a = "-name" || a = "-iname" || a = "-path" || a = "-regex" ->
        Some next
    | [ a ]
      when a = "-name" || a = "-iname" || a = "-path" || a = "-regex" ->
        None
    | _ :: rest -> query rest
  in
  (query args_no_connector, path)

(* ---- in-place / xargs / formatting classification ---- *)

let has_in_place_flag tokens =
  List.exists
    (fun token ->
      token = "-i" || starts_with ~prefix:"-i" token || token = "-pi"
      || starts_with ~prefix:"-pi" token || token = "--in-place"
      || starts_with ~prefix:"--in-place=" token)
    tokens

let sed_has_in_place_flag tokens =
  let rec go = function
    | [] -> false
    | "--" :: _ -> false
    | ("-e" | "-f" | "--expression" | "--file") :: _ :: rest -> go rest
    | ("-e" | "-f" | "--expression" | "--file") :: [] -> false
    | "--in-place" :: _ -> true
    | token :: _rest when starts_with ~prefix:"--in-place=" token -> true
    | token :: rest when starts_with ~prefix:"--" token -> go rest
    | token :: rest ->
        if not (starts_with ~prefix:"-" token) then go rest
        else
          let short = String.sub token 1 (String.length token - 1) in
          let n = String.length short in
          let rec scan i =
            if i >= n then `Continue
            else
              match short.[i] with
              | 'i' -> `Found
              | 'e' | 'f' ->
                  if i + 1 = n then `Skip_next else `Continue
              | _ -> scan (i + 1)
          in
          (match scan 0 with
           | `Found -> true
           | `Skip_next -> (
               match rest with _ :: tail -> go tail | [] -> false)
           | `Continue -> go rest)
  in
  go tokens

(* is_valid_sed_n_arg / sed_read_path *)
let is_valid_sed_n_arg = function
  | None -> false
  | Some s ->
      let n = String.length s in
      if n = 0 || s.[n - 1] <> 'p' then false
      else
        let core = String.sub s 0 (n - 1) in
        (match String.split_on_char ',' core with
         | [ num ] -> all_ascii_digits num
         | [ a; b ] -> all_ascii_digits a && all_ascii_digits b
         | _ -> false)

let sed_read_path args =
  let args_no_connector = trim_at_connector args in
  if
    sed_has_in_place_flag args_no_connector
    || not (List.exists (fun a -> a = "-n") args_no_connector)
  then None
  else
    let arr = Array.of_list args_no_connector in
    let len = Array.length arr in
    let rec scan i found =
      if i >= len then found
      else
        let arg = arr.(i) in
        if arg = "-e" || arg = "--expression" then
          scan (i + 2)
            (found
            || is_valid_sed_n_arg
                 (if i + 1 < len then Some arr.(i + 1) else None))
        else if arg = "-f" || arg = "--file" then scan (i + 2) found
        else scan (i + 1) found
    in
    let has_range_script =
      scan 0 false
      || List.exists
           (fun arg ->
             (not (starts_with ~prefix:"-" arg))
             && is_valid_sed_n_arg (Some arg))
           args_no_connector
    in
    if not has_range_script then None
    else
      let candidates =
        skip_flag_values args_no_connector
          [ "-e"; "-f"; "--expression"; "--file" ]
      in
      let non_flags =
        List.filter
          (fun a -> not (starts_with ~prefix:"-" a))
          candidates
      in
      match non_flags with
      | [] -> None
      | first :: rest when is_valid_sed_n_arg (Some first) -> (
          match rest with next :: _ -> Some next | [] -> None)
      | first :: _ -> Some first

(* xargs_subcommand / mutating classification *)
let xargs_subcommand tokens =
  match tokens with
  | "xargs" :: _ ->
      let arr = Array.of_list tokens in
      let len = Array.length arr in
      let rec go i =
        if i >= len then None
        else
          let token = arr.(i) in
          if token = "--" then
            if i + 1 < len then
              Some (List.init (len - i - 1) (fun j -> arr.(i + 1 + j)))
            else None
          else if not (starts_with ~prefix:"-" token) then
            Some (List.init (len - i) (fun j -> arr.(i + j)))
          else
            let takes_value =
              List.mem token [ "-E"; "-e"; "-I"; "-L"; "-n"; "-P"; "-s" ]
            in
            if takes_value && String.length token = 2 then go (i + 2)
            else go (i + 1)
      in
      go 1
  | _ -> None

let xargs_is_mutating_subcommand = function
  | [] -> false
  | head :: tail -> (
      match head with
      | "perl" | "ruby" -> has_in_place_flag tail
      | "sed" -> sed_has_in_place_flag tail
      | "rg" -> List.exists (fun t -> t = "--replace") tail
      | _ -> false)

let is_mutating_xargs_command tokens =
  match xargs_subcommand tokens with
  | Some sub -> xargs_is_mutating_subcommand sub
  | None -> false

(* is_small_formatting_command *)
let is_small_formatting_command tokens =
  match tokens with
  | [] -> false
  | cmd :: _ -> (
      match cmd with
      | "wc" | "tr" | "cut" | "sort" | "uniq" | "tee" | "column"
      | "yes" | "printf" ->
          true
      | "xargs" -> not (is_mutating_xargs_command tokens)
      | "awk" -> awk_data_file_operand (List.tl tokens) = None
      | "head" -> (
          match tokens with
          | [ _ ] -> true
          | [ _; arg ] -> starts_with ~prefix:"-" arg
          | [ _; flag; count ]
            when (flag = "-n" || flag = "-c")
                 && String.for_all is_ascii_digit count ->
              true
          | _ -> false)
      | "tail" -> (
          match tokens with
          | [ _ ] -> true
          | [ _; arg ] -> starts_with ~prefix:"-" arg
          | [ _; "-n"; count ]
            when String.for_all is_ascii_digit count
                 || (starts_with ~prefix:"+" count
                    && String.for_all is_ascii_digit
                         (String.sub count 1
                            (String.length count - 1))) ->
              true
          | [ _; "-c"; count ]
            when String.for_all is_ascii_digit count
                 || (starts_with ~prefix:"+" count
                    && String.for_all is_ascii_digit
                         (String.sub count 1
                            (String.length count - 1))) ->
              true
          | _ -> false)
      | "sed" ->
          let args = List.tl tokens in
          (not (sed_has_in_place_flag args)) && sed_read_path args = None
      | _ -> false)

let drop_small_formatting_commands commands =
  List.filter
    (fun tokens -> not (is_small_formatting_command tokens))
    commands

let deepened_bodies =
  [ "parse_command::shlex_join";
    "parse_command::tokenize_powershell_command";
    "parse_command::extract_shell_command";
    "parse_command::single_unknown_for_command";
    "parse_command::is_valid_sed_n_arg"; "parse_command::sed_read_path";
    "parse_command::normalize_tokens";
    "parse_command::contains_connectors";
    "parse_command::split_on_connectors";
    "parse_command::trim_at_connector";
    "parse_command::short_display_path";
    "parse_command::skip_flag_values";
    "parse_command::first_non_flag_operand";
    "parse_command::single_non_flag_operand";
    "parse_command::positional_operands";
    "parse_command::parse_grep_like";
    "parse_command::awk_data_file_operand";
    "parse_command::python_walks_files";
    "parse_command::is_python_command"; "parse_command::cd_target";
    "parse_command::is_pathish";
    "parse_command::parse_fd_query_and_path";
    "parse_command::parse_find_query_and_path";
    "parse_command::is_small_formatting_command";
    "parse_command::is_mutating_xargs_command";
    "parse_command::xargs_subcommand";
    "parse_command::xargs_is_mutating_subcommand";
    "parse_command::has_in_place_flag";
    "parse_command::sed_has_in_place_flag";
    "parse_command::drop_small_formatting_commands";
    "powershell::prefix_powershell_script_with_utf8";
    "powershell::extract_powershell_command";
    "powershell::parse_powershell_command_into_plain_commands";
    "powershell::parse_powershell_script_into_plain_commands";
    "powershell::try_find_powershell_executable_blocking";
    "powershell::try_find_pwsh_executable_blocking";
    "powershell::try_find_powershellish_executable_in_path";
    "powershell::is_powershellish_executable_available" ]

let deepened_count = List.length deepened_bodies
