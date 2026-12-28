(* Completeness deepening round 23 (sandbox): guardian-reviewer
   approval-request + settings + node-repl evidence bodies
   (2026-12-25).

   Census at 2eede08c vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified); the same non-test function-name sweep
   found ext/guardian-reviewer/src/approval_request.rs (310
   lines), settings.rs (131) and node_repl_review_evidence.rs
   (317) production bodies named by no sandbox module.  This
   module transcribes them semantic 1:1 under upstream names:
   target_environment_id, guardian_scope,
   command_assessment_action, guardian_assessment_action,
   guardian_reviewed_action, guardian_request_target_item_id,
   guardian_request_turn_id, the credential-safe Debug shape;
   guardian_cyber_access_program, reviewer_tool_policy,
   reviewer_permission_profile, restrict_reviewer_environment,
   ReviewerTurn::into_request; retained_bytes, discard_images,
   enable_image_capture, image_capture_enabled, images, record,
   record_direct_images, record_response, snapshot_since,
   bounded_provenance, text_input, snapshot context.

   Host effects (shlex_join, GuardianScope::for_mcp_connector,
   intersect_with_read_only, guardian_output_schema, environment
   into_requests) reuse the earlier sandbox transcriptions
   (Codex_execpolicy, Codex_guardian_session,
   Codex_permission_profile, Codex_guardian_review); request
   classification, assessment/reviewed mappings (including the
   analytics conversion dropping file_system permissions, keeping
   only network.enabled), read-only ceiling application order,
   turn-request assembly, evidence text bounding (6000-token
   budget with tail reservation and closing-tag escape),
   provenance sanitizing, retained-byte accounting, image-first
   eviction and snapshot omission arithmetic execute for real.
   No platform arms (platform_verified = false per convention).
   Approximations registered: PathUri/LegacyAppPathString as
   strings, Additional/RequestPermissionProfile network/file_system
   as opaque projections (only network.enabled is inspected),
   prompt_permissions context opaque, TurnInputRequest/
   ThreadSettingsOverrides/TurnStartOptions as field projections,
   retained_bytes size_of terms as registered constants
   (NodeReplResponse 56 + Arc 8 + UserInput capacity term 48 per
   slot, capacity modelled as length after shrink_to_fit),
   mutex poison recovery as plain mutable state, byte-wise
   trim/char-boundary handling exact for UTF-8 boundaries.
   ococ overlap registered only: no ococ guardian approval
   request, reviewer settings or node-repl evidence. *)

let platform_verified = false
let deepened_count = 24

(* ---- shared projections ---- *)

type sandbox_permissions =
  | Use_default
  | Require_escalated
  | With_additional_permissions

type network_permissions = { enabled : bool option }

type additional_permission_profile = {
  network : network_permissions option;
  file_system : string option; (* opaque projection *)
}

type request_permission_profile = {
  req_network : network_permissions option;
  req_file_system : string option;
}

type network_approval_protocol = Http | Https | Socks5_tcp | Socks5_udp

type guardian_command_source = Unified_exec_source | Shell_source

(* ---- approval_request.rs ---- *)

module Approval_request = struct
  type guardian_network_access_trigger = {
    call_id : string;
    tool_name : string;
    command : string list;
    cwd : string;
    sandbox_permissions : sandbox_permissions;
    additional_permissions : additional_permission_profile option;
    justification : string option;
    tty : bool option;
  }

  type guardian_mcp_annotations = {
    destructive_hint : bool option;
    open_world_hint : bool option;
    read_only_hint : bool option;
  }

  type guardian_approval_request =
    | Native_tool_call of { id : string; call : string }
    | Exec_command of {
        id : string;
        environment_id : string;
        command : string list;
        cwd : string;
        (* Executor-native rendering sent to Guardian; cwd remains
           typed for attribution. *)
        guardian_cwd : string;
        sandbox_permissions : sandbox_permissions;
        additional_permissions : additional_permission_profile option;
        justification : string option;
        tty : bool;
      }
    | Write_stdin of {
        id : string;
        approval_id : string;
        environment_id : string;
        process_id : int;
        (* Command used to launch the receiving terminal, not its
           current state. *)
        original_command : string;
        input : string;
        cwd : string;
        tty : bool;
        sandbox_permissions : sandbox_permissions;
        additional_permissions : additional_permission_profile option;
      }
    | Apply_patch of {
        id : string;
        environment_id : string;
        cwd : string;
        files : string list;
        patch : string;
      }
    | Network_access of {
        id : string;
        turn_id : string;
        environment_id : string;
        target : string;
        host : string;
        protocol : network_approval_protocol;
        port : int;
        trigger : guardian_network_access_trigger option;
      }
    | Mcp_tool_call of {
        id : string;
        server : string;
        tool_name : string;
        arguments : string option; (* JSON projection *)
        connector_id : string option;
        connector_name : string option;
        connector_description : string option;
        connected_account_email : string option;
        tool_title : string option;
        tool_description : string option;
        annotations : guardian_mcp_annotations option;
        (* Rules captured for an environment-owned call: (call id,
           opaque FileSystemSandboxContext). *)
        prompt_permissions : (string * string) option;
      }
    | Request_permissions of {
        id : string;
        environment_id : string;
        turn_id : string;
        reason : string option;
        permissions : request_permission_profile;
      }

  (* Approval arguments may contain credentials or encrypted tool
     messages: Debug shows only the discriminant kind. *)
  let debug_kind = function
    | Native_tool_call _ -> 0
    | Exec_command _ -> 1
    | Write_stdin _ -> 2
    | Apply_patch _ -> 3
    | Network_access _ -> 4
    | Mcp_tool_call _ -> 5
    | Request_permissions _ -> 6

  let debug_render request =
    Printf.sprintf "GuardianApprovalRequest { kind: %d, .. }"
      (debug_kind request)

  (* The environment owning this action, independent of the
     reviewer's default environment. *)
  let target_environment_id = function
    | Exec_command { environment_id; _ }
    | Write_stdin { environment_id; _ }
    | Apply_patch { environment_id; _ }
    | Request_permissions { environment_id; _ }
    | Network_access { environment_id; _ } ->
        Some environment_id
    | Mcp_tool_call _ | Native_tool_call _ -> None

  let guardian_scope = function
    | Exec_command _ | Write_stdin _ -> Codex_guardian_session.Scope_shell
    | Apply_patch _ -> Codex_guardian_session.Scope_file_changes
    | Mcp_tool_call { server; connector_id; _ } ->
        Codex_guardian_session.guardian_scope_for_mcp_connector ~server
          ~connector_id
    | Network_access _ -> Codex_guardian_session.Scope_network
    | Request_permissions _ -> Codex_guardian_session.Scope_permissions
    | Native_tool_call _ -> Codex_guardian_session.Scope_native_tool

  type guardian_assessment_action =
    | Assess_command of {
        source : guardian_command_source;
        command : string;
        cwd : string;
      }
    | Assess_write_stdin of {
        approval_id : string;
        process_id : string;
        stdin : string;
        cwd : string;
      }
    | Assess_apply_patch of { cwd : string; files : string list }
    | Assess_network_access of {
        target : string;
        host : string;
        protocol : network_approval_protocol;
        port : int;
      }
    | Assess_mcp_tool_call of {
        server : string;
        tool_name : string;
        connector_id : string option;
        connector_name : string option;
        tool_title : string option;
      }
    | Assess_request_permissions of {
        reason : string option;
        permissions : request_permission_profile;
      }

  let command_assessment_action source command cwd =
    Assess_command
      { source; command = Codex_execpolicy.shlex_join command; cwd }

  let guardian_assessment_action = function
    | Native_tool_call _ -> None
    | Exec_command { command; guardian_cwd; _ } ->
        Some
          (command_assessment_action Unified_exec_source command guardian_cwd)
    | Write_stdin { approval_id; process_id; input; cwd; _ } ->
        Some
          (Assess_write_stdin
             { approval_id;
               process_id = string_of_int process_id;
               stdin = input;
               cwd })
    | Apply_patch { cwd; files; _ } ->
        Some (Assess_apply_patch { cwd; files })
    | Network_access { target; host; protocol; port; _ } ->
        Some (Assess_network_access { target; host; protocol; port })
    | Mcp_tool_call { server; tool_name; connector_id; connector_name;
                      tool_title; _ } ->
        Some
          (Assess_mcp_tool_call
             { server; tool_name; connector_id; connector_name; tool_title })
    | Request_permissions { reason; permissions; _ } ->
        Some (Assess_request_permissions { reason; permissions })

  (* Analytics conversion: only network.enabled survives;
     file_system permissions are dropped. *)
  type guardian_additional_permissions = {
    network_enabled : bool option option;
  }

  let guardian_additional_permissions_of permissions =
    { network_enabled =
        Option.map (fun network -> network.enabled) permissions.network }

  type guardian_reviewed_action =
    | Reviewed_native_tool_call
    | Reviewed_unified_exec of {
        sandbox_permissions : sandbox_permissions;
        additional_permissions : guardian_additional_permissions option;
        tty : bool;
      }
    | Reviewed_write_stdin of { tty : bool }
    | Reviewed_apply_patch
    | Reviewed_network_access of {
        protocol : network_approval_protocol;
        port : int;
      }
    | Reviewed_mcp_tool_call of {
        server : string;
        tool_name : string;
        connector_id : string option;
        connector_name : string option;
        tool_title : string option;
      }
    | Reviewed_request_permissions

  let guardian_reviewed_action = function
    | Native_tool_call _ -> Reviewed_native_tool_call
    | Exec_command { sandbox_permissions; additional_permissions; tty; _ } ->
        Reviewed_unified_exec
          { sandbox_permissions;
            additional_permissions =
              Option.map guardian_additional_permissions_of
                additional_permissions;
            tty }
    | Write_stdin { tty; _ } -> Reviewed_write_stdin { tty }
    | Apply_patch _ -> Reviewed_apply_patch
    | Network_access { protocol; port; _ } ->
        Reviewed_network_access { protocol; port }
    | Mcp_tool_call { server; tool_name; connector_id; connector_name;
                      tool_title; _ } ->
        Reviewed_mcp_tool_call
          { server; tool_name; connector_id; connector_name; tool_title }
    | Request_permissions _ -> Reviewed_request_permissions

  let guardian_request_target_item_id = function
    | Exec_command { id; _ }
    | Write_stdin { id; _ }
    | Apply_patch { id; _ }
    | Mcp_tool_call { id; _ }
    | Request_permissions { id; _ }
    | Native_tool_call { id; _ } ->
        Some id
    | Network_access _ -> None

  let guardian_request_turn_id request ~default_turn_id =
    match request with
    | Network_access { turn_id; _ } | Request_permissions { turn_id; _ } ->
        turn_id
    | Exec_command _ | Write_stdin _ | Apply_patch _ | Mcp_tool_call _
    | Native_tool_call _ ->
        default_turn_id
end

(* ---- settings.rs ---- *)

module Settings = struct
  type cyber_access_program = Standard | Daybreak_blue | Daybreak_red

  (* Uses Blue for either Daybreak selection without changing
     Standard or automatic behavior. *)
  let guardian_cyber_access_program = function
    | None -> None
    | Some Standard -> Some Standard
    | Some (Daybreak_blue | Daybreak_red) -> Some Daybreak_blue

  type tool_policy = {
    allowed_tools : string list option; (* ToolName::plain names *)
    require_managed_sandbox : bool;
    dynamic_tools_only : bool;
    require_unified_exec : bool;
    expose_additional_permissions : bool;
  }

  (* Reviewer tool selection and construction restrictions,
     enforced by core. *)
  let reviewer_tool_policy () =
    { allowed_tools =
        Some
          [ "exec_command"; "write_stdin"; "environment_info"; "view_image";
            "exec"; "wait" ];
      require_managed_sandbox = true;
      dynamic_tools_only = false;
      require_unified_exec = true;
      expose_additional_permissions = false }

  (* Applies the same read-only ceiling to the reviewer and each
     inherited environment; an external profile that cannot
     intersect falls back to external restricted. *)
  let reviewer_permission_profile profile =
    match Codex_permission_profile.intersect_with_read_only profile with
    | Some profile -> profile
    | None ->
        Codex_permission_profile.External
          { network = Codex_permission_profile.Network_restricted }

  type environment_config = {
    mutable permission_profile : Codex_permission_profile.permission_profile;
    (* PermissionProfileSnapshot::legacy wrapper flag. *)
    mutable legacy_snapshot : bool;
  }

  type environment_config_state =
    | From_thread
    | Pending
    | Ready of environment_config
    | Failed of string

  (* Clamp owner-supplied permissions at turn admission or at
     shared thread startup; only Ready configs are touched. *)
  let restrict_reviewer_environment = function
    | Ready config ->
        config.permission_profile <-
          reviewer_permission_profile config.permission_profile;
        config.legacy_snapshot <- true
    | From_thread | Pending | Failed _ -> ()

  type reasoning_summary = Summary_auto | Summary_concise
    | Summary_detailed | Summary_none

  type personality = Personality_none | Personality_friendly
    | Personality_pragmatic

  type reasoning_effort =
    | Effort_none
    | Effort_minimal
    | Effort_low
    | Effort_medium
    | Effort_high
    | Effort_xhigh
    | Effort_max
    | Effort_ultra
    | Effort_persistent
    | Effort_custom of string

  (* TurnStartOptions projection: only the schema field is
     overwritten by into_request; the rest pass through. *)
  type turn_start_options = {
    client_turn_id : string option;
    inferred_workspace_kind : string option;
    turn_trigger : string option;
    final_output_json_schema : string option;
    direct_only_tool_namespaces : string list option;
    service_tier : string option;
    parent_turn_id : string option;
    root_turn_id : string option;
    cyber_access_program : cyber_access_program option;
  }

  let default_turn_start_options =
    { client_turn_id = None;
      inferred_workspace_kind = None;
      turn_trigger = None;
      final_output_json_schema = None;
      direct_only_tool_namespaces = None;
      service_tier = None;
      parent_turn_id = None;
      root_turn_id = None;
      cyber_access_program = None }

  type turn_environment = {
    environment_id : string;
    config : environment_config_state;
  }

  (* Context and parent settings captured for a single reviewer
     turn. *)
  type reviewer_turn = {
    items : string list; (* UserInput projection *)
    environments : turn_environment list;
    permission_profile : Codex_permission_profile.permission_profile;
    reasoning_summary : reasoning_summary;
    personality : personality option;
    model : string;
    reasoning_effort : reasoning_effort option;
    start : turn_start_options;
    parent_response_id : string option;
    deny_threshold_basis_points : int option;
  }

  type turn_input_request = {
    request_items : string list;
    (* environments.into_requests(): ids in order, configs
       already restricted in place *)
    request_environment_ids : string list;
    approval_policy : string; (* AskForApproval::Never *)
    request_permission_profile :
      Codex_permission_profile.permission_profile;
    summary : reasoning_summary;
    request_personality : personality option;
    collaboration_mode : string; (* ModeKind::Default *)
    collaboration_model : string;
    collaboration_reasoning_effort : reasoning_effort option;
    developer_instructions : string option;
    responses_metadata : (string * string) list option;
    on_start : turn_start_options;
  }

  let into_request turn =
    (* Apply the same read-only ceiling to every inherited
       environment. *)
    List.iter
      (fun environment -> restrict_reviewer_environment environment.config)
      turn.environments;
    { request_items = turn.items;
      request_environment_ids =
        List.map (fun environment -> environment.environment_id)
          turn.environments;
      approval_policy = "never";
      request_permission_profile = turn.permission_profile;
      summary = turn.reasoning_summary;
      request_personality = turn.personality;
      collaboration_mode = "default";
      collaboration_model = turn.model;
      collaboration_reasoning_effort = turn.reasoning_effort;
      developer_instructions = None;
      responses_metadata =
        Option.map
          (fun id -> [ ("parent_response_id", id) ])
          turn.parent_response_id;
      on_start =
        { turn.start with
          final_output_json_schema =
            Some
              (Codex_guardian_review.guardian_output_schema_json
                 ~deny_threshold_basis_points:
                   turn.deny_threshold_basis_points) } }
end

(* ---- node_repl_review_evidence.rs ---- *)

module Node_repl_evidence = struct
  let max_provenance_bytes = 128
  let guardian_max_node_repl_tool_result_tokens = 6_000
  let max_retained_bytes = 8 * 1024 * 1024

  type image_reference = Inline of string | File of string

  type user_input =
    | Text_input of string
    | Image_input of { image : image_reference; detail : string option }
    | Other_input

  let text_input text = Text_input text

  type node_repl_response = {
    sequence : int;
    provenance : string;
    mutable items : user_input list;
  }

  (* size_of projections, registered in the module header. *)
  let size_of_node_repl_response = 56
  let size_of_arc = 8
  let size_of_user_input = 48

  let retained_bytes response =
    size_of_node_repl_response + size_of_arc
    + String.length response.provenance
    + List.length response.items * size_of_user_input
    + List.fold_left
        (fun bytes item ->
          bytes
          +
          match item with
          | Text_input text -> String.length text
          | Image_input { image = Inline url; _ } -> String.length url
          | Image_input { image = File file_id; _ } ->
              String.length file_id
          | Other_input -> 0)
        0 response.items

  let discard_images response =
    let before = retained_bytes response in
    response.items <-
      List.filter
        (function Image_input _ -> false | _ -> true)
        response.items;
    before - retained_bytes response

  type repl_response_source = Code_mode | Direct

  type retained_responses = {
    mutable responses : node_repl_response list; (* oldest first *)
    mutable retained_bytes_total : int;
  }

  type evidence_state = {
    code_mode : retained_responses;
    direct : retained_responses;
    mutable next_sequence : int;
    mutable image_capture_enabled : bool;
  }

  (* Bounded, thread-scoped evidence collected from node_repl or
     cua_repl calls. *)
  type node_repl_review_evidence = evidence_state

  let create () =
    { code_mode = { responses = []; retained_bytes_total = 0 };
      direct = { responses = []; retained_bytes_total = 0 };
      next_sequence = 0;
      image_capture_enabled = false }

  (* Enables screenshot capture even when synchronous Guardian
     transcripts are disabled. *)
  let enable_image_capture evidence = evidence.image_capture_enabled <- true
  let image_capture_enabled evidence = evidence.image_capture_enabled

  (* Supplements direct tool history for the async scorer with
     Code Mode images, oldest first, deduplicated by URL. *)
  let images evidence =
    let seen = ref [] in
    List.concat_map
      (fun response ->
        List.filter_map
          (function
            | Image_input { image = Inline url; detail }
              when not (List.mem url !seen) ->
                seen := url :: !seen;
                Some (url, detail)
            | _ -> None)
          response.items)
      evidence.code_mode.responses

  let approx_token_count text = (String.length text + 3) / 4

  let take_bytes_at_char_boundary s maxb =
    let len = String.length s in
    let rec floor i =
      if i <= 0 || i >= len || Char.code s.[i] land 0xC0 <> 0x80 then i
      else floor (i - 1)
    in
    String.sub s 0 (floor (min maxb len))

  let replace_all s ~pattern ~with_ =
    let plen = String.length pattern in
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if
        i + plen <= String.length s
        && String.sub s i plen = pattern
      then begin
        Buffer.add_string buf with_;
        go (i + plen)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

  let bounded_provenance value =
    let sanitized =
      take_bytes_at_char_boundary value max_provenance_bytes
      |> String.map (function
           | '\n' | '\r' | '[' | ']' | '=' -> '_'
           | c -> c)
      |> replace_all ~pattern:"</" ~with_:"<\\/"
    in
    take_bytes_at_char_boundary sanitized max_provenance_bytes

  let trim s =
    let len = String.length s in
    let is_space c =
      c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b'
      || c = '\x0c'
    in
    let rec lo i = if i < len && is_space s.[i] then lo (i + 1) else i in
    let rec hi i =
      if i > 0 && is_space s.[i - 1] then hi (i - 1) else i
    in
    let a = lo 0 and b = hi len in
    if b <= a then "" else String.sub s a (b - a)

  let record_response evidence source provenance items =
    evidence.next_sequence <- evidence.next_sequence + 1;
    let response =
      { sequence = evidence.next_sequence; provenance; items }
    in
    let state =
      match source with
      | Code_mode -> evidence.code_mode
      | Direct -> evidence.direct
    in
    let rejected =
      if retained_bytes response > max_retained_bytes then begin
        let _ = discard_images response in
        response.items = []
      end
      else false
    in
    if not rejected then begin
      let rec evict () =
        if
          state.retained_bytes_total + retained_bytes response
          <= max_retained_bytes
        then `Keep
        else
          match state.responses with
          | front :: _
            when List.exists
                   (function Text_input _ -> true | _ -> false)
                   front.items ->
              let reclaimed =
                match
                  List.find_opt
                    (fun retained ->
                      List.exists
                        (function Image_input _ -> true | _ -> false)
                        retained.items)
                    state.responses
                with
                | None -> 0
                | Some retained -> discard_images retained
              in
              state.retained_bytes_total <-
                state.retained_bytes_total - reclaimed;
              if reclaimed > 0 || discard_images response > 0 then
                if response.items = [] then `Drop else evict ()
              else pop_front ()
          | _ -> pop_front ()
      and pop_front () =
        match state.responses with
        | [] -> `Drop
        | evicted :: rest ->
            state.responses <- rest;
            state.retained_bytes_total <-
              state.retained_bytes_total - retained_bytes evicted;
            evict ()
      in
      match evict () with
      | `Drop -> ()
      | `Keep ->
          state.retained_bytes_total <-
            state.retained_bytes_total + retained_bytes response;
          state.responses <- state.responses @ [ response ]
    end

  let record evidence ~tool_name ~cell_id ~call_id items =
    let items =
      if
        not
          (List.exists
             (function Image_input _ -> true | _ -> false)
             items)
      then
        let text =
          items
          |> List.filter_map (function
               | Text_input text -> Some text
               | _ -> None)
          |> String.concat "\n"
        in
        if text = "" then [] else [ text_input text ]
      else items
    in
    let remaining_source = ref 0 in
    List.iter
      (function
        | Text_input text ->
            remaining_source := !remaining_source + approx_token_count text
        | _ -> ())
      items;
    let rendered = ref 0 in
    let bounded =
      List.filter_map
        (function
          | Image_input _ as item -> Some item
          | Other_input -> None
          | Text_input text ->
              if trim text = "" then None
              else begin
                remaining_source :=
                  !remaining_source - approx_token_count text;
                let remaining_tokens =
                  guardian_max_node_repl_tool_result_tokens - !rendered
                in
                let reserved_tail =
                  min !remaining_source (remaining_tokens / 2)
                in
                let text, _truncated =
                  Codex_guardian_session.guardian_truncate_text
                    (replace_all text ~pattern:"</" ~with_:"<\\/")
                    ~token_cap:(remaining_tokens - reserved_tail)
                in
                let text_tokens = approx_token_count text in
                if text_tokens <= remaining_tokens then begin
                  rendered := !rendered + text_tokens;
                  Some (text_input text)
                end
                else None
              end)
        items
    in
    record_response evidence Code_mode
      (Printf.sprintf "tool=%s cell=%s call=%s"
         (bounded_provenance tool_name)
         (bounded_provenance cell_id)
         (bounded_provenance call_id))
      bounded

  (* Retains screenshots from an accepted direct result for
     synchronous reviews. *)
  let record_direct_images evidence ~tool_name ~call_id images =
    record_response evidence Direct
      (Printf.sprintf "tool=%s call=%s" (bounded_provenance tool_name)
         (bounded_provenance call_id))
      images

  type node_repl_review_evidence_snapshot = {
    snapshot_responses : node_repl_response list;
    omitted_responses : int;
    snapshot_sequence : int;
  }

  let snapshot_since evidence reviewed_sequence =
    if evidence.next_sequence <= reviewed_sequence then None
    else
      let responses : node_repl_response list =
        ((evidence.code_mode : retained_responses).responses
         @ (evidence.direct : retained_responses).responses)
        |> List.filter (fun response -> response.sequence > reviewed_sequence)
        |> List.sort (fun a b -> compare a.sequence b.sequence)
      in
      Some
        { snapshot_responses = responses;
          omitted_responses =
            evidence.next_sequence - reviewed_sequence
            - List.length responses;
          snapshot_sequence = evidence.next_sequence }

  type node_repl_context = {
    budgeting : string; (* ContextBudgeting::Fixed *)
    context_responses : node_repl_response list;
    context_omitted_responses : int;
    mode : string;
  }

  let context snapshot mode =
    { budgeting = "fixed";
      context_responses = snapshot.snapshot_responses;
      context_omitted_responses = snapshot.omitted_responses;
      mode }
end
