(* OCCX-014 Responses mainline: request construction.
   Upstream: codex-api/src/common.rs (ResponsesApiRequest,
   ResponseCreateWsRequest, Reasoning, TextControls,
   create_text_param_for_request), core/src/client.rs
   build_responses_request defaults (tool_choice "auto",
   store false, stream true, include ["reasoning.encrypted_content"]),
   codex-api/src/endpoint/responses.rs (POST /responses,
   Accept: text/event-stream, session/thread headers),
   codex-api/src/requests/headers.rs, model-provider-info/src/
   lib.rs (base URLs, timeouts/retries), model-provider/src/
   bearer_auth_provider.rs + chatgpt_base_url.rs.
   Reuse: ococ lib/provider_responses.ml (2270 lines, opencode
   Responses adapter) and lib/responses_ws.ml (1147) are the
   mechanism reference; no dune dependency on the ococ main
   library in this first pass. Input items are raw JSON values
   (protocol/src/models.rs ResponseItem, tagged by "type");
   constructors for the common shapes are below. Note upstream
   has NO top-level "instructions" field in this baseline:
   base instructions travel as an input message item
   (core/src/client.rs prefix splice). *)

module J = Codex_json
module U = Codex_encoding_utilities
module M = Codex_models

(* ---------- provider endpoints / defaults ---------- *)

let openai_provider_name = "OpenAI"
let openai_provider_id = "openai"
let chatgpt_codex_base_url = "https://chatgpt.com/backend-api/codex"
let api_openai_base_url = "https://api.openai.com/v1"
let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let fedramp_chatgpt_base_url = "https://gov.chatgpt.com/backend-api/"
let chatgpt_account_id_header = "chatgpt-account-id"
let default_stream_idle_timeout_ms = 300_000
let default_stream_max_retries = 5
let default_request_max_retries = 4
let default_websocket_connect_timeout_ms = 15_000

let chat_wire_api_removed_error =
  "`wire_api = \"chat\"` is no longer supported.\n\
   How to fix: set `wire_api = \"responses\"` in your provider config.\n\
   More info: https://github.com/openai/codex/discussions/7782"

(* to_api_provider default base URL by auth mode
   (model-provider-info/src/lib.rs) *)
let default_base_url_for_auth_mode mode =
  match mode with
  | Some m when Codex_auth.uses_codex_backend m -> chatgpt_codex_base_url
  | _ -> api_openai_base_url

(* Provider::url_for_path (codex-client/src/provider.rs) *)
let url_for_path ~base_url ~query_params path =
  let base = U.trim_end_matches '/' base_url in
  let path =
    let rec strip s =
      if U.starts_with ~prefix:"/" s then
        strip (String.sub s 1 (String.length s - 1))
      else s
    in
    strip path
  in
  let url = if path = "" then base else base ^ "/" ^ path in
  match query_params with
  | [] -> url
  | params ->
      url ^ "?"
      ^ String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) params)

let responses_url ~base_url ?(query_params = []) () =
  url_for_path ~base_url ~query_params "/responses"

(* BearerAuthProvider::add_auth_headers *)
let bearer_auth_headers ~token ~account_id ~is_fedramp_account =
  let headers = [] in
  let headers =
    match token with
    | Some t -> headers @ [ ("authorization", "Bearer " ^ t) ]
    | None -> headers
  in
  let headers =
    match account_id with
    | Some id -> headers @ [ (chatgpt_account_id_header, id) ]
    | None -> headers
  in
  if is_fedramp_account then headers @ [ ("X-OpenAI-Fedramp", "true") ]
  else headers

(* build_session_headers + endpoint/responses.rs header assembly *)
let session_headers ~session_id ~thread_id =
  let headers = [] in
  let headers =
    match thread_id with
    | Some id -> headers @ [ ("x-client-request-id", id) ]
    | None -> headers
  in
  let headers =
    match session_id with
    | Some id -> headers @ [ ("session-id", id) ]
    | None -> headers
  in
  let headers =
    match thread_id with
    | Some id -> headers @ [ ("thread-id", id) ]
    | None -> headers
  in
  headers

let responses_request_headers ~session_id ~thread_id ~subagent =
  let headers = session_headers ~session_id ~thread_id in
  let headers =
    match subagent with
    | Some s -> headers @ [ ("x-openai-subagent", s) ]
    | None -> headers
  in
  headers @ [ ("accept", "text/event-stream") ]

(* subagent_header values (requests/headers.rs) *)
type subagent_source =
  | Review
  | Compact
  | Memory_consolidation
  | Collab_spawn
  | Other_subagent of string

let subagent_header_value = function
  | Review -> "review"
  | Compact -> "compact"
  | Memory_consolidation -> "memory_consolidation"
  | Collab_spawn -> "collab_spawn"
  | Other_subagent label -> label

(* ---------- request body types (common.rs) ---------- *)

type reasoning_context = Reasoning_auto | Current_turn | All_turns

let reasoning_context_to_string = function
  | Reasoning_auto -> "auto"
  | Current_turn -> "current_turn"
  | All_turns -> "all_turns"

type reasoning = {
  effort : M.reasoning_effort option;
  summary : M.reasoning_summary option;
  context : reasoning_context option;
}

(* serialize_reasoning_effort: a Custom effort that parses as u64
   is sent as a JSON number.  Round 75: Rust u64 parsing accepts
   a leading plus and leading zeros (both normalize away) and
   the full u64 range; a negative or otherwise non-u64 spelling
   stays a string (was: "-1" went out as a number, "007"/"+7"
   and above-i64 values stayed strings). *)
let reasoning_effort_json = function
  | M.Custom s -> (
      let digits =
        if s <> "" && s.[0] = '+' then String.sub s 1 (String.length s - 1)
        else s
      in
      if
        digits <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      then
        let i = ref 0 in
        while !i + 1 < String.length digits && digits.[!i] = '0' do
          incr i
        done;
        let normalized = String.sub digits !i (String.length digits - !i) in
        if
          String.length normalized > 20
          || (String.length normalized = 20
             && normalized > "18446744073709551615")
        then J.str s
        else J.Num normalized
      else J.str s)
  | e -> J.str (M.reasoning_effort_to_string e)

let reasoning_to_json r =
  let fields = [] in
  let fields =
    match r.effort with
    | Some e -> fields @ [ ("effort", reasoning_effort_json e) ]
    | None -> fields
  in
  let fields =
    match r.summary with
    | Some s ->
        fields @ [ ("summary", J.str (M.reasoning_summary_to_string s)) ]
    | None -> fields
  in
  let fields =
    match r.context with
    | Some c ->
        fields @ [ ("context", J.str (reasoning_context_to_string c)) ]
    | None -> fields
  in
  J.obj fields

type text_format = {
  format_type : string; (* always "json_schema" upstream *)
  strict : bool;
  schema : J.t;
  name : string;
}

type text_controls = {
  verbosity : M.verbosity option;
  format : text_format option;
}

let text_controls_to_json t =
  let fields = [] in
  let fields =
    match t.verbosity with
    | Some v -> fields @ [ ("verbosity", J.str (M.verbosity_to_string v)) ]
    | None -> fields
  in
  let fields =
    match t.format with
    | Some f ->
        fields
        @ [
            ( "format",
              J.obj
                [
                  ("type", J.str f.format_type);
                  ("strict", J.bool f.strict);
                  ("schema", f.schema);
                  ("name", J.str f.name);
                ] );
          ]
    | None -> fields
  in
  J.obj fields

(* create_text_param_for_request (common.rs) *)
let create_text_param_for_request ~verbosity ~output_schema
    ~output_schema_strict =
  if verbosity = None && output_schema = None then None
  else
    Some
      {
        verbosity;
        format =
          Option.map
            (fun schema ->
              {
                format_type = "json_schema";
                strict = output_schema_strict;
                schema;
                name = "codex_output_schema";
              })
            output_schema;
      }

type prompt_cache_ttl = Thirty_minutes | Twelve_hours

let prompt_cache_ttl_to_string = function
  | Thirty_minutes -> "30m"
  | Twelve_hours -> "12h"

(* RequestCountry (protocol/src/request_country.rs): omitted
   leaves provenance to the server, unknown (XX) serializes as
   null and forbids server fallback, known is the uppercase
   two-letter code or the Cloudflare Tor marker T1. *)
type request_country = Country_omitted | Country_unknown | Country_known of string

let request_country_of_iso_code code =
  let code = U.trim code in
  if String.lowercase_ascii code = "t1" then Ok (Country_known "T1")
  else if
    String.length code <> 2
    || not
         (String.for_all
            (fun c -> (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
            code)
  then Error "request country must be two ASCII letters or T1"
  else
    let code = String.uppercase_ascii code in
    if code = "XX" then Ok Country_unknown else Ok (Country_known code)

type access_programs = { cyber : string }

let access_programs_of_cyber = function
  | `Standard -> { cyber = "standard" }
  | `Daybreak_blue -> { cyber = "daybreak_blue" }
  | `Daybreak_red -> { cyber = "daybreak_red" }

(* ResponsesApiRequest (common.rs), fields in declaration order:
   routing fields first. [input] and [tools] are raw JSON
   (Vec<ResponseItem> / ResponsesApiTools raw value). *)
type request = {
  model : string;
  stream : bool;
  service_tier : string option;
  input : J.t list;
  tools : J.t option;
  tool_choice : string;
  parallel_tool_calls : bool;
  reasoning : reasoning option;
  store : bool;
  stream_options_reasoning_summary_delivery : string option;
  include_ : string list;
  prompt_cache_key : string option;
  prompt_cache_ttl : prompt_cache_ttl option;
  text : text_controls option;
  client_metadata : (string * string) list option;
  access_programs : access_programs option;
  request_country : request_country;
}

let request_to_json r =
  let fields = [ ("model", J.str r.model); ("stream", J.bool r.stream) ] in
  let fields =
    match r.service_tier with
    | Some t -> fields @ [ ("service_tier", J.str t) ]
    | None -> fields
  in
  let fields = fields @ [ ("input", J.arr r.input) ] in
  let fields =
    match r.tools with
    | Some t -> fields @ [ ("tools", t) ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        ("tool_choice", J.str r.tool_choice);
        ("parallel_tool_calls", J.bool r.parallel_tool_calls);
        ( "reasoning",
          match r.reasoning with
          | Some reasoning -> reasoning_to_json reasoning
          | None -> J.null );
        ("store", J.bool r.store);
      ]
  in
  let fields =
    match r.stream_options_reasoning_summary_delivery with
    | Some d ->
        fields
        @ [
            ( "stream_options",
              J.obj [ ("reasoning_summary_delivery", J.str d) ] );
          ]
    | None -> fields
  in
  let fields =
    fields @ [ ("include", J.arr (List.map J.str r.include_)) ]
  in
  let fields =
    match r.prompt_cache_key with
    | Some k -> fields @ [ ("prompt_cache_key", J.str k) ]
    | None -> fields
  in
  let fields =
    match r.prompt_cache_ttl with
    | Some ttl ->
        fields
        @ [
            ( "prompt_cache_options",
              J.obj [ ("ttl", J.str (prompt_cache_ttl_to_string ttl)) ] );
          ]
    | None -> fields
  in
  let fields =
    match r.text with
    | Some t -> fields @ [ ("text", text_controls_to_json t) ]
    | None -> fields
  in
  let fields =
    match r.client_metadata with
    | Some md ->
        fields
        @ [ ("client_metadata", J.obj (List.map (fun (k, v) -> (k, J.str v)) md)) ]
    | None -> fields
  in
  let fields =
    match r.access_programs with
    | Some ap ->
        fields
        @ [ ("access_programs", J.obj [ ("cyber", J.str ap.cyber) ]) ]
    | None -> fields
  in
  let fields =
    match r.request_country with
    | Country_omitted -> fields
    | Country_unknown -> fields @ [ ("request_country", J.null) ]
    | Country_known code -> fields @ [ ("request_country", J.str code) ]
  in
  J.obj fields

(* Defaults from core/src/client.rs build_responses_request.
   Reasoning carries summary=auto (ReasoningSummaryConfig
   default Auto, gated upstream by provider/model capability;
   the fallback model metadata advertises the parameter, so
   exec sends {"summary":"auto"} even for unknown models).
   Effort stays absent until the caller resolves the model's
   default reasoning level. *)
let default_request ~model ~input =
  {
    model;
    stream = true;
    service_tier = None;
    input;
    tools = None;
    tool_choice = "auto";
    parallel_tool_calls = true;
    reasoning =
      Some
        { effort = None; summary = Some M.Summary_auto; context = None };
    store = false;
    stream_options_reasoning_summary_delivery = None;
    include_ = [ "reasoning.encrypted_content" ];
    prompt_cache_key = None;
    prompt_cache_ttl = None;
    text = None;
    client_metadata = None;
    access_programs = None;
    request_country = Country_omitted;
  }

(* ResponseCreateWsRequest: same body plus type/response.create
   envelope and previous_response_id/generate options
   (common.rs ResponsesWsRequest). *)
let ws_request_to_json ?previous_response_id ?generate r =
  match request_to_json r with
  | J.Obj fields ->
      let insert_after key new_fields fields =
        let rec go = function
          | [] -> new_fields
          | (k, v) :: rest when k = key -> (k, v) :: (new_fields @ rest)
          | kv :: rest -> kv :: go rest
        in
        go fields
      in
      let fields =
        match previous_response_id with
        | Some id ->
            insert_after "service_tier"
              [ ("previous_response_id", J.str id) ]
              (if List.mem_assoc "service_tier" fields then fields
               else insert_after "stream" [] fields)
        | None -> fields
      in
      let fields =
        match generate with
        | Some g ->
            (* ResponseCreateWsRequest field order: generate
               sits after text, before client_metadata. *)
            if List.mem_assoc "text" fields then
              insert_after "text" [ ("generate", J.bool g) ] fields
            else
              let rec before = function
                | [] -> [ ("generate", J.bool g) ]
                | ((k, _) as kv) :: rest
                  when k = "client_metadata" || k = "access_programs"
                       || k = "request_country" ->
                    ("generate", J.bool g) :: kv :: rest
                | kv :: rest -> kv :: before rest
              in
              before fields
        | None -> fields
      in
      J.obj (("type", J.str "response.create") :: fields)
  | other -> other

(* ---------- input item constructors ----------
   protocol/src/models.rs ResponseItem, serde tag "type",
   rename_all snake_case. Only the shapes the provider line
   constructs itself; everything else passes through as raw JSON. *)

let message_item ~role ~content =
  J.obj
    [
      ("type", J.str "message");
      ("role", J.str role);
      ("content", J.arr content);
    ]

let input_text_part text =
  J.obj [ ("type", J.str "input_text"); ("text", J.str text) ]

let output_text_part text =
  J.obj [ ("type", J.str "output_text"); ("text", J.str text) ]

let user_message text = message_item ~role:"user" ~content:[ input_text_part text ]

let developer_message text =
  message_item ~role:"developer" ~content:[ input_text_part text ]

(* Base instructions travel as a developer message item in this
   baseline (no top-level instructions field). *)
let base_instructions_item text = developer_message text

let function_call_output_item ~call_id ~output =
  J.obj
    [
      ("type", J.str "function_call_output");
      ("call_id", J.str call_id);
      ("output", J.str output);
    ]

let custom_tool_call_output_item ~call_id ~output =
  J.obj
    [
      ("type", J.str "custom_tool_call_output");
      ("call_id", J.str call_id);
      ("output", J.str output);
    ]

(* Tool declaration shapes (function / freeform custom / hosted
   web_search) as serialized for the tools array. *)
let function_tool ~name ~description ~parameters ~strict =
  J.obj
    [
      ("type", J.str "function");
      ("name", J.str name);
      ("description", J.str description);
      ("strict", J.bool strict);
      ("parameters", parameters);
    ]

let custom_tool ~name ~description ~format =
  J.obj
    [
      ("type", J.str "custom");
      ("name", J.str name);
      ("description", J.str description);
      ("format", format);
    ]

let web_search_tool ~external_web_access =
  J.obj
    [
      ("type", J.str "web_search");
      ("external_web_access", J.bool external_web_access);
    ]

(* ---------- exec request assembly (core/src/client.rs +
   responses_metadata.rs, HTTP compatibility surface) ---------- *)

(* build_responses_headers: x-codex-exclude always, beta
   features when non-empty and header-valid, turn state when
   captured. *)
let build_responses_headers ~beta_features ~turn_state =
  let headers = [ ("x-codex-exclude", "tools,usage.attribution") ] in
  let headers =
    match beta_features with
    | Some value when value <> "" && Codex_auth.header_value_valid value ->
        headers @ [ ("x-codex-beta-features", value) ]
    | _ -> headers
  in
  match turn_state with
  | Some state when Codex_auth.header_value_valid state ->
      headers @ [ ("x-codex-turn-state", state) ]
  | _ -> headers

(* Default beta-features value for the exec surface at this
   baseline (remote_compaction_v2 enabled by default). *)
let default_beta_features = "remote_compaction_v2"

(* Optional CodexTurnMetadataPayload fields beyond identity
   (responses_metadata.rs), in payload declaration order.
   [extra] is the flattened BTreeMap (responses_api_metadata /
   app-server metadata after reserved-key filtering), emitted
   sorted by key after every named field. *)
type turn_metadata_fields = {
  guardian_recorded_items : bool;
  history_initialization : string;
  forked_from_thread_id : string option;
  forked_from_ordinal_exclusive : int64 option;
  parent_thread_id : string option;
  parent_turn_id : string option;
  sampling_request_id : string option;
  predecessor_response_ids : string list option;
  subagent_kind : string option;
  thread_source : string option;
  turn_trigger : string option;
  sandbox : string option;
  sandbox_mode : string option;
  auto_review_enabled : bool option;
  node_repl_auto_review_required : bool option;
  node_repl_disabled : bool option;
  workspaces : J.t option;
  tool_namespaces_info : J.t option;
  turn_started_at_unix_ms : int64 option;
  history_ingest_requested : bool option;
  analytics_enabled : bool option;
  compaction : J.t option;
  extra : (string * string) list;
}

let default_turn_metadata_fields =
  {
    guardian_recorded_items = false;
    history_initialization = "new";
    forked_from_thread_id = None;
    forked_from_ordinal_exclusive = None;
    parent_thread_id = None;
    parent_turn_id = None;
    sampling_request_id = None;
    predecessor_response_ids = None;
    subagent_kind = None;
    thread_source = None;
    turn_trigger = None;
    sandbox = None;
    sandbox_mode = None;
    auto_review_enabled = None;
    node_repl_auto_review_required = None;
    node_repl_disabled = None;
    workspaces = None;
    tool_namespaces_info = None;
    turn_started_at_unix_ms = None;
    history_ingest_requested = None;
    analytics_enabled = None;
    compaction = None;
    extra = [];
  }

type exec_request_identity = {
  installation_id : string;
  session_id : string;
  thread_id : string;
  turn_id : string;
  window_number : int;
  context_window_id : string;
  agent_name : string;
  metadata : turn_metadata_fields;
}

(* TurnMetadataState::new defaults (turn_metadata.rs): agent
   name falls back to AgentPath::root ("/root") when the
   session source carries no agent path, the context window
   id is its own id (never the thread id), and the turn start
   stamp is taken at turn creation. Execution-metadata
   booleans default false (auto-review routing off, model
   node-repl flags off) and analytics defaults on; callers
   with real settings overwrite [metadata] afterwards. *)
let exec_identity ~installation_id ~session_id ~thread_id ~turn_id
    ~window_number ~context_window_id ~agent_name =
  {
    installation_id;
    session_id;
    thread_id;
    turn_id;
    window_number;
    context_window_id =
      (if context_window_id = "" || context_window_id = thread_id then
         U.uuid_v7 ()
       else context_window_id);
    agent_name = (if agent_name = "" then "/root" else agent_name);
    metadata =
      {
        default_turn_metadata_fields with
        (* exec surface constants: thread_source defaults to
           ThreadSource::User (exec/src/lib.rs unwrap_or) and
           every exec turn carries turn_trigger "exec"
           (exec/src/lib.rs turn start). Callers with an
           explicit --thread-source overwrite [metadata]. *)
        thread_source = Some "user";
        turn_trigger = Some "exec";
        (* SandboxMode::default is ReadOnly (protocol
           config_types.rs) and the Linux platform sandbox is
           seccomp, so the exec identity carries the default
           tags (sandbox_tags of the read-only profile) the
           same way it carries thread_source/turn_trigger.
           A configured/trusted-project/CLI mode is not the
           default: root overwrites both labels with
           with_sandbox_mode / with_sandbox_tags from the
           resolved permission profile. *)
        sandbox = Some "seccomp";
        sandbox_mode = Some "read-only";
        auto_review_enabled = Some false;
        node_repl_auto_review_required = Some false;
        node_repl_disabled = Some false;
        turn_started_at_unix_ms =
          Some
            (Int64.of_float (Unix.gettimeofday () *. 1000.0));
        analytics_enabled = Some true;
      };
  }

(* SandboxTags (core/src/sandbox_tags.rs): the sandbox /
   sandbox_mode turn-metadata labels derived from the turn's
   permission profile. Labels are diagnostic only. The root
   integrator supplies the profile facts from config; the
   mapping itself is provider-owned so every surface stamps
   identical values. Linux platform sandbox is seccomp
   (get_platform_sandbox); a Windows selection overrides in
   upstream match order. *)
type sandbox_profile =
  | Sandbox_disabled
  | Sandbox_external
  | Sandbox_managed of {
      network_enabled : bool;
      fs_kind : [ `Restricted | `Unrestricted | `External_sandbox ];
      full_disk_write : bool;
      has_writable_roots : bool;
    }

type windows_sandbox_selection =
  [ `Mxc | `Elevated | `Restricted_token | `Disabled ]

let sandbox_tags ~profile
    ?(windows_selection : windows_sandbox_selection = `Disabled)
    ?(enforce_managed_network = false) () =
  let policy =
    match profile with
    | Sandbox_disabled -> "danger-full-access"
    | Sandbox_external -> "external-sandbox"
    | Sandbox_managed { full_disk_write; has_writable_roots; _ } ->
        if full_disk_write then "danger-full-access"
        else if not has_writable_roots then "read-only"
        else "workspace-write"
  in
  let sandbox =
    match profile with
    | Sandbox_disabled -> "none"
    | Sandbox_external -> "external"
    | Sandbox_managed { network_enabled; fs_kind; full_disk_write; _ } ->
        (* should_require_platform_sandbox (sandboxing
           policy_transforms.rs) *)
        let requires =
          if enforce_managed_network then true
          else if not network_enabled then fs_kind <> `External_sandbox
          else
            match fs_kind with
            | `Restricted -> not full_disk_write
            | `Unrestricted | `External_sandbox -> false
        in
        if not requires then "none"
        else
          match windows_selection with
          | `Mxc -> "windows_mxc"
          | `Elevated -> "windows_elevated"
          | `Restricted_token -> "windows_sandbox"
          | `Disabled -> "seccomp"
  in
  (sandbox, policy)

let with_sandbox_tags identity ~profile ?windows_selection
    ?enforce_managed_network () =
  let sandbox, sandbox_mode =
    sandbox_tags ~profile ?windows_selection ?enforce_managed_network ()
  in
  {
    identity with
    metadata =
      {
        identity.metadata with
        sandbox = Some sandbox;
        sandbox_mode = Some sandbox_mode;
      };
  }

(* One-call supply for the root integrator, which holds the
   config sandbox_mode string (config.toml sandbox_mode /
   --sandbox) rather than a permission profile: map the mode
   spelling to the profile facts sandbox_tags consumes.
   Defaults follow upstream config defaults: network access
   off unless sandbox_workspace_write.network_access is set,
   workspace-write carries configured writable roots (the
   caller passes [has_writable_roots] computed with cwd when
   it knows better, cf. has_configured_writable_roots_with_cwd).
   An unrecognized mode stamps nothing (None) rather than
   guessing labels. Read-only is the exec default when no
   mode is configured, so root passes "read-only" there. *)
let sandbox_profile_of_mode ~mode ?(network_enabled = false)
    ?(has_writable_roots = true) () =
  match mode with
  | "read-only" ->
      Some
        (Sandbox_managed
           {
             network_enabled;
             fs_kind = `Restricted;
             full_disk_write = false;
             has_writable_roots = false;
           })
  | "workspace-write" ->
      Some
        (Sandbox_managed
           {
             network_enabled;
             fs_kind = `Restricted;
             full_disk_write = false;
             has_writable_roots;
           })
  | "danger-full-access" -> Some Sandbox_disabled
  | "external-sandbox" -> Some Sandbox_external
  | _ -> None

let with_sandbox_mode identity ~mode ?network_enabled
    ?has_writable_roots ?windows_selection ?enforce_managed_network
    () =
  match
    sandbox_profile_of_mode ~mode ?network_enabled ?has_writable_roots
      ()
  with
  | None -> None
  | Some profile ->
      Some
        (with_sandbox_tags identity ~profile ?windows_selection
           ?enforce_managed_network ())

let window_id_of identity =
  Printf.sprintf "%s:%d" identity.thread_id identity.window_number

(* CodexTurnMetadataPayload (turn request kind): the JSON that
   travels both as the x-codex-turn-metadata header and inside
   client_metadata. *)
(* CodexTurnMetadataPayload in declaration order
   (responses_metadata.rs): guardian flag first, identity,
   fork/parent/root, internal sampling lineage, subagent/
   thread/trigger/sandbox, execution booleans, workspaces,
   tool namespaces, turn stamp, history/analytics, compaction,
   then flattened extra sorted by key. The header form drops
   tool_namespaces_info (bounded compatibility headers); the
   client_metadata form keeps it. Both are ASCII JSON bounded
   at 8096 bytes (bounded_turn_metadata_json): over budget,
   predecessor_response_ids drops first, then
   sampling_request_id, then workspace remote URLs are fitted
   whole (never shortened) into the remaining budget; if even
   the remote-stripped payload is over budget the full payload
   is sent as upstream does. *)
let max_turn_metadata_bytes = 8096

let turn_metadata_payload identity ~include_tool_namespaces =
  let m = identity.metadata in
  let opt_str name = function
    | Some value -> [ (name, J.str value) ]
    | None -> []
  in
  let opt_bool name = function
    | Some value -> [ (name, J.bool value) ]
    | None -> []
  in
  let opt_i64 name = function
    | Some value -> [ (name, J.int64 value) ]
    | None -> []
  in
  let opt_json name = function
    | Some value -> [ (name, value) ]
    | None -> []
  in
  J.obj
    ((if m.guardian_recorded_items then
        [ ("guardian_recorded_items", J.bool true) ]
      else [])
    @ [
        ("installation_id", J.str identity.installation_id);
        ("session_id", J.str identity.session_id);
        ("thread_id", J.str identity.thread_id);
        ("agent_name", J.str identity.agent_name);
        ("turn_id", J.str identity.turn_id);
        ("window_id", J.str (window_id_of identity));
        ("window_number", J.int identity.window_number);
        ("context_window_id", J.str identity.context_window_id);
        ("request_kind", J.str "turn");
        ("history_initialization", J.str m.history_initialization);
      ]
    @ opt_str "forked_from_thread_id" m.forked_from_thread_id
    @ opt_i64 "forked_from_ordinal_exclusive"
        m.forked_from_ordinal_exclusive
    @ opt_str "parent_thread_id" m.parent_thread_id
    @ opt_str "parent_turn_id" m.parent_turn_id
    @ [ ("root_turn_id", J.str identity.turn_id) ]
    @ opt_str "sampling_request_id" m.sampling_request_id
    @ (match m.predecessor_response_ids with
       | Some ids ->
           [ ("predecessor_response_ids", J.arr (List.map J.str ids)) ]
       | None -> [])
    @ opt_str "subagent_kind" m.subagent_kind
    @ opt_str "thread_source" m.thread_source
    @ opt_str "turn_trigger" m.turn_trigger
    @ opt_str "sandbox" m.sandbox
    @ opt_str "sandbox_mode" m.sandbox_mode
    @ opt_bool "auto_review_enabled" m.auto_review_enabled
    @ opt_bool "node_repl_auto_review_required"
        m.node_repl_auto_review_required
    @ opt_bool "node_repl_disabled" m.node_repl_disabled
    @ opt_json "workspaces" m.workspaces
    @ (if include_tool_namespaces then
         opt_json "tool_namespaces_info" m.tool_namespaces_info
       else [])
    @ opt_i64 "turn_started_at_unix_ms" m.turn_started_at_unix_ms
    @ opt_bool "history_ingest_requested" m.history_ingest_requested
    @ opt_bool "analytics_enabled" m.analytics_enabled
    @ opt_json "compaction" m.compaction
    @ List.map
        (fun (k, v) -> (k, J.str v))
        (List.sort (fun (a, _) (b, _) -> String.compare a b) m.extra))

let rec bounded_turn_metadata_json identity ~include_tool_namespaces =
  let full =
    J.to_ascii_string
      (turn_metadata_payload identity ~include_tool_namespaces)
  in
  if String.length full <= max_turn_metadata_bytes then full
  else
    let m = identity.metadata in
    if m.predecessor_response_ids <> None then
      bounded_turn_metadata_json
        { identity with
          metadata = { m with predecessor_response_ids = None } }
        ~include_tool_namespaces
    else if m.sampling_request_id <> None then
      bounded_turn_metadata_json
        { identity with metadata = { m with sampling_request_id = None } }
        ~include_tool_namespaces
    else
      match m.workspaces with
      | Some (J.Obj workspaces) ->
          (* bounded_turn_metadata_json workspace fitting
             (responses_metadata.rs): reserve all non-remote
             metadata, then greedily re-add whole remote URLs
             (origin first, then shortest entry, path, name)
             that fit the remaining budget. *)
          let ascii_len j = String.length (J.to_ascii_string j) in
          let candidates = ref [] in
          let stripped =
            List.map
              (fun (path, workspace) ->
                match workspace with
                | J.Obj fields -> (
                    match
                      List.assoc_opt "associated_remote_urls" fields
                    with
                    | Some (J.Obj ((_ :: _) as remotes)) ->
                        let without =
                          J.Obj
                            (List.filter
                               (fun (k, _) ->
                                 k <> "associated_remote_urls")
                               fields)
                        in
                        let with_empty =
                          J.Obj
                            (List.map
                               (fun (k, v) ->
                                 if k = "associated_remote_urls" then
                                   (k, J.Obj [])
                                 else (k, v))
                               fields)
                        in
                        let first_map_overhead =
                          ascii_len with_empty - ascii_len without
                        in
                        List.iter
                          (fun (name, url) ->
                            match url with
                            | J.Str url ->
                                let entry_len =
                                  ascii_len
                                    (J.Arr [ J.Str name; J.Str url ])
                                  - 2
                                in
                                candidates :=
                                  ( path,
                                    name,
                                    url,
                                    entry_len,
                                    first_map_overhead )
                                  :: !candidates
                            | _ -> ())
                          remotes;
                        (path, without)
                    | _ -> (path, workspace))
                | _ -> (path, workspace))
              workspaces
          in
          let with_workspaces ws =
            J.to_ascii_string
              (turn_metadata_payload
                 { identity with
                   metadata = { m with workspaces = Some (J.Obj ws) } }
                 ~include_tool_namespaces)
          in
          let projected = ref (String.length (with_workspaces stripped)) in
          if !projected > max_turn_metadata_bytes || !candidates = []
          then full
          else begin
            let candidates =
              List.sort
                (fun (p1, n1, _, e1, _) (p2, n2, _, e2, _) ->
                  let c =
                    compare (n1 <> "origin") (n2 <> "origin")
                  in
                  if c <> 0 then c
                  else
                    let c = compare e1 e2 in
                    if c <> 0 then c
                    else
                      let c = String.compare p1 p2 in
                      if c <> 0 then c else String.compare n1 n2)
                !candidates
            in
            let fitted = ref stripped in
            List.iter
              (fun (path, name, url, entry_len, first_map_overhead) ->
                let workspace =
                  List.assoc_opt path !fitted
                in
                let has_map =
                  match workspace with
                  | Some (J.Obj fields) ->
                      List.mem_assoc "associated_remote_urls" fields
                  | _ -> false
                in
                let overhead =
                  if has_map then 1 else first_map_overhead
                in
                if
                  entry_len + overhead
                  <= max_turn_metadata_bytes - !projected
                then begin
                  projected := !projected + entry_len + overhead;
                  fitted :=
                    List.map
                      (fun (p, ws) ->
                        if p <> path then (p, ws)
                        else
                          match ws with
                          | J.Obj fields ->
                              let remotes =
                                match
                                  List.assoc_opt
                                    "associated_remote_urls" fields
                                with
                                | Some (J.Obj existing) -> existing
                                | _ -> []
                              in
                              let remotes =
                                List.sort
                                  (fun (a, _) (b, _) ->
                                    String.compare a b)
                                  ((name, J.Str url) :: remotes)
                              in
                              let fields =
                                if has_map then
                                  List.map
                                    (fun (k, v) ->
                                      if
                                        k = "associated_remote_urls"
                                      then (k, J.Obj remotes)
                                      else (k, v))
                                    fields
                                else
                                  (* associated_remote_urls is
                                     the first declared field *)
                                  ( "associated_remote_urls",
                                    J.Obj remotes )
                                  :: fields
                              in
                              (p, J.Obj fields)
                          | _ -> (p, ws))
                      !fitted
                end)
              candidates;
            with_workspaces !fitted
          end
      | _ -> full

let turn_metadata_json identity =
  bounded_turn_metadata_json identity ~include_tool_namespaces:true

let turn_metadata_header_json identity =
  bounded_turn_metadata_json identity ~include_tool_namespaces:false

(* responses_metadata.client_metadata (include_internal=false
   surface): installation/originator/session/thread/window,
   turn + root turn, and the turn-metadata JSON. *)
let exec_client_metadata identity ~originator =
  [
    ("x-codex-installation-id", identity.installation_id);
    ("originator", originator);
    ("session_id", identity.session_id);
    ("thread_id", identity.thread_id);
    ("x-codex-window-id", window_id_of identity);
    ("turn_id", identity.turn_id);
    ("root_turn_id", identity.turn_id);
    ("x-codex-turn-metadata", turn_metadata_json identity);
  ]

(* compatibility_headers + session headers + default-client
   headers, in wire order: beta/window/turn-metadata first,
   then session/thread/client-request, accept/content-type are
   added by the transport, originator/user-agent last (the
   default client's headers merge under request headers). *)
let exec_request_headers identity ~beta_features =
  build_responses_headers ~beta_features:(Some beta_features)
    ~turn_state:None
  @ [
      ("x-codex-window-id", window_id_of identity);
      ("x-codex-turn-metadata", turn_metadata_header_json identity);
    ]
  @ session_headers ~session_id:(Some identity.session_id)
      ~thread_id:(Some identity.thread_id)
  @ Codex_auth.default_headers ()

(* strip_personality_section (models-manager model_info.rs):
   remove the "# Personality" H1 section up to the next H1
   heading (or end). Copy-style reuse of the gateway
   discovery transcription of the same upstream function;
   overlap registered, nothing replaced there. *)
let strip_personality_section instructions =
  let lines =
    let rec split acc start i =
      if i >= String.length instructions then
        if start < String.length instructions then
          List.rev
            ((start, String.sub instructions start (i - start))
            :: acc)
        else List.rev acc
      else if instructions.[i] = '\n' then
        split
          ((start, String.sub instructions start (i + 1 - start))
          :: acc)
          (i + 1) (i + 1)
      else split acc start (i + 1)
    in
    split [] 0 0
  in
  let strip_eol line =
    let line =
      if U.ends_with ~suffix:"\n" line then
        String.sub line 0 (String.length line - 1)
      else line
    in
    if U.ends_with ~suffix:"\r" line then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let is_h1 line =
    U.starts_with ~prefix:"#" line
    &&
    let rest = String.sub line 1 (String.length line - 1) in
    rest = ""
    || U.starts_with ~prefix:" " rest
    || U.starts_with ~prefix:"\t" rest
  in
  let rec find_start = function
    | [] -> None
    | (offset, line) :: rest ->
        if strip_eol line = "# Personality" then Some (offset, rest)
        else find_start rest
  in
  match find_start lines with
  | None -> instructions
  | Some (section_start, rest) ->
      let section_end =
        match
          List.find_opt (fun (_, line) -> is_h1 (strip_eol line)) rest
        with
        | Some (offset, _) -> offset
        | None -> String.length instructions
      in
      String.sub instructions 0 section_start
      ^ String.sub instructions section_end
          (String.length instructions - section_end)

(* model_instructions_file resolution (config mod.rs
   try_read_non_empty_file): relative paths resolve against
   cwd, contents are trimmed, a missing or empty file is a
   hard config error with upstream wording. The error arm
   is root supply (print + exit nonzero before any request);
   the happy path feeds base_instructions_for_slug. *)
let model_instructions_file_result () =
  match Codex_user_config_defaults.model_instructions_file () with
  | None -> Ok None
  | Some raw ->
      let expanded =
        if raw = "~" || U.starts_with ~prefix:"~/" raw then
          match Sys.getenv_opt "HOME" with
          | Some home when home <> "" ->
              home ^ String.sub raw 1 (String.length raw - 1)
          | _ -> raw
        else raw
      in
      let path =
        if Filename.is_relative expanded then
          Filename.concat (try Sys.getcwd () with _ -> ".") expanded
        else expanded
      in
      (match
         (try
            let ic = open_in_bin path in
            let contents =
              really_input_string ic (in_channel_length ic)
            in
            close_in ic;
            Ok contents
          with
          | Unix.Unix_error (error, _, _) -> Error error
          | Sys_error _ -> Error Unix.ENOENT)
       with
       | Error error ->
           let errno =
             match error with
             | Unix.ENOENT -> 2
             | Unix.EACCES -> 13
             | Unix.EISDIR -> 21
             | Unix.ENOTDIR -> 20
             | _ -> 1
           in
           Error
             (Printf.sprintf
                "failed to read model instructions file %s: %s \
                 (os error %d)"
                path (Unix.error_message error) errno)
       | Ok contents ->
           let trimmed = String.trim contents in
           if trimmed = "" then
             Error
               (Printf.sprintf
                  "model instructions file is empty: %s" path)
           else Ok (Some trimmed))

(* Base instructions for a model slug at the provider
   boundary (config mod.rs precedence, then models-manager
   with_config_overrides): model_instructions_file contents
   first, then the config instructions override, then the
   bundled catalog template when the slug is known -- with
   the personality section stripped when personality is
   none and no override is set -- else the bundled fallback
   template (models-manager/prompt.md, model_info_from_slug;
   the fallback keeps its personality section, pass 16
   oracle capture). Inherited instructions / remote catalog
   template remain root supply through
   assemble_exec_request_supplied. *)
let base_instructions_for_slug model =
  match model_instructions_file_result () with
  | Ok (Some text) -> text
  | _ -> (
      match Codex_user_config_defaults.instructions () with
      | Some text when text <> "" -> text
      | _ -> (
          match M.bundled_models () with
          | Ok models -> (
              match M.find_model models model with
              | Some info -> (
                  match M.instructions_template info with
                  | Some template ->
                      if
                        Codex_user_config_defaults.personality ()
                        = Some "none"
                      then strip_personality_section template
                      else template
                  | None ->
                      Codex_base_instructions_data.base_instructions)
              | None ->
                  Codex_base_instructions_data.base_instructions)
          | Error _ ->
              Codex_base_instructions_data.base_instructions))

let input_has_developer_message input =
  List.exists
    (fun item ->
      J.get_string "type" item = Some "message"
      && J.get_string "role" item = Some "developer")
    input

(* Default developer/user prefix supply for the exec surface,
   transcribed from prompts/templates/permissions (sandbox_mode
   + approval_policy/never) and core environment_context
   rendering. The mode comes from the identity sandbox tags,
   so a root with_sandbox_mode override flows into both the
   permissions developer item and the environment user item;
   approval defaults on-request (untrusted projects
   unless-trusted, bridged by root), network restricted
   except danger-full-access, workspace root = cwd. The skills
   catalog part comes from host discovery
   (codex_skills_catalog); configured writable roots / network
   access / approval policy, plugin/cloud skills, and
   multi-environment rendering remain root supply
   through assemble_exec_request_supplied (protocol track
   carries the full composition; overlap registered). *)
let xml_escape_text s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* Approval-policy templates verbatim from
   prompts/templates/permissions/approval_policy (trimmed of
   the trailing newline; section joining re-adds it, so the
   rendered bytes match PermissionsInstructions::from_resolved
   + append_section). *)
let approval_on_request_text =
  "# Escalation Requests\n\n\
   Commands are run outside the sandbox if they are approved by the user, or match an existing rule that allows it to run unrestricted. The command string is split into independent command segments at shell control operators, including but not limited to:\n\n\
   - Pipes: |\n\
   - Logical operators: &&, ||\n\
   - Command separators: ;\n\
   - Subshell boundaries: (...), $(...)\n\n\
   Each resulting segment is evaluated independently for sandbox restrictions and approval requirements.\n\n\
   Example:\n\n\
   git pull | tee output.txt\n\n\
   This is treated as two command segments:\n\n\
   [\"git\", \"pull\"]\n\n\
   [\"tee\", \"output.txt\"]\n\n\
   Commands that use more advanced shell features like redirection (>, >>, <), substitutions ($(...), ...), environment variables (FOO=bar), or wildcard patterns (*, ?) will not be evaluated against rules, to limit the scope of what an approved rule allows.\n\n\
   ## How to request escalation\n\n\
   IMPORTANT: To request approval to execute a command that will require escalated privileges:\n\n\
   - Provide the `sandbox_permissions` parameter with the value `\"require_escalated\"`\n\
   - Include a short question asking the user if they want to allow the action in `justification` parameter. e.g. \"Do you want to download and install dependencies for this project?\"\n\
   - Optionally suggest a `prefix_rule` - this will be shown to the user with an option to persist the rule approval for future sessions.\n\n\
   If you run a command that is important to solving the user's query, but it fails because of sandboxing or with a likely sandbox-related network error (for example DNS/host resolution, registry/index access, or dependency download failure), rerun the command with \"require_escalated\". ALWAYS proceed to use the `justification` parameter - do not message the user before requesting approval for the command.\n\n\
   ## When to request escalation\n\n\
   While commands are running inside the sandbox, here are some scenarios that will require escalation outside the sandbox:\n\n\
   - You need to run a command that writes to a directory that requires it (e.g. running tests that write to /var)\n\
   - You need to run a GUI app (e.g., open/xdg-open/osascript) to open browsers or files.\n\
   - If you run a command that is important to solving the user's query, but it fails because of sandboxing or with a likely sandbox-related network error (for example DNS/host resolution, registry/index access, or dependency download failure), rerun the command with `require_escalated`. ALWAYS proceed to use the `sandbox_permissions` and `justification` parameters. do not message the user before requesting approval for the command.\n\
   - You are about to take a potentially destructive action such as an `rm` or `git reset` that the user did not explicitly ask for.\n\
   - Be judicious with escalating, but if completing the user's request requires it, you should do so - don't try and circumvent approvals by using other tools.\n\n\
   ## prefix_rule guidance\n\n\
   When choosing a `prefix_rule`, request one that will allow you to fulfill similar requests from the user in the future without re-requesting escalation. It should be categorical and reasonably scoped to similar capabilities. You should rarely pass the entire command into `prefix_rule`.\n\n\
   ### Banned prefix_rules \n\
   Avoid requesting overly broad prefixes that the user would be ill-advised to approve. For example, do not request [\"python3\"], [\"python\", \"-\"], or other similar prefixes that would allow arbitrary scripting.\n\
   NEVER provide a prefix_rule argument for destructive commands like rm.\n\
   NEVER provide a prefix_rule if your command uses a heredoc or herestring. \n\n\
   ### Examples\n\
   Good examples of prefixes:\n\
   - [\"npm\", \"run\", \"dev\"]\n\
   - [\"gh\", \"pr\", \"check\"]\n\
   - [\"cargo\", \"test\"]"

let approval_permission_request_rule_text =
  "# Permission Requests\n\n\
   Commands may require user approval before execution. Prefer requesting sandboxed additional permissions instead of asking to run fully outside the sandbox.\n\n\
   ## Preferred request mode\n\n\
   When you need extra sandboxed permissions for one command, use:\n\n\
   - `sandbox_permissions: \"with_additional_permissions\"`\n\
   - `additional_permissions` with one or more of:\n\
   \  - `network.enabled`: set to `true` to enable network access\n\
   \  - `file_system.read`: list of paths that need read access\n\
   \  - `file_system.write`: list of paths that need write access\n\n\
   When using the `request_permissions` tool directly, only request `network` and `file_system` permissions.\n\n\
   This keeps execution inside the current sandbox policy, while adding only the requested permissions for that command, unless an exec-policy allow rule applies and authorizes running the command outside the sandbox.\n\n\
   If the command already matches an exec-policy allow rule, the command can be auto-approved without an extra prompt. In that case, exec-policy allow behavior (including any sandbox bypass) takes precedence.\n\n\
   ## Escalation Requests\n\n\
   Use full escalation only when sandboxed additional permissions cannot satisfy the task.\n\n\
   - `sandbox_permissions: \"require_escalated\"`\n\
   - Include `justification` as a short question asking for approval.\n\
   - Optionally include `prefix_rule` to suggest a reusable allow rule.\n\n\
   ## Command segmentation reminder\n\n\
   The command string is split into independent command segments at shell control operators, including pipes (`|`), logical operators (`&&`, `||`), command separators (`;`), and subshell boundaries (`(...)`, `$()`).\n\n\
   Each segment is evaluated independently for sandbox restrictions and approval requirements."

let request_permissions_tool_text =
  "# request_permissions Tool\n\n\
   The built-in `request_permissions` tool is available in this session. Invoke it when you need to request additional `network` or `file_system` permissions before later shell-like commands need them. Request only the specific permissions required for the task."

let auto_review_suffix_text =
  "`approvals_reviewer` is `auto_review`: Sandbox escalations with require_escalated will be reviewed for compliance with the policy. If a rejection happens, you should proceed only with a materially safer alternative, or inform the user of the risk and send a final message to ask for approval."

(* PermissionsInstructions::from_resolved (prompts
   permissions_instructions.rs) on the bundled templates:
   sandbox section, approval section, writable-roots
   sentence. [approval] None is the upstream default
   on-request (AskForApproval::default; trusted and
   undecided projects), never the never text. The
   exec_permission_approvals / request_permissions_tool
   feature gates (both UnderDevelopment, default off) swap
   in the permission-request rule and the tool section;
   an auto_review reviewer appends its suffix to every
   approval arm except never. Approved command prefixes,
   denied-read paths and catalog message overrides remain
   root supply. *)
let permissions_instructions_text ~mode ~cwd ?network_enabled
    ?writable_roots ?approval ?granular ?reviewer
    ?exec_permission_approvals ?request_permissions_tool () =
  let network_enabled =
    match network_enabled with
    | Some enabled -> enabled
    | None ->
        mode = "danger-full-access" || mode = "external-sandbox"
  in
  let network = if network_enabled then "enabled" else "restricted" in
  let sandbox =
    match mode with
    | "workspace-write" ->
        Printf.sprintf
          "Filesystem sandboxing defines which files can be read or \
         written. `sandbox_mode` is `workspace-write`: The sandbox \
         permits reading files, and editing files in `cwd` and \
         `writable_roots`. Editing files in other directories \
         requires approval. Network access is %s."
          network
    | "danger-full-access" ->
        Printf.sprintf
          "Filesystem sandboxing defines which files can be read or \
         written. `sandbox_mode` is `danger-full-access`: No \
         filesystem sandboxing - all commands are permitted. \
         Network access is %s."
          network
    | _ ->
        Printf.sprintf
          "Filesystem sandboxing defines which files can be read or \
         written. `sandbox_mode` is `read-only`: The sandbox only \
         permits reading files. Network access is %s."
          network
  in
  let exec_permission_approvals =
    Option.value exec_permission_approvals ~default:false
  in
  let request_permissions_tool =
    Option.value request_permissions_tool ~default:false
  in
  let approval =
    match approval with
    | Some "never" ->
        (* never_full_access arm: danger-full-access with
           network enabled only (52baeae; oracle predates it) *)
        if mode = "danger-full-access" && network_enabled then
          "Approval policy is currently never."
        else
          "Approval policy is currently never. Do not provide \
           the `sandbox_permissions` for any reason, commands \
           will be rejected."
    | Some "untrusted" ->
        let base =
          " `approval_policy` is `unless-trusted`: The harness \
           will require user approval before running commands \
           unless an explicit exec policy rule allows them."
        in
        if request_permissions_tool then
          base ^ "\n\n" ^ request_permissions_tool_text
        else base
    | Some "granular" ->
        let sandbox_approval, rules, skill_approval,
            request_permissions, mcp_elicitations =
          Option.value granular
            ~default:(true, true, false, false, true)
        in
        let categories =
          [ Some (sandbox_approval, "`sandbox_approval`");
            Some (rules, "`rules`");
            Some (skill_approval, "`skill_approval`") ]
          @ (if request_permissions_tool then
               [ Some (request_permissions, "`request_permissions`") ]
             else [])
          @ [ Some (mcp_elicitations, "`mcp_elicitations`") ]
        in
        let listed allowed =
          categories
          |> List.filter_map (fun entry ->
                 match entry with
                 | Some (value, name) when value = allowed ->
                     Some ("- " ^ name)
                 | _ -> None)
        in
        let sections =
          [ "# Approval Requests\n\n\
             Approval policy is `granular`. Categories set to \
             `false` are automatically rejected instead of \
             prompting the user." ]
          @ (match listed true with
             | [] -> []
             | prompted ->
                 [ "These approval categories may still prompt \
                    the user when needed:\n"
                   ^ String.concat "\n" prompted ])
          @ (match listed false with
             | [] -> []
             | rejected ->
                 [ "These approval categories are automatically \
                    rejected instead of prompting the user:\n"
                   ^ String.concat "\n" rejected ])
          @ (if exec_permission_approvals && sandbox_approval then
               [ approval_permission_request_rule_text ]
             else [])
          @ (if request_permissions_tool && request_permissions
             then [ request_permissions_tool_text ]
             else [])
        in
        String.concat "\n\n" sections
    | _ ->
        (* on-request, explicit or upstream default *)
        let sections =
          [ (if exec_permission_approvals then
               approval_permission_request_rule_text
             else approval_on_request_text) ]
          @ (if request_permissions_tool then
               [ request_permissions_tool_text ]
             else [])
        in
        String.concat "\n\n" sections
  in
  let approval =
    if reviewer = Some "auto_review"
       && not
            (String.length approval >= 35
            && String.sub approval 0 35
               = "Approval policy is currently never.")
    then approval ^ "\n\n" ^ auto_review_suffix_text
    else approval
  in
  let roots =
    (* full-disk-write profiles list no roots upstream *)
    if mode = "danger-full-access" then ""
    else
      let roots =
        match writable_roots with
        | Some roots -> roots
        | None ->
            if mode = "workspace-write" then [ cwd; "/tmp" ]
            else []
      in
      match List.sort_uniq String.compare roots with
      | [] -> ""
      | [ root ] ->
          Printf.sprintf "\n The writable root is `%s`." root
      | sorted ->
          Printf.sprintf "\n The writable roots are %s."
            (String.concat ", "
               (List.map (fun root -> "`" ^ root ^ "`") sorted))
  in
  Printf.sprintf
    "<permissions instructions>\n%s\n%s%s\n</permissions instructions>"
    sandbox approval roots

let environment_filesystem_text ~mode ~cwd
    ?(configured_roots = []) () =
  let cwd = xml_escape_text cwd in
  let profile =
    match mode with
    | "danger-full-access" ->
        "<permission_profile type=\"disabled\"><file_system \
         type=\"unrestricted\" /></permission_profile>"
    | "external-sandbox" ->
        "<permission_profile type=\"external\"><file_system \
         type=\"external\" /></permission_profile>"
    | "workspace-write" ->
        (* configured writable roots join workspace_roots
           and the write entries after cwd; protected read
           children group by name across roots (pass 12
           oracle capture) *)
        let roots = cwd :: List.map xml_escape_text configured_roots in
        let write_entries =
          String.concat ""
            (List.map
               (fun root ->
                 Printf.sprintf
                   "<entry access=\"write\"><path>%s</path></entry>"
                   root)
               roots)
        in
        let protected =
          String.concat ""
            (List.concat_map
               (fun name ->
                 List.map
                   (fun root ->
                     Printf.sprintf
                       "<entry access=\"read\"><path>%s/%s</path></entry>"
                       root name)
                   roots)
               [ ".git"; ".agents"; ".codex"; ".aws" ])
        in
        Printf.sprintf
          "<permission_profile type=\"managed\"><file_system \
           type=\"restricted\"><entry access=\"read\"><special>:root</special></entry>%s<entry \
           access=\"write\"><special>:slash_tmp</special></entry><entry \
           access=\"write\"><special>:tmpdir</special></entry>%s</file_system></permission_profile>"
          write_entries protected
    | _ ->
        "<permission_profile type=\"managed\"><file_system \
         type=\"restricted\"><entry \
         access=\"read\"><special>:root</special></entry></file_system></permission_profile>"
  in
  let workspace_roots =
    if mode = "workspace-write" then
      String.concat ""
        (List.map
           (fun root ->
             Printf.sprintf "<root>%s</root>"
               (xml_escape_text root))
           configured_roots)
    else ""
  in
  Printf.sprintf
    "<filesystem><workspace_roots><root>%s</root>%s</workspace_roots>%s</filesystem>"
    cwd workspace_roots profile

let environment_context_text ~mode ~cwd ~shell ~current_date
    ~timezone ?configured_roots () =
  let optional name = function
    | Some value ->
        Printf.sprintf "  <%s>%s</%s>\n" name
          (xml_escape_text value) name
    | None -> ""
  in
  Printf.sprintf
    "<environment_context>\n  <cwd>%s</cwd>\n%s%s%s  %s\n</environment_context>"
    (xml_escape_text cwd)
    (optional "shell" shell)
    (optional "current_date" current_date)
    (optional "timezone" timezone)
    (environment_filesystem_text ~mode ~cwd ?configured_roots ())

let default_shell_name () =
  match Sys.getenv_opt "SHELL" with
  | Some shell when shell <> "" -> Some (Filename.basename shell)
  | _ -> Some "bash"

let default_timezone_name () =
  match Sys.getenv_opt "TZ" with
  | Some tz when tz <> "" ->
      Some
        (if U.starts_with ~prefix:":" tz then
           String.sub tz 1 (String.length tz - 1)
         else tz)
  | _ -> (
      try
        let target = Unix.readlink "/etc/localtime" in
        let marker = "zoneinfo/" in
        let rec find i =
          if i + String.length marker > String.length target then None
          else if
            String.sub target i (String.length marker) = marker
          then
            Some
              (String.sub target
                 (i + String.length marker)
                 (String.length target - i - String.length marker))
          else find (i + 1)
        in
        find 0
      with _ -> None)

let default_current_date () =
  let tm = Unix.localtime (Unix.time ()) in
  Some
    (Printf.sprintf "%04d-%02d-%02d" (tm.Unix.tm_year + 1900)
       (tm.Unix.tm_mon + 1) tm.Unix.tm_mday)

let input_has_environment_context input =
  List.exists
    (fun item ->
      match J.get "content" item with
      | Some (J.Arr parts) ->
          List.exists
            (fun part ->
              match J.get_string "text" part with
              | Some text ->
                  U.contains_substring text "<environment_context>"
              | None -> false)
            parts
      | _ -> false)
    input

(* Prefix items the default exec assembly splices when the
   caller supplied no developer item: base instructions, then
   one developer message carrying the skills catalog part
   (when host discovery finds any skill) ahead of the
   permissions part, then the environment context (user), in
   oracle injection order. The environment item is skipped
   when the input already carries one. *)
let default_prefix_items ~identity ~model ~input =
  let mode =
    match identity.metadata.sandbox_mode with
    | Some mode -> mode
    | None -> "read-only"
  in
  let cwd = try Sys.getcwd () with _ -> "." in
  let configured_roots =
    if mode = "workspace-write" then
      (match
         Codex_user_config_defaults
         .workspace_write_writable_roots ()
       with
       | Some roots -> roots
       | None -> [])
      @ Codex_user_config_defaults.additional_writable_roots ()
    else []
  in
  let network_enabled, writable_roots =
    if mode = "workspace-write" then
      ( (match
           Codex_user_config_defaults
           .workspace_write_network_access ()
         with
         | Some enabled -> enabled
         | None -> false),
        (* :slash_tmp and :tmpdir both expand in the
           permissions roots list (pass 12 oracle capture
           lists $TMPDIR beside /tmp), unless the resolved
           exclude_slash_tmp / exclude_tmpdir_env_var flags
           drop them (protocol/src/permissions.rs
           workspace_write_template) *)
        Some
          (cwd
          :: (if
                Codex_user_config_defaults
                .workspace_write_exclude_slash_tmp ()
              then []
              else [ "/tmp" ])
          @ (if
               Codex_user_config_defaults
               .workspace_write_exclude_tmpdir_env_var ()
             then []
             else
               match Sys.getenv_opt "TMPDIR" with
               | Some tmpdir when tmpdir <> "" -> [ tmpdir ]
               | _ -> [])
          @ configured_roots) )
    else
      ( mode = "danger-full-access" || mode = "external-sandbox",
        None )
  in
  let include_usage =
    match M.bundled_models () with
    | Ok models -> (
        match M.find_model models model with
        | Some info -> info.M.include_skills_usage_instructions
        | None -> false)
    | Error _ -> false
  in
  (* Include-instruction gates (config mod.rs include_*,
     world_state.rs section assembly, pass 16 oracle
     captures): skills catalog, permissions part and the
     environment item each drop out on an explicit false;
     the environment time gate drops current_date and
     timezone together; a second developer message with no
     parts left is omitted entirely. Apps/collaboration
     gates have no part on the exec default surface. *)
  let skills_part =
    if Codex_user_config_defaults.include_skill_instructions ()
    then
      match
        Codex_skills_catalog.skills_instructions_text
          ~include_usage ~cwd
      with
      | Some text -> [ input_text_part text ]
      | None -> []
    else []
  in
  (* Config developer_instructions rides as its own part
     ahead of the skills catalog (pass 14 oracle capture). *)
  let developer_part =
    match
      Codex_user_config_defaults.developer_instructions ()
    with
    | Some text when text <> "" -> [ input_text_part text ]
    | _ -> []
  in
  let permissions_part =
    if
      Codex_user_config_defaults.include_permissions_instructions ()
    then
      [ input_text_part
          (permissions_instructions_text ~mode ~cwd
             ~network_enabled ?writable_roots
             ?approval:
               (Codex_user_config_defaults.approval_policy ())
             ?granular:
               (Codex_user_config_defaults.granular_categories ())
             ?reviewer:
               (Codex_user_config_defaults.approvals_reviewer ())
             ~exec_permission_approvals:
               (Codex_user_config_defaults.feature_enabled
                  ~key:"exec_permission_approvals" ~default:false)
             ~request_permissions_tool:
               (Codex_user_config_defaults.feature_enabled
                  ~key:"request_permissions_tool" ~default:false)
             ()) ]
    else []
  in
  let second_developer =
    match developer_part @ skills_part @ permissions_part with
    | [] -> []
    | content -> [ message_item ~role:"developer" ~content ]
  in
  [ developer_message (base_instructions_for_slug model) ]
  @ second_developer
  @
  if
    input_has_environment_context input
    || not (Codex_user_config_defaults.include_environment_context ())
  then []
  else
    let include_time =
      Codex_user_config_defaults.include_environment_context_time ()
    in
    [ user_message
        (environment_context_text ~mode ~cwd
           ~shell:(default_shell_name ())
           ~current_date:
             (if include_time then default_current_date () else None)
           ~timezone:
             (if include_time then default_timezone_name ()
              else None)
           ~configured_roots ()) ]

(* One-call exec assembly with explicit input supply: request
   body fields (reasoning summary, client_metadata,
   prompt_cache_key = thread id) plus the full header set.
   [prefix_items] (developer base instructions + skills/
   permissions + environment context, in injection order) are
   prepended verbatim; the tool array remains caller-owned
   (tools track). Root passes the resolved sandbox identity
   (with_sandbox_mode) and prefix here. *)
(* Reasoning/verbosity resolution at the provider boundary
   (client.rs build_reasoning + verbosity gate, pass 14):
   config model_reasoning_effort / model_reasoning_summary /
   model_verbosity win over the bundled catalog defaults;
   an unknown slug uses the fallback metadata (no default
   effort, summary auto, verbosity unsupported). Summary is
   dropped when none or the model does not advertise the
   summary parameter; verbosity only when supported. *)
let resolved_reasoning_and_text model =
  let module Cfg = Codex_user_config_defaults in
  let info =
    match M.bundled_models () with
    | Ok models -> M.find_model models model
    | Error _ -> None
  in
  let effort =
    match Cfg.model_reasoning_effort () with
    | Some spelling -> (
        match M.reasoning_effort_of_string spelling with
        | Ok effort -> Some effort
        | Error _ -> None)
    | None -> (
        match info with
        | Some info -> info.M.default_reasoning_level
        | None -> None)
  in
  let summary =
    let configured =
      Option.bind (Cfg.model_reasoning_summary ())
        M.reasoning_summary_of_string
    in
    let summary =
      match configured with
      | Some summary -> summary
      | None -> (
          match info with
          | Some info -> info.M.default_reasoning_summary
          | None -> M.Summary_auto)
    in
    let supported =
      match info with
      | Some info -> info.M.supports_reasoning_summary_parameter
      | None -> true
    in
    if supported && summary <> M.Summary_none then Some summary
    else None
  in
  let verbosity =
    match info with
    | Some info when info.M.support_verbosity -> (
        match Cfg.model_verbosity () with
        | Some spelling -> M.verbosity_of_string spelling
        | None -> info.M.default_verbosity)
    | _ -> None
  in
  ( { effort; summary; context = None },
    create_text_param_for_request ~verbosity ~output_schema:None
      ~output_schema_strict:false )

(* Config service_tier resolution (config mod.rs): fast /
   priority -> "priority" gated by fast_mode (default true),
   flex -> "flex", ultrafast gated by ultrafast_mode
   (default true), anything else verbatim; then
   openai_models service_tier_for_request filters "default"
   out and keeps only flex or a catalog-advertised tier
   (unknown slug advertises none). The Bedrock advertised-
   tier arm needs the provider and stays root supply. *)
let configured_service_tier () =
  let module Cfg = Codex_user_config_defaults in
  match Cfg.service_tier () with
  | None -> None
  | Some ("fast" | "priority") ->
      if Cfg.feature_enabled ~key:"fast_mode" ~default:true then
        Some "priority"
      else None
  | Some "flex" -> Some "flex"
  | Some "ultrafast" ->
      if Cfg.feature_enabled ~key:"ultrafast_mode" ~default:true then
        Some "ultrafast"
      else None
  | Some other -> Some other

(* openai_models supports_service_tier: flex always, else a
   catalog-advertised tier id. *)
let service_tier_supported model tier =
  tier = "flex"
  ||
  match M.bundled_models () with
  | Ok models -> (
      match M.find_model models model with
      | Some info ->
          List.exists
            (fun (entry : M.model_service_tier) -> entry.id = tier)
            info.M.service_tiers
      | None -> false)
  | Error _ -> false

let resolved_service_tier model =
  match configured_service_tier () with
  | None | Some "default" -> None
  | Some tier ->
      if service_tier_supported model tier then Some tier else None

let assemble_exec_request_supplied ~identity ~model ~prefix_items
    ~input ~tools =
  let input = prefix_items @ input in
  (* ExecutionMetadata::apply_to (turn_metadata.rs): extra
     model always, reasoning_effort when the request carries
     one (removed when it does not). *)
  let reasoning, text = resolved_reasoning_and_text model in
  let base =
    { (default_request ~model ~input) with
      reasoning = Some reasoning;
      text;
      service_tier = resolved_service_tier model }
  in
  let effort = reasoning.effort in
  let extra =
    ("model", model)
    :: List.filter
         (fun (key, _) -> key <> "model" && key <> "reasoning_effort")
         identity.metadata.extra
  in
  let extra =
    match effort with
    | Some effort ->
        ("reasoning_effort", M.reasoning_effort_to_string effort) :: extra
    | None -> extra
  in
  let identity =
    { identity with metadata = { identity.metadata with extra } }
  in
  let request =
    {
      base with
      tools;
      prompt_cache_key = Some identity.thread_id;
      client_metadata =
        Some (exec_client_metadata identity ~originator:(Codex_auth.originator ()));
    }
  in
  let headers =
    exec_request_headers identity ~beta_features:default_beta_features
  in
  (request, headers)

(* Default exec assembly: when the caller supplied no
   developer item, the default prefix (base instructions +
   permissions developer items, environment user item) is
   spliced first, as core/client.rs does (the oracle hi body
   opens developer base + developer skills/permissions +
   user environment + user; any config base-instructions
   override remains root supply through
   assemble_exec_request_supplied). Later rounds already
   carry the developer item in history, so the prefix is
   never duplicated. *)
(* Config sandbox default supply: when root left the
   identity at the exec default tags (seccomp/read-only)
   and $CODEX_HOME/config.toml sets a non-default
   sandbox_mode, stamp that mode (with its workspace-write
   network flag) so tags, permissions and environment
   renders agree with the configured mode. An explicit
   root with_sandbox_mode to any non-default mode wins;
   explicit read-only is indistinguishable from the
   default, so a CLI --sandbox read-only over a configured
   mode remains root supply through
   assemble_exec_request_supplied. Project config/trust
   and CLI overrides are likewise root supply. *)
let identity_with_config_sandbox_default identity =
  if
    identity.metadata.sandbox = Some "seccomp"
    && identity.metadata.sandbox_mode = Some "read-only"
  then
    match Codex_user_config_defaults.sandbox_mode () with
    | Some mode ->
        let network_enabled =
          match
            Codex_user_config_defaults
            .workspace_write_network_access ()
          with
          | Some enabled -> enabled
          | None -> false
        in
        (match
           with_sandbox_mode identity ~mode ~network_enabled ()
         with
         | Some stamped -> stamped
         | None -> identity)
    | _ -> identity
  else identity

let assemble_exec_request ~identity ~model ~input ~tools =
  let identity = identity_with_config_sandbox_default identity in
  let prefix_items =
    if input_has_developer_message input then []
    else default_prefix_items ~identity ~model ~input
  in
  (* Default tool-set supply (codex_default_tool_supply):
     request_user_input insertion, full multi_agent_v1 specs,
     goals order, on the exec default surface only; explicit
     root supply through assemble_exec_request_supplied is
     verbatim. *)
  let tools =
    Codex_default_tool_supply.complete_default_tools ~model tools
  in
  assemble_exec_request_supplied ~identity ~model ~prefix_items
    ~input ~tools
