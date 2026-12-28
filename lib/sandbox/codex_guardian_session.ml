(* Guardian reviewer session / evidence semantics + GuardianScope
   MCP resolution.

   Upstream (openai/codex 52baeae):
   - codex-rs/protocol/src/openai_models/guardian.rs
     (GuardianScope, GuardianModelPolicy, GuardianReviewMode,
     GuardianUnscoredAction, for_mcp_connector/for_tool/
     for_multi_agent_tool, review_mode/scoring_enabled/
     disable_scoring/allows_initial_cua_call)
   - codex-rs/protocol/src/mcp.rs (is_node_repl_backed_server/
     connector/tool)
   - codex-rs/core/src/guardian/coverage.rs (ApprovalAction scope)
   - codex-rs/ext/guardian-reviewer/src/{session,review_action,
     planned_action,review_evidence,evidence_changes,
     sender_evidence,context_mode,context_policy,instructions,
     prompt}.rs (reviewer session identity, evidence retention,
     context policy, prompt composition bounds)
   - codex-rs/guardian-context/src/{action,reviews,authorization,
     trusted_skills}.rs (planned-action kinds, previous-review
     retention surface)

   Reviewer inference itself is core/provider execution; every
   decision around the session (identity, scope resolution,
   evidence bounds/retention, context policy) is transcribed here
   with host effects as values. Reuse: guardian_scope /
   approval_action_kind from Codex_guardian_review (extended with
   the NativeTool scope upstream added). ococ has no guardian code
   to reuse. *)

module G = Codex_guardian_review

(* ---- GuardianScope + MCP resolution ---- *)

type guardian_scope =
  | Scope_computer_use
  | Scope_shell
  | Scope_file_changes
  | Scope_mcp
  | Scope_network
  | Scope_permissions
  | Scope_native_tool

let guardian_scope_of_review_scope = function
  | G.Scope_shell -> Scope_shell
  | G.Scope_file_changes -> Scope_file_changes
  | G.Scope_mcp -> Scope_mcp
  | G.Scope_computer_use -> Scope_computer_use
  | G.Scope_network -> Scope_network
  | G.Scope_permissions -> Scope_permissions

(* is_node_repl_backed_server: exact spellings only. *)
let is_node_repl_backed_server server =
  server = "node_repl" || server = "cua_repl"

(* Connector identity comes from registered tool metadata, never
   tool arguments or elicitation metadata. *)
let is_node_repl_backed_connector ~server ~connector_id =
  is_node_repl_backed_server server
  || (server = "codex_apps" && connector_id = Some "connector_openai_browser")

let strip_prefix s prefix =
  let n = String.length prefix in
  if String.length s >= n && String.sub s 0 n = prefix then
    String.sub s n (String.length s - n)
  else s

let strip_suffix s suffix =
  let n = String.length suffix in
  if String.length s >= n && String.sub s (String.length s - n) n = suffix
  then String.sub s 0 (String.length s - n)
  else s

(* is_node_repl_backed_tool: explicit namespace wins over the name;
   mcp__ prefix and trailing __ are stripped from the namespace;
   flat names split on the first __. *)
let is_node_repl_backed_tool ~name ~namespace =
  match namespace with
  | Some namespace ->
      let namespace = strip_prefix namespace "mcp__" in
      is_node_repl_backed_server (strip_suffix namespace "__")
  | None ->
      let name = strip_prefix name "mcp__" in
      let rec find i =
        if i + 1 >= String.length name then None
        else if name.[i] = '_' && name.[i + 1] = '_' then Some i
        else find (i + 1)
      in
      (match find 0 with
       | Some i -> is_node_repl_backed_server (String.sub name 0 i)
       | None -> false)

let guardian_scope_for_mcp_connector ~server ~connector_id =
  if is_node_repl_backed_connector ~server ~connector_id then
    Scope_computer_use
  else Scope_mcp

let guardian_scope_for_mcp_server server =
  guardian_scope_for_mcp_connector ~server ~connector_id:None

(* Multi-agent state-changing calls in the configured namespace;
   absent namespace accepts the default spellings. *)
let multi_agent_state_changing_tools =
  [ "spawn_agent"; "send_message"; "followup_task"; "interrupt_agent";
    "stop_agent" ]

let guardian_scope_for_multi_agent_tool ~name ~tool_namespace ~namespace
    ~is_default_namespace =
  let matches_namespace =
    match namespace with
    | Some ns -> tool_namespace = Some ns
    | None -> is_default_namespace
  in
  if matches_namespace && List.mem name multi_agent_state_changing_tools then
    Some Scope_native_tool
  else None

(* for_tool order: node-repl, mcp__ namespace/name,
   request_permissions, then default-namespace shell/apply_patch. *)
let guardian_scope_for_tool ~name ~namespace ~is_default_namespace =
  if is_node_repl_backed_tool ~name ~namespace then Some Scope_computer_use
  else if
    (match namespace with
     | Some ns -> strip_prefix ns "mcp__" <> ns
     | None -> false)
    || strip_prefix name "mcp__" <> name
  then Some Scope_mcp
  else if
    name = "request_permissions"
    && (is_default_namespace || namespace = Some "permissions")
  then Some Scope_permissions
  else if not is_default_namespace then None
  else
    match name with
    | "shell" | "shell_command" | "exec_command" | "write_stdin" | "execve" ->
        Some Scope_shell
    | "apply_patch" -> Some Scope_file_changes
    | _ -> None

(* coverage.rs: ApprovalAction -> scope, MCP via connector. *)
let guardian_scope_of_approval_action = function
  | G.Action_exec_command | G.Action_write_stdin -> Scope_shell
  | G.Action_apply_patch -> Scope_file_changes
  | G.Action_mcp_tool_call { server; connector_id } ->
      guardian_scope_for_mcp_connector ~server ~connector_id
  | G.Action_network_access -> Scope_network
  | G.Action_request_permissions -> Scope_permissions

(* ---- GuardianModelPolicy ---- *)

type guardian_review_mode =
  | Review_disabled
  | Review_synchronous
  | Review_adaptive
  | Review_unknown (* serde other: never enables the fast path *)

let guardian_review_mode_serde = function
  | Review_disabled -> "disabled"
  | Review_synchronous -> "synchronous"
  | Review_adaptive -> "adaptive"
  | Review_unknown -> "unknown"

let guardian_review_mode_of_serde = function
  | "disabled" -> Review_disabled
  | "synchronous" -> Review_synchronous
  | "adaptive" -> Review_adaptive
  | _ -> Review_unknown

type guardian_unscored_action =
  | Unscored_ignore
  | Unscored_age_score
  | Unscored_invalidate_score (* default + serde other *)

type guardian_model_policy = {
  computer_use : guardian_review_mode option;
  shell : guardian_review_mode option;
  file_changes : guardian_review_mode option;
  mcp : guardian_review_mode option;
  network : guardian_review_mode option;
  permissions : guardian_review_mode option;
  other_tools : guardian_review_mode;
  unscored_action : guardian_unscored_action;
  initial_cua_call : bool option;
  sandboxed_exec_commands : bool option;
}

let guardian_model_policy_default =
  { computer_use = None;
    shell = None;
    file_changes = None;
    mcp = None;
    network = None;
    permissions = None;
    other_tools = Review_disabled;
    unscored_action = Unscored_invalidate_score;
    initial_cua_call = None;
    sandboxed_exec_commands = None }

(* Omitted scopes are disabled; NativeTool is always synchronous. *)
let review_mode policy scope =
  let mode =
    match scope with
    | Scope_computer_use -> policy.computer_use
    | Scope_shell -> policy.shell
    | Scope_file_changes -> policy.file_changes
    | Scope_mcp -> policy.mcp
    | Scope_network -> policy.network
    | Scope_permissions -> policy.permissions
    | Scope_native_tool -> Some Review_synchronous
  in
  Option.value mode ~default:Review_disabled

let scoring_enabled policy =
  List.mem (Some Review_adaptive)
    [ policy.computer_use; policy.shell; policy.file_changes; policy.mcp;
      policy.network; policy.permissions ]

(* disable_scoring: adaptive scopes become synchronous, other_tools
   forced synchronous. *)
let disable_scoring policy =
  let clamp = function
    | Some Review_adaptive -> Some Review_synchronous
    | other -> other
  in
  { policy with
    computer_use = clamp policy.computer_use;
    shell = clamp policy.shell;
    file_changes = clamp policy.file_changes;
    mcp = clamp policy.mcp;
    network = clamp policy.network;
    permissions = clamp policy.permissions;
    other_tools = Review_synchronous }

let allows_initial_cua_call policy =
  match policy.initial_cua_call with
  | Some allowed -> allowed
  | None -> policy.computer_use = Some Review_adaptive

(* ModelInfo: absent map = legacy config (None); omitted scope in a
   supplied map is disabled. Computer-use legacy bit is the
   transport for older CUA servers. *)
let guardian_review_mode_of_model ~policy scope =
  Option.map (fun policy -> review_mode policy scope) policy

let computer_use_review_required ~policy ~legacy_bit =
  match guardian_review_mode_of_model ~policy Scope_computer_use with
  | Some mode -> mode <> Review_disabled
  | None -> legacy_bit

(* ---- reviewer session identity (session.rs) ---- *)

let guardian_reviewer_name = "guardian"

type session_source =
  | Source_sub_agent_other of string
  | Source_internal_guardian
  | Source_other

let is_basic_session_source = function
  | Source_sub_agent_other label -> label = guardian_reviewer_name
  | Source_internal_guardian -> true
  | Source_other -> false

(* Legacy reviewer cache keys scope to the parent thread, and only
   for the sub-agent spelling. *)
let prompt_cache_key_override_for_review_session ~source ~parent_thread_id =
  match (source, parent_thread_id) with
  | Source_sub_agent_other name, Some parent
    when name = guardian_reviewer_name ->
      Some (Printf.sprintf "guardian:%s" parent)
  | _ -> None

(* ---- review action / planned action ---- *)

type approval_request_kind =
  | Request_exec_command
  | Request_write_stdin of { approval_id : string }
  | Request_apply_patch
  | Request_network_access of { has_trigger : bool }
  | Request_mcp_tool_call
  | Request_request_permissions
  | Request_native_tool_call

(* tool_call_id provenance: stdin freshness is the write's
   approval_id; others use the target item id. *)
let review_action_tool_call_id ~target_item_id = function
  | Request_write_stdin { approval_id } -> Some approval_id
  | Request_exec_command | Request_apply_patch | Request_network_access _
  | Request_mcp_tool_call | Request_request_permissions
  | Request_native_tool_call ->
      target_item_id

type planned_action_kind =
  | Planned_tool_call
  | Planned_network of { has_trigger : bool }
  | Planned_terminal_input
  | Planned_mcp
  | Planned_command

let planned_action_kind_of = function
  | Request_native_tool_call -> Planned_tool_call
  | Request_network_access { has_trigger } -> Planned_network { has_trigger }
  | Request_write_stdin _ -> Planned_terminal_input
  | Request_mcp_tool_call -> Planned_mcp
  | Request_exec_command | Request_apply_patch | Request_request_permissions ->
      Planned_command

(* ---- context mode / policy ---- *)

type guardian_context_mode = Context_legacy | Context_independent
  | Context_thread_owned

let guardian_context_mode_as_str = function
  | Context_legacy -> "legacy"
  | Context_independent -> "independent"
  | Context_thread_owned -> "thread_owned"

let guardian_context_mode_default = Context_thread_owned

let guardian_context_mode_of_history ~uses_independent ~uses_parent_context =
  if uses_independent then Context_independent
  else if uses_parent_context then Context_thread_owned
  else Context_legacy

(* Checkpoint compatibility: no checkpoint or compatible hash keeps
   thread-owned; incompatible falls back to legacy. *)
let guardian_context_mode_for_checkpoint ~has_checkpoint ~compatible =
  if (not has_checkpoint) || compatible then Context_thread_owned
  else Context_legacy

type review_context_policy =
  | Policy_legacy
  | Policy_legacy_with_checkpoint_reuse
  | Policy_thread_owned
  | Policy_independent

let review_context_policy_of ~mode ~reuse_parent_compaction =
  match mode with
  | Context_thread_owned -> Policy_thread_owned
  | Context_independent -> Policy_independent
  | Context_legacy ->
      if reuse_parent_compaction then Policy_legacy_with_checkpoint_reuse
      else Policy_legacy

let parent_compaction_unusable_error =
  "parent compaction checkpoint is unusable for Guardian review"

(* parent_compaction: legacy/independent never consume; missing
   checkpoint is None; unusable checkpoint is None only for legacy
   reuse, an error otherwise. *)
type parent_compaction_decision =
  | Compaction_none
  | Compaction_use
  | Compaction_error of string

let parent_compaction_decision ~policy ~has_checkpoint ~usable =
  match policy with
  | Policy_legacy | Policy_independent -> Compaction_none
  | Policy_thread_owned | Policy_legacy_with_checkpoint_reuse ->
      if not has_checkpoint then Compaction_none
      else if usable then Compaction_use
      else if policy = Policy_legacy_with_checkpoint_reuse then Compaction_none
      else Compaction_error parent_compaction_unusable_error

(* ---- evidence retention (review_evidence.rs) ---- *)

let max_trusted_skills = 16
let max_trusted_skill_paths_bytes = 2048
let max_review_evidence_bytes = 4 * 1024 * 1024

type authorization_version = {
  root_runtime_id : string option;
  user_message_revision : int;
  retained_context_complete : bool;
}

(* user_input_snapshot: retained context renders verified answers;
   absent context is empty fragments with complete=true. *)
let user_input_snapshot ~has_retained_context ~fragments ~complete
    ~user_message_revision =
  if has_retained_context then
    ( fragments,
      { root_runtime_id = None;
        user_message_revision;
        retained_context_complete = complete } )
  else
    ( [],
      { root_runtime_id = None;
        user_message_revision;
        retained_context_complete = true } )

(* Trusted skills: per-turn set, cleared on turn change, bounded by
   count and total path bytes, duplicates ignored; empty turn id is
   a no-op. Notify fires on insert and on turn change. *)
type trusted_skills_state = {
  turn_id : string option;
  paths : string list; (* sorted set *)
}

let trusted_skills_empty = { turn_id = None; paths = [] }

let record_trusted_skill state ~turn_id ~path =
  if turn_id = "" then (state, false)
  else
    let changed_turn = state.turn_id <> Some turn_id in
    let state =
      if changed_turn then { turn_id = Some turn_id; paths = [] } else state
    in
    let total_bytes =
      List.fold_left (fun acc p -> acc + String.length p) 0 state.paths
    in
    if
      List.mem path state.paths
      || List.length state.paths >= max_trusted_skills
      || total_bytes + String.length path > max_trusted_skill_paths_bytes
    then (state, changed_turn)
    else
      ( { state with paths = List.sort String.compare (path :: state.paths) },
        true )

let trusted_skill_paths state ~turn_id =
  if state.turn_id = Some turn_id then state.paths else []

(* Review record: skipped without completed_at_ms; elastic retention
   drops records over the byte bound before storing. *)
type review_record = {
  delivery_id : string;
  completed_at_ms : int;
  action : string;
  rationale : string option;
  storage_bytes : int;
}

type review_retention =
  | Retention_fixed
  | Retention_elastic of { retained_bytes : int; max_entry_tokens : int }

let review_record_accepted ~retention ~completed_at_ms ~storage_bytes =
  match completed_at_ms with
  | None -> false
  | Some _ -> (
      match retention with
      | Retention_fixed -> true
      | Retention_elastic _ -> storage_bytes <= max_review_evidence_bytes)

(* Evidence changes: monotonic sequence, subscribers see the latest
   committed sequence (coalesced), notify only publishes when a
   receiver exists. *)
type evidence_changes = { sequence : int; published : int }

let evidence_changes_new = { sequence = 0; published = 0 }

let evidence_notify ~has_receivers changes =
  let sequence = changes.sequence + 1 in
  { sequence;
    published =
      (if has_receivers && sequence > changes.published then sequence
       else changes.published) }

(* Sender exchanges: local user messages pair with the preceding
   assistant context; inherited entries and verified answers are
   skipped; incomplete assistant renders as incomplete context. *)
type retained_entry =
  | Entry_local_user of { text : string; complete : bool }
  | Entry_local_assistant of { text : string; complete : bool }
  | Entry_inherited
  | Entry_verified_answer

type sender_exchange = {
  user : string option;
  assistant : string option;
}

let guardian_sender_exchanges entries =
  let rec go assistant acc = function
    | [] -> List.rev acc
    | Entry_local_user { text; complete } :: rest ->
        let exchange =
          { user = (if complete then Some text else None);
            assistant }
        in
        go None (exchange :: acc) rest
    | Entry_local_assistant { text; complete } :: rest ->
        go
          (Some (if complete then text else "<incomplete assistant context>"))
          acc rest
    | (Entry_inherited | Entry_verified_answer) :: rest -> go assistant acc rest
  in
  go None [] entries

(* ---- prompt composition bounds (prompt.rs / instructions.rs) ---- *)

let guardian_transcript_start = ">>> TRANSCRIPT START\n"

(* guardian_truncate_text (prompt.rs over guardian-context
   truncate_text): byte budget cap*4 (approx token width); over
   budget keeps a prefix and suffix around the omitted-tokens
   marker, split at UTF-8 char boundaries; a budget no larger
   than the marker returns the marker whole.  Flag is
   len > approx_bytes_for_tokens(cap).  Round 23 replaced the
   prefix-only approximation with this upstream shape. *)
let guardian_truncate_text content ~token_cap =
  let max_bytes = token_cap * 4 in
  let len = String.length content in
  if len <= max_bytes then (content, false)
  else
    let omitted_tokens = (len - max_bytes + 3) / 4 in
    let marker =
      Printf.sprintf "<truncated omitted_approx_tokens=\"%d\" />"
        omitted_tokens
    in
    if max_bytes <= String.length marker then (marker, true)
    else
      let is_boundary i =
        i <= 0 || i >= len
        || Char.code content.[i] land 0xC0 <> 0x80
      in
      let available = max_bytes - String.length marker in
      let prefix_bytes = available / 2 in
      let suffix_bytes = available - prefix_bytes in
      let rec prefix_end i = if is_boundary i then i else prefix_end (i - 1) in
      let rec suffix_start i =
        if is_boundary i then i else suffix_start (i + 1)
      in
      let pe = prefix_end prefix_bytes in
      let ss = suffix_start (len - suffix_bytes) in
      (String.sub content 0 pe ^ marker ^ String.sub content ss (len - ss),
       true)

let guardian_conversation_history_prompt_heading =
  "## Conversation history retrieval"
