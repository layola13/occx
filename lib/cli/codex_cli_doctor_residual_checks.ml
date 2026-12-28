(* Doctor residual checks (upstream cli/src/doctor/
   filesystem_paths.rs source attribution, sandbox.rs Windows
   arm, updates.rs version probe / macOS appcast / staged
   builds; 52baeae).

   Config-layer provenance, managed requirements and the
   Windows account query enter as classified inputs; the
   attribution walk, report reading, check assembly, HTTP
   transport and staged-bundle scan run for real.  Fail-open
   guards: a managed grant shadows parent attribution instead
   of misattributing it, an unreadable/oversized setup report
   warns instead of reading clean, a malformed version
   response is rejected, and symlinked staged bundles are
   never followed. *)

module Doc = Codex_doctor

(* ---- small helpers ---- *)

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let strip_suffix s suffix =
  let n = String.length suffix and len = String.length s in
  if len >= n && String.sub s (len - n) n = suffix then
    String.sub s 0 (len - n)
  else s

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let content = really_input_string ic len in
    close_in ic;
    Some content
  with Sys_error _ | End_of_file -> None

let split_once s needle =
  let n = String.length needle and len = String.length s in
  let rec go i =
    if i + n > len then None
    else if String.sub s i n = needle then
      Some (String.sub s 0 i, String.sub s (i + n) (len - i - n))
    else go (i + 1)
  in
  if n = 0 then None else go 0

(* Minimal JSON string-field extraction for the flat report /
   state objects these checks read.  Returns None on any
   malformed shape the field would need. *)
let json_string_field body field =
  match split_once body ("\"" ^ field ^ "\"") with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest ":" with
      | None -> None
      | Some (_, rest) ->
          let rest = String.trim rest in
          if String.length rest < 2 || rest.[0] <> '"' then None
          else
            let buf = Buffer.create 32 in
            let rec go i =
              if i >= String.length rest then None
              else
                match rest.[i] with
                | '"' -> Some (Buffer.contents buf)
                | '\\' when i + 1 < String.length rest ->
                    (match rest.[i + 1] with
                    | 'n' -> Buffer.add_char buf '\n'
                    | 't' -> Buffer.add_char buf '\t'
                    | 'r' -> Buffer.add_char buf '\r'
                    | c -> Buffer.add_char buf c);
                    go (i + 2)
                | c ->
                    Buffer.add_char buf c;
                    go (i + 1)
            in
            go 1)

let json_int_field body field =
  match split_once body ("\"" ^ field ^ "\"") with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest ":" with
      | None -> None
      | Some (_, rest) ->
          let rest = String.trim rest in
          let digits = ref 0 in
          while
            !digits < String.length rest
            && rest.[!digits] >= '0'
            && rest.[!digits] <= '9'
          do
            incr digits
          done;
          if !digits = 0 then None
          else int_of_string_opt (String.sub rest 0 !digits))

let json_bool_field body field =
  match split_once body ("\"" ^ field ^ "\"") with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest ":" with
      | None -> None
      | Some (_, rest) ->
          let rest = String.trim rest in
          if starts_with rest "true" then Some true
          else if starts_with rest "false" then Some false
          else None)

(* ---- filesystem_paths.rs source() ---- *)

type managed_profile = {
  managed_extends : string option;
  (* (base, entry) where entry is Access mode or Scoped subpaths. *)
  managed_filesystem :
    (string * [ `Access of string | `Scoped of (string * string) list ]) list;
}

type fs_source_inputs = {
  active_profile : string option;
  (* Effective config extends per profile. *)
  effective_extends : (string * string) list;
  (* Effective leaf values by segment path; a leaf replaced by a
     scalar/table is simply absent at the deeper segment path. *)
  effective_leaves : (string list * string) list;
  managed_profiles : (string * managed_profile) list;
  (* (segments, formatted layer source) origins. *)
  origins : (string list * string) list;
  cwd : string;
  home_dir : string option;
}

let normalize_path path =
  let absolute = starts_with path "/" in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> ( match acc with _ :: rest -> rest | [] -> acc)
        | part -> part :: acc)
      [] (String.split_on_char '/' path)
    |> List.rev
  in
  (if absolute then "/" else "") ^ String.concat "/" parts

let resolve_config_path inputs base =
  if base = "~" then inputs.home_dir
  else if starts_with base "~/" then
    Option.map
      (fun home ->
        normalize_path
          (home ^ "/" ^ String.sub base 2 (String.length base - 2)))
      inputs.home_dir
  else if starts_with base "/" then Some (normalize_path base)
  else Some (normalize_path (inputs.cwd ^ "/" ^ base))

(* matches_path closure from source(). *)
let fs_matches_path inputs path base subpath =
  let base =
    match subpath with None -> strip_suffix base "/**" | Some _ -> base
  in
  match resolve_config_path inputs base with
  | None -> false
  | Some resolved_base -> (
      match Option.map (fun s -> strip_suffix s "/**") subpath with
      | None | Some "." -> resolved_base = normalize_path path
      | Some subpath ->
          let resolved =
            if starts_with subpath "/" then normalize_path subpath
            else normalize_path (resolved_base ^ "/" ^ subpath)
          in
          resolved = normalize_path path)

let filesystem_path_source inputs path =
  (* Profile chain: active, then extends (effective first,
     managed fallback), cycle-safe. *)
  let profiles = ref [] in
  let next = ref inputs.active_profile in
  let continue = ref true in
  while !continue do
    match !next with
    | None -> continue := false
    | Some profile ->
        if List.mem profile !profiles then continue := false
        else (
          profiles := !profiles @ [ profile ];
          next :=
            match List.assoc_opt profile inputs.effective_extends with
            | Some _ as found -> found
            | None ->
                Option.bind
                  (List.assoc_opt profile inputs.managed_profiles)
                  (fun managed -> managed.managed_extends))
  done;
  let result = ref None in
  let shadowed = ref false in
  List.iter
    (fun profile ->
      if !result = None && not !shadowed then
        (* Managed grants have no config-layer origin and can
           shadow a parent's grant: stop, do not misattribute. *)
        let managed_shadow =
          match List.assoc_opt profile inputs.managed_profiles with
          | None -> false
          | Some managed ->
              List.exists
                (fun (base, entry) ->
                  match entry with
                  | `Access access ->
                      access <> "deny"
                      && fs_matches_path inputs path base None
                  | `Scoped entries ->
                      List.exists
                        (fun (subpath, access) ->
                          access <> "deny"
                          && fs_matches_path inputs path base (Some subpath))
                        entries)
                managed.managed_filesystem
        in
        if managed_shadow then shadowed := true
        else
          let sources =
            inputs.origins
            |> List.filter_map (fun (segments, source) ->
                   match segments with
                   | "permissions" :: segment_profile :: "filesystem" :: base
                     :: rest
                     when segment_profile = profile ->
                       (* Origins can retain leaves removed by a
                          table/scalar replacement. *)
                       let leaf = List.assoc_opt segments inputs.effective_leaves in
                       if leaf <> Some "read" && leaf <> Some "write" then None
                       else
                         let subpath =
                           match rest with [] -> None | sub :: _ -> Some sub
                         in
                         if fs_matches_path inputs path base subpath then
                           Some
                             (String.concat "." segments ^ " in " ^ source)
                         else None
                   | _ -> None)
            |> List.sort_uniq compare
          in
          if sources <> [] then result := Some (String.concat "; " sources))
    !profiles;
  match !result with
  | Some source -> source
  | None -> "effective filesystem policy (entry provenance unavailable)"

(* ---- sandbox.rs Windows arm ---- *)

let windows_setup_version = 5
let windows_offline_username = "CodexSandboxOffline"
let windows_online_username = "CodexSandboxOnline"
let windows_setup_remediation =
  "run codex sandbox setup --elevated --user <end-user> --codex-home \
   <authoritative-home> from an elevated shell"

let setup_error_path codex_home =
  Filename.concat (Filename.concat codex_home ".sandbox") "setup_error.json"

(* read_setup_error_report: missing is Ok None; malformed or
   missing fields is an error carrying the parse context. *)
let read_setup_error_report codex_home =
  let path = setup_error_path codex_home in
  match read_file_opt path with
  | None ->
      if Sys.file_exists path then Error ("read " ^ path) else Ok None
  | Some body -> (
      match
        (json_string_field body "code", json_string_field body "message")
      with
      | Some code, Some message -> Ok (Some (code, message))
      | _ -> Error ("parse " ^ path))

let write_setup_error_report codex_home ~code ~message =
  let dir = Filename.concat codex_home ".sandbox" in
  (try Unix.mkdir dir 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let oc = open_out_bin (setup_error_path codex_home) in
  Printf.fprintf oc "{\n  \"code\": %S,\n  \"message\": %S\n}" code message;
  close_out oc

(* sandbox_setup_is_complete: marker + users artifacts at the
   current setup version with the managed usernames. *)
let sandbox_setup_is_complete codex_home =
  let marker =
    read_file_opt
      (Filename.concat
         (Filename.concat codex_home ".sandbox")
         "setup_marker.json")
  in
  let users =
    read_file_opt
      (Filename.concat
         (Filename.concat codex_home ".sandbox-secrets")
         "sandbox_users.json")
  in
  match (marker, users) with
  | Some marker, Some users ->
      json_int_field marker "version" = Some windows_setup_version
      && json_string_field marker "offline_username"
         = Some windows_offline_username
      && json_string_field marker "online_username"
         = Some windows_online_username
      && json_int_field users "version" = Some windows_setup_version
  | _ -> false

type windows_account_outcome = {
  account_status : int; (* NetUserGetInfo status *)
  account_flags : int option;
}

(* sandbox_check Windows arm over classified config inputs.
   [base] is the non-Windows check (details/status/summary);
   [account_query] is the NetUserGetInfo seam. *)
let windows_sandbox_check base ~mxc ~elevated ~configured_level
    ~denied_read ~codex_home ~account_query =
  let backend =
    Doc.windows_sandbox_backend_label ~mxc ~elevated ~configured_level
  in
  let details =
    ref
      (base.Doc.details
      @ [
          "sandbox backend: " ^ backend;
          Printf.sprintf "denied-read restrictions: %b" denied_read;
        ])
  in
  let issues = ref base.Doc.issues in
  let push_detail s = details := !details @ [ s ] in
  let push_issue issue = issues := !issues @ [ issue ] in
  if denied_read && not elevated && not mxc then
    push_issue (Doc.windows_sandbox_denied_read_issue ~backend);
  if elevated then (
    let path = setup_error_path codex_home in
    let report =
      match Unix.lstat path with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
      | exception Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err)
      | stat ->
          if stat.Unix.st_kind <> Unix.S_REG then
            Error "not a regular file"
          else if stat.Unix.st_size > 64 * 1024 then
            Error "larger than 64 KiB"
          else read_setup_error_report codex_home
    in
    let report =
      match report with
      | Ok report -> report
      | Error error ->
          push_detail "setup failure report: unreadable";
          push_issue
            {
              (Doc.issue Doc.Warning
                 "Windows sandbox setup failure report could not be read")
              with
              Doc.measured = Some error;
              expected =
                Some "readable setup failure report no larger than 64 KiB";
              remedy = Some windows_setup_remediation;
              fields = [ "setup failure report" ];
            };
          None
    in
    if report = None && sandbox_setup_is_complete codex_home then (
      push_detail "sandbox provisioning: complete";
      List.iter
        (fun username ->
          let outcome = account_query username in
          let status = outcome.account_status in
          (* UF_LOCKOUT 0x10, UF_ACCOUNTDISABLE 0x2,
             UF_PASSWORD_EXPIRED 0x800000; NERR_UserNotFound
             2221, ERROR_ACCESS_DENIED 5. *)
          let verdict =
            match (status, outcome.account_flags) with
            | 2221, _ ->
                Some
                  ( Doc.Fail,
                    "a Windows sandbox account is missing",
                    windows_setup_remediation )
            | 0, Some flags when flags land 0x10 <> 0 ->
                Some
                  ( Doc.Fail,
                    "a Windows sandbox account is locked",
                    "stop sandbox retries and ask IT to unlock the account" )
            | 0, Some flags when flags land 0x2 <> 0 ->
                Some
                  ( Doc.Fail,
                    "a Windows sandbox account is disabled",
                    "ask IT to enable the sandbox account before rerunning \
                     setup" )
            | 0, Some flags when flags land 0x800000 <> 0 ->
                Some
                  ( Doc.Fail,
                    "a Windows sandbox account password has expired",
                    windows_setup_remediation )
            | 0, Some _ -> None
            | 5, _ ->
                Some
                  ( Doc.Warning,
                    "Windows sandbox account status could not be inspected",
                    "ask IT to inspect access to the local sandbox accounts" )
            | _ ->
                Some
                  ( Doc.Warning,
                    "Windows sandbox account status could not be inspected",
                    "ask IT to inspect the local sandbox accounts" )
          in
          match verdict with
          | None -> ()
          | Some (severity, cause, remedy) ->
              push_detail ("sandbox account: " ^ username);
              if not (List.mem status [ 0; 2221; 5 ]) then
                push_detail (Printf.sprintf "account query status: %d" status);
              push_issue
                {
                  (Doc.issue severity cause) with
                  Doc.measured = Some username;
                  expected = Some "enabled, unlocked local sandbox account";
                  remedy = Some remedy;
                  fields = [ "sandbox account" ];
                })
        [ windows_offline_username; windows_online_username ])
    else (
      push_detail
        (if report <> None then "sandbox provisioning: failed"
         else "sandbox provisioning: incomplete");
      match report with
      | Some (code, _message) ->
          push_detail ("error code: " ^ code);
          push_issue
            {
              (Doc.issue Doc.Fail
                 "elevated Windows sandbox provisioning recorded a \
                  structured failure")
              with
              Doc.measured = Some code;
              remedy = Some (Doc.windows_setup_error_remediation code);
              fields = [ "error code" ];
            }
      | None ->
          push_issue
            {
              (Doc.issue Doc.Warning
                 "elevated Windows sandbox provisioning is incomplete or \
                  outdated")
              with
              Doc.remedy = Some windows_setup_remediation;
              fields = [ "sandbox provisioning" ];
            }));
  let check = { base with Doc.details = !details; issues = !issues } in
  match
    List.fold_left
      (fun acc issue -> Doc.worst_status acc issue.Doc.severity)
      Doc.Ok_status check.Doc.issues
  with
  | Doc.Ok_status -> check
  | severity ->
      {
        check with
        Doc.status = Doc.worst_status check.Doc.status severity;
        summary =
          (match check.Doc.issues with
          | [ single ] -> single.Doc.cause
          | _ ->
              "Windows sandbox has multiple configuration or provisioning \
               issues");
        remediation =
          (match check.Doc.remediation with
          | Some _ as existing -> existing
          | None ->
              List.find_map (fun issue -> issue.Doc.remedy) check.Doc.issues);
      }

(* ---- updates.rs ---- *)

let max_version_response_bytes = 1024 * 1024

let desktop_update_url ~arch =
  if arch = "x86_64" then
    "https://persistent.oaistatic.com/codex-app-prod/appcast-x64.xml"
  else "https://persistent.oaistatic.com/codex-app-prod/appcast.xml"

let backend_desktop_update_url =
  "https://chatgpt.com/backend-api/wham/app/appcast"

(* macos_desktop_update_url: persisted production appcast state
   gates the backend feed; any missing/malformed/disabled state
   falls back to the static appcast. *)
let macos_desktop_update_url ~home ~identity ~version ~arch ~os_version =
  let fallback = desktop_update_url ~arch in
  let state_path =
    Filename.concat
      (Filename.concat
         (Filename.concat home "Library/Application Support")
         identity)
      "production-appcast-bootstrap.json"
  in
  match read_file_opt state_path with
  | None -> fallback
  | Some body -> (
      match
        ( json_bool_field body "backendAppcastEnabled",
          json_string_field body "installationId" )
      with
      | Some true, Some installation_id ->
          Printf.sprintf
            "%s?installation_id=%s&arch=%s&app_version=%s&beta=false&os-version=%s&plan_type=unknown"
            backend_desktop_update_url installation_id
            (if arch = "x86_64" then "x64" else "arm64")
            version os_version
      | _ -> fallback)

let plist_string_field plist key =
  match split_once plist ("<key>" ^ key ^ "</key>") with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest "<string>" with
      | None -> None
      | Some (_, rest) -> (
          match split_once rest "</string>" with
          | None -> None
          | Some (value, _) -> Some value))

(* inspect_macos_bundle over the plist body (plutil seam):
   identity must be the production bundle, build must parse. *)
let inspect_macos_bundle_plist plist =
  if plist_string_field plist "CFBundleIdentifier" <> Some "com.openai.codex"
  then None
  else
    let version =
      match plist_string_field plist "CFBundleShortVersionString" with
      | Some _ as version -> version
      | None -> plist_string_field plist "CFBundleVersion"
    in
    match
      ( version,
        Option.bind (plist_string_field plist "CFBundleVersion")
          int_of_string_opt )
    with
    | Some version, Some build -> Some (version, build)
    | _ -> None

let is_real_dir path =
  match Unix.lstat path with
  | stat -> stat.Unix.st_kind = Unix.S_DIR
  | exception Unix.Unix_error _ -> false

(* latest_macos_staged_build: at most 64 extracted bundles
   inspected, symlinks never followed, only a newer matching
   production bundle counts. *)
let latest_macos_staged_build root ~installed_build =
  if not (is_real_dir root) then None
  else
    let inspected = ref 0 in
    let latest = ref None in
    let entries =
      match Sys.readdir root with
      | entries -> Array.to_list entries
      | exception Sys_error _ -> []
    in
    List.iter
      (fun entry ->
        if !inspected < 64 then
          let entry_path = Filename.concat root entry in
          if is_real_dir entry_path then
            let extracted = Filename.concat entry_path "extracted" in
            if is_real_dir extracted then
              let bundle = Filename.concat extracted "ChatGPT.app" in
              if is_real_dir bundle then (
                incr inspected;
                match
                  read_file_opt
                    (Filename.concat bundle "Contents/Info.plist")
                with
                | None -> ()
                | Some plist -> (
                    match inspect_macos_bundle_plist plist with
                    | Some (_version, build) when build > installed_build ->
                        latest :=
                          Some
                            (match !latest with
                            | None -> build
                            | Some current -> max current build)
                    | _ -> ())))
      entries;
    !latest

(* http_get_json: bounded version probe over a real socket.
   Non-success status, oversized body and malformed JSON are
   errors; the whole exchange is bounded by [timeout_s]
   (upstream 5s) and redirects are followed like the pooled
   client.  Returns the decoded body verbatim on success. *)
let http_status_reason = function
  | 200 -> "OK"
  | 302 -> "Found"
  | 404 -> "Not Found"
  | 407 -> "Proxy Authentication Required"
  | 503 -> "Service Unavailable"
  | _ -> ""

let parse_http_url url =
  if not (starts_with url "http://") then None
  else
    let rest = String.sub url 7 (String.length url - 7) in
    let authority, path =
      match String.index_opt rest '/' with
      | Some i ->
          (String.sub rest 0 i, String.sub rest i (String.length rest - i))
      | None -> (rest, "/")
    in
    if authority = "" then None
    else
      match String.rindex_opt authority ':' with
      | Some i -> (
          let host = String.sub authority 0 i in
          let port_s =
            String.sub authority (i + 1) (String.length authority - i - 1)
          in
          match int_of_string_opt port_s with
          | Some port when host <> "" && port > 0 && port <= 65535 ->
              Some (host, port, path)
          | _ -> None)
      | None -> Some (authority, 80, path)

let json_body_valid body =
  (* serde_json::from_slice::<Value>: a single JSON value. *)
  let body = String.trim body in
  let len = String.length body in
  if len = 0 then false
  else
    let pos = ref 0 in
    let peek () = if !pos < len then Some body.[!pos] else None in
    let skip_ws () =
      while
        !pos < len && List.mem body.[!pos] [ ' '; '\t'; '\n'; '\r' ]
      do
        incr pos
      done
    in
    let rec value () =
      skip_ws ();
      match peek () with
      | Some '{' ->
          incr pos;
          skip_ws ();
          if peek () = Some '}' then (
            incr pos;
            true)
          else members ()
      | Some '[' ->
          incr pos;
          skip_ws ();
          if peek () = Some ']' then (
            incr pos;
            true)
          else elements ()
      | Some '"' -> string ()
      | Some ('t' | 'f' | 'n') ->
          let literal =
            match body.[!pos] with
            | 't' -> "true"
            | 'f' -> "false"
            | _ -> "null"
          in
          if starts_with (String.sub body !pos (len - !pos)) literal then (
            pos := !pos + String.length literal;
            true)
          else false
      | Some ('-' | '0' .. '9') ->
          while
            !pos < len
            && List.mem body.[!pos]
                 [ '-'; '+'; '.'; 'e'; 'E'; '0'; '1'; '2'; '3'; '4'; '5';
                   '6'; '7'; '8'; '9' ]
          do
            incr pos
          done;
          true
      | _ -> false
    and string () =
      incr pos;
      let rec go () =
        match peek () with
        | None -> false
        | Some '"' ->
            incr pos;
            true
        | Some '\\' ->
            pos := !pos + 2;
            go ()
        | Some _ ->
            incr pos;
            go ()
      in
      go ()
    and members () =
      skip_ws ();
      peek () = Some '"' && string ()
      &&
      (skip_ws ();
       peek () = Some ':'
       &&
       (incr pos;
        value ()
        &&
        (skip_ws ();
         match peek () with
         | Some ',' ->
             incr pos;
             members ()
         | Some '}' ->
             incr pos;
             true
         | _ -> false)))
    and elements () =
      value ()
      &&
      (skip_ws ();
       match peek () with
       | Some ',' ->
           incr pos;
           elements ()
       | Some ']' ->
           incr pos;
           true
       | _ -> false)
    in
    value ()
    &&
    (skip_ws ();
     !pos = len)

let http_get_json ?(timeout_s = 5.0) url =
  let deadline = Unix.gettimeofday () +. timeout_s in
  let remaining () = deadline -. Unix.gettimeofday () in
  let rec fetch url redirects_left =
    match parse_http_url url with
    | None -> Error ("invalid url: " ^ url)
    | Some (host, port, path) -> (
        let addr =
          match Unix.gethostbyname host with
          | entry when Array.length entry.Unix.h_addr_list > 0 ->
              Some entry.Unix.h_addr_list.(0)
          | _ -> None
          | exception Not_found -> None
        in
        match addr with
        | None -> Error ("failed to lookup address information: " ^ host)
        | Some inet ->
            let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
            let finish result =
              (try Unix.close fd with Unix.Unix_error _ -> ());
              result
            in
            Unix.set_nonblock fd;
            let connect_result =
              try
                Unix.connect fd (Unix.ADDR_INET (inet, port));
                Ok ()
              with
              | Unix.Unix_error
                  ((Unix.EINPROGRESS | Unix.EAGAIN | Unix.EWOULDBLOCK), _, _)
                -> (
                  let wait = remaining () in
                  if wait <= 0.0 then Error "version request timed out"
                  else
                    match Unix.select [] [ fd ] [] wait with
                    | _, [], _ -> Error "version request timed out"
                    | _ -> (
                        match Unix.getsockopt_error fd with
                        | None -> Ok ()
                        | Some err -> Error (Unix.error_message err))
                    | exception Unix.Unix_error (err, _, _) ->
                        Error (Unix.error_message err))
              | Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)
            in
            match connect_result with
            | Error _ as err -> finish err
            | Ok () -> (
                Unix.clear_nonblock fd;
                let request =
                  Printf.sprintf
                    "GET %s HTTP/1.1\r\nHost: %s:%d\r\nUser-Agent: \
                     codex-doctor\r\nConnection: close\r\n\r\n"
                    path host port
                in
                let sent =
                  try
                    let bytes = Bytes.of_string request in
                    let rec go off =
                      if off >= Bytes.length bytes then Ok ()
                      else
                        let wait = remaining () in
                        if wait <= 0.0 then
                          Error "version request timed out"
                        else
                          match Unix.select [] [ fd ] [] wait with
                          | _, [], _ -> Error "version request timed out"
                          | _ ->
                              go
                                (off
                                + Unix.send fd bytes off
                                    (Bytes.length bytes - off) [])
                    in
                    go 0
                  with Unix.Unix_error (err, _, _) ->
                    Error (Unix.error_message err)
                in
                match sent with
                | Error _ as err -> finish err
                | Ok () ->
                    let buf = Buffer.create 4096 in
                    let chunk = Bytes.create 16384 in
                    let rec read_loop () =
                      let wait = remaining () in
                      if wait <= 0.0 then Error "version request timed out"
                      else
                        match Unix.select [ fd ] [] [] wait with
                        | [], _, _ -> Error "version request timed out"
                        | _ -> (
                            match Unix.recv fd chunk 0 16384 [] with
                            | 0 -> Ok (Buffer.contents buf)
                            | n ->
                                Buffer.add_subbytes buf chunk 0 n;
                                if
                                  Buffer.length buf
                                  > max_version_response_bytes + 65536
                                then
                                  Error "version response exceeds size limit"
                                else read_loop ())
                    in
                    let raw =
                      try read_loop ()
                      with Unix.Unix_error (err, _, _) ->
                        Error (Unix.error_message err)
                    in
                    finish
                      (match raw with
                      | Error _ as err -> err
                      | Ok raw -> (
                          match split_once raw "\r\n\r\n" with
                          | None -> Error "invalid HTTP response"
                          | Some (headers, body) ->
                              let status_line =
                                match String.split_on_char '\n' headers with
                                | first :: _ -> String.trim first
                                | [] -> ""
                              in
                              let status =
                                match String.split_on_char ' ' status_line with
                                | _proto :: code :: _ -> int_of_string_opt code
                                | _ -> None
                              in
                              let header_value name =
                                String.split_on_char '\n' headers
                                |> List.find_map (fun line ->
                                       match split_once line ":" with
                                       | Some (key, value)
                                         when String.lowercase_ascii
                                                (String.trim key)
                                              = name ->
                                           Some (String.trim value)
                                       | _ -> None)
                              in
                              (* Dechunk when the server frames that way. *)
                              let body =
                                match header_value "transfer-encoding" with
                                | Some encoding
                                  when split_once
                                         (String.lowercase_ascii encoding)
                                         "chunked"
                                       <> None ->
                                    let out = Buffer.create 1024 in
                                    let rec chunks rest =
                                      match split_once rest "\r\n" with
                                      | None -> ()
                                      | Some (size_s, rest) -> (
                                          match
                                            int_of_string_opt
                                              ("0x" ^ String.trim size_s)
                                          with
                                          | Some 0 | None -> ()
                                          | Some size ->
                                              let take =
                                                min size (String.length rest)
                                              in
                                              Buffer.add_string out
                                                (String.sub rest 0 take);
                                              let rest =
                                                if
                                                  String.length rest
                                                  >= take + 2
                                                then
                                                  String.sub rest (take + 2)
                                                    (String.length rest
                                                   - take - 2)
                                                else ""
                                              in
                                              chunks rest)
                                    in
                                    chunks body;
                                    Buffer.contents out
                                | _ -> body
                              in
                              match status with
                              | Some (301 | 302 | 303 | 307 | 308)
                                when redirects_left > 0 -> (
                                  match header_value "location" with
                                  | Some location ->
                                      let location =
                                        if starts_with location "http://" then
                                          location
                                        else
                                          Printf.sprintf "http://%s:%d%s" host
                                            port location
                                      in
                                      fetch location (redirects_left - 1)
                                  | None ->
                                      Error
                                        (Printf.sprintf "HTTP %d %s" 302
                                           (http_status_reason 302)))
                              | Some status when status >= 200 && status < 300 ->
                                  if
                                    String.length body
                                    > max_version_response_bytes
                                  then
                                    Error "version response exceeds size limit"
                                  else if json_body_valid body then Ok body
                                  else Error "expected value at line 1 column 1"
                              | Some status ->
                                  Error
                                    (Printf.sprintf "HTTP %d %s" status
                                       (http_status_reason status)
                                     |> String.trim)
                              | None -> Error "invalid HTTP response"))))
  in
  fetch url 10
