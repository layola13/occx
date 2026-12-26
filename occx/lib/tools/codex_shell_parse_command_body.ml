(* Shell command exploration classification.  Upstream:
   shell-command/src/parse_command.rs (parse_command,
   parse_command_impl, parse_shell_script, summarize and
   helpers), protocol parse_command::ParsedCommand,
   bash.rs word-only lowering rules and powershell.rs
   extraction (via Codex_tree_sitter).  Semantic 1:1
   transcription; completeness round (2026-12-24).
   The tree-sitter CST producer is the registered grammar
   residual, so word-only lowering is implemented directly
   over the script text with the same acceptance rules
   (literal words/numbers, quoted strings, concatenations,
   &&/||/;/| only). *)

module Ts = Codex_tree_sitter
module Snapshot = Codex_shell_snapshot_body

type parsed_command =
  | Read of { cmd : string; name : string; path : string }
  | List_files of { cmd : string; path : string option }
  | Search of { cmd : string; query : string option; path : string option }
  | Unknown of { cmd : string }

let shlex_split = Snapshot.shlex_split

let shlex_join tokens =
  if List.exists (fun token -> String.contains token '\x00') tokens then
    "<command included NUL byte>"
  else
    String.concat " "
      (List.map
         (fun token -> Option.value (Snapshot.shlex_try_quote token) ~default:token)
         tokens)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let replace_char s from_char to_char =
  String.map (fun c -> if c = from_char then to_char else c) s

(* tokenize_powershell_command *)
let tokenize_powershell_command command =
  let normalized = replace_char command '\\' '/' in
  let tokens =
    match shlex_split normalized with
    | Some tokens -> tokens
    | None ->
        String.split_on_char ' ' normalized
        |> List.concat_map (String.split_on_char '\t')
        |> List.filter (fun token -> token <> "")
  in
  match tokens with
  | executable :: rest
    when List.mem (String.lowercase_ascii executable)
           [ "get-content"; "gc"; "type" ] ->
      if
        List.exists
          (fun argument -> not (contains_sub normalized argument))
          rest
      then []
      else "Get-Content" :: rest
  | _ -> tokens

(* extract_shell_command *)
let extract_shell_command command =
  match Ts.extract_bash_command command with
  | Some _ as found -> found
  | None -> Ts.extract_powershell_command command

(* ---- word-only bash lowering (bash.rs) ---- *)

let literal_word_ok word =
  word <> ""
  && word.[0] <> '='
  && not
       (String.exists
          (fun c ->
            List.mem c
              [ '{'; '}'; '*'; '?'; '['; ']'; '\\'; '~'; '^'; '#'; '$'; '`' ])
          word)

(* Tokenize a word-only script into commands; None rejects
   (expansions, redirects, parens, assignments, empty command
   positions, trailing operators). *)
let word_only_commands script =
  let n = String.length script in
  let commands = ref [] in
  let current = ref [] in
  let word = Buffer.create 16 in
  let word_started = ref false in
  let word_parts = ref 0 in
  let word_plain_chunk = ref false in
  (* set after &&/||/|: another command must follow (a
     newline may intervene, a ; or end of script may not) *)
  let expect_command = ref false in
  let failed = ref false in
  let all_digits text =
    text <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') text
  in
  let flush_word () =
    if !word_started then begin
      let text = Buffer.contents word in
      (* an empty concatenation (""'') is not a word upstream;
         a single empty quoted string is *)
      if !word_parts > 1 && text = "" then failed := true;
      (* command_name must be a plain word node upstream: a
         quoted, concatenated or number command name rejects *)
      if !current = [] && (not !word_plain_chunk || all_digits text)
      then failed := true;
      current := !current @ [ text ];
      Buffer.clear word;
      word_started := false;
      word_parts := 0;
      word_plain_chunk := false
    end
  in
  let flush_command () =
    flush_word ();
    if !current = [] then failed := true
    else begin
      commands := !commands @ [ !current ];
      current := []
    end
  in
  let begin_part plain =
    incr word_parts;
    if !word_parts = 1 then word_plain_chunk := plain
    else word_plain_chunk := false;
    word_started := true;
    expect_command := false
  in
  let rec go i =
    if !failed || i >= n then ()
    else
      let c = script.[i] in
      match c with
      | ' ' | '\t' | '\r' ->
          flush_word ();
          go (i + 1)
      | '\n' ->
          (* blank lines are separators, not empty commands;
             after &&/||/| a newline is a continuation *)
          if not !expect_command then begin
            flush_word ();
            if !current <> [] then begin
              commands := !commands @ [ !current ];
              current := []
            end
          end;
          go (i + 1)
      | ';' ->
          if !expect_command then failed := true
          else begin
            flush_command ();
            go (i + 1)
          end
      | '&' ->
          if i + 1 < n && script.[i + 1] = '&' then begin
            flush_command ();
            expect_command := true;
            go (i + 2)
          end
          else failed := true
      | '|' ->
          if i + 1 < n && script.[i + 1] = '|' then begin
            flush_command ();
            expect_command := true;
            go (i + 2)
          end
          else begin
            flush_command ();
            expect_command := true;
            go (i + 1)
          end
      | '\'' -> (
          match String.index_from_opt script (i + 1) '\'' with
          | None -> failed := true
          | Some closing ->
              begin_part false;
              Buffer.add_string word
                (String.sub script (i + 1) (closing - i - 1));
              go (closing + 1))
      | '"' -> (
          let rec scan j =
            if j >= n then None
            else if script.[j] = '"' then Some j
            else if
              script.[j] = '\\' && j + 1 < n
              && List.mem script.[j + 1] [ '$'; '`'; '"'; '\\'; '\n' ]
            then None
            else if script.[j] = '$' || script.[j] = '`' then None
            else scan (j + 1)
          in
          match scan (i + 1) with
          | None -> failed := true
          | Some closing ->
              begin_part false;
              Buffer.add_string word
                (String.sub script (i + 1) (closing - i - 1));
              go (closing + 1))
      | '(' | ')' | '<' | '>' | '`' | '$' -> failed := true
      | _ ->
          (* plain word run until a delimiter *)
          let rec run j =
            if j >= n then j
            else
              match script.[j] with
              | ' ' | '\t' | '\r' | '\n' | ';' | '&' | '|' | '\'' | '"'
              | '(' | ')' | '<' | '>' ->
                  j
              | _ -> run (j + 1)
          in
          let stop = run i in
          let chunk = String.sub script i (stop - i) in
          if not (literal_word_ok chunk) then failed := true
          else begin
            begin_part true;
            Buffer.add_string word chunk;
            go stop
          end
  in
  go 0;
  if !failed || !expect_command then None
  else begin
    flush_word ();
    if !failed then None
    else begin
      if !current <> [] then commands := !commands @ [ !current ];
      (* variable assignment prefix and empty positions reject *)
      if
        List.exists
          (function
            | [] -> true
            | first :: _ ->
                contains_sub first "="
                && (let eq = String.index first '=' in
                    eq > 0
                    && String.for_all
                         (fun c ->
                           (c >= 'a' && c <= 'z')
                           || (c >= 'A' && c <= 'Z')
                           || (c >= '0' && c <= '9')
                           || c = '_')
                         (String.sub first 0 eq)))
          !commands
      then None
      else Some !commands
    end
  end

let try_parse_word_only_commands_sequence script =
  word_only_commands script

(* bash.rs entry points over the direct text lowering (no
   host CST): parse_shell_script_into_commands and
   parse_shell_lc_plain_commands. *)
let parse_shell_script_into_commands_direct script =
  word_only_commands script

let parse_shell_lc_plain_commands_direct command =
  match Ts.extract_bash_command command with
  | None -> None
  | Some (_, script) -> word_only_commands script

(* ---- helpers ---- *)

let is_connector token =
  token = "&&" || token = "||" || token = "|" || token = ";"

let contains_connectors tokens = List.exists is_connector tokens

let split_on_connectors tokens =
  let rec go current acc = function
    | [] -> List.rev (if current = [] then acc else List.rev current :: acc)
    | token :: rest ->
        if is_connector token then
          go [] (if current = [] then acc else List.rev current :: acc) rest
        else go (token :: current) acc rest
  in
  go [] [] tokens

let trim_at_connector tokens =
  let rec go acc = function
    | [] -> List.rev acc
    | token :: _ when is_connector token -> List.rev acc
    | token :: rest -> go (token :: acc) rest
  in
  go [] tokens

let short_display_path path =
  let normalized = replace_char path '\\' '/' in
  let rec trim_end s =
    if ends_with "/" s && s <> "" then
      trim_end (String.sub s 0 (String.length s - 1))
    else s
  in
  let trimmed = trim_end normalized in
  let parts =
    String.split_on_char '/' trimmed
    |> List.rev
    |> List.filter (fun part ->
           part <> "" && part <> "build" && part <> "dist"
           && part <> "node_modules" && part <> "src")
  in
  match parts with part :: _ -> part | [] -> trimmed

let skip_flag_values args flags_with_vals =
  let rec go skip_next acc = function
    | [] -> List.rev acc
    | arg :: rest ->
        if skip_next then go false acc rest
        else if arg = "--" then List.rev acc @ rest
        else if starts_with "--" arg && String.contains arg '=' then
          go false acc rest
        else if List.mem arg flags_with_vals then
          go (rest <> []) acc rest
        else go false (arg :: acc) rest
  in
  go false [] args

let positional_operands args takes_value =
  let rec go after_double_dash skip_next acc = function
    | [] -> List.rev acc
    | arg :: rest ->
        if skip_next then go after_double_dash false acc rest
        else if after_double_dash then
          go true false (arg :: acc) rest
        else if arg = "--" then go true false acc rest
        else if starts_with "--" arg && String.contains arg '=' then
          go false false acc rest
        else if takes_value arg then
          go false (rest <> []) acc rest
        else if starts_with "-" arg then go false false acc rest
        else go false false (arg :: acc) rest
  in
  go false false [] args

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
  | [ single ] -> Some single
  | _ -> None

let is_abs_like path =
  starts_with "/" path
  ||
  (String.length path >= 3
   && path.[1] = ':' && path.[2] = '\\'
   && ((path.[0] >= 'a' && path.[0] <= 'z')
       || (path.[0] >= 'A' && path.[0] <= 'Z')))
  || starts_with "\\\\" path

let join_paths base rel =
  if is_abs_like rel then rel
  else if base = "" then rel
  else if ends_with "/" base then base ^ rel
  else base ^ "/" ^ rel

let cd_target args =
  let rec go target = function
    | [] -> target
    | "--" :: rest -> ( match rest with next :: _ -> Some next | [] -> None)
    | arg :: rest ->
        if starts_with "-" arg then go target rest
        else go (Some arg) rest
  in
  go None args

let is_pathish s =
  s = "." || s = ".." || starts_with "./" s || starts_with "../" s
  || String.contains s '/' || String.contains s '\\'

let all_digits s =
  s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s

let is_valid_sed_n_arg = function
  | None -> false
  | Some s -> (
      if not (ends_with "p" s) then false
      else
        let core = String.sub s 0 (String.length s - 1) in
        match String.split_on_char ',' core with
        | [ num ] -> all_digits num
        | [ a; b ] -> all_digits a && all_digits b
        | _ -> false)

let sed_has_in_place_flag tokens =
  let rec go = function
    | [] -> false
    | "--" :: _ -> false
    | ("-e" | "-f" | "--expression" | "--file") :: _ :: rest -> go rest
    | ("-e" | "-f" | "--expression" | "--file") :: [] -> false
    | "--in-place" :: _ -> true
    | token :: rest ->
        if starts_with "--in-place=" token then true
        else if starts_with "--" token then go rest
        else if starts_with "-" token && String.length token > 1 then
          let short = String.sub token 1 (String.length token - 1) in
          let rec scan i =
            if i >= String.length short then go rest
            else
              match short.[i] with
              | 'i' -> true
              | 'e' | 'f' ->
                  if i = String.length short - 1 then
                    match rest with _ :: tl -> go tl | [] -> false
                  else go rest
              | _ -> scan (i + 1)
          in
          scan 0
        else go rest
  in
  go tokens

let has_in_place_flag tokens =
  List.exists
    (fun token ->
      token = "-i" || starts_with "-i" token || token = "-pi"
      || starts_with "-pi" token || token = "--in-place"
      || starts_with "--in-place=" token)
    tokens

let sed_read_path args =
  let args = trim_at_connector args in
  if sed_has_in_place_flag args || not (List.mem "-n" args) then None
  else
    let rec scan has_range = function
      | [] -> has_range
      | ("-e" | "--expression") :: next :: rest ->
          scan (has_range || is_valid_sed_n_arg (Some next)) rest
      | ("-f" | "--file") :: _ :: rest -> scan has_range rest
      | _ :: rest -> scan has_range rest
    in
    let has_range =
      scan false args
      || List.exists
           (fun arg ->
             (not (starts_with "-" arg)) && is_valid_sed_n_arg (Some arg))
           args
    in
    if not has_range then None
    else
      let non_flags =
        skip_flag_values args [ "-e"; "-f"; "--expression"; "--file" ]
        |> List.filter (fun arg -> not (starts_with "-" arg))
      in
      match non_flags with
      | [] -> None
      | first :: rest ->
          if is_valid_sed_n_arg (Some first) then
            match rest with next :: _ -> Some next | [] -> None
          else Some first

let parse_grep_like main_cmd args =
  let args = trim_at_connector args in
  let rec go pattern operands after_double_dash = function
    | [] -> (pattern, List.rev operands)
    | arg :: rest ->
        if after_double_dash then
          go pattern (arg :: operands) true rest
        else if arg = "--" then go pattern operands true rest
        else
          match arg with
          | "-e" | "--regexp" | "-f" | "--file" -> (
              match rest with
              | next :: tl ->
                  go
                    (if pattern = None then Some next else pattern)
                    operands false tl
              | [] -> go pattern operands false [])
          | "-m" | "--max-count" | "-C" | "--context" | "-A"
          | "--after-context" | "-B" | "--before-context" -> (
              match rest with
              | _ :: tl -> go pattern operands false tl
              | [] -> go pattern operands false [])
          | _ ->
              if starts_with "-" arg then go pattern operands false rest
              else go pattern (arg :: operands) false rest
  in
  let pattern, operands = go None [] false args in
  let query =
    match pattern with
    | Some _ as found -> found
    | None -> ( match operands with first :: _ -> Some first | [] -> None)
  in
  let path_index = if pattern <> None then 0 else 1 in
  let path =
    match List.nth_opt operands path_index with
    | Some path -> Some (short_display_path path)
    | None -> None
  in
  Search { cmd = shlex_join main_cmd; query; path }

let awk_data_file_operand args =
  if args = [] then None
  else
    let args = trim_at_connector args in
    let has_script_file =
      List.exists (fun arg -> arg = "-f" || arg = "--file") args
    in
    let non_flags =
      skip_flag_values args
        [ "-F"; "-v"; "-f"; "--field-separator"; "--assign"; "--file" ]
      |> List.filter (fun arg -> not (starts_with "-" arg))
    in
    if has_script_file then
      match non_flags with first :: _ -> Some first | [] -> None
    else
      match non_flags with _ :: second :: _ -> Some second | _ -> None

let python_walks_files args =
  let args = trim_at_connector args in
  let rec go = function
    | "-c" :: script :: _ ->
        List.exists (contains_sub script)
          [
            "os.walk"; "os.listdir"; "os.scandir"; "glob.glob";
            "glob.iglob"; "pathlib.Path"; ".rglob(";
          ]
    | _ :: rest -> go rest
    | [] -> false
  in
  go args

let is_python_command cmd =
  cmd = "python" || cmd = "python2" || cmd = "python3"
  || starts_with "python2." cmd || starts_with "python3." cmd

let parse_fd_query_and_path tail =
  let args = trim_at_connector tail in
  let operands =
    positional_operands args (fun arg ->
        if starts_with "--" arg then
          List.mem
            (String.sub arg 2 (String.length arg - 2))
            [
              "type"; "extension"; "exclude"; "max-depth"; "maxdepth";
              "min-depth"; "mindepth"; "exact-depth"; "search-path";
            ]
        else if starts_with "-" arg then
          let short = String.sub arg 1 (String.length arg - 1) in
          let rec trim i =
            if
              i < String.length short
              && String.contains "HIusigFalLp01q" short.[i]
            then trim (i + 1)
            else String.sub short i (String.length short - i)
          in
          List.mem (trim 0) [ "d"; "t"; "e"; "E" ]
        else false)
  in
  match operands with
  | [ one ] ->
      if is_pathish one then (None, Some (short_display_path one))
      else (Some one, None)
  | query :: path :: _ -> (Some query, Some (short_display_path path))
  | [] -> (None, None)

let parse_find_query_and_path tail =
  let args = trim_at_connector tail in
  let path =
    List.find_opt
      (fun arg ->
        (not (starts_with "-" arg)) && arg <> "!" && arg <> "(" && arg <> ")")
      args
    |> Option.map short_display_path
  in
  let rec find_query = function
    | ("-name" | "-iname" | "-path" | "-regex") :: next :: _ -> Some next
    | _ :: rest -> find_query rest
    | [] -> None
  in
  (find_query args, path)

let xargs_subcommand tokens =
  match tokens with
  | "xargs" :: rest ->
      let rec go = function
        | [] -> None
        | "--" :: rest -> if rest = [] then None else Some rest
        | token :: rest ->
            if not (starts_with "-" token) then Some (token :: rest)
            else if
              List.mem token [ "-E"; "-e"; "-I"; "-L"; "-n"; "-P"; "-s" ]
              && String.length token = 2
            then match rest with _ :: tl -> go tl | [] -> None
            else go rest
      in
      go rest
  | _ -> None

let xargs_is_mutating_subcommand = function
  | ("perl" | "ruby") :: tail -> has_in_place_flag tail
  | "sed" :: tail -> sed_has_in_place_flag tail
  | "rg" :: tail -> List.mem "--replace" tail
  | _ -> false

let is_mutating_xargs_command tokens =
  match xargs_subcommand tokens with
  | Some subcommand -> xargs_is_mutating_subcommand subcommand
  | None -> false

let is_small_formatting_command tokens =
  match tokens with
  | [] -> false
  | cmd :: _ -> (
      match cmd with
      | "wc" | "tr" | "cut" | "sort" | "uniq" | "tee" | "column" | "yes"
      | "printf" ->
          true
      | "xargs" -> not (is_mutating_xargs_command tokens)
      | "awk" -> awk_data_file_operand (List.tl tokens) = None
      | "head" -> (
          match tokens with
          | [ _ ] -> true
          | [ _; arg ] -> starts_with "-" arg
          | [ _; flag; count ] ->
              (flag = "-n" || flag = "-c") && all_digits count
          | _ -> false)
      | "tail" -> (
          match tokens with
          | [ _ ] -> true
          | [ _; arg ] -> starts_with "-" arg
          | [ _; flag; count ] ->
              (flag = "-n" || flag = "-c")
              && (all_digits count
                  || (starts_with "+" count
                      && all_digits
                           (String.sub count 1 (String.length count - 1))))
          | _ -> false)
      | "sed" ->
          let args = List.tl tokens in
          (not (sed_has_in_place_flag args)) && sed_read_path args = None
      | _ -> false)

let drop_small_formatting_commands commands =
  List.filter (fun tokens -> not (is_small_formatting_command tokens)) commands

let read_of_path main_cmd path =
  Read
    { cmd = shlex_join main_cmd; name = short_display_path path; path }

let unknown_of main_cmd = Unknown { cmd = shlex_join main_cmd }

let summarize_main_tokens main_cmd =
  match main_cmd with
  | [] -> unknown_of main_cmd
  | head :: tail -> (
      match head with
      | "ls" | "eza" | "exa" ->
          let flags =
            if head = "ls" then
              [
                "-I"; "-w"; "--block-size"; "--format"; "--time-style";
                "--color"; "--quoting-style";
              ]
            else
              [
                "-I"; "--ignore-glob"; "--color"; "--sort"; "--time-style";
                "--time";
              ]
          in
          List_files
            {
              cmd = shlex_join main_cmd;
              path =
                Option.map short_display_path
                  (first_non_flag_operand tail flags);
            }
      | "tree" ->
          List_files
            {
              cmd = shlex_join main_cmd;
              path =
                Option.map short_display_path
                  (first_non_flag_operand tail
                     [ "-L"; "-P"; "-I"; "--charset"; "--filelimit"; "--sort" ]);
            }
      | "du" ->
          List_files
            {
              cmd = shlex_join main_cmd;
              path =
                Option.map short_display_path
                  (first_non_flag_operand tail
                     [
                       "-d"; "--max-depth"; "-B"; "--block-size"; "--exclude";
                       "--time-style";
                     ]);
            }
      | "rg" | "rga" | "ripgrep-all" ->
          let args = trim_at_connector tail in
          let has_files_flag = List.mem "--files" args in
          let non_flags =
            skip_flag_values args
              [
                "-g"; "--glob"; "--iglob"; "-t"; "--type"; "--type-add";
                "--type-not"; "-m"; "--max-count"; "-A"; "-B"; "-C";
                "--context"; "--max-depth";
              ]
            |> List.filter (fun arg -> not (starts_with "-" arg))
          in
          if has_files_flag then
            List_files
              {
                cmd = shlex_join main_cmd;
                path =
                  (match non_flags with
                   | first :: _ -> Some (short_display_path first)
                   | [] -> None);
              }
          else
            Search
              {
                cmd = shlex_join main_cmd;
                query =
                  (match non_flags with first :: _ -> Some first | [] -> None);
                path =
                  (match non_flags with
                   | _ :: second :: _ -> Some (short_display_path second)
                   | _ -> None);
              }
      | "git" -> (
          match tail with
          | "grep" :: sub_tail -> parse_grep_like main_cmd sub_tail
          | "ls-files" :: sub_tail ->
              List_files
                {
                  cmd = shlex_join main_cmd;
                  path =
                    Option.map short_display_path
                      (first_non_flag_operand sub_tail
                         [
                           "--exclude"; "--exclude-from";
                           "--pathspec-from-file";
                         ]);
                }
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
          let args = trim_at_connector tail in
          let non_flags =
            skip_flag_values args
              [
                "-G"; "-g"; "--file-search-regex"; "--ignore-dir";
                "--ignore-file"; "--path-to-ignore";
              ]
            |> List.filter (fun arg -> not (starts_with "-" arg))
          in
          Search
            {
              cmd = shlex_join main_cmd;
              query =
                (match non_flags with first :: _ -> Some first | [] -> None);
              path =
                (match non_flags with
                 | _ :: second :: _ -> Some (short_display_path second)
                 | _ -> None);
            }
      | "cat" -> (
          match single_non_flag_operand tail [] with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | _ when String.lowercase_ascii head = "get-content" -> (
          let path =
            if
              List.for_all
                (fun argument ->
                  (not (starts_with "-" argument))
                  || List.exists
                       (fun flag ->
                         String.lowercase_ascii argument
                         = String.lowercase_ascii flag)
                       [ "-Raw"; "-Path"; "-LiteralPath" ])
                tail
            then single_non_flag_operand tail []
            else None
          in
          let path =
            (fun predicate -> function
              | Some value when predicate value -> Some value
              | _ -> None)
              (fun path ->
                path <> "" && not (starts_with "-" path)
                && String.for_all
                     (fun c ->
                       (c >= 'a' && c <= 'z')
                       || (c >= 'A' && c <= 'Z')
                       || (c >= '0' && c <= '9')
                       || c >= '\x80'
                       || List.mem c [ ' '; '/'; '\\'; '.'; '-'; '_'; ':' ])
                     path)
              path
          in
          match path with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | "bat" | "batcat" -> (
          match
            single_non_flag_operand tail
              [
                "--theme"; "--language"; "--style"; "--terminal-width";
                "--tabs"; "--line-range"; "--map-syntax";
              ]
          with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | "less" -> (
          match
            single_non_flag_operand tail
              [
                "-p"; "-P"; "-x"; "-y"; "-z"; "-j"; "--pattern"; "--prompt";
                "--tabs"; "--shift"; "--jump-target";
              ]
          with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | "more" -> (
          match single_non_flag_operand tail [] with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | "head" | "tail" ->
          let valid_count count =
            if head = "head" then all_digits count
            else
              let stripped =
                if starts_with "+" count then
                  String.sub count 1 (String.length count - 1)
                else count
              in
              all_digits stripped
          in
          let has_valid_n =
            match tail with
            | "-n" :: count :: _ -> valid_count count
            | first :: _ when starts_with "-n" first ->
                valid_count (String.sub first 2 (String.length first - 2))
            | _ -> false
          in
          let from_candidates =
            if not has_valid_n then None
            else
              let candidates =
                match tail with
                | "-n" :: count :: rest when valid_count count -> rest
                | _ -> tail
              in
              List.find_opt (fun arg -> not (starts_with "-" arg)) candidates
          in
          (match from_candidates with
           | Some path -> read_of_path main_cmd path
           | None -> (
               match tail with
               | [ path ] when not (starts_with "-" path) ->
                   read_of_path main_cmd path
               | _ -> unknown_of main_cmd))
      | "awk" -> (
          match awk_data_file_operand tail with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | "nl" -> (
          let candidates =
            skip_flag_values tail [ "-s"; "-w"; "-v"; "-i"; "-b" ]
          in
          match
            List.find_opt (fun arg -> not (starts_with "-" arg)) candidates
          with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | "sed" -> (
          match sed_read_path tail with
          | Some path -> read_of_path main_cmd path
          | None -> unknown_of main_cmd)
      | _ when is_python_command head ->
          if python_walks_files tail then
            List_files { cmd = shlex_join main_cmd; path = None }
          else unknown_of main_cmd
      | _ -> unknown_of main_cmd)

let simplify_once commands =
  if List.length commands <= 1 then None
  else
    let first_token_is name = function
      | Unknown { cmd } -> (
          match shlex_split cmd with
          | Some (first :: _) -> first = name
          | _ -> false)
      | _ -> false
    in
    let remove_at index =
      List.filteri (fun i _ -> i <> index) commands
    in
    let position predicate =
      let rec go i = function
        | [] -> None
        | command :: rest ->
            if predicate command then Some i else go (i + 1) rest
      in
      go 0 commands
    in
    match commands with
    | first :: _ when first_token_is "echo" first ->
        Some (List.tl commands)
    | _ -> (
        match position (first_token_is "cd") with
        | Some index when List.length commands > index + 1 ->
            Some (remove_at index)
        | _ -> (
            match
              position (function
                | Unknown { cmd } -> cmd = "true"
                | _ -> false)
            with
            | Some index -> Some (remove_at index)
            | None -> (
                match
                  position (function
                    | Unknown { cmd } -> (
                        match shlex_split cmd with
                        | Some ("nl" :: rest) ->
                            List.for_all (starts_with "-") rest
                        | _ -> false)
                    | _ -> false)
                with
                | Some index -> Some (remove_at index)
                | None -> None)))

let rec simplify commands =
  match simplify_once commands with
  | Some next -> simplify next
  | None -> commands

let apply_cwd cwd parsed =
  match (cwd, parsed) with
  | Some base, Read { cmd; name; path } ->
      Read { cmd; name; path = join_paths base path }
  | _ -> parsed

let parse_shell_script script =
  match word_only_commands script with
  | Some (_ :: _ as all_commands) ->
      let script_tokens =
        match shlex_split script with
        | Some tokens -> tokens
        | None -> [ script ]
      in
      let had_multiple_commands = List.length all_commands > 1 in
      let filtered = drop_small_formatting_commands all_commands in
      if filtered = [] then [ Unknown { cmd = script } ]
      else
        let rec go cwd acc = function
          | [] -> List.rev acc
          | ("cd" :: tail) :: rest ->
              let cwd =
                match cd_target tail with
                | Some dir ->
                    Some
                      (match cwd with
                       | Some base -> join_paths base dir
                       | None -> dir)
                | None -> cwd
              in
              go cwd acc rest
          | tokens :: rest ->
              go cwd (apply_cwd cwd (summarize_main_tokens tokens) :: acc)
                rest
        in
        let commands = go None [] filtered in
        let commands =
          if List.length commands > 1 then
            simplify
              (List.filter
                 (function Unknown { cmd } -> cmd <> "true" | _ -> true)
                 commands)
          else commands
        in
        (match commands with
         | [ single ] ->
             let had_connectors =
               had_multiple_commands
               || List.exists is_connector script_tokens
             in
             [
               (match single with
                | Read { cmd; name; path } ->
                    if had_connectors then
                      let has_pipe = List.mem "|" script_tokens in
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
                | List_files { cmd; path } ->
                    if had_connectors then List_files { cmd; path }
                    else
                      List_files
                        { cmd = shlex_join script_tokens; path }
                | Search { cmd; query; path } ->
                    if had_connectors then Search { cmd; query; path }
                    else
                      Search
                        { cmd = shlex_join script_tokens; query; path }
                | other -> other);
             ]
         | _ -> commands)
  | _ -> [ Unknown { cmd = script } ]

let normalize_tokens cmd =
  match cmd with
  | ("yes" | "y") :: "|" :: rest -> rest
  | ("no" | "n") :: "|" :: rest -> rest
  | [ shell; flag; script ]
    when (shell = "bash" || shell = "zsh")
         && (flag = "-c" || flag = "-lc") -> (
      match shlex_split script with
      | Some tokens -> tokens
      | None -> cmd)
  | _ -> cmd

let rec parse_command_impl command =
  match Ts.extract_bash_command command with
  | Some (_, script) -> parse_shell_script script
  | None -> (
      let powershell_command =
        match command with
        | shell :: rest when String.contains shell '\\' ->
            let base =
              match String.rindex_opt shell '\\' with
              | Some i ->
                  String.sub shell (i + 1) (String.length shell - i - 1)
              | None -> shell
            in
            let base =
              match String.rindex_opt base '/' with
              | Some i ->
                  String.sub base (i + 1) (String.length base - i - 1)
              | None -> base
            in
            base :: rest
        | _ -> command
      in
      match Ts.extract_powershell_command powershell_command with
      | Some (_, script) -> (
          let tokens = tokenize_powershell_command script in
          match tokens with
          | "Get-Content" :: _ -> (
              match parse_command_impl tokens with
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
          let rec go cwd acc = function
            | [] -> List.rev acc
            | ("cd" :: tail) :: rest ->
                let cwd =
                  match cd_target tail with
                  | Some dir ->
                      Some
                        (match cwd with
                         | Some base -> join_paths base dir
                         | None -> dir)
                  | None -> cwd
                in
                go cwd acc rest
            | tokens :: rest ->
                go cwd
                  (apply_cwd cwd (summarize_main_tokens tokens) :: acc)
                  rest
          in
          simplify (go None [] parts))

let single_unknown_for_command command =
  match extract_shell_command command with
  | Some (_, shell_command) -> Unknown { cmd = shell_command }
  | None -> Unknown { cmd = shlex_join command }

let parse_command command =
  let parsed = parse_command_impl command in
  let deduped =
    List.fold_left
      (fun acc command ->
        match List.rev acc with
        | previous :: _ when previous = command -> acc
        | _ -> acc @ [ command ])
      [] parsed
  in
  if
    List.exists
      (function Unknown _ -> true | _ -> false)
      deduped
  then [ single_unknown_for_command command ]
  else deduped
