(* Test-binary and runfile resource location, transcribed 1:1
   from upstream utils/cargo-bin/src/lib.rs and
   utils/cargo-bin/src/executable.rs (baseline 52baeae).

   In cargo test, CARGO_BIN_EXE_* env vars are absolute. In
   bazel test, they are rlocationpaths intended for rlocation.
   This helper lets callers transparently support both. The
   runfiles crate and assert_cmd fallback are external
   boundaries: their decision shapes are transcribed over
   injected resolvers, while env, path, and filesystem
   semantics execute here.

   Reuse: copy-style, no ocaml_opencode_lib link. *)

(* Bazel sets this when runfiles directories are disabled,
   which upstream does on all platforms for consistency. *)
let runfiles_manifest_only_env = "RUNFILES_MANIFEST_ONLY"

(* ---------- errors (CargoBinError, thiserror Display) ---------- *)

type cargo_bin_error =
  | Current_exe of string
  | Current_dir of string
  | Resolved_path_does_not_exist of { key : string; path : string }
  | Not_found of {
      name : string;
      env_keys : string list;
      fallback : string;
    }

let debug_string value =
  let buffer = Buffer.create (String.length value + 2) in
  Buffer.add_char buffer '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buffer "\\\""
      | '\\' -> Buffer.add_string buffer "\\\\"
      | '\n' -> Buffer.add_string buffer "\\n"
      | '\r' -> Buffer.add_string buffer "\\r"
      | '\t' -> Buffer.add_string buffer "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buffer (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buffer c)
    value;
  Buffer.add_char buffer '"';
  Buffer.contents buffer

let debug_string_list values =
  "[" ^ String.concat ", " (List.map debug_string values) ^ "]"

let cargo_bin_error_display = function
  | Current_exe _ -> "failed to read current exe"
  | Current_dir _ -> "failed to read current directory"
  | Resolved_path_does_not_exist { key; path } ->
      Printf.sprintf
        "CARGO_BIN_EXE env var %s resolved to %s, but it does not exist"
        key (debug_string path)
  | Not_found { name; env_keys; fallback } ->
      Printf.sprintf "could not locate binary %s; tried env vars %s; %s"
        (debug_string name) (debug_string_list env_keys) fallback

let cargo_bin_error_source = function
  | Current_exe source -> Some source
  | Current_dir source -> Some source
  | Resolved_path_does_not_exist _ -> None
  | Not_found _ -> None

(* ---------- path helpers ---------- *)

let is_absolute_path path = path <> "" && path.[0] = '/'

let join_path dir name =
  if is_absolute_path name then name
  else if dir = "/" then "/" ^ name
  else if dir <> "" && dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

let path_exists path =
  match Unix.stat path with
  | _ -> true
  | exception Unix.Unix_error _ -> false

let parent_path path =
  if path = "/" then None
  else
    match String.rindex_opt path '/' with
    | None -> None
    | Some 0 -> Some "/"
    | Some index -> Some (String.sub path 0 index)

(* normalize_runfile_path: CurDir components drop; ParentDir
   pops a trailing Normal component, otherwise it is kept;
   RootDir/Prefix components pass through. *)
let normalize_runfile_path path =
  let absolute = is_absolute_path path in
  let components = String.split_on_char '/' path in
  let rec go kept = function
    | [] -> List.rev kept
    | "" :: rest -> go kept rest
    | "." :: rest -> go kept rest
    | ".." :: rest -> begin
        match kept with
        | last :: before when last <> ".." -> go before rest
        | _ -> go (".." :: kept) rest
      end
    | component :: rest -> go (component :: kept) rest
  in
  let kept = go [] components in
  let joined = String.concat "/" kept in
  if absolute then "/" ^ joined else joined

(* ---------- env keys ---------- *)

(* Cargo replaces dashes in target names when exporting env
   vars, so both spellings are tried, raw name first. *)
let cargo_bin_env_keys name =
  let underscore_name =
    String.map (fun c -> if c = '-' then '_' else c) name
  in
  if underscore_name <> name then
    [ "CARGO_BIN_EXE_" ^ name; "CARGO_BIN_EXE_" ^ underscore_name ]
  else [ "CARGO_BIN_EXE_" ^ name ]

let runfiles_available_of env =
  List.mem_assoc runfiles_manifest_only_env env

let runfiles_available () =
  match Sys.getenv_opt runfiles_manifest_only_env with
  | Some _ -> true
  | None -> false

(* ---------- resolution decisions ---------- *)

(* resolve_bin_from_env over injected runfiles/current-dir/
   exists primitives:
   - runfiles available: rlocation the raw value; a relative
     resolution is joined onto the current directory; an
     existing resolution wins; runfiles creation failure is
     reported as CurrentExe;
   - otherwise an absolute existing raw path wins;
   - anything else is ResolvedPathDoesNotExist with the raw
     path preserved. *)
type bin_resolution_primitives = {
  create_runfiles : unit -> (unit, string) result;
  rlocation : string -> string option;
  current_dir : unit -> (string, string) result;
  exists : string -> bool;
}

let resolve_bin_from_env_with primitives ~runfiles key value =
  let raw = value in
  if runfiles then
    match primitives.create_runfiles () with
    | Error message -> Error (Current_exe message)
    | Ok () -> begin
        match primitives.rlocation raw with
        | None ->
            Error (Resolved_path_does_not_exist { key; path = raw })
        | Some resolved ->
            if is_absolute_path resolved then
              if primitives.exists resolved then Ok resolved
              else Error (Resolved_path_does_not_exist { key; path = raw })
            else
              match primitives.current_dir () with
              | Error message -> Error (Current_dir message)
              | Ok cwd ->
                  let resolved = join_path cwd resolved in
                  if primitives.exists resolved then Ok resolved
                  else
                    Error (Resolved_path_does_not_exist { key; path = raw })
      end
  else if is_absolute_path raw && primitives.exists raw then Ok raw
  else Error (Resolved_path_does_not_exist { key; path = raw })

(* cargo_bin: env keys in order, first present wins (even if it
   then fails to resolve); otherwise the assert_cmd fallback,
   whose program path is absolutized against the current
   directory and must exist. *)
type assert_cmd_primitives = {
  assert_cmd_cargo_bin : string -> (string, string) result;
}

let cargo_bin_with primitives assert_cmd env name =
  let env_keys = cargo_bin_env_keys name in
  let rec from_env = function
    | [] -> None
    | key :: rest -> begin
        match List.assoc_opt key env with
        | Some value -> Some (key, value)
        | None -> from_env rest
      end
  in
  match from_env env_keys with
  | Some (key, value) ->
      resolve_bin_from_env_with primitives
        ~runfiles:(runfiles_available_of env) key value
  | None -> begin
      match assert_cmd.assert_cmd_cargo_bin name with
      | Error message ->
          Error
            (Not_found
               {
                 name;
                 env_keys;
                 fallback =
                   Printf.sprintf "assert_cmd fallback failed: %s" message;
               })
      | Ok program ->
          if is_absolute_path program then
            if primitives.exists program then Ok program
            else
              Error
                (Resolved_path_does_not_exist
                   {
                     key = "assert_cmd::Command::cargo_bin";
                     path = program;
                   })
          else
            match primitives.current_dir () with
            | Error message -> Error (Current_dir message)
            | Ok cwd ->
                let path = join_path cwd program in
                if primitives.exists path then Ok path
                else
                  Error
                    (Resolved_path_does_not_exist
                       {
                         key = "assert_cmd::Command::cargo_bin";
                         path;
                       })
    end

let live_primitives =
  {
    create_runfiles =
      (fun () ->
        (* The runfiles crate reads RUNFILES_MANIFEST_FILE /
           RUNFILES_DIR; without either, creation fails. *)
        match
          ( Sys.getenv_opt "RUNFILES_MANIFEST_FILE",
            Sys.getenv_opt "RUNFILES_DIR" )
        with
        | None, None ->
            Error "runfiles manifest not found in environment"
        | _ -> Ok ());
    rlocation =
      (fun raw ->
        match Sys.getenv_opt "RUNFILES_DIR" with
        | Some dir -> Some (join_path dir raw)
        | None -> None);
    current_dir =
      (fun () ->
        match Sys.getcwd () with
        | cwd -> Ok cwd
        | exception Sys_error message -> Error message);
    exists = path_exists;
  }

let cargo_bin name =
  let env =
    List.filter_map
      (fun key ->
        match Sys.getenv_opt key with
        | Some value -> Some (key, value)
        | None -> None)
      (cargo_bin_env_keys name @ [ runfiles_manifest_only_env ])
  in
  cargo_bin_with live_primitives
    {
      assert_cmd_cargo_bin =
        (fun _ ->
          Error "assert_cmd fallback is an external test boundary");
    }
    env name

(* ---------- find_resource / resolve_bazel_runfile ---------- *)

(* The macro captures the caller's package at the call site:
   under Bazel it resolves through runfiles; under Cargo it
   joins CARGO_MANIFEST_DIR. The compile-time captures become
   explicit parameters here. *)
type build_flavor =
  | Bazel_build
  | Cargo_build of { manifest_dir : string }

let resolve_bazel_runfile_with primitives bazel_package resource =
  match primitives.create_runfiles () with
  | Error message ->
      Error (Printf.sprintf "failed to create runfiles: %s" message)
  | Ok () -> begin
      match bazel_package with
      | None -> Error "BAZEL_PACKAGE was not set at compile time"
      | Some package ->
          let runfile_path =
            normalize_runfile_path
              (join_path (join_path "_main" package) resource)
          in
          match primitives.rlocation runfile_path with
          | Some resolved when primitives.exists resolved -> Ok resolved
          | _ ->
              Error
                (Printf.sprintf "runfile does not exist at: %s" runfile_path)
    end

let find_resource_with primitives flavor ~runfiles bazel_package resource =
  match flavor with
  | Bazel_build -> resolve_bazel_runfile_with primitives bazel_package resource
  | Cargo_build { manifest_dir } ->
      if runfiles then
        resolve_bazel_runfile_with primitives bazel_package resource
      else Ok (join_path manifest_dir resource)

let resolve_cargo_runfile flavor resource =
  match flavor with
  | Cargo_build { manifest_dir } -> Ok (join_path manifest_dir resource)
  | Bazel_build ->
      Error
        "Cargo source-directory lookup is unavailable in Bazel builds; \
         use runfiles"

(* ---------- repo_root ---------- *)

let repo_root_marker_env = "CODEX_REPO_ROOT_MARKER"
let repo_root_marker_file = "repo_root.marker"

(* repo_root: locate repo_root.marker (runfiles marker env or
   the Cargo manifest dir), then walk up exactly four parents. *)
let repo_root_of_marker marker =
  let rec up remaining path =
    if remaining = 0 then Ok path
    else
      match parent_path path with
      | Some parent -> up (remaining - 1) parent
      | None -> Error "repo_root.marker did not have expected parent depth"
  in
  up 4 marker

let repo_root_with primitives flavor ~runfiles marker_env_value =
  let marker_result =
    if runfiles then
      match primitives.create_runfiles () with
      | Error message ->
          Error (Printf.sprintf "failed to create runfiles: %s" message)
      | Ok () -> begin
          match marker_env_value with
          | None ->
              Error "CODEX_REPO_ROOT_MARKER was not set at compile time"
          | Some marker_path -> begin
              match primitives.rlocation marker_path with
              | Some resolved -> Ok resolved
              | None -> Error "repo_root.marker not available in runfiles"
            end
        end
    else resolve_cargo_runfile flavor repo_root_marker_file
  in
  match marker_result with
  | Error _ as error -> error
  | Ok marker -> repo_root_of_marker marker

(* ---------- executable fixtures (executable.rs) ---------- *)

(* write_executable: on Linux the write finishes in a separate
   /bin/sh process before the fixture can be launched, because
   a sibling test can fork while a parent-owned file is open
   for writing and CLOEXEC does not release that inherited
   descriptor until the sibling execs. Mode is 0o755. *)
let write_executable_argv path script =
  [
    "/bin/sh";
    "-c";
    "printf '%s' \"$1\" > \"$2\"";
    "write-executable-fixture";
    script;
    path;
  ]

let write_executable_mode = 0o755

let run_argv_capture argv =
  match argv with
  | [] -> Error "empty argv"
  | program :: _ ->
      let stderr_read, stderr_write = Unix.pipe () in
      let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0 in
      let pid =
        Unix.create_process program (Array.of_list argv) devnull devnull
          stderr_write
      in
      Unix.close stderr_write;
      Unix.close devnull;
      let buffer = Buffer.create 256 in
      let chunk = Bytes.create 256 in
      let rec drain () =
        match Unix.read stderr_read chunk 0 256 with
        | 0 -> ()
        | count ->
            Buffer.add_subbytes buffer chunk 0 count;
            drain ()
        | exception Unix.Unix_error (Unix.EINTR, _, _) -> drain ()
      in
      drain ();
      Unix.close stderr_read;
      let _, status = Unix.waitpid [] pid in
      Ok (status, Buffer.contents buffer)

let status_success = function
  | Unix.WEXITED 0 -> true
  | _ -> false

let write_executable path script =
  match run_argv_capture (write_executable_argv path script) with
  | Error _ as error -> error
  | Ok (status, stderr) ->
      if not (status_success status) then
        Error
          (Printf.sprintf "failed to write executable fixture %s: %s" path
             stderr)
      else begin
        match Unix.chmod path write_executable_mode with
        | () -> Ok ()
        | exception Unix.Unix_error (error, _, _) ->
            Error (Unix.error_message error)
      end

(* copy_executable: on Linux copies via /bin/cp in a separate
   process, then reapplies the source permissions to match
   fs::copy even under a restrictive umask. *)
let copy_executable_argv source destination =
  [ "/bin/cp"; "--"; source; destination ]

let copy_executable source destination =
  match run_argv_capture (copy_executable_argv source destination) with
  | Error _ as error -> error
  | Ok (status, stderr) ->
      if not (status_success status) then
        Error
          (Printf.sprintf "failed to copy executable fixture %s to %s: %s"
             source destination stderr)
      else begin
        match Unix.stat source with
        | exception Unix.Unix_error (error, _, _) ->
            Error (Unix.error_message error)
        | stat -> begin
            match Unix.chmod destination stat.Unix.st_perm with
            | () -> Ok ()
            | exception Unix.Unix_error (error, _, _) ->
                Error (Unix.error_message error)
          end
      end

(* ---------- precision checks (registered, not executed) ---------- *)

let fake_primitives existing =
  {
    create_runfiles = (fun () -> Ok ());
    rlocation = (fun raw -> Some ("/runfiles/" ^ raw));
    current_dir = (fun () -> Ok "/work");
    exists = (fun path -> List.mem path existing);
  }

let cargo_binary_resources_checks =
  [
    ( "env keys raw then underscore",
      cargo_bin_env_keys "codex-tui"
      = [ "CARGO_BIN_EXE_codex-tui"; "CARGO_BIN_EXE_codex_tui" ]
      && cargo_bin_env_keys "codex" = [ "CARGO_BIN_EXE_codex" ] );
    ( "error display resolved path",
      cargo_bin_error_display
        (Resolved_path_does_not_exist
           { key = "CARGO_BIN_EXE_x"; path = "/no/x" })
      = "CARGO_BIN_EXE env var CARGO_BIN_EXE_x resolved to \"/no/x\", \
         but it does not exist" );
    ( "error display not found",
      cargo_bin_error_display
        (Not_found
           {
             name = "x-y";
             env_keys = cargo_bin_env_keys "x-y";
             fallback = "assert_cmd fallback failed: boom";
           })
      = "could not locate binary \"x-y\"; tried env vars \
         [\"CARGO_BIN_EXE_x-y\", \"CARGO_BIN_EXE_x_y\"]; assert_cmd \
         fallback failed: boom" );
    ( "error sources only on io arms",
      cargo_bin_error_source (Current_exe "e") = Some "e"
      && cargo_bin_error_source
           (Resolved_path_does_not_exist { key = "k"; path = "p" })
         = None );
    ( "normalize runfile path",
      normalize_runfile_path "_main/pkg/./a/../b" = "_main/pkg/b"
      && normalize_runfile_path "../a" = "../a"
      && normalize_runfile_path "a/../../b" = "../b"
      && normalize_runfile_path "/a/./b" = "/a/b" );
    ( "resolve absolute existing without runfiles",
      resolve_bin_from_env_with (fake_primitives [ "/bin/x" ])
        ~runfiles:false "K" "/bin/x"
      = Ok "/bin/x" );
    ( "resolve relative without runfiles fails with raw path",
      resolve_bin_from_env_with (fake_primitives [ "rel/x" ])
        ~runfiles:false "K" "rel/x"
      = Error (Resolved_path_does_not_exist { key = "K"; path = "rel/x" }) );
    ( "resolve through runfiles rlocation",
      resolve_bin_from_env_with
        (fake_primitives [ "/runfiles/_main/x" ])
        ~runfiles:true "K" "_main/x"
      = Ok "/runfiles/_main/x" );
    ( "resolve runfiles missing keeps raw path in error",
      resolve_bin_from_env_with (fake_primitives []) ~runfiles:true "K"
        "_main/x"
      = Error
          (Resolved_path_does_not_exist { key = "K"; path = "_main/x" }) );
    ( "cargo bin env first present wins even on failure",
      cargo_bin_with (fake_primitives [ "/bin/second" ])
        { assert_cmd_cargo_bin = (fun _ -> Ok "/bin/fallback") }
        [ ("CARGO_BIN_EXE_x-y", "/bin/missing");
          ("CARGO_BIN_EXE_x_y", "/bin/second") ]
        "x-y"
      = Error
          (Resolved_path_does_not_exist
             { key = "CARGO_BIN_EXE_x-y"; path = "/bin/missing" }) );
    ( "cargo bin assert cmd fallback absolutizes",
      cargo_bin_with (fake_primitives [ "/work/target/debug/x" ])
        { assert_cmd_cargo_bin = (fun _ -> Ok "target/debug/x") }
        [] "x"
      = Ok "/work/target/debug/x" );
    ( "cargo bin not found fallback wording",
      match
        cargo_bin_with (fake_primitives [])
          { assert_cmd_cargo_bin = (fun _ -> Error "no such binary") }
          [] "x"
      with
      | Error (Not_found { fallback; _ }) ->
          fallback = "assert_cmd fallback failed: no such binary"
      | _ -> false );
    ( "bazel runfile path joins main package resource",
      resolve_bazel_runfile_with
        (fake_primitives [ "/runfiles/_main/pkg/data.txt" ])
        (Some "pkg") "data.txt"
      = Ok "/runfiles/_main/pkg/data.txt" );
    ( "bazel runfile missing package wording",
      resolve_bazel_runfile_with (fake_primitives []) None "data.txt"
      = Error "BAZEL_PACKAGE was not set at compile time" );
    ( "find resource cargo joins manifest dir",
      find_resource_with (fake_primitives [])
        (Cargo_build { manifest_dir = "/src/crate" })
        ~runfiles:false None "fixtures/a.json"
      = Ok "/src/crate/fixtures/a.json" );
    ( "resolve cargo runfile bazel unsupported wording",
      resolve_cargo_runfile Bazel_build "x"
      = Error
          "Cargo source-directory lookup is unavailable in Bazel \
           builds; use runfiles" );
    ( "repo root walks four parents",
      repo_root_of_marker "/a/b/c/d/repo_root.marker" = Ok "/a"
      && repo_root_of_marker "/repo_root.marker"
         = Error "repo_root.marker did not have expected parent depth" );
    ( "repo root runfiles marker missing wording",
      repo_root_with (fake_primitives []) Bazel_build ~runfiles:true None
      = Error "CODEX_REPO_ROOT_MARKER was not set at compile time" );
    ( "write executable argv and mode",
      write_executable_argv "/tmp/fixture" "echo hi"
      = [
          "/bin/sh";
          "-c";
          "printf '%s' \"$1\" > \"$2\"";
          "write-executable-fixture";
          "echo hi";
          "/tmp/fixture";
        ]
      && write_executable_mode = 0o755 );
    ( "copy executable argv",
      copy_executable_argv "/a/src" "/b/dst"
      = [ "/bin/cp"; "--"; "/a/src"; "/b/dst" ] );
    ( "runfiles available env presence",
      runfiles_available_of [ (runfiles_manifest_only_env, "") ]
      && not (runfiles_available_of []) );
  ]

let cargo_binary_resources_checks_pass =
  List.for_all (fun (_, ok) -> ok) cargo_binary_resources_checks

let cargo_binary_resources_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    cargo_binary_resources_checks
