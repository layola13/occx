(* AbsolutePathBuf guard / canonicalization / join semantics
   (utils/absolute-path/src/lib.rs + absolutize.rs +
   system_aliases.rs, baseline 52baeae), the arms earlier
   rounds carried only as lexical helpers in
   Codex_config_path_and_shell_env and injected facts in
   Codex_config_home_directory.

   Carried here as executable decision logic over injected
   filesystem facts (dunce::canonicalize, symlink metadata,
   cwd, dirs::home_dir stay platform/std facts):
   - AbsolutePathBufGuard thread-local base + home override:
     new overwrites the base, drop clears it to None (it does
     NOT restore a previous guard's base -- upstream quirk,
     pinned), with_home_directory saves and restores the
     previous home even when the operation raises (Drop).
   - Deserialize: the guard requirement is checked before
     home expansion, so "~/code" without a guard fails even
     though it is home-expandable; with a base, relative and
     home-relative spellings resolve against base/home;
     without a base, only already-absolute spellings pass.
   - from_absolute_path / relative_to_current_dir: cwd is
     consulted only where upstream consults it (absolute
     spellings never read cwd; relative_to_current_dir reads
     cwd for every non-absolute spelling, "~/x" included,
     before home expansion inside resolve).
   - join expands "~" against the guard home; join_literal
     never does (a literal "~" segment stays literal).
   - canonicalize_preserving_symlinks /
     canonicalize_existing_preserving_symlinks: a nested
     symlink ancestor (parent and grandparent both present)
     preserves the logical path; a top-level alias such as
     macOS /tmp does not.  The non-existing variant falls
     back to the logical path on any canonicalize failure;
     the existing variant propagates the error.
   - test_support::test_path_buf / PathExt::abs shapes.

   Reuse: lexical normalization, home expansion and the
   Windows device-path aliases delegate to
   Codex_config_path_and_shell_env; io error shape to
   Codex_config_home_directory.  ococ has no AbsolutePathBuf
   guard/canonicalize-preserving body (opencode paths are
   plain strings); nothing verified to reuse, no linking. *)

module PathEnv = Codex_config_path_and_shell_env
module Home = Codex_config_home_directory

type io_error = Home.io_error

let absolute_path_coverage =
  [ ("guard base/home state",
     "overwrite on new, clear on drop, home save/restore");
    ("deserialize decision",
     "guard checked before home expansion, base resolution");
    ("canonicalize preserving symlinks",
     "nested symlink preserves logical, top-level alias does not");
    ("join vs join_literal", "home expansion only in join") ]

(* ---------- guard state (thread-local upstream) ---------- *)

let guard_base : string option ref = ref None
let guard_home : string option ref = ref None

let guard_new base_path =
  guard_base := Some base_path;
  base_path

(* Drop for AbsolutePathBufGuard clears the base outright;
   an outer guard's base is not restored. *)
let guard_drop () = guard_base := None

let with_guard base_path operation =
  let _ = guard_new base_path in
  Fun.protect ~finally:guard_drop operation

(* home_directory(): the thread-local override wins, else
   dirs::home_dir (injected). *)
let home_directory ~dirs_home () =
  match !guard_home with Some home -> Some home | None -> dirs_home ()

let with_home_directory home operation =
  let previous = !guard_home in
  guard_home := Some home;
  Fun.protect
    ~finally:(fun () -> guard_home := previous)
    operation

(* deserialization_base: base read + guard requirement,
   before home expansion or namespace normalization; cwd is
   never looked up here. *)
let deserialization_base ~convention path =
  PathEnv.absolute_path_deserialization_base ~convention
    ~base:!guard_base path

(* ---------- construction ---------- *)

let is_absolute_spelling ~convention path =
  PathEnv.parse_absolute_native convention path <> None

(* from_absolute_path: expand "~", normalize the Windows
   device alias on Windows, absolutize.  Absolute spellings
   never consult cwd; relative ones join onto it and a cwd
   failure is the only error. *)
let from_absolute_path ~convention ~home ~cwd path =
  let expanded =
    PathEnv.maybe_expand_home_directory ~convention ~home path
  in
  let expanded =
    if convention = PathEnv.Windows then
      Option.value
        (PathEnv.normalize_windows_device_path expanded)
        ~default:expanded
    else expanded
  in
  if is_absolute_spelling ~convention expanded then
    Ok
      (PathEnv.absolutize_from ~convention ~base:"/" expanded)
  else
    match cwd () with
    | Error err -> Error err
    | Ok base ->
        Ok (PathEnv.absolutize_from ~convention ~base expanded)

(* from_absolute_path_checked: same expansion, then the
   absolute gate with upstream InvalidInput wording naming
   the original spelling. *)
let from_absolute_path_checked ~convention ~home path =
  match PathEnv.from_absolute_path_checked ~convention ~home path with
  | Ok resolved -> Ok resolved
  | Error message ->
      Error (Home.io_error Home.Kind_invalid_input message)

let resolve_path_against_base ~convention ~home ~base path =
  PathEnv.resolve_path_against_base ~convention ~home ~base path

(* relative_to_current_dir: an already-absolute spelling
   short-circuits before cwd; every other spelling (home-
   relative included) reads cwd first, then resolves. *)
let relative_to_current_dir ~convention ~home ~cwd path =
  if is_absolute_spelling ~convention path then
    from_absolute_path ~convention ~home ~cwd path
  else
    match cwd () with
    | Error err -> Error err
    | Ok base ->
        Ok (resolve_path_against_base ~convention ~home ~base path)

let current_dir ~convention ~home ~cwd () =
  match cwd () with
  | Error err -> Error err
  | Ok dir -> from_absolute_path ~convention ~home ~cwd dir

(* join: resolve against self, "~" expands.  join_literal:
   absolutize_from only, "~" is a literal segment; an
   absolute suffix replaces self (path_with_base). *)
let join ~convention ~home self path =
  resolve_path_against_base ~convention ~home ~base:self path

let join_literal ~convention self suffix =
  PathEnv.absolutize_from ~convention ~base:self suffix

let parent ~convention path =
  PathEnv.absolute_path_parent ~convention path

let ancestors ~convention path =
  PathEnv.absolute_path_ancestors ~convention path

(* Deserialize decision over the decoded string value. *)
let deserialize ~convention ~dirs_home ~cwd path =
  match deserialization_base ~convention path with
  | Error message ->
      Error (Home.io_error Home.Kind_other message)
  | Ok (Some base) ->
      Ok
        (resolve_path_against_base ~convention
           ~home:(home_directory ~dirs_home ())
           ~base path)
  | Ok None ->
      from_absolute_path ~convention
        ~home:(home_directory ~dirs_home ())
        ~cwd path

(* ---------- canonicalize ---------- *)

type canonicalize_facts = {
  dunce_canonicalize : string -> (string, io_error) result;
  symlink_metadata_is_symlink : string -> bool;
      (* false on any metadata error, as upstream's
         let-Ok-else-false ancestor probe *)
}

let canonicalize facts path = facts.dunce_canonicalize path

(* should_preserve_logical_path: some ancestor is a symlink
   whose parent and grandparent both exist -- a top-level
   alias (/tmp) never preserves, a nested link does. *)
let should_preserve_logical_path facts logical =
  List.exists
    (fun ancestor ->
      facts.symlink_metadata_is_symlink ancestor
      &&
      match Home.path_parent ancestor with
      | Some parent -> Home.path_parent parent <> None
      | None -> false)
    (Home.path_ancestors logical)

let canonicalize_preserving_symlinks ~convention ~home ~cwd facts
    path =
  match from_absolute_path ~convention ~home ~cwd path with
  | Error err -> Error err
  | Ok logical -> (
      let preserve = should_preserve_logical_path facts logical in
      match facts.dunce_canonicalize path with
      | Ok canonical when preserve && canonical <> logical ->
          Ok logical
      | Ok canonical -> Ok canonical
      | Error _ -> Ok logical)

let canonicalize_existing_preserving_symlinks ~convention ~home
    ~cwd facts path =
  match from_absolute_path ~convention ~home ~cwd path with
  | Error err -> Error err
  | Ok logical -> (
      match facts.dunce_canonicalize path with
      | Error err -> Error err
      | Ok canonical ->
          if
            should_preserve_logical_path facts logical
            && canonical <> logical
          then Ok logical
          else Ok canonical)

(* ---------- test_support ---------- *)

(* test_path_buf: Unix-style absolute test path; on Windows
   /tmp/example maps to C:\tmp\example (empty segments drop). *)
let test_path_buf ~convention unix_path =
  match convention with
  | PathEnv.Posix -> unix_path
  | PathEnv.Windows ->
      let segments =
        List.filter
          (fun segment -> segment <> "")
          (String.split_on_char '/' unix_path)
      in
      "C:\\" ^ String.concat "\\" segments

(* PathExt::abs: checked construction, expect wording. *)
let test_abs ~convention ~home path =
  match from_absolute_path_checked ~convention ~home path with
  | Ok resolved -> resolved
  | Error _ -> failwith "path should already be absolute"

let absolute_path_remaining_long_tail =
  [ "dunce::canonicalize Windows verbatim stripping and \
     dirs::home_dir platform arms stay platform capture";
    "serde deserializer plumbing (non-string values) stays \
     with the serde surface; the string decision is here" ]
