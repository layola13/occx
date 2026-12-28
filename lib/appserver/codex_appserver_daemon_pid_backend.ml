(* Daemon pid backend execution (T8 appserver, differential
   fix round 5): the executable body behind
   app-server-daemon/src/backend/{mod,pid,pid_start,
   pid_identity,stderr_log}.rs and managed_install.rs path
   resolution.  Earlier rounds transcribed these as folds
   (codex_appserver_daemon_lifecycle_settings,
   codex_appserver_daemon_install_update_machinery); the
   lifecycle driver ran a simplified pid file (plain integer
   under app-server-control/) that neither oracle nor a
   restarted occx could read back.  This module runs the
   upstream shapes:

   - package_root: packages/app-server-daemon when its
     current selection or daemon pid files exist, else
     packages/standalone for legacy selections/logs, else
     the dedicated root (managed_install::package_root).
   - managed_codex_bin: current/bin/codex (packaged) vs
     current/codex (legacy) resolution.
   - pid files in $CODEX_HOME/app-server-daemon/: daemon.pid
     + daemon-updater.pid, or legacy app-server.pid +
     app-server-updater.pid when the managed bin lives under
     packages/standalone (Daemon::from_environment /
     current_installation).
   - PidRecord JSON {pid, processStartTime,
     processIdentity?{bootId,startTicks}}; reservation via
     <pid>.pid.lock flock + empty pid file; stale records
     (dead pid, boot/start-tick mismatch, zombie) are
     refreshed away under the reservation lock.
   - start: reserve, spawn detached (setsid) with upstream
     argv (app-server [--remote-control] --listen unix://
     --analytics-default-enabled [-c features.x=bool...]
     [--managed-daemon when the bin supports it]) or the
     pid-update-loop argv, stderr to <name>.stderr.log
     (truncate, previous preserved), publish the record via
     <pid>.pid.tmp rename.
   - stop_with_grace: SIGTERM (process group for the update
     loop), force SIGKILL after the grace, bail after grace
     + 10s with the upstream wording; diagnostics events
     shutdown_requested/shutdown_forced.
   - diagnostics.rs records: {timestampMs, processPid,
     event|stage...} JSON lines to stderr when stderr is not
     a terminal (detached updater shape); never the error
     message itself, only fixed kind/osCode.
   - telemetry.rs child_failure classification of the stderr
     log tail (fixed labels only).

   executableIdentity (blake3 digest + path digest) is
   written into the pid record and read back for
   IfBinaryOrVersionChanged restart resolution.
   Windows arms are out of scope (unix host). *)

module J = Codex_json

(* ---------- diagnostics (diagnostics.rs) ---------- *)

let diagnostics_enabled () =
  try not (Unix.isatty Unix.stderr) with _ -> false

let emit_record fields =
  if diagnostics_enabled () then begin
    let record =
      J.Object
        ([
           ( "timestampMs",
             J.Number
               (Int64.to_string
                  (Int64.of_float (Unix.gettimeofday () *. 1000.0))) );
           ("processPid", J.int (Unix.getpid ()));
         ]
        @ fields)
    in
    try
      output_string stderr (J.to_string record ^ "\n");
      flush stderr
    with _ -> ()
  end

let diagnostic_event name details =
  emit_record [ ("event", J.String name); ("details", details) ]

let diagnostic_result stage started result =
  let elapsed_ms =
    int_of_float ((Unix.gettimeofday () -. started) *. 1000.0)
  in
  emit_record
    [
      ("stage", J.String stage);
      ( "outcome",
        J.String (match result with Ok _ -> "succeeded" | Error _ -> "failed") );
      ("elapsedMs", J.int elapsed_ms);
      ( "failure",
        match result with
        | Ok _ -> J.Null
        | Error _ ->
            J.Object
              [ ("kind", J.String "other"); ("osCode", J.Null) ] );
    ];
  result

(* ---------- telemetry child_failure (telemetry.rs) ---------- *)

let starts_with prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let ends_with suffix text =
  String.length text >= String.length suffix
  && String.sub text
       (String.length text - String.length suffix)
       (String.length suffix)
     = suffix

let child_failure stderr_text =
  let lines = String.split_on_char '\n' stderr_text in
  let rec scan = function
    | [] -> "unknown"
    | line :: rest -> (
        match
          if starts_with "Error: " line then
            Some (String.sub line 7 (String.length line - 7))
          else None
        with
        | Some message ->
            if
              starts_with
                "app-server control socket path exists and is not a \
                 socket: "
                message
              || starts_with
                   "app-server control socket is already in use at "
                   message
            then "socket_already_exists"
            else if
              starts_with "app-server socket directory " message
              || starts_with "socket parent must be " message
              || starts_with "socket directory " message
              || message = "untrusted socket directory"
            then "socket_setup"
            else if
              starts_with
                "failed to initialize sqlite state runtime " message
            then "sqlite"
            else if
              message
              = "remote control is disabled by managed requirements"
              || starts_with "error parsing -c overrides: " message
              || starts_with
                   "error loading default config after config error: "
                   message
              || starts_with "error loading otel config: " message
              || (starts_with
                    "exec-server protocol error: environment `"
                    message
                 && ends_with
                      "` must set exactly one of url or program"
                      message)
            then "configuration"
            else if message = "File exists" then "already_exists"
            else "unknown"
        | None ->
            if
              starts_with "thread 'codex-main' " line
              || starts_with "thread 'main' " line
            then "panic"
            else scan rest)
  in
  scan (List.rev lines)

(* ---------- paths (managed_install.rs, lib.rs) ---------- *)

let present path =
  match Unix.lstat path with
  | _ -> true
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> false
  | exception Unix.Unix_error _ -> true

let state_dir ~codex_home =
  Filename.concat codex_home "app-server-daemon"

let package_root ~codex_home =
  let dedicated =
    Filename.concat
      (Filename.concat codex_home "packages")
      "app-server-daemon"
  in
  let state = state_dir ~codex_home in
  if
    present (Filename.concat dedicated "current")
    || present (Filename.concat state "daemon.pid")
    || present (Filename.concat state "daemon-updater.pid")
  then dedicated
  else
    let standalone =
      Filename.concat
        (Filename.concat codex_home "packages")
        "standalone"
    in
    if
      present (Filename.concat state "app-server.pid")
      || present (Filename.concat state "app-server-updater.pid")
      || (present (Filename.concat standalone "current")
         && not (present (Filename.concat state "daemon.stderr.log"))
         && not
              (present
                 (Filename.concat state "daemon-updater.stderr.log"))
         && (present (Filename.concat state "app-server.stderr.log")
            || present
                 (Filename.concat state
                    "app-server-updater.stderr.log")))
    then standalone
    else dedicated

let is_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false

let managed_codex_bin ~codex_home =
  let root = package_root ~codex_home in
  let current = Filename.concat root "current" in
  let packaged =
    Filename.concat (Filename.concat current "bin") "codex"
  in
  let legacy = Filename.concat current "codex" in
  if
    is_file packaged
    || (not (is_file legacy))
       && Filename.basename root = "app-server-daemon"
  then packaged
  else legacy

let is_standalone_bin ~codex_home bin =
  let standalone =
    Filename.concat
      (Filename.concat codex_home "packages")
      "standalone"
    ^ "/"
  in
  starts_with standalone bin

let pid_file ~codex_home =
  let bin = managed_codex_bin ~codex_home in
  Filename.concat (state_dir ~codex_home)
    (if is_standalone_bin ~codex_home bin then "app-server.pid"
     else "daemon.pid")

let update_pid_file ~codex_home =
  let bin = managed_codex_bin ~codex_home in
  Filename.concat (state_dir ~codex_home)
    (if is_standalone_bin ~codex_home bin then
       "app-server-updater.pid"
     else "daemon-updater.pid")

let operation_lock_file ~codex_home =
  Filename.concat (state_dir ~codex_home) "daemon.lock"

let settings_file ~codex_home =
  Filename.concat (state_dir ~codex_home) "settings.json"

let manual_update_socket_path ~codex_home =
  let update = update_pid_file ~codex_home in
  Filename.chop_extension update ^ ".sock"

let has_latest_selection_marker ~codex_home =
  is_file
    (Filename.concat (package_root ~codex_home)
       "auto-update-version")

(* is_stable_standalone_release: current resolves into
   releases/<x.y.z>-<target>, auto-update-version names that
   release, and the bin canonicalizes inside it. *)
let is_stable_standalone_release ~codex_home bin =
  let root = package_root ~codex_home in
  let canonical path =
    try Some (Unix.realpath path) with _ -> None
  in
  match
    ( canonical (Filename.concat root "releases"),
      canonical (Filename.concat root "current") )
  with
  | Some releases, Some release
    when Filename.dirname release = releases ->
      let release_name = Filename.basename release in
      if
        Filename.basename root = "standalone"
        && ends_with "-gnu" release_name
      then false
      else
        let targets =
          [
            "aarch64-apple-darwin";
            "x86_64-apple-darwin";
            "aarch64-unknown-linux-gnu";
            "x86_64-unknown-linux-gnu";
            "aarch64-unknown-linux-musl";
            "x86_64-unknown-linux-musl";
            "aarch64-pc-windows-msvc";
            "x86_64-pc-windows-msvc";
          ]
        in
        let version =
          List.find_map
            (fun target ->
              let suffix = "-" ^ target in
              if ends_with suffix release_name then
                Some
                  (String.sub release_name 0
                     (String.length release_name
                    - String.length suffix))
              else None)
            targets
        in
        (match version with
        | None -> false
        | Some version ->
            let components = String.split_on_char '.' version in
            List.length components = 3
            && List.for_all
                 (fun component ->
                   component <> ""
                   && String.for_all
                        (fun c -> c >= '0' && c <= '9')
                        component)
                 components
            && (try
                  let ic =
                    open_in_bin
                      (Filename.concat root "auto-update-version")
                  in
                  let selected =
                    really_input_string ic (in_channel_length ic)
                  in
                  close_in ic;
                  selected = release_name
                with _ -> false)
            &&
            match canonical bin with
            | Some resolved -> starts_with (release ^ "/") resolved
            | None -> false)
  | _ -> false

let resolved_managed_codex_bin bin =
  try Ok (Unix.realpath bin)
  with _ ->
    Error
      (Printf.sprintf "failed to resolve managed Codex binary %s"
         bin)

(* supports_daemon_command: `<bin> app-server daemon <args>`
   exits 0 within 5s, stdio nulled. *)
let supports_daemon_command bin args =
  let devnull =
    Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0
  in
  let result =
    try
      let pid =
        Unix.create_process bin
          (Array.of_list ([ bin; "app-server"; "daemon" ] @ args))
          devnull devnull devnull
      in
      let deadline = Unix.gettimeofday () +. 5.0 in
      let rec wait () =
        match Unix.waitpid [ Unix.WNOHANG ] pid with
        | 0, _ ->
            if Unix.gettimeofday () >= deadline then begin
              (try Unix.kill pid Sys.sigkill with _ -> ());
              ignore (Unix.waitpid [] pid);
              false
            end
            else begin
              Unix.sleepf 0.02;
              wait ()
            end
        | _, Unix.WEXITED 0 -> true
        | _, _ -> false
        | exception Unix.Unix_error _ -> false
      in
      wait ()
    with _ -> false
  in
  Unix.close devnull;
  result

let supports_daemon_update_loop bin =
  supports_daemon_command bin [ "pid-update-loop"; "--help" ]

(* managed_codex_version: `<bin> --version`, second token. *)
let managed_codex_version bin =
  try
    let ic =
      Unix.open_process_args_in bin [| bin; "--version" |]
    in
    let output =
      try input_line ic with End_of_file -> ""
    in
    match Unix.close_process_in ic with
    | Unix.WEXITED 0 -> (
        match
          String.split_on_char ' ' (String.trim output)
          |> List.filter (fun token -> token <> "")
        with
        | _ :: version :: _ -> Ok version
        | _ ->
            Error
              (Printf.sprintf
                 "managed Codex version output was malformed"))
    | _ ->
        Error
          (Printf.sprintf
             "managed Codex binary %s exited with status" bin)
  with _ ->
    Error
      (Printf.sprintf "failed to invoke managed Codex binary %s" bin)

(* ---------- process identity (pid_identity.rs, linux) ---------- *)

let read_file_trimmed path =
  (* chunked read: /proc files report length 0 *)
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 4096 in
    let chunk = Bytes.create 4096 in
    let rec fill () =
      let read = input ic chunk 0 (Bytes.length chunk) in
      if read > 0 then begin
        Buffer.add_subbytes buf chunk 0 read;
        fill ()
      end
    in
    fill ();
    close_in ic;
    Some (String.trim (Buffer.contents buf))
  with _ -> None

let boot_id () =
  read_file_trimmed "/proc/sys/kernel/random/boot_id"

(* /proc/<pid>/stat: state is field 3, start_ticks field 22;
   comm in parens may contain spaces/parens, so split after
   the last ')'. *)
let process_details pid =
  match read_file_trimmed (Printf.sprintf "/proc/%d/stat" pid) with
  | None -> None
  | Some stat -> (
      match String.rindex_opt stat ')' with
      | None -> None
      | Some close ->
          let rest =
            String.sub stat (close + 2)
              (String.length stat - close - 2)
          in
          let fields = String.split_on_char ' ' rest in
          (* fields.(0) = state (field 3); start_ticks is
             field 22, i.e. fields.(19) *)
          match fields with
          | state :: _ when List.length fields > 19 ->
              Some (state = "Z", List.nth fields 19)
          | _ -> None)

let process_start_time pid =
  (* ps -p <pid> -o stat= -o lstart= (legacy timestamp) *)
  try
    let ic =
      Unix.open_process_args_in "ps"
        [|
          "ps";
          "-p";
          string_of_int pid;
          "-o";
          "stat=";
          "-o";
          "lstart=";
        |]
    in
    let output = try input_line ic with End_of_file -> "" in
    match Unix.close_process_in ic with
    | Unix.WEXITED 0 -> (
        let trimmed = String.trim output in
        match String.index_opt trimmed ' ' with
        | Some split ->
            let start =
              String.trim
                (String.sub trimmed split
                   (String.length trimmed - split))
            in
            if start = "" then None else Some start
        | None -> None)
    | _ -> None
  with _ -> None

(* ---------- blake3 (managed_install executable identity) ---------- *)

(* BLAKE3 hash (spec: chunk 1024, block 64, 7 rounds, message
   permutation), transcribed for executable_identity: digest of
   the canonical executable bytes + digest of its path. *)
module Blake3 = struct
  (* Native-int arithmetic (masked to 32 bits) instead of
     boxed Int32: executable identity hashes the whole managed
     binary on every daemon start, and the Int32 version took
     tens of seconds on a 50MB binary under load (fix round
     12); digests are unchanged. *)
  let mask = 0xffffffff

  let iv =
    [|
      0x6A09E667; 0xBB67AE85; 0x3C6EF372; 0xA54FF53A; 0x510E527F;
      0x9B05688C; 0x1F83D9AB; 0x5BE0CD19;
    |]

  let msg_permutation =
    [| 2; 6; 3; 10; 7; 0; 4; 13; 1; 11; 12; 5; 9; 14; 15; 8 |]

  let chunk_start = 1
  let chunk_end = 2
  let parent_flag = 4
  let root_flag = 8

  let rotr x n =
    ((x lsr n) lor (x lsl (32 - n))) land mask

  let g state a b c d mx my =
    state.(a) <- (state.(a) + state.(b) + mx) land mask;
    state.(d) <- rotr (state.(d) lxor state.(a)) 16;
    state.(c) <- (state.(c) + state.(d)) land mask;
    state.(b) <- rotr (state.(b) lxor state.(c)) 12;
    state.(a) <- (state.(a) + state.(b) + my) land mask;
    state.(d) <- rotr (state.(d) lxor state.(a)) 8;
    state.(c) <- (state.(c) + state.(d)) land mask;
    state.(b) <- rotr (state.(b) lxor state.(c)) 7

  let round state m =
    g state 0 4 8 12 m.(0) m.(1);
    g state 1 5 9 13 m.(2) m.(3);
    g state 2 6 10 14 m.(4) m.(5);
    g state 3 7 11 15 m.(6) m.(7);
    g state 0 5 10 15 m.(8) m.(9);
    g state 1 6 11 12 m.(10) m.(11);
    g state 2 7 8 13 m.(12) m.(13);
    g state 3 4 9 14 m.(14) m.(15)

  let permute m =
    Array.init 16 (fun i -> m.(msg_permutation.(i)))

  let compress cv block_words counter block_len flags =
    let state =
      [|
        cv.(0); cv.(1); cv.(2); cv.(3); cv.(4); cv.(5); cv.(6);
        cv.(7); iv.(0); iv.(1); iv.(2); iv.(3);
        counter land mask; (counter lsr 32) land mask; block_len;
        flags;
      |]
    in
    let m = ref block_words in
    for i = 1 to 7 do
      round state !m;
      if i < 7 then m := permute !m
    done;
    Array.init 16 (fun i ->
        if i < 8 then state.(i) lxor state.(i + 8)
        else state.(i) lxor cv.(i - 8))

  let words_of_block block =
    let len = String.length block in
    Array.init 16 (fun i ->
        let byte j =
          if (i * 4) + j < len then Char.code block.[(i * 4) + j]
          else 0
        in
        byte 0 lor (byte 1 lsl 8) lor (byte 2 lsl 16)
        lor (byte 3 lsl 24))

  type output = {
    input_cv : int array;
    block : string;
    counter : int;
    block_len : int;
    flags : int;
  }

  let output_chaining_value out =
    let words =
      compress out.input_cv (words_of_block out.block) out.counter
        out.block_len out.flags
    in
    Array.sub words 0 8

  let output_root_bytes out len =
    let buf = Buffer.create len in
    let counter = ref 0 in
    while Buffer.length buf < len do
      let words =
        compress out.input_cv (words_of_block out.block) !counter
          out.block_len (out.flags lor root_flag)
      in
      Array.iter
        (fun word ->
          for j = 0 to 3 do
            if Buffer.length buf < len then
              Buffer.add_char buf
                (Char.chr ((word lsr (8 * j)) land 0xff))
          done)
        words;
      incr counter
    done;
    Buffer.contents buf

  type chunk_state = {
    mutable cv : int array;
    chunk_counter : int;
    mutable buf : string;
    mutable blocks_compressed : int;
    flags : int;
  }

  let chunk_len state =
    (64 * state.blocks_compressed) + String.length state.buf

  let chunk_update state input =
    let pos = ref 0 in
    while !pos < String.length input do
      if String.length state.buf = 64 then begin
        let words = words_of_block state.buf in
        let flags =
          state.flags
          lor if state.blocks_compressed = 0 then chunk_start else 0
        in
        let compressed =
          compress state.cv words state.chunk_counter 64 flags
        in
        state.cv <- Array.sub compressed 0 8;
        state.blocks_compressed <- state.blocks_compressed + 1;
        state.buf <- ""
      end;
      let want =
        min (64 - String.length state.buf)
          (String.length input - !pos)
      in
      state.buf <- state.buf ^ String.sub input !pos want;
      pos := !pos + want
    done

  let chunk_output state =
    {
      input_cv = state.cv;
      block = state.buf;
      counter = state.chunk_counter;
      block_len = String.length state.buf;
      flags =
        state.flags lor chunk_end
        lor if state.blocks_compressed = 0 then chunk_start else 0;
    }

  type hasher = {
    mutable chunk : chunk_state;
    mutable cv_stack : int array list;
  }

  let create () =
    {
      chunk =
        {
          cv = Array.copy iv;
          chunk_counter = 0;
          buf = "";
          blocks_compressed = 0;
          flags = 0;
        };
      cv_stack = [];
    }

  let parent_output left_cv right_cv =
    let block = Bytes.create 64 in
    let put cv offset =
      Array.iteri
        (fun i word ->
          for j = 0 to 3 do
            Bytes.set block
              (offset + (i * 4) + j)
              (Char.chr ((word lsr (8 * j)) land 0xff))
          done)
        cv
    in
    put left_cv 0;
    put right_cv 32;
    {
      input_cv = iv;
      block = Bytes.to_string block;
      counter = 0;
      block_len = 64;
      flags = parent_flag;
    }

  let push_cv hasher cv total_chunks =
    let rec go cv total =
      if total land 1 = 0 then begin
        match hasher.cv_stack with
        | left :: rest ->
            hasher.cv_stack <- rest;
            go
              (output_chaining_value (parent_output left cv))
              (total lsr 1)
        | [] -> hasher.cv_stack <- [ cv ]
      end
      else hasher.cv_stack <- cv :: hasher.cv_stack
    in
    go cv total_chunks

  let update hasher input =
    let pos = ref 0 in
    while !pos < String.length input do
      if chunk_len hasher.chunk = 1024 then begin
        let cv = output_chaining_value (chunk_output hasher.chunk) in
        let total_chunks = hasher.chunk.chunk_counter + 1 in
        push_cv hasher cv total_chunks;
        hasher.chunk <-
          {
            cv = Array.copy iv;
            chunk_counter = total_chunks;
            buf = "";
            blocks_compressed = 0;
            flags = 0;
          }
      end;
      let want =
        min
          (1024 - chunk_len hasher.chunk)
          (String.length input - !pos)
      in
      chunk_update hasher.chunk (String.sub input !pos want);
      pos := !pos + want
    done

  let finalize hasher =
    let out = ref (chunk_output hasher.chunk) in
    List.iter
      (fun left ->
        out := parent_output left (output_chaining_value !out))
      hasher.cv_stack;
    output_root_bytes !out 32

  let hash_string input =
    let hasher = create () in
    update hasher input;
    finalize hasher

  let hex_of_bytes bytes =
    let buf = Buffer.create (String.length bytes * 2) in
    String.iter
      (fun c ->
        Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      bytes;
    Buffer.contents buf
end

type executable_identity = {
  digest : string; (* 32 raw bytes *)
  path_digest : string option;
}

let executable_identity_of_path path =
  let canonical =
    try Unix.realpath path with _ -> path
  in
  match open_in_bin canonical with
  | exception Sys_error _ -> None
  | ic ->
      let hasher = Blake3.create () in
      let buf = Bytes.create 65536 in
      let rec loop () =
        let n = input ic buf 0 (Bytes.length buf) in
        if n > 0 then begin
          Blake3.update hasher (Bytes.sub_string buf 0 n);
          loop ()
        end
      in
      loop ();
      close_in ic;
      Some
        {
          digest = Blake3.finalize hasher;
          path_digest = Some (Blake3.hash_string canonical);
        }

(* managed_install::executable_identity: IO failure is an
   error, not absence (try_restart_if_running propagates it);
   same_contents compares digest only, path_digest separates
   release generations with identical bytes. *)
let executable_identity_result path =
  match executable_identity_of_path path with
  | Some identity -> Ok identity
  | None ->
      Error
        (Printf.sprintf "failed to read executable %s"
           (try Unix.realpath path with _ -> path))

let identity_same_contents a b = a.digest = b.digest

type pid_record = {
  pid : int;
  process_start_time : string;
  identity_boot_id : string option;
  identity_start_ticks : string option;
  executable_identity : executable_identity option;
}

let bytes_json bytes =
  J.Array
    (List.init (String.length bytes) (fun i ->
         J.int (Char.code bytes.[i])))

let bytes_of_json = function
  | Some (J.Array items) ->
      let buf = Buffer.create (List.length items) in
      let ok = ref true in
      List.iter
        (fun item ->
          match J.as_int item with
          | Some n when n >= 0 && n < 256 ->
              Buffer.add_char buf (Char.chr n)
          | _ -> ok := false)
        items;
      if !ok && Buffer.length buf = 32 then Some (Buffer.contents buf)
      else None
  | _ -> None

let pid_record_json record =
  (* PidRecord serde declaration order: pid, processStartTime,
     processIdentity, executableIdentity (camelCase). *)
  J.Object
    ([
       ("pid", J.int record.pid);
       ("processStartTime", J.String record.process_start_time);
     ]
    @ (match
         (record.identity_boot_id, record.identity_start_ticks)
       with
      | Some boot, Some ticks ->
          [
            ( "processIdentity",
              J.Object
                [
                  ("bootId", J.String boot);
                  ("startTicks", J.Number ticks);
                ] );
          ]
      | _ -> [])
    @
    match record.executable_identity with
    | Some identity ->
        [
          ( "executableIdentity",
            J.Object
              (("digest", bytes_json identity.digest)
              ::
              (match identity.path_digest with
              | Some path_digest ->
                  [ ("pathDigest", bytes_json path_digest) ]
              | None -> [])) );
        ]
    | None -> [])

let pid_record_of_json json =
  match J.find "pid" json with
  | Some (J.Number n) -> (
      match int_of_string_opt n with
      | None -> None
      | Some pid ->
          let identity = J.find "processIdentity" json in
          let identity_field key =
            match identity with
            | Some value -> (
                match J.find key value with
                | Some (J.String text) -> Some text
                | Some (J.Number number) -> Some number
                | _ -> None)
            | None -> None
          in
          Some
            {
              pid;
              process_start_time =
                Option.value
                  (J.string_field "processStartTime" json)
                  ~default:"";
              identity_boot_id = identity_field "bootId";
              identity_start_ticks = identity_field "startTicks";
              executable_identity =
                (match J.find "executableIdentity" json with
                | Some identity -> (
                    match bytes_of_json (J.find "digest" identity) with
                    | Some digest ->
                        Some
                          {
                            digest;
                            path_digest =
                              bytes_of_json
                                (J.find "pathDigest" identity);
                          }
                    | None -> None)
                | None -> None);
            })
  | _ -> None

let record_is_active record =
  (* reap a zombie child of ours first *)
  (try ignore (Unix.waitpid [ Unix.WNOHANG ] record.pid)
   with _ -> ());
  match process_details record.pid with
  | None -> false
  | Some (is_zombie, start_ticks) ->
      if is_zombie then false
      else
        match
          (record.identity_boot_id, record.identity_start_ticks)
        with
        | Some boot, Some ticks ->
            boot_id () = Some boot && ticks = start_ticks
        | _ -> (
            (* legacy timestamp check *)
            match process_start_time record.pid with
            | Some start -> start = record.process_start_time
            | None -> false)

(* ---------- pid backend ---------- *)

type command_kind =
  | App_server of { remote_control_enabled : bool }
  | Update_loop of { restore_release : string option }

type backend = {
  codex_bin : string;
  pid_file : string;
  feature_overrides : (string * bool) list;
  kind : command_kind;
}

let lock_file_of pid_file =
  Filename.chop_extension pid_file ^ ".pid.lock"

let stderr_log_of pid_file =
  Filename.chop_extension pid_file ^ ".stderr.log"

let mkdir_p dir =
  let rec build path =
    if path <> "" && path <> "." && not (Sys.file_exists path)
    then begin
      build (Filename.dirname path);
      try Unix.mkdir path 0o700 with _ -> ()
    end
  in
  build dir

(* flock via lockf: F_TLOCK is non-blocking try. *)
let try_lock fd =
  try
    Unix.lockf fd Unix.F_TLOCK 0;
    true
  with Unix.Unix_error (Unix.EAGAIN, _, _)
     | Unix.Unix_error (Unix.EACCES, _, _) ->
    false

let acquire_lock_file path ~timeout_seconds ~timeout_message =
  mkdir_p (Filename.dirname path);
  let fd =
    Unix.openfile path [ Unix.O_CREAT; Unix.O_WRONLY ] 0o644
  in
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  let rec wait () =
    if try_lock fd then Ok fd
    else if Unix.gettimeofday () >= deadline then begin
      Unix.close fd;
      Error timeout_message
    end
    else begin
      Unix.sleepf 0.05;
      wait ()
    end
  in
  wait ()

type pid_file_state =
  | Missing
  | Starting
  | Running of pid_record

let read_pid_contents pid_file =
  match read_file_trimmed pid_file with
  | Some contents -> Ok (Some contents)
  | None ->
      if present pid_file then
        Error
          (Printf.sprintf "failed to read pid file %s" pid_file)
      else Ok None

let reservation_lock_is_active pid_file =
  (* backend/pid.rs reservation_lock_is_active opens the lock
     file with create(true): a probe in an existing state dir
     leaves daemon.pid.lock behind, then explicitly unlocks
     so a concurrent fork cannot look like a live reservation;
     a missing parent is NotFound -> inactive (fix round 12
     four-arm file side effects vs oracle) *)
  let lock_path = lock_file_of pid_file in
  try
    let fd =
      Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644
    in
    let locked = try_lock fd in
    if locked then
      (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
    Unix.close fd;
    not locked
  with _ -> false

let read_pid_file_state backend =
  match read_pid_contents backend.pid_file with
  | Error _ as error -> error
  | Ok None ->
      if reservation_lock_is_active backend.pid_file then
        Ok Starting
      else Ok Missing
  | Ok (Some contents) ->
      if String.trim contents = "" then
        if reservation_lock_is_active backend.pid_file then
          Ok Starting
        else Ok Missing
      else
        match J.parse contents with
        | Ok json -> (
            match pid_record_of_json json with
            | Some record -> Ok (Running record)
            | None ->
                Error
                  (Printf.sprintf
                     "invalid pid file contents in %s"
                     backend.pid_file))
        | Error _ ->
            Error
              (Printf.sprintf "invalid pid file contents in %s"
                 backend.pid_file)

(* backend/pid.rs running_executable_identity: the identity
   recorded at spawn for an active record (the update-loop
   self-handoff arm needs the worker dispatch, root). *)
let running_executable_identity backend =
  match read_pid_file_state backend with
  | Ok (Running record) when record_is_active record ->
      Ok record.executable_identity
  | Ok _ -> Ok None
  | Error _ as error -> error

let acquire_reservation_lock backend =
  acquire_lock_file (lock_file_of backend.pid_file)
    ~timeout_seconds:10.0
    ~timeout_message:
      (Printf.sprintf "timed out waiting for pid lock %s"
         (lock_file_of backend.pid_file))

(* backend/pid_identity.rs promote_legacy_identity: under the
   reservation lock (whose file is created even when no record
   exists), a running legacy record (no native processIdentity)
   gains bootId/startTicks only while its legacy timestamp check
   still identifies the process and the native identity is
   unchanged on both sides of that check; the record is
   rewritten via <name>.pid.tmp + rename.  Inspection failures
   are the caller's to ignore (update_loop run_with_http). *)
let promote_legacy_identity backend =
  match acquire_reservation_lock backend with
  | Error _ as error -> error
  | Ok lock_fd ->
      let result =
        match read_pid_contents backend.pid_file with
        | Error _ as error -> error
        | Ok None -> Ok ()
        | Ok (Some contents) when String.trim contents = "" ->
            Ok ()
        | Ok (Some contents) -> (
            match J.parse contents with
            | Error _ ->
                Error
                  (Printf.sprintf
                     "invalid pid file contents in %s"
                     backend.pid_file)
            | Ok json -> (
                match pid_record_of_json json with
                | None ->
                    Error
                      (Printf.sprintf
                         "invalid pid file contents in %s"
                         backend.pid_file)
                | Some record -> (
                    match
                      ( record.identity_boot_id,
                        record.identity_start_ticks )
                    with
                    | Some _, Some _ -> Ok ()
                    | _ -> (
                        match
                          ( process_details record.pid,
                            boot_id () )
                        with
                        | Some (false, ticks), Some boot
                          when record_is_active record
                               && process_details record.pid
                                  = Some (false, ticks) ->
                            let promoted =
                              {
                                record with
                                identity_boot_id = Some boot;
                                identity_start_ticks =
                                  Some ticks;
                              }
                            in
                            let temporary =
                              Filename.chop_extension
                                backend.pid_file
                              ^ ".pid.tmp"
                            in
                            (try
                               let oc =
                                 open_out_bin temporary
                               in
                               output_string oc
                                 (J.to_string
                                    (pid_record_json promoted));
                               close_out oc;
                               Unix.rename temporary
                                 backend.pid_file;
                               Ok ()
                             with exn ->
                               Error (Printexc.to_string exn))
                        | _ -> Ok ()))))
      in
      Unix.close lock_fd;
      result

let refresh_after_stale_record backend expected =
  match acquire_reservation_lock backend with
  | Error _ as error -> error
  | Ok lock_fd ->
      let state =
        match read_pid_file_state backend with
        | Ok (Running record) when record = expected ->
            (try Unix.unlink backend.pid_file with _ -> ());
            Ok Missing
        | other -> other
      in
      Unix.close lock_fd;
      state

let is_starting_or_running backend =
  let rec loop () =
    match read_pid_file_state backend with
    | Error _ as error -> error
    | Ok Missing -> Ok false
    | Ok Starting -> Ok true
    | Ok (Running record) ->
        if record_is_active record then Ok true
        else
          match refresh_after_stale_record backend record with
          | Ok Missing -> Ok false
          | Ok (Starting | Running _) -> loop ()
          | Error _ as error -> error
  in
  loop ()

let running_record backend =
  match read_pid_file_state backend with
  | Ok (Running record) when record_is_active record ->
      Ok (Some record)
  | Ok _ -> Ok None
  | Error _ as error -> error

let command_args backend =
  match backend.kind with
  | App_server { remote_control_enabled } ->
      [ "app-server" ]
      @ (if remote_control_enabled then [ "--remote-control" ]
         else [])
      @ [ "--listen"; "unix://"; "--analytics-default-enabled" ]
      @ List.concat_map
          (fun (name, enabled) ->
            [
              "-c";
              Printf.sprintf "features.%s=%s" name
                (if enabled then "true" else "false");
            ])
          backend.feature_overrides
  | Update_loop { restore_release } ->
      [ "app-server"; "daemon"; "pid-update-loop" ]
      @ (match restore_release with
        | Some release -> [ "--restore-release"; release ]
        | None -> [])

let remote_control_disabled_env = "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"

let open_stderr_log backend =
  let log_path = stderr_log_of backend.pid_file in
  (* stderr_log::preserve: keep the previous log beside it *)
  (if present log_path then
     try Unix.rename log_path (log_path ^ ".previous")
     with _ -> ());
  Unix.openfile log_path
    [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
    0o644

(* start_inner: reserve under the reservation lock, spawn
   detached, publish the pid record.  Returns the child pid,
   or None when a live record already owns the backend. *)
let start backend : (int option, string) result =
  mkdir_p (Filename.dirname backend.pid_file);
  match acquire_reservation_lock backend with
  | Error _ as error -> error
  | Ok lock_fd ->
      let finish result =
        Unix.close lock_fd;
        result
      in
      let existing =
        match read_pid_file_state backend with
        | Ok (Running record) when record_is_active record ->
            `Already_running
        | Ok (Running record) ->
            (try Unix.unlink backend.pid_file with _ -> ());
            ignore record;
            `Free
        | Ok Starting -> `Already_running
        | Ok Missing -> `Free
        | Error message -> `Failed message
      in
      (match existing with
      | `Already_running -> finish (Ok None)
      | `Failed message -> finish (Error message)
      | `Free ->
          (* reserve the empty pid file *)
          let reserved =
            try
              let fd =
                Unix.openfile backend.pid_file
                  [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ]
                  0o644
              in
              Unix.close fd;
              true
            with _ -> false
          in
          let codex_bin =
            match resolved_managed_codex_bin backend.codex_bin with
            | Ok resolved -> resolved
            | Error _ -> backend.codex_bin
          in
          let args = command_args backend in
          let args =
            match backend.kind with
            | App_server _ ->
                let devnull =
                  Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0
                in
                let supported =
                  try
                    let pid =
                      Unix.create_process codex_bin
                        [|
                          codex_bin;
                          "app-server";
                          "--managed-daemon";
                          "--help";
                        |]
                        devnull devnull devnull
                    in
                    let deadline = Unix.gettimeofday () +. 5.0 in
                    let rec wait () =
                      match Unix.waitpid [ Unix.WNOHANG ] pid with
                      | 0, _ ->
                          if Unix.gettimeofday () >= deadline
                          then begin
                            (try Unix.kill pid Sys.sigkill
                             with _ -> ());
                            ignore (Unix.waitpid [] pid);
                            false
                          end
                          else begin
                            Unix.sleepf 0.02;
                            wait ()
                          end
                      | _, Unix.WEXITED 0 -> true
                      | _, _ -> false
                      | exception Unix.Unix_error _ -> false
                    in
                    wait ()
                  with _ -> false
                in
                Unix.close devnull;
                if supported then args @ [ "--managed-daemon" ]
                else args
            | Update_loop _ -> args
          in
          let stderr_fd = open_stderr_log backend in
          let devnull =
            Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0
          in
          let env =
            let base =
              Unix.environment ()
              |> Array.to_list
              |> List.filter (fun entry ->
                     not
                       (starts_with
                          (remote_control_disabled_env ^ "=")
                          entry)
                     && not
                          (starts_with
                             "CODEX_DAEMON_TELEMETRY_HANDOFF="
                             entry))
            in
            let extra =
              match backend.kind with
              | App_server { remote_control_enabled = false } ->
                  [ remote_control_disabled_env ^ "=1" ]
              | _ -> []
            in
            Array.of_list (base @ extra)
          in
          let started = Unix.gettimeofday () in
          let spawn () =
            match Unix.fork () with
            | 0 -> (
                (* child: new session, state dir as cwd, exec *)
                try
                  ignore (Unix.setsid ());
                  (try
                     Unix.chdir (Filename.dirname backend.pid_file)
                   with _ -> ());
                  Unix.dup2 devnull Unix.stdin;
                  Unix.dup2 stderr_fd Unix.stdout;
                  Unix.dup2 stderr_fd Unix.stderr;
                  Unix.execve codex_bin
                    (Array.of_list (codex_bin :: args))
                    env
                with _ -> exit 127)
            | pid -> pid
          in
          let spawn_result =
            try Ok (spawn ())
            with Unix.Unix_error (err, _, _) ->
              Error (Unix.error_message err)
          in
          let spawn_result =
            diagnostic_result "process_spawn" started spawn_result
          in
          Unix.close stderr_fd;
          Unix.close devnull;
          (match spawn_result with
          | Error message ->
              if reserved then
                (try Unix.unlink backend.pid_file with _ -> ());
              finish
                (Error
                   (Printf.sprintf
                      "failed to spawn detached app-server process \
                       using %s: %s"
                      backend.codex_bin message))
          | Ok pid ->
              diagnostic_event "process_spawned"
                (J.Object [ ("pid", J.int pid) ]);
              let details = process_details pid in
              let record =
                {
                  pid;
                  process_start_time =
                    Option.value (process_start_time pid)
                      ~default:"";
                  identity_boot_id =
                    (match details with
                    | Some _ -> boot_id ()
                    | None -> None);
                  identity_start_ticks =
                    (match details with
                    | Some (_, ticks) -> Some ticks
                    | None -> None);
                  executable_identity =
                    executable_identity_of_path backend.codex_bin;
                }
              in
              let temp_pid_file =
                Filename.chop_extension backend.pid_file
                ^ ".pid.tmp"
              in
              let write_started = Unix.gettimeofday () in
              let written =
                try
                  let oc = open_out_bin temp_pid_file in
                  output_string oc
                    (J.to_string (pid_record_json record));
                  close_out oc;
                  Unix.rename temp_pid_file backend.pid_file;
                  Ok ()
                with exn -> Error (Printexc.to_string exn)
              in
              ignore
                (diagnostic_result "pid_write" write_started
                   written);
              (match written with
              | Ok () -> finish (Ok (Some pid))
              | Error message ->
                  (try Unix.kill pid Sys.sigterm with _ -> ());
                  if reserved then
                    (try Unix.unlink backend.pid_file with _ -> ());
                  finish
                    (Error
                       (Printf.sprintf
                          "failed to write pid temp file %s: %s"
                          temp_pid_file message)))))

let terminate backend pid =
  match backend.kind with
  | App_server _ -> Unix.kill pid Sys.sigterm
  | Update_loop _ -> Unix.kill (-pid) Sys.sigterm

let force_terminate backend pid =
  match backend.kind with
  | App_server _ -> Unix.kill pid Sys.sigkill
  | Update_loop _ -> Unix.kill (-pid) Sys.sigkill

(* stop_with_grace: wait out a starting reservation, SIGTERM,
   force after grace, bail at grace + 10s. *)
let stop_with_grace backend ~grace_seconds =
  let rec loop () =
    (* wait_for_pid_start *)
    let deadline = Unix.gettimeofday () +. 10.0 in
    let rec wait_start () =
      match read_pid_file_state backend with
      | Ok Missing -> Ok None
      | Ok (Running record) -> Ok (Some record)
      | Ok Starting ->
          if Unix.gettimeofday () >= deadline then
            Error
              (Printf.sprintf
                 "timed out waiting for pid reservation in %s to \
                  finish initializing"
                 backend.pid_file)
          else begin
            Unix.sleepf 0.05;
            wait_start ()
          end
      | Error _ as error -> error
    in
    match wait_start () with
    | Error _ as error -> error
    | Ok None -> Ok ()
    | Ok (Some record) ->
        if not (record_is_active record) then
          match refresh_after_stale_record backend record with
          | Ok Missing -> Ok ()
          | Ok (Starting | Running _) -> loop ()
          | Error _ as error -> error
        else begin
          diagnostic_event "shutdown_requested"
            (J.Object [ ("pid", J.int record.pid) ]);
          let started_at = Unix.gettimeofday () in
          let force_after = float_of_int grace_seconds in
          let deadline = started_at +. force_after +. 10.0 in
          (try terminate backend record.pid with _ -> ());
          let forced = ref false in
          let rec poll () =
            if not (record_is_active record) then `Stopped
            else if Unix.gettimeofday () >= deadline then `Timeout
            else begin
              if
                (not !forced)
                && Unix.gettimeofday () -. started_at >= force_after
              then begin
                diagnostic_event "shutdown_forced"
                  (J.Object [ ("pid", J.int record.pid) ]);
                (try force_terminate backend record.pid with _ -> ());
                forced := true
              end;
              Unix.sleepf 0.05;
              poll ()
            end
          in
          match poll () with
          | `Stopped -> (
              match refresh_after_stale_record backend record with
              | Ok Missing -> Ok ()
              | Ok (Starting | Running _) -> loop ()
              | Error _ as error -> error)
          | `Timeout ->
              if record_is_active record then
                Error
                  (Printf.sprintf
                     "timed out waiting for pid-managed app server \
                      %d to stop"
                     record.pid)
              else Ok ()
        end
  in
  loop ()

let stop backend = stop_with_grace backend ~grace_seconds:60

(* read_stderr_log_tail: last 4096 bytes, child_failure label *)
let stderr_log_tail backend =
  let log_path = stderr_log_of backend.pid_file in
  match read_file_trimmed log_path with
  | None -> None
  | Some contents ->
      let tail =
        if String.length contents > 4096 then
          String.sub contents
            (String.length contents - 4096)
            4096
        else contents
      in
      Some (log_path, tail, child_failure tail)

let append_stderr_log_tail_context backend context =
  match stderr_log_tail backend with
  | None -> (context, "unknown")
  | Some (path, contents, failure) ->
      if contents = "" then (context, failure)
      else
        let lines = String.split_on_char '\n' contents in
        ( context
          ^ Printf.sprintf "\n\nManaged app-server stderr (%s):"
              path
          ^ String.concat ""
              (List.map (fun line -> "\n  " ^ line) lines),
          failure )

(* ---------- settings (settings.rs) ---------- *)

type settings = {
  remote_control_enabled : bool;
  feature_overrides : (string * bool) list;
  auto_update_enabled : bool;
  update_interval_minutes : int;
  shutdown_grace_seconds : int;
}

let default_settings =
  {
    remote_control_enabled = false;
    feature_overrides = [];
    auto_update_enabled = true;
    update_interval_minutes = 60;
    shutdown_grace_seconds = 60;
  }

let read_settings_fields ~codex_home =
  try
    let ic =
      open_in_bin (settings_file ~codex_home)
    in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    match J.parse text with
    | Ok (J.Object fields) -> Ok fields
    | Ok _ -> Error "daemon settings are not a JSON object"
    | Error _ -> Error "failed to parse daemon settings"
  with
  | Sys_error _ -> Ok []
  | exn -> Error (Printexc.to_string exn)

let settings_of_fields fields =
  let bool_or key default =
    match List.assoc_opt key fields with
    | Some (J.Bool value) -> value
    | _ -> default
  in
  let int_or key default =
    match List.assoc_opt key fields with
    | Some (J.Number n) ->
        Option.value (int_of_string_opt n) ~default
    | _ -> default
  in
  let updater_fields =
    match List.assoc_opt "updater" fields with
    | Some (J.Object updater) -> updater
    | _ -> []
  in
  let feature_overrides =
    match List.assoc_opt "featureOverrides" fields with
    | Some (J.Object overrides) ->
        List.filter_map
          (fun (name, value) ->
            match value with
            | J.Bool enabled -> Some (name, enabled)
            | _ -> None)
          overrides
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
    | _ -> []
  in
  {
    remote_control_enabled =
      bool_or "remoteControlEnabled" false;
    feature_overrides;
    auto_update_enabled =
      (match List.assoc_opt "autoUpdateEnabled" updater_fields with
      | Some (J.Bool value) -> value
      | _ -> true);
    update_interval_minutes =
      (match
         List.assoc_opt "updateIntervalMinutes" updater_fields
       with
      | Some (J.Number n) ->
          Option.value (int_of_string_opt n) ~default:60
      | _ -> 60);
    shutdown_grace_seconds = int_or "shutdownGraceSeconds" 60;
  }

let load_settings ~codex_home =
  match read_settings_fields ~codex_home with
  | Error _ as error -> error
  | Ok fields ->
      let settings = settings_of_fields fields in
      if settings.update_interval_minutes <= 0 then
        Error "update interval must be positive"
      else if settings.shutdown_grace_seconds > 300 then
        Error "shutdown grace must be between 0 and 300 seconds"
      else Ok settings

(* load_for_stop: salvage only a valid grace, defaults else *)
let load_settings_for_stop ~codex_home =
  match read_settings_fields ~codex_home with
  | Ok fields ->
      let settings = settings_of_fields fields in
      if settings.shutdown_grace_seconds <= 300 then
        { default_settings with
          shutdown_grace_seconds =
            settings.shutdown_grace_seconds
        }
      else default_settings
  | Error _ -> default_settings

(* save: merge into the stored map (unknown fields preserved),
   pretty JSON, settings.tmp rename *)
let save_settings ~codex_home settings =
  match read_settings_fields ~codex_home with
  | Error _ as error -> error
  | Ok fields ->
      let fields =
        List.filter
          (fun (key, _) ->
            key <> "remoteControlEnabled"
            && key <> "featureOverrides")
          fields
      in
      let fields =
        fields
        @ [
            ( "remoteControlEnabled",
              J.Bool settings.remote_control_enabled );
          ]
        @
        if settings.feature_overrides = [] then []
        else
          [
            ( "featureOverrides",
              J.Object
                (List.map
                   (fun (name, enabled) -> (name, J.Bool enabled))
                   settings.feature_overrides) );
          ]
      in
      let path = settings_file ~codex_home in
      mkdir_p (Filename.dirname path);
      let temporary =
        Filename.chop_extension path ^ ".tmp"
      in
      try
        let oc = open_out_bin temporary in
        output_string oc "{\n";
        let rec emit = function
          | [] -> ()
          | [ (key, value) ] ->
              output_string oc
                (Printf.sprintf "  %s: %s\n"
                   (J.to_string (J.String key))
                   (J.to_string value))
          | (key, value) :: rest ->
              output_string oc
                (Printf.sprintf "  %s: %s,\n"
                   (J.to_string (J.String key))
                   (J.to_string value));
              emit rest
        in
        emit fields;
        output_string oc "}";
        close_out oc;
        Unix.rename temporary path;
        Ok ()
      with exn ->
        Error
          (Printf.sprintf "failed to write daemon settings %s: %s"
             temporary (Printexc.to_string exn))

