(* MCP client tool catalog + catalog cache + capability
   projection bodies (tools side).  Transcription only;
   no server is contacted and credential values are never
   represented, only fingerprint inputs by name/shape
   (hard rule to 2026-12-24 07:36 CST).
   Upstream: codex-mcp/src/client_tool_catalog.rs
   (revisions, notification refresh, hard refresh, call
   admission, catalog equality), tool_catalog_cache.rs
   (LRU/TTL, snapshot acceptance, generations, identity
   fingerprints and cacheability vetoes),
   client_capabilities.rs (extension projection/selection),
   tool_request_meta.rs (host meta hook gates),
   server_key.rs (registration identity).
   ococ reuse (copy-style, unchanged): Codex_json values,
   Codex_utils_text_body.sha1_digest for the 20-byte
   transport fingerprint, Codex_mcp_rmcp constants
   mirrored.  ococ lib/mcp*.ml opencode shapes not reused;
   no ocaml_opencode_lib link. *)

module Json = Codex_json
module Text = Codex_utils_text_body

(* ---- server_key.rs ---- *)
type server_key = { key_name : string; key_environment : string option }
let server_key_unscoped name = { key_name = name; key_environment = None }
let server_key_in_environment environment name =
  { key_name = name; key_environment = Some environment }
let server_key_display key =
  match key.key_environment with
  | Some environment ->
      Printf.sprintf "%s (environment %s)" key.key_name environment
  | None -> key.key_name
(* Serde shape: server_name always, scoped_environment_id
   defaulted and skipped when None; display is diagnostics
   only, never lookup. *)
let server_key_to_json key =
  Json.Object
    ([ ("server_name", Json.String key.key_name) ]
     @ (match key.key_environment with
        | Some environment ->
            [ ("scoped_environment_id", Json.String environment) ]
        | None -> []))
let server_key_of_json value =
  match Json.member "server_name" value with
  | Some (Json.String name) ->
      let environment =
        match Json.member "scoped_environment_id" value with
        | Some (Json.String environment) -> Some environment
        | _ -> None
      in
      Some { key_name = name; key_environment = environment }
  | _ -> None
let server_key_compare a b =
  match compare a.key_name b.key_name with
  | 0 -> compare a.key_environment b.key_environment
  | order -> order

(* ---- client_capabilities.rs ---- *)
let openai_form_extension_id = "openai/form"
let openai_elicitation_extension_id = "openai/elicitation"
let openai_standard_form_input_extension_id = "openai/standard-form-input"
let mcp_app_ui_extension_id = "io.modelcontextprotocol/ui"
let network_policy_meta_capability = "codex/network-policy-meta"
let retained_extension_ids =
  [ openai_form_extension_id; openai_elicitation_extension_id;
    openai_standard_form_input_extension_id; mcp_app_ui_extension_id ]

(* client_mcp_extensions: retain only the four trusted
   namespaces, strip elicitation settings to "form" only
   (object settings only), then normalize the legacy form
   flag into an empty-object entry without overwriting a
   declared one. *)
let client_mcp_extensions extensions ~legacy_openai_form =
  let selected =
    List.filter (fun (id, _) -> List.mem id retained_extension_ids)
      extensions
  in
  let selected =
    List.map
      (fun (id, settings) ->
        if id = openai_elicitation_extension_id then
          match settings with
          | Json.Object fields ->
              ( id,
                Json.Object
                  (List.filter (fun (key, _) -> key = "form") fields) )
          | other -> (id, other)
        else (id, settings))
      selected
  in
  if legacy_openai_form
     && not (List.mem_assoc openai_form_extension_id selected)
  then selected @ [ (openai_form_extension_id, Json.Object []) ]
  else selected

(* server_mcp_extensions: the network-policy capability is
   always removed from the declared set and re-added with
   empty settings only for a trusted ChatGPT origin when
   advertising is on; userVerification is stripped from
   elicitation settings for every non-plugin-service
   recipient.  Names alone grant neither privilege: both
   gates are caller-verified booleans upstream
   (host-owned apps source, trusted transport origin). *)
let server_mcp_extensions extensions ~plugin_service ~advertise_network_policy
    ~trusted_chatgpt_origin =
  let projected =
    List.filter_map
      (fun (id, settings) ->
        if id = network_policy_meta_capability then None
        else
          let settings =
            if (not plugin_service)
               && id = openai_elicitation_extension_id
            then
              match settings with
              | Json.Object fields ->
                  Json.Object
                    (List.filter
                       (fun (key, _) -> key <> "userVerification")
                       fields)
              | other -> other
            else settings
          in
          Some (id, settings))
      extensions
  in
  if advertise_network_policy && trusted_chatgpt_origin then
    projected @ [ (network_policy_meta_capability, Json.Object []) ]
  else projected

(* ---- tool_request_meta.rs ---- *)
(* The hook applies only on an exact registration match:
   server name, raw tool name, default (local) environment
   id, catalog entry present, local environment, source
   equality and full transport equality.  On a match the
   meta object must exist and must not already contain
   the provider key; the provider value is inserted last.
   Non-matches are silent no-ops. *)
type request_meta_gate =
  | Meta_hook_no_match
  | Meta_hook_missing_object
  | Meta_hook_key_present of string
  | Meta_hook_apply

let request_meta_gate ~server_matches ~tool_matches
    ~default_environment ~catalog_entry_present ~local_environment
    ~source_matches ~transport_matches ~meta_is_object ~key_present key =
  if
    not
      (server_matches && tool_matches && default_environment
       && catalog_entry_present && local_environment && source_matches
       && transport_matches)
  then Meta_hook_no_match
  else if not meta_is_object then Meta_hook_missing_object
  else if key_present then Meta_hook_key_present key
  else Meta_hook_apply

let request_meta_missing_wording = "missing MCP request metadata object"
let request_meta_present_wording key =
  "MCP request metadata already contains " ^ key

(* ---- client_tool_catalog.rs ---- *)
let call_permits = 0x1FFFFFFF (* u32::MAX >> 3, Tokio RwLock reader limit *)
let notification_refresh_cooldown_secs = 5

type catalog_source =
  | Source_local of { tools : string list; meta : Json.t option }
  | Source_live of { tools_version : int }
type catalog_state = {
  mutable revision : int;
  mutable last_refresh_revision : int;
  mutable source : catalog_source;
  mutable listed_notification_revision : int;
  mutable retry_after_ms : int option;
}
(* Live clients borrow the provider version at construction
   (0 when no snapshot); local clients own startup tools.
   Revision and listed-notification revision start at 0 so
   notifications during the initial listing stay pending. *)
let catalog_create ~tools ~meta ~live_tools_version =
  { revision = 0; last_refresh_revision = 0;
    source =
      (match live_tools_version with
       | Some version -> Source_live { tools_version = version }
       | None -> Source_local { tools; meta });
    listed_notification_revision = 0; retry_after_ms = None }
let notifications_current state current =
  state.listed_notification_revision = current

(* read_current adoption: a changed live tools_version is
   adopted under the write lock and bumps the client
   revision exactly once; an unchanged version reuses the
   current revision.  Tools and revision always come from
   one publication. *)
let catalog_adopt_live_version state version =
  match state.source with
  | Source_live _ ->
      let changed =
        match state.source with
        | Source_live { tools_version } -> tools_version <> version
        | Source_local _ -> false
      in
      state.source <- Source_live { tools_version = version };
      if changed then state.revision <- state.revision + 1;
      changed
  | Source_local _ -> false

(* refresh_after_notifications: current notifications and
   an unexpired cooldown both return Ok without fetching.
   The cooldown is armed before fetching (deadline + 5s)
   so caller cancellation is also bounded, then reset to
   now + 5s on error or cleared on success.  At most two
   fetch attempts; a notification arriving mid-fetch
   discards that listing and retries once; persistent
   churn bails with the exact wording and never marks
   the listing current.  Fetch errors propagate only
   when the notification revision stayed stable. *)
type notification_refresh_outcome =
  | Refresh_already_current
  | Refresh_cooldown_active
  | Refresh_published of { listed_revision : int }
  | Refresh_churn_bail
  | Refresh_fetch_failed of string
  | Refresh_timed_out

let notification_refresh_timeout_context =
  "MCP tool catalog refresh timed out"
let notification_refresh_churn_wording =
  "MCP tool list changed during catalog refresh"

let notification_refresh_plan state ~current ~now_ms ~deadline_ms =
  if notifications_current state current then Refresh_already_current
  else
    match state.retry_after_ms with
    | Some retry_after when now_ms < retry_after ->
        Refresh_cooldown_active
    | _ ->
        state.retry_after_ms <-
          Some (deadline_ms + (notification_refresh_cooldown_secs * 1000));
        Refresh_published { listed_revision = current }

let notification_refresh_finish state ~now_ms outcome =
  state.retry_after_ms <-
    (match outcome with
     | Refresh_published _ | Refresh_already_current
     | Refresh_cooldown_active -> None
     | Refresh_churn_bail | Refresh_fetch_failed _
     | Refresh_timed_out ->
         Some (now_ms + (notification_refresh_cooldown_secs * 1000)));
  outcome

(* One fetch attempt: publish only when the notification
   revision is unchanged across the fetch; publishing
   replaces the local source, bumps revision and stores
   the listed revision. *)
let notification_refresh_attempt state ~revision_before ~revision_after
    ~fetch_result ~tools ~meta =
  if revision_after <> revision_before then `Retry
  else
    match fetch_result with
    | Error message -> `Failed message
    | Ok () ->
        state.source <- Source_local { tools; meta };
        state.revision <- state.revision + 1;
        state.listed_notification_revision <- revision_before;
        `Published

(* Hard refresh order: refresh slot, fetch, drain every
   admitted call (all permits), publication lock, validate
   (invalid publishes nothing and returns None), publish
   callback, then install: local sources replace tools and
   meta, live sources re-borrow the provider version.
   Revision bumps and last_refresh_revision follows it,
   invalidating earlier snapshots even when equivalent. *)
type hard_refresh_step =
  | Hard_acquire_refresh_slot
  | Hard_fetch
  | Hard_drain_calls
  | Hard_publication_lock
  | Hard_validate
  | Hard_publish_callback
  | Hard_install
let hard_refresh_steps =
  [ Hard_acquire_refresh_slot; Hard_fetch; Hard_drain_calls;
    Hard_publication_lock; Hard_validate; Hard_publish_callback;
    Hard_install ]
let catalog_hard_install state ~tools ~meta ~live_version =
  (match state.source with
   | Source_local _ -> state.source <- Source_local { tools; meta }
   | Source_live _ ->
       state.source <-
         Source_live
           { tools_version =
               (match live_version with Some v -> v | None -> 0) });
  state.revision <- state.revision + 1;
  state.last_refresh_revision <- state.revision

(* run_with_snapshot admission: acquire a call permit
   first, then reject when an explicit refresh landed
   after the expected revision, or when the revision
   moved and the catalogs differ.  Equivalent shared
   publications preserve admitted calls. *)
let catalog_call_admitted state ~expected_revision ~snapshot_revision
    ~catalogs_equal =
  not
    (state.last_refresh_revision > expected_revision
     || (snapshot_revision <> expected_revision && not catalogs_equal))

(* catalogs_match: identity fast path, length check, then
   stable sort by (server key, raw name, connector id,
   callable namespace, callable name) so duplicate
   identities keep original order for first-wins dedupe. *)
type catalog_tool_identity = {
  identity_server : server_key;
  identity_name : string;
  identity_connector : string option;
  identity_namespace : string;
  identity_callable : string;
  identity_definition : string;
}
let catalog_tool_sort_key tool =
  ( tool.identity_server.key_name,
    (match tool.identity_server.key_environment with
     | Some environment -> environment
     | None -> ""),
    tool.identity_name,
    (match tool.identity_connector with Some c -> c | None -> ""),
    tool.identity_namespace, tool.identity_callable )
let catalogs_match left right =
  if left = right then true
  else if List.length left <> List.length right then false
  else
    let sorted tools =
      List.stable_sort
        (fun a b -> compare (catalog_tool_sort_key a)
                      (catalog_tool_sort_key b))
        tools
    in
    sorted left = sorted right

(* Binding cache identity includes the client allocation:
   fresh clients restart at revision 0. *)
type catalog_revision_key = { catalog_id : int; key_revision : int }
let catalog_revision_key_equal a b =
  a.catalog_id = b.catalog_id && a.key_revision = b.key_revision

(* SearchListing keeps only the last switched listing
   beside the startup catalog. *)
type search_listing = {
  listing_model : string; listing_revision : int;
  listing_tools : string list;
}

(* ---- tool_catalog_cache.rs ---- *)
let tool_catalog_cache_capacity = 32
let tool_catalog_cache_ttl_secs = 30 * 60

type catalog_cache_entry = {
  mutable cache_snapshot : (string list * Json.t option * int) option;
  (* tools, meta, published_at_ms *)
  mutable cache_snapshot_revision : int option;
  (* tool-list revision current() at publish, if tracked *)
  mutable optional_deadline : (int * int) option;
  (* grace_ms, deadline_ms *)
  mutable last_catalog_generation : int;
  mutable last_modern_discovery_generation : int;
  mutable disabled_by_server : bool;
  mutable next_fetch_generation : int;
}
let catalog_cache_entry_create () =
  { cache_snapshot = None; cache_snapshot_revision = None;
    optional_deadline = None; last_catalog_generation = 0;
    last_modern_discovery_generation = 0; disabled_by_server = false;
    next_fetch_generation = 0 }

(* accepts_snapshot: before stdio discovery, a modern
   discovery newer than the last catalog rejects older
   snapshots; enabling notification tracking rejects
   snapshots published without a revision, and tracked
   snapshots are accepted only at revision 0. *)
let cache_accepts_snapshot entry ~before_stdio_discovery
    ~track_tool_list_changes =
  if
    before_stdio_discovery
    && entry.last_modern_discovery_generation
       > entry.last_catalog_generation
  then false
  else
    match entry.cache_snapshot_revision with
    | None -> not track_tool_list_changes
    | Some current -> current = 0

let cache_snapshot_fresh ~published_at_ms ~now_ms =
  now_ms - published_at_ms <= tool_catalog_cache_ttl_secs * 1000

(* current_revision_if: one lock, no tool cloning; disabled,
   unaccepted, empty, expired or predicate-rejected
   catalogs yield None, else the last catalog generation. *)
let cache_current_revision_if entry ~before_stdio_discovery
    ~track_tool_list_changes ~now_ms ~accepts_tools =
  match entry.cache_snapshot with
  | None -> None
  | Some (tools, _, published_at_ms) ->
      if
        (not entry.disabled_by_server)
        && cache_accepts_snapshot entry ~before_stdio_discovery
             ~track_tool_list_changes
        && tools <> []
        && cache_snapshot_fresh ~published_at_ms ~now_ms
        && accepts_tools tools
      then Some entry.last_catalog_generation
      else None

let cache_has_tools entry ~before_stdio_discovery
    ~track_tool_list_changes ~now_ms =
  cache_current_revision_if entry ~before_stdio_discovery
    ~track_tool_list_changes ~now_ms ~accepts_tools:(fun _ -> true)
  <> None

(* optional_startup_deadline: disabled or fresh-accepted
   snapshots use the default deadline; otherwise the
   first caller's deadline is cached per grace value and
   replaced when the grace changes. *)
let cache_optional_startup_deadline entry ~before_stdio_discovery
    ~track_tool_list_changes ~now_ms ~default_deadline_ms ~grace_ms =
  let fresh_accepted =
    match entry.cache_snapshot with
    | Some (_, _, published_at_ms) ->
        cache_accepts_snapshot entry ~before_stdio_discovery
          ~track_tool_list_changes
        && cache_snapshot_fresh ~published_at_ms ~now_ms
    | None -> false
  in
  if entry.disabled_by_server || fresh_accepted then default_deadline_ms
  else
    match entry.optional_deadline with
    | Some (grace, deadline) when grace = grace_ms -> deadline
    | _ ->
        entry.optional_deadline <- Some (grace_ms, default_deadline_ms);
        default_deadline_ms

(* current_catalog_or: disabled or unaccepted snapshots
   return None even with a fallback; an expired accepted
   snapshot falls back to the capture's catalog. *)
let cache_current_catalog_or entry ~before_stdio_discovery
    ~track_tool_list_changes ~now_ms ~fallback =
  if
    entry.disabled_by_server
    || (entry.cache_snapshot <> None
        && not
             (cache_accepts_snapshot entry ~before_stdio_discovery
                ~track_tool_list_changes))
  then None
  else
    match entry.cache_snapshot with
    | Some (tools, meta, published_at_ms)
      when cache_snapshot_fresh ~published_at_ms ~now_ms ->
        Some (tools, meta)
    | _ -> fallback

(* Fetch tickets are generation-numbered from 1. *)
let cache_begin_fetch entry =
  entry.next_fetch_generation <- entry.next_fetch_generation + 1;
  entry.next_fetch_generation

let cache_disable entry =
  entry.disabled_by_server <- true;
  entry.cache_snapshot <- None

(* A modern stdio discovery newer than both generations
   is recorded and clears the optional deadline; older
   or equal tickets are ignored. *)
let cache_record_modern_discovery entry generation =
  if
    generation
    > max entry.last_catalog_generation
        entry.last_modern_discovery_generation
  then (
    entry.last_modern_discovery_generation <- generation;
    entry.optional_deadline <- None)

(* publish_if_newest: disabled entries and stale tickets
   publish nothing; a publish clears the optional
   deadline and strips tool annotations (approval and
   parallelism hints come only from the live connection),
   modelled by the caller passing annotation-free tools
   or the strip flag per tool. *)
let cache_publish_if_newest entry ~generation ~tools ~meta ~now_ms
    ~tool_list_revision =
  if entry.disabled_by_server
     || generation <= entry.last_catalog_generation
  then false
  else (
    entry.last_catalog_generation <- generation;
    entry.optional_deadline <- None;
    entry.cache_snapshot <- Some (tools, meta, now_ms);
    entry.cache_snapshot_revision <- tool_list_revision;
    true)

(* LRU identity: server name + transport fingerprint +
   environment allocation + local stdio fallback cwd.
   Capacity 32, get_or_insert promotes on access. *)
type catalog_identity = {
  identity_server_name : string;
  identity_fingerprint : string;
  identity_environment_id : int option;
  identity_fallback_cwd : string option;
}
let catalog_identity_equal a b =
  a.identity_server_name = b.identity_server_name
  && a.identity_fingerprint = b.identity_fingerprint
  && a.identity_environment_id = b.identity_environment_id
  && a.identity_fallback_cwd = b.identity_fallback_cwd
let catalog_lru_insert entries identity =
  let kept =
    List.filter
      (fun existing -> not (catalog_identity_equal existing identity))
      entries
  in
  let kept =
    if List.length kept >= tool_catalog_cache_capacity then
      match kept with _ :: rest -> rest | [] -> []
    else kept
  in
  kept @ [ identity ]

(* Transport fingerprint: SHA-1 (20 bytes) over the
   credential-policy tag (HTTP only) and the JSON tuple of
   identity fields with header/env maps sorted by key,
   then per env var name plus a hash of its current value
   (host-fallback HTTP and stdio; executor-only HTTP
   hashes names only).  Values are hashed by the host and
   never stored here. *)
let catalog_fingerprint parts =
  Text.sha1_digest (String.concat "" parts)
let credential_policy_tag = function
  | `Host_fallback -> "host-fallback"
  | `Executor_only -> "executor-only"

(* Cacheability vetoes.  HTTP: headers helper present,
   missing connection identity, oauth config, scopes,
   oauth resource, ChatGPT auth without explicit
   authorization, or stored OAuth credentials without
   explicit authorization.  Stdio: discover-local-stdio
   protocol mode, or any remote-source env var.  Other
   transports are never cached. *)
type transport_kind = Transport_stdio | Transport_streamable_http
  | Transport_other
let http_catalog_cacheable ~has_headers_helper ~has_connection_identity
    ~has_oauth_config ~has_scopes ~has_oauth_resource ~chatgpt_auth
    ~explicit_authorization ~stored_oauth_credentials =
  (not has_headers_helper) && has_connection_identity
  && (not has_oauth_config) && (not has_scopes)
  && (not has_oauth_resource)
  && not (chatgpt_auth && not explicit_authorization)
  && not ((not explicit_authorization) && stored_oauth_credentials)
let stdio_catalog_cacheable ~discover_local_stdio ~has_remote_env_var =
  (not discover_local_stdio) && not has_remote_env_var
let transport_catalog_cacheable = function
  | Transport_stdio | Transport_streamable_http -> true
  | Transport_other -> false

(* Fingerprint field inventories, in upstream tuple order. *)
let http_fingerprint_fields =
  [ "url"; "upstream_url"; "bearer_token_env_var"; "http_headers";
    "env_http_headers"; "auth"; "environment_id"; "agent_plugin";
    "preferred_protocol_version"; "elicitation_capability";
    "client_mcp_extensions" ]
let stdio_fingerprint_fields =
  [ "command"; "args"; "env"; "env_vars"; "cwd"; "environment_id";
    "preferred_protocol_version"; "elicitation_capability";
    "client_mcp_extensions" ]

(* ---- env value hash (fix round 10, entry 327) ----

   tool_catalog_cache.rs hashes each env var name into the
   SHA-1 fingerprint, then (host-fallback HTTP and stdio)
   the DefaultHasher finish() of std::env::var_os(name)
   as little-endian bytes.  Encoding chain, verified
   against Rust std/core sources:
   - DefaultHasher::new() is SipHasher13 with keys 0/0;
     its Hasher impl defines NO integer write methods
     (core/hash/sip.rs note), so every write_* is the
     default to_ne_bytes byte stream (little-endian on
     x86_64/aarch64).
   - Option<T> derives Hash; derive(Hash) for enums
     hashes discriminant_value(self), whose type for a
     non-repr enum is isize: None = 0, Some = 1, each
     write_i64 (8 bytes LE).
   - OsString Hash delegates to OsStr, which hashes
     as_encoded_bytes() as [u8]: slice Hash writes the
     length first (usize, write_usize, 8 bytes LE on
     64-bit), then hash_slice bytes verbatim.
   So the hashed byte stream is
     disc_i64_le ++ (len_usize_le ++ value_bytes)?.
   SipHash-1-3 below is copy-style reused from the
   sandbox line's codex_differential_goldens
   siphash13_zero_key (registered overlap, unchanged
   algorithm); the value itself is never stored or
   logged, only its hash enters the fingerprint. *)

let siphash13_zero_key (data : string) : int64 =
  let open Int64 in
  let rotl x b =
    logor (shift_left x b) (shift_right_logical x (64 - b))
  in
  let v0 = ref 0x736f6d6570736575L in
  let v1 = ref 0x646f72616e646f6dL in
  let v2 = ref 0x6c7967656e657261L in
  let v3 = ref 0x7465646279746573L in
  let sipround () =
    v0 := add !v0 !v1;
    v1 := rotl !v1 13;
    v1 := logxor !v1 !v0;
    v0 := rotl !v0 32;
    v2 := add !v2 !v3;
    v3 := rotl !v3 16;
    v3 := logxor !v3 !v2;
    v0 := add !v0 !v3;
    v3 := rotl !v3 21;
    v3 := logxor !v3 !v0;
    v2 := add !v2 !v1;
    v1 := rotl !v1 17;
    v1 := logxor !v1 !v2;
    v2 := rotl !v2 32
  in
  let len = String.length data in
  let rec blocks i =
    if i + 8 <= len then begin
      let m = ref 0L in
      for j = 7 downto 0 do
        m :=
          logor (shift_left !m 8)
            (of_int (Char.code data.[i + j]))
      done;
      v3 := logxor !v3 !m;
      sipround ();
      v0 := logxor !v0 !m;
      blocks (i + 8)
    end
    else i
  in
  let rem_start = blocks 0 in
  let last = ref (shift_left (of_int (len land 0xff)) 56) in
  for j = len - 1 downto rem_start do
    last :=
      logor !last
        (shift_left (of_int (Char.code data.[j]))
           (8 * (j - rem_start)))
  done;
  v3 := logxor !v3 !last;
  sipround ();
  v0 := logxor !v0 !last;
  v2 := logxor !v2 0xffL;
  sipround ();
  sipround ();
  sipround ();
  logxor (logxor !v0 !v1) (logxor !v2 !v3)

let i64_le_bytes value =
  String.init 8 (fun i ->
      Char.chr
        (Int64.to_int
           (Int64.logand
              (Int64.shift_right_logical value (8 * i))
              0xffL)))

(* DefaultHasher finish() over Option<OsString>. *)
let env_value_hash (value : string option) : int64 =
  let stream =
    match value with
    | None -> i64_le_bytes 0L
    | Some bytes ->
        i64_le_bytes 1L
        ^ i64_le_bytes (Int64.of_int (String.length bytes))
        ^ bytes
  in
  siphash13_zero_key stream

(* The exact fingerprint update for one env var:
   name bytes, then (when the value is hashed) the
   8-byte little-endian DefaultHasher finish. *)
let env_var_fingerprint_part ~name ~value ~hash_value =
  if hash_value then
    name ^ i64_le_bytes (env_value_hash value)
  else name
