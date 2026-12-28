(* Live goals SQLite effect (fix round 11 / pass 12).
   Upstream: state/src/runtime/goals.rs GoalStore,
   state/goals_migrations/{0001,0002}, state/src/sqlite.rs
   + sqlite/connection.rs pool initialization, and
   state/src/migrations.rs (sqlx Migrator with
   ignore_missing).  The statement bodies, bind orders,
   journal policy and busy-retry ladder are
   Codex_http_proxy_sqlite_body / Codex_goals_sqlite_pool
   decisions, executed here against a real goals_1.sqlite
   through the sqlite3 CLI as the driver subprocess (the
   same host-injection shape as the openssl TLS and git
   effects; no libsqlite3 headers in the VM image).
   Text binds travel as CAST(x'..' AS TEXT) hex literals
   and text columns return hex()-encoded, so arbitrary
   objective bytes (quotes, newlines, NUL) round-trip
   exactly and no value is ever interpolated raw.
   Migrations land in sqlx's _sqlx_migrations table with
   SHA-384 checksums of the raw migration SQL, so a
   database written here opens under upstream sqlx and
   vice versa; newer applied versions are ignored
   (ignore_missing), known-version checksum mismatch is
   VersionMismatch.  Connection init follows
   connection.rs: empty databases adopt auto_vacuum
   INCREMENTAL then the policy journal mode, existing
   databases keep theirs; synchronous matches the
   journal (WAL NORMAL / DELETE EXTRA); foreign_keys on
   (sqlx default); busy_timeout from the pool config.
   ococ overlap: ococ lib/sqlite_store.ml is opencode
   store semantics; registered, not replaced. *)

module Goals = Codex_goals
module Pool = Codex_goals_sqlite_pool
module Body = Codex_http_proxy_sqlite_body

(* ---- SHA-384 (FIPS 180-4 SHA-512 core, 384 IV) ---- *)

let sha384_hex input =
  let open Int64 in
  let k =
    [|
      0x428a2f98d728ae22L; 0x7137449123ef65cdL;
      0xb5c0fbcfec4d3b2fL; 0xe9b5dba58189dbbcL;
      0x3956c25bf348b538L; 0x59f111f1b605d019L;
      0x923f82a4af194f9bL; 0xab1c5ed5da6d8118L;
      0xd807aa98a3030242L; 0x12835b0145706fbeL;
      0x243185be4ee4b28cL; 0x550c7dc3d5ffb4e2L;
      0x72be5d74f27b896fL; 0x80deb1fe3b1696b1L;
      0x9bdc06a725c71235L; 0xc19bf174cf692694L;
      0xe49b69c19ef14ad2L; 0xefbe4786384f25e3L;
      0x0fc19dc68b8cd5b5L; 0x240ca1cc77ac9c65L;
      0x2de92c6f592b0275L; 0x4a7484aa6ea6e483L;
      0x5cb0a9dcbd41fbd4L; 0x76f988da831153b5L;
      0x983e5152ee66dfabL; 0xa831c66d2db43210L;
      0xb00327c898fb213fL; 0xbf597fc7beef0ee4L;
      0xc6e00bf33da88fc2L; 0xd5a79147930aa725L;
      0x06ca6351e003826fL; 0x142929670a0e6e70L;
      0x27b70a8546d22ffcL; 0x2e1b21385c26c926L;
      0x4d2c6dfc5ac42aedL; 0x53380d139d95b3dfL;
      0x650a73548baf63deL; 0x766a0abb3c77b2a8L;
      0x81c2c92e47edaee6L; 0x92722c851482353bL;
      0xa2bfe8a14cf10364L; 0xa81a664bbc423001L;
      0xc24b8b70d0f89791L; 0xc76c51a30654be30L;
      0xd192e819d6ef5218L; 0xd69906245565a910L;
      0xf40e35855771202aL; 0x106aa07032bbd1b8L;
      0x19a4c116b8d2d0c8L; 0x1e376c085141ab53L;
      0x2748774cdf8eeb99L; 0x34b0bcb5e19b48a8L;
      0x391c0cb3c5c95a63L; 0x4ed8aa4ae3418acbL;
      0x5b9cca4f7763e373L; 0x682e6ff3d6b2b8a3L;
      0x748f82ee5defb2fcL; 0x78a5636f43172f60L;
      0x84c87814a1f0ab72L; 0x8cc702081a6439ecL;
      0x90befffa23631e28L; 0xa4506cebde82bde9L;
      0xbef9a3f7b2c67915L; 0xc67178f2e372532bL;
      0xca273eceea26619cL; 0xd186b8c721c0c207L;
      0xeada7dd6cde0eb1eL; 0xf57d4f7fee6ed178L;
      0x06f067aa72176fbaL; 0x0a637dc5a2c898a6L;
      0x113f9804bef90daeL; 0x1b710b35131c471bL;
      0x28db77f523047d84L; 0x32caab7b40c72493L;
      0x3c9ebe0a15c9bebcL; 0x431d67c49c100d4cL;
      0x4cc5d4becb3e42b6L; 0x597f299cfc657e2aL;
      0x5fcb6fab3ad6faecL; 0x6c44198c4a475817L;
    |]
  in
  let rotr x n = logor (shift_right_logical x n) (shift_left x (64 - n)) in
  let len = String.length input in
  let bit_len = mul (of_int len) 8L in
  let padded_len =
    let rem = (len + 17) mod 128 in
    if rem = 0 then len + 17 else len + 17 + (128 - rem)
  in
  let msg = Bytes.make padded_len '\000' in
  Bytes.blit_string input 0 msg 0 len;
  Bytes.set msg len '\128';
  for i = 0 to 7 do
    Bytes.set msg (padded_len - 1 - i)
      (Char.chr
         (to_int (logand (shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let h =
    [|
      0xcbbb9d5dc1059ed8L; 0x629a292a367cd507L;
      0x9159015a3070dd17L; 0x152fecd8f70e5939L;
      0x67332667ffc00b31L; 0x8eb44a8768581511L;
      0xdb0c2e0d64f98fa7L; 0x47b5481dbefa4fa4L;
    |]
  in
  let w = Array.make 80 0L in
  for block = 0 to padded_len / 128 - 1 do
    for i = 0 to 15 do
      let o = (block * 128) + (i * 8) in
      let v = ref 0L in
      for j = 0 to 7 do
        v :=
          logor (shift_left !v 8)
            (of_int (Char.code (Bytes.get msg (o + j))))
      done;
      w.(i) <- !v
    done;
    for i = 16 to 79 do
      let s0 =
        logxor (logxor (rotr w.(i - 15) 1) (rotr w.(i - 15) 8))
          (shift_right_logical w.(i - 15) 7)
      in
      let s1 =
        logxor (logxor (rotr w.(i - 2) 19) (rotr w.(i - 2) 61))
          (shift_right_logical w.(i - 2) 6)
      in
      w.(i) <- add (add (add w.(i - 16) s0) w.(i - 7)) s1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) and f = ref h.(5) in
    let g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 79 do
      let s1 =
        logxor (logxor (rotr !e 14) (rotr !e 18)) (rotr !e 41)
      in
      let ch = logxor (logand !e !f) (logand (lognot !e) !g) in
      let t1 =
        add (add (add (add !hh s1) ch) k.(i)) w.(i)
      in
      let s0 =
        logxor (logxor (rotr !a 28) (rotr !a 34)) (rotr !a 39)
      in
      let maj =
        logxor (logxor (logand !a !b) (logand !a !c))
          (logand !b !c)
      in
      let t2 = add s0 maj in
      hh := !g;
      g := !f;
      f := !e;
      e := add !d t1;
      d := !c;
      c := !b;
      b := !a;
      a := add t1 t2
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
  let buf = Buffer.create 96 in
  for i = 0 to 5 do
    Buffer.add_string buf (Printf.sprintf "%016Lx" h.(i))
  done;
  Buffer.contents buf

(* ---- driver subprocess ---- *)

type store = {
  path : string;
  policy : Pool.journal_mode_policy;
  busy_timeout_ms : int;
}

type error = string

let hex_encode text =
  let buf = Buffer.create (String.length text * 2) in
  String.iter
    (fun c ->
      Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    text;
  Buffer.contents buf

let hex_decode text =
  let len = String.length text / 2 in
  let buf = Bytes.create len in
  for i = 0 to len - 1 do
    Bytes.set buf i
      (Char.chr (int_of_string ("0x" ^ String.sub text (i * 2) 2)))
  done;
  Bytes.to_string buf

type bind = Text of string | Int of int | Null

let bind_sql = function
  | Text text -> Printf.sprintf "CAST(x'%s' AS TEXT)" (hex_encode text)
  | Int n -> string_of_int n
  | Null -> "NULL"

let bind_opt_text = function
  | Some text -> Text text
  | None -> Null

let bind_opt_int = function Some n -> Int n | None -> Null

(* Substitute ? placeholders in order; statement SQL from
   the body contains no literal ?. *)
let fill_binds sql binds =
  let buf = Buffer.create (String.length sql + 64) in
  let binds = ref binds in
  String.iter
    (fun c ->
      if c = '?' then
        match !binds with
        | bind :: rest ->
            binds := rest;
            Buffer.add_string buf (bind_sql bind)
        | [] -> Buffer.add_char buf c
      else Buffer.add_char buf c)
    sql;
  Buffer.contents buf

let spawn_sqlite path script =
  let stdin_r, stdin_w = Unix.pipe () in
  let stdout_r, stdout_w = Unix.pipe () in
  let stderr_r, stderr_w = Unix.pipe () in
  Unix.set_close_on_exec stdin_w;
  Unix.set_close_on_exec stdout_r;
  Unix.set_close_on_exec stderr_r;
  match Unix.fork () with
  | 0 ->
      (try
         Unix.dup2 stdin_r Unix.stdin;
         Unix.dup2 stdout_w Unix.stdout;
         Unix.dup2 stderr_w Unix.stderr;
         List.iter Unix.close
           [ stdin_r; stdin_w; stdout_r; stdout_w; stderr_r;
             stderr_w ];
         Unix.execvp "sqlite3"
           [| "sqlite3"; "-batch"; "-noheader"; "-list"; path |]
       with _ -> ());
      Unix._exit 127
  | pid ->
      Unix.close stdin_r;
      Unix.close stdout_w;
      Unix.close stderr_w;
      let write_thread =
        Thread.create
          (fun () ->
            (try
               let bytes = Bytes.of_string script in
               let rec go offset =
                 if offset < Bytes.length bytes then
                   let written =
                     Unix.write stdin_w bytes offset
                       (Bytes.length bytes - offset)
                   in
                   go (offset + written)
               in
               go 0
             with _ -> ());
            (try Unix.close stdin_w with _ -> ()))
          ()
      in
      let read_all fd =
        let buf = Buffer.create 4096 in
        let chunk = Bytes.create 8192 in
        let rec go () =
          match
            (try Unix.read fd chunk 0 (Bytes.length chunk)
             with _ -> 0)
          with
          | 0 -> Buffer.contents buf
          | read ->
              Buffer.add_subbytes buf chunk 0 read;
              go ()
        in
        let text = go () in
        Unix.close fd;
        text
      in
      let stdout = read_all stdout_r in
      let stderr = read_all stderr_r in
      Thread.join write_thread;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | _ -> -1
      in
      (code, stdout, stderr)

let is_busy_error stderr =
  let lower = String.lowercase_ascii stderr in
  let contains needle =
    let n = String.length lower and m = String.length needle in
    let rec go i =
      i + m <= n
      && (String.sub lower i m = needle || go (i + 1))
    in
    go 0
  in
  contains "database is locked" || contains "database table is locked"
  || contains "database is busy"

(* One script = one connection: pragmas first (foreign
   keys, busy timeout, synchronous matched to journal),
   then the caller's statements.  Write paths retry the
   whole script on SQLITE_BUSY/LOCKED with the 100/200ms
   ladder (busy_retry.rs). *)
let run_script store ~retry script =
  let full =
    Printf.sprintf
      ".bail on\n.nullvalue NULL\n.timeout %d\nPRAGMA \
       foreign_keys = ON;\n%s\n"
      store.busy_timeout_ms script
  in
  let rec attempt delays =
    let code, stdout, stderr = spawn_sqlite store.path full in
    if code = 0 then Ok stdout
    else if retry && is_busy_error stderr then
      match delays with
      | delay :: rest ->
          Unix.sleepf (float_of_int delay /. 1000.0);
          attempt rest
      | [] -> Error (String.trim stderr)
    else Error (String.trim stderr)
  in
  attempt Body.busy_retry_delays_ms

let query_scalar store sql =
  match run_script store ~retry:false (sql ^ ";\n") with
  | Ok stdout -> Ok (String.trim stdout)
  | Error e -> Error e

(* ---- migrations (sqlx Migrator, ignore_missing) ---- *)

let migration_0001_sql =
  "CREATE TABLE thread_goals (\n    thread_id TEXT PRIMARY KEY NOT \
   NULL,\n    goal_id TEXT NOT NULL,\n    objective TEXT NOT NULL,\n    \
   status TEXT NOT NULL CHECK(status IN (\n        'active',\n        \
   'paused',\n        'blocked',\n        'usage_limited',\n        \
   'budget_limited',\n        'complete'\n    )),\n    token_budget \
   INTEGER,\n    tokens_used INTEGER NOT NULL DEFAULT 0,\n    \
   time_used_seconds INTEGER NOT NULL DEFAULT 0,\n    created_at_ms \
   INTEGER NOT NULL,\n    updated_at_ms INTEGER NOT NULL\n);\n"

let migration_0002_sql =
  "CREATE TABLE thread_goal_continuation_deferrals (\n    thread_id \
   TEXT PRIMARY KEY NOT NULL REFERENCES thread_goals(thread_id) ON \
   DELETE CASCADE\n);\n"

let migrations =
  [ (1, "thread goals", migration_0001_sql);
    (2, "thread goal continuation deferrals", migration_0002_sql) ]

let sqlx_migrations_ddl =
  "CREATE TABLE IF NOT EXISTS _sqlx_migrations (\n    version BIGINT \
   PRIMARY KEY,\n    description TEXT NOT NULL,\n    installed_on \
   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,\n    success BOOLEAN \
   NOT NULL,\n    checksum BLOB NOT NULL,\n    execution_time BIGINT \
   NOT NULL\n)"

(* sqlx checksum: SHA-384 of the raw SQL; the opposite
   line-ending variant is also accepted
   (matches_checksum in migrations.rs). *)
let checksum_matches sql checksum_hex =
  let alternate =
    if String.contains sql '\r' then
      let buf = Buffer.create (String.length sql) in
      String.iter
        (fun c -> if c <> '\r' then Buffer.add_char buf c)
        sql;
      Buffer.contents buf
    else
      let buf = Buffer.create (String.length sql + 16) in
      String.iter
        (fun c ->
          if c = '\n' then Buffer.add_string buf "\r\n"
          else Buffer.add_char buf c)
        sql;
      Buffer.contents buf
  in
  sha384_hex sql = checksum_hex
  || sha384_hex alternate = checksum_hex

let run_migrations store =
  match
    run_script store ~retry:true (sqlx_migrations_ddl ^ ";\n")
  with
  | Error e -> Error e
  | Ok _ -> (
      match
        run_script store ~retry:false
          "SELECT version, hex(checksum), success FROM \
           _sqlx_migrations ORDER BY version;\n"
      with
      | Error e -> Error e
      | Ok stdout ->
          let applied =
            String.split_on_char '\n' (String.trim stdout)
            |> List.filter (fun line -> line <> "")
            |> List.filter_map (fun line ->
                   match String.split_on_char '|' line with
                   | [ version; checksum; success ] ->
                       Option.map
                         (fun version ->
                           ( version,
                             String.lowercase_ascii checksum,
                             success = "1" ))
                         (int_of_string_opt version)
                   | _ -> None)
          in
          let rec apply = function
            | [] -> Ok ()
            | (version, description, sql) :: rest -> (
                match
                  List.find_opt
                    (fun (v, _, _) -> v = version)
                    applied
                with
                | Some (_, checksum, success) ->
                    if not success then
                      Error
                        (Printf.sprintf
                           "migration %d was previously applied \
                            but is still marked as dirty"
                           version)
                    else if not (checksum_matches sql checksum)
                    then
                      Error
                        (Printf.sprintf
                           "migration %d was previously applied \
                            but has been modified"
                           version)
                    else apply rest
                | None ->
                    (* each migration in its own transaction,
                       row recorded with success + checksum *)
                    let started = Unix.gettimeofday () in
                    let script =
                      Printf.sprintf
                        "BEGIN IMMEDIATE;\n%sINSERT INTO \
                         _sqlx_migrations (version, description, \
                         success, checksum, execution_time) \
                         VALUES (%d, CAST(x'%s' AS TEXT), 1, \
                         x'%s', 0);\nCOMMIT;\n"
                        sql version (hex_encode description)
                        (sha384_hex sql)
                    in
                    (match run_script store ~retry:true script with
                     | Error e -> Error e
                     | Ok _ ->
                         ignore started;
                         apply rest))
          in
          apply migrations)

(* ---- open: pool initialization + migrate ---- *)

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

let open_store ~sqlite_home ?(is_nfs = false)
    ?(enforce_delete_on_nfs = false) () =
  mkdir_p sqlite_home;
  let policy =
    Pool.journal_mode_policy ~is_nfs ~enforce_delete_on_nfs
  in
  let config = Pool.pool_config_for policy in
  let store =
    { path = Pool.goals_db_path ~sqlite_home;
      policy;
      busy_timeout_ms = config.busy_timeout_secs * 1000 }
  in
  (* after_connect + empty-db initialization order *)
  let init =
    match
      query_scalar store
        "SELECT NOT EXISTS (SELECT 1 FROM sqlite_schema)"
    with
    | Error e -> Error e
    | Ok empty_text -> (
        let empty = empty_text = "1" in
        let steps =
          if not empty then Ok []
          else
            match
              ( query_scalar store "PRAGMA page_count",
                query_scalar store "PRAGMA auto_vacuum" )
            with
            | Ok page_count, Ok auto_vacuum ->
                Ok
                  (Pool.empty_db_init_steps policy Pool.Runtime_db
                     ~page_count:
                       (Option.value
                          (int_of_string_opt page_count)
                          ~default:0)
                     ~auto_vacuum_mode:
                       (Option.value
                          (int_of_string_opt auto_vacuum)
                          ~default:0))
            | Error e, _ | _, Error e -> Error e
        in
        match steps with
        | Error e -> Error e
        | Ok steps ->
            let pragmas =
              List.filter_map
                (function
                  | Pool.Init_sync_normal_fresh_wal ->
                      Some "PRAGMA synchronous = NORMAL"
                  | Pool.Init_auto_vacuum pragma -> Some pragma
                  | Pool.Init_journal_mode pragma -> Some pragma
                  | _ -> None)
                steps
            in
            (match pragmas with
             | [] -> Ok ()
             | _ ->
                 Result.map
                   (fun _ -> ())
                   (run_script store ~retry:true
                      (String.concat ";\n" pragmas ^ ";\n"))))
  in
  match init with
  | Error e -> Error e
  | Ok () -> (
      match query_scalar store "PRAGMA journal_mode" with
      | Error e -> Error e
      | Ok journal -> (
          match Pool.after_connect policy ~journal with
          | Error e -> Error e
          | Ok _ -> (
              match run_migrations store with
              | Error e -> Error e
              | Ok () -> Ok store)))

let close_store _store = ()

(* ---- row decoding ---- *)

let hex_columns =
  "hex(thread_id), hex(goal_id), hex(objective), hex(status), \
   token_budget, tokens_used, time_used_seconds, created_at_ms, \
   updated_at_ms"

let decode_row line =
  match String.split_on_char '|' line with
  | [ thread_id; goal_id; objective; status; token_budget;
      tokens_used; time_used; created; updated ] -> (
      match
        Goals.goal_status_of_string (hex_decode status)
      with
      | Error e -> Error e
      | Ok status ->
          Ok
            { Goals.thread_id = hex_decode thread_id;
              goal_id = hex_decode goal_id;
              objective = hex_decode objective;
              status;
              token_budget =
                (if token_budget = "NULL" then None
                 else int_of_string_opt token_budget);
              tokens_used =
                Option.value (int_of_string_opt tokens_used)
                  ~default:0;
              time_used_seconds =
                Option.value (int_of_string_opt time_used)
                  ~default:0;
              created_at_ms =
                Option.value (int_of_string_opt created)
                  ~default:0;
              updated_at_ms =
                Option.value (int_of_string_opt updated)
                  ~default:0 })
  | _ -> Error "malformed thread_goals row"

let decode_optional stdout =
  match
    String.split_on_char '\n' (String.trim stdout)
    |> List.filter (fun line -> line <> "")
  with
  | [] -> Ok None
  | line :: _ -> Result.map Option.some (decode_row line)

(* RETURNING with hex-encoded text columns: same
   statement, output encoding only. *)
let returning_sql statement binds =
  let sql = statement.Body.sql in
  let marker = "RETURNING " in
  let rec find i =
    if i + String.length marker > String.length sql then None
    else if String.sub sql i (String.length marker) = marker
    then Some i
    else find (i + 1)
  in
  let sql =
    match find 0 with
    | Some i ->
        String.sub sql 0 (i + String.length marker) ^ hex_columns
    | None -> sql
  in
  fill_binds sql binds ^ ";\n"

let now_ms () = int_of_float (Unix.gettimeofday () *. 1000.0)

let uuid_v4 () =
  let bytes = Bytes.create 16 in
  let ic = open_in_bin "/dev/urandom" in
  really_input ic bytes 0 16;
  close_in ic;
  Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x40));
  Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  let hex = hex_encode (Bytes.to_string bytes) in
  Printf.sprintf "%s-%s-%s-%s-%s" (String.sub hex 0 8)
    (String.sub hex 8 4) (String.sub hex 12 4)
    (String.sub hex 16 4) (String.sub hex 20 12)

(* ---- GoalStore operations (runtime/goals.rs) ---- *)

let get_thread_goal store thread_id =
  let sql =
    Printf.sprintf
      "SELECT %s FROM thread_goals WHERE thread_id = %s;\n"
      hex_columns (bind_sql (Text thread_id))
  in
  match run_script store ~retry:false sql with
  | Error e -> Error e
  | Ok stdout -> decode_optional stdout

let replace_thread_goal_snapshot store (goal : Goals.thread_goal) =
  let script =
    "BEGIN IMMEDIATE;\n"
    ^ fill_binds Body.replace_snapshot_statement.Body.sql
        [ Text goal.thread_id; Text goal.goal_id;
          Text goal.objective;
          Text (Goals.goal_status_to_string goal.status);
          bind_opt_int goal.token_budget; Int goal.tokens_used;
          Int goal.time_used_seconds; Int goal.created_at_ms;
          Int goal.updated_at_ms ]
    ^ ";\n"
    ^ fill_binds Body.insert_deferral_statement.Body.sql
        [ Text goal.thread_id ]
    ^ ";\nCOMMIT;\n"
  in
  Result.map (fun _ -> ()) (run_script store ~retry:true script)

let has_thread_goal_continuation_deferral store thread_id =
  let sql =
    fill_binds Body.has_deferral_statement.Body.sql
      [ Text thread_id ]
    ^ ";\n"
  in
  match run_script store ~retry:false sql with
  | Error e -> Error e
  | Ok stdout -> Ok (String.trim stdout = "1")

let clear_thread_goal_continuation_deferral store thread_id =
  let sql =
    fill_binds Body.clear_deferral_statement.Body.sql
      [ Text thread_id ]
    ^ ";\n"
  in
  Result.map (fun _ -> ()) (run_script store ~retry:true sql)

let replace_or_insert store statement ~thread_id ~objective
    ~status ~token_budget ~goal_id ~now =
  let status =
    Goals.status_after_budget_limit status ~tokens_used:0
      ~token_budget
  in
  let sql =
    returning_sql statement
      [ Text thread_id; Text goal_id; Text objective;
        Text (Goals.goal_status_to_string status);
        bind_opt_int token_budget; Int now; Int now ]
  in
  match run_script store ~retry:true sql with
  | Error e -> Error e
  | Ok stdout -> decode_optional stdout

let replace_thread_goal store ~thread_id ~objective ~status
    ~token_budget ?goal_id ?now () =
  let goal_id = Option.value goal_id ~default:(uuid_v4 ()) in
  let now = Option.value now ~default:(now_ms ()) in
  match
    replace_or_insert store Body.replace_goal_statement
      ~thread_id ~objective ~status ~token_budget ~goal_id ~now
  with
  | Ok (Some goal) -> Ok goal
  | Ok None -> Error "replace_thread_goal returned no row"
  | Error e -> Error e

let insert_thread_goal store ~thread_id ~objective ~status
    ~token_budget ?goal_id ?now () =
  let goal_id = Option.value goal_id ~default:(uuid_v4 ()) in
  let now = Option.value now ~default:(now_ms ()) in
  replace_or_insert store Body.insert_goal_statement ~thread_id
    ~objective ~status ~token_budget ~goal_id ~now

type goal_update = {
  objective : string option;
  status : Goals.goal_status option;
  token_budget : int option option;
  expected_goal_id : string option;
}

let empty_goal_update =
  { objective = None; status = None; token_budget = None;
    expected_goal_id = None }

(* The four update statement shapes, verbatim SQL. *)
let update_thread_goal store thread_id update ?now () =
  let now = Option.value now ~default:(now_ms ()) in
  let objective = bind_opt_text update.objective in
  let expected = bind_opt_text update.expected_goal_id in
  let budget_limited = Text "budget_limited" in
  let statement =
    match (update.status, update.token_budget) with
    | Some status, Some token_budget ->
        let status = Text (Goals.goal_status_to_string status) in
        let budget = bind_opt_int token_budget in
        Some
          ( "UPDATE thread_goals SET objective = COALESCE(?, \
             objective), status = CASE WHEN status = ? AND ? IN \
             (?, ?) THEN status WHEN ? = 'active' AND ? IS NOT \
             NULL AND tokens_used >= ? THEN ? ELSE ? END, \
             token_budget = ?, updated_at_ms = ? WHERE thread_id \
             = ? AND (? IS NULL OR goal_id = ?)",
            [ objective; budget_limited; status; Text "paused";
              Text "blocked"; status; budget; budget;
              budget_limited; status; budget; Int now;
              Text thread_id; expected; expected ] )
    | Some status, None ->
        let status = Text (Goals.goal_status_to_string status) in
        Some
          ( "UPDATE thread_goals SET objective = COALESCE(?, \
             objective), status = CASE WHEN status = ? AND ? IN \
             (?, ?) THEN status WHEN ? = 'active' AND \
             token_budget IS NOT NULL AND tokens_used >= \
             token_budget THEN ? ELSE ? END, updated_at_ms = ? \
             WHERE thread_id = ? AND (? IS NULL OR goal_id = ?)",
            [ objective; budget_limited; status; Text "paused";
              Text "blocked"; status; budget_limited; status;
              Int now; Text thread_id; expected; expected ] )
    | None, Some token_budget ->
        let budget = bind_opt_int token_budget in
        Some
          ( "UPDATE thread_goals SET objective = COALESCE(?, \
             objective), token_budget = ?, status = CASE WHEN \
             status = 'active' AND ? IS NOT NULL AND tokens_used \
             >= ? THEN ? ELSE status END, updated_at_ms = ? \
             WHERE thread_id = ? AND (? IS NULL OR goal_id = ?)",
            [ objective; budget; budget; budget; budget_limited;
              Int now; Text thread_id; expected; expected ] )
    | None, None -> (
        match update.objective with
        | Some objective ->
            Some
              ( "UPDATE thread_goals SET objective = ?, \
                 updated_at_ms = ? WHERE thread_id = ? AND (? IS \
                 NULL OR goal_id = ?)",
                [ Text objective; Int now; Text thread_id;
                  expected; expected ] )
        | None -> None)
  in
  match statement with
  | None -> (
      (* no UPDATE at all: plain read + expected-id check *)
      match get_thread_goal store thread_id with
      | Error e -> Error e
      | Ok goal ->
          Ok
            (match (goal, update.expected_goal_id) with
             | Some goal, Some expected
               when goal.Goals.goal_id <> expected ->
                 None
             | goal, _ -> goal))
  | Some (sql, binds) -> (
      let script =
        fill_binds sql binds ^ ";\nSELECT changes();\n"
      in
      match run_script store ~retry:true script with
      | Error e -> Error e
      | Ok stdout ->
          let rows_affected =
            Option.value
              (int_of_string_opt (String.trim stdout))
              ~default:0
          in
          if rows_affected = 0 then Ok None
          else get_thread_goal store thread_id)

let update_active_thread_goal_status store thread_id status
    ?now () =
  let now = Option.value now ~default:(now_ms ()) in
  let status_text = Goals.goal_status_to_string status in
  let script =
    fill_binds Body.update_active_status_statement.Body.sql
      [ Text status_text; Int now; Text thread_id;
        Text status_text ]
    ^ ";\nSELECT changes();\n"
  in
  match run_script store ~retry:true script with
  | Error e -> Error e
  | Ok stdout ->
      let rows_affected =
        Option.value (int_of_string_opt (String.trim stdout))
          ~default:0
      in
      if rows_affected = 0 then Ok None
      else get_thread_goal store thread_id

let pause_active_thread_goal store thread_id ?now () =
  update_active_thread_goal_status store thread_id Goals.Paused
    ?now ()

let usage_limit_active_thread_goal store thread_id ?now () =
  update_active_thread_goal_status store thread_id
    Goals.Usage_limited ?now ()

let delete_thread_goal store thread_id =
  let sql =
    returning_sql Body.delete_goal_statement [ Text thread_id ]
  in
  match run_script store ~retry:true sql with
  | Error e -> Error e
  | Ok stdout -> decode_optional stdout

type accounting_outcome =
  | Unchanged of Goals.thread_goal option
  | Updated of Goals.thread_goal

let account_thread_goal_usage store thread_id
    ~time_delta_seconds ~token_delta ~mode ?expected_goal_id
    ?now () =
  let time_delta_seconds = max 0 time_delta_seconds in
  let token_delta = max 0 token_delta in
  if time_delta_seconds = 0 && token_delta = 0 then
    Result.map
      (fun goal -> Unchanged goal)
      (get_thread_goal store thread_id)
  else
    let now = Option.value now ~default:(now_ms ()) in
    let sql =
      Printf.sprintf
        "UPDATE thread_goals SET time_used_seconds = \
         time_used_seconds + ?, tokens_used = tokens_used + ?, \
         status = CASE WHEN %s AND token_budget IS NOT NULL AND \
         tokens_used + ? >= token_budget THEN ? ELSE status END, \
         updated_at_ms = ? WHERE thread_id = ? AND %s%s \
         RETURNING %s"
        (Body.accounting_promotion_filter_sql mode)
        (Body.accounting_status_filter_sql mode)
        (match expected_goal_id with
         | Some _ -> " AND goal_id = ?"
         | None -> "")
        hex_columns
    in
    let binds =
      [ Int time_delta_seconds; Int token_delta; Int token_delta;
        Text "budget_limited"; Int now; Text thread_id ]
      @ (match expected_goal_id with
         | Some goal_id -> [ Text goal_id ]
         | None -> [])
    in
    match
      run_script store ~retry:true (fill_binds sql binds ^ ";\n")
    with
    | Error e -> Error e
    | Ok stdout -> (
        match decode_optional stdout with
        | Error e -> Error e
        | Ok (Some goal) -> Ok (Updated goal)
        | Ok None ->
            Result.map
              (fun goal -> Unchanged goal)
              (get_thread_goal store thread_id))
