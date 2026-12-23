(* Linux sandbox mount satellites: fd mounts, WSLg identity, exec
   util, bazel bwrap candidate, inner-exe pinning, daemon mount
   aliases, helper mount snapshot/verification, credential-file
   projection validation, credential command-env carrier.

   Upstream: codex-rs/linux-sandbox/src/{fd_mount,wslg,exec_util,
   bazel_bwrap,inner_exe,daemon_mounts,helper_mounts,
   credential_file,credential_file_env}.rs,
   codex-rs/sandboxing/src/linux_credential_files.rs (path_allowed,
   valid_source, sealed_file, stderr_matches, prepare validation
   wording). Baseline: openai/codex HEAD 52baeae.

   STUB(credential_file.rs Projection::apply): the private tmpfs
   tree rebuild over BwrapArgs.mounts needs the bwrap planner's
   mount list binding (codex_bwrap filesystem_plan); validation,
   refusal wording, procfs verification and descriptor restriction
   are transcribed here, the tree splice is registered.
   STUB(helper_mounts.rs HelperMounts::prepare): plan creation via
   create_filesystem_plan + LinuxSandboxCommand parse binding;
   snapshot construction from a mount list, digest, expected-mount
   JSON and verification are transcribed.
   STUB(linux_credential_files.rs prepare): async proxy extraction
   (network-proxy track) and tokio launch relay; the synchronous
   validation sequence and wording are transcribed.
   ococ reuse: C stub shape from ococ lib/spawn_stubs.c (see
   sandbox_stubs.c); sha256 below is a fresh transcription of the
   sha2 crate's digest use (helper_mounts/bundled_bwrap), ococ's
   push_crypto carries opencode semantics and is not reused
   (CONTRACT section 6). *)

open Codex_sandbox_policy

external fd_is_open : int -> bool = "caml_codex_fd_is_open"
external fcntl_getfd : int -> int = "caml_codex_fcntl_getfd"
external fcntl_setfd : int -> int -> unit = "caml_codex_fcntl_setfd"
external fcntl_getfl : int -> int = "caml_codex_fcntl_getfl"
external get_seals : int -> int = "caml_codex_get_seals"
external sealed_memfd : string -> string -> int = "caml_codex_sealed_memfd"
external close_range_cloexec : unit -> unit = "caml_codex_close_range_cloexec"
external disable_process_dumping : unit -> unit
  = "caml_codex_disable_process_dumping"
external open_path_nofollow : string -> int = "caml_codex_open_path_nofollow"
external statx_mount : string -> string = "caml_codex_statx_mount"
external lstat_identity : string -> string = "caml_codex_lstat_identity"

let fd_cloexec = 1 (* FD_CLOEXEC *)
let seal_seal = 0x0001
let seal_shrink = 0x0002
let seal_grow = 0x0004
let seal_write = 0x0008

type identity = {
  dev_major : int;
  dev_minor : int;
  rdev_major : int;
  rdev_minor : int;
  kind : char; (* f d l p c b s ? *)
  nlink : int;
  mode : int;
  size : int;
  ctime : int;
  ctime_nsec : int;
  ino : int;
}

let identity_of_path path =
  match String.split_on_char ' ' (lstat_identity path) with
  | [ dmaj; dmin; rmaj; rmin; kind; nlink; mode; size; ctime; cnsec; ino ] ->
      { dev_major = int_of_string dmaj;
        dev_minor = int_of_string dmin;
        rdev_major = int_of_string rmaj;
        rdev_minor = int_of_string rmin;
        kind = kind.[0];
        nlink = int_of_string nlink;
        mode = int_of_string mode;
        size = int_of_string size;
        ctime = int_of_string ctime;
        ctime_nsec = int_of_string cnsec;
        ino = int_of_string ino }
  | _ -> failwith "lstat_identity: malformed stub reply"

let identity_device id = Printf.sprintf "%d:%d" id.dev_major id.dev_minor
let same_identity a b =
  a.dev_major = b.dev_major && a.dev_minor = b.dev_minor && a.ino = b.ino

(* ---- sha256 (sha2 crate digest, FIPS 180-4) ---- *)

let sha256_hex data =
  let k =
    [| 0x428a2f98; 0x71374491; 0xb5c0fbcf; 0xe9b5dba5; 0x3956c25b;
       0x59f111f1; 0x923f82a4; 0xab1c5ed5; 0xd807aa98; 0x12835b01;
       0x243185be; 0x550c7dc3; 0x72be5d74; 0x80deb1fe; 0x9bdc06a7;
       0xc19bf174; 0xe49b69c1; 0xefbe4786; 0x0fc19dc6; 0x240ca1cc;
       0x2de92c6f; 0x4a7484aa; 0x5cb0a9dc; 0x76f988da; 0x983e5152;
       0xa831c66d; 0xb00327c8; 0xbf597fc7; 0xc6e00bf3; 0xd5a79147;
       0x06ca6351; 0x14292967; 0x27b70a85; 0x2e1b2138; 0x4d2c6dfc;
       0x53380d13; 0x650a7354; 0x766a0abb; 0x81c2c92e; 0x92722c85;
       0xa2bfe8a1; 0xa81a664b; 0xc24b8b70; 0xc76c51a3; 0xd192e819;
       0xd6990624; 0xf40e3585; 0x106aa070; 0x19a4c116; 0x1e376c08;
       0x2748774c; 0x34b0bcb5; 0x391c0cb3; 0x4ed8aa4a; 0x5b9cca4f;
       0x682e6ff3; 0x748f82ee; 0x78a5636f; 0x84c87814; 0x8cc70208;
       0x90befffa; 0xa4506ceb; 0xbef9a3f7; 0xc67178f2 |]
  in
  let h =
    [| 0x6a09e667; 0xbb67ae85; 0x3c6ef372; 0xa54ff53a; 0x510e527f;
       0x9b05688c; 0x1f83d9ab; 0x5be0cd19 |]
  in
  let ( +: ) a b = (a + b) land 0xffffffff in
  let rotr x n = (x lsr n) lor ((x lsl (32 - n)) land 0xffffffff) in
  let len = String.length data in
  let padded_len = ((len + 9 + 63) / 64) * 64 in
  let msg = Bytes.make padded_len '\000' in
  Bytes.blit_string data 0 msg 0 len;
  Bytes.set msg len '\x80';
  let bitlen = len * 8 in
  for i = 0 to 7 do
    Bytes.set msg (padded_len - 1 - i)
      (Char.chr ((bitlen lsr (8 * i)) land 0xff))
  done;
  let w = Array.make 64 0 in
  for block = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = block * 64 + i * 4 in
      w.(i) <-
        (Char.code (Bytes.get msg o) lsl 24)
        lor (Char.code (Bytes.get msg (o + 1)) lsl 16)
        lor (Char.code (Bytes.get msg (o + 2)) lsl 8)
        lor Char.code (Bytes.get msg (o + 3))
    done;
    for i = 16 to 63 do
      let s0 = rotr w.(i - 15) 7 lxor rotr w.(i - 15) 18 lxor (w.(i - 15) lsr 3) in
      let s1 = rotr w.(i - 2) 17 lxor rotr w.(i - 2) 19 lxor (w.(i - 2) lsr 10) in
      w.(i) <- w.(i - 16) +: s0 +: w.(i - 7) +: s1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 63 do
      let s1 = rotr !e 6 lxor rotr !e 11 lxor rotr !e 25 in
      let ch = (!e land !f) lxor (lnot !e land !g) in
      let t1 = !hh +: s1 +: ch +: k.(i) +: w.(i) in
      let s0 = rotr !a 2 lxor rotr !a 13 lxor rotr !a 22 in
      let maj = (!a land !b) lor (!a land !c) lor (!b land !c) in
      let t2 = s0 +: maj in
      hh := !g; g := !f; f := !e; e := !d +: t1;
      d := !c; c := !b; b := !a; a := t1 +: t2
    done;
    h.(0) <- h.(0) +: !a; h.(1) <- h.(1) +: !b;
    h.(2) <- h.(2) +: !c; h.(3) <- h.(3) +: !d;
    h.(4) <- h.(4) +: !e; h.(5) <- h.(5) +: !f;
    h.(6) <- h.(6) +: !g; h.(7) <- h.(7) +: !hh
  done;
  String.concat "" (Array.to_list (Array.map (Printf.sprintf "%08x") h))

let sha256_bytes_hex_of_hex hex =
  (* digest of the raw digest bytes, as Sha256::digest chaining *)
  let raw = Bytes.create (String.length hex / 2) in
  for i = 0 to Bytes.length raw - 1 do
    Bytes.set raw i
      (Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
  done;
  sha256_hex (Bytes.to_string raw)

(* ---- exec_util.rs ---- *)

(* argv_to_cstrings panic wording (NUL in an argv entry). *)
let argv_to_cstrings argv =
  List.iter
    (fun arg ->
      if String.contains arg '\000' then
        failwith
          (Printf.sprintf
             "failed to convert argv to CString: nul byte found in provided data at position: %d"
             (String.index arg '\000')))
    argv;
  argv

(* clear_cloexec with upstream panic wording. *)
let clear_cloexec fd =
  let flags = fcntl_getfd fd in
  if flags < 0 then
    failwith
      (Printf.sprintf
         "failed to read fd flags for preserved bubblewrap file descriptor %d: %s"
         fd
         (Unix.error_message Unix.EBADF));
  let cleared = flags land lnot fd_cloexec in
  if cleared <> flags then
    try fcntl_setfd fd cleared
    with Unix.Unix_error (e, _, _) ->
      failwith
        (Printf.sprintf
           "failed to clear CLOEXEC for preserved bubblewrap file descriptor %d: %s"
           fd (Unix.error_message e))

let make_files_inheritable fds = List.iter clear_cloexec fds

(* ---- fd_mount.rs ---- *)

(* take_attachment: confirm live, claim ownership, set CLOEXEC.
   The launcher transfers each distinct descriptor exactly once
   across bubblewrap. *)
let take_attachment descriptor =
  let flags = fcntl_getfd descriptor in
  if flags < 0 then Error (Unix.error_message Unix.EBADF)
  else
    try
      fcntl_setfd descriptor (flags lor fd_cloexec);
      Ok descriptor
    with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* verify_fd_mounts: authenticate descriptor-backed mounts before
   sandboxed code can inherit them. Error wording verbatim;
   closing immediately prevents a writable host directory
   descriptor from reaching bridge workers or the command. *)
let verify_fd_mounts mounts =
  let claimed = ref [] in
  let rec go = function
    | [] -> Ok ()
    | mount :: rest -> (
        match String.index_opt mount ':' with
        | None ->
            Error
              (Printf.sprintf
                 "descriptor-backed mount must contain FD:DEST: %S" mount)
        | Some i -> (
            let descriptor_text = String.sub mount 0 i in
            let destination =
              String.sub mount (i + 1) (String.length mount - i - 1)
            in
            match int_of_string_opt descriptor_text with
            | None ->
                Error
                  (Printf.sprintf
                     "descriptor-backed mount has an invalid descriptor: %S"
                     mount)
            | Some descriptor ->
                if descriptor <= 2 then
                  Error
                    (Printf.sprintf
                       "descriptor-backed mount cannot use a standard descriptor: %d"
                       descriptor)
                else if List.mem descriptor !claimed then
                  Error
                    (Printf.sprintf
                       "descriptor-backed mount reuses descriptor %d"
                       descriptor)
                else begin
                  claimed := descriptor :: !claimed;
                  match take_attachment descriptor with
                  | Error e -> Error e
                  | Ok fd ->
                      let result =
                        if not (is_absolute destination) then
                          Error
                            (Printf.sprintf
                               "descriptor-backed mount destination must be absolute: %s"
                               destination)
                        else
                          try
                            let descriptor_meta =
                              identity_of_path
                                (Printf.sprintf "/proc/self/fd/%d" fd)
                            in
                            let destination_meta =
                              identity_of_path destination
                            in
                            if not (same_identity descriptor_meta destination_meta)
                            then
                              Error
                                (Printf.sprintf
                                   "descriptor-backed mount does not match its destination: %s"
                                   destination)
                            else Ok ()
                          with Unix.Unix_error (e, _, _) ->
                            Error (Unix.error_message e)
                      in
                      Unix.close (Obj.magic fd : Unix.file_descr);
                      match result with Error e -> Error e | Ok () -> go rest
                end))
  in
  go mounts

(* ---- wslg.rs ---- *)

(* mount_identity: (device, root) for [path] in mountinfo text;
   ambiguous duplicates are an error, wording verbatim. *)
let mount_identity mountinfo path =
  let identities =
    String.split_on_char '\n' mountinfo
    |> List.filter_map (fun line ->
           match
             List.filter (fun s -> s <> "") (String.split_on_char ' ' line)
           with
           | _id :: _parent :: device :: root :: mountpoint :: _
             when mountpoint = path ->
               Some (device, root)
           | _ -> None)
  in
  match identities with
  | [] -> Ok None
  | first :: rest ->
      if List.exists (fun other -> other <> first) rest then
        Error "mount identity is ambiguous"
      else Ok (Some first)

let read_file_string path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let s = really_input_string ic len in
  close_in ic;
  s

(* is_duplicate_root: identify WSLg's duplicate root without
   relying on filtered environment variables or kernel branding.
   An unrelated directory at the same path is left untouched. *)
let wslg_is_duplicate_root path =
  match
    (try Ok (Unix.lstat path)
     with Unix.Unix_error (e, _, _) -> Error e)
  with
  | Ok st ->
      let root = Unix.stat "/" in
      Ok
        (st.Unix.st_kind = Unix.S_DIR && st.Unix.st_dev = root.Unix.st_dev
         && st.Unix.st_ino = root.Unix.st_ino)
  | Error (Unix.ENOENT | Unix.ENOTDIR) -> Ok false
  | Error _ -> (
      (* Mount metadata remains readable when an ancestor is not
         searchable. If neither observation is available, fail
         rather than guess that an inaccessible duplicate can
         safely remain in the sandbox. *)
      try
        let mountinfo = read_file_string "/proc/self/mountinfo" in
        match mount_identity mountinfo "/" with
        | Error e -> Error e
        | Ok None -> Error "root mount identity is unavailable"
        | Ok (Some root) -> (
            match mount_identity mountinfo path with
            | Error e -> Error e
            | Ok identity -> Ok (identity = Some root))
      with Sys_error e -> Error e)

(* ensure_supported_path: explicit alias paths are rejected before
   building the restricted filesystem. Wording verbatim (the
   satellite constant in codex_linux_sandbox predates this and is
   superseded). *)
let wslg_ensure_supported_path path =
  let alias = Codex_bwrap.wslg_distro_root in
  let resolved_under_alias =
    try path_starts_with (Unix.realpath path) alias with _ -> false
  in
  if path_starts_with path alias || resolved_under_alias then
    Error
      (Printf.sprintf
         "restricted sandboxes do not support paths under %s: %s; use the corresponding path under the primary filesystem root instead"
         alias path)
  else Ok ()

(* ---- bazel_bwrap.rs (debug builds only upstream) ---- *)

let bazel_bwrap_env_var = "CARGO_BIN_EXE_bwrap"

let bazel_runfiles_env_present env =
  env "RUNFILES_DIR" <> None || env "TEST_SRCDIR" <> None
  || env "RUNFILES_MANIFEST_FILE" <> None

let bazel_resolve_runfile logical_path ~cwd env =
  let logical_paths =
    match env "TEST_WORKSPACE" with
    | Some workspace when workspace <> "" ->
        [ logical_path; workspace ^ "/" ^ logical_path ]
    | _ -> [ logical_path ]
  in
  let from_roots =
    List.fold_left
      (fun found root_env ->
        match (found, env root_env) with
        | Some _, _ -> found
        | None, None -> None
        | None, Some root ->
            let root = if is_absolute root then root else join cwd root in
            List.find_map
              (fun logical ->
                let candidate = join root logical in
                if path_exists candidate then Some candidate else None)
              logical_paths)
      None [ "RUNFILES_DIR"; "TEST_SRCDIR" ]
  in
  match from_roots with
  | Some _ as found -> found
  | None -> (
      match env "RUNFILES_MANIFEST_FILE" with
      | None -> None
      | Some manifest -> (
          let manifest =
            if is_absolute manifest then manifest else join cwd manifest
          in
          try
            read_file_string manifest
            |> String.split_on_char '\n'
            |> List.find_map (fun line ->
                   match String.index_opt line ' ' with
                   | None -> None
                   | Some i ->
                       let key = String.sub line 0 i in
                       let value =
                         String.sub line (i + 1) (String.length line - i - 1)
                       in
                       if List.mem key logical_paths then
                         Some (if is_absolute value then value else join cwd value)
                       else None)
          with Sys_error _ -> None))

(* candidate: None in release builds / outside Bazel runfiles.
   [debug_assertions] and [bazel_package] mirror the cfg/option_env
   gates. *)
let bazel_bwrap_candidate ~debug_assertions ~bazel_package ~cwd env =
  if (not debug_assertions) || not bazel_package
     || not (bazel_runfiles_env_present env)
  then None
  else
    match env bazel_bwrap_env_var with
    | None -> None
    | Some raw ->
        if is_absolute raw then Some raw
        else bazel_resolve_runfile raw ~cwd env

(* ---- inner_exe.rs ---- *)

type proc_access = Proc_fresh | Proc_inherited | Proc_hidden

(* pin_if_visible decision + argv splice: use the running
   executable if its fd will be reachable inside the mounts.
   A bind carries host submounts and masks along with procfs, so
   Inherited requires the fd path to resolve to the same object. *)
let inner_exe_pin_args ~proc_access ~fd ~fd_path_identity ~exe_identity args =
  match proc_access with
  | Proc_hidden -> Ok (args, false)
  | Proc_fresh | Proc_inherited -> (
      let rec find_separator i = function
        | [] -> None
        | "--" :: _ -> Some i
        | _ :: rest -> find_separator (i + 1) rest
      in
      match find_separator 0 args with
      | None -> Error "missing inner command"
      | Some separator ->
          let use_fd =
            match proc_access with
            | Proc_fresh -> true
            | Proc_hidden -> false
            | Proc_inherited -> (
                match (fd_path_identity, exe_identity) with
                | Some a, Some b -> same_identity a b
                | _ -> false)
          in
          if not use_fd then Ok (args, false)
          else
            let fd_path = Printf.sprintf "/proc/self/fd/%d" fd in
            let inner_flag = Printf.sprintf "--inner-exe-fd=%d" fd in
            let args =
              List.mapi
                (fun i arg -> if i = separator + 1 then fd_path else arg)
                args
            in
            let rec insert i = function
              | [] -> [ inner_flag ]
              | x :: rest ->
                  if i = separator + 2 then inner_flag :: x :: rest
                  else x :: insert (i + 1) rest
            in
            Ok (insert 0 args, true))

(* ---- daemon_mounts.rs: check_mounts (pure mount-table walk) ---- *)

type socket_filesystem = Btrfs | Other_filesystem

let daemon_mounts_invalid =
  "cannot establish app-server socket mount isolation"

(* mount_path: decode mountinfo octal escapes; must be absolute. *)
let mount_path encoded =
  let buf = Buffer.create (String.length encoded) in
  let rec go i =
    if i >= String.length encoded then Ok (Buffer.contents buf)
    else if encoded.[i] = '\\' then
      if i + 3 >= String.length encoded then
        Error "invalid mountinfo path escape"
      else
        match String.sub encoded (i + 1) 3 with
        | "040" -> Buffer.add_char buf ' '; go (i + 4)
        | "011" -> Buffer.add_char buf '\t'; go (i + 4)
        | "012" -> Buffer.add_char buf '\n'; go (i + 4)
        | "134" -> Buffer.add_char buf '\\'; go (i + 4)
        | _ -> Error "invalid mountinfo path escape"
    else begin
      Buffer.add_char buf encoded.[i];
      go (i + 1)
    end
  in
  match go 0 with
  | Error e -> Error e
  | Ok path ->
      if is_absolute path then Ok path
      else Error "mountinfo path is not absolute"

type mount_entry = {
  id : string;
  parent : string;
  device : string;
  root : string option; (* decoded, only on the socket filesystem *)
  destination : string;
}

let strip_prefix path prefix =
  if path = prefix then Some ""
  else if path_starts_with path prefix then
    let skip = String.length prefix + if prefix = "/" then 0 else 1 in
    Some (String.sub path skip (String.length path - skip))
  else None

let join_relative root relative =
  if relative = "" then root else join root relative

(* check_mounts: complete alias discovery over a mountinfo
   snapshot. Only the pure mount-table walk can be reused. *)
let daemon_check_mounts ~directory ~device ~filesystem ~mount_id ~mountinfo
    ~masked_root =
  let parse_lines =
    String.split_on_char '\n' mountinfo
    |> List.filter (fun line -> line <> "")
    |> List.fold_left
         (fun acc line ->
           match acc with
           | Error e -> Error e
           | Ok entries -> (
               let fields = String.split_on_char ' ' line in
               match fields with
               | id :: parent :: mount_device :: root :: destination :: rest ->
                   let rec fs_type = function
                     | "-" :: ty :: _ -> Some ty
                     | _ :: tl -> fs_type tl
                     | [] -> None
                   in
                   (match (mount_path destination, fs_type rest) with
                    | Ok destination, Some ty ->
                        Ok
                          ((id, parent, mount_device, root, destination, ty)
                           :: entries)
                    | _ -> Error daemon_mounts_invalid)
               | _ -> Error daemon_mounts_invalid))
         (Ok [])
  in
  match parse_lines with
  | Error e -> Error e
  | Ok raw_rev -> (
      let raw = List.rev raw_rev in
      let selected =
        match mount_id with
        | None -> Ok None
        | Some wanted -> (
            let matching =
              List.filter (fun (id, _, _, _, _, _) -> id = wanted) raw
            in
            match matching with
            | [ ((_, _, mount_device, _, _, mount_fs) as entry) ] ->
                if
                  mount_device <> device
                  && not (filesystem = Btrfs && mount_fs = "btrfs")
                then Error daemon_mounts_invalid
                else Ok (Some entry)
            | _ -> Error daemon_mounts_invalid)
      in
      match selected with
      | Error e -> Error e
      | Ok selected_entry -> (
          (* Btrfs reports a per-subvolume st_dev, while mountinfo
             uses the superblock device. Only the verified
             descriptor's mount ID can authorize that mismatch.
             Retain both device identities when looking for
             aliases. *)
          let mount_device =
            match selected_entry with
            | Some (_, _, d, _, _, _) -> d
            | None -> device
          in
          let mounts_result =
            List.fold_left
              (fun acc (id, parent, candidate_device, root, destination, _) ->
                match acc with
                | Error e -> Error e
                | Ok entries ->
                    if candidate_device = device
                       || candidate_device = mount_device
                    then
                      match mount_path root with
                      | Ok root ->
                          Ok
                            ({ id; parent; device = candidate_device;
                               root = Some root; destination }
                             :: entries)
                      | Error e -> Error e
                    else
                      Ok
                        ({ id; parent; device = candidate_device;
                           root = None; destination }
                         :: entries))
              (Ok []) raw
          in
          match mounts_result with
          | Error e -> Error e
          | Ok mounts_rev -> (
              let mounts = List.rev mounts_rev in
              let location_result =
                match (mount_id, selected_entry) with
                | Some wanted, Some (sid, _, _, _, sdestination, _) -> (
                    let selected_mount =
                      List.find (fun m -> m.id = sid) mounts
                    in
                    match
                      ( selected_mount.root,
                        strip_prefix directory sdestination )
                    with
                    | Some root, Some relative ->
                        (* Follow the selected branch towards the
                           namespace root. Sibling mounts below this
                           branch are hidden; mounts above it cover
                           it. *)
                        let rec walk current visible_child visited =
                          match current with
                          | None -> Ok ()
                          | Some m ->
                              if List.mem m.id visited then
                                Error daemon_mounts_invalid
                              else if
                                List.exists
                                  (fun child ->
                                    child.id <> m.id
                                    && child.parent = m.id
                                    && path_starts_with directory
                                         child.destination
                                    && not
                                         (match visible_child with
                                          | Some visible ->
                                              path_starts_with
                                                child.destination visible
                                          | None -> false))
                                  mounts
                              then Error daemon_mounts_invalid
                              else if m.id = m.parent then Ok ()
                              else
                                walk
                                  (List.find_opt
                                     (fun p -> p.id = m.parent)
                                     mounts)
                                  (Some m.destination) (m.id :: visited)
                        in
                        (match walk (Some selected_mount) None [] with
                         | Error e -> Error e
                         | Ok () ->
                             Ok
                               ( join_relative root relative,
                                 Some (wanted, sdestination) ))
                    | _ -> Error daemon_mounts_invalid)
                | _ ->
                    (* Without a mount ID, require every possible
                       containing mount to agree on the backing
                       location, and do not assume any aliases are
                       hidden. *)
                    let locations =
                      List.filter_map
                        (fun m ->
                          match (m.root, strip_prefix directory m.destination)
                          with
                          | Some root, Some relative ->
                              Some (join_relative root relative)
                          | _ -> None)
                        mounts
                      |> List.sort_uniq String.compare
                    in
                    (match locations with
                     | [ location ] -> Ok (location, None)
                     | _ -> Error daemon_mounts_invalid)
              in
              match location_result with
              | Error e -> Error e
              | Ok (location, containing_mount) ->
                  let mask_paths = ref [ directory ] in
                  let rec scan = function
                    | [] -> Ok (List.sort_uniq String.compare !mask_paths)
                    | m :: rest ->
                        (* Nested mounts can introduce another
                           filesystem (or an individual socket)
                           under the mask. *)
                        let nested =
                          m.destination <> directory
                          && path_starts_with m.destination directory
                        in
                        let alias =
                          match m.root with
                          | None -> None
                          | Some root -> (
                              match strip_prefix location root with
                              | Some relative ->
                                  Some
                                    ( join_relative m.destination relative,
                                      relative <> "" )
                              | None ->
                                  if path_starts_with root location then
                                    Some (m.destination, false)
                                  else None)
                        in
                        let exposed_alias =
                          match alias with
                          | None -> None
                          | Some (path, can_mask) ->
                              (* An ancestor's path beneath this
                                 mount is hidden by it. *)
                              let hidden =
                                match containing_mount with
                                | Some (cm_id, cm_dest) ->
                                    m.id <> cm_id
                                    && path_starts_with cm_dest m.destination
                                    && path_starts_with path cm_dest
                                | None -> false
                              in
                              if
                                path_starts_with path directory
                                || (match masked_root with
                                    | Some root ->
                                        path_starts_with path root
                                    | None -> false)
                                || hidden
                              then None
                              else Some (path, can_mask)
                        in
                        if
                          nested
                          || (match exposed_alias with
                              | Some (_, can_mask) -> not can_mask
                              | None -> false)
                        then
                          Error
                            (Printf.sprintf
                               "app-server socket directory has an unsupported host mount at %s; remove the bind-mount alias or nested mount before starting the sandbox"
                               m.destination)
                        else begin
                          (match exposed_alias with
                           | Some (path, _) ->
                               (* An alias of an ancestor exposes
                                  the whole directory, so apply the
                                  same mask there. *)
                               mask_paths := path :: !mask_paths
                           | None -> ());
                          scan rest
                        end
                  in
                  scan mounts)))

(* has_single_mount_path: use the file's mount identity for its own
   path or a missing child of a pinned directory. [mount_id] is
   read from /proc/self/fdinfo/<fd> (mnt_id:) upstream, falling
   back to statx MNT_ID. *)
let fdinfo_mount_id fd =
  try
    read_file_string (Printf.sprintf "/proc/self/fdinfo/%d" fd)
    |> String.split_on_char '\n'
    |> List.find_map (fun line ->
           let prefix = "mnt_id:" in
           if
             String.length line > String.length prefix
             && String.sub line 0 (String.length prefix) = prefix
           then
             int_of_string_opt
               (String.trim
                  (String.sub line (String.length prefix)
                     (String.length line - String.length prefix)))
           else None)
  with Sys_error _ -> None

(* ---- helper_mounts.rs ---- *)

type expected_mount =
  | Bind of { dev : string; ino : int; read_only : bool }
  | File_mask
  | Tmpfs of { permissions : int option; read_only : bool }
  | Proc

(* ExpectedMount serde shape (externally tagged). *)
let expected_mount_to_json = function
  | Bind { dev; ino; read_only } ->
      Printf.sprintf "{\"Bind\":{\"dev\":%s,\"ino\":%d,\"read_only\":%b}}"
        dev ino read_only
  | File_mask -> "\"FileMask\""
  | Tmpfs { permissions; read_only } ->
      Printf.sprintf "{\"Tmpfs\":{\"permissions\":%s,\"read_only\":%b}}"
        (match permissions with
         | Some mode -> string_of_int mode
         | None -> "null")
        read_only
  | Proc -> "\"Proc\""

let checks_to_json checks =
  let esc s =
    let buf = Buffer.create (String.length s) in
    String.iter
      (fun c ->
        match c with
        | '"' -> Buffer.add_string buf "\\\""
        | '\\' -> Buffer.add_string buf "\\\\"
        | c -> Buffer.add_char buf c)
      s;
    Buffer.contents buf
  in
  "{"
  ^ String.concat ","
      (List.map
         (fun (path, expected) ->
           Printf.sprintf "\"%s\":%s" (esc path)
             (expected_mount_to_json expected))
         checks)
  ^ "}"

type mount_target = {
  resolved : string;
  dev : string;
  ino : int;
  masked_change : (int * int) option;
  file_mask_parent : (string * int) option;
}

type mount_snapshot = {
  mountinfo : string; (* DaemonMasks raw bytes, serde-skipped *)
  operations : string; (* sha256 hex of serialized mounts *)
  checks : (string * expected_mount) list;
  targets : (string * mount_target) list;
}

(* MountSnapshot::digest: sha256( sha256(mountinfo) || json(self) )
   where json carries operations/checks/targets in field order. *)
let mount_snapshot_digest snapshot =
  let targets_json =
    "{"
    ^ String.concat ","
        (List.map
           (fun (path, t) ->
             Printf.sprintf
               "\"%s\":{\"resolved\":\"%s\",\"dev\":%s,\"ino\":%d,\"masked_change\":%s%s}"
               path t.resolved t.dev t.ino
               (match t.masked_change with
                | Some (ctime, nsec) ->
                    Printf.sprintf "[%d,%d]" ctime nsec
                | None -> "null")
               (match t.file_mask_parent with
                | Some (dev, ino) ->
                    Printf.sprintf ",\"file_mask_parent\":[%s,%d]" dev ino
                | None -> ""))
           snapshot.targets)
    ^ "}"
  in
  let operations_json =
    (* [u8; 32] serializes as a JSON number array *)
    let nums =
      List.init 32 (fun i ->
          string_of_int
            (int_of_string ("0x" ^ String.sub snapshot.operations (2 * i) 2)))
    in
    "[" ^ String.concat "," nums ^ "]"
  in
  let body =
    Printf.sprintf "{\"operations\":%s,\"checks\":%s,\"targets\":%s}"
      operations_json (checks_to_json snapshot.checks) targets_json
  in
  let inner_raw =
    let hex = sha256_hex snapshot.mountinfo in
    let raw = Bytes.create 32 in
    for i = 0 to 31 do
      Bytes.set raw i
        (Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
    done;
    Bytes.to_string raw
  in
  sha256_hex (inner_raw ^ body)

(* configure_launch: bind both launcher and child verification to
   the same snapshot at startup. *)
let helper_configure_launch snapshot command =
  let digest = mount_snapshot_digest snapshot in
  let flag = Printf.sprintf "--expected-helper-mounts=%s" digest in
  let command =
    match command with
    | [] -> [ flag ]
    | program :: rest -> program :: flag :: rest
  in
  (command, checks_to_json snapshot.checks)

(* MountSnapshot::from_plan over the planner's mount list.
   The launch supervisor must remove temporary host entries on
   exit, so synthetic targets refuse reuse (caller passes the
   count). Non-UTF-8 paths use one-shot helpers upstream; strings
   here are bytes. *)
let mount_snapshot_from_plan ~mountinfo ~synthetic_mount_targets mounts =
  if synthetic_mount_targets <> [] then None
  else
    let operations =
      (* operation order, modes, paths and source identities, never
         process-local descriptor numbers *)
      mounts
      |> List.map (fun (m : Codex_bwrap.mount) ->
             let op_text =
               match m.op with
               | Codex_bwrap.Read (Codex_bwrap.Path p) -> "Read:" ^ p
               | Codex_bwrap.Read (Codex_bwrap.Fd _) -> "Read:fd"
               | Codex_bwrap.Write (Codex_bwrap.Path p) -> "Write:" ^ p
               | Codex_bwrap.Write (Codex_bwrap.Fd _) -> "Write:fd"
               | Codex_bwrap.Shared_memory -> "SharedMemory"
               | Codex_bwrap.File_mask -> "FileMask"
               | Codex_bwrap.Empty_file -> "EmptyFile"
               | Codex_bwrap.Read_only_bytes _ -> "ReadOnlyBytes"
               | Codex_bwrap.Data (_, mode) ->
                   Printf.sprintf "Data:%d" mode
               | Codex_bwrap.Tmpfs mode ->
                   Printf.sprintf "Tmpfs:%s"
                     (match mode with Some m -> string_of_int m | None -> "null")
               | Codex_bwrap.Dir mode ->
                   Printf.sprintf "Dir:%s"
                     (match mode with Some m -> string_of_int m | None -> "null")
               | Codex_bwrap.Remount_read_only -> "RemountReadOnly"
               | Codex_bwrap.Symlink target -> "Symlink:" ^ target
               | Codex_bwrap.Dev -> "Dev"
               | Codex_bwrap.Proc -> "Proc"
             in
             m.dest ^ "=" ^ op_text)
      |> String.concat "\n" |> sha256_hex
    in
    let targets = ref [] in
    let checks = ref [] in
    let failed = ref false in
    List.iter
      (fun (m : Codex_bwrap.mount) ->
        if not !failed then
          try
            let resolved = Unix.realpath m.dest in
            let meta = identity_of_path resolved in
            let dev = identity_device meta in
            let target =
              match List.assoc_opt m.dest !targets with
              | Some t ->
                  if t.resolved <> resolved || t.dev <> dev || t.ino <> meta.ino
                  then failed := true;
                  t
              | None ->
                  let t =
                    { resolved; dev; ino = meta.ino; masked_change = None;
                      file_mask_parent = None }
                  in
                  targets := (m.dest, t) :: !targets;
                  t
            in
            let target =
              if
                m.op = Codex_bwrap.File_mask
                || (match m.op with Codex_bwrap.Tmpfs _ -> m.dest <> "/" | _ -> false)
              then
                { target with
                  masked_change = Some (meta.ctime, meta.ctime_nsec) }
              else target
            in
            targets :=
              (m.dest, target)
              :: List.filter (fun (p, _) -> p <> m.dest) !targets;
            let expected =
              match m.op with
              | Codex_bwrap.Read source ->
                  let bound =
                    match source with
                    | Codex_bwrap.Path p -> identity_of_path p
                    | Codex_bwrap.Fd fd ->
                        identity_of_path
                          (Printf.sprintf "/proc/self/fd/%d"
                             (Obj.magic fd : int))
                  in
                  if not (same_identity bound meta) then failed := true;
                  Some
                    (Bind { dev = target.dev; ino = target.ino; read_only = true })
              | Codex_bwrap.File_mask ->
                  (* Moving a directory containing another hard link
                     into place preserves the file's inode and
                     ctime. Track the parent identity without
                     invalidating the helper on unrelated sibling
                     writes. *)
                  let parent =
                    identity_of_path (Filename.dirname target.resolved)
                  in
                  targets :=
                    ( m.dest,
                      { target with
                        file_mask_parent =
                          Some (identity_device parent, parent.ino) } )
                    :: List.filter (fun (p, _) -> p <> m.dest) !targets;
                  Some File_mask
              | Codex_bwrap.Tmpfs _ | Codex_bwrap.Dev ->
                  Some
                    (Tmpfs
                       { permissions = Codex_bwrap.op_mode m.op;
                         read_only = false })
              | Codex_bwrap.Proc -> Some Proc
              | Codex_bwrap.Remount_read_only -> (
                  match List.assoc_opt m.dest !checks with
                  | Some (Tmpfs t) ->
                      checks :=
                        (m.dest, Tmpfs { t with read_only = true })
                        :: List.filter (fun (p, _) -> p <> m.dest) !checks;
                      None
                  | _ ->
                      failed := true;
                      None)
              | Codex_bwrap.Dir None -> None
              | Codex_bwrap.Write _ | Codex_bwrap.Shared_memory
              | Codex_bwrap.Empty_file | Codex_bwrap.Dir (Some _)
              | Codex_bwrap.Symlink _ | Codex_bwrap.Read_only_bytes _
              | Codex_bwrap.Data _ ->
                  failed := true;
                  None
            in
            match expected with
            | Some expected ->
                checks :=
                  (m.dest, expected)
                  :: List.filter (fun (p, _) -> p <> m.dest) !checks
            | None -> ()
          with _ -> failed := true)
      mounts;
    if !failed then None
    else
      Some
        { mountinfo;
          operations;
          checks = List.sort (fun (a, _) (b, _) -> String.compare a b) !checks;
          targets =
            List.sort (fun (a, _) (b, _) -> String.compare a b) !targets }

type statx_mount_info = {
  mnt_id : int;
  mount_root : bool;
  mode : int;
  size : int;
  dev_major : int;
  dev_minor : int;
  ino : int;
  fstype : int;
  rdonly : bool;
}

let statx_mount_info path =
  match String.split_on_char ' ' (statx_mount path) with
  | [ mnt_id; root; mode; size; dmaj; dmin; ino; fstype; rdonly ] ->
      { mnt_id = int_of_string mnt_id;
        mount_root = root = "1";
        mode = int_of_string mode;
        size = int_of_string size;
        dev_major = int_of_string dmaj;
        dev_minor = int_of_string dmin;
        ino = int_of_string ino;
        fstype = int_of_string fstype;
        rdonly = rdonly = "1" }
  | _ -> failwith "statx_mount: malformed stub reply"

let tmpfs_magic = 0x01021994
let proc_super_magic = 0x9fa0

(* mount_id(): mount IDs are local to this helper's namespace. *)
let verified_mount_id info =
  if info.mnt_id < 0 || not info.mount_root then
    Error "cannot verify filesystem helper mount root"
  else Ok info.mnt_id

(* VerifiedMounts::verify over decoded checks: check the actual
   bind sources and masks after Bubblewrap has mounted them. *)
let verified_mounts_verify checks =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (path, expected) :: rest -> (
        try
          let info = statx_mount_info path in
          let matches =
            match expected with
            | Bind { dev; ino; read_only } ->
                Printf.sprintf "%d:%d" info.dev_major info.dev_minor = dev
                && info.ino = ino && ((not read_only) || info.rdonly)
            | File_mask ->
                info.mode land 0o170000 = 0o100000 && info.size = 0
                && info.mode land 0o777 = 0 && info.rdonly
            | Tmpfs { permissions; read_only } ->
                info.fstype = tmpfs_magic
                && (match permissions with
                    | None -> true
                    | Some mode -> info.mode land 0o777 = mode)
                && ((not read_only) || info.rdonly)
            | Proc -> info.fstype = proc_super_magic
          in
          if not matches then Error "unexpected filesystem helper mount"
          else
            match verified_mount_id info with
            | Error e -> Error e
            | Ok mnt_id -> go ((path, mnt_id) :: acc) rest
        with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e))
  in
  go [] checks

(* VerifiedMounts::recheck: check every mount attachment before
   dispatch, including nested masks. *)
let verified_mounts_recheck mounts =
  let rec go = function
    | [] -> Ok ()
    | (path, expected) :: rest -> (
        try
          let info = statx_mount_info path in
          match verified_mount_id info with
          | Error e -> Error e
          | Ok mnt_id ->
              if mnt_id <> expected then
                Error "filesystem helper mount moved"
              else go rest
        with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e))
  in
  go mounts

(* ---- linux_credential_files.rs validation ---- *)

let credential_max_file_bytes = 1024 * 1024
let credential_max_files = 64

(* valid_source *)
let credential_valid_source identity =
  identity.kind = 'f' && identity.nlink = 1

let ancestors_of path =
  let rec go p acc =
    let parent = Filename.dirname p in
    if parent = p then p :: acc else go parent (p :: acc)
  in
  go path []

(* path_allowed: canonical, read-only, no writable ancestor, not
   glob-denied. [resolve_access]/[can_write] are the protocol
   policy's local-path resolution; [denied] is the glob matcher. *)
let credential_path_allowed path ~resolve_access ~can_write ~denied =
  is_absolute path
  && (not (path_starts_with path "/proc"))
  && (not (path_starts_with path "/dev"))
  && (try Unix.realpath path = path with _ -> false)
  && resolve_access path = Codex_sandbox_integrity.Read
  && not (List.exists can_write (ancestors_of path))
  && not
       (match denied with
        | Some matcher ->
            Codex_sandbox_integrity.is_local_path_read_denied matcher path
        | None -> false)

(* sealed_file: memfd "codex-sandbox", seals, reopen for an
   independent offset. Returns the reopened fd. *)
let sealed_file bytes =
  let fd = sealed_memfd "codex-sandbox" bytes in
  let reopened =
    Unix.openfile (Printf.sprintf "/proc/self/fd/%d" fd) [ Unix.O_RDONLY ] 0
  in
  Unix.close (Obj.magic fd : Unix.file_descr);
  (Obj.magic reopened : int)

(* stderr_matches: check all configured paths before launch
   diagnostics can reach stderr. *)
let credential_stderr_matches paths =
  try
    let stderr = identity_of_path "/proc/self/fd/2" in
    Ok
      (stderr.kind = 'f'
       && List.exists
            (fun path ->
              try same_identity stderr (identity_of_path path)
              with _ -> false)
            paths)
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* prepare() synchronous validation wording, in upstream order.
   Returns the per-file helper args (--credential-file-path /
   -source-fd / -masked-fd triples) for already-pinned files. *)
let credential_prepare_args ~sandbox_is_linux_seccomp ~arg0_present
    ~has_managed_network files =
  if not (sandbox_is_linux_seccomp && arg0_present) then
    Error "missing Linux helper"
  else if List.length files > credential_max_files then
    Error "too many credential files"
  else if not has_managed_network then
    Error "credential files require a managed network proxy"
  else
    let rec go acc = function
      | [] -> Ok (List.concat (List.rev acc))
      | (path, url_prefixes, source_fd, masked_fd) :: rest ->
          if url_prefixes = [] then
            Error "credential files require an HTTPS destination"
          else
            go
              ([ "--credential-file-path"; path;
                 "--credential-file-source-fd"; string_of_int source_fd;
                 "--credential-file-masked-fd"; string_of_int masked_fd ]
               :: acc)
              rest
    in
    go [] files

(* ---- credential_file.rs ---- *)

let credential_file_max_entries = 512

let credential_refuse reason = Error reason

(* restrict_descriptors: keep any unrelated inherited descriptors
   private from the workload, including through /proc/1/fd. Only
   bwrap's explicit inputs are made inheritable again. *)
let credential_restrict_descriptors () =
  disable_process_dumping ();
  close_range_cloexec ()

(* verify_procfs: a host procfs mounted at another name can expose
   host roots and descriptors even when /proc itself was replaced.
   Check the namespace after all binds. [mountinfo] and [proc_dev]
   are injectable for the pure core; wording verbatim. *)
let credential_verify_procfs_text ~pid ~proc_self_target ~proc_device
    ~mountinfo =
  if pid <> 1 || proc_self_target <> "1" then
    credential_refuse "credential files require fresh PID and proc namespaces"
  else
    let rec go = function
      | [] -> Ok ()
      | line :: rest ->
          if line = "" then go rest
          else
            let fields = String.split_on_char ' ' line in
            (match fields with
             | _ :: _ :: device :: _ ->
                 let rec kind = function
                   | "-" :: ty :: _ -> Some ty
                   | _ :: tl -> kind tl
                   | [] -> None
                 in
                 (match kind fields with
                  | None -> credential_refuse "invalid mount information"
                  | Some ty ->
                      if ty = "proc" && device <> proc_device then
                        credential_refuse
                          "another PID namespace's procfs is exposed"
                      else go rest)
             | _ -> credential_refuse "invalid mount information")
    in
    go (String.split_on_char '\n' mountinfo)

let credential_verify_procfs () =
  credential_restrict_descriptors ();
  let proc_self_target =
    try Unix.readlink "/proc/self" with _ -> ""
  in
  let proc_device =
    let id = identity_of_path "/proc" in
    identity_device id
  in
  credential_verify_procfs_text ~pid:(Unix.getpid ())
    ~proc_self_target ~proc_device
    ~mountinfo:(read_file_string "/proc/self/mountinfo")

(* Projection::prepare descriptor/shape validation (the filesystem
   identity checks need the policy binding; refusal wording
   verbatim). *)
let credential_projection_validate_shape ~paths ~sources ~replacements =
  let descriptors = sources @ replacements in
  let distinct = List.sort_uniq compare descriptors in
  if
    paths = []
    || List.length paths <> List.length sources
    || List.length paths <> List.length replacements
    || List.length paths > credential_file_max_entries
    || List.length distinct <> List.length paths * 2
    || List.exists (fun fd -> fd <= 2 || not (fd_is_open fd)) descriptors
  then credential_refuse "invalid credential file descriptors"
  else Ok ()

(* Standard descriptors must be fifo / /dev/null / tty for the
   projection (checked before restrict_descriptors). *)
let credential_stdio_supported () =
  let rec go fd =
    if fd > 2 then Ok ()
    else
      try
        let meta = identity_of_path (Printf.sprintf "/proc/self/fd/%d" fd) in
        let supported =
          meta.kind = 'p'
          || (meta.kind = 'c'
              && ((meta.rdev_major = 1 && meta.rdev_minor = 3)
                  || Unix.isatty (Obj.magic fd : Unix.file_descr)))
        in
        if supported then go (fd + 1)
        else
          credential_refuse
            "unsupported standard descriptor for credential projection"
      with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
  in
  go 0

(* Sealed replacement check: distinct sealed read-only contents. *)
let credential_masked_valid ~masked_fd ~source_identity =
  try
    let meta = identity_of_path (Printf.sprintf "/proc/self/fd/%d" masked_fd) in
    let required = seal_write lor seal_shrink lor seal_grow in
    let seals = get_seals masked_fd in
    let accmode = fcntl_getfl masked_fd land 0o3 in
    Ok
      (meta.kind = 'f' && seals land required = required && accmode = 0
       && not (same_identity meta source_identity))
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* ---- credential_file_env.rs ---- *)

let credential_env_max_bytes = 2 * 1024 * 1024
let proxy_attribution_token_env_key = "CODEX_NETWORK_PROXY_ATTRIBUTION"

(* claim: verify the inherited descriptor before taking ownership;
   required seals WRITE|GROW|SHRINK|SEAL; then CLOEXEC. *)
let credential_env_claim fd =
  if fd <= 2 then Error "invalid command environment descriptor"
  else if fcntl_getfd fd < 0 then Error (Unix.error_message Unix.EBADF)
  else
    let required = seal_write lor seal_grow lor seal_shrink lor seal_seal in
    let seals = get_seals fd in
    if seals land required <> required then
      Error "unsealed command environment"
    else
      try
        fcntl_setfd fd (fcntl_getfd fd lor fd_cloexec);
        Ok fd
      with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* read() entry validation: no empty/=//NUL keys, no NUL values, no
   proxy env keys smuggled through the carrier. [proxy_env_keys]
   is network-proxy's PROXY_ENV_KEYS (codex_linux_proxy_extra). *)
let credential_env_validate_entries ~proxy_env_keys entries =
  if
    List.exists
      (fun (key, value) ->
        key = "" || String.contains key '=' || String.contains key '\000'
        || String.contains value '\000' || List.mem key proxy_env_keys)
      entries
  then Error "invalid protected command environment entry"
  else Ok entries

let credential_env_check_size len =
  if len > credential_env_max_bytes then
    Error "protected command environment exceeds limit"
  else Ok ()

(* exec() environment merge: carry the post-netns proxy environment.
   The host-side attribution token has already been consumed by the
   trusted bridge and must never be restored from the command map. *)
let credential_env_exec_env ~command_env ~current_env ~proxy_env_keys =
  command_env
  @ List.filter
      (fun (key, _) ->
        key <> proxy_attribution_token_env_key
        && List.mem key proxy_env_keys)
      current_env

let credential_env_exec_panic error =
  Printf.sprintf "failed to execute protected command: %s" error

(* ---- bundled_bwrap.rs ---- *)

let sha256_hex_len = 64
let bundled_bwrap_max_bytes = 8 * 1024 * 1024
let bundled_bwrap_digest_failure_exit_code = 8

let parse_sha256_hex raw =
  if String.length raw <> sha256_hex_len then
    Error
      (Printf.sprintf "expected %d hex characters, got %d" sha256_hex_len
         (String.length raw))
  else
    let rec go i =
      if i >= 32 then Ok raw
      else
        let pair = String.sub raw (2 * i) 2 in
        match int_of_string_opt ("0x" ^ pair) with
        | Some _ -> go (i + 1)
        | None ->
            Error
              (Printf.sprintf
                 "invalid hex byte at offset %d: invalid digit found in string"
                 (2 * i))
    in
    go 0

(* expected_sha256: compile-time CODEX_BWRAP_SHA256; the all-zero
   digest means unset. *)
let expected_sha256_of_raw = function
  | None -> Ok None
  | Some raw -> (
      match parse_sha256_hex raw with
      | Error e -> Error (Printf.sprintf "invalid CODEX_BWRAP_SHA256 value: %s" e)
      | Ok digest ->
          if digest = String.make sha256_hex_len '0' then Ok None
          else Ok (Some (String.lowercase_ascii digest)))

(* verify_digest over already-read bytes (the streaming reader is
   the caller's; wording verbatim). *)
let verify_bundled_digest ~expected ~path contents =
  match expected with
  | None -> Ok ()
  | Some expected ->
      let actual = sha256_hex contents in
      if actual = expected then Ok ()
      else
        Error
          (Printf.sprintf
             "bundled bubblewrap digest mismatch for %s: expected sha256:%s, got sha256:%s"
             path expected actual)

let is_executable_file path =
  try
    let st = Unix.stat path in
    st.Unix.st_kind = Unix.S_REG && st.Unix.st_perm land 0o111 <> 0
  with _ -> false

let legacy_bundled_candidates exe bazel_candidate =
  let exe_dir = Filename.dirname exe in
  if exe_dir = exe then []
  else
    [ join (join exe_dir "codex-resources") "bwrap" ]
    @ (let parent = Filename.dirname exe_dir in
       if parent = exe_dir then []
       else [ join (join parent "codex-resources") "bwrap" ])
    @ [ join exe_dir "bwrap" ]
    @ (match bazel_candidate with Some path -> [ path ] | None -> [])

let find_legacy_bundled_bwrap exe bazel_candidate =
  List.find_opt is_executable_file
    (legacy_bundled_candidates exe bazel_candidate)

(* find_program: install-context resource first, then legacy. *)
let find_bundled_bwrap ~install_context_resource ~exe ~bazel_candidate =
  match install_context_resource with
  | Some path when is_executable_file path -> Some path
  | _ -> find_legacy_bundled_bwrap exe bazel_candidate

(* prepare_bundled_bwrap source validation wording. *)
let bundled_source_validate path =
  try
    let st = Unix.stat path in
    if st.Unix.st_kind <> Unix.S_REG then
      Error "invalid bundled bubblewrap file"
    else Ok path
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* seal_bundled_bwrap: keep the installed bwrap open across an
   upgrade. On the first enabled launch, copy the retained file,
   seal the copy, and verify its digest. The source may grow after
   the size check; reads are bounded to the inspected size.
   STUB(bundled_bwrap.rs): RLIMIT_FSIZE unsupported-after-auth and
   MFD_EXEC memfd flag (sealed_memfd stub has no EXEC variant). *)
let seal_bundled_bwrap ~source_fd ~path ~expected =
  match expected with
  | None -> Error "unsupported"
  | Some expected -> (
      try
        let size =
          (Unix.fstat (Obj.magic source_fd : Unix.file_descr)).Unix.st_size
        in
        if size > bundled_bwrap_max_bytes then
          Error "bundled bwrap exceeds 8 MiB"
        else begin
          (* Check execution permission on the same inode whose
             bytes we are about to copy. *)
          Unix.access (Printf.sprintf "/proc/self/fd/%d" source_fd)
            [ Unix.X_OK ];
          let ic =
            Unix.in_channel_of_descr
              (Unix.openfile
                 (Printf.sprintf "/proc/self/fd/%d" source_fd)
                 [ Unix.O_RDONLY ] 0)
          in
          let contents = really_input_string ic size in
          close_in ic;
          match verify_bundled_digest ~expected:(Some expected) ~path contents with
          | Error e -> Error e
          | Ok () ->
              let image = sealed_memfd "codex-bwrap" contents in
              (* Reopen read-only with an independent offset and
                 release the writable handle. *)
              let file =
                Unix.openfile
                  (Printf.sprintf "/proc/self/fd/%d" image)
                  [ Unix.O_RDONLY ] 0
              in
              Unix.close (Obj.magic image : Unix.file_descr);
              Ok (Obj.magic file : int)
        end
      with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e))

(* BundledBwrapLauncher::exec / exec_file panic wording + fd path. *)
let bundled_exec_fd_path fd = Printf.sprintf "/proc/self/fd/%d" fd

let bundled_open_panic path error =
  Printf.sprintf "failed to open bundled bubblewrap %s: %s" path error

let bundled_exec_panic fd_path error =
  Printf.sprintf "failed to exec bundled bubblewrap via %s: %s" fd_path
    error

(* ---- launcher.rs ---- *)

type system_bwrap_capabilities = {
  supports_argv0 : bool;
  supports_perms : bool;
  supports_fd_binds : bool;
}

type system_bwrap_launcher = {
  program : string;
  supports_argv0 : bool;
  supports_fd_binds : bool;
}

(* system_bwrap_capabilities from --help text: bubblewrap added
   --argv0 in v0.9.0; older distro packages reject it, so use the
   system binary's no-argv0 compatibility path in that case. *)
let system_bwrap_capabilities_of_help ~stdout ~stderr =
  let contains text needle =
    let n = String.length needle and m = String.length text in
    let rec find i =
      i + n <= m && (String.sub text i n = needle || find (i + 1))
    in
    n = 0 || find 0
  in
  let has flag = contains stdout flag || contains stderr flag in
  if not (has "--as-pid-1") then None
  else
    Some
      { supports_argv0 = has "--argv0";
        supports_perms = has "--perms";
        supports_fd_binds = has "--bind-fd" && has "--ro-bind-fd" }

let system_bwrap_launcher_of_capabilities program capabilities =
  if not (is_file program) then None
  else
    match capabilities with
    | Some { supports_argv0; supports_perms = true; supports_fd_binds } ->
        Some { program; supports_argv0; supports_fd_binds }
    | _ -> None

type bubblewrap_launcher =
  | System_launcher of system_bwrap_launcher
  | Bundled_launcher of string
  | Sealed_launcher of int
  | Unavailable_launcher

type fd_mount_support = Allow_legacy | Require_native

(* initialize_bwrap_launcher selection (OnceLock caching is the
   caller's; panic/exit wording verbatim). *)
let select_bwrap_launcher ~system_candidate ~require_system ~bundled_fd
    ~require_sealed_bundle ~bundled_bwrap_rejected ~fd_mounts
    ~bundled_program =
  match system_candidate with
  | Some launcher
    when launcher.supports_fd_binds || fd_mounts = Allow_legacy ->
      Ok (System_launcher launcher)
  | _ ->
      if require_system then
        Error
          "transparent TCP requires a supported distro bubblewrap on PATH"
      else if require_sealed_bundle then
        match bundled_fd with
        | Some fd -> Ok (Sealed_launcher fd)
        | None ->
            if bundled_bwrap_rejected then
              Error "bundled bubblewrap digest mismatch"
            else
              Error
                "no supported system bubblewrap and no verified sealed copy of bundled bubblewrap"
      else
        match bundled_program with
        | Some program -> Ok (Bundled_launcher program)
        | None ->
            if fd_mounts = Require_native then
              Error
                "credential projection requires bubblewrap with native descriptor mounts"
            else Ok Unavailable_launcher

let preferred_bwrap_supports_argv0 = function
  | System_launcher launcher -> launcher.supports_argv0
  | Bundled_launcher _ | Sealed_launcher _ | Unavailable_launcher -> true

let bwrap_native_fd_binds = function
  | System_launcher launcher -> launcher.supports_fd_binds
  | Bundled_launcher _ | Sealed_launcher _ | Unavailable_launcher -> true

let bwrap_unavailable_panic =
  "bubblewrap is unavailable: no system bwrap was found on PATH and no bundled codex-resources/bwrap binary was found next to the Codex executable"

let bwrap_launcher_uninitialized_panic =
  "bubblewrap launcher must be initialized with the command's permissions"

(* exec_bwrap: --as-pid-1 goes right after argv[0] when the plan
   unshares the pid namespace (before the separator only). *)
let insert_as_pid_1 argv =
  let rec before_separator = function
    | [] | "--" :: _ -> false
    | "--unshare-pid" :: _ -> true
    | _ :: rest -> before_separator rest
  in
  if before_separator argv then
    match argv with
    | [] -> argv
    | program :: rest -> program :: "--as-pid-1" :: rest
  else argv

(* insert_mount_verification: verification flags belong to the
   trusted Codex stage, never the user command. *)
let insert_mount_verification argv verification_args =
  let rec find_separator i = function
    | [] -> None
    | "--" :: _ -> Some i
    | _ :: rest -> find_separator (i + 1) rest
  in
  match find_separator 0 argv with
  | None -> Error "bubblewrap argv is missing the command separator '--'"
  | Some separator ->
      let inner_command = separator + 1 in
      if inner_command >= List.length argv then
        Error "bubblewrap argv is missing the inner command after '--'"
      else
        let after_inner =
          List.filteri (fun i _ -> i > inner_command) argv
        in
        let rec trusted_stage = function
          | [] | "--" :: _ -> false
          | "--apply-seccomp-then-exec" :: _ -> true
          | _ :: rest -> trusted_stage rest
        in
        if not (trusted_stage after_inner) then
          Error
            "descriptor-backed mounts require the trusted inner sandbox stage"
        else
          Ok
            (List.concat
               (List.mapi
                  (fun i arg ->
                    if i = inner_command then arg :: verification_args
                    else [ arg ])
                  argv))

let system_bwrap_exec_panic program error =
  Printf.sprintf "failed to exec system bubblewrap %s: %s" program error
