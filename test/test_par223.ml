open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if
      text.[!i] = '\027' && !i + 1 < String.length text
      && text.[!i + 1] = '['
    then begin
      i := !i + 2;
      while
        !i < String.length text
        && not (text.[!i] >= '@' && text.[!i] <= '~')
      do
        incr i
      done;
      if !i < String.length text then incr i
    end
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let decision id action resources decision actor =
  Json.Object
    [
      ("id", Json.String id);
      ("action", Json.String action);
      ( "resources",
        Json.Array (List.map (fun r -> Json.String r) resources) );
      ("decision", Json.String decision);
      ("actor", Json.String actor);
      ("message", Json.String "");
    ]

let () =
  Unix.putenv "COLORTERM" "truecolor";
  let root = Filename.temp_file "par223" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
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
  let shared =
    [
      "ocmini_cmd.ml";
      "ocmini_tools.ml";
      "ocmini_error.ml";
      "muse_common.ml";
      "waterfall_actions.ml";
    ]
  in
  let shared_path file =
    let ocmini = Filename.concat repo ("plugins/ocmini/" ^ file) in
    if Sys.file_exists ocmini then ocmini
    else Filename.concat repo ("plugins/muse-mode/" ^ file)
  in
  let plugin_dir = Filename.concat root "codex-skin" in
  Unix.mkdir plugin_dir 0o755;
  let command =
    Printf.sprintf
      "cp %s %s %s %s %s %s && cd %s && ocamlopt -thread -o %s \
       unix.cmxa threads.cmxa json.ml plugin_sdk.ml \
       codex_skin_common.ml %s frontend.ml"
      (Filename.quote (Filename.concat repo "lib/json.ml"))
      (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
      (String.concat " "
         (List.map
            (fun file -> Filename.quote (shared_path file))
            shared))
      (Filename.quote
         (Filename.concat repo "plugins/codex-skin/codex_skin_common.ml"))
      (Filename.quote
         (Filename.concat repo "plugins/codex-skin/frontend.ml"))
      (Filename.quote plugin_dir)
      (Filename.quote plugin_dir)
      (Filename.quote (Filename.concat plugin_dir "frontend"))
      (String.concat " " shared)
  in
  check "compile frontend" (Sys.command command = 0);
  match Frontend_plugin.spawn (Filename.concat plugin_dir "frontend") with
  | None -> failwith "frontend spawn"
  | Some renderer ->
      let state_fields decisions =
        [
          ("input", Json.String "");
          ("cursor", Json.Number "0");
          ("model", Json.String "iceman-free");
          ("provider", Json.String "opencode");
          ("agent", Json.String "build");
          ("directory", Json.String "/tmp/proj");
          ("version", Json.String "2.6.6");
          ("tokens", Json.String "");
          ("running", Json.Bool false);
          ("notice", Json.String "");
          ("pending", Json.Number "0");
          ("approvalDecisions", Json.Array decisions);
          ("shell", Json.Bool false);
          ("exitArmed", Json.Bool false);
          ("now", Json.Number "1000.0");
        ]
      in
      (* guardian / network / patch / cancel / timeout wording *)
      let decisions =
        [
          decision "p1" "webfetch"
            [ "https://example.com:8443/path?q=1" ] "once" "user";
          decision "p2" "websearch" [ "http://example.com/x" ]
            "always" "user";
          decision "p3" "webfetch" [ "https://example.com/a" ]
            "reject" "user";
          decision "p4" "webfetch" [ "https://example.com/a" ]
            "persist-allow" "user";
          decision "p5" "webfetch" [ "https://example.com/a" ]
            "persist-deny" "user";
          decision "p6" "webfetch" [ "https://example.com/a" ]
            "cancel" "user";
          decision "p7" "shell" [ "curl -sS example.com" ] "reject"
            "guardian";
          decision "p8" "shell" [ "curl -sS example.com" ] "timeout"
            "guardian";
          decision "p9" "edit" [ "src/main.ml" ] "reject" "guardian";
          decision "p10" "edit" [ "a.ml"; "b.ml"; "c.ml" ] "timeout"
            "guardian";
          decision "p11" "webfetch" [ "https://example.com/a" ]
            "reject" "guardian";
          decision "p12" "webfetch" [ "https://example.com/a" ]
            "timeout" "guardian";
          decision "p13" "shell" [ "make test" ] "cancel" "user";
          decision "p14" "shell" [] "once" "user";
          decision "p15" "shell" [] "reject" "guardian";
          decision "p16" "shell" [] "timeout" "guardian";
          decision "p17" "shell" [ "git status" ] "always-prefix"
            "user";
          decision "p18" "shell" [ "make test" ] "once" "guardian";
        ]
      in
      let frame =
        Frontend_plugin.frame renderer ~width:140 ~height:24
          ~settled:[ ("user", "hi", "") ] ~live:[]
          ~state_fields:(state_fields decisions)
      in
      (match frame with
       | None -> failwith "approval frame"
       | Some frame ->
           let settled =
             strip_ansi (String.concat "\n" frame.Frontend_plugin.settled)
           in
           let expect name phrase =
             check name (contains settled phrase)
           in
           expect "network once"
             "You approved codex network access to \
              https://example.com:8443 this time";
           expect "network always"
             "You approved codex network access to http://example.com \
              every time this session";
           expect "network reject"
             "You did not approve codex network access to \
              https://example.com";
           expect "network persist allow"
             "You persisted Codex network access to https://example.com";
           expect "network persist deny"
             "You denied codex network access to https://example.com \
              and saved that rule";
           expect "network cancel"
             "You canceled the request for codex network access to \
              https://example.com";
           expect "guardian denied command"
             "Request denied for codex to run curl -sS example.com";
           expect "guardian timeout command"
             "Review timed out before codex could run curl -sS \
              example.com";
           expect "guardian denied patch"
             "Request denied for codex to apply a patch touching \
              src/main.ml";
           expect "guardian timeout patch"
             "Review timed out before codex could apply a patch \
              touching 3 files";
           expect "guardian denied network"
             "Request denied for codex network access to \
              https://example.com";
           expect "guardian timeout network"
             "Review timed out before codex could access \
              https://example.com";
           expect "command cancel"
             "You canceled the request to run make test";
           expect "empty once"
             "You approved this request this time";
           expect "empty guardian denied" "Request denied";
           expect "empty timeout"
             "Review timed out before this request could be approved";
           expect "always prefix"
             "You approved codex to always run commands that start \
              with git status";
           expect "guardian approved"
             "Auto-reviewer approved codex to run make test this time");
      (* multi-line string highlight state across logical lines
         and wrapped continuation rows *)
      let string_color = "38;2;152;195;121" in
      let keyword_color = "38;2;198;120;221" in
      let exec_frame ~width command_json =
        Frontend_plugin.frame renderer ~width ~height:24
          ~settled:
            [
              ( "tool",
                "shell\nout",
                "{\"command\":" ^ command_json
                ^ ",\"_status\":\"completed\",\"_metadata\":{\"exit\":0}}"
              );
            ]
          ~live:[] ~state_fields:(state_fields [])
      in
      (match
         exec_frame ~width:80
           "\"echo \\\"start\\nif then fi\\nend\\\" && echo done\""
       with
       | None -> failwith "exec frame"
       | Some frame ->
           let rows = frame.Frontend_plugin.settled in
           let row_with needle =
             List.find_opt
               (fun row -> contains (strip_ansi row) needle)
               rows
           in
           (match row_with "if then fi" with
            | None -> failwith "string continuation row missing"
            | Some row ->
                check "continuation row string color"
                  (contains row string_color);
                check "continuation row not keyword color"
                  (not (contains row keyword_color)));
           (match row_with "end" with
            | None -> failwith "string close row missing"
            | Some row ->
                check "close row string color"
                  (contains row string_color)));
      (match
         exec_frame ~width:40
           "\"echo 'aaaaaaaaaaaaaaaaaaaaaaaa if then bbbbbbbbbbbbbbbbbbbb'\""
       with
       | None -> failwith "wrap frame"
       | Some frame ->
           let rows = frame.Frontend_plugin.settled in
           let wrapped =
             List.filter
               (fun row -> contains (strip_ansi row) "then bbbb")
               rows
           in
           check "wrapped string row exists" (wrapped <> []);
           List.iter
             (fun row ->
               check "wrapped row string color"
                 (contains row string_color);
               check "wrapped row not keyword color"
                 (not (contains row keyword_color)))
             wrapped);
      print_endline "par223 ok"
