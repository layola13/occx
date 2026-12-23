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
   is sent as a JSON number. *)
let reasoning_effort_json = function
  | M.Custom s -> (
      match Int64.of_string_opt s with
      | Some n when Int64.to_string n = s -> J.int64 n
      | _ -> J.str s)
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
        | Some g -> fields @ [ ("generate", J.bool g) ]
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
  history_initialization : string;
  parent_thread_id : string option;
  parent_turn_id : string option;
  subagent_kind : string option;
  thread_source : string option;
  turn_trigger : string option;
  sandbox : string option;
  sandbox_mode : string option;
  auto_review_enabled : bool option;
  node_repl_auto_review_required : bool option;
  node_repl_disabled : bool option;
  turn_started_at_unix_ms : int64 option;
  history_ingest_requested : bool option;
  analytics_enabled : bool option;
  extra : (string * string) list;
}

let default_turn_metadata_fields =
  {
    history_initialization = "new";
    parent_thread_id = None;
    parent_turn_id = None;
    subagent_kind = None;
    thread_source = None;
    turn_trigger = None;
    sandbox = None;
    sandbox_mode = None;
    auto_review_enabled = None;
    node_repl_auto_review_required = None;
    node_repl_disabled = None;
    turn_started_at_unix_ms = None;
    history_ingest_requested = None;
    analytics_enabled = None;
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

let exec_identity ~installation_id ~session_id ~thread_id ~turn_id
    ~window_number ~context_window_id ~agent_name =
  {
    installation_id;
    session_id;
    thread_id;
    turn_id;
    window_number;
    context_window_id;
    agent_name;
    metadata = default_turn_metadata_fields;
  }

let window_id_of identity =
  Printf.sprintf "%s:%d" identity.thread_id identity.window_number

(* CodexTurnMetadataPayload (turn request kind): the JSON that
   travels both as the x-codex-turn-metadata header and inside
   client_metadata. *)
let turn_metadata_json identity =
  let m = identity.metadata in
  let opt_str name = function
    | Some value -> [ (name, J.str value) ]
    | None -> []
  in
  let opt_bool name = function
    | Some value -> [ (name, J.bool value) ]
    | None -> []
  in
  J.to_ascii_string
    (J.obj
       ([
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
       @ opt_str "parent_thread_id" m.parent_thread_id
       @ opt_str "parent_turn_id" m.parent_turn_id
       @ [ ("root_turn_id", J.str identity.turn_id) ]
       @ opt_str "subagent_kind" m.subagent_kind
       @ opt_str "thread_source" m.thread_source
       @ opt_str "turn_trigger" m.turn_trigger
       @ opt_str "sandbox" m.sandbox
       @ opt_str "sandbox_mode" m.sandbox_mode
       @ opt_bool "auto_review_enabled" m.auto_review_enabled
       @ opt_bool "node_repl_auto_review_required"
           m.node_repl_auto_review_required
       @ opt_bool "node_repl_disabled" m.node_repl_disabled
       @ (match m.turn_started_at_unix_ms with
          | Some value -> [ ("turn_started_at_unix_ms", J.int64 value) ]
          | None -> [])
       @ opt_bool "history_ingest_requested" m.history_ingest_requested
       @ opt_bool "analytics_enabled" m.analytics_enabled
       @ List.map
           (fun (k, v) -> (k, J.str v))
           (List.sort (fun (a, _) (b, _) -> String.compare a b) m.extra)))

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
      ("x-codex-turn-metadata", turn_metadata_json identity);
    ]
  @ session_headers ~session_id:(Some identity.session_id)
      ~thread_id:(Some identity.thread_id)
  @ Codex_auth.default_headers ()

(* One-call exec assembly for the root integrator: request
   body fields (reasoning summary, client_metadata,
   prompt_cache_key = thread id) plus the full header set.
   Input items (developer base instructions + context + user)
   and the tool array remain caller-owned: they come from the
   session/tools tracks. *)
let assemble_exec_request ~identity ~model ~input ~tools =
  let request =
    {
      (default_request ~model ~input) with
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
