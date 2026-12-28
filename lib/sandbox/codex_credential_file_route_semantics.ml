(* Completeness deepening round 15 (second module): credential
   file masking + execution file routes (2026-12-24).

   Semantic 1:1 transcription against upstream 52baeae of
   credential_broker/file.rs (136: mask_credential_file,
   CredentialFileExtraction whole-file / capture-group-1) and
   credential_broker/file_routes.rs (192:
   ExecutionFileCredentials Default/prepare/revoke/
   requires_tls/selected_authorization), previously reached
   only through Codex_credential_broker_policy bounds
   (admissibility counts) and destination parsing.  Capture
   extraction runs a capture-tracking backtracking matcher
   over the Codex_credential_broker_live_table regex AST
   (group numbering is opening-paren order, leftmost-first,
   empty matches advance one UTF-8 char, as regex::captures_iter).
   Host effects enter as injected inputs at the upstream call
   boundary: placeholder randomness (upstream rand Alphanumeric
   sample_string, 16 attempts).  UTF-8 validation, route
   table, authorization selection and base64 execute for real
   on this Linux host; live listener/TLS execution remains
   unverified (platform_verified = false).  Registered
   approximations: Url/Uri parsing in selected_authorization
   is the authority/path split below with uri.path == url.path
   checked on the raw path; HeaderValue sensitivity is the
   returned flag.  ococ overlap registered only: no ococ
   credential broker; destination parsing/matching and the
   regex AST reused copy-style from existing occx modules. *)

let platform_verified = false

module P = Codex_credential_broker_policy
module B = Codex_credential_broker_live_table
module Dm = Codex_domain_matcher
module Req = Codex_network_proxy_request_policy
module S = Codex_proxy_state_secret_context_semantics

let lower = String.lowercase_ascii
let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0
let trim_start_spaces s =
  let rec go i =
    if i < String.length s && s.[i] = ' ' then go (i + 1) else i
  in
  let i = go 0 in
  String.sub s i (String.length s - i)
let trim_end_chars chars s =
  let rec go i =
    if i > 0 && List.mem s.[i - 1] chars then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

(* ---- base64 STANDARD (file_routes selected_authorization) ---- *)

let b64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
let b64_encode s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let b0 = Char.code s.[i] in
      let b1 = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf b64_alphabet.[b0 lsr 2];
      Buffer.add_char buf b64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf
          b64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
      else Buffer.add_char buf '=';
      if i + 2 < n then
        Buffer.add_char buf b64_alphabet.[b2 land 63]
      else Buffer.add_char buf '=';
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf
let b64_decode s =
  let value c =
    match String.index_opt b64_alphabet c with
    | Some i -> Some i
    | None -> None
  in
  let n = String.length s in
  if n mod 4 <> 0 then None
  else
    let padding =
      if n >= 2 && s.[n - 1] = '=' && s.[n - 2] = '=' then 2
      else if n >= 1 && s.[n - 1] = '=' then 1
      else 0
    in
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        let quad = String.sub s i 4 in
        let vals =
          List.map
            (fun c -> if c = '=' then Some 0 else value c)
            [ quad.[0]; quad.[1]; quad.[2]; quad.[3] ]
        in
        match vals with
        | [ Some a; Some b; Some c; Some d ] ->
            (* '=' only in the final quad's padding slots. *)
            let bad_padding =
              (quad.[0] = '=' || quad.[1] = '=')
              || (i + 4 < n && (quad.[2] = '=' || quad.[3] = '='))
              || (padding = 1 && quad.[2] = '=')
              || (padding = 0 && (quad.[2] = '=' || quad.[3] = '='))
            in
            if bad_padding then None
            else begin
              Buffer.add_char buf
                (Char.chr ((a lsl 2) lor (b lsr 4)));
              if not (i + 4 = n && padding = 2) then
                Buffer.add_char buf
                  (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
              if not (i + 4 = n && padding >= 1) then
                Buffer.add_char buf
                  (Char.chr (((c land 3) lsl 6) lor d));
              go (i + 4)
            end
        | _ -> None
    in
    go 0

(* ================================================================= *)
(* credential_broker/file.rs                                         *)
(* ================================================================= *)

let max_credential_file_bytes = 1024 * 1024
let max_credential_file_matches = 1024
let max_credential_file_pattern_bytes = 2048
let max_distinct_credentials = 128
(* 22 random base62 characters provide over 128 bits of entropy. *)
let min_placeholder_bytes = 22
let max_masked_file_bytes =
  max_credential_file_bytes
  + (max_credential_file_matches * min_placeholder_bytes)

type credential_file_extraction =
  | Whole_file
  | Capture_group1 of string

(* Backtracking CPS matcher recording capture spans.
   [captures] is a mutable array of (start, stop) options,
   index 0 unused (whole match tracked by caller).  Group
   numbering must match parse order, so the AST is first
   annotated: Ast_capture nodes in pre-order get 1..n. *)
type annotated_ast =
  | Ann_empty
  | Ann_fail
  | Ann_literal of string * bool
  | Ann_class of B.regex_class
  | Ann_dot of bool
  | Ann_look of B.regex_look
  | Ann_repeat of int * int option * bool * annotated_ast
  | Ann_capture of int * annotated_ast
  | Ann_concat of annotated_ast list
  | Ann_alternation of annotated_ast list
let annotate_captures ast =
  let counter = ref 0 in
  let rec go = function
    | B.Ast_empty -> Ann_empty
    | B.Ast_fail -> Ann_fail
    | B.Ast_literal (s, ci) -> Ann_literal (s, ci)
    | B.Ast_class cls -> Ann_class cls
    | B.Ast_dot dot_all -> Ann_dot dot_all
    | B.Ast_look look -> Ann_look look
    | B.Ast_repeat r ->
        Ann_repeat
          (r.repeat_min, r.repeat_max, r.repeat_greedy, go r.repeat_sub)
    | B.Ast_capture (_, sub) ->
        incr counter;
        let index = !counter in
        Ann_capture (index, go sub)
    | B.Ast_concat items -> Ann_concat (List.map go items)
    | B.Ast_alternation items -> Ann_alternation (List.map go items)
  in
  let annotated = go ast in
  (annotated, !counter)

let rec match_annotated ast text pos captures k =
  let n = String.length text in
  match ast with
  | Ann_empty -> k pos
  | Ann_fail -> false
  | Ann_literal (literal, case_insensitive) ->
      let len = String.length literal in
      pos + len <= n
      && (let slice = String.sub text pos len in
          if case_insensitive then lower slice = lower literal
          else slice = literal)
      && k (pos + len)
  | Ann_class cls ->
      pos < n && B.class_matches cls text.[pos] && k (pos + 1)
  | Ann_dot dot_all ->
      pos < n && (dot_all || text.[pos] <> '\n') && k (pos + 1)
  | Ann_look look -> B.look_holds look text pos && k pos
  | Ann_capture (index, sub) ->
      let saved = captures.(index) in
      let ok =
        match_annotated sub text pos captures (fun stop ->
            captures.(index) <- Some (pos, stop);
            if k stop then true
            else begin
              captures.(index) <- saved;
              false
            end)
      in
      if not ok then captures.(index) <- saved;
      ok
  | Ann_concat items ->
      let rec go items pos =
        match items with
        | [] -> k pos
        | item :: rest ->
            match_annotated item text pos captures (fun next ->
                go rest next)
      in
      go items pos
  | Ann_alternation branches ->
      List.exists
        (fun branch -> match_annotated branch text pos captures k)
        branches
  | Ann_repeat (min_count, max_count, greedy, sub) ->
      let rec go count pos =
        let try_more () =
          (match max_count with
           | Some max_count -> count < max_count
           | None -> true)
          && match_annotated sub text pos captures (fun next ->
                 if next = pos then
                   (* Empty iteration: count it once toward the
                      minimum, then stop repeating. *)
                   count + 1 >= min_count && k next
                 else go (count + 1) next)
        in
        let try_done () = count >= min_count && k pos in
        if greedy then try_more () || try_done ()
        else try_done () || try_more ()
      in
      go 0 pos

(* regex::captures_iter: leftmost-first matches, non-overlapping,
   empty match advances one char.  Each entry is the capture
   array snapshot (index 1 = group 1). *)
let captures_iter ast text =
  let annotated, groups = annotate_captures ast in
  let n = String.length text in
  let rec search start =
    if start > n then None
    else
      let captures = Array.make (groups + 1) None in
      let found = ref None in
      let ok =
        match_annotated annotated text start captures (fun stop ->
            found := Some (stop, Array.copy captures);
            true)
      in
      if ok then
        match !found with
        | Some (stop, snapshot) -> Some (start, stop, snapshot)
        | None -> search (start + 1)
      else search (start + 1)
  in
  let rec collect offset acc =
    match search offset with
    | None -> List.rev acc
    | Some (start, stop, snapshot) ->
        let next =
          if stop > start then stop
          else if stop < n then stop + S.utf8_char_len text stop
          else stop + 1
        in
        collect next ((start, stop, snapshot) :: acc)
  in
  (collect 0 [], groups)

type file_ops = {
  (* rand Alphanumeric.sample_string(rng, len) at the boundary. *)
  op_sample_placeholder : int -> string;
}

let mask_credential_file ops contents extraction on_credential =
  let ensure cond message = if cond then Ok () else Error message in
  let ( >>= ) = Result.bind in
  ensure
    (String.length contents <= max_credential_file_bytes)
    "credential file exceeds size limit"
  >>= fun () ->
  if not (S.utf8_valid contents) then
    Error "credential file is not UTF-8"
  else
    let ranges_result =
      match extraction with
      | Whole_file ->
          (* Keep line terminators for line-oriented readers. *)
          let stop =
            String.length (trim_end_chars [ '\r'; '\n' ] contents)
          in
          if stop = 0 then Ok None else Ok (Some [ (0, stop) ])
      | Capture_group1 pattern ->
          if String.length pattern > max_credential_file_pattern_bytes
          then
            Error "credential file extraction pattern exceeds size limit"
          else
            (match B.parse_regex pattern with
             | Error _ ->
                 Error "invalid credential file extraction pattern"
             | Ok ast ->
                 let matches, groups = captures_iter ast contents in
                 if groups + 1 <= 1 then
                   Error "credential file pattern requires capture group 1"
                 else
                   let rec go index acc = function
                     | [] -> Ok (Some (List.rev acc))
                     | (_, _, snapshot) :: rest ->
                         if index >= max_credential_file_matches then
                           Error "credential file has too many matches"
                         else
                           (match snapshot.(1) with
                            | None ->
                                Error
                                  "credential file capture group 1 was \
                                   absent"
                            | Some (start, stop) ->
                                if start = stop then
                                  go (index + 1) acc rest
                                else
                                  go (index + 1)
                                    ((start, stop) :: acc) rest)
                   in
                   go 0 [] matches)
    in
    (match ranges_result with
     | Error _ as e -> e
     | Ok None -> Ok None
     | Ok (Some []) -> Ok None
     | Ok (Some ranges) ->
         let credentials = ref [] in
         let output = Buffer.create (String.length contents) in
         let previous_end = ref 0 in
         let rec go = function
           | [] -> Ok ()
           | (start, stop) :: rest ->
               if start < !previous_end then
                 Error "credential file captures overlap"
               else begin
                 Buffer.add_string output
                   (String.sub contents !previous_end
                      (start - !previous_end));
                 let real =
                   String.sub contents start (stop - start)
                 in
                 let existing =
                   List.find_opt
                     (fun (value, _) -> value = real)
                     !credentials
                 in
                 let placeholder_result =
                   match existing with
                   | Some (_, placeholder) -> Ok placeholder
                   | None ->
                       if
                         List.length !credentials
                         >= max_distinct_credentials
                       then
                         Error
                           "credential file has too many distinct \
                            captures"
                       else
                         let rec attempt tries =
                           if tries >= 16 then
                             Error
                               "could not generate a unique credential \
                                placeholder"
                           else
                             let candidate =
                               ops.op_sample_placeholder
                                 (max (String.length real)
                                    min_placeholder_bytes)
                             in
                             if
                               (not (contains_sub contents candidate))
                               && not
                                    (List.exists
                                       (fun (_, existing) ->
                                         existing = candidate)
                                       !credentials)
                             then begin
                               credentials :=
                                 !credentials
                                 @ [ (real, candidate) ];
                               Ok candidate
                             end
                             else attempt (tries + 1)
                         in
                         attempt 0
                 in
                 match placeholder_result with
                 | Error _ as e -> e
                 | Ok placeholder ->
                     Buffer.add_string output placeholder;
                     previous_end := stop;
                     go rest
               end
         in
         (match go ranges with
          | Error _ as e -> e
          | Ok () ->
              Buffer.add_string output
                (String.sub contents !previous_end
                   (String.length contents - !previous_end));
              let output = Buffer.contents output in
              if String.length output > max_masked_file_bytes then
                Error "masked credential file exceeds size limit"
              else begin
                (* Callback only after complete validation. *)
                List.iter
                  (fun (real, placeholder) ->
                    on_credential real placeholder)
                  !credentials;
                Ok (Some output)
              end))

(* ================================================================= *)
(* credential_broker/file_routes.rs                                  *)
(* ================================================================= *)

let max_credential_file_routes = 64
let max_credential_file_route_bytes = 16 * 1024
let max_credential_files_per_command = 64

type registered_file = {
  registered_routes : P.credential_destination list;
  (* placeholder -> real *)
  registered_credentials : (string * string) list;
}
(* RwLock<Option<Vec<RegisteredFile>>>: None after revoke. *)
type execution_file_credentials = {
  mutable execution_files : registered_file list option;
}
let default_execution_file_credentials () = { execution_files = Some [] }

let execution_file_prepare ops execution contents extraction https_routes
    allow_local_binding =
  let ensure cond message = if cond then Ok () else Error message in
  let ( >>= ) = Result.bind in
  ensure
    (List.length https_routes <= max_credential_file_routes)
    "too many credential file routes"
  >>= fun () ->
  ensure
    (List.fold_left
       (fun bytes route -> bytes + String.length route)
       0 https_routes
     <= max_credential_file_route_bytes)
    "credential file routes exceed size limit"
  >>= fun () ->
  let rec parse_routes acc = function
    | [] -> Ok (List.rev acc)
    | url :: rest -> (
        match P.parse_credential_file_route url with
        | Error _ as e -> e
        | Ok route -> parse_routes (route :: acc) rest)
  in
  parse_routes [] https_routes >>= fun routes ->
  ensure
    ((not allow_local_binding)
     || not
          (List.exists P.destination_bypasses_proxy_with_local_binding
             routes))
    "credential file destination bypasses the proxy"
  >>= fun () ->
  let credentials = ref [] in
  (match
     mask_credential_file ops contents extraction
       (fun real placeholder ->
         credentials :=
           (placeholder, real)
           :: List.remove_assoc placeholder !credentials)
   with
   | Error _ as e -> e
   | Ok masked -> (
       match execution.execution_files with
       | None -> Error "credential file scope has ended"
       | Some files ->
           if masked <> None && routes <> [] then
             if List.length files >= max_credential_files_per_command
             then Error "too many credential files for this command"
             else if
               List.exists
                 (fun file ->
                   List.exists
                     (fun (placeholder, _) ->
                       List.mem_assoc placeholder
                         file.registered_credentials)
                     !credentials)
                 files
             then Error "duplicate credential file placeholder"
             else begin
               execution.execution_files <-
                 Some
                   (files
                    @ [ { registered_routes = routes;
                          registered_credentials = !credentials } ]);
               Ok masked
             end
           else Ok masked))

let execution_file_revoke execution = execution.execution_files <- None

let execution_file_requires_tls execution host port =
  match execution.execution_files with
  | None -> false
  | Some files ->
      List.exists
        (fun file ->
          List.exists
            (fun route -> P.destination_requires_mitm route host port)
            file.registered_routes)
        files

(* Destination URL split for selected_authorization: scheme,
   host, explicit port, raw path (query/fragment excluded from
   path, as Url::path). *)
type destination_url = {
  url_scheme : string;
  url_host : string;
  url_port : int option;
  url_path : string;
}
let parse_destination_url destination =
  match String.index_opt destination ':' with
  | None -> None
  | Some colon -> (
      let scheme = String.sub destination 0 colon in
      let rest =
        String.sub destination (colon + 1)
          (String.length destination - colon - 1)
      in
      if not (starts_with ~prefix:"//" rest) then None
      else
        let authority_and_path =
          String.sub rest 2 (String.length rest - 2)
        in
        let authority, raw_path =
          match String.index_opt authority_and_path '/' with
          | None -> (authority_and_path, "")
          | Some i ->
              ( String.sub authority_and_path 0 i,
                String.sub authority_and_path i
                  (String.length authority_and_path - i) )
        in
        let path =
          let stop =
            List.fold_left
              (fun acc c ->
                match String.index_opt raw_path c with
                | Some i -> min acc i
                | None -> acc)
              (String.length raw_path) [ '?'; '#' ]
          in
          let path = String.sub raw_path 0 stop in
          if path = "" then "/" else path
        in
        let hostport =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let host, port =
          if starts_with ~prefix:"[" hostport then
            match String.index_opt hostport ']' with
            | None -> (hostport, None)
            | Some j ->
                let rest =
                  String.sub hostport (j + 1)
                    (String.length hostport - j - 1)
                in
                if rest = "" then (String.sub hostport 0 (j + 1), None)
                else if starts_with ~prefix:":" rest then
                  ( String.sub hostport 0 (j + 1),
                    int_of_string_opt
                      (String.sub rest 1 (String.length rest - 1)) )
                else (hostport, None)
          else
            match String.rindex_opt hostport ':' with
            | Some i ->
                ( String.sub hostport 0 i,
                  int_of_string_opt
                    (String.sub hostport (i + 1)
                       (String.length hostport - i - 1)) )
            | None -> (hostport, None)
        in
        if host = "" then None
        else
          Some
            { url_scheme = lower scheme; url_host = host;
              url_port = port; url_path = path })

let is_control_char c =
  Char.code c < 0x20 || Char.code c = 0x7f
let contains_control s = String.exists is_control_char s

(* selected_authorization: exactly one Authorization header,
   https + safe path, placeholder lookup gated by route match;
   Bearer token charset / Basic field rules verbatim.  Returns
   (value, sensitive=true) like the HeaderValue upstream marks. *)
let execution_file_selected_authorization execution destination headers =
  match execution.execution_files with
  | None -> None
  | Some [] -> None
  | Some files -> (
      let authorizations =
        List.filter_map
          (fun (name, value) ->
            if lower name = "authorization" then Some value else None)
          headers
      in
      match authorizations with
      | [ Some original ] -> (
          match String.index_opt original ' ' with
          | None -> None
          | Some space -> (
              let scheme = String.sub original 0 space in
              let value =
                trim_start_spaces
                  (String.sub original (space + 1)
                     (String.length original - space - 1))
              in
              match parse_destination_url destination with
              | None -> None
              | Some url ->
                  if
                    url.url_scheme <> "https"
                    || not (Req.is_safe_for_authorization url.url_path)
                  then None
                  else
                    let host = Dm.normalize_host url.url_host in
                    let request =
                      Some
                        { P.req_scheme = url.url_scheme;
                          P.req_port = url.url_port;
                          P.req_path = url.url_path }
                    in
                    let lookup field =
                      if not (S.utf8_valid field) then None
                      else
                        List.find_map
                          (fun file ->
                            match
                              List.assoc_opt field
                                file.registered_credentials
                            with
                            | None -> None
                            | Some real ->
                                if
                                  List.exists
                                    (fun route ->
                                      P.destination_matches_request
                                        route host request)
                                    file.registered_routes
                                then Some real
                                else None)
                          files
                    in
                    let replacement =
                      if lower scheme = "bearer" then
                        match lookup value with
                        | None -> None
                        | Some real ->
                            (* RFC 6750: padding only after at
                               least one b64token alphabet byte. *)
                            let token = trim_end_chars [ '=' ] real in
                            if
                              token = ""
                              || not
                                   (String.for_all
                                      (fun c ->
                                        (c >= 'a' && c <= 'z')
                                        || (c >= 'A' && c <= 'Z')
                                        || (c >= '0' && c <= '9')
                                        || List.mem c
                                             [ '-'; '.'; '_'; '~';
                                               '+'; '/' ])
                                      token)
                            then None
                            else Some ("Bearer " ^ real)
                      else if lower scheme = "basic" then
                        match b64_decode value with
                        | None -> None
                        | Some decoded -> (
                            match String.index_opt decoded ':' with
                            | None -> None
                            | Some split ->
                                let user =
                                  String.sub decoded 0 split
                                in
                                let password =
                                  String.sub decoded (split + 1)
                                    (String.length decoded - split - 1)
                                in
                                let real_user = lookup user in
                                let real_password = lookup password in
                                if
                                  (real_user = None
                                   && real_password = None)
                                  || (match real_user with
                                      | Some s ->
                                          contains_sub s ":"
                                          || contains_control s
                                      | None -> false)
                                  || (match real_password with
                                      | Some s -> contains_control s
                                      | None -> false)
                                then None
                                else
                                  let user =
                                    match real_user with
                                    | Some s -> s
                                    | None -> user
                                  in
                                  let password =
                                    match real_password with
                                    | Some s -> s
                                    | None -> password
                                  in
                                  let fields =
                                    user ^ ":" ^ password
                                  in
                                  if
                                    String.exists
                                      (fun c -> Char.code c < 0x20
                                                || Char.code c = 0x7f)
                                      fields
                                  then None
                                  else
                                    Some
                                      ("Basic " ^ b64_encode fields))
                      else None
                    in
                    (match replacement with
                     | None -> None
                     | Some replacement ->
                         (* HeaderValue::from_str validity:
                            visible ASCII / obs-text / tab. *)
                         if
                           String.for_all
                             (fun c ->
                               c = '\t'
                               || (Char.code c >= 0x20
                                   && Char.code c <> 0x7f))
                             replacement
                         then Some (replacement, true)
                         else None)))
      | _ -> None)

let deepened_bodies =
  [ ("network-proxy/src/credential_broker/file.rs",
     "mask_credential_file");
    ("network-proxy/src/credential_broker/file_routes.rs", "default");
    ("network-proxy/src/credential_broker/file_routes.rs", "prepare");
    ("network-proxy/src/credential_broker/file_routes.rs", "revoke");
    ("network-proxy/src/credential_broker/file_routes.rs",
     "requires_tls");
    ("network-proxy/src/credential_broker/file_routes.rs",
     "selected_authorization") ]
let deepened_count = List.length deepened_bodies
