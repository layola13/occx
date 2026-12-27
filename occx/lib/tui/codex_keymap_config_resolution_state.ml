(* Keymap config resolution state (tui support round 3
   F-line, 2026-12-27).  Executable decision layer for
   upstream src/keymap.rs RuntimeKeymap::from_config /
   for_session: context -> global fallback -> defaults
   precedence, canonical spec parsing, explicit
   unbinding, new-default yield/pruning (a configured
   legacy binding silently retires the newer default it
   overlaps, while an explicit new binding conflicts),
   shadowing/conflict validation across overlapping
   surfaces, and reserved-key guards (printable
   permission shortcuts, Vim count digits, agents
   backspace, unix suspend, fixed interrupt/paste/
   backtrack keys).  Fail-open first: an ambiguous key
   is an error naming both actions, never a silent
   winner, except for the registered yield/prune
   defaults and the agents-dashboard priority over
   list defaults.  Defaults come from Codex_keymap
   (skip_question ctrl-], vim toggle_case and
   vim_search defaults restored there this round).
   Registered unwired gap: the live TUI still resolves
   through its existing surfaces; this module is the
   pinned decision layer, not yet the dispatch caller.
   ococ overlap (tui_keybind shape) registered only. *)

type config_entry = {
  ctx : string;
  action : string;
  specs : string list;
}

type resolved = {
  entries : (string * string * string list) list;
  chords : (string * string * string) list;
  leader : string option;
}

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---- canonical bindings ---- *)

let modifier_order = [ "ctrl"; "alt"; "shift"; "super" ]

let canonical_of_parts mods key =
  let mods =
    List.filter (fun m -> List.mem m mods) modifier_order
  in
  match mods with
  | [] -> key
  | _ -> String.concat "-" mods ^ "-" ^ key

let named_keys =
  [ "enter"; "tab"; "backspace"; "esc"; "delete"; "up";
    "down"; "left"; "right"; "home"; "end"; "page-up";
    "page-down"; "space"; "minus" ]

(* parse_keybinding: exact lowercase modifier prefixes,
   remainder rejoined is the key name; one Unicode
   scalar is a literal; fN must lie in 1..=24; no
   aliases (meta/return/pgup do not parse).  Ctrl-Z
   parses here; suspend reservation is a validation
   guard below, as upstream. *)
let parse_binding spec =
  let parts = String.split_on_char '-' spec in
  let rec mods acc = function
    | [] -> None
    | m :: rest ->
        if List.mem m modifier_order && rest <> [] then
          mods (if List.mem m acc then acc else m :: acc) rest
        else
          let key = String.concat "-" (m :: rest) in
          if List.mem key named_keys then
            Some
              (canonical_of_parts acc
                 (if key = "minus" then "-" else key))
          else if
            String.length key > 1
            && key.[0] = 'f'
            && String.for_all
                 (fun c -> c >= '0' && c <= '9')
                 (String.sub key 1 (String.length key - 1))
          then
            match
              int_of_string_opt
                (String.sub key 1 (String.length key - 1))
            with
            | Some n when n >= 1 && n <= 24 ->
                Some (canonical_of_parts acc ("f" ^ string_of_int n))
            | _ -> None
          else
            match Codex_keymap.canonical_key key with
            | Some k when String.length k <= 4 ->
                (* single scalar literal (canonical_key also
                   maps named keys, handled above) *)
                if List.mem key named_keys then None
                else Some (canonical_of_parts acc key)
            | _ -> None
  in
  mods [] parts

(* Matching identity: legacy ctrl-5 is ctrl-], legacy
   ctrl-7 is ctrl-/ for conflict/yield purposes, and an
   uppercase literal carries shift. *)
let match_form binding =
  let parts = String.split_on_char '-' binding in
  let rec split acc = function
    | m :: rest when List.mem m modifier_order ->
        split (m :: acc) rest
    | rest -> (List.rev acc, String.concat "-" rest)
  in
  let mods, key = split [] parts in
  let mods, key =
    if mods = [ "ctrl" ] && key = "5" then (mods, "]")
    else if
      String.length key = 1 && key.[0] >= 'A' && key.[0] <= 'Z'
    then
      ( (if List.mem "shift" mods then mods else "shift" :: mods),
        String.lowercase_ascii key )
    else (mods, key)
  in
  canonical_of_parts mods key

let primary_binding = function [] -> None | b :: _ -> Some b

(* ---- defaults from Codex_keymap ---- *)

let default_binding (b : Codex_keymap.binding) =
  let mods =
    if b.modifiers = "plain" then []
    else
      String.split_on_char '+' b.modifiers
      |> List.map (fun m -> if m = "control" then "ctrl" else m)
  in
  let key =
    match b.key with
    | "Enter" -> "enter"
    | "Tab" -> "tab"
    | "Esc" -> "esc"
    | "Backspace" -> "backspace"
    | "Delete" -> "delete"
    | "Insert" -> "insert"
    | "Up" -> "up"
    | "Down" -> "down"
    | "Left" -> "left"
    | "Right" -> "right"
    | "Home" -> "home"
    | "End" -> "end"
    | "PageUp" -> "page-up"
    | "PageDown" -> "page-down"
    | " " -> "space"
    | k when String.length k > 1 && k.[0] = 'F' ->
        String.lowercase_ascii k
    | k -> k
  in
  canonical_of_parts mods key

let default_entries =
  List.map
    (fun (e : Codex_keymap.entry) ->
      (e.context, e.action, List.map default_binding e.bindings))
    Codex_keymap.defaults

let bindings resolved ctx action =
  match
    List.find_opt
      (fun (c, a, _) -> c = ctx && a = action)
      resolved.entries
  with
  | Some (_, _, bs) -> bs
  | None -> []

let chord_specs resolved ctx action =
  List.filter_map
    (fun (c, a, s) -> if c = ctx && a = action then Some s else None)
    resolved.chords

(* ---- resolution ---- *)

let pane_actions =
  [ "focus_main_composer"; "focus_sidebar_content";
    "focus_sidebar_tabs"; "hide_pane"; "hide_all_sidebars";
    "close_sidebar_tab"; "sidebar_up"; "sidebar_down";
    "focus_pane_left"; "focus_pane_right";
    "minimize_pane_width"; "maximize_pane_width";
    "equalize_pane_widths"; "resize_panes";
    "move_divider_left"; "move_divider_right";
    "toggle_pane_zoom" ]

let composer_fallback_actions =
  [ "submit"; "queue"; "toggle_shortcuts";
    "history_search_previous"; "history_search_next"; "undo";
    "redo" ]

type explicit = {
  orig_ctx : string;
  xctx : string;
  xaction : string;
  singles : string list;
  chord_list : (string * string) list; (* spec, prefix *)
}

let display_name e =
  if e.orig_ctx = "global" then
    if List.mem e.xaction composer_fallback_actions then
      "composer." ^ e.xaction
    else "global." ^ e.xaction
  else e.xctx ^ "." ^ e.xaction

let explicit_keys e =
  e.singles @ List.map snd e.chord_list

let yield_whole =
  [ ("vim_normal", "start_change_operator");
    ("vim_normal", "substitute_char");
    ("vim_normal", "replace_char");
    ("vim_normal", "repeat_last_change");
    ("vim_normal", "find_forward");
    ("vim_normal", "find_backward");
    ("vim_normal", "till_forward");
    ("vim_normal", "till_backward");
    ("vim_normal", "undo"); ("vim_normal", "redo");
    ("vim_normal", "enter_replace_mode");
    ("vim_normal", "paste_before");
    ("vim_normal", "delete_char_backward");
    ("vim_normal", "substitute_line");
    ("vim_normal", "toggle_case");
    ("vim_operator", "motion_jump_top");
    ("vim_operator", "motion_find_forward");
    ("vim_operator", "motion_find_backward");
    ("vim_operator", "motion_till_forward");
    ("vim_operator", "motion_till_backward");
    ("vim_operator", "select_inner_text_object");
    ("vim_operator", "select_around_text_object");
    ("vim_search", "next"); ("agents", "resume");
    ("agents", "toggle_grouping");
    ("app", "toggle_side_conversation");
    ("chat", "skip_question") ]

let prune_aliases =
  [ ("chat", "decrease_reasoning_effort");
    ("chat", "increase_reasoning_effort");
    ("list", "page_up"); ("list", "page_down");
    ("list", "jump_top"); ("list", "jump_bottom") ]

let main_contexts = [ "app"; "chat"; "composer"; "editor" ]

let overlap_explicit a b =
  a = b
  || (List.mem a main_contexts && List.mem b main_contexts)
  || List.mem (a, b)
       [ ("app", "list"); ("list", "app"); ("app", "approval");
         ("approval", "app"); ("app", "pager"); ("pager", "app");
         ("chat", "list"); ("list", "chat");
         ("list", "approval"); ("approval", "list");
         ("vim_search", "vim_normal");
         ("vim_normal", "vim_search");
         ("vim_search", "vim_operator");
         ("vim_operator", "vim_search") ]

let overlap_strong a b =
  a = b
  || List.mem (a, b)
       [ ("app", "chat"); ("chat", "app") ]
  || List.mem (a, b)
       [ ("app", "list"); ("list", "app"); ("app", "approval");
         ("approval", "app"); ("chat", "list"); ("list", "chat");
         ("list", "approval"); ("approval", "list") ]

let is_digit_key binding =
  String.length binding = 1
  && binding.[0] >= '0' && binding.[0] <= '9'

let is_printable binding =
  let parts = String.split_on_char '-' binding in
  let mods =
    List.filter (fun p -> List.mem p modifier_order) parts
  in
  (not (List.mem "ctrl" mods))
  && (not (List.mem "alt" mods))
  && (not (List.mem "super" mods))
  &&
  let key =
    match List.rev parts with k :: _ -> k | [] -> ""
  in
  String.length key = 1 || key = "space"

let resolve ?(workspace = false) (config : config_entry list) =
  let config =
    if workspace then config
    else
      List.filter
        (fun e ->
          not
            (e.ctx = "global" && List.mem e.action pane_actions))
        config
  in
  let leader_entry =
    List.find_opt
      (fun e -> e.ctx = "global" && e.action = "leader")
      config
  in
  let config =
    List.filter
      (fun e -> not (e.ctx = "global" && e.action = "leader"))
      config
  in
  (* parse explicit entries *)
  let rec parse_entries acc = function
    | [] -> Ok (List.rev acc)
    | (e : config_entry) :: rest ->
        let path = "tui.keymap." ^ e.ctx ^ "." ^ e.action in
        let target_ctx =
          if e.ctx = "global" then
            if List.mem e.action composer_fallback_actions then
              "composer"
            else "app"
          else e.ctx
        in
        let rec parse_specs singles chords = function
          | [] -> Ok (List.rev singles, List.rev chords)
          | spec :: specs ->
              let strokes =
                String.split_on_char ' ' spec
                |> List.filter (fun s -> s <> "")
              in
              let parsed =
                List.map
                  (fun s ->
                    if s = "leader" then Some "leader"
                    else parse_binding s)
                  strokes
              in
              if List.mem None parsed || strokes = [] then
                Error
                  (Printf.sprintf
                     "Invalid `%s` = `%s`. Use values like \
                      `ctrl-a`, `shift-enter`, or `page-down`. \
                      See the Codex keymap documentation for \
                      supported actions and examples."
                     path spec)
              else
                let canon =
                  List.map
                    (function Some s -> s | None -> "")
                    parsed
                in
                if List.length canon = 1 then
                  parse_specs (List.hd canon :: singles) chords
                    specs
                else
                  parse_specs singles
                    (( String.concat " " canon,
                       List.hd canon )
                     :: chords)
                    specs
        in
        (match parse_specs [] [] e.specs with
         | Error _ as err -> err
         | Ok (singles, chords) ->
             (* dedupe by normalized identity, first-seen
                order keeps the primary hint *)
             let singles =
               List.fold_left
                 (fun acc b ->
                   if
                     List.exists
                       (fun p -> match_form p = match_form b)
                       acc
                   then acc
                   else acc @ [ b ])
                 [] singles
             in
             parse_entries
               ({ orig_ctx = e.ctx; xctx = target_ctx;
                  xaction = e.action; singles; chord_list = chords }
                :: acc)
               rest)
  in
  match parse_entries [] config with
  | Error _ as err -> err
  | Ok explicit -> (
      let leader =
        match leader_entry with
        | Some e -> (
            match e.specs with
            | spec :: _ -> parse_binding spec
            | [] -> None)
        | None -> None
      in
      (* reserved-key guards, fail closed *)
      let guard_error =
        List.find_map
          (fun e ->
            let path =
              "tui.keymap." ^ e.orig_ctx ^ "." ^ e.xaction
            in
            let keys = explicit_keys e in
            if List.mem "ctrl-z" (List.map match_form keys) then
              Some
                (path
                 ^ " = `ctrl-z` is reserved for suspend on \
                    unix; choose another key")
            else if
              e.xctx = "chat"
              && List.mem e.xaction
                   [ "previous_permission_mode";
                     "next_permission_mode"; "skip_question";
                     "prompt_stack_back" ]
              && List.exists is_printable e.singles
            then
              Some
                (path
                 ^ " must not use printable keys; permission \
                    shortcuts must not intercept typing")
            else if
              List.mem e.xctx
                [ "vim_normal"; "vim_operator"; "vim_search" ]
              && (List.exists
                    (fun k -> is_digit_key k && k <> "0")
                    e.singles
                  || List.exists
                       (fun (_, prefix) -> is_digit_key prefix)
                       e.chord_list)
            then
              Some
                (path
                 ^ " digit keys are reserved for Vim counts")
            else if
              e.xctx = "vim_text_object"
              && List.exists
                   (fun (_, prefix) -> is_digit_key prefix)
                   e.chord_list
            then
              Some
                (path
                 ^ " digit keys are reserved for Vim counts")
            else if
              e.xctx = "agents" && e.xaction = "stop"
              && List.mem "backspace" keys
            then
              Some
                (path
                 ^ " = `backspace` is reserved for task input")
            else if
              List.mem "ctrl-c" (List.map match_form keys)
              && List.mem e.xctx
                   [ "agents"; "app"; "chat"; "composer" ]
            then
              Some
                ("Conflicting keybindings: " ^ display_name e
                 ^ " and fixed.interrupt_or_quit both use \
                    `ctrl-c`")
            else if
              List.mem "ctrl-v" (List.map match_form keys)
              && List.mem e.xctx
                   [ "app"; "chat"; "composer"; "editor" ]
            then
              Some
                ("Conflicting keybindings: " ^ display_name e
                 ^ " and fixed.paste_image both use `ctrl-v`")
            else if e.xctx = "pager" && List.mem "left" keys then
              Some
                ("Conflicting keybindings: " ^ display_name e
                 ^ " and fixed.transcript_edit_previous both \
                    use `left`")
            else None)
          explicit
      in
      match guard_error with
      | Some err -> Error err
      | None -> (
          (* explicit vs explicit conflicts *)
          let explicit_conflict =
            let rec pairs = function
              | [] -> None
              | e :: rest -> (
                  match
                    List.find_map
                      (fun other ->
                        if
                          (e.xctx, e.xaction)
                          = (other.xctx, other.xaction)
                          || not (overlap_explicit e.xctx other.xctx)
                        then None
                        else
                          (* single vs single, single vs chord
                             prefix, identical chords conflict;
                             shared chord prefixes with distinct
                             completions are allowed *)
                          let shared =
                            List.find_opt
                              (fun k ->
                                List.exists
                                  (fun k2 ->
                                    match_form k = match_form k2
                                    || ((e.xaction
                                         = "toggle_side_conversation"
                                         || other.xaction
                                            = "toggle_side_conversation")
                                        && List.mem k
                                             [ "ctrl-/"; "ctrl-7" ]
                                        && List.mem k2
                                             [ "ctrl-/"; "ctrl-7" ]))
                                  (explicit_keys other))
                              e.singles
                          in
                          let shared =
                            match shared with
                            | Some _ -> shared
                            | None ->
                                List.find_opt
                                  (fun k ->
                                    List.exists
                                      (fun (_, prefix) ->
                                        match_form k
                                        = match_form prefix)
                                      other.chord_list)
                                  e.singles
                          in
                          let shared =
                            match shared with
                            | Some _ -> shared
                            | None ->
                                List.find_opt
                                  (fun k ->
                                    List.exists
                                      (fun (_, prefix) ->
                                        match_form k
                                        = match_form prefix)
                                      e.chord_list)
                                  other.singles
                          in
                          let shared =
                            match shared with
                            | Some _ -> shared
                            | None ->
                                List.find_opt
                                  (fun (spec, _) ->
                                    List.exists
                                      (fun (spec2, _) ->
                                        spec = spec2)
                                      other.chord_list)
                                  e.chord_list
                                |> Option.map fst
                          in
                          match shared with
                          | Some k ->
                              Some
                                ("Conflicting keybindings: "
                                 ^ display_name e ^ " and "
                                 ^ display_name other
                                 ^ " both use `" ^ k ^ "`")
                          | None -> None)
                      rest
                  with
                  | Some _ as found -> found
                  | None -> pairs rest)
            in
            pairs explicit
          in
          match explicit_conflict with
          | Some err -> Error err
          | None ->
              let is_explicit ctx action =
                List.exists
                  (fun e -> e.xctx = ctx && e.xaction = action)
                  explicit
              in
              let yield_context_ok ctx action e =
                match (ctx, action) with
                | "app", "toggle_side_conversation" ->
                    List.mem e.xctx
                      [ "app"; "chat"; "composer"; "editor";
                        "list"; "approval" ]
                | "agents", "toggle_grouping" ->
                    workspace
                    && List.exists
                         (fun (_, prefix) ->
                           match_form prefix = "ctrl-g")
                         e.chord_list
                | "agents", "resume" -> e.xctx = "agents"
                | "chat", "skip_question" -> e.xctx = "chat"
                | "vim_search", "next" ->
                    List.mem e.xctx [ "vim_normal"; "vim_operator" ]
                | _ ->
                    List.mem e.xctx
                      [ "vim_normal"; "vim_operator"; "vim_search";
                        "composer"; "app"; "chat" ]
              in
              let resolved_defaults =
                List.map
                  (fun (ctx, action, defaults) ->
                    if is_explicit ctx action then
                      let e =
                        List.find
                          (fun e ->
                            e.xctx = ctx && e.xaction = action)
                          explicit
                      in
                      (ctx, action, e.singles)
                    else if List.mem (ctx, action) yield_whole
                    then
                      let shadowed =
                        List.exists
                          (fun e ->
                            yield_context_ok ctx action e
                            && List.exists
                                 (fun k ->
                                   List.exists
                                     (fun d ->
                                       match_form k
                                       = match_form d
                                       || (d = "ctrl-/"
                                           && k = "ctrl-7"))
                                     defaults)
                                 (explicit_keys e))
                          explicit
                      in
                      (ctx, action, if shadowed then [] else defaults)
                    else if List.mem (ctx, action) prune_aliases
                    then
                      let prune_context_ok e =
                        if ctx = "chat" then
                          List.mem e.xctx
                            [ "editor"; "vim_text_object" ]
                        else
                          List.mem e.xctx
                            [ "list"; "app"; "approval"; "chat" ]
                      in
                      let kept =
                        List.filter
                          (fun d ->
                            not
                              (List.exists
                                 (fun e ->
                                   prune_context_ok e
                                   && List.exists
                                     (fun k ->
                                       match_form k
                                       = match_form d)
                                     (explicit_keys e))
                                 explicit))
                          defaults
                      in
                      (ctx, action, kept)
                    else (ctx, action, defaults))
                  default_entries
              in
              (* explicit vs surviving default conflicts *)
              let default_conflict =
                List.find_map
                  (fun e ->
                    List.find_map
                      (fun (ctx, action, bs) ->
                        if
                          (ctx, action) = (e.xctx, e.xaction)
                          || is_explicit ctx action
                          || not (overlap_strong e.xctx ctx)
                        then None
                        else
                          match
                            List.find_opt
                              (fun k ->
                                List.exists
                                  (fun d ->
                                    match_form k = match_form d)
                                  bs)
                              (explicit_keys e)
                          with
                          | None -> None
                          | Some k ->
                              let allowed =
                                (* composer submit and editor
                                   insert-newline share Enter by
                                   design; interrupt Esc is the
                                   backtrack escape *)
                                (k = "enter"
                                 && List.mem
                                      ((e.xctx, e.xaction), (ctx, action))
                                      [ ( ("composer", "submit"),
                                          ("editor",
                                           "insert_newline") );
                                        ( ("editor",
                                           "insert_newline"),
                                          ("composer", "submit") ) ])
                                || (k = "esc"
                                    && e.xctx = "chat"
                                    && e.xaction = "interrupt_turn"
                                    && List.mem (ctx, action)
                                         [ ("list", "cancel");
                                           ("approval", "decline") ])
                              in
                              if allowed then None
                              else
                                Some
                                  ("Conflicting keybindings: "
                                   ^ display_name e ^ " and " ^ ctx
                                   ^ "." ^ action ^ " both use `"
                                   ^ k ^ "`"))
                      resolved_defaults)
                  explicit
              in
              match default_conflict with
              | Some err -> Error err
              | None ->
                  let extra =
                    List.filter_map
                      (fun e ->
                        if
                          List.exists
                            (fun (c, a, _) ->
                              c = e.xctx && a = e.xaction)
                            resolved_defaults
                        then None
                        else Some (e.xctx, e.xaction, e.singles))
                      explicit
                  in
                  let chords =
                    List.concat_map
                      (fun e ->
                        List.map
                          (fun (spec, _) -> (e.xctx, e.xaction, spec))
                          e.chord_list)
                      explicit
                  in
                  let chords =
                    if
                      workspace
                      && List.exists
                           (fun (_, _, s) ->
                             contains s "leader ")
                           chords
                      && not
                           (is_explicit "app" "focus_pane_left")
                    then
                      chords
                      @ [ ("app", "focus_pane_left", "leader h") ]
                    else chords
                  in
                  Ok
                    { entries = resolved_defaults @ extra;
                      chords; leader }))

let defaults_resolved =
  match resolve [] with
  | Ok r -> r
  | Error _ -> { entries = default_entries; chords = []; leader = None }

let validate_defaults () =
  match resolve [] with Ok _ -> true | Error _ -> false

(* Shared-defaults snapshot: cloning shares identity
   until a fixture mutates, then copy-on-write leaves
   the shared defaults untouched. *)
type snapshot = {
  id : int;
  snap_entries : (string * string * string list) list;
}

let next_id = ref 1

let defaults_snapshot =
  { id = 0; snap_entries = defaults_resolved.entries }

let clone_snapshot s = s

let same_identity a b = a.id = b.id

let snapshot_bindings s ctx action =
  match
    List.find_opt
      (fun (c, a, _) -> c = ctx && a = action)
      s.snap_entries
  with
  | Some (_, _, bs) -> bs
  | None -> []

let clear_action s ctx action =
  incr next_id;
  { id = !next_id;
    snap_entries =
      List.map
        (fun (c, a, bs) ->
          if c = ctx && a = action then (c, a, []) else (c, a, bs))
        s.snap_entries }
