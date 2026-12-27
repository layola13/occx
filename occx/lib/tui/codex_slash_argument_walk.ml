(* Remaining tui long-tail surface semantics, round 6:
   the two cursor walks left at guard level in round 5.
   Upstream: bottom_pane/chat_composer/slash_argument/
   named.rs (named-setting target probe scan, full
   used/pending/positional walk), slash_argument/
   mcp.rs (MCP server target range walk, environment
   scoping, hidden-login collapsed detection),
   slash_command_settings.rs (for_command/value_choices
   tables the walks consult).
   ococ reuse: shlex split via Codex_slash_prompt_args
   (round 5); editor/atomic ranges are tui_input
   shapes (header-named, no dune dep per CONTRACT
   section 6). All indices are byte offsets, matching
   upstream Range<usize> on the draft line. *)

(* ---- byte-string helpers ---- *)

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let contains_char s chars = String.exists (fun c -> List.mem c chars) s

let find_char_from s start chars =
  let rec go i =
    if i >= String.length s then None
    else if List.mem s.[i] chars then Some i
    else go (i + 1)
  in
  go start

let rfind_char s lo hi chars =
  (* search s[lo..hi) from the right *)
  let rec go i =
    if i < lo then None
    else if List.mem s.[i] chars then Some i
    else go (i - 1)
  in
  go (hi - 1)

let sub s a b = String.sub s a (b - a)
let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b' || c = '\x0c'

let trim_start s =
  let rec go i =
    if i < String.length s && is_ws s.[i] then go (i + 1) else i
  in
  let i = go 0 in
  String.sub s i (String.length s - i)

let trim_end s =
  let rec go i =
    if i > 0 && is_ws s.[i - 1] then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

let trim s = trim_end (trim_start s)

let split_once_char s chars =
  match find_char_from s 0 chars with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

(* ---- slash_command_settings.rs ---- *)

type command = Model | Permissions | Title | Statusline | Mcp | Other_command

type settings = {
  values : string list;
  switches : string list;
  booleans : string list;
}

let settings_for_command = function
  | Model -> { values = [ "--reasoning"; "--speed" ]; switches = []; booleans = [] }
  | Permissions ->
      { values = [ "--approval-policy"; "--reviewer" ]; switches = []; booleans = [] }
  | Title -> { values = []; switches = [ "--clear" ]; booleans = [] }
  | Statusline ->
      { values = []; switches = [ "--clear" ]; booleans = [ "colors" ] }
  | Mcp -> { values = [ "--environment" ]; switches = []; booleans = [] }
  | Other_command -> { values = []; switches = []; booleans = [] }

let value_choices command name =
  match (command, name) with
  | Permissions, "--approval-policy" -> [ "untrusted"; "on-request"; "never" ]
  | Permissions, "--reviewer" -> [ "user"; "auto_review" ]
  | _ -> []

(* ---- named.rs target ---- *)

let probe = "__codex_completion_probe__"

let option_names settings used =
  let names = settings.values @ settings.switches in
  let names =
    List.fold_left
      (fun acc boolean ->
        let positive = "--" ^ boolean in
        let negative = "--no-" ^ boolean in
        if List.mem positive used || List.mem negative used then acc
        else acc @ [ positive; negative ])
      names settings.booleans
  in
  let names = List.filter (fun n -> not (List.mem n used)) names in
  if names = [] then None else Some names

(* Full probe scan. Returns (range, choices).
   Steps upstream: token = whitespace-delimited word
   around cursor within args; '#' comment or quote/
   backslash in the editable part (up to '=' when
   cursor is before it) rejects; probe word appended
   to the prefix must survive shlex split as the last
   word with the prefix word count unchanged (rejects
   inside quotes, escaped whitespace, comments);
   Mcp requires a case-insensitive "login" subcommand
   as first prefix word, which is then removed; tail
   words after the token, "--" terminator bounds the
   scan; token "--" with a non-empty tail rejects.
   Used/pending/positional scan runs over prefix words
   then tail-before-terminator independently (the
   edited token may itself be a pending value):
   a pending value consumes the next non-"--" word,
   "--" anywhere in the scan rejects, "--name[=..]"
   records used and arms pending for value settings
   without inline value, first bare word is the
   positional. Positional falls back to the word
   after the terminator; Title/Statusline with a
   positional mark "--clear" used. *)
let named_target ~line ~cursor ~args_start ~command ~model_speeds =
  let settings = settings_for_command command in
  if settings.values = [] && settings.switches = [] && settings.booleans = []
  then None
  else
    let start =
      match rfind_char line args_start cursor [ ' '; '\t'; '\n' ] with
      | Some i -> i + 1
      | None -> args_start
    in
    let end_ =
      match find_char_from line cursor [ ' '; '\t'; '\n' ] with
      | Some i -> i
      | None -> String.length line
    in
    let token = sub line start end_ in
    let editable_end =
      match String.index_opt token '=' with
      | Some i when cursor <= start + i -> i
      | _ -> String.length token
    in
    if
      starts_with token "#"
      || contains_char (String.sub token 0 editable_end) [ '\''; '"'; '\\' ]
    then None
    else
      let prefix = sub line args_start start in
      match
        ( Codex_slash_prompt_args.shlex_split (prefix ^ probe),
          Codex_slash_prompt_args.shlex_split prefix )
      with
      | Some probe_words, Some prefix_words
        when probe_words <> []
             && List.nth probe_words (List.length probe_words - 1) = probe
             && List.length probe_words - 1 = List.length prefix_words -> (
          let words = prefix_words in
          let words_opt =
            if command = Mcp then
              match split_once_char (trim_start prefix) [ ' ' ] with
              | Some (subcommand, _)
                when eq_ignore_ascii_case subcommand "login" ->
                  Some (match words with _ :: rest -> rest | [] -> [])
              | _ -> None
            else Some words
          in
          match words_opt with
          | None -> None
          | Some words -> (
              match Codex_slash_prompt_args.shlex_split (sub line start (String.length line)) with
              | None -> None
              | Some tail_all ->
                  let tail =
                    if token = "" then tail_all
                    else match tail_all with _ :: rest -> rest | [] -> []
                  in
                  if token = "--" && tail <> [] then None
                  else
                    let terminator =
                      let rec go i = function
                        | [] -> List.length tail
                        | "--" :: _ -> i
                        | _ :: rest -> go (i + 1) rest
                      in
                      go 0 tail
                    in
                    let tail_before =
                      let rec take n = function
                        | [] -> []
                        | _ when n <= 0 -> []
                        | w :: rest -> w :: take (n - 1) rest
                      in
                      take terminator tail
                    in
                    let used = ref [] in
                    let pending_value = ref None in
                    let positional = ref None in
                    let rejected = ref false in
                    let scan args pending =
                      List.iter
                        (fun word ->
                          if not !rejected then
                            let had_pending = !pending <> None in
                            pending := None;
                            if had_pending && not (starts_with word "--") then
                              ()
                            else if word = "--" then rejected := true
                            else if starts_with word "--" then (
                              let name, inline =
                                match split_once_char word [ '=' ] with
                                | Some (n, v) -> (n, v)
                                | None -> (word, "")
                              in
                              used := !used @ [ name ];
                              if List.mem name settings.values && inline = ""
                              then pending := Some name)
                            else if !positional = None then
                              positional := Some word)
                        args
                    in
                    scan words pending_value;
                    let tail_pending = ref None in
                    scan tail_before tail_pending;
                    if !rejected then None
                    else
                      let positional =
                        match !positional with
                        | Some _ as p -> p
                        | None ->
                            if terminator + 1 < List.length tail then
                              Some (List.nth tail (terminator + 1))
                            else None
                      in
                      let used =
                        if
                          positional <> None
                          && (command = Title || command = Statusline)
                        then !used @ [ "--clear" ]
                        else !used
                      in
                      let value_target name (range_start, range_end) =
                        let own_use =
                          if
                            !pending_value = Some name
                            && not (contains_char token [ '=' ])
                          then 1
                          else 0
                        in
                        let occupied =
                          range_start = range_end
                          &&
                          match tail with
                          | first :: _ -> not (starts_with first "--")
                          | [] -> false
                        in
                        let used_count =
                          List.length (List.filter (fun u -> u = name) used)
                        in
                        if occupied || used_count > own_use then None
                        else if command = Model && name = "--speed" then
                          let tiers =
                            match List.assoc_opt positional model_speeds with
                            | Some tiers -> tiers
                            | None -> []
                          in
                          Some ((range_start, range_end), "standard" :: tiers)
                        else
                          let values = value_choices command name in
                          if values = [] then None
                          else Some ((range_start, range_end), values)
                      in
                      match !pending_value with
                      | Some name when not (starts_with token "--") ->
                          value_target name (start, end_)
                      | _ ->
                          if not (starts_with token "-") then None
                          else
                            match String.index_opt token '=' with
                            | Some equal ->
                                let name = String.sub token 0 equal in
                                if cursor > start + equal then
                                  value_target name
                                    (start + equal + 1, end_)
                                else
                                  let settings =
                                    { settings with switches = []; booleans = [] }
                                  in
                                  Option.map
                                    (fun names ->
                                      ((start, start + equal), names))
                                    (option_names settings used)
                            | None ->
                                Option.map
                                  (fun names -> ((start, end_), names))
                                  (option_names settings used)))
      | _ -> None

(* ---- mcp.rs target ---- *)

type mcp_source =
  | Mcp_servers of string option (* environment id *)
  | Blocked of string

let collapsed_source = Blocked "Cannot complete collapsed text"
let invalid_environment_source = Blocked "Check --environment"

type mcp_target = {
  range : int * int;
  prefix : string;
  identity : string;
  source : mcp_source;
}

(* environment(option): shlex words [flag; value] with
   flag "--environment" or "--environment=", or one
   word "--environment=<nonempty>". *)
let environment_of_option option =
  match Codex_slash_prompt_args.shlex_split option with
  | Some [ flag; value ] when flag = "--environment" || flag = "--environment=" ->
      Some value
  | Some [ flag ] ->
      if starts_with flag "--environment=" then
        let v =
          String.sub flag 14 (String.length flag - 14)
        in
        if v = "" then None else Some v
      else None
  | _ -> None

(* Full range walk. [pending_pastes] is (label, paste)
   pairs; [atomic_ranges] are text-element ranges.
   Non-login subcommand: only a paste-hidden "login "
   prefix yields a collapsed target over the whole
   args. Login: name region starts after "login" and
   leading whitespace before the cursor; a trailing
   partial "--environment" option (rightmost '-' whose
   flag is a prefix of it, bare "-"/"--" followed by
   more text excluded) scopes or invalidates; an
   option before the name is consumed with optional
   "--" separator; replacement range is clamped to
   the cursor's line; shell-quoted prefix (scoped
   source, single line) is shlex-joined, falling back
   to stripping leading quotes; atomic overlap forces
   the collapsed source. *)
let mcp_server_target ~text ~start ~cursor ~pending_pastes ~atomic_ranges =
  let args = String.sub text start (String.length text - start) in
  match split_once_char args [ ' ' ] with
  | None -> None
  | Some (subcommand, _name) ->
      if not (eq_ignore_ascii_case subcommand "login") then
        let hidden =
          List.exists
            (fun (label, paste) ->
              (* args.split_once(label) *)
              let rec find_label i =
                if i + String.length label > String.length args then None
                else if String.sub args i (String.length label) = label then
                  Some i
                else find_label (i + 1)
              in
              match find_label 0 with
              | None -> false
              | Some i ->
                  let head = String.sub args 0 i in
                  let joined = trim_start (head ^ paste) in
                  let take6 =
                    String.sub joined 0 (min 6 (String.length joined))
                  in
                  eq_ignore_ascii_case take6 "login ")
            pending_pastes
        in
        if hidden then
          Some
            {
              range = (start, String.length text);
              prefix = "";
              identity = Printf.sprintf "%d:%s" start text;
              source = collapsed_source;
            }
        else None
      else
        (* before = text[len-name.len .. cursor] where
           name is args after first space. *)
        let name_len = String.length args - String.length subcommand - 1 in
        let before_start = String.length text - name_len in
        if cursor < before_start || cursor > String.length text then None
        else
          let before = sub text before_start cursor in
          let left = cursor - String.length (trim_start before) in
          let name = String.sub text left (String.length text - left) in
          let right = ref (String.length text) in
          let source = ref (Mcp_servers None) in
          (* rightmost '-' option candidate *)
          let option =
            let rec go i =
              if i < 0 then None
              else if name.[i] <> '-' then go (i - 1)
              else if i > 0 && not (is_ws name.[i - 1]) then go (i - 1)
              else
                let at = left + i in
                let end_ = if cursor > at then cursor else !right in
                let segment = sub text at end_ in
                let flag =
                  match split_once_char segment [ ' '; '\t'; '\n'; '=' ] with
                  | Some (f, _) -> f
                  | None -> segment
                in
                let bare_dash =
                  (flag = "-" || flag = "--") && at + String.length flag < end_
                in
                if (not bare_dash) && starts_with "--environment" flag then
                  Some i
                else go (i - 1)
            in
            go (String.length name - 1)
          in
          let first_word =
            match split_once_char name [ ' '; '\t'; '\n'; '=' ] with
            | Some (w, _) -> w
            | None -> name
          in
          let left_ref = ref left in
          let proceed =
            if option = Some 0 || first_word = "--environment" then
              (* find first whitespace index where the
                 preceding text parses as environment *)
              let rec find_env i =
                if i >= String.length name then None
                else if is_ws name.[i] then
                  match
                    environment_of_option (String.sub name 0 i)
                  with
                  | Some id -> Some (i, id)
                  | None -> find_env (i + 1)
                else find_env (i + 1)
              in
              match find_env 0 with
              | None -> false
              | Some (offset, id) ->
                  let rest =
                    trim_start
                      (String.sub name offset (String.length name - offset))
                  in
                  let name', valid =
                    match split_once_char rest [ ' '; '\t'; '\n'; '\r'; '\x0b'; '\x0c' ] with
                    | Some ("--", after) -> (trim_start after, true)
                    | _ -> (rest, option = Some 0)
                  in
                  left_ref := String.length text - String.length name';
                  source :=
                    (if valid then Mcp_servers (Some id)
                     else invalid_environment_source);
                  true
            else (
              (match option with
              | Some i ->
                  right :=
                    left
                    + String.length
                        (trim_end (String.sub name 0 i));
                  source :=
                    (match
                       environment_of_option
                         (String.sub name i (String.length name - i))
                     with
                    | Some id -> Mcp_servers (Some id)
                    | None -> invalid_environment_source)
              | None -> ());
              true)
          in
          if not proceed then None
          else
            let left = !left_ref in
            if cursor < left || cursor > !right then None
            else
              let prefix_raw = sub text left cursor in
              let suffix = sub text cursor !right in
              let suffix_line =
                match split_once_char suffix [ '\r'; '\n' ] with
                | Some (s, _) -> s
                | None -> suffix
              in
              let right = cursor + String.length suffix_line in
              let shell_quoted =
                match !source with Mcp_servers (Some _) -> true | _ -> false
              in
              let prefix =
                if
                  shell_quoted
                  && not (contains_char prefix_raw [ '\r'; '\n' ])
                then
                  match Codex_slash_prompt_args.shlex_split prefix_raw with
                  | Some words -> String.concat " " words
                  | None ->
                      let rec strip i =
                        if
                          i < String.length prefix_raw
                          && (prefix_raw.[i] = '\'' || prefix_raw.[i] = '"')
                        then strip (i + 1)
                        else i
                      in
                      let i = strip 0 in
                      String.sub prefix_raw i (String.length prefix_raw - i)
                else prefix_raw
              in
              let atomic =
                List.exists
                  (fun (r_start, r_end) -> r_start < right && r_end > left)
                  atomic_ranges
              in
              Some
                {
                  range = (left, right);
                  prefix;
                  identity = Printf.sprintf "%d:%s" left text;
                  source = (if atomic then collapsed_source else !source);
                }
