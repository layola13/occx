(* Multi-agent role-instructions assembly (T2 protocol;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   compile sanity only, no comparison execution).

   Upstream (codex 52baeae): codex-rs/prompts/src/
   multi_agent_instructions.rs (129 lines) plus the
   ContextualUserFragment default matches_text/render and
   matches_marked_text from codex-rs/context-fragments/src/
   fragment.rs that its marker logic depends on. Earlier round
   named the mode texts and a flattened role variant only;
   this module transcribes the composed body assembly
   (update-plan omission, wait-agent, direct-only,
   shared-directory, concurrency, model-override guidance),
   marker selection, and marked-text matching.

   Reuse (iron rule): without_update_plan_instructions from
   Codex_prompts_model_messages; multi-agent version shape
   from Codex_protocol_types; Unicode trim from
   Codex_model_message_families. ococ has no codex multi-agent
   fragment; no dune dependency on the ococ library.
   Modelled delta: ContentItem::InputText is the plain body
   string here. *)

module Families = Codex_model_message_families
module Prompts = Codex_prompts_model_messages
module Proto = Codex_protocol_types

(* ---- constants (copy-first, verbatim) ---- *)

let model_override_usage_hint =
  "Full-history forks (`fork_turns` omitted or `\"all\"`) inherit the parent model and reasoning effort and do not accept overrides. Only set `model` or `reasoning_effort` when explicitly requested by the user, applicable `AGENTS.md` instructions, or skill instructions; when doing so, set `fork_turns` to `\"none\"`."

let wait_agent_usage_hint =
  "When calling `wait_agent`, prefer longer waits (minutes) to avoid busy polling."

let direct_only_usage_hint =
  "Note that collaboration tools cannot be called from inside `functions.exec`. Call `spawn_agent`, `send_message`, `followup_task`, `wait_agent`, `interrupt_agent`, and `list_agents` only as direct tool calls using the recipient shown in their tool definitions, such as `to=functions.collaboration.spawn_agent`, since they are intentionally absent from the `functions.exec` `tools.*` namespace. Available tools in `functions.exec` are explicitly described with a `tools` namespace in the developer message.\n\n"

let shared_usage_hint_v2 =
  "All agents share the same directory. In detail:\n- All agents have access to the same container and filesystem as you.\n- All agents use the same current working directory.\n- As a result, edits made by one agent are immediately visible to all other agents.\n"

let shared_usage_hint_v3 =
  "Agents share the working directory and can see each other's edits.\n"

(* Content classification shared by role producers and
   inherited-history filtering. *)
let multi_agent_role_instructions_kind = "multi_agent.role_instructions"
let multi_agent_role = "developer"

let multi_agent_type_markers = ("<multi_agent_role>", "</multi_agent_role>")

(* ---- marked-text matching (context-fragments fragment.rs) ---- *)

let ascii_case_insensitive_equal left right =
  String.length left = String.length right
  &&
  let rec go i =
    i >= String.length left
    || (Char.lowercase_ascii left.[i] = Char.lowercase_ascii right.[i]
        && go (i + 1))
  in
  go 0

let matches_marked_text start_marker end_marker text =
  if start_marker = "" || end_marker = "" then false
  else
    let trimmed = Families.trim text in
    let starts_with_marker =
      String.length trimmed >= String.length start_marker
      && ascii_case_insensitive_equal
           (String.sub trimmed 0 (String.length start_marker))
           start_marker
    in
    let ends_with_marker =
      String.length trimmed >= String.length end_marker
      && ascii_case_insensitive_equal
           (String.sub trimmed
              (String.length trimmed - String.length end_marker)
              (String.length end_marker))
           end_marker
    in
    starts_with_marker && ends_with_marker

let multi_agent_matches_text text =
  let start_marker, end_marker = multi_agent_type_markers in
  matches_marked_text start_marker end_marker text

(* ---- role instructions ---- *)

type composed_role = {
  composed_version : Proto.multi_agent_version;
  composed_base : string;
  composed_omit_update_plan_instructions : bool;
  composed_max_concurrency : int;
  composed_config_tools_enabled : bool;
  composed_tools_in_code_mode : bool;
  composed_wait_agent_enabled : bool;
  composed_expose_model_overrides : bool;
}

type multi_agent_role_instructions =
  | Configured_role of string (* complete role body *)
  | Composed_role of composed_role

let concurrency_guidance max_concurrency config_tools_enabled =
  let text =
    Printf.sprintf
      "There are %d available concurrency slots, meaning that up to %d agents can be active at once, including you."
      max_concurrency max_concurrency
  in
  if config_tools_enabled then
    text
    ^ " This limit is configurable. If the user\xe2\x80\x99s request suggests or the task could benefit from increasing the limit, consult the match-settings-to-the-task skill."
  else text

let concurrency_only max_concurrency config_tools_enabled =
  Configured_role (concurrency_guidance max_concurrency config_tools_enabled)

(* A configured body that already carries the type markers is
   rendered unmarked (no double wrapping); every other body
   gets the type markers. *)
let multi_agent_markers = function
  | Configured_role text when multi_agent_matches_text text -> ("", "")
  | Configured_role _ | Composed_role _ -> multi_agent_type_markers

let multi_agent_body = function
  | Configured_role text -> text
  | Composed_role composed ->
      let base =
        if composed.composed_omit_update_plan_instructions then
          Prompts.without_update_plan_instructions composed.composed_base
        else composed.composed_base
      in
      let wait_agent_guidance =
        if composed.composed_wait_agent_enabled then
          wait_agent_usage_hint ^ "\n\n"
        else ""
      in
      let direct_only =
        if
          composed.composed_version = Proto.Multi_v2
          && not composed.composed_tools_in_code_mode
        then direct_only_usage_hint
        else ""
      in
      let shared =
        if composed.composed_version = Proto.Multi_v3 then
          shared_usage_hint_v3
        else shared_usage_hint_v2
      in
      let concurrency =
        concurrency_guidance composed.composed_max_concurrency
          composed.composed_config_tools_enabled
      in
      let text =
        base ^ "\n" ^ direct_only ^ shared ^ "\n" ^ wait_agent_guidance
        ^ concurrency
      in
      if composed.composed_expose_model_overrides then
        text ^ "\n\n" ^ model_override_usage_hint
      else text

(* render(): markers and body concatenated without added
   separators; both markers empty leaves the body unchanged. *)
let multi_agent_render instructions =
  let start_marker, end_marker = multi_agent_markers instructions in
  let body = multi_agent_body instructions in
  if start_marker = "" && end_marker = "" then body
  else start_marker ^ body ^ end_marker
