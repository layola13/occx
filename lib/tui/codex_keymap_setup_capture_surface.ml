(* Keymap setup menus/edit/debug + onboarding fixed keys surface.
   Upstream: keymap_setup.rs (19 residual declarations),
   keymap_setup/debug.rs (12) and onboarding/keys.rs (11) non-test
   bodies at 52baeae.  Selection views are header/item records with
   app-event actions; config slots are (context, action) assoc
   entries.  ococ overlap: tui_dialog picker and permission key
   shapes registered only; menu wording, edit intents and config
   key specs are codex surface. *)

let keymap_action_menu_view_id = "keymap-action-menu"
let keymap_replace_binding_menu_view_id = "keymap-replace-binding-menu"
let max_function_key = 24

type edit_intent =
  | Replace_all | Add_alternate | Replace_one of string

type capture_mode = Single_key | Chord | Leader_chord

type app_event =
  | Open_keymap_capture of string * string * edit_intent * capture_mode
  | Open_keymap_replace_binding_menu of string * string
  | Open_keymap_action_menu of string * string
  | Keymap_cleared of string * string

type selection_item = {
  name : string;
  description : string option;
  disabled_reason : string option;
  disabled_gutter_marker : string option;
  dismiss_on_select : bool;
  actions : app_event list;
}

let item ?description ?disabled_reason ?disabled_gutter_marker
    ?(dismiss_on_select = false) ?(actions = []) name =
  { name; description; disabled_reason; disabled_gutter_marker;
    dismiss_on_select; actions }

type selection_params = {
  view_id : string option;
  allow_input_when_disconnected : bool;
  header : string list;
  footer_note : string option;
  items : selection_item list;
}

(* key_binding_span: unbound is dim, anything else accent. *)
type span_style = Dim | Accent | Bold | Red | Cyan | Plain
type span = { text : string; style : span_style }

let key_binding_span binding =
  { text = binding; style = (if binding = "unbound" then Dim else Accent) }

let open_capture_action context action intent capture_mode =
  Open_keymap_capture (context, action, intent, capture_mode)

let action_menu_item name description context action intent capture_mode =
  item ~description
    ~actions:[ open_capture_action context action intent capture_mode ]
    name

type descriptor = {
  context_label : string;
  description : string;
}

(* build_keymap_action_menu_params *)
let build_keymap_action_menu_params ~context ~action ~current_bindings
    ~custom_binding ~descriptor ~label ~chord_only ~leader_available =
  let current_binding =
    if current_bindings = [] then "unbound"
    else String.concat ", " current_bindings
  in
  let count = List.length current_bindings in
  let context_label, description =
    match descriptor with
    | Some d -> (d.context_label, d.description)
    | None -> (context, "Configure this shortcut.")
  in
  let header =
    [ "Edit Shortcut";
      label ^ " \xc2\xb7 " ^ context_label;
      "Current " ^ current_binding ^ " \xc2\xb7 "
      ^ (if custom_binding then "Custom root override"
         else "Default keymap");
      "Config `tui.keymap." ^ context ^ "." ^ action ^ "`";
      description ]
  in
  let replace_one =
    if count > 1 then
      [ item ~description:"Choose which existing binding to replace"
          ~actions:[ Open_keymap_replace_binding_menu (context, action) ]
          "Replace one binding..." ]
    else []
  in
  let primary =
    if chord_only then []
    else
      match count with
      | 0 ->
          [ action_menu_item "Set key"
              "Capture a key for this unbound action" context action
              Replace_all Single_key ]
      | 1 ->
          [ action_menu_item "Replace binding"
              (Printf.sprintf "Capture a replacement key for `%s`"
                 current_binding)
              context action Replace_all Single_key;
            action_menu_item "Add alternate binding"
              (Printf.sprintf "Keep `%s` and add another key"
                 current_binding)
              context action Add_alternate Single_key ]
      | _ ->
          [ action_menu_item "Replace all bindings"
              (Printf.sprintf "Replace `%s` with one key" current_binding)
              context action Replace_all Single_key;
            action_menu_item "Add alternate binding"
              (Printf.sprintf "Keep `%s` and add another key"
                 current_binding)
              context action Add_alternate Single_key ]
  in
  let leader_items =
    if action = "leader" then []
    else
      [ item
          ~description:"Capture the key that follows the configured leader"
          ?disabled_reason:
            (if leader_available then None
             else Some "The leader is unbound")
          ~actions:
            [ open_capture_action context action Replace_all Leader_chord ]
          "Use leader..." ]
      @ (if leader_available then []
         else
           [ item
               ~description:"Set a leader before assigning this shortcut"
               ~actions:[ Open_keymap_action_menu ("global", "leader") ]
               "Configure leader..." ])
  in
  let chord_items =
    if action = "leader" then []
    else if count = 0 then
      [ action_menu_item "Set key chord"
          "Capture two consecutive keys for this action" context action
          Replace_all Chord ]
    else
      [ action_menu_item "Replace with key chord"
          (Printf.sprintf "Replace `%s` with a two-stroke key chord"
             current_binding)
          context action Replace_all Chord;
        action_menu_item "Add alternate key chord"
          (Printf.sprintf "Keep `%s` and add a two-stroke key chord"
             current_binding)
          context action Add_alternate Chord ]
  in
  let remove_item =
    item
      ?description:
        (if custom_binding then Some "Restore the default keymap binding"
         else None)
      ?disabled_reason:
        (if custom_binding then None
         else Some "No custom root override to remove")
      ~disabled_gutter_marker:"\xe2\x80\x93"
      ~actions:[ Keymap_cleared (context, action) ]
      "Remove custom binding"
  in
  let back_item =
    item ~description:"Return to the shortcut list" ~dismiss_on_select:true
      "Back to shortcuts"
  in
  { view_id = Some keymap_action_menu_view_id;
    allow_input_when_disconnected = true; header;
    footer_note = Some "Changes write the root `tui.keymap.*` override.";
    items =
      replace_one @ primary @ leader_items @ chord_items
      @ [ remove_item; back_item ] }

let build_keymap_replace_binding_menu_params ~context ~action ~bindings
    ~label ~chord_only =
  let header =
    [ "Replace Binding"; label ^ " \xc2\xb7 " ^ context ^ "." ^ action;
      "Choose the binding to replace." ]
  in
  let items =
    List.concat_map
      (fun binding ->
        (if chord_only then []
         else
           [ item
               ~description:
                 (Printf.sprintf "Replace `%s` with another key" binding)
               ~dismiss_on_select:true
               ~actions:
                 [ open_capture_action context action
                     (Replace_one binding) Single_key ]
               binding ])
        @ (if action = "leader" then []
           else
             [ item
                 ~description:
                   (Printf.sprintf
                      "Replace `%s` with a two-stroke key chord" binding)
                 ~dismiss_on_select:true
                 ~actions:
                   [ open_capture_action context action
                       (Replace_one binding) Chord ]
                 (binding ^ " (key chord)") ]))
      bindings
  in
  { view_id = Some keymap_replace_binding_menu_view_id;
    allow_input_when_disconnected = true; header; footer_note = None; items }

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let build_keymap_conflict_params ~context ~action ~key ~intent ~error =
  let capture_mode =
    if starts_with key "leader " then Leader_chord
    else if String.contains key ' ' then Chord
    else Single_key
  in
  { view_id = None; allow_input_when_disconnected = true;
    header =
      [ "Shortcut Conflict";
        Printf.sprintf "%s.%s cannot use `%s`." context action key; error ];
    footer_note = None;
    items =
      [ item ~description:"Return to key capture for this action"
          ~dismiss_on_select:true
          ~actions:[ open_capture_action context action intent capture_mode ]
          "Pick another key";
        item ~description:"Leave keymap unchanged" ~dismiss_on_select:true
          "Cancel" ] }

type capture_view = {
  context : string;
  action : string;
  intent : edit_intent;
  capture_mode : capture_mode;
  label : string;
  current_binding : string;
}

let build_keymap_capture_view ~context ~action ~intent ~capture_mode ~label
    ~current_binding =
  { context; action; intent; capture_mode; label; current_binding }

(* Config slots: ((context, action), bindings option) list; None slot
   value restores fallback, Some [] explicitly unbinds. *)
type keymap_config = ((string * string) * string list option) list

let unknown_action_error context action =
  Printf.sprintf
    "Unknown keymap action `%s.%s`. Reopen /keymap and choose an action."
    context action

let binding_slot config context action =
  List.assoc_opt (context, action) config

let set_slot config context action value =
  List.map
    (fun (key, old) -> if key = (context, action) then (key, value) else (key, old))
    config

let dedup_bindings bindings =
  List.fold_left
    (fun acc key -> if List.mem key acc then acc else acc @ [ key ])
    [] bindings

type bindings_spec = One of string | Many of string list

let keymap_with_bindings config context action keys =
  match binding_slot config context action with
  | None -> Error (unknown_action_error context action)
  | Some _ ->
      let spec =
        match keys with [ key ] -> One key | keys -> Many keys
      in
      let value =
        match spec with One key -> [ key ] | Many keys -> keys
      in
      Ok (set_slot config context action (Some value), spec)

type edit_outcome =
  | Updated of keymap_config * string list * string
  | Unchanged of string

let keymap_with_edit config ~current_bindings ~context ~action ~key ~intent =
  let next =
    match intent with
    | Replace_all -> Ok [ key ]
    | Add_alternate ->
        if List.mem key current_bindings then
          Error
            (Unchanged
               (Printf.sprintf "No change: `%s.%s` already uses `%s`."
                  context action key))
        else Ok (current_bindings @ [ key ])
    | Replace_one old_key ->
        if not (List.mem old_key current_bindings) then
          Error
            (Unchanged
               (Printf.sprintf
                  "`%s.%s` no longer uses `%s`. Reopen /keymap and choose a binding again."
                  context action old_key))
        else
          Ok
            (dedup_bindings
               (List.map
                  (fun b -> if b = old_key then key else b)
                  current_bindings))
  in
  match next with
  | Error (Unchanged message) ->
      (* ReplaceOne stale is an error upstream; AddAlternate dup is
         Unchanged.  Distinguish by intent. *)
      (match intent with
       | Replace_one _ -> Error message
       | Replace_all | Add_alternate -> Ok (Unchanged message))
  | Error (Updated _) -> assert false
  | Ok next_bindings ->
      if next_bindings = current_bindings then
        Ok
          (Unchanged
             (Printf.sprintf "No change: `%s.%s` already uses `%s`."
                context action key))
      else
        let message =
          match intent with
          | Replace_all ->
              Printf.sprintf "Remapped `%s.%s` to `%s`." context action key
          | Add_alternate ->
              Printf.sprintf "Added `%s` to `%s.%s`." key context action
          | Replace_one old_key ->
              Printf.sprintf "Replaced `%s` with `%s` for `%s.%s`." old_key
                key context action
        in
        (match keymap_with_bindings config context action next_bindings with
         | Ok (config, _) -> Ok (Updated (config, next_bindings, message))
         | Error e -> Error e)

type chord_binding = {
  spec : string;
  prefix_spec : string;
  completion_spec : string;
  available_pairs : (string * string) list;
  leader_prefixes : string list;
}

(* active_binding_specs: configured chord specs win; otherwise plain
   bindings (dispatch tokens filtered by host) plus chord specs,
   expanding partial-leader symbolic forms. *)
let active_binding_specs ~configured_specs ~plain_specs ~chords ~known =
  if not known then Error (unknown_action_error "" "")
  else
    match configured_specs with
    | Some specs -> Ok specs
    | None ->
        let chord_specs =
          List.map
            (fun chord ->
              let partial_leader =
                starts_with chord.spec "leader "
                && List.exists
                     (fun prefix ->
                       not
                         (List.mem (prefix, chord.completion_spec)
                            chord.available_pairs))
                     chord.leader_prefixes
              in
              if partial_leader then
                chord.prefix_spec ^ " " ^ chord.completion_spec
              else chord.spec)
            chords
        in
        Ok (dedup_bindings (plain_specs @ chord_specs))

let keymap_without_custom_binding config context action =
  match binding_slot config context action with
  | None -> Error (unknown_action_error context action)
  | Some _ -> Ok (set_slot config context action None)

let has_custom_binding config context action =
  match binding_slot config context action with
  | None -> Error (unknown_action_error context action)
  | Some value -> Ok (value <> None)

type modifiers = {
  ctrl : bool; alt : bool; shift : bool; super_ : bool; other : bool;
}

let no_modifiers =
  { ctrl = false; alt = false; shift = false; super_ = false; other = false }

let format_key_spec modifiers key =
  let parts =
    (if modifiers.ctrl then [ "ctrl" ] else [])
    @ (if modifiers.alt then [ "alt" ] else [])
    @ (if modifiers.shift then [ "shift" ] else [])
    @ (if modifiers.super_ then [ "super" ] else [])
    @ [ key ]
  in
  String.concat "-" parts

type key_code =
  | Enter | Tab | Back_tab | Backspace | Esc | Delete | Up | Down | Left
  | Right | Home | End | Page_up | Page_down | F of int | Char of char
  | Other_code

let key_parts_to_config_key_spec code modifiers =
  if modifiers.other then
    Error "Only ctrl, alt, shift, and super modifiers can be stored in `tui.keymap`."
  else
    let simple key = Ok (format_key_spec modifiers key) in
    match code with
    | Enter -> simple "enter"
    | Tab -> simple "tab"
    | Back_tab -> Ok (format_key_spec { modifiers with shift = true } "tab")
    | Backspace -> simple "backspace"
    | Esc -> simple "esc"
    | Delete -> simple "delete"
    | Up -> simple "up"
    | Down -> simple "down"
    | Left -> simple "left"
    | Right -> simple "right"
    | Home -> simple "home"
    | End -> simple "end"
    | Page_up -> simple "page-up"
    | Page_down -> simple "page-down"
    | F number when number >= 1 && number <= max_function_key ->
        simple (Printf.sprintf "f%d" number)
    | F _ ->
        Error
          (Printf.sprintf
             "Only function keys F1 through F%d can be stored in `tui.keymap`."
             max_function_key)
    | Char ' ' -> simple "space"
    | Char '-' -> Ok (format_key_spec modifiers "minus")
    | Char ch when Char.code ch < 0x20 ->
        (* normalize_key_parts first: a bare C0 control
           character serializes as its ctrl chord
           (LF -> ctrl-j); ESC has no ctrl letter and
           falls through to the printable-key error. *)
        (match Codex_key.c0_control_char_to_ctrl_char ch with
         | Some ctrl_char when modifiers = no_modifiers ->
             if ctrl_char = ' ' then
               Ok (format_key_spec { modifiers with ctrl = true } "space")
             else
               Ok
                 (format_key_spec { modifiers with ctrl = true }
                    (String.make 1 ctrl_char))
         | _ -> Error "Only printable keys can be stored in `tui.keymap`.")
    | Char '5' when modifiers = { no_modifiers with ctrl = true } ->
        (* Legacy Ctrl+] is reported as Ctrl+5. *)
        Ok (format_key_spec modifiers "]")
    | Char ch ->
        if Char.code ch < 0x21 || Char.code ch > 0x7e then
          Error "Only printable keys can be stored in `tui.keymap`."
        else if ch >= 'A' && ch <= 'Z' then
          Ok
            (format_key_spec { modifiers with shift = true }
               (String.make 1 (Char.lowercase_ascii ch)))
        else simple (String.make 1 ch)
    | Other_code -> Error "That key is not supported by `tui.keymap`."

type key_binding = { code : key_code; modifiers : modifiers }

let binding_to_config_key_spec binding =
  key_parts_to_config_key_spec binding.code binding.modifiers

let key_event_to_config_key_spec binding =
  binding_to_config_key_spec binding

(* ---- keymap_setup/debug.rs ---- *)

let missing_key_hint_delay_ms = 3000
let short_missing_key_hint =
  "Tip: Codex can only inspect keys your terminal sends."
let delayed_missing_key_hint =
  "Still waiting? If nothing changes when you press a key, your terminal is not sending that key to Codex. Only received keys can be assigned as shortcuts."

type debug_match = {
  context : string; action : string; label : string;
  description : string; source_label : string;
}

type keymap_debug_report = {
  detected_label : string;
  config_key : (string, string) result;
  raw_event : string;
  matches : debug_match list;
}

type keymap_debug_view = {
  opened_at_ms : int;
  last_report : keymap_debug_report option;
  complete : bool;
}

let build_keymap_debug_view ~now_ms =
  { opened_at_ms = now_ms; last_report = None; complete = false }

let wrap_text width initial subsequent text =
  let width = max 1 width in
  let words = String.split_on_char ' ' text in
  let rec go indent line acc = function
    | [] -> List.rev (if line = "" then acc else (indent ^ line) :: acc)
    | word :: rest ->
        let candidate = if line = "" then word else line ^ " " ^ word in
        if String.length indent + String.length candidate <= width
           || line = ""
        then go indent candidate acc rest
        else go subsequent word ((indent ^ line) :: acc) rest
  in
  go initial "" [] words

let push_wrapped_dim lines text wrap_width initial subsequent =
  lines @ wrap_text wrap_width initial subsequent text

let should_show_delayed_hint view now_ms =
  view.last_report = None
  && now_ms - view.opened_at_ms >= missing_key_hint_delay_ms

let lines_at view width now_ms =
  let wrap_width = max 1 width in
  let hint =
    if should_show_delayed_hint view now_ms then delayed_missing_key_hint
    else short_missing_key_hint
  in
  let lines =
    [ "Keypress Inspector";
      "Press any key to see what Codex receives. Esc is inspected; Ctrl+C closes." ]
  in
  let lines = push_wrapped_dim lines hint wrap_width "" "" in
  match view.last_report with
  | None -> lines @ [ ""; "Waiting for a keypress..." ]
  | Some report ->
      let lines = lines @ [ ""; "Detected: " ^ report.detected_label ] in
      let lines =
        match report.config_key with
        | Ok config_key -> lines @ [ "Config key: " ^ config_key ]
        | Error error ->
            push_wrapped_dim lines ("unsupported - " ^ error) wrap_width
              "Config key: " "            "
      in
      let lines =
        push_wrapped_dim lines report.raw_event wrap_width "Raw event: "
          "           "
      in
      let lines = lines @ [ ""; "Assigned actions:" ] in
      if report.matches = [] then lines @ [ "  none" ]
      else
        List.fold_left
          (fun lines m ->
            push_wrapped_dim lines
              (Printf.sprintf "%s.%s (%s) - %s [%s]" m.context m.action
                 m.label m.description m.source_label)
              wrap_width "  - " "    ")
          lines report.matches

let keymap_debug_accepts_input_when_disconnected = true
let accepts_input_when_disconnected _view = true

let key_modifiers_debug_label modifiers ~other_label =
  let parts =
    (if modifiers.ctrl then [ "ctrl" ] else [])
    @ (if modifiers.alt then [ "alt" ] else [])
    @ (if modifiers.shift then [ "shift" ] else [])
    @ (match other_label with Some label -> [ label ] | None -> [])
  in
  if parts = [] then "none" else String.concat "|" parts

let key_event_debug_summary ~code_label ~modifiers ~other_label ~kind_label =
  Printf.sprintf "code=%s, modifiers=%s, kind=%s" code_label
    (key_modifiers_debug_label modifiers ~other_label) kind_label

(* ---- onboarding/keys.rs: fixed pre-config shortcuts ---- *)

type fixed_binding = { fixed_code : key_code; fixed_modifiers : modifiers }

let plain code = { fixed_code = code; fixed_modifiers = no_modifiers }
let ctrl code =
  { fixed_code = code; fixed_modifiers = { no_modifiers with ctrl = true } }

let move_up = [ plain Up; plain (Char 'k') ]
let move_down = [ plain Down; plain (Char 'j') ]
let select_first = [ plain (Char '1'); plain (Char 'y') ]
let select_second = [ plain (Char '2'); plain (Char 'n') ]
let select_third = [ plain (Char '3') ]
let select_fourth = [ plain (Char '4') ]
let confirm = [ plain Enter ]
let cancel = [ plain Esc ]
let copy_link = [ plain (Char 'c') ]
let quit = [ plain (Char 'q'); ctrl (Char 'c'); ctrl (Char 'd') ]
let toggle_animation =
  [ ctrl (Char '.');
    { fixed_code = Char '.';
      fixed_modifiers = { no_modifiers with ctrl = true; shift = true } } ]
