(* Completeness deepening round 14: plan-only residual /
   network-proxy standalone + remote launch config (2026-12-24).
   Census at e700caca vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   mitm.rs deepened round 13, but config/standalone.rs (245;
   113 non-test) was only reached through three one-line
   fragments in Codex_proxy_upstream_policy and remote_config.rs
   (289; 287 non-test) through renamed projections there
   (admissible boolean, masking pair, cache-key lookup over
   prebuilt keys); main.rs is deepened in the companion
   Codex_standalone_proxy_entry_semantics.  This module
   transcribes semantic 1:1 under the upstream names:
   StaticNetworkProxyConfig Deserialize / deserialize_document /
   from_slice / from_slice_strict / normalize / build_state,
   RemoteCredentialBrokerCache::broker_if_enabled (retained-
   projection cache table), RemoteOutputPolicy::new / accepts,
   RemoteCredentialMasking, CredentialMaskingConfig::
   deserialize_normalized + Debug, RemoteNetworkProxyLaunchConfig
   ::new / with_audit_metadata / for_execution,
   RemoteNetworkProxyConfig::from_effective_config /
   enable_credential_masking / credential_masking_enabled /
   into_network_proxy_config, and the serde shapes those bodies
   consult (NetworkProxyConfig struct defaults +
   deny_unknown_fields, constraints options, domain/unix-socket
   permission maps with effective-entry precedence, credential
   providers, MITM hook match/actions, audit metadata, camelCase
   remote/launch documents).
   Host effects enter as injected inputs at the upstream call
   boundary: ConfigState construction, MITM hook validation,
   broker create/configure, executor-output acceptance.  JSON
   parsing/serialization and the cache table execute for real
   on this Linux host; live listener/TLS/stream execution and
   macOS/Windows cfg arms remain unverified
   (platform_verified = false), not claimed executed.
   Approximations registered: serde_json / serde_ignored error
   wording is reproduced for the shapes upstream tests pin
   (unknown field path, missing/duplicate field, trailing
   characters) and approximated elsewhere with line/column;
   serde [skip] config fields (review_domains,
   credential_broker_enabled_mitm, credential_broker_openai_host,
   credential_broker_context) are treated as unknown fields
   under deny_unknown_fields, and the retained broker projection
   therefore carries no credential_broker_context; nested MITM
   hook substitution/sigv4/injected-header objects keep their
   typed key sets with values carried as JSON.
   ococ overlap registered only: no ococ network proxy;
   constraint validation and domain-pattern inclusion are
   reused copy-style from existing occx modules
   (Codex_proxy_upstream_policy / Codex_seccomp_domain_policy),
   no ococ linking. *)

let platform_verified = false
module Cfg = Codex_proxy_config_dial_policy
module Sec = Codex_seccomp_domain_policy
module Ups = Codex_proxy_upstream_policy

(* ---- constants (main.rs / standalone.rs, verbatim) ---- *)
let max_config_bytes = 1024 * 1024
let max_policy_reply_bytes = 16
let policy_reply_timeout_secs = 30
let policy_session_handshake_timeout_secs = 10
let socket_policy_slots = 32
let standalone_reloader_source_label = "standalone network proxy config"

(* ---- JSON value, parser, serializer (serde_json surface) ---- *)
type json =
  | Jnull
  | Jbool of bool
  | Jint of int64
  | Jfloat of float
  | Jstring of string
  | Jarray of json list
  | Jobject of (string * json) list
exception Json_error of string
let json_error_at input pos message =
  let line = ref 1 and col = ref 1 in
  for i = 0 to min pos (String.length input) - 1 do
    if input.[i] = '\n' then begin
      incr line;
      col := 1
    end
    else incr col
  done;
  raise
    (Json_error
       (Printf.sprintf "%s at line %d column %d" message !line !col))
let utf8_encode buf code =
  if code < 0x80 then Buffer.add_char buf (Char.chr code)
  else if code < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xC0 lor (code lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
  end
  else if code < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xE0 lor (code lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xF0 lor (code lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 12) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
  end
(* serde_json::from_slice: one value; trailing non-whitespace is
   "trailing characters".  Numbers keep the integer/float split
   serde_json makes (u64/i64 when integral and in range). *)
let json_parse input =
  let n = String.length input in
  let pos = ref 0 in
  let err message = json_error_at input !pos message in
  let peek () = if !pos < n then Some input.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (input.[!pos] = ' ' || input.[!pos] = '\t'
          || input.[!pos] = '\n' || input.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect_literal literal value =
    let len = String.length literal in
    if !pos + len <= n && String.sub input !pos len = literal then begin
      pos := !pos + len;
      value
    end
    else err "expected value"
  in
  let hex4 () =
    if !pos + 4 > n then err "EOF while parsing a string";
    let value = ref 0 in
    for i = 0 to 3 do
      let c = input.[!pos + i] in
      let digit =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
        else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
        else err "invalid escape"
      in
      value := (!value lsl 4) lor digit
    done;
    pos := !pos + 4;
    !value
  in
  let parse_string () =
    incr pos;
    let buf = Buffer.create 32 in
    let rec loop () =
      match peek () with
      | None -> err "EOF while parsing a string"
      | Some '"' ->
          incr pos;
          Buffer.contents buf
      | Some '\\' -> begin
          incr pos;
          match peek () with
          | None -> err "EOF while parsing a string"
          | Some ('"' as c) | Some ('\\' as c) | Some ('/' as c) ->
              Buffer.add_char buf c;
              incr pos;
              loop ()
          | Some 'b' ->
              Buffer.add_char buf '\b';
              incr pos;
              loop ()
          | Some 'f' ->
              Buffer.add_char buf '\012';
              incr pos;
              loop ()
          | Some 'n' ->
              Buffer.add_char buf '\n';
              incr pos;
              loop ()
          | Some 'r' ->
              Buffer.add_char buf '\r';
              incr pos;
              loop ()
          | Some 't' ->
              Buffer.add_char buf '\t';
              incr pos;
              loop ()
          | Some 'u' ->
              incr pos;
              let code = hex4 () in
              if code >= 0xD800 && code <= 0xDBFF then begin
                if
                  !pos + 2 <= n
                  && input.[!pos] = '\\'
                  && input.[!pos + 1] = 'u'
                then begin
                  pos := !pos + 2;
                  let low = hex4 () in
                  if low >= 0xDC00 && low <= 0xDFFF then
                    utf8_encode buf
                      (0x10000 + ((code - 0xD800) lsl 10) + (low - 0xDC00))
                  else err "lone leading surrogate in hex escape"
                end
                else err "lone leading surrogate in hex escape"
              end
              else if code >= 0xDC00 && code <= 0xDFFF then
                err "lone leading surrogate in hex escape"
              else utf8_encode buf code;
              loop ()
          | Some _ -> err "invalid escape"
        end
      | Some c when Char.code c < 0x20 ->
          err "control character (\\u0000-\\u001F) found while parsing a string"
      | Some c ->
          Buffer.add_char buf c;
          incr pos;
          loop ()
    in
    loop ()
  in
  let parse_number () =
    let start = !pos in
    if peek () = Some '-' then incr pos;
    (match peek () with
     | Some '0' -> incr pos
     | Some c when c >= '1' && c <= '9' ->
         while
           match peek () with
           | Some c -> c >= '0' && c <= '9'
           | None -> false
         do
           incr pos
         done
     | _ -> err "invalid number");
    let is_float = ref false in
    if peek () = Some '.' then begin
      is_float := true;
      incr pos;
      (match peek () with
       | Some c when c >= '0' && c <= '9' -> ()
       | _ -> err "invalid number");
      while
        match peek () with
        | Some c -> c >= '0' && c <= '9'
        | None -> false
      do
        incr pos
      done
    end;
    (match peek () with
     | Some ('e' | 'E') ->
         is_float := true;
         incr pos;
         (match peek () with
          | Some ('+' | '-') -> incr pos
          | _ -> ());
         (match peek () with
          | Some c when c >= '0' && c <= '9' -> ()
          | _ -> err "invalid number");
         while
           match peek () with
           | Some c -> c >= '0' && c <= '9'
           | None -> false
         do
           incr pos
         done
     | _ -> ());
    let text = String.sub input start (!pos - start) in
    if !is_float then Jfloat (float_of_string text)
    else
      match Int64.of_string_opt text with
      | Some value -> Jint value
      | None -> Jfloat (float_of_string text)
  in
  let rec parse_value () =
    skip_ws ();
    match peek () with
    | None -> err "EOF while parsing a value"
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then begin
          incr pos;
          Jobject []
        end
        else
          let rec members acc =
            skip_ws ();
            (match peek () with
             | Some '"' -> ()
             | _ -> err "key must be a string");
            let key = parse_string () in
            skip_ws ();
            (match peek () with
             | Some ':' -> incr pos
             | _ -> err "expected `:`");
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                members ((key, value) :: acc)
            | Some '}' ->
                incr pos;
                Jobject (List.rev ((key, value) :: acc))
            | _ -> err "expected `,` or `}`"
          in
          members []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then begin
          incr pos;
          Jarray []
        end
        else
          let rec elements acc =
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                elements (value :: acc)
            | Some ']' ->
                incr pos;
                Jarray (List.rev (value :: acc))
            | _ -> err "expected `,` or `]`"
          in
          elements []
    | Some '"' -> Jstring (parse_string ())
    | Some 't' -> expect_literal "true" (Jbool true)
    | Some 'f' -> expect_literal "false" (Jbool false)
    | Some 'n' -> expect_literal "null" Jnull
    | Some ('-' | '0' .. '9') -> parse_number ()
    | Some _ -> err "expected value"
  in
  try
    let value = parse_value () in
    skip_ws ();
    if !pos < n then json_error_at input !pos "trailing characters";
    Ok value
  with Json_error message -> Error message
let json_escape_into buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"'
let rec json_serialize_into buf = function
  | Jnull -> Buffer.add_string buf "null"
  | Jbool true -> Buffer.add_string buf "true"
  | Jbool false -> Buffer.add_string buf "false"
  | Jint value -> Buffer.add_string buf (Int64.to_string value)
  | Jfloat value ->
      if Float.is_integer value && Float.abs value < 1e15 then
        Buffer.add_string buf (Printf.sprintf "%.1f" value)
      else Buffer.add_string buf (Printf.sprintf "%g" value)
  | Jstring s -> json_escape_into buf s
  | Jarray items ->
      Buffer.add_char buf '[';
      List.iteri
        (fun i item ->
          if i > 0 then Buffer.add_char buf ',';
          json_serialize_into buf item)
        items;
      Buffer.add_char buf ']'
  | Jobject members ->
      Buffer.add_char buf '{';
      List.iteri
        (fun i (key, value) ->
          if i > 0 then Buffer.add_char buf ',';
          json_escape_into buf key;
          Buffer.add_char buf ':';
          json_serialize_into buf value)
        members;
      Buffer.add_char buf '}'
let json_to_string value =
  let buf = Buffer.create 256 in
  json_serialize_into buf value;
  Buffer.contents buf

(* ---- typed decoding helpers (serde derive surface) ---- *)
(* First unknown field path collected by serde_ignored, if the
   document is being decoded through deserialize_document. *)
type decode_context = {
  mutable first_unknown : string option;
  collect_unknown : bool;
  allow_metadata : bool;
}
let plain_context =
  { first_unknown = None; collect_unknown = false; allow_metadata = false }
let document_context ~allow_metadata =
  { first_unknown = None; collect_unknown = true; allow_metadata }
let note_unknown ctx path =
  if ctx.collect_unknown && ctx.first_unknown = None then
    if not (ctx.allow_metadata && path = "metadata") then
      ctx.first_unknown <- Some path
let join_path prefix key =
  if prefix = "" then key else prefix ^ "." ^ key
let type_name = function
  | Jnull -> "null"
  | Jbool _ -> "boolean"
  | Jint _ | Jfloat _ -> "number"
  | Jstring _ -> "string"
  | Jarray _ -> "sequence"
  | Jobject _ -> "map"
let invalid_type expected value =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (type_name value)
       expected)
let as_object = function
  | Jobject members -> Ok members
  | value -> invalid_type "struct" value
let as_bool = function
  | Jbool value -> Ok value
  | value -> invalid_type "a boolean" value
let as_string = function
  | Jstring value -> Ok value
  | value -> invalid_type "a string" value
let as_array = function
  | Jarray items -> Ok items
  | value -> invalid_type "a sequence" value
let as_u16 = function
  | Jint value when value >= 0L && value <= 65535L ->
      Ok (Int64.to_int value)
  | value -> invalid_type "u16" value
let as_u64 = function
  | Jint value when value >= 0L -> Ok value
  | value -> invalid_type "u64" value
let ( >>= ) result f =
  match result with Ok value -> f value | Error _ as e -> e
let map_result f items =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | item :: rest -> (
        match f item with
        | Ok value -> go (value :: acc) rest
        | Error _ as e -> e)
  in
  go [] items
let string_list value =
  as_array value >>= fun items -> map_result as_string items
let option_of decode = function
  | Jnull -> Ok None
  | value -> decode value >>= fun decoded -> Ok (Some decoded)
(* Fold one typed object in document order.  Known fields decode
   through [field]; duplicates of a known field are serde's
   duplicate-field error; unknown fields either error at once
   (deny_unknown_fields) or are noted for serde_ignored. *)
let fold_object ctx ~path ~deny_unknown ~known ~field members =
  let seen = ref [] in
  let rec go = function
    | [] -> Ok ()
    | (key, value) :: rest ->
        if List.mem key known then
          if List.mem key !seen then
            Error (Printf.sprintf "duplicate field `%s`" key)
          else begin
            seen := key :: !seen;
            match field key value with
            | Ok () -> go rest
            | Error _ as e -> e
          end
        else if deny_unknown then
          Error
            (Printf.sprintf "unknown field `%s`, expected one of %s" key
               (String.concat ", "
                  (List.map (fun name -> "`" ^ name ^ "`") known)))
        else begin
          note_unknown ctx (join_path path key);
          go rest
        end
  in
  go members

(* ---- config.rs / state.rs / network-policy-types shapes ---- *)
type network_mode = Limited | Full
let network_mode_name = function Limited -> "limited" | Full -> "full"
let network_mode_of_string = function
  | "limited" -> Ok Limited
  | "full" -> Ok Full
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `limited` or `full`" other)
let allows_method mode method_ =
  match mode with
  | Full -> true
  | Limited -> List.mem method_ [ "GET"; "HEAD"; "OPTIONS" ]
type domain_permission = Perm_none | Perm_allow | Perm_deny
let domain_permission_name = function
  | Perm_none -> "none"
  | Perm_allow -> "allow"
  | Perm_deny -> "deny"
let domain_permission_rank = function
  | Perm_none -> 0
  | Perm_allow -> 1
  | Perm_deny -> 2
type domain_entry = {
  entry_pattern : string;
  entry_permission : domain_permission;
}
(* NetworkDomainPermissions::effective_entries: duplicate
   patterns resolve by precedence (deny > allow > none),
   preserving first-seen order. *)
let effective_entries entries =
  let order = ref [] in
  let effective = ref [] in
  List.iter
    (fun entry ->
      match List.assoc_opt entry.entry_pattern !effective with
      | None ->
          order := entry.entry_pattern :: !order;
          effective :=
            (entry.entry_pattern, entry.entry_permission) :: !effective
      | Some current ->
          if
            domain_permission_rank entry.entry_permission
            > domain_permission_rank current
          then
            effective :=
              List.map
                (fun (pattern, permission) ->
                  if pattern = entry.entry_pattern then
                    (pattern, entry.entry_permission)
                  else (pattern, permission))
                !effective)
    entries;
  List.rev_map
    (fun pattern ->
      { entry_pattern = pattern;
        entry_permission = List.assoc pattern !effective })
    !order
type unix_socket_permission = Sock_allow | Sock_deny
type mitm_ca_config = {
  ca_certificate_file : string;
  ca_private_key_file : string;
}
type credential_auth_method = Auth_bearer | Auth_token | Auth_basic | Auth_header
let credential_auth_method_name = function
  | Auth_bearer -> "bearer"
  | Auth_token -> "token"
  | Auth_basic -> "basic"
  | Auth_header -> "header"
type credential_provider_config = {
  provider_env : string list;
  provider_patterns : string list;
  provider_url_prefixes : string list;
  provider_url_prefix_from_env : string option;
  provider_auth : credential_auth_method list;
  provider_header : string option;
  provider_prefix : string option;
}
let default_credential_provider =
  { provider_env = []; provider_patterns = [];
    provider_url_prefixes = []; provider_url_prefix_from_env = None;
    provider_auth = []; provider_header = None; provider_prefix = None }
(* MitmHookConfig and its match/actions shapes (mitm_hook.rs);
   nested body/substitution/sigv4/injected-header objects keep
   their typed key sets so serde_ignored still sees unknown
   fields at every level, with values carried as JSON. *)
type mitm_hook_config = {
  hook_host : string;
  hook_schemes : string list;
  hook_ports : int list;
  hook_methods : string list;
  hook_path_prefixes : string list;
  hook_query : (string * string list) list;
  hook_headers : (string * string list) list;
  hook_body : json option;
  hook_body_secret_substitution : json option;
  hook_aws_sigv4 : json option;
  hook_strip_request_headers : string list;
  hook_inject_request_headers : json list;
}
type network_proxy_config = {
  cfg_enabled : bool;
  cfg_proxy_url : string;
  cfg_enable_socks5 : bool;
  cfg_transparent_tcp : bool;
  cfg_socks_url : string;
  cfg_enable_socks5_udp : bool;
  cfg_allow_upstream_proxy : bool;
  cfg_dangerously_allow_non_loopback_proxy : bool;
  cfg_dangerously_allow_all_unix_sockets : bool option;
  cfg_mode : network_mode;
  cfg_domains : domain_entry list option;
  cfg_review_domains : string list;
  cfg_unix_sockets : (string * unix_socket_permission) list option;
  cfg_allow_local_binding : bool option;
  cfg_mitm : bool;
  cfg_mitm_ca : mitm_ca_config option;
  cfg_credential_broker : bool;
  cfg_credential_broker_enabled_mitm : bool;
  cfg_credential_providers : (string * credential_provider_config) list;
  cfg_credential_broker_openai_host : string option;
  (* CredentialBrokerContext (destination hints): not carried
     by the standalone document, but part of the retained
     broker-cache projection upstream. *)
  cfg_credential_broker_context : (string * string) list;
  cfg_dangerously_allow_plaintext_credential_injection : bool;
  cfg_mitm_hooks : mitm_hook_config list;
}
let default_proxy_url = "http://127.0.0.1:3128"
let default_socks_url = "http://127.0.0.1:8081"
let default_network_proxy_config =
  { cfg_enabled = false; cfg_proxy_url = default_proxy_url;
    cfg_enable_socks5 = true; cfg_transparent_tcp = false;
    cfg_socks_url = default_socks_url; cfg_enable_socks5_udp = true;
    cfg_allow_upstream_proxy = true;
    cfg_dangerously_allow_non_loopback_proxy = false;
    cfg_dangerously_allow_all_unix_sockets = None; cfg_mode = Full;
    cfg_domains = None; cfg_review_domains = [];
    cfg_unix_sockets = None; cfg_allow_local_binding = None;
    cfg_mitm = false; cfg_mitm_ca = None; cfg_credential_broker = false;
    cfg_credential_broker_enabled_mitm = false;
    cfg_credential_providers = [];
    cfg_credential_broker_openai_host = None;
    cfg_credential_broker_context = [];
    cfg_dangerously_allow_plaintext_credential_injection = false;
    cfg_mitm_hooks = [] }
let allow_local_binding config =
  Option.value config.cfg_allow_local_binding ~default:false
let domain_entries_of config permission =
  match config.cfg_domains with
  | None -> None
  | Some entries ->
      let selected =
        List.filter_map
          (fun entry ->
            if entry.entry_permission = permission then
              Some entry.entry_pattern
            else None)
          (effective_entries entries)
      in
      if selected = [] then None else Some selected
let allowed_domains config = domain_entries_of config Perm_allow
let denied_domains config = domain_entries_of config Perm_deny
let allow_unix_sockets config =
  match config.cfg_unix_sockets with
  | None -> []
  | Some entries ->
      List.filter_map
        (fun (path, permission) ->
          if permission = Sock_allow then Some path else None)
        entries
(* config.rs set_credential_broker_enabled, as in
   Codex_proxy_config_dial_policy but over the full shape. *)
let set_credential_broker_enabled config enabled =
  let config = { config with cfg_credential_broker = enabled } in
  if enabled then
    { config with
      cfg_credential_broker_enabled_mitm =
        config.cfg_credential_broker_enabled_mitm || not config.cfg_mitm;
      cfg_mitm = true }
  else if config.cfg_credential_broker_enabled_mitm then
    { config with
      cfg_mitm =
        config.cfg_mitm_hooks <> [] || config.cfg_mitm_ca <> None;
      cfg_credential_broker_enabled_mitm = false }
  else config
type network_proxy_constraints = {
  constraint_enabled : bool option;
  constraint_mode : network_mode option;
  constraint_allow_upstream_proxy : bool option;
  constraint_dangerously_allow_non_loopback_proxy : bool option;
  constraint_dangerously_allow_all_unix_sockets : bool option;
  constraint_allowed_domains : string list option;
  constraint_allowlist_expansion_enabled : bool option;
  constraint_denied_domains : string list option;
  constraint_denylist_expansion_enabled : bool option;
  constraint_allow_unix_sockets : string list option;
  constraint_allow_local_binding : bool option;
}
let default_constraints =
  { constraint_enabled = None; constraint_mode = None;
    constraint_allow_upstream_proxy = None;
    constraint_dangerously_allow_non_loopback_proxy = None;
    constraint_dangerously_allow_all_unix_sockets = None;
    constraint_allowed_domains = None;
    constraint_allowlist_expansion_enabled = None;
    constraint_denied_domains = None;
    constraint_denylist_expansion_enabled = None;
    constraint_allow_unix_sockets = None;
    constraint_allow_local_binding = None }

(* ---- decoding: domains / unix sockets / providers / hooks ---- *)
let sorted_map_entries members =
  (* BTreeMap deserialize: duplicate keys, last wins; iteration
     order is sorted by key. *)
  let table = ref [] in
  List.iter
    (fun (key, value) ->
      table :=
        (key, value)
        :: List.filter (fun (existing, _) -> existing <> key) !table)
    members;
  List.sort (fun (a, _) (b, _) -> String.compare a b) !table
let domain_permission_of_string = function
  | "none" -> Ok Perm_none
  | "allow" -> Ok Perm_allow
  | "deny" -> Ok Perm_deny
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `none`, `allow`, \
            `deny`"
           other)
let decode_domains value =
  option_of
    (fun value ->
      as_object value >>= fun members ->
      map_result
        (fun (pattern, permission) ->
          as_string permission >>= domain_permission_of_string
          >>= fun permission ->
          Ok { entry_pattern = pattern; entry_permission = permission })
        (sorted_map_entries members))
    value
let decode_unix_sockets value =
  option_of
    (fun value ->
      as_object value >>= fun members ->
      map_result
        (fun (path, permission) ->
          as_string permission >>= fun permission ->
          match permission with
          | "allow" -> Ok (path, Sock_allow)
          | "deny" -> Ok (path, Sock_deny)
          | other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `allow` or `deny`"
                   other))
        (sorted_map_entries members))
    value
let decode_mitm_ca ctx ~path value =
  option_of
    (fun value ->
      as_object value >>= fun members ->
      let certificate = ref None and key = ref None in
      fold_object ctx ~path ~deny_unknown:true
        ~known:[ "certificate_file"; "private_key_file" ]
        ~field:(fun name value ->
          as_string value >>= fun text ->
          (if name = "certificate_file" then certificate := Some text
           else key := Some text);
          Ok ())
        members
      >>= fun () ->
      match (!certificate, !key) with
      | Some ca_certificate_file, Some ca_private_key_file ->
          Ok { ca_certificate_file; ca_private_key_file }
      | None, _ -> Error "missing field `certificate_file`"
      | _, None -> Error "missing field `private_key_file`")
    value
let decode_credential_provider ctx ~path value =
  as_object value >>= fun members ->
  let provider = ref default_credential_provider in
  fold_object ctx ~path ~deny_unknown:true
    ~known:
      [ "env"; "patterns"; "url_prefixes"; "url_prefix_from_env";
        "auth"; "header"; "prefix" ]
    ~field:(fun name value ->
      match name with
      | "env" ->
          string_list value >>= fun items ->
          provider := { !provider with provider_env = items };
          Ok ()
      | "patterns" ->
          string_list value >>= fun items ->
          provider := { !provider with provider_patterns = items };
          Ok ()
      | "url_prefixes" ->
          string_list value >>= fun items ->
          provider := { !provider with provider_url_prefixes = items };
          Ok ()
      | "url_prefix_from_env" ->
          option_of as_string value >>= fun item ->
          provider :=
            { !provider with provider_url_prefix_from_env = item };
          Ok ()
      | "auth" ->
          as_array value >>= fun items ->
          map_result
            (fun item ->
              as_string item >>= function
              | "bearer" -> Ok Auth_bearer
              | "token" -> Ok Auth_token
              | "basic" -> Ok Auth_basic
              | "header" -> Ok Auth_header
              | other ->
                  Error
                    (Printf.sprintf
                       "unknown variant `%s`, expected one of \
                        `bearer`, `token`, `basic`, `header`"
                       other))
            items
          >>= fun methods ->
          provider := { !provider with provider_auth = methods };
          Ok ()
      | "header" ->
          option_of as_string value >>= fun item ->
          provider := { !provider with provider_header = item };
          Ok ()
      | _ ->
          option_of as_string value >>= fun item ->
          provider := { !provider with provider_prefix = item };
          Ok ())
    members
  >>= fun () -> Ok !provider
let decode_credential_providers ctx ~path value =
  as_object value >>= fun members ->
  map_result
    (fun (name, provider) ->
      decode_credential_provider ctx
        ~path:(join_path path name) provider
      >>= fun provider -> Ok (name, provider))
    (sorted_map_entries members)
(* Nested hook objects without deny_unknown_fields: unknown keys
   are noted for serde_ignored, known keys type-check. *)
let decode_nested_object ctx ~path ~known value =
  option_of
    (fun value ->
      as_object value >>= fun members ->
      fold_object ctx ~path ~deny_unknown:false ~known
        ~field:(fun _ _ -> Ok ())
        members
      >>= fun () -> Ok value)
    value
let decode_string_map value =
  as_object value >>= fun members ->
  map_result
    (fun (key, items) ->
      string_list items >>= fun items -> Ok (key, items))
    (sorted_map_entries members)
let decode_mitm_hook ctx ~path value =
  as_object value >>= fun members ->
  let host = ref None in
  let schemes = ref [] and ports = ref [] and methods = ref [] in
  let path_prefixes = ref [] and query = ref [] and headers = ref [] in
  let body = ref None and substitution = ref None in
  let sigv4 = ref None and strip = ref [] and inject = ref [] in
  fold_object ctx ~path ~deny_unknown:false
    ~known:[ "host"; "match"; "actions" ]
    ~field:(fun name value ->
      match name with
      | "host" ->
          as_string value >>= fun text ->
          host := Some text;
          Ok ()
      | "match" ->
          as_object value >>= fun members ->
          fold_object ctx ~path:(join_path path "match")
            ~deny_unknown:false
            ~known:
              [ "schemes"; "ports"; "methods"; "path_prefixes";
                "query"; "headers"; "body" ]
            ~field:(fun name value ->
              match name with
              | "schemes" ->
                  string_list value >>= fun items ->
                  schemes := items;
                  Ok ()
              | "ports" ->
                  as_array value >>= fun items ->
                  map_result as_u16 items >>= fun items ->
                  ports := items;
                  Ok ()
              | "methods" ->
                  string_list value >>= fun items ->
                  methods := items;
                  Ok ()
              | "path_prefixes" ->
                  string_list value >>= fun items ->
                  path_prefixes := items;
                  Ok ()
              | "query" ->
                  decode_string_map value >>= fun items ->
                  query := items;
                  Ok ()
              | "headers" ->
                  decode_string_map value >>= fun items ->
                  headers := items;
                  Ok ()
              | _ ->
                  (* MitmHookBodyConfig is a transparent
                     serde_json::Value: any shape, no unknown
                     fields for serde_ignored to collect. *)
                  body := Some value;
                  Ok ())
            members
      | _ ->
          as_object value >>= fun members ->
          fold_object ctx ~path:(join_path path "actions")
            ~deny_unknown:false
            ~known:
              [ "body_secret_substitution"; "aws_sigv4";
                "strip_request_headers"; "inject_request_headers" ]
            ~field:(fun name value ->
              match name with
              | "body_secret_substitution" ->
                  decode_nested_object ctx
                    ~path:(join_path path "actions.body_secret_substitution")
                    ~known:[ "replacements"; "port"; "max_body_bytes" ]
                    value
                  >>= fun item ->
                  substitution := item;
                  Ok ()
              | "aws_sigv4" ->
                  decode_nested_object ctx
                    ~path:(join_path path "actions.aws_sigv4")
                    ~known:
                      [ "placeholder_access_key_id"; "region";
                        "service"; "access_key_id";
                        "secret_access_key"; "session_token"; "port";
                        "max_body_bytes" ]
                    value
                  >>= fun item ->
                  sigv4 := item;
                  Ok ()
              | "strip_request_headers" ->
                  string_list value >>= fun items ->
                  strip := items;
                  Ok ()
              | _ ->
                  as_array value >>= fun items ->
                  map_result
                    (fun item ->
                      decode_nested_object ctx
                        ~path:
                          (join_path path
                             "actions.inject_request_headers")
                        ~known:
                          [ "placeholder"; "name";
                            "secret_env_var"; "secret_file";
                            "prefix" ]
                        (match item with
                         | Jnull -> Jobject []
                         | other -> other)
                      >>= fun _ -> Ok item)
                    items
                  >>= fun items ->
                  inject := items;
                  Ok ())
            members)
    members
  >>= fun () ->
  (* #[serde(default)] container: a missing host is "". *)
  let hook_host = Option.value !host ~default:"" in
  Ok
    (let hook_host = hook_host in
      { hook_host; hook_schemes = !schemes; hook_ports = !ports;
          hook_methods = !methods; hook_path_prefixes = !path_prefixes;
          hook_query = !query; hook_headers = !headers;
          hook_body = !body;
          hook_body_secret_substitution = !substitution;
          hook_aws_sigv4 = !sigv4;
          hook_strip_request_headers = !strip;
          hook_inject_request_headers = !inject })
let config_known_fields =
  [ "enabled"; "proxy_url"; "enable_socks5"; "transparent_tcp";
    "socks_url"; "enable_socks5_udp"; "allow_upstream_proxy";
    "dangerously_allow_non_loopback_proxy";
    "dangerously_allow_all_unix_sockets"; "mode"; "domains";
    "unix_sockets"; "allow_local_binding"; "mitm"; "mitm_ca";
    "credential_broker"; "credential_providers";
    "dangerously_allow_plaintext_credential_injection"; "mitm_hooks" ]
(* NetworkProxyConfig Deserialize: #[serde(default,
   deny_unknown_fields)] over struct defaults, so a missing
   field takes the Default impl value (enable_socks5 = true,
   allow_upstream_proxy = true, ...), not the field-type
   default. *)
let decode_network_proxy_config ctx ~path value =
  as_object value >>= fun members ->
  let config = ref default_network_proxy_config in
  let set_bool update value =
    as_bool value >>= fun flag ->
    config := update !config flag;
    Ok ()
  in
  fold_object ctx ~path ~deny_unknown:true ~known:config_known_fields
    ~field:(fun name value ->
      match name with
      | "enabled" ->
          set_bool (fun c v -> { c with cfg_enabled = v }) value
      | "proxy_url" ->
          as_string value >>= fun text ->
          config := { !config with cfg_proxy_url = text };
          Ok ()
      | "enable_socks5" ->
          set_bool (fun c v -> { c with cfg_enable_socks5 = v }) value
      | "transparent_tcp" ->
          set_bool (fun c v -> { c with cfg_transparent_tcp = v }) value
      | "socks_url" ->
          as_string value >>= fun text ->
          config := { !config with cfg_socks_url = text };
          Ok ()
      | "enable_socks5_udp" ->
          set_bool (fun c v -> { c with cfg_enable_socks5_udp = v }) value
      | "allow_upstream_proxy" ->
          set_bool (fun c v -> { c with cfg_allow_upstream_proxy = v })
            value
      | "dangerously_allow_non_loopback_proxy" ->
          set_bool
            (fun c v ->
              { c with cfg_dangerously_allow_non_loopback_proxy = v })
            value
      | "dangerously_allow_all_unix_sockets" ->
          option_of as_bool value >>= fun flag ->
          config :=
            { !config with
              cfg_dangerously_allow_all_unix_sockets = flag };
          Ok ()
      | "mode" ->
          as_string value >>= network_mode_of_string >>= fun mode ->
          config := { !config with cfg_mode = mode };
          Ok ()
      | "domains" ->
          decode_domains value >>= fun domains ->
          config := { !config with cfg_domains = domains };
          Ok ()
      | "unix_sockets" ->
          decode_unix_sockets value >>= fun sockets ->
          config := { !config with cfg_unix_sockets = sockets };
          Ok ()
      | "allow_local_binding" ->
          option_of as_bool value >>= fun flag ->
          config := { !config with cfg_allow_local_binding = flag };
          Ok ()
      | "mitm" -> set_bool (fun c v -> { c with cfg_mitm = v }) value
      | "mitm_ca" ->
          decode_mitm_ca ctx ~path:(join_path path "mitm_ca") value
          >>= fun ca ->
          config := { !config with cfg_mitm_ca = ca };
          Ok ()
      | "credential_broker" ->
          set_bool (fun c v -> { c with cfg_credential_broker = v }) value
      | "credential_providers" ->
          decode_credential_providers ctx
            ~path:(join_path path "credential_providers") value
          >>= fun providers ->
          config := { !config with cfg_credential_providers = providers };
          Ok ()
      | "dangerously_allow_plaintext_credential_injection" ->
          set_bool
            (fun c v ->
              { c with
                cfg_dangerously_allow_plaintext_credential_injection =
                  v })
            value
      | _ ->
          as_array value >>= fun items ->
          map_result
            (fun (index, item) ->
              decode_mitm_hook ctx
                ~path:
                  (join_path path
                     (Printf.sprintf "mitm_hooks.%d" index))
                item)
            (List.mapi (fun index item -> (index, item)) items)
          >>= fun hooks ->
          config := { !config with cfg_mitm_hooks = hooks };
          Ok ())
    members
  >>= fun () -> Ok !config
let constraints_known_fields =
  [ "enabled"; "mode"; "allow_upstream_proxy";
    "dangerously_allow_non_loopback_proxy";
    "dangerously_allow_all_unix_sockets"; "allowed_domains";
    "allowlist_expansion_enabled"; "denied_domains";
    "denylist_expansion_enabled"; "allow_unix_sockets";
    "allow_local_binding" ]
(* NetworkProxyConstraints Deserialize: every field Option,
   missing or null is None; no deny_unknown_fields, so unknown
   keys only surface through deserialize_document. *)
let decode_constraints ctx ~path value =
  as_object value >>= fun members ->
  let constraints = ref default_constraints in
  fold_object ctx ~path ~deny_unknown:false
    ~known:constraints_known_fields
    ~field:(fun name value ->
      let set_bool update =
        option_of as_bool value >>= fun flag ->
        constraints := update !constraints flag;
        Ok ()
      in
      let set_list update =
        option_of string_list value >>= fun items ->
        constraints := update !constraints items;
        Ok ()
      in
      match name with
      | "enabled" ->
          set_bool (fun c v -> { c with constraint_enabled = v })
      | "mode" ->
          option_of
            (fun value -> as_string value >>= network_mode_of_string)
            value
          >>= fun mode ->
          constraints := { !constraints with constraint_mode = mode };
          Ok ()
      | "allow_upstream_proxy" ->
          set_bool
            (fun c v -> { c with constraint_allow_upstream_proxy = v })
      | "dangerously_allow_non_loopback_proxy" ->
          set_bool
            (fun c v ->
              { c with
                constraint_dangerously_allow_non_loopback_proxy = v })
      | "dangerously_allow_all_unix_sockets" ->
          set_bool
            (fun c v ->
              { c with
                constraint_dangerously_allow_all_unix_sockets = v })
      | "allowed_domains" ->
          set_list (fun c v -> { c with constraint_allowed_domains = v })
      | "allowlist_expansion_enabled" ->
          set_bool
            (fun c v ->
              { c with constraint_allowlist_expansion_enabled = v })
      | "denied_domains" ->
          set_list (fun c v -> { c with constraint_denied_domains = v })
      | "denylist_expansion_enabled" ->
          set_bool
            (fun c v ->
              { c with constraint_denylist_expansion_enabled = v })
      | "allow_unix_sockets" ->
          set_list
            (fun c v -> { c with constraint_allow_unix_sockets = v })
      | _ ->
          set_bool
            (fun c v -> { c with constraint_allow_local_binding = v }))
    members
  >>= fun () -> Ok !constraints

(* ---- encoding (Serialize shapes) ---- *)
let json_of_bool value = Jbool value
let json_of_string value = Jstring value
let json_of_string_list items = Jarray (List.map json_of_string items)
let json_of_option encode = function
  | None -> Jnull
  | Some value -> encode value
let json_of_domains = function
  | None -> Jnull
  | Some entries ->
      Jobject
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map
              (fun entry ->
                ( entry.entry_pattern,
                  Jstring (domain_permission_name entry.entry_permission)
                ))
              (effective_entries entries)))
let json_of_unix_sockets = function
  | None -> Jnull
  | Some entries ->
      Jobject
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map
              (fun (path, permission) ->
                ( path,
                  Jstring
                    (match permission with
                     | Sock_allow -> "allow"
                     | Sock_deny -> "deny") ))
              entries))
let json_of_credential_provider provider =
  let members =
    [ ("env", json_of_string_list provider.provider_env);
      ("patterns", json_of_string_list provider.provider_patterns);
      ( "url_prefixes",
        json_of_string_list provider.provider_url_prefixes ) ]
  in
  let members =
    match provider.provider_url_prefix_from_env with
    | None -> members
    | Some value -> members @ [ ("url_prefix_from_env", Jstring value) ]
  in
  let members =
    members
    @ [ ( "auth",
          Jarray
            (List.map
               (fun method_ ->
                 Jstring (credential_auth_method_name method_))
               provider.provider_auth) ) ]
  in
  let members =
    match provider.provider_header with
    | None -> members
    | Some value -> members @ [ ("header", Jstring value) ]
  in
  let members =
    match provider.provider_prefix with
    | None -> members
    | Some value -> members @ [ ("prefix", Jstring value) ]
  in
  Jobject members
let json_of_string_map entries =
  Jobject
    (List.map
       (fun (key, items) -> (key, json_of_string_list items))
       entries)
let json_of_mitm_hook hook =
  Jobject
    [ ("host", Jstring hook.hook_host);
      ( "match",
        Jobject
          [ ("schemes", json_of_string_list hook.hook_schemes);
            ( "ports",
              Jarray
                (List.map (fun port -> Jint (Int64.of_int port))
                   hook.hook_ports) );
            ("methods", json_of_string_list hook.hook_methods);
            ( "path_prefixes",
              json_of_string_list hook.hook_path_prefixes );
            ("query", json_of_string_map hook.hook_query);
            ("headers", json_of_string_map hook.hook_headers);
            ("body", json_of_option (fun value -> value) hook.hook_body)
          ] );
      ( "actions",
        Jobject
          [ ( "body_secret_substitution",
              json_of_option (fun value -> value)
                hook.hook_body_secret_substitution );
            ( "aws_sigv4",
              json_of_option (fun value -> value) hook.hook_aws_sigv4 );
            ( "strip_request_headers",
              json_of_string_list hook.hook_strip_request_headers );
            ( "inject_request_headers",
              Jarray hook.hook_inject_request_headers ) ] ) ]
(* NetworkProxyConfig Serialize, declaration order with the
   skip_serializing_if arms; review_domains and the other
   #[serde(skip)] fields never serialize. *)
let json_of_network_proxy_config config =
  let members =
    [ ("enabled", Jbool config.cfg_enabled);
      ("proxy_url", Jstring config.cfg_proxy_url);
      ("enable_socks5", Jbool config.cfg_enable_socks5) ]
  in
  let members =
    if config.cfg_transparent_tcp then
      members @ [ ("transparent_tcp", Jbool true) ]
    else members
  in
  let members =
    members
    @ [ ("socks_url", Jstring config.cfg_socks_url);
        ("enable_socks5_udp", Jbool config.cfg_enable_socks5_udp);
        ("allow_upstream_proxy", Jbool config.cfg_allow_upstream_proxy);
        ( "dangerously_allow_non_loopback_proxy",
          Jbool config.cfg_dangerously_allow_non_loopback_proxy ) ]
  in
  let members =
    match config.cfg_dangerously_allow_all_unix_sockets with
    | None -> members
    | Some value ->
        members
        @ [ ("dangerously_allow_all_unix_sockets", Jbool value) ]
  in
  let members =
    members
    @ [ ("mode", Jstring (network_mode_name config.cfg_mode));
        ("domains", json_of_domains config.cfg_domains);
        ("unix_sockets", json_of_unix_sockets config.cfg_unix_sockets) ]
  in
  let members =
    match config.cfg_allow_local_binding with
    | None -> members
    | Some value -> members @ [ ("allow_local_binding", Jbool value) ]
  in
  let members = members @ [ ("mitm", Jbool config.cfg_mitm) ] in
  let members =
    match config.cfg_mitm_ca with
    | None -> members
    | Some ca ->
        members
        @ [ ( "mitm_ca",
              Jobject
                [ ("certificate_file", Jstring ca.ca_certificate_file);
                  ("private_key_file", Jstring ca.ca_private_key_file)
                ] ) ]
  in
  let members =
    members @ [ ("credential_broker", Jbool config.cfg_credential_broker) ]
  in
  let members =
    if config.cfg_credential_providers = [] then members
    else
      members
      @ [ ( "credential_providers",
            Jobject
              (List.map
                 (fun (name, provider) ->
                   (name, json_of_credential_provider provider))
                 config.cfg_credential_providers) ) ]
  in
  Jobject
    (members
    @ [ ( "dangerously_allow_plaintext_credential_injection",
          Jbool
            config.cfg_dangerously_allow_plaintext_credential_injection );
        ( "mitm_hooks",
          Jarray (List.map json_of_mitm_hook config.cfg_mitm_hooks) ) ])
let json_of_constraints constraints =
  Jobject
    [ ("enabled", json_of_option json_of_bool constraints.constraint_enabled);
      ( "mode",
        json_of_option
          (fun mode -> Jstring (network_mode_name mode))
          constraints.constraint_mode );
      ( "allow_upstream_proxy",
        json_of_option json_of_bool
          constraints.constraint_allow_upstream_proxy );
      ( "dangerously_allow_non_loopback_proxy",
        json_of_option json_of_bool
          constraints.constraint_dangerously_allow_non_loopback_proxy );
      ( "dangerously_allow_all_unix_sockets",
        json_of_option json_of_bool
          constraints.constraint_dangerously_allow_all_unix_sockets );
      ( "allowed_domains",
        json_of_option json_of_string_list
          constraints.constraint_allowed_domains );
      ( "allowlist_expansion_enabled",
        json_of_option json_of_bool
          constraints.constraint_allowlist_expansion_enabled );
      ( "denied_domains",
        json_of_option json_of_string_list
          constraints.constraint_denied_domains );
      ( "denylist_expansion_enabled",
        json_of_option json_of_bool
          constraints.constraint_denylist_expansion_enabled );
      ( "allow_unix_sockets",
        json_of_option json_of_string_list
          constraints.constraint_allow_unix_sockets );
      ( "allow_local_binding",
        json_of_option json_of_bool
          constraints.constraint_allow_local_binding ) ]

(* ---- config/standalone.rs ---- *)
type static_network_proxy_config = {
  static_network : network_proxy_config;
  static_constraints : network_proxy_constraints;
}
let normalize_static config =
  let network = config.static_network in
  { config with
    static_network =
      { network with
        cfg_mitm =
          network.cfg_mitm || network.cfg_mode = Limited
          || network.cfg_mitm_hooks <> [] } }
(* deserialize_document: serde_ignored collects the first
   unknown field path; only top-level metadata is extensible
   when allow_metadata.  A decode error anywhere in the typed
   document surfaces before the unknown-field error. *)
let deserialize_document ~allow_metadata ~require_constraints bytes =
  json_parse bytes >>= fun document ->
  let ctx = document_context ~allow_metadata in
  as_object document >>= fun members ->
  let network = ref None and constraints = ref None in
  fold_object ctx ~path:"" ~deny_unknown:false
    ~known:[ "network"; "constraints" ]
    ~field:(fun name value ->
      if name = "network" then
        decode_network_proxy_config ctx ~path:"network" value
        >>= fun decoded ->
        network := Some decoded;
        Ok ()
      else
        decode_constraints ctx ~path:"constraints" value
        >>= fun decoded ->
        constraints := Some decoded;
        Ok ())
    members
  >>= fun () ->
  match !network with
  | None -> Error "missing field `network`"
  | Some network -> (
      match (!constraints, require_constraints) with
      | None, true -> Error "missing field `constraints`"
      | _ -> (
          match ctx.first_unknown with
          | Some path -> Error ("unknown field: " ^ path)
          | None ->
              Ok
                { static_network = network;
                  static_constraints =
                    Option.value !constraints
                      ~default:default_constraints }))
(* StaticNetworkProxyConfig Deserialize (metadata allowed,
   constraints optional) + from_slice normalize. *)
let static_config_deserialize bytes =
  deserialize_document ~allow_metadata:true ~require_constraints:false
    bytes
let from_slice bytes =
  static_config_deserialize bytes >>= fun config ->
  Ok (normalize_static config)
(* from_slice_strict: explicit constraints required, metadata
   not extensible, trailing data rejected by deserializer.end
   (the JSON parser's trailing-characters arm). *)
let from_slice_strict bytes =
  deserialize_document ~allow_metadata:false ~require_constraints:true
    bytes
  >>= fun config -> Ok (normalize_static config)
let json_of_static_config config =
  Jobject
    [ ("network", json_of_network_proxy_config config.static_network);
      ("constraints", json_of_constraints config.static_constraints) ]
(* Conversion into the round-7 constraint-validation shapes. *)
let policy_config_of config =
  { Ups.policy_enabled = config.cfg_enabled;
    Ups.policy_mode =
      (match config.cfg_mode with
       | Limited -> Ups.Network_limited
       | Full -> Ups.Network_full);
    Ups.policy_allow_upstream_proxy = config.cfg_allow_upstream_proxy;
    Ups.policy_dangerously_allow_non_loopback_proxy =
      config.cfg_dangerously_allow_non_loopback_proxy;
    Ups.policy_dangerously_allow_all_unix_sockets =
      config.cfg_dangerously_allow_all_unix_sockets;
    Ups.policy_allowed_domains =
      Option.value (allowed_domains config) ~default:[];
    Ups.policy_denied_domains =
      Option.value (denied_domains config) ~default:[];
    Ups.policy_allow_unix_sockets = allow_unix_sockets config;
    Ups.policy_allow_local_binding = allow_local_binding config;
    Ups.policy_mitm = config.cfg_mitm;
    Ups.policy_credential_broker = config.cfg_credential_broker;
    Ups.policy_transparent_tcp = config.cfg_transparent_tcp;
    Ups.policy_enable_socks5 = config.cfg_enable_socks5;
    Ups.policy_mitm_ca_present = config.cfg_mitm_ca <> None }
let policy_constraints_of constraints =
  { Ups.constraint_enabled = constraints.constraint_enabled;
    Ups.constraint_mode =
      Option.map
        (function
          | Limited -> Ups.Network_limited
          | Full -> Ups.Network_full)
        constraints.constraint_mode;
    Ups.constraint_allow_upstream_proxy =
      constraints.constraint_allow_upstream_proxy;
    Ups.constraint_dangerously_allow_non_loopback_proxy =
      constraints.constraint_dangerously_allow_non_loopback_proxy;
    Ups.constraint_dangerously_allow_all_unix_sockets =
      constraints.constraint_dangerously_allow_all_unix_sockets;
    Ups.constraint_allowed_domains =
      constraints.constraint_allowed_domains;
    Ups.constraint_allowlist_expansion_enabled =
      constraints.constraint_allowlist_expansion_enabled;
    Ups.constraint_denied_domains =
      constraints.constraint_denied_domains;
    Ups.constraint_denylist_expansion_enabled =
      constraints.constraint_denylist_expansion_enabled;
    Ups.constraint_allow_unix_sockets =
      constraints.constraint_allow_unix_sockets;
    Ups.constraint_allow_local_binding =
      constraints.constraint_allow_local_binding }
let pattern_allows managed candidate =
  Sec.domain_pattern_allows
    (Sec.parse_domain_pattern_for_constraints managed)
    (Sec.parse_domain_pattern_for_constraints candidate)
(* build_state: normalize, enabled ensure, validate against
   constraints (MITM hook validation first, inside upstream's
   validate_policy_against_constraints; injected here), then
   ConfigState::new (injected construction). *)
let build_state ~validate_mitm_hooks ~make_config_state config platform =
  let config = normalize_static config in
  if not config.static_network.cfg_enabled then
    Error "standalone network proxy requires network.enabled = true"
  else
    match validate_mitm_hooks config.static_network with
    | Error message ->
        Error
          (Ups.constraint_error_message
             (Ups.invalid_mitm_hook_configuration message))
    | Ok () -> (
        match
          Ups.validate_policy_against_constraints
            (policy_config_of config.static_network)
            (policy_constraints_of config.static_constraints)
            ~pattern_allows
        with
        | Error error -> Error (Ups.constraint_error_message error)
        | Ok () ->
            make_config_state config.static_network
              config.static_constraints platform)

(* ---- remote_config.rs ---- *)
type remote_credential_masking =
  | Masking_disabled
  | Masking_built_in_only
  | Masking_with_configured_providers
type credential_masking_config = {
  masking_enabled : bool;
  masking_providers : (string * credential_provider_config) list;
}
let default_credential_masking =
  { masking_enabled = false; masking_providers = [] }
(* CredentialMaskingConfig::deserialize_normalized: provider
   rules sent with masking off are discarded. *)
let deserialize_normalized_masking masking =
  if masking.masking_enabled then masking
  else { masking with masking_providers = [] }
let credential_masking_debug masking =
  Printf.sprintf
    "CredentialMaskingConfig { enabled: %b, \
     credential_provider_count: %d }"
    masking.masking_enabled
    (List.length masking.masking_providers)
type audit_metadata = {
  audit_conversation_id : string option;
  audit_app_version : string option;
  audit_user_account_id : string option;
  audit_auth_mode : string option;
  audit_originator : string option;
  audit_user_email : string option;
  audit_terminal_type : string option;
  audit_model : string option;
  audit_slug : string option;
}
let default_audit_metadata =
  { audit_conversation_id = None; audit_app_version = None;
    audit_user_account_id = None; audit_auth_mode = None;
    audit_originator = None; audit_user_email = None;
    audit_terminal_type = None; audit_model = None; audit_slug = None }
let audit_fields =
  [ "conversationId"; "appVersion"; "userAccountId"; "authMode";
    "originator"; "userEmail"; "terminalType"; "model"; "slug" ]
let decode_audit_metadata value =
  as_object value >>= fun members ->
  let values = Array.make 9 None in
  fold_object plain_context ~path:"" ~deny_unknown:false
    ~known:audit_fields
    ~field:(fun name value ->
      option_of as_string value >>= fun text ->
      let rec index i = function
        | [] -> ()
        | field :: _ when field = name -> values.(i) <- text
        | _ :: rest -> index (i + 1) rest
      in
      index 0 audit_fields;
      Ok ())
    members
  >>= fun () ->
  Ok
    { audit_conversation_id = values.(0);
      audit_app_version = values.(1);
      audit_user_account_id = values.(2); audit_auth_mode = values.(3);
      audit_originator = values.(4); audit_user_email = values.(5);
      audit_terminal_type = values.(6); audit_model = values.(7);
      audit_slug = values.(8) }
let json_of_audit_metadata audit =
  Jobject
    (List.map2
       (fun name value -> (name, json_of_option json_of_string value))
       audit_fields
       [ audit.audit_conversation_id; audit.audit_app_version;
         audit.audit_user_account_id; audit.audit_auth_mode;
         audit.audit_originator; audit.audit_user_email;
         audit.audit_terminal_type; audit.audit_model;
         audit.audit_slug ])
type remote_network_proxy_config = {
  remote_enabled : bool;
  remote_masking : credential_masking_config;
  remote_enable_socks5 : bool;
  remote_transparent_tcp : bool;
  remote_enable_socks5_udp : bool;
  remote_allow_upstream_proxy : bool;
  remote_dangerously_allow_all_unix_sockets : bool;
  remote_mode : network_mode;
  remote_domains : domain_entry list option;
  remote_review_domains : string list;
  remote_unix_sockets : (string * unix_socket_permission) list option;
  remote_allow_local_binding : bool;
}
(* from_effective_config: MITM, external CA, credential
   injection and hooks stay on the execution host; the refusal
   only bites when the proxy is enabled, except an external CA
   which is refused even when disabled. *)
let from_effective_config config =
  if
    config.cfg_mitm_ca <> None
    || (config.cfg_enabled
        && (config.cfg_mitm || config.cfg_credential_broker
            || config.cfg_dangerously_allow_plaintext_credential_injection
            || config.cfg_mitm_hooks <> []))
  then
    Error
      "remote exec-server network proxy does not support MITM, \
       external CAs, credential injection, or MITM hooks"
  else
    Ok
      { remote_enabled = config.cfg_enabled;
        remote_masking = default_credential_masking;
        remote_enable_socks5 = config.cfg_enable_socks5;
        remote_transparent_tcp = config.cfg_transparent_tcp;
        remote_enable_socks5_udp = config.cfg_enable_socks5_udp;
        remote_allow_upstream_proxy = config.cfg_allow_upstream_proxy;
        remote_dangerously_allow_all_unix_sockets =
          Option.value config.cfg_dangerously_allow_all_unix_sockets
            ~default:false;
        remote_mode = config.cfg_mode;
        remote_domains = config.cfg_domains;
        remote_review_domains = config.cfg_review_domains;
        remote_unix_sockets = config.cfg_unix_sockets;
        remote_allow_local_binding = allow_local_binding config }
let enable_credential_masking remote providers =
  { remote with
    remote_masking =
      { masking_enabled = true; masking_providers = providers } }
let credential_masking_enabled remote = remote.remote_masking.masking_enabled
(* into_network_proxy_config: defaults for everything the
   remote document does not carry; masking re-enables the
   broker (which forces MITM on) with the transported rules. *)
let into_network_proxy_config remote =
  let config =
    { default_network_proxy_config with
      cfg_enabled = remote.remote_enabled;
      cfg_enable_socks5 = remote.remote_enable_socks5;
      cfg_transparent_tcp = remote.remote_transparent_tcp;
      cfg_enable_socks5_udp = remote.remote_enable_socks5_udp;
      cfg_allow_upstream_proxy = remote.remote_allow_upstream_proxy;
      cfg_dangerously_allow_all_unix_sockets =
        Some remote.remote_dangerously_allow_all_unix_sockets;
      cfg_mode = remote.remote_mode;
      cfg_domains = remote.remote_domains;
      cfg_review_domains = remote.remote_review_domains;
      cfg_unix_sockets = remote.remote_unix_sockets;
      cfg_allow_local_binding = Some remote.remote_allow_local_binding }
  in
  if remote.remote_masking.masking_enabled then
    { (set_credential_broker_enabled config true) with
      cfg_credential_providers = remote.remote_masking.masking_providers }
  else config
(* Remote serde: camelCase, flattened masking, skip-if-false /
   skip-if-empty arms; plain serde, unknown fields ignored. *)
let json_of_remote_config remote =
  let members = [ ("enabled", Jbool remote.remote_enabled) ] in
  let members =
    if remote.remote_masking.masking_enabled then
      members @ [ ("credentialMasking", Jbool true) ]
    else members
  in
  let members =
    if remote.remote_masking.masking_providers = [] then members
    else
      members
      @ [ ( "credentialProviders",
            Jobject
              (List.map
                 (fun (name, provider) ->
                   (name, json_of_credential_provider provider))
                 remote.remote_masking.masking_providers) ) ]
  in
  let members =
    members @ [ ("enableSocks5", Jbool remote.remote_enable_socks5) ]
  in
  let members =
    if remote.remote_transparent_tcp then
      members @ [ ("transparentTcp", Jbool true) ]
    else members
  in
  let members =
    members
    @ [ ("enableSocks5Udp", Jbool remote.remote_enable_socks5_udp);
        ("allowUpstreamProxy", Jbool remote.remote_allow_upstream_proxy);
        ( "dangerouslyAllowAllUnixSockets",
          Jbool remote.remote_dangerously_allow_all_unix_sockets );
        ("mode", Jstring (network_mode_name remote.remote_mode));
        ("domains", json_of_domains remote.remote_domains) ]
  in
  let members =
    if remote.remote_review_domains = [] then members
    else
      members
      @ [ ( "reviewDomains",
            json_of_string_list remote.remote_review_domains ) ]
  in
  Jobject
    (members
    @ [ ("unixSockets", json_of_unix_sockets remote.remote_unix_sockets);
        ("allowLocalBinding", Jbool remote.remote_allow_local_binding) ])
let decode_remote_config value =
  as_object value >>= fun members ->
  let enabled = ref None and masking_enabled = ref false in
  let providers = ref [] and socks5 = ref None in
  let transparent = ref false and socks5_udp = ref None in
  let upstream = ref None and all_sockets = ref None in
  let mode = ref None and domains = ref None in
  let domains_seen = ref false and review = ref [] in
  let unix_sockets = ref None and unix_seen = ref false in
  let local_binding = ref None in
  fold_object plain_context ~path:"" ~deny_unknown:false
    ~known:
      [ "enabled"; "credentialMasking"; "credentialProviders";
        "enableSocks5"; "transparentTcp"; "enableSocks5Udp";
        "allowUpstreamProxy"; "dangerouslyAllowAllUnixSockets";
        "mode"; "domains"; "reviewDomains"; "unixSockets";
        "allowLocalBinding" ]
    ~field:(fun name value ->
      let bool_ref slot =
        as_bool value >>= fun flag ->
        slot := Some flag;
        Ok ()
      in
      match name with
      | "enabled" -> bool_ref enabled
      | "credentialMasking" ->
          as_bool value >>= fun flag ->
          masking_enabled := flag;
          Ok ()
      | "credentialProviders" ->
          decode_credential_providers plain_context ~path:"" value
          >>= fun decoded ->
          providers := decoded;
          Ok ()
      | "enableSocks5" -> bool_ref socks5
      | "transparentTcp" ->
          as_bool value >>= fun flag ->
          transparent := flag;
          Ok ()
      | "enableSocks5Udp" -> bool_ref socks5_udp
      | "allowUpstreamProxy" -> bool_ref upstream
      | "dangerouslyAllowAllUnixSockets" -> bool_ref all_sockets
      | "mode" ->
          as_string value >>= network_mode_of_string >>= fun decoded ->
          mode := Some decoded;
          Ok ()
      | "domains" ->
          decode_domains value >>= fun decoded ->
          domains := decoded;
          domains_seen := true;
          Ok ()
      | "reviewDomains" ->
          string_list value >>= fun items ->
          review := items;
          Ok ()
      | "unixSockets" ->
          decode_unix_sockets value >>= fun decoded ->
          unix_sockets := decoded;
          unix_seen := true;
          Ok ()
      | _ -> bool_ref local_binding)
    members
  >>= fun () ->
  let required name = function
    | Some value -> Ok value
    | None -> Error (Printf.sprintf "missing field `%s`" name)
  in
  required "enabled" !enabled >>= fun remote_enabled ->
  required "enableSocks5" !socks5 >>= fun remote_enable_socks5 ->
  required "enableSocks5Udp" !socks5_udp
  >>= fun remote_enable_socks5_udp ->
  required "allowUpstreamProxy" !upstream
  >>= fun remote_allow_upstream_proxy ->
  required "dangerouslyAllowAllUnixSockets" !all_sockets
  >>= fun remote_dangerously_allow_all_unix_sockets ->
  required "mode" !mode >>= fun remote_mode ->
  (if !domains_seen then Ok !domains
   else Error "missing field `domains`")
  >>= fun remote_domains ->
  (if !unix_seen then Ok !unix_sockets
   else Error "missing field `unixSockets`")
  >>= fun remote_unix_sockets ->
  required "allowLocalBinding" !local_binding
  >>= fun remote_allow_local_binding ->
  Ok
    { remote_enabled;
      remote_masking =
        deserialize_normalized_masking
          { masking_enabled = !masking_enabled;
            masking_providers = !providers };
      remote_enable_socks5;
      remote_transparent_tcp = !transparent;
      remote_enable_socks5_udp; remote_allow_upstream_proxy;
      remote_dangerously_allow_all_unix_sockets; remote_mode;
      remote_domains; remote_review_domains = !review;
      remote_unix_sockets; remote_allow_local_binding }
type remote_launch_config = {
  launch_proxy : remote_network_proxy_config;
  launch_audit_metadata : audit_metadata;
  launch_environment_id : string option;
  launch_execution_id : string option;
  launch_policy_decision_timeout_ms : int64 option;
}
let remote_launch_new proxy =
  { launch_proxy = proxy;
    launch_audit_metadata = default_audit_metadata;
    launch_environment_id = None; launch_execution_id = None;
    launch_policy_decision_timeout_ms = None }
let with_audit_metadata launch audit =
  { launch with launch_audit_metadata = audit }
let for_execution launch environment_id execution_id =
  { launch with
    launch_environment_id = Some environment_id;
    launch_execution_id = Some execution_id }
let json_of_remote_launch launch =
  let members =
    [ ("proxy", json_of_remote_config launch.launch_proxy);
      ("auditMetadata", json_of_audit_metadata launch.launch_audit_metadata);
      ( "environmentId",
        json_of_option json_of_string launch.launch_environment_id );
      ( "executionId",
        json_of_option json_of_string launch.launch_execution_id ) ]
  in
  let members =
    match launch.launch_policy_decision_timeout_ms with
    | None -> members
    | Some timeout ->
        members @ [ ("policyDecisionTimeoutMs", Jint timeout) ]
  in
  Jobject members
let decode_remote_launch value =
  as_object value >>= fun members ->
  let proxy = ref None and audit = ref default_audit_metadata in
  let environment = ref None and execution = ref None in
  let timeout = ref None in
  fold_object plain_context ~path:"" ~deny_unknown:false
    ~known:
      [ "proxy"; "auditMetadata"; "environmentId"; "executionId";
        "policyDecisionTimeoutMs" ]
    ~field:(fun name value ->
      match name with
      | "proxy" ->
          decode_remote_config value >>= fun decoded ->
          proxy := Some decoded;
          Ok ()
      | "auditMetadata" ->
          decode_audit_metadata value >>= fun decoded ->
          audit := decoded;
          Ok ()
      | "environmentId" ->
          option_of as_string value >>= fun decoded ->
          environment := decoded;
          Ok ()
      | "executionId" ->
          option_of as_string value >>= fun decoded ->
          execution := decoded;
          Ok ()
      | _ ->
          option_of as_u64 value >>= fun decoded ->
          timeout := decoded;
          Ok ())
    members
  >>= fun () ->
  match !proxy with
  | None -> Error "missing field `proxy`"
  | Some launch_proxy ->
      Ok
        { launch_proxy; launch_audit_metadata = !audit;
          launch_environment_id = !environment;
          launch_execution_id = !execution;
          launch_policy_decision_timeout_ms = !timeout }
(* RemoteCredentialBrokerCache: only the retained broker-config
   projection is shared across launches; broker creation and
   configure are injected, identity is the returned handle. *)
type 'broker cached_credential_broker = {
  cached_environment_id : string option;
  cached_conversation_id : string option;
  cached_config : network_proxy_config;
  cached_broker : 'broker;
}
type 'broker remote_credential_broker_cache = {
  mutable cache_brokers : 'broker cached_credential_broker list;
}
let remote_broker_cache_new () = { cache_brokers = [] }
(* The context is a HashMap upstream: canonicalize to sorted
   last-wins pairs so map equality, not list order, keys the
   cache.  Omitting it reused one command's broker (and its
   destination mappings) for another destination context. *)
let canonical_broker_context entries =
  let rec insert acc = function
    | [] -> acc
    | (name, value) :: rest ->
        insert
          ((name, value)
           :: List.filter (fun (other, _) -> other <> name) acc)
          rest
  in
  List.sort compare (insert [] entries)

let retained_broker_config config =
  { default_network_proxy_config with
    cfg_credential_broker = config.cfg_credential_broker;
    cfg_allow_local_binding = Some (allow_local_binding config);
    cfg_credential_broker_openai_host =
      config.cfg_credential_broker_openai_host;
    cfg_credential_broker_context =
      canonical_broker_context config.cfg_credential_broker_context;
    cfg_credential_providers = config.cfg_credential_providers }
let broker_if_enabled ~create_broker ~configure_broker cache
    environment_id conversation_id config =
  if not config.cfg_credential_broker then None
  else
    let retained = retained_broker_config config in
    match
      List.find_opt
        (fun cached ->
          cached.cached_environment_id = environment_id
          && cached.cached_conversation_id = conversation_id
          && cached.cached_config = retained)
        cache.cache_brokers
    with
    | Some cached -> Some cached.cached_broker
    | None ->
        let broker = create_broker retained.cfg_credential_broker in
        configure_broker broker retained;
        cache.cache_brokers <-
          cache.cache_brokers
          @ [ { cached_environment_id = environment_id;
                cached_conversation_id = conversation_id;
                cached_config = retained; cached_broker = broker } ];
        Some broker
(* RemoteOutputPolicy: revision captured at construction;
   acceptance delegates to the controller broker. *)
type 'broker remote_output_policy = {
  output_controller : 'broker;
  output_revision : int64;
}
let remote_output_policy_new ~config_revision controller =
  { output_controller = controller;
    output_revision = config_revision controller }
let remote_output_accepts ~accepts_executor_output policy text =
  accepts_executor_output policy.output_controller text
    policy.output_revision
let deepened_bodies =
  [ "standalone::deserialize"; "deserialize_document"; "from_slice";
    "from_slice_strict"; "normalize"; "build_state";
    "broker_if_enabled"; "RemoteOutputPolicy::new";
    "RemoteOutputPolicy::accepts";
    "CredentialMaskingConfig::deserialize_normalized";
    "CredentialMaskingConfig::debug";
    "RemoteNetworkProxyLaunchConfig::new"; "with_audit_metadata";
    "for_execution"; "from_effective_config";
    "enable_credential_masking"; "credential_masking_enabled";
    "into_network_proxy_config" ]
let deepened_count = List.length deepened_bodies