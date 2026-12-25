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

(* parser.rs as_u64: only non-negative integer spellings count;
   negatives, fractions and exponents are absent. *)
let json_u64 = function
  | Some (J.Num n) ->
      if
        n <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') n
      then Int64.of_string_opt n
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

(* http::StatusCode Display: "404 Not Found". *)
let http_status_display status =
  let reason =
    match status with
    | 200 -> "OK"
    | 201 -> "Created"
    | 204 -> "No Content"
    | 301 -> "Moved Permanently"
    | 302 -> "Found"
    | 400 -> "Bad Request"
    | 401 -> "Unauthorized"
    | 403 -> "Forbidden"
    | 404 -> "Not Found"
    | 408 -> "Request Timeout"
    | 409 -> "Conflict"
    | 429 -> "Too Many Requests"
    | 500 -> "Internal Server Error"
    | 502 -> "Bad Gateway"
    | 503 -> "Service Unavailable"
    | 504 -> "Gateway Timeout"
    | _ -> "<unknown status code>"
  in
  Printf.sprintf "%d %s" status reason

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

(* find_lms_with_home_dir: "lms" in PATH first (which), then the
   ~/.lmstudio/bin/lms fallback by existence, not executability. *)
let find_lms ~home_dir =
  let in_path =
    match Sys.getenv_opt "PATH" with
    | None -> false
    | Some path ->
        String.split_on_char ':' path
        |> List.exists (fun dir ->
               let dir = if dir = "" then "." else dir in
               try
                 Unix.access (Filename.concat dir "lms") [ Unix.X_OK ];
                 true
               with Unix.Unix_error _ -> false)
  in
  if in_path then Some "lms"
  else
    let candidate = Filename.concat home_dir ".lmstudio/bin/lms" in
    if Sys.file_exists candidate then Some candidate else None

(* ---------- secrets ---------- *)

let secrets_keyring_service = "codex"

type secret_name = string

let secret_name_create raw =
  let trimmed = String.trim raw in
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
  let trimmed = String.trim env_id in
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
