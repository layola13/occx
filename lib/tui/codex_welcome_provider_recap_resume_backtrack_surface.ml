(* Model welcome trial target, provider RPC, recap history
   selection, resume config consent and legacy backtrack
   input surface.  Upstream: app/model_welcome/target.rs
   (6 residual declarations), app/provider/rpc.rs (6),
   app/recap_history.rs (6), app/resume_config.rs (6) and
   app_backtrack/legacy_input.rs (6) non-test bodies at
   52baeae.  Host app/server effects are explicit plans;
   constants, wording and guard order follow upstream.
   ococ overlap: mini/tui_dialog shapes registered only;
   no replacement. *)

(* Upstream declarations transcribed: ASTRA, superseded,
   SMALLER, older_astra, announced_model, trial_effort,
   UNCONFIRMED_CREATE, list_providers, write_provider,
   set_default_provider, override_reason, unsupported_method,
   RECAP_HISTORY_MAX_TURNS, OMITTED_HISTORY, EXCERPT_MARKER,
   completed_history, recent_exchanges, excerpt,
   resume_current_directory_availability,
   queue_interactive_resume, resume_cwd_context,
   resume_config_for_target, confirm_directory_trust,
   confirm_directory_trust_for_target,
   handle_owned_backtrack_event,
   handle_legacy_transcript_event,
   legacy_history_key_request,
   request_legacy_transcript_history,
   handle_backtrack_preview_event,
   handle_backtrack_preview_key *)

(* ---- app/model_welcome/target.rs ---- *)

let astra = "gpt-6.3-astra"

(* 2027-01-15 00:00 Pacific; the invitation expires
   independently of model access. *)
let welcome_end = 1_800_000_000

let smaller =
  [ "gpt-6-luna"; "gpt-6.1-terra"; "gpt-5.6-terra";
    "gpt-5.6-luna" ]

let older_astra model =
  model = "gpt-6-astra" || model = "gpt-6.2-astra"

type model_preset = {
  mp_model : string;
  mp_display_name : string;
  mp_show_in_picker : bool;
  mp_is_default : bool;
  mp_has_specialty : bool;
  mp_has_upgrade : bool;
  mp_has_availability_nux : bool;
  mp_efforts : string list;
  mp_default_effort : string;
}

(* Version parts after gpt-, trailing zeros popped;
   unknown versions cannot opt in. *)
let model_version model =
  let prefix = "gpt-" in
  if String.length model <= String.length prefix
     || String.sub model 0 (String.length prefix) <> prefix
  then None
  else
    let rest =
      String.sub model (String.length prefix)
        (String.length model - String.length prefix)
    in
    let version =
      match String.split_on_char '-' rest with
      | head :: _ -> head
      | [] -> ""
    in
    let parts = String.split_on_char '.' version in
    let rec parse acc = function
      | [] -> Some (List.rev acc)
      | part :: rest -> (
          match int_of_string_opt part with
          | Some value when part <> "" -> parse (value :: acc) rest
          | _ -> None)
    in
    match parse [] parts with
    | None -> None
    | Some parts ->
        let rec pop = function
          | [] -> []
          | [ 0 ] -> []
          | head :: rest ->
              let rest = pop rest in
              if rest = [] && head = 0 then [] else head :: rest
        in
        Some (pop parts)

(* A newer general-purpose model or a catalog upgrade
   retires the 6.3 launch. *)
let superseded models =
  List.exists
    (fun model ->
      (model.mp_model = astra && model.mp_has_upgrade)
      || ((model.mp_show_in_picker || model.mp_is_default)
          && not model.mp_has_specialty
          && (match model_version model.mp_model with
              | Some version -> version > [ 6; 3 ]
              | None -> false)))
    models

let welcome_eligible models ~source ~now =
  let sol =
    List.mem source
      [ "gpt-5.6-sol"; "gpt-6-sol"; "gpt-6.1-sol";
        "gpt-6.2-sol" ]
  in
  now < welcome_end
  && (source = astra || older_astra source || sol
      || List.mem source smaller)
  && not
       (List.exists
          (fun model ->
            model.mp_model = source && model.mp_has_specialty)
          models)

(* announced_model: first availability-nux target, picker
   visible, clean display name, no specialty, sparkle, and
   Astra only while not superseded. *)
let announced_model models ~is_sparkle =
  match
    List.find_opt
      (fun model -> model.mp_has_availability_nux)
      models
  with
  | None -> None
  | Some target ->
      if target.mp_show_in_picker
         && target.mp_display_name <> ""
         && not
              (String.exists
                 (fun c -> Char.code c < 0x20 || Char.code c = 0x7f)
                 target.mp_display_name)
         && not target.mp_has_specialty
         && is_sparkle target.mp_model
         && (target.mp_model <> astra || not (superseded models))
      then Some target
      else None

let light_effort target =
  if List.mem "light" target.mp_efforts then Some "light"
  else if List.mem "low" target.mp_efforts then Some "low"
  else None

(* trial_effort: sol sources at or below the target take
   light; non-sparkle or downgrade sources get none; else
   a supported current effort, else the target default
   unless it is Max/Ultra. *)
let trial_effort ~current ~effort ~target ~is_sparkle =
  match (model_version current, model_version target.mp_model) with
  | Some source, Some next ->
      let ends_with_sol =
        String.length current >= 4
        && String.sub current (String.length current - 4) 4
           = "-sol"
      in
      if source <= next && ends_with_sol then light_effort target
      else if source >= next || not (is_sparkle current) then
        None
      else
        (match effort with
         | Some value when List.mem value target.mp_efforts ->
             Some value
         | _ -> (
             match target.mp_default_effort with
             | "Max" | "Ultra" -> None
             | default -> Some default))
  | _ -> None

(* ---- app/provider/rpc.rs ---- *)

let unconfirmed_create =
  "Could not confirm the save. Check the provider list \
   before adding it again."

let list_providers_plan = "ModelProviderList"
let set_default_provider_plan provider_id =
  "ModelProviderDefaultSet:" ^ provider_id

(* write_provider: a lost reply or failed read-back can
   follow a committed write, so internal errors and
   transport failures are Unconfirmed, other server errors
   are real errors. *)
let write_provider_outcome = function
  | `Saved provider -> Ok (`Saved provider)
  | `Server_error (code, message) when code <> -32603 ->
      Error message
  | `Server_error (_, message) -> Ok (`Unconfirmed message)
  | `Transport_error message -> Ok (`Unconfirmed message)

let override_reason metadata_message =
  Option.value metadata_message
    ~default:"A higher-priority setting overrides this choice."

(* unsupported_method: method-not-found, or invalid request
   naming the unknown variant. *)
let unsupported_method ~method_ ~code ~message =
  code = -32601
  || (code = -32600
      && String.length message
         >= String.length
              ("Invalid request: unknown variant `" ^ method_
               ^ "`")
         && String.sub message 0
              (String.length
                 ("Invalid request: unknown variant `" ^ method_
                  ^ "`"))
            = "Invalid request: unknown variant `" ^ method_
              ^ "`")

let provider_request_error ~unsupported ~error =
  if unsupported then
    "Update the connected app server to browse model providers."
  else "Could not load model providers: " ^ error

(* ---- app/recap_history.rs ---- *)

let recap_history_max_turns = 8
let omitted_history = "[Earlier exchanges omitted]\n\n"
let excerpt_marker = "\n[... excerpted ...]\n"

(* completed_history ends before the last final-message
   separator carrying a turn id. *)
let completed_history cells =
  let rec last_separator index found = function
    | [] -> found
    | (kind, has_turn_id) :: rest ->
        last_separator (index + 1)
          (if kind = "FinalMessageSeparator" && has_turn_id then
             Some index
           else found)
          rest
  in
  let end_ =
    Option.value (last_separator 0 None cells) ~default:0
  in
  List.filteri (fun i _ -> i < end_) cells

type exchange = { ex_user : string; ex_assistant : string }

(* recent_exchanges: reverse scan over visible user/agent
   cells only; adjacent user cells are one steering
   request; assistant text before a request in reverse
   belongs to the preceding exchange; at most eight
   answered turns plus a newer unanswered request once. *)
let recent_exchanges cells =
  let rec go exchanges current answered = function
    | [] ->
        let exchanges =
          if current.ex_user <> "" then current :: exchanges
          else exchanges
        in
        exchanges
    | (kind, raw) :: rest ->
        let is_user =
          match kind with
          | "UserHistoryCell" -> Some true
          | "AgentMarkdownCell" | "AgentMessageCell" -> Some false
          | _ -> None
        in
        (match is_user with
         | None -> go exchanges current answered rest
         | Some is_user ->
             (* Rust str::trim (Unicode White_Space), not
                OCaml String.trim (ASCII only), matching
                app/recap_history.rs recent_exchanges. *)
             let content =
               Codex_markdown_table_render.trim_whitespace raw
             in
             if content = "" then
               go exchanges current answered rest
             else
               let exchanges, current, answered, stop =
                 if (not is_user) && current.ex_user <> "" then
                   let answered =
                     answered
                     + (if current.ex_assistant <> "" then 1
                        else 0)
                   in
                   ( current :: exchanges,
                     { ex_user = ""; ex_assistant = "" },
                     answered,
                     answered = recap_history_max_turns )
                 else (exchanges, current, answered, false)
               in
               if stop then exchanges
               else
                 let prepend existing =
                   if existing = "" then content
                   else content ^ "\n\n" ^ existing
                 in
                 let current =
                   if is_user then
                     { current with
                       ex_user = prepend current.ex_user }
                   else
                     { current with
                       ex_assistant =
                         prepend current.ex_assistant }
                 in
                 go exchanges current answered rest)
  in
  go [] { ex_user = ""; ex_assistant = "" } 0 (List.rev cells)

let exchange_fields exchange =
  List.filter
    (fun (_, text) -> text <> "")
    [ ( (if exchange.ex_assistant = "" then
           "Pending user request"
         else "User"),
        exchange.ex_user );
      ("Assistant", exchange.ex_assistant) ]

(* excerpt preserves both ends within a byte limit; below
   the marker size it is a plain floor-boundary prefix.
   Head/tail offsets land on UTF-8 char boundaries
   (floor for the head, ceil for the tail) so a scalar is
   never split, matching str::floor/ceil_char_boundary. *)
let is_continuation_byte text i =
  i < String.length text
  && Char.code text.[i] land 0xC0 = 0x80

let floor_char_boundary text i =
  let rec go i =
    if i > 0 && is_continuation_byte text i then go (i - 1)
    else i
  in
  go (min i (String.length text))

let ceil_char_boundary text i =
  let rec go i =
    if i < String.length text && is_continuation_byte text i
    then go (i + 1)
    else i
  in
  go (max i 0)

let excerpt text ~max_bytes =
  let len = String.length text in
  if len <= max_bytes then text
  else if max_bytes < String.length excerpt_marker then
    String.sub text 0 (floor_char_boundary text max_bytes)
  else
    let content_bytes = max_bytes - String.length excerpt_marker in
    let head = floor_char_boundary text (content_bytes / 2) in
    let tail_start =
      ceil_char_boundary text
        (len - (content_bytes - content_bytes / 2))
    in
    String.sub text 0 head ^ excerpt_marker
    ^ String.sub text tail_start (len - tail_start)

(* Recap budget: drop oldest blocks first (keeping the
   newest answer and any unanswered correction together),
   then excerpt fields with fair shares reserving room for
   later fields. *)
let recap_retained ~latest_assistant_empty =
  if latest_assistant_empty then 2 else 1

(* recap_history over exchanges within a byte budget
   (RecapPrompt::HISTORY_MAX_BYTES upstream): labelled
   blocks joined by blank lines; over budget, drop oldest
   whole blocks first (never the retained newest answer /
   unanswered correction) behind the omitted marker; still
   over budget, excerpt fields with fair shares reserving
   room for later fields. *)
let recap_history_budgeted ~max_bytes exchanges =
  match List.rev exchanges with
  | [] -> ""
  | latest :: _ ->
      let blocks =
        List.map
          (fun exchange ->
            exchange_fields exchange
            |> List.map (fun (label, text) ->
                   label ^ ": " ^ text)
            |> String.concat "\n\n")
          exchanges
      in
      let total blocks =
        List.fold_left
          (fun acc block -> acc + String.length block)
          0 blocks
        + 2 * max 0 (List.length blocks - 1)
      in
      if total blocks <= max_bytes then
        String.concat "\n\n" blocks
      else
        let retained =
          recap_retained
            ~latest_assistant_empty:(latest.ex_assistant = "")
        in
        let oldest_retained =
          max 0 (List.length exchanges - retained)
        in
        let rec drop start blocks bytes =
          if
            bytes
            > max_bytes - String.length omitted_history
            && start < oldest_retained
          then
            match blocks with
            | block :: rest ->
                drop (start + 1) rest
                  (bytes - String.length block - 2)
            | [] -> (start, blocks, bytes)
          else (start, blocks, bytes)
        in
        let start, kept_blocks, bytes =
          drop 0 blocks (total blocks)
        in
        let omission =
          if start > 0 then omitted_history else ""
        in
        let budget = max_bytes - String.length omission in
        if bytes <= budget then
          omission ^ String.concat "\n\n" kept_blocks
        else
          let kept_exchanges =
            List.filteri (fun i _ -> i >= start) exchanges
          in
          let fields =
            List.concat_map exchange_fields kept_exchanges
          in
          let field_count = List.length fields in
          let overhead =
            List.fold_left
              (fun acc (label, _) ->
                acc + String.length label + 2)
              0 fields
            + 2 * max 0 (field_count - 1)
          in
          let remaining = ref (max 0 (budget - overhead)) in
          let excerpts =
            List.mapi
              (fun index (label, text) ->
                let share =
                  !remaining / (field_count - index)
                in
                let reserved =
                  fields
                  |> List.filteri (fun i _ -> i > index)
                  |> List.fold_left
                       (fun acc (_, later) ->
                         acc + min (String.length later) share)
                       0
                in
                let piece =
                  excerpt text
                    ~max_bytes:(!remaining - reserved)
                in
                remaining := !remaining - String.length piece;
                label ^ ": " ^ piece)
              fields
          in
          omission ^ String.concat "\n\n" excerpts

(* ---- app/resume_config.rs ---- *)

(* Current directory is unavailable for remote sessions
   without a local cwd override. *)
let resume_current_directory_availability ~remote_workspace
    ~cwd_override =
  if remote_workspace && cwd_override = None then
    "RequiresCwdOverride"
  else "Available"

(* queue_interactive_resume retries by ID through the
   editable slash queue so a rename cannot redirect the
   switch while the turn finishes. *)
let queue_interactive_resume thread_id =
  ("/resume " ^ thread_id, "ParseSlash")

(* resume_cwd_context: explicit cwd is harness override or
   remote cwd; remembering current needs an explicit cwd or
   a local workspace; remote current mode without that is
   no context (cloud excepted); remembered cwd prefers
   runtime, then explicit, then launch. *)
let resume_cwd_context ~harness_cwd ~remote_cwd ~mode
    ~remote_workspace ~is_cloud ~runtime_cwd ~launch_cwd
    ~current_cwd =
  let explicit_cwd =
    match harness_cwd with
    | Some _ -> harness_cwd
    | None -> remote_cwd
  in
  let allow_remember_current =
    explicit_cwd <> None || not remote_workspace
  in
  if (not allow_remember_current) && not is_cloud
     && mode = Some "Current"
  then None
  else
    Some
      ( current_cwd,
        (match runtime_cwd with
         | Some cwd -> cwd
         | None -> (
             match explicit_cwd with
             | Some cwd -> cwd
             | None -> launch_cwd)),
        allow_remember_current,
        mode )

(* resume_config_for_target stages: backend check;
   active/during-turn refreshes settings eagerly, stored
   backend refreshes from its own settings with stored
   fallback; cwd context gate; remote directory spelling
   must verify saved permissions; during-turn prompt needs
   queue the resume; cwd resolution outcomes; config
   rebuild; local-daemon folder check; directory trust. *)
let resume_config_stages =
  [ "ensure_backend"; "refresh_settings_by_source";
    "resume_cwd_context"; "verify_remote_directory";
    "resolve_cwd_or_queue"; "rebuild_config";
    "confirm_directory_trust_for_target" ]

let resume_current_remote_error =
  "`tui.resume_cwd = \"current\"` requires `--cd` when using \
   a remote workspace"

let resume_remote_directory_error =
  "Cannot verify saved permissions when resuming in a \
   different remote directory."

let resume_cwd_outcome = function
  | `Continue (Some cwd) -> `Use cwd
  | `Continue_after_prompt cwd -> `Use cwd
  | `Continue None -> `Use_current
  | `Exit -> `Exit_immediate

(* confirm_directory_trust delegates with the active
   target/settings; the target variant keeps the explicit
   remote --cd gate, queues deferred resumes on exit,
   honors current-task cancel, opens the overview
   otherwise, reloads trusted settings, and reviews hooks
   once after attaching a newly trusted destination. *)
let confirm_directory_trust_plan ~remote_workspace
    ~remote_cwd_override =
  if remote_workspace && remote_cwd_override = None then
    `Skip_no_override
  else `Check_directory_trust

let trust_exit_outcome ~defer_resume ~cancel_current_task
    ~overview_open =
  if defer_resume then `Queue_interactive_resume
  else if cancel_current_task then `Continue
  else if not overview_open then `Open_agents_overview
  else `Continue

let trust_reload_gate ~remote_workspace ~persisted
    ~cancel_current_task =
  (not remote_workspace) && (persisted || cancel_current_task)

let trust_hooks_gate ~persisted ~has_resumed_thread
    ~cancel_current_task =
  persisted && not has_resumed_thread
  && not cancel_current_task

(* ---- app_backtrack/legacy_input.rs ---- *)

(* Owned preview respects active work and modal owners;
   preview keys first, then find/close/pager navigation. *)
let handle_owned_backtrack_event_plan ~owned_screen
    ~has_overlay ~is_key ~kind ~preview_active ~detailed
    ~close_transcript_pressed ~has_active_interaction ~esc
    ~should_handle_esc =
  if not owned_screen || has_overlay || not is_key
     || (kind <> "Press" && kind <> "Repeat")
  then `Unhandled
  else if preview_active then `Preview_then_pager
  else if not detailed then `Unhandled
  else if close_transcript_pressed then
    if has_active_interaction then `Handled_keep_open
    else `Close_overlay
  else if esc && kind = "Press" && should_handle_esc then
    `Begin_preview
  else `Unhandled

(* Legacy transcript: Esc/Left/Right cancel a pending jump;
   interaction or offline forwards; preview handles its
   own; Esc closes read-only views, else begins preview. *)
let handle_legacy_transcript_event_plan ~interaction_active
    ~offline ~preview_active ~esc_press ~read_only =
  if interaction_active || (offline && not preview_active) then
    `Forward
  else if preview_active then `Preview_event
  else if esc_press then
    if read_only then `Close_overlay else `Begin_preview
  else `Forward

let legacy_cancel_pending_jump ~kind ~code ~preview_active
    ~has_transcript_overlay =
  (kind = "Press" || kind = "Repeat")
  && (code = "Esc"
      || (preview_active && (code = "Left" || code = "Right")))
  && has_transcript_overlay

(* legacy_history_key_request: active interaction blocks;
   load-from-start wins over load-older. *)
let legacy_history_key_request ~has_overlay
    ~active_interaction ~should_load_from_start
    ~should_load_older =
  if not has_overlay || active_interaction then None
  else if should_load_from_start then Some "LoadingBeginning"
  else if should_load_older then Some "LoadingOlder"
  else None

(* History request after the event: browsing/overlay need
   plus explicit input (or a non-failed state); beginning
   state is preserved. *)
let legacy_history_followup ~browsing_needs ~overlay_needs
    ~state ~explicit_input =
  if (browsing_needs || overlay_needs
      || state = "LoadingBeginning")
     && (explicit_input || state <> "Failed")
  then
    Some
      (if state = "LoadingBeginning" then state
       else "LoadingOlder")
  else None

(* request_legacy_transcript_history: dot rooms page dot
   messages; otherwise the state updates only when a page
   was requested or a cursor is already pending. *)
let request_legacy_transcript_history_plan ~dot_room
    ~has_request ~has_thread ~has_older ~page_requested
    ~cursor_pending ~state_changes =
  if dot_room && has_request then `Older_dot_messages
  else if has_request && has_thread && has_older
          && (page_requested || cursor_pending)
          && state_changes
  then `Set_history_state_and_schedule
  else `Nothing

(* Preview event: preview keys first, else forward. *)
let handle_backtrack_preview_event_plan ~preview_key_handled =
  if preview_key_handled then `Handled else `Forward

(* handle_backtrack_preview_key: open-transcript toggles
   details on press only; modified keys pass; pager-bound
   navigation keys pass; Enter confirms (not offline),
   Esc cancels, Left/Right step prompts, Up/Down scroll
   one row, repeats of Esc/Enter are swallowed. *)
let handle_backtrack_preview_key_plan ~kind ~code
    ~modifiers_empty ~open_transcript_pressed
    ~pager_bound_navigation ~has_base_id ~offline
    ~has_overlay =
  if kind <> "Press" && kind <> "Repeat" then `Unhandled
  else if open_transcript_pressed then
    if kind = "Press" then `Toggle_details else `Handled
  else if not modifiers_empty then `Unhandled
  else if pager_bound_navigation then `Unhandled
  else
    match (code, kind) with
    | "Enter", "Press" when has_base_id ->
        if offline then `Handled else `Confirm_backtrack
    | "Esc", "Press" -> `Cancel_browsing
    | ("Left" | "h"), _ when has_base_id ->
        if has_overlay then `Step_back_overlay
        else `Step_back_owned
    | ("Right" | "l"), _ when has_base_id ->
        if has_overlay then `Step_forward_overlay
        else `Step_forward_owned
    | ("Up" | "k"), _ -> `Scroll (-1)
    | ("Down" | "j"), _ -> `Scroll 1
    | ("Esc" | "Enter"), "Repeat" -> `Handled
    | _ -> `Unhandled
