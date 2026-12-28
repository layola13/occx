(* Live cargo-bin effect (differential fix round 10):
   executes utils/cargo-bin against the real environment
   and filesystem, reusing the transcribed decision body
   (Codex_approval_network_process_utils_body env keys,
   error shapes and wordings) unchanged.

   Upstream: utils/cargo-bin/src/lib.rs cargo_bin
   (CARGO_BIN_EXE_<name> then dash->underscore key,
   resolve_bin_from_env: runfiles rlocation + absolutize
   vs plain absolute-existing only, assert_cmd fallback),
   runfiles_available (RUNFILES_MANIFEST_ONLY present),
   resolve_bazel_runfile / normalize_runfile_path /
   repo_root marker depth, executable.rs write_executable
   (Linux: /bin/sh printf child so no writable fd is held
   by the parent, then mode 0o755) and copy_executable
   (Linux: /bin/cp child, then source permissions
   re-applied against umask).

   assert_cmd 2.1.2 fallback (Cargo.lock pin):
   target_dir = current_exe parent, popping a trailing
   "deps" component; program = target_dir/<name>; the
   command is Ok only when that path is_file, else
   CargoError Display "Cause: Cargo command not found:
   <path>\n". *)

module Body = Codex_approval_network_process_utils_body
module Path_body = Codex_utils_path_body

type error = Body.cargo_bin_error

let error_message = Body.cargo_bin_error_message

let runfiles_available () =
  Sys.getenv_opt Body.runfiles_manifest_only_env <> None

(* ---- Bazel runfiles (runfiles crate semantics) ---- *)

type runfiles = {
  manifest : (string * string) list;
  runfiles_dir : string option;
}

let unescape_manifest_field text =
  let buffer = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if text.[i] = '\\' && i + 1 < String.length text then begin
        (match text.[i + 1] with
         | 's' -> Buffer.add_char buffer ' '
         | 'n' -> Buffer.add_char buffer '\n'
         | '\\' -> Buffer.add_char buffer '\\'
         | c ->
             Buffer.add_char buffer '\\';
             Buffer.add_char buffer c);
        go (i + 2)
      end
      else begin
        Buffer.add_char buffer text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buffer

let parse_manifest text =
  String.split_on_char '\n' text
  |> List.filter_map (fun line ->
         let line = String.trim line in
         if line = "" then None
         else
           match String.index_opt line ' ' with
           | Some split ->
               Some
                 ( unescape_manifest_field
                     (String.sub line 0 split),
                   unescape_manifest_field
                     (String.sub line (split + 1)
                        (String.length line - split - 1)) )
           | None -> None)

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some text
  with _ -> None

(* Runfiles::create: manifest file from
   RUNFILES_MANIFEST_FILE, else <exe>.runfiles_manifest /
   <exe>.runfiles/MANIFEST beside the current exe;
   runfiles dir from RUNFILES_DIR / JAVA_RUNFILES /
   TEST_SRCDIR. *)
let runfiles_create () =
  let manifest_path =
    match Sys.getenv_opt "RUNFILES_MANIFEST_FILE" with
    | Some path when path <> "" -> Some path
    | _ -> (
        match Sys.getenv_opt "RUNFILES_DIR" with
        | Some dir when dir <> "" ->
            let candidate = Filename.concat dir "MANIFEST" in
            if Sys.file_exists candidate then Some candidate
            else None
        | _ -> None)
  in
  let manifest =
    match manifest_path with
    | Some path -> (
        match read_file_opt path with
        | Some text -> parse_manifest text
        | None -> [])
    | None -> []
  in
  let runfiles_dir =
    List.find_map
      (fun name ->
        match Sys.getenv_opt name with
        | Some dir when dir <> "" -> Some dir
        | _ -> None)
      [ "RUNFILES_DIR"; "JAVA_RUNFILES"; "TEST_SRCDIR" ]
  in
  if manifest = [] && runfiles_dir = None then
    Error "failed to create runfiles: no manifest or runfiles dir"
  else Ok { manifest; runfiles_dir }

let rlocation runfiles path =
  match List.assoc_opt path runfiles.manifest with
  | Some real -> Some real
  | None -> (
      match runfiles.runfiles_dir with
      | Some dir ->
          let candidate = Filename.concat dir path in
          if Sys.file_exists candidate then Some candidate
          else None
      | None -> None)

(* ---- cargo_bin ---- *)

let current_exe_path () =
  try Unix.realpath "/proc/self/exe"
  with _ -> Sys.executable_name

let assert_cmd_target_dir () =
  let dir = Filename.dirname (current_exe_path ()) in
  if Filename.basename dir = "deps" then Filename.dirname dir
  else dir

let resolve_bin_from_env key value =
  if runfiles_available () then
    match runfiles_create () with
    | Error message -> Error (Body.Current_exe message)
    | Ok runfiles -> (
        match
          Body.resolve_bin_from_env_decision ~runfiles:true
            ~rlocation:(rlocation runfiles)
            ~cwd:(Sys.getcwd ()) ~exists:Sys.file_exists key value
        with
        | Ok path -> Ok path
        | Error _ ->
            Error (Body.Resolved_path_does_not_exist (key, value)))
  else if
    Path_body.is_absolute_lexical value && Sys.file_exists value
  then Ok value
  else Error (Body.Resolved_path_does_not_exist (key, value))

let cargo_bin name =
  let keys = Body.cargo_bin_env_keys name in
  let rec from_env = function
    | [] -> None
    | key :: rest -> (
        match Sys.getenv_opt key with
        | Some value -> Some (resolve_bin_from_env key value)
        | None -> from_env rest)
  in
  match from_env keys with
  | Some result -> result
  | None ->
      (* assert_cmd::Command::cargo_bin fallback *)
      let program =
        Filename.concat (assert_cmd_target_dir ()) name
      in
      let is_file =
        try (Unix.stat program).Unix.st_kind = Unix.S_REG
        with _ -> false
      in
      if is_file then
        match
          Body.cargo_bin_fallback_decision ~program:(Some program)
            ~cwd:(Sys.getcwd ()) ~exists:Sys.file_exists name keys
        with
        | Ok path -> Ok path
        | Error e -> Error e
      else
        Error
          (Body.Cargo_bin_not_found
             ( name,
               keys,
               Printf.sprintf
                 "assert_cmd fallback failed: Cause: Cargo \
                  command not found: %s\n"
                 program ))

(* ---- find_resource / repo_root ---- *)

let normalize_runfile_path path =
  let components =
    String.split_on_char '/' path
    |> List.fold_left
         (fun acc component ->
           match component with
           | "" | "." -> acc
           | ".." -> (
               match acc with
               | _ :: rest -> rest
               | [] -> [ ".." ])
           | _ -> component :: acc)
         []
    |> List.rev
  in
  String.concat "/" components

let resolve_bazel_runfile ~bazel_package resource =
  match runfiles_create () with
  | Error message -> Error message
  | Ok runfiles -> (
      match bazel_package with
      | None -> Error "BAZEL_PACKAGE was not set at compile time"
      | Some package ->
          let runfile_path =
            normalize_runfile_path
              ("_main/" ^ package ^ "/" ^ resource)
          in
          (match rlocation runfiles runfile_path with
           | Some resolved when Sys.file_exists resolved ->
               Ok resolved
           | _ ->
               Error
                 (Printf.sprintf "runfile does not exist at: %s"
                    runfile_path)))

let repo_root ~bazel_package ~repo_root_marker ~manifest_dir =
  let marker =
    if runfiles_available () then
      match repo_root_marker with
      | None ->
          Error
            "CODEX_REPO_ROOT_MARKER was not set at compile time"
      | Some marker_path -> (
          match runfiles_create () with
          | Error message -> Error message
          | Ok runfiles -> (
              match rlocation runfiles marker_path with
              | Some resolved -> Ok resolved
              | None ->
                  Error "repo_root.marker not available in runfiles"))
    else Ok (Filename.concat manifest_dir "repo_root.marker")
  in
  ignore bazel_package;
  match marker with
  | Error e -> Error e
  | Ok marker ->
      let rec up path depth =
        if depth = 0 then Ok path
        else
          let parent = Filename.dirname path in
          if parent = path then
            Error "repo_root.marker did not have expected parent depth"
          else up parent (depth - 1)
      in
      up marker 4

(* ---- executable.rs ---- *)

let run_child argv =
  let pid =
    Unix.create_process argv.(0) argv Unix.stdin Unix.stdout
      Unix.stderr
  in
  match Unix.waitpid [] pid with
  | _, Unix.WEXITED 0 -> Ok ()
  | _, Unix.WEXITED code -> Error code
  | _, Unix.WSIGNALED signal -> Error (128 + signal)
  | _, Unix.WSTOPPED _ -> Error (-1)

let write_executable path script =
  (* Linux: write in a /bin/sh child so the parent never
     holds a writable descriptor sibling spawns inherit. *)
  match
    run_child
      [|
        "/bin/sh";
        "-c";
        "printf '%s' \"$1\" > \"$2\"";
        "write-executable-fixture";
        script;
        path;
      |]
  with
  | Error _ ->
      Error
        (Printf.sprintf "failed to write executable fixture %s"
           path)
  | Ok () -> (
      try
        Unix.chmod path Body.write_executable_mode;
        Ok ()
      with Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err))

let copy_executable source destination =
  match run_child [| "/bin/cp"; "--"; source; destination |] with
  | Error _ ->
      Error
        (Printf.sprintf "failed to copy executable fixture %s to %s"
           source destination)
  | Ok () -> (
      try
        let mode = (Unix.stat source).Unix.st_perm in
        Unix.chmod destination mode;
        Ok ()
      with Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err))
