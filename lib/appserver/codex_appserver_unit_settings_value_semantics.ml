(* Unit-test transcription round 6 (appserver line):
   thread/settings/update + turn/settings/update +
   turn/start settings value arms, semantic 1:1 from
   upstream app-server/src/request_processors.rs
   (resolve_request_cwd, resolve_turn_environment_requests),
   request_processors/turn_processor.rs
   (thread_settings_update_inner, turn_settings_update,
   build_environment_override, build_thread_settings_
   overrides), app-server-protocol v2/permissions.rs
   (SandboxPolicy::try_to_core), v2/thread.rs
   (ThreadSettingsUpdateParams / ThreadSettings),
   v2/turn.rs (TurnSettingsUpdateParams /
   TurnEnvironmentParams), v2/environment.rs
   (ThreadEnvironment) and utils/absolute-path
   (AbsolutePathBuf::relative_to_current_dir /
   resolve_path_against_base / from_absolute_path_checked).

   Lion four-class: pure semantic = cwd absolutize,
   sandbox writableRoots host-absolute gate, environment
   resolution normalization (roots default to cwd, dedupe);
   mock IO = in-process session probes in codex_selftest.ml
   (malformed settings reject fail-closed with no mutation,
   no notification, no turn executing under old settings);
   blocked = live core preview_thread_settings_overrides
   constraint checks, ensure_direct_input_allowed sub-agent
   arms, managed-requirements writableRoots legacy-profile
   arm, and the 14 native census arms (13 windows /
   1 macOS, cfg re-audited this round, none fake-converted);
   implementation detail = serde error positions and
   PathUri spelling normalization for environment paths.

   Guard order transcribed: load_thread (id parse, then
   normalized not-found) precedes everything;
   thread/settings/update then resolves cwd, then
   environments (absolute syntax, 8 KiB cwd, duplicate /
   unknown id), then build overrides (permissions +
   sandboxPolicy conflict, sandboxPolicy try_to_core);
   turn/settings/update resolves environments after load
   and before the core step-switching gate / outcome, so a
   relative environment cwd rejects instead of reporting
   targetUnavailable or applying; turn/start shares the
   build-overrides sandbox gate before sticky overrides
   land or the turn executes.  ococ overlap: none (no
   app-server settings surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("app-server-protocol/src/protocol/v2/permissions.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/turn.rs", 0);
    ("app-server-protocol/src/protocol/v2/environment.rs", 0);
    ("utils/absolute-path/src/lib.rs", 0);
  ]

(* Lexical absolutize (absolutize crate): collapse empty,
   "." and ".." components without touching the fs. *)
let normalize_absolute root =
  let rec go acc = function
    | [] -> List.rev acc
    | ("" | ".") :: rest -> go acc rest
    | ".." :: rest ->
        go (match acc with _ :: tail -> tail | [] -> []) rest
    | part :: rest -> go (part :: acc) rest
  in
  "/" ^ String.concat "/" (go [] (String.split_on_char '/' root))

let expand_home ~home path =
  match home with
  | Some home when path = "~" -> home
  | Some home
    when String.length path > 2 && path.[0] = '~' && path.[1] = '/' ->
      let rest =
        let rec strip i =
          if i < String.length path && path.[i] = '/' then
            strip (i + 1)
          else i
        in
        String.sub path (strip 1) (String.length path - strip 1)
      in
      if rest = "" then home else home ^ "/" ^ rest
  | _ -> path

(* resolve_request_cwd + AbsolutePathBuf::
   relative_to_current_dir on POSIX: an absolute cwd is
   absolutized lexically; a relative cwd (including "",
   "." and "~/...") resolves against the process current
   directory after home expansion.  It never rejects on
   this host unless the current directory is unavailable,
   which the caller supplies. *)
let resolve_cwd ~current_dir ~home cwd =
  if String.length cwd > 0 && cwd.[0] = '/' then
    normalize_absolute cwd
  else
    let expanded = expand_home ~home cwd in
    if String.length expanded > 0 && expanded.[0] = '/' then
      normalize_absolute expanded
    else normalize_absolute (current_dir ^ "/" ^ expanded)

let resolve_cwd_of_params ~current_dir ~home params =
  match J.string_field "cwd" params with
  | Some cwd -> Some (resolve_cwd ~current_dir ~home cwd)
  | None -> None

(* SandboxPolicy::try_to_core, workspaceWrite arm: every
   writable root must be host-absolute (Path::is_absolute
   before home expansion, so "~/x", "relative", "" and
   Windows spellings reject on POSIX verbatim), then
   from_absolute_path_checked absolutizes lexically.
   Other variants pass through.  The error is wrapped by
   build_thread_settings_overrides as
   "invalid sandboxPolicy: {err}". *)
let sandbox_policy_core params =
  match J.find "sandboxPolicy" params with
  | Some (J.Object fields as policy) -> (
      match List.assoc_opt "type" fields with
      | Some (J.String "workspaceWrite") -> (
          match List.assoc_opt "writableRoots" fields with
          | Some (J.Array roots) ->
              let rec go acc = function
                | [] -> Ok (List.rev acc)
                | J.String root :: rest ->
                    if String.length root > 0 && root.[0] = '/' then
                      go (J.String (normalize_absolute root) :: acc)
                        rest
                    else
                      Error
                        (Printf.sprintf
                           "invalid sandboxPolicy: writable root \
                            is not absolute: %s"
                           root)
                | _ :: rest -> go acc rest
              in
              (match go [] roots with
              | Ok normalized ->
                  Ok
                    (Some
                       (J.Object
                          (List.map
                             (fun (key, value) ->
                               if key = "writableRoots" then
                                 (key, J.Array normalized)
                               else (key, value))
                             fields)))
              | Error _ as error -> error)
          | _ -> Ok (Some policy))
      | _ -> Ok (Some policy))
  | _ -> Ok None

let sandbox_policy_gate_error params =
  match sandbox_policy_core params with
  | Ok _ -> None
  | Error message -> Some message

(* resolve_turn_environment_requests normalization:
   explicit environments keep request order, roots default
   to [cwd] when omitted/null and dedupe keeping first
   occurrence.  Absent/null preserves (None); [] clears. *)
let resolved_environments params =
  match J.find "environments" params with
  | Some (J.Array environments) ->
      Some
        (J.Array
           (List.map
              (fun env ->
                let environment_id =
                  Option.value
                    (J.string_field "environmentId" env)
                    ~default:""
                in
                let cwd =
                  Option.value (J.string_field "cwd" env) ~default:""
                in
                let roots =
                  match J.find "runtimeWorkspaceRoots" env with
                  | Some (J.Array items) ->
                      let rec dedupe acc = function
                        | [] -> List.rev acc
                        | J.String root :: rest ->
                            if List.mem root acc then dedupe acc rest
                            else dedupe (root :: acc) rest
                        | _ :: rest -> dedupe acc rest
                      in
                      dedupe [] items
                  | _ -> [ cwd ]
                in
                J.Object
                  [
                    ("environmentId", J.String environment_id);
                    ("cwd", J.String cwd);
                    ( "runtimeWorkspaceRoots",
                      J.Array (List.map (fun r -> J.String r) roots) );
                  ])
              environments))
  | _ -> None

(* build_environment_override default arm: a cwd-only
   update (no explicit environments) selects the default
   environments for that directory -- locally the sole
   local selection at the resolved cwd with itself as the
   workspace root. *)
let default_environments cwd =
  J.Array
    [
      J.Object
        [
          ("environmentId", J.String "local");
          ("cwd", J.String cwd);
          ("runtimeWorkspaceRoots", J.Array [ J.String cwd ]);
        ];
    ]
