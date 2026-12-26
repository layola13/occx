(* Startup launch choices, async question reply envelope,
   reasoning shortcuts, session model selection and usage
   history insertion surface.  Upstream:
   app_server_session/startup_launch.rs (6 residual
   declarations), async_question_reply.rs (6), chatwidget/
   reasoning_shortcuts.rs (6), chatwidget/
   session_model_selection.rs (6) and chatwidget/
   usage_history.rs (6) non-test bodies at 52baeae.  Host
   widget/server effects are explicit plans; constants,
   wording and guard order follow upstream.  ococ overlap:
   tui_input/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed: from_launch,
   apply_model_defaults, apply_tier_defaults,
   select_startup_permissions, apply_permission_selection,
   apply_provider_fallback, MAX_FIELD_BYTES, model_field,
   editable_text, editable_replies, display_text,
   display_replies, ReasoningShortcutDirection,
   bound_message, handle_reasoning_shortcut,
   current_model_preset, reasoning_choices,
   next_reasoning_effort, PickerScope, into_picker_event,
   into_app_event, provider_requires_session_selection,
   session_model_shortcut, select_session_model_action,
   usage_history_insertion_blocked,
   has_pending_stream_consolidation,
   note_stream_consolidation_queued,
   note_stream_consolidation_completed,
   request_pending_usage_output_insertion,
   request_pending_usage_output_insertion_after_stream_shutdown *)

(* ---- app_server_session/startup_launch.rs ---- *)

type startup_sandbox =
  | Sandbox_server
  | Sandbox_mode of string
  | Sandbox_profile of string
  | Sandbox_resolved_config

type startup_approval_policy =
  | Policy_resolved_config
  | Policy_invocation of string option
  | Policy_projectless of string
  | Policy_config_override of (string * string) list

(* from_launch: harness choices win, launch-layer values
   fill model/tier/effort; permission flags keep only the
   three selector keys; sandbox precedence is mode, named
   profile, resolved profile, server; a selected profile
   suppresses the CLI provider; approval-policy CLI
   assignments keep their original boundaries (parent
   replaces, dotted merges). *)
let startup_sandbox_choice ~sandbox_mode ~default_permissions
    ~permission_profile =
  match (sandbox_mode, default_permissions) with
  | Some mode, _ -> Sandbox_mode mode
  | None, Some name -> Sandbox_profile name
  | None, None ->
      if permission_profile then Sandbox_resolved_config
      else Sandbox_server

let startup_permission_flag_keys =
  [ "default_permissions"; "sandbox_mode"; "approvals_reviewer" ]

let startup_permission_flags cli_overrides =
  List.filter
    (fun (key, _) -> List.mem key startup_permission_flag_keys)
    cli_overrides

let startup_provider ~harness_provider ~cli_provider
    ~selected_profile =
  match harness_provider with
  | Some _ -> harness_provider
  | None -> if selected_profile then None else cli_provider

let startup_approval_policy_choice ~harness_policy
    ~cli_assignments =
  match harness_policy with
  | Some policy -> Policy_invocation (Some policy)
  | None ->
      if cli_assignments = [] then Policy_invocation None
      else Policy_config_override cli_assignments

(* apply_model_defaults only fills a wholly unset model
   and effort pair. *)
let apply_model_defaults ~model ~effort ~defaults =
  match (model, effort, defaults) with
  | None, None, Some (default_model, default_effort) ->
      (default_model, default_effort)
  | _ -> (model, effort)

(* apply_tier_defaults: managed tier beats config tier,
   normalized; a present config with no model marks the
   server model cleared. *)
let apply_tier_defaults ~service_tier ~managed_tier
    ~config_tier ~config_present ~config_model ~normalize =
  let cleared = config_present && config_model = None in
  let tier =
    match service_tier with
    | Some _ -> service_tier
    | None ->
        let chosen =
          match managed_tier with
          | Some _ -> managed_tier
          | None -> config_tier
        in
        Option.map (fun tier -> Some (normalize tier)) chosen
  in
  (tier, cleared)

(* select_startup_permissions: a preset resolves sandbox
   and policy from config and requests its reviewer;
   projectless workspace-write selects the workspace
   profile; its approval policy needs the bootstrap
   allowlist, deferred as Projectless without bootstrap. *)
let select_startup_permissions_plan ~has_preset
    ~projectless_workspace_write ~policy_is_invocation_none
    ~projectless_policy ~has_bootstrap ~policy_allowed =
  if has_preset then
    [ "sandbox=ResolvedConfig"; "approval_policy=ResolvedConfig";
      "approvals_reviewer=Invocation(requested)" ]
  else
    (if projectless_workspace_write then
       [ "sandbox=Profile(:workspace)" ]
     else [])
    @ (if policy_is_invocation_none
          && projectless_policy <> None
       then
         if not has_bootstrap then
           [ "approval_policy=Projectless(policy)" ]
         else if policy_allowed then
           [ "approval_policy=Invocation(Some(policy))" ]
         else []
       else [])

(* apply_permission_selection adopts the picker's profile,
   policy and reviewer wholesale. *)
let apply_permission_selection ~profile_id ~approval_policy
    ~approvals_reviewer =
  ( Sandbox_profile profile_id,
    Policy_invocation approval_policy,
    approvals_reviewer )

(* configure writes the provider unless a selected profile
   owns it; the fallback replacement stays paired with the
   provider that advertised it. *)
let configure_provider ~provider ~selected_profile =
  if provider <> None || not selected_profile then
    Some provider
  else None

let apply_provider_fallback ~fallback_provider =
  Option.map (fun provider -> ("model_provider", provider))
    fallback_provider

let provider_fallback_confirmed ~provider ~model
    ~session_provider ~session_model =
  provider = session_provider && model = session_model

(* ---- async_question_reply.rs ---- *)

let max_field_bytes = 512

type async_question_reply = {
  aqr_question_item_id : string;
  aqr_question : string;
  aqr_answer : string;
}

(* Core scans raw text for mentions: escape only
   model-authored fields ($ and @), not the user's answer.
   JSON string escaping is the caller's encoding step. *)
let model_field json =
  let replace pattern replacement text =
    let plen = String.length pattern in
    let buf = Buffer.create (String.length text) in
    let rec go i =
      if i + plen <= String.length text
         && String.sub text i plen = pattern
      then begin
        Buffer.add_string buf replacement;
        go (i + plen)
      end
      else if i < String.length text then begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf
  in
  json |> replace "$" "\\u0024" |> replace "@" "\\u0040"

(* Render: one ordered envelope; the plain fallback only
   when no reply has a usable ID, otherwise oversized IDs
   are left empty in the batch; questions truncate to 512
   bytes with CR flattened, preserving line breaks. *)
let reply_id_fits reply =
  String.length reply.aqr_question_item_id <= max_field_bytes

let render_replies_plan replies =
  if not (List.exists reply_id_fits replies) then
    `Plain_fallback
  else `Envelope

let reply_entry_id reply =
  if reply_id_fits reply then reply.aqr_question_item_id else ""

let reply_question_title question =
  let truncated =
    if String.length question > max_field_bytes then
      String.sub question 0 max_field_bytes
    else question
  in
  String.map (fun c -> if c = '\r' then ' ' else c) truncated

(* Parse: only complete envelopes, optionally after the
   standard IDE context prefix (split at the last request
   marker); one or many replies, never empty.  Both
   trims are Rust str::trim (Unicode White_Space,
   async_question_reply.rs lines 71 and 75), not OCaml
   String.trim (ASCII only). *)
let strip_ide_prefix text =
  let prefix = "# Context from my IDE setup:\n" in
  let marker = "\n## My request for Codex:\n" in
  let trimmed =
    Codex_markdown_table_render.trim_whitespace text
  in
  if String.length trimmed >= String.length prefix
     && String.sub trimmed 0 (String.length prefix) = prefix
  then
    let rec last_index i found =
      if i + String.length marker > String.length trimmed then
        found
      else if String.sub trimmed i (String.length marker)
              = marker
      then last_index (i + 1) (Some i)
      else last_index (i + 1) found
    in
    Option.map
      (fun i ->
        Codex_markdown_table_render.trim_whitespace
          (String.sub trimmed (i + String.length marker)
             (String.length trimmed - i - String.length marker)))
      (last_index 0 None)
  else Some trimmed

(* Editable text can be resubmitted: quoted question, blank
   line, answer; only the answer may mention a tool. *)
let editable_replies replies ~quoted_question =
  String.concat "\n\n"
    (List.map
       (fun reply ->
         quoted_question reply.aqr_question ^ "\n\n"
         ^ reply.aqr_answer)
       replies)

let editable_text replies ~quoted_question =
  match replies with
  | [] -> None
  | _ -> Some (editable_replies replies ~quoted_question)

(* Display indents every question line with "> ". *)
let display_replies replies =
  String.concat "\n\n"
    (List.map
       (fun reply ->
         let indented =
           reply.aqr_question
           |> String.split_on_char '\n'
           |> List.map (fun line -> "> " ^ line)
           |> String.concat "\n"
         in
         indented ^ "\n\n" ^ reply.aqr_answer)
       replies)

let display_text replies =
  match replies with
  | [] -> None
  | _ -> Some (display_replies replies)

(* parse_input: exactly one text item after dropping skill
   and mention items. *)
let parse_input_shape kinds =
  let content =
    List.filter
      (fun kind -> kind <> "Skill" && kind <> "Mention")
      kinds
  in
  content = [ "Text" ]

(* ---- chatwidget/reasoning_shortcuts.rs ---- *)

type reasoning_shortcut_direction = Lower | Raise

let bound_message direction ~label =
  match direction with
  | Lower ->
      Printf.sprintf
        "Reasoning is already at the lowest level (%s)." label
  | Raise ->
      Printf.sprintf
        "Reasoning is already at the highest level (%s)." label

(* reasoning_choices: advertised order with advanced
   efforts last, Ultra after other advanced; empty falls
   back to the preset default. *)
let reasoning_choices ~supported ~is_advanced ~default =
  let normal, advanced =
    List.partition (fun effort -> not (is_advanced effort)) supported
  in
  let advanced =
    List.sort
      (fun a b ->
        compare (a = "Ultra") (b = "Ultra"))
      advanced
  in
  let choices = normal @ advanced in
  if choices = [] then [ default ] else choices

let next_reasoning_effort choices ~current ~direction =
  match current with
  | None -> None
  | Some current -> (
      let rec position index = function
        | [] -> None
        | effort :: rest ->
            if effort = current then Some index
            else position (index + 1) rest
      in
      match position 0 choices with
      | None -> None
      | Some index -> (
          match direction with
          | Lower ->
              if index = 0 then None
              else Some (List.nth choices (index - 1))
          | Raise ->
              if index + 1 < List.length choices then
                Some (List.nth choices (index + 1))
              else None))

(* Anchoring: configured effort if advertised, else the
   preset default if advertised, else the first choice. *)
let anchored_effort ~choices ~configured ~default =
  if List.mem configured choices then configured
  else if List.mem default choices then default
  else
    match choices with
    | first :: _ -> first
    | [] -> default

(* handle_reasoning_shortcut gates in order: recognized
   key, no modal/popup, direct input, session configured,
   preset exists, boundary message, Ultra needs the
   advanced picker, Plan mode updates only its override. *)
let handle_reasoning_shortcut_plan ~recognized
    ~modal_or_popup ~blocks_direct_input ~session_configured
    ~has_preset ~at_bound ~raises_to_ultra ~plan_mode
    ~current_model =
  if not recognized || modal_or_popup then `Unhandled
  else if blocks_direct_input then
    `Error_parent_owned
  else if not session_configured then
    `Info
      "Reasoning shortcuts are disabled until startup \
       completes."
  else if not has_preset then
    `Info
      (Printf.sprintf
         "Reasoning shortcuts are unavailable for %s."
         current_model)
  else if at_bound then `Info_bound
  else if raises_to_ultra then
    let path =
      if String.length current_model >= 11
         && String.sub current_model 0 11 = "codex-auto-"
      then current_model
      else "All models \xe2\x86\x92 " ^ current_model
    in
    `Info
      (Printf.sprintf
         "Ultra is available under /model \xe2\x86\x92 %s \
          \xe2\x86\x92 More reasoning\xe2\x80\xa6"
         path)
  else if plan_mode then `Update_plan_mode_effort
  else `Update_effort

(* current_model_preset is the catalog entry for the
   current model, when the catalog loads. *)
let current_model_preset presets ~current_model =
  List.find_opt (fun model -> model = current_model) presets

(* ---- chatwidget/session_model_selection.rs ---- *)

type picker_scope = Scope_default | Scope_session | Scope_plan_prompt

type astra_picker_action =
  | Update_model
  | Apply_model_selection of string option
  | Apply_advanced_reasoning of string
  | Select_session_model of string option * string option

(* Explicit Astra selections retain their originating task
   for the effective-model check; without one they apply
   directly. *)
let into_picker_event action ~thread_id ~model =
  match thread_id with
  | Some thread_id ->
      Printf.sprintf "AstraSelectedFromModelPicker:%s:%s"
        thread_id model
  | None -> (
      match action with
      | Update_model -> "UpdateModel:" ^ model
      | Apply_model_selection _ -> "ApplyModelSelection:" ^ model
      | Apply_advanced_reasoning _ ->
          "ApplyAdvancedReasoning:" ^ model
      | Select_session_model _ -> "SelectSessionModel:" ^ model)

let into_app_event action ~model =
  into_picker_event action ~thread_id:None ~model

(* provider_requires_session_selection: non-default
   provider, changed source, or no provider outside cloud. *)
let provider_requires_session_selection ~is_default_provider
    ~source_changed ~has_provider ~cloud_mode =
  (not is_default_provider) || source_changed
  || ((not has_provider) && not cloud_mode)

(* Picker scope: session for provider reasons; plan prompt
   outside cloud below Ultra; an effort edit on a started
   thread with the same model stays session-only. *)
let picker_scope ~requires_session ~cloud_mode ~effort
    ~should_prompt_plan ~started ~selected_model ~model =
  if requires_session then Scope_session
  else if (not cloud_mode) && effort <> Some "Ultra"
          && should_prompt_plan
  then Scope_plan_prompt
  else if started && selected_model = model then Scope_session
  else Scope_default

(* session_model_shortcut: reserve selections are already
   session-only; the s key hint joins accept/cancel hints
   with scope labels. *)
let session_model_shortcut_plan ~is_reserve ~scope ~effort
    ~has_accept_hint ~has_cancel_hint =
  if is_reserve then None
  else
    let accept_label =
      match scope with
      | Scope_session -> " session"
      | Scope_plan_prompt -> " scope \xc2\xb7 "
      | Scope_default ->
          if effort = Some "Ultra" then " apply \xc2\xb7 "
          else " default \xc2\xb7 "
    in
    Some
      ((if has_accept_hint then [ "Accept" ^ accept_label ]
        else [])
       @ (if scope <> Scope_session || not has_accept_hint then
            [ "s session" ]
          else [])
       @ (if has_cancel_hint then [ " \xc2\xb7 Cancel back" ]
          else []))

(* select_session_model_action sends the scoped selection,
   then the Ultra concurrency warning when present. *)
let select_session_model_action_plan ~has_warning =
  [ "SelectSessionModel(service_tier=None)" ]
  @ (if has_warning then [ "InsertHistoryCell(warning)" ]
     else [])

(* ---- chatwidget/usage_history.rs ---- *)

(* Insertion waits for streams, queued consolidation, the
   active transcript cell and hook cells to settle. *)
let usage_history_insertion_blocked ~stream ~plan_stream
    ~pending_consolidations ~active_cell ~active_hook_cell =
  stream || plan_stream || pending_consolidations > 0
  || active_cell || active_hook_cell

let has_pending_stream_consolidation count = count > 0

(* The barrier counter saturates both ways; paired
   queue/completion calls are the contract. *)
let note_stream_consolidation_queued count = count + 1

let note_stream_consolidation_completed count =
  max 0 (count - 1)

let request_pending_usage_output_insertion ~has_hint =
  if has_hint then [ "CommitPendingUsageOutput" ] else []

let request_pending_usage_output_insertion_after_stream_shutdown
    ~has_hint =
  if has_hint then
    [ "CommitPendingUsageOutputAfterStreamShutdown" ]
  else []
