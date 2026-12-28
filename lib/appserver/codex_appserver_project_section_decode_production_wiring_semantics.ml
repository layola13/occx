(* Completeness deepening round 86 (appserver line; dispatched
   as round 85, whose config-write layer already landed in
   b1e414fe, so this is the next layer): blocked-arm re-audit
   plus the project/threadSection production-arm decode wiring.
   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows at prepare_install.rs:629, junction test repeats
   cfg(windows)), process-exec console exit (1, cfg(windows)
   on the test), managed preferences (1, cfg(target_os =
   "macos") on test and loader), feedback sandbox log (1,
   cfg(target_os = "windows") on test and helper), permission
   validation before provisioning (5 cases in 1 registry
   entry, cfg(target_os = "windows") on the fn).  All fourteen
   registry entries stay Blocked (13 windows / 1 macOS); none
   is fake-converted and the rescan criteria in the verdict
   registry are unchanged (basis now deepening66+...+86).
   Wiring layer: the project/* and threadSection/* arms
   (deepening70/69 decision cores) still answered fail-open
   at decode while serde derive in app-server-protocol v2
   {project,thread,thread_data}.rs rejects before any
   processor body upstream:
   - project/list read a wrong-typed sortKey/sortDirection/
     cursor as absent (default position/asc page) and a
     wrong-typed, negative, fractional or over-u32 limit as
     the default page size.
   - project/create|import read a missing/wrong-typed name
     or idempotencyKey as "" (validation wording instead of
     the decode error), dropped roots entries without a
     string path, non-string metadata values and non-string
     import thread ids, so a malformed request still created
     a project with the surviving entries.
   - project/update read a wrong-typed name/roots/metadata
     as absent and answered success preserving the stored
     values; project/move read a wrong-typed beforeProjectId
     as absent and appended the project to the end;
     project/read|delete read a wrong-typed projectId as
     missing.
   - threadSection/list read a wrong-typed cursor/limit as
     absent; create|update read a missing/wrong-typed name
     or sectionId as "" and a wrong-typed appearance (or
     icon/color) as absent/preserve, so a malformed update
     still renamed the section; delete read a wrong-typed
     sectionId as "".
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml before validation, lookup, creation,
   rename, move or delete; negative probes resident in
   codex_selftest.ml.  ococ overlap: none (no app-server
   project/section surface); registered only.  The sqlite
   project/section store and recency computation stay behind
   these decode decisions. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/project.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_data.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let missing name = Printf.sprintf "missing field `%s`" name

let ( let* ) = Result.bind

let required_string params name =
  match J.find name params with
  | None -> Error (missing name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* Option<u32>: absent/null is None; negative, fractional,
   exponent, over-u32 and wrong-typed values reject instead
   of falling back to the default page size. *)
let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number token) -> (
      let digits =
        token <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') token
      in
      match if digits then Int64.of_string_opt token else None with
      | Some value when value <= 4294967295L ->
          Ok (Some (Int64.to_int value))
      | _ -> Error (type_error name "an unsigned 32-bit integer"))
  | Some _ -> Error (type_error name "an unsigned 32-bit integer")

(* Option<enum>: absent/null is None, an unknown string keeps
   the established processor wording, a non-string rejects
   as a type error. *)
let optional_enum params name ~unknown variants =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) ->
      if List.mem value variants then Ok (Some value)
      else Error (unknown value)
  | Some _ -> Error (type_error name "a string")

(* Vec<ProjectRoot> / Option<Vec<ProjectRoot>>: every entry
   is an object with a required string path; a malformed
   entry rejects the whole set instead of being dropped.
   The absolute-path check stays in validate_roots. *)
let project_roots_of_json name = function
  | J.Array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match J.find "path" item with
            | Some (J.String path) -> go (path :: acc) rest
            | Some _ -> Error (type_error "path" "a string")
            | None ->
                if match item with J.Object _ -> true | _ -> false
                then Error (missing "path")
                else Error (type_error name "a sequence of objects"))
      in
      go [] items
  | _ -> Error (type_error name "a sequence")

let required_roots params =
  match J.find "roots" params with
  | None -> Error (missing "roots")
  | Some value -> project_roots_of_json "roots" value

let optional_roots params =
  match J.find "roots" params with
  | None | Some J.Null -> Ok None
  | Some value ->
      Result.map Option.some (project_roots_of_json "roots" value)

(* Option<BTreeMap<String, String>> metadata: a non-string
   value rejects instead of being dropped from the map. *)
let optional_metadata params =
  match J.find "metadata" params with
  | None | Some J.Null -> Ok None
  | Some (J.Object fields) ->
      let rec go acc = function
        | [] ->
            Ok
              (Some
                 (List.sort
                    (fun (a, _) (b, _) -> String.compare a b)
                    (List.rev acc)))
        | (key, J.String value) :: rest -> go ((key, value) :: acc) rest
        | (key, _) :: _ -> Error (type_error key "a string")
      in
      go [] fields
  | Some _ -> Error (type_error "metadata" "a map")

(* Option<Vec<String>> import threads: a non-string entry
   rejects instead of being dropped from the assignment set. *)
let optional_string_list params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error name "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error name "a sequence of strings")

(* ProjectListParams { cursor, limit, sortKey, sortDirection } *)
type project_list = {
  list_cursor : string option;
  list_limit : int option;
  list_sort_key : string option;
  list_sort_direction : string option;
}

let project_list_of_params params =
  let* list_cursor = optional_string params "cursor" in
  let* list_limit = optional_u32 params "limit" in
  let* list_sort_key =
    optional_enum params "sortKey"
      ~unknown:(fun value ->
        Printf.sprintf "unknown project sortKey: %s" value)
      [ "position"; "recencyAt" ]
  in
  let* list_sort_direction =
    optional_enum params "sortDirection"
      ~unknown:(fun value ->
        Printf.sprintf "unknown sortDirection: %s" value)
      [ "asc"; "desc" ]
  in
  Ok { list_cursor; list_limit; list_sort_key; list_sort_direction }

(* ProjectCreateParams / ProjectImportParams { name, roots,
   metadata, threads (import only), idempotencyKey } *)
type project_create = {
  create_name : string;
  create_roots : string list;
  create_metadata : (string * string) list;
  create_threads : string list;
  create_idempotency_key : string;
}

let project_create_of_params ~import params =
  let* create_name = required_string params "name" in
  let* create_roots = required_roots params in
  let* metadata = optional_metadata params in
  let* threads =
    if import then optional_string_list params "threads"
    else Ok None
  in
  let* create_idempotency_key =
    required_string params "idempotencyKey"
  in
  Ok
    {
      create_name;
      create_roots;
      create_metadata = Option.value metadata ~default:[];
      create_threads = Option.value threads ~default:[];
      create_idempotency_key;
    }

(* ProjectUpdateParams { projectId, name, roots, metadata }:
   absent/null preserves, wrong-typed rejects. *)
type project_update = {
  update_project_id : string;
  update_name : string option;
  update_roots : string list option;
  update_metadata : (string * string) list option;
}

let project_update_of_params params =
  let* update_project_id = required_string params "projectId" in
  let* update_name = optional_string params "name" in
  let* update_roots = optional_roots params in
  let* update_metadata = optional_metadata params in
  Ok
    { update_project_id; update_name; update_roots; update_metadata }

(* ProjectMoveParams { projectId, beforeProjectId } *)
let project_move_of_params params =
  let* project_id = required_string params "projectId" in
  let* before_project_id =
    optional_string params "beforeProjectId"
  in
  Ok (project_id, before_project_id)

(* ProjectReadParams / ProjectDeleteParams { projectId } *)
let project_id_of_params params = required_string params "projectId"

(* ThreadSectionAppearance { icon, color }: Option fields,
   absent/null is None, wrong-typed rejects. *)
type appearance = string option * string option

let appearance_of_json = function
  | J.Object _ as value ->
      let* icon = optional_string value "icon" in
      let* color = optional_string value "color" in
      Ok (icon, color)
  | _ -> Error (type_error "appearance" "an object")

(* ThreadSectionCreateParams { name, appearance } *)
let section_create_of_params params =
  let* name = required_string params "name" in
  let* appearance =
    match J.find "appearance" params with
    | None | Some J.Null -> Ok None
    | Some value -> Result.map Option.some (appearance_of_json value)
  in
  Ok (name, appearance)

(* ThreadSectionUpdateParams { sectionId, name, appearance }:
   appearance is a double option -- absent preserves, null
   clears, an object replaces; anything else rejects instead
   of preserving under a successful rename. *)
type appearance_update =
  | Preserve_appearance
  | Clear_appearance
  | Set_appearance of appearance

let section_update_of_params params =
  let* section_id = required_string params "sectionId" in
  let* name = required_string params "name" in
  let* appearance =
    match J.find "appearance" params with
    | None -> Ok Preserve_appearance
    | Some J.Null -> Ok Clear_appearance
    | Some value ->
        Result.map
          (fun appearance -> Set_appearance appearance)
          (appearance_of_json value)
  in
  Ok (section_id, name, appearance)

(* ThreadSectionDeleteParams { sectionId } *)
let section_delete_of_params params =
  required_string params "sectionId"

(* ThreadSectionListParams { cursor, limit } *)
let section_list_of_params params =
  let* cursor = optional_string params "cursor" in
  let* limit = optional_u32 params "limit" in
  Ok (cursor, limit)
