(* Unit-test transcription round 25 (appserver line,
   tui-support third round): thread/metadata/update
   gitInfo value arms, semantic 1:1 from upstream
   app-server/src/request_processors/thread_processor.rs
   (thread_metadata_update_response_inner guard order:
   thread id parse, project existence, at-least-one-field,
   then gitInfo at-least-one-field, originUrl
   normalize+SanitizedGitUrl::try_from rejecting with
   invalid_request "gitInfo.originUrl must be a valid Git
   remote", then sha, then branch normalize; explicit
   null clears, absent preserves, values trim and reject
   empty) and protocol/src/sanitized_git_url.rs
   (SanitizedGitUrl::try_from: remote-helper prefix peel
   with whitespace command payloads rejected, URL and
   SCP-style parsing, credentials removed, only the
   exact SSH user "git" without a password preserved,
   http/https query/fragment outside the authority,
   non-http credentials may contain ?/#, file://
   userinfo removed, SCP IPv6 opaque paths).

   Fail-open cluster this round closes: the production
   metadata arm normalized sha/branch/originUrl in that
   order and ran a strip-userinfo helper that never
   rejected, so a malformed originUrl was stored
   verbatim, SCP-style alice@host:path and helper
   ext::command payloads persisted their embedded
   credentials/secrets in thread gitInfo (echoed on
   every thread read), ssh://git@host lost its
   conventional user, and a doubly-empty sha+originUrl
   reported the sha arm instead of upstream's originUrl
   arm.  Validation also has to stay ahead of the store
   lookup/mutation: a rejected originUrl must not move
   the project assignment or daybreak flag either.

   Lion four-class: pure semantic = the guard decisions
   and sanitize projection below; mock IO = in-process
   dispatch probes in codex_selftest.ml (rejections
   carry upstream code/wording, leak no secret, and
   leave stored gitInfo/project/daybreak untouched;
   sanitized spellings echo in the response); blocked =
   gix-url's full grammar beyond the arms transcribed
   here (exotic schemes/host spellings stay registered,
   not fake-accepted: anything outside the transcribed
   shapes rejects), rollout-load legacy origin
   discarding (deserialize_optional_sanitized_git_url,
   store-load surface), and the 14 native census arms
   (13 windows / 1 macOS, re-audited this round, none
   fake-converted); implementation detail = the exact
   gix parse error text (upstream collapses it to the
   one invalid-remote wording).  ococ overlap: none
   (no app-server thread/metadata surface); registered
   only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/thread_processor.rs";
    "protocol/src/sanitized_git_url.rs";
  ]

let invalid_request_code = -32600
let invalid_remote_message =
  "gitInfo.originUrl must be a valid Git remote"

(* ---------- small string helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let find_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some 0 else go 0

let split_once sep s =
  match find_sub s sep with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length sep)
            (String.length s - i - String.length sep) )

let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r'
let is_control c = c < '\x20' || c = '\x7f'

let any_char pred s =
  let rec go i =
    i < String.length s && (pred s.[i] || go (i + 1))
  in
  go 0

let all_chars pred s = not (any_char (fun c -> not (pred c)) s)

let is_alnum c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')

let is_digit c = c >= '0' && c <= '9'

(* ---------- SanitizedGitUrl::try_from ---------- *)

let invalid_remote = Error "invalid git remote URL"

(* Host[:port] authority tail validation (bracketed IPv6
   or a plain host).  Permissive on host spelling,
   strict on delimiters, brackets and port shape. *)
let valid_host_port host_port =
  if host_port = "" then false
  else if host_port.[0] = '[' then
    match String.index_opt host_port ']' with
    | None -> false
    | Some close ->
        let inside = String.sub host_port 1 (close - 1) in
        let rest =
          String.sub host_port (close + 1)
            (String.length host_port - close - 1)
        in
        inside <> ""
        && all_chars
             (fun c ->
               is_alnum c || c = ':' || c = '.' || c = '%'
               || c = '-' || c = '_')
             inside
        && (rest = ""
           || (String.length rest > 1
              && rest.[0] = ':'
              && all_chars is_digit
                   (String.sub rest 1 (String.length rest - 1))
              && (try
                    int_of_string
                      (String.sub rest 1 (String.length rest - 1))
                    <= 65535
                  with _ -> false)))
  else
    let host, port_ok =
      match String.rindex_opt host_port ':' with
      | None -> (host_port, true)
      | Some i ->
          let port =
            String.sub host_port (i + 1)
              (String.length host_port - i - 1)
          in
          ( String.sub host_port 0 i,
            port <> "" && all_chars is_digit port
            && (try int_of_string port <= 65535 with _ -> false) )
    in
    host <> "" && port_ok
    && not
         (any_char
            (fun c ->
              is_space c || is_control c || c = '/' || c = '?'
              || c = '#' || c = '@' || c = '[' || c = ']'
              || c = ':' || c = '\\')
            host)

let valid_scheme scheme =
  scheme <> ""
  && (let c = scheme.[0] in
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
  && all_chars (fun c -> is_alnum c || c = '+' || c = '-' || c = '.')
       scheme

(* URL form: scheme://[userinfo@]host[:port][suffix].
   Reconstruction touches only the authority, so
   percent-encoded paths survive byte-for-byte. *)
let sanitize_url_form ~prefix ~original address =
  match split_once "://" address with
  | None -> invalid_remote
  | Some (scheme, rest) ->
      if not (valid_scheme scheme) then invalid_remote
      else if any_char (fun c -> is_space c || is_control c) address
      then invalid_remote
      else
        let lower = String.lowercase_ascii scheme in
        let authority_end =
          let candidates =
            if lower = "http" || lower = "https" then
              [ '/'; '?'; '#' ]
            else [ '/' ]
          in
          List.fold_left
            (fun acc c ->
              match (acc, String.index_opt rest c) with
              | None, found -> found
              | Some i, Some j -> Some (min i j)
              | some, None -> some)
            None candidates
          |> Option.value ~default:(String.length rest)
        in
        let authority = String.sub rest 0 authority_end in
        let suffix =
          String.sub rest authority_end
            (String.length rest - authority_end)
        in
        let userinfo, host_port =
          match String.rindex_opt authority '@' with
          | None -> (None, authority)
          | Some at ->
              ( Some (String.sub authority 0 at),
                String.sub authority (at + 1)
                  (String.length authority - at - 1) )
        in
        if lower = "file" && authority = "" then
          if suffix = "" || suffix = "/" then invalid_remote
          else Ok original
        else if not (valid_host_port host_port) then invalid_remote
        else
          match userinfo with
          | None -> Ok original
          | Some userinfo ->
              let user, has_password =
                match String.index_opt userinfo ':' with
                | None -> (userinfo, false)
                | Some i -> (String.sub userinfo 0 i, true)
              in
              if user = "" then invalid_remote
              else if lower = "ssh" && user = "git" && not has_password
              then Ok original
              else
                let kept_user =
                  if lower = "ssh" && user = "git" then "git@"
                  else ""
                in
                Ok
                  (prefix ^ scheme ^ "://" ^ kept_user ^ host_port
                 ^ suffix)

(* SCP-style IPv6: [user@][host]:opaque-path.  The path
   is opaque (spaces and %-escapes survive). *)
let sanitize_scp_ipv6 ~prefix ~original address =
  let user, bracketed =
    match split_once "@[" address with
    | Some (user, rest) -> (Some user, "[" ^ rest)
    | None -> (None, address)
  in
  match String.index_opt bracketed ']' with
  | None -> invalid_remote
  | Some close ->
      let host_port = String.sub bracketed 0 (close + 1) in
      let after =
        String.sub bracketed (close + 1)
          (String.length bracketed - close - 1)
      in
      if
        (not (valid_host_port host_port))
        || String.length after < 2
        || after.[0] <> ':'
        || any_char is_control address
      then invalid_remote
      else
        match user with
        | None -> Ok original
        | Some "" -> invalid_remote
        | Some user
          when any_char
                 (fun c ->
                   is_space c || is_control c || c = '@' || c = ':')
                 user ->
            invalid_remote
        | Some "git" -> Ok original
        | Some _ -> Ok (prefix ^ bracketed)

(* SCP-style [user@]host:path and local/relative paths. *)
let sanitize_scp_or_path ~prefix ~original address =
  if any_char is_control address then invalid_remote
  else
    let colon = String.index_opt address ':' in
    let slash = String.index_opt address '/' in
    let scp_colon =
      match (colon, slash) with
      | Some c, Some s -> if c < s then Some c else None
      | Some c, None -> Some c
      | None, _ -> None
    in
    match scp_colon with
    | Some c ->
        let left = String.sub address 0 c in
        let path =
          String.sub address (c + 1) (String.length address - c - 1)
        in
        let user, host =
          match String.rindex_opt left '@' with
          | None -> (None, left)
          | Some at ->
              ( Some (String.sub left 0 at),
                String.sub left (at + 1)
                  (String.length left - at - 1) )
        in
        (* alice:secret@host:path reads as host "alice"
           with an @ in the first path segment; that is
           the password-in-SCP shape and fails closed
           instead of persisting the secret. *)
        let first_segment =
          match String.index_opt path '/' with
          | None -> path
          | Some i -> String.sub path 0 i
        in
        if
          left = "" || path = "" || host = ""
          || any_char
               (fun ch ->
                 is_space ch || ch = '[' || ch = ']' || ch = '\\')
               left
          || (user = None && String.contains first_segment '@')
        then invalid_remote
        else
          (match user with
          | None -> Ok original
          | Some "" -> invalid_remote
          | Some "git" -> Ok original
          | Some _ -> Ok (prefix ^ host ^ ":" ^ path))
    | None ->
        (* Local or relative path.  A bare token with
           whitespace or an @ before any slash is not a
           path shape we accept (not-a-url with spaces,
           alice@example.com); real paths keep working. *)
        let at_before_slash =
          match (String.index_opt address '@', slash) with
          | Some a, Some s -> a < s
          | Some _, None -> true
          | None, _ -> false
        in
        let path_like =
          starts_with "/" address || starts_with "./" address
          || starts_with "../" address || starts_with "~/" address
          || slash <> None
        in
        if
          address = "" || at_before_slash
          || (any_char is_space address && not path_like)
        then invalid_remote
        else Ok original

let sanitize_origin_url value =
  (* Peel remote-helper prefixes (transport::) without
     recursion; a first-level payload containing
     whitespace is an opaque helper command line and
     rejects before any of it can persist. *)
  let rec peel first prefix address =
    match split_once "::" address with
    | Some (transport, nested)
      when transport <> ""
           && all_chars
                (fun c -> is_alnum c || c = '+' || c = '-' || c = '.')
                transport ->
        if first && any_char is_space nested then invalid_remote
        else peel false (prefix ^ transport ^ "::") nested
    | _ -> Ok (prefix, address)
  in
  match peel true "" value with
  | Error _ as error -> error
  | Ok (_, "") -> invalid_remote
  | Ok (prefix, address) ->
      if find_sub address "://" <> None then
        sanitize_url_form ~prefix ~original:value address
      else if
        starts_with "[" address || find_sub address "@[" <> None
      then sanitize_scp_ipv6 ~prefix ~original:value address
      else sanitize_scp_or_path ~prefix ~original:value address

(* ---------- gitInfo patch guard order ---------- *)

type field = Absent | Clear | Value of string

type patch = {
  sha : string option option;
  branch : string option option;
  origin_url : string option option;
}

let normalize_field ~name = function
  | Absent -> Ok None
  | Clear -> Ok (Some None)
  | Value raw ->
      let value = String.trim raw in
      if value = "" then Error (name ^ " must not be empty")
      else Ok (Some (Some value))

let ( let* ) result f =
  match result with Ok value -> f value | Error _ as error -> error

(* thread_metadata_update_response_inner gitInfo arm:
   at-least-one-field, originUrl normalize+sanitize,
   sha normalize, branch normalize. *)
let validate_git_info ~sha ~branch ~origin_url =
  if sha = Absent && branch = Absent && origin_url = Absent then
    Error "gitInfo must include at least one field"
  else
    let* origin_url =
      let* normalized =
        normalize_field ~name:"gitInfo.originUrl" origin_url
      in
      match normalized with
      | Some (Some raw) -> (
          match sanitize_origin_url raw with
          | Ok sanitized -> Ok (Some (Some sanitized))
          | Error _ -> Error invalid_remote_message)
      | other -> Ok other
    in
    let* sha = normalize_field ~name:"gitInfo.sha" sha in
    let* branch = normalize_field ~name:"gitInfo.branch" branch in
    Ok { sha; branch; origin_url }
