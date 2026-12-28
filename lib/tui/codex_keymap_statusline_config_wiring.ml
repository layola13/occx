(* Live wiring for keymap / statusline / terminal-title
   config readback (occx closing wiring-debt line D,
   2026-12-28).

   Audit finding (bucket 1, must clear before closing):
   the /keymap capture, /statusline setup and /title
   setup surfaces persist to config.toml
   (Codex_session_supply.persist_report) and report
   success, but nothing read those values back: a
   rebound shortcut never fired, and the status line /
   terminal title reverted to defaults on restart.
   Main-path setup entries were silent no-ops.

   This adapter is the live caller:
   - keymap: config entries resolve through the pinned
     Codex_keymap_config_resolution_state.resolve
     (conflicts / reserved keys are errors naming both
     actions, never a silent winner; on error the
     defaults stay and the caller shows the notice).
     In the main view, a key matching a resolved
     binding of a representative global action is
     translated to that action's default key so the
     existing live handlers run unchanged; the old
     default key is suppressed when the action was
     rebound or explicitly unbound.  Representative
     actions: app open_transcript / open_warnings /
     open_external_editor / copy / clear_terminal /
     toggle_raw_output, plus the global leader prefix.
     Registered partials (bucket 2): editor/composer/
     vim/list/approval contexts, chord completions
     beyond leader-p, printable bindings (typing
     arbitration), and fixed main-path keys
     (enter/tab/esc/backspace) are not translated.
   - statusline: configured tui.status_line items
     canonicalise through Codex_status_items (aliases
     resolved, duplicates/unknown dropped, first
     position kept) and seed chat.status_line_items;
     paint projects exactly those items, unavailable
     values omitted, never invented.
   - title: configured tui.terminal_title items
     project in configured order; unset keeps the
     historical spinner + project title byte-for-byte. *)

module Resolution = Codex_keymap_config_resolution_state

(* ---------- keymap: load / resolve ---------- *)

type keymap_state = {
  resolved : Resolution.resolved;
  explicit : (string * string) list;
  (* (context, action) with a config entry, in
     resolved context spelling (global -> app) *)
  chord_only : (string * string) list;
  (* explicit entries whose specs are all chords:
     their default key is NOT suppressed, because the
     chord completion is not dispatched yet *)
}

let default_keymap_state =
  { resolved = Resolution.defaults_resolved;
    explicit = [];
    chord_only = [] }

let keymap_state_of_entries entries =
  let config =
    List.map
      (fun (ctx, action, specs) ->
        { Resolution.ctx; action; specs })
      entries
  in
  match Resolution.resolve config with
  | Error _ as err -> err
  | Ok resolved ->
      let explicit =
        List.map
          (fun (ctx, action, _) ->
            let ctx =
              if ctx = "global" then
                if
                  List.mem action
                    Resolution.composer_fallback_actions
                then "composer"
                else "app"
              else ctx
            in
            (ctx, action))
          entries
      in
      let chord_only =
        List.filter_map
          (fun (ctx, action, specs) ->
            let ctx =
              if ctx = "global" then "app" else ctx
            in
            if
              specs <> []
              && List.for_all
                   (fun spec -> String.contains spec ' ')
                   specs
            then Some (ctx, action)
            else None)
          entries
      in
      Ok { resolved; explicit; chord_only }

let current_keymap = ref default_keymap_state
let current_title_items : string list option ref = ref None

(* Load config readback once per session start (and
   after a /keymap capture persists a rebind).  On a
   resolution error the defaults stay in force and the
   error is returned for a visible notice. *)
let load_from_config () =
  current_title_items :=
    Codex_session_supply.terminal_title_config_items ();
  match
    keymap_state_of_entries
      (Codex_session_supply.keymap_config_entries ())
  with
  | Ok state ->
      current_keymap := state;
      Ok ()
  | Error message ->
      current_keymap := default_keymap_state;
      Error message

let install_keymap_state state = current_keymap := state
let install_title_items items = current_title_items := items

(* ---------- keymap: event <-> spec ---------- *)

let spec_of_event (ev : Codex_key.event) =
  let open Codex_key in
  let key =
    match ev.code with
    | Char c ->
        if c = ' ' then "space"
        else if c = '-' then "minus"
        else String.make 1 (Char.lowercase_ascii c)
    | Text t -> String.lowercase_ascii t
    | Enter -> "enter"
    | Tab | Back_tab -> "tab"
    | Esc -> "esc"
    | Backspace -> "backspace"
    | Delete -> "delete"
    | Left -> "left"
    | Right -> "right"
    | Up -> "up"
    | Down -> "down"
    | Home -> "home"
    | End -> "end"
    | Page_up -> "page-up"
    | Page_down -> "page-down"
    | Insert -> "insert"
    | F n -> "f" ^ string_of_int n
    | Null | Modifier _ | Caps_lock | Menu | Print_screen
    | Scroll_lock | Pause ->
        ""
  in
  if key = "" then None
  else
    let shift =
      ev.modifiers.shift || ev.code = Back_tab
      ||
      match ev.code with
      | Char c -> c >= 'A' && c <= 'Z'
      | _ -> false
    in
    let parts =
      (if ev.modifiers.ctrl then [ "ctrl" ] else [])
      @ (if ev.modifiers.alt then [ "alt" ] else [])
      @ (if shift then [ "shift" ] else [])
      @ (if ev.modifiers.super_ then [ "super" ] else [])
      @ [ key ]
    in
    Some (String.concat "-" parts)

let event_of_spec spec =
  let parts = String.split_on_char '-' spec in
  let rec split mods = function
    | m :: rest
      when List.mem m [ "ctrl"; "alt"; "shift"; "super" ]
           && rest <> [] ->
        split (m :: mods) rest
    | rest -> (mods, String.concat "-" rest)
  in
  let mods, key = split [] parts in
  let modifiers : Codex_key.modifiers =
    { ctrl = List.mem "ctrl" mods;
      alt = List.mem "alt" mods;
      shift = List.mem "shift" mods;
      super_ = List.mem "super" mods }
  in
  let open Codex_key in
  let code =
    match key with
    | "enter" -> Some Enter
    | "tab" -> Some Tab
    | "esc" -> Some Esc
    | "backspace" -> Some Backspace
    | "delete" -> Some Delete
    | "left" -> Some Left
    | "right" -> Some Right
    | "up" -> Some Up
    | "down" -> Some Down
    | "home" -> Some Home
    | "end" -> Some End
    | "page-up" -> Some Page_up
    | "page-down" -> Some Page_down
    | "insert" -> Some Insert
    | "space" -> Some (Char ' ')
    | "minus" -> Some (Char '-')
    | _ ->
        if
          String.length key > 1
          && key.[0] = 'f'
          && String.for_all
               (fun c -> c >= '0' && c <= '9')
               (String.sub key 1 (String.length key - 1))
        then
          Option.map
            (fun n -> F n)
            (int_of_string_opt
               (String.sub key 1 (String.length key - 1)))
        else if String.length key = 1 then Some (Char key.[0])
        else None
  in
  Option.map (fun code -> { code; modifiers }) code

(* A binding the translation layer may fire in the main
   view: it must not intercept typing (printable) or
   fixed main-path keys. *)
let translatable_binding spec =
  let form = Resolution.match_form spec in
  let parts = String.split_on_char '-' form in
  let has_strong_mod =
    List.exists
      (fun m -> List.mem m parts)
      [ "ctrl"; "alt"; "super" ]
  in
  let key =
    match List.rev parts with k :: _ -> k | [] -> ""
  in
  let named =
    List.mem key
      [ "enter"; "tab"; "esc"; "backspace"; "delete";
        "left"; "right"; "up"; "down"; "home"; "end";
        "page-up"; "page-down"; "insert" ]
    || (String.length key > 1 && key.[0] = 'f')
  in
  (has_strong_mod || named)
  && not
       (List.mem form
          [ "enter"; "tab"; "esc"; "backspace"; "delete";
            "ctrl-c"; "ctrl-d"; "ctrl-z"; "ctrl-v" ])

(* Representative global actions with a live main-view
   handler, as (context, action, default spec).  The
   default spec is the event the existing handler
   already dispatches on. *)
let representative_actions =
  [ ("app", "open_transcript", "ctrl-t");
    ("app", "open_warnings", "f2");
    ("app", "open_external_editor", "ctrl-g");
    ("app", "copy", "ctrl-o");
    ("app", "clear_terminal", "ctrl-l");
    ("app", "toggle_raw_output", "alt-r") ]

type key_decision =
  | Pass (* dispatch the event unchanged *)
  | Translate of Codex_key.event
  | Suppress (* rebound/unbound default: swallow *)

let decision_of_state state (ev : Codex_key.event) =
  match spec_of_event ev with
  | None -> Pass
  | Some spec ->
      let form = Resolution.match_form spec in
      let matches binding =
        Resolution.match_form binding = form
      in
      (* leader prefix: configured leader translates to
         the live ctrl-x prefix; ctrl-x itself is
         suppressed once the leader moves *)
      let leader_decision =
        match state.resolved.leader with
        | Some leader when matches leader ->
            if translatable_binding leader then
              Some
                (Translate
                   (Codex_key.with_ctrl (Codex_key.Char 'x')))
            else Some Pass
        | Some _ when form = "ctrl-x" -> Some Suppress
        | _ -> None
      in
      (match leader_decision with
       | Some decision -> decision
       | None ->
           let translated =
             List.find_map
               (fun (ctx, action, default_spec) ->
                 let bindings =
                   Resolution.bindings state.resolved ctx
                     action
                 in
                 if
                   List.exists
                     (fun b ->
                       matches b && translatable_binding b)
                     bindings
                   && form <> default_spec
                 then
                   Option.map
                     (fun event -> Translate event)
                     (event_of_spec default_spec)
                 else None)
               representative_actions
           in
           (match translated with
            | Some decision -> decision
            | None ->
                let suppressed =
                  List.exists
                    (fun (ctx, action, default_spec) ->
                      form = default_spec
                      && List.mem (ctx, action) state.explicit
                      && not
                           (List.mem (ctx, action)
                              state.chord_only)
                      && not
                           (List.exists matches
                              (Resolution.bindings
                                 state.resolved ctx action)))
                    representative_actions
                in
                if suppressed then Suppress else Pass))

let key_decision ev = decision_of_state !current_keymap ev

(* ---------- statusline config items ---------- *)

(* Configured items canonicalised; unset or all-unknown
   keeps the defaults (an explicit empty list blanks
   the line, as --clear does). *)
let status_line_items_of_config = function
  | None -> Codex_status_items.default_ids
  | Some [] -> []
  | Some configured -> (
      match
        Codex_status_items.canonical_enabled_ids configured
      with
      | [] -> Codex_status_items.default_ids
      | items -> items)

let configured_status_line_items () =
  status_line_items_of_config
    (Codex_session_supply.status_line_config_items ())

(* Value projection for the items with a live source;
   unavailable items yield "" and are omitted, never
   invented (limits/tokens/branch/provider stay
   registered no-supply). *)
let status_item_value ~model_label ~cwd_display
    (chat : Codex_chatwidget.t) item =
  match item with
  | "model" | "model-with-reasoning" -> model_label
  | "current-dir" -> cwd_display
  | "project-name" ->
      let base = Filename.basename cwd_display in
      if base = "" || base = "/" then cwd_display else base
  | "thread-name" -> (
      match chat.thread_name with Some n -> n | None -> "")
  | "thread-title" -> (
      match (chat.thread_name, chat.thread_id) with
      | Some n, _ -> n
      | None, Some id -> id
      | None, None -> "")
  | "thread-id" -> (
      match chat.thread_id with Some id -> id | None -> "")
  | "run-state" ->
      if Codex_chatwidget.is_task_running chat then
        "Working"
      else "Ready"
  | "raw-output" -> if chat.raw_output_mode then "raw" else ""
  | _ -> ""

let status_line_parts ~model_label ~cwd_display
    (chat : Codex_chatwidget.t) =
  chat.status_line_items
  |> List.map (fun item ->
         (item, status_item_value ~model_label ~cwd_display chat item))
  |> List.filter (fun (_, value) -> value <> "")

(* ---------- terminal title config items ---------- *)

let default_title_items =
  [ "activity"; "thread-name"; "project-name" ]

(* Project configured title items in order.  [activity]
   is the spinner while working, the action-required
   marker while an approval blocks, omitted when idle.
   Unavailable items are omitted. *)
let title_of_items items ~working ~approval_pending
    ~spinner ~project ~cwd_display ~model_label
    ~thread_name ~thread_id =
  let part = function
    | "activity" ->
        if approval_pending then Some "[ ! ] Action Required"
        else if working then Some spinner
        else None
    | "app-name" -> Some "Codex"
    | "project-name" -> Some project
    | "current-dir" -> Some cwd_display
    | "run-state" ->
        Some (if working then "Working" else "Ready")
    | "thread-name" -> thread_name
    | "thread-title" -> (
        match (thread_name, thread_id) with
        | Some _ as name, _ -> name
        | None, id -> id)
    | "thread-id" -> thread_id
    | "model" | "model-with-reasoning" ->
        if model_label = "" then None else Some model_label
    | _ -> None
  in
  items |> List.filter_map part |> String.concat " | "

let configured_title_items () = !current_title_items
