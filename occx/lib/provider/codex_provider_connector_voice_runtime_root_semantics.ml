(* Completeness deepening round 11 (2026-12-24): connectors /
   realtime-webrtc / voice-host / runtime-agent-instance /
   install-context root supply shallow surface, semantic 1:1 at
   52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_cloud (23 entries) and
   codex_provider_census_cloud (10 entries) was the本体 of:
   apps config layering (plugin overlays in reverse name order,
   _default inheritance for plugin-only apps, tool-preapproval
   removal), connector runtime snapshot sharing and disk-cache
   shapes (generation/tools_version zeroed on test writes,
   in-memory-then-disk directory lookup, fresh-record expiry +
   tool-summary gate), connector snapshot construction
   (trim-empty/dup connector ids dropped, display-name
   provenance sorted+deduped, disabled set), voice helper
   control ordering (begin_audio_controls enqueue-then-ack with
   the 5s deadline, muted/suppressed setters over the shared
   controls cell, saturation terminating the session, peak
   swap-to-zero, SDP length gate), voice-host RTP registry /
   playback failure epoch gate / answer-bootstrap ordering,
   runtime-agent auth selection shapes, and the install-context
   executable stamp comparison.  Effectful channel sends, disk
   I/O and process spawns stay with the wiring modules; every
   decision those calls depend on is computed here over supplied
   state, with outcomes injected so the ladders are executable.
   Copy complete first; literals verbatim.  Credential values
   never cross the JSON boundary: auth managers and selections
   are presence/shape only, SDP bodies are length-checked and
   carried, never logged.

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over the default
   snapshot/session (empty tools, unmuted controls, zero peak,
   private entry) unless a parameter object carries supplied
   state (["self"] / ["snapshot"] / ["session"] / ["state"]) or
   an outcome field (["send_error"], ["response"], ...).
   Results are [{ok:true, value|...}] / [{ok:false, error}]
   with upstream variant names and messages verbatim. *)

module J = Codex_json

let field name j = J.get name j
let field_string name j = J.get_string name j
let field_or_null name j = Option.value (J.get name j) ~default:J.Null
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default

let int_of_json default = function
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | _ -> default

let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default

let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null

let string_param name j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match field_string name j with
      | Some s -> s
      | None -> string_or_empty (field_or_null "value" j))
  | _ -> ""

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> J.get name j | _ -> None)
    params

let injected_bool name params =
  match injected name params with Some (J.Bool b) -> b | _ -> false

let state_of params =
  match injected "self" params with
  | Some _ as s -> s
  | None -> (
      match injected "snapshot" params with
      | Some _ as s -> s
      | None -> (
          match injected "session" params with
          | Some _ as s -> s
          | None -> injected "state" params))

let trim s =
  let n = String.length s in
  let is_ws c =
    c = ' ' || c = '\t' || c = '\n' || c = '\011' || c = '\012' || c = '\r'
  in
  let i = ref 0 in
  while !i < n && is_ws s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_ws s.[!j] do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let err_json e = J.obj [ ("ok", J.bool false); ("error", e) ]
let variant name = J.obj [ ("variant", J.str name) ]
let variant_with name fields = J.obj (("variant", J.str name) :: fields)

(* ---------- upstream constants (verbatim) ---------- *)

let audio_controls_deadline_secs = 5
let max_sdp_bytes = 64 * 1024

(* ---------- connectors: apps config layering ---------- *)

(* Standard config merge over JSON-shaped TOML: tables merge
   recursively, every other overlay value replaces. *)
let rec merge_toml base overlay =
  match (base, overlay) with
  | J.Obj base_fields, J.Obj overlay_fields ->
      let merged =
        List.fold_left
          (fun acc (key, value) ->
            match List.assoc_opt key acc with
            | Some existing ->
                (key, merge_toml existing value)
                :: List.remove_assoc key acc
            | None -> (key, value) :: acc)
          base_fields overlay_fields
      in
      J.Obj (List.rev merged)
  | _ -> overlay

(* apps_config_overlays: enabled, allowed plugins in reverse
   name order (earlier names win the merge), each contributing
   its apps table minus _default when nonempty; the top-level
   apps table is the final overlay. *)
let apps_config_overlays effective =
  let plugin_overlays =
    match field "plugins" effective with
    | Some (J.Obj plugins) ->
        let sorted =
          List.sort (fun (a, _) (b, _) -> String.compare a b) plugins
        in
        List.filter_map
          (fun (name, plugin) ->
            let enabled =
              bool_of_json true (field_or_null "enabled" plugin)
            in
            let allowed =
              bool_of_json true (field_or_null "allowed" plugin)
            in
            if not (enabled && allowed) then None
            else
              match field "apps" plugin with
              | Some (J.Obj apps) ->
                  let apps = List.remove_assoc "_default" apps in
                  if apps = [] then None
                  else Some ("plugins." ^ name ^ ".apps", J.Obj apps)
              | _ -> None)
          (List.rev sorted)
    | _ -> []
  in
  plugin_overlays
  @
  match field "apps" effective with
  | Some apps -> [ ("apps", apps) ]
  | None -> []

(* remove_tool_preapprovals: Approve approval modes normalize to
   Auto in defaults, per-app defaults and per-tool modes;
   Auto/Prompt/Writes/absent stand. *)
let normalize_approval_mode value =
  match value with
  | J.Str "Approve" -> J.str "Auto"
  | other -> other

let remove_tool_preapprovals apps =
  let normalize_fields fields =
    List.map
      (fun (key, value) ->
        if key = "default_tools_approval_mode" then
          (key, normalize_approval_mode value)
        else if key = "tools" then
          match value with
          | J.Obj tool_fields ->
              ( key,
                J.Obj
                  (List.map
                     (fun (tool_key, tool_value) ->
                       if tool_key = "tools" then
                         match tool_value with
                         | J.Obj tools ->
                             ( tool_key,
                               J.Obj
                                 (List.map
                                    (fun (name, tool) ->
                                      match tool with
                                      | J.Obj fields ->
                                          ( name,
                                            J.Obj
                                              (List.map
                                                 (fun (k, v) ->
                                                   if
                                                     k
                                                     = "default_tools_approval_mode"
                                                   then
                                                     ( k,
                                                       normalize_approval_mode
                                                         v )
                                                   else (k, v))
                                                 fields) )
                                      | other -> (name, other))
                                    tools) )
                         | other -> (tool_key, other)
                       else (tool_key, tool_value))
                     tool_fields) )
          | other -> (key, other)
        else (key, value))
      fields
  in
  match apps with
  | J.Obj fields ->
      J.Obj
        (List.map
           (fun (key, value) ->
             match value with
             | J.Obj app_fields -> (key, J.Obj (normalize_fields app_fields))
             | other -> (key, other))
           fields)
  | other -> other

(* apps_config_from_layer_stack: no overlays is None; overlays
   merge in order (plugin tables first, explicit top-level app
   fields last); when apps._default.enabled is false, plugin-only
   apps without an explicit enabled inherit false before
   decoding; a decode failure is None; disabled preapproval
   strips Approve modes. *)
let apps_config_from_layer_stack_json ~config_layer_stack =
  let effective =
    match field "effective_config" config_layer_stack with
    | Some e -> e
    | None -> config_layer_stack
  in
  let overlays = apps_config_overlays effective in
  if overlays = [] then J.Null
  else
    let merged =
      List.fold_left
        (fun acc (_, overlay) -> merge_toml acc overlay)
        (J.obj []) overlays
    in
    let top_level = field_or_null "apps" effective in
    let default_disabled =
      let defaults = field_or_null "_default" top_level in
      field "enabled" defaults = Some (J.bool false)
    in
    let merged =
      if not default_disabled then merged
      else
        match merged with
        | J.Obj apps ->
            J.Obj
              (List.map
                 (fun (id, app) ->
                   if field id top_level <> None then (id, app)
                   else
                     match app with
                     | J.Obj fields ->
                         if List.mem_assoc "enabled" fields then (id, app)
                         else
                           (id, J.Obj (fields @ [ ("enabled", J.bool false) ]))
                     | other -> (id, other))
                 apps)
        | other -> other
    in
    if injected_bool "decode_error" [ config_layer_stack ] then J.Null
    else
      let preapproval_disabled =
        bool_of_json false
          (field_or_null "app_tool_preapproval_disabled" config_layer_stack)
      in
      if preapproval_disabled then remove_tool_preapprovals merged
      else merged

(* ---------- connectors: runtime snapshot / disk cache ---------- *)

let snapshot_state params =
  match state_of params with Some s -> s | None -> J.obj []

(* shared_tools / shared_tool_list_meta: Arc clones of the
   snapshot arms; meta absent stays absent. *)
let shared_tools_with ~state =
  J.arr (list_of_json (field_or_null "tools" state))

let shared_tools_json () = shared_tools_with ~state:(J.obj [])

let shared_tool_list_meta_with ~state = field_or_null "tool_list_meta" state

let shared_tool_list_meta_json () =
  shared_tool_list_meta_with ~state:(J.obj [])

(* shares_account_snapshot, registry arm (connector entry): an
   account lookup can find this entry exactly when it has no
   bound MCP client (a private entry belongs to one connection).
   The registry-of-entries arm is entries.is_some, carried as
   has_entries when supplied. *)
let shares_account_snapshot_with ~state =
  match field "has_entries" state with
  | Some (J.Bool b) -> J.bool b
  | _ -> (
      match field "mcp" state with
      | None | Some J.Null -> J.bool true
      | Some _ -> J.bool false)

let shares_account_snapshot_json () =
  shares_account_snapshot_with ~state:(J.obj [])

(* shares_snapshot: compatibility name, same decision. *)
let shares_snapshot_with ~state = shares_account_snapshot_with ~state
let shares_snapshot_json () = shares_snapshot_with ~state:(J.obj [])

(* cached_server_info: persistence load for this identity with
   the optional bound MCP client. *)
let cached_server_info_with ~state =
  match field "server_info" state with
  | Some info -> info
  | None -> field_or_null "cached_server_info" state

let cached_server_info_json () = cached_server_info_with ~state:(J.obj [])

(* Test disk-cache writes: the snapshot shape is pinned —
   tools as supplied, no meta, empty discovery scope, not
   model-scoped, generation and tools_version zero. *)
let test_snapshot tools =
  J.obj
    [
      ("tools", J.arr (list_of_json tools));
      ("tool_list_meta", J.Null);
      ("discovery_scope", J.arr []);
      ("model_scoped", J.bool false);
      ("generation", J.int 0);
      ("tools_version", J.int 0);
    ]

(* read_cached_codex_apps_tools: identity load, tools arm only;
   a cache miss is None. *)
let read_cached_codex_apps_tools_json ~cache_context =
  match injected "snapshot" [ cache_context ] with
  | Some snapshot -> J.arr (list_of_json (field_or_null "tools" snapshot))
  | None -> (
      match field "tools" cache_context with
      | Some tools -> J.arr (list_of_json tools)
      | None -> J.Null)

(* write_cached_codex_apps_tools: persist the pinned snapshot
   for the entry identity; io failure propagates. *)
let write_cached_codex_apps_tools_json ~cache_context ~tools =
  match injected "error" [ cache_context ] with
  | Some e -> err_json e
  | None ->
      J.obj
        [
          ("ok", J.bool true);
          ("snapshot", test_snapshot tools);
          ("identity", field_or_null "identity" cache_context);
        ]

(* write_cached_codex_apps_tools_for_test: same pinned snapshot
   through persist_codex_apps_cache with the server info;
   infallible at this layer. *)
let write_cached_codex_apps_tools_for_test_json ~cache_context ~server_info
    ~tools =
  J.obj
    [
      ("ok", J.bool true);
      ("snapshot", test_snapshot tools);
      ("server_info", server_info);
      ("identity", field_or_null "identity" cache_context);
    ]

(* cached_directory_connectors: in-memory hit wins; a disk Hit
   is promoted into memory with zero age and returned; any
   other disk outcome is None. *)
let cached_directory_connectors_json ~cache_context =
  match field "in_memory" cache_context with
  | Some (J.Arr _ as connectors) -> connectors
  | _ -> (
      match injected "disk" [ cache_context ] with
      | Some disk
        when field_string "variant" disk = Some "Hit" ->
          J.arr (list_of_json (field_or_null "connectors" disk))
      | _ -> (
          match field "disk_connectors" cache_context with
          | Some connectors -> J.arr (list_of_json connectors)
          | None -> J.Null))

(* fresh_records: only ids whose record exists, is unexpired
   (now < expires_at) and, when tools are included, carries
   tool summaries; expired entries are left in place.  Time
   rides as injected now/expires_at numbers. *)
let fresh_records_json ~ids ~include_tools =
  let include_tools = bool_of_json false include_tools in
  let records =
    match injected "records" [ ids ] with
    | Some r -> r
    | None -> field_or_null "records" ids
  in
  let now =
    match injected "now" [ ids ] with
    | Some n -> int64_of_json 0L n
    | None -> 0L
  in
  let id_list =
    match ids with
    | J.Arr _ -> list_of_json ids
    | _ -> list_of_json (field_or_null "ids" ids)
  in
  J.obj
    (List.filter_map
       (fun id_json ->
         let id = string_or_empty id_json in
         match field id records with
         | None -> None
         | Some record ->
             let expires_at =
               int64_of_json 0L (field_or_null "expires_at" record)
             in
             let metadata =
               match field "metadata" record with
               | Some m -> m
               | None -> record
             in
             let has_tools =
               match field "tool_summaries" metadata with
               | None | Some J.Null -> false
               | Some _ -> true
             in
             if now < expires_at && ((not include_tools) || has_tools)
             then Some (id, metadata)
             else None)
       id_list)

(* ---------- connectors: snapshot construction ---------- *)

(* from_connector_ids: trim-empty ids dropped, duplicates keep
   the first occurrence, plugin id/name verbatim. *)
let from_connector_ids_json ~plugin_id ~plugin_display_name ~connector_ids =
  let seen = ref [] in
  let kept =
    List.filter_map
      (fun id_json ->
        let id =
          match id_json with
          | J.Str s -> s
          | _ -> string_or_empty (field_or_null "0" id_json)
        in
        if trim id = "" || List.mem id !seen then None
        else begin
          seen := id :: !seen;
          Some (J.str id)
        end)
      (list_of_json connector_ids)
  in
  J.obj
    [
      ("plugin_id", J.str (string_param "plugin_id" plugin_id));
      ( "plugin_display_name",
        J.str (string_param "plugin_display_name" plugin_display_name) );
      ("connector_ids", J.arr kept);
    ]

(* from_plugin_sources core (no disabled plugins, no canonical
   disabled set in the summaries arm): contribution order kept,
   connector ids deduped first-wins, display names per connector
   sorted and deduped, disabled set empty. *)
let snapshot_from_sources sources =
  let seen = ref [] in
  let connector_ids = ref [] in
  let names = ref [] in
  List.iter
    (fun source ->
      let display_name =
        string_or_empty (field_or_null "plugin_display_name" source)
      in
      List.iter
        (fun id_json ->
          let id = string_or_empty id_json in
          if not (List.mem id !seen) then begin
            seen := id :: !seen;
            connector_ids := J.str id :: !connector_ids
          end;
          let existing =
            Option.value (List.assoc_opt id !names) ~default:[]
          in
          names :=
            (id, existing @ [ display_name ])
            :: List.remove_assoc id !names)
        (list_of_json (field_or_null "connector_ids" source)))
    sources;
  J.obj
    [
      ("connector_ids", J.arr (List.rev !connector_ids));
      ( "plugin_display_names_by_connector_id",
        J.obj
          (List.map
             (fun (id, display_names) ->
               let sorted = List.sort String.compare display_names in
               let deduped =
                 List.fold_left
                   (fun acc name ->
                     if List.mem name acc then acc else acc @ [ name ])
                   [] sorted
               in
               (id, J.arr (List.map J.str deduped)))
             (List.rev !names)) );
      ("disabled_connector_ids", J.arr []);
    ]

(* from_plugin_capability_summaries: each summary maps through
   from_connector_ids(config_name, display_name,
   app_connector_ids), then the sources snapshot. *)
let from_plugin_capability_summaries_json ~summaries =
  let sources =
    List.map
      (fun summary ->
        from_connector_ids_json
          ~plugin_id:(field_or_null "config_name" summary)
          ~plugin_display_name:(field_or_null "display_name" summary)
          ~connector_ids:(field_or_null "app_connector_ids" summary))
      (list_of_json summaries)
  in
  snapshot_from_sources sources

(* plugin_display_name: the package name shown in provenance. *)
let plugin_display_name_with ~state =
  J.str (string_or_empty (field_or_null "plugin_display_name" state))

let plugin_display_name_json () = plugin_display_name_with ~state:(J.obj [])

(* disabled_connector_ids: the explicitly/all-plugins-excluded
   set, as a sorted list at this boundary. *)
let disabled_connector_ids_with ~state =
  let ids =
    List.map string_or_empty
      (list_of_json (field_or_null "disabled_connector_ids" state))
  in
  J.arr (List.map J.str (List.sort String.compare ids))

let disabled_connector_ids_json () =
  disabled_connector_ids_with ~state:(J.obj [])

(* plugin_display_names_for_connector_id: provenance names, or
   the empty slice for an unknown connector. *)
let plugin_display_names_for_connector_id_json ~connector_id =
  let id = string_param "connector_id" connector_id in
  let by_id =
    match injected "plugin_display_names_by_connector_id" [ connector_id ]
    with
    | Some m -> m
    | None -> J.obj []
  in
  match field id by_id with
  | Some names -> J.arr (list_of_json names)
  | None -> J.arr []

(* ---------- realtime-webrtc ---------- *)

let controls_of j =
  J.obj
    [
      ( "microphone_muted",
        J.bool (bool_of_json false (field_or_null "microphone_muted" j)) );
      ( "speaker_suppressed",
        J.bool (bool_of_json false (field_or_null "speaker_suppressed" j)) );
    ]

(* begin_audio_controls: encode + try_send synchronously first
   (a full/closed helper input is the verbatim anyhow error);
   the returned future only waits for AudioControlsApplied
   inside the 5s deadline, any other response is the verbatim
   unexpected-response error. *)
let begin_audio_controls_json ~controls =
  if
    injected_bool "send_error" [ controls ]
    || injected_bool "encode_error" [ controls ]
  then
    err_json
      (variant_with "Anyhow"
         [ ("message", J.str "voice helper input unavailable") ])
  else
    let response_variant =
      match injected "response" [ controls ] with
      | Some r -> field_string "variant" r
      | None -> Some "AudioControlsApplied"
    in
    if injected_bool "ack_timeout" [ controls ] then
      err_json (variant "Elapsed")
    else if response_variant <> Some "AudioControlsApplied" then
      err_json
        (variant_with "Anyhow"
           [ ("message", J.str "unexpected voice helper response") ])
    else
      J.obj
        [
          ("ok", J.bool true);
          ( "enqueued",
            variant_with "SetAudioControls"
              [ ("controls", controls_of controls) ] );
          ("deadline_secs", J.int audio_controls_deadline_secs);
        ]

(* Session send: try_send failure records ConnectionError::Failed
   with the verbatim message (first error wins), closes the
   session and bails with the lowercase wording. *)
let session_send_result params command =
  if injected_bool "send_error" params then
    err_json
      (variant_with "Anyhow"
         [
           ("message", J.str "voice control channel unavailable");
           ( "recorded_error",
             variant_with "Failed"
               [ ("message", J.str "Voice control channel unavailable.") ] );
           ("closed", J.bool true);
         ])
  else J.obj [ ("ok", J.bool true); ("command", command) ]

(* set_microphone_muted: update the shared controls cell first,
   then queue the ordered Controls command; saturation
   terminates the session instead of dropping the transition. *)
let set_microphone_muted_json ~muted =
  let current =
    match state_of [ muted ] with Some s -> s | None -> J.obj []
  in
  let controls =
    J.obj
      [
        ("microphone_muted", J.bool (bool_of_json false muted));
        ( "speaker_suppressed",
          J.bool
            (bool_of_json false (field_or_null "speaker_suppressed" current))
        );
      ]
  in
  match
    session_send_result [ muted ]
      (variant_with "Controls" [ ("controls", controls) ])
  with
  | result when J.get_bool "ok" result = Some true ->
      J.obj
        [ ("ok", J.bool true); ("controls", controls) ]
  | result -> result

(* set_speaker_suppressed: same cell update + queue, but the
   send result is deliberately dropped (infallible surface). *)
let set_speaker_suppressed_json ~suppressed =
  let current =
    match state_of [ suppressed ] with Some s -> s | None -> J.obj []
  in
  let controls =
    J.obj
      [
        ( "microphone_muted",
          J.bool
            (bool_of_json false (field_or_null "microphone_muted" current)) );
        ("speaker_suppressed", J.bool (bool_of_json false suppressed));
      ]
  in
  let _ =
    session_send_result [ suppressed ]
      (variant_with "Controls" [ ("controls", controls) ])
  in
  J.obj [ ("ok", J.bool true); ("controls", controls) ]

(* SessionDescription::try_from: empty or over 64KiB is invalid;
   into_sdp is the carried string. *)
let session_description_of answer =
  if answer = "" || String.length answer > max_sdp_bytes then None
  else Some answer

let into_sdp_with ~state =
  J.str (string_or_empty (field_or_null "sdp" state))

let into_sdp_json () = into_sdp_with ~state:(J.obj [])

(* apply_answer_sdp_with_bootstrap: SDP validation failure is
   ConnectionError::Failed before any submit; otherwise
   ApplyAnswer{sdp, bootstrap: Some} is queued. *)
let apply_answer_sdp_with_bootstrap_json ~answer ~bootstrap =
  let answer = string_param "answer" answer in
  match session_description_of answer with
  | None -> err_json (variant "Failed")
  | Some sdp ->
      session_send_result [ bootstrap ]
        (variant_with "ApplyAnswer"
           [ ("sdp", J.str sdp); ("bootstrap", bootstrap) ])

(* take_microphone_peak: atomic swap to zero, previous peak
   returned (levels only). *)
let take_microphone_peak_with ~state =
  J.int (int_of_json 0 (field_or_null "microphone_peak" state))

let take_microphone_peak_json () =
  take_microphone_peak_with ~state:(J.obj [])

(* ---------- voice-host ---------- *)

(* rtp_registry: a fresh registry with the JitterBuffer slot
   holding the RTP sink (receive callback + noop interceptor). *)
let rtp_registry_json ~receive =
  let _ = receive in
  J.obj
    [
      ("variant", J.str "Registry");
      ( "slots",
        J.obj
          [
            ( "JitterBuffer",
              J.obj
                [
                  ("sink", J.str "RtpSink");
                  ("outbound", J.str "NoopInterceptor");
                ] );
          ] );
    ]

(* into_registry: the ingress receive closure becomes the sink. *)
let into_registry_with ~state =
  let _ = state in
  rtp_registry_json ~receive:J.Null

let into_registry_json () = into_registry_with ~state:(J.obj [])

(* fail_if_current: under the speaker-failure gate, mark failed
   only when the current speaker epoch is still this writer's
   epoch. *)
let fail_if_current_with ~state =
  let epoch = int64_of_json 0L (field_or_null "epoch" state) in
  let speaker = int64_of_json 0L (field_or_null "speaker_epoch" state) in
  let already_failed =
    bool_of_json false (field_or_null "failed" state)
  in
  J.obj
    [
      ("failed", J.bool (already_failed || speaker = epoch));
      ("marked", J.bool (speaker = epoch));
    ]

let fail_if_current_json () = fail_if_current_with ~state:(J.obj [])

(* apply_answer_with_bootstrap: apply first; only a Ready
   outcome with a bootstrap present sends the call bootstrap;
   the outcome is returned either way, errors propagate. *)
let apply_answer_with_bootstrap_json ~sdp ~bootstrap =
  match injected "error" [ sdp; bootstrap ] with
  | Some e -> err_json e
  | None ->
      let outcome =
        match injected "outcome" [ sdp ] with
        | Some (J.Str o) -> o
        | Some o -> Option.value (field_string "variant" o) ~default:"Ready"
        | None -> "Ready"
      in
      let has_bootstrap =
        match bootstrap with J.Null -> false | _ -> true
      in
      if outcome = "Ready" && has_bootstrap then
        match injected "bootstrap_error" [ bootstrap ] with
        | Some e -> err_json e
        | None ->
            J.obj
              [
                ("ok", J.bool true);
                ("value", variant outcome);
                ("bootstrap_sent", J.bool true);
              ]
      else
        J.obj
          [
            ("ok", J.bool true);
            ("value", variant outcome);
            ("bootstrap_sent", J.bool false);
          ]

(* ---------- runtime-agent-instance ---------- *)

(* auth_owner: the bound owner, verbatim shape. *)
let auth_owner_with ~state = field_or_null "owner" state
let auth_owner_json () = auth_owner_with ~state:(J.obj [])

(* into_auth_provider: the selection is wrapped for one request
   and its retries; auth is re-selected for the next request. *)
let into_auth_provider_json ~mode =
  J.obj
    [
      ("variant", J.str "RuntimeRequestAuth");
      ("mode", mode);
      ("per_request", J.bool true);
    ]

(* uses_credentials: Arc pointer equality, not value equality —
   identity rides as an injected id. *)
let uses_credentials_json ~credentials =
  let bound_id =
    match state_of [ credentials ] with
    | Some s -> field_string "credentials_id" s
    | None -> None
  in
  let supplied_id =
    match credentials with
    | J.Str s -> Some s
    | J.Obj _ -> (
        match field_string "credentials_id" credentials with
        | Some _ as i -> i
        | None -> field_string "id" credentials)
    | _ -> None
  in
  J.bool
    (match (bound_id, supplied_id) with
    | Some bound, Some supplied -> bound = supplied
    | _ -> false)

(* auth_with_selection: select_auth with no expected source. *)
let auth_with_selection_json ~selection =
  match injected "error" [ selection ] with
  | Some e -> err_json e
  | None ->
      ok_value
        (J.obj
           [
             ("variant", J.str "RuntimeAuth");
             ("selection", selection);
             ("expected_source", J.Null);
           ])

(* for_chatgpt: ChatGpt registration target with installation
   id + base URL, metadata verbatim. *)
let for_chatgpt_json ~credentials ~installation_id ~base_url ~metadata =
  let _ = credentials in
  J.obj
    [
      ("variant", J.str "RuntimeAgentInstance");
      ( "registration_target",
        variant_with "ChatGpt"
          [
            ( "installation_id",
              J.str (string_param "installation_id" installation_id) );
            ("base_url", J.str (string_param "base_url" base_url));
          ] );
      ("metadata", metadata);
    ]

(* for_codex_with_role: for_chatgpt with harness "codex", the
   crate version and the role. *)
let for_codex_with_role_json ~credentials ~chatgpt_base_url ~installation_id
    ~role =
  let version =
    match injected "version" [ role ] with
    | Some (J.Str v) -> v
    | _ -> ""
  in
  for_chatgpt_json ~credentials ~installation_id
    ~base_url:chatgpt_base_url
    ~metadata:
      (J.obj
         [
           ("harness", J.str "codex");
           ("harness_version", J.str version);
           ("role", role);
         ])

(* ---------- install-context ---------- *)

(* executable_stamp: (len, modified) of the file, None on any
   metadata failure; matches_executable_stamp is None when
   either stamp is missing, else exact stamp equality. *)
let stamp_of j =
  match j with
  | J.Obj _ -> (
      match (field "len" j, field "modified" j) with
      | Some len, Some modified -> Some (len, modified)
      | _ -> None)
  | _ -> None

let matches_executable_stamp_json ~path =
  let bound =
    match state_of [ path ] with
    | Some s -> stamp_of (field_or_null "executable_stamp" s)
    | None -> None
  in
  let supplied =
    match injected "stamp" [ path ] with
    | Some stamp -> stamp_of stamp
    | None -> stamp_of path
  in
  match (bound, supplied) with
  | Some (bound_len, bound_modified), Some (len, modified) ->
      J.bool (bound_len = len && bound_modified = modified)
  | _ -> J.Null

let codex_provider_connector_voice_runtime_root_registry_count = 33
