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
(* Rust std IpAddr::from_str strictness (round 50): IPv4 parts
   have no leading zeros (except a lone 0) and are <= 255;
   IPv6 groups are 1-4 hex digits, "::" appears at most once
   and must compress at least one group, an IPv4 tail counts
   as two groups and must itself be a strict IPv4 literal. *)
let is_ipv4_literal host =
  match String.split_on_char '.' host with
  | [ a; b; c; d ] ->
      List.for_all
        (fun part ->
          part <> ""
          && String.for_all (fun ch -> ch >= '0' && ch <= '9') part
          && (String.length part = 1 || part.[0] <> '0')
          && (match int_of_string_opt part with
             | Some n -> n <= 255
             | None -> false))
        [ a; b; c; d ]
  | _ -> false

let is_ipv6_literal host =
  let is_hex_group g =
    let n = String.length g in
    n >= 1 && n <= 4
    && String.for_all
         (fun ch ->
           (ch >= '0' && ch <= '9')
           || (ch >= 'a' && ch <= 'f')
           || (ch >= 'A' && ch <= 'F'))
         g
  in
  (* Count 16-bit groups in one side of a "::" split; an IPv4
     tail is only allowed as the very last group. *)
  let count_side ~allow_ipv4_tail side =
    if side = "" then Some 0
    else
      let parts = String.split_on_char ':' side in
      let rec go acc = function
        | [] -> Some acc
        | [ last ] when allow_ipv4_tail && String.contains last '.' ->
            if is_ipv4_literal last then Some (acc + 2) else None
        | g :: rest -> if is_hex_group g then go (acc + 1) rest else None
      in
      go 0 parts
  in
  if not (String.contains host ':') then false
  else
    (* split on the first "::" *)
    let n = String.length host in
    let rec find i =
      if i + 1 >= n then None
      else if host.[i] = ':' && host.[i + 1] = ':' then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> (
        match count_side ~allow_ipv4_tail:true host with
        | Some 8 -> true
        | _ -> false)
    | Some i ->
        let left = String.sub host 0 i in
        let right = String.sub host (i + 2) (n - i - 2) in
        if String.contains right ':' && (right = "" || right.[0] = ':')
        then false
        else if
          (* a second "::" anywhere in the right side is invalid *)
          let m = String.length right in
          let rec find2 j =
            j + 1 < m
            && ((right.[j] = ':' && right.[j + 1] = ':') || find2 (j + 1))
          in
          find2 0
        then false
        else
          match
            ( count_side ~allow_ipv4_tail:false left,
              count_side ~allow_ipv4_tail:true right )
          with
          | Some l, Some r -> l + r < 8
          | _ -> false

let is_ip_literal host = is_ipv4_literal host || is_ipv6_literal host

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

(* Rust str::trim: Unicode White_Space property, not ASCII
   only (round 50).  Invalid UTF-8 bytes are not whitespace. *)
let rust_trim s =
  let n = String.length s in
  let decode i =
    let b = Char.code s.[i] in
    if b < 0x80 then (b, 1)
    else if b >= 0xc2 && b <= 0xdf && i + 1 < n then
      let b1 = Char.code s.[i + 1] in
      if b1 land 0xc0 = 0x80 then (((b land 0x1f) lsl 6) lor (b1 land 0x3f), 2)
      else (-1, 1)
    else if b >= 0xe0 && b <= 0xef && i + 2 < n then
      let b1 = Char.code s.[i + 1] and b2 = Char.code s.[i + 2] in
      if b1 land 0xc0 = 0x80 && b2 land 0xc0 = 0x80 then
        (((b land 0x0f) lsl 12) lor ((b1 land 0x3f) lsl 6) lor (b2 land 0x3f), 3)
      else (-1, 1)
    else (-1, 1)
  in
  let is_ws cp =
    (cp >= 0x09 && cp <= 0x0d) || cp = 0x20 || cp = 0x85 || cp = 0xa0
    || cp = 0x1680 || (cp >= 0x2000 && cp <= 0x200a) || cp = 0x2028
    || cp = 0x2029 || cp = 0x202f || cp = 0x205f || cp = 0x3000
  in
  let lo = ref 0 in
  let continue = ref true in
  while !continue && !lo < n do
    let cp, w = decode !lo in
    if is_ws cp then lo := !lo + w else continue := false
  done;
  (* trailing: scan codepoints from lo, remember last non-ws end *)
  let hi = ref !lo and i = ref !lo in
  while !i < n do
    let cp, w = decode !i in
    i := !i + w;
    if not (is_ws cp) then hi := !i
  done;
  String.sub s !lo (!hi - !lo)

let normalize_host host =
  let host = rust_trim host in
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

let trim = rust_trim

let strip_quotes s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = '"' || s.[!i] = '\'') do incr i done;
  while !j >= !i && (s.[!j] = '"' || s.[!j] = '\'') do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* canonicalize_override_key (config_override.rs). *)
let canonicalize_override_key key =
  if key = "use_legacy_landlock" then "features.use_legacy_landlock"
  else key

(* name_guardian_positions (config_override.rs, loading arm):
   positional guardianv3 arrays keep their shape except the
   housekeeper layout, which is named from the frozen field
   order (utils/cli legacy_fields.rs; the vocabulary module
   sits after this one in dune order, so the frozen lists are
   carried here copy-style, round 50).  Table values recurse
   only along the guardian paths. *)
let guardian_frozen_fields = function
  | "features.guardianv3" ->
      [
        "shadow_board_limit_mib";
        "message_board_in_memory";
        "enabled";
        "shadow_enabled";
        "housekeeper";
        "reviewer";
        "max_instruction_tokens";
      ]
  | "features.guardianv3.housekeeper" ->
      [ "routing_instructions"; "batch_timeout_ms" ]
  | "features.guardianv3.reviewer" -> [ "retrieval_instructions" ]
  | _ -> []

let rec name_guardian_positions path value =
  let path =
    let prefix = "profiles." in
    if
      String.length path >= String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
    then
      let rest =
        String.sub path (String.length prefix)
          (String.length path - String.length prefix)
      in
      match String.index_opt rest '.' with
      | Some i -> String.sub rest (i + 1) (String.length rest - i - 1)
      | None -> ""
    else path
  in
  let guardian_path =
    path = "features.guardianv3"
    || path = "features.guardianv3.housekeeper"
    || path = "features.guardianv3.reviewer"
  in
  let value_result =
    if guardian_path then
      match value with
      | T.Array items ->
          let fields = guardian_frozen_fields path in
          if path <> "features.guardianv3.housekeeper" then
            let rec zip items fields acc =
              match (items, fields) with
              | item :: rest, field :: frest -> (
                  match name_guardian_positions (path ^ "." ^ field) item with
                  | Ok named -> zip rest frest (named :: acc)
                  | Error _ as e -> e)
              | rest, _ -> Ok (T.Array (List.rev acc @ rest))
            in
            zip items fields []
          else
            let rec take items fields acc =
              match (items, fields) with
              | [], _ -> Ok (T.Table (List.rev acc))
              | _ :: _, [] ->
                  Error
                    (Printf.sprintf
                       "too many positional fields for `%s` in -c/--config"
                       path)
              | item :: rest, field :: frest ->
                  take rest frest ((field, item) :: acc)
            in
            take items fields []
      | _ -> Ok value
    else Ok value
  in
  match value_result with
  | Error _ as e -> e
  | Ok value -> (
      match value with
      | T.Table entries ->
          let rec go acc = function
            | [] -> Ok (T.Table (List.rev acc))
            | (name, child) :: rest ->
                let child_path =
                  match (path, name) with
                  | "profiles", _ -> Some ""
                  | "", "features" -> Some "features"
                  | "features", "guardianv3" -> Some "features.guardianv3"
                  | "features.guardianv3", "housekeeper" ->
                      Some "features.guardianv3.housekeeper"
                  | "features.guardianv3", "reviewer" ->
                      Some "features.guardianv3.reviewer"
                  | _ -> None
                in
                (match child_path with
                 | None -> go ((name, child) :: acc) rest
                 | Some child_path -> (
                     match name_guardian_positions child_path child with
                     | Ok named -> go ((name, named) :: acc) rest
                     | Error _ as e -> e))
          in
          go [] entries
      | _ -> Ok value)

(* Parse one `-c key=value` override.  The value is parsed as TOML; on
   failure it is treated as a raw string (so `-c model=o3` works without
   quotes), with surrounding quotes stripped.  Error wording verbatim.
   Guardian positional naming runs before the key is canonicalized,
   exactly as upstream entries(). *)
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
        (match name_guardian_positions key value with
         | Ok named -> Ok (canonicalize_override_key key, named)
         | Error _ as e -> e)

let parse_overrides raw =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | s :: rest -> (
        match parse_override s with
        | Ok kv -> go (kv :: acc) rest
        | Error e -> Error e)
  in
  go [] raw
