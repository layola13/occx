(* Permissions-instructions composition (T2 protocol;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   compile sanity only, no comparison execution).

   Upstream (codex 52baeae): codex-rs/prompts/src/
   permissions_instructions.rs (541 lines) +
   permissions_instructions/{approval_instructions,path_warnings,
   writable_roots}.rs, plus protocol/src/models.rs
   format_allow_prefixes/render_command_prefix which the
   approved-prefixes section consumes. Earlier round named the
   constants and a flattened record only; this module
   transcribes the full composition: shared displayed-path byte
   budget with whole-entry omission, suppressed-roots budget
   refund, sandbox/approval section selection (incl. the
   danger-full-access + network + never bundled special case),
   catalog-vs-bundled prefix rendering, granular categories,
   bounded heading/presentation validation, writable-roots and
   denied-reads rendering, and the with/without approved
   prefixes pair.

   Reuse (iron rule): resolved approval/permission families and
   Unicode helpers from Codex_model_message_families; bundled
   templates and constants from Codex_prompts_model_messages;
   SandboxMode/ApprovalsReviewer/AskForApproval/
   GranularApprovalConfig/NetworkAccess shapes from
   Codex_config_types; JSON string quoting from Codex_json
   (ococ lib/json.ml shape). ococ has no codex permissions
   fragment; no dune dependency on the ococ library.
   Modelled deltas: filesystem-policy fact gathering
   (PermissionProfile/FileSystemSandboxPolicy resolved entries,
   unreadable roots/globs, exec-policy allowed prefixes) is
   injected as prepared facts exactly as upstream's
   PermissionsRenderContext borrows them; the derivation of
   sandbox mode / network access / sorting / dedup from those
   facts is transcribed in [prepare_render_context]. Bundled
   sandbox templates render through the exact
   codex_utils_template parse/render transcribed below
   (fix round 11); catalog text keeps upstream's literal
   {{ network_access }} replace. *)

module Catalog = Codex_openai_models
module Config = Codex_config_types
module Families = Codex_model_message_families
module Json = Codex_json
module Prompts = Codex_prompts_model_messages

(* ---- constants (copy-first, verbatim) ---- *)

let request_permissions_tool_text = Prompts.request_permissions_tool_text
let auto_review_suffix = Prompts.auto_review_suffix
let granular_intro = Prompts.granular_intro

let granular_prompted_categories =
  "These approval categories may still prompt the user when needed:"

let granular_rejected_categories =
  "These approval categories are automatically rejected instead of prompting the user:"

let max_permission_path_bytes = 32 * 1024

let omitted_permission_paths =
  "Additional permission paths/globs are omitted. All restrictions still apply; do not use escalation or additional permissions to bypass omitted read denials."

let denied_reads_policy =
  "The active permission profile denies reading these paths/globs. Do not request escalation or additional permissions to read them; these denials are policy restrictions."

let denied_reads_placeholder = "{{ denied_reads }}"
let roots_placeholder = "{{ roots }}"
let max_presentation_bytes = 500
let max_roots_template_bytes = 1_000

let max_roots_sentence_bytes =
  max_permission_path_bytes + max_roots_template_bytes

(* Fragment identity (ContextualUserFragment impl). *)
let permissions_role = "developer"
let permissions_content_kind = "permissions.instructions"

let permissions_type_markers =
  ("<permissions instructions>", "</permissions instructions>")

(* ---- approval prompt context ---- *)

type approval_prompt_context = {
  reviewer : Config.approvals_reviewer;
  approval_messages : Families.resolved_approval_messages;
  permission_messages : Families.resolved_permission_messages;
}

let approval_prompt_context_new reviewer
    (messages : Catalog.model_messages option) =
  { reviewer;
    approval_messages =
      Families.resolved_approval_messages_new
        (Option.bind messages
           (fun (m : Catalog.model_messages) -> m.approvals));
    permission_messages =
      Families.resolved_permission_messages_new
        (Option.bind messages
           (fun (m : Catalog.model_messages) -> m.permissions)) }

(* Plain heading for the standalone notification about newly
   saved prefixes: at most 500 bytes, nonblank, no control
   characters, no angle/brace/line-separator characters. *)
let approved_command_prefix_saved_heading context =
  Families.opt_filter
    (fun text ->
      String.length text <= 500
      && not (Families.trim_is_empty text)
      && not (Families.contains_control text)
      && not
           (List.exists
              (fun cp ->
                cp = Char.code '<' || cp = Char.code '>'
                || cp = Char.code '{' || cp = Char.code '}'
                || cp = 0x2028 || cp = 0x2029)
              (Families.codepoints text)))
    context.permission_messages.permission_approved_command_prefix_saved

(* ---- bounded catalog headings (approval_instructions.rs) ---- *)

(* One single-line heading can add at most 500 UTF-8 bytes plus
   its paragraph separator. *)
let valid_heading text =
  let open_marker, close_marker = permissions_type_markers in
  String.length text <= 500
  && not (Families.trim_is_empty text)
  && not (Families.contains_control text)
  && not
       (List.exists
          (fun cp ->
            cp = Char.code '{' || cp = Char.code '}' || cp = 0x2028
            || cp = 0x2029)
          (Families.codepoints text))
  && not (Families.contains_substring text open_marker)
  && not (Families.contains_substring text close_marker)

type approval_instructions = {
  heading_catalog : Catalog.approval_messages option;
}

let approval_instructions_new context =
  { heading_catalog = context.approval_messages.approval_catalog }

let with_heading heading bundled =
  let first_line_end =
    let rec go i =
      if i >= String.length bundled then None
      else if bundled.[i] = '\r' || bundled.[i] = '\n' then Some i
      else go (i + 1)
    in
    go 0
  in
  match (Families.opt_filter valid_heading heading, first_line_end) with
  | Some heading, Some end_index ->
      heading
      ^ String.sub bundled end_index (String.length bundled - end_index)
  | _ -> bundled

let approval_instructions_tool instructions =
  with_heading
    (Option.bind instructions.heading_catalog
       (fun (m : Catalog.approval_messages) -> m.request_permissions))
    request_permissions_tool_text

let approval_instructions_auto_review instructions =
  match
    Families.opt_filter valid_heading
      (Option.bind instructions.heading_catalog
         (fun (m : Catalog.approval_messages) -> m.auto_review_suffix))
  with
  | Some heading -> heading ^ "\n\n" ^ auto_review_suffix
  | None -> auto_review_suffix

(* ---- path presentation (path_warnings.rs, writable_roots.rs) ---- *)

let valid_presentation text =
  let open_marker, close_marker = permissions_type_markers in
  not (Families.trim_is_empty text)
  && String.length text <= max_presentation_bytes
  && not
       (List.exists
          (fun cp ->
            (Families.is_control_codepoint cp && cp <> 0x0A)
            || cp = 0x2028 || cp = 0x2029)
          (Families.codepoints text))
  && not (Families.contains_substring text open_marker)
  && not (Families.contains_substring text close_marker)

(* Catalog wording precedes, never replaces, the harness-owned
   omission sentence. *)
let omitted_paths_text (messages : Families.resolved_permission_messages) =
  match Families.catalog_override messages.permission_omitted_paths with
  | Some text
    when valid_presentation text
         && not (Families.contains_substring text "{")
         && not (Families.contains_substring text "}") ->
      text ^ "\n" ^ omitted_permission_paths
  | _ -> omitted_permission_paths

let denied_reads_text paths globs
    (messages : Families.resolved_permission_messages) =
  if paths = [] && globs = [] then None
  else
    let entries =
      List.map (fun path -> "- path `" ^ path ^ "`") paths
      @ List.map (fun glob -> "- glob `" ^ glob ^ "`") globs
    in
    let facts = denied_reads_policy ^ "\n" ^ String.concat "\n" entries in
    let no_braces part =
      not (Families.contains_substring part "{")
      && not (Families.contains_substring part "}")
    in
    let catalog_split =
      Option.bind
        (Families.catalog_override messages.permission_denied_reads)
        (fun template ->
          if valid_presentation template then
            Families.split_once template denied_reads_placeholder
          else None)
      |> Families.opt_filter (fun (before, after) ->
             no_braces before && no_braces after)
      |> Families.opt_filter (fun (before, after) ->
             String.length before + String.length facts
             + String.length after
             <= max_permission_path_bytes
                + String.length denied_reads_policy
                + 1 + max_presentation_bytes)
    in
    let before, after =
      match catalog_split with
      | Some split -> split
      | None -> (
          match
            Families.split_once Prompts.denied_reads_template
              denied_reads_placeholder
          with
          | Some split -> split
          | None -> ("", ""))
    in
    Some (before ^ facts ^ after)

(* Empty overrides omit the sentence; unusable nonempty
   overrides retain legacy bytes. Validate template text
   before inserting paths once. *)
let render_roots_override template roots =
  if
    String.length template > max_roots_template_bytes
    || List.exists
         (fun cp ->
           Families.is_control_codepoint cp || cp = 0x2028 || cp = 0x2029)
         (Families.codepoints template)
  then None
  else
    match Families.split_once template roots_placeholder with
    | None -> None
    | Some (before, after) ->
        let open_marker, close_marker = permissions_type_markers in
        if
          Families.contains_substring before "{"
          || Families.contains_substring before "}"
          || Families.contains_substring after "{"
          || Families.contains_substring after "}"
          || Families.contains_substring template open_marker
          || Families.contains_substring template close_marker
          || String.length before + String.length roots
             + String.length after
             > max_roots_sentence_bytes
        then None
        else Some (before ^ roots ^ after)

let writable_roots_text roots
    (messages : Families.resolved_permission_messages) =
  match roots with
  | [] -> None
  | _ ->
      let selected, fallback =
        if List.length roots = 1 then
          (messages.permission_writable_root, Prompts.writable_root_template)
        else
          (messages.permission_writable_roots, Prompts.writable_roots_template)
      in
      if Families.catalog_override selected = Some "" then None
      else
        let roots_list =
          String.concat ", " (List.map (fun root -> "`" ^ root ^ "`") roots)
        in
        Some
          (match
             Option.bind (Families.catalog_override selected) (fun template ->
                 render_roots_override template roots_list)
           with
           | Some rendered -> rendered
           | None ->
               Families.replace_all fallback roots_placeholder roots_list)

(* ---- approved prefixes (protocol models.rs) ---- *)

let max_rendered_prefixes = 100
let max_allow_prefix_text_bytes = 5000
let truncated_prefixes_marker = "...\n[Some commands were truncated]"

let render_command_prefix prefix =
  let tokens =
    List.map (fun token -> Json.to_string (Json.String token)) prefix
  in
  "[" ^ String.concat ", " tokens ^ "]"

let prefix_combined_str_len prefix =
  List.fold_left (fun acc token -> acc + String.length token) 0 prefix

let compare_string_lists left right =
  let rec go = function
    | [], [] -> 0
    | [], _ :: _ -> -1
    | _ :: _, [] -> 1
    | a :: rest_a, b :: rest_b ->
        let order = String.compare a b in
        if order <> 0 then order else go (rest_a, rest_b)
  in
  go (left, right)

(* Sort by arity, then combined length, then lexicographically;
   render at most 100; truncate after 5000 chars (upstream
   char_indices().nth(5000) byte index) with the marker. *)
let format_allow_prefixes prefixes =
  let truncated = ref (List.length prefixes > max_rendered_prefixes) in
  let sorted =
    List.sort
      (fun a b ->
        let order = compare (List.length a) (List.length b) in
        if order <> 0 then order
        else
          let order =
            compare (prefix_combined_str_len a) (prefix_combined_str_len b)
          in
          if order <> 0 then order else compare_string_lists a b)
      prefixes
  in
  let rec take count = function
    | [] -> []
    | _ when count <= 0 -> []
    | head :: rest -> head :: take (count - 1) rest
  in
  let full_text =
    String.concat "\n"
      (List.map
         (fun prefix -> "- " ^ render_command_prefix prefix)
         (take max_rendered_prefixes sorted))
  in
  (* byte index just past the 5000th char, if a 5001st exists *)
  let cut =
    let rec go i chars =
      if i >= String.length full_text then None
      else if chars = max_allow_prefix_text_bytes then Some i
      else
        let _, width = Families.decode_utf8 full_text i in
        go (i + width) (chars + 1)
    in
    go 0 0
  in
  let output =
    match cut with
    | Some byte_index ->
        truncated := true;
        String.sub full_text 0 byte_index
    | None -> full_text
  in
  if !truncated then Some (output ^ truncated_prefixes_marker)
  else Some output

let approved_command_prefixes_text prefixes template =
  if template = "" || prefixes = [] then None
  else
    Option.map
      (fun rendered ->
        Families.replace_all template "{{ approved_prefixes }}" rendered)
      (format_allow_prefixes prefixes)

(* ---- sandbox / approval section text ---- *)

(* codex_utils_template Template::parse/render exact
   (fix round 11, #206; utils/template/src/lib.rs):
   {{ name }} placeholders (trimmed), {{{{ / }}}} literal
   escapes, empty/nested/unterminated/unmatched parse
   errors with byte offsets and upstream wording, render
   duplicate/missing/extra value errors (missing checked
   in sorted placeholder order, extra in sorted value
   order, as BTreeSet/BTreeMap upstream). Bundled sandbox
   templates go through this; catalog text stays the
   literal replace upstream uses. *)
type template_segment =
  | Template_literal of string
  | Template_placeholder of string

type template = {
  template_placeholders : string list;
  template_segments : template_segment list;
}

let template_parse source =
  let n = String.length source in
  let starts_at i prefix =
    let len = String.length prefix in
    i + len <= n && String.sub source i len = prefix
  in
  let push_literal segments literal =
    if literal = "" then segments
    else
      match segments with
      | Template_literal existing :: rest ->
          Template_literal (existing ^ literal) :: rest
      | _ -> Template_literal literal :: segments
  in
  let parse_placeholder start =
    let placeholder_start = start + 2 in
    let rec scan cursor =
      if cursor >= n then
        Error
          (Printf.sprintf
             "template placeholder starting at byte %d is missing `}}`"
             start)
      else if starts_at cursor "{{" then
        Error
          (Printf.sprintf
             "template placeholder starting at byte %d contains a nested `{{`"
             start)
      else if starts_at cursor "}}" then
        let placeholder =
          Json.rust_trim
            (String.sub source placeholder_start
               (cursor - placeholder_start))
        in
        if placeholder = "" then
          Error
            (Printf.sprintf "template placeholder at byte %d is empty"
               start)
        else Ok (placeholder, cursor + 2)
      else scan (cursor + 1)
    in
    scan placeholder_start
  in
  let rec go cursor literal_start segments placeholders =
    if cursor >= n then
      let segments =
        push_literal segments
          (String.sub source literal_start (n - literal_start))
      in
      Ok
        { template_placeholders =
            List.sort_uniq String.compare placeholders;
          template_segments = List.rev segments }
    else if starts_at cursor "{{{{" then
      let segments =
        push_literal
          (push_literal segments
             (String.sub source literal_start (cursor - literal_start)))
          "{{"
      in
      go (cursor + 4) (cursor + 4) segments placeholders
    else if starts_at cursor "}}}}" then
      let segments =
        push_literal
          (push_literal segments
             (String.sub source literal_start (cursor - literal_start)))
          "}}"
      in
      go (cursor + 4) (cursor + 4) segments placeholders
    else if starts_at cursor "{{" then
      let segments =
        push_literal segments
          (String.sub source literal_start (cursor - literal_start))
      in
      match parse_placeholder cursor with
      | Error _ as e -> e
      | Ok (placeholder, next) ->
          go next next
            (Template_placeholder placeholder :: segments)
            (placeholder :: placeholders)
    else if starts_at cursor "}}" then
      Error
        (Printf.sprintf
           "template contains an unmatched `}}` at byte %d" cursor)
    else go (cursor + 1) literal_start segments placeholders
  in
  go 0 0 [] []

let template_render template variables =
  let rec build seen = function
    | [] -> Ok (List.rev seen)
    | (name, value) :: rest ->
        if List.mem_assoc name seen then
          Error
            (Printf.sprintf
               "template value `%s` was provided more than once" name)
        else build ((name, value) :: seen) rest
  in
  match build [] variables with
  | Error _ as e -> e
  | Ok values -> (
      match
        List.find_opt
          (fun name -> not (List.mem_assoc name values))
          template.template_placeholders
      with
      | Some name ->
          Error
            (Printf.sprintf
               "template placeholder `%s` is missing a value" name)
      | None -> (
          let sorted_names =
            List.sort String.compare (List.map fst values)
          in
          match
            List.find_opt
              (fun name ->
                not (List.mem name template.template_placeholders))
              sorted_names
          with
          | Some name ->
              Error
                (Printf.sprintf
                   "template value `%s` is not used by this template"
                   name)
          | None ->
              Ok
                (String.concat ""
                   (List.map
                      (function
                        | Template_literal literal -> literal
                        | Template_placeholder name ->
                            List.assoc name values)
                      template.template_segments))))

let template_render_source source variables =
  match template_parse source with
  | Error _ as e -> e
  | Ok template -> template_render template variables

let sandbox_text mode network_access
    (messages : Families.resolved_permission_messages) =
  let selected =
    match mode with
    | Config.Sandbox_danger_full_access ->
        messages.permission_danger_full_access
    | Config.Sandbox_workspace_write -> messages.permission_workspace_write
    | Config.Sandbox_read_only -> messages.permission_read_only
  in
  let network = Config.network_access_to_string network_access in
  match selected with
  | Prompts.Catalog text ->
      Families.replace_all text "{{ network_access }}" network
  | Prompts.Bundled template -> (
      (* upstream panics on a bundled template that does
         not render; mirror with the same wording. *)
      match
        template_render_source (Prompts.trim_end template)
          [ ("network_access", network) ]
      with
      | Ok rendered -> rendered
      | Error err ->
          failwith ("sandbox template must render: " ^ err))

let granular_instructions (config : Config.granular_approval_config) context
    approved_prefixes exec_permission_approvals_enabled
    request_permissions_tool_enabled =
  let instructions = approval_instructions_new context in
  let sandbox_approval_prompts_allowed = config.sandbox_approval in
  let shell_permission_requests_available =
    exec_permission_approvals_enabled && sandbox_approval_prompts_allowed
  in
  let request_permissions_tool_prompts_allowed =
    request_permissions_tool_enabled && config.request_permissions
  in
  let categories =
    [ Some (config.sandbox_approval, "`sandbox_approval`");
      Some (config.rules, "`rules`");
      Some (config.skill_approval, "`skill_approval`");
      (if request_permissions_tool_enabled then
         Some (config.request_permissions, "`request_permissions`")
       else None);
      Some (config.mcp_elicitations, "`mcp_elicitations`") ]
    |> List.filter_map (fun entry -> entry)
  in
  let prompted =
    categories
    |> List.filter (fun (allowed, _) -> allowed)
    |> List.map (fun (_, category) -> "- " ^ category)
  in
  let rejected =
    categories
    |> List.filter (fun (allowed, _) -> not allowed)
    |> List.map (fun (_, category) -> "- " ^ category)
  in
  let sections = ref [ granular_intro ] in
  let push section = sections := !sections @ [ section ] in
  if prompted <> [] then
    push
      (granular_prompted_categories ^ "\n" ^ String.concat "\n" prompted);
  if rejected <> [] then
    push
      (granular_rejected_categories ^ "\n" ^ String.concat "\n" rejected);
  if shell_permission_requests_available then
    push Prompts.approval_policy_on_request_rule_request_permission;
  if request_permissions_tool_prompts_allowed then
    push (approval_instructions_tool instructions);
  (match approved_prefixes with Some text -> push text | None -> ());
  String.concat "\n\n" !sections

let approval_text approval_policy context approved_command_prefixes
    exec_permission_approvals_enabled request_permissions_tool_enabled =
  let messages = context.approval_messages in
  let selected =
    match approval_policy with
    | Config.On_request -> (
        match context.reviewer with
        | Config.Reviewer_user -> messages.approval_on_request
        | Config.Reviewer_auto_review ->
            messages.approval_on_request_auto_review)
    | Config.Never -> messages.approval_never
    | Config.Unless_trusted -> messages.approval_unless_trusted
    | Config.Granular _ -> Prompts.Bundled granular_intro
  in
  let prefix_template = context.permission_messages.permission_approved_prefixes in
  let render_prefixes () =
    approved_command_prefixes_text approved_command_prefixes
      (Families.resolved_text prefix_template)
  in
  match selected with
  | Prompts.Catalog text ->
      (* Catalog approval prose replaces the bundled section,
         but not an explicit approved-prefixes template
         supplied alongside it (on-request only). *)
      if
        approval_policy = Config.On_request
        && Option.is_some (Families.catalog_override prefix_template)
      then
        match render_prefixes () with
        | Some prefixes ->
            if text = "" then prefixes else text ^ "\n\n" ^ prefixes
        | None -> text
      else text
  | Prompts.Bundled base -> (
      match approval_policy with
      | Config.Never -> base
      | Config.Unless_trusted | Config.On_request | Config.Granular _ ->
          let instructions = approval_instructions_new context in
          let text =
            match approval_policy with
            | Config.Never -> base
            | Config.Unless_trusted ->
                if request_permissions_tool_enabled then
                  base ^ "\n\n" ^ approval_instructions_tool instructions
                else base
            | Config.On_request ->
                let sections =
                  [ (if exec_permission_approvals_enabled then
                       Prompts.approval_policy_on_request_rule_request_permission
                     else base) ]
                in
                let sections =
                  if request_permissions_tool_enabled then
                    sections @ [ approval_instructions_tool instructions ]
                  else sections
                in
                let sections =
                  match render_prefixes () with
                  | Some prefixes -> sections @ [ prefixes ]
                  | None -> sections
                in
                String.concat "\n\n" sections
            | Config.Granular config ->
                granular_instructions config context (render_prefixes ())
                  exec_permission_approvals_enabled
                  request_permissions_tool_enabled
          in
          if context.reviewer = Config.Reviewer_auto_review then
            text ^ "\n\n" ^ approval_instructions_auto_review instructions
          else text)

(* ---- composition (PermissionsInstructions::from_resolved) ---- *)

type permissions_render_context = {
  render_sandbox_mode : Config.sandbox_mode;
  render_network_access : Config.network_access;
  render_approval_policy : Config.ask_for_approval;
  render_approved_command_prefixes : string list list;
  render_writable_roots : string list;
  render_denied_read_paths : string list;
  render_denied_read_globs : string list;
  render_exec_permission_approvals_enabled : bool;
  render_request_permissions_tool_enabled : bool;
}

type permissions_instructions = { permissions_text : string }

let permissions_instructions_is_empty instructions =
  Families.trim_is_empty instructions.permissions_text

let append_section text section =
  let text =
    if text = "" || text.[String.length text - 1] <> '\n' then text ^ "\n"
    else text
  in
  text ^ section

let permissions_instructions_from_resolved context approval_context =
  let remaining_path_bytes =
    ref (max_permission_path_bytes - String.length omitted_permission_paths - 1)
  in
  let paths_omitted = ref false in
  (* Reserve up to ten bytes for each entry's label, quoting,
     and separator; omission only at whole-entry boundaries,
     later shorter entries may still fit. *)
  let bounded_paths paths =
    List.filter
      (fun path ->
        let cost = String.length path + 10 in
        if cost <= !remaining_path_bytes then (
          remaining_path_bytes := !remaining_path_bytes - cost;
          true)
        else (
          paths_omitted := true;
          false))
      paths
  in
  let initial_path_bytes = !remaining_path_bytes in
  let writable_roots = bounded_paths context.render_writable_roots in
  let writable_roots_rendered =
    writable_roots_text writable_roots approval_context.permission_messages
  in
  let path_messages = approval_context.permission_messages in
  let roots_suppressed =
    match writable_roots with
    | [] -> (
        match List.length context.render_writable_roots with
        | 1 ->
            Families.catalog_override path_messages.permission_writable_root
            = Some ""
        | count when count >= 2 ->
            Families.catalog_override path_messages.permission_writable_roots
            = Some ""
        | _ -> false)
    | _ -> Option.is_none writable_roots_rendered
  in
  if roots_suppressed then (
    (* An empty catalog override suppresses the selected
       sentence, so its paths do not consume the budget shared
       with the visible denied-read entries. *)
    remaining_path_bytes := initial_path_bytes;
    paths_omitted := false);
  let denied_read_paths = bounded_paths context.render_denied_read_paths in
  let denied_read_globs = bounded_paths context.render_denied_read_globs in
  let text = ref "" in
  let sandbox =
    sandbox_text context.render_sandbox_mode context.render_network_access
      approval_context.permission_messages
  in
  if sandbox <> "" then text := append_section !text sandbox;
  let approval =
    match
      ( context.render_sandbox_mode,
        context.render_network_access,
        context.render_approval_policy,
        approval_context.approval_messages.approval_never )
    with
    | ( Config.Sandbox_danger_full_access,
        Config.Network_enabled,
        Config.Never,
        Prompts.Bundled _ ) ->
        Prompts.approval_policy_never_full_access
    | _ ->
        approval_text context.render_approval_policy approval_context
          context.render_approved_command_prefixes
          context.render_exec_permission_approvals_enabled
          context.render_request_permissions_tool_enabled
  in
  text := append_section !text approval;
  (match writable_roots_rendered with
   | Some roots -> text := append_section !text roots
   | None -> ());
  (match denied_reads_text denied_read_paths denied_read_globs path_messages with
   | Some denied -> text := append_section !text denied
   | None -> ());
  if !paths_omitted then
    text := append_section !text (omitted_paths_text path_messages);
  let text =
    if !text = "" || !text.[String.length !text - 1] <> '\n' then !text ^ "\n"
    else !text
  in
  { permissions_text = text }

(* ---- fact preparation + with/without pair ---- *)

(* Prepared facts injected by the caller (upstream gathers
   them from PermissionProfile + FileSystemSandboxPolicy +
   exec Policy; see header). Sorting/dedup and the sandbox
   mode / network derivation are transcribed here. *)
type permissions_facts = {
  facts_full_disk_write : bool;
  facts_network_enabled : bool;
  facts_writable_roots : string list;
  facts_denied_read_paths : string list;
  facts_denied_read_globs : string list;
  facts_approved_command_prefixes : string list list;
}

let sort_dedup values =
  let sorted = List.sort String.compare values in
  let rec go = function
    | [] -> []
    | [ single ] -> [ single ]
    | a :: (b :: _ as rest) -> if a = b then go rest else a :: go rest
  in
  go sorted

let prepare_render_context facts approval_policy
    exec_permission_approvals_enabled request_permissions_tool_enabled =
  let writable_roots = List.sort String.compare facts.facts_writable_roots in
  let sandbox_mode =
    if facts.facts_full_disk_write then Config.Sandbox_danger_full_access
    else if writable_roots = [] then Config.Sandbox_read_only
    else Config.Sandbox_workspace_write
  in
  { render_sandbox_mode = sandbox_mode;
    render_network_access =
      (if facts.facts_network_enabled then Config.Network_enabled
       else Config.Network_restricted);
    render_approval_policy = approval_policy;
    render_approved_command_prefixes = facts.facts_approved_command_prefixes;
    render_writable_roots = writable_roots;
    render_denied_read_paths = facts.facts_denied_read_paths;
    render_denied_read_globs = sort_dedup facts.facts_denied_read_globs;
    render_exec_permission_approvals_enabled =
      exec_permission_approvals_enabled;
    render_request_permissions_tool_enabled =
      request_permissions_tool_enabled }

(* Render the displayed instructions and the version used to
   detect changes other than new approved prefixes. The
   without-prefixes variant exists only when prefixes exist. *)
let with_and_without_approved_prefixes facts approval_policy approval_context
    exec_permission_approvals_enabled request_permissions_tool_enabled =
  let context =
    prepare_render_context facts approval_policy
      exec_permission_approvals_enabled request_permissions_tool_enabled
  in
  let instructions =
    permissions_instructions_from_resolved context approval_context
  in
  let without_prefixes =
    if context.render_approved_command_prefixes = [] then None
    else
      Some
        (permissions_instructions_from_resolved
           { context with render_approved_command_prefixes = [] }
           approval_context)
  in
  (instructions, without_prefixes)

(* Fragment rendering: markers wrap the body without added
   separators; empty markers leave the body unchanged. *)
let permissions_render instructions =
  let open_marker, close_marker = permissions_type_markers in
  open_marker ^ instructions.permissions_text ^ close_marker
