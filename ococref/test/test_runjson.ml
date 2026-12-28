open Ocaml_opencode_lib

let contains needle haystack =
  let n = String.length needle and len = String.length haystack in
  let rec go i =
    i + n <= len && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let check name condition =
  if not condition then failwith ("FAIL " ^ name)

let parse_ok args =
  match Run_cmd.parse args with
  | Ok options -> options
  | Error message -> failwith ("parse failed: " ^ message)

let temp_dir () =
  let dir = Filename.temp_file "opencode-runjson-test-" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o777;
  dir

let paths_in root =
  {
    Platform.Paths.home = root;
    data = root ^ "/data";
    cache = root ^ "/cache";
    config = root ^ "/config";
    state = root ^ "/state";
    tmp = root ^ "/tmp";
    bin = root ^ "/cache/bin";
    log = root ^ "/data/log";
    repos = root ^ "/data/repos";
    db = root ^ "/data/opencode.db";
  }

let () =
  (* The exact scripted shape: run -m provider/model
     --format json --title T --auto 'message'. *)
  let options =
    parse_ok
      [
        "-m";
        "opencode/iceman-free";
        "--format";
        "json";
        "--title";
        "sqtest";
        "--auto";
        "Reply with exactly: ICEMAN_OK";
      ]
  in
  check "model" (options.model = Some "opencode/iceman-free");
  check "format json" (options.format = Run_cmd.Json);
  check "title" (options.title = Some "sqtest");
  check "auto" options.auto;
  check "message" (options.message = [ "Reply with exactly: ICEMAN_OK" ]);
  check "not standalone by default" (not options.standalone);
  check "no explicit server" (options.server = None);
  (* Title applies to a fresh session only; archived to fresh
     or fork (run.ts). *)
  check "title fresh"
    (Run_cmd.title_update options ~resume:false ~message:"hi"
     = Some "sqtest");
  check "title resume dropped"
    (Run_cmd.title_update options ~resume:true ~message:"hi" = None);
  let archived = parse_ok [ "--archived"; "hi" ] in
  check "archived fresh" (Run_cmd.archived_update archived ~resume:false);
  check "archived resume dropped"
    (not (Run_cmd.archived_update archived ~resume:true));
  let archived_fork = parse_ok [ "--archived"; "--fork"; "-c"; "hi" ] in
  check "archived fork" (Run_cmd.archived_update archived_fork ~resume:true);
  (* Structured json error line keeps type/status/retryAfterMs
     (noninteractive.ts renderer.error), e.g. the free-limit
     429 a scripted run must surface machine-readably. *)
  let out = Buffer.create 256 in
  let sink =
    {
      Run_cmd.stdout = Buffer.add_string out;
      stderr = (fun _ -> ());
      is_tty = false;
    }
  in
  Run_cmd.report_error ~sink ~format:Run_cmd.Json
    ~session_id:"ses_test"
    ~error:
      {
        Message.type_ = "provider.free-limit";
        message = "Free usage limit reached.";
        status = Some 429;
        retryAfterMs = Some 4490000;
        response_body = None;
      }
    "Free usage limit reached.";
  let line = Buffer.contents out in
  check "error type" (contains "\"type\":\"error\"" line);
  check "error session" (contains "\"sessionID\":\"ses_test\"" line);
  check "error free-limit"
    (contains "\"type\":\"provider.free-limit\"" line);
  check "error status" (contains "\"status\":429" line);
  check "error retryAfterMs" (contains "\"retryAfterMs\":4490000" line);
  (* Json rendering core: step_start / text / step_finish lines,
     reasoning only under --thinking. *)
  let events =
    [
      Turn.Step_start { index = 0 };
      Turn.Reasoning_start { id = "r1"; native = None };
      Turn.Reasoning_delta { id = "r1"; text = "think"; native = None };
      Turn.Reasoning_end { id = "r1"; text = None; native = None };
      Turn.Text_start { id = "t1"; native = None };
      Turn.Text_delta { id = "t1"; text = "ICEMAN_OK"; native = None };
      Turn.Text_end { id = "t1"; text = None; native = None };
      Turn.Step_finish
        {
          index = 0;
          finish =
            { Turn.reason = Turn.Stop; detail = None; raw = None };
          usage =
            Some
              {
                Turn.empty_usage with
                nonCachedInputTokens = Some 1.;
                outputTokens = Some 1.;
              };
          native = None;
        };
      Turn.Finish
        {
          finish =
            { Turn.reason = Turn.Stop; detail = None; raw = None };
          usage = None;
          native = None;
        };
    ]
  in
  let run_json thinking =
    let out = Buffer.create 1024 in
    let sink =
      {
        Run_cmd.stdout = Buffer.add_string out;
        stderr = (fun _ -> ());
        is_tty = false;
      }
    in
    let store = Session_store.create_store () in
    let outcome =
      Run_cmd.execute ~store
        ~transport:(fun _request emit ->
          List.iter emit events;
          Ok ())
        ~sink ~directory:(Sys.getcwd ()) ~now:(fun () -> 1700000000000L)
        (parse_ok
           ([
              "-m";
              "opencode/iceman-free";
              "--format";
              "json";
              "--title";
              "sqtest";
              "--auto";
            ]
           @ (if thinking then [ "--thinking" ] else [])
           @ [ "Reply with exactly: ICEMAN_OK" ]))
    in
    check "execute exit" (outcome.exit_code = 0);
    check "execute title" (outcome.title = Some "sqtest");
    Buffer.contents out
  in
  let json = run_json false in
  check "step_start line" (contains "\"type\":\"step_start\"" json);
  check "text line" (contains "\"type\":\"text\"" json);
  check "text body" (contains "ICEMAN_OK" json);
  check "step_finish line" (contains "\"type\":\"step_finish\"" json);
  check "reasoning hidden" (not (contains "\"type\":\"reasoning\"" json));
  let json = run_json true in
  check "reasoning shown" (contains "\"type\":\"reasoning\"" json);
  (* Server resolution (handlers/run.ts): autostart:false uses
     the managed service when up, otherwise a private
     standalone server -- never in-process execution, and
     never leaves a new background service running. With no
     managed service registered, resolution must land on the
     standalone child. *)
  let root = temp_dir () in
  let paths = paths_in root in
  let script = root ^ "/fake-serve.sh" in
  let oc = open_out script in
  output_string oc
    "#!/bin/sh\necho '{\"url\":\"http://127.0.0.1:49998\"}'\nsleep 30\n";
  close_out oc;
  Unix.chmod script 0o755;
  (match
     Service.resolve_connection ~standalone:false ~autostart:false
       ~standalone_command:[ script ] paths ()
   with
   | Ok (Service.Standalone_conn standalone) ->
       check "standalone endpoint"
         (standalone.Service.endpoint.Service.url
          = "http://127.0.0.1:49998");
       Service.stop_standalone standalone;
       check "standalone stopped"
         (not (Service.process_running standalone.Service.pid))
   | Ok _ -> failwith "expected standalone connection"
   | Error message -> failwith message);
  (match
     Service.resolve_connection ~standalone:true ~autostart:false
       ~standalone_command:[ script ] paths ()
   with
   | Ok (Service.Standalone_conn standalone) ->
       Service.stop_standalone standalone
   | Ok _ -> failwith "expected standalone connection"
   | Error message -> failwith message);
  (match
     Service.resolve_connection ~server:"http://127.0.0.1:49998"
       ~standalone:true ~autostart:false paths ()
   with
   | Error message ->
       check "server+standalone"
         (message = "--server and --standalone cannot be combined")
   | Ok _ -> failwith "server+standalone accepted");
  print_endline "test_runjson ok"
