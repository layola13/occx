(* Slash-command logic long tail, round 5.
   Upstream: bottom_pane/prompt_args.rs
   (parse_slash_name, slash_args_elements),
   slash_command_settings.rs (for_command,
   value_choices), chatwidget/slash_command_args.rs
   (parse/parse_named_argument), bottom_pane/
   chat_composer/slash_argument.rs (choices,
   ArgumentPopup matches/rows/empty message, target
   gating, key handling), slash_argument/named.rs
   (named-setting target), slash_argument/mcp.rs
   (environment, collapsed-text block).
   ococ reuse: none for the command table (Codex_slash
   carries it; lib/tui_slash.ml is opencode semantics,
   dropped per lion criterion). shlex split/quote is
   reimplemented here as a pure function because the
   Rust shlex crate has no ococ counterpart and both
   submission parsing and completion depend on its
   exact quoting rules. *)

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b' || c = '\x0c'

(* --- shlex (Rust crate semantics) ---
   split: whitespace separates; '...' literal (no
   escapes inside); "..." allows backslash escapes;
   backslash outside quotes escapes the next char;
   '#' at a word boundary starts a comment to the
   end of the line (the named-target probe relies on
   this to reject comment context). Unterminated quote
   or trailing backslash -> None. Adjacent quoted and
   unquoted fragments join into one word; an empty
   quoted string is a real empty word. *)
let shlex_split input =
  let n = String.length input in
  let words = ref [] in
  let cur = Buffer.create 16 in
  let has_word = ref false in
  let i = ref 0 in
  let ok = ref true in
  let flush () =
    if !has_word then begin
      words := Buffer.contents cur :: !words;
      Buffer.clear cur;
      has_word := false
    end
  in
  while !ok && !i < n do
    let c = input.[!i] in
    if is_ws c then begin
      flush ();
      incr i
    end
    else if c = '#' && not !has_word then begin
      while !i < n && input.[!i] <> '\n' do
        incr i
      done
    end
    else if c = '\'' then begin
      has_word := true;
      incr i;
      let start = !i in
      while !i < n && input.[!i] <> '\'' do
        incr i
      done;
      if !i >= n then ok := false
      else begin
        Buffer.add_substring cur input start (!i - start);
        incr i
      end
    end
    else if c = '"' then begin
      has_word := true;
      incr i;
      let closed = ref false in
      while (not !closed) && !i < n do
        let ch = input.[!i] in
        if ch = '"' then begin
          closed := true;
          incr i
        end
        else if ch = '\\' && !i + 1 < n then begin
          Buffer.add_char cur input.[!i + 1];
          i := !i + 2
        end
        else begin
          Buffer.add_char cur ch;
          incr i
        end
      done;
      if not !closed then ok := false
    end
    else if c = '\\' then begin
      has_word := true;
      if !i + 1 >= n then ok := false
      else begin
        Buffer.add_char cur input.[!i + 1];
        i := !i + 2
      end
    end
    else begin
      has_word := true;
      Buffer.add_char cur c;
      incr i
    end
  done;
  if not !ok then None
  else begin
    flush ();
    Some (List.rev !words)
  end

(* shlex::try_quote: empty -> ''; a word of only
   shell-safe chars passes through; otherwise single
   quotes with '\'' escaping. NUL byte -> Error. *)
let shlex_try_quote s =
  if String.contains s '\x00' then Error ()
  else if s = "" then Ok "''"
  else begin
    let safe c =
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '0')
      || String.contains "_@%+=:,./-" c
    in
    let rec all i = i >= String.length s || (safe s.[i] && all (i + 1)) in
    if all 0 then Ok s
    else begin
      let buf = Buffer.create (String.length s + 2) in
      Buffer.add_char buf '\'';
      String.iter
        (fun c ->
          if c = '\'' then Buffer.add_string buf "'\\''"
          else Buffer.add_char buf c)
        s;
      Buffer.add_char buf '\'';
      Ok (Buffer.contents buf)
    end
  end

(* --- prompt_args.rs --- *)

(* parse_slash_name: "/name rest"; name runs to first
   whitespace (any Unicode whitespace upstream; ASCII
   set here), empty name -> None; rest is
   leading-whitespace-trimmed and rest_offset points
   at it in the original line. A name may contain
   '/' (path-like input is rejected by callers). *)
let parse_slash_name line =
  if not (starts_with line "/") then None
  else begin
    let stripped = String.sub line 1 (String.length line - 1) in
    let name_end = ref (String.length stripped) in
    let i = ref 0 in
    while !i < String.length stripped && !name_end = String.length stripped do
      if is_ws stripped.[!i] then name_end := !i;
      incr i
    done;
    let name = String.sub stripped 0 !name_end in
    if name = "" then None
    else begin
      let rest_untrimmed =
        String.sub stripped !name_end (String.length stripped - !name_end)
      in
      let j = ref 0 in
      while !j < String.length rest_untrimmed && is_ws rest_untrimmed.[!j] do
        incr j
      done;
      let rest =
        String.sub rest_untrimmed !j (String.length rest_untrimmed - !j)
      in
      Some (name, rest, !name_end + !j + 1)
    end
  end

(* slash_args_elements: element ranges clipped into
   rest coordinates; elements ending at/before
   rest_offset or starting at/after rest end drop;
   a straddling element starts at 0. *)
let slash_args_elements ~rest ~rest_offset elements =
  if rest = "" || elements = [] then []
  else
    List.filter_map
      (fun (s, e) ->
        if e <= rest_offset then None
        else begin
          let start = max 0 (s - rest_offset) in
          let end_ = min (max 0 (e - rest_offset)) (String.length rest) in
          if start >= String.length rest || start >= end_ then None
          else Some (start, end_)
        end)
      elements

(* --- slash_command_settings.rs --- *)

type settings = {
  values : string list;
  switches : string list;
  booleans : string list;
}

let no_settings = { values = []; switches = []; booleans = [] }

let settings_for_command variant =
  match variant with
  | "Model" -> { values = [ "--reasoning"; "--speed" ]; switches = []; booleans = [] }
  | "Permissions" ->
      { values = [ "--approval-policy"; "--reviewer" ]; switches = []; booleans = [] }
  | "Title" -> { values = []; switches = [ "--clear" ]; booleans = [] }
  | "Statusline" ->
      { values = []; switches = [ "--clear" ]; booleans = [ "colors" ] }
  | "Mcp" -> { values = [ "--environment" ]; switches = []; booleans = [] }
  | _ -> no_settings

let value_choices variant name =
  match (variant, name) with
  | "Permissions", "--approval-policy" -> [ "untrusted"; "on-request"; "never" ]
  | "Permissions", "--reviewer" -> [ "user"; "auto_review" ]
  | _ -> []

(* --- chatwidget/slash_command_args.rs parse ---
   Bare "--" makes the rest positional. Value settings
   take --name=value (empty inline falls through to
   the next word) or the next word unless it starts
   with "--". Switches/booleans reject inline values.
   Booleans store under the positive name; giving
   both --x and --no-x is its own error, any other
   duplicate is the generic one. Unknown --name is
   an error; single-dash words are positional. *)
type named_value = Value of string | Switch | Boolean of bool

type parsed_args = {
  positionals : string list;
  named : (string * named_value) list;
}

let parse_command_args ~args ~values ~switches ~booleans =
  match shlex_split args with
  | None -> Error "Invalid command arguments. Check the quoting."
  | Some words ->
      let words = ref words in
      let positionals = ref [] in
      let named = ref [] in
      let parse_settings = ref true in
      let error = ref None in
      let next_word () =
        match !words with
        | [] -> None
        | w :: rest ->
            words := rest;
            Some w
      in
      let peek_word () = match !words with [] -> None | w :: _ -> Some w in
      let parse_named word =
        let name, inline =
          match String.index_opt word '=' with
          | Some i ->
              ( String.sub word 0 i,
                Some (String.sub word (i + 1) (String.length word - i - 1)) )
          | None -> (word, None)
        in
        if List.mem name values then begin
          let value =
            match inline with
            | Some v when v <> "" -> Some v
            | _ ->
                (match peek_word () with
                 | Some w when not (starts_with w "--") ->
                     ignore (next_word ());
                     Some w
                 | _ -> None)
          in
          match value with
          | Some v -> Ok (name, Value v)
          | None ->
              Error (Printf.sprintf "Command setting `%s` requires a value." name)
        end
        else if List.mem name switches then
          if inline <> None then
            Error (Printf.sprintf "Command setting `%s` does not take a value." name)
          else Ok (name, Switch)
        else begin
          let found = ref None in
          List.iter
            (fun setting ->
              let positive = "--" ^ setting in
              let negative = "--no-" ^ setting in
              if name = positive || name = negative then
                found := Some (positive, name <> negative))
            booleans;
          match !found with
          | Some (positive, value) ->
              if inline <> None then
                Error
                  (Printf.sprintf "Command setting `%s` does not take a value." name)
              else Ok (positive, Boolean value)
          | None -> Error (Printf.sprintf "Unknown command setting `%s`." name)
        end
      in
      let rec loop () =
        if !error = None then
          match next_word () with
          | None -> ()
          | Some word ->
              if !parse_settings && word = "--" then begin
                parse_settings := false;
                loop ()
              end
              else if !parse_settings && starts_with word "--" then begin
                match parse_named word with
                | Error e -> error := Some e
                | Ok (name, value) ->
                    (match List.assoc_opt name !named with
                     | Some (Boolean existing) ->
                         (match value with
                          | Boolean v when existing <> v ->
                              let bare =
                                String.sub name 2 (String.length name - 2)
                              in
                              error :=
                                Some
                                  (Printf.sprintf
                                     "Specify only one of --%s or --no-%s." bare
                                     bare)
                          | _ ->
                              error :=
                                Some
                                  (Printf.sprintf
                                     "Command setting `%s` was provided more than once."
                                     name))
                     | Some _ ->
                         error :=
                           Some
                             (Printf.sprintf
                                "Command setting `%s` was provided more than once."
                                name)
                     | None ->
                         named := !named @ [ (name, value) ];
                         loop ())
              end
              else begin
                positionals := !positionals @ [ word ];
                loop ()
              end
      in
      loop ();
      (match !error with
       | Some e -> Error e
       | None -> Ok { positionals = !positionals; named = !named })

let parsed_value parsed name =
  match List.assoc_opt name parsed.named with
  | Some (Value v) -> Some v
  | _ -> None

let parsed_has_switch parsed name =
  List.assoc_opt name parsed.named = Some Switch

let parsed_boolean parsed name =
  match List.assoc_opt ("--" ^ name) parsed.named with
  | Some (Boolean v) -> Some v
  | _ -> None

(* --- slash_argument.rs choices / popup --- *)

let goal_controls = [ "clear"; "edit"; "pause"; "resume" ]

let argument_choices variant ~member_usage_hidden =
  match variant with
  | "Raw" -> [ "on"; "off" ]
  | "Ide" -> [ "on"; "off"; "status" ]
  | "Usage" when not member_usage_hidden -> [ "daily"; "weekly"; "cumulative" ]
  | "Voice" -> [ "settings"; "mute"; "stop" ]
  | "Keymap" -> [ "debug" ]
  | "Goal" -> goal_controls
  | "Mcp" -> [ "verbose"; "login" ]
  | "Pets" -> [ "off" ]
  | _ -> []

type argument_source =
  | Values of string list
  | Mcp_servers of string option (* environment id *)
  | Blocked of string

type server_names = Loading | Ready of string list | Unavailable

(* ArgumentPopup::matches: ASCII case-insensitive
   prefix filter; Values always, McpServers only
   when Ready; Blocked/Loading/Unavailable match
   nothing. Popup is not created when a Values
   source matches nothing, but IS created (to show
   the empty message) for server/blocked sources. *)
let argument_matches ~source ~servers ~prefix =
  let choices =
    match (source, servers) with
    | Values choices, _ -> Some choices
    | _, Some (Ready choices) -> Some choices
    | _ -> None
  in
  match choices with
  | None -> []
  | Some choices ->
      let prefix = String.lowercase_ascii prefix in
      List.filter
        (fun v -> starts_with (String.lowercase_ascii v) prefix)
        choices

let argument_popup_created ~source ~matches =
  not (matches = [] && match source with Values _ -> true | _ -> false)

let argument_empty_message ~source ~servers =
  match (source, servers) with
  | Blocked reason, _ -> reason
  | _, Some Loading -> "Loading MCP servers\xe2\x80\xa6"
  | _, Some Unavailable -> "MCP servers unavailable"
  | _, Some (Ready []) -> "No MCP servers"
  | _ -> "No matches"

(* Rows: selected gets "› ", others two spaces;
   match indices are the prefix's char count from 0. *)
let argument_rows ~matches ~selected ~prefix =
  let prefix_chars =
    List.length (Codex_fuzzy_match.codepoints prefix)
  in
  List.mapi
    (fun i value ->
      ( value,
        (if selected = Some i then "\xe2\x80\xba " else "  "),
        List.init prefix_chars (fun k -> k) ))
    matches

(* Target identity: "<range.start>:<full text>" --
   any text change or range move re-identifies the
   token, which is what dismissal compares. *)
let argument_target_identity ~range_start ~text =
  Printf.sprintf "%d:%s" range_start text

(* Restricted-mode gating of the argument target:
   Disconnected/DraftHandoff/CloudHandoff suppress
   entirely; UnavailableThread only for commands
   available then and single-line drafts. *)
type restricted_mode =
  | Disconnected
  | Draft_handoff
  | Cloud_handoff
  | Unavailable_thread

let argument_target_allowed ~restricted ~available_when_thread_unavailable
    ~line_count =
  match restricted with
  | None -> true
  | Some (Disconnected | Draft_handoff | Cloud_handoff) -> false
  | Some Unavailable_thread ->
      available_when_thread_unavailable && line_count = 1

(* Key handling: configured submit shortcut submits
   the literal draft (popup does not capture it);
   Up/Ctrl+P and Down/Ctrl+N wrap; Tab revalidates
   the target before inserting the quoted selection
   (name-only MCP login inserts literally) and
   dismisses the completed token; Esc dismisses;
   anything else falls through to normal handling. *)
type argument_key =
  | Submit_shortcut
  | Up | Down | Tab | Esc | Other_key

type argument_key_action =
  | Submit_literal
  | Move_selection of int
  | Complete_selection
  | Dismiss_popup
  | Fall_through

let argument_key_action = function
  | Submit_shortcut -> Submit_literal
  | Up -> Move_selection (-1)
  | Down -> Move_selection 1
  | Tab -> Complete_selection
  | Esc -> Dismiss_popup
  | Other_key -> Fall_through

let completion_insert_value ~source value =
  match source with
  | Mcp_servers None -> Ok value
  | _ -> shlex_try_quote value

(* --- slash_argument/named.rs option_names ---
   Values then switches in declaration order, then
   boolean pairs --x/--no-x (both offered only when
   neither is used); used names are removed. None
   when nothing remains. *)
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

(* Named-target token guards: a token starting with
   '#' (comment) or containing a quote/backslash in
   its editable part (up to '=' when cursor is at or
   before it) has no completion target. *)
let named_token_blocked ~token ~cursor_offset_in_token =
  if starts_with token "#" then true
  else begin
    let editable_end =
      match String.index_opt token '=' with
      | Some i when cursor_offset_in_token <= i -> i
      | _ -> String.length token
    in
    let rec go i =
      i < editable_end
      && ((token.[i] = '\'' || token.[i] = '"' || token.[i] = '\\')
          || go (i + 1))
    in
    go 0
  end

(* --- slash_argument/mcp.rs --- *)

let collapsed_blocked = Blocked "Cannot complete collapsed text"
let environment_blocked = Blocked "Check --environment"

(* environment(option): shlex-split must be exactly
   ["--environment", value], ["--environment=", value]
   (split of "--environment= v"? upstream matches the
   two-word form with flag "--environment=" too), or
   one word "--environment=<nonempty>". *)
let mcp_environment option =
  match shlex_split option with
  | Some [ flag; value ] when flag = "--environment" || flag = "--environment=" ->
      Some value
  | Some [ flag ] ->
      if starts_with flag "--environment=" then begin
        let v =
          String.sub flag 14 (String.length flag - 14)
        in
        if v = "" then None else Some v
      end
      else None
  | _ -> None

(* Hidden-login detection: a collapsed paste may hide
   all/part of "login "; inspect head+paste, skip
   leading whitespace, first 6 chars case-insensitive
   equal "login ". *)
let mcp_login_hidden ~head ~paste =
  let combined = head ^ paste in
  let i = ref 0 in
  while !i < String.length combined && is_ws combined.[!i] do
    incr i
  done;
  let rest =
    String.sub combined !i (min 6 (String.length combined - !i))
  in
  String.lowercase_ascii rest = "login "
