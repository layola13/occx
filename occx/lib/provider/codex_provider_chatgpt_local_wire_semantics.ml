(* Completeness deepening round 44 (2026-12-25): chatgpt +
   ollama/lmstudio wire execution本体, semantic 1:1 at 52baeae.
   Transcribes the fine layer earlier rounds left as client
   shaping over supplied state — chatgpt_client.rs whole (gate
   wording split between get/post, URL trim join, header insert
   order, timeout application, success/failure wording, cached
   client factory+residency reuse, prepare_client_auth runtime
   validation order), connectors.rs whole (apps gate, cached
   residency, metadata missing-id batch with duplicate handling,
   commit before extend, final ordering, include_tools strip,
   BatchApp alias/defaults, merge accessible filter, plugin-app
   projection) with connectors merge.rs whole (placeholder name
   replacement, field fill, plugin-name union, accessibility
   sort), ollama url.rs/line_buffer.rs/parser.rs/pull.rs/client.rs/
   lib.rs whole (repeated /v1 trim, scanned prefix, status+
   success double event in the stream, error termination,
   reporter manifest skip/padding/GB/speed, version v-trim and
   semver gate, ensure wording), lmstudio client.rs/lib.rs whole
   (check/load/fetch wording, data-array ladder, find_lms PATH
   then fallback existence, download args and exit code, ensure
   non-fatal fetch and background load).  Overlap registered
   only: local shaping from Codex_backend and
   Codex_local_providers_websocket; nothing replaced.  ococ
   overlap unchanged. *)

module J = Codex_json
module B = Codex_backend

let registry =
  [
    "chatgpt get gate wording backticks";
    "chatgpt post gate wording plain";
    "chatgpt url trim join";
    "chatgpt header insert order sku";
    "chatgpt timeout optional get required post";
    "chatgpt success parse failure wording";
    "chatgpt cached client residency reuse";
    "chatgpt prepare auth runtime validate order";
    "connectors apps gate cached empty";
    "connectors list auth unavailable wording";
    "connectors metadata gates account";
    "connectors metadata missing batch order";
    "connectors metadata duplicate app ids";
    "connectors metadata fetched unrequested dropped";
    "connectors metadata commit before extend";
    "connectors metadata include tools strip";
    "connectors batch app alias dark icon";
    "connectors batch app tool defaults";
    "connectors get apps request order sku";
    "connectors merge accessible loaded filter";
    "connectors merge placeholder name fill";
    "connectors merge plugin names union sort";
    "connectors plugin apps projection dedupe";
    "ollama openai compat suffix trim";
    "ollama host root repeated v1 trim";
    "ollama probe url compat native";
    "ollama fetch models nonsuccess empty";
    "ollama fetch version v trim semver";
    "ollama supports responses version gate";
    "ollama ensure responses too old wording";
    "ollama pull request body order";
    "ollama line buffer scanned prefix";
    "ollama parser status success progress";
    "ollama parser u64 digest default";
    "ollama stream double success event";
    "ollama stream error terminates after events";
    "ollama stream invalid lines skipped";
    "ollama pull reporter initial status";
    "ollama reporter manifest skip pad";
    "ollama reporter chunk totals header";
    "ollama reporter speed success error noop";
    "ollama ensure oss pull missing warn";
    "lmstudio check server wording";
    "lmstudio load model body wording";
    "lmstudio fetch models data ladder";
    "lmstudio find lms path fallback";
    "lmstudio download args exit code";
    "lmstudio ensure oss default background";
    "production agrees chatgpt local wire";
  ]

let registry_count = List.length registry

let trim_end_slashes = Codex_retry.trim_end_slashes

let trim_start_slashes s =
  let i = ref 0 in
  while !i < String.length s && s.[!i] = '/' do
    incr i
  done;
  String.sub s !i (String.length s - !i)

(* ---------- chatgpt_client.rs ---------- *)

let oai_product_sku_header = "OAI-Product-Sku"
let codex_product_sku = "codex"

(* get and post gate wording differ: get backticks the command *)
let chatgpt_gate ~meth ~uses_codex_backend ~account_id =
  if not uses_codex_backend then
    Error "ChatGPT backend requests require Codex backend auth"
  else if account_id = None then
    Error
      (if meth = "GET" then
         "ChatGPT account ID not available, please re-run `codex login`"
       else "ChatGPT account ID not available, please re-run codex login")
  else Ok ()

let chatgpt_url base_url path =
  trim_end_slashes base_url ^ "/" ^ trim_start_slashes path

(* default_headers, then auth headers, then sku, then content
   type; later inserts replace earlier same-name values in the
   HeaderMap but keep first-insert position *)
let chatgpt_headers ~default_headers ~auth_headers ~product_sku =
  let all =
    default_headers @ auth_headers
    @ [
        (oai_product_sku_header, product_sku);
        ("Content-Type", "application/json");
      ]
  in
  let rec go seen acc = function
    | [] -> List.rev acc
    | (name, value) :: rest ->
        let lower = String.lowercase_ascii name in
        if List.mem lower seen then
          go seen
            (List.map
               (fun (n, v) ->
                 if String.lowercase_ascii n = lower then (n, value)
                 else (n, v))
               acc)
            rest
        else go (lower :: seen) ((name, value) :: acc) rest
  in
  go [] [] all

(* get applies the timeout only when supplied; post always *)
let chatgpt_get_timeout timeout = timeout
let chatgpt_post_timeout timeout = Some timeout

let chatgpt_response_verdict ~status ~body =
  if status >= 200 && status < 300 then
    match J.of_string body with
    | Ok j -> Ok j
    | Error _ -> Error "Failed to parse JSON response"
  else
    Error
      (Printf.sprintf "Request failed with status %s: %s"
         (B.http_status_display status) body)

let chatgpt_send_error = "Failed to send request"

(* cached client reuse: same factory and same residency bytes *)
let chatgpt_client_reuse ~cached_factory ~cached_residency ~factory ~residency =
  cached_factory = factory && cached_residency = residency

(* prepare_client_auth: runtime destination validated before
   auth resolution; factory binding after *)
let prepare_client_auth_order ~has_runtime =
  if has_runtime then
    [ "validate_runtime_destination"; "auth_provider_for_request";
      "bind_http_client_factory"; "chatgpt_client" ]
  else
    [ "auth_provider_for_request"; "bind_http_client_factory";
      "chatgpt_client" ]

(* ---------- connectors.rs + merge.rs ---------- *)

let directory_connectors_timeout_secs = 60
let connector_metadata_timeout_secs = 60
let default_apps_product_sku = "codex"

(* list_cached_all_connectors: apps disabled is Some([]) even
   without auth; enabled without auth or cache is None *)
let list_cached_verdict ~apps_enabled ~has_auth ~has_cache =
  if not apps_enabled then `Empty
  else if not has_auth then `None
  else if not has_cache then `None
  else `Merged

let list_all_gate ~apps_enabled ~has_auth =
  if not apps_enabled then Ok `Empty
  else if not has_auth then Error "ChatGPT auth not available"
  else Ok `Fetch

let connector_metadata_gate ~uses_codex_backend ~account_id =
  if not uses_codex_backend then
    Error "ChatGPT backend requests require Codex backend auth"
  else if account_id = None then
    Error "ChatGPT account ID not available, please re-run codex login"
  else Ok ()

type connector_metadata = {
  metadata_id : string;
  metadata_name : string;
  metadata_description : string option;
  icon_url : string option;
  icon_url_dark : string option;
  distribution_channel : string option;
  tool_summaries : (string * string option * string * bool * string option * bool) list option;
}

let get_apps_request_body ~app_ids ~include_tools =
  J.obj
    [
      ("app_ids", J.arr (List.map J.str app_ids));
      ("include_tools", J.bool include_tools);
    ]

let batch_app_of_json j =
  match j with
  | J.Obj fields ->
      let lookup names =
        List.fold_left
          (fun acc (k, v) -> if List.mem k names then Some v else acc)
          None fields
      in
      let duplicates names =
        List.length (List.filter (fun (k, _) -> List.mem k names) fields) > 1
      in
      if duplicates [ "icon_dark_url"; "icon_url_dark" ] then
        Error "duplicate field `icon_dark_url`"
      else
        let req_string name =
          match lookup [ name ] with
          | Some (J.Str s) -> Ok s
          | _ -> Error ("missing or invalid `" ^ name ^ "`")
        in
        let opt_string names =
          match lookup names with
          | Some (J.Str s) -> Ok (Some s)
          | Some J.Null -> Ok None
          | None -> Ok None
          | Some _ -> Error "expected string or null"
        in
        let req_opt_string name =
          match lookup [ name ] with
          | Some (J.Str s) -> Ok (Some s)
          | Some J.Null -> Ok None
          | _ -> Error ("missing field `" ^ name ^ "`")
        in
        (match
           ( req_string "id", req_string "name",
             req_opt_string "description", req_opt_string "icon_url",
             opt_string [ "icon_dark_url"; "icon_url_dark" ],
             opt_string [ "distribution_channel" ] )
         with
        | Ok metadata_id, Ok metadata_name, Ok metadata_description,
          Ok icon_url, Ok icon_url_dark, Ok distribution_channel ->
            let tool_summaries =
              match lookup [ "tools" ] with
              | None | Some J.Null -> Ok None
              | Some (J.Arr tools) ->
                  let decode_tool = function
                    | J.Obj tf ->
                        let tlookup name =
                          List.fold_left
                            (fun acc (k, v) ->
                              if k = name then Some v else acc)
                            None tf
                        in
                        (match (tlookup "name", tlookup "description") with
                        | Some (J.Str name), Some (J.Str description) ->
                            let title =
                              match tlookup "title" with
                              | Some (J.Str s) -> Some s
                              | _ -> None
                            in
                            let is_enabled =
                              match tlookup "is_enabled" with
                              | Some (J.Bool b) -> b
                              | _ -> true
                            in
                            let disabled_reason =
                              match tlookup "disabled_reason" with
                              | Some (J.Str s) -> Some s
                              | _ -> None
                            in
                            let is_read_only =
                              match tlookup "is_read_only" with
                              | Some (J.Bool b) -> b
                              | _ -> false
                            in
                            Ok
                              ( name, title, description, is_enabled,
                                disabled_reason, is_read_only )
                        | _ -> Error "missing tool name/description")
                    | _ -> Error "expected tool object"
                  in
                  let rec go acc = function
                    | [] -> Ok (Some (List.rev acc))
                    | t :: rest -> (
                        match decode_tool t with
                        | Ok v -> go (v :: acc) rest
                        | Error e -> Error e)
                  in
                  go [] tools
              | Some _ -> Error "expected tools array or null"
            in
            (match tool_summaries with
            | Ok tool_summaries ->
                Ok
                  {
                    metadata_id; metadata_name; metadata_description;
                    icon_url; icon_url_dark; distribution_channel;
                    tool_summaries;
                  }
            | Error e -> Error e)
        | Error e, _, _, _, _, _ -> Error e
        | _, Error e, _, _, _, _ -> Error e
        | _, _, Error e, _, _, _ -> Error e
        | _, _, _, Error e, _, _ -> Error e
        | _, _, _, _, Error e, _ -> Error e
        | _, _, _, _, _, Error e -> Error e)
  | _ -> Error "expected object"

(* read_connector_metadata assembly: fresh cache first, missing
   ids in request order (duplicates kept), fetched filtered to
   still-requested ids (first occurrence wins), commit, then
   final walk in request order stripping tools when asked *)
let read_connector_metadata_assembly ~app_ids ~fresh ~fetched ~include_tools =
  let fresh_by_id = ref fresh in
  let missing_ids =
    List.filter
      (fun id -> not (List.mem_assoc id !fresh_by_id))
      app_ids
  in
  let requested = ref missing_ids in
  let kept_fetched =
    List.filter
      (fun m ->
        if List.mem m.metadata_id !requested then begin
          requested :=
            (let rec remove_first = function
               | [] -> []
               | x :: rest ->
                   if x = m.metadata_id then rest else x :: remove_first rest
             in
             remove_first !requested);
          true
        end
        else false)
      fetched
  in
  let committed = kept_fetched in
  List.iter
    (fun m -> fresh_by_id := (m.metadata_id, m) :: !fresh_by_id)
    kept_fetched;
  let by_id = ref !fresh_by_id in
  let apps = ref [] and missing = ref [] in
  List.iter
    (fun id ->
      match List.assoc_opt id !by_id with
      | Some m ->
          by_id := List.remove_assoc id !by_id;
          let m =
            if include_tools then m else { m with tool_summaries = None }
          in
          apps := m :: !apps
      | None -> missing := id :: !missing)
    app_ids;
  (missing_ids, committed, List.rev !apps, List.rev !missing)

type app_info = {
  app_id : string;
  app_name : string;
  app_description : string option;
  logo_url : string option;
  logo_url_dark : string option;
  app_distribution_channel : string option;
  install_url : string option;
  is_accessible : bool;
  is_enabled : bool;
  plugin_display_names : string list;
}

let connector_name_slug name =
  let normalized =
    String.map
      (fun c ->
        if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
        then Char.lowercase_ascii c
        else '-')
      name
  in
  let rec trim_left i =
    if i < String.length normalized && normalized.[i] = '-' then
      trim_left (i + 1)
    else i
  in
  let rec trim_right j =
    if j > 0 && normalized.[j - 1] = '-' then trim_right (j - 1) else j
  in
  let lo = trim_left 0 and hi = trim_right (String.length normalized) in
  if hi <= lo then "app" else String.sub normalized lo (hi - lo)

let connector_install_url_with_origin ~chatgpt_base_url name connector_id =
  let origin = trim_end_slashes chatgpt_base_url in
  let origin =
    let suffix = "/backend-api" in
    let n = String.length origin and m = String.length suffix in
    if n >= m && String.sub origin (n - m) m = suffix then
      String.sub origin 0 (n - m)
    else origin
  in
  Printf.sprintf "%s/apps/%s/%s" origin (connector_name_slug name)
    connector_id

let connector_install_url name connector_id =
  let base =
    match Sys.getenv_opt "CODEX_APP_SERVER_CHATGPT_BASE_URL" with
    | Some v -> v
    | None -> "https://chatgpt.com"
  in
  connector_install_url_with_origin ~chatgpt_base_url:base name connector_id

let sort_connectors connectors =
  List.sort
    (fun a b ->
      let by_accessible = compare b.is_accessible a.is_accessible in
      if by_accessible <> 0 then by_accessible
      else
        let by_name = String.compare a.app_name b.app_name in
        if by_name <> 0 then by_name
        else String.compare a.app_id b.app_id)
    connectors

(* merge.rs merge_connectors *)
let merge_connectors connectors accessible =
  let merged = ref [] in
  List.iter
    (fun c ->
      let c = { c with is_accessible = false } in
      merged := (c.app_id, c) :: List.remove_assoc c.app_id !merged)
    connectors;
  List.iter
    (fun c ->
      let c = { c with is_accessible = true } in
      match List.assoc_opt c.app_id !merged with
      | Some existing ->
          let fill old_v new_v =
            match (old_v, new_v) with
            | None, Some _ -> new_v
            | _ -> old_v
          in
          let updated =
            {
              existing with
              is_accessible = true;
              app_name =
                (if existing.app_name = existing.app_id
                    && c.app_name <> c.app_id
                 then c.app_name
                 else existing.app_name);
              app_description = fill existing.app_description c.app_description;
              logo_url = fill existing.logo_url c.logo_url;
              logo_url_dark = fill existing.logo_url_dark c.logo_url_dark;
              app_distribution_channel =
                fill existing.app_distribution_channel
                  c.app_distribution_channel;
              plugin_display_names =
                existing.plugin_display_names @ c.plugin_display_names;
            }
          in
          merged := (c.app_id, updated) :: List.remove_assoc c.app_id !merged
      | None -> merged := (c.app_id, c) :: !merged)
    accessible;
  !merged
  |> List.map (fun (_, c) ->
         {
           c with
           install_url =
             (match c.install_url with
             | Some _ -> c.install_url
             | None -> Some (connector_install_url c.app_name c.app_id));
           plugin_display_names =
             List.sort_uniq String.compare c.plugin_display_names;
         })
  |> sort_connectors

let plugin_connector_to_app_info connector_id =
  {
    app_id = connector_id;
    app_name = connector_id;
    app_description = None;
    logo_url = None;
    logo_url_dark = None;
    app_distribution_channel = None;
    install_url = Some (connector_install_url connector_id connector_id);
    is_accessible = false;
    is_enabled = true;
    plugin_display_names = [];
  }

let merge_plugin_connectors connectors plugin_app_ids =
  let merged = ref connectors in
  let ids = ref (List.map (fun c -> c.app_id) connectors) in
  List.iter
    (fun id ->
      if not (List.mem id !ids) then begin
        ids := id :: !ids;
        merged := !merged @ [ plugin_connector_to_app_info id ]
      end)
    plugin_app_ids;
  sort_connectors !merged

let merge_connectors_with_accessible connectors accessible ~all_loaded =
  let accessible =
    if all_loaded then
      List.filter
        (fun c -> List.exists (fun d -> d.app_id = c.app_id) connectors)
        accessible
    else accessible
  in
  merge_connectors connectors accessible

let connectors_for_plugin_apps connectors plugin_apps =
  let merged = merge_plugin_connectors connectors plugin_apps in
  let by_id = ref (List.map (fun c -> (c.app_id, c)) merged) in
  List.filter_map
    (fun id ->
      match List.assoc_opt id !by_id with
      | Some c ->
          by_id := List.remove_assoc id !by_id;
          Some c
      | None -> None)
    plugin_apps

(* ---------- ollama ---------- *)

let ollama_connection_error =
  "No running Ollama server detected. Start it with: `ollama serve` \
   (after installing). Install instructions: \
   https://github.com/ollama/ollama?tab=readme-ov-file#ollama"

let ollama_connection_timeout_secs = 5
let ollama_default_oss_model = "gpt-oss:20b"

let ollama_is_openai_compatible = B.ollama_is_openai_compatible_base_url
let ollama_host_root = B.ollama_base_url_to_host_root

let ollama_probe_url base_url =
  let host_root = ollama_host_root base_url in
  if ollama_is_openai_compatible base_url then
    trim_end_slashes host_root ^ "/v1/models"
  else trim_end_slashes host_root ^ "/api/tags"

(* probe: route errors surface as-is, other transport errors and
   non-success statuses become the connection error *)
let ollama_probe_verdict = function
  | `Route_error msg -> Error msg
  | `Transport_error _ -> Error ollama_connection_error
  | `Status status ->
      if status >= 200 && status < 300 then Ok ()
      else Error ollama_connection_error

let ollama_fetch_models_verdict ~status ~body =
  if status < 200 || status >= 300 then Ok []
  else
    match J.of_string body with
    | Error e -> Error e
    | Ok j -> (
        match J.get_list "models" j with
        | Some items ->
            Ok (List.filter_map (fun item -> J.get_string "name" item) items)
        | None -> Ok [])

(* semver::Version::parse: core triple, optional prerelease and
   build; leading zeroes in core/prerelease numeric ids fail *)
let parse_semver s =
  let core, rest =
    let rec find i =
      if i >= String.length s then (s, "")
      else if s.[i] = '-' || s.[i] = '+' then
        (String.sub s 0 i, String.sub s i (String.length s - i))
      else find (i + 1)
    in
    find 0
  in
  let numeric_id part =
    part <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') part
    && (String.length part = 1 || part.[0] <> '0')
  in
  match String.split_on_char '.' core with
  | [ major; minor; patch ]
    when numeric_id major && numeric_id minor && numeric_id patch ->
      let prerelease_ok =
        if rest = "" || rest.[0] = '+' then true
        else
          let pre =
            let body = String.sub rest 1 (String.length rest - 1) in
            match String.index_opt body '+' with
            | Some i -> String.sub body 0 i
            | None -> body
          in
          pre <> ""
          && List.for_all
               (fun part ->
                 part <> ""
                 && String.for_all
                      (fun c ->
                        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                        || (c >= '0' && c <= '9') || c = '-')
                      part
                 && (not
                       (String.for_all
                          (fun c -> c >= '0' && c <= '9')
                          part)
                     || numeric_id part))
               (String.split_on_char '.' pre)
      in
      if prerelease_ok then
        Some
          ( int_of_string major, int_of_string minor, int_of_string patch,
            rest )
      else None
  | _ -> None

let ollama_fetch_version_verdict ~status ~body =
  if status < 200 || status >= 300 then Ok None
  else
    match J.of_string body with
    | Error e -> Error e
    | Ok j -> (
        match J.get_string "version" j with
        | None -> Ok None
        | Some raw ->
            let trimmed = String.trim raw in
            let normalized =
              let i = ref 0 in
              while !i < String.length trimmed && trimmed.[!i] = 'v' do
                incr i
              done;
              String.sub trimmed !i (String.length trimmed - !i)
            in
            Ok (parse_semver normalized))

let ollama_supports_responses (major, minor, patch, _) =
  (major, minor, patch) = (0, 0, 0)
  || (major, minor, patch) >= (0, 13, 4)

let ollama_ensure_responses_verdict version =
  match version with
  | None -> Ok ()
  | Some ((major, minor, patch, _) as v) ->
      if ollama_supports_responses v then Ok ()
      else
        Error
          (Printf.sprintf
             "Ollama %d.%d.%d is too old. Codex requires Ollama 0.13.4 or \
              newer."
             major minor patch)

let ollama_pull_request_body model =
  J.obj [ ("model", J.str model); ("stream", J.bool true) ]

let ollama_pull_start_verdict ~status =
  if status >= 200 && status < 300 then Ok ()
  else
    Error
      (Printf.sprintf "failed to start pull: HTTP %s"
         (B.http_status_display status))

(* pull_model_stream over supplied chunks: invalid UTF-8 lines,
   blank lines and invalid JSON are skipped; parser events come
   first, then an error field terminates, and success yields a
   second Success after the parser's own *)
let valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then
        i + 1 < n && Char.code s.[i + 1] land 0xC0 = 0x80 && go (i + 2)
      else if c >= 0xE0 && c <= 0xEF then
        i + 2 < n
        && Char.code s.[i + 1] land 0xC0 = 0x80
        && Char.code s.[i + 2] land 0xC0 = 0x80
        && go (i + 3)
      else if c >= 0xF0 && c <= 0xF4 then
        i + 3 < n
        && Char.code s.[i + 1] land 0xC0 = 0x80
        && Char.code s.[i + 2] land 0xC0 = 0x80
        && Char.code s.[i + 3] land 0xC0 = 0x80
        && go (i + 4)
      else false
  in
  go 0

let ollama_pull_stream_events chunks =
  let buf = B.line_buffer_create () in
  let events = ref [] in
  let terminated = ref false in
  List.iter
    (fun chunk ->
      if not !terminated then
        match chunk with
        | `Chunk_error -> terminated := true
        | `Bytes bytes ->
            B.line_buffer_extend buf bytes;
            let rec drain () =
              if !terminated then ()
              else
                match B.line_buffer_take_line buf with
                | None -> ()
                | Some line ->
                    if valid_utf8 line then begin
                      let text = String.trim line in
                      if text <> "" then
                        match J.of_string text with
                        | Ok value ->
                            events :=
                              !events
                              @ B.ollama_pull_events_from_value value;
                            (match J.get_string "error" value with
                            | Some err ->
                                events := !events @ [ B.Pull_error err ];
                                terminated := true
                            | None ->
                                if J.get_string "status" value = Some "success"
                                then begin
                                  events := !events @ [ B.Pull_success ];
                                  terminated := true
                                end)
                        | Error _ -> ()
                    end;
                    drain ()
            in
            drain ())
    chunks;
  !events

(* pull_with_reporter: initial status, success returns, error
   wraps, stream end without success is its own wording *)
let ollama_pull_with_reporter_verdict ~model events =
  let initial = B.Pull_status (Printf.sprintf "Pulling model %s..." model) in
  let rec go = function
    | [] -> Error "Pull stream ended unexpectedly without success."
    | B.Pull_success :: _ -> Ok ()
    | B.Pull_error err :: _ -> Error ("Pull failed: " ^ err)
    | _ :: rest -> go rest
  in
  (initial, go events)

(* CliProgressReporter as a pure fold over supplied instants *)
type cli_reporter = {
  printed_header : bool;
  last_line_len : int;
  last_completed_sum : int64;
  last_instant : float;
  totals_by_digest : (string * (int64 * int64)) list;
}

let cli_reporter_new now =
  {
    printed_header = false;
    last_line_len = 0;
    last_completed_sum = 0L;
    last_instant = now;
    totals_by_digest = [];
  }

let cli_reporter_on_event reporter ~now event =
  match event with
  | B.Pull_status status ->
      if String.lowercase_ascii status = "pulling manifest" then
        (reporter, "")
      else
        let pad = max 0 (reporter.last_line_len - String.length status) in
        ( { reporter with last_line_len = String.length status },
          "\r" ^ status ^ String.make pad ' ' )
  | B.Pull_error _ -> (reporter, "")
  | B.Pull_success -> (reporter, "\n")
  | B.Pull_chunk_progress { digest; total; completed } ->
      let totals =
        let existing =
          match List.assoc_opt digest reporter.totals_by_digest with
          | Some pair -> pair
          | None -> (0L, 0L)
        in
        let updated =
          ( (match total with Some t -> t | None -> fst existing),
            match completed with Some c -> c | None -> snd existing )
        in
        (digest, updated)
        :: List.remove_assoc digest reporter.totals_by_digest
      in
      let sum_total, sum_completed =
        List.fold_left
          (fun (t, c) (_, (dt, dc)) -> (Int64.add t dt, Int64.add c dc))
          (0L, 0L) totals
      in
      if sum_total <= 0L then ({ reporter with totals_by_digest = totals }, "")
      else
        let header, printed_header =
          if reporter.printed_header then ("", true)
          else
            ( Printf.sprintf "\r\027[2KDownloading model: total %.2f GB\n"
                (Int64.to_float sum_total /. (1024. *. 1024. *. 1024.)),
              true )
        in
        let dt = max 0.001 (now -. reporter.last_instant) in
        let dbytes =
          Int64.to_float
            (if sum_completed > reporter.last_completed_sum then
               Int64.sub sum_completed reporter.last_completed_sum
             else 0L)
        in
        let speed = dbytes /. (1024. *. 1024.) /. dt in
        let text =
          Printf.sprintf "%.2f/%.2f GB (%.1f%%) %.1f MB/s"
            (Int64.to_float sum_completed /. (1024. *. 1024. *. 1024.))
            (Int64.to_float sum_total /. (1024. *. 1024. *. 1024.))
            (Int64.to_float sum_completed *. 100. /. Int64.to_float sum_total)
            speed
        in
        let pad = max 0 (reporter.last_line_len - String.length text) in
        ( {
            printed_header;
            last_line_len = String.length text;
            last_completed_sum = sum_completed;
            last_instant = now;
            totals_by_digest = totals;
          },
          header ^ "\r" ^ text ^ String.make pad ' ' )

(* ensure_oss_ready: fetch failure warns and proceeds *)
let ollama_ensure_oss_plan ~model ~fetch_result =
  let model = match model with Some m -> m | None -> ollama_default_oss_model in
  match fetch_result with
  | Ok models -> if List.mem model models then `Ready else `Pull model
  | Error _ -> `Ready_with_warning

(* ---------- lmstudio ---------- *)

let lmstudio_connection_error =
  "LM Studio is not responding. Install from \
   https://lmstudio.ai/download and run 'lms server start'."

let lmstudio_connection_timeout_secs = 5
let lmstudio_default_oss_model = "openai/gpt-oss-20b"

let lmstudio_models_url base_url =
  trim_end_slashes base_url ^ B.lmstudio_models_path

let lmstudio_responses_url base_url =
  trim_end_slashes base_url ^ B.lmstudio_responses_path

let lmstudio_check_verdict = function
  | `Transport_error -> Error lmstudio_connection_error
  | `Status status ->
      if status >= 200 && status < 300 then Ok ()
      else
        Error
          (Printf.sprintf "Server returned error: %s %s"
             (B.http_status_display status) lmstudio_connection_error)

let lmstudio_load_body model =
  J.obj
    [
      ("model", J.str model);
      ("input", J.str "");
      ("max_output_tokens", J.int 1);
    ]

let lmstudio_load_verdict = function
  | `Transport_error msg -> Error ("Request failed: " ^ msg)
  | `Status status ->
      if status >= 200 && status < 300 then Ok ()
      else
        Error
          ("Failed to load model: " ^ B.http_status_display status)

let lmstudio_fetch_verdict ~status ~body =
  if status < 200 || status >= 300 then
    Error ("Failed to fetch models: " ^ B.http_status_display status)
  else
    match J.of_string body with
    | Error e -> Error ("JSON parse error: " ^ e)
    | Ok j -> (
        match J.get_list "data" j with
        | Some items ->
            Ok (List.filter_map (fun item -> J.get_string "id" item) items)
        | None -> Error "No 'data' array in response")

let lmstudio_find_lms_decision ~in_path ~home ~windows ~fallback_exists =
  if in_path then Ok "lms"
  else
    let fallback =
      home ^ "/.lmstudio/bin/lms" ^ if windows then ".exe" else ""
    in
    if fallback_exists then Ok fallback
    else
      Error
        "LM Studio not found. Please install LM Studio from \
         https://lmstudio.ai/"

let lmstudio_download_plan ~lms ~model =
  (lms, [ "get"; "--yes"; model ], `Inherit_stdout, `Null_stderr)

let lmstudio_download_verdict ~lms ~model = function
  | `Spawn_error msg ->
      Error (Printf.sprintf "Failed to execute '%s get --yes %s': %s" lms model msg)
  | `Exited 0 -> Ok ()
  | `Exited code ->
      Error (Printf.sprintf "Model download failed with exit code: %d" code)
  | `Signaled ->
      Error "Model download failed with exit code: -1"

(* ensure_oss_ready: connect first, fetch failure warns,
   missing model downloads, load runs in the background *)
let lmstudio_ensure_oss_plan ~model ~fetch_result =
  let model =
    match model with Some m -> m | None -> lmstudio_default_oss_model
  in
  match fetch_result with
  | Ok models ->
      if List.mem model models then `Load_background model
      else `Download_then_load_background model
  | Error _ -> `Load_background_with_warning model

let production_agrees () =
  B.ollama_base_url_to_host_root "http://localhost:11434/v1/v1"
  = "http://localhost:11434"
  && B.ollama_is_openai_compatible_base_url "http://localhost:11434/v1/"
  && B.lmstudio_models_path = "/models"
  && B.lmstudio_responses_path = "/responses"
  && lmstudio_models_url "http://localhost:1234/v1/"
     = "http://localhost:1234/v1/models"
  && ollama_probe_url "http://localhost:11434/v1"
     = "http://localhost:11434/v1/models"
  && (let buf = B.line_buffer_create () in
      B.line_buffer_feed buf "a\nb" = [ "a\n" ]
      && B.line_buffer_feed buf "c\n" = [ "bc\n" ])
  && B.ollama_pull_events_from_value
       (J.obj [ ("status", J.str "success"); ("total", J.int 10) ])
     = [
         B.Pull_status "success";
         B.Pull_success;
         B.Pull_chunk_progress
           { digest = ""; total = Some 10L; completed = None };
       ]
