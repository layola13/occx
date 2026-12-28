(* Composer draft state, mention rebinding, attachment
   bookkeeping and pending image paste.
   Upstream: bottom_pane/chat_composer/draft_state.rs
   (11 residual), attachment_state.rs (9), image_paste.rs
   (5), history_search_draft.rs (2) at 52baeae.
   Text elements are (id, range, placeholder text).
   ococ overlap: lib/tui_dialog picker rows, tui_input
   chips; attachment numbering is codex. *)

type command_prefix_handling = {
  literal_bang : bool;
  literal_slash : int option;
}

let no_shell = { literal_bang = true; literal_slash = None }

let trim_start_len text =
  let n = String.length text in
  let rec go i =
    if i < n && List.mem text.[i] [ ' '; '\t'; '\n'; '\r' ] then go (i + 1)
    else i
  in
  go 0

(* Resolve the slash only after recall merging produced
   the draft: literal recall of a leading slash records
   its byte offset. *)
let for_recall text literal =
  let lead = trim_start_len text in
  { literal_bang = literal;
    literal_slash =
      (if literal && lead < String.length text && text.[lead] = '/'
       then Some lead
       else None) }

type text_element = {
  id : int;
  range : int * int;
  placeholder : string;
}

type composer_mention_binding = {
  sigil : char;
  mention : string;
  path : string;
}

type draft_state = {
  mutable preview_started_ms : int option;
  mutable text : string;
  mutable cursor : int;
  mutable elements : text_element list;
  mutable literal_slash : int option;
  mutable is_bash_mode : bool;
  mutable implicit_image_paste : int option; (* cancel id *)
  mutable pending_pastes : (string * string) list;
  mutable input_enabled : bool;
  mutable input_disabled_placeholder : string option;
  mutable disable_paste_burst : bool;
  mutable skill_completion_space : int option;
  mutable mention_bindings : (int * composer_mention_binding) list;
  mutable recent_submission_mention_bindings :
    composer_mention_binding list;
  mutable mouse_selection : (int * int) option;
  mutable vim_replace_mode : bool;
  mutable allows_paste_burst : bool;
}

let draft_state_new () =
  { preview_started_ms = None; text = ""; cursor = 0;
    elements = []; literal_slash = None; is_bash_mode = false;
    implicit_image_paste = None; pending_pastes = [];
    input_enabled = true; input_disabled_placeholder = None;
    disable_paste_burst = false; skill_completion_space = None;
    mention_bindings = [];
    recent_submission_mention_bindings = [];
    mouse_selection = None; vim_replace_mode = false;
    allows_paste_burst = true }

let shift_text_element element shift =
  let s = fst element.range + shift in
  let e = snd element.range + shift in
  if s < 0 || e < 0 || s >= e then None
  else Some { element with range = (s, e) }

let is_cloud_plugin_path path =
  let prefix = "plugin://" in
  String.length path >= String.length prefix
  && String.sub path 0 (String.length prefix) = prefix
  || (String.length path >= 9 && String.sub path 0 9 = "cloud://p")

(* Current elements for submission: bash mode shifts by
   the virtual bang; unbound duplicates of bound cloud
   plugin tokens are dropped. *)
let current_text_elements draft =
  let shift = if draft.is_bash_mode then 1 else 0 in
  let plugin_tokens =
    List.filter_map
      (fun el ->
        match List.assoc_opt el.id draft.mention_bindings with
        | Some binding when is_cloud_plugin_path binding.path ->
            Some el.placeholder
        | _ -> None)
      draft.elements
  in
  draft.elements
  |> List.filter (fun el ->
         List.mem_assoc el.id draft.mention_bindings
         || not (List.mem el.placeholder plugin_tokens))
  |> List.filter_map (fun el -> shift_text_element el shift)

let draft_text_elements draft =
  let shift = if draft.is_bash_mode then 1 else 0 in
  List.filter_map (fun el -> shift_text_element el shift) draft.elements

let is_bang_shell_command draft ~shell_commands_enabled =
  shell_commands_enabled && draft.is_bash_mode

let command_prefix draft =
  { literal_bang = not draft.is_bash_mode;
    literal_slash =
      Option.map
        (fun slash -> slash + if draft.is_bash_mode then 1 else 0)
        draft.literal_slash }

(* The space added by skill completion is removed when
   punctuation follows immediately, outside vim replace
   and mouse selection. *)
let skill_completion_space_for_char draft ch =
  let punctuation = ",.;:!?)]}" in
  match draft.skill_completion_space with
  | Some space
    when (String.contains punctuation ch
          || List.mem ch
               [ '\227'; '\239' ] (* CJK punctuation lead bytes *))
         && draft.allows_paste_burst
         && not draft.vim_replace_mode
         && draft.cursor = space + 1
         && draft.mouse_selection = None
         && space < String.length draft.text
         && draft.text.[space] = ' ' ->
      Some space
  | _ -> None

let starts_plaintext_mention text index =
  index = 0
  || List.mem text.[index - 1] [ ' '; '\t'; '\n'; '('; '['; '{' ]

let ends_plaintext_mention text end_ =
  end_ >= String.length text
  || List.mem text.[end_]
       [ ' '; '\t'; '\n'; ','; '.'; ';'; ':'; ')'; ']'; '}' ]

let ends_plaintext_at_dollar_mention text end_ =
  ends_plaintext_mention text end_

(* Find the next rebound mention token: '@' tokens must
   not attach to embedded substrings (emails) or path-like
   tails; '$' keeps its historical matching. *)
let find_next_mention_token_range text token from =
  if token = "" || from >= String.length text then None
  else
    let n = String.length text and m = String.length token in
    let sigil = token.[0] in
    let rec go index =
      if index >= n then None
      else if text.[index] <> sigil then go (index + 1)
      else
        let end_ = index + m in
        if end_ > n then None
        else if String.sub text index m <> token then go (index + 1)
        else
          let starts =
            if sigil = '@' then starts_plaintext_mention text index
            else true
          in
          let ends =
            if sigil = '@' then ends_plaintext_mention text end_
            else ends_plaintext_at_dollar_mention text end_
          in
          if starts && ends then Some (index, end_) else go end_
    in
    go from

(* Rebind snapshot mentions to element ids, scanning
   forward so repeated tokens bind in order.  Structured
   (task/plugin/cloud) mentions prefer existing element
   spans; plain mentions search the text.  [classify]
   reports (is_task, is_cloud, is_hosted_skill). *)
let bind_mentions_from_snapshot draft bindings ~classify ~next_id =
  draft.mention_bindings <- [];
  if bindings <> [] then begin
    let scan_from = ref 0 in
    let plugin_tokens =
      List.filter_map
        (fun b ->
          if is_cloud_plugin_path b.path then
            Some (String.make 1 b.sigil ^ b.mention)
          else None)
        bindings
    in
    List.iter
      (fun binding ->
        let token = String.make 1 binding.sigil ^ binding.mention in
        let is_task, is_cloud, hosted_skill = classify binding in
        let range =
          if is_task || is_cloud || List.mem token plugin_tokens then
            List.find_map
              (fun el ->
                if fst el.range >= !scan_from && el.placeholder = token
                then Some el.range
                else None)
              draft.elements
          else None
        in
        let range =
          match range with
          | Some _ -> range
          | None ->
              if (not is_task) && not hosted_skill then
                find_next_mention_token_range draft.text token !scan_from
              else None
        in
        match range with
        | None -> ()
        | Some range ->
            let id =
              match
                List.find_opt (fun el -> el.range = range) draft.elements
              with
              | Some el -> el.id
              | None ->
                  let id = next_id () in
                  draft.elements <-
                    List.sort
                      (fun a b -> compare (fst a.range) (fst b.range))
                      ({ id; range; placeholder = token }
                       :: draft.elements);
                  id
            in
            draft.mention_bindings <-
              (id, binding) :: draft.mention_bindings;
            scan_from := snd range)
      bindings
  end

(* ---- attachment_state.rs ---- *)

let local_image_label_text number =
  Printf.sprintf "[Image #%d]" number

type local_image = { mutable placeholder : string; path : string }

type attachment_state = {
  mutable local_images : local_image list;
  mutable remote_image_urls : string list;
  mutable selected_remote_image_index : int option;
}

let attachment_state_default () =
  { local_images = []; remote_image_urls = [];
    selected_remote_image_index = None }

let attachments_is_empty st =
  st.local_images = [] && st.remote_image_urls = []

(* Relabel local images after the remote prefix; returns
   (old, new) placeholder renames for the textarea. *)
let relabel_local_images st =
  List.mapi
    (fun index image ->
      let expected =
        local_image_label_text (List.length st.remote_image_urls + index + 1)
      in
      if image.placeholder = expected then None
      else
        let current = image.placeholder in
        image.placeholder <- expected;
        Some (current, expected))
    st.local_images
  |> List.filter_map Fun.id

let clear_remote_image_urls st =
  st.remote_image_urls <- [];
  st.selected_remote_image_index <- None

let set_remote_image_urls st urls =
  st.remote_image_urls <- urls;
  st.selected_remote_image_index <- None;
  relabel_local_images st

let take_remote_image_urls st =
  let urls = st.remote_image_urls in
  st.remote_image_urls <- [];
  st.selected_remote_image_index <- None;
  ignore (relabel_local_images st);
  urls

let reset_local_images st paths =
  st.local_images <-
    List.mapi
      (fun index path ->
        { placeholder =
            local_image_label_text
              (List.length st.remote_image_urls + index + 1);
          path })
      paths;
  st.selected_remote_image_index <- None;
  relabel_local_images st

let prune_local_images_for_submission st text elements =
  if st.local_images <> [] then
    let placeholders =
      List.filter_map
        (fun el ->
          let s, e = el.range in
          if s >= 0 && e <= String.length text && s < e then
            Some (String.sub text s (e - s))
          else None)
        elements
    in
    st.local_images <-
      List.filter
        (fun image -> List.mem image.placeholder placeholders)
        st.local_images

let take_recent_submission_images st =
  let images = st.local_images in
  st.local_images <- [];
  List.map (fun image -> image.path) images

let clear_remote_image_selection st =
  st.selected_remote_image_index <- None

type remote_key = Key_up | Key_down | Key_delete | Key_backspace | Key_other

(* Up enters selection from cursor-at-start, Down leaves
   past the last row, Delete/Backspace removes.  Only
   plain press events.  Returns (handled, renames). *)
let handle_remote_image_selection_key st key ~modifiers_none ~is_press
    ~cursor =
  if
    st.remote_image_urls = [] || not modifiers_none || not is_press
  then (false, [])
  else
    match key with
    | Key_up -> (
        match st.selected_remote_image_index with
        | Some selected ->
            st.selected_remote_image_index <- Some (max 0 (selected - 1));
            (true, [])
        | None ->
            if cursor = 0 then begin
              st.selected_remote_image_index <-
                Some (List.length st.remote_image_urls - 1);
              (true, [])
            end
            else (false, []))
    | Key_down -> (
        match st.selected_remote_image_index with
        | Some selected ->
            if selected + 1 < List.length st.remote_image_urls then
              st.selected_remote_image_index <- Some (selected + 1)
            else clear_remote_image_selection st;
            (true, [])
        | None -> (false, []))
    | Key_delete | Key_backspace -> (
        match st.selected_remote_image_index with
        | None -> (false, [])
        | Some selected ->
            if selected >= List.length st.remote_image_urls then begin
              clear_remote_image_selection st;
              (true, [])
            end
            else begin
              st.remote_image_urls <-
                List.filteri (fun i _ -> i <> selected)
                  st.remote_image_urls;
              st.selected_remote_image_index <-
                (if st.remote_image_urls = [] then None
                 else
                   Some
                     (min selected
                        (List.length st.remote_image_urls - 1)));
              (true, relabel_local_images st)
            end)
    | Key_other -> (false, [])

let remove_deleted_local_placeholders st removed_payloads =
  let before = List.length st.local_images in
  st.local_images <-
    List.filter
      (fun image -> not (List.mem image.placeholder removed_payloads))
      st.local_images;
  let removed = List.length st.local_images <> before in
  let renames = if removed then relabel_local_images st else [] in
  (removed, renames)

(* ---- image_paste.rs ---- *)

type image_paste_host = {
  draft : draft_state;
  mutable input_enabled : bool;
  mutable image_paste_enabled : bool;
  mutable shell_commands_enabled : bool;
  mutable history_search_open : bool;
  mutable vim_query_open : bool;
  mutable pending_image_target : (int * int) option;
  mutable image_submit_blocked : bool;
  mutable cancelled : int list;
}

let accepts_image_paste host =
  host.input_enabled && host.image_paste_enabled
  && not
       (is_bang_shell_command host.draft
          ~shell_commands_enabled:host.shell_commands_enabled)

let reserve_image_paste host cancel_id implicit =
  host.draft.implicit_image_paste <-
    (if implicit then Some cancel_id else None);
  host.pending_image_target <-
    Some (host.draft.cursor, host.draft.cursor);
  host.image_submit_blocked <- false

(* Only an explicit image paste can take precedence over a
   leading shell command; implicit reservations cancel. *)
let prepare_shell_prefix host =
  (match host.draft.implicit_image_paste with
   | Some cancel_id ->
       host.cancelled <- cancel_id :: host.cancelled;
       host.draft.implicit_image_paste <- None
   | None -> ());
  match host.pending_image_target with
  | None -> true
  | Some (start, _) -> start <> 0

let image_paste_is_current host =
  (not host.history_search_open)
  && not host.vim_query_open
  && host.pending_image_target <> None

let guard_pending_image host =
  host.image_submit_blocked <- host.pending_image_target <> None;
  host.image_submit_blocked

(* Finish: flush burst (caller), attach at the reserved
   target, sync popups (caller).  Returns paths to attach
   with their target, or None when the reservation died. *)
let finish_image_paste host files =
  match host.pending_image_target with
  | None -> None
  | Some target ->
      host.pending_image_target <- None;
      host.draft.implicit_image_paste <- None;
      Some (target, files)

(* ---- history_search_draft.rs ---- *)

type composer_draft = {
  text : string;
  cursor : int;
  command_prefix : command_prefix_handling;
  text_elements : text_element list;
  local_image_paths : string list;
  remote_image_urls : string list;
  mention_bindings : composer_mention_binding list;
  pending_pastes : (string * string) list;
}

type draft_snapshot = {
  vim_normal_mode : bool;
  draft : composer_draft;
  command_prefix : command_prefix_handling option;
  local_images : local_image list;
  startup_local_history : string list;
}

(* Snapshot prefers the stored original draft while
   history search owns the preview; local images are
   renumbered after the remote prefix. *)
let draft_snapshot ~search_original ~current ~vim_normal_mode
    ~shell_commands_enabled ~startup_local_history =
  let draft = Option.value search_original ~default:current in
  let attachments = attachment_state_default () in
  ignore (set_remote_image_urls attachments draft.remote_image_urls);
  ignore (reset_local_images attachments draft.local_image_paths);
  { vim_normal_mode;
    draft;
    command_prefix =
      (if
         shell_commands_enabled
         || draft.command_prefix.literal_slash <> None
       then Some draft.command_prefix
       else None);
    local_images = attachments.local_images;
    startup_local_history }

(* Edit the stored draft behind an active search: swap
   preview and original (with edit history / vim state
   carried by the caller as opaque slots), apply the
   edit, swap back.  The unchanged preview is copied only
   before the first background edit. *)
type history_search_session = {
  mutable original_draft : composer_draft;
  mutable preview_draft : composer_draft option;
  mutable original_edit_history : int;
  mutable original_vim_state : int;
}

let edit_stored_draft session current edit =
  match session with
  | None -> edit current
  | Some session ->
      if session.preview_draft = None then
        session.preview_draft <- Some session.original_draft;
      let preview = current in
      let edited = edit session.original_draft in
      session.original_draft <- edited;
      preview
