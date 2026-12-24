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

(* url.rs: normalize user-supplied ollama host. *)
let ollama_normalize_base_url raw =
  let raw = String.trim raw in
  let raw = Codex_retry.trim_end_slashes raw in
  if raw = "" then ollama_default_base_url
  else if
    String.length raw >= 7 && String.sub raw 0 7 = "http://"
    || String.length raw >= 8 && String.sub raw 0 8 = "https://"
  then raw
  else "http://" ^ raw

type ollama_model = { name : string; size : int64 option }

let ollama_list_models ~base_url =
  let url =
    Codex_retry.trim_end_slashes base_url ^ ollama_tags_path
  in
  match T.Sqrequest_transport.send { T.meth = "GET"; url; headers = []; body = None } with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (Printf.sprintf "ollama request failed with status %d" resp.T.status)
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

let parse_ollama_pull_line line =
  match J.of_string line with
  | Ok j -> (
      match J.get_string "status" j with
      | Some status ->
          Some
            {
              status;
              completed = J.get_int64 "completed" j;
              total = J.get_int64 "total" j;
            }
      | None -> None)
  | Error _ -> None

(* line_buffer.rs: split a byte stream into lines. *)
type line_buffer = { mutable pending : string }

let line_buffer_create () = { pending = "" }

let line_buffer_feed buf chunk =
  buf.pending <- buf.pending ^ chunk;
  let rec go acc =
    match String.index_opt buf.pending '\n' with
    | Some i ->
        let line = String.sub buf.pending 0 i in
        buf.pending <-
          String.sub buf.pending (i + 1)
            (String.length buf.pending - i - 1);
        go (String.trim line :: acc)
    | None -> List.rev acc
  in
  go []

(* ---------- lmstudio ---------- *)

let lmstudio_default_base_url = "http://localhost:1234"
let lmstudio_models_path = "/v1/models"

let lmstudio_list_models ~base_url =
  let url =
    Codex_retry.trim_end_slashes base_url ^ lmstudio_models_path
  in
  match T.Sqrequest_transport.send { T.meth = "GET"; url; headers = []; body = None } with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (Printf.sprintf "lmstudio request failed with status %d"
             resp.T.status)
      else
        match J.of_string resp.T.body with
        | Error e -> Error e
        | Ok j ->
            let ids =
              match J.get_list "data" j with
              | Some items ->
                  List.filter_map (fun item -> J.get_string "id" item) items
              | None -> []
            in
            Ok ids

(* find_lms: ~/.lmstudio/bin/lms *)
let find_lms ~home_dir =
  let candidate =
    Filename.concat home_dir ".lmstudio/bin/lms"
  in
  try
    Unix.access candidate [ Unix.X_OK ];
    Some candidate
  with Unix.Unix_error _ -> None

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
