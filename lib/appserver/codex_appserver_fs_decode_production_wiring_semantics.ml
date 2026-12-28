(* Completeness deepening round 87 (appserver line; dispatched
   as round 86, whose project/section layer already landed in
   99082d0f as round 86, so this is the next layer): blocked-arm
   re-audit plus the fs/* production-arm decode wiring.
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
   registry are unchanged (basis now deepening66+...+87).
   Wiring layer: the fs/* arms (deepening67 decision cores)
   still answered fail-open at decode while serde derive in
   app-server-protocol v2/fs.rs rejects before any processor
   body upstream:
   - fs/remove read a wrong-typed recursive/force as absent,
     and both default to true, so a malformed request still
     removed a directory tree recursively and swallowed a
     missing path; fs/createDirectory likewise read a
     wrong-typed recursive as the default-true parent
     creation.
   - fs/copy read a wrong-typed recursive (a serde-default
     bool, so null rejects too) as false and a wrong-typed
     sourcePath/destinationPath as missing; fs/writeFile read
     a wrong-typed dataBase64 as missing; fs/watch and
     fs/unwatch read a wrong-typed watchId as missing, so a
     malformed unwatch could not be told from an absent one
     and a malformed watch reached the registration decision.
   - every path arm read a wrong-typed path as missing, and
     fs/createUniqueDirectory accepted its Option fields only
     through arm-local wording instead of the decode layer.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml fs_dispatch before any filesystem
   effect, watch registration or removal; negative probes
   resident in codex_selftest.ml.  ococ overlap: none (no
   app-server fs surface); registered only.  The absolute-path
   check, base64 validation, unique-directory claim machinery
   and watch table stay behind these decode decisions. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/v2/fs.rs", 0) ]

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

(* Option<bool>: absent/null is None (the arm then applies
   its upstream default, true for fs/remove recursive/force
   and fs/createDirectory recursive); a wrong-typed value
   rejects instead of silently taking that default. *)
let optional_bool params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a boolean")

(* serde(default) bool (fs/copy recursive): absent is false,
   null and wrong-typed values reject. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

(* Option<Vec<String>> (fs/createUniqueDirectory
   subdirectories): a non-string entry rejects instead of
   being dropped from the child set. *)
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

type decoded = {
  path : string option;
  data_base64 : string option;
  recursive : bool option;
  force : bool option;
  copy_recursive : bool;
  source_path : string option;
  destination_path : string option;
  watch_id : string option;
}

let empty_decoded =
  {
    path = None;
    data_base64 = None;
    recursive = None;
    force = None;
    copy_recursive = false;
    source_path = None;
    destination_path = None;
    watch_id = None;
  }

(* Per-wire decode in upstream field declaration order
   (v2/fs.rs), so the first malformed field is the one
   named.  Unknown wires decode empty; the arm answers
   "unknown fs method" as before. *)
let decode wire params =
  match wire with
  | "fs/readFile" | "fs/getMetadata" | "fs/readDirectory" ->
      let* path = required_string params "path" in
      Ok { empty_decoded with path = Some path }
  | "fs/writeFile" ->
      let* path = required_string params "path" in
      let* data_base64 = required_string params "dataBase64" in
      Ok
        {
          empty_decoded with
          path = Some path;
          data_base64 = Some data_base64;
        }
  | "fs/createDirectory" ->
      let* path = required_string params "path" in
      let* recursive = optional_bool params "recursive" in
      Ok { empty_decoded with path = Some path; recursive }
  | "fs/createUniqueDirectory" ->
      let* path = required_string params "path" in
      let* _resolve_symlinks_through =
        optional_string params "resolveSymlinksThrough"
      in
      let* _subdirectories =
        optional_string_list params "subdirectories"
      in
      Ok { empty_decoded with path = Some path }
  | "fs/remove" ->
      let* path = required_string params "path" in
      let* recursive = optional_bool params "recursive" in
      let* force = optional_bool params "force" in
      Ok { empty_decoded with path = Some path; recursive; force }
  | "fs/copy" ->
      let* source_path = required_string params "sourcePath" in
      let* destination_path =
        required_string params "destinationPath"
      in
      let* copy_recursive = defaulted_bool params "recursive" in
      Ok
        {
          empty_decoded with
          source_path = Some source_path;
          destination_path = Some destination_path;
          copy_recursive;
        }
  | "fs/watch" ->
      let* watch_id = required_string params "watchId" in
      let* path = required_string params "path" in
      Ok
        {
          empty_decoded with
          watch_id = Some watch_id;
          path = Some path;
        }
  | "fs/unwatch" ->
      let* watch_id = required_string params "watchId" in
      Ok { empty_decoded with watch_id = Some watch_id }
  | _ -> Ok empty_decoded
