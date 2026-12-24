(* SanitizedGitUrl (tools side, fix round 11 / pass 12).
   Upstream: protocol/src/sanitized_git_url.rs (163 lines)
   + sanitized_git_url_tests.rs, transcribed 1:1 including
   the remote-helper peel, the SCP-style IPv6 fallback for
   the gix-url misparse, the http/https-only authority
   terminators ('?'/'#' are authority text on other
   transports), and the preserve-original-text rule when
   no credential needs removal.  The gix-url parse beneath
   it (Url::try_from: scheme, user, password) is modeled
   here for the shapes git remotes take: scheme://
   authority URLs, SCP-style [user@]host:path (ssh), and
   local paths (file).  Malformed input fails closed with
   the upstream wording and never echoes the input, so an
   embedded credential cannot leak through an error.
   ococ overlap: the protocol partition carries its own
   sanitized-url shapes; registered, not replaced (this
   copy serves the git-utils remotes effect, whose
   upstream crate depends on protocol's type). *)

let invalid = Error "invalid git remote URL"

type parsed = {
  scheme : string; (* lower-cased gix Scheme name *)
  user : string option;
  password : string option;
}

let is_scheme_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '+' || c = '-' || c = '.'

let find_sub s needle start =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = needle then Some i
    else go (i + 1)
  in
  go start

let rfind_char s c =
  let rec go i =
    if i < 0 then None else if s.[i] = c then Some i else go (i - 1)
  in
  go (String.length s - 1)

let split_once s needle =
  match find_sub s needle 0 with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length needle)
            (String.length s - i - String.length needle) )

let has_whitespace s =
  String.exists
    (fun c ->
      c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\011'
      || c = '\012')
    s

(* Host/port validation for the authority form: bracketed
   IPv6 must close and carry only an optional numeric
   port; a bare host may carry one numeric port.  An
   empty host is malformed except for file://, where gix
   stores the whole authority as host text. *)
let valid_host_port ~allow_empty host_port =
  if host_port = "" then allow_empty
  else if host_port.[0] = '[' then
    match String.index_opt host_port ']' with
    | None -> false
    | Some close ->
        let rest =
          String.sub host_port (close + 1)
            (String.length host_port - close - 1)
        in
        rest = ""
        || (String.length rest > 1
            && rest.[0] = ':'
            && String.for_all
                 (fun c -> c >= '0' && c <= '9')
                 (String.sub rest 1 (String.length rest - 1)))
  else
    match rfind_char host_port ':' with
    | None -> not (String.contains host_port '[' || String.contains host_port ']')
    | Some colon ->
        let host = String.sub host_port 0 colon in
        let port =
          String.sub host_port (colon + 1)
            (String.length host_port - colon - 1)
        in
        host <> ""
        && (not (String.contains host ':'))
        && port <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') port
        &&
        (match int_of_string_opt port with
         | Some p -> p <= 65535
         | None -> false)

(* gix Url::try_from model.  Whitespace anywhere in a
   scheme:// URL is malformed; SCP paths are opaque. *)
let parse_url value =
  if value = "" then invalid
  else
    match split_once value "://" with
    | Some (scheme, authority_and_path) ->
        if
          scheme = ""
          || not (String.for_all is_scheme_char scheme)
          || has_whitespace value
        then invalid
        else
          let scheme_lower = String.lowercase_ascii scheme in
          let authority_end =
            let terminators =
              if scheme_lower = "http" || scheme_lower = "https"
              then [ '/'; '?'; '#' ]
              else [ '/' ]
            in
            let rec go i =
              if i >= String.length authority_and_path then
                String.length authority_and_path
              else if List.mem authority_and_path.[i] terminators
              then i
              else go (i + 1)
            in
            go 0
          in
          let authority =
            String.sub authority_and_path 0 authority_end
          in
          let userinfo, host_port =
            match rfind_char authority '@' with
            | Some at ->
                ( Some (String.sub authority 0 at),
                  String.sub authority (at + 1)
                    (String.length authority - at - 1) )
            | None -> (None, authority)
          in
          if
            not
              (valid_host_port
                 ~allow_empty:(scheme_lower = "file")
                 host_port)
          then invalid
          else
            (* gix exposes no userinfo for file:// (the whole
               authority is host text); the sanitizer's own
               authority rebuild still strips it. *)
            let user, password =
              if scheme_lower = "file" then (None, None)
              else
                match userinfo with
                | None -> (None, None)
                | Some info -> (
                    match String.index_opt info ':' with
                    | Some colon ->
                        ( Some (String.sub info 0 colon),
                          Some
                            (String.sub info (colon + 1)
                               (String.length info - colon - 1)) )
                    | None -> (Some info, None))
            in
            if user = Some "" then invalid
            else Ok { scheme = scheme_lower; user; password }
    | None -> (
        (* SCP-style [user@]host:path: the colon precedes any
           slash.  Anything else is a local path (file). *)
        let colon = String.index_opt value ':' in
        let slash = String.index_opt value '/' in
        match colon with
        | Some colon
          when (match slash with
                | None -> true
                | Some slash -> colon < slash) ->
            let authority = String.sub value 0 colon in
            let path =
              String.sub value (colon + 1)
                (String.length value - colon - 1)
            in
            if authority = "" || path = "" then invalid
            else
              let user, host =
                match rfind_char authority '@' with
                | Some at ->
                    ( Some (String.sub authority 0 at),
                      String.sub authority (at + 1)
                        (String.length authority - at - 1) )
                | None -> (None, authority)
              in
              if host = "" || user = Some "" then invalid
              else if
                String.contains host '[' || String.contains host ']'
              then
                (* gix mistakes an IPv6 colon for the SCP
                   separator here; the caller fallback handles
                   the bracketed form, so this parse fails. *)
                invalid
              else Ok { scheme = "ssh"; user; password = None }
        | _ -> Ok { scheme = "file"; user = None; password = None })

(* SanitizedGitUrl::try_from, 1:1. *)
let try_from value =
  (* Remote helpers wrap another remote: peel prefixes
     without recursion.  The first nested payload is
     scanned once for whitespace (helper command lines
     can hide arbitrary secrets) and rejected. *)
  let rec peel address =
    match split_once address "::" with
    | Some (transport, nested)
      when transport <> ""
           && String.for_all
                (fun c -> is_scheme_char c)
                transport ->
        if String.length address = String.length value
           && has_whitespace nested
        then None
        else peel nested
    | _ -> Some address
  in
  match peel value with
  | None -> invalid
  | Some address ->
      let helper_prefix =
        String.sub value 0
          (String.length value - String.length address)
      in
      let original = value in
      let value = address in
      let parsed =
        match parse_url value with
        | Ok parsed -> Ok parsed
        | Error _ -> (
            (* gix mistakes an IPv6 address's first colon for
               the SCP path separator when a username comes
               before the bracketed host. *)
            match split_once value "@" with
            | None -> invalid
            | Some (user, host_and_path) -> (
                let bracketed =
                  if
                    String.length host_and_path > 0
                    && host_and_path.[0] = '['
                  then
                    split_once
                      (String.sub host_and_path 1
                         (String.length host_and_path - 1))
                      "]:"
                  else None
                in
                match bracketed with
                | None -> invalid
                | Some (host, path) ->
                    if user = "" || path = "" then invalid
                    else
                      (* SCP paths are opaque and can contain
                         characters URL parsing rejects; validate
                         only user/host through an ssh URL. *)
                      let ssh_url =
                        Printf.sprintf "ssh://%s@[%s]/" user host
                      in
                      (match parse_url ssh_url with
                       | Ok _ ->
                           Ok
                             { scheme = "ssh";
                               user = Some user;
                               password = None }
                       | Error _ -> invalid)))
      in
      (match parsed with
       | Error _ -> invalid
       | Ok url ->
           (* SSH's conventional `git` user is a transport
              identity, not a secret; every other username
              and all passwords must be removed. *)
           let preserve_ssh_git_user =
             url.scheme = "ssh" && url.user = Some "git"
           in
           (match split_once value "://" with
            | Some (scheme, authority_and_path) ->
                (* Git treats '?' and '#' as authority text on
                   non-HTTP transports.  The scheme comparison
                   is on the original text, case-sensitive. *)
                let authority_end =
                  let terminators =
                    if scheme = "http" || scheme = "https" then
                      [ '/'; '?'; '#' ]
                    else [ '/' ]
                  in
                  let rec go i =
                    if i >= String.length authority_and_path then
                      String.length authority_and_path
                    else if
                      List.mem authority_and_path.[i] terminators
                    then i
                    else go (i + 1)
                  in
                  go 0
                in
                let authority =
                  String.sub authority_and_path 0 authority_end
                in
                let path =
                  String.sub authority_and_path authority_end
                    (String.length authority_and_path - authority_end)
                in
                (match rfind_char authority '@' with
                 | None -> Ok original
                 | Some at ->
                     let host =
                       String.sub authority (at + 1)
                         (String.length authority - at - 1)
                     in
                     if preserve_ssh_git_user && url.password = None
                     then Ok original
                     else
                       let user =
                         if preserve_ssh_git_user then "git@" else ""
                       in
                       Ok
                         (Printf.sprintf "%s%s://%s%s%s"
                            helper_prefix scheme user host path))
            | None ->
                (* Parsed serialization can alter Git paths, so
                   preserve the exact original representation
                   whenever no credential needs removal. *)
                if
                  url.password = None
                  && (url.user = None || preserve_ssh_git_user)
                then Ok original
                else
                  (* SCP-style: remove only `user@`, leave the
                     original `host:path` untouched. *)
                  let authority_end =
                    match String.index_opt value ':' with
                    | Some i -> i
                    | None -> String.length value
                  in
                  let rec rfind i =
                    if i < 0 then None
                    else if value.[i] = '@' then Some i
                    else rfind (i - 1)
                  in
                  (match rfind (authority_end - 1) with
                   | None -> invalid
                   | Some user_end ->
                       Ok
                         (helper_prefix
                          ^ String.sub value (user_end + 1)
                              (String.length value - user_end - 1)))))

let is_ok value =
  match try_from value with Ok _ -> true | Error _ -> false
