(* Unit-test transcription round 5 (appserver line):
   thread/resume + thread/fork runtimeWorkspaceRoots and
   sandbox/permissions conflict, semantic 1:1 from upstream
   app-server-protocol/src/protocol/v2/thread.rs
   (ThreadResumeParams / ThreadForkParams /
   ThreadResumeInitialTurnsPageParams), thread_data.rs
   (TurnItemsView), app-server/src/request_processors/
   thread_processor.rs (native_runtime_workspace_roots,
   collect_resume_override_mismatches, resume/fork head
   guards) and request_processors.rs
   (resolve_runtime_workspace_roots,
   resolve_turn_environment_requests).

   Lion four-class: pure semantic = serde decode of
   ThreadResumeParams + the native-roots value arm
   (host-absolute check, absolutize normalization, dedupe)
   + environment cwd/root absolute-syntax arm; mock IO =
   in-process session probes in codex_selftest.ml (cold /
   running / history resume, fork, settings/update must
   reject fail-closed with no thread created, loaded or
   mutated); blocked = live model/MCP execution behind a
   valid resume/fork and the 14 native census arms
   (13 windows / 1 macOS, cfg re-audited this round, none
   fake-converted); implementation detail = serde error
   positions and the running-thread mismatch warning text
   (overrides on a loaded thread only warn upstream; the
   native-roots error inside collect_resume_override_
   mismatches is the fail-closed part transcribed here).

   Guard order transcribed: resume sandbox+permissions
   conflict precedes the running probe and history load;
   the native-roots check runs after history/source load
   on the cold and history arms (no-rollout wording wins
   over a relative root) and inside the running-thread
   mismatch collection (after stale-path/isolated checks);
   fork prediction guards, then attach conflict, then
   sandbox+permissions conflict precede source load, and
   its native-roots check runs after source load.
   thread/settings/update has no runtimeWorkspaceRoots
   field upstream; its environments arm resolves through
   resolve_turn_environment_requests, so relative
   environment cwd/roots reject there instead of being
   stored.  turn/start runtimeWorkspaceRoots is
   Vec<AbsolutePathBuf> (decode resolves relative paths
   against the guard base / expands ~) -- a different
   arm, registered for the turn line, not gated here.
   ococ overlap: none (no app-server thread surface);
   registered only. *)

module J = Codex_json
module W =
  Codex_appserver_thread_lifecycle_list_settings_production_wiring_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_data.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
    ("app-server/src/request_processors.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("utils/absolute-path/src/lib.rs", 0);
    ("utils/path-uri/src/api_path_string.rs", 0);
  ]

let ( let* ) = Result.bind
let ignore_result result = Result.map (fun _ -> ()) result

(* native_runtime_workspace_roots: every root must be
   host-absolute (Path::is_absolute on this host, so "~/x",
   "relative", "" and Windows spellings reject on POSIX
   with the verbatim wording), then
   AbsolutePathBuf::try_from absolutizes lexically
   (//, ./ and ../ collapse) and
   resolve_runtime_workspace_roots dedupes keeping first
   occurrence order. *)
let normalize_absolute root =
  let rec go acc = function
    | [] -> List.rev acc
    | ("" | ".") :: rest -> go acc rest
    | ".." :: rest ->
        go (match acc with _ :: tail -> tail | [] -> []) rest
    | part :: rest -> go (part :: acc) rest
  in
  "/" ^ String.concat "/" (go [] (String.split_on_char '/' root))

let native_roots roots =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | root :: rest ->
        if not (String.length root > 0 && root.[0] = '/') then
          Error
            (Printf.sprintf
               "invalid runtimeWorkspaceRoots: path is not \
                absolute: %s"
               root)
        else
          let normalized = normalize_absolute root in
          if List.mem normalized acc then go acc rest
          else go (normalized :: acc) rest
  in
  go [] roots

(* Explicit runtimeWorkspaceRoots over raw params:
   absent/null preserves (None), an array resolves through
   native_roots; a malformed shape is the typed decoder's
   arm and reads as absent here. *)
let native_roots_of_params params =
  match J.find "runtimeWorkspaceRoots" params with
  | Some (J.Array items) ->
      let roots =
        List.filter_map
          (function J.String root -> Some root | _ -> None)
          items
      in
      if List.length roots <> List.length items then Ok None
      else (
        match native_roots roots with
        | Ok resolved -> Ok (Some resolved)
        | Error _ as error -> error)
  | _ -> Ok None

let roots_gate_error params =
  match native_roots_of_params params with
  | Ok _ -> None
  | Error message -> Some message

(* sandbox+permissions conflict (resume/fork head guard,
   verbatim): both present and non-null. *)
let sandbox_permissions_conflict params =
  let present name =
    match J.find name params with
    | Some J.Null | None -> false
    | Some _ -> true
  in
  present "sandbox" && present "permissions"

let conflict_error = "`permissions` cannot be combined with `sandbox`"

(* ThreadResumeInitialTurnsPageParams: limit Option<u32>,
   sortDirection asc/desc (snake_case), itemsView
   notLoaded/summary/full (camelCase). *)
let initial_turns_page_error = function
  | J.Object _ as page ->
      let* _ = W.optional_u32 page "limit" in
      let* _ = W.optional_enum page "sortDirection" [ "asc"; "desc" ] in
      ignore_result
        (W.optional_enum page "itemsView"
           [ "notLoaded"; "summary"; "full" ])
  | _ ->
      Error
        (W.type_error "initialTurnsPage"
           "struct ThreadResumeInitialTurnsPageParams")

(* ThreadResumeParams decode over the params object, field
   order mirrors the struct declaration.  history entries
   are ResponseItems (entry shape stays behind the array
   decision); path is deserialize_empty_path_as_none, so
   "" decodes as absent and only a non-string rejects;
   excludeTurns is a serde-default bool. *)
let thread_resume_of_params params =
  let* _ = W.optional_bool params "useSearchMcp" in
  let* _ = W.required_string params "threadId" in
  let* () =
    match J.find "history" params with
    | None | Some J.Null | Some (J.Array _) -> Ok ()
    | Some _ -> Error (W.type_error "history" "a sequence")
  in
  let* _ = W.optional_string params "path" in
  let* _ = W.optional_string params "model" in
  let* _ = W.optional_string params "modelProvider" in
  let* _ = W.double_option_string params "serviceTier" in
  let* _ = W.optional_string params "cwd" in
  let* _ = W.optional_string_array params "runtimeWorkspaceRoots" in
  let* () = W.optional_approval_policy params "approvalPolicy" in
  let* _ =
    W.optional_enum params "approvalsReviewer"
      W.approvals_reviewer_variants
  in
  let* _ = W.optional_enum params "sandbox" W.sandbox_mode_variants in
  let* _ = W.optional_string params "permissions" in
  let* () =
    match J.find "config" params with
    | None | Some J.Null | Some (J.Object _) -> Ok ()
    | Some _ -> Error (W.type_error "config" "a map")
  in
  let* _ = W.optional_string params "baseInstructions" in
  let* _ = W.optional_string params "developerInstructions" in
  let* _ =
    W.optional_enum params "personality"
      [ "none"; "friendly"; "pragmatic" ]
  in
  let* _ = W.defaulted_bool params "excludeTurns" in
  match J.find "initialTurnsPage" params with
  | None | Some J.Null -> Ok ()
  | Some page -> initial_turns_page_error page

let thread_resume_of_raw = function
  | None -> Error "missing field `threadId`"
  | Some (J.Object _ as params) -> thread_resume_of_params params
  | Some _ -> Error (W.type_error "params" "an object")

(* resolve_turn_environment_requests value arm for
   thread/settings/update: per-environment cwd/root
   absolute POSIX-or-Windows syntax in request order,
   then cwd size (8 KiB), duplicate ids and registered-id
   checks (validate_environment_ids_and_cwds).  [known]
   is the caller's environment registry predicate; the
   local environment is always registered. *)
let absolute_path_syntax path =
  let len = String.length path in
  (len > 0 && path.[0] = '/')
  || (len >= 3
      && ((path.[0] >= 'A' && path.[0] <= 'Z')
         || (path.[0] >= 'a' && path.[0] <= 'z'))
      && path.[1] = ':'
      && (path.[2] = '\\' || path.[2] = '/'))
  || (len >= 2 && path.[0] = '\\' && path.[1] = '\\')

let environments_gate_error ~known params =
  match J.find "environments" params with
  | Some (J.Array environments) ->
      let parsed =
        List.filter_map
          (fun env ->
            match J.string_field "environmentId" env with
            | Some environment_id ->
                Some
                  ( environment_id,
                    Option.value (J.string_field "cwd" env)
                      ~default:"",
                    match J.find "runtimeWorkspaceRoots" env with
                    | Some (J.Array roots) ->
                        List.filter_map
                          (function
                            | J.String root -> Some root | _ -> None)
                          roots
                    | _ -> [] )
            | None -> None)
          environments
      in
      let syntax_error =
        List.find_map
          (fun (environment_id, cwd, roots) ->
            if not (absolute_path_syntax cwd) then
              Some
                (Printf.sprintf
                   "invalid cwd for environment `%s`: path `%s` \
                    does not use absolute POSIX or Windows path \
                    syntax"
                   environment_id cwd)
            else
              List.find_map
                (fun root ->
                  if absolute_path_syntax root then None
                  else
                    Some
                      (Printf.sprintf
                         "invalid runtime workspace root for \
                          environment `%s`: path `%s` does not \
                          use absolute POSIX or Windows path \
                          syntax"
                         environment_id root))
                roots)
          parsed
      in
      (match syntax_error with
      | Some _ as error -> error
      | None ->
          let rec validate seen = function
            | [] -> None
            | (environment_id, cwd, _) :: rest ->
                if String.length cwd > 8 * 1024 then
                  Some
                    "turn environment working directory exceeds \
                     the maximum size"
                else if List.mem environment_id seen then
                  Some
                    (Printf.sprintf
                       "duplicate turn environment id `%s`"
                       environment_id)
                else if not (known environment_id) then
                  Some
                    (Printf.sprintf
                       "unknown turn environment id `%s`"
                       environment_id)
                else validate (environment_id :: seen) rest
          in
          validate [] parsed)
  | _ -> None
