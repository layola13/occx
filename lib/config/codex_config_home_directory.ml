(* Codex home directory resolution + top-level system-alias
   normalization, config-adjacent utility bodies earlier rounds
   only met through injected CODEX_HOME facts.

   Upstream correspondence (baseline 52baeae):
   - utils/home-dir/src/lib.rs (134 lines): find_codex_home /
     find_codex_home_from_env.  CODEX_HOME set-and-non-empty must
     exist, be a directory, and is canonicalized; every failure
     wording and io ErrorKind below is transcribed verbatim.
     Unset/empty falls back to dirs::home_dir() joined with
     ".codex" without existence verification; no home directory
     is NotFound "Could not find home directory".
   - utils/absolute-path/src/lib.rs from_absolute_path +
     absolutize.rs (round 43): "~" expansion against the
     guard home, then absolutize/normalize; a relative
     spelling resolves against the cwd instead of erroring.
     dirs::home_dir's Unix $HOME gate (non-empty wins) is
     transcribed; its passwd fallback is platform capture.
   - utils/absolute-path/src/system_aliases.rs (35 lines):
     AbsolutePathBuf::normalize_system_aliases -- only the
     top-level component (direct child of the root, e.g. macOS
     /tmp -> /private/tmp) may be resolved, and only when it is
     a symlink; missing top-level or non-symlink returns the
     path unchanged, other metadata errors propagate, and the
     suffix below the alias keeps its logical spelling.

   Filesystem facts (metadata, canonicalize, symlink metadata,
   home directory) are injected, exactly as upstream splits
   dirs/std::fs from the decision logic; nothing here touches
   the real filesystem or environment (hard instruction to
   2026-12-24 07:36 CST: transcription only, minimal build
   sanity, no network/login/dialogue testing).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): path joining / absolute-spelling
   checks follow Codex_config_path_and_shell_env (the
   AbsolutePathBuf lexical body carried there); io error-kind
   naming follows Codex_config_callback_boundaries.  ococ has
   no find_codex_home or system-alias body; those are new,
   transcribed from upstream.  照抄登记: env name, ".codex"
   component, error wordings and kinds live in code only. *)

let home_directory_coverage =
  [ ("find_codex_home env gate",
     "CODEX_HOME set non-empty wins; empty treated as unset");
    ("find_codex_home env errors",
     "missing / not-a-directory / metadata / canonicalize arms");
    ("find_codex_home default",
     "home_dir + .codex, no existence check, no-home error");
    ("normalize_system_aliases",
     "top-level symlink only, suffix spelling preserved") ]

(* ---------- io error shape (std::io::Error kind + message) --- *)

type io_error_kind =
  | Kind_not_found
  | Kind_invalid_input
  | Kind_invalid_data
  | Kind_permission_denied
  | Kind_other

let io_error_kind_to_string = function
  | Kind_not_found -> "NotFound"
  | Kind_invalid_input -> "InvalidInput"
  | Kind_invalid_data -> "InvalidData"
  | Kind_permission_denied -> "PermissionDenied"
  | Kind_other -> "Other"

type io_error = { kind : io_error_kind; message : string }

let io_error kind message = { kind; message }

(* Rust {:?} of the CODEX_HOME &str value (env::var, so a
   String): delegate to the shared spelling in Codex_toml.
   The byte-wise copy kept C1 controls, DEL, NUL (as \u{0})
   and grapheme-extend codepoints verbatim (round 41). *)
let debug_quoted = Codex_toml.rust_debug_string

(* ---------- find_codex_home (utils/home-dir) ---------- *)

let codex_home_env_name = "CODEX_HOME"
let codex_home_dir_name = ".codex"

(* std::env::var(..).ok().filter(|val| !val.is_empty()):
   unset, non-UTF8 (var errors) and empty all read as None. *)
let codex_home_env_value = function
  | Some value when value <> "" -> Some value
  | _ -> None

type home_facts = {
  metadata : string -> (bool, io_error) result;
      (* Ok is_dir, or the metadata io error *)
  canonicalize : string -> (string, io_error) result;
  home_dir : unit -> string option;
      (* dirs::home_dir() *)
  from_absolute_path : string -> (string, io_error) result;
      (* AbsolutePathBuf::from_absolute_path gate *)
}

let is_absolute_spelling path =
  String.length path > 0 && path.[0] = '/'

(* dirs::home_dir() Unix arm: $HOME wins only when set and
   non-empty (var_os, so non-UTF8 bytes pass through); empty
   or unset falls to the passwd entry, which stays platform
   capture in the long tail below, so the live facts read it
   as no home rather than joining ".codex" onto "" (which
   spelled "/.codex"). *)
let dirs_home_dir_from_env = function
  | Some home when home <> "" -> Some home
  | _ -> None

(* AbsolutePathBuf::maybe_expand_home_directory, POSIX arm:
   "~" is the guard home itself, "~/rest" joins rest with
   every leading '/' trimmed onto it; "~user" and a missing
   guard home leave the path untouched.  The Windows "~\\"
   arm is platform capture. *)
let expand_home_directory ~guard_home path =
  match guard_home with
  | None -> path
  | Some home ->
      if path = "~" then home
      else if
        String.length path >= 2 && path.[0] = '~' && path.[1] = '/'
      then
        let rest =
          String.sub path 2 (String.length path - 2)
        in
        let i = ref 0 in
        while !i < String.length rest && rest.[!i] = '/' do
          incr i
        done;
        let rest =
          String.sub rest !i (String.length rest - !i)
        in
        if rest = "" then home
        else if
          String.length home > 0
          && home.[String.length home - 1] = '/'
        then home ^ rest
        else home ^ "/" ^ rest
      else path

(* absolutize.rs normalize_path over an already-absolute
   spelling: components walk, CurDir dropped, ParentDir pops
   (pop at the root stays at the root), repeated separators
   collapse.  The empty-normalized "." arm is unreachable
   once a root component was pushed. *)
let normalize_absolute_path path =
  let stack =
    List.fold_left
      (fun stack component ->
        match component with
        | "" | "." -> stack
        | ".." -> (
            match stack with [] -> [] | _ :: rest -> rest)
        | normal -> normal :: stack)
      [] (String.split_on_char '/' path)
  in
  "/" ^ String.concat "/" (List.rev stack)

(* AbsolutePathBuf::from_absolute_path (round 43): expand a
   leading "~", normalize_for_platform (identity on POSIX),
   then absolutize -- an absolute path is only normalized,
   a relative one is joined onto the current directory
   first, so the only failure is the cwd lookup itself.
   The previous body was the from_absolute_path_checked
   gate ("path is not absolute"), which rejected a relative
   $HOME and kept "/home/./u/../u//.codex" verbatim.
   [cwd] is injected so the failure arm is pinnable; it is
   consulted only for relative spellings, exactly as
   absolutize short-circuits absolute paths. *)
let from_absolute_path_with ~cwd ~guard_home path =
  let expanded = expand_home_directory ~guard_home path in
  if is_absolute_spelling expanded then
    Ok (normalize_absolute_path expanded)
  else
    match cwd () with
    | Error err -> Error err
    | Ok base ->
        Ok (normalize_absolute_path (base ^ "/" ^ expanded))

let default_from_absolute_path path =
  from_absolute_path_with
    ~cwd:(fun () ->
      match Sys.getcwd () with
      | cwd -> Ok cwd
      | exception Unix.Unix_error (err, _, _) ->
          Error
            (io_error Kind_other (Unix.error_message err)))
    ~guard_home:(dirs_home_dir_from_env (Sys.getenv_opt "HOME"))
    path

let find_codex_home_from_env facts codex_home_env =
  match codex_home_env_value codex_home_env with
  | Some value -> (
      match facts.metadata value with
      | Error err when err.kind = Kind_not_found ->
          Error
            (io_error Kind_not_found
               (Printf.sprintf
                  "CODEX_HOME points to %s, but that path does \
                   not exist"
                  (debug_quoted value)))
      | Error err ->
          Error
            (io_error err.kind
               (Printf.sprintf "failed to read CODEX_HOME %s: %s"
                  (debug_quoted value) err.message))
      | Ok false ->
          Error
            (io_error Kind_invalid_input
               (Printf.sprintf
                  "CODEX_HOME points to %s, but that path is not \
                   a directory"
                  (debug_quoted value)))
      | Ok true -> (
          match facts.canonicalize value with
          | Error err ->
              Error
                (io_error err.kind
                   (Printf.sprintf
                      "failed to canonicalize CODEX_HOME %s: %s"
                      (debug_quoted value) err.message))
          | Ok canonical -> facts.from_absolute_path canonical))
  | None -> (
      match facts.home_dir () with
      | None ->
          Error
            (io_error Kind_not_found
               "Could not find home directory")
      | Some home ->
          let joined =
            if home = "/" then "/" ^ codex_home_dir_name
            else if
              String.length home > 0
              && home.[String.length home - 1] = '/'
            then home ^ codex_home_dir_name
            else home ^ "/" ^ codex_home_dir_name
          in
          facts.from_absolute_path joined)

let find_codex_home facts env_lookup =
  find_codex_home_from_env facts
    (env_lookup codex_home_env_name)

(* Full stderr shape for a find_codex_home failure: arg0's PATH
   alias warning, then the anyhow chain under "failed to resolve
   CODEX_HOME" (cli/src/cloud_config.rs).  Callers print this
   verbatim; the root codex_home module still returns the bare
   message, so wiring this in is the integrator's step. *)
let render_find_codex_home_error (err : io_error) =
  Codex_config_diagnostics.render_codex_home_error err.message

(* ---------- normalize_system_aliases (absolute-path) ---------- *)

(* Ancestors of an absolute path, longest first, mirroring
   Path::ancestors: "/a/b/c", "/a/b", "/a", "/". *)
let path_ancestors path =
  let rec parents p acc =
    if p = "/" then "/" :: acc
    else
      match String.rindex_opt p '/' with
      | None -> p :: acc
      | Some 0 -> parents "/" (p :: acc)
      | Some i -> parents (String.sub p 0 i) (p :: acc)
  in
  List.rev (parents path [])

let path_parent path =
  if path = "/" then None
  else
    match String.rindex_opt path '/' with
    | None -> None
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)

(* The ancestor whose parent exists and whose grandparent does
   not: the direct child of the root.  Root itself and relative
   spellings have none, so the path is returned unchanged. *)
let top_level_component path =
  if not (is_absolute_spelling path) then None
  else
    List.find_opt
      (fun ancestor ->
        match path_parent ancestor with
        | Some parent -> path_parent parent = None
        | None -> false)
      (path_ancestors path)

type symlink_metadata =
  | Symlink
  | Not_symlink

type alias_facts = {
  symlink_metadata : string -> (symlink_metadata, io_error) result;
  canonicalize : string -> (string, io_error) result;
      (* dunce::canonicalize *)
  from_absolute_path : string -> (string, io_error) result;
}

let normalize_system_aliases facts path =
  match top_level_component path with
  | None -> Ok path
  | Some top_level -> (
      match facts.symlink_metadata top_level with
      | Ok Not_symlink -> Ok path
      | Error err when err.kind = Kind_not_found -> Ok path
      | Error err -> Error err
      | Ok Symlink -> (
          match facts.canonicalize top_level with
          | Error err -> Error err
          | Ok canonical_top ->
              (* strip_prefix(top_level): the suffix keeps its
                 logical spelling, missing descendants included *)
              let suffix =
                String.sub path (String.length top_level)
                  (String.length path - String.length top_level)
              in
              let joined =
                if suffix = "" then canonical_top
                else if canonical_top = "/" then suffix
                else canonical_top ^ suffix
              in
              facts.from_absolute_path joined))

let home_directory_remaining_long_tail =
  [ "dirs::home_dir platform arms (passwd entry, Windows \
     profile dirs) are platform capture";
    "dunce::canonicalize Windows verbatim-prefix stripping is \
     platform capture" ]

(* Live facts + one-call resolution for root (fix round 14,
   cfg-146/147): every command arm resolves CODEX_HOME the
   same way; only the error rendering differs per arm
   (Codex_config_diagnostics.codex_home_error_arm_of_command).
   Root replaces its bare-message codex_home with
   [resolve_codex_home_for_command argv]: Ok home, or Error
   with the full stderr text (alias WARNING + arm shape) to
   print before exiting 1.  Empty CODEX_HOME reads as unset
   (oracle: features list falls back to ~/.codex rc0). *)
let live_home_facts =
  {
    metadata =
      (fun path ->
        match Unix.stat path with
        | st -> Ok (st.Unix.st_kind = Unix.S_DIR)
        | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
            Error (io_error Kind_not_found "No such file or directory")
        | exception Unix.Unix_error (err, _, _) ->
            Error
              (io_error Kind_other (Unix.error_message err)));
    canonicalize =
      (fun path ->
        match Unix.realpath path with
        | canonical -> Ok canonical
        | exception Unix.Unix_error (err, _, _) ->
            Error
              (io_error Kind_other (Unix.error_message err)));
    home_dir =
      (fun () -> dirs_home_dir_from_env (Sys.getenv_opt "HOME"));
    from_absolute_path = default_from_absolute_path;
  }

let resolve_codex_home () =
  find_codex_home live_home_facts Sys.getenv_opt

let resolve_codex_home_for_command argv =
  match resolve_codex_home () with
  | Ok home -> Ok home
  | Error err ->
      Error
        (Codex_config_diagnostics.render_codex_home_error_for
           (Codex_config_diagnostics
            .codex_home_error_arm_of_command argv)
           err.message)
