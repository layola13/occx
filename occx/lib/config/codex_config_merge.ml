(* Config layer merging for occx (OCCX-006).

   Upstream correspondence (baseline 52baeae), transcribed from:
   - codex-rs/config/src/merge.rs (merge_toml_values and helpers)
   - codex-rs/config/src/key_aliases.rs (CONFIG_KEY_ALIASES)
   - codex-rs/config/src/overrides.rs (build_cli_overrides_layer /
     apply_toml_override)
   - codex-rs/utils/cli/src/config_override.rs (parse_overrides:
     `-c key=value`, TOML value parse with literal-string fallback)

   Merge rule summary (upstream): tables merge recursively key by key;
   every non-table overlay value (scalar, array, datetime) replaces the
   base wholesale -- arrays are replaced, never concatenated.  Special
   cases transcribed below: structured feature bool<->table toggles,
   shell_environment_policy filter representation switching,
   tui.status_line_provider wholesale replacement, case-insensitive
   shell-environment filter keys, network domain key normalization, and
   the credentials env-source de-duplication for structured features.

   normalize_host transcribed from network-proxy domain_matcher.
   lowercasing + trailing-dot stripping; full IDNA/punycode normalization
   belongs to the network-proxy transcription. *)

module T = Codex_toml
module F = Codex_config_toml_field_tables

(* ---------- key_aliases.rs ---------- *)

let config_key_aliases =
  [
    ([ "tui"; "whimsy" ], [ "tui"; "effects"; "starfield" ]);
    ( [ "memories"; "no_memories_if_mcp_or_web_search" ],
      [ "memories"; "disable_on_external_context" ] );
    ( [ "agents"; "max_threads" ],
      [ "agents"; "max_concurrent_threads_per_session" ] );
  ]

let rec set_path_if_absent entries path value =
  match path with
  | [] -> entries
  | [ k ] ->
      if List.mem_assoc k entries then entries else entries @ [ (k, value) ]
  | k :: rest -> (
      match List.assoc_opt k entries with
      | Some (T.Table sub) ->
          List.map
            (fun (k', v) ->
              if k' = k then (k', T.Table (set_path_if_absent sub rest value))
              else (k', v))
            entries
      | Some _ -> entries (* destination parent is not a table: skip alias *)
      | None ->
          entries
          @ [ (k, T.Table (set_path_if_absent [] rest value)) ])

let normalize_table_key_aliases path entries =
  List.fold_left
    (fun entries (legacy, canonical) ->
      match List.rev legacy with
      | legacy_key :: rev_table_path
        when List.rev rev_table_path = path -> (
          let table_path = List.rev rev_table_path in
          let canonical_rel =
            let rec strip prefix l =
              match (prefix, l) with
              | [], rest -> Some rest
              | p :: ps, x :: xs when p = x -> strip ps xs
              | _ -> None
            in
            strip table_path canonical
          in
          match (canonical_rel, List.assoc_opt legacy_key entries) with
          | Some rel, Some value ->
              let entries =
                List.filter (fun (k, _) -> k <> legacy_key) entries
              in
              set_path_if_absent entries rel value
          | _ -> entries)
      | _ -> entries)
    entries config_key_aliases

let rec normalize_key_aliases_at_path path value =
  let relevant =
    List.exists
      (fun (legacy, _) ->
        let rec prefix_of l p =
          match (l, p) with
          | [], _ -> true
          | x :: xs, y :: ys -> x = y && prefix_of xs ys
          | _ -> false
        in
        prefix_of path legacy)
      config_key_aliases
  in
  if not relevant then value
  else
    match value with
    | T.Table entries ->
        let entries =
          List.map
            (fun (k, v) -> (k, normalize_key_aliases_at_path (path @ [ k ]) v))
            entries
        in
        T.Table (normalize_table_key_aliases path entries)
    | T.Array xs -> T.Array (List.map (normalize_key_aliases_at_path path) xs)
    | v -> v

let normalize_key_aliases value = normalize_key_aliases_at_path [] value

(* normalize_base_key_aliases: only base tables reached by the overlay *)
let rec normalize_base_key_aliases path base overlay =
  match (base, overlay) with
  | T.Table base_entries, T.Table overlay_entries ->
      let base_entries = normalize_table_key_aliases path base_entries in
      T.Table
        (List.map
           (fun (k, v) ->
             match List.assoc_opt k overlay_entries with
             | Some ov -> (k, normalize_base_key_aliases (path @ [ k ]) v ov)
             | None -> (k, v))
           base_entries)
  | _ -> base

(* ---------- merge.rs ---------- *)

type shell_env_filter_representation = Filters | Legacy

let shell_env_representation_of_policy = function
  | T.Table entries ->
      if List.mem_assoc "filters" entries then Some Filters
      else if List.mem_assoc "exclude" entries
              || List.mem_assoc "include_only" entries
      then Some Legacy
      else None
  | _ -> None

let displaced_fields = function
  | Filters -> [ "exclude"; "include_only" ]
  | Legacy -> [ "filters" ]

let is_structured_feature_path = function
  | [ "profiles"; _; "features"; feature ] | [ "features"; feature ] ->
      List.mem feature
        [
          "code_mode";
          "guardianv2";
          "guardianv3";
          "multi_agent_v2";
          "network_proxy";
          "send_message_to_user_async";
          "sleep_tool";
          "runtime_agent_instances";
        ]
  | _ -> false

let structured_feature_toggle_field path =
  if is_structured_feature_path path then
    match List.rev path with
    | feature :: _ -> Some (F.feature_toggle_field feature)
    | [] -> None
  else None

let is_shell_environment_filters_path = function
  | [ "shell_environment_policy"; "filters" ] -> true
  | _ -> false

let is_network_domains_path = function
  | [ "permissions"; _; "network"; "domains" ]
  | [ "application"; "network"; "domains" ] ->
      true
  | _ -> false

(* normalize_host / normalize_dns_host_or_ip_literal /
   normalize_ip_literal (network-proxy/src/domain_matcher.rs),
   transcribed: bracketed IPv6, single-colon port strip, trailing
   dots, scoped IP literals (%25 / %).  No IDNA upstream either. *)
let is_ip_literal host =
  let is_ipv4 =
    match String.split_on_char '.' host with
    | [ a; b; c; d ] ->
        List.for_all
          (fun part ->
            part <> ""
            && String.for_all (fun ch -> ch >= '0' && ch <= '9') part
            && (match int_of_string_opt part with
               | Some n -> n <= 255
               | None -> false))
          [ a; b; c; d ]
    | _ -> false
  in
  let is_ipv6 =
    String.contains host ':'
    && String.for_all
         (fun ch ->
           (ch >= '0' && ch <= '9')
           || (ch >= 'a' && ch <= 'f')
           || ch = ':' || ch = '.')
         host
  in
  is_ipv4 || is_ipv6

let normalize_ip_literal host =
  if is_ip_literal host then Some host
  else
    List.find_map
      (fun delimiter ->
        let n = String.length host and m = String.length delimiter in
        let rec find i =
          if i + m > n then None
          else if String.sub host i m = delimiter then Some i
          else find (i + 1)
        in
        match find 0 with
        | Some i ->
            let ip = String.sub host 0 i in
            let scope = String.sub host (i + m) (n - i - m) in
            if is_ip_literal ip then Some (ip ^ "%" ^ scope) else None
        | None -> None)
      [ "%25"; "%" ]

let normalize_dns_host_or_ip_literal host =
  let host = String.lowercase_ascii host in
  let rec strip_dots s =
    let n = String.length s in
    if n > 0 && s.[n - 1] = '.' then strip_dots (String.sub s 0 (n - 1))
    else s
  in
  let host = strip_dots host in
  match normalize_ip_literal host with Some ip -> ip | None -> host

let normalize_host host =
  let host = String.trim host in
  let n = String.length host in
  if n > 0 && host.[0] = '[' then
    match String.index_opt host ']' with
    | Some close ->
        normalize_dns_host_or_ip_literal (String.sub host 1 (close - 1))
    | None -> normalize_dns_host_or_ip_literal host
  else
    let colons =
      String.fold_left (fun acc c -> if c = ':' then acc + 1 else acc) 0 host
    in
    if colons = 1 then
      let before = String.sub host 0 (String.index host ':') in
      normalize_dns_host_or_ip_literal before
    else normalize_dns_host_or_ip_literal host

let normalize_keys normalize entries =
  List.fold_left
    (fun acc (k, v) ->
      let k = normalize k in
      if List.mem_assoc k acc then
        List.map (fun (k', v') -> if k' = k then (k, v) else (k', v')) acc
      else acc @ [ (k, v) ])
    [] entries

let replace_shell_env_filter_representation path base overlay =
  if path <> [ "shell_environment_policy" ] then base
  else
    match (shell_env_representation_of_policy overlay, base) with
    | Some repr, T.Table entries ->
        T.Table
          (List.filter
             (fun (k, _) -> not (List.mem k (displaced_fields repr)))
             entries)
    | _ -> base

let env_sources_of provider =
  match T.get "env" provider with
  | Some (T.Array xs) ->
      Some
        (List.filter_map (function T.String s -> Some s | _ -> None) xs)
  | _ -> None

let rec merge_at_path path base overlay =
  (* tui.status_line_provider: wholesale replacement *)
  if path = [ "tui"; "status_line_provider" ] then overlay
  else
    let base = replace_shell_env_filter_representation path base overlay in
    let base, overlay, early =
      match structured_feature_toggle_field path with
      | Some toggle -> (
          match (base, overlay) with
          | T.Boolean enabled, T.Table _ ->
              (T.Table [ (toggle, T.Boolean enabled) ], overlay, None)
          | T.Table entries, T.Boolean enabled ->
              let entries =
                if List.mem_assoc toggle entries then
                  List.map
                    (fun (k, v) ->
                      if k = toggle then (k, T.Boolean enabled) else (k, v))
                    entries
                else entries @ [ (toggle, T.Boolean enabled) ]
              in
              (base, overlay, Some (T.Table entries))
          | _ -> (base, overlay, None))
      | None -> (base, overlay, None)
    in
    match early with
    | Some v -> v
    | None -> (
        match (base, overlay) with
        | T.Table base_entries, T.Table overlay_entries ->
            let base_entries, overlay_entries =
              if is_network_domains_path path then
                ( normalize_keys normalize_host base_entries,
                  normalize_keys normalize_host overlay_entries )
              else if is_shell_environment_filters_path path then
                ( normalize_keys Codex_config_unicode.lowercase_string base_entries,
                  normalize_keys Codex_config_unicode.lowercase_string overlay_entries )
              else (base_entries, overlay_entries)
            in
            let base_entries =
              (* structured-feature credentials: an overlay provider
                 evicts base providers sharing an env source *)
              match List.rev path with
              | "credentials" :: rev_feature_path
                when is_structured_feature_path (List.rev rev_feature_path) ->
                  List.fold_left
                    (fun acc (provider_id, provider) ->
                      match env_sources_of provider with
                      | None -> acc
                      | Some overlay_sources ->
                          List.filter
                            (fun (existing_id, existing) ->
                              existing_id = provider_id
                              ||
                              let existing_sources =
                                match
                                  List.assoc_opt existing_id
                                    overlay_entries
                                with
                                | Some p -> env_sources_of p
                                | None -> env_sources_of existing
                              in
                              match existing_sources with
                              | None -> true
                              | Some sources ->
                                  not
                                    (List.exists
                                       (fun s -> List.mem s overlay_sources)
                                       sources))
                            acc)
                    base_entries overlay_entries
              | _ -> base_entries
            in
            T.Table
              (List.fold_left
                 (fun acc (k, v) ->
                   match List.assoc_opt k acc with
                   | Some existing ->
                       List.map
                         (fun (k', v') ->
                           if k' = k then
                             (k, merge_at_path (path @ [ k ]) existing v)
                           else (k', v'))
                         acc
                   | None -> acc @ [ (k, v) ])
                 base_entries overlay_entries)
        | _ -> overlay)

(* Merge config [overlay] into [base], giving [overlay] precedence. *)
let merge_toml_values base overlay =
  let overlay = normalize_key_aliases overlay in
  let base = normalize_base_key_aliases [] base overlay in
  merge_at_path [] base overlay

(* ---------- overrides.rs ---------- *)

let rec apply_toml_override root segments value =
  match segments with
  | [] -> root
  | [ segment ] -> (
      let entries = match root with T.Table e -> e | _ -> [] in
      match
        ( structured_feature_toggle_field segments,
          List.assoc_opt segment entries )
      with
      | Some toggle, Some (T.Table feature) -> (
          match value with
          | T.Boolean enabled ->
              let feature =
                if List.mem_assoc toggle feature then
                  List.map
                    (fun (k, v) ->
                      if k = toggle then (k, T.Boolean enabled) else (k, v))
                    feature
                else feature @ [ (toggle, T.Boolean enabled) ]
              in
              T.Table
                (List.map
                   (fun (k, v) ->
                     if k = segment then (k, T.Table feature) else (k, v))
                   entries)
          | T.Table _ ->
              T.Table
                (List.map
                   (fun (k, v) ->
                     if k = segment then (k, merge_toml_values v value)
                     else (k, v))
                   entries)
          | _ -> set_entry entries segment value)
      | Some toggle, Some (T.Boolean enabled) -> (
          match value with
          | T.Table _ ->
              let existing = T.Table [ (toggle, T.Boolean enabled) ] in
              set_entry entries segment (merge_toml_values existing value)
          | _ -> set_entry entries segment value)
      | _ -> set_entry entries segment value)
  | segment :: rest ->
      let entries = match root with T.Table e -> e | _ -> [] in
      let child =
        match List.assoc_opt segment entries with
        | Some c -> c
        | None -> T.Table []
      in
      let child =
        match (structured_feature_toggle_field [ segment ], child) with
        | Some toggle, T.Boolean enabled ->
            T.Table [ (toggle, T.Boolean enabled) ]
        | _ -> child
      in
      (* toggle-field expansion also applies at deeper structured paths *)
      let child = apply_toml_override_at [ segment ] child rest value in
      set_entry entries segment child

and apply_toml_override_at prefix root segments value =
  match segments with
  | [] -> root
  | [ segment ] ->
      apply_toml_override_with_prefix (prefix @ [ segment ]) root segment value
  | segment :: rest ->
      let entries = match root with T.Table e -> e | _ -> [] in
      let child =
        match List.assoc_opt segment entries with
        | Some c -> c
        | None -> T.Table []
      in
      let child =
        match
          (structured_feature_toggle_field (prefix @ [ segment ]), child)
        with
        | Some toggle, T.Boolean enabled ->
            T.Table [ (toggle, T.Boolean enabled) ]
        | _ -> child
      in
      let child =
        apply_toml_override_at (prefix @ [ segment ]) child rest value
      in
      set_entry entries segment child

and apply_toml_override_with_prefix full_path root segment value =
  let entries = match root with T.Table e -> e | _ -> [] in
  match
    (structured_feature_toggle_field full_path, List.assoc_opt segment entries)
  with
  | Some toggle, Some (T.Table feature) -> (
      match value with
      | T.Boolean enabled ->
          let feature =
            if List.mem_assoc toggle feature then
              List.map
                (fun (k, v) ->
                  if k = toggle then (k, T.Boolean enabled) else (k, v))
                feature
            else feature @ [ (toggle, T.Boolean enabled) ]
          in
          set_entry entries segment (T.Table feature)
      | T.Table _ ->
          set_entry entries segment
            (merge_toml_values (T.Table feature) value)
      | _ -> set_entry entries segment value)
  | Some toggle, Some (T.Boolean enabled) -> (
      match value with
      | T.Table _ ->
          let existing = T.Table [ (toggle, T.Boolean enabled) ] in
          set_entry entries segment (merge_toml_values existing value)
      | _ -> set_entry entries segment value)
  | _ -> set_entry entries segment value

and set_entry entries key value =
  if List.mem_assoc key entries then
    T.Table
      (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) entries)
  else T.Table (entries @ [ (key, value) ])

let build_cli_overrides_layer overrides =
  List.fold_left
    (fun root (path, value) ->
      apply_toml_override root (String.split_on_char '.' path) value)
    (T.Table []) overrides

(* ---------- utils/cli config_override.rs ---------- *)

let trim = String.trim

let strip_quotes s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = '"' || s.[!i] = '\'') do incr i done;
  while !j >= !i && (s.[!j] = '"' || s.[!j] = '\'') do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* Parse one `-c key=value` override.  The value is parsed as TOML; on
   failure it is treated as a raw string (so `-c model=o3` works without
   quotes), with surrounding quotes stripped.  Error wording verbatim. *)
let parse_override s =
  match String.index_opt s '=' with
  | None -> Error (Printf.sprintf "Invalid override (missing '='): %s" s)
  | Some i ->
      let key = trim (String.sub s 0 i) in
      let value_str =
        trim (String.sub s (i + 1) (String.length s - i - 1))
      in
      if key = "" then Error (Printf.sprintf "Empty key in override: %s" s)
      else
        let value =
          match T.parse_value_str value_str with
          | Ok v -> v
          | Error _ -> T.String (strip_quotes (trim value_str))
        in
        Ok (key, value)

let parse_overrides raw =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | s :: rest -> (
        match parse_override s with
        | Ok kv -> go (kv :: acc) rest
        | Error e -> Error e)
  in
  go [] raw
