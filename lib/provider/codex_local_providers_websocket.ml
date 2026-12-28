(* Provider local providers websocket semantics.
   Scope (COVERAGE.md remaining long tail, item by item; live
   execution bodies transcribed as decision/state semantics, the
   actual sockets/processes stay in the sqrequest engine):
   1. LM Studio local provider (lmstudio/src/{lib,client}.rs).
   2. Ollama local provider (ollama/src/{lib,client,url,
      line_buffer,parser,pull}.rs).
   3. Incoming websocket auth (websocket-auth/src/lib.rs):
      capability token + signed HS256 JWT bearer, executed.
   4. Outgoing websocket client (websocket-client/src/{lib,
      dialer}.rs): connector policy, cookie/affinity handling,
      proxy route arms, happy-eyeballs dialer.
   5. Network policy types (network-policy-types/src/lib.rs).
   6. Turn milestones (turn-milestones/src/lib.rs).
   Reuse (iron rule, copy-style): occx does not link
   ocaml_opencode_lib. JSON is Codex_json, SHA-256/base64url/
   UTF-8 helpers are Codex_encoding_utilities, HMAC-SHA256 is the statsig_cloud body,
   sending stays the sqrequest subprocess engine through
   Codex_transport / Codex_root_wiring / Codex_root_contract_bodies senders
   (unchanged). Embedded upstream constants are copied 1:1
   (endpoints, wording, limits); credential values live only
   in code where upstream embeds them and are never repeated
   in comments, logs or reports. Transcription only: no
   network, login or dialogue testing. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Analytics_events = Codex_analytics_events_traces
module Statsig_cloud = Codex_statsig_cloud_config_webrtc

let starts_with = Analytics_events.starts_with
let contains_sub = Analytics_events.contains_sub
(* Rust str::trim: Unicode White_Space, not just ASCII. *)
let trim text =
  let is_space = function
    | 0x09 | 0x0a | 0x0b | 0x0c | 0x0d | 0x20 | 0x85 | 0xa0 | 0x1680
    | 0x2000 | 0x2001 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006
    | 0x2007 | 0x2008 | 0x2009 | 0x200a | 0x2028 | 0x2029 | 0x202f
    | 0x205f | 0x3000 ->
        true
    | _ -> false
  in
  let n = String.length text in
  let rec lead i =
    if i >= n then i
    else
      match U.utf8_decode_at text i with
      | Some cp, len when is_space cp -> lead (i + len)
      | _ -> i
  in
  let start = lead 0 in
  let rec scan i last =
    if i >= n then last
    else
      match U.utf8_decode_at text i with
      | Some cp, len -> scan (i + len) (if is_space cp then last else i + len)
      | None, len -> scan (i + len) (i + len)
  in
  let stop = scan start start in
  if stop <= start then "" else String.sub text start (stop - start)

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

(* Rust str::trim_end_matches('/') removes every trailing slash. *)
let trim_end_slashes s =
  let rec go n = if n > 0 && s.[n - 1] = '/' then go (n - 1) else n in
  String.sub s 0 (go (String.length s))

let trim_end_matches_str s suffix =
  let rec go s =
    if ends_with s suffix && suffix <> "" then
      go (String.sub s 0 (String.length s - String.length suffix))
    else s
  in
  go s

let trim_start_matches_char c s =
  let n = String.length s in
  let rec go i = if i < n && s.[i] = c then go (i + 1) else i in
  let i = go 0 in
  String.sub s i (n - i)

let is_success_status status = status >= 200 && status < 300

(* http::StatusCode Display is "404 Not Found" style; the reason
   table is Codex_encoding_utilities.http_status_display (ococ mechanism). *)
let status_display = U.http_status_display

(* ================================================================== *)
(* 1. LM Studio (lmstudio/src/{lib,client}.rs)                        *)
(* ================================================================== *)

(* lib.rs DEFAULT_OSS_MODEL. *)
let lmstudio_default_oss_model = "openai/gpt-oss-20b"

(* client.rs constants. *)
let lmstudio_connection_error =
  "LM Studio is not responding. Install from \
   https://lmstudio.ai/download and run 'lms server start'."

let lmstudio_connection_timeout_secs = 5
let lmstudio_route_class = "Other"

(* connect: RouteAwareClientPool::with_connect_timeout(factory,
   ClientRouteClass::Other, 5s), then check_server before Ok.
   The timeout bounds connect only; a slow response after
   connecting still passes (upstream test). *)
type lmstudio_client = { lm_base_url : string }

let lmstudio_models_url base_url = trim_end_slashes base_url ^ "/models"
let lmstudio_responses_url base_url = trim_end_slashes base_url ^ "/responses"

(* check_server: GET {base}/models. Transport error collapses to
   LMSTUDIO_CONNECTION_ERROR alone; non-success keeps the status
   prefix before the same sentence. *)
let lmstudio_check_server_verdict = function
  | Error _transport -> Error lmstudio_connection_error
  | Ok status ->
      if is_success_status status then Ok ()
      else
        Error
          (Printf.sprintf "Server returned error: %s %s"
             (status_display status) lmstudio_connection_error)

let lmstudio_connect_verdict base_url probe =
  match lmstudio_check_server_verdict probe with
  | Ok () -> Ok { lm_base_url = base_url }
  | Error e -> Error e

(* load_model: POST {base}/responses, Content-Type
   application/json, body {"model":m,"input":"",
   "max_output_tokens":1} (serde_json::json! object; key order
   is insertion order under preserve_order). *)
let lmstudio_load_model_body model =
  J.obj
    [ ("model", J.str model);
      ("input", J.str "");
      ("max_output_tokens", J.int 1) ]

let lmstudio_load_model_headers = [ ("Content-Type", "application/json") ]

let lmstudio_load_model_verdict model = function
  | Error e -> Error ("Request failed: " ^ e)
  | Ok status ->
      if is_success_status status then
        Ok (Printf.sprintf "Successfully loaded model '%s'" model)
      else
        Error
          (Printf.sprintf "Failed to load model: %s"
             (status_display status))

(* fetch_models: GET {base}/models; transport error is
   "Request failed: {e}", non-success "Failed to fetch models:
   {status}", JSON failure is InvalidData "JSON parse error:
   {e}", missing/non-array data is InvalidData "No 'data' array
   in response". Entries without a string id are dropped
   (filter_map), order preserved, duplicates kept. *)
type lmstudio_fetch_error =
  | Lm_other of string
  | Lm_invalid_data of string

let lmstudio_fetch_models_verdict = function
  | Error e -> Error (Lm_other ("Request failed: " ^ e))
  | Ok (status, _body) when not (is_success_status status) ->
      Error
        (Lm_other
           (Printf.sprintf "Failed to fetch models: %s"
              (status_display status)))
  | Ok (_status, body) -> (
      match J.of_string body with
      | Error e -> Error (Lm_invalid_data ("JSON parse error: " ^ e))
      | Ok json -> (
          match J.get "data" json with
          | Some (J.Arr items) ->
              Ok
                (List.filter_map
                   (fun item ->
                     match J.get "id" item with
                     | Some (J.Str id) -> Some id
                     | _ -> None)
                   items)
          | _ ->
              Error
                (Lm_invalid_data "No 'data' array in response")))

(* find_lms_with_home_dir: which("lms") first; else
   {home}/.lmstudio/bin/lms (unix) or lms.exe (windows), home
   from HOME / USERPROFILE defaulting to "" (so the fallback is
   "/.lmstudio/bin/lms" when unset). Missing is NotFound with
   the install wording. *)
let lmstudio_find_lms ~in_path ~home ~windows ~fallback_exists =
  if in_path then Ok "lms"
  else
    let fallback =
      home ^ "/.lmstudio/bin/lms" ^ if windows then ".exe" else ""
    in
    if fallback_exists fallback then Ok fallback
    else
      Error
        ( "NotFound",
          "LM Studio not found. Please install LM Studio from \
           https://lmstudio.ai/" )

(* download_model: eprintln "Downloading model: {model}", run
   `lms get --yes {model}` with stdout inherited and stderr
   null; spawn failure and non-zero exit wordings; signal exit
   reports code -1 (status.code().unwrap_or(-1)). *)
let lmstudio_download_plan lms model =
  ( Printf.sprintf "Downloading model: %s" model,
    lms,
    [ "get"; "--yes"; model ],
    `Inherit,
    `Null )

let lmstudio_download_verdict lms model = function
  | Error e ->
      Error
        (Printf.sprintf "Failed to execute '%s get --yes %s': %s" lms
           model e)
  | Ok (Some 0) ->
      Ok (Printf.sprintf "Successfully downloaded model '%s'" model)
  | Ok code ->
      Error
        (Printf.sprintf "Model download failed with exit code: %d"
           (match code with Some c -> c | None -> -1))

(* ensure_oss_ready: model defaults to DEFAULT_OSS_MODEL;
   connect is fatal; fetch_models failure only warns
   ("Failed to query local models from LM Studio: {err}.") and
   skips the download check; a missing model downloads
   (fatal); load_model runs in a spawned background task whose
   failure only warns ("Failed to load model {model}: {e}").
   Returns the ordered action list for the root to execute. *)
type lmstudio_oss_action =
  | Lm_connect of string
  | Lm_fetch_models
  | Lm_warn_fetch of string
  | Lm_download of string
  | Lm_spawn_load of string

let lmstudio_ensure_oss_plan ~model ~base_url fetch_result =
  let model =
    match model with Some m -> m | None -> lmstudio_default_oss_model
  in
  let head = [ Lm_connect base_url; Lm_fetch_models ] in
  let middle =
    match fetch_result with
    | Ok models ->
        if List.exists (fun m -> m = model) models then []
        else [ Lm_download model ]
    | Error err ->
        [ Lm_warn_fetch
            (Printf.sprintf
               "Failed to query local models from LM Studio: %s." err)
        ]
  in
  head @ middle @ [ Lm_spawn_load model ]

let lmstudio_load_warn model e =
  Printf.sprintf "Failed to load model %s: %s" model e

(* ================================================================== *)
(* 2. Ollama (ollama/src/{lib,client,url,line_buffer,parser,pull}.rs) *)
(* ================================================================== *)

let ollama_default_oss_model = "gpt-oss:20b"

let ollama_connection_error =
  "No running Ollama server detected. Start it with: `ollama \
   serve` (after installing). Install instructions: \
   https://github.com/ollama/ollama?tab=readme-ov-file#ollama"

let ollama_connection_timeout_secs = 5
let ollama_route_class = "Other"
(* connect also calls with_legacy_custom_ca_fallback(). *)
let ollama_legacy_custom_ca_fallback = true

(* url.rs: is_openai_compatible_base_url trims trailing slashes
   then tests the "/v1" suffix (so ".../v1/" counts, ".../v10"
   and bare "v1" do not). base_url_to_host_root strips every
   trailing "/v1" repetition (trim_end_matches) and then every
   trailing slash: "http://h/v1/v1" -> "http://h". *)
let ollama_is_openai_compatible_base_url base_url =
  ends_with (trim_end_slashes base_url) "/v1"

let ollama_base_url_to_host_root base_url =
  let trimmed = trim_end_slashes base_url in
  if ends_with trimmed "/v1" then
    trim_end_slashes (trim_end_matches_str trimmed "/v1")
  else trimmed

type ollama_client = {
  ol_host_root : string;
  ol_uses_openai_compat : bool;
}

let ollama_client_of_base_url base_url =
  { ol_host_root = ollama_base_url_to_host_root base_url;
    ol_uses_openai_compat =
      ollama_is_openai_compatible_base_url base_url }

(* probe_server: openai-compat probes {root}/v1/models, native
   probes {root}/api/tags. A Route error (transport init) is
   surfaced verbatim; every other transport error and every
   non-success status collapses to OLLAMA_CONNECTION_ERROR
   (non-success also warns with host root + status). *)
let ollama_probe_url client =
  if client.ol_uses_openai_compat then
    trim_end_slashes client.ol_host_root ^ "/v1/models"
  else trim_end_slashes client.ol_host_root ^ "/api/tags"

type ollama_probe_outcome =
  | Ol_probe_ok
  | Ol_probe_route_error of string
  | Ol_probe_transport_error of string
  | Ol_probe_status of int

let ollama_probe_verdict client = function
  | Ol_probe_ok -> Ok ()
  | Ol_probe_route_error e -> Error e
  | Ol_probe_transport_error _ -> Error ollama_connection_error
  | Ol_probe_status status ->
      if is_success_status status then Ok ()
      else
        let _warn =
          Printf.sprintf "Failed to probe server at %s: HTTP %s"
            client.ol_host_root (status_display status)
        in
        Error ollama_connection_error

let ollama_tags_url client =
  trim_end_slashes client.ol_host_root ^ "/api/tags"

let ollama_version_url client =
  trim_end_slashes client.ol_host_root ^ "/api/version"

let ollama_pull_url client =
  trim_end_slashes client.ol_host_root ^ "/api/pull"

(* fetch_models: GET /api/tags. Unlike LM Studio, a non-success
   status is Ok([]) and a missing/non-array "models" is also
   Ok([]); transport and JSON errors propagate as io::Error::
   other. Entries without a string name are dropped. *)
let ollama_fetch_models_verdict = function
  | Error e -> Error e
  | Ok (status, _body) when not (is_success_status status) -> Ok []
  | Ok (_status, body) -> (
      match J.of_string body with
      | Error e -> Error e
      | Ok json -> (
          match J.get "models" json with
          | Some (J.Arr items) ->
              Ok
                (List.filter_map
                   (fun item ->
                     match J.get "name" item with
                     | Some (J.Str name) -> Some name
                     | _ -> None)
                   items)
          | _ -> Ok []))

(* Semver triple with prerelease/build kept for ordering:
   semver crate ordering ignores build metadata and ranks a
   prerelease below the release. Version::parse is strict
   (three numeric components, no leading zeros). *)
type semver = {
  sv_major : int;
  sv_minor : int;
  sv_patch : int;
  sv_pre : string list;
  sv_build : string list;
}

let semver_parse s =
  (* semver crate Version::parse: build metadata after the first
     '+' is validated and retained for Display (ignored only by
     ordering); prerelease/build identifiers are dot-separated
     ASCII alphanumeric/hyphen, never empty, and numeric
     prerelease identifiers carry no leading zero. *)
  let ident_ok ident =
    ident <> ""
    && String.for_all
         (fun c ->
           (c >= '0' && c <= '9')
           || (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || c = '-')
         ident
  in
  let numeric ident =
    String.for_all (fun c -> c >= '0' && c <= '9') ident
  in
  let no_build, build =
    match String.index_opt s '+' with
    | Some i ->
        ( String.sub s 0 i,
          String.split_on_char '.'
            (String.sub s (i + 1) (String.length s - i - 1)) )
    | None -> (s, [])
  in
  let core, pre =
    match String.index_opt no_build '-' with
    | Some i ->
        ( String.sub no_build 0 i,
          String.split_on_char '.'
            (String.sub no_build (i + 1)
               (String.length no_build - i - 1)) )
    | None -> (no_build, [])
  in
  let num part =
    if part = "" then None
    else if
      String.length part > 1 && part.[0] = '0'
    then None
    else if numeric part then int_of_string_opt part
    else None
  in
  let pre_ok =
    List.for_all
      (fun ident ->
        ident_ok ident
        && not
             (numeric ident && String.length ident > 1
             && ident.[0] = '0'))
      pre
  in
  let build_ok = List.for_all ident_ok build in
  match String.split_on_char '.' core with
  | [ a; b; c ] -> (
      match (num a, num b, num c) with
      | Some major, Some minor, Some patch ->
          if pre_ok && build_ok then
            Some
              { sv_major = major;
                sv_minor = minor;
                sv_patch = patch;
                sv_pre = pre;
                sv_build = build }
          else None
      | _ -> None)
  | _ -> None

let semver_compare a b =
  let c = compare (a.sv_major, a.sv_minor, a.sv_patch)
      (b.sv_major, b.sv_minor, b.sv_patch) in
  if c <> 0 then c
  else
    match (a.sv_pre, b.sv_pre) with
    | [], [] -> 0
    | [], _ -> 1
    | _, [] -> -1
    | pa, pb ->
        let ident x y =
          match (int_of_string_opt x, int_of_string_opt y) with
          | Some xi, Some yi -> compare xi yi
          | Some _, None -> -1
          | None, Some _ -> 1
          | None, None -> compare x y
        in
        let rec go xs ys =
          match (xs, ys) with
          | [], [] -> 0
          | [], _ -> -1
          | _, [] -> 1
          | x :: xr, y :: yr ->
              let c = ident x y in
              if c <> 0 then c else go xr yr
        in
        go pa pb

let semver_to_string v =
  Printf.sprintf "%d.%d.%d%s%s" v.sv_major v.sv_minor v.sv_patch
    (match v.sv_pre with
     | [] -> ""
     | pre -> "-" ^ String.concat "." pre)
    (match v.sv_build with
     | [] -> ""
     | build -> "+" ^ String.concat "." build)

(* fetch_version: non-success -> Ok(None); missing/non-string
   version -> Ok(None); the string is trimmed, then every
   leading 'v' is stripped (trim_start_matches('v'), so
   "vv0.14.1" parses); unparsable warns and yields Ok(None).
   Transport/JSON errors propagate. *)
let ollama_fetch_version_verdict = function
  | Error e -> Error e
  | Ok (status, _body) when not (is_success_status status) -> Ok None
  | Ok (_status, body) -> (
      match J.of_string body with
      | Error e -> Error e
      | Ok json -> (
          match J.get "version" json with
          | Some (J.Str raw) ->
              let version_str = trim raw in
              let normalized = trim_start_matches_char 'v' version_str in
              (match semver_parse normalized with
               | Some v -> Ok (Some v)
               | None ->
                   let _warn =
                     Printf.sprintf
                       "Failed to parse Ollama version `%s`: \
                        unexpected character in version"
                       version_str
                   in
                   Ok None)
          | _ -> Ok None))

(* lib.rs: min responses version 0.13.4; a 0.0.0 dev build
   counts as supporting. ensure_responses_supported: missing
   version is Ok; too old errors with both versions spelled. *)
let ollama_min_responses_version =
  { sv_major = 0; sv_minor = 13; sv_patch = 4; sv_pre = []; sv_build = [] }

let ollama_supports_responses v =
  (v.sv_major = 0 && v.sv_minor = 0 && v.sv_patch = 0
   && v.sv_pre = [])
  || semver_compare v ollama_min_responses_version >= 0

let ollama_ensure_responses_supported = function
  | None -> Ok ()
  | Some v ->
      if ollama_supports_responses v then Ok ()
      else
        Error
          (Printf.sprintf
             "Ollama %s is too old. Codex requires Ollama %s or \
              newer."
             (semver_to_string v)
             (semver_to_string ollama_min_responses_version))

(* ensure_oss_ready (ollama): default gpt-oss:20b; fetch
   failure warns and is not fatal; missing model pulls with
   the CLI reporter (fatal). No background load (unlike LM
   Studio). *)
type ollama_oss_action =
  | Ol_fetch_models
  | Ol_warn_fetch of string
  | Ol_pull_cli of string

let ollama_ensure_oss_plan ~model fetch_result =
  let model =
    match model with Some m -> m | None -> ollama_default_oss_model
  in
  Ol_fetch_models
  ::
  (match fetch_result with
   | Ok models ->
       if List.exists (fun m -> m = model) models then []
       else [ Ol_pull_cli model ]
   | Error err ->
       [ Ol_warn_fetch
           (Printf.sprintf
              "Failed to query local models from Ollama: %s." err) ])

(* line_buffer.rs: scanned_len memoises the newline-free
   prefix; take_line returns through the newline inclusive and
   resets scanned_len to 0; a miss marks the whole buffer
   scanned. Partial final lines are never emitted. *)
type line_buffer = { mutable lb_bytes : string; mutable lb_scanned : int }

let line_buffer_create () = { lb_bytes = ""; lb_scanned = 0 }

let line_buffer_extend lb chunk = lb.lb_bytes <- lb.lb_bytes ^ chunk

let line_buffer_take_line lb =
  let n = String.length lb.lb_bytes in
  let rec find i =
    if i >= n then None
    else if lb.lb_bytes.[i] = '\n' then Some i
    else find (i + 1)
  in
  match find lb.lb_scanned with
  | None ->
      lb.lb_scanned <- n;
      None
  | Some idx ->
      let line = String.sub lb.lb_bytes 0 (idx + 1) in
      lb.lb_bytes <-
        String.sub lb.lb_bytes (idx + 1) (n - idx - 1);
      lb.lb_scanned <- 0;
      Some line

(* pull.rs PullEvent + parser.rs pull_events_from_value:
   status first (success adds a second Success event),
   then ChunkProgress when total or completed is a u64
   (negative/float/string values are ignored by as_u64);
   digest defaults to "". *)
type pull_event =
  | Pull_status of string
  | Pull_chunk_progress of {
      digest : string;
      total : int64 option;
      completed : int64 option;
    }
  | Pull_success
  | Pull_error of string

(* serde_json as_u64: the full u64 range counts (values above
   i64::MAX ride in int64 bit patterns), "-0" is u64 zero,
   negatives/fractions/exponents/overflow are absent. *)
let json_as_u64 = function
  | J.Num raw ->
      if raw = "-0" then Some 0L
      else if
        raw <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') raw
      then
        let rec go i acc =
          if i >= String.length raw then Some acc
          else
            let digit = Int64.of_int (Char.code raw.[i] - Char.code '0') in
            let limit =
              Int64.unsigned_div (Int64.sub (-1L) digit) 10L
            in
            if Int64.unsigned_compare acc limit > 0 then None
            else go (i + 1) (Int64.add (Int64.mul acc 10L) digit)
        in
        go 0 0L
      else None
  | _ -> None

let u64_to_float v =
  if v >= 0L then Int64.to_float v
  else Int64.to_float (Int64.logand v Int64.max_int) +. 9223372036854775808.0

let ollama_pull_events_from_value value =
  let status_events =
    match J.get "status" value with
    | Some (J.Str status) ->
        Pull_status status
        :: (if status = "success" then [ Pull_success ] else [])
    | _ -> []
  in
  let digest =
    match J.get "digest" value with
    | Some (J.Str d) -> d
    | _ -> ""
  in
  let total =
    match J.get "total" value with
    | Some v -> json_as_u64 v
    | None -> None
  in
  let completed =
    match J.get "completed" value with
    | Some v -> json_as_u64 v
    | None -> None
  in
  status_events
  @
  if total <> None || completed <> None then
    [ Pull_chunk_progress { digest; total; completed } ]
  else []

(* pull_model_stream: POST /api/pull {"model":m,"stream":true};
   non-success is "failed to start pull: HTTP {status}" before
   any event. Per NDJSON line: non-UTF8 lines, blank lines and
   unparsable JSON are skipped silently; events from the
   parser are yielded, then a string "error" yields
   PullEvent::Error and ends the stream, then status success
   yields a SECOND Success (the parser already emitted one)
   and ends the stream. A chunk transport error just ends the
   stream; a partial trailing line is dropped. *)
let ollama_pull_body model =
  J.obj [ ("model", J.str model); ("stream", J.bool true) ]

let ollama_pull_start_verdict = function
  | Error e -> Error e
  | Ok status ->
      if is_success_status status then Ok ()
      else
        Error
          (Printf.sprintf "failed to start pull: HTTP %s"
             (status_display status))

type pull_stream_state = {
  ps_buffer : line_buffer;
  mutable ps_ended : bool;
}

let pull_stream_create () =
  { ps_buffer = line_buffer_create (); ps_ended = false }

let ollama_pull_feed_chunk state chunk =
  if state.ps_ended then []
  else begin
    line_buffer_extend state.ps_buffer chunk;
    let events = ref [] in
    let rec drain () =
      if state.ps_ended then ()
      else
        match line_buffer_take_line state.ps_buffer with
        | None -> ()
        | Some line ->
            if U.utf8_is_valid line then begin
              let text = trim line in
              if text <> "" then
                match J.of_string text with
                | Error _ -> ()
                | Ok value ->
                    events :=
                      !events @ ollama_pull_events_from_value value;
                    (match J.get "error" value with
                     | Some (J.Str msg) ->
                         events := !events @ [ Pull_error msg ];
                         state.ps_ended <- true
                     | _ -> (
                         match J.get "status" value with
                         | Some (J.Str "success") ->
                             events := !events @ [ Pull_success ];
                             state.ps_ended <- true
                         | _ -> ()))
            end;
            drain ()
    in
    drain ();
    !events
  end

let ollama_pull_feed_transport_error state =
  state.ps_ended <- true;
  []

(* pull_with_reporter: first reports Status("Pulling model
   {model}...") (a reporter error there aborts before the
   request), then forwards every event; Success returns Ok,
   Error returns "Pull failed: {err}" (ollama answers 200
   even for in-stream errors), stream end without either is
   "Pull stream ended unexpectedly without success." *)
let ollama_pull_initial_status model =
  Pull_status (Printf.sprintf "Pulling model %s..." model)

let ollama_pull_with_reporter_verdict events =
  let rec go = function
    | [] ->
        Error "Pull stream ended unexpectedly without success."
    | Pull_success :: _ -> Ok ()
    | Pull_error err :: _ -> Error ("Pull failed: " ^ err)
    | (Pull_status _ | Pull_chunk_progress _) :: rest -> go rest
  in
  go events

(* pull.rs CliProgressReporter: state + exact rendering.
   Status: "pulling manifest" (case-insensitive) is swallowed;
   otherwise "\r{status}" padded with spaces to the previous
   line length. ChunkProgress: per-digest (total, completed)
   slots update independently (entry created on either);
   sums fold over the map; only when sum_total > 0 does it
   render: first render prints "\r\x1b[2K" + "Downloading
   model: total {gb:.2} GB\n" header once, then
   "\r{done:.2}/{total:.2} GB ({pct:.1}%) {speed:.1} MB/s"
   padded; speed uses dt floored at 0.001s and saturating
   byte delta. Error renders nothing; Success writes "\n".
   TuiProgressReporter delegates to the CLI reporter. *)
type cli_pull_reporter = {
  mutable cpr_printed_header : bool;
  mutable cpr_last_line_len : int;
  mutable cpr_last_completed_sum : int64;
  mutable cpr_last_instant : float;
  mutable cpr_totals : (string * (int64 * int64)) list;
}

let cli_pull_reporter_create now =
  { cpr_printed_header = false;
    cpr_last_line_len = 0;
    cpr_last_completed_sum = 0L;
    cpr_last_instant = now;
    cpr_totals = [] }

let gib = 1024.0 *. 1024.0 *. 1024.0
let mib = 1024.0 *. 1024.0

let cli_pull_reporter_on_event reporter ~now = function
  | Pull_status status ->
      if String.lowercase_ascii status = "pulling manifest" then ""
      else
        let pad =
          max 0 (reporter.cpr_last_line_len - String.length status)
        in
        reporter.cpr_last_line_len <- String.length status;
        "\r" ^ status ^ String.make pad ' '
  | Pull_error _ -> ""
  | Pull_success -> "\n"
  | Pull_chunk_progress { digest; total; completed } ->
      let update totals =
        let existing =
          match List.assoc_opt digest totals with
          | Some pair -> pair
          | None -> (0L, 0L)
        in
        let pair =
          ( (match total with Some t -> t | None -> fst existing),
            match completed with
            | Some c -> c
            | None -> snd existing )
        in
        if total = None && completed = None then totals
        else
          (digest, pair)
          :: List.filter (fun (d, _) -> d <> digest) totals
      in
      reporter.cpr_totals <- update reporter.cpr_totals;
      let sum_total, sum_completed =
        List.fold_left
          (fun (at, ac) (_, (t, c)) -> (Int64.add at t, Int64.add ac c))
          (0L, 0L) reporter.cpr_totals
      in
      if sum_total = 0L then ""
      else
        let header =
          if reporter.cpr_printed_header then ""
          else begin
            reporter.cpr_printed_header <- true;
            Printf.sprintf "\r\x1b[2KDownloading model: total %.2f GB\n"
              (u64_to_float sum_total /. gib)
          end
        in
        let dt = max 0.001 (now -. reporter.cpr_last_instant) in
        let dbytes =
          if
            Int64.unsigned_compare sum_completed
              reporter.cpr_last_completed_sum
            >= 0
          then
            u64_to_float
              (Int64.sub sum_completed reporter.cpr_last_completed_sum)
          else 0.0
        in
        let speed_mb_s = dbytes /. mib /. dt in
        reporter.cpr_last_completed_sum <- sum_completed;
        reporter.cpr_last_instant <- now;
        let text =
          Printf.sprintf "%.2f/%.2f GB (%.1f%%) %.1f MB/s"
            (u64_to_float sum_completed /. gib)
            (u64_to_float sum_total /. gib)
            (u64_to_float sum_completed *. 100.0
             /. u64_to_float sum_total)
            speed_mb_s
        in
        let pad =
          max 0 (reporter.cpr_last_line_len - String.length text)
        in
        reporter.cpr_last_line_len <- String.length text;
        header ^ "\r" ^ text ^ String.make pad ' '


(* ---------- local provider client execution ----------
   The verdict functions above are driven through an injected
   send seam (the route-aware pool role upstream): a request
   is (meth, url, headers, body); a transport failure is
   either a route-construction error (surfaced verbatim by
   the Ollama probe) or an ordinary transport error. The
   connect timeout bounds connection establishment only, so
   a slow response after connecting still passes. *)

type local_send_error =
  | Local_route_error of string
  | Local_transport_error of string

type local_send =
  meth:string ->
  url:string ->
  headers:(string * string) list ->
  body:string option ->
  (int * string, local_send_error) result

let local_send_error_message = function
  | Local_route_error e | Local_transport_error e -> e

type outbound_proxy_policy = Reqwest_default | Respect_system_proxy

(* LM Studio client execution. *)
type lmstudio_conn = {
  lm_conn_base_url : string;
  lm_conn_send : local_send;
  lm_conn_connect_timeout_secs : float;
}

let lmstudio_check_server conn =
  match
    conn.lm_conn_send ~meth:"GET"
      ~url:(lmstudio_models_url conn.lm_conn_base_url) ~headers:[]
      ~body:None
  with
  | Error e -> lmstudio_check_server_verdict (Error (local_send_error_message e))
  | Ok (status, _body) -> lmstudio_check_server_verdict (Ok status)

let lmstudio_connect ~send ?(connect_timeout_secs = 5.0) base_url =
  let conn =
    {
      lm_conn_base_url = base_url;
      lm_conn_send = send;
      lm_conn_connect_timeout_secs = connect_timeout_secs;
    }
  in
  match lmstudio_check_server conn with
  | Ok () -> Ok conn
  | Error e -> Error e

let lmstudio_fetch_models conn =
  match
    conn.lm_conn_send ~meth:"GET"
      ~url:(lmstudio_models_url conn.lm_conn_base_url) ~headers:[]
      ~body:None
  with
  | Error e ->
      lmstudio_fetch_models_verdict (Error (local_send_error_message e))
  | Ok (status, body) -> lmstudio_fetch_models_verdict (Ok (status, body))

let lmstudio_load_model conn model =
  match
    conn.lm_conn_send ~meth:"POST"
      ~url:(lmstudio_responses_url conn.lm_conn_base_url)
      ~headers:lmstudio_load_model_headers
      ~body:(Some (J.to_string (lmstudio_load_model_body model)))
  with
  | Error e -> (
      match lmstudio_load_model_verdict model (Error (local_send_error_message e)) with
      | Ok _ -> Ok ()
      | Error e -> Error e)
  | Ok (status, _body) -> (
      match lmstudio_load_model_verdict model (Ok status) with
      | Ok _ -> Ok ()
      | Error e -> Error e)

(* find_lms_with_home_dir over the real filesystem: PATH
   lookup first, then {home}/.lmstudio/bin/lms. *)
let lmstudio_find_lms_real ?home_dir ?(getenv = Sys.getenv_opt) () =
  let in_path =
    match getenv "PATH" with
    | None -> false
    | Some path ->
        String.split_on_char ':' path
        |> List.exists (fun dir ->
               dir <> ""
               &&
               let candidate = Filename.concat dir "lms" in
               try
                 Unix.access candidate [ Unix.X_OK ];
                 true
               with Unix.Unix_error _ -> false)
  in
  let home =
    match home_dir with
    | Some dir -> dir
    | None -> Option.value (getenv "HOME") ~default:""
  in
  lmstudio_find_lms ~in_path ~home ~windows:false
    ~fallback_exists:Sys.file_exists

(* Ollama client execution. The client carries the factory
   outbound-proxy policy and the legacy custom-CA fallback
   flag connect sets; an invalid custom CA is fatal only
   under RespectSystemProxy (the error names the CA env var
   and no request is sent), while the reqwest-default route
   falls back to system roots. *)
type ollama_conn = {
  ol_conn_client : ollama_client;
  ol_conn_send : local_send;
  ol_conn_policy : outbound_proxy_policy;
  ol_conn_legacy_custom_ca_fallback : bool;
  ol_conn_connect_timeout_secs : float;
}

let ollama_probe_server conn =
  match
    conn.ol_conn_send ~meth:"GET"
      ~url:(ollama_probe_url conn.ol_conn_client) ~headers:[] ~body:None
  with
  | Error (Local_route_error e) ->
      ollama_probe_verdict conn.ol_conn_client (Ol_probe_route_error e)
  | Error (Local_transport_error e) ->
      ollama_probe_verdict conn.ol_conn_client (Ol_probe_transport_error e)
  | Ok (status, _body) ->
      ollama_probe_verdict conn.ol_conn_client (Ol_probe_status status)

let ollama_connect ~send ?(policy = Reqwest_default)
    ?(connect_timeout_secs = 5.0) ?custom_ca base_url =
  match (policy, custom_ca) with
  | Respect_system_proxy, Some (env_name, false) ->
      Error
        (Printf.sprintf
           "invalid custom CA certificate from %s: failed to parse PEM"
           env_name)
  | _ ->
      let conn =
        {
          ol_conn_client = ollama_client_of_base_url base_url;
          ol_conn_send = send;
          ol_conn_policy = policy;
          ol_conn_legacy_custom_ca_fallback =
            ollama_legacy_custom_ca_fallback;
          ol_conn_connect_timeout_secs = connect_timeout_secs;
        }
      in
      (match ollama_probe_server conn with
      | Ok () -> Ok conn
      | Error e -> Error e)

let ollama_fetch_models conn =
  match
    conn.ol_conn_send ~meth:"GET"
      ~url:(ollama_tags_url conn.ol_conn_client) ~headers:[] ~body:None
  with
  | Error e -> ollama_fetch_models_verdict (Error (local_send_error_message e))
  | Ok (status, body) -> ollama_fetch_models_verdict (Ok (status, body))

let ollama_fetch_version conn =
  match
    conn.ol_conn_send ~meth:"GET"
      ~url:(ollama_version_url conn.ol_conn_client) ~headers:[] ~body:None
  with
  | Error e -> ollama_fetch_version_verdict (Error (local_send_error_message e))
  | Ok (status, body) -> ollama_fetch_version_verdict (Ok (status, body))

(* pull_model_stream over a whole-body send: the NDJSON body
   is fed through the line buffer in bounded chunks, so a
   large line split across chunks still parses once its
   newline arrives; events after error/success are dropped. *)
let ollama_pull_model_stream conn model =
  match
    conn.ol_conn_send ~meth:"POST"
      ~url:(ollama_pull_url conn.ol_conn_client)
      ~headers:[ ("Content-Type", "application/json") ]
      ~body:(Some (J.to_string (ollama_pull_body model)))
  with
  | Error e -> Error (local_send_error_message e)
  | Ok (status, body) -> (
      match ollama_pull_start_verdict (Ok status) with
      | Error e -> Error e
      | Ok () ->
          let state = pull_stream_create () in
          let events = ref [] in
          let chunk_size = 8192 in
          let rec feed offset =
            if offset < String.length body then begin
              let len = min chunk_size (String.length body - offset) in
              events :=
                !events
                @ ollama_pull_feed_chunk state
                    (String.sub body offset len);
              feed (offset + len)
            end
          in
          feed 0;
          Ok !events)

let ollama_pull_with_reporter conn model ~on_event =
  match on_event (ollama_pull_initial_status model) with
  | Error e -> Error e
  | Ok () -> (
      match ollama_pull_model_stream conn model with
      | Error e -> Error e
      | Ok events ->
          let rec go = function
            | [] ->
                Error "Pull stream ended unexpectedly without success."
            | Pull_success :: _ -> (
                match on_event Pull_success with
                | Ok () -> Ok ()
                | Error e -> Error e)
            | Pull_error err :: _ -> (
                match on_event (Pull_error err) with
                | Ok () -> Error (Printf.sprintf "Pull failed: %s" err)
                | Error e -> Error e)
            | event :: rest -> (
                match on_event event with
                | Ok () -> go rest
                | Error e -> Error e)
          in
          go events)

(* ensure_responses_supported / ensure_oss_ready over the
   same client (version check reuses the existing client;
   a fetch failure warns and is not fatal, a missing model
   pulls). *)
let ollama_ensure_responses_supported_conn conn =
  match ollama_fetch_version conn with
  | Error e -> Error e
  | Ok version -> ollama_ensure_responses_supported version

let ollama_ensure_oss_ready conn ?model ~on_event () =
  let model = Option.value model ~default:ollama_default_oss_model in
  match ollama_fetch_models conn with
  | Error _err -> Ok ()
  | Ok models ->
      if List.exists (fun m -> m = model) models then Ok ()
      else ollama_pull_with_reporter conn model ~on_event

(* ================================================================== *)
(* 3. Websocket auth (websocket-auth/src/lib.rs)                      *)
(* ================================================================== *)

let ws_auth_default_max_clock_skew_seconds = 30
let ws_auth_min_signed_bearer_secret_bytes = 32
let ws_auth_invalid_authorization_header = "invalid authorization header"

(* Clap surface: --ws-auth MODE (capability-token |
   signed-bearer-token), --ws-token-file PATH, --ws-token-sha256
   HEX, --ws-shared-secret-file PATH, --ws-issuer ISSUER,
   --ws-audience AUDIENCE, --ws-max-clock-skew-seconds SECONDS. *)
let ws_auth_cli_flags =
  [ ("--ws-auth", "MODE");
    ("--ws-token-file", "PATH");
    ("--ws-token-sha256", "HEX");
    ("--ws-shared-secret-file", "PATH");
    ("--ws-issuer", "ISSUER");
    ("--ws-audience", "AUDIENCE");
    ("--ws-max-clock-skew-seconds", "SECONDS") ]

type ws_auth_cli_mode = Ws_capability_token | Ws_signed_bearer_token

let ws_auth_cli_mode_of_string = function
  | "capability-token" -> Some Ws_capability_token
  | "signed-bearer-token" -> Some Ws_signed_bearer_token
  | _ -> None

type ws_auth_args = {
  wsa_mode : ws_auth_cli_mode option;
  wsa_token_file : string option;
  wsa_token_sha256 : string option;
  wsa_shared_secret_file : string option;
  wsa_issuer : string option;
  wsa_audience : string option;
  wsa_max_clock_skew_seconds : int64 option;
}

type ws_capability_source =
  | Ws_token_file of string
  | Ws_token_sha256 of string (* raw 32-byte digest *)

type ws_auth_config =
  | Ws_config_capability of ws_capability_source
  | Ws_config_signed_bearer of {
      secret_file : string;
      issuer : string option;
      audience : string option;
      max_clock_skew_seconds : int64;
    }

(* AbsolutePathBuf::try_from rejects relative paths; the anyhow
   context is "{flag} must be an absolute path". *)
let ws_auth_absolute_path_arg flag path =
  if starts_with path "/" then Ok path
  else Error (flag ^ " must be an absolute path")

let hex_nibble_value = function
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
  | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
  | _ -> None

(* sha256_digest_arg: trimmed, exactly 64 hex chars (either
   case), one wording for length and alphabet failures. *)
let ws_auth_sha256_digest_arg flag value =
  let trimmed = trim value in
  let error =
    Error (flag ^ " must be a 64-character hex SHA-256 digest")
  in
  if String.length trimmed <> 64 then error
  else
    let digest = Bytes.make 32 '\000' in
    let rec go i =
      if i = 32 then Ok (Bytes.to_string digest)
      else
        match
          ( hex_nibble_value trimmed.[2 * i],
            hex_nibble_value trimmed.[(2 * i) + 1] )
        with
        | Some hi, Some lo ->
            Bytes.set digest i (Char.chr ((hi lsl 4) lor lo));
            go (i + 1)
        | _ -> error
    in
    go 0

(* try_into_settings: issuer/audience normalize by trim, empty
   becomes None. Mode/flag cross-checks run in declaration
   order with the verbatim bail wordings. *)
let ws_auth_try_into_settings args =
  let normalize = function
    | None -> None
    | Some value ->
        let trimmed = trim value in
        if trimmed = "" then None else Some trimmed
  in
  match args.wsa_mode with
  | Some Ws_capability_token ->
      if
        args.wsa_shared_secret_file <> None
        || args.wsa_issuer <> None
        || args.wsa_audience <> None
        || args.wsa_max_clock_skew_seconds <> None
      then
        Error
          "`--ws-shared-secret-file`, `--ws-issuer`, \
           `--ws-audience`, and `--ws-max-clock-skew-seconds` \
           require `--ws-auth signed-bearer-token`"
      else
        (match (args.wsa_token_file, args.wsa_token_sha256) with
         | Some _, Some _ ->
             Error
               "`--ws-token-file` and `--ws-token-sha256` are \
                mutually exclusive"
         | Some token_file, None ->
             (match
                ws_auth_absolute_path_arg "--ws-token-file" token_file
              with
              | Ok path ->
                  Ok (Some (Ws_config_capability (Ws_token_file path)))
              | Error e -> Error e)
         | None, Some token_sha256 ->
             (match
                ws_auth_sha256_digest_arg "--ws-token-sha256"
                  token_sha256
              with
              | Ok digest ->
                  Ok
                    (Some
                       (Ws_config_capability (Ws_token_sha256 digest)))
              | Error e -> Error e)
         | None, None ->
             Error
               "`--ws-token-file` or `--ws-token-sha256` is \
                required when `--ws-auth capability-token` is set")
  | Some Ws_signed_bearer_token ->
      if args.wsa_token_file <> None || args.wsa_token_sha256 <> None
      then
        Error
          "`--ws-token-file` and `--ws-token-sha256` require \
           `--ws-auth capability-token`, not `signed-bearer-token`"
      else
        (match args.wsa_shared_secret_file with
         | None ->
             Error
               "`--ws-shared-secret-file` is required when \
                `--ws-auth signed-bearer-token` is set"
         | Some secret_file ->
             (match
                ws_auth_absolute_path_arg "--ws-shared-secret-file"
                  secret_file
              with
              | Error e -> Error e
              | Ok path ->
                  Ok
                    (Some
                       (Ws_config_signed_bearer
                          { secret_file = path;
                            issuer = normalize args.wsa_issuer;
                            audience = normalize args.wsa_audience;
                            max_clock_skew_seconds =
                              (match args.wsa_max_clock_skew_seconds with
                               | Some v -> v
                               | None ->
                                   Int64.of_int
                                     ws_auth_default_max_clock_skew_seconds)
                          }))))
  | None ->
      if
        args.wsa_token_file <> None
        || args.wsa_token_sha256 <> None
        || args.wsa_shared_secret_file <> None
        || args.wsa_issuer <> None
        || args.wsa_audience <> None
        || args.wsa_max_clock_skew_seconds <> None
      then
        Error
          "websocket auth flags require `--ws-auth \
           capability-token` or `--ws-auth signed-bearer-token`"
      else Ok None

(* read_trimmed_secret: read_to_string (UTF-8 enforced), trim,
   empty is InvalidInput; read failures keep the io kind and
   wrap as "failed to read websocket auth secret {path}: {err}". *)
let ws_auth_read_trimmed_secret ~path read_result =
  match read_result with
  | Error (kind, err) ->
      Error
        ( kind,
          Printf.sprintf "failed to read websocket auth secret %s: %s"
            path err )
  | Ok raw ->
      let trimmed = trim raw in
      if trimmed = "" then
        Error
          ( "InvalidInput",
            Printf.sprintf "websocket auth secret %s must not be empty"
              path )
      else Ok trimmed

(* validate_signed_bearer_secret runs on the TRIMMED secret
   bytes: at least 32 bytes. *)
let ws_auth_validate_signed_bearer_secret ~path secret =
  if String.length secret < ws_auth_min_signed_bearer_secret_bytes then
    Error
      ( "InvalidInput",
        Printf.sprintf
          "signed websocket bearer secret %s must be at least %d bytes"
          path ws_auth_min_signed_bearer_secret_bytes )
  else Ok ()

type ws_auth_mode =
  | Ws_mode_capability of string (* token sha256 digest *)
  | Ws_mode_signed_bearer of {
      secret : string;
      issuer : string option;
      audience : string option;
      max_clock_skew_seconds : int64;
    }

type ws_auth_policy = { wsap_mode : ws_auth_mode option }

let ws_auth_policy_unauthenticated = { wsap_mode = None }

(* policy_from_settings loads credentials once; later file
   changes do not update the policy. The clock skew must fit
   i64 (u64 input above i64::MAX is InvalidInput). Debug of a
   mode is non-exhaustive: secrets never print. *)
let ws_auth_policy_from_settings ~read_file = function
  | None -> Ok ws_auth_policy_unauthenticated
  | Some (Ws_config_capability (Ws_token_file path)) -> (
      match ws_auth_read_trimmed_secret ~path (read_file path) with
      | Error e -> Error e
      | Ok token ->
          Ok
            { wsap_mode =
                Some (Ws_mode_capability (U.sha256 token)) })
  | Some (Ws_config_capability (Ws_token_sha256 digest)) ->
      Ok { wsap_mode = Some (Ws_mode_capability digest) }
  | Some
      (Ws_config_signed_bearer
         { secret_file; issuer; audience; max_clock_skew_seconds }) -> (
      match
        ws_auth_read_trimmed_secret ~path:secret_file
          (read_file secret_file)
      with
      | Error e -> Error e
      | Ok secret -> (
          match
            ws_auth_validate_signed_bearer_secret ~path:secret_file
              secret
          with
          | Error e -> Error e
          | Ok () ->
              if max_clock_skew_seconds < 0L then
                Error
                  ( "InvalidInput",
                    "websocket auth clock skew must fit in a signed \
                     64-bit integer" )
              else
                Ok
                  { wsap_mode =
                      Some
                        (Ws_mode_signed_bearer
                           { secret;
                             issuer;
                             audience;
                             max_clock_skew_seconds }) }))

let ws_auth_mode_debug = function
  | Ws_mode_capability _ -> "CapabilityToken { .. }"
  | Ws_mode_signed_bearer _ -> "SignedBearerToken { .. }"

(* is_unauthenticated_non_loopback_listener: bind IP loopback
   test only (127.0.0.0/8, ::1); hostnames never reach here. *)
let ip_is_loopback ip =
  (* Rust IpAddr parsing: IPv4 parts are plain decimal without
     sign, hex prefix, underscores or leading zeros; IPv6
     loopback is ::1 in any compressed/expanded spelling. *)
  let ipv4_part part =
    part <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') part
    && (String.length part = 1 || part.[0] <> '0')
    &&
    match int_of_string_opt part with
    | Some n -> n <= 255
    | None -> false
  in
  let ipv6_loopback =
    match String.split_on_char ':' ip with
    | [ ""; ""; "1" ] -> true
    | parts ->
        List.length parts = 8
        && List.for_all
             (fun part ->
               part = "0" || part = "00" || part = "000"
               || part = "0000")
             (List.filteri (fun i _ -> i < 7) parts)
        &&
        (match List.rev parts with
         | last :: _ ->
             last = "1" || last = "01" || last = "001"
             || last = "0001"
         | [] -> false)
  in
  ipv6_loopback
  || (match String.split_on_char '.' ip with
      | [ "127"; a; b; c ] -> List.for_all ipv4_part [ a; b; c ]
      | _ -> false)

let ws_auth_is_unauthenticated_non_loopback ~bind_ip policy =
  (not (ip_is_loopback bind_ip)) && policy.wsap_mode = None

type ws_auth_error = { wsae_status : int; wsae_message : string }

let ws_auth_unauthorized message =
  { wsae_status = 401; wsae_message = message }

(* bearer_token_from_headers: first Authorization header
   (HeaderMap::get), must be valid header text, split at the
   FIRST space, scheme case-insensitive "Bearer", token
   trimmed and non-empty. Every shape failure except a missing
   header is "invalid authorization header". *)
let ws_auth_bearer_token headers =
  let rec find = function
    | [] -> None
    | (name, value) :: rest ->
        if String.lowercase_ascii name = "authorization" then
          Some value
        else find rest
  in
  match find headers with
  | None -> Error (ws_auth_unauthorized "missing websocket bearer token")
  | Some raw ->
      (* HeaderValue::to_str visibility: visible ASCII, space
         and tab only; obs-text / control bytes fail even when
         they happen to be valid UTF-8. *)
      if
        not
          (String.for_all
             (fun c ->
               let code = Char.code c in
               code = 9 || (code >= 32 && code <= 126))
             raw)
      then
        Error (ws_auth_unauthorized ws_auth_invalid_authorization_header)
      else
        (match String.index_opt raw ' ' with
         | None ->
             Error
               (ws_auth_unauthorized
                  ws_auth_invalid_authorization_header)
         | Some i ->
             let scheme = String.sub raw 0 i in
             let token =
               trim
                 (String.sub raw (i + 1) (String.length raw - i - 1))
             in
             if
               String.lowercase_ascii scheme <> "bearer" || token = ""
             then
               Error
                 (ws_auth_unauthorized
                    ws_auth_invalid_authorization_header)
             else Ok token)

(* Constant-time 32-byte equality (constant_time_eq_32). *)
let constant_time_eq_32 a b =
  if String.length a <> 32 || String.length b <> 32 then false
  else
    let acc = ref 0 in
    for i = 0 to 31 do
      acc := !acc lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    !acc = 0

(* JWT HS256 decode (jsonwebtoken): three base64url segments,
   header alg must be HS256, signature is HMAC-SHA256 over
   "header.payload" compared in constant time, claims must
   deserialize with exp:i64 required, nbf/iss optional, aud a
   string or string list. Validation flags are all off
   (required_spec_claims cleared, exp/nbf/aud validation
   disabled) because validate_jwt_claims re-checks manually;
   every decode failure is "invalid websocket jwt". *)
type jwt_claims = {
  jwt_exp : int64;
  jwt_nbf : int64 option;
  jwt_iss : string option;
  jwt_aud : [ `Single of string | `Multiple of string list ] option;
}

let ws_auth_decode_jwt_claims ~secret token =
  let invalid = Error (ws_auth_unauthorized "invalid websocket jwt") in
  (* jsonwebtoken segment decoding is unpadded base64url:
     padding, foreign alphabets and length % 4 = 1 reject
     (the shared decoder tolerates padding, so gate here).
     Serde struct decoding also rejects duplicate known
     fields in header and claims. *)
  let segment_ok segment =
    segment <> ""
    && String.length segment mod 4 <> 1
    && String.for_all
         (fun c ->
           (c >= 'A' && c <= 'Z')
           || (c >= 'a' && c <= 'z')
           || (c >= '0' && c <= '9')
           || c = '-' || c = '_')
         segment
  in
  let duplicate_known json keys =
    match json with
    | J.Obj fields ->
        List.exists
          (fun key ->
            List.length (List.filter (fun (k, _) -> k = key) fields) > 1)
          keys
    | _ -> false
  in
  match String.split_on_char '.' token with
  | [ header_b64; payload_b64; signature_b64 ]
    when segment_ok header_b64 && segment_ok payload_b64
         && segment_ok signature_b64 -> (
      match
        ( U.base64url_decode header_b64,
          U.base64url_decode payload_b64,
          U.base64url_decode signature_b64 )
      with
      | Ok header_raw, Ok payload_raw, Ok signature -> (
          match (J.of_string header_raw, J.of_string payload_raw) with
          | Ok header, Ok payload ->
              let alg_ok =
                match J.get "alg" header with
                | Some (J.Str "HS256") -> true
                | _ -> false
              in
              let expected =
                Statsig_cloud.hmac_sha256 ~key:secret
                  (header_b64 ^ "." ^ payload_b64)
              in
              if
                (not alg_ok)
                || duplicate_known header [ "alg"; "typ"; "kid"; "cty" ]
                || duplicate_known payload [ "exp"; "nbf"; "iss"; "aud" ]
                || not (constant_time_eq_32 expected signature)
              then invalid
              else
                let exp =
                  match J.get "exp" payload with
                  | Some (J.Num raw) -> Int64.of_string_opt raw
                  | _ -> None
                in
                let nbf =
                  match J.get "nbf" payload with
                  | None | Some J.Null -> Some None
                  | Some (J.Num raw) ->
                      Option.map
                        (fun v -> Some v)
                        (Int64.of_string_opt raw)
                  | Some _ -> None
                in
                let iss =
                  match J.get "iss" payload with
                  | None | Some J.Null -> Some None
                  | Some (J.Str s) -> Some (Some s)
                  | Some _ -> None
                in
                let aud =
                  match J.get "aud" payload with
                  | None | Some J.Null -> Some None
                  | Some (J.Str s) -> Some (Some (`Single s))
                  | Some (J.Arr items) ->
                      let rec collect acc = function
                        | [] -> Some (List.rev acc)
                        | J.Str s :: rest -> collect (s :: acc) rest
                        | _ :: _ -> None
                      in
                      Option.map
                        (fun xs -> Some (`Multiple xs))
                        (collect [] items)
                  | Some _ -> None
                in
                (match (exp, nbf, iss, aud) with
                 | Some jwt_exp, Some jwt_nbf, Some jwt_iss, Some jwt_aud
                   ->
                     Ok { jwt_exp; jwt_nbf; jwt_iss; jwt_aud }
                 | _ -> invalid)
          | _ -> invalid)
      | _ -> invalid)
  | _ -> invalid

(* validate_jwt_claims order: exp (now > exp + skew, saturating)
   -> nbf (now < nbf - skew, saturating) -> issuer exact ->
   audience membership. Boundary instants are valid. *)
let saturating_add_i64 a b =
  if b > 0L && a > Int64.sub Int64.max_int b then Int64.max_int
  else if b < 0L && a < Int64.sub Int64.min_int b then Int64.min_int
  else Int64.add a b

let saturating_sub_i64 a b =
  if b < 0L && a > Int64.add Int64.max_int b then Int64.max_int
  else if b > 0L && a < Int64.add Int64.min_int b then Int64.min_int
  else Int64.sub a b

let ws_auth_validate_jwt_claims ~now claims ~issuer ~audience
    ~max_clock_skew_seconds =
  if now > saturating_add_i64 claims.jwt_exp max_clock_skew_seconds then
    Error (ws_auth_unauthorized "expired websocket jwt")
  else if
    match claims.jwt_nbf with
    | Some nbf ->
        now < saturating_sub_i64 nbf max_clock_skew_seconds
    | None -> false
  then Error (ws_auth_unauthorized "websocket jwt is not valid yet")
  else if
    match issuer with
    | Some expected -> claims.jwt_iss <> Some expected
    | None -> false
  then Error (ws_auth_unauthorized "websocket jwt issuer mismatch")
  else if
    match audience with
    | Some expected ->
        not
          (match claims.jwt_aud with
           | Some (`Single actual) -> actual = expected
           | Some (`Multiple actual) -> List.mem expected actual
           | None -> false)
    | None -> false
  then Error (ws_auth_unauthorized "websocket jwt audience mismatch")
  else Ok ()

(* authorize_upgrade: no mode admits everyone (the listener
   decides if that is allowed for its bind); otherwise bearer
   extraction, then capability digest compare or JWT verify.
   Expiry/revocation after upgrade are not enforced. *)
let ws_auth_authorize_upgrade ~now headers policy =
  match policy.wsap_mode with
  | None -> Ok ()
  | Some mode -> (
      match ws_auth_bearer_token headers with
      | Error e -> Error e
      | Ok token -> (
          match mode with
          | Ws_mode_capability digest ->
              if constant_time_eq_32 digest (U.sha256 token) then Ok ()
              else
                Error
                  (ws_auth_unauthorized
                     "invalid websocket bearer token")
          | Ws_mode_signed_bearer
              { secret; issuer; audience; max_clock_skew_seconds } -> (
              match ws_auth_decode_jwt_claims ~secret token with
              | Error e -> Error e
              | Ok claims ->
                  ws_auth_validate_jwt_claims ~now claims ~issuer
                    ~audience ~max_clock_skew_seconds)))

(* ================================================================== *)
(* 4. Websocket client (websocket-client/src/{lib,dialer}.rs)         *)
(* ================================================================== *)

(* network_policy_denial: only an Io error whose inner error
   downcasts to NetworkPolicyDenied recovers the denial; every
   other tungstenite error is None. Callers must not retry a
   denial. *)
type ws_client_error =
  | Wsc_io_policy_denied of string
  | Wsc_io of string
  | Wsc_http of int * (string * string) list
  | Wsc_url_unsupported_proxy_scheme
  | Wsc_url_proxy_connect of string
  | Wsc_url_no_host_name
  | Wsc_url_unsupported_scheme
  | Wsc_url_invalid_proxy_config
  | Wsc_tls_invalid_dns_name
  | Wsc_connection_closed
  | Wsc_other of string

let ws_client_network_policy_denial = function
  | Wsc_io_policy_denied denial -> Some denial
  | _ -> None

(* WebSocketTlsMode: ExplicitCodexTls builds native-roots +
   custom-CA rustls config at connector construction (failure
   is BuildCustomCaTransportError), Rustls reuses a config,
   TungsteniteDefault defers to tungstenite (but HTTPS proxy
   tunnels still build Codex TLS in the dialer). *)
type ws_tls_mode =
  | Ws_tls_explicit_codex
  | Ws_tls_rustls_supplied
  | Ws_tls_tungstenite_default

type ws_connector = {
  wsc_tls_mode : ws_tls_mode;
  wsc_has_tls_config : bool;
  wsc_tcp_nodelay : bool;
}

let ws_connector_new_with_tls_mode mode build_result =
  match mode with
  | Ws_tls_explicit_codex -> (
      match build_result with
      | Ok () ->
          Ok
            { wsc_tls_mode = mode;
              wsc_has_tls_config = true;
              wsc_tcp_nodelay = false }
      | Error e -> Error e)
  | Ws_tls_rustls_supplied ->
      Ok
        { wsc_tls_mode = mode;
          wsc_has_tls_config = true;
          wsc_tcp_nodelay = false }
  | Ws_tls_tungstenite_default ->
      Ok
        { wsc_tls_mode = mode;
          wsc_has_tls_config = false;
          wsc_tcp_nodelay = false }

let ws_connector_new build_result =
  ws_connector_new_with_tls_mode Ws_tls_explicit_codex build_result

let ws_connector_with_tcp_nodelay connector =
  { connector with wsc_tcp_nodelay = true }

(* with_account_binding: None when the policies cannot bind;
   TLS config and nodelay carry over unchanged. *)
let ws_connector_with_account_binding connector binding_result =
  match binding_result with
  | None -> None
  | Some () -> Some connector

(* is_loopback_destination: host "localhost" case-insensitive,
   or a bracket-stripped IP literal that is loopback. *)
let ws_client_is_loopback_destination host =
  match host with
  | None -> false
  | Some host ->
      let stripped =
        if starts_with host "[" && ends_with host "]" then
          String.sub host 1 (String.length host - 2)
        else host
      in
      String.lowercase_ascii host = "localhost"
      || ip_is_loopback stripped

(* connect_loopback_direct refuses non-loopback before any
   proxy consultation: PermissionDenied with the verbatim
   message; the route is forced Direct. *)
let ws_client_loopback_direct_gate host =
  if ws_client_is_loopback_destination host then Ok ()
  else
    Error
      ( "PermissionDenied",
        "direct WebSocket connections require a loopback destination" )

(* connect_with_route order: parse URL (InvalidInput "invalid
   WebSocket URL") -> acquire network permit (policy error is
   PermissionDenied wrapping the denial) -> inside the permit:
   inject ChatGPT cookie header only when the request has no
   Cookie header -> await proxy route (io error) -> dial ->
   store response cookies on Ok AND on Http rejection, never
   on other errors -> routing affinity from the handshake
   response. The dial future runs with tracing suppressed so
   the serialized upgrade (credentials) is not logged. *)
type ws_connect_step =
  | Wsc_parse_url
  | Wsc_acquire_permit
  | Wsc_inject_cookie
  | Wsc_resolve_route
  | Wsc_dial_suppressed_tracing
  | Wsc_store_cookies
  | Wsc_routing_affinity

let ws_client_connect_plan ~has_cookie_header ~cookie_available =
  [ Wsc_parse_url; Wsc_acquire_permit ]
  @ (if (not has_cookie_header) && cookie_available then
       [ Wsc_inject_cookie ]
     else [])
  @ [ Wsc_resolve_route;
      Wsc_dial_suppressed_tracing;
      Wsc_store_cookies;
      Wsc_routing_affinity ]

let ws_client_store_cookies_on = function
  | Ok _ -> true
  | Error (Wsc_http _) -> true
  | Error _ -> false

let ws_client_policy_error denial =
  Wsc_io_policy_denied denial

(* WebSocketConnection: Debug is non-exhaustive. Read/write
   have independent revocation waits (split halves keep both
   wakers). poll_policy: permit check failure OR revocation
   ready drops the inner stream and errors PermissionDenied
   (Revoked). Stream: read_terminated latches after the first
   policy error (yielded once) or end-of-stream; a dropped
   inner reads as Ready(None). Sink: poll_ready/flush/close
   run poll_policy first; start_send checks only permit.check
   (no revocation poll); a dropped inner is ConnectionClosed
   for ready/send/flush but Ok for close. *)
type ws_connection_state = {
  mutable wcs_inner_present : bool;
  mutable wcs_read_terminated : bool;
}

let ws_connection_create () =
  { wcs_inner_present = true; wcs_read_terminated = false }

let ws_connection_debug = "WebSocketConnection { .. }"

type ws_poll_outcome =
  | Ws_poll_ready_none
  | Ws_poll_ready_item
  | Ws_poll_ready_error of ws_client_error
  | Ws_poll_pending
  | Ws_poll_ready_ok

let ws_connection_poll_next state ~permit_ok ~revoked_ready ~inner =
  if state.wcs_read_terminated then Ws_poll_ready_none
  else if (not permit_ok) || revoked_ready then begin
    state.wcs_inner_present <- false;
    state.wcs_read_terminated <- true;
    Ws_poll_ready_error (Wsc_io_policy_denied "Revoked")
  end
  else if not state.wcs_inner_present then begin
    state.wcs_read_terminated <- true;
    Ws_poll_ready_none
  end
  else
    match inner with
    | Ws_poll_ready_none ->
        state.wcs_read_terminated <- true;
        Ws_poll_ready_none
    | other -> other

let ws_connection_poll_write state ~permit_ok ~revoked_ready ~inner
    ~is_close =
  if (not permit_ok) || revoked_ready then begin
    state.wcs_inner_present <- false;
    Ws_poll_ready_error (Wsc_io_policy_denied "Revoked")
  end
  else if not state.wcs_inner_present then
    if is_close then Ws_poll_ready_ok
    else Ws_poll_ready_error Wsc_connection_closed
  else inner

let ws_connection_start_send state ~permit_ok =
  if not permit_ok then begin
    state.wcs_inner_present <- false;
    Error (Wsc_io_policy_denied "Revoked")
  end
  else if not state.wcs_inner_present then Error Wsc_connection_closed
  else Ok ()

(* dialer.rs route arms:
   - TransportDefault: tungstenite connect_async (its proxy
     feature resolves HTTP_PROXY/HTTPS_PROXY/ALL_PROXY/
     NO_PROXY itself), Left stream.
   - Direct: explicit TCP, Right stream.
   - Proxy without no_proxy: explicit CONNECT path.
   - Proxy with no_proxy (non-Windows, or Windows non-matching):
     try tungstenite env semantics first; only
     UnsupportedProxyScheme (HTTPS proxy URL after the target
     was not bypassed) falls back to the explicit TLS-to-proxy
     path; any other error returns as-is.
   - Windows Proxy with no_proxy where env-selected proxy is
     plain http, unauthenticated and equal to the route: skip
     straight to explicit CONNECT so a 407 can retry. *)
type ws_proxy_route =
  | Ws_route_transport_default
  | Ws_route_direct
  | Ws_route_proxy of { url : string; no_proxy : bool }

type ws_dial_arm =
  | Ws_dial_tungstenite_default
  | Ws_dial_explicit_direct
  | Ws_dial_explicit_proxy of string
  | Ws_dial_env_then_explicit_fallback of string

let ws_dialer_arm ~windows ~env_proxy_matches_plain_http = function
  | Ws_route_transport_default -> Ws_dial_tungstenite_default
  | Ws_route_direct -> Ws_dial_explicit_direct
  | Ws_route_proxy { url; no_proxy = false } ->
      Ws_dial_explicit_proxy url
  | Ws_route_proxy { url; no_proxy = true } ->
      if windows && env_proxy_matches_plain_http then
        Ws_dial_explicit_proxy url
      else Ws_dial_env_then_explicit_fallback url

let ws_dialer_env_fallback_verdict url = function
  | Ok () -> `Use_env_stream
  | Error Wsc_url_unsupported_proxy_scheme ->
      `Explicit_proxy url
  | Error e -> `Fail e

(* ProxyEndpoint::parse: an https proxy keeps its port (443
   default captured before rewriting the scheme to http, else
   Url normalization would imply 80) and dials TLS to the
   proxy; UnsupportedProxyScheme passes through, every other
   parse failure is InvalidProxyConfig with the redacted
   placeholder. *)
type ws_proxy_endpoint = {
  wpe_scheme : string;
  wpe_host : string;
  wpe_port : int;
  wpe_tls : bool;
  wpe_has_auth : bool;
}

let ws_proxy_invalid_config = Wsc_url_invalid_proxy_config

let ws_proxy_endpoint_parse url =
  let scheme_end = try String.index url ':' with Not_found -> -1 in
  if scheme_end <= 0 then Error ws_proxy_invalid_config
  else
    let scheme = String.sub url 0 scheme_end in
    let rest =
      String.sub url (scheme_end + 1)
        (String.length url - scheme_end - 1)
    in
    if not (starts_with rest "//") then
      if scheme = "socks5" || scheme = "socks5h" then
        Error ws_proxy_invalid_config
      else Error Wsc_url_unsupported_proxy_scheme
    else
      let authority =
        let after = String.sub rest 2 (String.length rest - 2) in
        match String.index_opt after '/' with
        | Some i -> String.sub after 0 i
        | None -> after
      in
      let has_auth, host_port =
        match String.rindex_opt authority '@' with
        | Some i ->
            ( true,
              String.sub authority (i + 1)
                (String.length authority - i - 1) )
        | None -> (false, authority)
      in
      let host, port =
        if starts_with host_port "[" then
          match String.index_opt host_port ']' with
          | Some close ->
              let host = String.sub host_port 0 (close + 1) in
              let tail =
                String.sub host_port (close + 1)
                  (String.length host_port - close - 1)
              in
              if starts_with tail ":" then
                ( host,
                  int_of_string_opt
                    (String.sub tail 1 (String.length tail - 1)) )
              else (host, None)
          | None -> (host_port, None)
        else
          match String.rindex_opt host_port ':' with
          | Some i ->
              ( String.sub host_port 0 i,
                int_of_string_opt
                  (String.sub host_port (i + 1)
                     (String.length host_port - i - 1)) )
          | None -> (host_port, None)
      in
      if host = "" then Error ws_proxy_invalid_config
      else if scheme = "https" then
        Ok
          { wpe_scheme = "http";
            wpe_host = host;
            wpe_port = (match port with Some p -> p | None -> 443);
            wpe_tls = true;
            wpe_has_auth = has_auth }
      else if scheme = "http" then
        Ok
          { wpe_scheme = "http";
            wpe_host = host;
            wpe_port = (match port with Some p -> p | None -> 80);
            wpe_tls = false;
            wpe_has_auth = has_auth }
      else Error Wsc_url_unsupported_proxy_scheme

(* Explicit proxy dial: TCP to proxy authority, optional TLS
   to the proxy (supplied config or freshly built Codex TLS;
   invalid proxy DNS name is TlsError::InvalidDnsName), then
   CONNECT host:port via connect_via_proxy. Windows only: a
   407 ProxyConnect on a plain unauthenticated http proxy
   reconnects through curl (connect_windows_proxy) with
   Default/Custom TLS mirroring tls_config presence. *)
let ws_dialer_proxy_tls_plan ~has_tls_config endpoint =
  if not endpoint.wpe_tls then `Plain_tcp
  else if has_tls_config then `Tls_supplied_config
  else `Tls_build_codex_config

let ws_dialer_windows_407_retry ~windows endpoint = function
  | Wsc_url_proxy_connect "HTTP CONNECT failed with status 407"
    when windows && endpoint.wpe_scheme = "http"
         && not endpoint.wpe_has_auth && not endpoint.wpe_tls ->
      true
  | _ -> false

(* websocket_host/port: missing host is NoHostName; explicit
   port wins, else ws=80 / wss=443, any other scheme is
   UnsupportedUrlScheme. host_port brackets bare IPv6. *)
let ws_dialer_host = function
  | Some host -> Ok host
  | None -> Error Wsc_url_no_host_name

let ws_dialer_port ~scheme ~explicit_port =
  match explicit_port with
  | Some port -> Ok port
  | None -> (
      match scheme with
      | Some "ws" -> Ok 80
      | Some "wss" -> Ok 443
      | _ -> Error Wsc_url_unsupported_scheme)

let ws_dialer_host_port host port =
  if contains_sub host ":" && not (starts_with host "[") then
    Printf.sprintf "[%s]:%d" host port
  else Printf.sprintf "%s:%d" host port

(* Loopback dial re-checks after DNS: non-loopback resolutions
   are filtered out; none left is PermissionDenied. *)
let ws_dialer_loopback_addresses addresses =
  let kept = List.filter ip_is_loopback addresses in
  if kept = [] then
    Error
      ( "PermissionDenied",
        "direct WebSocket connections must resolve to a loopback \
         address" )
  else Ok kept

(* Happy eyeballs: first address dials immediately; the rest
   interleave alternate-family first (alternate, preferred,
   alternate, ...) relative to the first address's family.
   A new attempt starts on each failure or every 250ms,
   whichever first; first success wins; when the queue is
   empty the in-flight attempts drain and the LAST error
   returns; no addresses is InvalidInput; attempts ending
   with no error recorded is the verbatim other-error. *)
let ws_happy_eyeballs_delay_ms = 250

let ws_happy_eyeballs_order addresses =
  match addresses with
  | [] -> []
  | first :: rest ->
      let first_is_v4 = not (contains_sub first ":") in
      let preferred, alternate =
        List.partition
          (fun a -> (not (contains_sub a ":")) = first_is_v4)
          rest
      in
      let rec interleave alt pref acc =
        match (alt, pref) with
        | [], [] -> List.rev acc
        | a :: ar, [] -> interleave ar [] (a :: acc)
        | [], p :: pr -> interleave [] pr (p :: acc)
        | a :: ar, p :: pr -> interleave ar pr (p :: a :: acc)
      in
      first :: interleave alternate preferred []

type ws_happy_event =
  | Ws_attempt_succeeded of string
  | Ws_attempt_failed of string
  | Ws_delay_elapsed

type ws_happy_state = {
  mutable wh_queue : string list;
  mutable wh_in_flight : int;
  mutable wh_last_error : string option;
}

let ws_happy_create addresses =
  match ws_happy_eyeballs_order addresses with
  | [] ->
      Error ("InvalidInput", "could not resolve to any address")
  | _first :: queue ->
      Ok
        { wh_queue = queue;
          wh_in_flight = 1;
          wh_last_error = None }

(* Returns the next action: start an attempt, keep waiting,
   succeed, or fail with the surfaced error. *)
let ws_happy_step state = function
  | Ws_attempt_succeeded addr -> `Succeeded addr
  | Ws_attempt_failed error ->
      state.wh_in_flight <- state.wh_in_flight - 1;
      state.wh_last_error <- Some error;
      (match state.wh_queue with
       | next :: rest ->
           state.wh_queue <- rest;
           state.wh_in_flight <- state.wh_in_flight + 1;
           `Start_attempt next
       | [] ->
           if state.wh_in_flight = 0 then `Failed error
           else `Wait)
  | Ws_delay_elapsed -> (
      match state.wh_queue with
      | next :: rest ->
          state.wh_queue <- rest;
          state.wh_in_flight <- state.wh_in_flight + 1;
          `Start_attempt next
      | [] -> `Wait)

let ws_happy_drained_error state =
  match state.wh_last_error with
  | Some e -> e
  | None -> "connection attempts ended without an error"

let ws_happy_empty_queue_error =
  "connection address queue unexpectedly empty"

(* TCP nodelay is set on the winning stream only, after the
   race; a set_nodelay failure fails the dial. *)
let ws_dialer_nodelay_plan connector =
  if connector.wsc_tcp_nodelay then `Set_nodelay_on_winner
  else `Leave_default

