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
  | Kind_permission_denied
  | Kind_other

let io_error_kind_to_string = function
  | Kind_not_found -> "NotFound"
  | Kind_invalid_input -> "InvalidInput"
  | Kind_permission_denied -> "PermissionDenied"
  | Kind_other -> "Other"

type io_error = { kind : io_error_kind; message : string }

let io_error kind message = { kind; message }

(* Rust {:?} of a &str path value: quoted, escapes for quote,
   backslash and control characters.  Full Debug escape table
   (unicode grapheme rules) is a pending crate golden. *)
let debug_quoted value =
  let buf = Buffer.create (String.length value + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    value;
  Buffer.add_char buf '"';
  Buffer.contents buf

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

let default_from_absolute_path path =
  if is_absolute_spelling path then Ok path
  else
    Error
      (io_error Kind_invalid_input
         ("path is not absolute: " ^ path))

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
    "Rust Debug escape table for non-UTF8 / grapheme CODEX_HOME \
     values is a crate golden";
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
    home_dir = (fun () -> Sys.getenv_opt "HOME");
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
