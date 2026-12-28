(* Round 18 T1 config: precision corners in the config
   fingerprint / origins / key-alias / host-name paths
   (config/src/fingerprint.rs 72 lines, key_aliases.rs
   126, host_name.rs 119 at upstream 52baeae), where the
   earlier occx bodies are close but not byte-exact:

   - Codex_config_layer_stack_state.canonical_json renders floats
     with %.1f / %g, datetimes as plain JSON strings,
     and escapes only quote/backslash/n/r/t + u00XX.  Upstream
     version_for_toml is serde_json::to_value(toml) +
     sort_all_objects + to_vec: floats go through the
     zmij/ryu shortest spelling (non-finite becomes
     null), toml Datetime serializes as the private
     single-key map, and serde_json escapes \b \f too.
     Transcribed precisely here over
     Codex_config_ecma_regexp_json_rendering.ryu_format_finite; the state
     module body is left in place for the integrator to
     swap (partition rule: new module, no rewiring of
     other tracks' call sites this round).
   - record_origins: structured-feature toggle leaves
     record BOTH the leaf path (only for guardianv2 /
     network_proxy / send_message_to_user_async) and
     the toggle-field path; Codex_config_layer_stack_state.origins
     records neither.  Exact transcription here.
   - key_aliases: legacy value is removed BEFORE the
     destination walk, so a non-table destination parent
     or an already-present canonical key drops the
     legacy value silently; entry order is toml
     preserve_order append.  Exact transcription here.
   - host_name: Rust str::trim is Unicode White_Space,
     trim_end_matches('.') strips every trailing dot,
     to_ascii_lowercase leaves non-ASCII untouched, and
     the kernel name goes through to_string_lossy
     (maximal-subpart U+FFFD).  Codex_config_layer_stack_state uses
     String.trim (ASCII) and no lossy step.  Exact
     transcription here over injected resolver facts.

   No network, no DNS, no debugging (hard instruction
   to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): SHA-256 from
   Codex_config_layer_stack_state (carried sqrequest lineage),
   ryu/zmij digits from Codex_config_ecma_regexp_json_rendering (ococ
   lib/json.ml js_number_text lineage), structured
   toggle field from Codex_config_merge, Unicode
   White_Space from Codex_config_unicode tables.  ococ
   has no config fingerprint, origins map, key aliases
   or FQDN host-name resolution; those bodies are new. *)

module T = Codex_toml
module State = Codex_config_layer_stack_state
module Effects = Codex_config_ecma_regexp_json_rendering
module Merge = Codex_config_merge
module Unicode = Codex_config_unicode

let precision18_coverage =
  [ ("fingerprint canonical JSON",
     "toml->serde_json conversion, sort, escape, float");
    ("version_for_toml precise",
     "sha256:<hex> over the precise canonical bytes");
    ("record_origins",
     "toggle leaf + toggle-field double recording");
    ("key alias normalization precise",
     "remove-first drop semantics, append order");
    ("host_name normalization",
     "Unicode trim, trailing dots, ASCII lowercase");
    ("lossy UTF-8 kernel hostname",
     "String::from_utf8_lossy maximal subpart");
    ("FQDN candidate + fallback order",
     "canonname find_map, kernel fallback, cache shape") ]

(* ---------- serde_json string escape ---------- *)

(* serde_json to_vec escape table: quote, backslash, b, f, n, r, t,
   other C0 controls as \u00XX (lowercase hex, 4 digits);
   DEL and all non-ASCII bytes pass through unescaped
   (UTF-8 preserved). *)
let serde_json_escape_into buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when c < '\x20' ->
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"'

let serde_json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  serde_json_escape_into buf s;
  Buffer.contents buf

(* ---------- toml -> serde_json::Value conversion ---------- *)

(* toml crate Datetime Serialize: a single-key map with
   the private key below; the value is the Datetime
   Display string.  occx Codex_toml stores the original
   token, so spellings upstream would normalize on
   Display (lowercase t/z, space separator, fractional
   trailing zeros) are flagged by
   datetime_display_needs_normalization and registered
   pending (cfg-51) instead of guessed. *)
let toml_private_datetime_key = "$__toml_private_datetime"

let datetime_display_needs_normalization token =
  let n = String.length token in
  let rec scan i =
    if i >= n then false
    else
      match token.[i] with
      | 't' | 'z' | ' ' -> true
      | '.' ->
          (* fractional seconds: trailing zero before the
             offset/end means Display trims it *)
          let j = ref (i + 1) in
          while !j < n && token.[!j] >= '0' && token.[!j] <= '9' do
            incr j
          done;
          !j > i + 1 && token.[!j - 1] = '0'
      | _ -> scan (i + 1)
  in
  scan 0

(* sort_all_objects: recursive key sort by Rust String
   Ord (byte lexicographic over UTF-8, which is
   String.compare on the raw bytes).  Duplicate keys
   cannot occur in a toml::Table; if the occx list
   carries them, serde_json::Map insertion is
   last-wins, applied before sorting. *)
let dedup_last_wins entries =
  List.fold_left
    (fun acc (key, value) ->
      (key, value) :: List.remove_assoc key acc)
    [] entries
  |> List.rev

let sort_entries entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

(* Canonical bytes: serde_json::to_vec of the converted,
   sorted value.  Float: Number::from_f64 finite ->
   zmij/ryu shortest spelling; inf/nan -> null.
   Integer: i64 decimal.  Datetime: private-key map. *)
let canonical_json_precise value =
  let buf = Buffer.create 256 in
  let rec emit = function
    | T.String s -> serde_json_escape_into buf s
    | T.Integer i -> Buffer.add_string buf (Int64.to_string i)
    | T.Float f -> (
        match Effects.ryu_format_finite f with
        | Some text -> Buffer.add_string buf text
        | None -> Buffer.add_string buf "null")
    | T.Boolean b ->
        Buffer.add_string buf (if b then "true" else "false")
    | T.Datetime (token, _) ->
        Buffer.add_char buf '{';
        serde_json_escape_into buf toml_private_datetime_key;
        Buffer.add_char buf ':';
        serde_json_escape_into buf token;
        Buffer.add_char buf '}'
    | T.Array xs ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i x ->
            if i > 0 then Buffer.add_char buf ',';
            emit x)
          xs;
        Buffer.add_char buf ']'
    | T.Table entries ->
        let entries =
          sort_entries (dedup_last_wins entries)
        in
        Buffer.add_char buf '{';
        List.iteri
          (fun i (key, v) ->
            if i > 0 then Buffer.add_char buf ',';
            serde_json_escape_into buf key;
            Buffer.add_char buf ':';
            emit v)
          entries;
        Buffer.add_char buf '}'
  in
  emit value;
  Buffer.contents buf

(* fingerprint.rs version_for_toml:
   sha256 over the canonical bytes, "sha256:<hex>".
   to_value failure collapses to Null and to_vec
   failure to empty bytes upstream; neither can fail
   for a toml::Value, so no error channel here. *)
let version_for_toml_precise value =
  "sha256:" ^ State.sha256_hex (canonical_json_precise value)

(* Where the earlier state body diverges, classified
   for the differential registry: float spelling,
   datetime shape, \b/\f escapes. *)
type canonical_divergence =
  | Divergence_float_spelling
  | Divergence_datetime_shape
  | Divergence_escape_bf
  | Divergence_none

let canonical_divergences value =
  let found = ref [] in
  let add d =
    if not (List.mem d !found) then found := d :: !found
  in
  let rec walk = function
    | T.String s ->
        String.iter
          (fun c ->
            if c = '\b' || c = '\012' then add Divergence_escape_bf)
          s
    | T.Float f ->
        let legacy =
          if Float.is_integer f then Printf.sprintf "%.1f" f
          else Printf.sprintf "%g" f
        in
        let precise =
          match Effects.ryu_format_finite f with
          | Some text -> text
          | None -> "null"
        in
        if legacy <> precise then add Divergence_float_spelling
    | T.Datetime _ -> add Divergence_datetime_shape
    | T.Array xs -> List.iter walk xs
    | T.Table entries ->
        List.iter
          (fun (key, v) ->
            walk (T.String key);
            walk v)
          entries
    | T.Integer _ | T.Boolean _ -> ()
  in
  walk value;
  match !found with [] -> [ Divergence_none ] | ds -> List.rev ds

(* ---------- record_origins (fingerprint.rs) ---------- *)

(* Origins map: dotted leaf path -> layer metadata
   (injected as a string tag here; upstream
   ConfigLayerMetadata).  Tables and arrays recurse
   (array indices as decimal path segments); a scalar
   at the empty path records nothing; include(path)
   gates every scalar leaf.  A boolean structured-
   feature toggle leaf records the toggle-field path
   always, and additionally its own leaf path only
   for guardianv2 / network_proxy /
   send_message_to_user_async.  Later layers overwrite
   earlier origins for the same path (HashMap insert). *)
let toggle_leaf_also_recorded =
  [ "guardianv2"; "network_proxy"; "send_message_to_user_async" ]

let record_origins ~include_path ~meta value origins =
  let insert origins path =
    let key = String.concat "." path in
    (key, meta) :: List.remove_assoc key origins
  in
  let rec walk path value origins =
    match value with
    | T.Table entries ->
        List.fold_left
          (fun origins (key, child) ->
            walk (path @ [ key ]) child origins)
          origins entries
    | T.Array items ->
        let _, origins =
          List.fold_left
            (fun (index, origins) item ->
              ( index + 1,
                walk (path @ [ string_of_int index ]) item origins ))
            (0, origins) items
        in
        origins
    | scalar ->
        if path = [] then origins
        else if not (include_path path) then origins
        else
          match scalar with
          | T.Boolean _ -> (
              match Merge.structured_feature_toggle_field path with
              | Some toggle_field ->
                  let origins =
                    match List.rev path with
                    | last :: _
                      when List.mem last toggle_leaf_also_recorded ->
                        insert origins path
                    | _ -> origins
                  in
                  insert origins (path @ [ toggle_field ])
              | None -> insert origins path)
          | _ -> insert origins path
  in
  walk [] value origins

(* ---------- key_aliases.rs precise ---------- *)

(* CONFIG_KEY_ALIASES order is the fold order; each
   alias applies only in its containing table. *)
let config_key_aliases_precise = Merge.config_key_aliases

(* normalize_table_key_aliases: remove the legacy key
   first; then walk/create destination parents (entry
   or_insert appends at the end, preserve_order); a
   non-table parent abandons the alias with the legacy
   value already dropped; the final entry or_insert
   keeps an existing canonical value and drops the
   legacy one. *)
let normalize_table_key_aliases_precise path entries =
  List.fold_left
    (fun entries (legacy, canonical) ->
      match List.rev legacy with
      | [] -> entries
      | legacy_key :: rev_table_path ->
          let table_path = List.rev rev_table_path in
          if table_path <> path then entries
          else
            let rec strip_prefix prefix rest =
              match (prefix, rest) with
              | [], rest -> Some rest
              | p :: ps, x :: xs when p = x -> strip_prefix ps xs
              | _ -> None
            in
            (match strip_prefix table_path canonical with
             | None -> entries
             | Some [] -> entries
             | Some canonical_rel -> (
                 match List.assoc_opt legacy_key entries with
                 | None -> entries
                 | Some value ->
                     let entries =
                       List.filter
                         (fun (k, _) -> k <> legacy_key)
                         entries
                     in
                     let rec insert entries rel =
                       match rel with
                       | [] -> Some entries
                       | [ key ] ->
                           if List.mem_assoc key entries then
                             Some entries
                           else Some (entries @ [ (key, value) ])
                       | parent :: rest -> (
                           match List.assoc_opt parent entries with
                           | Some (T.Table sub) -> (
                               match insert sub rest with
                               | None -> None
                               | Some sub' ->
                                   Some
                                     (List.map
                                        (fun (k, v) ->
                                          if k = parent then
                                            (k, T.Table sub')
                                          else (k, v))
                                        entries))
                           | Some _ -> None (* value dropped *)
                           | None -> (
                               match insert [] rest with
                               | None -> None
                               | Some sub ->
                                   Some
                                     (entries
                                      @ [ (parent, T.Table sub) ])))
                     in
                     (match insert entries canonical_rel with
                      | Some entries' -> entries'
                      | None -> entries))))
    entries config_key_aliases_precise

(* normalize_key_aliases: subtrees outside every legacy
   prefix are returned untouched (clone); arrays keep
   the same path for their elements. *)
let rec normalize_key_aliases_precise_at path value =
  let relevant =
    List.exists
      (fun (legacy, _) ->
        let rec is_prefix prefix rest =
          match (prefix, rest) with
          | [], _ -> true
          | p :: ps, x :: xs -> p = x && is_prefix ps xs
          | _ -> false
        in
        is_prefix path legacy)
      config_key_aliases_precise
  in
  if not relevant then value
  else
    match value with
    | T.Table entries ->
        let entries =
          List.map
            (fun (key, child) ->
              ( key,
                normalize_key_aliases_precise_at (path @ [ key ])
                  child ))
            entries
        in
        T.Table (normalize_table_key_aliases_precise path entries)
    | T.Array items ->
        T.Array
          (List.map (normalize_key_aliases_precise_at path) items)
    | scalar -> scalar

let normalize_key_aliases_precise value =
  normalize_key_aliases_precise_at [] value

(* normalize_base_key_aliases: only base tables reached
   by the overlay are normalized, at each reached level
   before recursing into overlay keys present in base;
   unrelated base tables stay raw so the write-back
   version still matches the file on disk. *)
let rec normalize_base_key_aliases_precise path base overlay =
  match (base, overlay) with
  | T.Table base_entries, T.Table overlay_entries ->
      let base_entries =
        normalize_table_key_aliases_precise path base_entries
      in
      T.Table
        (List.map
           (fun (key, value) ->
             match List.assoc_opt key overlay_entries with
             | Some overlay_value ->
                 ( key,
                   normalize_base_key_aliases_precise
                     (path @ [ key ]) value overlay_value )
             | None -> (key, value))
           base_entries)
  | _ -> base

(* ---------- host_name.rs precise ---------- *)

(* Rust char::is_whitespace = Unicode White_Space
   property.  Decoded from UTF-8 code points; invalid
   bytes are not whitespace (the lossy step runs first
   upstream for the kernel name). *)
let is_unicode_whitespace cp =
  Unicode.property_matches "White_Space" cp

let utf8_decode_at s i =
  let n = String.length s in
  let byte j = Char.code s.[j] in
  let cont j =
    j < n && byte j land 0xc0 = 0x80
  in
  if i >= n then None
  else
    let b0 = byte i in
    if b0 < 0x80 then Some (b0, 1)
    else if b0 >= 0xc2 && b0 <= 0xdf && cont (i + 1) then
      Some (((b0 land 0x1f) lsl 6) lor (byte (i + 1) land 0x3f), 2)
    else if b0 >= 0xe0 && b0 <= 0xef && cont (i + 1) && cont (i + 2)
    then
      (* strict second-byte range (round 51): E0 needs
         A0..BF and ED needs 80..9F, else an overlong
         encoding of U+0020 / a surrogate would decode
         as a code point Rust str can never contain *)
      let b1 = byte (i + 1) in
      if (b0 = 0xe0 && b1 < 0xa0) || (b0 = 0xed && b1 > 0x9f) then
        None
      else
        Some
          ( ((b0 land 0x0f) lsl 12)
            lor ((b1 land 0x3f) lsl 6)
            lor (byte (i + 2) land 0x3f),
            3 )
    else if
      b0 >= 0xf0 && b0 <= 0xf4 && cont (i + 1) && cont (i + 2)
      && cont (i + 3)
    then
      let b1 = byte (i + 1) in
      if (b0 = 0xf0 && b1 < 0x90) || (b0 = 0xf4 && b1 > 0x8f) then
        None
      else
        Some
          ( ((b0 land 0x07) lsl 18)
            lor ((b1 land 0x3f) lsl 12)
            lor ((byte (i + 2) land 0x3f) lsl 6)
            lor (byte (i + 3) land 0x3f),
            4 )
    else None

(* str::trim: strip Unicode White_Space from both ends. *)
let rust_trim s =
  let n = String.length s in
  let start = ref 0 in
  let rec advance () =
    match utf8_decode_at s !start with
    | Some (cp, len) when is_unicode_whitespace cp ->
        start := !start + len;
        advance ()
    | _ -> ()
  in
  advance ();
  let stop = ref n in
  let rec retreat () =
    (* find the last code point start before !stop *)
    let i = ref (!stop - 1) in
    while !i > !start && Char.code s.[!i] land 0xc0 = 0x80 do
      decr i
    done;
    if !i < !start then ()
    else
      match utf8_decode_at s !i with
      | Some (cp, len)
        when !i + len = !stop && is_unicode_whitespace cp ->
          stop := !i;
          retreat ()
      | _ -> ()
  in
  if !stop > !start then retreat ();
  if !stop <= !start then ""
  else String.sub s !start (!stop - !start)

(* normalize_host_name: trim, strip ALL trailing '.',
   empty -> None, else ASCII-lowercase (non-ASCII
   bytes unchanged).  Order matters: "host. " trims to
   "host." then strips the dot; "host ." keeps the
   inner space. *)
let normalize_host_name_precise hostname =
  let trimmed = rust_trim hostname in
  let rec strip_dots s =
    let n = String.length s in
    if n > 0 && s.[n - 1] = '.' then strip_dots (String.sub s 0 (n - 1))
    else s
  in
  let normalized = strip_dots trimmed in
  if normalized = "" then None
  else Some (String.lowercase_ascii normalized)

(* normalize_fqdn_candidate: normalized and containing
   a '.' (a short canonname is not an FQDN). *)
let normalize_fqdn_candidate hostname =
  match normalize_host_name_precise hostname with
  | Some name when String.contains name '.' -> Some name
  | _ -> None

(* String::from_utf8_lossy / OsString to_string_lossy:
   each maximal invalid subsequence becomes one U+FFFD
   (Unicode substitution of maximal subpart). *)
let replacement_char = "\xef\xbf\xbd" (* U+FFFD *)

let utf8_lossy s =
  let n = String.length s in
  let buf = Buffer.create n in
  let byte i = Char.code s.[i] in
  let cont i = i < n && byte i land 0xc0 = 0x80 in
  let rec loop i =
    if i >= n then ()
    else
      let b0 = byte i in
      if b0 < 0x80 then begin
        Buffer.add_char buf s.[i];
        loop (i + 1)
      end
      else if b0 >= 0xc2 && b0 <= 0xdf then
        if cont (i + 1) then begin
          Buffer.add_substring buf s i 2;
          loop (i + 2)
        end
        else begin
          Buffer.add_string buf replacement_char;
          loop (i + 1)
        end
      else if b0 >= 0xe0 && b0 <= 0xef then begin
        (* second-byte range depends on lead: E0 A0..BF,
           ED 80..9F (no surrogates), else 80..BF *)
        let lo, hi =
          if b0 = 0xe0 then (0xa0, 0xbf)
          else if b0 = 0xed then (0x80, 0x9f)
          else (0x80, 0xbf)
        in
        if i + 1 < n && byte (i + 1) >= lo && byte (i + 1) <= hi then
          if cont (i + 2) then begin
            Buffer.add_substring buf s i 3;
            loop (i + 3)
          end
          else begin
            Buffer.add_string buf replacement_char;
            loop (i + 2)
          end
        else begin
          Buffer.add_string buf replacement_char;
          loop (i + 1)
        end
      end
      else if b0 >= 0xf0 && b0 <= 0xf4 then begin
        let lo, hi =
          if b0 = 0xf0 then (0x90, 0xbf)
          else if b0 = 0xf4 then (0x80, 0x8f)
          else (0x80, 0xbf)
        in
        if i + 1 < n && byte (i + 1) >= lo && byte (i + 1) <= hi then
          if cont (i + 2) then
            if cont (i + 3) then begin
              Buffer.add_substring buf s i 4;
              loop (i + 4)
            end
            else begin
              Buffer.add_string buf replacement_char;
              loop (i + 3)
            end
          else begin
            Buffer.add_string buf replacement_char;
            loop (i + 2)
          end
        else begin
          Buffer.add_string buf replacement_char;
          loop (i + 1)
        end
      end
      else begin
        Buffer.add_string buf replacement_char;
        loop (i + 1)
      end
  in
  loop 0;
  Buffer.contents buf

(* os_host_name: normalize(lossy(kernel hostname)),
   process-cached (LazyLock, computed once). *)
let os_host_name_of_kernel kernel_bytes =
  normalize_host_name_precise (utf8_lossy kernel_bytes)

(* compute_host_name: kernel name required first (None
   propagates); then FQDN if the resolver yields a
   qualified candidate, else the kernel name.  Unix:
   getaddrinfo(AI_CANONNAME) entries in order, errors
   skipped, first canonname that normalizes to an FQDN
   wins.  Windows: PhysicalDnsFullyQualified computer
   name, into_string must succeed.  Other platforms:
   no FQDN. *)
type host_platform = Host_unix | Host_windows | Host_other

let local_fqdn_unix canonname_results =
  let rec go = function
    | [] -> None
    | Error _ :: rest -> go rest
    | Ok None :: rest -> go rest
    | Ok (Some canonname) :: rest -> (
        match normalize_fqdn_candidate canonname with
        | Some fqdn -> Some fqdn
        | None -> go rest)
  in
  go canonname_results

let local_fqdn_windows computer_name =
  match computer_name with
  | Error _ -> None
  | Ok name -> normalize_fqdn_candidate name

let compute_host_name ~platform ~kernel_bytes ~unix_canonames
    ~windows_computer_name =
  match os_host_name_of_kernel kernel_bytes with
  | None -> None
  | Some kernel_hostname ->
      let fqdn =
        match platform with
        | Host_unix -> local_fqdn_unix unix_canonames
        | Host_windows -> local_fqdn_windows windows_computer_name
        | Host_other -> None
      in
      (match fqdn with
       | Some fqdn -> Some fqdn
       | None -> Some kernel_hostname)

(* LazyLock cache shape: first call computes (Unix may
   block on DNS), later calls clone the cached Option. *)
type host_name_cache = {
  mutable hnc_value : string option option;
  mutable hnc_computations : int;
}

let host_name_cache_create () =
  { hnc_value = None; hnc_computations = 0 }

let host_name_cached cache compute =
  match cache.hnc_value with
  | Some value -> value
  | None ->
      cache.hnc_computations <- cache.hnc_computations + 1;
      let value = compute () in
      cache.hnc_value <- Some value;
      value

let precision18_remaining_long_tail =
  [ "toml Datetime Display normalization spellings \
     (crate golden, cfg-51); token preserved until then";
    "serde_json::to_value failure collapse is \
     unreachable for toml::Value (registered, cfg-52)";
    "real getaddrinfo AI_CANONNAME / Windows computer \
     name (platform capture, cfg-53)";
    "integrator swap of State.canonical_json / origins \
     / host_name to the precise bodies (call sites \
     outside this partition this round)" ]
