(* Network-proxy pure long tail + test goldens
   registry + differential scan extension 200-239 (sandbox
   side). Transcription only: no socket, DNS lookup, proxy
   listener, or differential check runs here. 12h hard rule to
   2026-12-24 07:36 CST.

   Upstream files (codex 52baeae) whose names no earlier sandbox
   module mentions, transcribed as executable pure semantics:
   network-proxy/src/authorization_path.rs (64),
   body_budget.rs (195), environment_policy.rs (97),
   socket_path.rs (36), request_cancellation.rs (32),
   request_disconnect.rs (45), system_dns.rs (62),
   secret_substitution.rs (264), transaction.rs (181),
   tcp_upstream.rs (133). Registered as goldens (file, test
   name) for the post-hard-rule loop: guardian-context test
   files (20 files), utils/pty test files (18), uds
   lib_tests.rs, and the six network-proxy test files paired
   with the modules above. The credential-broker / MITM hook /
   AWS SigV4 executor bodies stay with the network-proxy track
   (OCCX-054/067) as registered in earlier rounds; the pure
   decision surfaces they call are pinned here.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): normalize_host from
   Codex_domain_matcher, is_non_public_ip /
   is_private_network_ip / numeric_host_address from
   Codex_seccomp_domain_policy, sha256_hex from
   Codex_linux_helper_mounts. ococ checked: no network-proxy,
   body-budget, or secret-substitution equivalent (sqrequest
   carries opencode transport semantics, CONTRACT section 6).
   New-written: everything else. Verbatim-copy registration:
   every error wording, bound, and header name below is copied
   1:1 from upstream; secret values never enter this module
   (compile/apply take resolved bytes from the caller, exactly
   the upstream trust boundary). *)

(* ---- 0. shared helpers ---- *)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* Allocation-free window compare: the substitution scan charges
   every window once (256 MiB cap), so materializing a substring
   per offset would amplify work far past the charged bound. *)
let find_sub_from s sub start =
  let n = String.length s and m = String.length sub in
  if m = 0 then Some start
  else
    let matches_at i =
      let rec byte j = j = m || (s.[i + j] = sub.[j] && byte (j + 1)) in
      byte 0
    in
    let rec go i =
      if i + m > n then None
      else if matches_at i then Some i
      else go (i + 1)
    in
    go (max 0 start)

let contains_sub s sub = find_sub_from s sub 0 <> None
let lower = String.lowercase_ascii

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t') then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* Header map as ordered (name, value) pairs; names compare
   case-insensitively (rama HeaderMap), values keep order. *)
type headers = (string * string) list

let header_values headers name =
  List.filter_map
    (fun (n, v) -> if lower n = lower name then Some v else None)
    headers

let header_present headers name = header_values headers name <> []

let is_ascii s =
  let rec go i =
    i = String.length s || (Char.code s.[i] < 128 && go (i + 1))
  in
  go 0

(* rama HeaderValue::to_str succeeds only for visible ASCII plus
   tab/space; control bytes, DEL and obs-text make it fail, so the
   is_ok_and arms upstream reject such values outright -- even in
   a part the comparison never reads (e.g. after the ';' of an
   event-stream content type). *)
let header_value_to_str_ok s =
  String.for_all
    (fun c -> c = '\t' || (Char.code c >= 32 && Char.code c <= 126))
    s

(* ---- 1. authorization_path.rs ---- *)

(* is_safe_for_authorization: MITM hooks authorize before the
   upstream parses; reject segment forms upstreams may decode
   or normalize into a different resource: backslash, semicolon,
   malformed percent escapes, encoded % / \ ;, and dot-only
   segments decoding to exactly one or two dots. *)
let decode_hex_digit c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
  else None

let is_safe_segment_for_authorization segment =
  let n = String.length segment in
  let rec go index decoded_dots has_non_dot =
    if index >= n then has_non_dot || (decoded_dots <> 1 && decoded_dots <> 2)
    else
      match segment.[index] with
      | '.' -> go (index + 1) (decoded_dots + 1) has_non_dot
      | '\\' | ';' -> false
      | '%' -> (
          if index + 2 >= n then false
          else
            match
              decode_hex_digit segment.[index + 1],
              decode_hex_digit segment.[index + 2]
            with
            | Some high, Some low ->
                let decoded = Char.chr ((high lsl 4) lor low) in
                (match decoded with
                 | '%' | '/' | '\\' | ';' -> false
                 | '.' -> go (index + 3) (decoded_dots + 1) has_non_dot
                 | _ -> go (index + 3) decoded_dots true)
            | _ -> false)
      | _ -> go (index + 1) decoded_dots true
  in
  go 0 0 false

let is_safe_for_authorization path =
  List.for_all is_safe_segment_for_authorization
    (String.split_on_char '/' path)

(* ---- 2. body_budget.rs ---- *)

(* Eight requests each reserve space for a 16 MiB input and
   16 MiB transformed output. The lease is weak-held in request
   extensions (rama clones metadata through response headers);
   reserve reuses a live lease, else waits up to 5s. *)
let buffer_slot_count = 8
let buffer_reserve_timeout_seconds = 5
let buffer_capacity_unavailable = "request buffer capacity unavailable"
let buffer_budget_closed = "request buffer budget closed"

type reserve_decision =
  | Reserve_reuse_lease
  | Reserve_acquire
  | Reserve_error of string

let reserve_decision ~has_live_lease ~acquire =
  if has_live_lease then Reserve_reuse_lease
  else
    match acquire with
    | `Acquired -> Reserve_acquire
    | `Timed_out -> Reserve_error buffer_capacity_unavailable
    | `Closed -> Reserve_error buffer_budget_closed

let is_amazon_event_stream headers =
  List.exists
    (fun value ->
      header_value_to_str_ok value
      &&
      match String.split_on_char ';' value with
      | mime :: _ ->
          lower (trim mime) = "application/vnd.amazon.eventstream"
      | [] -> false)
    (header_values headers "content-type")

(* Only a single chunked coding and no content-length is a
   supported transfer framing; absence is supported. *)
let supported_transfer_framing headers =
  match header_values headers "transfer-encoding" with
  | [] -> true
  | [ coding ] ->
      (not (header_present headers "content-length"))
      && header_value_to_str_ok coding
      && lower (trim coding) = "chunked"
  | _ -> false

let content_length_matches headers size =
  match header_values headers "content-length" with
  | [] -> true
  | [ length ] ->
      header_value_to_str_ok length && length <> ""
      && (let rec digits i =
            i = String.length length
            || (length.[i] >= '0' && length.[i] <= '9' && digits (i + 1))
          in
          digits 0)
      &&
      (* Rust parse::<usize>: leading zeros never overflow, so
         accumulate with a cap above [size] instead of
         int_of_string, which overflows on long zero runs. *)
      (let rec go i acc =
         if i = String.length length then acc = size
         else if acc > size then false
         else
           go (i + 1) ((acc * 10) + (Char.code length.[i] - Char.code '0'))
       in
       go 0 0)
  | _ -> false

type body_frame =
  | Data_frame of string
  | Trailers_frame of headers
  | Other_frame
  | Frame_error

(* collect_body: copy frames as they arrive; any frame after
   trailers, an over-limit data frame, or a read error rejects
   with verbatim wording. Capacity grows geometrically, never
   reserving beyond the configured limit. *)
let collect_body frames ~max_bytes =
  let rec go bytes_len capacity trailers = function
    | [] -> Ok (bytes_len, capacity, trailers)
    | frame :: rest ->
        (* Upstream maps the frame result first, so a read
           error after trailers still reads "cannot read
           request body"; any other frame after trailers is
           the unexpected-frame error.  A non-data non-trailers
           frame yields trailers = None and collection
           continues. *)
        (match frame with
         | Frame_error -> Error "cannot read request body"
         | _ when trailers <> None ->
             Error "unexpected request frame after trailers"
         | Data_frame data ->
             if String.length data > max_bytes - bytes_len then
                 Error "request body exceeds configured limit"
               else
                 let len = bytes_len + String.length data in
                 let capacity =
                   if len > capacity then
                     (* saturating_mul(2), capped at the limit *)
                     min max_bytes
                       (max len
                          (if capacity > max_int / 2 then max_int
                           else capacity * 2))
                   else capacity
                 in
                 go len capacity trailers rest
         | Trailers_frame trailers' ->
             go bytes_len capacity (Some trailers') rest
         | Other_frame -> go bytes_len capacity trailers rest)
  in
  go 0 0 None frames

let collect_body_read_error = "cannot read request body"
let collect_body_alloc_error = "request body buffer allocation failed"

(* retain: the lease moves into data frames queued after the
   body is dropped; exact sizing is kept. *)
let retain_keeps_lease ~has_live_lease = has_live_lease

(* ---- 3. environment_policy.rs ---- *)

type domain_permission = Domain_allow | Domain_deny
type socket_permission = Socket_allow | Socket_deny

type network_proxy_config = {
  enabled : bool;
  transparent_tcp : bool;
  domains : (string * domain_permission) list;
  review_domains : string list;
  unix_sockets : (string * socket_permission) list option;
  allow_upstream_proxy : bool;
  dangerously_allow_all_unix_sockets : bool option;
  allow_local_binding : bool option;
}

type environment_network_policy = {
  requires_proxy : bool;
  policy_transparent_tcp : bool;
  policy_domains : (string * domain_permission) list;
  policy_review_domains : string list;
  policy_unix_sockets : (string * socket_permission) list option;
  policy_allow_upstream_proxy : bool;
  policy_dangerously_allow_all_unix_sockets : bool;
  policy_allow_local_binding : bool option;
  managed_allowed_domains_only : bool;
}

let environment_policy_from_config config ~managed_allowed_domains_only =
  {
    requires_proxy = config.enabled;
    policy_transparent_tcp = config.transparent_tcp;
    policy_domains = config.domains;
    policy_review_domains = config.review_domains;
    policy_unix_sockets = config.unix_sockets;
    policy_allow_upstream_proxy = config.allow_upstream_proxy;
    policy_dangerously_allow_all_unix_sockets =
      Option.value config.dangerously_allow_all_unix_sockets
        ~default:false;
    policy_allow_local_binding = config.allow_local_binding;
    managed_allowed_domains_only;
  }

(* effective_entries: exact-pattern duplicates collapse to the
   max permission (deny wins in either order), first-seen order. *)
let effective_domain_entries domains =
  let order =
    List.fold_left
      (fun acc (pattern, _) ->
        if List.mem pattern acc then acc else acc @ [ pattern ])
      [] domains
  in
  List.map
    (fun pattern ->
      ( pattern,
        if
          List.exists
            (fun (p, permission) -> p = pattern && permission = Domain_deny)
            domains
        then Domain_deny
        else Domain_allow ))
    order

let denied_domains config =
  List.filter_map
    (fun (domain, permission) ->
      if permission = Domain_deny then Some domain else None)
    (effective_domain_entries config.domains)

(* upsert_domain_permission with normalize_host keying. *)
let upsert_domain_permission domains domain permission =
  (* Upstream retain: no normalized match survives, raw host
     appended (config.rs upsert_domain_permission). *)
  let key = Codex_domain_matcher.normalize_host domain in
  List.filter
    (fun (existing, _) -> Codex_domain_matcher.normalize_host existing <> key)
    domains
  @ [ (domain, permission) ]

(* apply_environment_policy: attachment-owned traffic settings
   compose with controller restrictions; neither side may
   remove the other's review selectors or denials; socket and
   upstream-proxy permissions require both grants; either
   explicit local-binding denial wins. *)
let apply_environment_policy policy config =
  let review_domains =
    List.fold_left
      (fun acc pattern ->
        if
          List.exists
            (fun existing -> lower existing = lower pattern)
            acc
        then acc
        else acc @ [ pattern ])
      config.review_domains policy.policy_review_domains
  in
  let inherited_denials = denied_domains config in
  let domains =
    List.fold_left
      (fun acc domain -> upsert_domain_permission acc domain Domain_deny)
      policy.policy_domains inherited_denials
  in
  let inherited_allow_all =
    Option.value config.dangerously_allow_all_unix_sockets
      ~default:(config.unix_sockets = None)
  in
  (* Socket entries are a BTreeMap upstream: duplicate exact
     paths collapse last-wins before composition. *)
  let collapse_sockets entries =
    List.fold_left
      (fun acc (path, permission) ->
        List.filter (fun (p, _) -> p <> path) acc @ [ (path, permission) ])
      [] entries
  in
  let inherited_sockets =
    collapse_sockets (Option.value config.unix_sockets ~default:[])
  in
  let effective_sockets =
    collapse_sockets (Option.value policy.policy_unix_sockets ~default:[])
  in
  let has_deny sockets =
    List.exists (fun (_, p) -> p = Socket_deny) sockets
  in
  let inherited_permits_all =
    inherited_allow_all && not (has_deny inherited_sockets)
  in
  let owner_permits_all =
    policy.policy_dangerously_allow_all_unix_sockets
    && not (has_deny effective_sockets)
  in
  let effective_sockets =
    List.filter
      (fun (path, permission) ->
        permission = Socket_deny || inherited_permits_all
        || List.assoc_opt path inherited_sockets = Some Socket_allow)
      effective_sockets
  in
  let effective_sockets =
    List.fold_left
      (fun acc (path, permission) ->
        if owner_permits_all || permission = Socket_deny then
          (path, permission)
          :: List.filter (fun (p, _) -> p <> path) acc
        else acc)
      effective_sockets inherited_sockets
  in
  {
    config with
    transparent_tcp = config.transparent_tcp || policy.policy_transparent_tcp;
    review_domains;
    domains;
    unix_sockets =
      (if effective_sockets = [] then None else Some effective_sockets);
    dangerously_allow_all_unix_sockets =
      Some (inherited_permits_all && owner_permits_all);
    allow_upstream_proxy =
      config.allow_upstream_proxy && policy.policy_allow_upstream_proxy;
    allow_local_binding =
      (match config.allow_local_binding, policy.policy_allow_local_binding with
       | Some controller, Some owner -> Some (controller && owner)
       | controller, owner -> (
           match controller with Some _ -> controller | None -> owner));
  }

(* ---- 4. socket_path.rs ---- *)

type platform_convention = Posix_convention | Windows_convention | Unknown_convention

let windows_path_is_absolute path =
  let n = String.length path in
  let is_sep c = c = '\\' || c = '/' in
  if
    n >= 3
    && ((path.[0] >= 'a' && path.[0] <= 'z')
        || (path.[0] >= 'A' && path.[0] <= 'Z'))
    && path.[1] = ':' && is_sep path.[2]
  then true
  else if n < 2 || not (is_sep path.[0]) || not (is_sep path.[1]) then
    false
  else if starts_with ~prefix:"\\\\?\\" path then true
  else
    let rest = String.sub path 2 (n - 2) in
    if
      String.length rest >= 2 && rest.[0] = '.' && is_sep rest.[1]
    then true
    else
      let components =
        String.split_on_char '\\' rest
        |> List.concat_map (String.split_on_char '/')
      in
      match components with
      | server :: share :: _ -> server <> "" && share <> ""
      | _ -> false

(* Core also accepts Unix-style absolute paths on Windows, for
   portability; legacy executors without OS metadata accept
   either absolute syntax. *)
let socket_path_is_absolute convention path =
  starts_with ~prefix:"/" path
  ||
  match convention with
  | Posix_convention -> false
  | Windows_convention | Unknown_convention ->
      windows_path_is_absolute path

(* ---- 5. request_cancellation.rs / request_disconnect.rs ---- *)

type cancellation_reason =
  | Process_finished
  | Process_cancelled
  | Connection_closed
  | Timed_out

(* First known reason wins; recording never authorizes access
   and cleanup cannot replace an earlier cause. *)
type request_cancellation = { mutable reason : cancellation_reason option }

let make_request_cancellation () = { reason = None }

let record_cancellation cell reason =
  match cell.reason with
  | None -> cell.reason <- Some reason
  | Some _ -> ()

(* Disconnect elapsed is published by the guard's drop, before
   the policy future's cleanup can finish the tool call; a
   completed request publishes nothing. First write wins. *)
type request_disconnect = { mutable elapsed_ms : int option }

let make_request_disconnect () = { elapsed_ms = None }

let publish_disconnect cell elapsed_ms =
  match cell.elapsed_ms with
  | None -> cell.elapsed_ms <- Some (max 0 elapsed_ms)
  | Some _ -> ()

let track_http_request_outcome ~completed =
  if completed then `No_disconnect else `Publish_on_drop

(* ---- 6. system_dns.rs ---- *)

(* OS resolver: macOS split DNS; avoids explicit UDP binds
   that trigger Windows Firewall prompts. TXT is refused
   rather than silently rerouted. Windows lookup names are
   made absolute so search suffixes cannot turn an allowed
   short name into a denied host after policy checked it. *)
let system_dns_txt_error =
  "the system address resolver does not support TXT lookups"

let system_dns_lookup_name ~windows domain =
  if windows then
    let rec strip s =
      if ends_with ~suffix:"." s then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip domain ^ "."
  else domain

type resolved_addr = Resolved_v4 of string | Resolved_v6 of string

let system_dns_filter_family ~want_v4 addrs =
  List.filter_map
    (fun addr ->
      match want_v4, addr with
      | true, Resolved_v4 ip -> Some ip
      | false, Resolved_v6 ip -> Some ip
      | _ -> None)
    addrs

(* ---- 7. secret_substitution.rs ---- *)

let max_substitution_search_bytes = 256 * 1024 * 1024
let https_port = 443
let default_max_body_bytes = 8 * 1024 * 1024
let substitution_max_body_cap = 16 * 1024 * 1024
let substitution_max_bindings = 32
let substitution_max_occurrences = 65_536
let substitution_read_timeout_seconds = 30

type body_secret_replacement = {
  placeholder : string;
  secret_source : string;
}

type body_secret_substitution_config = {
  replacements : body_secret_replacement list;
  port : int;
  max_body_bytes : int;
}

let default_substitution_config replacements =
  { replacements; port = https_port; max_body_bytes = default_max_body_bytes }

(* [validate_secret_source] is ProxySecretSource::validate
   (aws_sigv4.rs, network-proxy track). *)
let validate_substitution_config config ~validate_secret_source =
  if
    config.port <= 0 || config.port > 65_535
    || config.max_body_bytes < 0
    || config.max_body_bytes > substitution_max_body_cap
    || config.replacements = []
    || List.length config.replacements > substitution_max_bindings
  then
    Error "invalid body substitution port, bindings, or limit (maximum 16 MiB)"
  else
    let rec go index = function
      | [] -> Ok ()
      | replacement :: rest ->
          let len = String.length replacement.placeholder in
          if len < 16 || len > 256 || not (is_ascii replacement.placeholder)
          then
            Error
              "body placeholders must be opaque ASCII markers of 16 to 256 bytes"
          else
            (match validate_secret_source replacement.secret_source with
             | Error _ as e -> e
             | Ok () ->
                 let previous =
                   List.filteri (fun i _ -> i < index) config.replacements
                 in
                 if
                   List.exists
                     (fun prev ->
                       contains_sub prev.placeholder replacement.placeholder
                       || contains_sub replacement.placeholder
                            prev.placeholder)
                     previous
                 then Error "body substitution bindings overlap"
                 else go (index + 1) rest)
    in
    go 0 config.replacements

(* compile: resolved secrets must fit the body limit and must
   not contain any placeholder. *)
let compile_substitution config ~validate_secret_source ~resolve_secret =
  match validate_substitution_config config ~validate_secret_source with
  | Error _ as e -> e
  | Ok () ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | replacement :: rest -> (
            match resolve_secret replacement.secret_source with
            | Error _ as e -> e
            | Ok secret ->
                if
                  String.length secret > config.max_body_bytes
                  || List.exists
                       (fun binding ->
                         contains_sub secret binding.placeholder)
                       config.replacements
                then
                  Error
                    "body substitution secret exceeds limit or contains a placeholder"
                else go (secret :: acc) rest)
      in
      go [] config.replacements

let body_substitution_headers_supported headers =
  let identity_encoding =
    List.for_all
      (fun value ->
        header_value_to_str_ok value
        && List.for_all
             (fun coding -> lower (trim coding) = "identity")
             (String.split_on_char ',' value))
      (header_values headers "content-encoding")
  in
  identity_encoding
  && supported_transfer_framing headers
  && not (is_amazon_event_stream headers)
  && not (header_present headers "trailer")
  && not (header_present headers "x-amz-trailer")
  && not (header_present headers "x-amz-decoded-content-length")
  && not
       (List.exists
          (fun (name, _) ->
            let name = lower name in
            List.mem name
              [
                "content-md5";
                "digest";
                "content-digest";
                "repr-digest";
                "x-amz-content-sha256";
              ]
            || starts_with ~prefix:"x-amz-checksum-" name)
          headers)

(* preserve_body_substitution_headers: first observation wins. *)
let preserve_body_substitution_headers ~already_recorded headers =
  match already_recorded with
  | Some _ as recorded -> recorded
  | None -> Some (body_substitution_headers_supported headers)

(* apply, pure over the collected body. Search charges every
   window for its full length before searching, including
   failed matches; replacements cannot recursively expand. *)
let apply_substitution config ~secrets ~scheme ~uri_port
    ~original_headers_supported ~headers ~body ~trailers_present =
  if
    scheme <> Some "https"
    || config.port <= 0 || config.port > 65_535
    || Option.value uri_port ~default:443 <> config.port
  then Error "body substitution requires its configured HTTPS port"
  else if
    original_headers_supported = Some false
    || not (body_substitution_headers_supported headers)
  then
    Error
      "body substitution does not support encoded, streaming-signed, or integrity-protected payloads"
  else if trailers_present then
    Error "body substitution does not support request trailers"
  else if not (content_length_matches headers (String.length body)) then
    Error "body substitution content length does not match the request body"
  else
    let search_bytes =
      List.fold_left
        (fun acc binding ->
          match acc with
          | None -> None
          | Some work ->
              let windows =
                max 0
                  (String.length body
                   - (String.length binding.placeholder - 1))
              in
              let charge = windows * String.length binding.placeholder in
              if charge < 0 || work + charge < work then None
              else Some (work + charge))
        (Some 0) config.replacements
    in
    match search_bytes with
    | None -> Error "body substitution search exceeds work limit"
    | Some work when work > max_substitution_search_bytes ->
        Error "body substitution search exceeds work limit"
    | Some _ ->
        let matches = ref [] in
        let match_count = ref 0 in
        let too_many = ref false in
        List.iteri
          (fun index binding ->
            let rec scan offset =
              if !too_many then ()
              else
                match find_sub_from body binding.placeholder offset with
                | None -> ()
                | Some found ->
                    if !match_count >= substitution_max_occurrences
                    then too_many := true
                    else begin
                      incr match_count;
                      matches :=
                        (found, found + String.length binding.placeholder, index)
                        :: !matches;
                      scan (found + 1)
                    end
            in
            scan 0)
          config.replacements;
        if !too_many then Error "too many body substitution occurrences"
        else
          let matches = List.sort compare !matches in
          let rec size_check cursor size = function
            | [] -> Ok size
            | (start, finish, index) :: rest ->
                if start < cursor then
                  Error "body substitution matches overlap"
                else
                  let size =
                    size - (finish - start)
                    + String.length (List.nth secrets index)
                  in
                  if size < 0 then
                    Error "expanded body substitution exceeds limit"
                  else size_check finish size rest
          in
          (match size_check 0 (String.length body) matches with
           | Error _ as e -> e
           | Ok size ->
               if size > config.max_body_bytes then
                 Error "expanded body substitution exceeds limit"
               else
                 let buf = Buffer.create size in
                 let cursor = ref 0 in
                 List.iter
                   (fun (start, finish, index) ->
                     Buffer.add_substring buf body !cursor
                       (start - !cursor);
                     Buffer.add_string buf (List.nth secrets index);
                     cursor := finish)
                   matches;
                 Buffer.add_substring buf body !cursor
                   (String.length body - !cursor);
                 let output = Buffer.contents buf in
                 let headers =
                   List.filter
                     (fun (name, _) ->
                       lower name <> "transfer-encoding"
                       && lower name <> "trailer"
                       && lower name <> "content-length")
                     headers
                   @ [ ("content-length", string_of_int (String.length output)) ]
                 in
                 Ok (output, headers))

let substitution_read_timed_out = "body substitution read timed out"

let substitution_read_failed =
  "body substitution exceeds limit or cannot read payload"

(* ---- 8. transaction.rs ---- *)

let transaction_max_body = 16 * 1024 * 1024
let transaction_capture_timeout_seconds = 30
let transaction_not_reviewable_reason = "request_not_reviewable"

type http_transaction = {
  method_ : string;
  target_sha256 : string;
  headers_sha256 : string;
  body_sha256 : string;
  body_bytes : int;
}

let supported_method method_ =
  List.mem method_
    [ "GET"; "HEAD"; "POST"; "PUT"; "PATCH"; "DELETE"; "OPTIONS" ]

let is_lower_hex_digest hash =
  String.length hash = 64
  &&
  let rec go i =
    i = 64
    || ((hash.[i] >= '0' && hash.[i] <= '9')
        || (hash.[i] >= 'a' && hash.[i] <= 'f'))
       && go (i + 1)
  in
  go 0

let http_transaction_is_valid transaction =
  supported_method transaction.method_
  && transaction.body_bytes >= 0
  && transaction.body_bytes <= transaction_max_body
  && List.for_all is_lower_hex_digest
       [
         transaction.target_sha256;
         transaction.headers_sha256;
         transaction.body_sha256;
       ]

(* requires_review: decider opt-in AND host review selector. *)
let transaction_requires_review ~decider_reviews_requests
    ~host_requires_review =
  decider_reviews_requests && host_requires_review

type transaction_protocol =
  | Tx_http
  | Tx_https_connect
  | Tx_socks5_tcp
  | Tx_socks5_udp

(* capture decision + fingerprints. The reviewer never receives
   raw headers, targets, or payloads; a grant never authorizes
   a tunnel (socks arms bail "opaque tunnel"). Header
   fingerprint: names sorted, each name/value length-prefixed
   u64 BE. *)
let capture_transaction ~protocol ~request_host ~request_port ~scheme
    ~authority ~host_headers ~method_ ~path ~path_and_query ~headers
    ~body ~trailers_present =
  let scheme_port =
    match protocol with
    | Tx_http -> Ok ("http", 80)
    | Tx_https_connect -> Ok ("https", 443)
    | Tx_socks5_tcp | Tx_socks5_udp -> Error "opaque tunnel"
  in
  match scheme_port with
  | Error _ as e -> e
  | Ok (expected_scheme, default_port) ->
      (* One canonical rama Authority parser (round 77):
         junk/empty ports, spaces and bracket junk reject
         instead of reading as the default port. *)
      let authority_matches authority =
        Codex_proxy_authority_parse_semantics
        .transaction_authority_matches ~request_host ~request_port
          ~default_port authority
      in
      let origin_ok =
        (match scheme with
         | None -> true
         | Some s -> s = expected_scheme)
        && (match authority with
            | None -> true
            | Some a -> authority_matches a)
        &&
        match host_headers with
        | [ host ] -> authority_matches host
        | [] -> authority <> None
        | _ -> false
      in
      if not origin_ok then Error "request origin mismatch"
      else
        let content_length_leading_zero_ok =
          match header_values headers "content-length" with
          | [] -> true
          | length :: _ ->
              String.length length = 1
              || not (starts_with ~prefix:"0" length)
        in
        if
          not
            (supported_method method_
             && starts_with ~prefix:"/" path
             && not (starts_with ~prefix:"//" path)
             && is_safe_for_authorization path
             && not (header_present headers "upgrade")
             && not (header_present headers "trailer")
             && content_length_leading_zero_ok
             && supported_transfer_framing headers
             && not (is_amazon_event_stream headers))
        then Error "unsupported request"
        else if String.length body > transaction_max_body then
          (* collect_body's limit error, before the framing
             ensure: an over-limit body never becomes a
             transaction a reviewer could grant. *)
          Error "request body exceeds configured limit"
        else if
          trailers_present
          || not (content_length_matches headers (String.length body))
        then Error "unsupported request framing"
        else
          let target = Option.value path_and_query ~default:"/" in
          let names =
            List.sort_uniq compare
              (List.map (fun (name, _) -> lower name) headers)
          in
          let header_buf = Buffer.create 256 in
          let add_len_prefixed part =
            let len = String.length part in
            for shift = 56 downto 0 do
              if shift mod 8 = 0 then
                Buffer.add_char header_buf
                  (Char.chr ((len lsr shift) land 0xFF))
            done;
            Buffer.add_string header_buf part
          in
          List.iter
            (fun name ->
              List.iter
                (fun value ->
                  add_len_prefixed name;
                  add_len_prefixed value)
                (header_values headers name))
            names;
          Ok
            {
              method_;
              target_sha256 =
                Codex_linux_helper_mounts.sha256_hex target;
              headers_sha256 =
                Codex_linux_helper_mounts.sha256_hex
                  (Buffer.contents header_buf);
              body_sha256 = Codex_linux_helper_mounts.sha256_hex body;
              body_bytes = String.length body;
            }

(* evaluate gate: method allowed, no upstream proxy, capture
   succeeds within 30s; otherwise deny request_not_reviewable
   with ModeGuard source + block audit event. *)
let transaction_evaluate_gate ~method_allowed ~allow_upstream_proxy
    ~capture_ok =
  if method_allowed && not allow_upstream_proxy && capture_ok then
    `Evaluate_for_transaction
  else `Deny_not_reviewable

(* ---- 9. tcp_upstream.rs ---- *)

let tcp_upstream_connect_timeout_seconds = 10

let parse_tcp_upstream_proxy ~host ~port =
  (* HostWithPort + the nonzero ensure: an empty host or a
     port outside u16 never parses upstream. *)
  if host = "" then Error "invalid host with port"
  else if port < 0 || port > 65535 then Error "invalid port"
  else if port = 0 then Error "TCP upstream proxy port must be nonzero"
  else Ok (host, port)

type tcp_upstream_decision =
  | Tcp_upstream_connect of { authority : string }
  | Tcp_upstream_error of string

(* connect decision order: upstream allowed, self-tunnel
   refusal, numeric-IP gate (resolved-target block, non-public
   unless private-via-upstream), localhost / remote-DNS gate,
   then CONNECT HTTP/1.1 with Host = authority and no
   credential; peer-IP self-check after dial; non-2xx wording;
   upgrade transport check. *)
let tcp_upstream_decide ~allow_upstream_proxy ~proxy_host ~proxy_port
    ~target_host ~target_port ~resolved_target_blocked
    ~proxy_private_ips_via_upstream ~permits_remote_tcp_dns =
  if not allow_upstream_proxy then
    Tcp_upstream_error "upstream proxies are disabled by network policy"
  else
    let host = Codex_domain_matcher.normalize_host target_host in
    let target_ip = Codex_seccomp_domain_policy.numeric_host_address host in
    let same_port = target_port = proxy_port in
    if
      same_port
      && host = Codex_domain_matcher.normalize_host proxy_host
    then Tcp_upstream_error "cannot tunnel back into the TCP upstream proxy"
    else
      match target_ip with
      | Some ip ->
          if
            resolved_target_blocked
            || (Codex_seccomp_domain_policy.is_non_public_ip ip
                && not
                     (proxy_private_ips_via_upstream
                      && Codex_seccomp_domain_policy.is_private_network_ip ip))
          then
            Tcp_upstream_error
              "IP destination cannot use the TCP upstream proxy"
          else
            (* HostWithPort::new(ip.into(), port): the authority
               is the canonical IP rendering, bracketed for v6,
               never the raw numeric spelling (0x08080808). *)
            Tcp_upstream_connect
              {
                authority =
                  (match ip with
                   | Codex_seccomp_domain_policy.Ipv4 (a, b, c, d) ->
                       Printf.sprintf "%d.%d.%d.%d:%d" a b c d
                         target_port
                   | Codex_seccomp_domain_policy.Ipv6 segs ->
                       Printf.sprintf "[%s]:%d"
                         (String.concat ":"
                            (List.map (Printf.sprintf "%x") segs))
                         target_port);
              }
      | None ->
          if
            host = "localhost"
            || ends_with ~suffix:".localhost" host
            || not permits_remote_tcp_dns
          then
            Tcp_upstream_error
              "destination requires local address enforcement"
          else
            Tcp_upstream_connect
              {
                authority =
                  Printf.sprintf "%s:%d" target_host target_port;
              }

let tcp_upstream_peer_check ~same_port ~target_ip_is_peer =
  if same_port && target_ip_is_peer then
    Error "cannot tunnel back into the TCP upstream proxy"
  else Ok ()

let tcp_upstream_missing_peer = "missing TCP upstream peer address"

let tcp_upstream_refused status =
  Printf.sprintf "TCP upstream refused CONNECT (%s)" status

let tcp_upstream_unexpected_transport =
  "unexpected transport for HTTP CONNECT"

let tcp_upstream_connect_request authority =
  [
    ("method", "CONNECT");
    ("version", "HTTP/1.1");
    ("uri", authority);
    ("host", authority);
    ("proxy_protocol", "HTTP");
    ("proxy_credential", "");
  ]

(* ---- 10. test goldens registries (registration only) ---- *)

let guardian_context_goldens : (string * string) list =
  [
    ("guardian-context/src/action_tests.rs", "mcp_projection_preserves_arguments_with_description_fields");
    ("guardian-context/src/action_tests.rs", "other_actions_preserve_description_fields");
    ("guardian-context/src/allocation_tests.rs", "id_budget_accounts_for_json_escaping");
    ("guardian-context/src/allocation_tests.rs", "reserves_ids_for_user_messages_and_native_call_outputs");
    ("guardian-context/src/allocation_tests.rs", "groups_select_recent_whole_entries_and_redistribute_packing_gaps");
    ("guardian-context/src/allocation_tests.rs", "whole_images_use_defaults_and_charge_shared_framing_once");
    ("guardian-context/src/budget_tests.rs", "request_token_ranges_keep_boundary_values_in_the_lower_bucket");
    ("guardian-context/src/budget_tests.rs", "section_costs_keep_multimodal_payloads_separate");
    ("guardian-context/src/budget_tests.rs", "request_estimate_reserves_images_independently_of_encoded_size");
    ("guardian-context/src/budget_tests.rs", "section_estimate_bounds_the_delivered_message");
    ("guardian-context/src/budget_tests.rs", "elastic_section_config_validates_entry_limits");
    ("guardian-context/src/composition_tests.rs", "pending_action_replays_the_encrypted_call_with_its_evidence_output");
    ("guardian-context/src/composition_tests.rs", "elastic_pending_action_defers_the_exact_call_to_final_admission");
    ("guardian-context/src/composition_tests.rs", "delivery_preserves_arbitrary_message_boundaries_and_rejects_them_for_sync");
    ("guardian-context/src/composition_tests.rs", "elastic_tool_text_and_file_image_delivery_is_lossless_bounded_and_fully_budgeted");
    ("guardian-context/src/composition_tests.rs", "sender_restrictions_survive_budget_trimming_for_both_reviewers");
    ("guardian-context/src/cursor_tests.rs", "delta_cursor_tracks_collected_entries_across_sliding_window_retention");
    ("guardian-context/src/enforcement_tests.rs", "native_agent_admission_uses_current_history_and_preserves_identity");
    ("guardian-context/src/enforcement_tests.rs", "recovery_shortens_older_history_only_after_optional_evidence");
    ("guardian-context/src/enforcement_tests.rs", "planned_action_budget_omits_descriptions_without_changing_arguments");
    ("guardian-context/src/enforcement_tests.rs", "budget_reserves_existing_context_and_preserves_required_messages");
    ("guardian-context/src/enforcement_tests.rs", "image_accounting_preserves_later_eviction_policy");
    ("guardian-context/src/history_tests.rs", "compaction_summary_is_excluded_without_dropping_user_messages");
    ("guardian-context/src/history_tests.rs", "rollback_keeps_the_earlier_prefix_or_clears_an_evicted_boundary");
    ("guardian-context/src/history_tests.rs", "inherited_manual_approvals_stay_out_of_review_after_checkpoint_replay");
    ("guardian-context/src/history_tests.rs", "each_kind_evicts_its_own_oldest_entries_without_reordering");
    ("guardian-context/src/history_tests.rs", "byte_limits_are_independent_and_oversized_items_do_not_clear_history");
    ("guardian-context/src/history_tests.rs", "reasoning_projection_preserves_checkpoint_provenance_and_review_inputs");
    ("guardian-context/src/history_tests.rs", "reasoning_uses_projected_bytes_before_and_after_resume");
    ("guardian-context/src/history_tests.rs", "oversized_inline_audio_keeps_its_evidence_across_review_checkpoints");
    ("guardian-context/src/history_tests.rs", "review_projection_keeps_small_frames_and_captions_in_place");
    ("guardian-context/src/history_tests.rs", "tool_metadata_is_retained_without_changing_retention_size");
    ("guardian-context/src/history_tests.rs", "oversized_user_images_preserve_text_and_metadata_in_order");
    ("guardian-context/src/history_tests.rs", "rollback_discards_assistant_sources_without_ordering_in_old_backups");
    ("guardian-context/src/history_tests.rs", "elastic_storage_keeps_full_entries_past_the_fixed_count_bound_and_on_replay");
    ("guardian-context/src/history_tests.rs", "elastic_byte_overflow_evicts_whole_non_user_entries_to_the_low_watermark");
    ("guardian-context/src/images_tests.rs", "image_selection_preserves_source_policy_order_and_both_limits");
    ("guardian-context/src/images_tests.rs", "file_images_are_selected_from_history_sources");
    ("guardian-context/src/images_tests.rs", "fixed_screenshot_admission_accounts_for_required_and_optional_calls");
    ("guardian-context/src/preparation/async_entries_tests.rs", "elastic_reviews_keep_the_newest_fitting_suffix");
    ("guardian-context/src/preparation/async_entries_tests.rs", "classifier_entry_caps_preserve_whole_evidence_and_only_sent_review_ids");
    ("guardian-context/src/preparation/elastic_tests.rs", "entry_caps_bound_required_and_optional_text_preserving_metadata_and_opaque_payloads");
    ("guardian-context/src/preparation/elastic_tests.rs", "dropping_a_capped_tool_result_charges_only_the_remaining_bytes");
    ("guardian-context/src/preparation/elastic_tests.rs", "exact_actions_and_permissions_stay_whole_while_supporting_context_is_capped");
    ("guardian-context/src/preparation/source_tests.rs", "elastic_root_preparation_preserves_captured_messages");
    ("guardian-context/src/preparation/source_tests.rs", "worker_excerpt_keeps_the_gap_notice_only_alongside_assistant_context");
    ("guardian-context/src/preparation/source_tests.rs", "elastic_repl_rendering_keeps_stored_text_images_and_omissions");
    ("guardian-context/src/preparation/source_tests.rs", "build_guardian_prompt_truncates_oversized_approval_reason");
    ("guardian-context/src/preparation/transcript_tests.rs", "fixed_preparation_caps_text_and_omits_whole_native_entries");
    ("guardian-context/src/preparation/transcript_tests.rs", "profiles_preserve_distinct_retention_and_original_numbering");
    ("guardian-context/src/preparation/transcript_tests.rs", "profiles_reserve_the_newest_five_tool_entries_for_aggregate_enforcement");
    ("guardian-context/src/preparation/transcript_tests.rs", "transcript_json_keeps_forged_roles_inside_the_original_entry");
    ("guardian-context/src/preparation/transcript_tests.rs", "fixed_json_reports_the_same_rendered_loss_at_either_eviction_stage");
    ("guardian-context/src/preparation/transcript_tests.rs", "build_guardian_transcript_reserves_separate_budget_for_tool_evidence");
    ("guardian-context/src/preparation/transcript_tests.rs", "build_guardian_transcript_preserves_recent_tool_context_when_user_history_is_large");
    ("guardian-context/src/registry_tests.rs", "registry_collects_target_specific_sections_in_registration_order");
    ("guardian-context/src/registry_tests.rs", "registry_skips_optional_sections_and_stops_on_missing_required_evidence");
    ("guardian-context/src/registry_tests.rs", "reused_registry_preserves_section_identity_and_source_roles");
    ("guardian-context/src/retained_instructions_tests.rs", "instructions_preserve_source_order_and_whole_records");
    ("guardian-context/src/retained_instructions_tests.rs", "ordinary_exchanges_keep_roles_and_drop_assistant_context_before_restrictions");
    ("guardian-context/src/retained_instructions_tests.rs", "legacy_verified_answers_keep_distinct_source_order");
    ("guardian-context/src/retained_instructions_tests.rs", "delivery_uses_source_revision_and_complete_host_metadata");
    ("guardian-context/src/retained_instructions_tests.rs", "both_reviewers_read_the_saved_sender_snapshot");
    ("guardian-context/src/retained_instructions_tests.rs", "transcript_original_requires_complete_source_proof_and_survives_budgeting");
    ("guardian-context/src/retained_instructions_tests.rs", "coalesced_repl_text_cannot_attest_to_host_omission_delivery");
    ("guardian-context/src/reviews_tests.rs", "previous_reviews_checks_count_and_size_without_rewriting_fragments");
    ("guardian-context/src/reviews_tests.rs", "review_delivery_requires_complete_host_metadata_and_preserves_distinct_completions");
    ("guardian-context/src/transcript_tests.rs", "enclosing_call_is_matched_by_id_even_when_wrapper_arguments_match");
    ("guardian-context/src/transcript_tests.rs", "budget_drops_the_enclosing_call_and_its_label_together");
    ("guardian-context/src/transcript_tests.rs", "heartbeat_references_preserve_positions_changes_and_human_messages");
    ("guardian-context/src/transcript_tests.rs", "registered_transcript_filters_roles_and_preserves_node_repl_tool_attribution");
    ("guardian-context/src/transcript_tests.rs", "mixed_developer_message_only_includes_hooks_with_tool_outputs");
    ("guardian-context/src/transcript_tests.rs", "capped_hook_output_counts_escaped_bytes_and_stays_quoted");
    ("guardian-context/src/transcript_tests.rs", "excluded_tool_calls_still_attribute_included_results");
    ("guardian-context/src/transcript_tests.rs", "missing_exec_call_preserves_recorder_verified_output");
    ("guardian-context/src/transcript_tests.rs", "outputs_with_call_ids_or_explicit_names_are_retained");
    ("guardian-context/src/transcript_tests.rs", "reused_registry_applies_current_history_sources_and_preserves_originals");
    ("guardian-context/src/transcript_tests.rs", "encrypted_messages_preserve_order_and_budget_for_both_reviewers");
    ("guardian-context/src/transcript_tests.rs", "collect_guardian_transcript_entries_includes_recent_tool_calls_and_output");
    ("guardian-context/src/truncation_tests.rs", "truncation_preserves_prefix_suffix_and_utf8_boundaries");
    ("guardian-context/src/trusted_skills_tests.rs", "bounds_escaped_skill_paths_without_corrupting_json_or_utf8");
    ("guardian-context/src/trusted_skills_tests.rs", "preserves_multiple_invoked_skill_paths");
    ("guardian-context/src/trusted_tool_tests.rs", "trusted_tool_context_attests_only_the_matching_source_and_identity");
    ("guardian-context/src/trusted_tool_tests.rs", "trusted_tool_context_has_a_hard_token_budget");
    ("guardian-context/tests/cache_prefix.rs", "changing_retained_context_and_attestations_preserves_history_before_the_current_action");
    ("guardian-context/tests/cache_prefix.rs", "elastic_verified_answers_preserve_question_answer_identity");
    ("guardian-context/tests/cache_prefix.rs", "completed_audio_uses_its_own_budget_and_preserves_the_delta_cursor");
  ]

let pty_goldens : (string * string) list =
  [
    ("utils/pty/src/child_tests.rs", "wait_with_output_keeps_eof_pipes_open_until_exit");
    ("utils/pty/src/child_tests.rs", "non_killing_drop_reaps_after_runtime_shutdown");
    ("utils/pty/src/child_tests.rs", "preserved_descriptor_can_use_the_last_slot_below_the_limit");
    ("utils/pty/src/child_tests.rs", "process_mode_is_preserved_by_both_backends");
    ("utils/pty/src/child_tests.rs", "preserving_descriptors_keeps_parent_record_locks");
    ("utils/pty/src/child_tests.rs", "detached_spawn_preserves_child_path_cwd_environment_and_arg0");
    ("utils/pty/src/child_tests.rs", "detached_spawn_preserves_exec_errors_and_executable_text_handling");
    ("utils/pty/src/command_validation_tests.rs", "embedded_nul_is_rejected_before_spawning");
    ("utils/pty/src/command_validation_tests.rs", "literal_nul_placeholder_is_a_valid_argument");
    ("utils/pty/src/command_validation_tests.rs", "pipe_rejects_nul_arguments_without_side_effects");
    ("utils/pty/src/linux_child_tests.rs", "path_search_stops_at_invalid_candidates");
    ("utils/pty/src/linux_child_tests.rs", "empty_path_entries_preserve_script_argv0");
    ("utils/pty/src/linux_fds_tests.rs", "cleanup_excludes_unrelated_fds_and_preserves_explicit_fds_and_stdio");
    ("utils/pty/src/linux_fds_tests.rs", "cleanup_fallback_preserves_exec_failure_reporting");
    ("utils/pty/src/linux_fds_tests.rs", "cleanup_failures_do_not_prevent_explicit_launch");
    ("utils/pty/src/linux_process_group_tests.rs", "exited_leader_does_not_consume_the_grace_period");
    ("utils/pty/src/macos_child_tests.rs", "bare_script_search_matches_child_path_and_preserves_script_spelling");
    ("utils/pty/src/macos_child_tests.rs", "bare_executable_uses_default_path_and_preserves_argv0");
    ("utils/pty/src/macos_child_tests.rs", "relative_script_preserves_paths_stdio_environment_and_process_group");
    ("utils/pty/src/macos_child_tests.rs", "native_executable_preserves_argv0");
    ("utils/pty/src/macos_child_tests.rs", "cancelled_wait_can_still_kill_and_reap_child");
    ("utils/pty/src/macos_child_tests.rs", "descriptor_inheritance_matches_command");
    ("utils/pty/src/macos_child_tests.rs", "launch_failures_preserve_os_errors");
    ("utils/pty/src/macos_child_tests.rs", "executable_text_without_shebang_retains_command_fallback");
    ("utils/pty/src/macos_child_tests.rs", "dropping_after_runtime_shutdown_kills_and_reaps_child");
    ("utils/pty/src/macos_descriptor_tests.rs", "explicit_stdio_excludes_inheritable_descriptors_without_changing_parent");
    ("utils/pty/src/macos_descriptor_tests.rs", "socket_stdin_preserves_bidirectional_io_and_custom_argv0");
    ("utils/pty/src/macos_descriptor_tests.rs", "native_launch_can_reject_executable_text_without_shell_fallback");
    ("utils/pty/src/macos_descriptor_tests.rs", "inherited_descriptors_survive_native_and_executable_text_spawns");
    ("utils/pty/src/macos_descriptor_tests.rs", "high_stdio_descriptors_use_compatible_fallback");
    ("utils/pty/src/pipe_tests.rs", "process_fallback_interrupt_terminates_root");
    ("utils/pty/src/pipe_unix_tests.rs", "descriptor_capture_pressure_falls_back_to_direct_spawn");
    ("utils/pty/src/process_group_tests.rs", "denied_group_signal_terminates_owned_descendants_and_preserves_escalation");
    ("utils/pty/src/process_group_tests.rs", "denied_group_signal_rejects_unsafe_process_group_ids");
    ("utils/pty/src/pty_linux_tests.rs", "pty_spawn_survives_helper_descriptor_exhaustion");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_target_dies_when_parent_is_killed");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_preserves_cwd_env_arg0_and_streams");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_reports_target_exec_and_cwd_errno");
    ("utils/pty/src/spawn_helper_tests.rs", "target_loader_environment_does_not_disable_helper_dispatch");
    ("utils/pty/src/spawn_helper_tests.rs", "large_environment_can_cross_the_control_socket");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_preserves_inheritable_fds_and_closes_unrequested_fds");
    ("utils/pty/src/spawn_helper_tests.rs", "cancelling_real_helper_handshakes_kills_and_reaps");
    ("utils/pty/src/spawn_helper_tests.rs", "runtime_shutdown_retains_reaping_ownership_without_head_of_line_blocking");
    ("utils/pty/src/spawn_helper_tests.rs", "cancelling_startup_after_runtime_shutdown_reaps_helper");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_exit_before_acknowledgement_falls_back");
    ("utils/pty/src/spawn_helper_tests.rs", "pty_helper_establishes_a_controlling_terminal_without_forking");
    ("utils/pty/src/spawn_helper_tests.rs", "pty_helper_preserves_portable_signal_exit_status");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_dispatch_before_rust_initializes_argv");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_bootstrap_failure_falls_back_to_direct_spawn");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_control_socket_survives_closed_stdio");
    ("utils/pty/src/spawn_helper_tests.rs", "helper_descriptor_pressure_falls_back_to_direct_spawn");
    ("utils/pty/src/spawn_helper_tests.rs", "parent_loader_environment_does_not_disable_helper_dispatch");
    ("utils/pty/src/win/job_tests.rs", "background_launches_keep_consoles_hidden_when_containment_fails");
    ("utils/pty/src/win/psuedocon_tests.rs", "output_closes_after_client_exit_while_session_is_retained");
    ("utils/pty/src/win/psuedocon_tests.rs", "output_remains_open_for_surviving_console_child");
    ("utils/pty/src/win/psuedocon_tests.rs", "output_closes_after_termination_while_session_is_retained");
    ("utils/pty/src/windows_input_tests.rs", "normalizes_terminal_input_without_changing_text_or_ctrl_c");
    ("utils/pty/src/windows_tests.rs", "piped_child_has_no_console_with_or_without_job_containment");
    ("utils/pty/src/windows_tests.rs", "terminate_kills_descendants_for_best_effort_pipe_and_atomic_conpty");
    ("utils/pty/src/windows_tests.rs", "normal_exit_preserves_descendants_for_pipe_and_conpty");
    ("utils/pty/src/windows_tests.rs", "contained_spawn_owns_immediate_descendant");
    ("utils/pty/src/windows_tests.rs", "rejected_job_assignment_resumes_existing_job_member");
    ("utils/pty/src/windows_tests.rs", "conpty_delivers_input_to_foreground_children");
    ("utils/pty/src/windows_tests.rs", "conpty_ctrl_c_interrupts_powershell_foreground_child");
    ("utils/pty/tests/conpty_search_path.rs", "conpty_ignores_dll_in_current_directory");
    ("utils/pty/tests/macos_pipe_spawn.rs", "pipe_commands_avoid_fork");
    ("utils/pty/tests/macos_pipe_spawn.rs", "pipe_child");
  ]

let uds_goldens : (string * string) list =
  [
    ("uds/src/lib_tests.rs", "private_directory_rejects_volume_roots");
    ("uds/src/lib_tests.rs", "private_directory_rejects_junctions");
    ("uds/src/lib_tests.rs", "socket_validation_pins_private_directory_without_creating_missing_paths");
    ("uds/src/lib_tests.rs", "socket_validation_rejects_broad_acl_without_repairing_it");
    ("uds/src/lib_tests.rs", "private_directory_supports_extended_length_paths");
    ("uds/src/lib_tests.rs", "private_directory_acl_is_user_only_and_inherited_by_files");
    ("uds/src/lib_tests.rs", "prepare_private_socket_directory_creates_directory");
    ("uds/src/lib_tests.rs", "prepare_private_socket_directory_sets_existing_permissions_to_owner_only");
    ("uds/src/lib_tests.rs", "regular_file_path_is_not_stale_socket_path");
    ("uds/src/lib_tests.rs", "bound_listener_path_is_stale_socket_path");
    ("uds/src/lib_tests.rs", "stream_round_trips_data_between_listener_and_client");
    ("uds/src/lib_tests.rs", "implicit_peer_validation_rejects_elevated_listener");
  ]

let network_proxy_small_goldens : (string * string) list =
  [
    ("network-proxy/src/authorization_path_tests.rs", "accepts_unambiguous_paths");
    ("network-proxy/src/authorization_path_tests.rs", "rejects_paths_with_ambiguous_segments_or_encodings");
    ("network-proxy/src/body_budget_tests.rs", "fragmented_body_collection_releases_chunks_and_enforces_the_byte_limit");
    ("network-proxy/src/body_budget_tests.rs", "body_keeps_buffer_lease_and_nested_stages_reuse_it");
    ("network-proxy/src/request_disconnect_tests.rs", "disconnect_is_published_before_policy_cleanup");
    ("network-proxy/src/request_disconnect_tests.rs", "completed_policy_request_is_not_a_disconnect");
    ("network-proxy/src/secret_substitution_tests.rs", "substitutes_split_markers_and_updates_framing");
    ("network-proxy/src/secret_substitution_tests.rs", "scope_overflow_encoding_trailers_and_ambiguous_matches_fail_closed");
    ("network-proxy/src/secret_substitution_tests.rs", "rejects_duplicate_bindings_recursive_values_and_redacts_secrets");
    ("network-proxy/src/secret_substitution_tests.rs", "rejects_integrity_headers_and_preserves_original_validation");
    ("network-proxy/src/secret_substitution_tests.rs", "rejects_excessive_search_work_before_scanning_shared_prefixes");
    ("network-proxy/src/system_dns_tests.rs", "windows_lookups_do_not_expand_dns_search_suffixes");
    ("network-proxy/src/system_dns_tests.rs", "native_resolution_supports_both_address_families");
    ("network-proxy/src/system_dns_tests.rs", "connector_reaches_native_hostname_over_ipv4_and_ipv6");
    ("network-proxy/src/system_dns_tests.rs", "native_resolution_preserves_local_network_rejection");
    ("network-proxy/src/system_dns_tests.rs", "connector_resolves_upstream_proxy_instead_of_destination");
    ("network-proxy/src/tcp_upstream_tests.rs", "socks_tcp_waits_for_http_connect_and_preserves_the_tunnel");
    ("network-proxy/src/tcp_upstream_tests.rs", "remote_dns_requires_policy_independent_of_the_resolved_ip");
  ]

let goldens_unique goldens =
  List.length (List.sort_uniq compare goldens) = List.length goldens

(* ---- 11. differential scan extension 200-239 ---- *)

type scan_entry = {
  scan_id : int;
  scan_surface : string;
  scan_upstream : string;
  scan_module : string;
}

let differential_surfaces_network_proxy : scan_entry list =
  [
    { scan_id = 200; scan_surface = "shell snapshot capture script bash/zsh/sh"; scan_upstream = "shell-command/src/shell_snapshot_capture.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 201; scan_surface = "shell snapshot source replay group markers"; scan_upstream = "shell-command/src/shell_snapshot_capture.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 202; scan_surface = "posix ENV path expansion helper forms"; scan_upstream = "shell-command/src/shell_snapshot.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 203; scan_surface = "export declaration capture bash/zsh/sh"; scan_upstream = "shell-command/src/shell_snapshot_exports.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 204; scan_surface = "captured snapshot parse complete records"; scan_upstream = "shell-command/src/shell_snapshot_capture.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 205; scan_surface = "sh declaration environment synthesis quoting"; scan_upstream = "shell-command/src/shell_snapshot_capture.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 206; scan_surface = "zsh tied array decode + separator"; scan_upstream = "shell-command/src/shell_snapshot_capture.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 207; scan_surface = "snapshot render policy admitted exports"; scan_upstream = "shell-command/src/shell_snapshot_render.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 208; scan_surface = "credential alias splice allowed key"; scan_upstream = "shell-command/src/shell_snapshot_credentials.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 209; scan_surface = "credential alias short dummy confirmation"; scan_upstream = "shell-command/src/shell_snapshot_credentials.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 210; scan_surface = "tied array credential crossing element reject"; scan_upstream = "shell-command/src/shell_snapshot_credentials.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 211; scan_surface = "brokered credential restore exports xtrace"; scan_upstream = "shell-command/src/shell_snapshot_restore.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 212; scan_surface = "guardian tool descriptions fragment markers"; scan_upstream = "guardian-context/src/guardian_tool_descriptions.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 213; scan_surface = "sender user messages shared section notice"; scan_upstream = "guardian-context/src/sender_user_messages.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 214; scan_surface = "shell snapshot test suite 28 goldens"; scan_upstream = "shell-command/src/shell_snapshot_tests.rs"; scan_module = "codex_shell_snapshot" };
    { scan_id = 215; scan_surface = "authorization path unambiguous segments"; scan_upstream = "network-proxy/src/authorization_path.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 216; scan_surface = "body budget lease slots + framing predicates"; scan_upstream = "network-proxy/src/body_budget.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 217; scan_surface = "body collect limit trailers capacity growth"; scan_upstream = "network-proxy/src/body_budget.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 218; scan_surface = "environment policy compose denials sockets"; scan_upstream = "network-proxy/src/environment_policy.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 219; scan_surface = "socket path absolute windows syntax"; scan_upstream = "network-proxy/src/socket_path.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 220; scan_surface = "request cancellation first reason wins"; scan_upstream = "network-proxy/src/request_cancellation.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 221; scan_surface = "request disconnect publish before cleanup"; scan_upstream = "network-proxy/src/request_disconnect.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 222; scan_surface = "system dns lookup name + txt refusal"; scan_upstream = "network-proxy/src/system_dns.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 223; scan_surface = "secret substitution config validate bounds"; scan_upstream = "network-proxy/src/secret_substitution.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 224; scan_surface = "secret substitution apply search work limit"; scan_upstream = "network-proxy/src/secret_substitution.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 225; scan_surface = "http transaction fingerprint validity"; scan_upstream = "network-proxy/src/transaction.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 226; scan_surface = "http transaction capture origin + framing"; scan_upstream = "network-proxy/src/transaction.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 227; scan_surface = "tcp upstream connect decision order"; scan_upstream = "network-proxy/src/tcp_upstream.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 228; scan_surface = "guardian-context test goldens registry 87"; scan_upstream = "guardian-context/src/*_tests.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 229; scan_surface = "pty test goldens registry 67"; scan_upstream = "utils/pty/src/*_tests.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 230; scan_surface = "uds test goldens registry 12"; scan_upstream = "uds/src/lib_tests.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 231; scan_surface = "network-proxy small test goldens 18"; scan_upstream = "network-proxy/src/*_tests.rs"; scan_module = "codex_network_proxy_request_policy" };
    { scan_id = 232; scan_surface = "seatbelt profile bytes precision recheck"; scan_upstream = "sandboxing/src/seatbelt.rs"; scan_module = "codex_seatbelt_windows" };
    { scan_id = 233; scan_surface = "windows overrides resolve precision recheck"; scan_upstream = "sandboxing/src/windows.rs"; scan_module = "codex_seatbelt_windows" };
    { scan_id = 234; scan_surface = "mxc prepare exit taxonomy precision recheck"; scan_upstream = "mxc-sandbox/src/lib.rs"; scan_module = "codex_platform_effect_plans" };
    { scan_id = 235; scan_surface = "linux helper stage order precision recheck"; scan_upstream = "linux-sandbox/src/linux_run_main.rs"; scan_module = "codex_helper_stage_order" };
    { scan_id = 236; scan_surface = "execpolicy starlark corners precision recheck"; scan_upstream = "execpolicy/src/parser.rs"; scan_module = "codex_starlark_value_semantics" };
    { scan_id = 237; scan_surface = "guardian transcript composition recheck"; scan_upstream = "guardian-context/src/transcript.rs"; scan_module = "codex_guardian_transcript" };
    { scan_id = 238; scan_surface = "windows service ipc validate precision recheck"; scan_upstream = "windows-sandbox-service/src/ipc.rs"; scan_module = "codex_sandbox_summary_debug_service" };
    { scan_id = 239; scan_surface = "scan registry 200-239 uniqueness"; scan_upstream = "occx/lib/sandbox/codex_network_proxy_request_policy.ml"; scan_module = "codex_network_proxy_request_policy" };
  ]

let differential_network_proxy_count =
  List.length differential_surfaces_network_proxy

let differential_network_proxy_ids_unique =
  goldens_unique
    (List.map
       (fun entry -> (string_of_int entry.scan_id, entry.scan_surface))
       differential_surfaces_network_proxy)

let differential_network_proxy_nonempty =
  List.for_all
    (fun entry ->
      entry.scan_surface <> "" && entry.scan_upstream <> ""
      && entry.scan_module <> "")
    differential_surfaces_network_proxy

(* ---- 12. network proxy pure hold checks (compile-checked) ---- *)

let proxy_pure_surfaces_hold =
  differential_network_proxy_count = 40
  && differential_network_proxy_ids_unique
  && differential_network_proxy_nonempty
  && List.length guardian_context_goldens = 87
  && List.length pty_goldens = 67
  && List.length uds_goldens = 12
  && List.length network_proxy_small_goldens = 18
  && goldens_unique guardian_context_goldens
  && goldens_unique pty_goldens
  && is_safe_for_authorization "/v1/models"
  && not (is_safe_for_authorization "/v1/%2e%2e/admin")
  && not (is_safe_for_authorization "/v1/a;b")
  && socket_path_is_absolute Windows_convention "C:\\sock\\a"
  && not (socket_path_is_absolute Posix_convention "relative/sock")
  && system_dns_lookup_name ~windows:true "example.com.."
     = "example.com."
  && supported_method "GET"
  && not (supported_method "CONNECT")
