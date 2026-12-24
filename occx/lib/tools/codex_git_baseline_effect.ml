(* Live git baseline effect (fix round 11 / pass 12).
   Upstream: git-utils/src/baseline.rs
   reset_git_repository / ensure_git_baseline_repository /
   diff_since_latest_init (+ baseline_recovery_tests.rs),
   executed for real: the .codex-baseline lock, discard /
   init / write-tree / commit / version-marker order and
   the bounded walk are Codex_git_apply_baseline_body's
   decisions; objects are written as loose git objects
   (SHA-1 via Codex_utils_text_body, zlib via
   Codex_deflate_miniz_body deflate + adler32) in the
   layout gix init WithWorktree creates, the index is
   written by the real git binary exactly as upstream
   does (read-tree --reset HEAD with pinned relative
   env), HEAD entries / blobs are read back through git
   plumbing (ls-tree / cat-file, core.useReplaceRefs=
   false per baseline_open_options), and the unified
   diff renders through the similar-crate transcription
   in Codex_diff_regex_quote_body at context radius 3.
   A baseline written here is readable by upstream gix
   and vice versa: same version marker, commit message,
   signature shape and tree/blob object bytes.
   ococ overlap: ococ lib/repository.ml / snapshot code
   is opencode-shaped; registered, not replaced. *)

module Body = Codex_git_apply_baseline_body
module Git_body = Codex_git_utils_body
module Git = Codex_git_process_effect
module Text = Codex_utils_text_body
module Deflate = Codex_deflate_miniz_body
module Diff = Codex_diff_regex_quote_body

external flock_exclusive : Unix.file_descr -> unit
  = "codex_flock_exclusive"

type error = string

let join = Filename.concat

let mkdir_p path =
  let rec go dir =
    if dir = "" || dir = "." || Sys.file_exists dir then ()
    else begin
      go (Filename.dirname dir);
      try Unix.mkdir dir 0o777
      with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go path

let remove_tree path =
  let rec go path =
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> go (join path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Unix.unlink path
  in
  go path

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file_bounded path cap =
  let ic = open_in_bin path in
  let buf = Buffer.create 8192 in
  let chunk = Bytes.create 8192 in
  let rec go () =
    if Buffer.length buf > cap then ()
    else
      let read = input ic chunk 0 (Bytes.length chunk) in
      if read > 0 then begin
        Buffer.add_subbytes buf chunk 0 read;
        go ()
      end
  in
  go ();
  close_in ic;
  Buffer.contents buf

(* with_baseline_lock: create root, canonicalize, control
   dirs create-or-existing-real-dir (canonicalize must
   equal the dir itself, so a symlinked control dir is
   rejected), HEAD in the control dir is an error, then
   flock the lock file for the whole operation. *)
let with_baseline_lock root operation =
  try
    mkdir_p root;
    let root = Unix.realpath root in
    let control = Body.baseline_control_dir root in
    let gate dir =
      match
        (try
           Unix.mkdir dir 0o777;
           `Created
         with Unix.Unix_error (Unix.EEXIST, _, _) -> `Exists)
      with
      | `Created -> Ok ()
      | `Exists ->
          let is_dir =
            try
              (Unix.lstat dir).Unix.st_kind = Unix.S_DIR
            with _ -> false
          in
          if is_dir && Unix.realpath dir = dir then Ok ()
          else
            Error
              (Printf.sprintf
                 "baseline control directory %s is not a real \
                  directory"
                 dir)
    in
    (match gate (join root ".codex-baseline") with
     | Error e -> Error e
     | Ok () -> (
         match gate control with
         | Error e -> Error e
         | Ok () ->
             if Sys.file_exists (join control "HEAD") then
               Error Body.baseline_control_head_error
             else
               let fd =
                 Unix.openfile (Body.baseline_lock_file root)
                   [ Unix.O_RDWR; Unix.O_CREAT ] 0o666
               in
               let result =
                 try
                   flock_exclusive fd;
                   operation root
                 with
                 | Unix.Unix_error (err, _, _) ->
                     Error
                       (Body.baseline_lock_context ^ ": "
                       ^ Unix.error_message err)
                 | Sys_error message -> Error message
               in
               (try Unix.close fd with _ -> ());
               result))
  with
  | Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)
  | Sys_error message -> Error message

(* discard_baseline_path: a directory baseline is
   invalidated (version marker removed) before deletion,
   so an interrupted reset never leaves trusted partial
   metadata. *)
let discard_baseline_path path =
  match
    (try Some (Unix.lstat path) with _ -> None)
  with
  | None -> ()
  | Some stat -> (
      match stat.Unix.st_kind with
      | Unix.S_DIR ->
          (try
             Unix.unlink (join path Body.baseline_version_file)
           with _ -> ());
          remove_tree path
      | _ -> Unix.unlink path)

(* ---- loose git objects ---- *)

let adler32 data =
  let a = ref 1 and b = ref 0 in
  String.iter
    (fun c ->
      a := (!a + Char.code c) mod 65521;
      b := (!b + !a) mod 65521)
    data;
  (!b lsl 16) lor !a

let zlib_encode data =
  let buf = Buffer.create (String.length data + 64) in
  Buffer.add_string buf "\x78\x9c";
  Buffer.add_string buf (Deflate.deflate_default data);
  let adler = adler32 data in
  for i = 3 downto 0 do
    Buffer.add_char buf
      (Char.chr ((adler lsr (8 * i)) land 0xff))
  done;
  Buffer.contents buf

let hex_of_digest digest =
  let buf = Buffer.create 40 in
  String.iter
    (fun c ->
      Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  Buffer.contents buf

let object_digest kind contents =
  Text.sha1_digest
    (Printf.sprintf "%s %d\000" kind (String.length contents)
     ^ contents)

let blob_oid bytes = hex_of_digest (object_digest "blob" bytes)

let write_object git_dir kind contents =
  let digest = object_digest kind contents in
  let hex = hex_of_digest digest in
  let dir = join (join git_dir "objects") (String.sub hex 0 2) in
  let path = join dir (String.sub hex 2 38) in
  if not (Sys.file_exists path) then begin
    mkdir_p dir;
    let tmp = path ^ ".tmp" in
    write_file tmp
      (zlib_encode
         (Printf.sprintf "%s %d\000" kind
            (String.length contents)
          ^ contents));
    Unix.chmod tmp 0o444;
    (try Unix.rename tmp path
     with _ -> (try Unix.unlink tmp with _ -> ()))
  end;
  hex

(* gix init WithWorktree layout: HEAD on the default
   branch, objects/{info,pack}, refs/{heads,tags}, and
   the core config gix writes. *)
let init_repository root =
  let git_dir = join root ".git" in
  mkdir_p (join git_dir "objects/info");
  mkdir_p (join git_dir "objects/pack");
  mkdir_p (join git_dir "refs/heads");
  mkdir_p (join git_dir "refs/tags");
  write_file (join git_dir "HEAD") "ref: refs/heads/master\n";
  write_file (join git_dir "config")
    "[core]\n\trepositoryformatversion = 0\n\tfilemode = \
     true\n\tbare = false\n\tlogallrefupdates = true\n";
  git_dir

(* read_baseline_file: metadata len over the cap excludes
   before reading; the read itself is capped at cap+1 so
   growth between stat and EOF is still bounded. *)
let read_baseline_file path =
  let stat = Unix.stat path in
  if stat.Unix.st_size > Body.max_baseline_file_bytes then None
  else
    let bytes =
      read_file_bounded path (Body.max_baseline_file_bytes + 1)
    in
    if String.length bytes > Body.max_baseline_file_bytes then
      None
    else
      Some
        ( bytes,
          Body.file_mode_of ~unix:true
            ~perm_bits:stat.Unix.st_perm )

let entry_kind_of path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR -> Body.Baseline_dir
  | Unix.S_REG -> Body.Baseline_file
  | Unix.S_LNK -> Body.Baseline_symlink
  | _ -> Body.Baseline_other

(* write_tree: recursive, .git skipped at every level,
   empty subtrees omitted, oversized files skipped,
   symlink blob = target bytes.  Entries sorted in git
   tree order (name, with '/' appended for trees). *)
let rec write_tree git_dir dir =
  let entries = ref [] in
  Array.iter
    (fun name ->
      let path = join dir name in
      match
        Body.baseline_walk_action ~name
          ~kind:(entry_kind_of path)
      with
      | `Skip | `Ignore -> ()
      | `Recurse ->
          let oid, empty = write_tree git_dir path in
          if not empty then
            entries :=
              (name, Body.Mode_tree, oid) :: !entries
      | `Read_bounded -> (
          match read_baseline_file path with
          | None -> ()
          | Some (bytes, mode) ->
              let oid = write_object git_dir "blob" bytes in
              entries := (name, mode, oid) :: !entries)
      | `Link_blob ->
          let target = Unix.readlink path in
          let oid = write_object git_dir "blob" target in
          entries := (name, Body.Mode_link, oid) :: !entries)
    (Sys.readdir dir);
  let sort_key (name, mode, _) =
    if mode = Body.Mode_tree then name ^ "/" else name
  in
  let entries =
    List.sort
      (fun a b -> String.compare (sort_key a) (sort_key b))
      !entries
  in
  let contents =
    let buf = Buffer.create 256 in
    List.iter
      (fun (name, mode, oid) ->
        let mode_text =
          match mode with
          | Body.Mode_tree -> "40000"
          | _ -> Body.mode_label mode
        in
        Buffer.add_string buf mode_text;
        Buffer.add_char buf ' ';
        Buffer.add_string buf name;
        Buffer.add_char buf '\000';
        for i = 0 to 19 do
          let byte =
            int_of_string
              ("0x" ^ String.sub oid (i * 2) 2)
          in
          Buffer.add_char buf (Char.chr byte)
        done)
      entries;
    Buffer.contents buf
  in
  (write_object git_dir "tree" contents, entries = [])

let commit_baseline git_dir tree_oid =
  let timestamp = int_of_float (Unix.time ()) in
  let signature =
    Printf.sprintf "%s <%s> %d +0000"
      Body.codex_signature_name Body.codex_signature_email
      timestamp
  in
  let contents =
    Printf.sprintf "tree %s\nauthor %s\ncommitter %s\n\n%s"
      tree_oid signature signature
      Body.baseline_commit_message
  in
  let oid = write_object git_dir "commit" contents in
  write_file (join git_dir "refs/heads/master") (oid ^ "\n");
  oid

(* write_index_from_head: the one place upstream shells
   out to git, with the relative env pins. *)
let write_index_from_head root =
  match
    Git.run_git ~cwd:root ~env:Body.write_index_env
      Body.write_index_argv
  with
  | Ok _ -> Ok ()
  | Error (Git_body.Git_command { stderr; _ }) -> Error stderr
  | Error (Git_body.Io message) -> Error message
  | Error _ -> Error "git read-tree failed"

let reset_sync root contents =
  let git_dir = join root ".git" in
  discard_baseline_path git_dir;
  let git_dir = init_repository root in
  let tree_oid =
    match contents with
    | Body.Baseline_empty -> write_object git_dir "tree" ""
    | Body.Baseline_current -> fst (write_tree git_dir root)
  in
  ignore (commit_baseline git_dir tree_oid);
  match write_index_from_head root with
  | Error e -> Error e
  | Ok () ->
      (* version marker last: an interrupted reset retries
         empty instead of trusting a partial snapshot *)
      write_file
        (join git_dir Body.baseline_version_file)
        Body.baseline_version;
      Ok ()

let reset_git_repository root =
  with_baseline_lock root (fun root ->
      reset_sync root Body.Baseline_current)

(* HEAD entries through git plumbing with replace refs
   disabled (baseline_open_options).  None when the repo
   does not open / HEAD does not resolve. *)
let head_file_entries root =
  let argv =
    [ "-c"; "core.useReplaceRefs=false"; "ls-tree"; "-r"; "-z";
      "HEAD" ]
  in
  let env =
    Git.scrubbed_env
      [ ("GIT_DIR", ".git"); ("GIT_WORK_TREE", ".") ]
  in
  match
    Git.spawn_git ~cwd:root ~env
      (Git_body.run_git_argv ~windows:false argv)
      ~timeout_secs:Git_body.git_command_timeout_secs
  with
  | Some { Git.status_code = Some 0; stdout; _ } ->
      let entries =
        String.split_on_char '\000' stdout
        |> List.filter (fun entry -> entry <> "")
        |> List.filter_map (fun entry ->
               (* "<mode> <type> <oid>\t<path>" *)
               match String.index_opt entry '\t' with
               | None -> None
               | Some tab -> (
                   let meta = String.sub entry 0 tab in
                   let path =
                     String.sub entry (tab + 1)
                       (String.length entry - tab - 1)
                   in
                   match String.split_on_char ' ' meta with
                   | [ mode; _kind; oid ] ->
                       let mode =
                         match mode with
                         | "100755" -> Body.Mode_blob_executable
                         | "120000" -> Body.Mode_link
                         | "160000" -> Body.Mode_commit
                         | _ -> Body.Mode_blob
                       in
                       Some (path, { Body.oid; mode })
                   | _ -> None))
      in
      Some entries
  | _ -> None

let ensure_sync root =
  let git_dir = join root ".git" in
  let git_dir_is_dir =
    try (Unix.lstat git_dir).Unix.st_kind = Unix.S_DIR
    with _ -> false
  in
  let version_contents =
    if git_dir_is_dir then
      try
        Some
          (read_file_bounded
             (join git_dir Body.baseline_version_file)
             (String.length Body.baseline_version))
      with _ -> None
    else None
  in
  (* common_dir == git_dir: no commondir redirect *)
  let common_is_git =
    not (Sys.file_exists (join git_dir "commondir"))
  in
  let head_entries_ok = head_file_entries root <> None in
  match
    Body.ensure_baseline_decision ~git_dir_is_dir
      ~version_contents ~repo_opens:head_entries_ok
      ~common_eq_git:common_is_git ~head_entries_ok
  with
  | `Keep -> Ok ()
  | `Reset_empty -> reset_sync root Body.Baseline_empty

let ensure_git_baseline_repository root =
  with_baseline_lock root ensure_sync

(* collect_current_entries: bounded walk; oversized
   files are excluded (and remembered), symlinks hash
   their target bytes, .git skipped at every level. *)
let collect_current_entries root =
  let entries = ref [] in
  let excluded = ref [] in
  let rec walk dir prefix =
    Array.iter
      (fun name ->
        let path = join dir name in
        let rel =
          if prefix = "" then name else prefix ^ "/" ^ name
        in
        match
          Body.baseline_walk_action ~name
            ~kind:(entry_kind_of path)
        with
        | `Skip | `Ignore -> ()
        | `Recurse -> walk path rel
        | `Read_bounded -> (
            match read_baseline_file path with
            | None -> excluded := rel :: !excluded
            | Some (bytes, mode) ->
                entries :=
                  (rel, { Body.oid = blob_oid bytes; mode })
                  :: !entries)
        | `Link_blob ->
            let target = Unix.readlink path in
            entries :=
              ( rel,
                { Body.oid = blob_oid target;
                  mode = Body.Mode_link } )
              :: !entries)
      (Sys.readdir dir)
  in
  walk root "";
  ( List.sort
      (fun (a, _) (b, _) -> String.compare a b)
      !entries,
    !excluded )

let read_head_blob root entry =
  let env =
    Git.scrubbed_env
      [ ("GIT_DIR", ".git"); ("GIT_WORK_TREE", ".") ]
  in
  let run args =
    Git.spawn_git ~cwd:root ~env
      (Git_body.run_git_argv ~windows:false
         ("-c" :: "core.useReplaceRefs=false" :: args))
      ~timeout_secs:Git_body.git_command_timeout_secs
  in
  match run [ "cat-file"; "-s"; entry.Body.oid ] with
  | Some { Git.status_code = Some 0; stdout; _ } -> (
      match int_of_string_opt (String.trim stdout) with
      | Some size when size > Body.max_baseline_file_bytes ->
          Error Body.baseline_blob_too_large_error
      | _ -> (
          match run [ "cat-file"; "blob"; entry.Body.oid ] with
          | Some { Git.status_code = Some 0; stdout; _ } ->
              Ok stdout
          | _ ->
              Error
                (Printf.sprintf "read HEAD blob %s failed"
                   entry.Body.oid)))
  | _ ->
      Error
        (Printf.sprintf "read HEAD blob %s failed" entry.Body.oid)

let read_current_file_bytes root rel =
  let path = join root rel in
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_LNK -> Ok (Unix.readlink path)
  | _ -> (
      match read_baseline_file path with
      | Some (bytes, _) -> Ok bytes
      | None -> Error Body.baseline_grew_error)

(* String::from_utf8_lossy: invalid sequences become one
   U+FFFD per maximal invalid subsequence. *)
let utf8_lossy text =
  let buf = Buffer.create (String.length text) in
  let len = String.length text in
  let rec go i =
    if i < len then
      let c = Char.code text.[i] in
      if c < 0x80 then begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
      else
        let extra, min_code, code0 =
          if c land 0xE0 = 0xC0 then (1, 0x80, c land 0x1F)
          else if c land 0xF0 = 0xE0 then (2, 0x800, c land 0x0F)
          else if c land 0xF8 = 0xF0 then (3, 0x10000, c land 0x07)
          else (-1, 0, 0)
        in
        let rec cont j code =
          if j > extra then Some code
          else if i + j >= len then None
          else
            let cc = Char.code text.[i + j] in
            if cc land 0xC0 <> 0x80 then None
            else cont (j + 1) ((code lsl 6) lor (cc land 0x3F))
        in
        (match if extra < 0 then None else cont 1 code0 with
         | Some code
           when code >= min_code && code <= 0x10FFFF
                && not (code >= 0xD800 && code <= 0xDFFF) ->
             Buffer.add_substring buf text i (extra + 1);
             go (i + extra + 1)
         | _ ->
             Buffer.add_string buf "\xef\xbf\xbd";
             go (i + 1))
  in
  go 0;
  Buffer.contents buf

let render_change_diff root ~head ~current change =
  let old_entry = List.assoc_opt change.Body.path head in
  let new_entry = List.assoc_opt change.Body.path current in
  match (old_entry, new_entry) with
  | None, None -> Ok ""
  | _ -> (
      let old_bytes =
        match old_entry with
        | None -> Ok None
        | Some entry ->
            Result.map Option.some (read_head_blob root entry)
      in
      let new_bytes =
        match new_entry with
        | None -> Ok None
        | Some _ ->
            Result.map Option.some
              (read_current_file_bytes root change.Body.path)
      in
      match (old_bytes, new_bytes) with
      | Error e, _ | _, Error e -> Error e
      | Ok old_bytes, Ok new_bytes ->
          let old_text =
            utf8_lossy (Option.value old_bytes ~default:"")
          in
          let new_text =
            utf8_lossy (Option.value new_bytes ~default:"")
          in
          let section =
            Body.render_change_header ~path:change.Body.path
              ~old_entry ~new_entry
          in
          let diff =
            Diff.unified_diff_render
              ~context:Body.baseline_diff_context_radius
              (Diff.text_diff_from_lines old_text new_text)
          in
          let header =
            Printf.sprintf "--- %s\n+++ %s\n"
              (Body.baseline_old_header ~path:change.Body.path
                 ~has_old:(old_bytes <> None))
              (Body.baseline_new_header ~path:change.Body.path
                 ~has_new:(new_bytes <> None))
          in
          Ok
            (Body.ensure_trailing_newline
               (section ^ header ^ diff)))

let diff_since_latest_init root =
  with_baseline_lock root (fun root ->
      match ensure_sync root with
      | Error e -> Error e
      | Ok () -> (
          match head_file_entries root with
          | None -> Error "load HEAD tree id"
          | Some head ->
              let current, excluded =
                collect_current_entries root
              in
              let head, current =
                if
                  Body.baseline_diff_reset_needed ~excluded
                    ~head_paths:(List.map fst head)
                then
                  (* inputs grew past the cap after the
                     baseline was prepared: reset empty so
                     everything eligible shows as added *)
                  match reset_sync root Body.Baseline_empty with
                  | Ok () -> ([], current)
                  | Error _ -> (head, current)
                else (head, current)
              in
              let changes =
                Body.diff_entries ~head ~current
              in
              let rec render acc = function
                | [] -> Ok (String.concat "" (List.rev acc))
                | change :: rest -> (
                    match
                      render_change_diff root ~head ~current
                        change
                    with
                    | Ok section -> render (section :: acc) rest
                    | Error e -> Error e)
              in
              (match render [] changes with
               | Error e -> Error e
               | Ok unified_diff ->
                   Ok { Body.changes; unified_diff })))
