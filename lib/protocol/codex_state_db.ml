(* SQLite state projection (round 2; kills OCCX-009 stub).
   Upstream: codex-rs/state/src/{lib,migrations,sqlite,extract,paths,
   audit,delivered_prompt,log_db,nfs_migration,telemetry}.rs,
   state/src/model/*.rs, state/src/runtime/*.rs,
   state/src/sqlite/{busy_retry,connection,nfs,private,rollout_images,
   validation}.rs, rollout/src/state_db.rs. Migration SQL verbatim in
   Codex_state_migrations.
   Reuse: engine pattern from ococ lib/sqlite_store.ml - system sqlite3
   CLI as child process, hex CAST(x'..' AS TEXT) literals so quoting is
   impossible by construction, hex-encoded result columns. Why not the
   ococ module itself: its schema/API carry opencode semantics
   (session/message tables) and occx must not dune-depend on the ococ
   main library (CONTRACT 6); the engine layer is carried, surface
   re-transcribed. No OCaml sqlite3 bindings/headers on this machine.
   Depth round: extract.rs apply_rollout_item fold (turn_context /
   token_count / user_message preview rules / guardian / goal /
   thread_settings / item_completed), builder defaults, incremental
   apply_rollout_items + append-and-project write path, get_thread /
   list read paths, migration checksum validation incl. CRLF-opposite
   acceptance + dirty-row rejection (migrations.rs matches_checksum),
   old-schema DB upgrade in place.
   Depth: runtime/{memories,logs,goals,backfill,reclamation,
   recovery} query/write surface, log_db writer queue, nfs_migration,
   telemetry records, thread spawn-edge/section/project/read-state
   writes at end of file. *)

module J = Codex_json
module R = Codex_rollout
module M = Codex_state_migrations

(* sqlite.rs filenames + constants verbatim *)
let state_db_filename = "state_5.sqlite"
let logs_db_filename = "logs_2.sqlite"
let goals_db_filename = "goals_1.sqlite"
let memories_db_filename = "memories_1.sqlite"
let memories_v2_db_filename = "memories_v2_1.sqlite"
let queue_db_filename = "queue_1.sqlite"
let thread_history_db_filename = "thread_history_1.sqlite"
let rollout_images_db_filename = "images_1.sqlite"
let rollout_images_directory = "rollout-images"
let default_busy_timeout_secs = 5
let min_sqlite_version_number = 3_054_000
let sqlite_home_env = "CODEX_SQLITE_HOME"
let guardian_thread_title = "Guardian review"
let guardian_thread_preview = "Approval review"
let max_queue_items = 100 (* state/src/lib.rs MAX_QUEUE_ITEMS *)

type db_kind =
  | Db_state | Db_logs | Db_goals | Db_memories | Db_memories_v2 | Db_queue
  | Db_thread_history | Db_rollout_images

let db_filename = function
  | Db_state -> state_db_filename
  | Db_logs -> logs_db_filename
  | Db_goals -> goals_db_filename
  | Db_memories -> memories_db_filename
  | Db_memories_v2 -> memories_v2_db_filename
  | Db_queue -> queue_db_filename
  | Db_thread_history -> thread_history_db_filename
  | Db_rollout_images -> rollout_images_db_filename

let db_migrations = function
  | Db_state -> M.state_migrations
  | Db_logs -> M.logs_migrations
  | Db_goals -> M.goals_migrations
  | Db_memories -> M.memories_migrations
  | Db_memories_v2 -> M.memories_migrations (* same migrator, sqlite.rs MEMORIES_V2_DB *)
  | Db_queue -> M.queue_migrations
  | Db_thread_history -> M.thread_history_migrations
  | Db_rollout_images -> M.rollout_images_migrations

(* SqliteConfig: sqlite_home resolution (CODEX_SQLITE_HOME else codex_home) *)
let sqlite_home ~codex_home =
  match Sys.getenv_opt sqlite_home_env with
  | Some d when d <> "" -> d
  | _ -> codex_home

let db_path ~codex_home kind =
  match kind with
  | Db_rollout_images ->
      (* sqlite/rollout_images.rs: the image database follows
         the rollouts in codex home, even when SQLite home is
         elsewhere: <home>/rollout-images/images_1.sqlite *)
      Filename.concat
        (Filename.concat codex_home rollout_images_directory)
        rollout_images_db_filename
  | _ -> Filename.concat (sqlite_home ~codex_home) (db_filename kind)

(* ---- engine (ococ sqlite_store.ml pattern) ---- *)
let hex_encode s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

let hex_decode s =
  let digit c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> invalid_arg "bad hex"
  in
  String.init (String.length s / 2) (fun i ->
      Char.chr ((digit s.[2 * i] * 16) + digit s.[(2 * i) + 1]))

let sql_text s = "CAST(x'" ^ hex_encode s ^ "' AS TEXT)"
let sql_text_opt = function None -> "NULL" | Some s -> sql_text s
let sql_int64 v = Int64.to_string v
let sql_bool v = if v then "1" else "0"

let sqlite_bin () =
  match Sys.getenv_opt "OCCX_SQLITE3_PATH" with Some p -> p | None -> "sqlite3"

(* sqlite/connection.rs JournalModePolicy + busy_retry.rs (round 4).
   Only empty databases adopt the requested journal mode / auto_vacuum;
   existing settings are preserved. DELETE connections use
   synchronous=EXTRA, WAL uses NORMAL. RequireDelete rejects other
   modes with upstream wording. Rollback-journal pools: busy 60s,
   acquire 120s, max 2 connections; WAL: busy 5s, max 5. *)
type journal_mode_policy =
  | Journal_initialize_wal
  | Journal_initialize_delete
  | Journal_require_delete

let journal_mode_policy_prefers_rollback = function
  | Journal_initialize_delete | Journal_require_delete -> true
  | Journal_initialize_wal -> false

type database_kind = Database_runtime | Database_private_images

let rollback_journal_busy_timeout_secs = 60
let rollback_journal_acquire_timeout_secs = 120

let journal_mode_policy_busy_timeout_ms policy =
  if journal_mode_policy_prefers_rollback policy then
    rollback_journal_busy_timeout_secs * 1000
  else default_busy_timeout_secs * 1000

let journal_mode_policy_max_connections policy =
  if journal_mode_policy_prefers_rollback policy then 2 else 5

(* busy_retry.rs: SQLITE_BUSY / _RECOVERY / _SNAPSHOT / _TIMEOUT,
   two more attempts after 100ms then 200ms (SQLite already waited
   out the busy timeout per attempt). Never retry cancellation. *)
let sqlite_busy_codes = [ 5; 261; 517; 773 ]
let busy_retry_delays_ms = [ 100; 200 ]

let sqlite_error_is_busy message =
  let m = String.lowercase_ascii message in
  let contains sub =
    let n = String.length m and k = String.length sub in
    let rec go i = i + k <= n && (String.sub m i k = sub || go (i + 1)) in
    go 0
  in
  contains "database is locked" || contains "database table is locked"
  || contains "sqlite_busy"

let pragma_sql_for ~busy_timeout_ms ~synchronous =
  Printf.sprintf
    ".bail on\n.output /dev/null\nPRAGMA busy_timeout=%d; \
     PRAGMA foreign_keys=ON; PRAGMA synchronous=%s;\n.output stdout\n"
    busy_timeout_ms synchronous

(* Per-path journal mode cache: the CLI-child engine opens a fresh
   connection per statement batch, so connection.rs after_connect
   state is memoized here instead of forcing WAL on every exec
   (round 4; previously pragma_sql rewrote journal_mode=WAL and
   auto_vacuum=INCREMENTAL unconditionally). *)
(* Round 26: the cache is keyed by file identity plus the header
   WAL bytes (18/19). NFS migration and corruption rebuild replace
   the file at the same path with a different inode and journal
   mode; a path-only cache kept reporting the old WAL mode and
   made RequireDelete opens of the migrated DELETE database fail. *)
let journal_mode_cache : (string, int * int * bool * string) Hashtbl.t =
  Hashtbl.create 16

let exec_sql_raw db_path sql =
  Codex_rollout_filesystem.run_capture
    [| sqlite_bin (); "-batch"; "-noheader"; db_path |]
    (Some sql)

let file_identity path =
  try
    let st = Unix.stat path in
    Some (st.Unix.st_dev, st.Unix.st_ino)
  with _ -> None

let header_is_wal path =
  try
    let ic = open_in_bin path in
    let header = really_input_string ic 20 in
    close_in ic;
    String.length header = 20
    && String.sub header 0 16 = "SQLite format 3\x00"
    && (Char.code header.[18] = 2 || Char.code header.[19] = 2)
  with _ -> false

let read_journal_mode db_path =
  let identity = file_identity db_path in
  let wal = header_is_wal db_path in
  match (identity, Hashtbl.find_opt journal_mode_cache db_path) with
  | Some (dev, ino), Some (cdev, cino, cwal, mode)
    when dev = cdev && ino = cino && wal = cwal ->
      mode
  | _ ->
      let mode =
        match
          exec_sql_raw db_path
            (pragma_sql_for ~busy_timeout_ms:5000 ~synchronous:"NORMAL"
             ^ "PRAGMA journal_mode;")
        with
        | Ok out -> String.lowercase_ascii (String.trim out)
        | Error _ -> "delete"
      in
      (match identity with
       | Some (dev, ino) ->
           Hashtbl.replace journal_mode_cache db_path
             (dev, ino, header_is_wal db_path, mode)
       | None -> Hashtbl.remove journal_mode_cache db_path);
      mode

let exec_sql db_path sql =
  let journal = read_journal_mode db_path in
  let synchronous = if journal = "delete" then "EXTRA" else "NORMAL" in
  let busy_timeout_ms =
    if journal = "delete" then rollback_journal_busy_timeout_secs * 1000
    else default_busy_timeout_secs * 1000
  in
  let full =
    pragma_sql_for ~busy_timeout_ms ~synchronous ^ "\n" ^ sql
  in
  let rec attempt delays =
    match exec_sql_raw db_path full with
    | Error e when sqlite_error_is_busy e -> (
        match delays with
        | delay :: rest ->
            Unix.sleepf (float_of_int delay /. 1000.0);
            attempt rest
        | [] -> Error e)
    | result -> result
  in
  attempt busy_retry_delays_ms

(* connection.rs connect_once initialization, as one script:
   RequireDelete check, empty-DB auto_vacuum (INCREMENTAL runtime /
   FULL private images) + journal adoption, synchronous matched to
   the resulting journal mode. *)
let initialize_connection db_path policy kind =
  let journal = read_journal_mode db_path in
  if policy = Journal_require_delete && journal <> "delete" then
    Error
      (Printf.sprintf "NFS database requires DELETE journaling, found %s"
         journal)
  else begin
    let auto_vacuum =
      match kind with
      | Database_runtime -> "INCREMENTAL"
      | Database_private_images -> "FULL"
    in
    let journal_pragma =
      match policy with
      | Journal_initialize_wal -> "WAL"
      | Journal_initialize_delete | Journal_require_delete -> "DELETE"
    in
    (* empty = no schema objects; only then adopt settings. The
       synchronous=NORMAL pre-step for fresh WAL mirrors upstream
       (avoid EXTRA rollback syncs on both header writes), and
       auto_vacuum is set only when still NONE: a partial
       initialization that already chose INCREMENTAL/FULL keeps it
       (connection.rs). *)
    let script =
      "SELECT (SELECT NOT EXISTS (SELECT 1 FROM sqlite_schema)) \
       || '|' || (SELECT page_count FROM pragma_page_count) || '|' \
       || (SELECT auto_vacuum FROM pragma_auto_vacuum);"
    in
    match exec_sql db_path script with
    | Error e -> Error e
    | Ok out -> (
        match String.split_on_char '|' (String.trim out) with
        | [ "0"; _; _ ] -> Ok journal
        | [ "1"; page_count; current_auto_vacuum ] ->
            let init_sql =
              (if policy = Journal_initialize_wal && page_count = "0" then
                 "PRAGMA synchronous=NORMAL;\n"
               else "")
              ^ (if current_auto_vacuum = "0" then
                   Printf.sprintf "PRAGMA auto_vacuum=%s;\n" auto_vacuum
                 else "")
              ^ Printf.sprintf "PRAGMA journal_mode=%s;\n" journal_pragma
            in
            (match exec_sql_raw db_path init_sql with
             | Error e -> Error e
             | Ok _ ->
                 Hashtbl.remove journal_mode_cache db_path;
                 Ok (read_journal_mode db_path))
        | _ -> Error ("unexpected initialization probe output: " ^ out))
  end

let exec_sql_ok db_path sql =
  match exec_sql db_path sql with
  | Ok out -> Ok out
  | Error e -> Error e

(* encoded-column query: rows of string option list *)
let query db_path columns rest =
  let encoded =
    columns
    |> List.map (fun c ->
           "(CASE WHEN (" ^ c ^ ") IS NULL THEN 'N' ELSE 'V' || hex(CAST(("
           ^ c ^ ") AS TEXT)) END)")
    |> String.concat " || '|' || "
  in
  match exec_sql db_path ("SELECT " ^ encoded ^ " " ^ rest ^ ";") with
  | Error e -> Error e
  | Ok out ->
      Ok
        (String.split_on_char '\n' out
         |> List.filter (fun l -> l <> "")
         |> List.map (fun row ->
                String.split_on_char '|' row
                |> List.map (fun cell ->
                       if cell = "N" then None
                       else if String.length cell > 0 && cell.[0] = 'V' then
                         Some
                           (hex_decode
                              (String.sub cell 1 (String.length cell - 1)))
                       else Some cell)))

(* SHA-384 (FIPS 180-4): sqlx migration checksum. Carried from ococ
   lib/media_lowering.ml sha512_family (no opencode semantics);
   CONTRACT 6 forbids a dune dep on the ococ library, so the engine
   is copied, same as the sqlite3-CLI pattern above. *)
let sha384_h = [| 0xcbbb9d5dc1059ed8L; 0x629a292a367cd507L; 0x9159015a3070dd17L; 0x152fecd8f70e5939L; 0x67332667ffc00b31L; 0x8eb44a8768581511L; 0xdb0c2e0d64f98fa7L; 0x47b5481dbefa4fa4L |]
let sha512_k = [| 0x428a2f98d728ae22L; 0x7137449123ef65cdL; 0xb5c0fbcfec4d3b2fL; 0xe9b5dba58189dbbcL; 0x3956c25bf348b538L; 0x59f111f1b605d019L; 0x923f82a4af194f9bL; 0xab1c5ed5da6d8118L; 0xd807aa98a3030242L; 0x12835b0145706fbeL; 0x243185be4ee4b28cL; 0x550c7dc3d5ffb4e2L; 0x72be5d74f27b896fL; 0x80deb1fe3b1696b1L; 0x9bdc06a725c71235L; 0xc19bf174cf692694L; 0xe49b69c19ef14ad2L; 0xefbe4786384f25e3L; 0x0fc19dc68b8cd5b5L; 0x240ca1cc77ac9c65L; 0x2de92c6f592b0275L; 0x4a7484aa6ea6e483L; 0x5cb0a9dcbd41fbd4L; 0x76f988da831153b5L; 0x983e5152ee66dfabL; 0xa831c66d2db43210L; 0xb00327c898fb213fL; 0xbf597fc7beef0ee4L; 0xc6e00bf33da88fc2L; 0xd5a79147930aa725L; 0x06ca6351e003826fL; 0x142929670a0e6e70L; 0x27b70a8546d22ffcL; 0x2e1b21385c26c926L; 0x4d2c6dfc5ac42aedL; 0x53380d139d95b3dfL; 0x650a73548baf63deL; 0x766a0abb3c77b2a8L; 0x81c2c92e47edaee6L; 0x92722c851482353bL; 0xa2bfe8a14cf10364L; 0xa81a664bbc423001L; 0xc24b8b70d0f89791L; 0xc76c51a30654be30L; 0xd192e819d6ef5218L; 0xd69906245565a910L; 0xf40e35855771202aL; 0x106aa07032bbd1b8L; 0x19a4c116b8d2d0c8L; 0x1e376c085141ab53L; 0x2748774cdf8eeb99L; 0x34b0bcb5e19b48a8L; 0x391c0cb3c5c95a63L; 0x4ed8aa4ae3418acbL; 0x5b9cca4f7763e373L; 0x682e6ff3d6b2b8a3L; 0x748f82ee5defb2fcL; 0x78a5636f43172f60L; 0x84c87814a1f0ab72L; 0x8cc702081a6439ecL; 0x90befffa23631e28L; 0xa4506cebde82bde9L; 0xbef9a3f7b2c67915L; 0xc67178f2e372532bL; 0xca273eceea26619cL; 0xd186b8c721c0c207L; 0xeada7dd6cde0eb1eL; 0xf57d4f7fee6ed178L; 0x06f067aa72176fbaL; 0x0a637dc5a2c898a6L; 0x113f9804bef90daeL; 0x1b710b35131c471bL; 0x28db77f523047d84L; 0x32caab7b40c72493L; 0x3c9ebe0a15c9bebcL; 0x431d67c49c100d4cL; 0x4cc5d4becb3e42b6L; 0x597f299cfc657e2aL; 0x5fcb6fab3ad6faecL; 0x6c44198c4a475817L |]

let sha512_family initial output_len message =
  let open Int64 in
  let rotr x n = logor (shift_right_logical x n) (shift_left x (64 - n)) in
  let len = String.length message in
  let padded_len = ((len + 17 + 127) / 128) * 128 in
  let padded = Bytes.make padded_len '\000' in
  Bytes.blit_string message 0 padded 0 len;
  Bytes.set padded len '\x80';
  let bit_len = mul (of_int len) 8L in
  for i = 0 to 7 do
    Bytes.set padded (padded_len - 1 - i)
      (Char.chr (to_int (logand (shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let h = Array.copy initial in
  let w = Array.make 80 0L in
  for block = 0 to padded_len / 128 - 1 do
    for i = 0 to 15 do
      let word = ref 0L in
      for j = 0 to 7 do
        word :=
          logor (shift_left !word 8)
            (of_int (Char.code (Bytes.get padded (block * 128 + i * 8 + j))))
      done;
      w.(i) <- !word
    done;
    for i = 16 to 79 do
      let s0 =
        logxor (rotr w.(i - 15) 1)
          (logxor (rotr w.(i - 15) 8) (shift_right_logical w.(i - 15) 7))
      in
      let s1 =
        logxor (rotr w.(i - 2) 19)
          (logxor (rotr w.(i - 2) 61) (shift_right_logical w.(i - 2) 6))
      in
      w.(i) <- add (add w.(i - 16) s0) (add w.(i - 7) s1)
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 79 do
      let s1 = logxor (rotr !e 14) (logxor (rotr !e 18) (rotr !e 41)) in
      let ch = logxor (logand !e !f) (logand (lognot !e) !g) in
      let temp1 = add (add (add !hh s1) ch) (add sha512_k.(i) w.(i)) in
      let s0 = logxor (rotr !a 28) (logxor (rotr !a 34) (rotr !a 39)) in
      let maj = logxor (logand !a !b) (logxor (logand !a !c) (logand !b !c)) in
      let temp2 = add s0 maj in
      hh := !g;
      g := !f;
      f := !e;
      e := add !d temp1;
      d := !c;
      c := !b;
      b := !a;
      a := add temp1 temp2
    done;
    h.(0) <- add h.(0) !a;
    h.(1) <- add h.(1) !b;
    h.(2) <- add h.(2) !c;
    h.(3) <- add h.(3) !d;
    h.(4) <- add h.(4) !e;
    h.(5) <- add h.(5) !f;
    h.(6) <- add h.(6) !g;
    h.(7) <- add h.(7) !hh
  done;
  let out = Bytes.make 64 '\000' in
  for i = 0 to 7 do
    for j = 0 to 7 do
      Bytes.set out (i * 8 + j)
        (Char.chr
           (to_int (logand (shift_right_logical h.(i) (56 - 8 * j)) 0xffL)))
    done
  done;
  Bytes.sub_string out 0 output_len

let sha384 message = sha512_family sha384_h 48 message

let sha384_hex s = hex_encode (sha384 s)

(* migrations.rs matches_checksum: exact checksum, or the checksum of
   the same SQL with opposite line endings (Windows CRLF embeds). *)
let migration_checksum_matches (m : M.migration) applied_hex =
  let applied = String.lowercase_ascii applied_hex in
  applied = m.checksum_hex
  || begin
       let alternate =
         if String.contains m.sql '\r' then
           (* CRLF -> LF *)
           let buf = Buffer.create (String.length m.sql) in
           String.iteri
             (fun i c ->
               if c = '\r' && i + 1 < String.length m.sql && m.sql.[i + 1] = '\n'
               then ()
               else Buffer.add_char buf c)
             m.sql;
           Buffer.contents buf
         else
           (* LF -> CRLF *)
           let buf = Buffer.create (String.length m.sql * 2) in
           String.iter
             (fun c ->
               if c = '\n' then Buffer.add_string buf "\r\n"
               else Buffer.add_char buf c)
             m.sql;
           Buffer.contents buf
       in
       sha384_hex alternate = applied
     end

(* Embedded-set integrity: every checksum_hex really is SHA-384 of
   its SQL (guards transcription drift in the generated table). *)
let verify_embedded_migration_checksums () =
  let all =
    M.state_migrations @ M.logs_migrations @ M.goals_migrations
    @ M.memories_migrations @ M.queue_migrations
    @ M.thread_history_migrations @ M.rollout_images_migrations
  in
  List.filter
    (fun (m : M.migration) -> sha384_hex m.sql <> m.checksum_hex)
    all
  |> List.map (fun (m : M.migration) -> (m.version, m.description))

(* ---- migrations.rs runner (sqlx semantics) ----
   _sqlx_migrations table, ignore_missing (newer DB opens in older
   binary), checksum validation, 38->39 recency renumber fix. *)
let sqlx_migrations_ddl =
  "CREATE TABLE IF NOT EXISTS _sqlx_migrations (version BIGINT PRIMARY KEY, \
   description TEXT NOT NULL, installed_on TIMESTAMP NOT NULL DEFAULT \
   CURRENT_TIMESTAMP, success BOOLEAN NOT NULL, checksum BLOB NOT NULL, \
   execution_time BIGINT NOT NULL);"

(* migrations.rs with_opposite_line_endings: the same migration
   embedded with CRLF instead of LF (or vice versa); sqlx hashes
   the raw SQL, so the checksum differs. *)
let migration_with_opposite_line_endings (m : M.migration) =
  let alternate =
    if String.contains m.sql '\r' then begin
      let buf = Buffer.create (String.length m.sql) in
      String.iteri
        (fun i c ->
          if c = '\r' && i + 1 < String.length m.sql && m.sql.[i + 1] = '\n'
          then ()
          else Buffer.add_char buf c)
        m.sql;
      Buffer.contents buf
    end
    else begin
      let buf = Buffer.create (String.length m.sql * 2) in
      String.iter
        (fun c ->
          if c = '\n' then Buffer.add_string buf "\r\n"
          else Buffer.add_char buf c)
        m.sql;
      Buffer.contents buf
    end
  in
  { m with M.sql = alternate; M.checksum_hex = sha384_hex alternate }

(* Round 26: generalized migrator (migrations_tests.rs drives
   migrator_through / opposite-line-ending / released-binary
   migrators directly). A current schema needs only reads: the
   _sqlx_migrations DDL runs only when the table is absent, so
   reopening under another connection's writer reservation does
   not wait for the writer (sqlite.rs migrate()). *)
let run_migrations_list ~ignore_missing ~renumber_recency db_path migrations =
  R.mkdir_p (Filename.dirname db_path);
  let ensure_table =
    match
      query db_path [ "count(*)" ]
        "FROM sqlite_schema WHERE type = 'table' AND name = '_sqlx_migrations'"
    with
    | Ok ([ Some "0" ] :: _) -> exec_sql_ok db_path sqlx_migrations_ddl
    | Ok _ -> Ok ""
    | Error e -> Error e
  in
  match ensure_table with
  | Error e -> Error e
  | Ok _ -> (
      match
        query db_path [ "version"; "hex(checksum)"; "success" ]
          "FROM _sqlx_migrations ORDER BY version"
      with
      | Error e -> Error e
      | Ok applied_rows ->
          (* sqlx validate: a success=0 row is a dirty migration
             (MigrateError::Dirty) - refuse to open/apply further
             rather than guessing whether its DDL landed. Unknown
             (newer) versions are ignored: ignore_missing=true. *)
          let dirty =
            List.find_map
              (function
                | [ Some v; _; Some success ]
                  when success = "0" || success = "false" ->
                    int_of_string_opt v
                | _ -> None)
              applied_rows
          in
          let applied =
            List.filter_map
              (function
                | [ Some v; Some chk; _ ] ->
                    Option.map (fun v -> (v, String.lowercase_ascii chk))
                      (int_of_string_opt v)
                | _ -> None)
              applied_rows
          in
          (* sqlite.rs migrate(): version checks and changes share
             ONE transaction, retried on busy from a fresh snapshot.
             The CLI-child engine expresses that as one script:
             BEGIN IMMEDIATE; renumber; every pending migration with
             its _sqlx_migrations row; COMMIT. With .bail on, any
             failure exits the child and SQLite rolls the whole
             transaction back - no half-migrated schema, and a
             current schema needs only the read above. *)
          match dirty with
          | Some v ->
              Error
                (Printf.sprintf
                   "migration %d was previously applied but has not finished"
                   v)
          | None -> (
              let renumber_sql, applied =
                if renumber_recency && not (List.mem_assoc 39 applied) then
                  match
                    ( List.assoc_opt 38 applied,
                      List.find_opt
                        (fun (m : M.migration) -> m.version = 39)
                        migrations )
                  with
                  | Some chk, Some m39
                    when migration_checksum_matches m39 chk ->
                      ( Printf.sprintf
                          "UPDATE _sqlx_migrations SET version=39, \
                           description=%s WHERE version=38;\n"
                          (sql_text m39.description),
                        (39, chk) :: List.remove_assoc 38 applied )
                  | _ -> ("", applied)
                else ("", applied)
              in
              let rec plan pending = function
                | [] -> Ok (List.rev pending)
                | (m : M.migration) :: rest -> (
                    match List.assoc_opt m.version applied with
                    | Some chk when not (migration_checksum_matches m chk) ->
                        Error
                          (Printf.sprintf
                             "migration %d was previously applied but has been modified"
                             m.version)
                    | Some _ -> plan pending rest
                    | None -> plan (m :: pending) rest)
              in
              let missing =
                if ignore_missing then None
                else
                  List.find_opt
                    (fun (version, _) ->
                      not
                        (List.exists
                           (fun (m : M.migration) -> m.version = version)
                           migrations))
                    applied
              in
              match missing with
              | Some (version, _) ->
                  Error
                    (Printf.sprintf
                       "migration %d was previously applied but is missing in the resolved migrations"
                       version)
              | None -> (
              match plan [] migrations with
              | Error e -> Error e
              | Ok [] when renumber_sql = "" -> Ok ()
              | Ok pending ->
                  let script =
                    "BEGIN IMMEDIATE;\n" ^ renumber_sql
                    ^ String.concat ""
                        (List.map
                           (fun (m : M.migration) ->
                             Printf.sprintf
                               "%s\nINSERT INTO _sqlx_migrations \
                                (version, description, success, checksum, \
                                execution_time) VALUES (%d, %s, 1, x'%s', 0);\n"
                               m.sql m.version (sql_text m.description)
                               (sha384_hex m.sql))
                           pending)
                    ^ "COMMIT;\n"
                  in
                  (match exec_sql db_path script with
                   | Ok _ -> Ok ()
                   | Error e ->
                       let versions =
                         String.concat ","
                           (List.map
                              (fun (m : M.migration) ->
                                string_of_int m.version)
                              pending)
                       in
                       Error
                         (Printf.sprintf "migration(s) %s failed: %s" versions
                            e)))))

let run_migrations db_path kind =
  run_migrations_list ~ignore_missing:true
    ~renumber_recency:(kind = Db_state) db_path (db_migrations kind)
(* init / try_init (rollout/src/state_db.rs): opening a pool runs
   connection.rs initialization (empty databases adopt WAL +
   incremental auto_vacuum; existing settings preserved) before
   migrations. The CLI-child engine has no pooled connection to
   carry that state, so initialized paths are memoized per
   process; a path whose file vanished or is empty again is
   re-initialized. Round 20: init_db previously skipped
   initialize_connection entirely, so fresh databases kept
   auto_vacuum=0/journal=delete (logs init pin exposed it). *)
let initialized_db_paths : (string, int * int) Hashtbl.t = Hashtbl.create 16

let init_db ~codex_home kind =
  let path = db_path ~codex_home kind in
  let needs_initialize =
    (match (file_identity path, Hashtbl.find_opt initialized_db_paths path) with
     | Some identity, Some recorded -> identity <> recorded
     | _ -> true)
    || (try (Unix.stat path).Unix.st_size = 0 with _ -> true)
  in
  let initialize =
    if not needs_initialize then Ok ()
    else begin
      R.mkdir_p (Filename.dirname path);
      match
        initialize_connection path Journal_initialize_wal
          Database_runtime
      with
      | Ok _ ->
          (match file_identity path with
           | Some identity ->
               Hashtbl.replace initialized_db_paths path identity
           | None -> ());
          Ok ()
      | Error e -> Error e
    end
  in
  match initialize with
  | Error e -> Error e
  | Ok () -> (
      match run_migrations path kind with
      | Ok () -> Ok path
      | Error e -> Error e)

let init_all ~codex_home =
  let kinds =
    [ Db_state; Db_logs; Db_goals; Db_memories; Db_queue; Db_thread_history ]
  in
  List.fold_left
    (fun acc kind ->
      match (acc, init_db ~codex_home kind) with
      | Ok paths, Ok p -> Ok (p :: paths)
      | Error e, _ -> Error e
      | _, Error e -> Error e)
    (Ok []) kinds

(* ---- extract.rs + model/thread_metadata{,_builder}.rs projection ----
   source column is enum_to_string = serde JSON of SessionSource
   ("cli", {"subagent":{"other":"guardian"}}, ...), NOT the Display
   form; guardian detection parses that JSON back (extract.rs
   metadata_is_guardian_review). *)
type thread_metadata = {
  id : string;
  rollout_path : string;
  created_at : int64; (* epoch seconds *)
  updated_at : int64;
  recency_at : int64;
  created_at_ms : int64;
  updated_at_ms : int64;
  recency_at_ms : int64;
  source : string;
  history_mode : string;
  thread_source : string option;
  agent_nickname : string option;
  agent_role : string option;
  agent_path : string option;
  originator : string option;
  creator_user_id : string option;
  creator_account_id : string option;
  attached_thread_parent_id : string option;
  model_provider : string;
  model : string option;
  reasoning_effort : string option;
  cwd : string;
  title : string;
  name : string option;
  sandbox_policy : string;
  approval_mode : string;
  tokens_used : int64;
  has_user_event : bool;
  archived : bool;
  archived_at : int64 option;
  first_user_message : string option;
  preview : string option;
  cli_version : string option;
  memory_mode : string option;
  git_sha : string option;
  git_branch : string option;
  git_origin_url : string option;
}

let enum_to_string j =
  match j with J.String s -> s | other -> J.to_string other

let source_to_db_string source =
  enum_to_string (Codex_protocol_types.session_source_to_json source)

let is_guardian_review_source source =
  (* extract.rs: SessionSource::SubAgent(SubAgentSource::Other("guardian")) *)
  match J.of_string_result source with
  | Ok j -> (
      match J.find "subagent" j with
      | Some sub -> J.opt_string sub "other" = Some "guardian"
      | None -> false)
  | Error _ -> false

let metadata_is_guardian_review t = is_guardian_review_source t.source

(* PermissionProfile::read_only() serde (models.rs + permissions.rs):
   builder default sandbox_policy. *)
let read_only_sandbox_policy_json =
  "{\"type\":\"managed\",\"file_system\":{\"type\":\"restricted\",\
   \"entries\":[{\"path\":{\"type\":\"special\",\"value\":{\"kind\":\"root\"}},\
   \"access\":\"read\"}]},\"network\":\"restricted\"}"

(* normalize_cwd_for_state_db = normalize_for_path_comparison
   (canonicalize, WSL form on Windows) with fallback to the
   original spelling when canonicalization fails (round 18:
   was trailing-slash stripping only, so "<home>/." survived). *)
let normalize_cwd_for_state_db cwd =
  if cwd = "" then cwd
  else try Unix.realpath cwd with _ -> cwd

(* ThreadMetadataBuilder::build defaults (thread_metadata_builder.rs):
   approval on-request, sandbox read-only, guardian title/preview,
   created=updated=recency. *)
let builder_build ~rollout_path ~created_at_ms ~source
    (meta : Codex_protocol_types.session_meta option) ~default_provider =
  let guardian =
    match meta with
    | Some m -> (
        match m.source with
        | Codex_protocol_types.Source_sub_agent
            (Codex_protocol_types.Sub_other "guardian") ->
            true
        | _ -> false)
    | None -> is_guardian_review_source source
  in
  let history_mode =
    match meta with
    | Some m ->
        Codex_protocol_types.thread_history_mode_to_string m.history_mode
    | None -> "legacy"
  in
  {
    id = (match meta with Some m -> m.id | None -> "");
    rollout_path;
    created_at = Int64.div created_at_ms 1000L;
    updated_at = Int64.div created_at_ms 1000L;
    recency_at = Int64.div created_at_ms 1000L;
    created_at_ms;
    updated_at_ms = created_at_ms;
    recency_at_ms = created_at_ms;
    source;
    history_mode;
    thread_source =
      Option.bind meta (fun m ->
          Option.map Codex_protocol_types.thread_source_to_string
            m.thread_source);
    agent_nickname = Option.bind meta (fun m -> m.agent_nickname);
    agent_role = Option.bind meta (fun m -> m.agent_role);
    agent_path =
      (match Option.bind meta (fun m -> m.agent_path) with
       | Some _ as v -> v
       | None ->
           (* builder: agent_path.or_else(source.get_agent_path()) *)
           Option.bind meta (fun m ->
               Codex_protocol_types.session_source_get_agent_path m.source));
    originator =
      Option.bind meta (fun m ->
          if m.originator = "" then None else Some m.originator);
    creator_user_id = Option.bind meta (fun m -> m.creator_user_id);
    creator_account_id = Option.bind meta (fun m -> m.creator_account_id);
    attached_thread_parent_id = None;
    model_provider =
      (match Option.bind meta (fun m -> m.model_provider) with
       | Some p -> p
       | None -> default_provider);
    model = None;
    reasoning_effort = None;
    cwd =
      normalize_cwd_for_state_db
        (match meta with Some m -> m.cwd | None -> "");
    title = (if guardian then guardian_thread_title else "");
    name =
      (if guardian && history_mode = "paginated" then
         Some guardian_thread_title
       else None);
    sandbox_policy = read_only_sandbox_policy_json;
    approval_mode = "on-request";
    tokens_used = 0L;
    has_user_event = false;
    archived = false;
    archived_at = None;
    first_user_message = None;
    preview = (if guardian then Some guardian_thread_preview else None);
    cli_version = Option.map (fun (m : Codex_protocol_types.session_meta) -> m.cli_version) meta;
    memory_mode = Option.bind meta (fun m -> m.memory_mode);
    git_sha = None;
    git_branch = None;
    git_origin_url = None;
  }

(* protocol.rs strip_user_message_prefix / user_message_preview *)
let user_message_begin = "## My request for Codex:"

let strip_user_message_prefix text =
  let rec find i =
    if i + String.length user_message_begin > String.length text then None
    else if
      String.sub text i (String.length user_message_begin)
      = user_message_begin
    then Some i
    else find (i + 1)
  in
  match find 0 with
  | Some idx ->
      J.rust_trim
        (String.sub text
           (idx + String.length user_message_begin)
           (String.length text - idx - String.length user_message_begin))
  | None -> J.rust_trim text

let non_empty_array j key =
  match J.opt_array j key with Some (_ :: _) -> true | _ -> false

let user_message_preview j =
  let message =
    strip_user_message_prefix
      (Option.value (J.opt_string j "message") ~default:"")
  in
  if message <> "" then Some message
  else if
    non_empty_array j "images" || non_empty_array j "file_ids"
    || non_empty_array j "local_images"
  then Some "[Image]"
  else if
    non_empty_array j "audio" || non_empty_array j "audio_references"
    || non_empty_array j "local_audio"
  then Some "[Audio]"
  else None

let set_preview_if_empty t preview =
  match t.preview with Some _ -> t | None -> { t with preview }

let apply_user_message t j =
  let preview = user_message_preview j in
  let t =
    {
      t with
      has_user_event = true;
      first_user_message =
        (match t.first_user_message with None -> preview | v -> v);
    }
  in
  let t = set_preview_if_empty t preview in
  if t.title = "" then
    let title =
      strip_user_message_prefix
        (Option.value (J.opt_string j "message") ~default:"")
    in
    if title <> "" then { t with title } else t
  else t

(* delivered_prompt.rs (state/src/delivered_prompt.rs) *)
let strip_prefix p s =
  if
    String.length s >= String.length p
    && String.sub s 0 (String.length p) = p
  then
    Some
      (String.sub s (String.length p) (String.length s - String.length p))
  else None

let strip_suffix suf s =
  if
    String.length s >= String.length suf
    && String.sub s (String.length s - String.length suf)
         (String.length suf)
       = suf
  then Some (String.sub s 0 (String.length s - String.length suf))
  else None

let split_once sep s =
  let rec find i =
    if i + String.length sep > String.length s then None
    else if String.sub s i (String.length sep) = sep then
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length sep)
            (String.length s - i - String.length sep) )
    else find (i + 1)
  in
  find 0

let replace_all s from repl =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i >= String.length s then ()
    else if
      i + String.length from <= String.length s
      && String.sub s i (String.length from) = from
    then begin
      Buffer.add_string buf repl;
      go (i + String.length from)
    end
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0;
  Buffer.contents buf

let delegation_input text =
  match
    Option.bind (strip_prefix "<codex_delegation>" (J.rust_trim text))
      (strip_suffix "</codex_delegation>")
  with
  | None -> None
  | Some body -> (
      let body = J.rust_trim body in
      match split_once "</source_thread_id>" body with
      | None -> None
      | Some (head, fields) ->
          if strip_prefix "<source_thread_id>" head = None then None
          else
            (match split_once "<input>" fields with
             | None -> None
             | Some (_, input) -> (
                 match strip_suffix "</input>" input with
                 | None -> None
                 | Some input ->
                     Some
                       (input |> fun s -> replace_all s "&lt;" "<"
                        |> fun s -> replace_all s "&gt;" ">"
                        |> fun s -> replace_all s "&amp;" "&"))))

let cron_instructions text =
  match String.split_on_char '\n' text with
  | l1 :: l2 :: l3 :: l4 :: blank :: rest
    when strip_prefix "Automation: " l1 <> None
         && strip_prefix "Automation ID: " l2 <> None
         && strip_prefix "Automation memory: " l3 <> None
         && strip_prefix "Last run: " l4 <> None
         && J.rust_trim blank = "" ->
      let instructions = String.concat "\n" rest in
      if
        split_once "\nAutomation memory: " instructions <> None
        && split_once "\nLast run: " instructions <> None
      then None
      else Some instructions
  | _ -> None

let heartbeat_instructions text =
  match
    Option.bind (strip_prefix "<heartbeat>" (J.rust_trim text))
      (strip_suffix "</heartbeat>")
  with
  | None -> None
  | Some fields -> (
      let fields = J.rust_trim fields in
      let fields =
        match strip_prefix "<automation_id>" fields with
        | Some rest -> (
            match split_once "</automation_id>" rest with
            | Some (_, tail) -> J.rust_trim tail
            | None -> fields)
        | None -> fields
      in
      match strip_prefix "<current_time_iso>" fields with
      | None -> None
      | Some rest -> (
          match split_once "</current_time_iso>" rest with
          | None -> None
          | Some (_, body) -> (
              match
                Option.bind
                  (strip_prefix "<instructions>" (J.rust_trim body))
                  (strip_suffix "</instructions>")
              with
              | None -> None
              | Some instructions -> (
                  match split_once "\n" instructions with
                  | Some (opening, rest)
                    when J.rust_trim opening = "" -> (
                      (* rsplit_once '\n' *)
                      match
                        let rec rfind i =
                          if i < 0 then None
                          else if rest.[i] = '\n' then Some i
                          else rfind (i - 1)
                        in
                        rfind (String.length rest - 1)
                      with
                      | Some i
                        when J.rust_trim
                               (String.sub rest (i + 1)
                                  (String.length rest - i - 1))
                             = "" ->
                          let prompt = String.sub rest 0 i in
                          Some
                            (Option.value
                               (strip_suffix "\r" prompt)
                               ~default:prompt)
                      | _ -> Some instructions)
                  | _ -> Some instructions))))

let delivered_prompt_preview_of_output j =
  (* j = TurnItem::FunctionCallOutput JSON *)
  let kind = J.opt_string j "kind" in
  let namespace = J.opt_string j "namespace" in
  let name = Option.value (J.opt_string j "name") ~default:"" in
  let output_text = J.opt_string j "output" in
  let automation =
    match output_text with
    | None -> None
    | Some text ->
        let is_automation =
          match kind with
          | Some "automation" -> true
          | Some ("delegation" | "toolResult") -> false
          | _ ->
              (namespace = Some "agent" && name = "automation_run")
              || (namespace = Some "codex_app" && name = "automation_update")
        in
        if not is_automation then None
        else
          (match cron_instructions text with
           | Some _ as v -> v
           | None -> heartbeat_instructions text)
  in
  match automation with
  | Some instructions when J.rust_trim instructions <> "" ->
      Some instructions
  | _ -> (
      let legacy_delegation =
        (namespace = Some "codex_app" || namespace = Some "codex_tui")
        && (name = "create_thread" || name = "send_message_to_thread")
      in
      let text =
        match (output_text, kind) with
        | Some text, Some "delegation" -> Some text
        | Some text, None when legacy_delegation -> Some text
        | _ -> None
      in
      match text with
      | None -> None
      | Some text ->
          let preview =
            Option.value (delegation_input text) ~default:text
          in
          if J.rust_trim preview = "" then None else Some preview)

(* extract.rs apply_event_msg, via the event's wire JSON so typed and
   Raw_event variants project identically. *)
let apply_event_msg t j =
  let guardian = metadata_is_guardian_review t in
  match J.opt_string j "type" with
  | Some "token_count" -> (
      match J.find "info" j with
      | Some info -> (
          match J.find "total_token_usage" info with
          | Some usage -> (
              match J.opt_int64 usage "total_tokens" with
              | Some total ->
                  { t with tokens_used = Int64.max total 0L }
              | None -> t)
          | None -> t)
      | None -> t)
  | Some "user_message" when not guardian -> apply_user_message t j
  | Some "item_completed" -> (
      match J.find "item" j with
      | Some item when not guardian -> (
          match J.opt_string item "type" with
          | Some "UserMessage" ->
              (* TurnItem::UserMessage -> as_legacy_user_message_event:
                 text inputs joined, media carried over *)
              let content = J.array_or item "content" in
              let message =
                content
                |> List.filter_map (fun c ->
                       if J.opt_string c "type" = Some "text" then
                         J.opt_string c "text"
                       else None)
                |> String.concat ""
              in
              (* Media arrays derive from UserInput content
                 parts, as as_legacy_user_message_event does;
                 the TurnItem itself carries no images/audio
                 fields (fix round 5). *)
              let parts kind =
                J.some
                  (J.Array
                     (List.filter
                        (fun c -> J.opt_string c "type" = Some kind)
                        content))
              in
              let legacy =
                J.obj
                  [
                    ("message", J.some (J.String message));
                    ("images", parts "image");
                    ("local_images", parts "localImage");
                    ("audio", parts "audio");
                    ("local_audio", parts "localAudio");
                  ]
              in
              apply_user_message t legacy
          | Some "FunctionCallOutput" ->
              set_preview_if_empty t (delivered_prompt_preview_of_output item)
          | _ -> t)
      | _ -> t)
  | Some "thread_goal_updated" when not guardian -> (
      match J.find "goal" j with
      | Some goal ->
          let objective =
            J.rust_trim
              (Option.value (J.opt_string goal "objective") ~default:"")
          in
          if objective = "" then t
          else set_preview_if_empty t (Some objective)
      | None -> t)
  | Some "thread_settings_applied" -> (
      match J.find "thread_settings" j with
      | Some s ->
          {
            t with
            model = J.opt_string s "model";
            model_provider =
              Option.value (J.opt_string s "model_provider_id")
                ~default:t.model_provider;
            reasoning_effort = J.opt_string s "reasoning_effort";
            cwd =
              normalize_cwd_for_state_db
                (Option.value (J.opt_string s "cwd") ~default:t.cwd);
            sandbox_policy =
              (match J.find "permission_profile" s with
               | Some p -> J.to_string p
               | None -> t.sandbox_policy);
            approval_mode =
              (match J.find "approval_policy" s with
               | Some p -> enum_to_string p
               | None -> t.approval_mode);
          }
      | None -> t)
  | _ -> t

(* extract.rs apply_rollout_item *)
let apply_rollout_item ~default_provider t item =
  let t =
    match item with
    | R.Item_session_meta line ->
        let m = line.meta in
        if t.id <> "" && t.id <> m.id then t
        (* fork-embedded source meta does not redefine the thread *)
        else
          {
            t with
            id = m.id;
            creator_user_id =
              (match t.creator_user_id with
               | Some _ as v -> v
               | None -> m.creator_user_id);
            creator_account_id =
              (match t.creator_account_id with
               | Some _ as v -> v
               | None -> m.creator_account_id);
            attached_thread_parent_id =
              (if m.attached_thread then m.forked_from_id else None);
            source = source_to_db_string m.source;
            originator =
              (match t.originator with
               | Some _ as v -> v
               | None ->
                   if m.originator = "" then None else Some m.originator);
            thread_source =
              Option.map Codex_protocol_types.thread_source_to_string
                m.thread_source;
            agent_nickname = m.agent_nickname;
            agent_role = m.agent_role;
            agent_path = m.agent_path;
            model_provider =
              Option.value m.model_provider ~default:t.model_provider;
            cli_version =
              (if m.cli_version = "" then t.cli_version
               else Some m.cli_version);
            cwd =
              (if m.cwd = "" then t.cwd
               else normalize_cwd_for_state_db m.cwd);
            memory_mode =
              (match m.memory_mode with Some _ as v -> v | None -> t.memory_mode);
            git_sha =
              (match line.git with
               | Some g -> g.commit_hash
               | None -> t.git_sha);
            git_branch =
              (match line.git with
               | Some g -> g.branch
               | None -> t.git_branch);
            git_origin_url =
              (match line.git with
               | Some g -> g.repository_url
               | None -> t.git_origin_url);
          }
    | R.Item_turn_context tc ->
        {
          t with
          cwd =
            (if t.cwd = "" then normalize_cwd_for_state_db tc.cwd
             else t.cwd);
          model = Some tc.model;
          reasoning_effort =
            Option.map Codex_config_types.reasoning_effort_to_string
              tc.effort;
          sandbox_policy =
            (match tc.permission_profile with
             | Some p ->
                 J.to_string (Codex_models.permission_profile_to_json p)
             | None -> t.sandbox_policy);
          approval_mode =
            enum_to_string
              (Codex_config_types.ask_for_approval_to_json
                 tc.approval_policy);
        }
    | R.Item_event_msg { event; _ } ->
        apply_event_msg t (Codex_protocol_types.event_msg_to_json event)
    | _ -> t
  in
  if t.model_provider = "" then { t with model_provider = default_provider }
  else t

(* extract.rs rollout_item_affects_thread_metadata *)
let rollout_item_affects_thread_metadata item =
  match item with
  | R.Item_session_meta _ | R.Item_turn_context _ -> true
  | R.Item_event_msg { event; _ } -> (
      let j = Codex_protocol_types.event_msg_to_json event in
      match J.opt_string j "type" with
      | Some
          ("token_count" | "user_message" | "thread_goal_updated"
          | "thread_settings_applied") ->
          true
      | Some "item_completed" -> (
          match J.find "item" j with
          | Some item ->
              J.opt_string item "type" = Some "UserMessage"
              || J.opt_string item "type" = Some "FunctionCallOutput"
          | None -> false)
      | _ -> false)
  | _ -> false

(* metadata.rs builder_from_items: first session_meta seeds (created
   from its timestamp), else canonical filename thread id + time. *)
let metadata_from_items ~rollout_path ?(default_provider = "openai") items =
  let first_meta =
    List.find_map
      (function R.Item_session_meta line -> Some line | _ -> None)
      items
  in
  let seed =
    match first_meta with
    | Some line -> (
        match R.parse_timestamp_ms line.meta.timestamp with
        | Some created_ms ->
            Some
              (builder_build ~rollout_path ~created_at_ms:created_ms
                 ~source:(source_to_db_string line.meta.source)
                 (Some line.meta) ~default_provider)
        | None -> None)
    | None -> None
  in
  let seed =
    match seed with
    | Some _ as v -> v
    | None -> (
        match
          R.parse_rollout_file_name
            (Filename.basename
               (Codex_rollout_filesystem.plain_rollout_path rollout_path))
        with
        | Some f -> (
            (* filename timestamp YYYY-MM-DDTHH-MM-SS, UTC *)
            let ts =
              String.mapi
                (fun i c ->
                  if i = 10 then 'T'
                  else if i = 13 || i = 16 then ':'
                  else c)
                f.timestamp
              ^ "Z"
            in
            match R.parse_timestamp_ms ts with
            | Some created_ms ->
                let base =
                  builder_build ~rollout_path ~created_at_ms:created_ms
                    ~source:"vscode" None ~default_provider
                in
                Some { base with id = f.thread_id }
            | None -> None)
        | None -> None)
  in
  Option.map
    (fun seed ->
      let t =
        List.fold_left (apply_rollout_item ~default_provider) seed items
      in
      (* git info seeded from builder when fold saw no git *)
      match first_meta with
      | Some { git = Some g; _ } ->
          {
            t with
            git_sha =
              (match t.git_sha with Some _ as v -> v | None -> g.commit_hash);
            git_branch =
              (match t.git_branch with Some _ as v -> v | None -> g.branch);
            git_origin_url =
              (match t.git_origin_url with
               | Some _ as v -> v
               | None -> g.repository_url);
          }
      | _ -> t)
    seed

(* metadata.rs forked_from_ordinal_exclusive (round 18): the
   explicit cutoff wins; a legacy history base is only safe when
   it names the logical parent directly or the current file is
   the thread's original rollout (rollout id = thread id). An
   ambiguous legacy revert omits the cutoff. No parent, no
   cutoff, whatever the explicit field says. *)
let forked_from_ordinal_exclusive
    (meta : Codex_protocol_types.session_meta) rollout_path =
  match meta.forked_from_id with
  | None -> None
  | Some parent_id -> (
      match meta.forked_from_ordinal_exclusive with
      | Some _ as cutoff -> cutoff
      | None -> (
          match meta.history_base with
          | Some base
            when base.thread_id = parent_id
                 || (match rollout_path with
                     | Some path -> (
                         match
                           R.parse_rollout_file_name
                             (Filename.basename
                                (Codex_rollout_filesystem
                                 .plain_rollout_path path))
                         with
                         | Some f -> f.rollout_id = meta.id
                         | None -> false)
                     | None -> false) ->
              Some base.end_ordinal_exclusive
          | _ -> None))

(* model/thread_metadata.rs prefer_existing_git_info /
   prefer_existing_explicit_title (round 18). Paginated on both
   sides copies the whole git tuple (a NULL is an explicit
   clear); otherwise each existing Some field wins. *)
let prefer_existing_git_info t existing =
  if t.history_mode = "paginated" && existing.history_mode = "paginated"
  then
    {
      t with
      git_sha = existing.git_sha;
      git_branch = existing.git_branch;
      git_origin_url = existing.git_origin_url;
    }
  else
    {
      t with
      git_sha =
        (match existing.git_sha with Some _ as v -> v | None -> t.git_sha);
      git_branch =
        (match existing.git_branch with
         | Some _ as v -> v
         | None -> t.git_branch);
      git_origin_url =
        (match existing.git_origin_url with
         | Some _ as v -> v
         | None -> t.git_origin_url);
    }

let prefer_existing_explicit_title t existing =
  let existing_title = String.trim existing.title in
  if
    existing_title = ""
    || Option.map String.trim existing.first_user_message
       = Some existing_title
  then t
  else
    let title = String.trim t.title in
    if
      title = ""
      || Option.map String.trim t.first_user_message = Some title
      || (title = guardian_thread_title && metadata_is_guardian_review t)
    then { t with title = existing.title }
    else t

(* metadata.rs extract_metadata_from_rollout (round 18,
   executable outcome): load stored items (unknown history_mode
   is a hard error, empty file likewise), builder from the first
   session_meta (inherited parent meta never redefines creator),
   fold every item, updated/recency from file mtime, memory_mode
   from the LATEST session_meta that carries one, parse error
   count carried through. *)
type extraction_outcome = {
  outcome_metadata : thread_metadata;
  outcome_memory_mode : string option;
  outcome_parse_errors : int;
}

let extract_metadata_from_rollout_outcome ~rollout_path
    ?(default_provider = "openai") () =
  match Codex_rollout_filesystem.read_rollout_lines rollout_path with
  | Error e -> Error e
  | Ok lines -> (
      match R.load_stored_items_of_lines lines with
      | Error e ->
          Error
            (if e = "empty session file" then
               Printf.sprintf "empty session file: %s" rollout_path
             else e)
      | Ok (parsed, _thread_id, parse_errors) ->
          let items =
            List.map (fun (l : R.rollout_line) -> l.item) parsed
          in
          if items = [] then
            Error (Printf.sprintf "empty session file: %s" rollout_path)
          else
            match
              metadata_from_items ~rollout_path ~default_provider items
            with
            | None ->
                Error
                  (Printf.sprintf "rollout missing metadata builder: %s"
                     rollout_path)
            | Some metadata ->
                let metadata =
                  match
                    Codex_rollout_filesystem.existing_rollout_path
                      rollout_path
                  with
                  | Some p -> (
                      try
                        let ms =
                          Int64.of_float
                            ((Unix.stat p).Unix.st_mtime *. 1000.0)
                        in
                        {
                          metadata with
                          updated_at = Int64.div ms 1000L;
                          updated_at_ms = ms;
                          recency_at = Int64.div ms 1000L;
                          recency_at_ms = ms;
                        }
                      with _ -> metadata)
                  | None -> metadata
                in
                let memory_mode =
                  List.rev items
                  |> List.find_map (function
                       | R.Item_session_meta line -> line.meta.memory_mode
                       | _ -> None)
                in
                Ok
                  {
                    outcome_metadata = metadata;
                    outcome_memory_mode = memory_mode;
                    outcome_parse_errors = parse_errors;
                  })

(* upsert into threads, only columns that exist (old-schema DBs that
   have not migrated yet still accept a projection write; after
   run_migrations the full column set is present). Conflict update
   preserves an existing explicit name/title/preview/git when the
   incoming value is empty (runtime/threads.rs upsert guards). *)
let threads_columns db_path =
  match query db_path [ "name" ] "FROM pragma_table_info('threads')" with
  | Ok rows -> List.filter_map (function [ Some n ] -> Some n | _ -> None) rows
  | Error _ -> []

let upsert_thread db_path (t : thread_metadata) =
  let cols = threads_columns db_path in
  let fields =
    [
      ("id", sql_text t.id);
      ("rollout_path", sql_text t.rollout_path);
      ("created_at", sql_int64 t.created_at);
      ("updated_at", sql_int64 t.updated_at);
      ("recency_at", sql_int64 t.recency_at);
      ("created_at_ms", sql_int64 t.created_at_ms);
      ("updated_at_ms", sql_int64 t.updated_at_ms);
      ("recency_at_ms", sql_int64 t.recency_at_ms);
      ("source", sql_text t.source);
      ("history_mode", sql_text t.history_mode);
      ("thread_source", sql_text_opt t.thread_source);
      ("agent_nickname", sql_text_opt t.agent_nickname);
      ("agent_role", sql_text_opt t.agent_role);
      ("agent_path", sql_text_opt t.agent_path);
      ("originator", sql_text_opt t.originator);
      ("creator_user_id", sql_text_opt t.creator_user_id);
      ("creator_account_id", sql_text_opt t.creator_account_id);
      ("attached_thread_parent_id", sql_text_opt t.attached_thread_parent_id);
      ("model_provider", sql_text t.model_provider);
      ("model", sql_text_opt t.model);
      ("reasoning_effort", sql_text_opt t.reasoning_effort);
      ("cwd", sql_text t.cwd);
      ("title", sql_text t.title);
      ("name", sql_text_opt t.name);
      ("sandbox_policy", sql_text t.sandbox_policy);
      ("approval_mode", sql_text t.approval_mode);
      ("tokens_used", sql_int64 t.tokens_used);
      ("has_user_event", sql_bool t.has_user_event);
      ("archived", sql_bool t.archived);
      ("archived_at", match t.archived_at with None -> "NULL" | Some v -> sql_int64 v);
      ( "first_user_message",
        sql_text (Option.value t.first_user_message ~default:"") );
      ("preview", sql_text (Option.value t.preview ~default:""));
      ("cli_version", sql_text (Option.value t.cli_version ~default:""));
      ("memory_mode", sql_text (Option.value t.memory_mode ~default:"enabled"));
      ("git_sha", sql_text_opt t.git_sha);
      ("git_branch", sql_text_opt t.git_branch);
      ("git_origin_url", sql_text_opt t.git_origin_url);
    ]
    |> List.filter (fun (k, _) -> List.mem k cols)
  in
  let names = fields |> List.map fst |> String.concat ", " in
  let values = fields |> List.map snd |> String.concat ", " in
  let preserve_empty k =
    Printf.sprintf
      "%s=CASE WHEN excluded.%s IS NULL OR excluded.%s='' THEN threads.%s \
       ELSE excluded.%s END"
      k k k k k
  in
  let updates =
    fields
    (* memory_mode: plain upsert is COALESCE(NULL, existing) --
       creation seeds it, updates never overwrite it (round 18);
       set_thread_memory_mode is the only writer. *)
    |> List.filter (fun (k, _) ->
           k <> "id" && k <> "created_at" && k <> "created_at_ms"
           && k <> "memory_mode")
    |> List.map (fun (k, _) ->
           match k with
           | "name" | "title" | "preview" | "first_user_message" | "git_sha"
           | "git_branch" | "git_origin_url" | "originator" ->
               preserve_empty k
           | _ -> k ^ "=excluded." ^ k)
    |> String.concat ", "
  in
  exec_sql_ok db_path
    (Printf.sprintf
       "INSERT INTO threads (%s) VALUES (%s) ON CONFLICT(id) DO UPDATE SET %s;"
       names values updates)
  |> Result.map ignore

let file_mtime_ms path =
  match Codex_rollout_filesystem.existing_rollout_path path with
  | None -> None
  | Some p -> (
      try
        Some
          (Int64.of_float
             ((Unix.stat p).Unix.st_mtime *. 1000.0))
      with _ -> None)

(* reconcile_rollout_from_disk (state_db.rs + metadata.rs
   extract_metadata_from_rollout): scan file (plain or .zst, legacy
   tolerant), fold, updated/recency from file mtime, upsert. An
   existing row pointing at a different rollout path is left alone
   (filesystem repair must not steal SQLite's selected rollout). *)
let reconcile_rollout ~codex_home ?sqlite_home
    ?(default_provider = "openai") ?archived_only ?name_index_home
    rollout_path =
  let sqlite_home = Option.value sqlite_home ~default:codex_home in
  match init_db ~codex_home:sqlite_home Db_state with
  | Error e -> Error e
  | Ok db -> (
      match
        extract_metadata_from_rollout_outcome ~rollout_path
          ~default_provider ()
      with
      | Error e -> Error e
      | Ok outcome ->
          let metadata = outcome.outcome_metadata in
          let memory_mode =
            Option.value outcome.outcome_memory_mode ~default:"enabled"
          in
          let metadata =
            { metadata with cwd = normalize_cwd_for_state_db metadata.cwd }
          in
          (* existing row probe (get_thread_row is defined
             with the read surface below): the fields the
             prefer-existing rules consult *)
          let existing =
            match
              query db
                [
                  "rollout_path";
                  "title";
                  "first_user_message";
                  "history_mode";
                  "git_sha";
                  "git_branch";
                  "git_origin_url";
                ]
                ("FROM threads WHERE id=" ^ sql_text metadata.id)
            with
            | Ok
                ([
                   rollout_path;
                   title;
                   first_user_message;
                   history_mode;
                   git_sha;
                   git_branch;
                   git_origin_url;
                 ]
                 :: _) ->
                Some
                  {
                    metadata with
                    rollout_path =
                      Option.value rollout_path ~default:"";
                    title = Option.value title ~default:"";
                    first_user_message;
                    history_mode =
                      (match history_mode with
                       | Some mode when mode <> "" -> mode
                       | _ -> "legacy");
                    git_sha;
                    git_branch;
                    git_origin_url;
                  }
            | _ -> None
          in
          (* Filesystem repair may seed a missing row, but must
             not change an existing row's selected rollout path
             (revert leaves several immutable rollouts). *)
          if
            match existing with
            | Some existing -> existing.rollout_path <> rollout_path
            | None -> false
          then Ok ()
          else
            (* Paginated metadata updates are SQLite-only: seed
               memory_mode from the rollout only for a missing
               row or a legacy rollout. *)
            let restore_memory_mode =
              existing = None || metadata.history_mode = "legacy"
            in
            let metadata =
              match existing with
              | Some existing ->
                  metadata
                  |> (fun m -> prefer_existing_git_info m existing)
                  |> fun m -> prefer_existing_explicit_title m existing
              | None -> (
                  match name_index_home with
                  | Some home -> (
                      (* Seed the saved name when title search
                         repairs a missing row. *)
                      match
                        Codex_rollout_filesystem.find_thread_names_by_ids
                          home [ metadata.id ]
                      with
                      | [ (_, name) ] when name <> "" ->
                          { metadata with name = Some name }
                      | _ -> metadata)
                  | None -> metadata)
            in
            let metadata =
              match archived_only with
              | Some true when metadata.archived_at = None ->
                  {
                    metadata with
                    archived_at = Some metadata.updated_at;
                    archived = true;
                  }
              | Some true -> { metadata with archived = true }
              | Some false ->
                  { metadata with archived_at = None; archived = false }
              | None -> metadata
            in
            (match upsert_thread db metadata with
             | Error e -> Error e
             | Ok () ->
                 if restore_memory_mode then
                   (* set_thread_memory_mode's UPDATE, inlined:
                      its definition sits with the runtime
                      surface below *)
                   match
                     exec_sql_ok db
                       (Printf.sprintf
                          "UPDATE threads SET memory_mode=%s WHERE \
                           id=%s;"
                          (sql_text memory_mode) (sql_text metadata.id))
                   with
                   | Ok _ -> Ok ()
                   | Error e -> Error e
                 else Ok ()))

(* Incremental write path (state_db.rs apply_rollout_items): fold the
   new items onto the existing row (or a fresh builder seed from the
   items themselves) and upsert; updated/recency advance to now
   unless overridden. Items that cannot affect metadata still bump
   updated_at, matching the recorder's touch behaviour. *)
let get_thread_row db id =
  let cols = threads_columns db in
  let wanted =
    [
      "id"; "rollout_path"; "created_at"; "updated_at"; "recency_at";
      "created_at_ms"; "updated_at_ms"; "recency_at_ms"; "source";
      "history_mode"; "thread_source"; "agent_nickname"; "agent_role";
      "agent_path"; "originator"; "creator_user_id"; "creator_account_id";
      "attached_thread_parent_id"; "model_provider"; "model";
      "reasoning_effort"; "cwd"; "title"; "name"; "sandbox_policy";
      "approval_mode"; "tokens_used"; "has_user_event"; "archived";
      "archived_at"; "first_user_message"; "preview"; "cli_version";
      "memory_mode"; "git_sha"; "git_branch"; "git_origin_url";
    ]
  in
  let present = List.filter (fun c -> List.mem c cols) wanted in
  match
    query db present ("FROM threads WHERE id=" ^ sql_text id)
  with
  | Error e -> Error e
  | Ok [] -> Ok None
  | Ok (row :: _) ->
      let get k =
        let rec go ks vs =
          match (ks, vs) with
          | k' :: ks', v :: vs' -> if k' = k then v else go ks' vs'
          | _ -> None
        in
        go present row
      in
      let get_i64 k =
        match get k with
        | Some s -> Option.value (Int64.of_string_opt s) ~default:0L
        | None -> 0L
      in
      let get_str k = Option.value (get k) ~default:"" in
      let empty_none = function Some "" | None -> None | v -> v in
      Ok
        (Some
           {
             id = get_str "id";
             rollout_path = get_str "rollout_path";
             created_at = get_i64 "created_at";
             updated_at = get_i64 "updated_at";
             recency_at = get_i64 "recency_at";
             created_at_ms = get_i64 "created_at_ms";
             updated_at_ms = get_i64 "updated_at_ms";
             recency_at_ms = get_i64 "recency_at_ms";
             source = get_str "source";
             history_mode =
               (match get "history_mode" with
                | Some s when s <> "" -> s
                | _ -> "legacy");
             thread_source = empty_none (get "thread_source");
             agent_nickname = get "agent_nickname";
             agent_role = get "agent_role";
             agent_path = get "agent_path";
             originator = get "originator";
             creator_user_id = get "creator_user_id";
             creator_account_id = get "creator_account_id";
             attached_thread_parent_id = get "attached_thread_parent_id";
             model_provider = get_str "model_provider";
             model = get "model";
             reasoning_effort = get "reasoning_effort";
             cwd = get_str "cwd";
             title = get_str "title";
             name = get "name";
             sandbox_policy = get_str "sandbox_policy";
             approval_mode = get_str "approval_mode";
             tokens_used = get_i64 "tokens_used";
             has_user_event = get "has_user_event" = Some "1";
             archived = get "archived" = Some "1";
             archived_at =
               (match get "archived_at" with
                | Some s -> Int64.of_string_opt s
                | None -> None);
             first_user_message = empty_none (get "first_user_message");
             preview = empty_none (get "preview");
             cli_version = empty_none (get "cli_version");
             memory_mode = empty_none (get "memory_mode");
             git_sha = get "git_sha";
             git_branch = get "git_branch";
             git_origin_url = get "git_origin_url";
           })

let get_thread ~codex_home id =
  match init_db ~codex_home Db_state with
  | Error e -> Error e
  | Ok db -> get_thread_row db id

let apply_rollout_items ~codex_home ?(default_provider = "openai")
    ?updated_at_ms rollout_path items =
  match init_db ~codex_home Db_state with
  | Error e -> Error e
  | Ok db -> (
      let seed_from_items =
        metadata_from_items ~rollout_path ~default_provider items
      in
      let existing =
        match seed_from_items with
        | Some t -> (
            match get_thread_row db t.id with
            | Ok v -> v
            | Error _ -> None)
        | None -> None
      in
      match (existing, seed_from_items) with
      | None, None ->
          Error
            (Printf.sprintf
               "state db apply_rollout_items missing builder: %s"
               rollout_path)
      | Some base, _ | None, Some base ->
          let t =
            List.fold_left (apply_rollout_item ~default_provider) base items
          in
          let now_ms =
            match updated_at_ms with
            | Some ms -> ms
            | None -> Int64.of_float (Unix.gettimeofday () *. 1000.0)
          in
          let t =
            {
              t with
              rollout_path;
              updated_at = Int64.div now_ms 1000L;
              updated_at_ms = now_ms;
              recency_at = Int64.div now_ms 1000L;
              recency_at_ms = now_ms;
            }
          in
          upsert_thread db t)

(* Write-after projection: append to the rollout file (materializing
   .zst first) and project the same item into SQLite in one call.
   This is the recorder wiring point other tracks call; a projection
   failure is reported, never silently dropped (CONTRACT 5), but the
   rollout line is already durable when it is reported. *)
let append_and_project ~codex_home ?(default_provider = "openai") rollout_path
    item =
  match Codex_rollout_filesystem.append_rollout_item rollout_path item with
  | Error e -> Error e
  | Ok () ->
      if rollout_item_affects_thread_metadata item then
        apply_rollout_items ~codex_home ~default_provider rollout_path [ item ]
      else
        (* still advance updated_at for an existing row *)
        (match
           Codex_rollout_filesystem.extract_metadata_from_rollout rollout_path
         with
         | Ok summary -> (
             match summary.thread_id with
             | Some id ->
                 let now_ms =
                   Int64.of_float (Unix.gettimeofday () *. 1000.0)
                 in
                 (match init_db ~codex_home Db_state with
                  | Error e -> Error e
                  | Ok db ->
                      exec_sql_ok db
                        (Printf.sprintf
                           "UPDATE threads SET updated_at=%Ld, \
                            updated_at_ms=%Ld, recency_at=%Ld, \
                            recency_at_ms=%Ld WHERE id=%s;"
                           (Int64.div now_ms 1000L) now_ms
                           (Int64.div now_ms 1000L) now_ms (sql_text id))
                      |> Result.map ignore)
             | None -> Ok ())
         | Error _ -> Ok ())

(* Read path (state_db.rs list_threads_db, reduced filter set):
   archived flag, sort by updated/recency/created desc, stale rows
   whose rollout file (plain or .zst) is gone are skipped. *)
let list_threads ~codex_home ~archived ~limit =
  match init_db ~codex_home Db_state with
  | Error e -> Error e
  | Ok db -> (
      match
        query db [ "id" ]
          (Printf.sprintf
             "FROM threads WHERE archived=%d ORDER BY recency_at_ms DESC, \
              updated_at_ms DESC, id DESC LIMIT %d"
             (if archived then 1 else 0) (max limit 0))
      with
      | Error e -> Error e
      | Ok rows ->
          Ok
            (List.filter_map
               (function
                 | [ Some id ] -> (
                     match get_thread_row db id with
                     | Ok (Some t)
                       when Codex_rollout_filesystem.existing_rollout_path
                              t.rollout_path
                            <> None ->
                         Some t
                     | _ -> None)
                 | _ -> None)
               rows))

let list_threads_db ~codex_home ~archived ~limit =
  let db = db_path ~codex_home Db_state in
  let cols = threads_columns db in
  (* old-schema DB: select only columns that exist, NULL otherwise *)
  let col c = if List.mem c cols then c else "NULL" in
  query db
    [ col "id"; col "rollout_path"; col "title"; col "cwd"; col "updated_at" ]
    (Printf.sprintf
       "FROM threads WHERE %s ORDER BY %s DESC, id DESC LIMIT %d"
       (if List.mem "archived" cols then
          Printf.sprintf "archived=%d" (if archived then 1 else 0)
        else "1=1")
       (col "updated_at") limit)

let find_rollout_path_by_id ~codex_home id =
  let db = db_path ~codex_home Db_state in
  if not (Sys.file_exists db) then Ok None
  else
    match
      query db [ "rollout_path" ] ("FROM threads WHERE id=" ^ sql_text id)
    with
    | Ok ([ Some p ] :: _) -> (
        (* resolve .zst sibling like list_threads_db does *)
        match Codex_rollout_filesystem.existing_rollout_path p with
        | Some existing -> Ok (Some existing)
        | None -> Ok (Some p))
    | Ok _ -> Ok None
    | Error e -> Error e

let touch_thread_updated_at ~codex_home id ts =
  match init_db ~codex_home Db_state with
  | Error e -> Error e
  | Ok db ->
      let cols = threads_columns db in
      let sets =
        [ ("updated_at", ts); ("updated_at_ms", Int64.mul ts 1000L) ]
        |> List.filter (fun (k, _) -> List.mem k cols)
        |> List.map (fun (k, v) -> Printf.sprintf "%s=%Ld" k v)
        |> String.concat ", "
      in
      if sets = "" then Ok ()
      else
        exec_sql_ok db
          (Printf.sprintf "UPDATE threads SET %s WHERE id=%s;" sets
             (sql_text id))
        |> Result.map ignore

(* audit.rs *)
let read_thread_rollout_paths ~codex_home =
  query (db_path ~codex_home Db_state) [ "id"; "rollout_path" ]
    "FROM threads ORDER BY id"

(* delivered_prompt.rs simple preview (kept for existing callers) *)
let delivered_prompt_preview text =
  let t = J.rust_trim text in
  if String.length t <= 200 then t else String.sub t 0 200

(* model/thread_goal.rs status spellings *)
type thread_goal_status =
  | Goal_active | Goal_paused | Goal_blocked | Goal_usage_limited
  | Goal_budget_limited | Goal_complete

let thread_goal_status_to_string = function
  | Goal_active -> "active"
  | Goal_paused -> "paused"
  | Goal_blocked -> "blocked"
  | Goal_usage_limited -> "usageLimited"
  | Goal_budget_limited -> "budgetLimited"
  | Goal_complete -> "complete"

(* sqlite/rollout_images.rs *)
let image_db_path ~codex_home = db_path ~codex_home Db_rollout_images

let has_thread_images ~codex_home thread_id =
  match
    query (image_db_path ~codex_home) [ "count(*)" ]
      ("FROM image_owners WHERE thread_id=" ^ sql_text thread_id)
  with
  | Ok ([ Some n ] :: _) -> int_of_string_opt n |> Option.value ~default:0 > 0
  | _ -> false

(* validation.rs quick check *)
let sqlite_quick_check db_path =
  match query db_path [ "quick_check" ] "FROM pragma_quick_check" with
  | Ok ([ Some "ok" ] :: _) -> Ok true
  | Ok rows -> Ok (rows = [ [ Some "ok" ] ])
  | Error e -> Error e

(* ---- rollout images DB (state/src/sqlite/rollout_images.rs +
   rollout/src/images.rs): digest = BLAKE3(bytes) hex, reference
   token "@codex-rollout-image:{digest,prefix,dimensions?}".
   BLAKE3 transcribed from the spec (no ococ blake3 to reuse);
   single-threaded tree hash, 32-byte root output. ---- *)
module Blake3 = struct
  let iv =
    [| 0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
       0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l |]

  let msg_permutation = [| 2; 6; 3; 10; 7; 0; 4; 13; 1; 11; 12; 5; 9; 14; 15; 8 |]
  let chunk_start = 1
  let chunk_end = 2
  let parent = 4
  let root = 8

  let rotr x n =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))

  let g state a b c d x y =
    let open Int32 in
    state.(a) <- add (add state.(a) state.(b)) x;
    state.(d) <- rotr (logxor state.(d) state.(a)) 16;
    state.(c) <- add state.(c) state.(d);
    state.(b) <- rotr (logxor state.(b) state.(c)) 12;
    state.(a) <- add (add state.(a) state.(b)) y;
    state.(d) <- rotr (logxor state.(d) state.(a)) 8;
    state.(c) <- add state.(c) state.(d);
    state.(b) <- rotr (logxor state.(b) state.(c)) 7

  let round state m =
    g state 0 4 8 12 m.(0) m.(1);
    g state 1 5 9 13 m.(2) m.(3);
    g state 2 6 10 14 m.(4) m.(5);
    g state 3 7 11 15 m.(6) m.(7);
    g state 0 5 10 15 m.(8) m.(9);
    g state 1 6 11 12 m.(10) m.(11);
    g state 2 7 8 13 m.(12) m.(13);
    g state 3 4 9 14 m.(14) m.(15)

  let permute m = Array.init 16 (fun i -> m.(msg_permutation.(i)))

  let compress cv block_words counter block_len flags =
    let state =
      [| cv.(0); cv.(1); cv.(2); cv.(3); cv.(4); cv.(5); cv.(6); cv.(7);
         iv.(0); iv.(1); iv.(2); iv.(3);
         Int64.to_int32 counter;
         Int64.to_int32 (Int64.shift_right_logical counter 32);
         Int32.of_int block_len; Int32.of_int flags |]
    in
    let m = ref block_words in
    for r = 0 to 6 do
      round state !m;
      if r < 6 then m := permute !m
    done;
    Array.init 16 (fun i ->
        if i < 8 then Int32.logxor state.(i) state.(i + 8)
        else Int32.logxor state.(i) cv.(i - 8))

  type output = {
    input_cv : int32 array;
    block_words : int32 array;
    counter : int64;
    block_len : int;
    flags : int;
  }

  let chaining_value out =
    Array.sub
      (compress out.input_cv out.block_words out.counter out.block_len
         out.flags)
      0 8

  let words_of_block s offset len =
    Array.init 16 (fun i ->
        let word = ref 0l in
        for j = 0 to 3 do
          let idx = offset + (i * 4) + j in
          let byte = if idx < offset + len then Char.code s.[idx] else 0 in
          word :=
            Int32.logor !word (Int32.shift_left (Int32.of_int byte) (8 * j))
        done;
        !word)

  (* one chunk: up to 1024 bytes, counter = chunk index *)
  let chunk_output s offset len chunk_counter =
    let cv = ref (Array.copy iv) in
    let blocks = max 1 ((len + 63) / 64) in
    let out = ref None in
    for b = 0 to blocks - 1 do
      let block_offset = offset + (b * 64) in
      let block_len = min 64 (offset + len - block_offset) in
      let block_len = max block_len 0 in
      let flags =
        (if b = 0 then chunk_start else 0)
        lor if b = blocks - 1 then chunk_end else 0
      in
      let o =
        {
          input_cv = !cv;
          block_words = words_of_block s block_offset block_len;
          counter = chunk_counter;
          block_len;
          flags;
        }
      in
      if b = blocks - 1 then out := Some o else cv := chaining_value o
    done;
    match !out with Some o -> o | None -> assert false

  let parent_output left_cv right_cv =
    let block_words = Array.append left_cv right_cv in
    {
      input_cv = Array.copy iv;
      block_words;
      counter = 0L;
      block_len = 64;
      flags = parent;
    }

  (* largest power-of-two number of chunks strictly below total *)
  let left_len total_len =
    let chunks = (total_len + 1023) / 1024 in
    let rec pow2 n = if n * 2 < chunks then pow2 (n * 2) else n in
    pow2 1 * 1024

  let rec hash_output s offset len chunk_counter =
    if len <= 1024 then chunk_output s offset len chunk_counter
    else
      let left = left_len len in
      let left_out = hash_output s offset left chunk_counter in
      let right_out =
        hash_output s (offset + left) (len - left)
          (Int64.add chunk_counter (Int64.of_int (left / 1024)))
      in
      parent_output (chaining_value left_out) (chaining_value right_out)

  let hash_hex s =
    let out = hash_output s 0 (String.length s) 0L in
    let words =
      compress out.input_cv out.block_words 0L out.block_len
        (out.flags lor root)
    in
    let buf = Buffer.create 64 in
    for i = 0 to 7 do
      for j = 0 to 3 do
        Buffer.add_string buf
          (Printf.sprintf "%02x"
             (Int32.to_int
                (Int32.logand
                   (Int32.shift_right_logical words.(i) (8 * j))
                   0xffl)))
      done
    done;
    Buffer.contents buf
end

let valid_image_digest s =
  String.length s = 64
  && String.for_all
       (fun c -> (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
       s

(* base64 standard alphabet (images.rs STANDARD engine) *)
let base64_encode data =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length data + 2) / 3 * 4) in
  let n = String.length data in
  let rec go i =
    if i < n then begin
      let b0 = Char.code data.[i] in
      let b1 = if i + 1 < n then Char.code data.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code data.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[b0 lsr 2];
      Buffer.add_char buf alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then alphabet.[b2 land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_decode s =
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let clean =
    String.concat "" (String.split_on_char '\n' s)
    |> fun x -> String.concat "" (String.split_on_char '\r' x)
  in
  let n = String.length clean in
  if n mod 4 <> 0 then None
  else
    let buf = Buffer.create (n / 4 * 3) in
    let ok = ref true in
    let rec go i =
      if i < n && !ok then begin
        let vals =
          Array.init 4 (fun j ->
              let c = clean.[i + j] in
              if c = '=' then 0 else value c)
        in
        if Array.exists (fun v -> v < 0) vals then ok := false
        else begin
          let triple =
            (vals.(0) lsl 18) lor (vals.(1) lsl 12) lor (vals.(2) lsl 6)
            lor vals.(3)
          in
          Buffer.add_char buf (Char.chr ((triple lsr 16) land 255));
          if clean.[i + 2] <> '=' then
            Buffer.add_char buf (Char.chr ((triple lsr 8) land 255));
          if clean.[i + 3] <> '=' then
            Buffer.add_char buf (Char.chr (triple land 255));
          go (i + 4)
        end
      end
    in
    go 0;
    if !ok then Some (Buffer.contents buf) else None

type image_owner = { thread_id : string; session_id : string }

let image_reference_token ~digest ~prefix ?dimensions () =
  let fields =
    [
      ("digest", J.some (J.String digest));
      ("prefix", J.some (J.String prefix));
      ( "dimensions",
        match dimensions with
        | Some (w, h) -> J.some (J.Array [ J.int w; J.int h ])
        | None -> None );
    ]
  in
  Codex_rollout_filesystem.image_reference_prefix ^ J.to_string (J.obj fields)

let parse_image_reference_token value =
  match
    strip_prefix Codex_rollout_filesystem.image_reference_prefix value
  with
  | None -> None
  | Some json -> (
      match J.of_string_result json with
      | Error _ -> None
      | Ok j -> (
          match (J.opt_string j "digest", J.opt_string j "prefix") with
          | Some digest, Some prefix when valid_image_digest digest ->
              let dimensions =
                match J.opt_array j "dimensions" with
                | Some [ w; h ] -> (
                    match (J.as_int w, J.as_int h) with
                    | Some w, Some h when w > 0 && h > 0 -> Some (w, h)
                    | _ -> None)
                | _ -> None
              in
              Some (digest, prefix, dimensions)
          | _ -> None))

(* externalize: store bytes once by digest, record owner, return the
   reference token to persist in place of the inline data URL. *)
let store_rollout_image ~codex_home ~owner ~prefix bytes =
  match init_db ~codex_home Db_rollout_images with
  | Error e -> Error e
  | Ok db ->
      let digest = Blake3.hash_hex bytes in
      let script =
        Printf.sprintf
          "BEGIN;\n\
           INSERT INTO images (digest, bytes) VALUES (%s, x'%s') \
           ON CONFLICT(digest) DO UPDATE SET bytes = excluded.bytes WHERE images.bytes <> excluded.bytes;\n\
           INSERT INTO image_owners (thread_id, session_id, digest) \
           VALUES (%s, %s, %s) ON CONFLICT DO NOTHING;\n\
           COMMIT;"
          (sql_text digest) (hex_encode bytes) (sql_text owner.thread_id)
          (sql_text owner.session_id) (sql_text digest)
      in
      (match exec_sql_ok db script with
       | Ok _ -> Ok (image_reference_token ~digest ~prefix ())
       | Error e ->
           ignore (exec_sql db "ROLLBACK;");
           Error e)

(* externalize an inline data URL / bare base64 field value *)
let externalize_image_value ~codex_home ~owner value =
  if Codex_rollout_filesystem.is_rollout_image_reference value then Ok value
  else
    let prefix, encoded =
      match String.index_opt value ',' with
      | Some i when strip_prefix "data:" value <> None ->
          ( String.sub value 0 (i + 1),
            String.sub value (i + 1) (String.length value - i - 1) )
      | _ -> ("", value)
    in
    match base64_decode encoded with
    | None -> Error "invalid rollout image reference"
    | Some bytes -> store_rollout_image ~codex_home ~owner ~prefix bytes

(* hydrate: owner-authorized load; missing payload is None
   (UnavailableRolloutImages), malformed token is an Error. *)
let load_rollout_image ~codex_home ~owner token =
  match parse_image_reference_token token with
  | None ->
      if Codex_rollout_filesystem.is_rollout_image_reference token then
        Error "invalid rollout image reference"
      else Ok (Some token)
  | Some (digest, prefix, _dimensions) -> (
      let db = image_db_path ~codex_home in
      if not (Sys.file_exists db) then Ok None
      else
        match
          query db [ "hex(images.bytes)" ]
            (Printf.sprintf
               "FROM images JOIN image_owners ON \
                image_owners.digest = images.digest WHERE \
                image_owners.thread_id=%s AND \
                image_owners.session_id=%s AND images.digest=%s"
               (sql_text owner.thread_id) (sql_text owner.session_id)
               (sql_text digest))
        with
        | Ok ([ Some hex ] :: _) ->
            Ok (Some (prefix ^ base64_encode (hex_decode hex)))
        | Ok _ -> Ok None
        | Error e -> Error e)

(* images.rs externalize_rollout_images / hydrate_rollout_image_
   fields over rollout item JSON (round 18). Externalize: only
   typed slots, only inline parts the representation accepts,
   strict STANDARD base64 (undecodable payloads are left inline
   and never create the DB), 64MiB record budget by decoded
   bytes, distinct digests stored once with one owner entry,
   dimensions probed from the bytes, references published only
   after every batch commits. Hydrate: owner-checked load,
   digest of the stored bytes verified (corruption is
   InvalidData for a required slot, an invalid-replay count for
   a replay source), missing payloads reported as unavailable
   for the caller to project, malformed required references
   fail. *)
let image_write_batch_bytes = 16 * 1024 * 1024
let max_record_image_bytes = 64 * 1024 * 1024

let base64_decode_strict s =
  let n = String.length s in
  if n = 0 || n mod 4 <> 0 then None
  else
    let padding =
      if s.[n - 1] = '=' then if s.[n - 2] = '=' then 2 else 1 else 0
    in
    let body = String.sub s 0 (n - padding) in
    if
      String.exists
        (fun c ->
          not
            ((c >= 'A' && c <= 'Z')
             || (c >= 'a' && c <= 'z')
             || (c >= '0' && c <= '9')
             || c = '+' || c = '/'))
        body
    then None
    else base64_decode s

let image_dimensions_of_bytes bytes =
  let be32 i =
    (Char.code bytes.[i] lsl 24)
    lor (Char.code bytes.[i + 1] lsl 16)
    lor (Char.code bytes.[i + 2] lsl 8)
    lor Char.code bytes.[i + 3]
  in
  let le16 i = Char.code bytes.[i] lor (Char.code bytes.[i + 1] lsl 8) in
  let n = String.length bytes in
  if
    n >= 24
    && String.sub bytes 0 8 = "\x89PNG\r\n\x1a\n"
    && String.sub bytes 12 4 = "IHDR"
  then
    let w = be32 16 and h = be32 20 in
    if w > 0 && h > 0 then Some (w, h) else None
  else if n >= 10 && (String.sub bytes 0 6 = "GIF87a" || String.sub bytes 0 6 = "GIF89a")
  then
    let w = le16 6 and h = le16 8 in
    if w > 0 && h > 0 then Some (w, h) else None
  else if n >= 4 && bytes.[0] = '\xff' && bytes.[1] = '\xd8' then begin
    (* JPEG SOF0/SOF2 segment scan *)
    let rec scan i =
      if i + 9 >= n || bytes.[i] <> '\xff' then None
      else
        let marker = Char.code bytes.[i + 1] in
        if marker = 0xc0 || marker = 0xc2 then
          let h =
            (Char.code bytes.[i + 5] lsl 8) lor Char.code bytes.[i + 6]
          in
          let w =
            (Char.code bytes.[i + 7] lsl 8) lor Char.code bytes.[i + 8]
          in
          if w > 0 && h > 0 then Some (w, h) else None
        else if marker = 0xd8 || marker = 0x01 || (marker >= 0xd0 && marker <= 0xd7)
        then scan (i + 2)
        else
          let len =
            (Char.code bytes.[i + 2] lsl 8) lor Char.code bytes.[i + 3]
          in
          if len < 2 then None else scan (i + 2 + len)
    in
    scan 2
  end
  else None

let externalize_rollout_images ~codex_home ~owner items =
  let module Fs = Codex_rollout_filesystem in
  let remaining = ref max_record_image_bytes in
  let dimensions_by_digest = ref [] in
  let payloads = ref [] in
  let replacements = ref [] in
  (* (item_index, pointer, token) *)
  let store_error = ref None in
  let flush_payloads () =
    match !payloads with
    | [] -> ()
    | batch ->
        payloads := [];
        List.iter
          (fun (digest, bytes) ->
            if !store_error = None then
              match
                store_rollout_image ~codex_home ~owner ~prefix:"" bytes
              with
              | Ok _ -> ignore digest
              | Error e -> store_error := Some e)
          (List.rev batch)
  in
  let staged_bytes = ref 0 in
  List.iteri
    (fun item_index item ->
      List.iter
        (fun slot ->
          if !store_error = None then
            match
              Fs.image_inline_parts slot.Fs.slot_representation
                slot.Fs.slot_value
            with
            | None -> ()
            | Some (prefix, encoded) ->
                let capacity = (String.length encoded / 4) * 3 in
                if encoded <> "" && capacity <= !remaining then begin
                  if
                    !payloads <> []
                    && !staged_bytes + capacity > image_write_batch_bytes
                  then begin
                    flush_payloads ();
                    staged_bytes := 0
                  end;
                  match base64_decode_strict encoded with
                  | None -> ()
                  | Some bytes ->
                      remaining := !remaining - String.length bytes;
                      let digest = Blake3.hash_hex bytes in
                      let dimensions =
                        match
                          List.assoc_opt digest !dimensions_by_digest
                        with
                        | Some dims -> dims
                        | None ->
                            staged_bytes :=
                              !staged_bytes + String.length bytes;
                            let dims = image_dimensions_of_bytes bytes in
                            dimensions_by_digest :=
                              (digest, dims) :: !dimensions_by_digest;
                            payloads := (digest, bytes) :: !payloads;
                            dims
                      in
                      let token =
                        image_reference_token ~digest ~prefix
                          ?dimensions ()
                      in
                      replacements :=
                        (item_index, slot.Fs.slot_pointer, token)
                        :: !replacements
                end)
        (Fs.rollout_item_image_slots item))
    items;
  flush_payloads ();
  match !store_error with
  | Some e -> Error e
  | None ->
      Ok
        (List.mapi
           (fun item_index item ->
             List.fold_left
               (fun acc (index, pointer, token) ->
                 if index = item_index then
                   Fs.json_pointer_set acc pointer (J.String token)
                 else acc)
               item !replacements)
           items)

let hydrate_rollout_images ~codex_home ~owner items =
  let module Fs = Codex_rollout_filesystem in
  let unavailable_digests = ref [] in
  let invalid_replay = ref 0 in
  let restored_by_digest = ref [] in
  (* digest -> (prefix * value) list, shared encoded bytes *)
  let replacements = ref [] in
  let error = ref None in
  List.iteri
    (fun item_index item ->
      List.iter
        (fun slot ->
          if
            !error = None
            && Fs.is_rollout_image_reference slot.Fs.slot_value
          then
            let replay =
              slot.Fs.slot_representation = Fs.Repr_replay_source
            in
            match
              Fs.rollout_image_ref_parse slot.Fs.slot_value
                slot.Fs.slot_representation
            with
            | Ok None -> ()
            | Error e ->
                if replay then incr invalid_replay
                else error := Some e
            | Ok (Some r) ->
                if List.mem r.Fs.ref_digest !unavailable_digests then ()
                else
                  let restore value =
                    replacements :=
                      (item_index, slot.Fs.slot_pointer, value)
                      :: !replacements
                  in
                  (match
                     List.assoc_opt r.Fs.ref_digest
                       !restored_by_digest
                   with
                   | Some ((first_prefix, first) :: _ as variants) ->
                       let value =
                         match List.assoc_opt r.Fs.ref_prefix variants with
                         | Some v -> v
                         | None ->
                             let encoded =
                               String.sub first
                                 (String.length first_prefix)
                                 (String.length first
                                  - String.length first_prefix)
                             in
                             let v = r.Fs.ref_prefix ^ encoded in
                             restored_by_digest :=
                               ( r.Fs.ref_digest,
                                 (r.Fs.ref_prefix, v) :: variants )
                               :: List.remove_assoc r.Fs.ref_digest
                                    !restored_by_digest;
                             v
                       in
                       restore value
                   | _ -> (
                       match
                         load_rollout_image ~codex_home ~owner
                           slot.Fs.slot_value
                       with
                       | Ok None ->
                           unavailable_digests :=
                             r.Fs.ref_digest :: !unavailable_digests
                       | Ok (Some value) ->
                           (* verify stored bytes hash to the digest *)
                           let encoded =
                             String.sub value
                               (String.length r.Fs.ref_prefix)
                               (String.length value
                                - String.length r.Fs.ref_prefix)
                           in
                           (match base64_decode_strict encoded with
                            | Some bytes
                              when Blake3.hash_hex bytes
                                   = r.Fs.ref_digest ->
                                restored_by_digest :=
                                  ( r.Fs.ref_digest,
                                    [ (r.Fs.ref_prefix, value) ] )
                                  :: !restored_by_digest;
                                restore value
                            | _ ->
                                if replay then incr invalid_replay
                                else
                                  error :=
                                    Some
                                      "invalid rollout image reference")
                       | Error _ ->
                           (* images.rs restore_fields: a store
                              load failure other than invalid data
                              marks the digest unavailable, it does
                              not fail the load *)
                           unavailable_digests :=
                             r.Fs.ref_digest :: !unavailable_digests)))
        (Fs.rollout_item_image_slots item))
    items;
  match !error with
  | Some e -> Error e
  | None ->
      let unavailable =
        {
          Fs.unavailable_digests = !unavailable_digests;
          unavailable_invalid_replay_sources = !invalid_replay;
        }
      in
      let items =
        List.mapi
          (fun item_index item ->
            List.fold_left
              (fun acc (index, pointer, value) ->
                if index = item_index then
                  Fs.json_pointer_set acc pointer (J.String value)
                else acc)
              item !replacements)
          items
      in
      Ok
        ( List.map
            (Fs.replace_unavailable_in_rollout_item unavailable)
            items,
          unavailable )

(* ---- Depth: runtime/{goals,logs,memories,backfill,reclamation,
   recovery}.rs, log_db.rs, nfs_migration.rs, telemetry.rs,
   runtime/{threads,thread_sections,projects,thread_attachments,
   thread_read_state}.rs write surfaces.
   Engine: same sqlite3-CLI child pattern as above (ococ
   sqlite_store.ml pattern, surface re-transcribed). ---- *)
let now_secs () = Int64.of_float (Unix.time ())
let now_ms () = Int64.of_float (Unix.gettimeofday () *. 1000.0)

let with_db ~codex_home kind f =
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db -> f db

let exec_unit db sql =
  match exec_sql_ok db sql with Ok _ -> Ok () | Error e -> Error e

let query_one db columns rest =
  match query db columns rest with
  | Ok (row :: _) -> Ok (Some row)
  | Ok [] -> Ok None
  | Error e -> Error e

let cell_string = function Some s -> s | None -> ""
let cell_int64 = function
  | Some s -> Option.value (Int64.of_string_opt s) ~default:0L
  | None -> 0L

let cell_int64_opt = function
  | Some s -> Int64.of_string_opt s
  | None -> None

(* ---- goals (runtime/goals.rs, model/thread_goal.rs) ---- *)
let thread_goal_status_db_string = function
  | Goal_active -> "active"
  | Goal_paused -> "paused"
  | Goal_blocked -> "blocked"
  | Goal_usage_limited -> "usage_limited"
  | Goal_budget_limited -> "budget_limited"
  | Goal_complete -> "complete"

let thread_goal_status_of_db_string = function
  | "active" -> Some Goal_active
  | "paused" -> Some Goal_paused
  | "blocked" -> Some Goal_blocked
  | "usage_limited" | "usageLimited" -> Some Goal_usage_limited
  | "budget_limited" | "budgetLimited" -> Some Goal_budget_limited
  | "complete" -> Some Goal_complete
  | _ -> None

type thread_goal = {
  goal_thread_id : string;
  goal_id : string;
  objective : string;
  goal_status : thread_goal_status;
  token_budget : int64 option;
  tokens_used : int64;
  time_used_seconds : int64;
  goal_created_at_ms : int64;
  goal_updated_at_ms : int64;
}

let goal_columns =
  [ "thread_id"; "goal_id"; "objective"; "status"; "token_budget";
    "tokens_used"; "time_used_seconds"; "created_at_ms"; "updated_at_ms" ]

let goal_of_row = function
  | [ thread_id; goal_id; objective; status; token_budget; tokens_used;
      time_used; created; updated ] ->
      { goal_thread_id = cell_string thread_id;
        goal_id = cell_string goal_id;
        objective = cell_string objective;
        goal_status =
          Option.value
            (Option.bind status thread_goal_status_of_db_string)
            ~default:Goal_active;
        token_budget = cell_int64_opt token_budget;
        tokens_used = cell_int64 tokens_used;
        time_used_seconds = cell_int64 time_used;
        goal_created_at_ms = cell_int64 created;
        goal_updated_at_ms = cell_int64 updated }
  | _ -> invalid_arg "thread_goals row shape"

let get_thread_goal ~codex_home thread_id =
  with_db ~codex_home Db_goals (fun db ->
      match
        query_one db goal_columns
          ("FROM thread_goals WHERE thread_id=" ^ sql_text thread_id)
      with
      | Ok (Some row) -> Ok (Some (goal_of_row row))
      | Ok None -> Ok None
      | Error e -> Error e)

(* Snapshot upsert shared by insert/replace below and the
   read-modify-write helpers; replace_thread_goal_snapshot
   upstream additionally records a continuation deferral in the
   same transaction. *)
let upsert_thread_goal_row_sql goal =
  Printf.sprintf
    "INSERT INTO thread_goals (thread_id, goal_id, objective, \
     status, token_budget, tokens_used, time_used_seconds, \
     created_at_ms, updated_at_ms) VALUES (%s,%s,%s,%s,%s,%Ld,%Ld,%Ld,%Ld) \
     ON CONFLICT(thread_id) DO UPDATE SET goal_id=excluded.goal_id, \
     objective=excluded.objective, status=excluded.status, \
     token_budget=excluded.token_budget, \
     tokens_used=excluded.tokens_used, \
     time_used_seconds=excluded.time_used_seconds, \
     created_at_ms=excluded.created_at_ms, \
     updated_at_ms=excluded.updated_at_ms;"
    (sql_text goal.goal_thread_id) (sql_text goal.goal_id)
    (sql_text goal.objective)
    (sql_text (thread_goal_status_db_string goal.goal_status))
    (match goal.token_budget with
     | Some n -> Int64.to_string n
     | None -> "NULL")
    goal.tokens_used goal.time_used_seconds goal.goal_created_at_ms
    goal.goal_updated_at_ms

let insert_thread_goal ~codex_home goal =
  with_db ~codex_home Db_goals (fun db ->
      exec_unit db
        ("BEGIN IMMEDIATE; " ^ upsert_thread_goal_row_sql goal
         ^ " INSERT INTO thread_goal_continuation_deferrals (thread_id) \
            VALUES (" ^ sql_text goal.goal_thread_id
         ^ ") ON CONFLICT(thread_id) DO NOTHING; COMMIT;"))

let replace_thread_goal = insert_thread_goal

type goal_update = {
  update_objective : string option;
  update_status : thread_goal_status option;
  update_token_budget : int64 option option;
}

(* update_thread_goal status/budget arms (runtime/goals.rs):
   pausing/blocking a budget-limited goal preserves the terminal
   status, activating an over-budget goal stays budget-limited,
   and lowering the budget under current usage stops an active
   goal immediately. Round 20: the previous read-modify-write
   applied the requested status unconditionally. *)
let update_thread_goal ~codex_home thread_id update =
  let now = now_ms () in
  let objective_sql = sql_text_opt update.update_objective in
  let budget_sql = function
    | Some n -> Int64.to_string n
    | None -> "NULL"
  in
  let statement =
    match (update.update_status, update.update_token_budget) with
    | Some status, Some token_budget ->
        let status = thread_goal_status_db_string status in
        Some
          (Printf.sprintf
             "UPDATE thread_goals SET objective = COALESCE(%s, \
              objective), status = CASE WHEN status = 'budget_limited' \
              AND %s IN ('paused', 'blocked') THEN status WHEN %s = \
              'active' AND %s IS NOT NULL AND tokens_used >= %s THEN \
              'budget_limited' ELSE %s END, token_budget = %s, \
              updated_at_ms = %Ld WHERE thread_id = %s;"
             objective_sql (sql_text status) (sql_text status)
             (budget_sql token_budget) (budget_sql token_budget)
             (sql_text status) (budget_sql token_budget) now
             (sql_text thread_id))
    | Some status, None ->
        let status = thread_goal_status_db_string status in
        Some
          (Printf.sprintf
             "UPDATE thread_goals SET objective = COALESCE(%s, \
              objective), status = CASE WHEN status = 'budget_limited' \
              AND %s IN ('paused', 'blocked') THEN status WHEN %s = \
              'active' AND token_budget IS NOT NULL AND tokens_used >= \
              token_budget THEN 'budget_limited' ELSE %s END, \
              updated_at_ms = %Ld WHERE thread_id = %s;"
             objective_sql (sql_text status) (sql_text status)
             (sql_text status) now (sql_text thread_id))
    | None, Some token_budget ->
        Some
          (Printf.sprintf
             "UPDATE thread_goals SET objective = COALESCE(%s, \
              objective), token_budget = %s, status = CASE WHEN status \
              = 'active' AND %s IS NOT NULL AND tokens_used >= %s THEN \
              'budget_limited' ELSE status END, updated_at_ms = %Ld \
              WHERE thread_id = %s;"
             objective_sql (budget_sql token_budget)
             (budget_sql token_budget) (budget_sql token_budget) now
             (sql_text thread_id))
    | None, None -> (
        match update.update_objective with
        | Some objective ->
            Some
              (Printf.sprintf
                 "UPDATE thread_goals SET objective = %s, \
                  updated_at_ms = %Ld WHERE thread_id = %s;"
                 (sql_text objective) now (sql_text thread_id))
        | None -> None)
  in
  match statement with
  | None -> get_thread_goal ~codex_home thread_id
  | Some sql -> (
      with_db ~codex_home Db_goals (fun db ->
          match exec_sql db (sql ^ "\nSELECT changes();") with
          | Error e -> Error e
          | Ok out ->
              let lines =
                String.split_on_char '\n' out
                |> List.filter (fun l -> String.trim l <> "")
              in
              (match List.rev lines with
               | last :: _ when String.trim last = "0" -> Ok None
               | _ :: _ -> get_thread_goal ~codex_home thread_id
               | [] -> Error "changes(): empty output")))

let delete_thread_goal ~codex_home thread_id =
  with_db ~codex_home Db_goals (fun db ->
      exec_unit db
        ("DELETE FROM thread_goals WHERE thread_id=" ^ sql_text thread_id
         ^ "; DELETE FROM thread_goal_continuation_deferrals WHERE \
            thread_id="
         ^ sql_text thread_id ^ ";"))

(* update_active_thread_goal_status: pause applies only to an
   active goal; usage-limiting also applies to a budget-limited
   goal. Neither clobbers a terminal status, and a no-match
   returns None. Round 20: pause previously clobbered complete
   goals and usage-limit missed budget-limited goals. *)
let update_active_thread_goal_status ~codex_home thread_id status =
  let status_sql = thread_goal_status_db_string status in
  with_db ~codex_home Db_goals (fun db ->
      match
        exec_sql db
          (Printf.sprintf
             "UPDATE thread_goals SET status = %s, updated_at_ms = %Ld \
              WHERE thread_id = %s AND (status = 'active' OR (%s = \
              'usage_limited' AND status = 'budget_limited'));\n\
              SELECT changes();"
             (sql_text status_sql) (now_ms ()) (sql_text thread_id)
             (sql_text status_sql))
      with
      | Error e -> Error e
      | Ok out ->
          let lines =
            String.split_on_char '\n' out
            |> List.filter (fun l -> String.trim l <> "")
          in
          (match List.rev lines with
           | last :: _ when String.trim last = "0" -> Ok None
           | _ :: _ -> get_thread_goal ~codex_home thread_id
           | [] -> Error "changes(): empty output"))

let pause_active_thread_goal ~codex_home thread_id =
  update_active_thread_goal_status ~codex_home thread_id Goal_paused

let usage_limit_active_thread_goal ~codex_home thread_id =
  update_active_thread_goal_status ~codex_home thread_id Goal_usage_limited

let has_thread_goal_continuation_deferral ~codex_home thread_id =
  with_db ~codex_home Db_goals (fun db ->
      match
        query_one db [ "thread_id" ]
          ("FROM thread_goal_continuation_deferrals WHERE thread_id="
           ^ sql_text thread_id)
      with
      | Ok row -> Ok (row <> None)
      | Error e -> Error e)

let clear_thread_goal_continuation_deferral ~codex_home thread_id =
  with_db ~codex_home Db_goals (fun db ->
      exec_unit db
        ("DELETE FROM thread_goal_continuation_deferrals WHERE thread_id="
         ^ sql_text thread_id ^ ";"))

let defer_thread_goal_continuation ~codex_home thread_id =
  with_db ~codex_home Db_goals (fun db ->
      exec_unit db
        ("INSERT OR IGNORE INTO thread_goal_continuation_deferrals \
          (thread_id) VALUES ("
         ^ sql_text thread_id ^ ");"))

type goal_accounting_outcome =
  | Accounting_updated
  | Accounting_budget_limited
  | Accounting_no_goal

(* account_thread_goal_usage (ActiveOnly arm; the full mode
   surface is Codex_state_goals_logs_queue_runtime): deltas clamp
   at zero, only active/budget-limited goals account, crossing
   the budget flips an active goal to budget-limited while a
   budget-limited goal keeps accounting in-flight usage. *)
let account_thread_goal_usage ~codex_home thread_id ~tokens_delta
    ~time_delta_seconds =
  let tokens_delta = max 0L tokens_delta in
  let time_delta_seconds = max 0L time_delta_seconds in
  if tokens_delta = 0L && time_delta_seconds = 0L then
    match get_thread_goal ~codex_home thread_id with
    | Ok (Some _) -> Ok Accounting_updated
    | Ok None -> Ok Accounting_no_goal
    | Error e -> Error e
  else
    with_db ~codex_home Db_goals (fun db ->
        match
          exec_sql db
            (Printf.sprintf
               "UPDATE thread_goals SET time_used_seconds = \
                time_used_seconds + %Ld, tokens_used = tokens_used + \
                %Ld, status = CASE WHEN status = 'active' AND \
                token_budget IS NOT NULL AND tokens_used + %Ld >= \
                token_budget THEN 'budget_limited' ELSE status END, \
                updated_at_ms = %Ld WHERE thread_id = %s AND status IN \
                ('active', 'budget_limited') RETURNING status;"
               time_delta_seconds tokens_delta tokens_delta (now_ms ())
               (sql_text thread_id))
        with
        | Error e -> Error e
        | Ok out -> (
            let lines =
              String.split_on_char '\n' out
              |> List.filter (fun l -> String.trim l <> "")
            in
            match lines with
            | [] -> Ok Accounting_no_goal
            | status :: _ ->
                Ok
                  (if String.trim status = "budget_limited" then
                     Accounting_budget_limited
                   else Accounting_updated)))

(* ---- logs (runtime/logs.rs, model/log.rs) ---- *)
type log_entry = {
  log_ts : int64;
  log_ts_nanos : int64;
  log_level : string;
  log_target : string;
  log_message : string option;
  log_feedback_log_body : string option;
  log_thread_id : string option;
  log_process_uuid : string option;
  log_module_path : string option;
  log_file : string option;
  log_line : int64 option;
}

let log_entry_estimated_bytes e =
  let body =
    match e.log_feedback_log_body with
    | Some _ as v -> v
    | None -> e.log_message
  in
  Int64.of_int
    ((match body with Some s -> String.length s | None -> 0)
     + String.length e.log_level + String.length e.log_target
     + (match e.log_module_path with Some s -> String.length s | None -> 0)
     + (match e.log_file with Some s -> String.length s | None -> 0))

let insert_log_sql e =
  Printf.sprintf
    "INSERT INTO logs (ts, ts_nanos, level, target, feedback_log_body, \
     module_path, file, line, thread_id, process_uuid, estimated_bytes) \
     VALUES (%Ld,%Ld,%s,%s,%s,%s,%s,%s,%s,%s,%Ld);"
    e.log_ts e.log_ts_nanos (sql_text e.log_level) (sql_text e.log_target)
    (sql_text_opt
       (match e.log_feedback_log_body with
        | Some _ as v -> v
        | None -> e.log_message))
    (sql_text_opt e.log_module_path) (sql_text_opt e.log_file)
    (match e.log_line with Some n -> Int64.to_string n | None -> "NULL")
    (sql_text_opt e.log_thread_id) (sql_text_opt e.log_process_uuid)
    (log_entry_estimated_bytes e)

let insert_log ~codex_home entry =
  with_db ~codex_home Db_logs (fun db -> exec_unit db (insert_log_sql entry))

(* prune_logs_after_insert partition caps (runtime/logs.rs):
   10MiB estimated bytes / 1000 rows per thread, per threadless
   process, and for the threadless null-process partition. *)
let log_partition_size_limit_bytes = 10_485_760L
let log_partition_row_limit = 1_000L

let prune_logs_partition_sql ~partition ~scope =
  Printf.sprintf
    "DELETE FROM logs WHERE id IN (SELECT id FROM (SELECT id, \
     SUM(estimated_bytes) OVER (PARTITION BY %s ORDER BY ts DESC, \
     ts_nanos DESC, id DESC ROWS UNBOUNDED PRECEDING) AS \
     cumulative_bytes, ROW_NUMBER() OVER (PARTITION BY %s ORDER BY ts \
     DESC, ts_nanos DESC, id DESC) AS row_number FROM logs WHERE %s) \
     WHERE cumulative_bytes > %Ld OR row_number > %Ld);"
    partition partition scope log_partition_size_limit_bytes
    log_partition_row_limit

let insert_logs ~codex_home entries =
  if entries = [] then Ok ()
  else
    with_db ~codex_home Db_logs (fun db ->
        let sorted_unique values = List.sort_uniq String.compare values in
        let thread_ids =
          sorted_unique (List.filter_map (fun e -> e.log_thread_id) entries)
        in
        let process_uuids =
          sorted_unique
            (List.filter_map
               (fun e ->
                 if e.log_thread_id = None then e.log_process_uuid
                 else None)
               entries)
        in
        let has_null_process =
          List.exists
            (fun e -> e.log_thread_id = None && e.log_process_uuid = None)
            entries
        in
        let in_list values =
          "(" ^ String.concat "," (List.map sql_text values) ^ ")"
        in
        let prunes =
          (if thread_ids = [] then ""
           else
             prune_logs_partition_sql ~partition:"thread_id"
               ~scope:("thread_id IN " ^ in_list thread_ids))
          ^ (if process_uuids = [] then ""
             else
               prune_logs_partition_sql ~partition:"process_uuid"
                 ~scope:
                   ("thread_id IS NULL AND process_uuid IN "
                    ^ in_list process_uuids))
          ^ (if has_null_process then
               prune_logs_partition_sql ~partition:"process_uuid"
                 ~scope:"thread_id IS NULL AND process_uuid IS NULL"
             else "")
        in
        exec_unit db
          ("BEGIN IMMEDIATE; "
           ^ String.concat "" (List.map insert_log_sql entries)
           ^ prunes ^ " COMMIT;"))

type log_query = {
  levels_upper : string list;
  from_ts : int64 option;
  to_ts : int64 option;
  module_like : string list;
  file_like : string list;
  query_thread_ids : string list;
  search : string option;
  include_threadless : bool;
  after_id : int64 option;
  query_limit : int option;
  descending : bool;
}

let log_query_default =
  { levels_upper = []; from_ts = None; to_ts = None; module_like = [];
    file_like = []; query_thread_ids = []; search = None;
    include_threadless = false; after_id = None; query_limit = None;
    descending = false }

type log_row = {
  row_id : int64;
  row_ts : int64;
  row_ts_nanos : int64;
  row_level : string;
  row_target : string;
  row_message : string option;
  row_thread_id : string option;
  row_process_uuid : string option;
  row_file : string option;
  row_line : int64 option;
}

let log_query_where q =
  let clauses = ref [ "1=1" ] in
  let add c = clauses := c :: !clauses in
  if q.levels_upper <> [] then
    add
      ("upper(level) IN ("
       ^ String.concat "," (List.map sql_text q.levels_upper)
       ^ ")");
  (match q.from_ts with
   | Some ts -> add (Printf.sprintf "ts >= %Ld" ts)
   | None -> ());
  (match q.to_ts with
   | Some ts -> add (Printf.sprintf "ts <= %Ld" ts)
   | None -> ());
  (* push_like_filters: substring LIKE, wildcards in the filter
     stay active upstream. *)
  let like_filters column filters =
    if filters <> [] then
      add
        ("("
         ^ String.concat " OR "
             (List.map
                (fun pat ->
                  column ^ " LIKE '%' || " ^ sql_text pat ^ " || '%'")
                filters)
         ^ ")")
  in
  like_filters "module_path" q.module_like;
  like_filters "file" q.file_like;
  if q.query_thread_ids <> [] || q.include_threadless then
    add
      ("("
       ^ String.concat " OR "
           (List.map
              (fun id -> "thread_id = " ^ sql_text id)
              q.query_thread_ids
            @ (if q.include_threadless then [ "thread_id IS NULL" ]
               else []))
       ^ ")");
  (match q.search with
   | Some s ->
       (* INSTR substring on the rendered body, not LIKE: %/_ in
          the search text are literal upstream. *)
       add
         ("INSTR(COALESCE(feedback_log_body, ''), " ^ sql_text s
          ^ ") > 0")
   | None -> ());
  (match q.after_id with
   | Some id -> add (Printf.sprintf "id > %Ld" id)
   | None -> ());
  String.concat " AND " (List.rev !clauses)

let query_logs ~codex_home q =
  with_db ~codex_home Db_logs (fun db ->
      match
        query db
          [ "id"; "ts"; "ts_nanos"; "level"; "target"; "feedback_log_body";
            "thread_id"; "process_uuid"; "file"; "line" ]
          (Printf.sprintf "FROM logs WHERE %s ORDER BY id %s%s"
             (log_query_where q)
             (if q.descending then "DESC" else "ASC")
             (match q.query_limit with
              | Some limit -> Printf.sprintf " LIMIT %d" limit
              | None -> ""))
      with
      | Error e -> Error e
      | Ok rows ->
          Ok
            (List.filter_map
               (function
                 | [ id; ts; nanos; level; target; message; thread_id;
                     process_uuid; file; line ] ->
                     Some
                       { row_id = cell_int64 id; row_ts = cell_int64 ts;
                         row_ts_nanos = cell_int64 nanos;
                         row_level = cell_string level;
                         row_target = cell_string target;
                         row_message = message; row_thread_id = thread_id;
                         row_process_uuid = process_uuid; row_file = file;
                         row_line = cell_int64_opt line }
                 | _ -> None)
               rows))

let max_log_id ~codex_home q =
  with_db ~codex_home Db_logs (fun db ->
      match
        query_one db [ "COALESCE(MAX(id),0)" ]
          ("FROM logs WHERE " ^ log_query_where q)
      with
      | Ok (Some [ v ]) -> Ok (cell_int64 v)
      | Ok _ -> Ok 0L
      | Error e -> Error e)

(* chrono DateTime::<Utc>::from_timestamp(ts, nanos) rendered
   to_rfc3339_opts(SecondsFormat::Micros, true): civil-date
   conversion (Howard Hinnant's algorithm). Negative nanos fail
   the u32 conversion upstream and become 0; a sub-second part
   >= 1s or a timestamp outside chrono's range yields None. *)
let render_timestamp_rfc3339_micros ts ts_nanos =
  let nanos = if ts_nanos < 0L then 0L else ts_nanos in
  if nanos > 999_999_999L then None
  else if ts < -8_334_601_228_800L || ts > 8_210_266_876_799L then None
  else begin
    let days = Int64.div ts 86_400L in
    let secs_of_day = Int64.rem ts 86_400L in
    let days, secs_of_day =
      if secs_of_day < 0L then
        (Int64.sub days 1L, Int64.add secs_of_day 86_400L)
      else (days, secs_of_day)
    in
    let z = Int64.add days 719_468L in
    let era =
      Int64.div (if z >= 0L then z else Int64.sub z 146_096L) 146_097L
    in
    let doe = Int64.sub z (Int64.mul era 146_097L) in
    let yoe =
      Int64.div
        (Int64.sub
           (Int64.add doe (Int64.div doe 36_524L))
           (Int64.add (Int64.div doe 1_460L) (Int64.div doe 146_096L)))
        365L
    in
    let y = Int64.add yoe (Int64.mul era 400L) in
    let doy =
      Int64.sub doe
        (Int64.add (Int64.mul 365L yoe)
           (Int64.sub (Int64.div yoe 4L) (Int64.div yoe 100L)))
    in
    let mp = Int64.div (Int64.add (Int64.mul 5L doy) 2L) 153L in
    let d =
      Int64.add
        (Int64.sub doy
           (Int64.div (Int64.add (Int64.mul 153L mp) 2L) 5L))
        1L
    in
    let m = if mp < 10L then Int64.add mp 3L else Int64.sub mp 9L in
    let y = if m <= 2L then Int64.add y 1L else y in
    Some
      (Printf.sprintf "%04Ld-%02Ld-%02LdT%02Ld:%02Ld:%02Ld.%06LdZ" y m d
         (Int64.div secs_of_day 3_600L)
         (Int64.div (Int64.rem secs_of_day 3_600L) 60L)
         (Int64.rem secs_of_day 60L)
         (Int64.div nanos 1_000L))
  end

(* format_feedback_log_line (runtime/logs.rs): RFC3339 micros UTC,
   level right-aligned width 5, trailing newline ensured. *)
let format_feedback_log_line ts ts_nanos level body =
  let timestamp =
    match render_timestamp_rfc3339_micros ts ts_nanos with
    | Some rendered -> rendered
    | None -> Printf.sprintf "%Ld.%09LdZ" ts ts_nanos
  in
  let line = Printf.sprintf "%s %5s %s" timestamp level body in
  if String.length line > 0 && line.[String.length line - 1] = '\n' then
    line
  else line ^ "\n"

(* query_feedback_logs_for_threads (runtime/logs.rs): requested
   threads plus threadless rows from each thread's latest
   process, hook timings only for the reported (first) thread
   within the last day, bounded in SQL by cumulative estimated
   bytes and again by whole formatted lines, newest suffix kept
   in chronological order. Round 20: previously returned raw
   bodies for one thread with no process/threadless merge, no
   hook-timing filter and no byte cap. *)
let query_feedback_logs_for_threads ~codex_home thread_ids =
  match thread_ids with
  | [] -> Ok ""
  | reported_thread :: _ ->
      with_db ~codex_home Db_logs (fun db ->
          let values =
            String.concat ", "
              (List.map (fun id -> "(" ^ sql_text id ^ ")") thread_ids)
          in
          let encoded column =
            "(CASE WHEN (" ^ column
            ^ ") IS NULL THEN 'N' ELSE 'V' || hex(CAST((" ^ column
            ^ ") AS TEXT)) END)"
          in
          let sql =
            "WITH requested_threads(thread_id) AS (VALUES " ^ values
            ^ "), latest_processes AS (SELECT (SELECT process_uuid \
               FROM logs WHERE logs.thread_id = \
               requested_threads.thread_id AND process_uuid IS NOT \
               NULL ORDER BY ts DESC, ts_nanos DESC, id DESC LIMIT 1) \
               AS process_uuid FROM requested_threads), feedback_logs \
               AS (SELECT ts, ts_nanos, level, feedback_log_body, \
               estimated_bytes, id FROM logs WHERE feedback_log_body \
               IS NOT NULL AND (target != "
            ^ sql_text "codex_hook_timing"
            ^ " OR (thread_id = " ^ sql_text reported_thread
            ^ " AND ts >= unixepoch('now', '-1 day'))) AND (thread_id \
               IN (SELECT thread_id FROM requested_threads) OR \
               (thread_id IS NULL AND process_uuid IN (SELECT \
               process_uuid FROM latest_processes WHERE process_uuid \
               IS NOT NULL)))), bounded_feedback_logs AS (SELECT ts, \
               ts_nanos, level, feedback_log_body, id, \
               SUM(estimated_bytes) OVER (ORDER BY ts DESC, ts_nanos \
               DESC, id DESC) AS cumulative_estimated_bytes FROM \
               feedback_logs) SELECT "
            ^ String.concat " || '|' || "
                (List.map encoded
                   [ "ts"; "ts_nanos"; "level"; "feedback_log_body" ])
            ^ " FROM bounded_feedback_logs WHERE \
               cumulative_estimated_bytes <= "
            ^ Int64.to_string log_partition_size_limit_bytes
            ^ " ORDER BY ts DESC, ts_nanos DESC, id DESC;"
          in
          match exec_sql db sql with
          | Error e -> Error e
          | Ok out ->
              let rows =
                String.split_on_char '\n' out
                |> List.filter (fun l -> l <> "")
                |> List.map (fun row ->
                       String.split_on_char '|' row
                       |> List.map (fun cell ->
                              if cell = "N" then None
                              else if
                                String.length cell > 0 && cell.[0] = 'V'
                              then
                                Some
                                  (hex_decode
                                     (String.sub cell 1
                                        (String.length cell - 1)))
                              else Some cell))
              in
              let lines_newest_first =
                List.filter_map
                  (function
                    | [ ts; nanos; level; Some body ] ->
                        Some
                          (format_feedback_log_line (cell_int64 ts)
                             (cell_int64 nanos) (cell_string level) body)
                    | _ -> None)
                  rows
              in
              let max_bytes =
                Int64.to_int log_partition_size_limit_bytes
              in
              let rec take total acc = function
                | [] -> acc
                | line :: rest ->
                    if total + String.length line > max_bytes then acc
                    else
                      take (total + String.length line) (line :: acc)
                        rest
              in
              Ok (String.concat "" (take 0 [] lines_newest_first)))

let query_feedback_logs ~codex_home thread_id =
  query_feedback_logs_for_threads ~codex_home [ thread_id ]

(* runtime/logs_maintenance.rs: prune by age, then halve the
   retention window (floor 1s) until occupied bytes (page_count
   minus freelist, times page_size) fit the budget. Free pages
   are excluded: SQLite reuses them without shrinking the file. *)
let log_retention_seconds = 10 * 24 * 60 * 60
let log_database_budget_bytes = 64 * 1024 * 1024

let prune_logs_by_age_and_size ?busy_timeout_ms db_path ~now ~budget_bytes =
  let run sql =
    match busy_timeout_ms with
    | None -> exec_sql db_path sql
    | Some ms ->
        exec_sql_raw db_path
          (pragma_sql_for ~busy_timeout_ms:ms ~synchronous:"NORMAL" ^ sql)
  in
  let rec go retention_seconds =
    match
      run
        (Printf.sprintf "DELETE FROM logs WHERE ts < %Ld;"
           (Int64.sub now (Int64.of_int retention_seconds)))
    with
    | Error e -> Error e
    | Ok _ -> (
        match
          run
            "SELECT (page_count - freelist_count) * page_size FROM \
             pragma_page_count(), pragma_freelist_count(), \
             pragma_page_size();"
        with
        | Ok out ->
            let occupied =
              Int64.of_string_opt (String.trim out)
              |> Option.value ~default:0L
            in
            if occupied <= Int64.of_int budget_bytes || retention_seconds = 1
            then Ok ()
            else go (max 1 (retention_seconds / 2))
        | Error e -> Error e)
  in
  go log_retention_seconds

let prune_logs_before ~codex_home ~before_ts =
  with_db ~codex_home Db_logs (fun db ->
      exec_unit db
        (Printf.sprintf "DELETE FROM logs WHERE ts < %Ld;" before_ts))

(* log_db.rs default_filter (Targets): default TRACE, longest
   matching target prefix wins. Round 26: the previous table
   (codex_core/tui/exec/state at INFO, everything else WARN) was
   invented; upstream is the noisy-target table below verbatim. *)
let log_db_default_filter_targets =
  [ ("h2", "WARN"); ("hyper_util", "WARN"); ("log", "OFF");
    ("sqlx::", "OFF"); ("sqlx_core::", "OFF"); ("sqlx_sqlite::", "OFF");
    ("codex_rmcp_client", "INFO"); ("opentelemetry-otlp", "OFF");
    ("opentelemetry-http", "OFF"); ("tonic::transport", "WARN");
    ("tower::buffer", "WARN"); ("codex_otel.log_only", "OFF");
    ("codex_otel.trace_safe", "OFF"); ("rmcp", "INFO");
    ("tokio::", "INFO"); ("runtime::", "INFO");
    ("tokio_graceful::guard", "DEBUG");
    ("tokio_graceful::trigger", "DEBUG");
    ("codex_api::responses_websocket_timing", "OFF");
    ("codex_core::post_sampling_token_estimate", "OFF");
    ("codex_http_client::transport", "DEBUG");
    ("codex_api::sse", "DEBUG");
    ("codex_tui::streaming::controller", "DEBUG");
    ("codex_tui::streaming::table_holdback", "DEBUG") ]

let log_level_rank = function
  | "OFF" -> 0
  | "ERROR" -> 1
  | "WARN" -> 2
  | "INFO" -> 3
  | "DEBUG" -> 4
  | "TRACE" -> 5
  | _ -> 3

let log_db_should_write ~target ~level =
  let threshold =
    List.fold_left
      (fun best (prefix, lvl) ->
        if
          String.length target >= String.length prefix
          && String.sub target 0 (String.length prefix) = prefix
        then
          match best with
          | Some (best_prefix, _) when String.length best_prefix >= String.length prefix ->
              best
          | _ -> Some (prefix, lvl)
        else best)
      None log_db_default_filter_targets
  in
  let threshold_rank =
    match threshold with
    | None -> log_level_rank "TRACE"
    | Some (_, lvl) -> log_level_rank lvl
  in
  log_level_rank (String.uppercase_ascii level) <= threshold_rank

type log_sink_queue = {
  queue_capacity : int;
  mutable queued : log_entry list;
  mutable dropped : int;
  mutable write_failed : bool;
}

let log_sink_queue_new capacity =
  { queue_capacity = capacity; queued = []; dropped = 0;
    write_failed = false }

let log_sink_enqueue q entry =
  if List.length q.queued >= q.queue_capacity then begin
    q.dropped <- q.dropped + 1;
    false
  end
  else begin
    q.queued <- q.queued @ [ entry ];
    true
  end

let log_sink_flush ~codex_home q =
  let entries = q.queued in
  q.queued <- [];
  match insert_logs ~codex_home entries with
  | Ok () -> Ok (List.length entries)
  | Error e ->
      q.write_failed <- true;
      Error e

let log_sink_has_write_failure q = q.write_failed

(* ---- memories (runtime/memories.rs + model/memories.rs, precision
   round: upstream SQL semantics verbatim -- job kinds
   memory_stage1/memory_consolidate_global, status done/error,
   phase2 selection ranking/paging/snapshot rewrite, polluted =
   threads.memory_mode update in the STATE db, claim upsert guards).
   Engine: sqlite3 CLI child as above; changes() read in the same
   invocation for rows_affected. Cross-DB hydration (enabled thread
   rollout_path/cwd/git_branch) reads the state DB, as upstream's
   two pools do. ---- *)
let job_kind_memory_stage1 = "memory_stage1"
let job_kind_memory_consolidate_global = "memory_consolidate_global"
let memory_consolidation_job_key = "global"
let phase2_success_cooldown_seconds = 6 * 60 * 60
let phase2_input_selection_page_size = 512
let memories_default_retry_remaining = 3

(* legacy aliases (round-2 names) *)
let job_kind_stage1 = job_kind_memory_stage1
let job_kind_phase2 = job_kind_memory_consolidate_global

type stage1_output = {
  s1_thread_id : string;
  s1_rollout_path : string;
  s1_source_updated_at : int64;
  s1_raw_memory : string;
  s1_rollout_summary : string;
  s1_rollout_slug : string option;
  s1_cwd : string;
  s1_git_branch : string option;
  s1_generated_at : int64;
  s1_usage_count : int64 option;
  s1_last_usage : int64 option;
  s1_selected_for_phase2 : bool;
}

let stage1_output_blank thread_id =
  { s1_thread_id = thread_id;
    s1_rollout_path = "";
    s1_source_updated_at = 0L;
    s1_raw_memory = "";
    s1_rollout_summary = "";
    s1_rollout_slug = None;
    s1_cwd = "";
    s1_git_branch = None;
    s1_generated_at = 0L;
    s1_usage_count = None;
    s1_last_usage = None;
    s1_selected_for_phase2 = false }

(* rows_affected via changes() in the same sqlite3 invocation *)
let exec_changes db sql =
  match exec_sql db (sql ^ "\nSELECT changes();") with
  | Error e -> Error e
  | Ok out ->
      let lines =
        String.split_on_char '\n' out |> List.filter (fun l -> String.trim l <> "")
      in
      (match List.rev lines with
       | last :: _ -> (
           match int_of_string_opt (String.trim last) with
           | Some n -> Ok n
           | None -> Error ("changes(): unparseable output: " ^ out))
       | [] -> Error "changes(): empty output")

let uuid_v4 () =
  let b = Codex_ids.random_bytes 16 in
  Bytes.set b 6 (Char.chr ((Char.code (Bytes.get b 6) land 0x0f) lor 0x40));
  Bytes.set b 8 (Char.chr ((Char.code (Bytes.get b 8) land 0x3f) lor 0x80));
  let hex =
    String.concat ""
      (List.init 16 (fun i -> Printf.sprintf "%02x" (Char.code (Bytes.get b i))))
  in
  Printf.sprintf "%s-%s-%s-%s-%s" (String.sub hex 0 8) (String.sub hex 8 4)
    (String.sub hex 12 4) (String.sub hex 16 4) (String.sub hex 20 12)

let memories_db ~codex_home = init_db ~codex_home Db_memories
let state_db_path ~codex_home = init_db ~codex_home Db_state

let enqueue_global_consolidation_sql input_watermark =
  Printf.sprintf
    "INSERT INTO jobs (kind, job_key, status, worker_id, ownership_token, \
     started_at, finished_at, lease_until, retry_at, retry_remaining, \
     last_error, input_watermark, last_success_watermark) VALUES (%s, %s, \
     'pending', NULL, NULL, NULL, NULL, NULL, NULL, %d, NULL, %Ld, 0) ON \
     CONFLICT(kind, job_key) DO UPDATE SET status = CASE WHEN jobs.status = \
     'running' THEN 'running' ELSE 'pending' END, retry_at = CASE WHEN \
     jobs.status = 'running' THEN jobs.retry_at ELSE NULL END, \
     retry_remaining = max(jobs.retry_remaining, excluded.retry_remaining), \
     input_watermark = CASE WHEN excluded.input_watermark > \
     COALESCE(jobs.input_watermark, 0) THEN excluded.input_watermark ELSE \
     COALESCE(jobs.input_watermark, 0) + 1 END;"
    (sql_text job_kind_memory_consolidate_global)
    (sql_text memory_consolidation_job_key)
    memories_default_retry_remaining input_watermark

let enqueue_global_consolidation_in ~codex_home kind ~input_watermark =
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db -> exec_unit db (enqueue_global_consolidation_sql input_watermark)

let enqueue_global_consolidation ~codex_home ~input_watermark =
  enqueue_global_consolidation_in ~codex_home Db_memories ~input_watermark

let clear_memory_data_in ~codex_home kind =
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db ->
      exec_unit db
        (Printf.sprintf
           "BEGIN IMMEDIATE; UPDATE consolidation_progress SET \
            max_thread_count = 0; DELETE FROM stage1_outputs; DELETE FROM \
            jobs WHERE kind = %s OR kind = %s; COMMIT;"
           (sql_text job_kind_memory_stage1)
           (sql_text job_kind_memory_consolidate_global))

(* per-id increment; missing rows ignored; returns updated count *)
let record_stage1_output_usage ~codex_home thread_ids =
  if thread_ids = [] then Ok 0
  else
    match memories_db ~codex_home with
    | Error e -> Error e
    | Ok db ->
        let now = now_secs () in
        List.fold_left
          (fun acc thread_id ->
            match acc with
            | Error _ -> acc
            | Ok total -> (
                match
                  exec_changes db
                    (Printf.sprintf
                       "UPDATE stage1_outputs SET usage_count = \
                        COALESCE(usage_count, 0) + 1, last_usage = %Ld WHERE \
                        thread_id = %s;"
                       now (sql_text thread_id))
                with
                | Ok n -> Ok (total + n)
                | Error e -> Error e))
          (Ok 0) thread_ids

let stage1_source_needs_update db thread_id source_updated_at =
  match
    query_one db [ "source_updated_at" ]
      (Printf.sprintf "FROM stage1_outputs WHERE thread_id = %s"
         (sql_text thread_id))
  with
  | Error e -> Error e
  | Ok (Some [ existing ]) when cell_int64 (Some (cell_string existing)) >= source_updated_at ->
      Ok false
  | Ok _ -> (
      match
        query_one db [ "last_success_watermark" ]
          (Printf.sprintf "FROM jobs WHERE kind = %s AND job_key = %s"
             (sql_text job_kind_memory_stage1) (sql_text thread_id))
      with
      | Error e -> Error e
      | Ok (Some [ watermark ]) ->
          Ok
            (match cell_int64_opt watermark with
             | Some w -> w < source_updated_at
             | None -> true)
      | Ok _ -> Ok true)

(* enabled_thread_metadata: state DB, memory_mode='enabled' only *)
let enabled_thread_metadata ~codex_home thread_id =
  match state_db_path ~codex_home with
  | Error e -> Error e
  | Ok db -> (
      match
        query_one db [ "rollout_path"; "cwd"; "git_branch" ]
          (Printf.sprintf
             "FROM threads WHERE threads.id = %s AND threads.memory_mode = \
              'enabled'"
             (sql_text thread_id))
      with
      | Error e -> Error e
      | Ok (Some [ rollout_path; cwd; git_branch ]) ->
          Ok (Some (cell_string rollout_path, cell_string cwd, git_branch))
      | Ok _ -> Ok None)

let stage1_columns =
  [ "thread_id"; "source_updated_at"; "raw_memory"; "rollout_summary";
    "rollout_slug"; "generated_at"; "usage_count"; "last_usage";
    "selected_for_phase2" ]

let stage1_of_row = function
  | [ thread_id; source_updated_at; raw; summary; slug; generated; usage;
      last_usage; selected ] ->
      { (stage1_output_blank (cell_string thread_id)) with
        s1_source_updated_at = cell_int64 source_updated_at;
        s1_raw_memory = cell_string raw;
        s1_rollout_summary = cell_string summary;
        s1_rollout_slug = slug;
        s1_generated_at = cell_int64 generated;
        s1_usage_count = cell_int64_opt usage;
        s1_last_usage = cell_int64_opt last_usage;
        s1_selected_for_phase2 = cell_int64 selected <> 0L }
  | _ -> invalid_arg "stage1_outputs row shape"

let stage1_hydrate ~codex_home output =
  match enabled_thread_metadata ~codex_home output.s1_thread_id with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some (rollout_path, cwd, git_branch)) ->
      Ok
        (Some
           { output with
             s1_rollout_path = rollout_path;
             s1_cwd = cwd;
             s1_git_branch = git_branch })

let delete_thread_memory_in ~codex_home kind thread_id =
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db -> (
      match
        query_one db [ "selected_for_phase2" ]
          (Printf.sprintf "FROM stage1_outputs WHERE thread_id = %s"
             (sql_text thread_id))
      with
      | Error e -> Error e
      | Ok existing ->
          let was_selected =
            match existing with
            | Some [ v ] -> cell_int64 v <> 0L
            | _ -> false
          in
          (match
             exec_changes db
               (Printf.sprintf "DELETE FROM stage1_outputs WHERE thread_id = %s;"
                  (sql_text thread_id))
           with
           | Error e -> Error e
           | Ok deleted -> (
               match
                 exec_unit db
                   (Printf.sprintf
                      "DELETE FROM jobs WHERE kind = %s AND job_key = %s;"
                      (sql_text job_kind_memory_stage1) (sql_text thread_id))
               with
               | Error e -> Error e
               | Ok () ->
                   if deleted > 0 && was_selected then
                     enqueue_global_consolidation_in ~codex_home kind
                       ~input_watermark:(now_secs ())
                   else Ok ())))

(* most recent non-empty outputs; limit applies AFTER enabled-thread
   filtering, blank raw+summary rows excluded in SQL *)
let list_stage1_outputs_for_global_in ~codex_home kind ~limit =
  if limit = 0 then Ok []
  else
    match init_db ~codex_home kind with
    | Error e -> Error e
    | Ok db -> (
        match
          query db stage1_columns
            "FROM stage1_outputs AS so WHERE length(trim(so.raw_memory)) > 0 \
             OR length(trim(so.rollout_summary)) > 0 ORDER BY \
             so.source_updated_at DESC, so.thread_id DESC"
        with
        | Error e -> Error e
        | Ok rows ->
            let rec go acc = function
              | [] -> Ok (List.rev acc)
              | _ when List.length acc >= limit -> Ok (List.rev acc)
              | row :: rest -> (
                  match stage1_hydrate ~codex_home (stage1_of_row row) with
                  | Error e -> Error e
                  | Ok None -> go acc rest
                  | Ok (Some output) -> go (output :: acc) rest)
            in
            go [] rows)

let list_stage1_outputs_for_global ~codex_home ~limit =
  list_stage1_outputs_for_global_in ~codex_home Db_memories ~limit

(* retention prune: unselected only, recency COALESCE(last_usage,
   source_updated_at), stalest first, at most [limit] *)
let prune_stage1_outputs_for_retention ~codex_home ~max_unused_days ~limit =
  if limit = 0 then Ok 0
  else
    match memories_db ~codex_home with
    | Error e -> Error e
    | Ok db ->
        let cutoff =
          Int64.sub (now_secs ())
            (Int64.mul (Int64.of_int (max 0 max_unused_days)) 86400L)
        in
        exec_changes db
          (Printf.sprintf
             "DELETE FROM stage1_outputs WHERE thread_id IN (SELECT \
              thread_id FROM stage1_outputs WHERE selected_for_phase2 = 0 \
              AND COALESCE(last_usage, source_updated_at) < %Ld ORDER BY \
              COALESCE(last_usage, source_updated_at) ASC, \
              source_updated_at ASC, thread_id ASC LIMIT %d);"
             cutoff limit)

(* phase2 input selection: usage-ranked paging over eligible rows,
   enabled-thread filter, exact (thread_id, source_updated_at)
   snapshot re-fetch, final thread_id ASC *)
let get_phase2_input_selection ~codex_home ~limit ~max_unused_days =
  if limit = 0 then Ok []
  else
    match memories_db ~codex_home with
    | Error e -> Error e
    | Ok db ->
        let cutoff =
          Int64.sub (now_secs ())
            (Int64.mul (Int64.of_int (max 0 max_unused_days)) 86400L)
        in
        let page_size = max 1 (min limit phase2_input_selection_page_size) in
        let rec page offset selected_keys =
          if List.length selected_keys >= limit then Ok (List.rev selected_keys)
          else
            match
              query db [ "so.thread_id"; "so.source_updated_at" ]
                (Printf.sprintf
                   "FROM stage1_outputs AS so WHERE \
                    (length(trim(so.raw_memory)) > 0 OR \
                    length(trim(so.rollout_summary)) > 0) AND ((so.last_usage \
                    IS NOT NULL AND so.last_usage >= %Ld) OR (so.last_usage \
                    IS NULL AND so.source_updated_at >= %Ld)) ORDER BY \
                    COALESCE(so.usage_count, 0) DESC, COALESCE(so.last_usage, \
                    so.source_updated_at) DESC, so.source_updated_at DESC, \
                    so.thread_id DESC LIMIT %d OFFSET %d"
                   cutoff cutoff page_size offset)
            with
            | Error e -> Error e
            | Ok [] -> Ok (List.rev selected_keys)
            | Ok rows ->
                let rec take keys = function
                  | [] -> Ok keys
                  | _ when List.length keys >= limit -> Ok keys
                  | [ thread_id; source_updated_at ] :: rest -> (
                      let thread_id = cell_string thread_id in
                      match enabled_thread_metadata ~codex_home thread_id with
                      | Error e -> Error e
                      | Ok None -> take keys rest
                      | Ok (Some _) ->
                          take
                            ((thread_id, cell_int64 source_updated_at) :: keys)
                            rest)
                  | _ :: rest -> take keys rest
                in
                (match take selected_keys rows with
                 | Error e -> Error e
                 | Ok keys -> page (offset + List.length rows) keys)
        in
        (match page 0 [] with
         | Error e -> Error e
         | Ok selected_keys ->
             let rec fetch acc = function
               | [] -> Ok (List.rev acc)
               | (thread_id, source_updated_at) :: rest -> (
                   match
                     query_one db stage1_columns
                       (Printf.sprintf
                          "FROM stage1_outputs AS so WHERE so.thread_id = %s \
                           AND so.source_updated_at = %Ld"
                          (sql_text thread_id) source_updated_at)
                   with
                   | Error e -> Error e
                   | Ok None -> fetch acc rest
                   | Ok (Some row) -> (
                       match stage1_hydrate ~codex_home (stage1_of_row row) with
                       | Error e -> Error e
                       | Ok None -> fetch acc rest
                       | Ok (Some output) -> fetch (output :: acc) rest))
             in
             (match fetch [] selected_keys with
              | Error e -> Error e
              | Ok selected ->
                  Ok
                    (List.sort
                       (fun a b -> String.compare a.s1_thread_id b.s1_thread_id)
                       selected)))

(* polluted: threads.memory_mode in the STATE db; enqueue phase2
   forgetting iff the thread was in the selected baseline *)
let mark_thread_memory_mode_polluted ~codex_home thread_id =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db -> (
      match
        query_one db [ "selected_for_phase2" ]
          (Printf.sprintf "FROM stage1_outputs WHERE thread_id = %s"
             (sql_text thread_id))
      with
      | Error e -> Error e
      | Ok existing -> (
          let selected =
            match existing with Some [ v ] -> cell_int64 v | _ -> 0L
          in
          match state_db_path ~codex_home with
          | Error e -> Error e
          | Ok state_db -> (
              match
                exec_changes state_db
                  (Printf.sprintf
                     "UPDATE threads SET memory_mode = 'polluted' WHERE id = \
                      %s AND memory_mode != 'polluted';"
                     (sql_text thread_id))
              with
              | Error e -> Error e
              | Ok rows ->
                  if selected <> 0L then
                    match
                      enqueue_global_consolidation ~codex_home
                        ~input_watermark:(now_secs ())
                    with
                    | Error e -> Error e
                    | Ok () -> Ok (rows > 0)
                  else Ok (rows > 0))))

type stage1_job_claim_outcome =
  | Stage1_claimed of { ownership_token : string }
  | Stage1_skipped_up_to_date
  | Stage1_skipped_running
  | Stage1_skipped_retry_backoff
  | Stage1_skipped_retry_exhausted

type phase2_job_claim_outcome =
  | Phase2_claimed of { ownership_token : string; input_watermark : int64 }
  | Phase2_skipped_running
  | Phase2_skipped_retry_unavailable
  | Phase2_skipped_cooldown

(* legacy generic outcome kept for round-2 callers *)
type job_claim_outcome =
  | Claim_acquired of { ownership_token : string }
  | Claim_already_running
  | Claim_retry_later of { retry_at : int64 }
  | Claim_exhausted

let try_claim_stage1_job_in ~codex_home kind ~thread_id ~worker_id
    ~source_updated_at ~lease_seconds ~max_running_jobs =
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db -> (
      match stage1_source_needs_update db thread_id source_updated_at with
      | Error e -> Error e
      | Ok false -> Ok Stage1_skipped_up_to_date
      | Ok true ->
          let now = now_secs () in
          let lease_until =
            Int64.add now (Int64.of_int (max 0 lease_seconds))
          in
          let token = uuid_v4 () in
          (match
             exec_changes db
               (Printf.sprintf
                  "INSERT INTO jobs (kind, job_key, status, worker_id, \
                   ownership_token, started_at, finished_at, lease_until, \
                   retry_at, retry_remaining, last_error, input_watermark, \
                   last_success_watermark) SELECT %s, %s, 'running', %s, %s, \
                   %Ld, NULL, %Ld, NULL, %d, NULL, %Ld, NULL WHERE (SELECT \
                   COUNT(*) FROM jobs WHERE kind = %s AND status = 'running' \
                   AND lease_until IS NOT NULL AND lease_until > %Ld) < %d ON \
                   CONFLICT(kind, job_key) DO UPDATE SET status = 'running', \
                   worker_id = excluded.worker_id, ownership_token = \
                   excluded.ownership_token, started_at = \
                   excluded.started_at, finished_at = NULL, lease_until = \
                   excluded.lease_until, retry_at = NULL, retry_remaining = \
                   CASE WHEN excluded.input_watermark > \
                   COALESCE(jobs.input_watermark, -1) THEN %d ELSE \
                   jobs.retry_remaining END, last_error = NULL, \
                   input_watermark = excluded.input_watermark WHERE \
                   (jobs.status != 'running' OR jobs.lease_until IS NULL OR \
                   jobs.lease_until <= excluded.started_at) AND (jobs.retry_at \
                   IS NULL OR jobs.retry_at <= excluded.started_at OR \
                   excluded.input_watermark > COALESCE(jobs.input_watermark, \
                   -1)) AND (jobs.retry_remaining > 0 OR \
                   excluded.input_watermark > COALESCE(jobs.input_watermark, \
                   -1)) AND (SELECT COUNT(*) FROM jobs AS running_jobs WHERE \
                   running_jobs.kind = excluded.kind AND running_jobs.status = \
                   'running' AND running_jobs.lease_until IS NOT NULL AND \
                   running_jobs.lease_until > excluded.started_at AND \
                   running_jobs.job_key != excluded.job_key) < %d;"
                  (sql_text job_kind_memory_stage1) (sql_text thread_id)
                  (sql_text worker_id) (sql_text token) now lease_until
                  memories_default_retry_remaining source_updated_at
                  (sql_text job_kind_memory_stage1) now max_running_jobs
                  memories_default_retry_remaining max_running_jobs)
           with
           | Error e -> Error e
           | Ok rows when rows > 0 ->
               Ok (Stage1_claimed { ownership_token = token })
           | Ok _ -> (
               match
                 query_one db
                   [ "status"; "lease_until"; "retry_at"; "retry_remaining" ]
                   (Printf.sprintf "FROM jobs WHERE kind = %s AND job_key = %s"
                      (sql_text job_kind_memory_stage1) (sql_text thread_id))
               with
               | Error e -> Error e
               | Ok (Some [ status; lease_until; retry_at; retry_remaining ]) ->
                   if cell_int64 retry_remaining <= 0L then
                     Ok Stage1_skipped_retry_exhausted
                   else if
                     match cell_int64_opt retry_at with
                     | Some t -> t > now
                     | None -> false
                   then Ok Stage1_skipped_retry_backoff
                   else if
                     cell_string status = "running"
                     && (match cell_int64_opt lease_until with
                         | Some t -> t > now
                         | None -> false)
                   then Ok Stage1_skipped_running
                   else Ok Stage1_skipped_running
               | Ok _ -> Ok Stage1_skipped_running)))

let try_claim_stage1_job ~codex_home ~thread_id ~worker_id ~source_updated_at
    ~lease_seconds ~max_running_jobs =
  try_claim_stage1_job_in ~codex_home Db_memories ~thread_id ~worker_id
    ~source_updated_at ~lease_seconds ~max_running_jobs

let mark_stage1_job_done_sql thread_id ownership_token =
  Printf.sprintf
    "UPDATE jobs SET status = 'done', finished_at = %Ld, lease_until = \
     NULL, last_error = NULL, last_success_watermark = input_watermark \
     WHERE kind = %s AND job_key = %s AND status = 'running' AND \
     ownership_token = %s;"
    (now_secs ()) (sql_text job_kind_memory_stage1) (sql_text thread_id)
    (sql_text ownership_token)

let mark_stage1_job_succeeded_in ~codex_home kind ~thread_id ~ownership_token
    output =
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db -> (
      match exec_changes db (mark_stage1_job_done_sql thread_id ownership_token) with
      | Error e -> Error e
      | Ok 0 -> Ok false
      | Ok _ -> (
          match
            exec_unit db
              (Printf.sprintf
                 "INSERT INTO stage1_outputs (thread_id, source_updated_at, \
                  raw_memory, rollout_summary, rollout_slug, generated_at) \
                  VALUES (%s, %Ld, %s, %s, %s, %Ld) ON CONFLICT(thread_id) \
                  DO UPDATE SET source_updated_at = \
                  excluded.source_updated_at, raw_memory = \
                  excluded.raw_memory, rollout_summary = \
                  excluded.rollout_summary, rollout_slug = \
                  excluded.rollout_slug, generated_at = excluded.generated_at \
                  WHERE excluded.source_updated_at >= \
                  stage1_outputs.source_updated_at;"
                 (sql_text thread_id) output.s1_source_updated_at
                 (sql_text output.s1_raw_memory)
                 (sql_text output.s1_rollout_summary)
                 (sql_text_opt output.s1_rollout_slug) (now_secs ()))
          with
          | Error e -> Error e
          | Ok () -> (
              match
                enqueue_global_consolidation_in ~codex_home kind
                  ~input_watermark:output.s1_source_updated_at
              with
              | Error e -> Error e
              | Ok () -> Ok true)))

let mark_stage1_job_succeeded ~codex_home ~thread_id ~ownership_token output =
  mark_stage1_job_succeeded_in ~codex_home Db_memories ~thread_id
    ~ownership_token output

let mark_stage1_job_succeeded_no_output ~codex_home ~thread_id ~ownership_token =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db -> (
      match exec_changes db (mark_stage1_job_done_sql thread_id ownership_token) with
      | Error e -> Error e
      | Ok 0 -> Ok false
      | Ok _ -> (
          match
            query_one db [ "input_watermark" ]
              (Printf.sprintf
                 "FROM jobs WHERE kind = %s AND job_key = %s AND \
                  ownership_token = %s"
                 (sql_text job_kind_memory_stage1) (sql_text thread_id)
                 (sql_text ownership_token))
          with
          | Error e -> Error e
          | Ok row ->
              let source_updated_at =
                match row with
                | Some [ v ] -> cell_int64 v
                | _ -> 0L
              in
              (match
                 exec_changes db
                   (Printf.sprintf
                      "DELETE FROM stage1_outputs WHERE thread_id = %s;"
                      (sql_text thread_id))
               with
               | Error e -> Error e
               | Ok deleted ->
                   if deleted > 0 then
                     match
                       enqueue_global_consolidation ~codex_home
                         ~input_watermark:source_updated_at
                     with
                     | Error e -> Error e
                     | Ok () -> Ok true
                   else Ok true)))

let mark_stage1_job_failed ~codex_home ~thread_id ~ownership_token ~error
    ~retry_delay_seconds =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db ->
      let now = now_secs () in
      (match
         exec_changes db
           (Printf.sprintf
              "UPDATE jobs SET status = 'error', finished_at = %Ld, \
               lease_until = NULL, retry_at = %Ld, retry_remaining = \
               retry_remaining - 1, last_error = %s WHERE kind = %s AND \
               job_key = %s AND status = 'running' AND ownership_token = %s;"
              now
              (Int64.add now (Int64.of_int (max 0 retry_delay_seconds)))
              (sql_text error) (sql_text job_kind_memory_stage1)
              (sql_text thread_id) (sql_text ownership_token))
       with
       | Error e -> Error e
       | Ok rows -> Ok (rows > 0))

let try_claim_global_phase2_job ~codex_home ~worker_id ~lease_seconds =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db -> (
      let now = now_secs () in
      let lease_until = Int64.add now (Int64.of_int (max 0 lease_seconds)) in
      let cooldown_cutoff =
        Int64.sub now (Int64.of_int phase2_success_cooldown_seconds)
      in
      let token = uuid_v4 () in
      match
        query_one db
          [ "status"; "lease_until"; "retry_at"; "input_watermark";
            "finished_at"; "last_error" ]
          (Printf.sprintf "FROM jobs WHERE kind = %s AND job_key = %s"
             (sql_text job_kind_memory_consolidate_global)
             (sql_text memory_consolidation_job_key))
      with
      | Error e -> Error e
      | Ok None -> (
          match
            exec_changes db
              (Printf.sprintf
                 "INSERT INTO jobs (kind, job_key, status, worker_id, \
                  ownership_token, started_at, finished_at, lease_until, \
                  retry_at, retry_remaining, last_error, input_watermark, \
                  last_success_watermark) VALUES (%s, %s, 'running', %s, %s, \
                  %Ld, NULL, %Ld, NULL, %d, NULL, 0, 0);"
                 (sql_text job_kind_memory_consolidate_global)
                 (sql_text memory_consolidation_job_key) (sql_text worker_id)
                 (sql_text token) now lease_until
                 memories_default_retry_remaining)
          with
          | Error e -> Error e
          | Ok 0 -> Ok Phase2_skipped_running
          | Ok _ ->
              Ok (Phase2_claimed { ownership_token = token; input_watermark = 0L }))
      | Ok (Some [ status; lease; retry_at; input_watermark; finished_at;
                   last_error ]) ->
          let input_watermark_value =
            Option.value (cell_int64_opt input_watermark) ~default:0L
          in
          if
            match cell_int64_opt retry_at with Some t -> t > now | None -> false
          then Ok Phase2_skipped_retry_unavailable
          else if
            cell_string status = "running"
            && (match cell_int64_opt lease with Some t -> t > now | None -> false)
          then Ok Phase2_skipped_running
          else if
            last_error = None
            && (match cell_int64_opt finished_at with
                | Some t -> t > cooldown_cutoff
                | None -> false)
          then Ok Phase2_skipped_cooldown
          else
            (match
               exec_changes db
                 (Printf.sprintf
                    "UPDATE jobs SET status = 'running', worker_id = %s, \
                     ownership_token = %s, started_at = %Ld, finished_at = \
                     NULL, lease_until = %Ld, retry_at = NULL, last_error = \
                     NULL WHERE kind = %s AND job_key = %s AND (status != \
                     'running' OR lease_until IS NULL OR lease_until <= %Ld) \
                     AND (retry_at IS NULL OR retry_at <= %Ld) AND \
                     (last_error IS NOT NULL OR finished_at IS NULL OR \
                     finished_at <= %Ld);"
                    (sql_text worker_id) (sql_text token) now lease_until
                    (sql_text job_kind_memory_consolidate_global)
                    (sql_text memory_consolidation_job_key) now now
                    cooldown_cutoff)
             with
             | Error e -> Error e
             | Ok 0 -> Ok Phase2_skipped_running
             | Ok _ ->
                 Ok
                   (Phase2_claimed
                      { ownership_token = token;
                        input_watermark = input_watermark_value }))
      | Ok (Some _) -> Error "jobs row shape")

let heartbeat_global_phase2_job ~codex_home ~ownership_token ~lease_seconds =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db -> (
      match
        exec_changes db
          (Printf.sprintf
             "UPDATE jobs SET lease_until = %Ld WHERE kind = %s AND job_key \
              = %s AND status = 'running' AND ownership_token = %s;"
             (Int64.add (now_secs ()) (Int64.of_int (max 0 lease_seconds)))
             (sql_text job_kind_memory_consolidate_global)
             (sql_text memory_consolidation_job_key)
             (sql_text ownership_token))
      with
      | Error e -> Error e
      | Ok rows -> Ok (rows > 0))

(* succeeded: status done, watermark max, selected baseline rewritten
   to the exact selected snapshots, consolidation_progress raised *)
let mark_global_phase2_job_succeeded ~codex_home ~ownership_token
    ~completed_watermark ~selected_outputs =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db -> (
      match
        exec_changes db
          (Printf.sprintf
             "UPDATE jobs SET status = 'done', finished_at = %Ld, \
              lease_until = NULL, last_error = NULL, \
              last_success_watermark = max(COALESCE(last_success_watermark, \
              0), %Ld) WHERE kind = %s AND job_key = %s AND status = \
              'running' AND ownership_token = %s;"
             (now_secs ()) completed_watermark
             (sql_text job_kind_memory_consolidate_global)
             (sql_text memory_consolidation_job_key)
             (sql_text ownership_token))
      with
      | Error e -> Error e
      | Ok 0 -> Ok false
      | Ok _ -> (
          let script =
            "UPDATE stage1_outputs SET selected_for_phase2 = 0, \
             selected_for_phase2_source_updated_at = NULL WHERE \
             selected_for_phase2 != 0 OR \
             selected_for_phase2_source_updated_at IS NOT NULL;"
            :: List.map
                 (fun output ->
                   Printf.sprintf
                     "UPDATE stage1_outputs SET selected_for_phase2 = 1, \
                      selected_for_phase2_source_updated_at = %Ld WHERE \
                      thread_id = %s AND source_updated_at = %Ld;"
                     output.s1_source_updated_at
                     (sql_text output.s1_thread_id)
                     output.s1_source_updated_at)
                 selected_outputs
            @ [ Printf.sprintf
                  "UPDATE consolidation_progress SET max_thread_count = \
                   MAX(max_thread_count, %d);"
                  (List.length selected_outputs) ]
          in
          match exec_unit db (String.concat "\n" script) with
          | Error e -> Error e
          | Ok () -> Ok true))

let mark_global_phase2_job_failed_gen ~codex_home ~ownership_token ~error
    ~retry_delay_seconds ~if_unowned =
  match memories_db ~codex_home with
  | Error e -> Error e
  | Ok db ->
      let now = now_secs () in
      let owner_clause =
        if if_unowned then
          Printf.sprintf
            " AND (ownership_token IS NULL OR ownership_token = %s)"
            (sql_text ownership_token)
        else Printf.sprintf " AND ownership_token = %s" (sql_text ownership_token)
      in
      (match
         exec_changes db
           (Printf.sprintf
              "UPDATE jobs SET status = 'error', finished_at = %Ld, \
               lease_until = NULL, retry_at = %Ld, retry_remaining = \
               max(retry_remaining - 1, 0), last_error = %s WHERE kind = %s \
               AND job_key = %s AND status = 'running'%s;"
              now
              (Int64.add now (Int64.of_int (max 0 retry_delay_seconds)))
              (sql_text error)
              (sql_text job_kind_memory_consolidate_global)
              (sql_text memory_consolidation_job_key) owner_clause)
       with
       | Error e -> Error e
       | Ok rows -> Ok (rows > 0))

let mark_global_phase2_job_failed ~codex_home ~ownership_token ~error
    ~retry_delay_seconds =
  mark_global_phase2_job_failed_gen ~codex_home ~ownership_token ~error
    ~retry_delay_seconds ~if_unowned:false

let mark_global_phase2_job_failed_if_unowned ~codex_home ~ownership_token
    ~error ~retry_delay_seconds =
  mark_global_phase2_job_failed_gen ~codex_home ~ownership_token ~error
    ~retry_delay_seconds ~if_unowned:true

type stage1_startup_claim_params = {
  startup_scan_limit : int;
  startup_max_claimed : int;
  startup_max_age_days : int64;
  startup_min_rollout_idle_hours : int64;
  startup_allowed_sources : string list;
  startup_lease_seconds : int;
}

(* claim_stage1_jobs_for_startup: active (archived=0, preview<>''),
   memory-enabled, not current thread, updated_at_ms in
   [now-max_age, now-idle], allowed sources, scan_limit bound, then
   staleness probe + claim per thread up to max_claimed *)
let claim_stage1_jobs_for_startup ~codex_home ~current_thread_id params =
  if params.startup_scan_limit = 0 || params.startup_max_claimed = 0 then
    Ok []
  else
    match state_db_path ~codex_home with
    | Error e -> Error e
    | Ok state_db -> (
        let now_ms_val = now_ms () in
        let max_age_cutoff =
          Int64.sub now_ms_val
            (Int64.mul (max 0L params.startup_max_age_days) 86400000L)
        in
        let idle_cutoff =
          Int64.sub now_ms_val
            (Int64.mul (max 0L params.startup_min_rollout_idle_hours) 3600000L)
        in
        let sources_clause =
          match params.startup_allowed_sources with
          | [] -> ""
          | sources ->
              Printf.sprintf " AND threads.source IN (%s)"
                (String.concat ", " (List.map sql_text sources))
        in
        match
          query state_db [ "threads.id"; "threads.updated_at_ms" ]
            (Printf.sprintf
               "FROM threads WHERE 1 = 1 AND threads.archived = 0 AND \
                threads.preview <> ''%s AND threads.memory_mode = 'enabled' \
                AND threads.id != %s AND threads.updated_at_ms >= %Ld AND \
                threads.updated_at_ms <= %Ld ORDER BY threads.updated_at_ms \
                DESC LIMIT %d"
               sources_clause (sql_text current_thread_id) max_age_cutoff
               idle_cutoff params.startup_scan_limit)
        with
        | Error e -> Error e
        | Ok rows -> (
            match memories_db ~codex_home with
            | Error e -> Error e
            | Ok db ->
                let rec go claimed = function
                  | [] -> Ok (List.rev claimed)
                  | _ when List.length claimed >= params.startup_max_claimed ->
                      Ok (List.rev claimed)
                  | [ thread_id; updated_at_ms ] :: rest -> (
                      let thread_id = cell_string thread_id in
                      let source_updated_at =
                        Int64.div (cell_int64 updated_at_ms) 1000L
                      in
                      match
                        stage1_source_needs_update db thread_id
                          source_updated_at
                      with
                      | Error e -> Error e
                      | Ok false -> go claimed rest
                      | Ok true -> (
                          match
                            try_claim_stage1_job ~codex_home ~thread_id
                              ~worker_id:current_thread_id ~source_updated_at
                              ~lease_seconds:params.startup_lease_seconds
                              ~max_running_jobs:params.startup_max_claimed
                          with
                          | Error e -> Error e
                          | Ok (Stage1_claimed { ownership_token }) ->
                              go ((thread_id, ownership_token) :: claimed) rest
                          | Ok _ -> go claimed rest))
                  | _ :: rest -> go claimed rest
                in
                go [] rows))

(* ---- backfill (runtime/backfill.rs) ---- *)
type backfill_state = {
  backfill_status : string;
  last_watermark : string option;
  last_success_at : int64 option;
  backfill_updated_at : int64;
}

(* ensure_backfill_state_row_in_pool: the existence probe first,
   so a held writer slot never blocks a read of the singleton;
   a missing row is repaired as pending. *)
let ensure_backfill_state_row db =
  match query db [ "1" ] "FROM backfill_state WHERE id = 1" with
  | Error e -> Error e
  | Ok (_ :: _) -> Ok ()
  | Ok [] ->
      exec_unit db
        (Printf.sprintf
           "INSERT INTO backfill_state (id, status, last_watermark, \
            last_success_at, updated_at) VALUES (1, 'pending', NULL, \
            NULL, %Ld) ON CONFLICT(id) DO NOTHING;"
           (now_secs ()))

let get_backfill_state ~codex_home =
  with_db ~codex_home Db_state (fun db ->
      match ensure_backfill_state_row db with
      | Error e -> Error e
      | Ok () -> (
          match
            query_one db
              [ "status"; "last_watermark"; "last_success_at"; "updated_at" ]
              "FROM backfill_state WHERE id=1"
          with
          | Ok (Some [ status; watermark; success; updated ]) ->
              let status = cell_string status in
              if
                status = "pending" || status = "running"
                || status = "complete"
              then
                Ok
                  { backfill_status = status;
                    last_watermark = watermark;
                    last_success_at = cell_int64_opt success;
                    backfill_updated_at = cell_int64 updated }
              else Error ("invalid backfill status: " ^ status)
          | Ok _ -> Error "backfill_state singleton row missing after ensure"
          | Error e -> Error e))

let update_backfill ~codex_home ~status ~watermark ~success =
  with_db ~codex_home Db_state (fun db ->
      match ensure_backfill_state_row db with
      | Error e -> Error e
      | Ok () ->
          exec_unit db
            (Printf.sprintf
               "UPDATE backfill_state SET status=%s, last_watermark=%s, \
                last_success_at=%s, updated_at=%Ld WHERE id=1;"
               (sql_text status) (sql_text_opt watermark)
               (if success then Int64.to_string (now_secs ())
                else "last_success_at")
               (now_secs ())))

(* runtime/backfill.rs try_claim_backfill: one guarded UPDATE --
   complete never claims; running claims only once its lease has
   expired (updated_at <= now - max(lease,0)); rows_affected = 1
   is the claim. *)
let try_claim_backfill ~codex_home ~lease_seconds =
  with_db ~codex_home Db_state (fun db ->
      match ensure_backfill_state_row db with
      | Error e -> Error e
      | Ok () ->
          let now = now_secs () in
          let lease_cutoff =
            Int64.sub now (Int64.of_int (max lease_seconds 0))
          in
          (match
             exec_changes db
               (Printf.sprintf
                  "UPDATE backfill_state SET status = 'running', \
                   updated_at = %Ld WHERE id = 1 AND status != 'complete' \
                   AND (status != 'running' OR updated_at <= %Ld);"
                  now lease_cutoff)
           with
           | Ok n -> Ok (n = 1)
           | Error e -> Error e))

let mark_backfill_running ~codex_home =
  with_db ~codex_home Db_state (fun db ->
      match ensure_backfill_state_row db with
      | Error e -> Error e
      | Ok () ->
          exec_unit db
            (Printf.sprintf
               "UPDATE backfill_state SET status = 'running', \
                updated_at = %Ld WHERE id = 1;"
               (now_secs ())))

let checkpoint_backfill ~codex_home ~watermark =
  with_db ~codex_home Db_state (fun db ->
      match ensure_backfill_state_row db with
      | Error e -> Error e
      | Ok () ->
          exec_unit db
            (Printf.sprintf
               "UPDATE backfill_state SET status = 'running', \
                last_watermark = %s, updated_at = %Ld WHERE id = 1;"
               (sql_text watermark) (now_secs ())))

(* mark_backfill_complete: a None watermark keeps the stored one
   (COALESCE), it does not clear progress. *)
let mark_backfill_complete ~codex_home ~last_watermark =
  with_db ~codex_home Db_state (fun db ->
      match ensure_backfill_state_row db with
      | Error e -> Error e
      | Ok () ->
          let now = now_secs () in
          exec_unit db
            (Printf.sprintf
               "UPDATE backfill_state SET status = 'complete', \
                last_watermark = COALESCE(%s, last_watermark), \
                last_success_at = %Ld, updated_at = %Ld WHERE id = 1;"
               (sql_text_opt last_watermark) now now))

(* runtime/threads.rs set/get_thread_memory_mode *)
let set_thread_memory_mode ~codex_home thread_id mode =
  with_db ~codex_home Db_state (fun db ->
      match
        exec_sql_ok db
          (Printf.sprintf
             "UPDATE threads SET memory_mode=%s WHERE id=%s;"
             (sql_text mode) (sql_text thread_id))
      with
      | Ok _ -> (
          match get_thread_row db thread_id with
          | Ok (Some t) -> Ok (t.memory_mode = Some mode)
          | Ok None -> Ok false
          | Error e -> Error e)
      | Error e -> Error e)

let get_thread_memory_mode ~codex_home thread_id =
  match get_thread ~codex_home thread_id with
  | Ok (Some t) -> Ok t.memory_mode
  | Ok None -> Ok None
  | Error e -> Error e

(* metadata.rs backfill_sessions_with_lease (round 18,
   executable): complete is a no-op; claim the lease or skip;
   collect sessions + archived_sessions rollout paths, sort by
   watermark (path relative to codex_home, '/' separators),
   resume strictly after the checkpointed watermark, batches of
   200 with a checkpoint per batch; per rollout: extract,
   normalize cwd, prefer existing git/title, archived_at from
   mtime for archived rollouts, upsert, then restore the rollout
   memory mode only for a missing row or legacy history (a
   paginated row's SQLite memory mode is authoritative); mark
   complete with the last watermark. Failures count, never abort
   the scan. Returns (scanned, upserted, failed). *)
let backfill_batch_size = 200
let backfill_lease_seconds = 900

let backfill_watermark_for_path codex_home path =
  let prefix = codex_home ^ "/" in
  let rel =
    if
      String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
    then
      String.sub path (String.length prefix)
        (String.length path - String.length prefix)
    else path
  in
  String.map (fun c -> if c = '\\' then '/' else c) rel

let backfill_sessions_with_lease ~codex_home ~sqlite_home ~default_provider
    ~lease_seconds =
  match get_backfill_state ~codex_home:sqlite_home with
  | Error _ -> (0, 0, 0)
  | Ok state when state.backfill_status = "complete" -> (0, 0, 0)
  | Ok _ -> (
      match try_claim_backfill ~codex_home:sqlite_home ~lease_seconds with
      | Ok false | Error _ -> (0, 0, 0)
      | Ok true ->
          let state =
            match get_backfill_state ~codex_home:sqlite_home with
            | Ok s -> s
            | Error _ ->
                {
                  backfill_status = "running";
                  last_watermark = None;
                  last_success_at = None;
                  backfill_updated_at = 0L;
                }
          in
          if state.backfill_status <> "running" then
            ignore (mark_backfill_running ~codex_home:sqlite_home);
          let entries =
            List.concat_map
              (fun archived ->
                Codex_rollout_filesystem.list_rollout_files codex_home
                  ~archived
                |> List.map (fun path ->
                       ( backfill_watermark_for_path codex_home path,
                         path, archived )))
              [ false; true ]
            |> List.sort (fun (a, _, _) (b, _, _) -> String.compare a b)
            |> List.filter (fun (watermark, _, _) ->
                   match state.last_watermark with
                   | Some last -> watermark > last
                   | None -> true)
          in
          let scanned = ref 0 in
          let upserted = ref 0 in
          let failed = ref 0 in
          let last_watermark = ref state.last_watermark in
          let rec batches = function
            | [] -> ()
            | entries ->
                let batch, rest =
                  let rec take n acc = function
                    | [] -> (List.rev acc, [])
                    | xs when n = 0 -> (List.rev acc, xs)
                    | x :: xs -> take (n - 1) (x :: acc) xs
                  in
                  take backfill_batch_size [] entries
                in
                List.iter
                  (fun (_watermark, path, archived) ->
                    incr scanned;
                    match
                      extract_metadata_from_rollout_outcome
                        ~rollout_path:path ~default_provider ()
                    with
                    | Error _ -> incr failed
                    | Ok outcome ->
                        let metadata = outcome.outcome_metadata in
                        let metadata =
                          {
                            metadata with
                            cwd =
                              normalize_cwd_for_state_db metadata.cwd;
                          }
                        in
                        let memory_mode =
                          Option.value outcome.outcome_memory_mode
                            ~default:"enabled"
                        in
                        let existing =
                          match get_thread ~codex_home:sqlite_home metadata.id with
                          | Ok v -> v
                          | Error _ -> None
                        in
                        let restore_memory_mode =
                          existing = None
                          || metadata.history_mode = "legacy"
                        in
                        let metadata =
                          match existing with
                          | Some existing ->
                              metadata
                              |> (fun m ->
                                   prefer_existing_git_info m existing)
                              |> fun m ->
                              prefer_existing_explicit_title m existing
                          | None -> metadata
                        in
                        let metadata =
                          if archived && metadata.archived_at = None
                          then
                            {
                              metadata with
                              archived_at =
                                Some
                                  (match file_mtime_ms path with
                                   | Some ms -> Int64.div ms 1000L
                                   | None -> metadata.updated_at);
                            }
                          else metadata
                        in
                        (match init_db ~codex_home:sqlite_home Db_state with
                         | Error _ -> incr failed
                         | Ok db -> (
                             match upsert_thread db metadata with
                             | Error _ -> incr failed
                             | Ok () ->
                                 if restore_memory_mode then
                                   match
                                     set_thread_memory_mode ~codex_home:sqlite_home
                                       metadata.id memory_mode
                                   with
                                   | Ok _ -> incr upserted
                                   | Error _ -> incr failed
                                 else incr upserted)))
                  batch;
                (match List.rev batch with
                 | (watermark, _, _) :: _ -> (
                     match
                       checkpoint_backfill ~codex_home:sqlite_home ~watermark
                     with
                     | Ok () -> last_watermark := Some watermark
                     | Error _ -> ())
                 | [] -> ());
                batches rest
          in
          batches entries;
          ignore
            (mark_backfill_complete ~codex_home:sqlite_home
               ~last_watermark:!last_watermark);
          (!scanned, !upserted, !failed))

let backfill_sessions ~codex_home ~default_provider =
  backfill_sessions_with_lease ~codex_home ~sqlite_home:codex_home
    ~default_provider
    ~lease_seconds:backfill_lease_seconds

(* ---- thread spawn edges / sections / projects / read state ---- *)
let upsert_thread_spawn_edge ~codex_home ~parent_thread_id ~child_thread_id
    ~status =
  with_db ~codex_home Db_state (fun db ->
      exec_unit db
        (Printf.sprintf
           "INSERT INTO thread_spawn_edges (parent_thread_id, \
            child_thread_id, status) VALUES (%s,%s,%s) ON \
            CONFLICT(child_thread_id) DO UPDATE SET \
            parent_thread_id=excluded.parent_thread_id, \
            status=excluded.status;"
           (sql_text parent_thread_id) (sql_text child_thread_id)
           (sql_text status)))

let list_thread_spawn_children ~codex_home ~parent_thread_id =
  with_db ~codex_home Db_state (fun db ->
      match
        query db [ "child_thread_id"; "status" ]
          ("FROM thread_spawn_edges WHERE parent_thread_id="
           ^ sql_text parent_thread_id ^ " ORDER BY child_thread_id")
      with
      | Ok rows ->
          Ok
            (List.filter_map
               (function
                 | [ Some child; Some status ] -> Some (child, status)
                 | _ -> None)
               rows)
      | Error e -> Error e)

let set_thread_section ~codex_home ~thread_id ~section =
  with_db ~codex_home Db_state (fun db ->
      let cols = threads_columns db in
      if List.mem "section" cols then
        exec_unit db
          (Printf.sprintf "UPDATE threads SET section=%s WHERE id=%s;"
             (sql_text_opt section) (sql_text thread_id))
      else Ok ())

let upsert_project ~codex_home ~id ~name ~position ~roots =
  with_db ~codex_home Db_state (fun db ->
      let now = now_ms () in
      match
        exec_unit db
          (Printf.sprintf
             "INSERT INTO projects (id, name, metadata, position, \
              created_at_ms, updated_at_ms) VALUES (%s,%s,'{}',%d,%Ld,%Ld) \
              ON CONFLICT(id) DO UPDATE SET name=excluded.name, \
              position=excluded.position, \
              updated_at_ms=excluded.updated_at_ms; DELETE FROM \
              project_roots WHERE project_id=%s;"
             (sql_text id) (sql_text name) position now now (sql_text id))
      with
      | Error e -> Error e
      | Ok () ->
          exec_unit db
            (String.concat ""
               (List.mapi
                  (fun i root ->
                    Printf.sprintf
                      "INSERT INTO project_roots (project_id, position, \
                       path) VALUES (%s,%d,%s);"
                      (sql_text id) i (sql_text root))
                  roots)))

let list_projects ~codex_home =
  with_db ~codex_home Db_state (fun db ->
      match
        query db [ "id"; "name"; "position" ]
          "FROM projects ORDER BY position ASC, id ASC"
      with
      | Ok rows ->
          Ok
            (List.filter_map
               (function
                 | [ Some id; Some name; Some pos ] ->
                     Some (id, name, int_of_string_opt pos |> Option.value ~default:0)
                 | _ -> None)
               rows)
      | Error e -> Error e)

let set_thread_read_receipt ~codex_home ~thread_id ~first_unread_turn
    ~revision ~last_published_turn =
  with_db ~codex_home Db_state (fun db ->
      exec_unit db
        (Printf.sprintf
           "INSERT INTO thread_read_receipts (thread_id, \
            first_unread_turn, revision, last_published_turn) VALUES \
            (%s,%s,%s,%s) ON CONFLICT(thread_id) DO UPDATE SET \
            first_unread_turn=excluded.first_unread_turn, \
            revision=excluded.revision, \
            last_published_turn=excluded.last_published_turn;"
           (sql_text thread_id) (sql_text_opt first_unread_turn)
           (sql_text revision) (sql_text_opt last_published_turn)))

(* ---- nfs_migration.rs / recovery.rs / reclamation.rs ---- *)
let is_nfs_path path =
  (* Linux file-system is_nfs: statfs NFS_SUPER_MAGIC 0x6969. The
     CLI-child engine has no statfs binding, so resolve through
     /proc/mounts: the longest matching mount point wins (a local
     bind mount under an NFS tree is not NFS), mount fields are
     octal-escaped (\040 space etc.), and a relative path is
     resolved against the cwd first. *)
  try
    let abs_path =
      if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
      else path
    in
    let unescape field =
      let buf = Buffer.create (String.length field) in
      let rec go i =
        if i < String.length field then begin
          if
            field.[i] = '\\' && i + 3 < String.length field
            && field.[i + 1] >= '0' && field.[i + 1] <= '7'
          then begin
            let code =
              ((Char.code field.[i + 1] - 48) * 64)
              + ((Char.code field.[i + 2] - 48) * 8)
              + (Char.code field.[i + 3] - 48)
            in
            Buffer.add_char buf (Char.chr code);
            go (i + 4)
          end
          else begin
            Buffer.add_char buf field.[i];
            go (i + 1)
          end
        end
      in
      go 0;
      Buffer.contents buf
    in
    let ic = open_in "/proc/mounts" in
    let rec read acc =
      match input_line ic with
      | line -> read (line :: acc)
      | exception End_of_file ->
          close_in ic;
          acc
    in
    let mounts = read [] in
    let best =
      List.fold_left
        (fun best line ->
          match String.split_on_char ' ' line with
          | _ :: mount_point :: fs_type :: _ ->
              let mount_point = unescape mount_point in
              let covers =
                abs_path = mount_point
                || mount_point = "/"
                || (String.length abs_path > String.length mount_point
                    && String.sub abs_path 0 (String.length mount_point + 1)
                       = mount_point ^ "/")
              in
              if not covers then best
              else
                (match best with
                 | Some (len, _) when len >= String.length mount_point -> best
                 | _ -> Some (String.length mount_point, fs_type))
          | _ -> best)
        None mounts
    in
    match best with
    | Some (_, fs_type) -> fs_type = "nfs" || fs_type = "nfs4"
    | None -> false
  with Sys_error _ -> false

(* nfs_migration.rs needs_migration: inspect the on-disk journal
   mode from header bytes 18/19 (2 = WAL) without opening the
   database; a missing source still needs migration when a WAL
   backup or staged DELETE replacement remains from an
   interrupted cutover. Round 26: this previously answered
   "exists and is on NFS", which is the caller's policy check,
   not the migration check. *)
let nfs_backup_directory source = source ^ "_wal_migration_backup"

let nfs_backup_database source =
  Filename.concat (nfs_backup_directory source) (Filename.basename source)

let nfs_replacement_path source =
  Filename.concat (nfs_backup_directory source) "delete.sqlite"

let regular_file_exists path =
  match Unix.lstat path with
  | st ->
      if st.Unix.st_kind = Unix.S_REG then Ok true
      else
        Error
          (Printf.sprintf
             "path already exists and is not a regular file: %s" path)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
  | exception Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let nfs_db_needs_migration source =
  match regular_file_exists source with
  | Error e -> Error e
  | Ok false -> (
      match
        ( regular_file_exists (nfs_backup_database source),
          regular_file_exists (nfs_replacement_path source) )
      with
      | Ok backup, Ok replacement -> Ok (backup || replacement)
      | Error e, _ | _, Error e -> Error e)
  | Ok true -> (
      try
        let ic = open_in_bin source in
        let header =
          try really_input_string ic 20
          with End_of_file -> ""
        in
        close_in ic;
        if String.length header < 20 then
          Error "cannot read database header"
        else if String.sub header 0 16 <> "SQLite format 3\x00" then
          Error "invalid database header"
        else
          Ok (Char.code header.[18] = 2 || Char.code header.[19] = 2)
      with Sys_error msg -> Error msg)

type nfs_migration_outcome =
  | Nfs_not_needed
  | Nfs_migrated of { destination : string }
  | Nfs_needs_confirmation

let nfs_migrate_db ~source ~destination =
  match nfs_db_needs_migration source with
  | Ok false -> Ok Nfs_not_needed
  | Ok true ->
      (try
         let ic = open_in_bin source in
         let data = really_input_string ic (in_channel_length ic) in
         close_in ic;
         let oc = open_out_bin destination in
         output_string oc data;
         close_out oc;
         Ok (Nfs_migrated { destination })
       with Sys_error msg -> Error msg)
  | Error e -> Error e

let is_sqlite_corruption_error message =
  let lower = String.lowercase_ascii message in
  let contains needle =
    let ln = String.length needle and ls = String.length lower in
    let rec go i =
      i + ln <= ls && (String.sub lower i ln = needle || go (i + 1))
    in
    go 0
  in
  contains "database disk image is malformed"
  || contains "file is not a database"
  || contains "database is corrupted"
  (* SQLITE_CORRUPT (11) schema damage: upstream classifies by
     extended code; the CLI surfaces it as this message. *)
  || contains "malformed database schema"
  || contains "invalid rootpage"

(* runtime/recovery.rs sqlite_error_detail_is_lock, verbatim *)
let sqlite_error_detail_is_lock detail =
  let lower = String.lowercase_ascii detail in
  let contains needle =
    let ln = String.length needle and ls = String.length lower in
    let rec go i =
      i + ln <= ls && (String.sub lower i ln = needle || go (i + 1))
    in
    go 0
  in
  contains "database is locked" || contains "database is busy"

(* Extended result codes: primary code is the low byte.
   SQLITE_CORRUPT=11, SQLITE_NOTADB=26 (recovery.rs corruption);
   SQLITE_BUSY=5 family is enumerated in busy_retry (261/517/773),
   not every code with primary 5. *)
let sqlite_extended_code_is_corruption code =
  let primary = code land 0xFF in
  primary = 11 || primary = 26

let sqlite_extended_code_is_busy code = List.mem code sqlite_busy_codes

(* runtime/recovery.rs backup_runtime_db_for_fresh_start:
   <home>/db-backups/sqlite-<unix_secs>-<seq>/ holding the db and
   its -wal/-shm sidecars under their original names; a blocking
   non-directory sqlite_home is moved to
   <parent>/<name>.db-backups/sqlite-<secs>-<seq>/<name> and the
   home recreated; no files found is an error, never a silent
   fresh start over a missing database. *)
let db_backup_dir_name = "db-backups"

type runtime_db_backup = { rdb_original_path : string; rdb_backup_path : string }

let create_unique_backup_dir backup_parent =
  R.mkdir_p backup_parent;
  let timestamp = now_secs () in
  let rec go sequence =
    let dir =
      Filename.concat backup_parent
        (Printf.sprintf "sqlite-%Ld-%d" timestamp sequence)
    in
    try
      Unix.mkdir dir 0o755;
      Ok dir
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (sequence + 1)
  in
  go 0

let backup_runtime_db_for_fresh_start db_path =
  let home = Filename.dirname db_path in
  if home = "" || home = "." && not (String.contains db_path '/') then
    Error
      (Printf.sprintf "database path does not have a parent directory: %s"
         db_path)
  else
    try
      let home_is_dir =
        try (Unix.stat home).Unix.st_kind = Unix.S_DIR
        with Unix.Unix_error (Unix.ENOENT, _, _) ->
          R.mkdir_p home;
          raise
            (Failure
               (Printf.sprintf
                  "no Codex runtime database files were found to back up for %s"
                  db_path))
      in
      if home_is_dir then begin
        match
          create_unique_backup_dir (Filename.concat home db_backup_dir_name)
        with
        | Error e -> Error e
        | Ok backup_dir ->
            let backups =
              List.filter_map
                (fun path ->
                  if Sys.file_exists path then begin
                    let backup_path =
                      Filename.concat backup_dir (Filename.basename path)
                    in
                    Sys.rename path backup_path;
                    Some
                      { rdb_original_path = path; rdb_backup_path = backup_path }
                  end
                  else None)
                [ db_path; db_path ^ "-wal"; db_path ^ "-shm" ]
            in
            if backups = [] then begin
              (try Unix.rmdir backup_dir with _ -> ());
              Error "no Codex runtime database files were found to back up"
            end
            else Ok backups
      end
      else begin
        (* sqlite_home itself is a file blocking the directory *)
        let parent = Filename.dirname home in
        let backup_parent =
          Filename.concat parent
            (Filename.basename home ^ "." ^ db_backup_dir_name)
        in
        match create_unique_backup_dir backup_parent with
        | Error e -> Error e
        | Ok backup_dir ->
            let backup_path =
              Filename.concat backup_dir (Filename.basename home)
            in
            Sys.rename home backup_path;
            R.mkdir_p home;
            Ok [ { rdb_original_path = home; rdb_backup_path = backup_path } ]
      end
    with
    | Failure msg -> Error msg
    | Sys_error msg -> Error msg
    | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* reclamation: incremental_vacuum in bounded batches when free bytes
   exceed MIN_FREE_BYTES=64MiB, reserve 16MiB (reclamation.rs). *)
let reclamation_min_free_bytes = 64 * 1024 * 1024
let reclamation_reserve_bytes = 16 * 1024 * 1024
let reclamation_pass_pages = 1024
let reclamation_batch_pages = 64
let reclamation_idle_interval_secs = 60
let reclamation_active_interval_ms = 50
let reclamation_contention_interval_ms = 500
let reclamation_pass_duration_ms = 100

type reclamation_outcome =
  | Reclamation_idle
  | Reclamation_active
  | Reclamation_contended
  | Reclamation_interrupted
  | Reclamation_shutdown

type reclamation_pass = {
  reclaim_pages : int;
  reclaim_outcome : reclamation_outcome;
}

(* A held sqlite3 CLI child: one dedicated connection whose
   transaction, temp tables, data_version and locks persist
   across commands (the engine's pool/connection model).
   Commands are answered with a marker row; stderr goes to a
   temp file read back on failure. *)
type sqlite_session = {
  session_pid : int;
  session_writer : out_channel;
  session_reader : in_channel;
  session_error_path : string;
  mutable session_closed : bool;
}

let sqlite_session_open ?(busy_timeout_ms = 5000) ?(read_only = false)
    ?(synchronous = "NORMAL") db_path =
  (* A session child that exits early (lock/corruption) must
     surface as an Error from the next write, not kill the
     process with SIGPIPE (round 26 NFS-migration pin). *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let error_path, error_oc =
    Filename.open_temp_file ~mode:[ Open_binary ] "occx-sqlite-" ".err"
  in
  close_out error_oc;
  let error_fd = Unix.openfile error_path [ Unix.O_WRONLY ] 0 in
  let in_read, in_write = Unix.pipe () in
  let out_read, out_write = Unix.pipe () in
  let target =
    if read_only then "file:" ^ db_path ^ "?mode=ro" else db_path
  in
  let pid =
    Unix.create_process (sqlite_bin ())
      [| sqlite_bin (); "-batch"; "-noheader"; target |]
      in_read out_write error_fd
  in
  Unix.close in_read;
  Unix.close out_write;
  Unix.close error_fd;
  let session =
    { session_pid = pid;
      session_writer = Unix.out_channel_of_descr in_write;
      session_reader = Unix.in_channel_of_descr out_read;
      session_error_path = error_path;
      session_closed = false }
  in
  output_string session.session_writer
    (Printf.sprintf
       ".bail off\nPRAGMA busy_timeout=%d;\nPRAGMA foreign_keys=ON;\n\
        PRAGMA synchronous=%s;\nSELECT 'occx-session-ready';\n"
       busy_timeout_ms synchronous);
  flush session.session_writer;
  (* PRAGMA synchronous=<mode> echoes its new value before the
     ready marker; consume through the marker. *)
  (try
     let rec wait_ready () =
       if input_line session.session_reader <> "occx-session-ready" then
         wait_ready ()
     in
     wait_ready ()
   with _ -> ());
  session

let sqlite_session_error_from session offset =
  try
    let ic = open_in_bin session.session_error_path in
    let length = in_channel_length ic in
    seek_in ic offset;
    let text = really_input_string ic (max 0 (length - offset)) in
    close_in ic;
    String.trim text
  with _ -> ""

let sqlite_session_exec session sql =
  if session.session_closed then Error "sqlite session is closed"
  else begin
    let error_offset =
      try (Unix.stat session.session_error_path).Unix.st_size with _ -> 0
    in
    (try
       output_string session.session_writer
         (sql ^ "\nSELECT 'occx-done';\n");
       flush session.session_writer
     with Sys_error _ -> ());
    let lines = ref [] in
    let rec read () =
      match input_line session.session_reader with
      | "occx-done" -> ()
      | line ->
          lines := line :: !lines;
          read ()
      | exception End_of_file -> ()
    in
    read ();
    let error = sqlite_session_error_from session error_offset in
    if error <> "" then Error error
    else Ok (String.concat "\n" (List.rev !lines))
  end

let sqlite_session_close session =
  if not session.session_closed then begin
    session.session_closed <- true;
    (try
       output_string session.session_writer ".quit\n";
       flush session.session_writer
     with _ -> ());
    (try close_out session.session_writer with _ -> ());
    (try close_in session.session_reader with _ -> ());
    (try ignore (Unix.waitpid [] session.session_pid) with _ -> ());
    (try Sys.remove session.session_error_path with _ -> ())
  end

(* runtime/reclamation.rs reclaim_pages: WAL + incremental
   auto-vacuum only, at least 64MiB and 25% free, reserve
   max(16MiB, page_count/10) pages checked inside each
   BEGIN IMMEDIATE batch on the dedicated connection, PASSIVE
   checkpoint must complete before and after every batch, 5ms
   between batches, a data_version change (another connection
   committed) ends the pass Contended. Deadline/shutdown are
   polled between batches (the CLI child has no progress
   handler); a busy batch is Contended. Round 26: the previous
   body ignored the journal/auto-vacuum/25% gates and the
   pages/10 reserve arm. [on_commit] models the upstream test's
   commit hook: it runs after the first batch commit. *)
let reclaim_db_pass ?(budget_pages = reclamation_pass_pages)
    ?(batch_pages = reclamation_batch_pages) ?deadline ?shutdown ?on_commit
    db_path =
  let shutdown_requested () =
    match shutdown with Some flag -> !flag | None -> false
  in
  let deadline_passed () =
    match deadline with
    | Some limit -> Unix.gettimeofday () >= limit
    | None -> false
  in
  if shutdown_requested () then
    Ok { reclaim_pages = 0; reclaim_outcome = Reclamation_shutdown }
  else if deadline_passed () then
    Ok { reclaim_pages = 0; reclaim_outcome = Reclamation_interrupted }
  else begin
    let session = sqlite_session_open ~busy_timeout_ms:0 db_path in
    Fun.protect
      ~finally:(fun () -> sqlite_session_close session)
      (fun () ->
        let run sql = sqlite_session_exec session sql in
        ignore (run "PRAGMA wal_autocheckpoint=0; PRAGMA cache_size=-16384;");
        let checkpoint_complete () =
          match run "PRAGMA wal_checkpoint(PASSIVE);" with
          | Ok out -> (
              match String.split_on_char '|' (String.trim out) with
              | [ busy; frames; done_frames ] ->
                  Ok (busy = "0" && frames = done_frames && frames <> "-1")
              | _ -> Ok false)
          | Error e -> Error e
        in
        let contended reclaimed =
          Ok
            { reclaim_pages = reclaimed;
              reclaim_outcome = Reclamation_contended }
        in
        match
          run
            "SELECT journal_mode || '|' || auto_vacuum || '|' || page_size \
             || '|' || page_count || '|' || freelist_count FROM \
             pragma_journal_mode, pragma_auto_vacuum, pragma_page_size, \
             pragma_page_count, pragma_freelist_count;"
        with
        | Error e ->
            if sqlite_error_is_busy e then contended 0 else Error e
        | Ok stats -> (
            match String.split_on_char '|' (String.trim stats) with
            | [ journal; auto_vacuum; page_size; pages; free ] ->
                let page_size = int_of_string page_size in
                let pages = int_of_string pages in
                let free = int_of_string free in
                if
                  journal <> "wal" || auto_vacuum <> "2"
                  || free * page_size < reclamation_min_free_bytes
                  || free < pages / 4
                then
                  Ok
                    { reclaim_pages = 0;
                      reclaim_outcome = Reclamation_idle }
                else (
                  match checkpoint_complete () with
                  | Error e ->
                      if sqlite_error_is_busy e then contended 0
                      else Error e
                  | Ok false -> contended 0
                  | Ok true -> (
                      let reserve =
                        max (reclamation_reserve_bytes / page_size)
                          (pages / 10)
                      in
                      match run "PRAGMA data_version;" with
                      | Error e -> Error e
                      | Ok version ->
                          let version = String.trim version in
                          let committed = ref false in
                          let rec go reclaimed =
                            if shutdown_requested () then
                              Ok
                                { reclaim_pages = reclaimed;
                                  reclaim_outcome = Reclamation_shutdown }
                            else if reclaimed >= budget_pages then
                              Ok
                                { reclaim_pages = reclaimed;
                                  reclaim_outcome = Reclamation_active }
                            else if deadline_passed () then
                              Ok
                                { reclaim_pages = reclaimed;
                                  reclaim_outcome =
                                    Reclamation_interrupted }
                            else
                              let batch_cap =
                                min batch_pages (budget_pages - reclaimed)
                              in
                              match
                                run
                                  (Printf.sprintf
                                     "BEGIN IMMEDIATE;\n\
                                      SELECT min(%d, freelist_count - %d) \
                                      FROM pragma_freelist_count;"
                                     batch_cap reserve)
                              with
                              | Error e ->
                                  ignore (run "ROLLBACK;");
                                  if sqlite_error_is_busy e then
                                    contended reclaimed
                                  else Error e
                              | Ok out -> (
                                  let batch =
                                    int_of_string_opt (String.trim out)
                                    |> Option.value ~default:0
                                  in
                                  if batch <= 0 then begin
                                    ignore (run "ROLLBACK;");
                                    Ok
                                      { reclaim_pages = reclaimed;
                                        reclaim_outcome = Reclamation_idle }
                                  end
                                  else
                                    match
                                      run
                                        (Printf.sprintf
                                           "PRAGMA incremental_vacuum(%d);\n\
                                            COMMIT;"
                                           batch)
                                    with
                                    | Error e ->
                                        ignore (run "ROLLBACK;");
                                        if sqlite_error_is_busy e then
                                          contended reclaimed
                                        else Error e
                                    | Ok _ -> (
                                        if not !committed then begin
                                          committed := true;
                                          match on_commit with
                                          | Some hook -> hook ()
                                          | None -> ()
                                        end;
                                        let reclaimed = reclaimed + batch in
                                        match checkpoint_complete () with
                                        | Ok false -> contended reclaimed
                                        | Error e ->
                                            if sqlite_error_is_busy e then
                                              contended reclaimed
                                            else Error e
                                        | Ok true ->
                                            Unix.sleepf 0.005;
                                            (match run "PRAGMA data_version;" with
                                             | Ok current
                                               when String.trim current
                                                    <> version ->
                                                 contended reclaimed
                                             | _ -> go reclaimed)))
                          in
                          go 0))
            | _ -> Error ("unexpected reclamation stats: " ^ stats)))
  end

let reclaim_db_pages db_path =
  match reclaim_db_pass db_path with
  | Ok pass -> Ok pass.reclaim_pages
  | Error e -> Error e

(* telemetry.rs: metric names + record shapes as data *)
let log_write_bytes_metric = "codex.db.log_write.bytes"
let log_write_max_entry_bytes_metric = "codex.db.log_write.max_entry_bytes"

type db_telemetry_record = {
  telemetry_name : string;
  telemetry_value : int64;
  telemetry_tags : (string * string) list;
}

let telemetry_record_backfill_gate ~allowed =
  { telemetry_name = "codex.db.backfill_gate";
    telemetry_value = 1L;
    telemetry_tags = [ ("allowed", if allowed then "true" else "false") ] }

let telemetry_record_fallback ~reason =
  { telemetry_name = "codex.db.fallback";
    telemetry_value = 1L;
    telemetry_tags = [ ("reason", reason) ] }

(* memory_versions.rs + memory_readiness.rs: v2 store is isolated
   (memories_v2_1.sqlite, same migrator) sharing the thread catalog;
   reset and thread deletion cover every EXISTING version (v2 only
   touched when its DB file already exists, never created by cleanup). *)
type memory_version = Memory_v1 | Memory_v2

let memory_version_directory_name = function
  | Memory_v1 -> "memories"
  | Memory_v2 -> "memories_v2"

let memories_db_kind_for_version = function
  | Memory_v1 -> Db_memories
  | Memory_v2 -> Db_memories_v2

let memories_v2_db_path ~codex_home =
  Filename.concat (sqlite_home ~codex_home) memories_v2_db_filename

let clear_memory_data ~codex_home = clear_memory_data_in ~codex_home Db_memories

let delete_thread_memory ~codex_home thread_id =
  delete_thread_memory_in ~codex_home Db_memories thread_id

let clear_all_memory_data ~codex_home =
  match clear_memory_data ~codex_home with
  | Error e -> Error e
  | Ok () ->
      if Sys.file_exists (memories_v2_db_path ~codex_home) then
        clear_memory_data_in ~codex_home Db_memories_v2
      else Ok ()

let delete_versioned_thread_memory ~codex_home thread_id =
  match delete_thread_memory ~codex_home thread_id with
  | Error e -> Error e
  | Ok () ->
      if Sys.file_exists (memories_v2_db_path ~codex_home) then
        delete_thread_memory_in ~codex_home Db_memories_v2 thread_id
      else Ok ()

(* memories_for_version (memory_versions.rs): v1 is the always-open
   store; v2 is created lazily on first use, sharing the thread
   catalog. Returns the store kind the *_for_version entry points
   below operate on (the CLI-child engine has no pool object). *)
let memories_for_version ~codex_home version =
  let kind = memories_db_kind_for_version version in
  match init_db ~codex_home kind with
  | Error e -> Error e
  | Ok _ -> Ok kind

let try_claim_stage1_job_for_version ~codex_home version ~thread_id
    ~worker_id ~source_updated_at ~lease_seconds ~max_running_jobs =
  try_claim_stage1_job_in ~codex_home (memories_db_kind_for_version version)
    ~thread_id ~worker_id ~source_updated_at ~lease_seconds ~max_running_jobs

let mark_stage1_job_succeeded_for_version ~codex_home version ~thread_id
    ~ownership_token output =
  mark_stage1_job_succeeded_in ~codex_home
    (memories_db_kind_for_version version) ~thread_id ~ownership_token output

let list_stage1_outputs_for_global_for_version ~codex_home version ~limit =
  list_stage1_outputs_for_global_in ~codex_home
    (memories_db_kind_for_version version) ~limit

(* clear_memory_data_in_sqlite_home (runtime.rs): clear every
   EXISTING version store under the sqlite home (never create one);
   returns whether anything was cleared. *)
let clear_memory_data_in_sqlite_home ~codex_home =
  let home = sqlite_home ~codex_home in
  List.fold_left
    (fun acc (kind, filename) ->
      match acc with
      | Error e -> Error e
      | Ok cleared ->
          if Sys.file_exists (Filename.concat home filename) then
            match clear_memory_data_in ~codex_home kind with
            | Error e -> Error e
            | Ok () -> Ok true
          else Ok cleared)
    (Ok false)
    [ (Db_memories, memories_db_filename);
      (Db_memories_v2, memories_v2_db_filename) ]

(* memory_readiness.rs: largest distinct source-thread count in a
   successful consolidation; kept across pruning, cleared by reset *)
let max_consolidated_thread_count ~codex_home ?(version = Memory_v1) () =
  match init_db ~codex_home (memories_db_kind_for_version version) with
  | Error e -> Error e
  | Ok db -> (
      match
        query_one db [ "max_thread_count" ]
          "FROM consolidation_progress WHERE singleton = 1"
      with
      | Error e -> Error e
      | Ok (Some [ count ]) ->
          let count = cell_int64 count in
          if count < 0L || count > 4294967295L then
            Error
              (Printf.sprintf "max_thread_count out of u32 range: %Ld" count)
          else Ok (Int64.to_int count)
      | Ok _ -> Error "consolidation_progress singleton row missing")

(* ---- sqlite.rs RuntimeDbSpec table + validation.rs quick_check ----
   (round 4) *)
type recovery_mode = Recovery_backup_and_rebuild | Recovery_unavailable

type runtime_db_spec = {
  rds_label : string;
  rds_filename : string;
  rds_kind : db_kind;
  rds_open_phase : string;
  rds_migrate_phase : string;
  rds_background_reclamation : bool;
  rds_recovery : recovery_mode;
}

let runtime_db_specs =
  [
    {
      rds_label = "state DB";
      rds_filename = state_db_filename;
      rds_kind = Db_state;
      rds_open_phase = "open_state";
      rds_migrate_phase = "migrate_state";
      rds_background_reclamation = false;
      rds_recovery = Recovery_backup_and_rebuild;
    };
    {
      rds_label = "log DB";
      rds_filename = logs_db_filename;
      rds_kind = Db_logs;
      rds_open_phase = "open_logs";
      rds_migrate_phase = "migrate_logs";
      rds_background_reclamation = true;
      rds_recovery = Recovery_backup_and_rebuild;
    };
    {
      rds_label = "goals DB";
      rds_filename = goals_db_filename;
      rds_kind = Db_goals;
      rds_open_phase = "open_goals";
      rds_migrate_phase = "migrate_goals";
      rds_background_reclamation = false;
      rds_recovery = Recovery_backup_and_rebuild;
    };
    {
      rds_label = "memories DB";
      rds_filename = memories_db_filename;
      rds_kind = Db_memories;
      rds_open_phase = "open_memories";
      rds_migrate_phase = "migrate_memories";
      rds_background_reclamation = false;
      rds_recovery = Recovery_backup_and_rebuild;
    };
    {
      rds_label = "memories v2 DB";
      rds_filename = memories_v2_db_filename;
      rds_kind = Db_memories_v2;
      rds_open_phase = "open_memories";
      rds_migrate_phase = "migrate_memories";
      rds_background_reclamation = false;
      rds_recovery = Recovery_backup_and_rebuild;
    };
    {
      rds_label = "queue DB";
      rds_filename = queue_db_filename;
      rds_kind = Db_queue;
      rds_open_phase = "open_queue";
      rds_migrate_phase = "migrate_queue";
      rds_background_reclamation = false;
      rds_recovery = Recovery_backup_and_rebuild;
    };
    {
      rds_label = "thread history DB";
      rds_filename = thread_history_db_filename;
      rds_kind = Db_thread_history;
      rds_open_phase = "open_thread_history";
      rds_migrate_phase = "migrate_thread_history";
      rds_background_reclamation = false;
      rds_recovery = Recovery_backup_and_rebuild;
    };
  ]

(* validation.rs: quick_check(1) once per file identity per config;
   attempts recorded before validation, including failed checks *)
type quick_check_outcome =
  | Quick_complete
  | Quick_incomplete
  | Quick_corrupted_needs_fixed
  | Quick_skipped

let quick_check_attempted : (int * int, unit) Hashtbl.t = Hashtbl.create 16

let sqlite_quick_check_once db_path =
  let identity =
    try
      let st = Unix.stat db_path in
      Some (st.Unix.st_dev, st.Unix.st_ino)
    with _ -> None
  in
  match identity with
  | Some id when Hashtbl.mem quick_check_attempted id -> Ok Quick_skipped
  | _ ->
      (match identity with
       | Some id -> Hashtbl.replace quick_check_attempted id ()
       | None -> ());
      (* validation.rs: "ok" = Complete, any other row = corrupted,
         a corruption error = corrupted, every other error (budget
         timeout, lock) = Incomplete, never a startup failure. *)
      (match query db_path [ "quick_check" ] "FROM pragma_quick_check(1)" with
       | Ok [ [ Some "ok" ] ] -> Ok Quick_complete
       | Ok [] -> Ok Quick_incomplete
       | Ok _ -> Ok Quick_corrupted_needs_fixed
       | Error e when is_sqlite_corruption_error e ->
           Ok Quick_corrupted_needs_fixed
       | Error _ -> Ok Quick_incomplete)
