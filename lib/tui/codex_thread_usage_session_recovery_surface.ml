(* Thread usage billing + session state + startup recovery.
   Upstream: status/thread_usage.rs (13 residual declarations),
   session_state.rs (12) and startup_recovery.rs (12) non-test
   bodies at 52baeae.  Shared cells are explicit records;
   formatting, grouping order, permission snapshot rules and
   recovery stage transitions follow upstream.  Unsent draft
   text is escaped before printing (control bytes inert).
   ococ overlap: none direct; registered only. *)

(* ---- status/thread_usage.rs ---- *)

let reasoning_order =
  [ "None"; "Minimal"; "Light"; "Medium"; "High"; "Extra High"; "Max";
    "Ultra" ]
let speed_order = [ "Fast mode"; "Ultrafast"; "Standard" ]
let models_label = "  Models"
let reasoning_label = "  Reasoning"
let speed_label = "  Speed"
let billed_tokens_label = "  Billed tokens"

type usage_group = {
  model : string option;
  reasoning_effort : string option;
  speed : string option;
  credits_micros : int;
  input_tokens : int option;
  cached_input_tokens : int option;
  output_tokens : int option;
}

type thread_usage = {
  native_usd_micros : int option;
  estimated_usd_micros : int option;
  estimated_credits_micros : int;
  groups : usage_group list;
}

let thread_cost_micros usage ~plan_native_usd =
  if plan_native_usd then usage.native_usd_micros
  else usage.estimated_usd_micros

(* CardBilling / StatusThreadUsage *)
type card_billing = {
  estimate : thread_usage option;
  plan_native_usd : bool;
}

type status_thread_usage = {
  billing : card_billing;
  reserve_label_width_flag : bool;
}

let status_thread_usage_default =
  { billing = { estimate = None; plan_native_usd = false };
    reserve_label_width_flag = false }

let reserve_label_width usage =
  { usage with reserve_label_width_flag = true }

let set_estimate usage estimate plan_native_usd =
  { usage with billing = { estimate; plan_native_usd } }

let push_label labels label =
  if List.mem label labels then labels else labels @ [ label ]

let push_labels usage labels =
  let labels =
    if usage.reserve_label_width_flag then
      push_label labels billed_tokens_label
    else labels
  in
  match usage.billing.estimate with
  | None -> labels
  | Some estimate ->
      let labels = push_label labels "Thread usage" in
      if estimate.groups = [] then labels
      else begin
        let labels =
          labels |> (fun l -> push_label l models_label)
          |> (fun l -> push_label l reasoning_label)
          |> (fun l -> push_label l speed_label)
        in
        if List.exists
             (fun g -> g.input_tokens <> None || g.output_tokens <> None)
             estimate.groups
        then push_label labels billed_tokens_label
        else labels
      end

type breakdown_dimension = Dim_model | Dim_reasoning | Dim_speed

let grouped_usage groups dimension ~format_model =
  let totals = ref [] in
  List.iter
    (fun group ->
      if group.credits_micros >= 0 then begin
        let value =
          match dimension with
          | Dim_model ->
              (match group.model with
               | Some m -> format_model m
               | None -> "Other")
          | Dim_reasoning ->
              (match group.reasoning_effort with
               | Some "none" -> "None"
               | Some "minimal" -> "Minimal"
               | Some "low" -> "Light"
               | Some "medium" -> "Medium"
               | Some "high" -> "High"
               | Some "xhigh" -> "Extra High"
               | Some "max" -> "Max"
               | Some "ultra" -> "Ultra"
               | Some other -> other
               | None -> "Other")
          | Dim_speed ->
              (match group.speed with
               | Some "fast" -> "Fast mode"
               | Some "ultrafast" -> "Ultrafast"
               | Some "standard" -> "Standard"
               | Some other -> other
               | None -> "Other")
        in
        let total =
          Option.value (List.assoc_opt value !totals) ~default:0
        in
        totals :=
          (value, total + group.credits_micros)
          :: List.remove_assoc value !totals
      end)
    groups;
  if !totals = [] then None
  else begin
    let total_credits =
      List.fold_left (fun a (_, c) -> a + c) 0 !totals
    in
    let position order name =
      let rec go i = function
        | [] -> max_int
        | x :: _ when x = name -> i
        | _ :: rest -> go (i + 1) rest
      in
      go 0 order
    in
    let sorted =
      List.sort
        (fun (ln, lc) (rn, rc) ->
          match dimension with
          | Dim_model ->
              let c = compare rc lc in
              if c <> 0 then c else String.compare ln rn
          | Dim_reasoning ->
              let c =
                compare (position reasoning_order ln)
                  (position reasoning_order rn)
              in
              if c <> 0 then c else String.compare ln rn
          | Dim_speed ->
              let c =
                compare (position speed_order ln)
                  (position speed_order rn)
              in
              if c <> 0 then c else String.compare ln rn)
        !totals
    in
    Some
      (String.concat ", "
         (List.map
            (fun (name, credits) ->
              let percentage =
                if total_credits <= 0 then 0
                else (credits * 100 + total_credits / 2) / total_credits
              in
              Printf.sprintf "%s %d%%" name percentage)
            sorted))
  end

let format_credit_micros micros =
  let micros = max micros 0 in
  let units =
    [ (1_000_000_000_000_000_000, "T"); (1_000_000_000_000_000, "B");
      (1_000_000_000_000, "M"); (1_000_000_000, "K") ]
  in
  let unit, suffix =
    match List.find_opt (fun (unit, _) -> micros >= unit) units with
    | Some found -> found
    | None -> (1_000_000, "")
  in
  (* i128 upstream; OCaml int covers realistic micros. *)
  let tenths = (micros / unit) * 10 + ((micros mod unit) * 10 + unit / 2) / unit in
  let whole = tenths / 10 and fraction = tenths mod 10 in
  if fraction = 0 then Printf.sprintf "%d%s" whole suffix
  else Printf.sprintf "%d.%d%s" whole fraction suffix

let format_estimated_usd_micros micros =
  if micros < 0 then None
  else if micros > 0 && micros < 100 then
    Some (Printf.sprintf "~$0.%06d" micros)
  else if micros > 0 && micros < 10_000 then
    Some (Printf.sprintf "~$0.%04d" ((micros + 50) / 100))
  else begin
    let cents = (micros + 5_000) / 10_000 in
    Some (Printf.sprintf "~$%d.%02d" (cents / 100) (cents mod 100))
  end

(* rows(): native-USD single row, else credits + breakdowns. *)
let usage_rows usage ~format_model ~format_tokens_compact =
  match usage.billing.estimate with
  | None -> []
  | Some estimate ->
      if usage.billing.plan_native_usd then
        match
          Option.bind
            (thread_cost_micros estimate ~plan_native_usd:true)
            format_estimated_usd_micros
        with
        | Some cost -> [ ("Thread usage", cost) ]
        | None -> []
      else begin
        let head =
          format_credit_micros estimate.estimated_credits_micros
          ^ " credits"
          ^ (match
               Option.bind estimate.estimated_usd_micros
                 format_estimated_usd_micros
             with
             | Some cost -> " \xc2\xb7 " ^ cost
             | None -> "")
        in
        let rows = ref [ ("Thread usage", head) ] in
        List.iter
          (fun (label, dimension) ->
            match grouped_usage estimate.groups dimension ~format_model with
            | Some value -> rows := !rows @ [ (label, value) ]
            | None -> ())
          [ (models_label, Dim_model); (reasoning_label, Dim_reasoning);
            (speed_label, Dim_speed) ];
        let sum_tokens pick =
          List.fold_left
            (fun acc group ->
              match (acc, pick group) with
              | Some total, Some tokens -> Some (total + tokens)
              | _ -> None)
            (Some 0) estimate.groups
        in
        let input = sum_tokens (fun g -> g.input_tokens) in
        let cached = sum_tokens (fun g -> g.cached_input_tokens) in
        let output = sum_tokens (fun g -> g.output_tokens) in
        if estimate.groups <> [] && (input <> None || output <> None)
        then begin
          let tokens = ref [] in
          (match input with
           | Some input ->
               tokens :=
                 !tokens
                 @ [ format_tokens_compact input ^ " input" ]
                 @ (match cached with
                    | Some cached ->
                        [ "(" ^ format_tokens_compact cached ^ " cached)" ]
                    | None -> [])
           | None -> ());
          (match output with
           | Some output ->
               if !tokens <> [] then tokens := !tokens @ [ "+" ];
               tokens :=
                 !tokens @ [ format_tokens_compact output ^ " output" ]
           | None -> ());
          rows :=
            !rows @ [ (billed_tokens_label, String.concat " " !tokens) ]
        end;
        !rows
      end

(* ---- session_state.rs ---- *)

(* SessionNetworkProxyRuntime *)
type session_network_proxy_runtime = {
  http_addr : string;
  socks_addr : string;
}

(* MessageHistoryMetadata *)
type message_history_metadata = { log_id : int; entry_count : int }

(* ConfirmedPermissions *)
type confirmed_permissions = {
  block_directory_fork : bool;
  profile : string;
  active_profile : string option;
  policy : string;
  reviewer : string;
  cwd : string;
  roots : string list;
}

let approval_label permissions =
  if permissions.policy = "on-request" then
    match permissions.reviewer with
    | "auto_review" -> "Approve for me"
    | _ -> "Ask for approval"
  else permissions.policy

type thread_environment = {
  environment_id : string;
  env_cwd : string;
  runtime_workspace_roots : string list;
}

let local_environment_id = "local"

(* from_update roots resolution. *)
let from_update ~environments ~decode_roots ~previous ~profile
    ~active_profile ~policy ~reviewer ~cwd =
  let roots =
    match environments with
    | Some envs ->
        (match
           List.find_opt
             (fun env ->
               List.length envs = 1
               || env.environment_id = local_environment_id)
             envs
         with
         | Some env ->
             (match
                decode_roots env.runtime_workspace_roots
                  (env.environment_id = local_environment_id)
              with
              | Ok roots -> roots
              | Error _ -> [])
         | None -> [])
    | None ->
        (match previous with
         | Some snapshot when snapshot.cwd = cwd -> snapshot.roots
         | _ -> [])
  in
  { block_directory_fork =
      (match previous with
       | Some p -> p.block_directory_fork
       | None -> false);
    profile; active_profile; policy; reviewer; cwd; roots }

(* EnvironmentCwd *)
type environment_cwd = {
  path : string;
  is_server_local : bool;
  cwd_is_only_root : bool;
}

let default_environment_cwd environments =
  match environments with
  | [ only ] ->
      Some
        { path = only.env_cwd;
          cwd_is_only_root =
            only.runtime_workspace_roots = [ only.env_cwd ];
          is_server_local =
            only.environment_id = local_environment_id }
  | _ -> None

type thread_session_state = {
  read_only_history : bool;
  thread_settings_confirmed : bool;
  daybreak_enabled : bool;
  thread_id : string;
  forked_from_id : string option;
  fork_parent_title : string option;
  thread_name : string option;
  model : string;
  model_provider_id : string;
  service_tier : string option;
  confirmed_permissions : confirmed_permissions option;
  approval_policy : string;
  approvals_reviewer : string;
  permission_profile : string;
  active_permission_profile : string option;
  cwd : string;
  default_environment_cwd : environment_cwd option;
  runtime_workspace_roots : string list;
  instruction_source_paths : string list;
  reasoning_effort : string option;
  message_history : message_history_metadata option;
  network_proxy : session_network_proxy_runtime option;
  rollout_path : string option;
}

let set_fork_parent state parent ~parse_thread_id =
  let parent = Option.bind parent parse_thread_id in
  { state with
    forked_from_id = parent;
    fork_parent_title =
      (if state.forked_from_id <> parent then None
       else state.fork_parent_title) }

let retarget_workspace_root roots previous_cwd cwd =
  if not (List.mem previous_cwd roots) then roots
  else
    cwd
    :: List.filter
         (fun root -> root <> previous_cwd)
         (List.fold_left
            (fun acc root ->
              if root = cwd || List.mem root acc then acc else acc @ [ root ])
            [] roots)

let set_cwd_retargeting_implicit_runtime_workspace_root state cwd =
  { state with
    cwd;
    runtime_workspace_roots =
      retarget_workspace_root state.runtime_workspace_roots state.cwd cwd }

let sync_local_workspace_roots roots ~to_abs_path =
  List.filter_map to_abs_path roots

let display_profile_for_roots profile roots ~to_abs_path
    ~materialize =
  if List.exists (fun root -> to_abs_path root = None) roots then
    materialize profile roots
  else profile

(* ---- startup_recovery.rs ---- *)

type recovery_stage =
  | Stage_startup | Stage_handed_off | Stage_submitted
  | Stage_dispatched of string

type composer_draft_snapshot = {
  text : string;
  text_elements : string list;
  pending_pastes : string list;
  cursor : int;
}

(* RecoveryDraft / StartupRecovery (task-local RECOVERY cell) *)
type recovery_draft = {
  snapshot : composer_draft_snapshot;
  stage : recovery_stage;
}

type startup_recovery = {
  draft : recovery_draft option;
  migration_hint : string option;
}

let recovery_empty = { draft = None; migration_hint = None }
let recovery_cell = ref recovery_empty

let remember_migration_hint hint =
  recovery_cell := { !recovery_cell with migration_hint = Some hint }

let take_migration_hint () =
  let hint = !recovery_cell.migration_hint in
  recovery_cell := { !recovery_cell with migration_hint = None };
  hint

let print_migration_hint () =
  match take_migration_hint () with
  | Some hint -> Some ("Warning: " ^ hint)
  | None -> None

let remember snapshot =
  recovery_cell :=
    { !recovery_cell with
      draft = Some { snapshot; stage = Stage_startup } }

let handed_off snapshot =
  match !recovery_cell.draft with
  | Some _ ->
      recovery_cell :=
        { !recovery_cell with
          draft =
            Some { snapshot = snapshot (); stage = Stage_handed_off } }
  | None -> ()

let refresh_after_handoff snapshot =
  match !recovery_cell.draft with
  | Some draft when draft.stage = Stage_handed_off ->
      recovery_cell :=
        { !recovery_cell with
          draft = Some { draft with snapshot = snapshot () } }
  | _ -> ()

type input_result =
  | Result_submitted of string * string list
  | Result_queued of string * string list * string list
  | Result_plan_command
  | Result_none | Result_blocked | Result_command
  | Result_service_tier_command | Result_command_with_args

let submitted result =
  let submission =
    match result with
    | Result_submitted (text, elements) -> Some (text, elements, [])
    | Result_queued (text, elements, pastes) ->
        Some (text, elements, pastes)
    | Result_plan_command -> None
    | Result_none | Result_blocked | Result_command
    | Result_service_tier_command | Result_command_with_args ->
        `Return
    |> (function `Return -> None | _ -> None)
  in
  let is_return =
    match result with
    | Result_none | Result_blocked | Result_command
    | Result_service_tier_command | Result_command_with_args -> true
    | _ -> false
  in
  if not is_return then
    match !recovery_cell.draft with
    | Some draft when draft.stage = Stage_handed_off ->
        let snapshot =
          match submission with
          | Some (text, elements, pastes) ->
              { text; text_elements = elements; pending_pastes = pastes;
                cursor = String.length text }
          | None -> draft.snapshot
        in
        recovery_cell :=
          { !recovery_cell with
            draft = Some { snapshot; stage = Stage_submitted } }
    | _ -> ()


let trim_args s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && s.[!i] = ' ' do incr i done;
  while !j >= !i && s.[!j] = ' ' do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let bind_submission text client_id ~expand_pending_pastes
    ~parse_slash_name =
  match !recovery_cell.draft with
  | Some draft when draft.stage = Stage_submitted ->
      let expanded = expand_pending_pastes draft.snapshot in
      let plan_match =
        match parse_slash_name expanded with
        | Some (name, args) -> name = "plan" && trim_args args = text
        | None -> false
      in
      if expanded = text || plan_match then
        recovery_cell :=
          { !recovery_cell with
            draft =
              Some { draft with stage = Stage_dispatched client_id } }
  | _ -> ()


let acknowledged client_id =
  match !recovery_cell.draft with
  | Some { stage = Stage_dispatched id; _ } when id = client_id ->
      recovery_cell := { !recovery_cell with draft = None }
  | _ -> ()

let recovery_clear () =
  recovery_cell := { !recovery_cell with draft = None }

let escape_control_text text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if (Char.code c < 0x20 || Char.code c = 0x7f)
         && c <> '\n' && c <> '\t' then
        Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      else Buffer.add_char buf c)
    text;
  Buffer.contents buf

let take_unsent_text ~expand_pending_pastes =
  let draft = !recovery_cell.draft in
  recovery_cell := { !recovery_cell with draft = None };
  match draft with
  | None -> None
  | Some draft ->
      let text = expand_pending_pastes draft.snapshot in
      if text = "" then None else Some (escape_control_text text)

let print_unsent_draft ~expand_pending_pastes =
  match take_unsent_text ~expand_pending_pastes with
  | Some text -> Some ("\nUnsent draft:\n" ^ text ^ "\n")
  | None -> None
