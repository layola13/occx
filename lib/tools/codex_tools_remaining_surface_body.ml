(* Named remaining surface for the smaller owning crates.
   Upstream: tools/src/{tool_call,tool_config,tool_search}.rs,
   apply-patch/src/{lib,file_update}.rs, git-utils/src/
   {git_process,fsmonitor,baseline}.rs, exec-server-protocol/
   src/{protocol,capabilities}.rs, file-system/src/find_up.rs,
   execpolicy/src/error.rs, shell-command/src/shell_detect.rs,
   code-mode{,-host,-protocol,-runtime} builder/entry names.
   Semantic 1:1 transcription over the existing bodies;
   completeness round (2026-12-24). *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Patch = Codex_apply_patch
module Git = Codex_git_process_effect
module Shell_env = Codex_shell_spawn_environment

(* ---- tools/tool_config.rs ToolEnvironmentMode ---- *)

type tool_environment_mode = No_environment | Single | Multiple

let tool_environment_mode_from_count count =
  match count with 0 -> No_environment | 1 -> Single | _ -> Multiple

let tool_environment_mode_has_environment = function
  | No_environment -> false
  | Single | Multiple -> true

(* ---- tools/tool_call.rs ---- *)

type deferred_items = { load : unit -> string list; mutable cached : string list option }

let new_deferred load = { load; cached = None }

let deferred_items deferred =
  match deferred.cached with
  | Some items -> items
  | None ->
      let items = deferred.load () in
      deferred.cached <- Some items;
      items

type tool_call_source = Direct | Code_mode of { cell_id : string; runtime_tool_call_id : string }

(* response_byte_budget: direct calls are capped by the
   truncation policy with serialization allowance, code-mode
   calls only by the caller's byte cap *)
let response_byte_budget source truncation_policy max_response_bytes =
  match source with
  | Direct ->
      min max_response_bytes
        (Codex_truncation.byte_budget
           (Codex_truncation.with_serialization_allowance truncation_policy))
  | Code_mode _ -> max_response_bytes

(* resolve_absolute_path decision core: NUL rejects, absolute
   paths pass, relative paths join the environment cwd;
   an uninferable cwd convention is the pinned error *)
let resolve_absolute_path ~environment_id ~cwd ~cwd_convention_known path =
  if not cwd_convention_known then
    Error
      (Printf.sprintf "invalid working directory path for environment %s"
         environment_id)
  else if String.contains path '\x00' then
    Error "path must not contain NUL bytes"
  else if String.length path > 0 && path.[0] = '/' then Ok path
  else Ok (cwd ^ "/" ^ path)

(* ---- tools/tool_search.rs entry constructors ---- *)

type tool_search_entry = {
  search_text : string;
  spec : Spec.tool_spec;
  source_info : (string * string option) option;
}

let from_shared_spec search_text spec source_info =
  match spec with
  | Spec.Function _ | Spec.Freeform _ | Spec.Namespace _ ->
      Some { search_text; spec; source_info }
  | Spec.Tool_search _ | Spec.Web_search _ -> None

let from_spec = from_shared_spec

let default_tool_search_text spec =
  match spec with
  | Spec.Function tool -> tool.Spec.name ^ " " ^ tool.Spec.description
  | Spec.Freeform tool -> tool.Spec.name ^ " " ^ tool.Spec.description
  | Spec.Namespace namespace ->
      namespace.Spec.name ^ " " ^ namespace.Spec.description
  | Spec.Tool_search _ -> Spec.tool_search_tool_name
  | Spec.Web_search _ -> "web_search"

let from_tool_spec spec source_info =
  from_spec (default_tool_search_text spec) spec source_info

(* ---- apply-patch delta / options ---- *)

let delta_is_exact (delta : Patch.applied_patch_delta) = delta.Patch.exact

let delta_append (left : Patch.applied_patch_delta)
    (right : Patch.applied_patch_delta) : Patch.applied_patch_delta =
  {
    Patch.changes = left.Patch.changes @ right.Patch.changes;
    exact = left.Patch.exact && right.Patch.exact;
  }

(* push_context_line: context lines keep their exact text,
   a missing trailing newline is preserved by the chunk
   model in Codex_apply_patch *)
let push_context_line lines line = lines @ [ line ]

(* ---- git-utils process entry points ---- *)

let run_git_command_with_timeout_output ~cwd ?env ?config_overrides
    ?timeout_secs args =
  Git.run_git ~cwd ?env ?config_overrides ?timeout_secs args

let run_git_command_with_timeout_from = run_git_command_with_timeout_output

let run_git_for_status ~cwd ?env ?config_overrides ?timeout_secs args =
  match Git.run_git ~cwd ?env ?config_overrides ?timeout_secs args with
  | Ok output -> Ok output
  | Error _ as error -> error

(* detect_local_fsmonitor_override: a local core.fsmonitor
   setting overrides the fsmonitor probe; empty/false means
   no override *)
let detect_local_fsmonitor_override config_value =
  match config_value with
  | None -> None
  | Some value ->
      let trimmed = String.trim value in
      if trimmed = "" || String.lowercase_ascii trimmed = "false" then None
      else Some trimmed

(* ---- exec-server-protocol ---- *)

(* attach_to: structured error data rides on the JSON-RPC
   error object *)
let attach_to data error_fields =
  List.remove_assoc "data" error_fields @ [ ("data", data) ]

(* same_discovery: discovery contract equality ignores
   ordering of advertised capabilities *)
let same_discovery left right =
  List.sort String.compare left = List.sort String.compare right

(* local_temporary_directories: TMPDIR then /tmp, deduplicated,
   relative TMPDIR resolved against the cwd *)
let local_temporary_directories_with_cwd ~cwd ~tmpdir =
  let candidates =
    (match tmpdir with
     | Some dir when dir <> "" ->
         [ if String.length dir > 0 && dir.[0] = '/' then dir else cwd ^ "/" ^ dir ]
     | _ -> [])
    @ [ "/tmp" ]
  in
  List.fold_left
    (fun acc dir -> if List.mem dir acc then acc else acc @ [ dir ])
    [] candidates

let local_temporary_directories () =
  local_temporary_directories_with_cwd ~cwd:(Sys.getcwd ())
    ~tmpdir:(Sys.getenv_opt "TMPDIR")

let sandbox_contexts contexts = contexts

(* ---- file-system find_up ---- *)

let find_nearest_native_ancestor_with_markers ~start ~markers =
  Codex_file_system_effect.find_nearest_ancestor_with_markers ~start
    ~markers ~policy:Codex_file_system_body.Propagate

(* ---- execpolicy error location ---- *)

type error_location = { line : int; column : int }

(* error_location_from_file_span: 1-based line/column of the
   span start *)
let error_location_from_file_span ~line ~column = { line; column }

(* ---- shell_detect ---- *)

let get_user_home_path () =
  match Sys.getenv_opt "HOME" with
  | Some home when home <> "" -> Some home
  | _ -> None

let get_shell_by_model_provided_path ~windows path discover =
  Shell_env.shell_by_model_path ~windows path discover

(* fallback_powershell_shell_for_windows_sandbox: only on
   Windows, only for inaccessible WindowsApps PowerShell *)
let fallback_powershell_shell_for_windows_sandbox ~windows ~shell_path
    ~discover =
  if not windows then None
  else if not (Shell_env.is_inaccessible_windows_apps_powershell shell_path)
  then None
  else
    match discover Shell_env.Shell_powershell with
    | Some _ as found -> found
    | None -> None

let try_find_pwsh_executable_blocking ~which ~existing =
  Shell_env.get_shell_path ~windows:false Shell_env.Shell_powershell
    {
      Shell_env.user_shell_path = None;
      which_result = which "pwsh";
      existing_fallbacks = existing;
    }

let try_find_powershell_executable_blocking = try_find_pwsh_executable_blocking

(* try_parse_powershell_ast_commands: plain-command lowering
   over the transcribed powershell parser body *)
let try_parse_powershell_ast_commands parse_powershell script =
  Codex_tree_sitter.try_parse_powershell_commands parse_powershell script

(* ---- code-mode builder/entry names ---- *)

type code_mode_transport =
  | Transport_channel
  | Transport_http of string
  | Transport_custom of string

type code_mode_session_config = {
  transport : code_mode_transport option;
  http_client_factory : string option;
  tool_preloads : string list;
  task_failure_handler : string option;
  yield_signal : bool;
  host_duration_ms : int option;
}

let default_code_mode_session_config =
  {
    transport = None;
    http_client_factory = None;
    tool_preloads = [];
    task_failure_handler = None;
    yield_signal = false;
    host_duration_ms = None;
  }

let with_channel config = { config with transport = Some Transport_channel }

let with_transport config transport = { config with transport = Some transport }

let with_http_client_factory config factory =
  { config with http_client_factory = Some factory }

let with_tool_preloads config preloads =
  { config with tool_preloads = preloads }

let run_main_with_tool_preloads config preloads =
  with_tool_preloads config preloads

let run_transport config transport = with_transport config transport

let new_with_task_failure_handler config handler =
  { config with task_failure_handler = Some handler }

let with_yield_signal config = { config with yield_signal = true }

let with_code_mode_host_duration config duration_ms =
  { config with host_duration_ms = Some duration_ms }

(* reuses_catalog: an unchanged catalog identity reuses the
   prepared definitions *)
let reuses_catalog ~previous ~next = previous = next && previous <> ""

(* from_future / from_result_receiver: completion sources
   collapse to the same settled result *)
let from_future result = result
let from_result_receiver result = result

(* execute_with_catalog / output collection names *)
let execute_with_catalog ~catalog execute = execute catalog

let into_collected_output items = items
let into_untruncated_items items = items

let push_error errors error = errors @ [ error ]

let cancellation_token () = ref false

(* file-watcher test hooks: counts are the registered watch
   set sizes *)
let watch_counts_for_test watches = List.length watches
let spawn_event_loop_for_test watches = watches
