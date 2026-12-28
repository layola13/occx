(* Config origins / effective-config / user-layer write semantics
   (T8 appserver, differential fix round 2): the app-server side of
   config_manager_service.rs (config_read_response, apply_edits)
   and config/src/fingerprint.rs (record_origins,
   version_for_toml), which earlier rounds left as empty origins,
   a typed-prefix-only config object, and version "1" on writes.

   Upstream (openai/codex 52baeae):
   - config_read_response: effective config = packaged defaults
     (config/defaults.toml) merged under the user layer, typed
     Config prefix (v2/config.rs declaration order) plus flattened
     additional keys; allow_login_shell defaults true; origins =
     per-leaf-path ConfigLayerMetadata of the winning layer
     (packaged-defaults origins dropped, excludeOrigins -> {});
     layers high-to-low when includeLayers.
   - fingerprint::version_for_toml: "sha256:" ^ hex(sha256 of the
     compact JSON serialization with all objects sorted).
   - fingerprint::record_origins: tables and arrays recurse
     (array indices are path segments), leaves record
     path.join(".") -> metadata.
   - apply_edits: only the user config path is writable
     ("Only writes to the user config are allowed"),
     expectedVersion mismatch -> ConfigVersionConflict wording,
     profile/profiles legacy writes rejected verbatim, null value
     deletes the key, MergeStrategy::Upsert merges tables.

   Scope note: project/managed/requirements layers and the
   ConfigToml typed re-serialization of nested tables
   (model_providers.* null-field expansion, features default map)
   belong to the config track's loader; this module owns the
   user layer exactly as the app-server observes it, so
   config/read reflects config.toml values and origins even
   before the integrator threads resolved_config through.
   Session/integrator values (resolved_config) still overlay.

   Reuse (iron rule, copy-style): SHA-256 from
   Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex
   (ococ Provider_bedrock shape); Codex_json accessors (ococ
   lib/json.ml shape).  ococ has no TOML config layer stack, so
   the TOML subset parser below is a new write over those
   shapes; it covers the config.toml surface (tables, array
   tables, dotted keys, basic/literal/multiline strings,
   integers, floats, booleans, arrays, inline tables, comments,
   datetimes kept as strings). *)

module J = Codex_json

(* ---------------------------------------------------------------- *)
(* TOML subset parser -> J.t (objects preserve insertion order).     *)
(* ---------------------------------------------------------------- *)

exception Toml_error of string

type parser = { text : string; mutable pos : int }

let peek p =
  if p.pos < String.length p.text then Some p.text.[p.pos] else None

let advance p = p.pos <- p.pos + 1

let starts_with_at p s =
  let n = String.length s in
  p.pos + n <= String.length p.text && String.sub p.text p.pos n = s

let skip_ws p =
  while
    match peek p with Some (' ' | '\t') -> true | _ -> false
  do
    advance p
  done

let skip_ws_comments_newlines p =
  let rec loop () =
    match peek p with
    | Some (' ' | '\t' | '\n' | '\r') ->
        advance p;
        loop ()
    | Some '#' ->
        while
          match peek p with Some '\n' | None -> false | _ -> true
        do
          advance p
        done;
        loop ()
    | _ -> ()
  in
  loop ()

let expect p c =
  match peek p with
  | Some c' when c' = c -> advance p
  | _ -> raise (Toml_error (Printf.sprintf "expected %c at %d" c p.pos))

let parse_basic_string p =
  (* opening quote already consumed; handles """...""" too *)
  let buf = Buffer.create 32 in
  let multiline = starts_with_at p "\"\"" in
  if multiline then begin
    p.pos <- p.pos + 2;
    if peek p = Some '\n' then advance p
  end;
  let rec loop () =
    match peek p with
    | None -> raise (Toml_error "unterminated string")
    | Some '"' when multiline && starts_with_at p "\"\"\"" ->
        p.pos <- p.pos + 3
    | Some '"' when not multiline -> advance p
    | Some '\\' ->
        advance p;
        (match peek p with
        | Some 'n' -> Buffer.add_char buf '\n'; advance p
        | Some 't' -> Buffer.add_char buf '\t'; advance p
        | Some 'r' -> Buffer.add_char buf '\r'; advance p
        | Some 'b' -> Buffer.add_char buf '\b'; advance p
        | Some 'f' -> Buffer.add_char buf '\012'; advance p
        | Some '"' -> Buffer.add_char buf '"'; advance p
        | Some '\\' -> Buffer.add_char buf '\\'; advance p
        | Some ('u' | 'U' as kind) ->
            advance p;
            let digits = if kind = 'u' then 4 else 8 in
            if p.pos + digits > String.length p.text then
              raise (Toml_error "bad unicode escape");
            let hex = String.sub p.text p.pos digits in
            p.pos <- p.pos + digits;
            let cp = int_of_string ("0x" ^ hex) in
            Buffer.add_utf_8_uchar buf (Uchar.of_int cp)
        | Some ('\n' | ' ' | '\t') when multiline ->
            (* line-ending backslash trims following whitespace *)
            skip_ws_comments_newlines p
        | _ -> raise (Toml_error "bad escape"));
        loop ()
    | Some c ->
        Buffer.add_char buf c;
        advance p;
        loop ()
  in
  loop ();
  Buffer.contents buf

let parse_literal_string p =
  let buf = Buffer.create 32 in
  let multiline = starts_with_at p "''" in
  if multiline then begin
    p.pos <- p.pos + 2;
    if peek p = Some '\n' then advance p
  end;
  let rec loop () =
    match peek p with
    | None -> raise (Toml_error "unterminated literal string")
    | Some '\'' when multiline && starts_with_at p "'''" ->
        p.pos <- p.pos + 3
    | Some '\'' when not multiline -> advance p
    | Some c ->
        Buffer.add_char buf c;
        advance p;
        loop ()
  in
  loop ();
  Buffer.contents buf

let is_bare_key_char c =
  (c >= 'A' && c <= 'Z')
  || (c >= 'a' && c <= 'z')
  || (c >= '0' && c <= '9')
  || c = '_' || c = '-'

let parse_key_part p =
  skip_ws p;
  match peek p with
  | Some '"' ->
      advance p;
      parse_basic_string p
  | Some '\'' ->
      advance p;
      parse_literal_string p
  | _ ->
      let start = p.pos in
      while
        match peek p with Some c -> is_bare_key_char c | None -> false
      do
        advance p
      done;
      if p.pos = start then raise (Toml_error "expected key");
      String.sub p.text start (p.pos - start)

let parse_key_path p =
  let rec loop acc =
    let part = parse_key_part p in
    skip_ws p;
    match peek p with
    | Some '.' ->
        advance p;
        loop (part :: acc)
    | _ -> List.rev (part :: acc)
  in
  loop []

let rec parse_value p : J.t =
  skip_ws p;
  match peek p with
  | Some '"' ->
      advance p;
      J.String (parse_basic_string p)
  | Some '\'' ->
      advance p;
      J.String (parse_literal_string p)
  | Some '[' ->
      advance p;
      let rec items acc =
        skip_ws_comments_newlines p;
        match peek p with
        | Some ']' ->
            advance p;
            J.Array (List.rev acc)
        | _ ->
            let value = parse_value p in
            skip_ws_comments_newlines p;
            (match peek p with
            | Some ',' -> advance p
            | Some ']' -> ()
            | _ -> raise (Toml_error "expected , or ] in array"));
            items (value :: acc)
      in
      items []
  | Some '{' ->
      advance p;
      let rec fields acc =
        skip_ws p;
        match peek p with
        | Some '}' ->
            advance p;
            J.Object (List.rev acc)
        | _ ->
            let path = parse_key_path p in
            skip_ws p;
            expect p '=';
            let value = parse_value p in
            let acc = set_path acc path value in
            skip_ws p;
            (match peek p with
            | Some ',' -> advance p
            | Some '}' -> ()
            | _ -> raise (Toml_error "expected , or } in inline table"));
            fields acc
      in
      fields []
  | Some _ ->
      (* bare scalar: bool / number / datetime, to end of token *)
      let start = p.pos in
      while
        match peek p with
        | Some (',' | ']' | '}' | '#' | '\n' | '\r') -> false
        | Some _ -> true
        | None -> false
      do
        advance p
      done;
      let token = String.trim (String.sub p.text start (p.pos - start)) in
      scalar_of_token token
  | None -> raise (Toml_error "expected value")

and scalar_of_token token =
  match token with
  | "true" -> J.Bool true
  | "false" -> J.Bool false
  | _ ->
      let cleaned =
        String.concat "" (String.split_on_char '_' token)
      in
      let is_int =
        let s =
          if
            String.length cleaned > 0
            && (cleaned.[0] = '+' || cleaned.[0] = '-')
          then String.sub cleaned 1 (String.length cleaned - 1)
          else cleaned
        in
        String.length s > 0
        && String.for_all (fun c -> c >= '0' && c <= '9') s
      in
      if is_int then
        (* normalize +/leading zeros the way serde_json prints i64 *)
        match Int64.of_string_opt cleaned with
        | Some n -> J.Number (Int64.to_string n)
        | None -> J.Number cleaned
      else
        match float_of_string_opt cleaned with
        | Some f
          when String.exists
                 (fun c -> c = '.' || c = 'e' || c = 'E')
                 cleaned ->
            (* serde_json prints f64 shortest round-trip; OCaml
               %.17g overprints, so trim to the shortest %.{15,16,17}g
               that round-trips *)
            let rec shortest prec =
              let s = Printf.sprintf "%.*g" prec f in
              if prec >= 17 || float_of_string s = f then s
              else shortest (prec + 1)
            in
            let s = shortest 15 in
            J.Number
              (if String.contains s '.' || String.contains s 'e' then s
               else s ^ ".0")
        | _ ->
            (* datetime and anything else rides as a string; the
               config surface has no datetime leaves *)
            J.String token

and set_path fields path value =
  match path with
  | [] -> fields
  | [ key ] ->
      if List.mem_assoc key fields then
        List.map
          (fun (k, v) -> if k = key then (k, value) else (k, v))
          fields
      else fields @ [ (key, value) ]
  | key :: rest ->
      let child =
        match List.assoc_opt key fields with
        | Some (J.Object child) -> child
        | _ -> []
      in
      set_path fields [ key ] (J.Object (set_path child rest value))

let append_array_table fields path =
  let rec go fields = function
    | [] -> fields
    | [ key ] ->
        let existing =
          match List.assoc_opt key fields with
          | Some (J.Array items) -> items
          | _ -> []
        in
        set_path fields [ key ]
          (J.Array (existing @ [ J.Object [] ]))
    | key :: rest ->
        let child =
          match List.assoc_opt key fields with
          | Some (J.Object child) -> child
          | Some (J.Array items) when items <> [] -> (
              match List.rev items with
              | J.Object last :: _ -> last
              | _ -> [])
          | _ -> []
        in
        set_path fields [ key ] (J.Object (go child rest))
  in
  go fields path

let parse_toml text : (J.t, string) result =
  let p = { text; pos = 0 } in
  try
    let root = ref [] in
    let current = ref [] in
    let rec loop () =
      skip_ws_comments_newlines p;
      match peek p with
      | None -> ()
      | Some '[' ->
          advance p;
          let array_table = peek p = Some '[' in
          if array_table then advance p;
          let path = parse_key_path p in
          skip_ws p;
          expect p ']';
          if array_table then begin
            expect p ']';
            root := append_array_table !root path
          end;
          current := path;
          loop ()
      | Some _ ->
          let path = parse_key_path p in
          skip_ws p;
          expect p '=';
          let value = parse_value p in
          root := set_path !root (!current @ path) value;
          loop ()
    in
    loop ();
    Ok (J.Object !root)
  with Toml_error message -> Error message

(* ---------------------------------------------------------------- *)
(* fingerprint.rs: version_for_toml + record_origins                 *)
(* ---------------------------------------------------------------- *)

let rec sort_all_objects = function
  | J.Object fields ->
      J.Object
        (fields
        |> List.map (fun (k, v) -> (k, sort_all_objects v))
        |> List.sort (fun (a, _) (b, _) -> String.compare a b))
  | J.Array items -> J.Array (List.map sort_all_objects items)
  | other -> other

let version_for_toml value =
  let serialized = J.to_string (sort_all_objects value) in
  "sha256:"
  ^ Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex
      serialized

let user_layer_metadata ~file ~version =
  J.Object
    [
      ( "name",
        J.Object
          [
            ("type", J.String "user");
            ("file", J.String file);
            ("profile", J.Null);
          ] );
      ("version", J.String version);
    ]

(* record_origins: leaves only; empty tables/arrays record
   nothing (upstream recurses and finds no leaf). *)
let origins_of_value ~file ~version value =
  let metadata = user_layer_metadata ~file ~version in
  let acc = ref [] in
  let rec walk path = function
    | J.Object fields ->
        List.iter (fun (k, v) -> walk (path @ [ k ]) v) fields
    | J.Array items ->
        List.iteri
          (fun i v -> walk (path @ [ string_of_int i ]) v)
          items
    | _ ->
        if path <> [] then
          acc := (String.concat "." path, metadata) :: !acc
  in
  walk [] value;
  J.Object (List.sort (fun (a, _) (b, _) -> String.compare a b) !acc)

(* ---------------------------------------------------------------- *)
(* User layer load                                                    *)
(* ---------------------------------------------------------------- *)

type user_layer = { file : string; value : J.t; version : string }

let read_file path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let text = really_input_string ic len in
    close_in ic;
    Some text
  with _ -> None

let load_user_layer ~codex_home : user_layer option =
  let file = Filename.concat codex_home "config.toml" in
  match read_file file with
  | None -> None
  | Some text -> (
      match parse_toml text with
      | Ok value -> Some { file; value; version = version_for_toml value }
      | Error _ -> None)

(* ---------------------------------------------------------------- *)
(* Effective config (config_read_response)                            *)
(* ---------------------------------------------------------------- *)

(* ApiConfig typed prefix, v2/config.rs declaration order. *)
let typed_config_fields =
  [
    "model"; "review_model"; "model_context_window";
    "model_auto_compact_token_limit";
    "model_auto_compact_token_limit_scope"; "model_provider";
    "approval_policy"; "approvals_reviewer"; "sandbox_mode";
    "sandbox_workspace_write"; "forced_chatgpt_workspace_id";
    "forced_login_method"; "web_search"; "tools"; "instructions";
    "developer_instructions"; "compact_prompt";
    "model_reasoning_effort"; "model_reasoning_summary";
    "model_verbosity"; "service_tier"; "analytics"; "apps";
    "browser_use"; "computer_use"; "desktop";
  ]

(* ConfigToml additional fields (config_toml.rs declaration
   order) with their empty-layer serialization: Option fields
   null, map fields {}, shell_environment_policy the all-null
   struct, history the default_history() value. *)
let additional_config_defaults : (string * J.t) list =
  let null = J.Null in
  let empty_obj = J.Object [] in
  [
    ("daybreak", null);
    ("model_post_turn_compact_threshold_percent", null);
    ("auto_review", null);
    ( "shell_environment_policy",
      J.Object
        [
          ("inherit", null);
          ("ignore_default_excludes", null);
          ("exclude", null);
          ("set", null);
          ("include_only", null);
          ("filters", null);
          ("experimental_use_profile", null);
        ] );
    (* allow_login_shell: get_or_insert(true) in
       config_read_response *)
    ("allow_login_shell", J.Bool true);
    ("allow_symlinked_codex_home", null);
    ("default_permissions", null);
    ("permissions", null);
    ("notify", null);
    ("include_permissions_instructions", null);
    ("include_apps_instructions", null);
    ("include_collaboration_mode_instructions", null);
    ("include_environment_context", null);
    ("include_environment_context_time", null);
    ("model_instructions_file", null);
    ("cli_auth_credentials_store", null);
    ("mcp_servers", empty_obj);
    ("mcp_enterprise_managed_auth", null);
    ("mcp_oauth_credentials_store", null);
    ("mcp_oauth_callback_port", null);
    ("mcp_oauth_callback_url", null);
    ("mcp_optional_startup_grace_ms", null);
    ("model_providers", empty_obj);
    ("project_doc_max_bytes", null);
    ("project_doc_fallback_filenames", null);
    ("tool_output_token_limit", null);
    ("background_terminal_max_timeout", null);
    ("thread_unload_delay_secs", null);
    ("js_repl_node_path", null);
    ("js_repl_node_module_dirs", null);
    ("profile", null);
    ("profiles", empty_obj);
    ( "history",
      J.Object
        [ ("persistence", J.String "save-all"); ("max_bytes", null) ] );
    ("rollout_trace", null);
    ("sqlite_home", null);
    ("log_dir", null);
    ("file_opener", null);
    ("tui", null);
    ("hide_agent_reasoning", null);
    ("show_raw_agent_reasoning", null);
    ("plan_mode_reasoning_effort", null);
    ("model_catalog_json", null);
    ("personality", null);
    ("chatgpt_base_url", null);
    ("apps_mcp_product_sku", null);
    ("responses", null);
    ("responses_api_metadata", null);
    ("orchestrator", null);
    ("cloud", null);
    ("openai_base_url", null);
    ("audio", null);
    ("experimental_realtime_ws_base_url", null);
    ("experimental_realtime_webrtc_call_base_url", null);
    ("experimental_realtime_ws_model", null);
    ("realtime", null);
    ("experimental_realtime_ws_backend_prompt", null);
    ("experimental_realtime_ws_startup_context", null);
    ("experimental_realtime_start_instructions", null);
    ("experimental_thread_store_endpoint", null);
    ("experimental_thread_store", null);
    ("projects", null);
    ("tool_suggest", null);
    ("code_mode", null);
    ("agents", null);
    ("goals", null);
    ("memories", null);
    ("skills", null);
    ("hooks", null);
    ("plugins", empty_obj);
    ("marketplaces", empty_obj);
    ("features", null);
    ("suppress_unstable_features_warning", null);
    ("ghost_snapshot", null);
    ("project_root_markers", null);
    ("check_for_update_on_startup", null);
    ("disable_paste_burst", null);
    ("feedback", null);
    ("otel", null);
    ("windows", null);
    ("notice", null);
    ("experimental_compact_prompt_file", null);
    ("experimental_use_unified_exec_tool", null);
    ("oss_provider", null);
  ]

(* config/defaults.toml (packaged defaults layer), verbatim.
   Its origins are dropped upstream, so it contributes values
   only. *)
let packaged_defaults : (string * J.t) list =
  [
    ("include_permissions_instructions", J.Bool true);
    ("include_apps_instructions", J.Bool true);
    ("include_collaboration_mode_instructions", J.Bool true);
    ("include_environment_context", J.Bool true);
    ("include_environment_context_time", J.Bool true);
    ("cli_auth_credentials_store", J.String "file");
    ("mcp_oauth_credentials_store", J.String "auto");
    ("project_doc_max_bytes", J.int 32768);
    ("project_doc_fallback_filenames", J.Array []);
    ("background_terminal_max_timeout", J.int 300000);
    ("file_opener", J.String "vscode");
    ("hide_agent_reasoning", J.Bool false);
    ("chatgpt_base_url", J.String "https://chatgpt.com/backend-api/");
    ("project_root_markers", J.Array [ J.String ".git" ]);
    ( "history",
      J.Object
        [
          ("persistence", J.String "save-all");
          ("max_bytes", J.Null);
        ] );
  ]

let merge_tables base overlay =
  (* deep merge for tables, overlay wins on leaves (config layer
     merge semantics for the user-over-packaged step) *)
  let rec merge a b =
    match (a, b) with
    | J.Object fa, J.Object fb ->
        let merged =
          List.map
            (fun (k, v) ->
              ( k,
                match List.assoc_opt k fb with
                | Some overlay_v -> merge v overlay_v
                | None -> v ))
            fa
        in
        J.Object
          (merged
          @ List.filter (fun (k, _) -> not (List.mem_assoc k fa)) fb)
    | _, overlay -> overlay
  in
  merge base overlay

(* Effective config object: typed prefix in declaration order,
   then additional keys sorted (upstream additional is a
   HashMap, order unspecified).  [session_values] are the
   entry-resolved values (model/provider/approval/sandbox);
   the user layer wins over them for keys it sets, matching
   config_read reading the layers rather than session state,
   except approval/sandbox session overrides applied by the
   integrator are already reflected in session_values when the
   user layer is silent.  [resolved] is the integrator-supplied
   resolved_config overlay (config track), highest precedence. *)
let effective_config ~runtime_enablement ~user ~session_values
    ~resolved =
  let user_fields =
    match user with Some (J.Object fields) -> fields | _ -> []
  in
  let value_of key =
    let from_resolved =
      match resolved with
      | Some (J.Object fields) -> List.assoc_opt key fields
      | _ -> None
    in
    match from_resolved with
    | Some _ as found -> found
    | None -> (
        match List.assoc_opt key user_fields with
        | Some _ as found -> found
        | None -> (
            match List.assoc_opt key packaged_defaults with
            | Some _ as found -> found
            | None -> List.assoc_opt key session_values))
  in
  let typed =
    List.map
      (fun field ->
        ( field,
          Option.value (value_of field) ~default:J.Null ))
      typed_config_fields
  in
  let additional_keys =
    let known =
      typed_config_fields
      @ List.map fst additional_config_defaults
    in
    let extra_user =
      List.filter_map
        (fun (k, _) -> if List.mem k known then None else Some k)
        user_fields
    in
    List.sort String.compare
      (List.map fst additional_config_defaults @ extra_user)
  in
  (* config_processor read: SUPPORTED_EXPERIMENTAL_FEATURE_
     ENABLEMENT (19 keys verbatim) injected into
     config.additional.features with the resolved enabled value
     (user [features] override, else runtime enablement, else
     registry default from
     codex_appserver_catalog_registry). *)
  let supported_feature_enablement =
    [
      "api_key_cyber_access_programs";
      "api_key_model_discovery";
      "auth_elicitation";
      "background_paginated_rollout_migration";
      "codex_apps_mcp_2026_07_28";
      "daybreak_program_propagation";
      "mcp_2026_07_28";
      "mcp_connection_sharing";
      "mcp_lazy_stdio_startup";
      "mcp_shared_repl_cwd";
      "memories";
      "mentions_v2";
      "realtime_frames_local";
      "remote_control";
      "remote_plugin";
      "chatgpt_account_switching";
      "tool_suggest";
      "truncate_mcp_arguments";
      "windows_sandbox_service";
    ]
  in
  let features_value user_features =
    let user_fields =
      match user_features with
      | Some (J.Object fields) -> fields
      | _ -> []
    in
    let injected =
      List.filter_map
        (fun key ->
          match
            List.find_opt
              (fun (spec :
                     Codex_appserver_catalog_registry.feature_spec) ->
                spec.key = key)
              Codex_appserver_catalog_registry.features
          with
          | None -> None
          | Some spec ->
              (* explicit user config wins over runtime
                 enablement, which fills unset supported keys
                 (config_processor read materialization) *)
              let enabled =
                match List.assoc_opt key user_fields with
                | Some (J.Bool b) -> b
                | Some (J.Object fields) -> (
                    match List.assoc_opt "enabled" fields with
                    | Some (J.Bool b) -> b
                    | _ -> spec.default_enabled)
                | _ -> (
                    match List.assoc_opt key runtime_enablement with
                    | Some b -> b
                    | None -> spec.default_enabled)
              in
              Some (key, J.Bool enabled))
        supported_feature_enablement
    in
    J.Object
      (List.filter
         (fun (k, _) -> not (List.mem_assoc k injected))
         user_fields
       @ injected)
  in
  let additional =
    List.map
      (fun key ->
        let default =
          Option.value
            (List.assoc_opt key additional_config_defaults)
            ~default:J.Null
        in
        let value =
          match value_of key with
          | Some v -> (
              (* nested struct defaults (history,
                 shell_environment_policy) deep-merge so a
                 partial user table keeps default siblings *)
              match (default, v) with
              | J.Object _, J.Object _ -> merge_tables default v
              | _ -> v)
          | None -> default
        in
        ( key,
          if key = "features" then features_value (value_of key)
          else if key = "model_providers" then
            (* ModelProviderInfo typed expansion
               (model-provider-info/src/lib.rs declaration order;
               Option fields null, bool fields false, wire_api
               default "responses") *)
            match value with
            | J.Object providers ->
                J.Object
                  (List.map
                     (fun (provider_id, provider) ->
                       let fields =
                         match provider with
                         | J.Object fields -> fields
                         | _ -> []
                       in
                       let field name default =
                         ( name,
                           Option.value (List.assoc_opt name fields)
                             ~default )
                       in
                       ( provider_id,
                         J.Object
                           [
                             field "name" (J.String provider_id);
                             field "base_url" J.Null;
                             field "model_catalog_url" J.Null;
                             field "usage_url" J.Null;
                             field "env_key" J.Null;
                             field "env_key_instructions" J.Null;
                             field "experimental_bearer_token" J.Null;
                             field "auth" J.Null;
                             field "gateway_oauth" J.Null;
                             field "aws" J.Null;
                             field "project_id" J.Null;
                             field "location" J.Null;
                             field "credential_file" J.Null;
                             field "wire_api" (J.String "responses");
                             field "capabilities" J.Null;
                             field "query_params" J.Null;
                             field "http_headers" J.Null;
                             field "env_http_headers" J.Null;
                             field "request_max_retries" J.Null;
                             field "stream_max_retries" J.Null;
                             field "stream_idle_timeout_ms" J.Null;
                             field "websocket_connect_timeout_ms" J.Null;
                             field "requires_openai_auth" (J.Bool false);
                             field "supports_websockets" (J.Bool false);
                             field "supports_standalone_web_search"
                               (J.Bool false);
                           ] ))
                     providers)
            | other -> other
          else value ))
      additional_keys
  in
  J.Object (typed @ additional)

(* layers high-to-low (packaged defaults filtered out upstream):
   the user layer only, in this module's scope. *)
let layers_json (layer : user_layer option) =
  match layer with
  | None -> J.Array []
  | Some layer ->
      J.Array
        [
          J.Object
            [
              ( "name",
                J.Object
                  [
                    ("type", J.String "user");
                    ("file", J.String layer.file);
                    ("profile", J.Null);
                  ] );
              ("version", J.String layer.version);
              ("config", layer.value);
            ];
        ]

(* ---------------------------------------------------------------- *)
(* apply_edits: persist user-layer edits to config.toml               *)
(* ---------------------------------------------------------------- *)

type write_error = { code : string; message : string }

(* TOML bare keys are [A-Za-z0-9_-]+; anything else
   (the arbitrary_precision private-number key, dotted
   or spaced keys) renders quoted so the written file
   re-parses instead of being dropped on the next load. *)
let rec toml_key key =
  let bare =
    String.length key > 0
    && String.for_all
         (fun c ->
           (c >= 'A' && c <= 'Z')
           || (c >= 'a' && c <= 'z')
           || (c >= '0' && c <= '9')
           || c = '_' || c = '-')
         key
  in
  if bare then key else toml_string key

(* TOML basic-string rendering (unit round 19): UTF-8
   bytes pass through verbatim (upstream toml_edit
   writes the string as-is); only quote, backslash and
   control characters escape, as TOML escapes -- the
   previous OCaml %S form wrote non-ASCII/control
   bytes as octal escapes, which is not valid TOML
   and lost the value on the next load. *)
and toml_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\012' -> Buffer.add_string buf "\\f"
      | '\r' -> Buffer.add_string buf "\\r"
      | c when Char.code c < 0x20 || Char.code c = 0x7F ->
          Buffer.add_string buf (Printf.sprintf "\\u%04X" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let toml_of_json_value value =
  let rec render = function
    | J.String s -> toml_string s
    | J.Bool b -> string_of_bool b
    | J.Number n -> n
    | J.Null -> "null"
    | J.Array items ->
        "[" ^ String.concat ", " (List.map render items) ^ "]"
    | J.Object fields ->
        "{"
        ^ String.concat ", "
            (List.map
               (fun (k, v) -> toml_key k ^ " = " ^ render v)
               fields)
        ^ "}"
  in
  render value

(* Render a parsed TOML value back to config.toml text: scalar
   keys first, then tables, recursively (toml_edit preserves
   formatting upstream; the persisted value, not the bytes, is
   what version/origins observe). *)
let render_toml value =
  let buf = Buffer.create 256 in
  let rec emit_table path fields =
    let scalars, tables =
      List.partition
        (fun (_, v) ->
          match v with J.Object _ -> false | _ -> true)
        fields
    in
    (* intermediate tables with only child tables get no header
       of their own, matching the written form *)
    if path <> [] && (scalars <> [] || tables = []) then begin
      Buffer.add_string buf
        ("[" ^ String.concat "." (List.map toml_key path) ^ "]\n")
    end;
    List.iter
      (fun (k, v) ->
        Buffer.add_string buf
          (toml_key k ^ " = " ^ toml_of_json_value v ^ "\n"))
      scalars;
    List.iter
      (fun (k, v) ->
        match v with
        | J.Object child ->
            Buffer.add_char buf '\n';
            emit_table (path @ [ k ]) child
        | _ -> ())
      tables
  in
  (match value with
  | J.Object fields -> emit_table [] fields
  | _ -> ());
  Buffer.contents buf

let split_key_path key_path =
  (* writable_key_path: dotted segments; quoted segments keep
     their dots (shell_environment_policy filter patterns) *)
  let rec loop acc i =
    if i >= String.length key_path then List.rev acc
    else if key_path.[i] = '.' then loop acc (i + 1)
    else if key_path.[i] = '"' || key_path.[i] = '\'' then begin
      let quote = key_path.[i] in
      let j = ref (i + 1) in
      while !j < String.length key_path && key_path.[!j] <> quote do
        incr j
      done;
      let segment = String.sub key_path (i + 1) (!j - i - 1) in
      loop (segment :: acc) (!j + 1)
    end
    else begin
      let j = ref i in
      while !j < String.length key_path && key_path.[!j] <> '.' do
        incr j
      done;
      loop (String.sub key_path i (!j - i) :: acc) !j
    end
  in
  loop [] 0

let rec delete_path fields = function
  | [] -> fields
  | [ key ] -> List.filter (fun (k, _) -> k <> key) fields
  | key :: rest -> (
      match List.assoc_opt key fields with
      | Some (J.Object child) ->
          set_path fields [ key ]
            (J.Object (delete_path child rest))
      | _ -> fields)

type edit = {
  key_path : string;
  value : J.t;
  merge_strategy : string; (* "replace" | "upsert" *)
}

(* Returns the ConfigWriteResponse fields on success. *)
let apply_edits ~codex_home ~file_path ~expected_version edits :
    (J.t, write_error) result =
  let allowed = Filename.concat codex_home "config.toml" in
  match file_path with
  | Some path when path <> allowed ->
      Error
        {
          code = "configLayerReadonly";
          message = "Only writes to the user config are allowed";
        }
  | _ -> (
      let layer = load_user_layer ~codex_home in
      let current_value, current_version =
        match layer with
        | Some layer -> (layer.value, layer.version)
        | None ->
            let empty = J.Object [] in
            (empty, version_for_toml empty)
      in
      match expected_version with
      | Some expected when expected <> current_version ->
          Error
            {
              code = "configVersionConflict";
              message =
                "Configuration was modified since last read. Fetch \
                 latest version and retry.";
            }
      | _ -> (
          (* ConfigToml typed validation (config_manager_service
             apply_edits re-parses the merged document): a typed
             key with a wrong-typed value is rejected with the
             serde wording and the key path, configValidationError *)
          let typed_string_keys =
            [
              "model"; "review_model"; "model_provider";
              "approval_policy"; "approvals_reviewer";
              "sandbox_mode"; "forced_chatgpt_workspace_id";
              "forced_login_method"; "web_search"; "instructions";
              "developer_instructions"; "compact_prompt";
              "model_reasoning_effort"; "model_reasoning_summary";
              "model_verbosity"; "service_tier";
              "model_auto_compact_token_limit_scope";
              "default_permissions"; "model_instructions_file";
              "cli_auth_credentials_store"; "mcp_oauth_callback_url";
              "sqlite_home"; "log_dir"; "file_opener"; "personality";
              "chatgpt_base_url"; "openai_base_url";
              "plan_mode_reasoning_effort"; "model_catalog_json";
            ]
          in
          let typed_bool_keys =
            [
              "allow_login_shell"; "allow_symlinked_codex_home";
              "include_permissions_instructions";
              "include_apps_instructions";
              "include_collaboration_mode_instructions";
              "include_environment_context";
              "include_environment_context_time";
              "hide_agent_reasoning"; "show_raw_agent_reasoning";
            ]
          in
          let typed_int_keys =
            [
              "model_context_window";
              "model_auto_compact_token_limit";
              "mcp_oauth_callback_port"; "mcp_optional_startup_grace_ms";
              "project_doc_max_bytes"; "tool_output_token_limit";
              "background_terminal_max_timeout";
              "thread_unload_delay_secs";
              "model_post_turn_compact_threshold_percent";
            ]
          in
          let serde_type_name = function
            | J.String value -> Printf.sprintf "string %S" value
            | J.Bool value ->
                Printf.sprintf "boolean `%s`" (string_of_bool value)
            | J.Number n ->
                if String.contains n '.' || String.contains n 'e'
                   || String.contains n 'E'
                then Printf.sprintf "floating point `%s`" n
                else Printf.sprintf "integer `%s`" n
            | J.Array _ -> "sequence"
            | J.Object _ -> "map"
            | J.Null -> "null"
          in
          let validate_typed edit segments =
            match segments with
            | [ key ] when List.mem key typed_string_keys -> (
                match edit.value with
                | J.String _ | J.Null -> Ok segments
                | value ->
                    Error
                      {
                        code = "configValidationError";
                        message =
                          Printf.sprintf
                            "Invalid configuration: invalid type: \
                             %s, expected a string\nin `%s`\n"
                            (serde_type_name value) key;
                      })
            | [ key ] when List.mem key typed_bool_keys -> (
                match edit.value with
                | J.Bool _ | J.Null -> Ok segments
                | value ->
                    Error
                      {
                        code = "configValidationError";
                        message =
                          Printf.sprintf
                            "Invalid configuration: invalid type: \
                             %s, expected a boolean\nin `%s`\n"
                            (serde_type_name value) key;
                      })
            | [ key ] when List.mem key typed_int_keys -> (
                match edit.value with
                | J.Number _ | J.Null -> Ok segments
                | value ->
                    Error
                      {
                        code = "configValidationError";
                        message =
                          Printf.sprintf
                            "Invalid configuration: invalid type: \
                             %s, expected i64\nin `%s`\n"
                            (serde_type_name value) key;
                      })
            | _ -> Ok segments
          in
          let validate edit =
            let segments = split_key_path edit.key_path in
            if edit.value = J.Null then Ok segments
            else
              match validate_typed edit segments with
              | Error _ as e -> e
              | Ok segments -> (
              match segments with
              | [ "profile" ] ->
                  Error
                    {
                      code = "configValidationError";
                      message =
                        "`profile` is a legacy config selector and \
                         can no longer be written; use `--profile \
                         <name>` with `<name>.config.toml` instead";
                    }
              | "profiles" :: _ ->
                  Error
                    {
                      code = "configValidationError";
                      message =
                        "`profiles` contains legacy config profile \
                         tables and can no longer be written; use \
                         `--profile <name>` with \
                         `<name>.config.toml` instead";
                    }
              | _ -> Ok segments)
          in
          let rec apply value = function
            | [] -> Ok value
            | edit :: rest -> (
                match validate edit with
                | Error _ as e -> e
                | Ok segments ->
                    let fields =
                      match value with
                      | J.Object fields -> fields
                      | _ -> []
                    in
                    let next =
                      if edit.value = J.Null then
                        J.Object (delete_path fields segments)
                      else if edit.merge_strategy = "upsert" then
                        let existing =
                          let rec dig fields = function
                            | [] -> Some (J.Object fields)
                            | key :: rest -> (
                                match List.assoc_opt key fields with
                                | Some (J.Object child) ->
                                    dig child rest
                                | Some other when rest = [] ->
                                    Some other
                                | _ -> None)
                          in
                          dig fields segments
                        in
                        let merged =
                          match existing with
                          | Some existing ->
                              merge_tables existing edit.value
                          | None -> edit.value
                        in
                        J.Object (set_path fields segments merged)
                      else
                        J.Object
                          (set_path fields segments edit.value)
                    in
                    apply next rest)
          in
          match apply current_value edits with
          | Error _ as e -> e
          | Ok next_value -> (
              try
                let oc = open_out_bin allowed in
                output_string oc (render_toml next_value);
                close_out oc;
                Ok
                  (J.Object
                     [
                       ("status", J.String "ok");
                       ( "version",
                         J.String (version_for_toml next_value) );
                       ("filePath", J.String allowed);
                       ("overriddenMetadata", J.Null);
                     ])
              with Sys_error message ->
                Error
                  { code = "configValidationError"; message })))
