(* par213b: Batch6 codemode/plugin leftovers.
   - plugin session.experimental.step hook: registered plugin
     receives {sessionID, first, messages} and its returned messages
     parse into synthetic history messages (runner/llm.ts
     recordStep; the cli trigger site is in stream_turn_depth's
     step loop, ahead of inbox promotion).
   - codemode unlisted-tool resolver (codemode/tool.ts unlisted +
     tool.ts DirectOffers): a registry tool outside the inventory
     is callable from execute only while offered direct.
   - session globalThis (codemode.ts experimental.session): bare
     names read/write its properties, persisted as the globalThis
     repl binding; one-shot programs have none.
   - warmup (codemode/warmup.ts): once, never fails.
   - type-annotation erasure (codemode.ts typescript:true analogue
     for the OCaml subset). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par213b: " ^ name)

let value_of = function
  | Codemode_exec.Success { value; _ } -> value
  | Codemode_exec.Failure { error; _ } ->
      failwith ("expected success: " ^ error.kind ^ " " ^ error.message)

let error_of = function
  | Codemode_exec.Failure { error; _ } -> error
  | Codemode_exec.Success _ -> failwith "expected failure"

(* ---------- unlisted-tool resolver ---------- *)

let test_unlisted () =
  let calls = ref [] in
  let handler : Codemode_exec.handler =
    {
      call_tool =
        (fun path input ->
          calls := path :: !calls;
          Ok
            (Message.Object
               [ ("path", Message.String path); ("input", input) ]));
      agents = None;
    }
  in
  (* inventory holds only [read]; [glob] is a Direct registry tool
     outside it, [question] likewise. *)
  let host =
    Codemode_exec.spawn
      ~entries:
        [
          Codemode_exec.entry ~path:"read" ~description:"read" ();
        ]
      ~handler ()
  in
  let run code = Codemode_exec.execute host ~session_id:"s1" code in
  (* not offered: misses like an unknown tool *)
  let error =
    error_of (run "let r = tools.glob { pattern = \"*.ml\" } in return r")
  in
  check "unlisted not offered misses" (error.kind = "ExecutionFailure");
  check "miss names the tool"
    (let needle = "glob" in
     let rec go i =
       i + String.length needle <= String.length error.message
       && (String.sub error.message i (String.length needle) = needle
          || go (i + 1))
     in
     go 0);
  check "no call recorded" (!calls = []);
  (* offered direct this request: resolves and runs *)
  Codemode_exec.set_offered host [ "glob"; "question" ];
  (match value_of (run "let r = tools.glob { pattern = \"*.ml\" } in return r") with
   | Message.Object fields ->
       check "unlisted offered runs"
         (List.assoc_opt "path" fields = Some (Message.String "glob"))
   | _ -> failwith "glob result shape");
  check "call went to handler" (!calls = [ "glob" ]);
  (* inventory tool still resolves without being offered *)
  Codemode_exec.set_offered host [];
  ignore (value_of (run "let r = tools.read { path = \"x\" } in return r"));
  check "inventory unaffected" (!calls = [ "read"; "glob" ]);
  (* offered but not a registry tool: still misses *)
  Codemode_exec.set_offered host [ "nope_tool" ];
  ignore (error_of (run "let r = tools.nope_tool { } in return r"));
  (* namespace tool addressed by qualified path, offered by id *)
  Codemode_exec.set_offered host [ "opencode_session_rename" ];
  (match
     Codemode_exec.resolve_tool host "opencode.session.rename"
   with
   | Some entry ->
       check "namespace unlisted path"
         (entry.Codemode_exec.path = "opencode.session.rename")
   | None -> failwith "namespace unlisted should resolve");
  (* a wrong path for the same id does not resolve *)
  check "wrong path misses"
    (Codemode_exec.resolve_tool host "opencode_session.rename" = None);
  (* inventory membership wins over the resolver *)
  Codemode_exec.set_offered host [ "read" ];
  check "inventory first"
    (match Codemode_exec.resolve_tool host "read" with
     | Some entry -> entry.Codemode_exec.description = "read"
     | None -> false)

(* ---------- globalThis + type erasure ---------- *)

let repl_mode = { Codemode.plain_mode with repl = true }

let test_global_this () =
  let handler : Codemode_exec.handler =
    {
      call_tool = (fun _ _ -> Ok Message.Null);
      agents = None;
    }
  in
  let host = Codemode_exec.spawn ~entries:[] ~handler () in
  let run code =
    Codemode_exec.execute host ~session_id:"g1" ~mode:repl_mode code
  in
  (* write via globalThis.x and bare assignment; read both ways *)
  ignore
    (value_of
       (run
          "globalThis.count <- 41 ;; answer <- count + 1 ;; return \
           answer"));
  check "globalThis persists across cells"
    (value_of (run "return globalThis.count + answer")
     = Message.Int 83);
  check "bare read of global"
    (value_of (run "return count") = Message.Int 41);
  (* declared binding shadows the global property *)
  check "let shadows global"
    (value_of (run "let count = 1 in return count") = Message.Int 1);
  check "global intact after shadow"
    (value_of (run "return globalThis.count") = Message.Int 41);
  (* let globalThis replaces the globals *)
  ignore (value_of (run "let globalThis = { fresh = true } ;; return 0"));
  check "let globalThis replaces"
    (value_of (run "return globalThis.fresh") = Message.Bool true);
  check "replaced globals drop old props"
    (value_of (run "return globalThis.count") = Message.Null);
  (* untouched globalThis is not collected: a fresh session that
     only reads it stays empty *)
  let host2 = Codemode_exec.spawn ~entries:[] ~handler () in
  ignore
    (value_of
       (Codemode_exec.execute host2 ~session_id:"g2" ~mode:repl_mode
          "return globalThis"));
  check "untouched globalThis not persisted"
    (Codemode_exec.bindings host2 ~session_id:"g2" = []);
  (* one-shot programs have no globalThis *)
  ignore
    (error_of
       (Codemode_exec.execute host2 ~session_id:"g3"
          "return globalThis"));
  ignore
    (error_of
       (Codemode_exec.execute host2 ~session_id:"g3" "x <- 1 ;; return x"))

let test_type_erasure () =
  let handler : Codemode_exec.handler =
    {
      call_tool = (fun _ _ -> Ok Message.Null);
      agents = None;
    }
  in
  let host = Codemode_exec.spawn ~entries:[] ~handler () in
  let run code = Codemode_exec.execute host ~session_id:"t1" code in
  check "let annotation"
    (value_of (run "let x : int = 40 in return x + 2") = Message.Int 42);
  check "postfix constructor annotation"
    (value_of
       (run "let xs : int list = [1; 2; 3] in return List.length xs")
     = Message.Int 3);
  check "fun param annotation"
    (value_of
       (run
          "let f = fun (x : int) -> x * 2 in return f 21")
     = Message.Int 42);
  check "ascription with arrow type"
    (value_of
       (run "let f = (fun x -> x + 1 : int -> int) in return f 41")
     = Message.Int 42);
  check "tuple type annotation"
    (value_of
       (run "let p : int * string = (7, \"a\") in return p")
     = Message.Array [ Message.Int 7; Message.String "a" ]);
  check "top-level annotation"
    (value_of (run "let y : string = \"hi\" ;; return y")
     = Message.String "hi");
  (* a bogus annotation still fails to parse *)
  ignore (error_of (run "let x : = 1 in return x"))

(* ---------- warmup ---------- *)

let test_warmup () =
  Codemode_exec.warmup ();
  Codemode_exec.warmup ()

(* ---------- experimental.step hook ---------- *)

let mkdir_p path =
  let rec go dir =
    if dir <> "/" && dir <> "." && not (Sys.file_exists dir) then begin
      go (Filename.dirname dir);
      Unix.mkdir dir 0o755
    end
  in
  go path

let write_file path content =
  mkdir_p (Filename.dirname path);
  let channel = open_out path in
  output_string channel content;
  close_out channel

let repo_root () =
  let rec go dir depth =
    if
      Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
      && Sys.file_exists (Filename.concat dir "dune-project")
    then dir
    else if depth = 0 then failwith "repo root not found"
    else go (Filename.dirname dir) (depth - 1)
  in
  go (Sys.getcwd ()) 8

let test_step_hook () =
  check "hook point registered"
    (Plugin.is_hook_point "session" "experimental.step");
  (* step_messages parsing: text required, description/metadata
     carried, malformed items drop *)
  let edited =
    Json.Object
      [
        ( "messages",
          Json.Array
            [
              Json.Object
                [
                  ("text", Json.String "remember this");
                  ("description", Json.String "Step note");
                  ( "metadata",
                    Json.Object [ ("source", Json.String "test") ] );
                ];
              Json.Object [ ("description", Json.String "no text") ];
              Json.String "junk";
            ] );
      ]
  in
  (match Plugin_wiring.step_messages edited with
   | [ Message.Synthetic message ] ->
       check "step message text" (message.text = "remember this");
       check "step message description"
         (message.description = Some "Step note");
       check "step message metadata"
         (match message.base.Message.metadata with
          | Some fields ->
              List.assoc_opt "source" fields
              = Some (Message.String "test")
          | None -> false)
   | _ -> failwith "step_messages shape");
  check "no messages field" (Plugin_wiring.step_messages (Json.Object []) = []);
  (* a real plugin registering the hook receives the event and its
     messages come back through the wiring *)
  let root = Filename.temp_file "par213b" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let dir = Filename.concat root "stepper" in
  mkdir_p dir;
  let repo = repo_root () in
  write_file (Filename.concat dir "server.ml")
    {|open Plugin_sdk

let () =
  serve_server
    { (default_server ~id:"test.stepper") with
      hooks =
        [ { domain = "session"; name = "experimental.step";
            provider_id = None;
            run =
              (fun event ->
                let first =
                  Json.find "first" event = Some (Json.Bool true)
                in
                let session_id =
                  match Json.find "sessionID" event with
                  | Some (Json.String id) -> id
                  | _ -> "?"
                in
                Ok
                  (Json.Object
                     [ ("sessionID", Json.String session_id);
                       ("first", Json.Bool first);
                       ( "messages",
                         Json.Array
                           [ Json.Object
                               [ ( "text",
                                   Json.String
                                     ("step for " ^ session_id
                                     ^ if first then " first"
                                       else " later") );
                                 ( "metadata",
                                   Json.Object
                                     [ ("source", Json.String "stepper") ]
                                 ) ] ] ) ])) } ] }
|};
  let command =
    Printf.sprintf
      "cp %s %s %s && cd %s && ocamlopt -thread -o %s unix.cmxa \
       threads.cmxa json.ml plugin_sdk.ml server.ml"
      (Filename.quote (Filename.concat repo "lib/json.ml"))
      (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
      (Filename.quote dir) (Filename.quote dir)
      (Filename.quote (Filename.concat dir "server"))
  in
  if Sys.command command <> 0 then failwith "compile stepper plugin";
  let plan =
    Plugin_wiring.plan ~config_directories:[]
      ~config_directory:root [ Plugin.Spec dir ]
  in
  let wiring = Plugin_wiring.load plan in
  check "step hook discovered"
    (Plugin_wiring.has_hook_point wiring ~domain:"session"
       ~name:"experimental.step");
  let event first =
    Json.Object
      [
        ("sessionID", Json.String "ses_1");
        ("first", Json.Bool first);
        ("messages", Json.Array []);
      ]
  in
  (match
     Plugin_wiring.trigger wiring ~domain:"session"
       ~name:"experimental.step" (event true)
   with
   | Ok edited -> (
       match Plugin_wiring.step_messages edited with
       | [ Message.Synthetic message ] ->
           check "plugin step message"
             (message.text = "step for ses_1 first")
       | _ -> failwith "plugin step messages shape")
   | Error message -> failwith ("step trigger: " ^ message));
  (match
     Plugin_wiring.trigger wiring ~domain:"session"
       ~name:"experimental.step" (event false)
   with
   | Ok edited -> (
       match Plugin_wiring.step_messages edited with
       | [ Message.Synthetic message ] ->
           check "plugin step later" (message.text = "step for ses_1 later")
       | _ -> failwith "plugin step later shape")
   | Error message -> failwith ("step trigger later: " ^ message));
  Plugin_wiring.shutdown wiring

let () =
  Unix.putenv "OPENCODE_CODEMODE" "ocaml";
  test_unlisted ();
  test_global_this ();
  test_type_erasure ();
  test_warmup ();
  test_step_hook ();
  print_endline "par213b ok"
