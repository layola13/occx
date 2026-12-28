(* Backend-adjacent provider crates, second-pass breadth.
   Upstream: backend-client/src/{lib,types,client,client/*}.rs,
   chatgpt/src/{lib,chatgpt_client,connectors}.rs,
   ollama/src/{lib,client,line_buffer,parser,pull,url}.rs,
   lmstudio/src/{lib,client}.rs, secrets/src/{lib,local,
   local_error,sanitizer}.rs, responses-api-proxy/src/{lib,auth,
   dump,github_oidc,read_api_key}.rs.
   Reuse: ococ has no backend-client equivalent; ollama/lmstudio
   probing mechanism mirrors ococ provider_env local checks. *)

module J = Codex_json
module T = Codex_transport

(* ---------- backend-client path styles ---------- *)

type path_style = Codex_api | Chatgpt_api

let path_style_of_base_url base_url =
  let contains sub =
    let n = String.length base_url and m = String.length sub in
    let rec go i =
      i + m <= n && (String.sub base_url i m = sub || go (i + 1))
    in
    go 0
  in
  if contains "/backend-api" then Chatgpt_api else Codex_api

let backend_url base_url style suffix =
  let base = Codex_retry.trim_end_slashes base_url in
  match style with
  | Codex_api -> base ^ "/api/codex/" ^ suffix
  | Chatgpt_api -> base ^ "/wham/" ^ suffix

let accounts_check_url base style = backend_url base style "accounts/check"
let profiles_me_url base style = backend_url base style "profiles/me"
let config_bundle_url base style = backend_url base style "config/bundle"
let settings_user_url base style = backend_url base style "settings/user"

let workspace_messages_url base style =
  backend_url base style "workspace-messages"

let send_add_credits_nudge_email_url base style =
  backend_url base style "accounts/send_add_credits_nudge_email"

let usage_url base style = backend_url base style "usage"

let rate_limit_reset_credits_url base style =
  backend_url base style "rate-limit-reset-credits"

let rate_limit_reset_credits_consume_url base style =
  backend_url base style "rate-limit-reset-credits/consume"

let statsig_bootstrap_path = function
  | Codex_api -> "/api/codex/statsig/bootstrap"
  | Chatgpt_api -> "/wham/statsig/bootstrap"

let thread_usage_query_url base style =
  backend_url base style "usage/thread_usage/query"

let thread_estimates_query_url base style =
  backend_url base style "usage/thread-estimates/query"

let backend_get ~base_url ~suffix ~headers =
  let style = path_style_of_base_url base_url in
  let url = backend_url base_url style suffix in
  match T.Sqrequest_transport.send { T.meth = "GET"; url; headers; body = None } with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match J.of_string resp.T.body with
        | Ok j -> Ok j
        | Error e -> Error e
      else
        Error
          (Printf.sprintf "backend request failed with status %d" resp.T.status)

(* ---------- ollama ---------- *)

let ollama_default_base_url = "http://localhost:11434"
let ollama_tags_path = "/api/tags"
let ollama_version_path = "/api/version"
let ollama_pull_path = "/api/pull"
let ollama_models_path = "/v1/models"

(* url.rs whole: is_openai_compatible_base_url trims trailing
   slashes then tests the "/v1" suffix; base_url_to_host_root
   trims slashes, then trim_end_matches("/v1") repeatedly (the
   Rust pattern trim repeats), then trims slashes again. *)
let ollama_is_openai_compatible_base_url base_url =
  let trimmed = Codex_retry.trim_end_slashes base_url in
  let n = String.length trimmed in
  n >= 3 && String.sub trimmed (n - 3) 3 = "/v1"

let ollama_base_url_to_host_root base_url =
  let trimmed = Codex_retry.trim_end_slashes base_url in
  if ollama_is_openai_compatible_base_url base_url then begin
    let rec strip s =
      let n = String.length s in
      if n >= 3 && String.sub s (n - 3) 3 = "/v1" then
        strip (String.sub s 0 (n - 3))
      else s
    in
    Codex_retry.trim_end_slashes (strip trimmed)
  end
  else trimmed

(* Normalize a user-supplied ollama host to its native root:
   scheme is added when absent, then the /v1 root is stripped
   exactly as base_url_to_host_root does. *)
let ollama_normalize_base_url raw =
  let raw = String.trim raw in
  if raw = "" then ollama_default_base_url
  else
    let with_scheme =
      if
        (String.length raw >= 7 && String.sub raw 0 7 = "http://")
        || (String.length raw >= 8 && String.sub raw 0 8 = "https://")
      then raw
      else "http://" ^ raw
    in
    ollama_base_url_to_host_root with_scheme

type ollama_model = { name : string; size : int64 option }

let ollama_list_models ~base_url =
  let url =
    Codex_retry.trim_end_slashes base_url ^ ollama_tags_path
  in
  match T.Sqrequest_transport.send { T.meth = "GET"; url; headers = []; body = None } with
  | Error msg -> Error msg
  | Ok resp ->
      (* client.rs fetch_models: a non-success status is an
         empty model list, not an error. *)
      if resp.T.status < 200 || resp.T.status >= 300 then Ok []
      else
        match J.of_string resp.T.body with
        | Error e -> Error e
        | Ok j ->
            let models =
              match J.get_list "models" j with
              | Some items ->
                  List.filter_map
                    (fun item ->
                      match J.get_string "name" item with
                      | Some name ->
                          Some { name; size = J.get_int64 "size" item }
                      | None -> None)
                    items
              | None -> []
            in
            Ok models

(* pull.rs progress line: {"status":...,"completed":N,"total":M} *)
type ollama_pull_progress = {
  status : string;
  completed : int64 option;
  total : int64 option;
}

(* parser.rs as_u64: the full u64 range counts (values above
   i64::MAX ride in int64 bit patterns), "-0" is u64 zero;
   negatives, fractions, exponents and overflow are absent. *)
let json_u64 = function
  | Some (J.Num n) ->
      if n = "-0" then Some 0L
      else if
        n <> "" && String.for_all (fun c -> c >= '0' && c <= '9') n
      then
        let rec go i acc =
          if i >= String.length n then Some acc
          else
            let digit = Int64.of_int (Char.code n.[i] - Char.code '0') in
            let limit = Int64.unsigned_div (Int64.sub (-1L) digit) 10L in
            if Int64.unsigned_compare acc limit > 0 then None
            else go (i + 1) (Int64.add (Int64.mul acc 10L) digit)
        in
        go 0 0L
      else None
  | _ -> None

let parse_ollama_pull_line line =
  match J.of_string line with
  | Ok j -> (
      match J.get_string "status" j with
      | Some status ->
          Some
            {
              status;
              completed = json_u64 (J.get "completed" j);
              total = json_u64 (J.get "total" j);
            }
      | None -> None)
  | Error _ -> None

(* parser.rs pull_events_from_value + pull.rs PullEvent: status
   first (success adds a second Success event), then chunk
   progress when either count is a u64; digest defaults to "". *)
type ollama_pull_event =
  | Pull_status of string
  | Pull_chunk_progress of {
      digest : string;
      total : int64 option;
      completed : int64 option;
    }
  | Pull_success
  | Pull_error of string

let ollama_pull_events_from_value j =
  let status_events =
    match J.get_string "status" j with
    | Some status ->
        Pull_status status
        :: (if status = "success" then [ Pull_success ] else [])
    | None -> []
  in
  let total = json_u64 (J.get "total" j) in
  let completed = json_u64 (J.get "completed" j) in
  if total = None && completed = None then status_events
  else
    status_events
    @ [
        Pull_chunk_progress
          {
            digest =
              (match J.get_string "digest" j with
              | Some d -> d
              | None -> "");
            total;
            completed;
          };
      ]

(* line_buffer.rs whole: scanned_len remembers the prefix known
   to hold no newline; take_line returns the line including its
   newline, untrimmed, and resets the scan. *)
type line_buffer = { mutable pending : string; mutable scanned_len : int }

let line_buffer_create () = { pending = ""; scanned_len = 0 }

let line_buffer_extend buf chunk = buf.pending <- buf.pending ^ chunk

let line_buffer_take_line buf =
  let n = String.length buf.pending in
  let rec find i =
    if i >= n then None
    else if buf.pending.[i] = '\n' then Some i
    else find (i + 1)
  in
  match find buf.scanned_len with
  | None ->
      buf.scanned_len <- n;
      None
  | Some i ->
      let line = String.sub buf.pending 0 (i + 1) in
      buf.pending <- String.sub buf.pending (i + 1) (n - i - 1);
      buf.scanned_len <- 0;
      Some line

let line_buffer_feed buf chunk =
  line_buffer_extend buf chunk;
  let rec go acc =
    match line_buffer_take_line buf with
    | Some line -> go (line :: acc)
    | None -> List.rev acc
  in
  go []

(* ---------- lmstudio ---------- *)

let lmstudio_default_base_url = "http://localhost:1234/v1"
(* client.rs appends to the configured base (which carries /v1):
   check/fetch use "/models", load uses "/responses". *)
let lmstudio_models_path = "/models"
let lmstudio_responses_path = "/responses"

(* http::StatusCode Display: "404 Not Found", and
   "{code} <unknown status code>" without a canonical reason;
   the reason table is Codex_encoding_utilities. *)
let http_status_display status =
  match Codex_encoding_utilities.http_status_reason status with
  | Some reason -> Printf.sprintf "%d %s" status reason
  | None -> Printf.sprintf "%d <unknown status code>" status

let lmstudio_list_models ~base_url =
  let url =
    Codex_retry.trim_end_slashes base_url ^ lmstudio_models_path
  in
  match T.Sqrequest_transport.send { T.meth = "GET"; url; headers = []; body = None } with
  | Error msg -> Error ("Request failed: " ^ msg)
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          ("Failed to fetch models: " ^ http_status_display resp.T.status)
      else
        match J.of_string resp.T.body with
        | Error e -> Error ("JSON parse error: " ^ e)
        | Ok j -> (
            match J.get_list "data" j with
            | Some items ->
                Ok (List.filter_map (fun item -> J.get_string "id" item) items)
            | None -> Error "No 'data' array in response")

(* find_lms_with_home_dir: "lms" in PATH first (which: an
   executable file, a directory does not count), then the
   {home}/.lmstudio/bin/lms fallback by existence, not
   executability; an empty home roots the fallback at
   "/.lmstudio/bin/lms". *)
let find_lms ~home_dir =
  let in_path =
    match Sys.getenv_opt "PATH" with
    | None -> false
    | Some path ->
        String.split_on_char ':' path
        |> List.exists (fun dir ->
               let dir = if dir = "" then "." else dir in
               let candidate = Filename.concat dir "lms" in
               try
                 Unix.access candidate [ Unix.X_OK ];
                 not (Sys.is_directory candidate)
               with Unix.Unix_error _ | Sys_error _ -> false)
  in
  if in_path then Some "lms"
  else
    let candidate = home_dir ^ "/.lmstudio/bin/lms" in
    if Sys.file_exists candidate then Some candidate else None

(* ---------- secrets ---------- *)

let secrets_keyring_service = "codex"

type secret_name = string

let secret_name_create raw =
  (* Rust str::trim is Unicode Pattern_White_Space, not ASCII. *)
  let trimmed = Codex_auth_modes.unicode_trim raw in
  if trimmed = "" then Error "secret name must not be empty"
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c = '_')
         trimmed)
  then Error "secret name must contain only A-Z, 0-9, or _"
  else Ok trimmed

type secret_scope = Global | Environment of string

let secret_scope_environment env_id =
  let trimmed = Codex_auth_modes.unicode_trim env_id in
  if trimmed = "" then Error "environment id must not be empty"
  else Ok (Environment trimmed)

let secret_canonical_key scope name =
  match scope with
  | Global -> "global/" ^ name
  | Environment env_id -> Printf.sprintf "env/%s/%s" env_id name

type secrets_backend_kind = Local_backend

(* sanitizer.rs redact_secrets, hand-rolled equivalents of the
   four upstream regexes (no regex library in provider lib). *)
let is_alnum c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')

(* Regex \b: previous byte is not a word byte [A-Za-z0-9_]. *)
let word_boundary_before input i =
  i = 0 || not (is_alnum input.[i - 1] || input.[i - 1] = '_')

let word_boundary_after input i =
  i >= String.length input
  || not (is_alnum input.[i] || input.[i] = '_')

let redact_bearer_tokens input =
  let lower = String.lowercase_ascii input in
  let buf = Buffer.create (String.length input) in
  let n = String.length input in
  let rec go i =
    if i >= n then Buffer.contents buf
    else if
      word_boundary_before input i
      && i + 6 <= n && String.sub lower i 6 = "bearer"
      && i + 6 < n && (input.[i + 6] = ' ' || input.[i + 6] = '\t')
    then begin
      let j = ref (i + 6) in
      while !j < n && (input.[!j] = ' ' || input.[!j] = '\t') do
        incr j
      done;
      let start = !j in
      while
        !j < n
        && (is_alnum input.[!j]
           || String.contains "._~+/-" input.[!j])
      do
        incr j
      done;
      while !j < n && input.[!j] = '=' do
        incr j
      done;
      if !j - start >= 16 then begin
        Buffer.add_string buf "Bearer [REDACTED_SECRET]";
        go !j
      end
      else begin
        Buffer.add_char buf input.[i];
        go (i + 1)
      end
    end
    else begin
      Buffer.add_char buf input.[i];
      go (i + 1)
    end
  in
  go 0

let redact_openai_keys input =
  let buf = Buffer.create (String.length input) in
  let n = String.length input in
  let rec go i =
    if i >= n then Buffer.contents buf
    else if i + 3 <= n && String.sub input i 3 = "sk-" then begin
      let j = ref (i + 3) in
      while !j < n && is_alnum input.[!j] do
        incr j
      done;
      if !j - (i + 3) >= 20 then begin
        Buffer.add_string buf "[REDACTED_SECRET]";
        go !j
      end
      else begin
        Buffer.add_char buf input.[i];
        go (i + 1)
      end
    end
    else begin
      Buffer.add_char buf input.[i];
      go (i + 1)
    end
  in
  go 0

let redact_aws_access_key_ids input =
  let buf = Buffer.create (String.length input) in
  let n = String.length input in
  let rec go i =
    if i >= n then Buffer.contents buf
    else if
      word_boundary_before input i && i + 20 <= n
      && String.sub input i 4 = "AKIA" && word_boundary_after input (i + 20)
    then begin
      let ok = ref true in
      for k = i + 4 to i + 19 do
        let c = input.[k] in
        if not ((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z')) then
          ok := false
      done;
      if !ok then begin
        Buffer.add_string buf "[REDACTED_SECRET]";
        go (i + 20)
      end
      else begin
        Buffer.add_char buf input.[i];
        go (i + 1)
      end
    end
    else begin
      Buffer.add_char buf input.[i];
      go (i + 1)
    end
  in
  go 0


(* SECRET_ASSIGNMENT_REGEX: keyword (api key / token / secret /
   password) at a word boundary, separator, optional quote and
   8+ non-space value bytes; keyword/separator/quote preserved. *)
let redact_secret_assignments input =
  let lower = String.lowercase_ascii input in
  let n = String.length input in
  let keywords = [ "api_key"; "api-key"; "apikey"; "token"; "secret"; "password" ] in
  let is_ws c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012'
  in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then Buffer.contents buf
    else
      let keyword =
        if word_boundary_before input i then
          List.find_opt
            (fun kw ->
              let m = String.length kw in
              i + m <= n && String.sub lower i m = kw
              && word_boundary_after input (i + m))
            keywords
        else None
      in
      match keyword with
      | None ->
          Buffer.add_char buf input.[i];
          go (i + 1)
      | Some kw ->
          let j = ref (i + String.length kw) in
          while !j < n && is_ws input.[!j] do
            incr j
          done;
          if !j < n && (input.[!j] = ':' || input.[!j] = '=') then begin
            incr j;
            while !j < n && is_ws input.[!j] do
              incr j
            done;
            let quote_end =
              if !j < n && (input.[!j] = '"' || input.[!j] = '\'')
              then !j + 1
              else !j
            in
            let k = ref quote_end in
            while
              !k < n && not (is_ws input.[!k])
              && input.[!k] <> '"' && input.[!k] <> '\''
            do
              incr k
            done;
            if !k - quote_end >= 8 then begin
              Buffer.add_substring buf input i (quote_end - i);
              Buffer.add_string buf "[REDACTED_SECRET]";
              go !k
            end
            else begin
              Buffer.add_char buf input.[i];
              go (i + 1)
            end
          end
          else begin
            Buffer.add_char buf input.[i];
            go (i + 1)
          end
  in
  go 0

let redact_secrets input =
  input |> redact_bearer_tokens |> redact_openai_keys
  |> redact_aws_access_key_ids |> redact_secret_assignments

(* Local encrypted secrets backend: Codex_secrets_local + Codex_age. *)

(* ---------- responses-api-proxy surface ---------- *)

type responses_api_proxy_args = {
  listen : string;
  upstream_url : string;
  dump_dir : string option;
}

(* responses-api-proxy server: Codex_responses_proxy. *)

(* ---------- chatgpt connectors surface ---------- *)

type chatgpt_connector = {
  connector_id : string;
  name : string option;
}

(* ChatGPT connectors listing: Codex_connectors. *)

(* ---------- round45 production fixes: backend-client client.rs
   construction, headers, exec, endpoints, rate-limit mapping -- *)

(* with_http: trim trailing slashes, then chatgpt/chat.openai
   hosts without /backend-api gain it (prefix match, upstream) *)
let normalize_backend_base_url base_url =
  let base = Codex_retry.trim_end_slashes base_url in
  let starts prefix =
    String.length base >= String.length prefix
    && String.sub base 0 (String.length prefix) = prefix
  in
  let contains sub =
    let n = String.length base and m = String.length sub in
    let rec go i = i + m <= n && (String.sub base i m = sub || go (i + 1)) in
    go 0
  in
  if
    (starts "https://chatgpt.com" || starts "https://chat.openai.com")
    && not (contains "/backend-api")
  then base ^ "/backend-api"
  else base

(* config_bundle_url: custom config server strips ONE trailing
   slash and uses /codex/config/bundle beneath its base *)
let config_bundle_url_for ~config_server_base_url ~base_url ~style =
  match config_server_base_url with
  | Some base ->
      let base =
        let n = String.length base in
        if n > 0 && base.[n - 1] = '/' then String.sub base 0 (n - 1)
        else base
      in
      base ^ "/codex/config/bundle"
  | None -> config_bundle_url base_url style

let backend_default_user_agent = "codex-cli"
let user_settings_cache_control = "no-cache, no-store"
let workspace_messages_cache_control = "no-store"

(* headers_with: UA first (default codex-cli), auth applied,
   then account id (invalid skipped), fedramp, then validate *)
let backend_headers ~initial ~user_agent ~auth_headers ~account_id
    ~fedramp =
  let valid v =
    String.for_all
      (fun c ->
        let code = Char.code c in
        code = 9 || (code >= 32 && code <> 127))
      v
  in
  let set headers name value =
    List.filter
      (fun (k, _) -> String.lowercase_ascii k <> String.lowercase_ascii name)
      headers
    @ [ (name, value) ]
  in
  let h =
    set initial "user-agent"
      (match user_agent with Some ua -> ua | None -> backend_default_user_agent)
  in
  let h =
    List.fold_left (fun acc (k, v) -> set acc k v) h auth_headers
  in
  let h =
    match account_id with
    | Some acc when valid acc ->
        set h Codex_http_client.chatgpt_account_id_header acc
    | _ -> h
  in
  if fedramp then set h "X-OpenAI-Fedramp" "true" else h

(* exec_request / detailed failure wording; status Display is
   "404 Not Found" style via http_status_display when known *)
let exec_failure_message ~meth ~url ~status ~content_type ~body =
  Printf.sprintf "%s %s failed: %s; content-type=%s; body=%s" meth url
    (http_status_display status) content_type body

let decode_failure_message ~url ~error ~content_type ~body =
  Printf.sprintf "Decode error for %s: %s; content-type=%s; body=%s" url
    error content_type body

let accounts_check_invalid_message = "Invalid accounts response."

(* bootstrap GET: only connect/timeout/request Other errors or
   the 5s timeout retry once via system proxy; policy/status
   responses return as-is *)
let bootstrap_retry_decision ~allows_system_proxy_fallback ~outcome =
  if not allows_system_proxy_fallback then `Return
  else
    match outcome with
    | `Timeout -> `Retry_system_proxy
    | `Other_route_error kind
      when kind = "connect" || kind = "timeout" || kind = "request" ->
        `Retry_system_proxy
    | _ -> `Return

let bootstrap_timeout_seconds = 5

(* transcribe_audio *)
let transcribe_extension = function
  | "audio/wav" -> Ok "wav"
  | "audio/mpeg" -> Ok "mp3"
  | "audio/mp4" -> Ok "m4a"
  | "audio/webm" -> Ok "webm"
  | "audio/ogg" -> Ok "ogg"
  | _ -> Error "unsupported audio format"

let transcribe_max_response_bytes = 64 * 1024
let transcribe_failure_message = "transcription failed"

let transcribe_multipart_body ~boundary ~extension ~mime ~bytes =
  "--" ^ boundary
  ^ "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"audio."
  ^ extension ^ "\"\r\nContent-Type: " ^ mime ^ "\r\n\r\n" ^ bytes
  ^ "\r\n--" ^ boundary ^ "--\r\n"

(* record_local_thread_delete_requests *)
let delete_events_body ~thread_ids ~user_id ~account_id =
  J.obj
    [
      ( "events",
        J.arr
          (List.map
             (fun thread_id ->
               J.obj
                 [
                   ("event_type", J.str "codex_local_thread_delete_event");
                   ( "event_params",
                     J.obj
                       [
                         ("thread_id", J.str thread_id);
                         ("user_id", J.str user_id);
                         ("account_id", J.str account_id);
                       ] );
                 ])
             thread_ids) );
    ]

let delete_verdict = function
  | `Auth_error -> Error "auth"
  | `Send_timeout -> Error "timeout"
  | `Send_other -> Error "transport"
  | `Status 204 -> Ok ()
  | `Status status -> Error (Printf.sprintf "unexpected_status:%d" status)

(* voice settings *)
let voice_settings_query spoken_language =
  ("voice_mode", "wingman")
  ::
  (match spoken_language with
  | Some language -> [ ("spoken_language", language) ]
  | None -> [])

let set_voice_query voice = [ ("feature", "voice_name"); ("value", voice) ]

let voice_settings_verdict ~status =
  if status >= 200 && status < 300 then Ok ()
  else Error (Printf.sprintf "HTTP %s" (http_status_display status))

(* share_feedback gate: Reject policy, openai api url, path ends
   /backend-api/codex, no query/fragment; join wham/feedback/share *)
let share_feedback_url ~redirect_reject ~base_url =
  let trimmed = Codex_retry.trim_end_slashes base_url in
  let has_query_or_fragment =
    String.contains trimmed '?' || String.contains trimmed '#'
  in
  let ends suffix =
    let n = String.length trimmed and m = String.length suffix in
    n >= m && String.sub trimmed (n - m) m = suffix
  in
  if
    redirect_reject
    && Codex_http_client.is_openai_api_url trimmed
    && ends "/backend-api/codex" && not has_query_or_fragment
  then
    (* Url::join replaces the last path segment *)
    let parent =
      match String.rindex_opt trimmed '/' with
      | Some i -> String.sub trimmed 0 (i + 1)
      | None -> trimmed ^ "/"
    in
    Ok (parent ^ "wham/feedback/share")
  else Error "share_feedback gate"

(* with_bearer_token: config-server tokens skip claim parsing;
   data-shaped JWT claim errors bail, opaque tokens pass,
   fedramp claim ORs into the flag *)
let bearer_fedramp_decision ~has_config_server ~already_fedramp
    ~claims =
  if has_config_server then Ok already_fedramp
  else
    match claims with
    | `Claims_fedramp flag -> Ok (already_fedramp || flag)
    | `Json_data_error -> Error "Invalid ChatGPT access token claims"
    | `Other_error -> Ok already_fedramp

(* with_user_agent: invalid header value is silently ignored *)
let with_user_agent_decision ~current ~candidate =
  let valid =
    String.for_all
      (fun c ->
        let code = Char.code c in
        code = 9 || (code >= 32 && code <> 127))
      candidate
  in
  if valid then Some candidate else current

(* rate-limit mapping *)
let window_minutes_from_seconds seconds =
  if seconds <= 0 then None else Some ((seconds + 59) / 60)

let map_rate_limit_reached_kind = function
  | "rate_limit_reached" -> Some "rate_limit_reached"
  | "workspace_owner_credits_depleted" ->
      Some "workspace_owner_credits_depleted"
  | "workspace_member_credits_depleted" ->
      Some "workspace_member_credits_depleted"
  | "workspace_owner_usage_limit_reached" ->
      Some "workspace_owner_usage_limit_reached"
  | "workspace_member_usage_limit_reached" ->
      Some "workspace_member_usage_limit_reached"
  | _ -> None

let map_individual_limit_unit = function
  | None | Some "credit" -> Some "credit"
  | Some "usd" -> Some "usd"
  | Some _ -> None

(* Backend PlanType serde has an other-arm: any unrecognized
   raw value decodes as Unknown, then maps to the account
   Unknown plan; known variants keep their spelling except
   education -> edu. *)
let map_backend_plan_type = function
  | "edu" | "education" -> "edu"
  | ("free" | "go" | "plus" | "pro" | "prolite" | "promax" | "team"
    | "self_serve_business_prolite" | "self_serve_business_usage_based"
    | "business" | "ent26" | "hc_consumption" | "law" | "finserv"
    | "enterprise_cbp_automation" | "enterprise_cbp_usage_based"
    | "enterprise" | "edu_plus" | "edu_pro" | "sci" | "sci_plus") as known ->
      known
  | _ -> "unknown"

(* get_rate_limits prefers limit_id codex, else first snapshot *)
let preferred_rate_limit_snapshot snapshots =
  match List.find_opt (fun (id, _) -> id = Some "codex") snapshots with
  | Some found -> Some found
  | None -> ( match snapshots with [] -> None | first :: _ -> Some first)

let add_credits_nudge_body credit_type =
  J.obj [ ("credit_type", J.str credit_type) ]
