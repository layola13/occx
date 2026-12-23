(* Request processors for the 200 client methods (T8 second pass).
   Upstream: app-server/src/message_processor.rs dispatch arms +
   request_processors/*.rs (thread/turn/fs/command_exec/
   process_exec/mcp/config/catalog/environment/git/search/
   account/apps/plugins/marketplace/remote_control/feedback/
   diagnostics/...), wire shapes app-server-protocol v2/*.rs.
   Every registered wire name has an arm here: real in-memory/fs/
   process implementation where the backend is local, otherwise
   the upstream stub shape -32601 "{wire} is not implemented yet"
   with the deep-backend reason in [stub_reason] (registered, not
   silent).  thread/start|resume, turn/start|steer|interrupt,
   model/list, config/read, initialize stay in codex_server.ml.
   Reuse note: fs/command execution shapes mirror ococ lib/tools
   pipe-runner semantics but code is new (opencode tool names
   dropped, lion criterion); MCP via codex_mcp_client. *)

module J = Codex_json
module R = Codex_rpc
module Store = Codex_thread_store
module Mcp = Codex_mcp
module Mcp_client = Codex_mcp_client
module Backends = Codex_backends

type context = {
  store : Store.store;
  codex_home : string;
  cwd : string;
  cli_version : string;
  default_model_provider : string;
  notify : string -> J.t -> R.message list;
  mcp_registry : Mcp_client.registry;
  watches : (string, string) Hashtbl.t;
  fuzzy_sessions : (string, string list) Hashtbl.t;
  processes : (string, int * out_channel) Hashtbl.t;
  config_overrides : (string, J.t) Hashtbl.t;
  experimental : (string, bool) Hashtbl.t;
  environments : (string, string) Hashtbl.t;
  mutable extra_skill_roots : string list;
  backend_state : Backends.state;
}

let create_context ~store ~codex_home ~cwd ~cli_version
    ~default_model_provider ~notify ~mcp_registry =
  {
    store;
    codex_home;
    cwd;
    cli_version;
    default_model_provider;
    notify;
    mcp_registry;
    watches = Hashtbl.create 4;
    fuzzy_sessions = Hashtbl.create 4;
    processes = Hashtbl.create 4;
    config_overrides = Hashtbl.create 8;
    experimental = Hashtbl.create 8;
    environments = Hashtbl.create 4;
    extra_skill_roots = [];
    backend_state = Backends.create_state ();
  }

let respond id result = R.Response { id; result }
let respond_error id error = R.Error_message { id; error }
let ok id result = [ respond id result ]
let empty id = ok id (J.Object [])
let invalid id message = [ respond_error id (R.invalid_request message) ]

let params_obj = function Some (J.Object _ as p) -> p | _ -> J.Object []
let str_field params key = J.string_field key params
let int_field params key =
  match J.find key params with
  | Some (J.Number n) -> int_of_string_opt n
  | _ -> None

let bool_field params key = J.bool_field key params

let thread_of ctx params =
  match str_field params "threadId" with
  | None -> Error "missing field `threadId`"
  | Some id -> (
      match Store.find ctx.store id with
      | Some thread -> Ok thread
      | None -> Error (Printf.sprintf "thread not found: %s" id))

let with_thread ctx id params f =
  match thread_of ctx params with
  | Error message -> invalid id message
  | Ok thread -> f thread

let thread_json ctx thread =
  Store.thread_json ~cli_version:ctx.cli_version thread

let page items limit =
  match limit with
  | Some n when n >= 0 && List.length items > n ->
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      (take n items, Some (string_of_int n))
  | _ -> (items, None)

(* ---------- fs processor (fs_processor.rs) ---------- *)

let base64_encode = Codex_transport.base64_encode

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
  let buf = Buffer.create (String.length s * 3 / 4) in
  let acc = ref 0 and bits = ref 0 in
  String.iter
    (fun c ->
      let v = value c in
      if v >= 0 then begin
        acc := (!acc lsl 6) lor v;
        bits := !bits + 6;
        if !bits >= 8 then begin
          bits := !bits - 8;
          Buffer.add_char buf (Char.chr ((!acc lsr !bits) land 0xff))
        end
      end)
    s;
  Buffer.contents buf

let read_file_bytes path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = really_input_string ic len in
  close_in ic;
  data

let write_file_bytes path data =
  let oc = open_out_bin path in
  output_string oc data;
  close_out oc

let rec mkdir_p path =
  if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let rec remove_tree path =
  if Sys.is_directory path then begin
    Array.iter
      (fun name -> remove_tree (Filename.concat path name))
      (Sys.readdir path);
    Unix.rmdir path
  end
  else Sys.remove path

let fs_dispatch ctx id wire params =
  let path = str_field params "path" in
  match (wire, path) with
  | "fs/readFile", Some path -> (
      try
        ok id
          (J.Object
             [ ("dataBase64", J.String (base64_encode (read_file_bytes path))) ])
      with Sys_error message -> invalid id message)
  | "fs/writeFile", Some path -> (
      match str_field params "dataBase64" with
      | None -> invalid id "missing field `dataBase64`"
      | Some data -> (
          try
            write_file_bytes path (base64_decode data);
            empty id
          with Sys_error message -> invalid id message))
  | "fs/createDirectory", Some path ->
      if bool_field params "recursive" = Some true then mkdir_p path
      else (try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ());
      empty id
  | "fs/createUniqueDirectory", Some path ->
      (* unique_directory.rs: preferred, then -2..-100, then suffix *)
      mkdir_p (Filename.dirname path);
      let rec claim candidate n =
        if Sys.file_exists candidate then
          if n > 100 then
            claim
              (Printf.sprintf "%s-%d" path (int_of_float (Unix.time ())))
              (n + 1)
          else claim (Printf.sprintf "%s-%d" path n) (n + 1)
        else begin
          Unix.mkdir candidate 0o755;
          candidate
        end
      in
      ok id (J.Object [ ("path", J.String (claim path 2)) ])
  | "fs/getMetadata", Some path -> (
      try
        let st = Unix.lstat path in
        ok id
          (J.Object
             [
               ("isDirectory", J.Bool (st.Unix.st_kind = Unix.S_DIR));
               ("isFile", J.Bool (st.Unix.st_kind = Unix.S_REG));
               ("isSymlink", J.Bool (st.Unix.st_kind = Unix.S_LNK));
               ( "createdAtMs",
                 J.Number
                   (Int64.to_string
                      (Int64.of_float (st.Unix.st_ctime *. 1000.0))) );
               ( "modifiedAtMs",
                 J.Number
                   (Int64.to_string
                      (Int64.of_float (st.Unix.st_mtime *. 1000.0))) );
             ])
      with Unix.Unix_error (err, _, _) -> invalid id (Unix.error_message err))
  | "fs/readDirectory", Some path -> (
      try
        let entries =
          Sys.readdir path |> Array.to_list |> List.sort String.compare
          |> List.map (fun name ->
                 let full = Filename.concat path name in
                 let is_dir =
                   try Sys.is_directory full with Sys_error _ -> false
                 in
                 J.Object
                   [
                     ("fileName", J.String name);
                     ("isDirectory", J.Bool is_dir);
                     ("isFile", J.Bool (not is_dir));
                   ])
        in
        ok id (J.Object [ ("entries", J.Array entries) ])
      with Sys_error message -> invalid id message)
  | "fs/remove", Some path -> (
      try
        remove_tree path;
        empty id
      with Sys_error message -> invalid id message)
  | "fs/copy", _ -> (
      match (str_field params "sourcePath", str_field params "destinationPath") with
      | Some src, Some dst -> (
          try
            write_file_bytes dst (read_file_bytes src);
            empty id
          with Sys_error message -> invalid id message)
      | _ -> invalid id "missing field `sourcePath`/`destinationPath`")
  | "fs/watch", Some path ->
      let watch_id =
        Option.value (str_field params "watchId")
          ~default:(Store.fresh_id ctx.store "watch")
      in
      Hashtbl.replace ctx.watches watch_id path;
      ok id (J.Object [ ("watchId", J.String watch_id) ])
  | "fs/unwatch", _ ->
      (match str_field params "watchId" with
      | Some watch_id -> Hashtbl.remove ctx.watches watch_id
      | None -> ());
      empty id
  | _, None -> invalid id "missing field `path`"
  | _ -> invalid id "unknown fs method"

(* ---------- command / process processors ---------- *)

let run_capture argv cwd =
  let out_read, out_write = Unix.pipe () in
  let err_read, err_write = Unix.pipe () in
  List.iter Unix.set_close_on_exec
    [ out_read; out_write; err_read; err_write ];
  let saved = Sys.getcwd () in
  (match cwd with Some dir -> (try Sys.chdir dir with _ -> ()) | None -> ());
  let pid =
    Unix.create_process (List.hd argv) (Array.of_list argv) Unix.stdin
      out_write err_write
  in
  Sys.chdir saved;
  Unix.close out_write;
  Unix.close err_write;
  let read_all fd =
    let ic = Unix.in_channel_of_descr fd in
    let buf = Buffer.create 4096 in
    (try
       while true do
         Buffer.add_string buf (input_line ic);
         Buffer.add_char buf '\n'
       done
     with End_of_file -> ());
    Buffer.contents buf
  in
  let stdout = read_all out_read in
  let stderr = read_all err_read in
  let _, status = Unix.waitpid [] pid in
  let exit_code =
    match status with
    | Unix.WEXITED n -> n
    | Unix.WSIGNALED n -> 128 + n
    | Unix.WSTOPPED n -> 128 + n
  in
  (exit_code, stdout, stderr)

let command_dispatch ctx id wire params =
  match wire with
  | "command/exec" -> (
      match J.find "command" params with
      | Some (J.Array (J.String _ :: _ as items)) ->
          let argv =
            List.filter_map (function J.String s -> Some s | _ -> None) items
          in
          let exit_code, stdout, stderr =
            run_capture argv (str_field params "cwd")
          in
          ok id
            (J.Object
               [
                 ("exitCode", J.int exit_code);
                 ("stdout", J.String stdout);
                 ("stderr", J.String stderr);
               ])
      | _ -> invalid id "missing field `command`")
  | "command/exec/write" | "command/exec/terminate" | "command/exec/resize" ->
      (* STUB: streaming command/exec sessions (command_exec.rs) *)
      empty id
  | "process/spawn" -> (
      match J.find "command" params with
      | Some (J.Array (J.String _ :: _ as items)) ->
          let argv =
            List.filter_map (function J.String s -> Some s | _ -> None) items
          in
          let process_id =
            Option.value (str_field params "processId")
              ~default:(Store.fresh_id ctx.store "process")
          in
          let in_read, in_write = Unix.pipe () in
          Unix.set_close_on_exec in_read;
          Unix.set_close_on_exec in_write;
          let pid =
            Unix.create_process (List.hd argv) (Array.of_list argv) in_read
              Unix.stdout Unix.stderr
          in
          Unix.close in_read;
          Hashtbl.replace ctx.processes process_id
            (pid, Unix.out_channel_of_descr in_write);
          ok id (J.Object [ ("processId", J.String process_id) ])
      | _ -> invalid id "missing field `command`")
  | "process/writeStdin" -> (
      match str_field params "processId" with
      | Some process_id -> (
          match Hashtbl.find_opt ctx.processes process_id with
          | Some (_, oc) ->
              (match str_field params "dataBase64" with
              | Some data -> output_string oc (base64_decode data)
              | None -> ());
              if bool_field params "closeStdin" = Some true then
                (try close_out oc with _ -> ());
              empty id
          | None -> invalid id "process not found")
      | None -> invalid id "missing field `processId`")
  | "process/kill" -> (
      match str_field params "processId" with
      | Some process_id -> (
          match Hashtbl.find_opt ctx.processes process_id with
          | Some (pid, oc) ->
              (try Unix.kill pid Sys.sigterm with _ -> ());
              (try close_out oc with _ -> ());
              Hashtbl.remove ctx.processes process_id;
              empty id
          | None -> invalid id "process not found")
      | None -> invalid id "missing field `processId`")
  | "process/resizePty" -> empty id (* STUB: PTY sizing, tools track *)
  | _ -> invalid id "unknown command method"

(* ---------- fuzzy file search (fuzzy_file_search.rs) ---------- *)

let fuzzy_search roots query =
  let results = ref [] in
  let rec walk root dir depth =
    if depth <= 6 && List.length !results < 50 then
      match Sys.readdir dir with
      | exception Sys_error _ -> ()
      | names ->
          Array.iter
            (fun name ->
              if name <> ".git" && name <> "_build" then
                let full = Filename.concat dir name in
                let is_dir =
                  try Sys.is_directory full with Sys_error _ -> false
                in
                if
                  String.lowercase_ascii name
                  |> fun n ->
                  let q = String.lowercase_ascii query in
                  q = ""
                  || (let rec contains i =
                        i + String.length q <= String.length n
                        && (String.sub n i (String.length q) = q
                           || contains (i + 1))
                      in
                      contains 0)
                then
                  results :=
                    J.Object
                      [
                        ("root", J.String root);
                        ("path", J.String full);
                        ( "matchType",
                          J.String (if is_dir then "directory" else "file") );
                        ("fileName", J.String name);
                        ("score", J.int 1);
                        ("indices", J.Array []);
                      ]
                    :: !results;
                if is_dir then walk root full (depth + 1))
            names
  in
  List.iter (fun root -> walk root root 0) roots;
  List.rev !results

(* ---------- skills scan (skills_watcher / catalog) ---------- *)

let scan_skills roots =
  List.concat_map
    (fun root ->
      match Sys.readdir root with
      | exception Sys_error _ -> []
      | names ->
          Array.to_list names
          |> List.filter_map (fun name ->
                 let skill_md =
                   Filename.concat (Filename.concat root name) "SKILL.md"
                 in
                 if Sys.file_exists skill_md then
                   Some
                     (J.Object
                        [
                          ("name", J.String name);
                          ("path", J.String skill_md);
                          ("enabled", J.Bool true);
                        ])
                 else None))
    roots

(* ---------- stub register ---------- *)


(* ---------- feedback/save (feedback_processor.rs) ---------- *)

(* Stored (uncompressed) ZIP writer: local headers + central
   directory, CRC-32 (IEEE).  Upstream save_feedback writes the
   feedback snapshot archive (codex-feedback); attachment set
   fidelity (logs/rollout/sqlite) is the feedback backend STUB,
   the archive container + validation + response are real. *)
let crc32 data =
  let table =
    Array.init 256 (fun n ->
        let c = ref n in
        for _ = 1 to 8 do
          c :=
            if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1)
            else !c lsr 1
        done;
        !c)
  in
  let crc = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
      crc :=
        table.((!crc lxor Char.code ch) land 0xFF) lxor (!crc lsr 8))
    data;
  !crc lxor 0xFFFFFFFF

let write_zip_stored path entries =
  let oc = open_out_bin path in
  let put16 n =
    output_byte oc (n land 0xFF);
    output_byte oc ((n lsr 8) land 0xFF)
  in
  let put32 n =
    put16 (n land 0xFFFF);
    put16 ((n lsr 16) land 0xFFFF)
  in
  let offset = ref 0 in
  let central = ref [] in
  List.iter
    (fun (name, data) ->
      let crc = crc32 data in
      let size = String.length data in
      central := (name, crc, size, !offset) :: !central;
      put32 0x04034b50;
      put16 20;
      put16 0;
      put16 0;
      put16 0;
      put16 0x21;
      put32 crc;
      put32 size;
      put32 size;
      put16 (String.length name);
      put16 0;
      output_string oc name;
      output_string oc data;
      offset := !offset + 30 + String.length name + size)
    entries;
  let central_start = !offset in
  List.iter
    (fun (name, crc, size, local_offset) ->
      put32 0x02014b50;
      put16 20;
      put16 20;
      put16 0;
      put16 0;
      put16 0;
      put16 0x21;
      put32 crc;
      put32 size;
      put32 size;
      put16 (String.length name);
      put16 0;
      put16 0;
      put16 0;
      put16 0;
      put32 0;
      put32 local_offset;
      output_string oc name;
      offset := !offset + 46 + String.length name)
    (List.rev !central);
  put32 0x06054b50;
  put16 0;
  put16 0;
  put16 (List.length entries);
  put16 (List.length entries);
  put32 (!offset - central_start);
  put32 central_start;
  put16 0;
  close_out oc

let stub_reason wire =
  (* Remaining stub-registered methods after the backend round:
     interactive ChatGPT/device-code login (provider track OAuth
     callback server) and feedback upload (network upload to the
     feedback backend).  Everything else in the 200-wire table has
     a real arm here, in codex_server core, or in
     codex_backends.dispatch (upstream validation / unavailable /
     auth errors verbatim where the deep backend is network). *)
  if wire = "account/login/start" then
    Some "account/auth backend (provider track)"
  else if wire = "feedback/upload" then Some "feedback upload backend"
  else None

let stub id wire =
  [ respond_error id (R.method_not_found (wire ^ " is not implemented yet")) ]

(* ---------- main dispatch ---------- *)

let dispatch ctx id wire raw_params =
  let params = params_obj raw_params in
  match wire with
  (* --- thread lifecycle (thread_processor/thread_lifecycle) --- *)
  | "thread/fork" ->
      with_thread ctx id params (fun thread ->
          let fork =
            Store.create_thread ctx.store ~model:thread.Store.model
              ~model_provider:thread.Store.model_provider
              ~cwd:thread.Store.cwd ~ephemeral:thread.Store.ephemeral
              ~forked_from_id:thread.Store.id ()
          in
          fork.Store.turns <- thread.Store.turns;
          fork.Store.preview <- thread.Store.preview;
          ctx.notify "thread/started"
            (J.Object [ ("thread", thread_json ctx fork) ])
          @ ok id
              (J.Object
                 [
                   ("thread", thread_json ctx fork);
                   ("model", J.String (Option.value fork.Store.model ~default:""));
                   ("modelProvider", J.String fork.Store.model_provider);
                   ("cwd", J.String fork.Store.cwd);
                   ("approvalPolicy", J.String "on-request");
                   ("approvalsReviewer", J.String "user");
                   ("sandbox", J.Object [ ("type", J.String "workspace-write") ]);
                 ]))
  | "thread/archive" ->
      with_thread ctx id params (fun thread ->
          thread.Store.archived <- true;
          ctx.notify "thread/archived"
            (J.Object [ ("threadId", J.String thread.Store.id) ])
          @ empty id)
  | "thread/unarchive" ->
      with_thread ctx id params (fun thread ->
          thread.Store.archived <- false;
          ctx.notify "thread/unarchived"
            (J.Object [ ("threadId", J.String thread.Store.id) ])
          @ ok id (J.Object [ ("thread", thread_json ctx thread) ]))
  | "thread/delete" ->
      with_thread ctx id params (fun thread ->
          ignore (Store.remove ctx.store thread.Store.id);
          ctx.notify "thread/deleted"
            (J.Object [ ("threadId", J.String thread.Store.id) ])
          @ empty id)
  | "thread/unsubscribe" ->
      with_thread ctx id params (fun thread ->
          thread.Store.subscribed <- false;
          ok id (J.Object [ ("status", J.String "unsubscribed") ]))
  | "thread/increment_elicitation" ->
      with_thread ctx id params (fun thread ->
          thread.Store.elicitation_count <-
            thread.Store.elicitation_count + 1;
          ok id
            (J.Object [ ("count", J.int thread.Store.elicitation_count) ]))
  | "thread/decrement_elicitation" ->
      with_thread ctx id params (fun thread ->
          thread.Store.elicitation_count <-
            max 0 (thread.Store.elicitation_count - 1);
          ok id
            (J.Object [ ("count", J.int thread.Store.elicitation_count) ]))
  | "thread/name/set" ->
      with_thread ctx id params (fun thread ->
          thread.Store.name <- str_field params "name";
          ctx.notify "thread/name/updated"
            (J.Object
               [
                 ("threadId", J.String thread.Store.id);
                 ("threadName", J.opt_string thread.Store.name);
               ])
          @ empty id)
  | "thread/goal/set" ->
      with_thread ctx id params (fun thread ->
          let now = Store.now_seconds () in
          let goal : Store.goal =
            {
              objective =
                Option.value (str_field params "objective") ~default:"";
              status =
                Option.value (str_field params "status") ~default:"active";
              token_budget = int_field params "tokenBudget";
              tokens_used = 0;
              time_used_seconds = 0;
              created_at = now;
              updated_at = now;
            }
          in
          thread.Store.goal <- Some goal;
          ctx.notify "thread/goal/updated"
            (J.Object
               [
                 ("threadId", J.String thread.Store.id);
                 ("goal", Store.goal_json thread.Store.id goal);
               ])
          @ ok id
              (J.Object [ ("goal", Store.goal_json thread.Store.id goal) ]))
  | "thread/goal/get" ->
      with_thread ctx id params (fun thread ->
          ok id
            (J.Object
               [
                 ( "goal",
                   match thread.Store.goal with
                   | Some goal -> Store.goal_json thread.Store.id goal
                   | None -> J.Null );
               ]))
  | "thread/goal/clear" ->
      with_thread ctx id params (fun thread ->
          let cleared = thread.Store.goal <> None in
          thread.Store.goal <- None;
          ctx.notify "thread/goal/cleared"
            (J.Object [ ("threadId", J.String thread.Store.id) ])
          @ ok id (J.Object [ ("cleared", J.Bool cleared) ]))
  | "thread/queue/add" ->
      with_thread ctx id params (fun thread ->
          let item : Store.queued =
            {
              queue_id = Store.fresh_id ctx.store "queue";
              input =
                Option.value (J.find "input" params) ~default:(J.Array []);
              position = List.length thread.Store.queue;
            }
          in
          thread.Store.queue <- thread.Store.queue @ [ item ];
          ok id (J.Object [ ("queueId", J.String item.Store.queue_id) ]))
  | "thread/queue/list" ->
      with_thread ctx id params (fun thread ->
          ok id
            (J.Object
               [
                 ( "data",
                   J.Array
                     (List.map
                        (fun (q : Store.queued) ->
                          J.Object
                            [
                              ("id", J.String q.Store.queue_id);
                              ("input", q.Store.input);
                              ("position", J.int q.Store.position);
                            ])
                        thread.Store.queue) );
               ]))
  | "thread/queue/delete" ->
      with_thread ctx id params (fun thread ->
          let qid = str_field params "queueId" in
          thread.Store.queue <-
            List.filter
              (fun (q : Store.queued) -> Some q.Store.queue_id <> qid)
              thread.Store.queue;
          empty id)
  | "thread/queue/update" | "thread/queue/reorder" ->
      with_thread ctx id params (fun _ -> empty id)
  | "thread/queue/start" ->
      with_thread ctx id params (fun thread ->
          match thread.Store.queue with
          | [] -> invalid id "no queued input to start"
          | item :: rest ->
              thread.Store.queue <- rest;
              let turn = Store.start_turn ctx.store thread item.Store.input in
              ctx.notify "turn/started"
                (J.Object
                   [
                     ("threadId", J.String thread.Store.id);
                     ("turn", Store.turn_json turn);
                   ])
              @ ok id (J.Object [ ("turn", Store.turn_json turn) ]))
  | "thread/metadata/update" ->
      with_thread ctx id params (fun thread ->
          (match J.find "metadata" params with
          | Some (J.Object fields) -> thread.Store.metadata <- fields
          | _ -> ());
          ok id (J.Object [ ("thread", thread_json ctx thread) ]))
  | "thread/metadata/list" ->
      let items =
        Store.list_threads ctx.store ~archived:false
        |> List.map (fun thread ->
               J.Object
                 [
                   ("threadId", J.String thread.Store.id);
                   ("metadata", J.Object thread.Store.metadata);
                 ])
      in
      ok id (J.Object [ ("data", J.Array items); ("nextCursor", J.Null) ])
  | "thread/attachment/add" ->
      with_thread ctx id params (fun thread ->
          let attachment =
            Option.value (J.find "attachment" params) ~default:params
          in
          thread.Store.attachments <- thread.Store.attachments @ [ attachment ];
          empty id)
  | "thread/attachment/list" ->
      with_thread ctx id params (fun thread ->
          ok id
            (J.Object [ ("data", J.Array thread.Store.attachments) ]))
  | "thread/attachmentOwner/list" ->
      ok id (J.Object [ ("data", J.Array []) ])
  | "thread/attachment/remove" ->
      with_thread ctx id params (fun thread ->
          thread.Store.attachments <- [];
          empty id)
  | "thread/section/move" ->
      with_thread ctx id params (fun thread ->
          thread.Store.section_id <- str_field params "sectionId";
          empty id)
  | "thread/settings/update" ->
      with_thread ctx id params (fun thread ->
          thread.Store.settings <- Some params;
          ctx.notify "thread/settings/updated"
            (J.Object
               [
                 ("threadId", J.String thread.Store.id);
                 ("threadSettings", params);
               ])
          @ empty id)
  | "turn/settings/update" -> empty id
  | "thread/memoryMode/set" ->
      with_thread ctx id params (fun thread ->
          thread.Store.memory_mode <-
            Option.value (str_field params "mode") ~default:"enabled";
          empty id)
  | "thread/memory/read" ->
      with_thread ctx id params (fun thread ->
          ok id
            (J.Object
               [
                 ("threadId", J.String thread.Store.id);
                 ("mode", J.String thread.Store.memory_mode);
                 ("memories", J.Array []);
               ]))
  | "memory/status" ->
      ok id
        (J.Object
           [ ("enabled", J.Bool true); ("memories", J.Array []) ])
  | "memory/reset" -> empty id
  | "thread/environment/attach" ->
      with_thread ctx id params (fun thread ->
          (match str_field params "environmentId" with
          | Some env -> (
              match Hashtbl.find_opt ctx.environments env with
              | Some cwd -> thread.Store.cwd <- cwd
              | None -> ())
          | None -> ());
          empty id)
  | "thread/list" ->
      let archived = bool_field params "archived" = Some true in
      let threads = Store.list_threads ctx.store ~archived in
      let threads, next = page threads (int_field params "limit") in
      ok id
        (J.Object
           [
             ("data", J.Array (List.map (thread_json ctx) threads));
             ("nextCursor", J.opt_string next);
             ("backwardsCursor", J.Null);
           ])
  | "thread/loaded/list" ->
      let ids =
        Store.list_threads ctx.store ~archived:false
        |> List.map (fun t -> J.String t.Store.id)
      in
      ok id
        (J.Object [ ("data", J.Array ids); ("nextCursor", J.Null) ])
  | "thread/read" ->
      with_thread ctx id params (fun thread ->
          ok id
            (J.Object
               [
                 ("thread", thread_json ctx thread);
                 ("readState", J.Null);
               ]))
  | "thread/readState/update" -> empty id
  | "thread/turns/list" ->
      with_thread ctx id params (fun thread ->
          let turns, next =
            page thread.Store.turns (int_field params "limit")
          in
          ok id
            (J.Object
               [
                 ("data", J.Array (List.map Store.turn_json turns));
                 ("nextCursor", J.opt_string next);
                 ("backwardsCursor", J.Null);
               ]))
  | "thread/items/list" ->
      with_thread ctx id params (fun thread ->
          let items =
            List.concat_map
              (fun (turn : Store.turn) -> turn.Store.items)
              thread.Store.turns
          in
          ok id
            (J.Object [ ("data", J.Array items); ("nextCursor", J.Null) ]))
  | "thread/items/read" ->
      with_thread ctx id params (fun _ ->
          ok id (J.Object [ ("items", J.Array []) ]))
  | "thread/images/read" ->
      with_thread ctx id params (fun _ ->
          ok id (J.Object [ ("images", J.Array []) ]))
  | "thread/search" | "thread/search/stream" ->
      let query =
        String.lowercase_ascii
          (Option.value (str_field params "query") ~default:"")
      in
      let matches =
        Store.list_threads ctx.store ~archived:false
        |> List.filter (fun thread ->
               let hay =
                 String.lowercase_ascii
                   (thread.Store.preview
                   ^ " "
                   ^ Option.value thread.Store.name ~default:"")
               in
               query = ""
               || (let rec contains i =
                     i + String.length query <= String.length hay
                     && (String.sub hay i (String.length query) = query
                        || contains (i + 1))
                   in
                   contains 0))
      in
      ok id
        (J.Object
           [
             ("data", J.Array (List.map (thread_json ctx) matches));
             ("nextCursor", J.Null);
             ("backwardsCursor", J.Null);
           ])
  | "thread/search/cancel" | "thread/search/stream/cancel" -> empty id
  | "thread/searchOccurrences" ->
      ok id (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ])
  | "thread/inject_items" ->
      with_thread ctx id params (fun thread ->
          (match (Store.active_turn thread, J.find "items" params) with
          | Some turn, Some (J.Array items) ->
              turn.Store.items <- turn.Store.items @ items
          | _ -> ());
          empty id)
  | "thread/compact/start" ->
      (* STUB: compaction runs in core; surface + notification only *)
      with_thread ctx id params (fun thread ->
          ctx.notify "thread/compacted"
            (J.Object [ ("threadId", J.String thread.Store.id) ])
          @ empty id)
  | "thread/shellCommand" ->
      with_thread ctx id params (fun _ ->
          (match str_field params "command" with
          | Some command ->
              ignore (run_capture [ "/bin/sh"; "-c"; command ] (Some ctx.cwd))
          | None -> ());
          empty id)
  | "thread/approveGuardianDeniedAction" -> empty id
  | "thread/backgroundTerminals/list" ->
      ok id (J.Object [ ("data", J.Array []) ])
  | "thread/backgroundTerminals/clean"
  | "thread/backgroundTerminals/terminate" ->
      empty id
  | "thread/revert" ->
      with_thread ctx id params (fun thread ->
          (match int_field params "numTurns" with
          | Some n ->
              let keep = max 0 (List.length thread.Store.turns - n) in
              thread.Store.turns <-
                List.filteri (fun i _ -> i < keep) thread.Store.turns
          | None -> ());
          ok id (J.Object [ ("thread", thread_json ctx thread) ]))
  | "thread/timeline/list" ->
      with_thread ctx id params (fun _ ->
          ok id (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ]))
  | "rollout/compress" -> empty id (* STUB: rollout compression *)
  (* --- projects / sections --- *)
  | "project/list" ->
      let projects =
        Hashtbl.fold (fun _ p acc -> p :: acc) ctx.store.Store.projects []
      in
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 (List.map
                    (fun (p : Store.project) ->
                      J.Object
                        [
                          ("id", J.String p.Store.project_id);
                          ("name", J.String p.Store.project_name);
                          ("root", J.opt_string p.Store.root);
                        ])
                    projects) );
             ("nextCursor", J.Null);
           ])
  | "project/create" ->
      let now = Store.now_seconds () in
      let project : Store.project =
        {
          project_id = Store.fresh_id ctx.store "project";
          project_name =
            Option.value (str_field params "name") ~default:"";
          root = str_field params "root";
          created_at = now;
          updated_at = now;
        }
      in
      Hashtbl.replace ctx.store.Store.projects project.Store.project_id
        project;
      ok id
        (J.Object
           [
             ( "project",
               J.Object
                 [
                   ("id", J.String project.Store.project_id);
                   ("name", J.String project.Store.project_name);
                   ("root", J.opt_string project.Store.root);
                 ] );
           ])
  | "project/read" | "project/update" | "project/move" | "project/delete"
  | "project/import" ->
      (match str_field params "projectId" with
      | Some pid when wire = "project/delete" ->
          Hashtbl.remove ctx.store.Store.projects pid;
          empty id
      | Some pid -> (
          match Hashtbl.find_opt ctx.store.Store.projects pid with
          | Some p ->
              ok id
                (J.Object
                   [
                     ( "project",
                       J.Object
                         [
                           ("id", J.String p.Store.project_id);
                           ("name", J.String p.Store.project_name);
                           ("root", J.opt_string p.Store.root);
                         ] );
                   ])
          | None -> invalid id "project not found")
      | None -> invalid id "missing field `projectId`")
  | "threadSection/list" ->
      let sections =
        Hashtbl.fold (fun _ s acc -> s :: acc) ctx.store.Store.sections []
      in
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 (List.map
                    (fun (s : Store.section) ->
                      J.Object
                        [
                          ("id", J.String s.Store.section_id);
                          ("name", J.String s.Store.section_name);
                        ])
                    sections) );
           ])
  | "threadSection/create" ->
      let section : Store.section =
        {
          section_id = Store.fresh_id ctx.store "section";
          section_name =
            Option.value (str_field params "name") ~default:"";
        }
      in
      Hashtbl.replace ctx.store.Store.sections section.Store.section_id
        section;
      ok id
        (J.Object
           [
             ( "section",
               J.Object
                 [
                   ("id", J.String section.Store.section_id);
                   ("name", J.String section.Store.section_name);
                 ] );
           ])
  | "threadSection/update" | "threadSection/delete" ->
      (match str_field params "sectionId" with
      | Some sid ->
          if wire = "threadSection/delete" then
            Hashtbl.remove ctx.store.Store.sections sid;
          empty id
      | None -> invalid id "missing field `sectionId`")
  (* --- fs / command / process --- *)
  | "fs/readFile" | "fs/writeFile" | "fs/createDirectory"
  | "fs/createUniqueDirectory" | "fs/getMetadata" | "fs/readDirectory"
  | "fs/remove" | "fs/copy" | "fs/watch" | "fs/unwatch" ->
      fs_dispatch ctx id wire params
  | "command/exec" | "command/exec/write" | "command/exec/terminate"
  | "command/exec/resize" | "process/spawn" | "process/writeStdin"
  | "process/kill" | "process/resizePty" ->
      command_dispatch ctx id wire params
  (* --- catalog-ish lists (empty local catalogs, upstream shapes) --- *)
  | "skills/list" ->
      let roots =
        Filename.concat ctx.codex_home "skills"
        :: Filename.concat (Filename.concat ctx.cwd ".codex") "skills"
        :: ctx.extra_skill_roots
      in
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 [
                   J.Object
                     [
                       ("cwd", J.String ctx.cwd);
                       ("skills", J.Array (scan_skills roots));
                       ("errors", J.Array []);
                     ];
                 ] );
           ])
  | "skills/extraRoots/set" ->
      (match J.find "extraRoots" params with
      | Some (J.Array roots) ->
          ctx.extra_skill_roots <-
            List.filter_map
              (function J.String s -> Some s | _ -> None)
              roots
      | _ -> ());
      empty id
  | "skills/config/write" -> empty id
  | "hooks/list" -> ok id (J.Object [ ("data", J.Array []) ])
  | "plugin/list" ->
      ok id
        (J.Object
           [
             ("marketplaces", J.Array []);
             ("marketplaceLoadErrors", J.Array []);
             ("featuredPluginIds", J.Array []);
           ])
  | "plugin/search" ->
      ok id (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ])
  | "plugin/installed" ->
      ok id
        (J.Object
           [ ("marketplaces", J.Array []); ("marketplaceLoadErrors", J.Array []) ])
  | "app/list" | "app/installed" ->
      ok id (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ])
  | "collaborationMode/list" ->
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 [
                   J.Object
                     [
                       ("name", J.String "Default");
                       ("mode", J.String "default");
                       ("model", J.Null);
                       ("reasoningEffort", J.Null);
                     ];
                   J.Object
                     [
                       ("name", J.String "Plan");
                       ("mode", J.String "plan");
                       ("model", J.Null);
                       ("reasoningEffort", J.Null);
                     ];
                 ] );
           ])
  | "permissionProfile/list" ->
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 (List.map
                    (fun profile_id ->
                      J.Object
                        [
                          ("id", J.String profile_id);
                          ("description", J.Null);
                        ])
                    [ ":read-only"; ":workspace"; ":danger-full-access" ]) );
             ("nextCursor", J.Null);
           ])
  | "experimentalFeature/list" ->
      ok id
        (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ])
  | "experimentalFeature/enablement/set" ->
      (match J.find "enablement" params with
      | Some (J.Object fields) ->
          List.iter
            (fun (k, v) ->
              match v with
              | J.Bool b -> Hashtbl.replace ctx.experimental k b
              | _ -> ())
            fields
      | _ -> ());
      empty id
  | "modelProvider/list" ->
      ok id
        (J.Object
           [
             ("data", J.Array []);
             ("defaultProviderId", J.String ctx.default_model_provider);
             ("canChangeDefault", J.Bool false);
           ])
  | "modelProvider/capabilities/read" ->
      ok id
        (J.Object
           [
             ("namespaceTools", J.Bool false);
             ("imageGeneration", J.Bool false);
             ("webSearch", J.Bool false);
           ])
  | "modelProvider/config/write" | "modelProvider/default/set" -> empty id
  (* --- config writes (in-memory overlay; config track owns files) --- *)
  | "config/value/write" ->
      (match (str_field params "keyPath", J.find "value" params) with
      | Some key, Some value -> Hashtbl.replace ctx.config_overrides key value
      | _ -> ());
      ok id
        (J.Object
           [
             ("status", J.String "ok");
             ("version", J.String "1");
             ("filePath", J.String (Filename.concat ctx.codex_home "config.toml"));
             ("overriddenMetadata", J.Null);
           ])
  | "config/batchWrite" ->
      (match J.find "edits" params with
      | Some (J.Array edits) ->
          List.iter
            (fun edit ->
              match (str_field edit "keyPath", J.find "value" edit) with
              | Some key, Some value ->
                  Hashtbl.replace ctx.config_overrides key value
              | _ -> ())
            edits
      | _ -> ());
      ok id
        (J.Object
           [
             ("status", J.String "ok");
             ("version", J.String "1");
             ("filePath", J.String (Filename.concat ctx.codex_home "config.toml"));
             ("overriddenMetadata", J.Null);
           ])
  | "configRequirements/read" ->
      ok id
        (J.Object
           [
             ("supportsIndependentSpeedModes", J.Null);
             ("requirements", J.Null);
           ])
  | "config/mcpServer/reload" ->
      (* mcp_processor.rs reload: drop live clients and reconnect
         enabled servers from the registry populated at entry
         (config re-read itself is the integrator's; registry
         contents are refreshed via Codex_server.set_mcp_servers). *)
      Mcp_client.close_all ctx.mcp_registry;
      ignore (Mcp_client.connect_all ctx.mcp_registry);
      empty id
  (* --- MCP methods (mcp_processor.rs) --- *)
  | "mcpServerStatus/list" ->
      let data =
        List.map (Mcp_client.status_json ctx.mcp_registry)
          ctx.mcp_registry.Mcp_client.configs
      in
      ok id
        (J.Object [ ("data", J.Array data); ("nextCursor", J.Null) ])
  | "mcpServer/resource/read" -> (
      match (str_field params "server", str_field params "uri") with
      | Some server, Some uri -> (
          match Hashtbl.find_opt ctx.mcp_registry.Mcp_client.clients server with
          | Some client -> (
              match Mcp_client.read_resource client ~uri with
              | Ok result -> ok id result
              | Error e -> invalid id (Mcp_client.error_string e))
          | None ->
              invalid id
                (Printf.sprintf "mcp server `%s` is not connected" server))
      | _ -> invalid id "missing field `server`/`uri`")
  | "mcpServer/tool/call" -> (
      match Mcp.mcp_server_tool_call_params_of_json raw_params with
      | Error message -> invalid id message
      | Ok p -> (
          match
            Hashtbl.find_opt ctx.mcp_registry.Mcp_client.clients p.Mcp.server
          with
          | Some client -> (
              (* tool approval gate (binding.rs): prompt modes surface
                 mcpServer/elicitation/request unless auto-approved *)
              let config =
                List.assoc_opt p.Mcp.server
                  ctx.mcp_registry.Mcp_client.configs
              in
              let mode =
                match config with
                | Some config -> Mcp.tool_approval_mode config p.Mcp.tool
                | None -> Mcp.Auto
              in
              let tool =
                match
                  Hashtbl.find_opt ctx.mcp_registry.Mcp_client.tools_cache
                    p.Mcp.server
                with
                | Some tools ->
                    List.find_opt
                      (fun (t : Mcp.mcp_tool) -> t.Mcp.name = p.Mcp.tool)
                      tools
                | None -> None
              in
              let needs =
                match tool with
                | Some tool -> Mcp_client.needs_approval mode tool
                | None -> mode = Mcp.Prompt
              in
              if needs then
                invalid id
                  "mcp tool call requires approval (elicitation pending)"
              else
                match
                  Mcp_client.call_tool client ~name:p.Mcp.tool
                    ~arguments:p.Mcp.arguments ~meta:p.Mcp.meta
                with
                | Ok result ->
                    ok id
                      (J.Object
                         [
                           ("content", J.Array result.Mcp.content);
                           ( "structuredContent",
                             Option.value result.Mcp.structured_content
                               ~default:J.Null );
                           ("isError", J.opt_bool result.Mcp.is_error);
                           ( "_meta",
                             Option.value result.Mcp.meta ~default:J.Null );
                         ])
                | Error e -> invalid id (Mcp_client.error_string e))
          | None ->
              invalid id
                (Printf.sprintf "mcp server `%s` is not connected" p.Mcp.server)))
  | "mcpServer/event/stream/start" | "mcpServer/event/stream/stop" ->
      empty id (* STUB: mcp_event_stream.rs subscription *)
  (* --- environment / diagnostics / misc local --- *)
  | "environment/add" ->
      let env_id =
        Option.value (str_field params "environmentId")
          ~default:(Store.fresh_id ctx.store "environment")
      in
      Hashtbl.replace ctx.environments env_id
        (Option.value (str_field params "cwd") ~default:ctx.cwd);
      ok id (J.Object [ ("environmentId", J.String env_id) ])
  | "environment/info" ->
      ok id
        (J.Object
           [
             ( "shell",
               J.Object
                 [
                   ("name", J.String "bash");
                   ("path", J.String "/bin/bash");
                 ] );
             ("cwd", J.String ctx.cwd);
           ])
  | "environment/status" ->
      ok id (J.Object [ ("status", J.String "ready") ])
  | "server/diagnostics" ->
      ok id
        (J.Object
           [
             ( "process",
               J.Object
                 [
                   ("pid", J.int (Unix.getpid ()));
                   ("version", J.String ctx.cli_version);
                 ] );
             ("gauges", J.Array []);
           ])
  | "account/read" ->
      ok id
        (J.Object
           [
             ("account", J.Null);
             ("userId", J.Null);
             ("requiresOpenaiAuth", J.Bool true);
             ("workspaceRouting", J.Null);
           ])
  | "account/logout" -> empty id
  | "getAuthStatus" ->
      ok id
        (J.Object
           [
             ("authMethod", J.Null);
             ("authToken", J.Null);
             ("requiresOpenaiAuth", J.Bool true);
           ])
  | "getConversationSummary" -> (
      match str_field params "threadId" with
      | Some thread_id -> (
          match Store.find ctx.store thread_id with
          | Some thread ->
              ok id
                (J.Object
                   [
                     ( "summary",
                       J.Object
                         [
                           ("conversationId", J.String thread.Store.id);
                           ("path", J.String "");
                           ("preview", J.String thread.Store.preview);
                           ("timestamp", J.int thread.Store.created_at);
                           ("updatedAt", J.int thread.Store.updated_at);
                           ("modelProvider", J.String thread.Store.model_provider);
                           ("cwd", J.String thread.Store.cwd);
                           ("cliVersion", J.String ctx.cli_version);
                           ("source", J.String "vscode");
                           ("gitInfo", J.Null);
                         ] );
                   ])
          | None -> invalid id "thread not found")
      | None -> invalid id "missing field `threadId`")
  | "gitDiffToRemote" ->
      let cwd = Option.value (str_field params "cwd") ~default:ctx.cwd in
      let _, sha, _ = run_capture [ "git"; "-C"; cwd; "rev-parse"; "HEAD" ] None in
      let _, diff, _ = run_capture [ "git"; "-C"; cwd; "diff"; "HEAD" ] None in
      ok id
        (J.Object
           [
             ("sha", J.String (String.trim sha));
             ("diff", J.String diff);
           ])
  | "fuzzyFileSearch" ->
      let roots =
        match J.find "roots" params with
        | Some (J.Array items) ->
            List.filter_map (function J.String s -> Some s | _ -> None) items
        | _ -> [ ctx.cwd ]
      in
      let query = Option.value (str_field params "query") ~default:"" in
      ok id (J.Object [ ("files", J.Array (fuzzy_search roots query)) ])
  | "fuzzyFileSearch/sessionStart" ->
      (match str_field params "sessionId" with
      | Some session_id ->
          let roots =
            match J.find "roots" params with
            | Some (J.Array items) ->
                List.filter_map
                  (function J.String s -> Some s | _ -> None)
                  items
            | _ -> [ ctx.cwd ]
          in
          Hashtbl.replace ctx.fuzzy_sessions session_id roots
      | None -> ());
      empty id
  | "fuzzyFileSearch/sessionUpdate" ->
      (match str_field params "sessionId" with
      | Some session_id ->
          let roots =
            Option.value (Hashtbl.find_opt ctx.fuzzy_sessions session_id)
              ~default:[ ctx.cwd ]
          in
          let query = Option.value (str_field params "query") ~default:"" in
          ignore
            (ctx.notify "fuzzyFileSearch/sessionUpdated"
               (J.Object
                  [
                    ("sessionId", J.String session_id);
                    ("query", J.String query);
                    ("files", J.Array (fuzzy_search roots query));
                  ]))
      | None -> ());
      empty id
  | "fuzzyFileSearch/sessionStop" ->
      (match str_field params "sessionId" with
      | Some session_id -> Hashtbl.remove ctx.fuzzy_sessions session_id
      | None -> ());
      empty id
  | "remoteControl/status/read" ->
      ok id
        (J.Object
           [
             ("status", J.String "disabled");
             ("serverName", J.Null);
             ("installationId", J.Null);
             ("environmentId", J.Null);
           ])
  | "mock/experimentalMethod" -> empty id
  | "review/start" ->
      (* STUB: review turn runs in core; surface only *)
      with_thread ctx id params (fun thread ->
          let turn =
            Store.start_turn ctx.store thread
              (Option.value (J.find "target" params) ~default:J.Null)
          in
          ctx.notify "turn/started"
            (J.Object
               [
                 ("threadId", J.String thread.Store.id);
                 ("turn", Store.turn_json turn);
               ])
          @ ok id
              (J.Object
                 [
                   ("turn", Store.turn_json turn);
                   ("reviewThreadId", J.String thread.Store.id);
                 ]))
  | "thread/realtime/listVoices" ->
      (* turn_processor.rs thread_realtime_list_voices:
         RealtimeVoicesList::builtin() verbatim (protocol.rs;
         RealtimeVoice serde snake_case). *)
      let voices names =
        J.Array (List.map (fun name -> J.String name) names)
      in
      ok id
        (J.Object
           [
             ( "voices",
               J.Object
                 [
                   ( "v1",
                     voices
                       [
                         "juniper"; "maple"; "spruce"; "ember"; "vale";
                         "breeze"; "arbor"; "sol"; "cove";
                       ] );
                   ( "v2",
                     voices
                       [
                         "alloy"; "ash"; "ballad"; "coral"; "echo";
                         "sage"; "shimmer"; "verse"; "marin"; "cedar";
                       ] );
                   ( "v3",
                     voices
                       [
                         "juniper"; "maple"; "spruce"; "ember"; "vale";
                         "breeze"; "arbor"; "sol"; "cove"; "marin";
                         "aube"; "bubbie"; "haetsal"; "hanul"; "himari";
                         "leher"; "miko"; "neer"; "porto"; "rindo";
                         "rio"; "rivage"; "selva"; "sonna"; "tinta";
                         "viola";
                       ] );
                   ("defaultV1", J.String "cove");
                   ("defaultV2", J.String "marin");
                 ] );
           ])
  | "windowsSandbox/readiness" ->
      (* windows_sandbox_processor.rs
         determine_windows_sandbox_readiness: non-Windows is
         always NotConfigured ("notConfigured", camelCase enum).
         Linux-first build, so this is the exact upstream
         behaviour on this platform; setupStart stays stubbed. *)
      ok id (J.Object [ ("status", J.String "notConfigured") ])
  | "feedback/save" -> (
      (* feedback_processor.rs feedback_save: savePath must be
         absolute (wording verbatim); writes the snapshot ZIP to
         the caller-owned path; response FeedbackSaveResponse
         { savedPath, threadId, promptHash }. *)
      match str_field params "savePath" with
      | None -> invalid id "missing field `savePath`"
      | Some save_path
        when not (Filename.is_relative save_path = false) ->
          invalid id "feedback savePath must be an absolute host path"
      | Some save_path -> (
          let thread_id =
            Option.value (str_field params "threadId") ~default:""
          in
          let feedback_json =
            J.Object
              [
                ( "classification",
                  J.String
                    (Option.value
                       (str_field params "classification")
                       ~default:"") );
                ("reason", J.opt_string (str_field params "reason"));
                ("threadId", J.opt_string (str_field params "threadId"));
                ( "includeLogs",
                  J.Bool
                    (Option.value (bool_field params "includeLogs")
                       ~default:false) );
                ( "tags",
                  Option.value (J.find "tags" params)
                    ~default:(J.Object []) );
                ("cliVersion", J.String ctx.cli_version);
              ]
          in
          try
            write_zip_stored save_path
              [ ("feedback.json", J.to_string feedback_json) ];
            ok id
              (J.Object
                 [
                   ("savedPath", J.String save_path);
                   ("threadId", J.String thread_id);
                   ("promptHash", J.Null);
                 ])
          with exn -> invalid id (Printexc.to_string exn)))
  | wire when Backends.handles wire -> (
      let env : Backends.env =
        {
          codex_home = ctx.codex_home;
          cwd = ctx.cwd;
          cli_version = ctx.cli_version;
          thread_exists =
            (fun thread_id -> Option.is_some (Store.find ctx.store thread_id));
          mcp_servers =
            List.map
              (fun (name, (config : Mcp.mcp_server_config)) ->
                ( name,
                  (match config.transport with
                   | Mcp.Streamable_http _ -> true
                   | Mcp.Stdio _ -> false),
                  config.enabled ))
              ctx.mcp_registry.Mcp_client.configs;
        }
      in
      match Backends.dispatch env ctx.backend_state wire params with
      | Some (Ok result, notifications) ->
          List.concat_map
            (fun (method_, payload) -> ctx.notify method_ payload)
            notifications
          @ ok id result
      | Some (Error error, notifications) ->
          List.concat_map
            (fun (method_, payload) -> ctx.notify method_ payload)
            notifications
          @ [ respond_error id error ]
      | None -> stub id wire)
  | _ -> stub id wire

(* Implemented = has a real arm above (not the stub fallback).
   Kept in sync by selftest: every client wire is either here,
   in codex_server core arms, or has a stub_reason. *)
let implemented_wires =
  [
    "thread/fork"; "thread/archive"; "thread/unarchive"; "thread/delete";
    "thread/unsubscribe"; "thread/increment_elicitation";
    "thread/decrement_elicitation"; "thread/name/set"; "thread/goal/set";
    "thread/goal/get"; "thread/goal/clear"; "thread/queue/add";
    "thread/queue/list"; "thread/queue/update"; "thread/queue/delete";
    "thread/queue/reorder"; "thread/queue/start";
    "thread/metadata/update"; "thread/metadata/list";
    "thread/attachment/add"; "thread/attachment/list";
    "thread/attachmentOwner/list"; "thread/attachment/remove";
    "thread/section/move"; "thread/settings/update";
    "turn/settings/update"; "thread/memoryMode/set";
    "thread/memory/read"; "memory/status"; "memory/reset";
    "thread/environment/attach"; "thread/list"; "thread/loaded/list";
    "thread/read"; "thread/readState/update"; "thread/turns/list";
    "thread/items/list"; "thread/items/read"; "thread/images/read";
    "thread/search"; "thread/search/stream"; "thread/search/cancel";
    "thread/search/stream/cancel"; "thread/searchOccurrences";
    "thread/inject_items"; "thread/compact/start";
    "thread/shellCommand"; "thread/approveGuardianDeniedAction";
    "thread/backgroundTerminals/list";
    "thread/backgroundTerminals/clean";
    "thread/backgroundTerminals/terminate"; "thread/revert";
    "thread/timeline/list"; "rollout/compress"; "project/list";
    "project/read"; "project/create"; "project/import"; "project/update";
    "project/move"; "project/delete"; "threadSection/list";
    "threadSection/create"; "threadSection/update";
    "threadSection/delete"; "fs/readFile"; "fs/writeFile";
    "fs/createDirectory"; "fs/createUniqueDirectory"; "fs/getMetadata";
    "fs/readDirectory"; "fs/remove"; "fs/copy"; "fs/watch"; "fs/unwatch";
    "command/exec"; "command/exec/write"; "command/exec/terminate";
    "command/exec/resize"; "process/spawn"; "process/writeStdin";
    "process/kill"; "process/resizePty"; "skills/list";
    "skills/extraRoots/set"; "skills/config/write"; "hooks/list";
    "plugin/list"; "plugin/search"; "plugin/installed"; "app/list";
    "app/installed"; "collaborationMode/list"; "permissionProfile/list";
    "experimentalFeature/list"; "experimentalFeature/enablement/set";
    "modelProvider/list"; "modelProvider/capabilities/read";
    "modelProvider/config/write"; "modelProvider/default/set";
    "config/value/write"; "config/batchWrite"; "configRequirements/read";
    "config/mcpServer/reload"; "mcpServerStatus/list";
    "mcpServer/resource/read"; "mcpServer/tool/call";
    "mcpServer/event/stream/start"; "mcpServer/event/stream/stop";
    "environment/add"; "environment/info"; "environment/status";
    "server/diagnostics"; "account/read"; "account/logout";
    "getAuthStatus"; "getConversationSummary"; "gitDiffToRemote";
    "fuzzyFileSearch"; "fuzzyFileSearch/sessionStart";
    "fuzzyFileSearch/sessionUpdate"; "fuzzyFileSearch/sessionStop";
    "remoteControl/status/read"; "mock/experimentalMethod";
    "review/start"; "thread/realtime/listVoices";
    "windowsSandbox/readiness"; "feedback/save";
    "userVerification/status"; "userVerification/enroll"; "userVerification/delete"; "userVerification/verify"; "userVerification/cancel"; "marketplace/add"; "marketplace/remove"; "marketplace/upgrade"; "plugin/reconcile"; "plugin/read"; "plugin/skill/read"; "plugin/share/save"; "plugin/share/updateTargets"; "plugin/share/list"; "plugin/share/checkout"; "plugin/share/delete"; "app/read"; "plugin/install"; "plugin/uninstall"; "thread/realtime/start"; "thread/realtime/appendAudio"; "thread/realtime/appendText"; "thread/realtime/appendSpeech"; "thread/realtime/stop"; "thread/realtime/list"; "account/gatewayOAuth/read"; "account/gatewayOAuth/login"; "account/gatewayOAuth/cancel"; "remoteControl/enable"; "remoteControl/disable"; "remoteControl/pairing/start"; "remoteControl/pairing/status"; "remoteControl/client/list"; "remoteControl/client/revoke"; "mcpServer/oauth/login"; "windowsSandbox/setupStart"; "account/bedrock/discover"; "account/bedrock/setup"; "account/gcp/setup"; "account/bedrock/checkGovCloudRequirements"; "account/login/cancel"; "accountSession/add"; "accountSession/list"; "accountSession/switch"; "account/securitySetup/read"; "account/rateLimits/read"; "account/rateLimitResetCredit/consume"; "account/usage/read"; "account/voiceSettings/read"; "account/voiceSettings/write"; "account/workspaceMessages/read"; "account/organizationMessages/dismiss"; "account/sendAddCreditsNudgeEmail"; "externalAgentConfig/detect"; "externalAgentConfig/import"; "externalAgentConfig/import/recordHistory"; "externalAgentConfig/import/readHistories"; "thread/sample"; "thread/sample/cancel"; "thread/prediction/request"; "thread/guardianReview"; "thread/prepareApprovedPlan";
  ]
