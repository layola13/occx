(* Completeness deepening round 75 (appserver line, dispatch
   round 74): blocked-arm re-audit plus provider-catalog
   production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive backend/mod.rs cfg(windows)), prepare-install
   windows (2, transitive cfg(windows) mod windows, junction
   test repeats it), process-exec console exit (1, cfg(windows)
   on the test), managed preferences (1, cfg(target_os =
   "macos"), loader inert off macOS), feedback sandbox log (1,
   cfg(target_os = "windows") on test and fn), permission
   validation before provisioning (5, cfg(target_os =
   "windows") on the fn).  All fourteen stay Blocked (13
   windows / 1 macOS); none is fake-converted and the rescan
   criteria in the verdict registry are unchanged.

   Wiring layer: modelProvider/list answered an unconditional
   empty data list with canChangeDefault=false, and
   modelProvider/capabilities/read answered true/true for
   every provider, while their decision cores
   (config_manager_service_model_providers.rs model_provider_list
   / summarize_provider / supported_fields / field_is_writable,
   config_processor.rs model_provider_capabilities_read over
   model-provider capabilities) sat unwired.  Three sibling
   arms silently dropped malformed entries instead of
   rejecting at decode: skills/extraRoots/set (missing or
   non-string roots became an empty registration plus a
   skills/changed broadcast), experimentalFeature/list
   (non-string names, wrong-typed cursor/limit/compact/
   threadId ignored) and experimentalFeature/enablement/set
   (missing enablement or non-bool values became an empty
   success).  Decisions transcribed here, wired fail-closed
   in codex_processors.ml, negative probes resident in
   codex_selftest.ml.  ococ overlap: none (no app-server
   provider-catalog surface in ococ); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/config_manager_service_model_providers.rs", 294);
    ("app-server/src/request_processors/config_processor.rs", 1660);
    ("app-server/src/request_processors/catalog_processor.rs", 0);
    ("model-provider/src/provider.rs", 0);
    ("model-provider/src/amazon_bedrock/mod.rs", 0);
    ("model-provider/src/gcp/mod.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

(* ---- model_provider_list (config_manager_service) ---- *)

(* Local OSS built-ins cannot have configured provider tables;
   openai is always present; requirements allowed_model_providers
   filters the rest; BTreeSet order (sorted, deduplicated). *)
let provider_list_ids ~configured_ids ~allowed =
  let ids =
    List.filter
      (fun id -> id <> "ollama" && id <> "lmstudio")
      configured_ids
    @ [ "openai" ]
  in
  let ids =
    match allowed with
    | None -> ids
    | Some allowed -> List.filter (fun id -> List.mem id allowed) ids
  in
  List.sort_uniq String.compare ids

(* required_model_provider (requirements pin) wins over the
   effective config model_provider, which wins over the
   session default; upstream falls back to openai. *)
let default_provider_id ~pinned ~configured_default ~session_default =
  match pinned with
  | Some id -> id
  | None -> (
      match configured_default with
      | Some id -> id
      | None -> session_default)

(* can_change_default: no requirements pin and a writable user
   layer whose precedence covers the selection layer.  The
   user config.toml is the writable layer here; a pin is the
   only higher-precedence selection this host can observe. *)
let can_change_default ~pinned = pinned = None

(* supported_fields + field_is_writable, collapsed to the
   can_edit verdict: built-ins other than bedrock/gcp expose
   no editable field; bedrock with an auth table exposes
   none; requirements (allowed list present, or a
   requirements model_providers table naming the id) make
   every field read-only. *)
let provider_can_edit ~provider_id ~is_builtin ~has_auth
    ~requirements_restricted =
  if requirements_restricted then false
  else if not is_builtin then true
  else
    match provider_id with
    | "amazon-bedrock" | "amazon-bedrock-runtime" -> not has_auth
    | "gcp" -> true
    | _ -> false

(* has_external_auth: credential-bearing base_url (userinfo or
   query), auth/gateway_oauth/aws/experimental_bearer_token
   tables, requires_openai_auth, or non-empty header/query
   tables.  A reserved built-in display name also counts
   (uses_builtin_auth) and is handled by the caller. *)
let url_has_credentials url =
  let authority =
    match String.index_opt url '/' with
    | _ -> (
        let rest =
          match String.index_opt url ':' with
          | Some i
            when i + 2 < String.length url
                 && String.sub url (i + 1) 2 = "//" ->
              String.sub url (i + 3) (String.length url - i - 3)
          | _ -> url
        in
        match String.index_opt rest '/' with
        | Some i -> String.sub rest 0 i
        | None -> rest)
  in
  String.contains authority '@' || String.contains url '?'

let has_external_auth_fields fields =
  let present key = List.mem_assoc key fields in
  let non_empty_table key =
    match List.assoc_opt key fields with
    | Some (J.Object entries) -> entries <> []
    | _ -> false
  in
  (match List.assoc_opt "base_url" fields with
   | Some (J.String url) -> url_has_credentials url
   | _ -> false)
  || List.exists present
       [ "auth"; "gateway_oauth"; "aws"; "experimental_bearer_token" ]
  || List.assoc_opt "requires_openai_auth" fields = Some (J.Bool true)
  || List.exists non_empty_table
       [ "http_headers"; "env_http_headers"; "query_params" ]

(* ---- model_provider_capabilities_read ---- *)

(* ProviderCapabilities::default is image+web true; the
   bedrock provider disables image generation and enables web
   search only on the Mantle endpoint, GCP disables both. *)
let provider_capabilities provider_id =
  match provider_id with
  | "amazon-bedrock" -> (false, true)
  | "amazon-bedrock-runtime" -> (false, false)
  | "gcp" -> (false, false)
  | _ -> (true, true)

(* ---- strict decode for silently-dropping sibling arms ---- *)

(* SkillsExtraRootsSetParams.extra_roots: Vec<AbsolutePathBuf>,
   required; a missing field or non-string entry rejects
   instead of registering an empty root set. *)
let extra_roots_of_params params =
  match J.find "extraRoots" params with
  | None -> Error "missing field `extraRoots`"
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error "extraRoots" "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error "extraRoots" "a sequence")

(* ExperimentalFeatureListParams: cursor/threadId Option<String>,
   limit Option<u32>, names Option<Vec<String>>, compact bool.
   Wrong types reject; a negative or fractional limit is not
   a u32. *)
let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some n when n >= 0 -> Ok (Some n)
      | _ -> Error (type_error name "u32"))
  | Some _ -> Error (type_error name "u32")

let optional_bool params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a boolean")

let optional_string_list params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error name "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error name "a sequence")

(* ExperimentalFeatureEnablementSetParams.enablement:
   HashMap<String, bool>, required; non-bool values reject
   instead of being dropped from the applied set. *)
let enablement_of_params params =
  match J.find "enablement" params with
  | None -> Error "missing field `enablement`"
  | Some (J.Object fields) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (key, J.Bool value) :: rest -> go ((key, value) :: acc) rest
        | _ :: _ -> Error (type_error "enablement" "a map of booleans")
      in
      go [] fields
  | Some _ -> Error (type_error "enablement" "a map")
