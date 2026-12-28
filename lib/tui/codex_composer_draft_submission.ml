(* Chat composer draft lifecycle, completion tokens and
   submission dispatch.
   Upstream: bottom_pane/chat_composer.rs lines
   1563-3647 (63 residual declarations) at 52baeae.
   The textarea is Codex_textarea_core_state.t, token
   arbitration Codex_composer_completion_paste, catalog /
   slash validation / paste-burst / sparkle arrive as
   host callbacks, and host effects are an ordered list.
   ococ overlap: lib/tui_input.ml draft shape, mini
   submit queue; bash-mode virtual bang, mention binding
   and submission guard order are codex. *)

module Core = Codex_textarea_core_state
module Edit = Codex_textarea_editing_surface
module Draft = Codex_composer_draft_attachments
module Catalog = Codex_composer_config_catalog
module Target = Codex_composer_completion_paste

let max_user_input_text_chars = 1 lsl 20
(* PasteBurst::recommended_flush_delay = char interval 8ms + 1ms. *)
let recommended_paste_flush_delay_ms = 9

type range = int * int

type text_element = { range : range; placeholder : string option }

type mention_binding = {
  sigil : char;
  mention : string;
  path : string;
}

type history_entry = {
  text : string;
  text_elements : text_element list;
  local_image_paths : string list;
  remote_image_urls : string list;
  mention_bindings : mention_binding list;
  pending_pastes : (string * string) list;
}

type popup_kind =
  | Popup_none | Popup_command | Popup_argument | Popup_file
  | Popup_skill | Popup_mention_v2

type dismissed_token = {
  token_range : range;
  query : string;
  text : string;
}

type effect =
  | Sync_popups
  | Dismiss_sparkle
  | Note_sparkle_replaced of string
  | Reset_history_navigation
  | Record_history of history_entry
  | Insert_history_cell of string * bool (* message, is_error *)
  | Footer_flash of string
  | Start_file_search of string
  | Record_mention_usage of string
  | Clear_task_mentions
  | Begin_direct_edit
  | Finish_edit

type input_result =
  | Result_none
  | Submitted of string * text_element list
  | Queued of {
      text : string;
      text_elements : text_element list;
      action : string;
      pending_pastes : (string * string) list;
    }
  | Command of string
  | Service_tier_command of string
  | Command_with_args of string * string * text_element list
  | Parent_owned_input_blocked

type composer = {
  config : Catalog.chat_composer_config;
  textarea : Core.t;
  attachments : Draft.attachment_state;
  mutable is_bash_mode : bool;
  mutable pending_pastes : (string * string) list;
  mutable mention_bindings : (int * mention_binding) list;
  mutable recent_submission_mention_bindings : mention_binding list;
  mutable pending_slash_command_history : history_entry option;
  mutable placeholder_text : string;
  mutable input_enabled_flag : bool;
  mutable input_disabled_placeholder : string option;
  mutable blocks_direct_input : bool;
  mutable has_focus : bool;
  mutable is_task_running : bool;
  mutable queue_submissions : bool;
  mutable mentions_v2_enabled : bool;
  mutable plugins_command_enabled : bool;
  mutable connectors_enabled : bool;
  mutable skills : (string * string * string) list option;
  (* name, path, description *)
  mutable plugins : (string * string) list option;
  (* config name, display name *)
  mutable connectors : (string * string) list option;
  mutable cloud_account_skills : (string * string option) list;
  mutable history_search_active : bool;
  mutable vim_query_active : bool;
  mutable popup : popup_kind;
  mutable popup_query : string;
  mutable current_file_query : string option;
  mutable dismissed_file_token : dismissed_token option;
  mutable dismissed_mention_token : dismissed_token option;
  mutable dismissed_command_token : string option;
  mutable active_plugin_query : char option;
  mutable refresh_cloud_plugins : bool;
  mutable restricted_handoff : bool;
  mutable skill_completion_space : int option;
  mutable footer_flash : string option;
  mutable hint_override : bool;
  mutable edit_history_cleared : bool;
  mutable sparkle_history_preview : bool;
  mutable disable_paste_burst : bool;
  mutable paste_burst_active : bool;
  mutable effects : effect list;
}

let composer_default () =
  { config = Catalog.config_default ();
    textarea = Core.new_textarea ();
    attachments = Draft.attachment_state_default ();
    is_bash_mode = false; pending_pastes = [];
    mention_bindings = [];
    recent_submission_mention_bindings = [];
    pending_slash_command_history = None;
    placeholder_text = ""; input_enabled_flag = true;
    input_disabled_placeholder = None; blocks_direct_input = false;
    has_focus = true; is_task_running = false;
    queue_submissions = false; mentions_v2_enabled = false;
    plugins_command_enabled = false; connectors_enabled = false;
    skills = None; plugins = None; connectors = None;
    cloud_account_skills = []; history_search_active = false;
    vim_query_active = false; popup = Popup_none; popup_query = "";
    current_file_query = None; dismissed_file_token = None;
    dismissed_mention_token = None; dismissed_command_token = None;
    active_plugin_query = None; refresh_cloud_plugins = false;
    restricted_handoff = false; skill_completion_space = None;
    footer_flash = None; hint_override = false;
    edit_history_cleared = false; sparkle_history_preview = false;
    disable_paste_burst = false; paste_burst_active = false;
    effects = [] }

let record c effect = c.effects <- c.effects @ [ effect ]
let take_effects c =
  let effects = c.effects in
  c.effects <- [];
  effects

let sync_popups c = record c Sync_popups
let is_empty c = c.textarea.Core.text = "" && not c.is_bash_mode
let input_enabled c = c.input_enabled_flag
let query_active c = c.history_search_active || c.vim_query_active

let current_text c =
  if c.is_bash_mode then "!" ^ c.textarea.Core.text
  else c.textarea.Core.text

let current_cursor c =
  c.textarea.Core.cursor_pos + if c.is_bash_mode then 1 else 0

let logical_cursor c =
  if c.is_bash_mode && c.textarea.Core.cursor_pos = 0 then 0
  else if
    Core.is_vim_normal_mode c.textarea
    && c.textarea.Core.text <> ""
    && c.textarea.Core.cursor_pos
       = Core.vim_normal_end_cursor c.textarea
  then String.length (current_text c)
  else current_cursor c

let set_current_cursor c cursor =
  c.skill_completion_space <- None;
  let visible =
    if c.is_bash_mode then max 0 (cursor - 1) else cursor
  in
  Edit.set_cursor c.textarea
    (min visible (String.length c.textarea.Core.text))

let set_placeholder_text c placeholder =
  c.placeholder_text <- placeholder

let move_cursor_to_end c =
  Edit.set_cursor c.textarea (String.length c.textarea.Core.text);
  sync_popups c

let move_cursor_to_history_entry_end c =
  let cursor =
    if Core.is_vim_normal_mode c.textarea then
      Core.vim_normal_end_cursor c.textarea
    else String.length c.textarea.Core.text
  in
  Edit.set_cursor c.textarea cursor;
  sync_popups c

let contains_sub text sub =
  let n = String.length text and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub text i m = sub || go (i + 1))
    in
    go 0

let set_pending_pastes c pending =
  let text = current_text c in
  c.pending_pastes <-
    List.filter (fun (placeholder, _) -> contains_sub text placeholder)
      pending

let element_ranges c = List.map snd c.textarea.Core.elements

let current_text_elements c =
  let shift = if c.is_bash_mode then 1 else 0 in
  List.map
    (fun (_, (s, e)) ->
      { range = (s + shift, e + shift);
        placeholder =
          Some
            (String.sub c.textarea.Core.text s (e - s)) })
    c.textarea.Core.elements

let mention_token_from_insert_text insert_text =
  if insert_text = "" then None
  else
    let sigil = insert_text.[0] in
    if sigil <> '$' && sigil <> '@' then None
    else
      let name =
        String.sub insert_text 1 (String.length insert_text - 1)
      in
      if name = "" then None
      else if
        let rec all i =
          i >= String.length name
          || (Target.is_mention_name_char (Char.code name.[i])
              && all (i + 1))
        in
        all 0
      then Some (sigil, name)
      else None

let valid_thread_path path =
  let prefix = "thread://" in
  String.length path > String.length prefix
  && String.sub path 0 (String.length prefix) = prefix

let is_cloud_plugin_mention_path path =
  Draft.is_cloud_plugin_path path

let snapshot_mention_bindings_with_ranges c =
  let bindings = ref [] and ranges = ref [] in
  List.iter
    (fun (id, range) ->
      match List.assoc_opt id c.mention_bindings with
      | None -> ()
      | Some binding ->
          let text =
            String.sub c.textarea.Core.text (fst range)
              (snd range - fst range)
          in
          if
            text
            = String.make 1 binding.sigil ^ binding.mention
            && (valid_thread_path binding.path
                || is_cloud_plugin_mention_path binding.path
                || mention_token_from_insert_text text <> None)
          then begin
            bindings := binding :: !bindings;
            ranges := range :: !ranges
          end)
    c.textarea.Core.elements;
  (List.rev !bindings, List.rev !ranges)

let snapshot_mention_bindings c =
  fst (snapshot_mention_bindings_with_ranges c)

let current_mention_elements c =
  List.filter_map
    (fun (id, (s, e)) ->
      let text = String.sub c.textarea.Core.text s (e - s) in
      match List.assoc_opt id c.mention_bindings with
      | Some binding
        when (valid_thread_path binding.path
              || is_cloud_plugin_mention_path binding.path)
             && text
                = String.make 1 binding.sigil ^ binding.mention ->
          Some (id, binding.sigil, binding.mention)
      | _ ->
          Option.map
            (fun (sigil, mention) -> (id, sigil, mention))
            (mention_token_from_insert_text text))
    c.textarea.Core.elements

let plugin_at_mention_highlights c =
  List.filter_map
    (fun (id, range) ->
      match List.assoc_opt id c.mention_bindings with
      | Some binding
        when String.length binding.path >= 9
             && String.sub binding.path 0 9 = "plugin://"
             && fst range < String.length c.textarea.Core.text
             && c.textarea.Core.text.[fst range] = '@' ->
          Some (range, "magenta")
      | _ -> None)
    c.textarea.Core.elements

type composer_draft = {
  command_prefix : Draft.command_prefix_handling;
  text : string;
  text_elements : text_element list;
  local_image_paths : string list;
  remote_image_urls : string list;
  mention_bindings : mention_binding list;
  mention_ranges : range list;
  pending_pastes : (string * string) list;
  cursor : int;
}

let command_prefix_of c =
  { Draft.literal_bang = not c.is_bash_mode;
    literal_slash =
      Option.map
        (fun slash -> slash + if c.is_bash_mode then 1 else 0)
        c.textarea.Core.literal_slash }

let snapshot_draft c =
  let mention_bindings, mention_ranges =
    snapshot_mention_bindings_with_ranges c
  in
  { command_prefix = command_prefix_of c;
    text = current_text c;
    text_elements = current_text_elements c;
    local_image_paths =
      List.map
        (fun (img : Draft.local_image) -> img.Draft.path)
        c.attachments.Draft.local_images;
    remote_image_urls = c.attachments.Draft.remote_image_urls;
    mention_bindings; mention_ranges;
    pending_pastes = c.pending_pastes;
    cursor = current_cursor c }

(* Shell mode stores the leading bang as prompt state:
   imports absorb it and shift elements by -1. *)
let imported_text_for_textarea c text (elements : text_element list) =
  if
    c.config.Catalog.shell_commands_enabled
    && String.length text > 0 && text.[0] = '!'
  then begin
    c.is_bash_mode <- true;
    ( String.sub text 1 (String.length text - 1),
      List.filter_map
        (fun el ->
          let s, e = el.range in
          if s - 1 < 0 || e - 1 <= s - 1 then None
          else Some { el with range = (s - 1, e - 1) })
        elements )
  end
  else begin
    c.is_bash_mode <- false;
    (text, elements)
  end

let set_text_content_with_command_prefix c text
    (elements : text_element list)
    local_image_paths mention_bindings
    (command_prefix : Draft.command_prefix_handling) =
  if not c.sparkle_history_preview then begin
    if local_image_paths = [] then
      record c (Note_sparkle_replaced text)
    else record c Dismiss_sparkle
  end;
  c.footer_flash <- None;
  c.edit_history_cleared <- true;
  Core.set_text_clearing_elements c.textarea "";
  c.is_bash_mode <- false;
  c.pending_pastes <- [];
  c.mention_bindings <- [];
  c.skill_completion_space <- None;
  let text, elements =
    if not command_prefix.Draft.literal_bang then
      imported_text_for_textarea c text elements
    else (text, elements)
  in
  Core.set_text_with_elements c.textarea text
    (List.map (fun el -> el.range) elements);
  c.textarea.Core.literal_slash <-
    (match command_prefix.Draft.literal_slash with
     | None -> None
     | Some slash ->
         let slash = slash - if c.is_bash_mode then 1 else 0 in
         if
           slash >= 0
           && slash < String.length c.textarea.Core.text
           && c.textarea.Core.text.[slash] = '/'
         then Some slash
         else None);
  ignore (Draft.reset_local_images c.attachments local_image_paths);
  (* Rebind mentions whose token text is present as an
     atomic element, in snapshot order. *)
  List.iter
    (fun binding ->
      let token = String.make 1 binding.sigil ^ binding.mention in
      match
        List.find_opt
          (fun (id, (s, e)) ->
            (not (List.mem_assoc id c.mention_bindings))
            && String.sub c.textarea.Core.text s (e - s) = token)
          c.textarea.Core.elements
      with
      | Some (id, _) ->
          c.mention_bindings <- c.mention_bindings @ [ (id, binding) ]
      | None -> ())
    mention_bindings;
  Edit.set_cursor c.textarea 0;
  sync_popups c

let set_text_content_with_mention_bindings c text elements
    local_image_paths mention_bindings =
  set_text_content_with_command_prefix c text elements
    local_image_paths mention_bindings
    { Draft.literal_bang = false; literal_slash = None }

let set_text_content c text elements local_image_paths =
  if c.history_search_active then begin
    c.history_search_active <- false;
    record c Reset_history_navigation
  end;
  set_text_content_with_mention_bindings c text elements
    local_image_paths []

let apply_history_entry c (entry : history_entry) ~record_recalled =
  ignore
    (Draft.set_remote_image_urls c.attachments
       entry.remote_image_urls);
  set_text_content_with_mention_bindings c entry.text
    entry.text_elements entry.local_image_paths
    entry.mention_bindings;
  set_pending_pastes c entry.pending_pastes;
  if not c.config.Catalog.image_paste_enabled then begin
    (* Plain-text editors omit image placeholders. *)
    List.iter
      (fun (img : Draft.local_image) ->
        match
          List.find_opt
            (fun (_, (s, e)) ->
              String.sub c.textarea.Core.text s (e - s)
              = img.Draft.placeholder)
            c.textarea.Core.elements
        with
        | Some (_, range) ->
            Edit.replace_range_preserving_recovery c.textarea range ""
        | None -> ())
      c.attachments.Draft.local_images;
    c.attachments.Draft.local_images <- [];
    c.attachments.Draft.remote_image_urls <- []
  end;
  record_recalled (current_text c);
  move_cursor_to_history_entry_end c

let take_recent_submission_mention_bindings c =
  let bindings = c.recent_submission_mention_bindings in
  c.recent_submission_mention_bindings <- [];
  bindings

let record_pending_slash_command_history c =
  match c.pending_slash_command_history with
  | None -> ()
  | Some entry ->
      c.pending_slash_command_history <- None;
      record c (Record_history entry)

let reconcile_deleted_elements c elements_before =
  let after = Edit.element_payloads c.textarea in
  let removed =
    List.filter (fun payload -> not (List.mem payload after))
      elements_before
  in
  List.iter
    (fun payload ->
      c.pending_pastes <-
        List.filter (fun (ph, _) -> ph <> payload) c.pending_pastes)
    removed;
  ignore
    (Draft.remove_deleted_local_placeholders c.attachments removed);
  removed

let attach_images_at c paths target ~begin_direct_edit =
  record c Dismiss_sparkle;
  let started = begin_direct_edit () in
  if started then record c Begin_direct_edit;
  let elements_before = Edit.element_payloads c.textarea in
  List.iter
    (fun path ->
      let label =
        Draft.local_image_label_text
          (List.length c.attachments.Draft.local_images + 1)
      in
      ignore (Core.insert_image_at c.textarea target label);
      c.attachments.Draft.local_images <-
        c.attachments.Draft.local_images
        @ [ { Draft.placeholder = label; path } ])
    paths;
  ignore (reconcile_deleted_elements c elements_before);
  if started then record c Finish_edit

let take_recent_submission_images c =
  Draft.take_recent_submission_images c.attachments

let take_recent_submission_images_with_placeholders c =
  let images = c.attachments.Draft.local_images in
  c.attachments.Draft.local_images <- [];
  images

let recommended_paste_flush_delay () =
  recommended_paste_flush_delay_ms

(* ---- completion tokens ---- *)

let mentions_enabled c =
  (match c.skills with Some (_ :: _) -> true | _ -> false)
  || (match c.plugins with Some (_ :: _) -> true | _ -> false)
  || (c.connectors_enabled
      && (match c.connectors with Some (_ :: _) -> true | _ -> false))
  || c.cloud_account_skills <> []

let current_prefixed_token_range_of c prefix allow_empty =
  Target.current_prefixed_token_range ~text:c.textarea.Core.text
    ~elements:(element_ranges c) ~cursor:c.textarea.Core.cursor_pos
    prefix allow_empty ()

let current_prefixed_token c prefix allow_empty =
  Option.map snd (current_prefixed_token_range_of c prefix allow_empty)

let current_at_token c = current_prefixed_token c '@' false

let current_editable_prefixed_token_range c prefix allow_empty =
  match current_prefixed_token_range_of c prefix allow_empty with
  | None -> None
  | Some (range, token) ->
      if
        Target.prefixed_token_range_is_editable
          ~text:c.textarea.Core.text ~elements:(element_ranges c)
          ~prefix range token
      then Some (range, token)
      else None

let current_editable_at_token_range_with_options c allow_empty =
  current_editable_prefixed_token_range c '@' allow_empty

let current_mentions_v2_token_range c =
  if not c.mentions_v2_enabled then None
  else current_editable_at_token_range_with_options c true

let current_mentions_v2_token c =
  Option.map snd (current_mentions_v2_token_range c)

type mention_completion_target = {
  target_range : range;
  query : string;
  prebuilt_mentions : string list option;
}

(* Legacy $ target: definite shell syntax rejected,
   ambiguous shell-like queries only with a bindable
   fuzzy-matching mention; the catalog is carried forward
   only for ambiguous targets. *)
let current_mention_target c ~mention_items ~fuzzy_match =
  if
    c.restricted_handoff
    || ((not (mentions_enabled c)) && not c.refresh_cloud_plugins)
  then None
  else
    let prebuilt = ref None in
    let completable query =
      match Target.dollar_query_kind query with
      | Target.Completable -> true
      | Target.Ambiguous_shell_parameter ->
          let items =
            match !prebuilt with
            | Some items -> items
            | None ->
                let items =
                  List.filter
                    (fun (insert_text, path) ->
                      path <> None
                      && mention_token_from_insert_text insert_text
                         <> None)
                    (mention_items ())
                in
                prebuilt := Some items;
                items
          in
          List.exists
            (fun (insert_text, _) -> fuzzy_match insert_text query)
            items
      | Target.Shell_variable | Target.Definite_shell_parameter
      | Target.Invalid ->
          false
    in
    match
      Target.current_prefixed_token_range ~text:c.textarea.Core.text
        ~elements:(element_ranges c)
        ~cursor:c.textarea.Core.cursor_pos '$' true
        ~dollar_predicate:completable ()
    with
    | None -> None
    | Some (range, query) ->
        if
          (not
             (Target.prefixed_token_range_is_editable
                ~text:c.textarea.Core.text
                ~elements:(element_ranges c) ~prefix:'$' range query))
          || not (completable query)
        then None
        else
          Some
            { target_range = range; query;
              prebuilt_mentions =
                (if
                   Target.dollar_query_kind query
                   = Target.Ambiguous_shell_parameter
                 then
                   Option.map
                     (List.map fst) !prebuilt
                 else None) }

let on_file_search_result c query matches ~set_matches
    ~set_file_matches =
  let current =
    if c.mentions_v2_enabled then current_mentions_v2_token c
    else current_at_token c
  in
  match current with
  | None -> ()
  | Some token ->
      if
        String.length token >= String.length query
        && String.sub token 0 (String.length query) = query
      then
        match c.popup with
        | Popup_file -> set_matches query matches
        | Popup_mention_v2 -> set_file_matches query matches
        | _ -> ()

let clamp_to_char_boundary text pos =
  let n = String.length text in
  let rec go p =
    if p > 0 && p < n && Core.is_continuation_byte text.[p] then
      go (p - 1)
    else p
  in
  go (max 0 (min n pos))

(* ---- completion insertion ---- *)

let advance_past_completion_separator c =
  let cursor = c.textarea.Core.cursor_pos in
  let text = c.textarea.Core.text in
  let existing =
    if cursor < String.length text then
      let ch = text.[cursor] in
      if
        (ch = ' ' || ch = '\t')
        (* line breaks are never reused as separators *)
      then Some 1
      else None
    else None
  in
  match existing with
  | Some len
    when not
           (cursor + len < String.length text
            && (let ch = text.[cursor + len] in
                ch <> ' ' && ch <> '\t' && ch <> '\n' && ch <> '\r')) ->
      Edit.set_cursor c.textarea (cursor + len);
      None
  | _ ->
      Core.insert_str_at c.textarea cursor " ";
      Some cursor

let dismiss_completed_prefixed_token c prefix inserted_range
    inserted_text =
  if
    String.length inserted_text > 0 && inserted_text.[0] = prefix
  then
    let completed =
      String.sub inserted_text 1 (String.length inserted_text - 1)
    in
    match current_prefixed_token_range_of c prefix true with
    | Some (range, token)
      when range = inserted_range && token = completed ->
        let dismissed =
          { token_range = range; query = token;
            text = c.textarea.Core.text }
        in
        if prefix = '@' && not c.mentions_v2_enabled then
          c.dismissed_file_token <- Some dismissed
        else c.dismissed_mention_token <- Some dismissed
    | _ -> ()

let separate_completion_from_adjacent_element c (s, e) =
  if List.exists (fun (_, (_, ee)) -> ee = s) c.textarea.Core.elements
  then begin
    Edit.replace_range_preserving_recovery c.textarea (s, s) " ";
    (s + 1, e + 1)
  end
  else (s, e)

let insert_selected_path c token_range path =
  let needs_quotes =
    let rec go i =
      i < String.length path
      && ((path.[i] = ' ' || path.[i] = '\t' || path.[i] = '\n')
          || go (i + 1))
    in
    go 0
  in
  let inserted =
    if needs_quotes && not (String.contains path '"') then
      "\"" ^ path ^ "\""
    else path
  in
  let start = fst token_range in
  Edit.replace_range_preserving_recovery c.textarea token_range
    inserted;
  let inserted_range = (start, start + String.length inserted) in
  Edit.set_cursor c.textarea (snd inserted_range);
  ignore (advance_past_completion_separator c);
  dismiss_completed_prefixed_token c '@' inserted_range inserted

let insert_selected_mention c token_range insert_text path
    ~is_skill_path =
  let token_range = separate_completion_from_adjacent_element c token_range in
  let start = fst token_range in
  let inserted_range = (start, start + String.length insert_text) in
  if path = None && String.length insert_text > 0
     && insert_text.[0] = '$'
  then begin
    Edit.replace_range_preserving_recovery c.textarea token_range
      insert_text;
    Edit.set_cursor c.textarea (snd inserted_range);
    c.skill_completion_space <- advance_past_completion_separator c;
    dismiss_completed_prefixed_token c '$' inserted_range insert_text
  end
  else begin
    Edit.replace_range_preserving_recovery c.textarea token_range "";
    Edit.set_cursor c.textarea start;
    let id =
      Core.insert_element_at_target c.textarea
        { Core.range = (start, start) } insert_text
    in
    let mention =
      match path with
      | Some p when valid_thread_path p ->
          if
            String.length insert_text > 1 && insert_text.[0] = '@'
          then
            Some
              ( '@',
                String.sub insert_text 1
                  (String.length insert_text - 1) )
          else None
      | _ -> mention_token_from_insert_text insert_text
    in
    (match (path, mention) with
     | Some p, Some (sigil, name) ->
         c.mention_bindings <-
           (id, { sigil; mention = name; path = p })
           :: List.remove_assoc id c.mention_bindings
     | _ -> ());
    (match path with
     | Some p when valid_thread_path p -> record c Clear_task_mentions
     | _ -> ());
    let inserted_space = advance_past_completion_separator c in
    let is_skill =
      match path with Some p -> is_skill_path p | None -> false
    in
    c.skill_completion_space <-
      (if is_skill then inserted_space else None);
    if
      String.length insert_text > 0
      && (insert_text.[0] = '$' || insert_text.[0] = '@')
    then
      dismiss_completed_prefixed_token c insert_text.[0]
        inserted_range insert_text
  end

let is_image_path path =
  let lower = String.lowercase_ascii path in
  List.exists
    (fun suffix ->
      String.length lower >= String.length suffix
      && String.sub lower
           (String.length lower - String.length suffix)
           (String.length suffix)
         = suffix)
    [ ".png"; ".jpg"; ".jpeg"; ".gif"; ".webp" ]

let insert_selected_file_path c token_range selected_path full_path
    ~image_dimensions ~begin_direct_edit =
  let started = begin_direct_edit () in
  let token_range = separate_completion_from_adjacent_element c token_range in
  if is_image_path selected_path then
    match image_dimensions full_path with
    | Some _ ->
        let start = fst token_range in
        Edit.replace_range_preserving_recovery c.textarea token_range
          "";
        Edit.set_cursor c.textarea start;
        attach_images_at c [ full_path ]
          (Core.edit_target c.textarea)
          ~begin_direct_edit:(fun () -> false);
        ignore (advance_past_completion_separator c)
    | None -> insert_selected_path c token_range selected_path
  else insert_selected_path c token_range selected_path;
  if started then record c Finish_edit

(* ---- submission preparation ---- *)

let trim_text_elements original trimmed (elements : text_element list) =
  if trimmed = "" || elements = [] then []
  else
    let trimmed_start =
      String.length original
      - String.length
          (let rec drop i =
             if
               i < String.length original
               && List.mem original.[i] [ ' '; '\t'; '\n'; '\r' ]
             then drop (i + 1)
             else String.sub original i (String.length original - i)
           in
           drop 0)
    in
    let trimmed_end = trimmed_start + String.length trimmed in
    List.filter_map
      (fun el ->
        let s, e = el.range in
        if e <= trimmed_start || s >= trimmed_end then None
        else
          let new_start = max 0 (s - trimmed_start) in
          let new_end =
            min (String.length trimmed) (max 0 (e - trimmed_start))
          in
          if new_start >= new_end then None
          else
            Some
              { range = (new_start, new_end);
                placeholder =
                  Some
                    (String.sub trimmed new_start
                       (new_end - new_start)) })
      elements

let expand_pending_pastes text (elements : text_element list)
    pending_pastes =
  if pending_pastes = [] || elements = [] then (text, elements)
  else
    let queues = ref pending_pastes in
    let take placeholder =
      let rec go before = function
        | [] -> None
        | (ph, actual) :: rest when ph = placeholder ->
            queues := List.rev before @ rest;
            Some actual
        | item :: rest -> go (item :: before) rest
      in
      go [] !queues
    in
    let elements =
      List.sort
        (fun a b -> compare (fst a.range) (fst b.range))
        elements
    in
    let rebuilt = Buffer.create (String.length text) in
    let rebuilt_elements = ref [] in
    let cursor = ref 0 in
    List.iter
      (fun el ->
        let s = min (fst el.range) (String.length text) in
        let e = min (snd el.range) (String.length text) in
        if s <= e then begin
          if s > !cursor then
            Buffer.add_string rebuilt
              (String.sub text !cursor (s - !cursor));
          let elem_text = String.sub text s (e - s) in
          let placeholder =
            match el.placeholder with
            | Some _ as p -> p
            | None -> Some elem_text
          in
          (match
             Option.bind placeholder take
           with
           | Some actual -> Buffer.add_string rebuilt actual
           | None ->
               let new_start = Buffer.length rebuilt in
               Buffer.add_string rebuilt elem_text;
               rebuilt_elements :=
                 { range = (new_start, Buffer.length rebuilt);
                   placeholder }
                 :: !rebuilt_elements);
          cursor := e
        end)
      elements;
    if !cursor < String.length text then
      Buffer.add_string rebuilt
        (String.sub text !cursor (String.length text - !cursor));
    (Buffer.contents rebuilt, List.rev !rebuilt_elements)

let trim_string text =
  let n = String.length text in
  let rec start i =
    if i < n && List.mem text.[i] [ ' '; '\t'; '\n'; '\r' ] then
      start (i + 1)
    else i
  in
  let rec end_ i =
    if i > 0 && List.mem text.[i - 1] [ ' '; '\t'; '\n'; '\r' ] then
      end_ (i - 1)
    else i
  in
  let s = start 0 and e = end_ n in
  if s >= e then "" else String.sub text s (e - s)

let char_count text =
  let rec go i acc =
    if i >= String.length text then acc
    else
      go (i + 1)
        (acc + if Core.is_continuation_byte text.[i] then 0 else 1)
  in
  go 0 0

type slash_validation = Immediate | Deferred
type pending_paste_handling = Expand | Preserve

(* Guard order: expand pastes, trim, unknown-command
   rejection (restore draft), size limit (restore +
   flash), clear, empty suppression, history record with
   literal-paste preservation, clear pending pastes. *)
let prepare_submission_text_with_options c ~record_history
    ~slash_validation ~pending_paste_handling ~validate_unknown
    ~queued_action ~is_goal_prompt ~slash_commands_enabled =
  let original_input = current_text c in
  let command_prefix = command_prefix_of c in
  let original_elements = current_text_elements c in
  let original_bindings = snapshot_mention_bindings c in
  let original_images =
    List.map
      (fun (img : Draft.local_image) -> img.Draft.path)
      c.attachments.Draft.local_images
  in
  let original_pastes = c.pending_pastes in
  let input_starts_with_space =
    String.length original_input > 0 && original_input.[0] = ' '
  in
  c.recent_submission_mention_bindings <- [];
  let text = ref original_input in
  let elements = ref original_elements in
  if pending_paste_handling = Expand && c.pending_pastes <> [] then begin
    let expanded, expanded_elements =
      expand_pending_pastes !text !elements c.pending_pastes
    in
    text := expanded;
    elements := expanded_elements
  end;
  if c.config.Catalog.trim_submission then begin
    let expanded_input = !text in
    text := trim_string !text;
    elements := trim_text_elements expanded_input !text !elements
  end;
  let restore () =
    set_text_content_with_command_prefix c original_input
      original_elements original_images original_bindings
      command_prefix;
    c.pending_pastes <- original_pastes;
    Edit.set_cursor c.textarea (String.length original_input)
  in
  let unknown =
    if slash_validation = Immediate then
      validate_unknown !text input_starts_with_space
    else None
  in
  match unknown with
  | Some name ->
      record c
        (Insert_history_cell
           ( Printf.sprintf
               "Unrecognized command '/%s'. Type \"/\" for a list of \
                supported commands."
               name,
             false ));
      restore ();
      None
  | None ->
      let actual_chars = char_count !text in
      if actual_chars > max_user_input_text_chars then begin
        record c
          (Insert_history_cell
             ( Printf.sprintf
                 "Message exceeds the maximum length of %d \
                  characters (%d provided)."
                 max_user_input_text_chars actual_chars,
               true ));
        restore ();
        if c.hint_override then
          record c
            (Footer_flash
               (Printf.sprintf "Message too long; limit %d characters"
                  max_user_input_text_chars));
        None
      end
      else begin
        Core.set_text_clearing_elements c.textarea "";
        c.is_bash_mode <- false;
        ignore
          (Draft.prune_local_images_for_submission c.attachments !text
             (List.map
                (fun el ->
                  { Draft.id = 0; range = el.range;
                    placeholder =
                      Option.value el.placeholder ~default:"" })
                !elements));
        if
          trim_string !text = ""
          && Draft.attachments_is_empty c.attachments
        then None
        else begin
          c.recent_submission_mention_bindings <- original_bindings;
          let action =
            queued_action (trim_string original_input) !text
              (slash_validation = Deferred)
          in
          if
            record_history
            && (!text <> ""
                || not (Draft.attachments_is_empty c.attachments))
          then begin
            let preserve_literal_paste =
              slash_commands_enabled
              && ((String.length !text > 0 && !text.[0] = '!'
                   && not
                        (let trimmed = trim_string original_input in
                         String.length trimmed > 0
                         && trimmed.[0] = '!'))
                  || (original_pastes <> [] && is_goal_prompt !text))
            in
            let history_text, history_elements =
              if preserve_literal_paste then
                let history_text = trim_string original_input in
                ( history_text,
                  trim_text_elements original_input history_text
                    original_elements )
              else (!text, !elements)
            in
            record c
              (Record_history
                 { text = history_text;
                   text_elements = history_elements;
                   local_image_paths =
                     List.map
                       (fun (img : Draft.local_image) -> img.Draft.path)
                       c.attachments.Draft.local_images;
                   remote_image_urls =
                     c.attachments.Draft.remote_image_urls;
                   mention_bindings = original_bindings;
                   pending_pastes =
                     (if
                        pending_paste_handling = Preserve
                        || preserve_literal_paste
                      then original_pastes
                      else []) })
          end;
          c.pending_pastes <- [];
          Some (!text, !elements, action)
        end
      end

let prepare_submission_text c ~record_history ~validate_unknown
    ~queued_action ~is_goal_prompt ~slash_commands_enabled =
  Option.map
    (fun (text, elements, _) -> (text, elements))
    (prepare_submission_text_with_options c ~record_history
       ~slash_validation:Immediate ~pending_paste_handling:Expand
       ~validate_unknown ~queued_action ~is_goal_prompt
       ~slash_commands_enabled)

(* ---- slash dispatch ---- *)

type slash_command_item = {
  name : string;
  is_service_tier : bool;
  available_during_task : bool;
  requires_dispatch_validation : bool;
}

let reject_slash_command_if_unavailable c command =
  if
    (not c.is_task_running) || command.available_during_task
    || command.requires_dispatch_validation
  then false
  else begin
    record c
      (Insert_history_cell
         ( Printf.sprintf
             "'/%s' is disabled while a task is in progress."
             command.name,
           true ));
    true
  end

let stage_slash_command_history_text c text =
  c.pending_slash_command_history <-
    Some
      { text;
        text_elements = current_text_elements c;
        local_image_paths =
          List.map
            (fun (img : Draft.local_image) -> img.Draft.path)
            c.attachments.Draft.local_images;
        remote_image_urls = c.attachments.Draft.remote_image_urls;
        mention_bindings = snapshot_mention_bindings c;
        pending_pastes = c.pending_pastes }

let stage_slash_command_history c command =
  if command.name <> "clear" then
    stage_slash_command_history_text c
      (trim_string c.textarea.Core.text)

let stage_selected_slash_command_history c command_name =
  if command_name <> "clear" then
    stage_slash_command_history_text c ("/" ^ command_name)

let try_dispatch_bare_slash_command c ~bare_command =
  match bare_command c.textarea.Core.text with
  | None -> None
  | Some command ->
      if reject_slash_command_if_unavailable c command then begin
        stage_slash_command_history c command;
        record_pending_slash_command_history c;
        Some Result_none
      end
      else begin
        stage_slash_command_history c command;
        if not command.requires_dispatch_validation then begin
          Core.set_text_clearing_elements c.textarea "";
          c.is_bash_mode <- false
        end;
        Some
          (if command.is_service_tier then
             Service_tier_command command.name
           else Command command.name)
      end

let slash_args_elements rest rest_offset (elements : text_element list) =
  List.filter_map
    (fun el ->
      let s, e = el.range in
      if e <= rest_offset || s >= rest_offset + String.length rest
      then None
      else
        Some
          { el with
            range =
              ( max 0 (s - rest_offset),
                min (String.length rest) (e - rest_offset) ) })
    elements

let try_dispatch_slash_command_with_args c ~inline_command =
  match inline_command c.textarea.Core.text with
  | None -> None
  | Some (command, rest, rest_offset) ->
      if reject_slash_command_if_unavailable c command then begin
        stage_slash_command_history c command;
        record_pending_slash_command_history c;
        Some Result_none
      end
      else begin
        stage_slash_command_history c command;
        let args_elements =
          slash_args_elements rest rest_offset
            (current_text_elements c)
        in
        let trimmed_rest = trim_string rest in
        let args_elements =
          trim_text_elements rest trimmed_rest args_elements
        in
        if command.is_service_tier then None
        else
          Some
            (Command_with_args (command.name, trimmed_rest, args_elements))
      end

let prepare_inline_args_submission c ~record_history
    ~validate_unknown ~queued_action ~is_goal_prompt
    ~slash_commands_enabled ~prepared_args =
  match
    prepare_submission_text c ~record_history ~validate_unknown
      ~queued_action ~is_goal_prompt ~slash_commands_enabled
  with
  | None -> None
  | Some (prepared_text, prepared_elements) -> (
      match prepared_args prepared_text with
      | None -> None
      | Some (rest, rest_offset) ->
          let args_elements =
            slash_args_elements rest rest_offset prepared_elements
          in
          let trimmed_rest = trim_string rest in
          let args_elements =
            trim_text_elements rest trimmed_rest args_elements
          in
          Core.enter_vim_insert_mode c.textarea;
          Some (trimmed_rest, args_elements))

let handle_parent_owned_submission c ~slash_commands_enabled
    ~command_of_name =
  if not c.blocks_direct_input then None
  else
    let text = current_text c in
    let allowed =
      match Catalog.parse_slash_name text with
      | None -> false
      | Some name -> (
          let args =
            let rest =
              String.sub text (String.length name + 1)
                (String.length text - String.length name - 1)
            in
            trim_string rest
          in
          match command_of_name name with
          | Some command ->
              (name = command.name
               || (command.name = "rc" && name = "remote"))
              && Catalog.parent_owned_command_is_allowed command.name
                   args
          | None -> false)
    in
    if
      slash_commands_enabled && String.length text > 0
      && text.[0] = '/' && allowed
    then None
    else Some (Parent_owned_input_blocked, true)

let reset_vim_mode_after_successful_dispatch c result
    ~requires_dispatch_validation ~reset_vim_mode =
  let dispatched =
    match result with
    | Submitted _ | Queued _ | Command _ | Service_tier_command _
    | Command_with_args _ ->
        true
    | Result_none | Parent_owned_input_blocked -> false
  in
  if dispatched && not (requires_dispatch_validation result) then begin
    c.edit_history_cleared <- true;
    if c.config.Catalog.reset_vim_on_submission then reset_vim_mode ()
  end

type submission_host = {
  flush_paste_burst : int -> unit;
  handle_paste_enter : int -> bool;
  guard_pending_image : unit -> bool;
  flush_before_modified : unit -> string option;
  apply_paste : string -> unit;
  is_bang_shell_command : unit -> bool;
  slash_commands_enabled : bool;
  should_parse_on_dequeue : string -> bool;
  persistent_command_description : string option;
  validate_unknown : string -> bool -> string option;
  queued_action : string -> string -> bool -> string;
  is_goal_prompt : string -> bool;
  bare_command : string -> slash_command_item option;
  inline_command :
    string -> (slash_command_item * string * int) option;
  command_of_name : string -> slash_command_item option;
  requires_dispatch_validation : input_result -> bool;
  reset_vim_mode : unit -> unit;
}

let handle_submission_with_time c should_queue now host =
  host.flush_paste_burst now;
  if (not should_queue) && host.handle_paste_enter now then
    (Result_none, true)
  else if host.guard_pending_image () then (Result_none, true)
  else
    match
      handle_parent_owned_submission c
        ~slash_commands_enabled:host.slash_commands_enabled
        ~command_of_name:host.command_of_name
    with
    | Some result -> result
    | None ->
        if should_queue then begin
          (match host.flush_before_modified () with
           | Some pasted -> host.apply_paste pasted
           | None -> ());
          let visible_shell = host.is_bang_shell_command () in
          let original_input = current_text c in
          let original_elements = current_text_elements c in
          let original_pastes = c.pending_pastes in
          let raw_text = c.textarea.Core.text in
          let defer = host.should_parse_on_dequeue raw_text in
          let preserve_pastes =
            defer
            && host.persistent_command_description = None
            && c.pending_pastes <> []
            && Catalog.parse_slash_name raw_text = Some "goal"
          in
          match
            prepare_submission_text_with_options c
              ~record_history:true
              ~slash_validation:(if defer then Deferred else Immediate)
              ~pending_paste_handling:
                (if preserve_pastes then Preserve else Expand)
              ~validate_unknown:host.validate_unknown
              ~queued_action:host.queued_action
              ~is_goal_prompt:host.is_goal_prompt
              ~slash_commands_enabled:host.slash_commands_enabled
          with
          | None -> (Result_none, true)
          | Some (text, elements, action) ->
              let action, text, elements, pastes =
                if
                  String.length text > 0 && text.[0] = '!'
                  && not visible_shell
                then
                  let text = trim_string original_input in
                  ( "literal", text,
                    trim_text_elements original_input text
                      original_elements,
                    original_pastes )
                else
                  ( action, text, elements,
                    if preserve_pastes then original_pastes else [] )
              in
              ( Queued
                  { text; text_elements = elements; action;
                    pending_pastes = pastes },
                true )
        end
        else
          match
            try_dispatch_bare_slash_command c
              ~bare_command:host.bare_command
          with
          | Some result -> (result, true)
          | None ->
              let visible_shell = host.is_bang_shell_command () in
              let command_prefix = command_prefix_of c in
              let original_input = current_text c in
              let original_elements = current_text_elements c in
              let original_bindings = snapshot_mention_bindings c in
              let original_images =
                List.map
                  (fun (img : Draft.local_image) -> img.Draft.path)
                  c.attachments.Draft.local_images
              in
              let original_pastes = c.pending_pastes in
              (match
                 try_dispatch_slash_command_with_args c
                   ~inline_command:host.inline_command
               with
               | Some result -> (result, true)
               | None -> (
                   match
                     prepare_submission_text c ~record_history:true
                       ~validate_unknown:host.validate_unknown
                       ~queued_action:host.queued_action
                       ~is_goal_prompt:host.is_goal_prompt
                       ~slash_commands_enabled:
                         host.slash_commands_enabled
                   with
                   | Some (text, elements) ->
                       if
                         host.slash_commands_enabled
                         && String.length text > 0 && text.[0] = '!'
                         && not visible_shell
                       then
                         let text = trim_string original_input in
                         ( Queued
                             { text;
                               text_elements =
                                 trim_text_elements original_input text
                                   original_elements;
                               action = "literal";
                               pending_pastes = original_pastes },
                           true )
                       else (Submitted (text, elements), true)
                   | None ->
                       let flash = c.footer_flash in
                       set_text_content_with_command_prefix c
                         original_input original_elements
                         original_images original_bindings
                         command_prefix;
                       c.pending_pastes <- original_pastes;
                       c.footer_flash <- flash;
                       (Result_none, true)))

let handle_submission c should_queue ~now host =
  let result = handle_submission_with_time c should_queue now host in
  reset_vim_mode_after_successful_dispatch c (fst result)
    ~requires_dispatch_validation:host.requires_dispatch_validation
    ~reset_vim_mode:host.reset_vim_mode;
  result

let prepare_startup_submission c should_queue ~now host =
  (* Startup's plain-text editor cannot show shell mode. *)
  if host.is_bang_shell_command () then Result_none
  else fst (handle_submission c should_queue ~now host)

let handle_remote_image_selection_key c ~code ~mouse_selection
    ~begin_direct_edit ~finish_edit ~delegate =
  if mouse_selection <> None then None
  else
    let removes =
      (code = "delete" || code = "backspace")
      && c.attachments.Draft.selected_remote_image_index <> None
    in
    let started = removes && begin_direct_edit () in
    let result = delegate () in
    if started then finish_edit ();
    result

(* ---- key dispatch / non-ASCII ---- *)

type key_dispatch = {
  wants_vim_search_key : bool;
  handle_input_basic : unit -> input_result * bool;
  handle_history_search_key : unit -> input_result * bool;
  handle_edit_history_key : unit -> bool;
  is_history_search_key : bool;
  begin_history_search : unit -> input_result * bool;
  handle_paste_tab : unit -> bool;
  handle_slash_popup : unit -> input_result * bool;
  handle_slash_argument_key : unit -> input_result * bool;
  handle_file_popup : unit -> input_result * bool;
  handle_skill_popup : unit -> input_result * bool;
  handle_mentions_v2_popup : unit -> input_result * bool;
  handle_without_popup : unit -> input_result * bool;
  requires_dispatch_validation : input_result -> bool;
  reset_vim_mode : unit -> unit;
}

let handle_key_event_inner c dispatch =
  if
    (not c.history_search_active) && c.popup = Popup_none
    && dispatch.wants_vim_search_key
  then dispatch.handle_input_basic ()
  else if c.history_search_active then
    dispatch.handle_history_search_key ()
  else if dispatch.handle_edit_history_key () then (Result_none, true)
  else if dispatch.is_history_search_key then
    dispatch.begin_history_search ()
  else if dispatch.handle_paste_tab () then (Result_none, true)
  else
    let result =
      match c.popup with
      | Popup_command -> dispatch.handle_slash_popup ()
      | Popup_argument -> dispatch.handle_slash_argument_key ()
      | Popup_file -> dispatch.handle_file_popup ()
      | Popup_skill -> dispatch.handle_skill_popup ()
      | Popup_mention_v2 -> dispatch.handle_mentions_v2_popup ()
      | Popup_none -> dispatch.handle_without_popup ()
    in
    reset_vim_mode_after_successful_dispatch c (fst result)
      ~requires_dispatch_validation:
        dispatch.requires_dispatch_validation
      ~reset_vim_mode:dispatch.reset_vim_mode;
    sync_popups c;
    result

type non_ascii_host = {
  try_append_char_if_active : string -> int -> bool;
  flush_before_modified : unit -> string option;
  apply_paste : string -> unit;
  on_plain_char_no_hold : int -> [ `Buffer_append | `Begin_buffer of int | `None ];
  append_char_to_buffer : string -> int -> unit;
  decide_begin_buffer :
    int -> string -> int -> (int * string) option;
  retract_paste_burst : int -> bool;
  begin_retroactive_paste_edit : int -> unit;
  clear_after_explicit_paste : unit -> unit;
  textarea_input : unit -> unit;
}

(* IME path: never hold the first char; a detected burst
   retro-grabs already-inserted prefix text. *)
let handle_non_ascii_char c ch now host =
  if c.disable_paste_burst then begin
    host.textarea_input ();
    let text_after = c.textarea.Core.text in
    c.pending_pastes <-
      List.filter
        (fun (placeholder, _) -> contains_sub text_after placeholder)
        c.pending_pastes;
    (Result_none, true)
  end
  else if host.try_append_char_if_active ch now then (Result_none, true)
  else begin
    (match host.flush_before_modified () with
     | Some pasted -> host.apply_paste pasted
     | None -> ());
    let buffered =
      match host.on_plain_char_no_hold now with
      | `Buffer_append ->
          host.append_char_to_buffer ch now;
          true
      | `Begin_buffer retro_chars -> (
          let cur = c.textarea.Core.cursor_pos in
          let txt = c.textarea.Core.text in
          let safe_cur = clamp_to_char_boundary txt cur in
          let before = String.sub txt 0 safe_cur in
          match host.decide_begin_buffer now before retro_chars with
          | Some (start_byte, grabbed) ->
              if grabbed = "" || host.retract_paste_burst start_byte
              then begin
                host.begin_retroactive_paste_edit start_byte;
                host.append_char_to_buffer ch now;
                true
              end
              else begin
                host.clear_after_explicit_paste ();
                false
              end
          | None -> false)
      | `None -> false
    in
    if buffered then (Result_none, true)
    else begin
      (match host.flush_before_modified () with
       | Some pasted -> host.apply_paste pasted
       | None -> ());
      let elements_before = Edit.element_payloads c.textarea in
      host.textarea_input ();
      ignore (reconcile_deleted_elements c elements_before);
      (Result_none, true)
    end
  end
