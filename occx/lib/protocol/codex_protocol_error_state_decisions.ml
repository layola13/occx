(* Protocol long-tail semantics (round 5, transcription only).
   Upstream: codex-rs/protocol/src/{error,agent_error,
   codex_error_info,auth,exec_output}.rs, async-utils/src/backoff.rs,
   http-client/src/retry_after.rs, secrets/src/sanitizer.rs,
   utils/path-uri/src/{config_path,native_path_bytes,lib}.rs,
   rollout/src/{compression,seekable_reader}.rs (+ compression submodules),
   state/src/{sqlite,migrations}.rs + sqlite submodules {connection,busy_retry,
   nfs,private,validation}.rs + runtime/recovery.rs, and the serde
   derive semantics exercised across protocol/history/rollout.
   Reuse (iron rule): no ococ surface is carried - every name and
   wording here is codex semantics with no opencode equivalent.
   Engine patterns only: the sqlite3/zstd CLI-child pattern and the
   JSON source-text number shape already established in
   Codex_state_db/Codex_rollout_filesystem/Codex_json; this module adds the
   pure decision tables those engines must obey, plus the typed
   CodexErr taxonomy the string-carrying CodexResult lacked.
   Why a new module: it depends on every earlier protocol module
   (payloads, types, rollout_fs, state_db) and nothing depends on
   it, so the long tail lands without rewiring existing callers. *)

module J = Codex_json
module P = Codex_event_payloads
module Proto = Codex_protocol_types
module Fs = Codex_rollout_filesystem
module Db = Codex_state_db
module Path_uri = Codex_path_uri

(* ================= serde derive compatibility =====================
   The exact acceptance/rejection shape of serde_derive + serde_json
   for the attribute combinations upstream uses. Decoders in this
   library historically defaulted missing/wrong-typed fields; these
   helpers are the strict reference semantics: unknown fields are
   ignored unless deny_unknown_fields, duplicate fields are an
   error, Option fields accept missing or null, untagged variants
   are tried in declaration order with the LAST error discarded in
   favour of the generic untagged message, and serde(other) drops
   unknown tags (payload included for internally tagged enums). *)

let serde_expected_list = function
  | [] -> "no fields"
  | [ one ] -> Printf.sprintf "`%s`" one
  | [ a; b ] -> Printf.sprintf "`%s` or `%s`" a b
  | many ->
      "one of "
      ^ String.concat ", " (List.map (fun f -> "`" ^ f ^ "`") many)

(* deny_unknown_fields: first unknown key in document order wins. *)
let serde_deny_unknown_fields ~known j =
  match j with
  | J.Object fields -> (
      match List.find_opt (fun (k, _) -> not (List.mem k known)) fields with
      | None -> Ok ()
      | Some (k, _) ->
          Error
            (Printf.sprintf "unknown field `%s`, expected %s" k
               (serde_expected_list known)))
  | _ -> Error "invalid type: expected struct"

let serde_unknown_fields ~known j =
  match j with
  | J.Object fields ->
      List.filter (fun (k, _) -> not (List.mem k known)) fields
  | _ -> []

(* Duplicate known fields: serde_derive errors even when the struct
   ignores unknown fields; unknown duplicates are ignored with them,
   and flatten maps keep the last value (BTreeMap collect). *)
let serde_duplicate_field ~known j =
  match j with
  | J.Object fields ->
      let seen = ref [] in
      List.find_map
        (fun (k, _) ->
          if not (List.mem k known) then None
          else if List.mem k !seen then Some k
          else begin
            seen := k :: !seen;
            None
          end)
        fields
  | _ -> None

let serde_check_struct ~known ~deny_unknown j =
  match serde_duplicate_field ~known j with
  | Some k -> Error (Printf.sprintf "duplicate field `%s`" k)
  | None ->
      if deny_unknown then serde_deny_unknown_fields ~known j else Ok ()

let serde_missing_field name = Error (Printf.sprintf "missing field `%s`" name)

(* A required field: present (null only if the type admits it). *)
let serde_required j name =
  match J.find name j with
  | Some v -> Ok v
  | None -> serde_missing_field name

(* Option<T>: missing and null are both None; a present wrong-typed
   value is an error, never None. *)
let serde_option j name decode =
  match J.find name j with
  | None | Some J.Null -> Ok None
  | Some v -> ( match decode v with Ok x -> Ok (Some x) | Error e -> Error e)

(* #[serde(default)]: missing uses Default; null is still an error
   for a non-Option field. *)
let serde_default j name ~default decode =
  match J.find name j with
  | None -> Ok default
  | Some v -> decode v

let serde_type_name = function
  | J.Null -> "null"
  | J.Bool b -> if b then "boolean `true`" else "boolean `false`"
  | J.Number n -> "number `" ^ n ^ "`"
  | J.String s -> "string \"" ^ s ^ "\""
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"

let serde_invalid_type ~expected j =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (serde_type_name j)
       expected)

let serde_as_bool = function
  | J.Bool b -> Ok b
  | j -> serde_invalid_type ~expected:"a boolean" j

let serde_as_string = function
  | J.String s -> Ok s
  | j -> serde_invalid_type ~expected:"a string" j

let serde_as_array decode = function
  | J.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match decode x with
            | Ok v -> go (v :: acc) rest
            | Error e -> Error e)
      in
      go [] xs
  | j -> serde_invalid_type ~expected:"a sequence" j

(* Integer ranges: serde_json numbers are arbitrary precision in
   this library's Value; a float spelling (1.0, 1e2) never decodes
   as an integer, and out-of-range is an error, not a wrap. *)
let serde_int_in_range ~min ~max ~expected = function
  | J.Number n -> (
      match Int64.of_string_opt n with
      | Some i when i >= min && i <= max -> Ok i
      | Some _ ->
          Error (Printf.sprintf "invalid value: integer `%s`, expected %s" n expected)
      | None -> serde_invalid_type ~expected (J.Number n))
  | j -> serde_invalid_type ~expected j

let serde_as_u16 =
  serde_int_in_range ~min:0L ~max:65535L ~expected:"u16"

let serde_as_u32 =
  serde_int_in_range ~min:0L ~max:4294967295L ~expected:"u32"

let serde_as_i64 =
  serde_int_in_range ~min:Int64.min_int ~max:Int64.max_int ~expected:"i64"

let serde_as_usize =
  serde_int_in_range ~min:0L ~max:9223372036854775807L ~expected:"usize"

(* Unknown variant wording (externally/untagged unit enums). *)
let serde_unknown_variant ~variants tag =
  Error
    (Printf.sprintf "unknown variant `%s`, expected %s" tag
       (serde_expected_list variants))

(* serde(other) unit enum: known tags decode, anything else is the
   other variant; a non-string is still a type error. *)
let serde_other_enum ~known ~other j =
  match j with
  | J.String s -> Ok (match List.assoc_opt s known with Some v -> v | None -> other)
  | _ -> serde_invalid_type ~expected:"enum variant" j

(* Untagged: variants tried in order; if all fail the error is the
   generic message, never a variant's own. Order is observable:
   auth PlanType Known before Unknown(String) means a known plan
   spelling never reaches the string fallback, while "hc" reaches
   Known only through its alias. *)
let serde_untagged decoders j =
  let rec go = function
    | [] ->
        Error
          "data did not match any variant of untagged enum"
    | decode :: rest -> (
        match decode j with Ok v -> Ok v | Error _ -> go rest)
  in
  go decoders

(* Internally tagged (tag="type"): the tag must be a string field;
   unknown tag with serde(other) drops the whole payload; without
   it, unknown variant; a missing tag is missing field `type`. *)
let serde_internally_tagged ~tag_field ~known ~other j =
  match J.find tag_field j with
  | None -> serde_missing_field tag_field
  | Some (J.String tag) -> (
      match List.assoc_opt tag known with
      | Some decode -> decode j
      | None -> (
          match other with
          | Some v -> Ok v
          | None ->
              serde_unknown_variant
                ~variants:(List.map fst known)
                tag))
  | Some v -> serde_invalid_type ~expected:"enum variant" v

(* Externally tagged: bare string = unit variant, single-key object
   = payload variant; multi-key objects and payload-carrying unit
   variants are errors (see codex_error_info.rs probe). *)
let serde_externally_tagged ~unit_variants ~payload_variants ~other j =
  match j with
  | J.String tag -> (
      match List.assoc_opt tag unit_variants with
      | Some v -> Ok v
      | None ->
          if List.mem_assoc tag payload_variants then
            Error "invalid type: unit variant, expected struct variant"
          else (
            match other with
            | Some v -> Ok v
            | None ->
                serde_unknown_variant
                  ~variants:
                    (List.map fst unit_variants @ List.map fst payload_variants)
                  tag))
  | J.Object [ (tag, body) ] -> (
      match List.assoc_opt tag payload_variants with
      | Some decode -> decode body
      | None ->
          if List.mem_assoc tag unit_variants then
            Error "invalid type: map, expected unit variant"
          else (
            match other with
            | Some v -> Ok v
            | None ->
                serde_unknown_variant
                  ~variants:
                    (List.map fst unit_variants @ List.map fst payload_variants)
                  tag))
  | J.Object _ -> Error "invalid type: map with multiple keys, expected enum"
  | _ -> serde_invalid_type ~expected:"enum" j

(* Flatten: remaining fields collect into a map, last duplicate
   wins, key order is BTreeMap (sorted) for upstream's maps. *)
let serde_flatten_rest ~known j =
  serde_unknown_fields ~known j
  |> List.fold_left
       (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
       []
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)

(* Alias: canonical name wins for serialization; on decode either
   spelling fills the field and both present is a duplicate. *)
let serde_aliased_field j ~canonical ~alias =
  match (J.find canonical j, J.find alias j) with
  | Some _, Some _ ->
      Error (Printf.sprintf "duplicate field `%s`" canonical)
  | Some v, None | None, Some v -> Ok (Some v)
  | None, None -> Ok None

(* skip_serializing_if predicates upstream uses. *)
let serde_skip_if_none = function None -> true | Some _ -> false
let serde_skip_if_empty_list = function [] -> true | _ -> false
let serde_skip_if_false b = not b
let serde_skip_if_zero_i64 i = i = 0L

(* ================= redact (secrets/src/sanitizer.rs) ==============
   Hand scanners for the four regexes, in upstream replacement
   order. regex crate semantics preserved: leftmost match, greedy
   quantifiers, \b is a Unicode word boundary, (?i) folds ASCII
   plus the Kelvin sign / long s for k/s. No ococ equivalent: the
   shell-environment name excludes in Codex_protocol_auxiliary_types are a
   different surface (env names, not secret values). *)

let redact_placeholder = "[REDACTED_SECRET]"

(* UTF-8 decode one codepoint; invalid bytes are one-byte units
   that are never word characters. *)
let utf8_decode_at s i =
  let n = String.length s in
  if i >= n then None
  else
    let b = Char.code s.[i] in
    if b < 0x80 then Some (b, 1)
    else
      let len, min_cp =
        if b >= 0xC2 && b <= 0xDF then (2, 0x80)
        else if b >= 0xE0 && b <= 0xEF then (3, 0x800)
        else if b >= 0xF0 && b <= 0xF4 then (4, 0x10000)
        else (0, 0)
      in
      if len = 0 || i + len > n then Some (0xFFFD, 1)
      else begin
        let cp = ref (b land (0x7F lsr len)) in
        let ok = ref true in
        for k = 1 to len - 1 do
          let cb = Char.code s.[i + k] in
          if cb land 0xC0 <> 0x80 then ok := false;
          cp := (!cp lsl 6) lor (cb land 0x3F)
        done;
        if !ok && !cp >= min_cp && !cp <= 0x10FFFF
           && not (!cp >= 0xD800 && !cp <= 0xDFFF)
        then Some (!cp, len)
        else Some (0xFFFD, 1)
      end

(* Unicode \w approximation: letters, marks, decimal digits,
   connector punctuation and join controls. Broad ranges; the
   boundary cases upstream tests (NBSP, Kelvin) are exact. *)
let is_unicode_word_cp cp =
  (cp >= 0x30 && cp <= 0x39)
  || (cp >= 0x41 && cp <= 0x5A)
  || cp = 0x5F
  || (cp >= 0x61 && cp <= 0x7A)
  || cp = 0xB7 || cp = 0x387 || cp = 0x200C || cp = 0x200D
  || (cp >= 0xAA && cp <> 0xD7 && cp <> 0xF7 && cp < 0x300)
  || (cp >= 0x300 && cp < 0x2000)
  || (cp >= 0x203F && cp <= 0x2040)
  || (cp >= 0x2070 && cp < 0x3000 && cp <> 0x212A)
  || cp = 0x212A
  || (cp >= 0x3040 && cp < 0xD800)
  || (cp >= 0xF900 && cp < 0xFF00)
  || (cp >= 0xFF10 && cp <= 0xFF19)
  || (cp >= 0xFF21 && cp <= 0xFF3A)
  || cp = 0xFF3F
  || (cp >= 0xFF41 && cp <= 0xFF5A)
  || cp >= 0x10000

let word_boundary_before s i =
  let before =
    if i = 0 then false
    else begin
      (* step back over continuation bytes *)
      let rec start j =
        if j > 0 && Char.code s.[j] land 0xC0 = 0x80 then start (j - 1)
        else j
      in
      match utf8_decode_at s (start (i - 1)) with
      | Some (cp, _) -> is_unicode_word_cp cp
      | None -> false
    end
  in
  let after =
    match utf8_decode_at s i with
    | Some (cp, _) -> is_unicode_word_cp cp
    | None -> false
  in
  before <> after

let ascii_lower_char c =
  if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c

(* (?i) literal match at byte offset: ASCII fold, plus U+212A for
   k and U+017F for s (regex crate simple case folding). *)
let match_ci_literal s i lit =
  let n = String.length s and m = String.length lit in
  let rec go pos k =
    if k >= m then Some pos
    else if pos >= n then None
    else
      let want = ascii_lower_char lit.[k] in
      let c = s.[pos] in
      if ascii_lower_char c = want then go (pos + 1) (k + 1)
      else if want = 'k' && pos + 2 < n
              && Char.code s.[pos] = 0xE2 && Char.code s.[pos + 1] = 0x84
              && Char.code s.[pos + 2] = 0xAA
      then go (pos + 3) (k + 1)
      else if want = 's' && pos + 1 < n
              && Char.code s.[pos] = 0xC5 && Char.code s.[pos + 1] = 0xBF
      then go (pos + 2) (k + 1)
      else None
  in
  go i 0

let is_ascii_alnum c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')

(* Replace all non-overlapping matches; [find] returns
   (start, stop, replacement) for the leftmost match at/after i. *)
let replace_all_with s find =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    match find s i with
    | None -> Buffer.add_substring buf s i (String.length s - i)
    | Some (start, stop, replacement) ->
        Buffer.add_substring buf s i (start - i);
        Buffer.add_string buf replacement;
        go stop
  in
  go 0;
  Buffer.contents buf

(* (?i:\bBearer)[ \t]+[A-Za-z0-9._~+/-]{16,}=* *)
let find_bearer s from =
  let n = String.length s in
  let token_char c =
    is_ascii_alnum c || c = '.' || c = '_' || c = '~' || c = '+' || c = '/'
    || c = '-'
  in
  let rec scan i =
    if i >= n then None
    else if word_boundary_before s i then
      match match_ci_literal s i "bearer" with
      | Some after_word ->
          let j = ref after_word in
          while !j < n && (s.[!j] = ' ' || s.[!j] = '\t') do
            incr j
          done;
          if !j = after_word then scan (i + 1)
          else begin
            let start = !j in
            while !j < n && token_char s.[!j] do
              incr j
            done;
            if !j - start >= 16 then begin
              while !j < n && s.[!j] = '=' do
                incr j
              done;
              Some (i, !j, "Bearer " ^ redact_placeholder)
            end
            else scan (i + 1)
          end
      | None -> scan (i + 1)
    else scan (i + 1)
  in
  scan from

(* sk-[A-Za-z0-9]{20,} (no boundary: a prefix inside a word still
   matches, exactly as the regex does) *)
let find_openai_key s from =
  let n = String.length s in
  let rec scan i =
    if i + 3 > n then None
    else if s.[i] = 's' && s.[i + 1] = 'k' && s.[i + 2] = '-' then begin
      let j = ref (i + 3) in
      while !j < n && is_ascii_alnum s.[!j] do
        incr j
      done;
      if !j - (i + 3) >= 20 then Some (i, !j, redact_placeholder)
      else scan (i + 1)
    end
    else scan (i + 1)
  in
  scan from

(* \bAKIA[0-9A-Z]{16}\b *)
let find_aws_key s from =
  let n = String.length s in
  let rec scan i =
    if i + 20 > n then None
    else if
      word_boundary_before s i
      && String.sub s i 4 = "AKIA"
      && (let ok = ref true in
          for k = 4 to 19 do
            let c = s.[i + k] in
            if not ((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z')) then
              ok := false
          done;
          !ok)
      && word_boundary_before s (i + 20)
    then Some (i, i + 20, redact_placeholder)
    else scan (i + 1)
  in
  scan from

(* secret assignment regex: keyword, separator, optional quote,
   at least 8 non-space non-quote chars. Whitespace is Unicode. *)
let is_regex_space_at s i =
  match utf8_decode_at s i with
  | Some (cp, len) ->
      let space =
        cp = 0x09 || cp = 0x0A || cp = 0x0B || cp = 0x0C || cp = 0x0D
        || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
        || (cp >= 0x2000 && cp <= 0x200A)
        || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
        || cp = 0x3000
      in
      if space then Some len else None
  | None -> None

let find_secret_assignment s from =
  let n = String.length s in
  let keywords = [ "api_key"; "api-key"; "apikey"; "token"; "secret"; "password" ] in
  let rec scan i =
    if i >= n then None
    else if not (word_boundary_before s i) then scan (i + 1)
    else
      let matched =
        List.find_map
          (fun kw ->
            match match_ci_literal s i kw with
            | Some stop when word_boundary_before s stop -> Some (kw, stop)
            | _ -> None)
          keywords
      in
      match matched with
      | None -> scan (i + 1)
      | Some (_kw, kw_stop) ->
          let j = ref kw_stop in
          let skip_spaces () =
            let rec go () =
              match is_regex_space_at s !j with
              | Some len ->
                  j := !j + len;
                  go ()
              | None -> ()
            in
            go ()
          in
          skip_spaces ();
          if !j >= n || (s.[!j] <> ':' && s.[!j] <> '=') then scan (i + 1)
          else begin
            incr j;
            skip_spaces ();
            let _quote =
              if !j < n && (s.[!j] = '"' || s.[!j] = '\'') then begin
                let q = String.make 1 s.[!j] in
                incr j;
                q
              end
              else ""
            in
            let value_start = !j in
            let rec count_value pos count =
              if pos >= n then (pos, count)
              else if s.[pos] = '"' || s.[pos] = '\'' then (pos, count)
              else
                match is_regex_space_at s pos with
                | Some _ -> (pos, count)
                | None ->
                    let len =
                      match utf8_decode_at s pos with
                      | Some (_, l) -> l
                      | None -> 1
                    in
                    count_value (pos + len) (count + 1)
            in
            let value_stop, value_chars = count_value value_start 0 in
            if value_chars >= 8 then
              Some
                ( i,
                  value_stop,
                  String.sub s i (value_start - i) ^ redact_placeholder )
            else scan (i + 1)
          end
  in
  scan from

let redact_secrets input =
  input
  |> (fun s -> replace_all_with s find_bearer)
  |> (fun s -> replace_all_with s find_openai_key)
  |> (fun s -> replace_all_with s find_aws_key)
  |> fun s -> replace_all_with s find_secret_assignment

(* redact_command_history: whole-command redaction triggers first,
   then bearer/AWS, then the command matcher (URL userinfo,
   sk-/github tokens with escape-or-boundary prefix, and
   assignments masked through end of line). *)
let redact_command_history text =
  let lower = String.lowercase_ascii text in
  let contains needle =
    let ln = String.length needle and ls = String.length lower in
    let rec go i =
      i + ln <= ls && (String.sub lower i ln = needle || go (i + 1))
    in
    go 0
  in
  let words =
    String.split_on_char ' ' lower
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.filter (fun w -> w <> "")
  in
  let trim_quotes w =
    let n = String.length w in
    let lo = if n > 0 && (w.[0] = '\'' || w.[0] = '"') then 1 else 0 in
    let hi =
      if n > lo && (w.[n - 1] = '\'' || w.[n - 1] = '"') then n - 1 else n
    in
    String.sub w lo (hi - lo)
  in
  let starts_with prefix w =
    String.length w >= String.length prefix
    && String.sub w 0 (String.length prefix) = prefix
  in
  if
    contains "authorization:" || contains "cookie:" || contains "sshpass"
    || contains "--password"
    || List.exists
         (fun arg -> List.mem (trim_quotes arg) [ "--token"; "--api-key" ])
         words
    || contains "--user="
    || (contains "curl"
        && List.exists
             (fun arg ->
               arg = "--user" || arg = "--cookie"
               || starts_with "--cookie=" arg
               || starts_with "-u" arg || starts_with "-b" arg)
             words)
  then redact_placeholder
  else begin
    let redacted =
      text
      |> (fun s -> replace_all_with s find_bearer)
      |> fun s -> replace_all_with s find_aws_key
    in
    if
      not
        (String.contains redacted '=' || String.contains redacted ':'
        || String.contains redacted '_'
        || (let ln = 3 and ls = String.length redacted in
            let rec go i =
              i + ln <= ls && (String.sub redacted i ln = "sk-" || go (i + 1))
            in
            go 0))
    then redacted
    else begin
      (* scheme userinfo URL *)
      let find_url_userinfo s from =
        let n = String.length s in
        let scheme_char c =
          is_ascii_alnum c || c = '_' || c = '+' || c = '.' || c = '-'
        in
        let rec scan i =
          if i >= n then None
          else if scheme_char s.[i] then begin
            let j = ref i in
            while !j < n && scheme_char s.[!j] do
              incr j
            done;
            if
              !j + 2 < n && s.[!j] = ':' && s.[!j + 1] = '/'
              && s.[!j + 2] = '/'
            then begin
              let k = ref (!j + 3) in
              while
                !k < n
                && is_regex_space_at s !k = None
                && s.[!k] <> '/' && s.[!k] <> '?' && s.[!k] <> '#'
                && s.[!k] <> '@'
              do
                incr k
              done;
              if !k < n && s.[!k] = '@' then begin
                let stop = ref (!k + 1) in
                while !stop < n && is_regex_space_at s !stop = None do
                  incr stop
                done;
                Some (i, !stop, redact_placeholder)
              end
              else scan (i + 1)
            end
            else scan (i + 1)
          end
          else scan (i + 1)
        in
        scan from
      in
      (* prefixed token with escape-or-boundary prefix *)
      let find_prefixed_token s from =
        let n = String.length s in
        let prefixes =
          [ "sk-"; "github_pat_"; "ghp_"; "gho_"; "ghu_"; "ghs_"; "ghr_" ]
        in
        let try_at i escape_len =
          List.find_map
            (fun prefix ->
              let start = i + escape_len in
              if
                start + String.length prefix <= n
                && String.sub s start (String.length prefix) = prefix
              then begin
                let j = ref (start + String.length prefix) in
                while
                  !j < n
                  && (is_ascii_alnum s.[!j] || s.[!j] = '_' || s.[!j] = '-')
                do
                  incr j
                done;
                if !j - (start + String.length prefix) >= 20 then
                  Some
                    ( i,
                      !j,
                      String.sub s i escape_len ^ redact_placeholder )
                else None
              end
              else None)
            prefixes
        in
        let rec scan i =
          if i >= n then None
          else
            let escape_match =
              if
                i + 1 < n && s.[i] = '\\'
                && (s.[i + 1] = 'n' || s.[i + 1] = 'r' || s.[i + 1] = 't')
              then try_at i 2
              else None
            in
            match escape_match with
            | Some _ as hit -> hit
            | None ->
                if word_boundary_before s i then
                  match try_at i 0 with
                  | Some _ as hit -> hit
                  | None -> scan (i + 1)
                else scan (i + 1)
        in
        scan from
      in
      (* assignment-line regex: prefixed secret keyword, separator,
         masked through end of line *)
      let find_assignment_line s from =
        let n = String.length s in
        let cores =
          [
            "api_key"; "api-key"; "apikey";
            "secret_access_key"; "secret-access-key"; "secretaccesskey";
            "secret_access-key"; "secret-access_key";
            "_authtoken"; "authtoken"; "token"; "_auth"; "secret";
            "pgpassword"; "password";
          ]
        in
        let rec scan i =
          if i >= n then None
          else if not (word_boundary_before s i) then scan (i + 1)
          else begin
            (* optional ([a-z0-9]+[_-])* prefix segments, greedy with
               backtracking: try the longest prefix first *)
            let segment_ends =
              let rec collect pos acc =
                let j = ref pos in
                while
                  !j < n
                  && (is_ascii_alnum s.[!j])
                do
                  incr j
                done;
                if
                  !j > pos && !j < n && (s.[!j] = '_' || s.[!j] = '-')
                then collect (!j + 1) ((!j + 1) :: acc)
                else acc
              in
              i :: collect i []
            in
            let matched =
              List.find_map
                (fun core_start ->
                  List.find_map
                    (fun core ->
                      match match_ci_literal s core_start core with
                      | Some stop when word_boundary_before s stop ->
                          Some stop
                      | _ -> None)
                    cores)
                segment_ends
            in
            match matched with
            | None -> scan (i + 1)
            | Some core_stop ->
                let j = ref core_stop in
                if !j < n && (s.[!j] = '"' || s.[!j] = '\'') then incr j;
                while !j < n && (s.[!j] = ' ' || s.[!j] = '\t') do
                  incr j
                done;
                if !j >= n || (s.[!j] <> ':' && s.[!j] <> '=') then
                  scan (i + 1)
                else begin
                  incr j;
                  let rec skip_spaces () =
                    match is_regex_space_at s !j with
                    | Some len ->
                        j := !j + len;
                        skip_spaces ()
                    | None -> ()
                  in
                  skip_spaces ();
                  let stop = ref !j in
                  while
                    !stop < n && s.[!stop] <> '\r' && s.[!stop] <> '\n'
                  do
                    incr stop
                  done;
                  Some
                    ( i,
                      !stop,
                      String.sub s i (!j - i) ^ redact_placeholder )
                end
          end
        in
        scan from
      in
      (* one alternation pass: leftmost match wins, alternatives in
         declaration order at the same start *)
      let find_command_secret s from =
        let candidates =
          [
            find_url_userinfo s from;
            find_prefixed_token s from;
            find_assignment_line s from;
          ]
        in
        List.fold_left
          (fun best candidate ->
            match (best, candidate) with
            | None, c -> c
            | Some (bs, _, _), Some (cs, _, _) when cs < bs -> candidate
            | b, _ -> b)
          None candidates
      in
      replace_all_with redacted find_command_secret
    end
  end

(* ================= error.rs full taxonomy =========================
   CodexErrorDetails (54 variants) + CodexErr wrapper (subreason,
   server retry deadline, agent context), Display wording verbatim,
   CodexErrKind snake_case analytics names (incl. the published
   landlock rename), retry policy table, to_codex_protocol_error,
   http_status_code_value, get_error_message_ui. HttpError and
   io/json/join sources are carried as their Display text plus the
   status the classification needs; that is the only payload the
   taxonomy itself ever inspects. *)

type stream_output = { so_text : string; so_truncated_after_lines : int64 option }

let stream_output_new text = { so_text = text; so_truncated_after_lines = None }

type exec_tool_call_output = {
  etco_exit_code : int;
  etco_stdout : stream_output;
  etco_stderr : stream_output;
  etco_aggregated_output : stream_output;
  etco_duration_ms : int64;
  etco_timed_out : bool;
}

let exec_tool_call_output_default =
  {
    etco_exit_code = 0;
    etco_stdout = stream_output_new "";
    etco_stderr = stream_output_new "";
    etco_aggregated_output = stream_output_new "";
    etco_duration_ms = 0L;
    etco_timed_out = false;
  }

type network_policy_decision_payload = {
  npdp_decision : string;
  npdp_raw : J.t;
}

type sandbox_err =
  | Sandbox_denied of {
      output : exec_tool_call_output;
      network_policy_decision : network_policy_decision_payload option;
    }
  | Sandbox_seccomp_install of string
  | Sandbox_seccomp_backend of string
  | Sandbox_timeout of { output : exec_tool_call_output }
  | Sandbox_signal of int

let sandbox_err_to_string = function
  | Sandbox_denied { output; _ } ->
      Printf.sprintf "sandbox denied exec error, exit code: %d, stdout: %s, stderr: %s"
        output.etco_exit_code output.etco_stdout.so_text
        output.etco_stderr.so_text
  | Sandbox_seccomp_install _ -> "seccomp setup error"
  | Sandbox_seccomp_backend _ -> "seccomp backend error"
  | Sandbox_timeout _ -> "command timed out"
  | Sandbox_signal _ -> "command was killed by a signal"

type audio_input_error_kind =
  | Audio_recording
  | Audio_recording_too_long
  | Audio_combined_too_large
  | Audio_unknown_size_limit

type spend_limit_scope = Spend_api_key | Spend_project | Spend_organization

type codex_error_subreason =
  | Subreason_model_not_in_accessible_catalog
  | Subreason_unsupported_value
  | Subreason_route_rate_limit_exceeded
  | Subreason_request_authorization_denied

let codex_error_subreason_to_string = function
  | Subreason_model_not_in_accessible_catalog -> "model_not_in_accessible_catalog"
  | Subreason_unsupported_value -> "unsupported_value"
  | Subreason_route_rate_limit_exceeded -> "route_rate_limit_exceeded"
  | Subreason_request_authorization_denied -> "request_authorization_denied"

(* agent_error.rs: first annotation wins *)
type agent_error_context =
  | Agent_execution_capacity
  | Agent_residency_capacity
  | Agent_registry_capacity
  | Agent_duplicate_path
  | Agent_nickname_unavailable
  | Agent_manager_unavailable
  | Agent_runtime_shutdown
  | Agent_fork_history
  | Agent_child_startup
  | Agent_input_admission

let agent_error_context_to_string = function
  | Agent_execution_capacity -> "execution_capacity"
  | Agent_residency_capacity -> "residency_capacity"
  | Agent_registry_capacity -> "registry_capacity"
  | Agent_duplicate_path -> "duplicate_path"
  | Agent_nickname_unavailable -> "nickname_unavailable"
  | Agent_manager_unavailable -> "manager_unavailable"
  | Agent_runtime_shutdown -> "runtime_shutdown"
  | Agent_fork_history -> "fork_history"
  | Agent_child_startup -> "child_startup"
  | Agent_input_admission -> "input_admission"

type response_incomplete_error = {
  rie_partial_output : J.t list;
  rie_reason : string;
  rie_response_id : string option;
  rie_token_usage : Proto.token_usage option;
}

type cyber_fallback_policy = Cyber_daybreak_blue_v1

let cyber_fallback_policy_to_string = function
  | Cyber_daybreak_blue_v1 -> "daybreak_blue_v1"

type cyber_policy_context = {
  cpc_fallback : cyber_fallback_policy option;
  cpc_response_id : string option;
  cpc_resolved_program : Proto.cyber_access_program option;
  cpc_token_usage : Proto.token_usage option;
}

let cyber_policy_context_default =
  {
    cpc_fallback = None;
    cpc_response_id = None;
    cpc_resolved_program = None;
    cpc_token_usage = None;
  }

(* auth.rs PlanType: untagged Known(KnownPlan) | Unknown(String);
   from_raw_value lowercases ASCII and maps hc/education aliases. *)
type auth_plan_type =
  | Auth_plan_known of Proto.plan_type
  | Auth_plan_unknown of string

let auth_plan_type_from_raw_value raw =
  match String.lowercase_ascii raw with
  | "hc" -> Auth_plan_known Proto.Plan_enterprise
  | "education" -> Auth_plan_known Proto.Plan_edu
  | lowered -> (
      match Proto.plan_type_of_string lowered with
      | Proto.Plan_unknown -> Auth_plan_unknown raw
      | known -> Auth_plan_known known)

let auth_plan_type_of_json j =
  (* untagged order: Known first (aliases included), then String *)
  match j with
  | J.String raw -> (
      match raw with
      | "hc" -> Ok (Auth_plan_known Proto.Plan_enterprise)
      | "education" -> Ok (Auth_plan_known Proto.Plan_edu)
      | _ -> (
          match Proto.plan_type_of_string raw with
          | Proto.Plan_unknown -> Ok (Auth_plan_unknown raw)
          | known -> Ok (Auth_plan_known known)))
  | _ -> Error "data did not match any variant of untagged enum"

let auth_plan_type_to_json = function
  | Auth_plan_known known -> J.String (Proto.plan_type_to_string known)
  | Auth_plan_unknown raw -> J.String raw

type refresh_token_failed_reason =
  | Refresh_expired
  | Refresh_exhausted
  | Refresh_revoked
  | Refresh_other

type refresh_token_failed_error = {
  rtfe_reason : refresh_token_failed_reason;
  rtfe_message : string;
}

type unexpected_response_error = {
  ure_status : int;
  ure_body : string;
  ure_user_message : string option;
  ure_url : string option;
  ure_cf_ray : string option;
  ure_request_id : string option;
  ure_identity_authorization_error : string option;
  ure_identity_error_code : string option;
}

let http_status_to_string code =
  let reason =
    match code with
    | 100 -> "Continue" | 101 -> "Switching Protocols"
    | 200 -> "OK" | 201 -> "Created" | 202 -> "Accepted"
    | 203 -> "Non-Authoritative Information" | 204 -> "No Content"
    | 205 -> "Reset Content" | 206 -> "Partial Content"
    | 301 -> "Moved Permanently" | 302 -> "Found" | 303 -> "See Other"
    | 304 -> "Not Modified" | 307 -> "Temporary Redirect"
    | 308 -> "Permanent Redirect"
    | 400 -> "Bad Request" | 401 -> "Unauthorized" | 402 -> "Payment Required"
    | 403 -> "Forbidden" | 404 -> "Not Found" | 405 -> "Method Not Allowed"
    | 406 -> "Not Acceptable" | 408 -> "Request Timeout" | 409 -> "Conflict"
    | 410 -> "Gone" | 411 -> "Length Required" | 412 -> "Precondition Failed"
    | 413 -> "Payload Too Large" | 414 -> "URI Too Long"
    | 415 -> "Unsupported Media Type" | 416 -> "Range Not Satisfiable"
    | 417 -> "Expectation Failed" | 418 -> "I'm a teapot"
    | 422 -> "Unprocessable Entity" | 425 -> "Too Early"
    | 426 -> "Upgrade Required" | 428 -> "Precondition Required"
    | 429 -> "Too Many Requests"
    | 431 -> "Request Header Fields Too Large"
    | 451 -> "Unavailable For Legal Reasons"
    | 500 -> "Internal Server Error" | 501 -> "Not Implemented"
    | 502 -> "Bad Gateway" | 503 -> "Service Unavailable"
    | 504 -> "Gateway Timeout" | 505 -> "HTTP Version Not Supported"
    | _ -> "<unknown status code>"
  in
  Printf.sprintf "%d %s" code reason

let is_runtime_auth_denial ~status ~body ~identity_error_code =
  if status <> 401 && status <> 403 then false
  else
    let is_terminal = function
      | Some
          ( "runtime_assertion_invalid" | "runtime_instance_paused"
          | "runtime_instance_revoked" | "invalid_agent_instance_assertion" ) ->
          true
      | _ -> false
    in
    if is_terminal identity_error_code then true
    else
      match J.of_string_result body with
      | Error _ -> false
      | Ok json ->
          let code =
            match J.find "error" json with
            | Some error -> J.opt_string error "code"
            | None -> None
          in
          is_terminal code

let unexpected_response_body_max_bytes = 1000

let truncate_with_ellipsis text max_bytes =
  if String.length text <= max_bytes then text
  else begin
    let cut = ref max_bytes in
    while
      !cut > 0
      && !cut < String.length text
      && Char.code text.[!cut] land 0xC0 = 0x80
    do
      decr cut
    done;
    String.sub text 0 !cut ^ "..."
  end

let unexpected_response_extract_error_message e =
  match J.of_string_result e.ure_body with
  | Error _ -> None
  | Ok json -> (
      match J.find "error" json with
      | Some error -> (
          match J.opt_string error "message" with
          | Some message ->
              let trimmed = J.rust_trim message in
              if trimmed = "" then None else Some trimmed
          | None -> None)
      | None -> None)

let unexpected_response_display_body e =
  match unexpected_response_extract_error_message e with
  | Some message -> message
  | None ->
      let trimmed = J.rust_trim e.ure_body in
      if trimmed = "" then "Unknown error"
      else truncate_with_ellipsis trimmed unexpected_response_body_max_bytes

let unexpected_response_error_to_string e =
  let message =
    match e.ure_user_message with
    | Some user_message -> user_message
    | None ->
        Printf.sprintf "unexpected status %s: %s"
          (http_status_to_string e.ure_status)
          (unexpected_response_display_body e)
  in
  let append label = function
    | None -> ""
    | Some value -> Printf.sprintf ", %s: %s" label value
  in
  message
  ^ append "url" e.ure_url
  ^ append "cf-ray" e.ure_cf_ray
  ^ append "request id" e.ure_request_id
  ^ append "auth error" e.ure_identity_authorization_error
  ^ append "auth error code" e.ure_identity_error_code

type provider_rejection =
  | Rejection_http of unexpected_response_error
  | Rejection_stream of string

let provider_rejection_to_string = function
  | Rejection_http e -> unexpected_response_error_to_string e
  | Rejection_stream message -> message

type http_error_source = {
  hes_display : string;
  hes_status : int option;
}

type connection_failed_error = { cfe_source : http_error_source }

type response_stream_failed = {
  rsf_source : http_error_source;
  rsf_request_id : string option;
}

type retry_limit_reached_error = {
  rlre_status : int;
  rlre_request_id : string option;
}

type usage_limit_reached_error = {
  ulre_plan_type : auth_plan_type option;
  ulre_resets_at : int64 option; (* epoch seconds, UTC *)
  ulre_limit_window_minutes : int option;
  ulre_rate_limits : Proto.rate_limit_snapshot option;
  ulre_promo_message : string option;
  ulre_rate_limit_reached_type : Proto.rate_limit_reached_type option;
}

(* format_retry_timestamp: local time; today = "%-I:%M %p", else
   "%b %-d<suffix>, %Y %-I:%M %p". [now] is injectable for the
   upstream test override. *)
let day_suffix day =
  if day >= 11 && day <= 13 then "th"
  else
    match day mod 10 with 1 -> "st" | 2 -> "nd" | 3 -> "rd" | _ -> "th"

let format_retry_timestamp ~now resets_at =
  let local_reset = Unix.localtime (Int64.to_float resets_at) in
  let local_now = Unix.localtime now in
  let hour12 =
    let h = local_reset.Unix.tm_hour mod 12 in
    if h = 0 then 12 else h
  in
  let am_pm = if local_reset.Unix.tm_hour < 12 then "AM" else "PM" in
  if
    local_reset.Unix.tm_year = local_now.Unix.tm_year
    && local_reset.Unix.tm_yday = local_now.Unix.tm_yday
  then Printf.sprintf "%d:%02d %s" hour12 local_reset.Unix.tm_min am_pm
  else
    let month =
      [|
        "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep"; "Oct";
        "Nov"; "Dec";
      |].(local_reset.Unix.tm_mon)
    in
    Printf.sprintf "%s %d%s, %d %d:%02d %s" month local_reset.Unix.tm_mday
      (day_suffix local_reset.Unix.tm_mday)
      (local_reset.Unix.tm_year + 1900)
      hour12 local_reset.Unix.tm_min am_pm

let retry_suffix ~now = function
  | Some resets_at ->
      Printf.sprintf " Try again at %s." (format_retry_timestamp ~now resets_at)
  | None -> " Try again later."

let retry_suffix_after_or ~now = function
  | Some resets_at ->
      Printf.sprintf " or try again at %s."
        (format_retry_timestamp ~now resets_at)
  | None -> " or try again later."

let usage_limit_reached_error_to_string ~now e =
  let limit_name =
    match e.ulre_rate_limits with
    | Some snapshot -> (
        match snapshot.Proto.limit_name with
        | Some name ->
            let trimmed = J.rust_trim name in
            if
              trimmed <> ""
              && String.lowercase_ascii trimmed <> "codex"
              && String.lowercase_ascii trimmed <> "gpt-reserve"
            then Some trimmed
            else None
        | None -> None)
    | None -> None
  in
  match limit_name with
  | Some limit_name ->
      Printf.sprintf
        "You\226\128\153ve hit your usage limit for %s. Switch to another model now,%s"
        limit_name
        (retry_suffix_after_or ~now e.ulre_resets_at)
  | None -> (
      let workspace_message =
        match e.ulre_rate_limit_reached_type with
        | Some Proto.Workspace_owner_credits_depleted ->
            Some "Your workspace is out of credits. Add credits to continue."
        | Some Proto.Workspace_member_credits_depleted ->
            Some
              "Your workspace is out of credits. Ask your workspace owner to refill in order to continue."
        | Some Proto.Workspace_owner_usage_limit_reached ->
            Some
              "You hit your spend cap set in your workspace. Increase your spend cap to continue."
        | Some Proto.Workspace_member_usage_limit_reached ->
            Some
              "You hit your spend cap set by the owner of your workspace. Ask an owner to increase your spend cap to continue."
        | Some Proto.Rate_limit_reached | None -> None
      in
      match workspace_message with
      | Some message -> message
      | None -> (
          match e.ulre_promo_message with
          | Some promo ->
              Printf.sprintf "You\226\128\153ve hit your usage limit. %s,%s"
                promo
                (retry_suffix_after_or ~now e.ulre_resets_at)
          | None -> (
              let known =
                match e.ulre_plan_type with
                | Some (Auth_plan_known plan) -> Some plan
                | _ -> None
              in
              match known with
              | Some Proto.Plan_plus ->
                  Printf.sprintf
                    "You\226\128\153ve hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit https://chatgpt.com/settings/usage to purchase more credits%s"
                    (retry_suffix_after_or ~now e.ulre_resets_at)
              | Some
                  ( Proto.Plan_team | Proto.Plan_self_serve_business_prolite
                  | Proto.Plan_self_serve_business_usage_based
                  | Proto.Plan_business | Proto.Plan_ent26
                  | Proto.Plan_hc_consumption | Proto.Plan_law
                  | Proto.Plan_finserv | Proto.Plan_enterprise_cbp_automation
                  | Proto.Plan_enterprise_cbp_usage_based | Proto.Plan_sci
                  | Proto.Plan_sci_plus ) ->
                  Printf.sprintf
                    "You\226\128\153ve hit your usage limit. To get more access now, send a request to your admin%s"
                    (retry_suffix_after_or ~now e.ulre_resets_at)
              | Some (Proto.Plan_free | Proto.Plan_go) ->
                  Printf.sprintf
                    "You\226\128\153ve hit your usage limit. Upgrade to Plus to continue using Codex (https://chatgpt.com/explore/plus),%s"
                    (retry_suffix_after_or ~now e.ulre_resets_at)
              | Some (Proto.Plan_pro | Proto.Plan_prolite | Proto.Plan_promax) ->
                  Printf.sprintf
                    "You\226\128\153ve hit your usage limit. Visit https://chatgpt.com/settings/usage to purchase more credits%s"
                    (retry_suffix_after_or ~now e.ulre_resets_at)
              | Some
                  ( Proto.Plan_enterprise | Proto.Plan_edu | Proto.Plan_edu_plus
                  | Proto.Plan_edu_pro )
              | Some Proto.Plan_unknown | None ->
                  Printf.sprintf "You\226\128\153ve hit your usage limit.%s"
                    (retry_suffix ~now e.ulre_resets_at))))

type env_var_error = {
  eve_var : string;
  eve_instructions : string option;
}

let env_var_error_to_string e =
  Printf.sprintf "Missing environment variable: `%s`." e.eve_var
  ^
  match e.eve_instructions with
  | Some instructions -> " " ^ instructions
  | None -> ""

type codex_error_details =
  | Details_turn_aborted
  | Details_session_budget_exceeded
  | Details_stream of string
  | Details_websocket_message_too_large
  | Details_content_filter
  | Details_response_incomplete of response_incomplete_error
  | Details_rate_limit_exceeded of string
  | Details_context_window_exceeded
  | Details_thread_not_found of string (* ThreadId *)
  | Details_agent_limit_reached of { max_threads : int }
  | Details_session_configured_not_first_event
  | Details_timeout
  | Details_request_timeout
  | Details_spawn
  | Details_interrupted
  | Details_workspace_access_denied of unexpected_response_error
  | Details_access_program_not_enabled of provider_rejection
  | Details_strong_session_required of provider_rejection
  | Details_unexpected_status of unexpected_response_error
  | Details_invalid_request of string
  | Details_invalid_audio_input of {
      message : string;
      kind : audio_input_error_kind;
    }
  | Details_model_not_found of { message : string; status : int option }
  | Details_invalid_prompt of { message : string }
  | Details_inference_hook_denied of { message : string }
  | Details_content_policy_violation of {
      message : string;
      status : int option;
    }
  | Details_tool_collision of string
  | Details_invalid_image_request
  | Details_usage_limit_reached of usage_limit_reached_error
  | Details_server_overloaded
  | Details_policy_capacity_unavailable
  | Details_flex_unavailable
  | Details_cyber_policy of {
      message : string;
      context : cyber_policy_context;
    }
  | Details_bio_policy of { message : string }
  | Details_misalignment_policy_violation of {
      message : string;
      misalignment : P.misalignment_error_details option;
    }
  | Details_response_stream_failed of response_stream_failed
  | Details_connection_failed of connection_failed_error
  | Details_quota_exceeded
  | Details_api_spend_limit_exceeded of spend_limit_scope
  | Details_gateway_spend_limit_exceeded of {
      message : string;
      rate_limits : Proto.rate_limit_snapshot option;
    }
  | Details_usage_not_included
  | Details_internal_server_error
  | Details_retry_limit of retry_limit_reached_error
  | Details_internal_agent_died
  | Details_sandbox of sandbox_err
  | Details_linux_sandbox_executable_not_provided
  | Details_unsupported_operation of string
  | Details_refresh_token_failed of refresh_token_failed_error
  | Details_gateway_login_required of string
  | Details_fatal of string
  | Details_usage_accounting_failed of string
  | Details_io of string
  | Details_json of string
  | Details_tokio_join of string
  | Details_env_var of env_var_error

let codex_error_details_to_string ~now = function
  | Details_turn_aborted ->
      "turn aborted. Something went wrong? Hit `/feedback` to report the issue."
  | Details_session_budget_exceeded -> "budget reached"
  | Details_stream message ->
      "stream disconnected before completion: " ^ message
  | Details_websocket_message_too_large ->
      "websocket request exceeds the peer's message size limit"
  | Details_content_filter ->
      "stream disconnected before completion: Incomplete response returned, reason: content_filter"
  | Details_response_incomplete e ->
      "Incomplete response returned, reason: " ^ e.rie_reason
  | Details_rate_limit_exceeded message -> "rate limit exceeded: " ^ message
  | Details_context_window_exceeded ->
      "Codex ran out of room in the model's context window. Start a new thread or clear earlier history before retrying."
  | Details_thread_not_found thread_id -> "no thread with id: " ^ thread_id
  | Details_agent_limit_reached _ -> "agent thread limit reached"
  | Details_session_configured_not_first_event ->
      "session configured event was not the first event in the stream"
  | Details_timeout -> "timeout waiting for child process to exit"
  | Details_request_timeout -> "request timed out"
  | Details_spawn -> "spawn failed: child stdout/stderr not captured"
  | Details_interrupted ->
      "interrupted (Ctrl-C). Something went wrong? Hit `/feedback` to report the issue."
  | Details_workspace_access_denied e -> unexpected_response_error_to_string e
  | Details_access_program_not_enabled r -> provider_rejection_to_string r
  | Details_strong_session_required r -> provider_rejection_to_string r
  | Details_unexpected_status e -> unexpected_response_error_to_string e
  | Details_invalid_request message -> message
  | Details_invalid_audio_input { message; _ } -> message
  | Details_model_not_found { message; _ } -> message
  | Details_invalid_prompt { message } -> message
  | Details_inference_hook_denied { message } -> message
  | Details_content_policy_violation { message; _ } -> message
  | Details_tool_collision name -> "duplicate tool: " ^ name
  | Details_invalid_image_request -> "Image poisoning"
  | Details_usage_limit_reached e -> usage_limit_reached_error_to_string ~now e
  | Details_server_overloaded ->
      "Selected model is at capacity. Please try a different model."
  | Details_policy_capacity_unavailable ->
      "Policy-restricted capacity is unavailable. Please try again later."
  | Details_flex_unavailable -> "Flex capacity unavailable."
  | Details_cyber_policy { message; _ } -> message
  | Details_bio_policy { message } -> message
  | Details_misalignment_policy_violation { message; _ } -> message
  | Details_response_stream_failed e ->
      Printf.sprintf "Error while reading the server response: %s%s"
        e.rsf_source.hes_display
        (match e.rsf_request_id with
         | Some id -> ", request id: " ^ id
         | None -> "")
  | Details_connection_failed e ->
      "Connection failed: " ^ e.cfe_source.hes_display
  | Details_quota_exceeded ->
      "Quota exceeded. Check your plan and billing details."
  | Details_api_spend_limit_exceeded scope ->
      Printf.sprintf "Your API %s has reached its spend limit."
        (match scope with
         | Spend_api_key -> "key"
         | Spend_project -> "project"
         | Spend_organization -> "organization")
  | Details_gateway_spend_limit_exceeded { message; _ } -> message
  | Details_usage_not_included ->
      "To use Codex with your ChatGPT plan, upgrade to Plus: https://chatgpt.com/explore/plus."
  | Details_internal_server_error ->
      "We\226\128\153re currently experiencing high demand, which may cause temporary errors."
  | Details_retry_limit e ->
      Printf.sprintf "exceeded retry limit, last status: %s%s"
        (http_status_to_string e.rlre_status)
        (match e.rlre_request_id with
         | Some id -> ", request id: " ^ id
         | None -> "")
  | Details_internal_agent_died -> "internal error; agent loop died unexpectedly"
  | Details_sandbox e -> "sandbox error: " ^ sandbox_err_to_string e
  | Details_linux_sandbox_executable_not_provided ->
      "codex-linux-sandbox was required but not provided"
  | Details_unsupported_operation message -> "unsupported operation: " ^ message
  | Details_refresh_token_failed e -> e.rtfe_message
  | Details_gateway_login_required message -> message
  | Details_fatal message -> "Fatal error: " ^ message
  | Details_usage_accounting_failed message -> message
  | Details_io message -> message
  | Details_json message -> message
  | Details_tokio_join message -> message
  | Details_env_var e -> env_var_error_to_string e

(* CodexErrKind: payload-free analytics category, snake_case; the
   LinuxSandbox rename keeps the published landlock name. *)
let codex_error_kind_to_string = function
  | Details_turn_aborted -> "turn_aborted"
  | Details_session_budget_exceeded -> "session_budget_exceeded"
  | Details_stream _ -> "stream"
  | Details_websocket_message_too_large -> "websocket_message_too_large"
  | Details_content_filter -> "content_filter"
  | Details_response_incomplete _ -> "response_incomplete"
  | Details_rate_limit_exceeded _ -> "rate_limit_exceeded"
  | Details_context_window_exceeded -> "context_window_exceeded"
  | Details_thread_not_found _ -> "thread_not_found"
  | Details_agent_limit_reached _ -> "agent_limit_reached"
  | Details_session_configured_not_first_event ->
      "session_configured_not_first_event"
  | Details_timeout -> "timeout"
  | Details_request_timeout -> "request_timeout"
  | Details_spawn -> "spawn"
  | Details_interrupted -> "interrupted"
  | Details_workspace_access_denied _ -> "workspace_access_denied"
  | Details_access_program_not_enabled _ -> "access_program_not_enabled"
  | Details_strong_session_required _ -> "strong_session_required"
  | Details_unexpected_status _ -> "unexpected_status"
  | Details_invalid_request _ -> "invalid_request"
  | Details_invalid_audio_input _ -> "invalid_audio_input"
  | Details_model_not_found _ -> "model_not_found"
  | Details_invalid_prompt _ -> "invalid_prompt"
  | Details_inference_hook_denied _ -> "inference_hook_denied"
  | Details_content_policy_violation _ -> "content_policy_violation"
  | Details_tool_collision _ -> "tool_collision"
  | Details_invalid_image_request -> "invalid_image_request"
  | Details_usage_limit_reached _ -> "usage_limit_reached"
  | Details_server_overloaded -> "server_overloaded"
  | Details_policy_capacity_unavailable -> "policy_capacity_unavailable"
  | Details_flex_unavailable -> "flex_unavailable"
  | Details_cyber_policy _ -> "cyber_policy"
  | Details_bio_policy _ -> "bio_policy"
  | Details_misalignment_policy_violation _ -> "misalignment_policy_violation"
  | Details_response_stream_failed _ -> "response_stream_failed"
  | Details_connection_failed _ -> "connection_failed"
  | Details_quota_exceeded -> "quota_exceeded"
  | Details_api_spend_limit_exceeded _ -> "api_spend_limit_exceeded"
  | Details_gateway_spend_limit_exceeded _ -> "gateway_spend_limit_exceeded"
  | Details_usage_not_included -> "usage_not_included"
  | Details_internal_server_error -> "internal_server_error"
  | Details_retry_limit _ -> "retry_limit"
  | Details_internal_agent_died -> "internal_agent_died"
  | Details_sandbox _ -> "sandbox"
  | Details_linux_sandbox_executable_not_provided ->
      "landlock_sandbox_executable_not_provided"
  | Details_unsupported_operation _ -> "unsupported_operation"
  | Details_refresh_token_failed _ -> "refresh_token_failed"
  | Details_gateway_login_required _ -> "gateway_login_required"
  | Details_fatal _ -> "fatal"
  | Details_usage_accounting_failed _ -> "usage_accounting_failed"
  | Details_io _ -> "io"
  | Details_json _ -> "json"
  | Details_tokio_join _ -> "tokio_join"
  | Details_env_var _ -> "env_var"

(* http-client RetryAfter: a deadline, not a duration; expired
   advice stays present as zero. Stored as epoch float seconds. *)
type retry_after = { ra_deadline : float }

let retry_after_from_delay ~now delay_secs =
  if delay_secs < 0.0 then None else Some { ra_deadline = now +. delay_secs }

let retry_after_remaining_delay ~now ra = max 0.0 (ra.ra_deadline -. now)

(* Retry-After header: nonnegative delay seconds, or an HTTP date
   (IMF-fixdate / RFC 850 / asctime via httpdate). Wall time is
   sampled before the monotonic receipt instant upstream; here both
   are the injected [now]. *)
let retry_after_from_header ~now value =
  let value = J.rust_trim value in
  let all_digits =
    value <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') value
  in
  if all_digits then
    match Int64.of_string_opt value with
    | Some secs -> retry_after_from_delay ~now (Int64.to_float secs)
    | None -> None
  else
    let months =
      [
        ("Jan", 0); ("Feb", 1); ("Mar", 2); ("Apr", 3); ("May", 4);
        ("Jun", 5); ("Jul", 6); ("Aug", 7); ("Sep", 8); ("Oct", 9);
        ("Nov", 10); ("Dec", 11);
      ]
    in
    let parse_imf () =
      (* Wed, 21 Oct 2015 07:28:00 GMT *)
      try
        Scanf.sscanf value "%s %d %s %d %d:%d:%d GMT"
          (fun _weekday day month year hour minute second ->
            match List.assoc_opt month months with
            | None -> None
            | Some mon ->
                let tm =
                  {
                    Unix.tm_sec = second;
                    tm_min = minute;
                    tm_hour = hour;
                    tm_mday = day;
                    tm_mon = mon;
                    tm_year = year - 1900;
                    tm_wday = 0;
                    tm_yday = 0;
                    tm_isdst = false;
                  }
                in
                let epoch, _ = Unix.mktime { tm with Unix.tm_isdst = false } in
                (* mktime is local; correct by the local UTC offset *)
                let local = Unix.localtime epoch in
                let as_utc = Unix.gmtime epoch in
                let offset =
                  (local.Unix.tm_hour - as_utc.Unix.tm_hour) * 3600
                  + ((local.Unix.tm_min - as_utc.Unix.tm_min) * 60)
                in
                Some (epoch -. float_of_int offset))
      with _ -> None
    in
    match parse_imf () with
    | Some epoch -> retry_after_from_delay ~now (max 0.0 (epoch -. now))
    | None -> None

(* async-utils backoff: 200ms doubling from attempt 1 (attempts 0
   and 1 both initial), jitter uniform in [0.9, 1.1). The jitter
   draw is injected so the table stays deterministic to transcribe;
   production passes a uniform random. *)
let backoff_base_ms attempt =
  let exp = if attempt <= 1 then 0 else attempt - 1 in
  200.0 *. (2.0 ** float_of_int exp)

let backoff_ms ~jitter attempt =
  int_of_float (backoff_base_ms attempt *. jitter)

type retry_policy =
  | Retry_never
  | Retry_server_directed
  | Retry_backoff
  | Retry_fall_back_to_http

let codex_error_retry_policy = function
  | Details_unexpected_status e
    when is_runtime_auth_denial ~status:e.ure_status ~body:e.ure_body
           ~identity_error_code:e.ure_identity_error_code ->
      Retry_never
  | Details_turn_aborted | Details_session_budget_exceeded
  | Details_interrupted | Details_env_var _ | Details_fatal _
  | Details_usage_accounting_failed _ | Details_usage_not_included
  | Details_quota_exceeded | Details_api_spend_limit_exceeded _
  | Details_gateway_spend_limit_exceeded _ | Details_invalid_image_request
  | Details_invalid_request _ | Details_invalid_audio_input _
  | Details_response_incomplete _ | Details_model_not_found _
  | Details_invalid_prompt _ | Details_inference_hook_denied _
  | Details_content_policy_violation _ | Details_tool_collision _
  | Details_refresh_token_failed _ | Details_gateway_login_required _
  | Details_unsupported_operation _ | Details_sandbox _
  | Details_linux_sandbox_executable_not_provided
  | Details_context_window_exceeded | Details_thread_not_found _
  | Details_agent_limit_reached _ | Details_spawn
  | Details_session_configured_not_first_event
  | Details_usage_limit_reached _ | Details_flex_unavailable
  | Details_cyber_policy _ | Details_bio_policy _
  | Details_workspace_access_denied _
  | Details_access_program_not_enabled _
  | Details_strong_session_required _
  | Details_misalignment_policy_violation _ ->
      Retry_never
  | Details_server_overloaded | Details_policy_capacity_unavailable
  | Details_retry_limit _ ->
      Retry_server_directed
  | Details_websocket_message_too_large -> Retry_fall_back_to_http
  | Details_stream _ | Details_content_filter
  | Details_rate_limit_exceeded _ | Details_timeout
  | Details_request_timeout | Details_unexpected_status _
  | Details_response_stream_failed _ | Details_connection_failed _
  | Details_internal_server_error | Details_internal_agent_died
  | Details_io _ | Details_json _ | Details_tokio_join _ ->
      Retry_backoff

type codex_err = {
  ce_details : codex_error_details;
  ce_subreason : codex_error_subreason option;
  ce_retry_after : retry_after option;
  ce_agent_context : agent_error_context option;
}

let codex_err_new details =
  {
    ce_details = details;
    ce_subreason = None;
    ce_retry_after = None;
    ce_agent_context = None;
  }

let codex_err_with_subreason e subreason = { e with ce_subreason = subreason }
let codex_err_with_retry_after e retry_after =
  { e with ce_retry_after = Some retry_after }

let codex_err_with_agent_context e context =
  match e.ce_agent_context with
  | Some _ -> e (* first annotation wins *)
  | None -> { e with ce_agent_context = Some context }

let codex_err_of_cancel () = codex_err_new Details_turn_aborted
let codex_err_of_sandbox e = codex_err_new (Details_sandbox e)
let codex_err_of_io message = codex_err_new (Details_io message)
let codex_err_of_json message = codex_err_new (Details_json message)
let codex_err_of_join message = codex_err_new (Details_tokio_join message)

let codex_err_to_string ~now e = codex_error_details_to_string ~now e.ce_details

let codex_err_requires_http_fallback e =
  codex_error_retry_policy e.ce_details = Retry_fall_back_to_http

let codex_err_server_retry_delay_ms ~now e =
  Option.map
    (fun ra -> int_of_float (retry_after_remaining_delay ~now ra *. 1000.0))
    e.ce_retry_after

(* retry_delay: first retry is attempt one; ServerDirected with no
   server advice is terminal (None), Backoff falls back to jittered
   exponential, expired advice stays zero instead of falling back. *)
let codex_err_retry_delay_ms ~now ~jitter e retry_count =
  match codex_error_retry_policy e.ce_details with
  | Retry_never -> None
  | Retry_server_directed -> codex_err_server_retry_delay_ms ~now e
  | Retry_backoff | Retry_fall_back_to_http -> (
      match codex_err_server_retry_delay_ms ~now e with
      | Some delay -> Some delay
      | None -> Some (backoff_ms ~jitter retry_count))

let codex_err_http_status_code_value e =
  match e.ce_details with
  | Details_flex_unavailable -> Some 429
  | Details_model_not_found { status; _ } -> status
  | Details_content_policy_violation { status; _ } -> status
  | Details_retry_limit err -> Some err.rlre_status
  | Details_workspace_access_denied err -> Some err.ure_status
  | Details_access_program_not_enabled (Rejection_http err) ->
      Some err.ure_status
  | Details_strong_session_required (Rejection_http err) -> Some err.ure_status
  | Details_unexpected_status err -> Some err.ure_status
  | Details_connection_failed err -> err.cfe_source.hes_status
  | Details_response_stream_failed err -> err.rsf_source.hes_status
  | _ -> None

let codex_err_to_codex_protocol_error e =
  let status =
    Option.map Int64.of_int (codex_err_http_status_code_value e)
  in
  match e.ce_details with
  | Details_context_window_exceeded -> P.Err_context_window_exceeded
  | Details_session_budget_exceeded -> P.Err_session_budget_exceeded
  | Details_api_spend_limit_exceeded Spend_api_key ->
      P.Err_api_key_spend_limit_exceeded
  | Details_api_spend_limit_exceeded Spend_project ->
      P.Err_project_spend_limit_exceeded
  | Details_api_spend_limit_exceeded Spend_organization ->
      P.Err_organization_spend_limit_exceeded
  | Details_rate_limit_exceeded _ -> P.Err_rate_limit_exceeded
  | Details_gateway_spend_limit_exceeded _ ->
      P.Err_gateway_spend_limit_exceeded
  | Details_usage_limit_reached _ | Details_quota_exceeded
  | Details_usage_not_included ->
      P.Err_usage_limit_exceeded
  | Details_server_overloaded -> P.Err_server_overloaded
  | Details_policy_capacity_unavailable -> P.Err_policy_capacity_unavailable
  | Details_flex_unavailable -> P.Err_flex_unavailable
  | Details_inference_hook_denied _ -> P.Err_inference_hook_denied
  | Details_cyber_policy _ -> P.Err_cyber_policy
  | Details_bio_policy _ -> P.Err_bio_policy
  | Details_model_not_found _ -> P.Err_model_not_found
  | Details_invalid_prompt _ | Details_content_policy_violation _ ->
      P.Err_invalid_prompt
  | Details_misalignment_policy_violation _ ->
      P.Err_misalignment_policy_violation
  | Details_retry_limit _ ->
      P.Err_response_too_many_failed_attempts { http_status_code = status }
  | Details_connection_failed _ | Details_workspace_access_denied _
  | Details_access_program_not_enabled _
  | Details_strong_session_required (Rejection_http _)
  | Details_unexpected_status _ ->
      P.Err_http_connection_failed { http_status_code = status }
  | Details_response_stream_failed _ ->
      P.Err_response_stream_connection_failed { http_status_code = status }
  | Details_refresh_token_failed _ -> P.Err_unauthorized
  | Details_session_configured_not_first_event
  | Details_internal_server_error | Details_internal_agent_died ->
      P.Err_internal_server_error
  | Details_invalid_audio_input _ | Details_unsupported_operation _
  | Details_thread_not_found _ | Details_agent_limit_reached _ ->
      P.Err_bad_request
  | Details_sandbox _ -> P.Err_sandbox_error
  | _ -> P.Err_other

type error_event = {
  ee_message : string;
  ee_codex_error_info : P.codex_error_info option;
  ee_misalignment : P.misalignment_error_details option;
}

let codex_err_to_error_event ~now e message_prefix =
  let error_message = codex_err_to_string ~now e in
  {
    ee_message =
      (match message_prefix with
       | Some prefix -> prefix ^ ": " ^ error_message
       | None -> error_message);
    ee_codex_error_info = Some (codex_err_to_codex_protocol_error e);
    ee_misalignment =
      (match e.ce_details with
       | Details_misalignment_policy_violation { misalignment; _ } ->
           misalignment
       | _ -> None);
  }

(* utils/string truncate_middle_chars: marker outside the budget *)
let truncate_middle_chars s max_bytes =
  if String.length s <= max_bytes then s
  else begin
    let left_budget = max_bytes / 2 in
    let right_budget = max_bytes - left_budget in
    let len = String.length s in
    let tail_start_target = len - right_budget in
    let prefix_end = ref 0 in
    let suffix_start = ref len in
    let removed_chars = ref 0 in
    let suffix_started = ref false in
    let rec go idx =
      if idx < len then
        match utf8_decode_at s idx with
        | None -> ()
        | Some (_, char_len) ->
            let char_end = idx + char_len in
            if char_end <= left_budget then prefix_end := char_end
            else if idx >= tail_start_target then begin
              if not !suffix_started then begin
                suffix_start := idx;
                suffix_started := true
              end
            end
            else incr removed_chars;
            go char_end
    in
    go 0;
    if !suffix_start < !prefix_end then suffix_start := !prefix_end;
    String.sub s 0 !prefix_end
    ^ Printf.sprintf "\226\128\166%d chars truncated\226\128\166"
        !removed_chars
    ^ String.sub s !suffix_start (len - !suffix_start)
  end

let error_message_ui_max_bytes = 2 * 1024

let get_error_message_ui ~now e =
  let message =
    match e.ce_details with
    | Details_sandbox (Sandbox_denied { output; _ }) ->
        let aggregated = output.etco_aggregated_output.so_text in
        if J.rust_trim aggregated <> "" then aggregated
        else begin
          let stderr = output.etco_stderr.so_text in
          let stdout = output.etco_stdout.so_text in
          match (J.rust_trim stderr = "", J.rust_trim stdout = "") with
          | false, false -> J.rust_trim stderr ^ "\n" ^ J.rust_trim stdout
          | false, true -> stderr
          | true, false -> stdout
          | true, true ->
              Printf.sprintf "command failed inside sandbox with exit code %d"
                output.etco_exit_code
        end
    | Details_sandbox (Sandbox_timeout { output }) ->
        Printf.sprintf "error: command timed out after %Ld ms"
          output.etco_duration_ms
    | _ -> codex_err_to_string ~now e
  in
  truncate_middle_chars message error_message_ui_max_bytes

(* ================= PathUri edges ==================================
   config_path.rs + native_path_bytes.rs (utils/path-uri), and the
   url-crate host rewriting Codex_path_uri noted as not reproduced:
   WHATWG host parsing for file:// authorities - percent-decode,
   forbidden codepoints, IPv4 in decimal/octal/hex with overflow
   rules, IPv6 canonical compression, and domain-to-ASCII with
   punycode labels. IDNA mapping beyond case folding + punycode
   (UTS46 deviation/validity tables) remains the registered tail. *)

open Path_uri

let contains_glob_metacharacter path =
  String.exists
    (fun c -> c = '*' || c = '?' || c = '[' || c = ']' || c = '{' || c = '}')
    path

let validate_config_path_text input convention =
  let native_input =
    match normalize_windows_device_path input with
    | Some alias -> alias
    | None -> input
  in
  let has_windows_component_colon =
    convention = Windows
    && List.exists
         (fun (index, segment) ->
           let segment =
             if
               index = 0 && String.length segment >= 2
               && is_ascii_alpha segment.[0] && segment.[1] = ':'
             then String.sub segment 2 (String.length segment - 2)
             else segment
           in
           String.contains segment ':')
         (List.mapi (fun i s -> (i, s)) (path_segments convention native_input))
  in
  let mixed_home_separators =
    convention = Windows
    &&
    match home_relative_suffix convention input with
    | None -> false
    | Some suffix ->
        let trim_left c s =
          let rec go i =
            if i < String.length s && s.[i] = c then go (i + 1) else i
          in
          let i = go 0 in
          String.sub s i (String.length s - i)
        in
        (String.length suffix > 0 && suffix.[0] = '/'
         && String.length (trim_left '/' suffix) > 0
         && (trim_left '/' suffix).[0] = '\\')
        || (String.length suffix > 0 && suffix.[0] = '\\'
            && String.length (trim_left '\\' suffix) > 0
            && (trim_left '\\' suffix).[0] = '/')
  in
  let bare_windows_drive =
    convention = Windows
    && String.length native_input = 2
    && is_ascii_alpha native_input.[0]
    && native_input.[1] = ':'
  in
  if
    String.contains input '\x00' || has_windows_component_colon
    || mixed_home_separators || bare_windows_drive
  then
    Error
      (Laps_unsupported_config_path { path = input; convention })
  else Ok ()

let validate_config_path uri convention =
  if infer_path_convention uri <> Some convention then
    Error
      (Laps_incompatible_convention
         { path = path_uri_to_string uri; convention })
  else
    let bytes = decoded_path_bytes uri in
    if
      lexical_depth uri = None || String.contains bytes '\x00'
      || not (utf8_valid bytes)
    then
      Error (Laps_path_uri (Invalid_file_uri_path (path_uri_to_string uri)))
    else
      match legacy_app_path_string_from_path_uri uri convention with
      | Error e -> Error e
      | Ok native ->
          validate_config_path_text
            (legacy_app_path_string_as_str native)
            convention

let validate_glob_directory uri convention =
  match validate_config_path uri convention with
  | Error e -> Error e
  | Ok () -> (
      match legacy_app_path_string_from_path_uri uri convention with
      | Error e -> Error e
      | Ok native ->
          let path = legacy_app_path_string_into_string native in
          if
            contains_glob_metacharacter path
            || (convention = Posix && String.contains path '\\')
          then
            Error (Laps_unsupported_config_path { path; convention })
          else Ok ())

let resolve_config_path_uri input convention base user_home_dir =
  match validate_config_path_text input convention with
  | Error e -> Error e
  | Ok () -> (
      let path = legacy_app_path_string_from_string input in
      let resolved =
        if home_relative_suffix convention input <> None then
          match user_home_dir with
          | None -> Error (Laps_missing_home_directory { path = input })
          | Some home -> (
              match validate_config_path home convention with
              | Error e -> Error e
              | Ok () ->
                  if contains_glob_metacharacter input then
                    match validate_glob_directory home convention with
                    | Error e -> Error e
                    | Ok () ->
                        legacy_app_path_string_resolve_against path home
                          (Some home)
                  else
                    legacy_app_path_string_resolve_against path home
                      (Some home))
        else
          match legacy_app_path_string_to_path_uri path convention with
          | Ok absolute -> Ok absolute
          | Error error -> (
              match base with
              | None -> Error error
              | Some base -> (
                  match validate_config_path base convention with
                  | Error e -> Error e
                  | Ok () ->
                      if contains_glob_metacharacter input then
                        match validate_glob_directory base convention with
                        | Error e -> Error e
                        | Ok () ->
                            legacy_app_path_string_resolve_against path base
                              None
                      else
                        legacy_app_path_string_resolve_against path base None))
      in
      match resolved with
      | Error e -> Error e
      | Ok resolved -> (
          match validate_config_path resolved convention with
          | Error e -> Error e
          | Ok () -> (
              (* trailing separators normalized, root preserved *)
              match join resolved "." with
              | Ok uri -> Ok uri
              | Error e -> Error (Laps_path_uri e))))

let to_config_path_string uri convention =
  match legacy_app_path_string_from_path_uri uri convention with
  | Error e -> Error e
  | Ok native ->
      let rendered = legacy_app_path_string_into_string native in
      if host_str uri <> None && parent uri = None then Ok (rendered ^ "\\")
      else Ok rendered

let resolve_config_path input convention base user_home_dir =
  match resolve_config_path_uri input convention base user_home_dir with
  | Error e -> Error e
  | Ok uri -> to_config_path_string uri convention

(* native_path_bytes.rs *)
let join_native_bytes uri path =
  if utf8_valid path then join uri path
  else if
    infer_path_convention uri <> Some Posix
    || opaque_fallback_bytes uri <> None
    || String.contains path '\x00'
  then Error (Invalid_file_uri_path (path_uri_to_string uri))
  else begin
    let segments =
      if String.length path > 0 && path.[0] = '/' then []
      else
        String.split_on_char '/' (encoded_path uri)
        |> List.filter (fun s -> s <> "")
    in
    let segments =
      List.fold_left
        (fun segments component ->
          match component with
          | "" | "." -> segments
          | ".." -> (
              match List.rev segments with
              | [] -> []
              | _ :: rest -> List.rev rest)
          | component ->
              let buf = Buffer.create (String.length component) in
              String.iter
                (fun c ->
                  let code = Char.code c in
                  if
                    is_ascii_alpha c || is_ascii_digit c || c = '-' || c = '.'
                    || c = '_' || c = '~' || c = '!' || c = '$' || c = '&'
                    || c = '\'' || c = '(' || c = ')' || c = '*' || c = '+'
                    || c = ',' || c = ';' || c = '=' || c = ':' || c = '@'
                  then Buffer.add_char buf c
                  else
                    Buffer.add_string buf
                      (Printf.sprintf "%%%02X" code))
                component;
              segments @ [ Buffer.contents buf ])
        segments
        (String.split_on_char '/' path)
    in
    let joined =
      { pu_host = uri.pu_host; pu_path = "/" ^ String.concat "/" segments }
    in
    if infer_path_convention joined <> Some Posix then
      Error (Invalid_file_uri_path (path_uri_to_string joined))
    else Ok joined
  end

let join_native_no_dotdot uri path =
  let windows = infer_path_convention uri = Some Windows in
  let components =
    if
      windows && String.length path >= 2 && is_ascii_alpha path.[0]
      && path.[1] = ':'
    then String.sub path 2 (String.length path - 2)
    else path
  in
  let split =
    let buf = Buffer.create (String.length components) in
    String.iter
      (fun c ->
        Buffer.add_char buf (if windows && c = '\\' then '/' else c))
      components;
    String.split_on_char '/' (Buffer.contents buf)
  in
  if List.mem ".." split then
    Error (Parent_component (utf8_lossy path))
  else join_native_bytes uri path

(* ---- WHATWG host parsing (url crate) ---- *)

let punycode_encode_label label =
  (* RFC 3492 bootstring, base=36 tmin=1 tmax=26 skew=38 damp=700
     initial_bias=72 initial_n=128, delimiter '-' *)
  let codepoints =
    let rec go i acc =
      if i >= String.length label then List.rev acc
      else
        match utf8_decode_at label i with
        | Some (cp, len) -> go (i + len) (cp :: acc)
        | None -> List.rev acc
    in
    go 0 []
  in
  if List.for_all (fun cp -> cp < 0x80) codepoints then label
  else begin
    let adapt delta num_points first =
      let delta = if first then delta / 700 else delta / 2 in
      let delta = delta + (delta / num_points) in
      let rec go k delta =
        if delta > ((36 - 1) * 26) / 2 then go (k + 36) (delta / (36 - 1))
        else k + (((36 - 1 + 1) * delta) / (delta + 38))
      in
      go 0 delta
    in
    let digit d =
      if d < 26 then Char.chr (Char.code 'a' + d)
      else Char.chr (Char.code '0' + d - 26)
    in
    let buf = Buffer.create (String.length label + 8) in
    Buffer.add_string buf "xn--";
    let basic =
      List.filter (fun cp -> cp < 0x80) codepoints
    in
    List.iter (fun cp -> Buffer.add_char buf (Char.chr cp)) basic;
    let handled = ref (List.length basic) in
    if !handled > 0 then Buffer.add_char buf '-';
    let total = List.length codepoints in
    let n = ref 128 and delta = ref 0 and bias = ref 72 in
    while !handled < total do
      let m =
        List.fold_left
          (fun acc cp -> if cp >= !n && cp < acc then cp else acc)
          max_int codepoints
      in
      delta := !delta + ((m - !n) * (!handled + 1));
      n := m;
      List.iter
        (fun cp ->
          if cp < !n then incr delta
          else if cp = !n then begin
            let q = ref !delta in
            let rec emit k =
              let t =
                if k <= !bias then 1
                else if k >= !bias + 26 then 26
                else k - !bias
              in
              if !q < t then Buffer.add_char buf (digit !q)
              else begin
                Buffer.add_char buf (digit (t + ((!q - t) mod (36 - t))));
                q := (!q - t) / (36 - t);
                emit (k + 36)
              end
            in
            emit 36;
            bias := adapt !delta (!handled + 1) (!handled = List.length basic);
            delta := 0;
            incr handled
          end)
        codepoints;
      incr delta;
      incr n
    done;
    Buffer.contents buf
  end

(* IPv4 number: decimal / 0x hex / leading-0 octal, empty = 0 only
   as a trailing part handled by the caller. *)
let parse_ipv4_number part =
  if part = "" then None
  else
    let radix, digits =
      if
        String.length part >= 2 && part.[0] = '0'
        && (part.[1] = 'x' || part.[1] = 'X')
      then (16, String.sub part 2 (String.length part - 2))
      else if String.length part >= 2 && part.[0] = '0' then
        (8, String.sub part 1 (String.length part - 1))
      else (10, part)
    in
    if digits = "" then Some 0L
    else
      let value = ref 0L and ok = ref true in
      String.iter
        (fun c ->
          let d =
            if c >= '0' && c <= '9' then Char.code c - Char.code '0'
            else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
            else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
            else -1
          in
          if d < 0 || d >= radix then ok := false
          else begin
            value := Int64.add (Int64.mul !value (Int64.of_int radix)) (Int64.of_int d);
            if !value > 4294967295L then ok := false
          end)
        digits;
      if !ok then Some !value else None

let parse_ipv4_host host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if List.length parts > 4 then None
  else
    let numbers = List.map parse_ipv4_number parts in
    if List.exists (fun n -> n = None) numbers then None
    else
      let numbers = List.filter_map (fun n -> n) numbers in
      let count = List.length numbers in
      let rec check_prefix = function
        | [] | [ _ ] -> true
        | n :: rest -> n <= 255L && check_prefix rest
      in
      let last = List.nth numbers (count - 1) in
      let last_limit =
        Int64.shift_left 1L (8 * (5 - count))
      in
      if not (check_prefix numbers) || last >= last_limit then None
      else begin
        let ipv4 = ref last in
        List.iteri
          (fun i n ->
            if i < count - 1 then
              ipv4 :=
                Int64.add !ipv4
                  (Int64.shift_left n (8 * (3 - i))))
          numbers;
        Some
          (Printf.sprintf "%Ld.%Ld.%Ld.%Ld"
             (Int64.shift_right_logical !ipv4 24)
             (Int64.logand (Int64.shift_right_logical !ipv4 16) 255L)
             (Int64.logand (Int64.shift_right_logical !ipv4 8) 255L)
             (Int64.logand !ipv4 255L))
      end

let ends_in_ipv4_number host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with "" :: rest -> List.rev rest | _ -> parts
  in
  match List.rev parts with
  | [] -> false
  | last :: _ ->
      last <> ""
      && (String.for_all (fun c -> c >= '0' && c <= '9') last
          || parse_ipv4_number last <> None
             && String.length last >= 2 && last.[0] = '0')

(* WHATWG domain-to-ASCII (beStrict=false for file hosts): percent
   decode, forbidden host codepoints, case fold, punycode. *)
let normalize_file_host raw =
  if raw = "" then Ok None
  else if String.length raw >= 2 && raw.[0] = '[' then
    (* IPv6 literal: canonicalize via compression of the longest
       zero run; validation of group syntax included. *)
    if raw.[String.length raw - 1] <> ']' then Error "invalid IPv6 address"
    else
      let inner = String.sub raw 1 (String.length raw - 2) in
      let parse_groups text =
        if text = "" then Some []
        else
          let parts = String.split_on_char ':' text in
          let rec go acc = function
            | [] -> Some (List.rev acc)
            | part :: rest ->
                if String.contains part '.' then
                  match parse_ipv4_host part with
                  | Some dotted ->
                      let nums =
                        String.split_on_char '.' dotted
                        |> List.map int_of_string
                      in
                      (match nums with
                       | [ a; b; c; d ] ->
                           go (((a lsl 8) lor b) :: ((c lsl 8) lor d) :: acc) rest
                       | _ -> None)
                  | None -> None
                else if
                  part = "" || String.length part > 4
                  || not (String.for_all is_ascii_hex part)
                then None
                else go (int_of_string ("0x" ^ part) :: acc) rest
          in
          go [] parts
      in
      let groups =
        match String.split_on_char ':' inner with
        | _ -> (
            (* split on :: *)
            let rec find_double i =
              if i + 1 >= String.length inner then None
              else if inner.[i] = ':' && inner.[i + 1] = ':' then Some i
              else find_double (i + 1)
            in
            match find_double 0 with
            | None -> (
                match parse_groups inner with
                | Some gs when List.length gs = 8 -> Some gs
                | _ -> None)
            | Some at -> (
                let left = String.sub inner 0 at in
                let right =
                  String.sub inner (at + 2) (String.length inner - at - 2)
                in
                if String.contains right ':' && false then None
                else
                  match (parse_groups left, parse_groups right) with
                  | Some l, Some r when List.length l + List.length r < 8 ->
                      Some
                        (l
                        @ List.init (8 - List.length l - List.length r)
                            (fun _ -> 0)
                        @ r)
                  | _ -> None))
      in
      match groups with
      | None -> Error "invalid IPv6 address"
      | Some groups ->
          let best_start = ref (-1) and best_len = ref 0 in
          let cur_start = ref (-1) and cur_len = ref 0 in
          List.iteri
            (fun i g ->
              if g = 0 then begin
                if !cur_start < 0 then cur_start := i;
                incr cur_len;
                if !cur_len > !best_len then begin
                  best_start := !cur_start;
                  best_len := !cur_len
                end
              end
              else begin
                cur_start := -1;
                cur_len := 0
              end)
            groups;
          let buf = Buffer.create 40 in
          Buffer.add_char buf '[';
          let rec emit i = function
            | [] -> ()
            | g :: rest ->
                if i = !best_start && !best_len >= 2 then begin
                  if i = 0 then Buffer.add_string buf "::"
                  else Buffer.add_char buf ':';
                  let rec skip n = function
                    | [] -> []
                    | _ :: tl when n > 0 -> skip (n - 1) tl
                    | xs -> xs
                  in
                  emit (i + !best_len) (skip (!best_len - 1) rest)
                end
                else begin
                  if i > 0 && not (i = !best_start + !best_len && !best_len >= 2)
                  then Buffer.add_char buf ':';
                  Buffer.add_string buf (Printf.sprintf "%x" g);
                  emit (i + 1) rest
                end
          in
          emit 0 groups;
          Buffer.add_char buf ']';
          Ok (Some (Buffer.contents buf))
  else
    let decoded = percent_decode_binary raw in
    let forbidden =
      String.exists
        (fun c ->
          Char.code c <= 0x20 || c = '#' || c = '/' || c = ':' || c = '<'
          || c = '>' || c = '?' || c = '@' || c = '[' || c = '\\' || c = ']'
          || c = '^' || c = '|')
        decoded
    in
    if forbidden || not (utf8_valid decoded) then Error "invalid domain character"
    else if ends_in_ipv4_number decoded then
      match parse_ipv4_host decoded with
      | Some ipv4 -> Ok (Some ipv4)
      | None -> Error "invalid IPv4 address"
    else
      let lowered = String.lowercase_ascii decoded in
      let labels = String.split_on_char '.' lowered in
      if List.exists (fun label -> String.length label > 63) labels then
        Error "domain label too long"
      else
        Ok
          (Some
             (String.concat "."
                (List.map punycode_encode_label labels)))

(* ================= zstd codec semantics ===========================
   Frame/block/dictionary structure per RFC 8878 as exercised by
   rollout compression: encoder shape (level 3, pledged size, no
   checksum, no dictionary), decoder acceptance (concatenated and
   skippable frames, dictionary requirement, block size limits,
   reserved bits), and a streaming validator whose boundaries match
   zstd::stream::read::Decoder (a frame is not complete until its
   last block and optional checksum have arrived; trailing bytes
   start the next frame). Block entropy decoding itself stays with
   the system zstd child (Fs.zstd_decompress): no ococ zstd code
   exists to reuse and no libzstd headers are on this machine. *)

let zstd_block_max_size_cap = 128 * 1024

type zstd_block_type =
  | Zstd_block_raw
  | Zstd_block_rle
  | Zstd_block_compressed
  | Zstd_block_reserved

type zstd_block_header = {
  zbh_last : bool;
  zbh_type : zstd_block_type;
  zbh_size : int; (* regenerated size for raw/compressed, run length for RLE *)
  zbh_wire_size : int; (* bytes following the 3-byte header *)
}

let zstd_parse_block_header data offset =
  if offset + 3 > String.length data then Error "Src size is incorrect"
  else
    let value =
      Char.code data.[offset]
      lor (Char.code data.[offset + 1] lsl 8)
      lor (Char.code data.[offset + 2] lsl 16)
    in
    let block_type =
      match (value lsr 1) land 3 with
      | 0 -> Zstd_block_raw
      | 1 -> Zstd_block_rle
      | 2 -> Zstd_block_compressed
      | _ -> Zstd_block_reserved
    in
    let size = value lsr 3 in
    Ok
      {
        zbh_last = value land 1 = 1;
        zbh_type = block_type;
        zbh_size = size;
        zbh_wire_size =
          (match block_type with Zstd_block_rle -> 1 | _ -> size);
      }

(* Block_Maximum_Size = min(Window_Size, 128 KiB); a block whose
   regenerated size exceeds it is corruption, and compressed blocks
   additionally cannot exceed the window. *)
let zstd_block_maximum_size window_size =
  match window_size with
  | None -> zstd_block_max_size_cap
  | Some window ->
      Int64.to_int (min window (Int64.of_int zstd_block_max_size_cap))

type zstd_frame_info = {
  zfi_header : Fs.zstd_frame_header;
  zfi_blocks : zstd_block_header list;
  zfi_wire_len : int; (* header + blocks + optional checksum *)
  zfi_regenerated_size : int64 option; (* sum when fully known *)
}

(* Validate one frame at [offset]; returns its info and the offset
   just past it. Dictionary frames require a dictionary whose ID
   matches; without one the decoder error is Dictionary mismatch. *)
let zstd_validate_frame ?dictionary_id data offset =
  let available =
    String.sub data offset (String.length data - offset)
  in
  match Fs.zstd_parse_frame_header available with
  | Error e -> Error e
  | Ok header ->
      if header.Fs.zfh_skippable then begin
        if String.length available < 8 then Error "Src size is incorrect"
        else
          let skip =
            Int64.to_int (Fs.zstd_le_int available 4 4)
          in
          if 8 + skip > String.length available then
            Error "Src size is incorrect"
          else
            Ok
              ( {
                  zfi_header = header;
                  zfi_blocks = [];
                  zfi_wire_len = 8 + skip;
                  zfi_regenerated_size = Some 0L;
                },
                offset + 8 + skip )
      end
      else if
        header.Fs.zfh_dictionary_id <> 0L
        && dictionary_id <> Some header.Fs.zfh_dictionary_id
      then Error "Dictionary mismatch"
      else begin
        let max_block = zstd_block_maximum_size header.Fs.zfh_window_size in
        let rec blocks pos acc regenerated =
          match zstd_parse_block_header data pos with
          | Error e -> Error e
          | Ok block ->
              if block.zbh_type = Zstd_block_reserved then
                Error "Data corruption detected"
              else if block.zbh_size > max_block then
                Error "Data corruption detected"
              else if pos + 3 + block.zbh_wire_size > String.length data then
                Error "Src size is incorrect"
              else
                let regenerated =
                  Int64.add regenerated (Int64.of_int block.zbh_size)
                in
                let next = pos + 3 + block.zbh_wire_size in
                if block.zbh_last then
                  Ok (List.rev (block :: acc), next, regenerated)
                else blocks next (block :: acc) regenerated
        in
        match
          blocks (offset + header.Fs.zfh_header_len) [] 0L
        with
        | Error e -> Error e
        | Ok (block_list, after_blocks, regenerated) ->
            let checksum_len =
              if header.Fs.zfh_content_checksum then 4 else 0
            in
            if after_blocks + checksum_len > String.length data then
              Error "Src size is incorrect"
            else if
              match header.Fs.zfh_frame_content_size with
              | Some pledged -> pledged <> regenerated
              | None -> false
            then Error "Src size is incorrect"
            else
              Ok
                ( {
                    zfi_header = header;
                    zfi_blocks = block_list;
                    zfi_wire_len =
                      after_blocks + checksum_len - offset;
                    zfi_regenerated_size = Some regenerated;
                  },
                  after_blocks + checksum_len )
      end

(* A whole stream: concatenated frames until input exhaustion.
   Empty input is a valid empty stream for the decoder; a partial
   trailing frame is an error, never silently dropped. *)
let zstd_validate_stream ?dictionary_id data =
  let rec go offset acc =
    if offset = String.length data then Ok (List.rev acc)
    else
      match zstd_validate_frame ?dictionary_id data offset with
      | Error e -> Error e
      | Ok (info, next) -> go next (info :: acc)
  in
  go 0 []

(* Streaming boundary state: feed chunks, learn when a frame
   completes. Mirrors Decoder::read returning 0 only at a frame
   boundary with no buffered partial frame. *)
type zstd_stream_state = {
  zss_buffered : string;
  zss_frames_completed : int;
  zss_regenerated : int64;
}

let zstd_stream_init =
  { zss_buffered = ""; zss_frames_completed = 0; zss_regenerated = 0L }

let zstd_stream_feed ?dictionary_id state chunk =
  let data = state.zss_buffered ^ chunk in
  let rec drain offset frames regenerated =
    if offset = String.length data then
      Ok
        {
          zss_buffered = "";
          zss_frames_completed = frames;
          zss_regenerated = regenerated;
        }
    else
      match zstd_validate_frame ?dictionary_id data offset with
      | Ok (info, next) ->
          drain next (frames + 1)
            (Int64.add regenerated
               (Option.value info.zfi_regenerated_size ~default:0L))
      | Error "Src size is incorrect" ->
          (* incomplete frame: keep the tail buffered *)
          Ok
            {
              zss_buffered =
                String.sub data offset (String.length data - offset);
              zss_frames_completed = frames;
              zss_regenerated = regenerated;
            }
      | Error e -> Error e
  in
  drain 0 state.zss_frames_completed state.zss_regenerated

let zstd_stream_finish state =
  if state.zss_buffered = "" then Ok state
  else Error "Src size is incorrect"

(* Dictionary header: magic 0xEC30A437, dictionary ID, then entropy
   tables + content. A raw-content dictionary has no magic and ID
   0; it can only satisfy frames that name no dictionary. *)
type zstd_dictionary_info = {
  zdi_id : int64;
  zdi_has_entropy_tables : bool;
  zdi_size : int;
}

let zstd_dictionary_magic = 0xEC30A437L

let zstd_parse_dictionary data =
  if
    String.length data >= 8
    && Fs.zstd_le_int data 0 4 = zstd_dictionary_magic
  then
    Ok
      {
        zdi_id = Fs.zstd_le_int data 4 4;
        zdi_has_entropy_tables = true;
        zdi_size = String.length data;
      }
  else if data = "" then Error "Dictionary is corrupted"
  else
    Ok { zdi_id = 0L; zdi_has_entropy_tables = false; zdi_size = String.length data }

(* Encoder header shape for encode_zstd_to_writer: level 3 window
   (windowLog 21 for level 3 defaults), pledged size present,
   checksum flag off, dictionary ID absent. The CLI child is
   invoked to match; this is the byte-level contract it must meet. *)
let zstd_encoder_level = 3
let zstd_encoder_window_log = 21
let zstd_encoder_checksum = false
let zstd_encoder_dictionary_id = 0L

let zstd_frame_header_bytes ~pledged_size =
  (* single-segment when the content fits the window, matching
     zstd's choice for small pledged inputs *)
  let window_size = Int64.shift_left 1L zstd_encoder_window_log in
  let single_segment = pledged_size <= window_size in
  let fcs_flag, fcs_len =
    if pledged_size < 256L then (if single_segment then (0, 1) else (1, 2))
    else if pledged_size < 65792L then (1, 2)
    else if pledged_size <= 4294967295L then (2, 4)
    else (3, 8)
  in
  let descriptor =
    (fcs_flag lsl 6) lor (if single_segment then 0x20 else 0)
  in
  let buf = Buffer.create 18 in
  Buffer.add_string buf Fs.zstd_magic;
  Buffer.add_char buf (Char.chr descriptor);
  if not single_segment then begin
    (* window descriptor: exponent = windowLog - 10, mantissa 0 *)
    Buffer.add_char buf (Char.chr ((zstd_encoder_window_log - 10) lsl 3))
  end;
  let stored =
    if fcs_len = 2 then Int64.sub pledged_size 256L else pledged_size
  in
  for i = 0 to fcs_len - 1 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical stored (8 * i)) 255L)))
  done;
  Buffer.contents buf

(* Skippable frame construction (diagnostics/metadata carriers). *)
let zstd_skippable_frame ~magic_low_nibble payload =
  let buf = Buffer.create (8 + String.length payload) in
  let magic = Int64.add 0x184D2A50L (Int64.of_int (magic_low_nibble land 0xF)) in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical magic (8 * i)) 255L)))
  done;
  let len = String.length payload in
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xFF))
  done;
  Buffer.add_string buf payload;
  Buffer.contents buf

(* ================= SQLite backend semantics =======================
   state/src/sqlite.rs + sqlite submodules {connection,busy_retry,nfs,private,
   validation}.rs + migrations.rs + runtime/recovery.rs, as the
   decision tables the CLI-child engine in Codex_state_db obeys.
   Connection/WAL/migration execution semantics transcribed; no
   network, no live pool: a pool is represented by its options. *)

type sqlite_config = {
  sc_sqlite_home : string;
  sc_local_logs_dir : string option;
  sc_enforce_delete_on_nfs : bool;
  mutable sc_is_nfs : bool option;
  mutable sc_logs_is_nfs : bool option;
  sc_quick_check_attempted : (int * int, unit) Hashtbl.t;
}

let sqlite_config_new ~sqlite_home ~enforce_delete_on_nfs =
  {
    sc_sqlite_home = sqlite_home;
    sc_local_logs_dir = None;
    sc_enforce_delete_on_nfs = enforce_delete_on_nfs;
    sc_is_nfs = None;
    sc_logs_is_nfs = None;
    sc_quick_check_attempted = Hashtbl.create 16;
  }

let sqlite_config_enable_delete_mode_on_nfs config enabled =
  { config with sc_enforce_delete_on_nfs = enabled }

let sqlite_config_with_local_logs_home config home =
  {
    config with
    sc_local_logs_dir = Some home;
    sc_logs_is_nfs = None;
  }

(* PartialEq: home + enforcement + logs path only; locks, probes
   and validation history are operational state. *)
let sqlite_config_equal a b =
  a.sc_sqlite_home = b.sc_sqlite_home
  && a.sc_enforce_delete_on_nfs = b.sc_enforce_delete_on_nfs
  && a.sc_local_logs_dir = b.sc_local_logs_dir

let sqlite_config_home config = config.sc_sqlite_home

let sqlite_config_logs_home config =
  Option.value config.sc_local_logs_dir ~default:config.sc_sqlite_home

let sqlite_config_db_path config (spec : Db.runtime_db_spec) =
  let home =
    if spec.Db.rds_kind = Db.Db_logs then sqlite_config_logs_home config
    else config.sc_sqlite_home
  in
  Filename.concat home spec.Db.rds_filename

let sqlite_config_runtime_db_paths config =
  List.map
    (fun spec ->
      ( spec.Db.rds_label,
        sqlite_config_db_path config spec,
        spec.Db.rds_background_reclamation ))
    Db.runtime_db_specs

let sqlite_config_legacy_logs_db_path config =
  let path = Filename.concat config.sc_sqlite_home Db.logs_db_filename in
  let logs_path =
    Filename.concat (sqlite_config_logs_home config) Db.logs_db_filename
  in
  if path <> logs_path then Some path else None

let sqlite_config_reclamation_db_paths config =
  List.filter
    (fun (_, _, background) -> background)
    (sqlite_config_runtime_db_paths config)
  @
  match sqlite_config_legacy_logs_db_path config with
  | Some path -> [ ("legacy log DB", path, true) ]
  | None -> []

(* with_state_home_from: launch home wins, refreshed enforcement
   and logs dir are kept, logs NFS probe resets. *)
let sqlite_config_with_state_home_from config launch =
  {
    launch with
    sc_local_logs_dir = config.sc_local_logs_dir;
    sc_logs_is_nfs = None;
    sc_enforce_delete_on_nfs = config.sc_enforce_delete_on_nfs;
  }

(* validate_log_dir: a log_dir at or under any runtime DB file or
   its -wal/-shm/-journal sidecar is rejected, resolving only
   matching parents through symlinks. *)
let sqlite_config_validate_log_dir config log_dir =
  let ancestors path =
    let rec go p acc =
      if p = "/" || p = "." then p :: acc
      else go (Filename.dirname p) (p :: acc)
    in
    go path []
  in
  let physical_parent path =
    let parent = Filename.dirname path in
    List.find_map
      (fun prefix ->
        try
          let canonical = Unix.realpath prefix in
          let rest =
            if prefix = parent then ""
            else
              String.sub parent (String.length prefix)
                (String.length parent - String.length prefix)
          in
          Some (canonical ^ rest)
        with _ -> None)
      (List.rev (ancestors parent))
  in
  let conflict =
    List.find_opt
      (fun (_, db_path, _) ->
        List.exists
          (fun suffix ->
            let path = db_path ^ suffix in
            List.exists
              (fun ancestor ->
                Filename.basename ancestor = Filename.basename path
                && (ancestor = path
                    || physical_parent ancestor = physical_parent path))
              (ancestors log_dir))
          [ ""; "-wal"; "-shm"; "-journal" ])
      (sqlite_config_runtime_db_paths config)
  in
  match conflict with
  | Some (_, db_path, _) ->
      Error
        (Printf.sprintf "log_dir conflicts with database file %s" db_path)
  | None -> Ok ()

let sqlite_journal_mode_policy ~is_nfs ~enforce_delete_on_nfs =
  if not is_nfs then Db.Journal_initialize_wal
  else if enforce_delete_on_nfs then Db.Journal_require_delete
  else Db.Journal_initialize_delete

let sqlite_config_journal_mode_policy config is_nfs =
  sqlite_journal_mode_policy ~is_nfs
    ~enforce_delete_on_nfs:config.sc_enforce_delete_on_nfs

let sqlite_config_prefers_rollback_journal config is_nfs_result =
  match is_nfs_result with
  | Error _ -> false
  | Ok is_nfs ->
      Db.journal_mode_policy_prefers_rollback
        (sqlite_config_journal_mode_policy config is_nfs)

(* Pool options per connection.rs + sqlite.rs open paths. *)
type sqlite_pool_options = {
  spo_max_connections : int;
  spo_busy_timeout_ms : int;
  spo_acquire_timeout_ms : int option;
  spo_create_if_missing : bool;
  spo_read_only : bool;
  spo_in_memory : bool;
  spo_temp_store_memory : bool;
  spo_synchronous : string;
  spo_test_before_acquire : bool;
  spo_max_lifetime_none : bool;
  spo_idle_timeout_none : bool;
}

let sqlite_read_write_pool_options policy =
  let rollback = Db.journal_mode_policy_prefers_rollback policy in
  {
    spo_max_connections = (if rollback then 2 else 5);
    spo_busy_timeout_ms =
      (if rollback then Db.rollback_journal_busy_timeout_secs * 1000
       else Db.default_busy_timeout_secs * 1000);
    spo_acquire_timeout_ms =
      (if rollback then
         Some (Db.rollback_journal_acquire_timeout_secs * 1000)
       else None);
    spo_create_if_missing = true;
    spo_read_only = false;
    spo_in_memory = false;
    spo_temp_store_memory = false;
    spo_synchronous = "NORMAL";
    spo_test_before_acquire = true;
    spo_max_lifetime_none = false;
    spo_idle_timeout_none = false;
  }

let sqlite_read_only_pool_options busy_timeout_ms =
  {
    spo_max_connections = 1;
    spo_busy_timeout_ms =
      Option.value busy_timeout_ms
        ~default:(Db.default_busy_timeout_secs * 1000);
    spo_acquire_timeout_ms = None;
    spo_create_if_missing = false;
    spo_read_only = true;
    spo_in_memory = false;
    spo_temp_store_memory = false;
    spo_synchronous = "NORMAL";
    spo_test_before_acquire = true;
    spo_max_lifetime_none = false;
    spo_idle_timeout_none = false;
  }

let sqlite_in_memory_pool_options =
  {
    spo_max_connections = 1;
    spo_busy_timeout_ms = Db.default_busy_timeout_secs * 1000;
    spo_acquire_timeout_ms = None;
    spo_create_if_missing = true;
    spo_read_only = false;
    spo_in_memory = true;
    spo_temp_store_memory = true;
    spo_synchronous = "NORMAL";
    spo_test_before_acquire = false;
    spo_max_lifetime_none = true;
    spo_idle_timeout_none = true;
  }

(* Legacy logs cleanup: no create, no migrate, busy timeout zero,
   skipped entirely under NFS DELETE enforcement. *)
let sqlite_legacy_logs_cleanup_decision config ~exists ~is_nfs =
  match sqlite_config_legacy_logs_db_path config with
  | None -> `Skip
  | Some _ when not exists -> `Skip
  | Some _ when config.sc_enforce_delete_on_nfs && is_nfs -> `Skip
  | Some path -> `Open (path, sqlite_read_only_pool_options (Some 0))

(* connection.rs after_connect + initialize sequence, as the exact
   pragma script for one fresh connection. *)
let sqlite_after_connect_script policy ~journal =
  if policy = Db.Journal_require_delete && journal <> "delete" then
    Error
      (Printf.sprintf "NFS database requires DELETE journaling, found %s"
         journal)
  else
    Ok
      (if journal = "delete" then "PRAGMA synchronous = EXTRA;"
       else "")

let sqlite_initialize_script policy kind ~empty ~page_count ~auto_vacuum
    ~journal_after =
  if not empty then
    (* existing settings preserved; only sync is matched *)
    match journal_after with
    | "wal" -> "PRAGMA synchronous = NORMAL;"
    | "delete" -> "PRAGMA synchronous = EXTRA;"
    | _ -> ""
  else
    let buf = Buffer.create 128 in
    if policy = Db.Journal_initialize_wal && page_count = 0 then
      Buffer.add_string buf "PRAGMA synchronous = NORMAL;\n";
    if auto_vacuum = 0 then
      Buffer.add_string buf
        (match kind with
         | Db.Database_runtime -> "PRAGMA auto_vacuum = INCREMENTAL;\n"
         | Db.Database_private_images -> "PRAGMA auto_vacuum = FULL;\n");
    Buffer.add_string buf
      (match policy with
       | Db.Journal_initialize_wal -> "PRAGMA journal_mode = WAL;\n"
       | Db.Journal_initialize_delete | Db.Journal_require_delete ->
           "PRAGMA journal_mode = DELETE;\n");
    Buffer.add_string buf
      (match journal_after with
       | "wal" -> "PRAGMA synchronous = NORMAL;"
       | "delete" -> "PRAGMA synchronous = EXTRA;"
       | _ -> "");
    Buffer.contents buf

(* busy_retry.rs retry_when: two extra attempts, 100ms then 200ms,
   only for received BUSY errors; cancellation never retries. *)
let sqlite_retry_on_busy operation is_busy sleep_ms =
  let rec go delays =
    match operation () with
    | Ok value -> Ok value
    | Error e -> (
        match delays with
        | delay :: rest when is_busy e ->
            sleep_ms delay;
            go rest
        | _ -> Error e)
  in
  go Db.busy_retry_delays_ms

(* migrations.rs plan: applied rows -> renumber + pending, with
   sqlx validation order (dirty first, then checksum, unknown
   newer versions ignored under ignore_missing). *)
type migration_plan = {
  mp_renumber_38_to_39 : bool;
  mp_pending_versions : int list;
}

let sqlite_migration_plan kind applied =
  (* applied: (version, checksum_hex, success) *)
  match
    List.find_opt (fun (_, _, success) -> not success) applied
  with
  | Some (version, _, _) ->
      Error
        (Printf.sprintf
           "migration %d was previously applied but has not finished" version)
  | None ->
      let applied_map =
        List.map (fun (v, chk, _) -> (v, String.lowercase_ascii chk)) applied
      in
      let renumber, applied_map =
        if kind = Db.Db_state && not (List.mem_assoc 39 applied_map) then
          match
            ( List.assoc_opt 38 applied_map,
              List.find_opt
                (fun (m : Codex_state_migrations.migration) ->
                  m.Codex_state_migrations.version = 39)
                Codex_state_migrations.state_migrations )
          with
          | Some chk, Some m39 when Db.migration_checksum_matches m39 chk ->
              (true, (39, chk) :: List.remove_assoc 38 applied_map)
          | _ -> (false, applied_map)
        else (false, applied_map)
      in
      let rec go pending = function
        | [] -> Ok { mp_renumber_38_to_39 = renumber; mp_pending_versions = List.rev pending }
        | (m : Codex_state_migrations.migration) :: rest -> (
            match List.assoc_opt m.Codex_state_migrations.version applied_map with
            | Some chk when not (Db.migration_checksum_matches m chk) ->
                Error
                  (Printf.sprintf
                     "migration %d was previously applied but has been modified"
                     m.Codex_state_migrations.version)
            | Some _ -> go pending rest
            | None -> go (m.Codex_state_migrations.version :: pending) rest)
      in
      go [] (Db.db_migrations kind)

(* validation.rs quick_check classification + once-per-identity *)
let sqlite_quick_check_classify result =
  match result with
  | Ok "ok" -> Db.Quick_complete
  | Ok _ -> Db.Quick_corrupted_needs_fixed
  | Error e when Db.is_sqlite_corruption_error e ->
      Db.Quick_corrupted_needs_fixed
  | Error _ -> Db.Quick_incomplete

let sqlite_quick_check_budget_ms = 100
let sqlite_quick_check_progress_ops = 1000

(* private.rs: directory 0700, files 0600, no hard links, sidecars
   checked, existing permissions never changed. *)
type private_db_access =
  | Private_read
  | Private_write
  | Private_create
  | Private_export

let private_db_check_path path ~create =
  let directory = Filename.dirname path in
  let check_dir () =
    if create then begin
      (try Unix.mkdir directory 0o700
       with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
    end;
    try
      let st = Unix.lstat directory in
      if st.Unix.st_kind <> Unix.S_DIR || st.Unix.st_perm land 0o077 <> 0 then
        Error "SQLite directory must be private"
      else Ok ()
    with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
  in
  match check_dir () with
  | Error e -> Error e
  | Ok () ->
      if create && not (Sys.file_exists path) then begin
        (* noclobber publish of an empty 0600 file *)
        let tmp, oc =
          Filename.open_temp_file ~mode:[ Open_binary ] ~temp_dir:directory
            ".private-db-" ".tmp"
        in
        close_out oc;
        Unix.chmod tmp 0o600;
        (try Unix.link tmp path
         with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
        (try Sys.remove tmp with _ -> ())
      end;
      let rec check = function
        | [] -> Ok path
        | suffix :: rest ->
            let candidate = path ^ suffix in
            (match Unix.lstat candidate with
             | exception Unix.Unix_error (Unix.ENOENT, _, _) when suffix <> "" ->
                 check rest
             | exception Unix.Unix_error (e, _, _) ->
                 Error (Unix.error_message e)
             | st ->
                 if st.Unix.st_kind <> Unix.S_REG then
                   Error "expected a regular SQLite file"
                 else if st.Unix.st_perm land 0o077 <> 0 || st.Unix.st_nlink > 1
                 then Error "SQLite file must be private"
                 else check rest)
      in
      check [ ""; "-journal"; "-wal"; "-shm" ]

let private_db_policy ~access ~is_nfs ~file_len ~needs_migration path =
  if access = Private_export then Ok Db.Journal_require_delete
  else if is_nfs then
    if file_len <> 0 && needs_migration then
      Error
        (Printf.sprintf
           "Private SQLite database %s requires DELETE journaling on NFS. Close all clients and convert it to DELETE on a local filesystem."
           path)
    else Ok Db.Journal_require_delete
  else Ok Db.Journal_initialize_wal

(* nfs_migration.rs needs_migration: header bytes 18/19 are the
   file-format read/write versions, 2 = WAL. *)
let sqlite_header_needs_nfs_migration header =
  if String.length header < 20 then Error "cannot read database header"
  else if String.sub header 0 16 <> "SQLite format 3\x00" then
    Error "invalid database header"
  else Ok (Char.code header.[18] = 2 || Char.code header.[19] = 2)

let nfs_migration_lock_name = ".codex-nfs-migration.lock"
let nfs_migration_lock_timeout_ms = Db.default_busy_timeout_secs * 1000
let nfs_migration_lock_poll_ms = 100

let nfs_prepare_paths config path =
  (* state DB first: include lazy DBs in the same home so an
     interrupted migration resumes; a separate logs dir is its own *)
  if path = Filename.concat config.sc_sqlite_home Db.state_db_filename then
    sqlite_config_runtime_db_paths config
    |> List.map (fun (_, p, _) -> p)
    |> List.filter (fun p -> Filename.dirname p = Filename.dirname path)
  else [ path ]

let nfs_migration_failure_message config path error =
  let action =
    if
      config.sc_local_logs_dir <> None
      && path
         = Filename.concat (sqlite_config_logs_home config)
             Db.logs_db_filename
    then
      "migrate the configured log directory separately. codex migrate-nfs-db skips log_dir overrides"
    else "rerun codex migrate-nfs-db"
  in
  Printf.sprintf
    "required NFS database migration failed for %s: %s. Stop Codex instances on all hosts and %s"
    path error action

(* group_access_preserved (macOS access check, transcribed as the
   pure predicate): identical group/other bits make gid moot. *)
let group_access_preserved ~mode ~source_gid ~replacement_gid =
  source_gid = replacement_gid || (mode lsr 3) land 0o7 = mode land 0o7

(* RuntimeDbInitError display *)
let runtime_db_init_error ~label ~operation ~path ~source =
  Printf.sprintf "failed to %s %s at %s: %s" operation label path source

(* open_runtime_db outcome handling: corrupt + BackupAndRebuild
   closes, backs up, reconnects once; corrupt + Unavailable keeps
   the pool; validation error closes and propagates. *)
type sqlite_open_decision =
  | Open_keep_pool
  | Open_backup_and_rebuild
  | Open_close_and_fail of string

let sqlite_open_decision ~quick_check ~recovery =
  match quick_check with
  | Error e -> Open_close_and_fail e
  | Ok Db.Quick_corrupted_needs_fixed -> (
      match recovery with
      | Db.Recovery_backup_and_rebuild -> Open_backup_and_rebuild
      | Db.Recovery_unavailable -> Open_keep_pool)
  | Ok _ -> Open_keep_pool

(* ================= rollout recovery edges =========================
   compression.rs worker/reader/materialize decision tables. *)

type compression_outcome =
  | Outcome_compressed
  | Outcome_skipped_not_cold
  | Outcome_skipped_busy
  | Outcome_skipped_changed
  | Outcome_skipped_already_compressed

let compression_outcome_tag = function
  | Outcome_compressed -> "compressed"
  | Outcome_skipped_not_cold -> "skipped_not_cold"
  | Outcome_skipped_busy -> "skipped_busy"
  | Outcome_skipped_changed -> "skipped_changed"
  | Outcome_skipped_already_compressed -> "skipped_already_compressed"

let compression_ratio_basis_points ~source_bytes ~compressed_bytes =
  if source_bytes = 0L then None
  else
    Some
      (Int64.div
         (Int64.mul compressed_bytes 10000L)
         source_bytes)

let temp_file_stale_after_secs = Fs.run_marker_stale_after_secs
let max_metadata_warnings_per_run = 5

(* cleanup_stale_temps: locked-prefix temps are always stale under
   the maintenance lock; other .tmp files only after 6h. *)
let rollout_temp_is_stale ~name ~age_secs =
  let ends_tmp =
    String.length name >= 4
    && String.sub name (String.length name - 4) 4 = ".tmp"
  in
  if not ends_tmp then false
  else if
    String.length name >= String.length Fs.locked_temp_prefix
    && String.sub name 0 (String.length Fs.locked_temp_prefix)
       = Fs.locked_temp_prefix
  then true
  else
    match age_secs with
    | Some age -> age >= float_of_int temp_file_stale_after_secs
    | None -> false

(* Run marker: fresh marker (<6h) skips; future mtime counts as
   fresh (elapsed error defaults to zero upstream). *)
let compression_run_marker_decision ~marker_age_secs =
  match marker_age_secs with
  | None -> `Run
  | Some age when age < float_of_int Fs.run_marker_stale_after_secs ->
      `Skip_already_running
  | Some _ -> `Run

let compression_worker_roots codex_home =
  [
    Filename.concat codex_home "archived_sessions";
    Filename.concat codex_home "sessions";
  ]

let compression_temp_cleanup_roots codex_home =
  [
    Filename.concat codex_home "sessions";
    Filename.concat codex_home "archived_sessions";
  ]

(* Materialize stage order + metric outcome names. *)
let materialize_stages =
  [
    "prepare_directory"; "open_source"; "create_temp"; "decode_and_write";
    "flush"; "set_metadata"; "verify"; "sync"; "publish"; "remove_source";
  ]

let compress_stages =
  [
    "read_metadata"; "prepare_directory"; "create_temp"; "open_source";
    "encode_and_write"; "flush"; "recheck_source"; "set_metadata"; "verify";
    "sync"; "writer_lock"; "publish"; "remove_source";
  ]

(* Reader busy / task join wording (RolloutLineReader::next_line) *)
let compressed_rollout_reader_busy_msg = "compressed rollout reader is busy"

(* LimitedRead probe semantics as a pure function over the decoded
   stream: bytes in budget are yielded, the next byte errors. *)
let bounded_decoded_prefix data max_bytes =
  if String.length data <= max_bytes then Ok data
  else Error "decoded rollout exceeds the size limit"

(* PathUri parse with url-crate host rewriting applied: the base
   parser lowercases the authority; this layer percent-decodes,
   validates and canonicalizes it (IPv4 forms, IPv6, punycode),
   and drops a localhost authority exactly as upstream does. *)
let path_uri_parse_strict text =
  match path_uri_parse text with
  | Error e -> Error e
  | Ok uri -> (
      match uri.pu_host with
      | None -> Ok uri
      | Some host -> (
          match normalize_file_host host with
          | Error message -> Error (Invalid_uri message)
          | Ok None -> Ok { uri with pu_host = None }
          | Ok (Some "localhost") -> Ok { uri with pu_host = None }
          | Ok (Some normalized) -> Ok { uri with pu_host = Some normalized }))

(* Concrete deny_unknown_fields decoders (upstream sites):
   plan_tool PlanItemArg/UpdatePlanArgs, request_permissions
   RequestPermissionProfile, environment EnvironmentPluginConfig,
   items AsyncUserInputQuestion, mcp_policy matchers. Each returns
   the field map after the strict check so owning codecs decode
   values with the serde_* helpers above. *)
let decode_plan_item_arg_fields j =
  match serde_check_struct ~known:[ "step"; "status" ] ~deny_unknown:true j with
  | Error e -> Error e
  | Ok () -> (
      match (serde_required j "step", serde_required j "status") with
      | Ok step, Ok status -> (
          match (serde_as_string step, serde_as_string status) with
          | Ok step, Ok status ->
              if List.mem status [ "pending"; "in_progress"; "completed" ] then
                Ok (step, status)
              else
                serde_unknown_variant
                  ~variants:[ "pending"; "in_progress"; "completed" ]
                  status
          | Error e, _ | _, Error e -> Error e)
      | Error e, _ | _, Error e -> Error e)

let decode_update_plan_args_fields j =
  match
    serde_check_struct ~known:[ "explanation"; "plan" ] ~deny_unknown:true j
  with
  | Error e -> Error e
  | Ok () -> (
      match serde_required j "plan" with
      | Error e -> Error e
      | Ok plan -> (
          match serde_as_array decode_plan_item_arg_fields plan with
          | Error e -> Error e
          | Ok items ->
              let explanation =
                serde_option j "explanation" serde_as_string
              in
              (match explanation with
               | Ok explanation -> Ok (explanation, items)
               | Error e -> Error e)))

let decode_request_permission_profile_fields j =
  (* network/file_system are Option fields without default: both
     keys are required, null admits None *)
  match
    serde_check_struct ~known:[ "network"; "file_system" ]
      ~deny_unknown:true j
  with
  | Error e -> Error e
  | Ok () -> (
      match (serde_required j "network", serde_required j "file_system") with
      | Ok network, Ok file_system -> Ok (network, file_system)
      | Error e, _ | _, Error e -> Error e)

let decode_environment_plugin_config_fields j =
  match serde_check_struct ~known:[ "enabled" ] ~deny_unknown:true j with
  | Error e -> Error e
  | Ok () -> serde_option j "enabled" serde_as_bool

let decode_async_user_input_question_fields j =
  match
    serde_check_struct ~known:[ "title"; "options" ] ~deny_unknown:true j
  with
  | Error e -> Error e
  | Ok () -> (
      match (serde_required j "title", serde_required j "options") with
      | Ok title, Ok options -> (
          match
            ( serde_as_string title,
              match options with
              | J.Null -> Ok None
              | _ -> (
                  match serde_as_array serde_as_string options with
                  | Ok xs -> Ok (Some xs)
                  | Error e -> Error e) )
          with
          | Ok title, Ok options -> Ok (title, options)
          | Error e, _ | _, Error e -> Error e)
      | Error e, _ | _, Error e -> Error e)

let decode_mcp_server_value_matcher_fields j =
  (* internally tagged on "match" with deny_unknown_fields *)
  match J.find "match" j with
  | None -> serde_missing_field "match"
  | Some (J.String tag) -> (
      let known =
        match tag with
        | "exact" | "prefix" -> Some [ "match"; "value" ]
        | "regex" -> Some [ "match"; "expression" ]
        | _ -> None
      in
      match known with
      | None ->
          serde_unknown_variant ~variants:[ "exact"; "prefix"; "regex" ] tag
      | Some known -> (
          match serde_check_struct ~known ~deny_unknown:true j with
          | Error e -> Error e
          | Ok () ->
              let field = if tag = "regex" then "expression" else "value" in
              (match serde_required j field with
               | Ok v -> (
                   match serde_as_string v with
                   | Ok v -> Ok (tag, v)
                   | Error e -> Error e)
               | Error e -> Error e)))
  | Some v -> serde_invalid_type ~expected:"enum variant" v

(* CodexErr Debug (error.rs fmt::Debug, upstream unit test
   codex_err_debug_preserves_legacy_shape): Stream carries
   the server retry delay as a second tuple field with
   Rust Duration Debug formatting (2s, not 2000ms); every
   other variant debugs as its details -- PascalCase
   variant name, string-tuple payloads quoted. Foreign
   payload structs (io/serde/JoinError, SandboxErr,
   usage-limit snapshots) remain the modelled residual
   registered in #155. *)
let duration_debug_of_ms ms =
  if ms = 0 then "0ns"
  else if ms mod 1000 = 0 then Printf.sprintf "%ds" (ms / 1000)
  else if ms > 1000 then
    let frac = Printf.sprintf "%03d" (ms mod 1000) in
    let rec trim s =
      if String.length s > 0 && s.[String.length s - 1] = '0'
      then trim (String.sub s 0 (String.length s - 1))
      else s
    in
    Printf.sprintf "%d.%ss" (ms / 1000) (trim frac)
  else Printf.sprintf "%dms" ms

let codex_err_debug ~now e =
  match e.ce_details with
  | Details_stream message ->
      Printf.sprintf "Stream(%S, %s)" message
        (match codex_err_server_retry_delay_ms ~now e with
         | Some ms ->
             Printf.sprintf "Some(%s)" (duration_debug_of_ms ms)
         | None -> "None")
  | Details_timeout -> "Timeout"
  | Details_request_timeout -> "RequestTimeout"
  | Details_internal_server_error -> "InternalServerError"
  | Details_server_overloaded -> "ServerOverloaded"
  | Details_quota_exceeded -> "QuotaExceeded"
  | Details_context_window_exceeded -> "ContextWindowExceeded"
  | Details_content_filter -> "ContentFilter"
  | Details_turn_aborted -> "TurnAborted"
  | Details_interrupted -> "Interrupted"
  | Details_spawn -> "Spawn"
  | Details_session_budget_exceeded -> "SessionBudgetExceeded"
  | Details_websocket_message_too_large ->
      "WebsocketMessageTooLarge"
  | Details_session_configured_not_first_event ->
      "SessionConfiguredNotFirstEvent"
  | Details_policy_capacity_unavailable ->
      "PolicyCapacityUnavailable"
  | Details_flex_unavailable -> "FlexUnavailable"
  | Details_usage_not_included -> "UsageNotIncluded"
  | Details_internal_agent_died -> "InternalAgentDied"
  | Details_linux_sandbox_executable_not_provided ->
      "LinuxSandboxExecutableNotProvided"
  | Details_invalid_image_request -> "InvalidImageRequest"
  | Details_rate_limit_exceeded message ->
      Printf.sprintf "RateLimitExceeded(%S)" message
  | Details_thread_not_found id ->
      Printf.sprintf "ThreadNotFound(%S)" id
  | Details_invalid_request message ->
      Printf.sprintf "InvalidRequest(%S)" message
  | Details_tool_collision name ->
      Printf.sprintf "ToolCollision(%S)" name
  | Details_unsupported_operation message ->
      Printf.sprintf "UnsupportedOperation(%S)" message
  | Details_gateway_login_required message ->
      Printf.sprintf "GatewayLoginRequired(%S)" message
  | Details_fatal message -> Printf.sprintf "Fatal(%S)" message
  | Details_usage_accounting_failed message ->
      Printf.sprintf "UsageAccountingFailed(%S)" message
  | Details_io message -> Printf.sprintf "Io(%S)" message
  | Details_json message -> Printf.sprintf "Json(%S)" message
  | Details_tokio_join message ->
      Printf.sprintf "TokioJoin(%S)" message
  | details -> codex_error_kind_to_string details
