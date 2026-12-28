(* Completeness deepening round 24 (appserver line): credential
   provider source-remapping semantics from
   config_manager_service_credential_edits.rs: retained
   definitions, displaced-provider restoration, ordered
   persistence edits and validate_remapping final-ownership
   validation.  TOML values ride as Codex_json values. *)
module J = Codex_json
module S = Codex_appserver_config_service_processor_semantics
let transcribed_modules =
  [ ("app-server/src/config_manager_service_credential_edits.rs", 296) ]
let value_at = S.value_at_path
let rec set_at_path root segments value =
  match segments with
  | [] -> value
  | segment :: rest ->
      let fields = match root with J.Object f -> f | _ -> [] in
      let next =
        Option.value (List.assoc_opt segment fields) ~default:(J.Object [])
      in
      let next' = set_at_path next rest value in
      let rec replace = function
        | [] -> [ (segment, next') ]
        | (key, _) :: tail when key = segment -> (key, next') :: tail
        | head :: tail -> head :: replace tail
      in
      J.Object (replace fields)
let object_fields = function J.Object fields -> fields | _ -> []
let clear_at_path root segments =
  match S.clear_path root segments with
  | Ok (config, _) -> config
  | Error _ -> root
type merge_strategy = Upsert | Replace
(* ---------- credential provider remapping ---------- *)
let providers_path = [ "features"; "network_proxy"; "credentials" ]
let providers_of config = value_at config providers_path
type credential_edits = {
  mutable definitions : J.t;
  mutable displaced : string list;
}
let credential_new config =
  {
    definitions =
      Option.value (providers_of config) ~default:(J.Object []);
    displaced = [];
  }
let structured_features =
  [ "code_mode"; "guardianv2"; "guardianv3"; "multi_agent_v2";
    "network_proxy"; "send_message_to_user_async"; "sleep_tool";
    "runtime_agent_instances" ]
let sources_of provider =
  match value_at provider [ "env" ] with
  | Some (J.Array items) ->
      List.filter_map (function J.String s -> Some s | _ -> None) items
  | _ -> []
(* merge_toml_values: tables merge recursively, structured-feature
   boolean/table toggle merging, and credential-provider source
   eviction at the credentials table (an overlay provider evicts
   base providers owning any of its env sources). *)
let rec plain_merge root overlay = merge_at [] root overlay
and merge_at path root overlay =
  match (root, overlay) with
  | J.Object root_fields, J.Object overlay_fields ->
      let root_fields =
        if path = providers_path then
          List.fold_left
            (fun fields (provider_id, provider) ->
              match value_at provider [ "env" ] with
              | None -> fields
              | Some _ ->
                  let overlay_sources = sources_of provider in
                  List.filter
                    (fun (existing_id, existing) ->
                      existing_id = provider_id
                      ||
                      let existing_sources =
                        match List.assoc_opt existing_id overlay_fields with
                        | Some overlay_provider
                          when value_at overlay_provider [ "env" ] <> None ->
                            sources_of overlay_provider
                        | _ -> sources_of existing
                      in
                      not
                        (List.exists
                           (fun s -> List.mem s overlay_sources)
                           existing_sources))
                    fields)
            root_fields overlay_fields
        else root_fields
      in
      let merged =
        List.fold_left
          (fun fields (key, overlay_value) ->
            match List.assoc_opt key fields with
            | Some existing ->
                let value = merge_at (path @ [ key ]) existing overlay_value in
                List.map
                  (fun (k, v) -> if k = key then (k, value) else (k, v))
                  fields
            | None -> fields @ [ (key, overlay_value) ])
          root_fields overlay_fields
      in
      J.Object merged
  | J.Object fields, J.Bool enabled
    when (match path with
          | [ "features"; name ] -> List.mem name structured_features
          | _ -> false) ->
      set_at_path (J.Object fields) [ "enabled" ] (J.Bool enabled)
  | J.Bool enabled, J.Object fields
    when (match path with
          | [ "features"; name ] -> List.mem name structured_features
          | _ -> false) ->
      if List.mem_assoc "enabled" fields then J.Object fields
      else J.Object (("enabled", J.Bool enabled) :: fields)
  | _, overlay -> overlay
let apply_plain config segments value strategy =
  match value with
  | None -> clear_at_path config segments
  | Some v -> (
      match strategy with
      | Upsert -> plain_merge config (S.sparse_overlay segments v)
      | Replace -> set_at_path config segments v)
(* One credential-provider edit; returns the persistence edit
   (segments, value option) when the persisted path changed.
   Restored definitions (a later source upsert reviving a displaced
   provider) are merged back whole and recorded as displaced so
   remapping_edits re-emits them after ordered edits. *)
let credential_apply edits config segments value strategy =
  let original_at_persist = value_at config segments in
  let in_providers =
    List.length segments >= 3
    && List.filteri (fun i _ -> i < 3) segments = providers_path
  in
  let config =
    if not in_providers then apply_plain config segments value strategy
    else begin
      let previous_ids =
        if strategy = Upsert && value <> None then
          match providers_of config with
          | Some (J.Object fields) -> List.map fst fields
          | _ -> []
        else []
      in
      let overlay =
        Option.map (S.sparse_overlay segments) value
      in
      let restored_ids =
        match overlay with
        | Some overlay -> (
            match providers_of overlay with
            | Some (J.Object updates) ->
                List.filter_map
                  (fun (id, update) ->
                    if
                      strategy = Upsert
                      && value_at update [ "env" ] <> None
                      && value_at edits.definitions [ id ] <> None
                      && value_at edits.definitions [ id ]
                         <> (match providers_of config with
                             | Some providers -> value_at providers [ id ]
                             | None -> None)
                    then Some id
                    else None)
                  updates
            | _ -> [])
        | None -> []
      in
      (* update retained definitions *)
      if List.length segments > 3 then
        (* definitions are updated at the relative provider path,
           so source eviction does not drop retained definitions *)
        edits.definitions <-
          apply_plain edits.definitions
            (List.filteri (fun i _ -> i >= 3) segments)
            value strategy
      else begin
        let update =
          match value with
          | Some v ->
              let rest =
                List.filteri (fun i _ -> i >= List.length segments)
                  providers_path
              in
              value_at v rest
          | None -> None
        in
        match update with
        | Some update ->
            edits.definitions <-
              if strategy = Upsert then
                plain_merge edits.definitions update
              else update
        | None ->
            if
              value = None
              || (strategy = Replace
                 && not
                      (match value with
                       | Some (J.Bool _) -> true
                       | _ -> false))
            then edits.definitions <- J.Object []
      end;
      let config =
        if restored_ids <> [] then
          match overlay with
          | Some overlay ->
              let overlay =
                List.fold_left
                  (fun acc id ->
                    match value_at edits.definitions [ id ] with
                    | Some definition ->
                        if not (List.mem id edits.displaced) then
                          edits.displaced <- edits.displaced @ [ id ];
                        set_at_path acc (providers_path @ [ id ])
                          definition
                    | None -> acc)
                  overlay restored_ids
              in
              plain_merge config overlay
          | None -> config
        else apply_plain config segments value strategy
      in
      List.iter
        (fun id ->
          let present =
            match providers_of config with
            | Some providers -> value_at providers [ id ] <> None
            | None -> false
          in
          if not present && not (List.mem id edits.displaced) then
            edits.displaced <- edits.displaced @ [ id ])
        previous_ids;
      config
    end
  in
  let persistence =
    if original_at_persist = value_at config segments then None
    else Some (segments, value_at config segments)
  in
  (config, persistence)
let credential_remapping_edits edits config =
  List.map
    (fun id ->
      let segments = providers_path @ [ id ] in
      (segments, value_at config segments))
    edits.displaced
(* Apply persistence edits to a freshly read file config: ordered
   edits win for their paths, a sibling writer's other updates
   survive. *)
let apply_persistence_edits file_config edits =
  List.fold_left
    (fun acc (segments, value) ->
      apply_plain acc segments value Replace)
    file_config edits
let pattern_valid pattern =
  let rec loop i depth_bracket depth_paren escaped =
    if i >= String.length pattern then
      depth_bracket = 0 && depth_paren = 0 && not escaped
    else if escaped then loop (i + 1) depth_bracket depth_paren false
    else
      match pattern.[i] with
      | '\\' -> loop (i + 1) depth_bracket depth_paren true
      | '[' -> loop (i + 1) (depth_bracket + 1) depth_paren false
      | ']' ->
          depth_bracket > 0
          && loop (i + 1) (depth_bracket - 1) depth_paren false
      | '(' -> loop (i + 1) depth_bracket (depth_paren + 1) false
      | ')' ->
          depth_paren > 0
          && loop (i + 1) depth_bracket (depth_paren - 1) false
      | _ -> loop (i + 1) depth_bracket depth_paren false
  in
  pattern <> "" && loop 0 0 0 false
let string_list = function
  | Some (J.Array items) ->
      List.filter_map (function J.String s -> Some s | _ -> None) items
  | _ -> []
(* validate_credential_provider: a complete working definition has
   env sources, compilable patterns and a URL prefix source. *)
let validate_provider id definition =
  let fields = object_fields definition in
  let known =
    [ "env"; "patterns"; "url_prefixes"; "url_prefix_from_env"; "auth";
      "header"; "prefix" ]
  in
  if List.exists (fun (k, _) -> not (List.mem k known)) fields then
    Error (Printf.sprintf "provider `%s` has unknown fields" id)
  else
    let env = string_list (value_at definition [ "env" ]) in
    let patterns = string_list (value_at definition [ "patterns" ]) in
    let prefixes = string_list (value_at definition [ "url_prefixes" ]) in
    let prefix_from_env =
      match value_at definition [ "url_prefix_from_env" ] with
      | Some (J.String s) -> Some s
      | _ -> None
    in
    let auth = string_list (value_at definition [ "auth" ]) in
    if env = [] then
      Error (Printf.sprintf "provider `%s` has no env sources" id)
    else if patterns = [] || not (List.for_all pattern_valid patterns)
    then
      Error (Printf.sprintf "provider `%s` has invalid patterns" id)
    else if prefixes = [] && prefix_from_env = None then
      Error (Printf.sprintf "provider `%s` has no url prefixes" id)
    else if
      not
        (List.for_all
           (fun a -> List.mem a [ "bearer"; "token"; "basic"; "header" ])
           auth)
    then Error (Printf.sprintf "provider `%s` has invalid auth" id)
    else Ok ()
let provider_sources definition =
  string_list (value_at definition [ "env" ])
(* validate_remapping: port of the upstream algorithm.  Layers are
   low-to-high (config, is_user).  A provider that was working
   before the write and changed, or that receives a source another
   provider lost, must still validate in the final effective
   config; deleting an override or continuing a draft is allowed. *)
let validate_remapping edits ~original_user_config ~user_config
    ~layers_low_to_high =
  let previous = ref (J.Object []) in
  let effective = ref (J.Object []) in
  let user_reached = ref false in
  let to_validate = ref [] in
  let add id definition =
    to_validate :=
      (id, definition) :: List.remove_assoc id !to_validate
  in
  List.iter
    (fun (layer_config, is_user) ->
      previous :=
        plain_merge !previous
          (if is_user then original_user_config else layer_config);
      effective := plain_merge !effective layer_config;
      if is_user then user_reached := true;
      if !user_reached then begin
        let previous_providers =
          match providers_of !previous with
          | Some (J.Object fields) -> fields
          | _ -> []
        in
        let effective_providers =
          match providers_of !effective with
          | Some (J.Object fields) -> fields
          | _ -> []
        in
        List.iter
          (fun (id, old) ->
            let in_user =
              match providers_of user_config with
              | Some providers -> value_at providers [ id ] <> None
              | None -> false
            in
            if in_user then
              match List.assoc_opt id effective_providers with
              | Some current when current <> old ->
                  if Result.is_ok (validate_provider id old) then
                    add id current
              | _ -> ())
          previous_providers;
        List.iter
          (fun (id, definition) ->
            let receives_source =
              List.exists
                (fun (old_id, old) ->
                  let retained =
                    value_at edits.definitions [ old_id ] <> None
                    || (value_at edits.definitions [ id ] <> None
                       && (match providers_of original_user_config with
                           | Some p -> value_at p [ id ]
                           | None -> None)
                          <> (match providers_of user_config with
                              | Some p -> value_at p [ id ]
                              | None -> None))
                  in
                  retained
                  && List.exists
                       (fun old_source ->
                         let still_owned =
                           match
                             List.assoc_opt old_id effective_providers
                           with
                           | Some current ->
                               List.mem old_source
                                 (provider_sources current)
                           | None -> false
                         in
                         (not still_owned)
                         && List.mem old_source
                              (provider_sources definition))
                       (provider_sources old))
                previous_providers
            in
            if receives_source || List.mem_assoc id !to_validate then
              add id definition)
          effective_providers
      end)
    layers_low_to_high;
  List.fold_left
    (fun acc (id, definition) ->
      match acc with
      | Error _ -> acc
      | Ok () -> validate_provider id definition)
    (Ok ()) !to_validate
