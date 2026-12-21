(* axonhub plugin: independent package compiles, registers
   /axonhub-* slash commands, and answers statistics/detail
   from a fixture session store (read-only sqlite). *)

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let run_capture command =
  let channel = Unix.open_process_in command in
  let buffer = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  ignore (Unix.close_process_in channel);
  Buffer.contents buffer

let () =
  let repo =
    let rec go dir depth =
      if
        Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
        && Sys.file_exists (Filename.concat dir "dune-project")
      then dir
      else if depth = 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 8
  in
  let root = Filename.temp_file "axonhubplugin" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let home = Filename.concat root "home" in
  let data =
    Filename.concat
      (Filename.concat (Filename.concat home ".local") "share")
      "opencode"
  in
  ignore
    (Sys.command
       (Printf.sprintf "mkdir -p %s %s" (Filename.quote data)
          (Filename.quote
             (Filename.concat
                (Filename.concat home ".config")
                "opencode"))));
  let now = int_of_float (Unix.gettimeofday () *. 1000.) in
  let fixture =
    Printf.sprintf
      "CREATE TABLE session_v2 (id text PRIMARY KEY, title text, directory \
       text, project_id text, parent_id text); CREATE TABLE \
       session_message (id text PRIMARY KEY, session_id text, type text, \
       seq integer, time_created integer, time_updated integer, data \
       text); INSERT INTO session_v2 VALUES \
       ('ses_1','demo','/tmp/proj','prj_1',NULL); INSERT INTO \
       session_message VALUES ('msg_1','ses_1','assistant',1,%d,%d,'{\"type\":\"assistant\",\"agent\":\"build\",\"model\":{\"id\":\"iceman-free\",\"providerID\":\"opencode\"},\"credentialID\":\"cred_1234567890abcd\",\"content\":[{\"type\":\"text\",\"text\":\"hi\"}],\"finish\":\"stop\",\"cost\":0,\"tokens\":{\"input\":1000,\"output\":400,\"reasoning\":10,\"cache\":{\"read\":500,\"write\":50}},\"time\":{\"created\":%d,\"firstToken\":%d,\"completed\":%d}}');"
      now now now (now + 800) (now + 4000)
  in
  let db = Filename.concat data "opencode.db" in
  ignore
    (Sys.command
       (Printf.sprintf "sqlite3 %s %s" (Filename.quote db)
          (Filename.quote fixture)));
  (* extra rows: 3-day-old completed (inside 7d), one failed,
     one canceled (abort) — success rate must exclude canceled *)
  let extra =
    Printf.sprintf
      "INSERT INTO session_message VALUES        ('msg_old','ses_1','assistant',2,%d,%d,'{\"type\":\"assistant\",\"agent\":\"build\",\"model\":{\"id\":\"old-model\",\"providerID\":\"opencode\"},\"content\":[],\"finish\":\"stop\",\"cost\":0,\"tokens\":{\"input\":10,\"output\":100,\"reasoning\":0,\"cache\":{\"read\":0,\"write\":0}},\"time\":{\"created\":%d,\"firstToken\":%d,\"completed\":%d}}');        INSERT INTO session_message VALUES        ('msg_fail','ses_1','assistant',3,%d,%d,'{\"type\":\"assistant\",\"agent\":\"build\",\"model\":{\"id\":\"iceman-free\",\"providerID\":\"opencode\"},\"content\":[],\"error\":{\"type\":\"api\",\"message\":\"boom\",\"status\":500},\"cost\":0,\"tokens\":{\"input\":0,\"output\":0,\"reasoning\":0,\"cache\":{\"read\":0,\"write\":0}},\"time\":{\"created\":%d,\"completed\":%d}}');        INSERT INTO session_message VALUES        ('msg_cancel','ses_1','assistant',4,%d,%d,'{\"type\":\"assistant\",\"agent\":\"build\",\"model\":{\"id\":\"iceman-free\",\"providerID\":\"opencode\"},\"content\":[],\"error\":{\"type\":\"abort\",\"message\":\"user abort\"},\"cost\":0,\"tokens\":{\"input\":0,\"output\":0,\"reasoning\":0,\"cache\":{\"read\":0,\"write\":0}},\"time\":{\"created\":%d,\"completed\":%d}}');"
      (now - 259200000) (now - 259200000) (now - 259200000)
      (now - 259200000 + 100) (now - 259200000 + 1100) now now now
      (now + 1000) now now now (now + 500)
  in
  ignore
    (Sys.command
       (Printf.sprintf "sqlite3 %s %s" (Filename.quote db)
          (Filename.quote extra)));
  let plugin = Filename.concat repo "plugins/axonhub" in
  ignore
    (Sys.command
       (Printf.sprintf "cd %s && ./build.sh >/dev/null" (Filename.quote plugin)));
  let dispatch id input =
    run_capture
      (Printf.sprintf
         "printf '%%s\\n' %s | HOME=%s %s"
         (Filename.quote
            (Printf.sprintf "{\"type\":\"dispatch\",\"id\":\"%s\",\"input\":\"%s\"}"
               id input))
         (Filename.quote home)
         (Filename.quote (Filename.concat plugin "tui")))
  in
  let ready = dispatch "axonhub.stats" "all" in
  check "slash registered" (contains ready "axonhub-stats");
  check "overview counts" (contains ready "4 requests");
  check "today vs 7d windows" (contains ready "today 3 req"
                                 && contains ready "7d 4 req");
  let success = dispatch "axonhub.success" "all" in
  check "success excludes canceled"
    (contains success "success 66.7%" && contains success "1 canceled");
  check "calendar" (contains ready "this week");
  let detail = dispatch "axonhub.detail" "#0" in
  check "detail model" (contains detail "iceman-free");
  check "credential masked" (contains detail "cred");
  check "credential not raw" (not (contains detail "1234567890"));
  let fastest = dispatch "axonhub.fastest" "" in
  check "fastest confidence" (contains fastest "confidence low");
  let canceled = dispatch "axonhub.detail" "msg_cancel" in
  check "detail canceled status" (contains canceled "status canceled");
  let analytics = dispatch "axonhub.analytics" "model" in
  check "analytics share" (contains analytics "old-model" && contains analytics "%");
  print_endline "test_axonhubplugin ok"
