(* Composer restricted-input, slash-argument completion,
   mention popup/catalog and file-search session surface.
   Upstream: bottom_pane/chat_composer/reconnect.rs (10
   residual declarations), slash_argument.rs (6) with
   slash_argument/mcp.rs COLLAPSED and named.rs PROBE,
   completion_target.rs (2), bottom_pane/mentions_v2/
   popup.rs (10), search_catalog.rs (10) and file_search.rs
   (9) non-test bodies at 52baeae.  Host composer/popup/
   session effects are explicit state records plus ordered
   effect lists; guard order, wording and state transitions
   follow upstream.  Registry entries for these declarations
   are removed; inline-test declarations stay registered.
   ococ overlap: tui_input editor and tui_dialog chooser
   shapes registered only; restricted routing, argument
   completion and mention catalog policy are codex surface. *)

(* ---- reconnect.rs: restricted input modes ---- *)

type restricted_input_mode =
  | Disconnected | Unavailable_thread | Draft_handoff | Cloud_handoff

let is_handoff = function
  | Draft_handoff | Cloud_handoff -> true
  | Disconnected | Unavailable_thread -> false

(* SlashCommand facts consulted by allows_command. *)
type slash_command_facts = {
  is_config : bool;
  available_when_disconnected : bool;
  available_when_thread_unavailable : bool;
  supports_inline_args : bool;
}

let allows_command mode command =
  match mode with
  | Disconnected -> command.available_when_disconnected
  | Unavailable_thread ->
      command.is_config || command.available_when_thread_unavailable
  | Draft_handoff | Cloud_handoff -> false

type disconnected_command_state = {
  cursor : int;
  selected : string option;
  dismissed : string option;
}

(* disconnected_command_state: only a disconnected, non-bash
   draft starting with '/' carries its slash selection. *)
let disconnected_command_state ~mode ~is_bash_mode ~text ~cursor
    ~command_popup_current ~dismissed =
  if mode <> Some Disconnected || is_bash_mode
     || not (String.length text > 0 && text.[0] = '/')
  then None
  else Some { cursor; selected = command_popup_current; dismissed }

type restore_effect =
  | Clear_active_popup
  | Restore_dismissed_token of string option
  | Sync_restricted_slash_popup
  | Set_composer_cursor of int
  | Restore_popup_selection of string option

(* restore_disconnected_command: an absent selection matters
   too, e.g. when the cursor split the name offline. *)
let restore_disconnected_command state ~command_popup_open =
  [ Clear_active_popup; Restore_dismissed_token state.dismissed;
    Sync_restricted_slash_popup; Set_composer_cursor state.cursor ]
  @ (if command_popup_open
     then [ Restore_popup_selection state.selected ] else [])

type set_mode_effect =
  | Set_popup_disconnected of bool
  | Sync_argument_popup_allow

(* set_restricted_input_mode: toggling disconnected-ness
   re-filters an open command popup; an argument popup opened
   before the routing mode changed is reconciled before Tab
   can accept it. *)
let set_restricted_input_mode ~previous ~mode ~command_popup_open
    ~argument_popup_open =
  let was = previous = Some Disconnected in
  let disconnected = mode = Some Disconnected in
  (if was <> disconnected && command_popup_open
   then [ Set_popup_disconnected disconnected ] else [])
  @ (if argument_popup_open then [ Sync_argument_popup_allow ] else [])

let first_line text =
  match String.index_opt text '\n' with
  | Some i -> String.sub text 0 i
  | None -> text

(* handle_paste_enter: preserve Enter inside a paste burst
   without attempting submission; slash context never does. *)
let handle_paste_enter ~slash_enabled ~is_bash_mode ~command_popup_open
    ~text ~append_separator =
  let line = first_line text in
  let in_slash_context =
    slash_enabled && not is_bash_mode
    && (command_popup_open
        || (String.length line > 0 && line.[0] = '/'))
  in
  (not in_slash_context) && append_separator

type handoff_key = {
  kind_press_or_repeat : bool;
  kind_press : bool;
  is_enter_no_modifiers : bool;
  wants_vim_search : bool;
  vim_operator_pending : bool;
  edit_history_handled : bool;
  paste_tab_handled : bool;
  submit_pressed : bool;
  queue_pressed : bool;
  history_search_active : bool;
  is_bang_shell : bool;
  pending_image_guarded : bool;
  text : string;
  attachments_empty : bool;
  slash_enabled : bool;
}

type handoff_effect =
  | Flush_paste_burst
  | Edit_restricted_draft
  | Follow_cursor
  | Show_shell_unavailable_flash
  | Sync_slash_elements_at_cursor_zero
  | Sync_slash_elements
  | Clear_popups

let shell_unavailable_in_cloud = "Shell commands are unavailable in Cloud"
let shell_flash_seconds = 3

(* handle_draft_handoff_key: paste separators and pending Vim
   commands own Enter before Cloud can confirm a draft. *)
let handle_draft_handoff_key key ~allow_submit ~append_separator =
  if not key.kind_press_or_repeat then (false, [])
  else begin
    let effects = ref [ Flush_paste_burst; Clear_popups ] in
    let confirm = ref false in
    if key.wants_vim_search
       || (allow_submit && key.vim_operator_pending)
    then effects := !effects @ [ Edit_restricted_draft ]
    else if key.edit_history_handled then
      effects := !effects @ [ Follow_cursor ]
    else begin
      let paste_separator =
        (key.is_enter_no_modifiers && append_separator)
        || key.paste_tab_handled
      in
      if (not paste_separator) && key.submit_pressed then begin
        if allow_submit && key.kind_press
           && not key.history_search_active
        then begin
          effects := !effects @ [ Flush_paste_burst ];
          if key.is_bang_shell then
            effects := !effects @ [ Show_shell_unavailable_flash ]
          else if not key.pending_image_guarded then
            confirm :=
              Codex_markdown_table_render.trim_whitespace
                key.text
              <> ""
              || not key.attachments_empty
        end
      end
      else if (not paste_separator) && not key.queue_pressed then
        effects := !effects @ [ Edit_restricted_draft ]
    end;
    if !confirm && key.slash_enabled
       && String.length key.text > 0 && key.text.[0] = '/'
    then
      (* Restore recognizes the command before snapping the
         cursor to its token boundary. *)
      effects := !effects @ [ Sync_slash_elements_at_cursor_zero ]
    else if !confirm then
      (* Typing before a command can shift its old token into
         ordinary text. *)
      effects := !effects @ [ Sync_slash_elements ];
    (* Flushing or editing can reopen a popup; keep completion
       out of the handoff. *)
    (!confirm, !effects @ [ Clear_popups ])
  end

(* sync_restricted_slash_popup: argument popup first, then the
   command popup; both gated on slash enabled, non-bash and
   no Vim query. *)
let sync_restricted_slash_popup ~slash_enabled ~is_bash_mode
    ~vim_query_active ~argument_synced =
  let allow = slash_enabled && not is_bash_mode && not vim_query_active in
  if argument_synced allow then `Argument else `Command allow

type edit_draft_effect =
  | Follow_cursor_before
  | Before_sparkle
  | Begin_key_edit
  | Handle_input_basic
  | Finish_edit
  | After_sparkle

(* edit_restricted_draft: Null is sent internally to clean up
   on disconnect or expand a paste, so it skips the sparkle
   opportunity; offline edits consume it before rendering. *)
let edit_restricted_draft ~is_null_key ~vim_enabled =
  (if is_null_key then [] else [ Follow_cursor_before; Before_sparkle ])
  @ [ Begin_key_edit; Handle_input_basic ]
  @ (if vim_enabled then [] else [ Finish_edit ])
  @ [ After_sparkle ]

(* ---- slash_argument.rs (+ mcp.rs / named.rs) ---- *)

let max_popup_rows = 8

(* choices: static positional suggestions per command. *)
let choices command ~member_usage_hidden =
  match command with
  | "raw" -> [ "on"; "off" ]
  | "ide" -> [ "on"; "off"; "status" ]
  | "usage" when not member_usage_hidden ->
      [ "daily"; "weekly"; "cumulative" ]
  | "voice" -> [ "settings"; "mute"; "stop" ]
  | "keymap" -> [ "debug" ]
  | "goal" -> [ "clear"; "edit"; "pause"; "resume" ]
  | "mcp" -> [ "verbose"; "login" ]
  | "pets" -> [ "off" ]
  | _ -> []

type argument_source =
  | Values of string list
  | Mcp_servers of string option
  | Blocked of string

(* mcp.rs COLLAPSED / named.rs PROBE constants. *)
let collapsed = Blocked "Cannot complete collapsed text"
let probe = "__codex_completion_probe__"
let check_environment_blocked = Blocked "Check --environment"

type server_names =
  | Loading of string
  | Ready of string list
  | Unavailable

type argument_target = {
  range_start : int;
  range_end : int;
  prefix : string;
  identity : string;
  source : argument_source;
}

let lowercase = String.lowercase_ascii

let argument_matches target servers =
  let choices =
    match (target.source, servers) with
    | Values choices, _ -> Some choices
    | _, Some (Ready choices) -> Some choices
    | _ -> None
  in
  match choices with
  | None -> []
  | Some choices ->
      let prefix = lowercase target.prefix in
      List.filter
        (fun value ->
          let v = lowercase value in
          String.length v >= String.length prefix
          && String.sub v 0 (String.length prefix) = prefix)
        choices

type argument_popup = {
  target : argument_target;
  servers : server_names option;
  matches : string list;
  selected_idx : int option;
}

let clamp_selection matches selected =
  match matches with
  | [] -> None
  | _ ->
      Some
        (match selected with
         | None -> 0
         | Some i -> max 0 (min i (List.length matches - 1)))

(* ArgumentPopup::new: empty matches suppress a values popup,
   but MCP/blocked popups stay to show their status row. *)
let argument_popup_new target servers =
  let matches = argument_matches target servers in
  if matches = [] && (match target.source with Values _ -> true | _ -> false)
  then None
  else
    Some { target; servers; matches;
           selected_idx = clamp_selection matches None }

let argument_row_prefix selected = if selected then "› " else "  "

(* calculate_required_height (argument popup): rows measured
   against MAX_POPUP_ROWS; the mentions popup below reserves
   its stable height instead. *)
let calculate_required_height ~row_count ~width =
  ignore width;
  min row_count max_popup_rows

let argument_empty_message target servers =
  match (target.source, servers) with
  | Blocked reason, _ -> reason
  | _, Some (Loading _) -> "Loading MCP servers…"
  | _, Some Unavailable -> "MCP servers unavailable"
  | _, Some (Ready []) -> "No MCP servers"
  | _ -> "No matches"

(* on_mcp_server_names: an inventory response only updates
   rows of the popup still loading under the same request id;
   syntax determines the target. *)
let on_mcp_server_names popup ~request_id ~names =
  match popup.servers with
  | Some (Loading pending) when pending = request_id ->
      let servers =
        Some (match names with
              | None -> Unavailable
              | Some names -> Ready names)
      in
      let matches = argument_matches popup.target servers in
      { popup with servers; matches;
                   selected_idx =
                     clamp_selection matches popup.selected_idx }
  | _ -> popup

(* invalidate_mcp_server_names *)
let invalidate_mcp_server_names popup =
  match popup with
  | Some popup when popup.servers <> None -> `Close_and_sync_popups
  | _ -> `Keep

type target_gate = {
  cursor_on_char_boundary : bool;
  cursor : int;
  name_len : int;
  args_start : int;
  is_builtin : bool;
  is_goal : bool;
  goal_enabled : bool;
  visible_builtin : bool;
  is_mcp : bool;
  blocks_direct_input : bool;
  mode : restricted_input_mode option;
  queued : bool;
  atomic_overlap : bool;
  text_single_line_trimmed : bool;
  command_available_when_thread_unavailable : bool;
}

(* slash_argument_target guard order: boundary, name/cursor,
   builtin visibility, MCP server target before the queued
   cut, atomic-element overlap, restricted-mode policy. *)
let slash_argument_target_gate gate =
  if not gate.cursor_on_char_boundary then `None
  else if gate.cursor <= 1 + gate.name_len
          || gate.cursor < gate.args_start
  then `None
  else if not gate.is_builtin then `None
  else if gate.is_goal && not gate.goal_enabled then `None
  else if not gate.visible_builtin then `None
  else if gate.is_mcp && not gate.blocks_direct_input
          && gate.mode = None
  then `Mcp_server_target
  else if gate.queued then `None
  else if gate.atomic_overlap then `None
  else
    match gate.mode with
    | Some (Disconnected | Draft_handoff | Cloud_handoff) -> `None
    | Some Unavailable_thread
      when (not gate.command_available_when_thread_unavailable)
           || not gate.text_single_line_trimmed ->
        `None
    | Some Unavailable_thread | None -> `Values_or_named

(* Parent-owned policy filter: restricted recovery dispatch
   intentionally bypasses it; unquotable values drop out. *)
let retain_choice ~blocks_direct_input ~mode ~quotable
    ~completed_allowed =
  if (not blocks_direct_input) || mode = Some Unavailable_thread
  then true
  else quotable && completed_allowed

type sync_argument_effect =
  | Fetch_mcp_server_names of string option
  | Open_argument_popup
  | Close_argument_popup
  | Keep_argument_popup

(* sync_slash_argument_popup: a dismissed identity suppresses
   reopening; an unchanged target keeps the popup; a changed
   target with the same source keeps loaded server names. *)
let sync_slash_argument_popup ~dismissed_identity ~target
    ~current_target ~current_source_has_servers =
  match target with
  | Some t when dismissed_identity = Some t.identity ->
      (false, [])
  | Some t when current_target = Some t -> (true, [ Keep_argument_popup ])
  | Some t ->
      let fetch =
        match t.source with
        | Mcp_servers env when not current_source_has_servers ->
            [ Fetch_mcp_server_names env ]
        | _ -> []
      in
      (true, fetch @ [ Open_argument_popup ])
  | None -> (false, [ Close_argument_popup ])

type argument_key =
  | Submit_key | Up_key | Ctrl_p | Down_key | Ctrl_n | Tab_key
  | Esc_key | Other_key

type argument_key_effect =
  | Handle_without_popup
  | Move_up_wrap
  | Move_down_wrap
  | Replace_range_with of string
  | Dismiss_argument_token
  | Close_popup

(* handle_slash_argument_key: submit goes through ordinary
   routing; Tab revalidates the target before inserting the
   shell-quoted selection (name-only MCP login stays literal);
   Esc dismisses by identity. *)
let handle_slash_argument_key key ~selected_value ~target_current
    ~mcp_name_only ~quoted_value =
  match key with
  | Submit_key -> [ Handle_without_popup ]
  | Up_key | Ctrl_p -> [ Move_up_wrap ]
  | Down_key | Ctrl_n -> [ Move_down_wrap ]
  | Tab_key ->
      (match selected_value with
       | None -> []
       | Some value ->
           let inserted =
             if mcp_name_only then Some value else quoted_value
           in
           (match (target_current, inserted) with
            | true, Some value ->
                [ Replace_range_with value; Dismiss_argument_token ]
            | _ -> [])
           @ [ Close_popup ])
  | Esc_key -> [ Dismiss_argument_token; Close_popup ]
  | Other_key -> [ Handle_without_popup ]

(* mcp.rs environment(): --environment value, --environment=
   value (non-empty), or the split two-word form. *)
let mcp_environment words =
  match words with
  | [ flag; value ] when flag = "--environment" || flag = "--environment=" ->
      Some value
  | [ flag ] ->
      let prefix = "--environment=" in
      if String.length flag > String.length prefix
         && String.sub flag 0 (String.length prefix) = prefix
      then
        Some (String.sub flag (String.length prefix)
                (String.length flag - String.length prefix))
      else None
  | _ -> None

(* named.rs option_names: value/switch names plus boolean
   --name/--no-name pairs, minus already-used names. *)
let named_option_names ~values ~switches ~booleans ~used =
  let names = values @ switches in
  let names =
    List.fold_left
      (fun acc boolean ->
        let positive = "--" ^ boolean in
        let negative = "--no-" ^ boolean in
        if List.mem positive used || List.mem negative used then acc
        else acc @ [ positive; negative ])
      names booleans
  in
  let names = List.filter (fun n -> not (List.mem n used)) names in
  if names = [] then None else Some names

(* ---- completion_target.rs ---- *)

type dollar_query_kind =
  | Completable
  | Shell_variable
  | Definite_shell_parameter
  | Ambiguous_shell_parameter
  | Invalid

let is_mention_name_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || c = '-' || c = '.'

(* dollar_query_kind: uppercase common env spellings and
   positional/special shell parameters are excluded; the
   complete colon-qualified name is checked so `home:search`
   is not mistaken for $HOME.  [is_common_env_var] is the
   mention_codec table consulted upstream. *)
let dollar_query_kind ~is_common_env_var query =
  let rec name_end i =
    if i < String.length query
       && (Char.code query.[i] >= 128
           || is_mention_name_char query.[i] || query.[i] = ':')
    then name_end (i + 1) else i
  in
  let name_end = name_end 0 in
  let name = String.sub query 0 name_end in
  let no_lowercase =
    let rec go i =
      i >= String.length name
      || (not (name.[i] >= 'a' && name.[i] <= 'z') && go (i + 1))
    in
    go 0
  in
  let is_shell_var = no_lowercase && is_common_env_var name in
  let is_shell_parameter =
    name_end > 0 && (name.[0] = '-' || (name.[0] >= '0' && name.[0] <= '9'))
  in
  let is_numeric =
    name_end > 0
    && (let rec go i =
          i >= name_end || (name.[i] >= '0' && name.[i] <= '9' && go (i + 1))
        in
        go 0)
  in
  if query = "" then Completable
  else if name_end = 0 then Invalid
  else if is_shell_var then Shell_variable
  else if is_numeric || name = "-" || name = "_" then
    Definite_shell_parameter
  else if is_shell_parameter then Ambiguous_shell_parameter
  else Completable

let dollar_query_is_completable ~is_common_env_var query =
  dollar_query_kind ~is_common_env_var query = Completable

let is_horizontal_whitespace c =
  match c with
  | ' ' | '\t' -> true
  | '\n' | '\r' -> false
  | _ -> false

(* current_prefixed_token_range_with_dollar_predicate
   arbitration, reduced to its decision order: a token the
   cursor starts wins unless bound; an empty-query sigil
   keeps the left fragment; at a separator, dollar/@
   completability and bound-ness decide left vs right; line
   breaks never provide affinity. *)
type token_side = Left_token | Right_token | No_token

let prefixed_token_arbitration ~cursor_starts_token ~right_is_bound
    ~at_separator ~after_horizontal_whitespace
    ~separator_precedes_completion ~prefix ~left_completable
    ~right_completable ~right_editable ~left_bound ~left_empty
    ~allow_empty ~left_present ~right_present =
  if cursor_starts_token then
    if right_is_bound then Left_token else Right_token
  else if at_separator then
    if after_horizontal_whitespace && not separator_precedes_completion
    then Right_token
    else if prefix = '$' && (not left_completable) && right_completable
    then Right_token
    else if prefix = '@' && right_editable then Right_token
    else if left_bound then
      if right_present then Right_token else Left_token
    else if left_empty && not allow_empty then Right_token
    else if left_present then Left_token
    else if right_present then Right_token
    else No_token
  else if left_present then Left_token
  else if right_present then Right_token
  else No_token

(* ---- mentions_v2/popup.rs ---- *)

let popup_height = 17

type file_search_state = {
  pending_query : string;
  display_query : string;
  waiting : bool;
  matches : string list;
}

let file_search_default =
  { pending_query = ""; display_query = ""; waiting = false; matches = [] }

let file_search_set_query state query =
  if query = "" then file_search_default
  else if query <> state.pending_query then
    { state with pending_query = query; waiting = true }
  else state

(* set_matches: stale-query results drop; matches cap at
   MAX_POPUP_ROWS. *)
let set_matches state query matches =
  if query <> state.pending_query then state
  else
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | x :: rest -> x :: take (n - 1) rest
    in
    { pending_query = state.pending_query; display_query = query;
      waiting = false; matches = take max_popup_rows matches }

let should_show_matches state = state.matches <> []

let empty_message state = if state.waiting then "loading..." else "no matches"

type mention_popup = {
  query : string;
  file_search : file_search_state;
  candidates : string list;
  rows : string list;
  search_mode : int;
  selected_idx : int option;
}

(* refresh_rows: rebuild cached rows, clamp selection. *)
let refresh_rows popup ~filtered =
  { popup with rows = filtered;
               selected_idx = clamp_selection filtered popup.selected_idx }

(* set_candidates: selection survives by identity, not index. *)
let set_candidates popup candidates ~filtered ~selected_row =
  let popup = refresh_rows { popup with candidates } ~filtered in
  match selected_row with
  | None -> popup
  | Some selection ->
      let rec find i = function
        | [] -> None
        | row :: rest -> if row = selection then Some i else find (i + 1) rest
      in
      (match find 0 popup.rows with
       | Some index -> { popup with selected_idx = Some index }
       | None -> popup)

let set_file_matches popup query matches ~filtered =
  refresh_rows
    { popup with file_search = set_matches popup.file_search query matches }
    ~filtered

(* previous/next_search_mode cycle the mode then refresh. *)
let previous_search_mode popup ~previous ~filtered =
  refresh_rows { popup with search_mode = previous popup.search_mode }
    ~filtered

let next_search_mode popup ~next ~filtered =
  refresh_rows { popup with search_mode = next popup.search_mode } ~filtered

(* calculate_required_height (mentions popup): stable
   POPUP_HEIGHT regardless of width or row count. *)
let mentions_calculate_required_height _width = popup_height

(* ---- mentions_v2/search_catalog.rs ---- *)

type mention_type = Skill | Plugin | Task

type candidate = {
  display_name : string;
  description : string option;
  search_terms : string list;
  mention_type : mention_type;
  insert_text : string;
  path : string option;
}

let split_whitespace_join text =
  text |> String.split_on_char ' ' |> List.filter (fun s -> s <> "")
  |> String.concat " "

(* build_search_catalog: skills owned by a listed plugin are
   hidden (older servers omitting ownership keep them
   visible); then plugins; then tasks with whitespace-folded,
   length-capped titles, cloud titles made inert. *)
let build_search_catalog ~skills ~plugins ~tasks =
  let plugin_ids = List.map fst plugins in
  let skill_candidates =
    List.filter_map
      (fun (plugin_id, candidate) ->
        match plugin_id with
        | Some id when List.mem id plugin_ids -> None
        | _ -> Some candidate)
      skills
  in
  skill_candidates @ List.map snd plugins @ tasks

let skill_candidate ~display_name ~description ~name ~path =
  { display_name; description;
    search_terms =
      (if display_name = name then [ name ] else [ name; display_name ]);
    mention_type = Skill; insert_text = "$" ^ name; path = Some path }

let optional_skill_description description =
  (* Rust str::trim (Unicode White_Space), not OCaml
     String.trim (ASCII only), matching
     mentions_v2/search_catalog.rs
     optional_skill_description. *)
  let description =
    Codex_markdown_table_render.trim_whitespace description
  in
  if description = "" then None else Some description

let split_plugin_name_segments plugin_name =
  let rec go i current acc =
    if i >= String.length plugin_name then
      List.rev (if current = "" then acc else (current, None) :: acc)
    else
      match plugin_name.[i] with
      | ('-' | '_') as sep ->
          if current = "" then go (i + 1) "" acc
          else go (i + 1) "" ((current, Some sep) :: acc)
      | c -> go (i + 1) (current ^ String.make 1 c) acc
  in
  go 0 "" []

let split_display_name_segments display_name =
  let is_alnum c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
  in
  let rec go i current acc =
    if i >= String.length display_name then
      List.rev (if current = "" then acc else current :: acc)
    else if is_alnum display_name.[i] then
      go (i + 1) (current ^ String.make 1 display_name.[i]) acc
    else go (i + 1) "" (if current = "" then acc else current :: acc)
  in
  go 0 "" []

let title_case_plugin_name plugin_name =
  let buf = Buffer.create (String.length plugin_name) in
  let capitalize_next = ref true in
  String.iter
    (fun ch ->
      if ch = '-' || ch = '_' then begin
        capitalize_next := true;
        Buffer.add_char buf ch
      end
      else if !capitalize_next && ch >= 'a' && ch <= 'z' then begin
        Buffer.add_char buf (Char.uppercase_ascii ch);
        capitalize_next := false
      end
      else begin
        Buffer.add_char buf ch;
        capitalize_next := false
      end)
    plugin_name;
  Buffer.contents buf

(* plugin_mention_name: matching segment shapes reuse the
   display casing with plugin separators; generated app IDs
   fall back to a bounded display label; else title-case. *)
let plugin_mention_name ~is_common_env_var plugin_name display_name =
  let plugin_segments = split_plugin_name_segments plugin_name in
  let display_segments = split_display_name_segments display_name in
  if List.length plugin_segments = List.length display_segments
     && List.for_all2
          (fun (segment, _) display ->
            lowercase segment = lowercase display)
          plugin_segments display_segments
  then
    String.concat ""
      (List.map2
         (fun (_, separator) display ->
           display
           ^ (match separator with
              | Some sep -> String.make 1 sep
              | None -> ""))
         plugin_segments display_segments)
  else
    let app_id =
      if String.length plugin_name > 4
         && String.sub plugin_name 0 4 = "app-"
      then Some (String.sub plugin_name 4 (String.length plugin_name - 4))
      else None
    in
    match app_id with
    | Some app_id
      when String.length app_id = 32
           && (let rec go i =
                 i >= 32
                 || ((app_id.[i] >= '0' && app_id.[i] <= '9'
                      || app_id.[i] >= 'a' && app_id.[i] <= 'f')
                     && go (i + 1))
               in
               go 0)
           && String.length display_name >= 1
           && String.length display_name <= 64
           && (let rec go i =
                 i >= String.length display_name
                 || (is_mention_name_char display_name.[i] && go (i + 1))
               in
               go 0)
           && not (is_common_env_var display_name) ->
        display_name
    | _ -> title_case_plugin_name plugin_name

let plugin_name_and_marketplace ~config_name ~plugin_namespace =
  match String.index_opt config_name '@' with
  | Some i ->
      ( String.sub config_name 0 i,
        String.sub config_name (i + 1)
          (String.length config_name - i - 1) )
  | None ->
      ( (match plugin_namespace with
         | Some namespace -> namespace
         | None -> config_name),
        "" )

let plugin_capability_labels ~has_skills ~mcp_server_count ~app_count =
  (if has_skills then [ "skills" ] else [])
  @ (if mcp_server_count > 0 then
       [ if mcp_server_count = 1 then "1 MCP server"
         else string_of_int mcp_server_count ^ " MCP servers" ]
     else [])
  @ (if app_count > 0 then
       [ if app_count = 1 then "1 app"
         else string_of_int app_count ^ " apps" ]
     else [])

let plugin_candidate ~display_name ~description ~config_name
    ~plugin_namespace ~capability_labels ~is_common_env_var =
  let plugin_name, marketplace_name =
    plugin_name_and_marketplace ~config_name ~plugin_namespace
  in
  let mention_name =
    plugin_mention_name ~is_common_env_var plugin_name display_name
  in
  let search_terms =
    [ plugin_name; config_name ]
    @ (if display_name <> plugin_name then [ display_name ] else [])
    @ (if marketplace_name <> "" then [ marketplace_name ] else [])
  in
  { display_name;
    description =
      (match description with
       | Some _ as description -> description
       | None ->
           Some
             (if capability_labels = [] then "Plugin"
              else "Plugin - " ^ String.concat " - " capability_labels));
    search_terms; mention_type = Plugin;
    insert_text = "@" ^ mention_name;
    path = Some ("plugin://" ^ config_name) }

(* ---- file_search.rs ---- *)

type search_state = {
  latest_query : string;
  session_active : bool;
  session_token : int;
}

type file_search_manager = {
  state : search_state;
  search_dir : string;
}

type file_search_effect =
  | Drop_session
  | Start_session of string
  | Update_query of string
  | Warn_session_failed of string
  | Send_file_search_result of string

(* update_search_dir: drops the session so it is recreated
   with the new directory on the next query. *)
let update_search_dir manager new_dir =
  ( { search_dir = new_dir;
      state = { manager.state with latest_query = "";
                                   session_active = false } },
    [ Drop_session ] )

(* on_user_query: unchanged queries are no-ops; empty drops
   the session; otherwise start once and update per keystroke. *)
let on_user_query manager query =
  if query = manager.state.latest_query then (manager, [])
  else
    let manager =
      { manager with state = { manager.state with latest_query = query } }
    in
    if query = "" then
      ( { manager with
          state = { manager.state with session_active = false } },
        [ Drop_session ] )
    else
      let manager, effects =
        if manager.state.session_active then (manager, [])
        else
          ( { manager with
              state =
                { manager.state with
                  session_active = true;
                  session_token = manager.state.session_token + 1 } },
            [ Start_session manager.search_dir ] )
      in
      (manager, effects @ [ Update_query query ])

(* start_session_locked failure wording. *)
let start_session_failed error =
  Warn_session_failed ("file search session failed to start: " ^ error)

type tui_session_reporter = { reporter_token : int }

(* send_snapshot: stale sessions and empty queries never
   reach the editor that requested them. *)
let send_snapshot reporter state ~snapshot_query =
  if state.session_token <> reporter.reporter_token
     || state.latest_query = "" || snapshot_query = ""
  then []
  else [ Send_file_search_result snapshot_query ]

(* on_update forwards; on_complete is deliberately empty. *)
let on_update reporter state ~snapshot_query =
  send_snapshot reporter state ~snapshot_query

let on_complete _reporter _state = []
