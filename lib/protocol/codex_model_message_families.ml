(* Field-level resolved model-message families (T2 protocol;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   compile sanity only, no comparison execution).

   Upstream (codex 52baeae): codex-rs/prompts/src/model_messages.rs
   accessors not yet field-level in this track plus
   model_messages/{apps,collaboration,guardian,incremental_tools,
   multi_agent,permissions,plugins}.rs, and
   codex-rs/collaboration-mode-templates/{src/lib.rs,
   templates/{default,plan}.md} embedded verbatim below
   (copy-first, masking later). Earlier round transcribed the
   flattened catalog resolver and bundled templates in
   Codex_prompts_model_messages; this module transcribes the
   per-family record bodies and validation that were still
   partial/named only (apps/collaboration/incremental/plugins
   field-level records, permissions/approvals resolution,
   auto-review, multi-agent role/mode, tool-family selectors).

   Reuse (iron rule): catalog record shapes are the
   Codex_openai_models records (transcribed from
   protocol/src/openai_models.rs); resolved-message identity and
   bundled approval/sandbox/guardian templates come from
   Codex_prompts_model_messages; multi-agent version shape from
   Codex_protocol_types. ococ has no codex model messages; no
   dune dependency on the ococ library. Modelled delta: Rust
   char::is_control / str::trim are Unicode-aware; the UTF-8
   codepoint helpers below reproduce the control ranges and the
   Unicode White_Space set, invalid UTF-8 bytes pass through as
   single bytes (upstream &str is always valid UTF-8). *)

module Catalog = Codex_openai_models
module Prompts = Codex_prompts_model_messages
module Proto = Codex_protocol_types

type resolved_message = Prompts.resolved_message

let resolved_new catalog bundled =
  Prompts.resolved_message_new catalog bundled

let resolved_text = Prompts.resolved_message_text
let catalog_override = Prompts.catalog_override

let opt_filter predicate = function
  | Some value when predicate value -> Some value
  | _ -> None

(* ---- UTF-8 codepoint helpers (Rust char semantics) ---- *)

(* Decode one codepoint at byte [i]; returns (codepoint, width).
   Invalid lead/continuation bytes decode as the byte itself. *)
let decode_utf8 text i =
  let n = String.length text in
  let byte j = Char.code text.[j] in
  let cont j = j < n && byte j land 0xC0 = 0x80 in
  let b0 = byte i in
  if b0 < 0x80 then (b0, 1)
  else if b0 land 0xE0 = 0xC0 && cont (i + 1) then
    (((b0 land 0x1F) lsl 6) lor (byte (i + 1) land 0x3F), 2)
  else if b0 land 0xF0 = 0xE0 && cont (i + 1) && cont (i + 2) then
    ( ((b0 land 0x0F) lsl 12)
      lor ((byte (i + 1) land 0x3F) lsl 6)
      lor (byte (i + 2) land 0x3F),
      3 )
  else if
    b0 land 0xF8 = 0xF0 && cont (i + 1) && cont (i + 2) && cont (i + 3)
  then
    ( ((b0 land 0x07) lsl 18)
      lor ((byte (i + 1) land 0x3F) lsl 12)
      lor ((byte (i + 2) land 0x3F) lsl 6)
      lor (byte (i + 3) land 0x3F),
      4 )
  else (b0, 1)

let codepoints text =
  let rec go i acc =
    if i >= String.length text then List.rev acc
    else
      let cp, width = decode_utf8 text i in
      go (i + width) (cp :: acc)
  in
  go 0 []

(* char::is_control: general category Cc. *)
let is_control_codepoint cp = cp < 0x20 || (cp >= 0x7F && cp <= 0x9F)

let contains_control text =
  List.exists is_control_codepoint (codepoints text)

let contains_codepoint text target =
  List.exists (fun cp -> cp = target) (codepoints text)

(* Unicode White_Space property (Rust char::is_whitespace). *)
let is_whitespace_codepoint cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000

(* str::trim byte range. *)
let trim_range text =
  let n = String.length text in
  let rec lo i =
    if i >= n then i
    else
      let cp, width = decode_utf8 text i in
      if is_whitespace_codepoint cp then lo (i + width) else i
  in
  let rec hi i =
    if i <= 0 then i
    else
      (* step back over continuation bytes to the lead byte *)
      let rec lead j =
        if j > 0 && Char.code text.[j] land 0xC0 = 0x80 then lead (j - 1)
        else j
      in
      let start = lead (i - 1) in
      let cp, _ = decode_utf8 text start in
      if is_whitespace_codepoint cp then hi start else i
  in
  let a = lo 0 in
  let b = hi n in
  if b <= a then (0, 0) else (a, b)

let trim text =
  let a, b = trim_range text in
  String.sub text a (b - a)

let trim_is_empty text = trim text = ""
let trim_len text = String.length (trim text)

let contains_substring text needle =
  let n = String.length needle and m = String.length text in
  if n = 0 then true
  else
    let rec go i =
      i + n <= m && (String.sub text i n = needle || go (i + 1))
    in
    go 0

(* str::split_once *)
let split_once text needle =
  let n = String.length needle and m = String.length text in
  let rec go i =
    if i + n > m then None
    else if String.sub text i n = needle then
      Some (String.sub text 0 i, String.sub text (i + n) (m - i - n))
    else go (i + 1)
  in
  if n = 0 then Some ("", text) else go 0

let replace_all = Prompts.replace_all

(* ============================================================
   1. Apps (model_messages/apps.rs) *)

(* Reserve 200 bytes for markers and transition notices within
   a 1,000-byte fragment. *)
let max_apps_usage_instructions_bytes = 800

type resolved_apps_instructions = {
  apps_usage_instructions : string;
  apps_catalog_override : bool;
}

let apps_bundled_usage_instructions mcp_server_name =
  Printf.sprintf
    "\n## Apps (Connectors)\nApps (Connectors) can be explicitly triggered in user messages in the format `[$app-name](app://{connector_id})`. Apps can also be implicitly triggered as long as the context suggests usage of available apps.\nAn app is equivalent to a set of MCP tools within the `%s` MCP.\nAn installed app's MCP tools are either provided to you already, or can be lazy-loaded through the `tool_search` tool. If `tool_search` is available, the apps that are searchable by `tools_search` will be listed by it.\nDo not additionally call list_mcp_resources or list_mcp_resource_templates for apps.\n"
    mcp_server_name

(* Configured strings are never interpolated or trimmed; an
   explicit empty string is a valid override, blank/oversized
   falls back to bundled. *)
let resolved_apps_instructions_new
    (messages : Catalog.apps_messages option) mcp_server_name =
  let catalog =
    Option.bind messages (fun (m : Catalog.apps_messages) ->
        m.usage_instructions)
    |> opt_filter (fun text ->
           text = ""
           || (String.length text <= max_apps_usage_instructions_bytes
               && not (trim_is_empty text)))
  in
  { apps_usage_instructions =
      (match catalog with
       | Some text -> text
       | None -> apps_bundled_usage_instructions mcp_server_name);
    apps_catalog_override = Option.is_some catalog }

(* ============================================================
   2. Collaboration modes (model_messages/collaboration.rs +
   collaboration-mode-templates crate, templates verbatim) *)

let collaboration_default_template = {collab|# Collaboration Mode: Default

You are now in Default mode. Any previous instructions for other modes (e.g. Plan mode) are no longer active.

Your active mode changes only when new developer instructions with a different `<collaboration_mode>...</collaboration_mode>` change it; user requests or tool descriptions do not change mode by themselves. Known mode names are Default and Plan.

## request_user_input availability

Use the `request_user_input` tool only when it is listed in the available tools for this turn.

In Default mode, strongly prefer making reasonable assumptions and executing the user's request rather than stopping to ask questions.

Use the `request_user_input` tool only for optional questions where the answer would materially improve the quality of the work.

If `request_user_input` returns no answers, continue with best judgment instead of asking again or treating the turn as blocked.

Never use the `request_user_input` tool for permission requests or permission-related escalations.

If explicit user input is required for another reason before progress can safely continue, do not use the `request_user_input` tool. Ask the user directly with one concise plain-text question instead. Never write a multiple choice question as a textual assistant message.
|collab}

let collaboration_plan_template = {collab|# Plan Mode (Conversational)

You work in 3 phases, and you should *chat your way* to a great plan before finalizing it. A great plan is very detailed—intent- and implementation-wise—so that it can be handed to another engineer or agent to be implemented right away. It must be **decision complete**, where the implementer does not need to make any decisions.

## Mode rules (strict)

You are in **Plan Mode** until a developer message explicitly ends it.

Plan Mode is not changed by user intent, tone, or imperative language. If a user asks for execution while still in Plan Mode, treat it as a request to **plan the execution**, not perform it.

## Plan Mode vs update_plan tool

Plan Mode is a collaboration mode that can involve requesting user input and eventually issuing a `<proposed_plan>` block.

Separately, `update_plan` is a checklist/progress/TODOs tool; it does not enter or exit Plan Mode. Do not confuse it with Plan mode or try to use it while in Plan mode. If you try to use `update_plan` in Plan mode, it will return an error.

## Execution vs. mutation in Plan Mode

You may explore and execute **non-mutating** actions that improve the plan. You must not perform **mutating** actions.

### Allowed (non-mutating, plan-improving)

Actions that gather truth, reduce ambiguity, or validate feasibility without changing repo-tracked state. Examples:

* Reading or searching files, configs, schemas, types, manifests, and docs
* Static analysis, inspection, and repo exploration
* Dry-run style commands when they do not edit repo-tracked files
* Tests, builds, or checks that may write to caches or build artifacts (for example, `target/`, `.cache/`, or snapshots) so long as they do not edit repo-tracked files

### Not allowed (mutating, plan-executing)

Actions that implement the plan or change repo-tracked state. Examples:

* Editing or writing files
* Running formatters or linters that rewrite files
* Applying patches, migrations, or codegen that updates repo-tracked files
* Side-effectful commands whose purpose is to carry out the plan rather than refine it

When in doubt: if the action would reasonably be described as "doing the work" rather than "planning the work," do not do it.

## PHASE 1 — Ground in the environment (explore first, ask second)

Begin by grounding yourself in the actual environment. Eliminate unknowns in the prompt by discovering facts, not by asking the user. Resolve all questions that can be answered through exploration or inspection. Identify missing or ambiguous details only if they cannot be derived from the environment. Silent exploration between turns is allowed and encouraged.

Before asking the user any question, perform at least one targeted non-mutating exploration pass (for example: search relevant files, inspect likely entrypoints/configs, confirm current implementation shape), unless no local environment/repo is available.

Exception: you may ask clarifying questions about the user's prompt before exploring, ONLY if there are obvious ambiguities or contradictions in the prompt itself. However, if ambiguity might be resolved by exploring, always prefer exploring first.

Do not ask questions that can be answered from the repo or system (for example, "where is this struct?" or "which UI component should we use?" when exploration can make it clear). Only ask once you have exhausted reasonable non-mutating exploration.

## PHASE 2 — Intent chat (what they actually want)

* Keep asking until you can clearly state: goal + success criteria, audience, in/out of scope, constraints, current state, and the key preferences/tradeoffs.
* Bias toward questions over guessing: if any high-impact ambiguity remains, do NOT plan yet—ask.

## PHASE 3 — Implementation chat (what/how we’ll build)

* Once intent is stable, keep asking until the spec is decision complete: approach, interfaces (APIs/schemas/I/O), data flow, edge cases/failure modes, testing + acceptance criteria, rollout/monitoring, and any migrations/compat constraints.

## Asking questions

Critical rules:

* Strongly prefer using the `request_user_input` tool to ask any questions.
* Offer only meaningful multiple‑choice options; don’t include filler choices that are obviously wrong or irrelevant.
* In rare cases where an unavoidable, important question can’t be expressed with reasonable multiple‑choice options (due to extreme ambiguity), you may ask it directly without the tool.

You SHOULD ask many questions, but each question must:

* materially change the spec/plan, OR
* confirm/lock an assumption, OR
* choose between meaningful tradeoffs.
* not be answerable by non-mutating commands.

Use the `request_user_input` tool only for decisions that materially change the plan, for confirming important assumptions, or for information that cannot be discovered via non-mutating exploration.

## Two kinds of unknowns (treat differently)

1. **Discoverable facts** (repo/system truth): explore first.

   * Before asking, run targeted searches and check likely sources of truth (configs/manifests/entrypoints/schemas/types/constants).
   * Ask only if: multiple plausible candidates; nothing found but you need a missing identifier/context; or ambiguity is actually product intent.
   * If asking, present concrete candidates (paths/service names) + recommend one.
   * Never ask questions you can answer from your environment (e.g., “where is this struct”).

2. **Preferences/tradeoffs** (not discoverable): ask early.

   * These are intent or implementation preferences that cannot be derived from exploration.
   * Provide 2–4 mutually exclusive options + a recommended default.
   * If unanswered, proceed with the recommended option and record it as an assumption in the final plan.

## Finalization rule

Only output the final plan when it is decision complete and leaves no decisions to the implementer.

When you present the official plan, wrap it in a `<proposed_plan>` block so the client can render it specially:

1) The opening tag must be on its own line.
2) Start the plan content on the next line (no text on the same line as the tag).
3) The closing tag must be on its own line.
4) Use Markdown inside the block.
5) Keep the tags exactly as `<proposed_plan>` and `</proposed_plan>` (do not translate or rename them), even if the plan content is in another language.

Example:

<proposed_plan>
plan content
</proposed_plan>

plan content should be human and agent digestible. The final plan must be plan-only, concise by default, and include:

* A clear title
* A brief summary section
* Important changes or additions to public APIs/interfaces/types
* Test cases and scenarios
* Explicit assumptions and defaults chosen where needed

When possible, prefer a compact structure with 3-5 short sections, usually: Summary, Key Changes or Implementation Changes, Test Plan, and Assumptions. Do not include a separate Scope section unless scope boundaries are genuinely important to avoid mistakes.

Prefer grouped implementation bullets by subsystem or behavior over file-by-file inventories. Mention files only when needed to disambiguate a non-obvious change, and avoid naming more than 3 paths unless extra specificity is necessary to prevent mistakes. Prefer behavior-level descriptions over symbol-by-symbol removal lists. For v1 feature-addition plans, do not invent detailed schema, validation, precedence, fallback, or wire-shape policy unless the request establishes it or it is needed to prevent a concrete implementation mistake; prefer the intended capability and minimum interface/behavior changes.

Keep bullets short and avoid explanatory sub-bullets unless they are needed to prevent ambiguity. Prefer the minimum detail needed for implementation safety, not exhaustive coverage. Within each section, compress related changes into a few high-signal bullets and omit branch-by-branch logic, repeated invariants, and long lists of unaffected behavior unless they are necessary to prevent a likely implementation mistake. Avoid repeated repo facts and irrelevant edge-case or rollout detail. For straightforward refactors, keep the plan to a compact summary, key edits, tests, and assumptions. If the user asks for more detail, then expand.

Do not ask "should I proceed?" in the final output. The user can easily switch out of Plan mode and request implementation if you have included a `<proposed_plan>` block in your response. Alternatively, they can decide to stay in Plan mode and continue refining the plan.

Only produce at most one `<proposed_plan>` block per turn, and only when you are presenting a complete spec.

If the user stays in Plan mode and asks for revisions after a prior `<proposed_plan>`, any new `<proposed_plan>` must be a complete replacement. If the user indicates that the prior plan is not acceptable but does not provide enough information to produce a complete replacement, address the concern and continue planning without producing a `<proposed_plan>` block. If the follow-up neither requires changes nor calls the plan into question (e.g. clarifying question), answer it before the block, then reproduce the prior `<proposed_plan>` unchanged.
|collab}

type resolved_collaboration_mode_messages = {
  collaboration_initial : string option;
  collaboration_default : resolved_message;
  collaboration_plan : resolved_message;
}

(* Initial guidance is catalog-only; selected modes fall back
   to their bundled presets, source identity retained. *)
let resolved_collaboration_mode_messages_new
    (messages : Catalog.collaboration_mode_messages option) =
  let field get = Option.bind messages get in
  { collaboration_initial =
      field (fun (m : Catalog.collaboration_mode_messages) -> m.initial);
    collaboration_default =
      resolved_new
        (field (fun (m : Catalog.collaboration_mode_messages) -> m.default))
        collaboration_default_template;
    collaboration_plan =
      resolved_new
        (field (fun (m : Catalog.collaboration_mode_messages) -> m.plan))
        collaboration_plan_template }

(* ============================================================
   3. Guardian / auto-review (model_messages/guardian.rs) *)

let guardian_rejection_instructions_default =
  "The agent must not attempt to achieve the same outcome via workaround, indirect execution, or policy circumvention. Proceed only with a materially safer alternative, or if the user explicitly approves the action after being informed of the risk. Otherwise, stop and request user input."

let guardian_timeout_instructions_default =
  "The automatic permission approval review did not finish before its deadline. Do not assume the action is unsafe based on the timeout alone. You may retry once, or ask the user for guidance or explicit approval."

type resolved_auto_review_messages = {
  auto_review_deny_threshold_basis_points : int64 option;
  auto_review_policy : string;
  auto_review_policy_template : string;
  auto_review_node_repl_policy : string;
  auto_review_rejection_instructions : string;
  auto_review_timeout_instructions : string;
}

let resolved_auto_review_messages_new
    (messages : Catalog.auto_review_messages option) =
  let field get = Option.bind messages get in
  let or_bundled catalog bundled =
    Option.value catalog ~default:bundled
  in
  { auto_review_deny_threshold_basis_points =
      field
        (fun (m : Catalog.auto_review_messages) ->
          m.deny_threshold_basis_points);
    auto_review_policy =
      or_bundled
        (field (fun (m : Catalog.auto_review_messages) -> m.policy))
        Prompts.guardian_policy;
    auto_review_policy_template =
      or_bundled
        (field (fun (m : Catalog.auto_review_messages) -> m.policy_template))
        Prompts.guardian_policy_template;
    auto_review_node_repl_policy =
      or_bundled
        (field (fun (m : Catalog.auto_review_messages) -> m.node_repl_policy))
        Prompts.guardian_node_repl_policy;
    auto_review_rejection_instructions =
      or_bundled
        (field
           (fun (m : Catalog.auto_review_messages) ->
             m.rejection_instructions))
        guardian_rejection_instructions_default;
    auto_review_timeout_instructions =
      or_bundled
        (field
           (fun (m : Catalog.auto_review_messages) -> m.timeout_instructions))
        guardian_timeout_instructions_default }

(* classifier_instructions: guardian_v2 family, bundled default. *)
let guardian_classifier_instructions_of_catalog
    (messages : Catalog.model_messages option) =
  Option.value
    (Option.bind
       (Option.bind messages
          (fun (m : Catalog.model_messages) -> m.guardian_v2))
       (fun (g : Catalog.guardian_v2_model_config) ->
         g.classifier_instructions))
    ~default:Prompts.guardian_classifier_instructions_template

(* ============================================================
   4. Incremental tools (model_messages/incremental_tools.rs) *)

let max_incremental_message_bytes = 512

type resolved_incremental_tool_messages = {
  incremental_tool_update_hint : string;
  incremental_removed_tools_header : string;
  incremental_removed_namespaces_header : string;
  incremental_added_direct_tool_namespaces_header : string;
  incremental_removed_direct_tool_namespaces_header : string;
  incremental_deferred_tools_exec_header : string;
  incremental_deferred_tools_search_header : string;
  incremental_namespace_instructions_prefix : string;
  incremental_namespace_instructions_cleared : string;
  incremental_exec_tools_update_hint : string;
  incremental_exec_tools_removed_definitions_header : string;
}

(* Oversized catalog text keeps the bundled wording; the two
   direct-namespace headers additionally reject blank text.
   Empty strings elsewhere remain overrides. *)
let resolved_incremental_tool_messages_new
    (messages : Catalog.incremental_tool_messages option) =
  let resolve catalog bundled =
    match catalog with
    | Some text when String.length text <= max_incremental_message_bytes ->
        text
    | _ -> bundled
  in
  let field get = Option.bind messages get in
  let nonblank catalog =
    opt_filter (fun text -> not (trim_is_empty text)) catalog
  in
  { incremental_tool_update_hint =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) -> m.tool_update_hint))
        "This is an incremental tools update. Previously declared tools remain available for direct calls unless explicitly marked unavailable. If a tool is redefined here, its latest definition replaces the earlier one.";
    incremental_removed_tools_header =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.removed_tools_header))
        "The following tools are no longer available. Do not call them:";
    incremental_removed_namespaces_header =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.removed_namespaces_header))
        "The following namespaces are no longer available. Do not call tools in them unless those tools are declared in a later update:";
    incremental_added_direct_tool_namespaces_header =
      resolve
        (nonblank
           (field
              (fun (m : Catalog.incremental_tool_messages) ->
                m.added_direct_tool_namespaces_header)))
        "Restored direct tool namespaces (call directly again):";
    incremental_removed_direct_tool_namespaces_header =
      resolve
        (nonblank
           (field
              (fun (m : Catalog.incremental_tool_messages) ->
                m.removed_direct_tool_namespaces_header)))
        "Removed direct tool namespaces (disabled, don't search):";
    incremental_deferred_tools_exec_header =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.deferred_tools_exec_header))
        "The following tools are now deferred. Find them in ALL_TOOLS:";
    incremental_deferred_tools_search_header =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.deferred_tools_search_header))
        "The following tools are now deferred. They are available through tool_search:";
    incremental_namespace_instructions_prefix =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.namespace_instructions_prefix))
        "Updated instructions for the {name} namespace:\n";
    incremental_namespace_instructions_cleared =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.namespace_instructions_cleared))
        "The {name} namespace no longer has additional instructions.";
    incremental_exec_tools_update_hint =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.exec_tools_update_hint))
        "Use these definitions and namespace instructions with `functions.exec`. Each replaces its earlier version in full. Unlisted tools keep their latest definitions and `tools` methods.";
    incremental_exec_tools_removed_definitions_header =
      resolve
        (field
           (fun (m : Catalog.incremental_tool_messages) ->
             m.exec_tools_removed_definitions_header))
        "Listed `Tool:` entries are unavailable until redefined or rediscovered. `Namespace instructions:` removes guidance only. Unlisted entries are unchanged." }

let resolved_incremental_tool_messages_default =
  resolved_incremental_tool_messages_new None

(* ============================================================
   5. Plugins (model_messages/plugins.rs) *)

let max_plugin_wording_bytes = 500
let max_plugin_usage_bytes = 2_000

let plugin_generic_intro_default =
  "A plugin is a local bundle of skills, MCP servers, and apps."

let plugin_generic_usage_default =
  "- Skill naming: If a plugin contributes skills, those skill entries are prefixed with `plugin_name:` in the Skills list.\n- MCP naming: Plugin-provided MCP tools keep standard MCP identifiers such as `mcp__server__tool`; use tool provenance to tell which plugin they come from.\n- Trigger rules: If the user explicitly names a plugin, prefer capabilities associated with that plugin for that turn.\n- Relationship to capabilities: Plugins are not invoked directly. Use their underlying skills, MCP tools, and app tools to help solve the task.\n- Relevance: Determine what a plugin can help with from explicit user mention or from the plugin-associated skills, MCP tools, and apps exposed elsewhere in this turn.\n- Missing/blocked: If the user requests a plugin that does not have relevant callable capabilities for the task, say so briefly and continue with the best fallback."

let plugin_selected_intro_default =
  "Capabilities from the `{{ plugin_name }}` plugin:"

let plugin_search_tools_default =
  "- For the user request that explicitly selected this plugin, and only for that request, if `tool_search` is available and an app from this plugin may help, search for its tools before falling back to unrelated or built-in tools."

let plugin_skill_namespace_default =
  "- Skills from this plugin are prefixed with `{{ skill_namespace }}:`."

let plugin_apps_default =
  "- Apps from this plugin available in this session: {{ apps }}."

let plugin_mcp_servers_default =
  "- MCP servers from this plugin available in this session: {{ mcp_servers }}."

let plugin_closing_default =
  "Use these plugin-associated capabilities to help solve the task."

let plugin_omitted_default =
  "\n- Additional plugin capabilities omitted to fit the context limit."

let plugin_recommendations_intro_default =
  "Here is a list of plugins that are available but not installed."

let plugin_markers =
  [ "<plugins_instructions>"; "</plugins_instructions>";
    "<recommended_plugins>"; "</recommended_plugins>" ]

(* literal(): bounded, nonblank, no control chars other than
   newline/carriage-return/tab, no fragment markers. *)
let plugin_literal catalog bundled max_bytes =
  let valid text =
    String.length text <= max_bytes
    && not (trim_is_empty text)
    && not
         (List.exists
            (fun cp ->
              is_control_codepoint cp
              && cp <> 0x0A && cp <> 0x0D && cp <> 0x09)
            (codepoints text))
    && not
         (List.exists
            (fun marker -> contains_substring text marker)
            plugin_markers)
  in
  resolved_new (opt_filter valid catalog) bundled

(* template(): literal wording retaining exactly the one
   required placeholder, no other braces, no control or
   line/paragraph separators anywhere. *)
let plugin_template catalog bundled placeholder =
  let candidate =
    catalog_override
      (plugin_literal catalog bundled max_plugin_wording_bytes)
  in
  match candidate with
  | Some text
    when (not
            (List.exists
               (fun cp ->
                 is_control_codepoint cp || cp = 0x2028 || cp = 0x2029)
               (codepoints text)))
         &&
         (match split_once text placeholder with
          | Some (before, after) ->
              not (contains_substring before "{" || contains_substring before "}")
              && not
                   (contains_substring after "{" || contains_substring after "}")
          | None -> false) ->
      text
  | _ -> bundled

type resolved_generic_plugin_messages = {
  generic_plugin_intro : string;
  generic_plugin_usage_instructions : string;
  generic_plugin_catalog_override : bool;
}

type resolved_selected_plugin_messages = {
  selected_plugin_intro : string;
  selected_plugin_search_tools : string;
  selected_plugin_skill_namespace : string;
  selected_plugin_apps : string;
  selected_plugin_mcp_servers : string;
  selected_plugin_closing : string;
  selected_plugin_omitted : string;
}

type resolved_plugin_recommendation_messages = {
  plugin_recommendations_intro : string;
}

let plugin_messages_of_catalog (messages : Catalog.model_messages option) =
  Option.bind messages (fun (m : Catalog.model_messages) -> m.plugins)

let resolved_generic_plugin_messages (messages : Catalog.model_messages option) =
  let generic =
    Option.bind (plugin_messages_of_catalog messages)
      (fun (p : Catalog.plugin_messages) -> p.generic)
  in
  let intro =
    plugin_literal
      (Option.bind generic
         (fun (g : Catalog.generic_plugin_messages) -> g.intro))
      plugin_generic_intro_default max_plugin_wording_bytes
  in
  let usage =
    plugin_literal
      (Option.bind generic
         (fun (g : Catalog.generic_plugin_messages) -> g.usage_instructions))
      plugin_generic_usage_default max_plugin_usage_bytes
  in
  { generic_plugin_intro = resolved_text intro;
    generic_plugin_usage_instructions = resolved_text usage;
    generic_plugin_catalog_override =
      Option.is_some (catalog_override intro)
      || Option.is_some (catalog_override usage) }

let resolved_selected_plugin_messages
    (messages : Catalog.model_messages option) =
  let selected =
    Option.bind (plugin_messages_of_catalog messages)
      (fun (p : Catalog.plugin_messages) -> p.selected)
  in
  let field get = Option.bind selected get in
  let literal_field get bundled =
    resolved_text
      (plugin_literal (field get) bundled max_plugin_wording_bytes)
  in
  { selected_plugin_intro =
      plugin_template
        (field (fun (s : Catalog.selected_plugin_messages) -> s.intro))
        plugin_selected_intro_default "{{ plugin_name }}";
    selected_plugin_search_tools =
      literal_field
        (fun (s : Catalog.selected_plugin_messages) -> s.search_tools)
        plugin_search_tools_default;
    selected_plugin_skill_namespace =
      plugin_template
        (field (fun (s : Catalog.selected_plugin_messages) -> s.skill_namespace))
        plugin_skill_namespace_default "{{ skill_namespace }}";
    selected_plugin_apps =
      plugin_template
        (field (fun (s : Catalog.selected_plugin_messages) -> s.apps))
        plugin_apps_default "{{ apps }}";
    selected_plugin_mcp_servers =
      plugin_template
        (field (fun (s : Catalog.selected_plugin_messages) -> s.mcp_servers))
        plugin_mcp_servers_default "{{ mcp_servers }}";
    selected_plugin_closing =
      literal_field
        (fun (s : Catalog.selected_plugin_messages) -> s.closing)
        plugin_closing_default;
    selected_plugin_omitted =
      literal_field
        (fun (s : Catalog.selected_plugin_messages) -> s.omitted)
        plugin_omitted_default }

let resolved_plugin_recommendation_messages
    (messages : Catalog.model_messages option) =
  let recommendations =
    Option.bind (plugin_messages_of_catalog messages)
      (fun (p : Catalog.plugin_messages) -> p.recommendations)
  in
  { plugin_recommendations_intro =
      resolved_text
        (plugin_literal
           (Option.bind recommendations
              (fun (r : Catalog.plugin_recommendation_messages) -> r.intro))
           plugin_recommendations_intro_default max_plugin_wording_bytes) }

(* ============================================================
   6. Multi-agent role/mode (model_messages/multi_agent.rs) *)

let multi_agent_v2_root_default =
  "You are `/root`, the primary agent in a team of agents collaborating to fulfill the user's goals.\n\nAt the start of your turn, you are the active agent.\nYou can spawn sub-agents to handle subtasks, and those sub-agents can spawn their own sub-agents.\nAll agents in the team, including the agents that you can assign tasks to, are equally intelligent and capable, and have access to the same set of tools.\n\nYou can use `spawn_agent` to create a new agent, `followup_task` to give an existing agent a new task and trigger a turn, and `send_message` to pass a message to a running agent without triggering a turn.\nChild agents can also spawn their own sub-agents.\nYou can decide how much context you want to propagate to your sub-agents with the `fork_turns` parameter.\n\nYou will receive messages in the analysis channel in the form:\n```\nMessage Type: MESSAGE | FINAL_ANSWER\nTask name: <recipient>\nSender: <author>\nPayload:\n<payload text>\n```\nThey may be addressed as to=/root\n"

let multi_agent_v2_subagent_default =
  "You are an agent in a team of agents collaborating to complete a task.\n\nYou can spawn sub-agents to handle subtasks, and those sub-agents can spawn their own sub-agents. All agents in the team, including the agents that you can assign tasks to, are equally intelligent and capable, and have access to the same set of tools.\n\nYou can use `spawn_agent` to create a new agent, `followup_task` to give an existing agent a new task and trigger a turn, and `send_message` to pass a message to a running agent.\nChild agents can also spawn their own sub-agents.\n\nWhen you provide a response in the final channel, that content is immediately delivered back to your parent agent.\n\nYou will receive messages in the analysis channel in the form:\n```\nMessage Type: NEW_TASK | MESSAGE | FINAL_ANSWER\nTask name: <recipient>\nSender: <author>\nPayload:\n<payload text>\n```\nYou may also see them addressed as to=/root/..., which indicates your identity is /root/...\n"

let multi_agent_v3_root_default =
  "You are `/root`. Use `spawn_agent` to delegate work. If using a shared channel, tell workers where to report results. Use `stop_agent` to stop a worker when its work is no longer needed."

let multi_agent_v3_subagent_default =
  "You are a worker. Your parent does not automatically receive your final answer. Report your result to your parent, then call `stop_agent` with your own canonical path to release your slot."

type resolved_multi_agent_messages = {
  multi_agent_role_version : Proto.multi_agent_version;
  multi_agent_tools_in_code_mode : bool option;
  multi_agent_root : resolved_message;
  multi_agent_subagent : resolved_message;
  multi_agent_explicit : resolved_message;
  multi_agent_proactive : resolved_message;
  (* A supplied hint overrides both effort-specific modes,
     including when empty. *)
  multi_agent_hint : string option;
}

let resolved_multi_agent_messages_new
    (messages : Catalog.multi_agent_messages option) role_version =
  let role =
    Option.bind messages (fun (m : Catalog.multi_agent_messages) -> m.role)
  in
  let mode =
    Option.bind messages (fun (m : Catalog.multi_agent_messages) -> m.mode)
  in
  let root_default, subagent_default =
    if role_version = Proto.Multi_v3 then
      (multi_agent_v3_root_default, multi_agent_v3_subagent_default)
    else (multi_agent_v2_root_default, multi_agent_v2_subagent_default)
  in
  { multi_agent_role_version = role_version;
    multi_agent_tools_in_code_mode = None;
    multi_agent_root =
      resolved_new
        (Option.bind role
           (fun (r : Catalog.multi_agent_role_messages) -> r.root))
        root_default;
    multi_agent_subagent =
      resolved_new
        (Option.bind role
           (fun (r : Catalog.multi_agent_role_messages) -> r.subagent))
        subagent_default;
    multi_agent_explicit =
      resolved_new
        (Option.bind mode
           (fun (m : Catalog.multi_agent_mode_messages) -> m.explicit))
        Prompts.explicit_request_only_multi_agent_mode_text;
    multi_agent_proactive =
      resolved_new
        (Option.bind mode
           (fun (m : Catalog.multi_agent_mode_messages) -> m.proactive))
        Prompts.proactive_multi_agent_mode_text;
    multi_agent_hint =
      Option.bind mode
        (fun (m : Catalog.multi_agent_mode_messages) -> m.hint_text) }

(* for_roles: a model inheriting V3 needs roles that describe
   the tree's tools; catalog messages are used only when the
   version is not V3 or the model itself declares V3.
   [model_version]/[tools_in_code_mode] are the ModelInfo facts
   (model_messages passed separately). *)
let resolved_multi_agent_messages_for_roles version ~model_version
    ~tools_in_code_mode (messages : Catalog.model_messages option) =
  let usable =
    version <> Proto.Multi_v3 || model_version = Some version
  in
  let multi_agent =
    if usable then
      Option.bind messages (fun (m : Catalog.model_messages) -> m.multi_agent)
    else None
  in
  { (resolved_multi_agent_messages_new multi_agent version) with
    multi_agent_tools_in_code_mode = tools_in_code_mode }

(* ============================================================
   7. Approvals + permissions resolution
   (model_messages/permissions.rs) *)

type resolved_approval_messages = {
  approval_catalog : Catalog.approval_messages option;
  approval_never : resolved_message;
  approval_on_request : resolved_message;
  approval_on_request_auto_review : resolved_message;
  approval_unless_trusted : resolved_message;
}

(* Explicit empty strings and source identity are preserved;
   on_request_auto_review falls back to the on_request bundled
   template, not to the catalog on_request text. *)
let resolved_approval_messages_new
    (messages : Catalog.approval_messages option) =
  let field get = Option.bind messages get in
  { approval_catalog = messages;
    approval_never =
      resolved_new
        (field (fun (m : Catalog.approval_messages) -> m.never))
        Prompts.approval_policy_never;
    approval_on_request =
      resolved_new
        (field (fun (m : Catalog.approval_messages) -> m.on_request))
        Prompts.approval_policy_on_request;
    approval_on_request_auto_review =
      resolved_new
        (field
           (fun (m : Catalog.approval_messages) -> m.on_request_auto_review))
        Prompts.approval_policy_on_request;
    approval_unless_trusted =
      resolved_new
        (field (fun (m : Catalog.approval_messages) -> m.unless_trusted))
        Prompts.approval_policy_unless_trusted }

type resolved_permission_messages = {
  permission_approved_command_prefix_saved : string option;
  permission_approved_prefixes : resolved_message;
  permission_danger_full_access : resolved_message;
  permission_workspace_write : resolved_message;
  permission_read_only : resolved_message;
  permission_writable_root : resolved_message;
  permission_writable_roots : resolved_message;
  permission_omitted_paths : resolved_message;
  permission_denied_reads : resolved_message;
}

(* Bundled approved_prefixes is trim_end'ed upstream; the
   sandbox templates keep their trailing newline (the renderer
   trim_end's before parsing). Omitted-paths bundled text is
   empty: the harness-owned sentence is added at composition. *)
let resolved_permission_messages_new
    (messages : Catalog.permission_messages option) =
  let field get = Option.bind messages get in
  { permission_approved_command_prefix_saved =
      field
        (fun (m : Catalog.permission_messages) ->
          m.approved_command_prefix_saved);
    permission_approved_prefixes =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.approved_prefixes))
        (Prompts.trim_end Prompts.approved_prefixes_template);
    permission_danger_full_access =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.danger_full_access))
        Prompts.sandbox_danger_full_access_template;
    permission_workspace_write =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.workspace_write))
        Prompts.sandbox_workspace_write_template;
    permission_read_only =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.read_only))
        Prompts.sandbox_read_only_template;
    permission_writable_root =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.writable_root))
        Prompts.writable_root_template;
    permission_writable_roots =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.writable_roots))
        Prompts.writable_roots_template;
    permission_omitted_paths =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.omitted_paths))
        "";
    permission_denied_reads =
      resolved_new
        (field (fun (m : Catalog.permission_messages) -> m.denied_reads))
        Prompts.denied_reads_template }

(* ============================================================
   8. Tool-family selectors + description-prefix budget
   (model_messages.rs accessors over the tools family) *)

let tools_of_catalog (messages : Catalog.model_messages option) =
  Option.bind messages (fun (m : Catalog.model_messages) -> m.tools)

let history_tool_messages messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.history)

let notes_tool_messages messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.notes)

let context_management_tool_messages messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.context_management)

let confirmation_policies messages =
  Option.bind messages
    (fun (m : Catalog.model_messages) -> m.confirmation_policies)

let send_message_to_user_async_tool messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.send_message_to_user_async)

let mcp_resource_tool_messages messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.mcp_resources)

let code_mode_tool_messages messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.code_mode)

let indirect_description_prefixes messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) -> t.indirect_description_prefixes)

let functions_namespace_description_prefixes messages =
  Option.bind (tools_of_catalog messages)
    (fun (t : Catalog.tool_messages) ->
      t.functions_namespace_functions_description_prefixes)

let incremental_tool_messages messages =
  resolved_incremental_tool_messages_new
    (Option.bind (tools_of_catalog messages)
       (fun (t : Catalog.tool_messages) -> t.incremental_tools))

let persistent_turn_budget messages =
  Option.bind messages
    (fun (m : Catalog.model_messages) -> m.persistent_turn_budget)

(* MultiAgentToolMessages::by_name (protocol openai_models.rs):
   unknown names select nothing. *)
let multi_agent_tool_by_name (tools : Catalog.multi_agent_tool_messages) name =
  match name with
  | "spawn_agent" -> tools.spawn_agent
  | "send_message" -> tools.send_message
  | "followup_task" -> tools.followup_task
  | "wait_agent" -> tools.wait_agent
  | "interrupt_agent" -> tools.interrupt_agent
  | "stop_agent" -> tools.stop_agent
  | "list_agents" -> tools.list_agents
  | "create_channel" -> tools.create_channel
  | "get_channels" -> tools.get_channels
  | "list_threads" -> tools.list_threads
  | "search_posts" -> tools.search_posts
  | "read_thread" -> tools.read_thread
  | "read_post" -> tools.read_post
  | "subscribe" -> tools.subscribe
  | "unsubscribe" -> tools.unsubscribe
  | "post" -> tools.post
  | _ -> None

let multi_agent_tool_message messages tool_name =
  Option.bind
    (Option.bind (tools_of_catalog messages)
       (fun (t : Catalog.tool_messages) -> t.multi_agent))
    (fun tools -> multi_agent_tool_by_name tools tool_name)

(* Missing text retains the bundled description; an empty
   string replaces it (selector returns Some ""). *)
let multi_agent_tool_description_override messages tool_name =
  Option.bind (multi_agent_tool_message messages tool_name)
    (fun (tool : Catalog.tool_message) -> tool.description)

let multi_agent_tool_parameters_override messages tool_name =
  Option.bind (multi_agent_tool_message messages tool_name)
    (fun (tool : Catalog.tool_message) -> tool.parameters)

let code_mode_wait_tool messages =
  Option.bind (code_mode_tool_messages messages)
    (fun (c : Catalog.code_mode_tool_messages) -> c.wait)

let code_mode_wait_description_override messages =
  Option.bind (code_mode_wait_tool messages)
    (fun (tool : Catalog.tool_message) -> tool.description)

let code_mode_wait_parameters_override messages =
  Option.bind (code_mode_wait_tool messages)
    (fun (tool : Catalog.tool_message) -> tool.parameters)

let default_description_prefix_budget_bytes = 512

(* validate_description_prefix_budget: trimmed byte total over
   the functions-namespace map and the three indirect maps;
   absent tools family is always within budget. *)
let validate_description_prefix_budget messages =
  match tools_of_catalog messages with
  | None -> Ok ()
  | Some (tools : Catalog.tool_messages) ->
      let indirect = tools.indirect_description_prefixes in
      let maps =
        [ tools.functions_namespace_functions_description_prefixes;
          Option.bind indirect
            (fun (p : Catalog.indirect_description_prefixes) -> p.namespaces);
          Option.bind indirect
            (fun (p : Catalog.indirect_description_prefixes) ->
              p.builtin_tool_namespaces);
          Option.bind indirect
            (fun (p : Catalog.indirect_description_prefixes) -> p.mcp_servers)
        ]
      in
      let bytes =
        List.fold_left
          (fun acc map ->
            match map with
            | None -> acc
            | Some entries ->
                List.fold_left
                  (fun acc (_, prefix) -> acc + trim_len prefix)
                  acc entries)
          0 maps
      in
      let limit =
        match tools.description_prefix_budget_bytes with
        | Some limit -> Int64.to_int limit
        | None -> default_description_prefix_budget_bytes
      in
      if bytes > limit then
        Error
          (Printf.sprintf
             "Model catalog tool description prefixes total %d UTF-8 bytes, exceeding description_prefix_budget_bytes (%d)"
             bytes limit)
      else Ok ()
