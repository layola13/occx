(* par225: console_watch.* (plugin/provider/opencode-watches.ts)
   against upstream v2.6.6. Pure pieces (wake limits, settle,
   shell targets, text shaping, decoders) plus a fake Console on
   127.0.0.1 driving the tools and the long-poll fallback (no
   sqrequest on PATH, so the upgrade is refused as upstream's
   workerd case). *)
open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par225: " ^ name)

let contains haystack needle =
  let rec go i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle || go (i + 1))
  in
  go 0

module CW = Console_watch

let event ?(kind = "review") ?(source = "github") ?(title = "acme/app#1")
    ?(body = "Looks good") ?(status = Some "approved") ?(login = "octocat")
    ?(bot = false) ?self ?(watch_id = "ew_1") id session_id : CW.event =
  {
    CW.id;
    watch_id;
    session_id;
    source;
    kind;
    actor_login = login;
    actor_bot = bot;
    actor_self = self;
    title;
    body;
    url = "https://github.com/acme/app/pull/1";
    status;
  }

let () =
  (* constants *)
  check "header" (CW.header = "x-opencode-event-watches");
  check "lease" (CW.lease_close_code = 4401);
  check "oversized" (CW.oversized_close_code = 1009);
  check "ack limit" (CW.ack_limit = 1000);
  check "poll wait" (CW.poll_wait = 25);
  check "settle" (CW.settle_seconds = 15. && CW.max_settle_seconds = 30.);
  check "limits" (CW.window_limit = 5 && CW.prompt_limit = 20);
  check "max minutes" (CW.max_minutes = 14 * 24 * 60);
  (* definitions + gate *)
  let definitions =
    List.filter
      (fun (d : Tool_namespace.definition) -> d.namespace = "console_watch")
      Tool_namespace.definitions
  in
  check "four tools" (List.length definitions = 4);
  check "names"
    (List.map (fun (d : Tool_namespace.definition) -> d.name) definitions
    = [ "watch"; "unwatch"; "watches"; "events" ]);
  check "watch pinned"
    (List.exists
       (fun (d : Tool_namespace.definition) -> d.name = "watch" && d.pinned)
       definitions);
  check "gate off by default"
    (List.for_all
       (fun d -> not (Tool_namespace.enabled Tool_namespace.all_gates d))
       definitions);
  check "gate on"
    (List.for_all
       (fun d ->
         Tool_namespace.enabled
           { Tool_namespace.all_gates with console_watch = true }
           d)
       definitions);
  check "namespace description"
    (List.assoc_opt "console_watch" Tool_namespace.namespace_descriptions
    = Some CW.namespace_description);
  check "effective names"
    (List.mem "console_watch_watch" Tool_loop.names
    && List.mem "console_watch_events" Tool_loop.names);
  (* validation: minutes bounds *)
  let watch_def =
    List.find
      (fun (d : Tool_namespace.definition) -> d.name = "watch")
      definitions
  in
  let validate input =
    Tool_namespace.decode watch_def input
  in
  check "minutes ok"
    (validate
       (Message.Object [ ("target", Message.String "x"); ("minutes", Message.Int 20160) ])
    = Ok ());
  check "minutes too long"
    (match
       validate
         (Message.Object [ ("minutes", Message.Int 20161) ])
     with
    | Error _ -> true
    | Ok () -> false);
  check "minutes zero"
    (match validate (Message.Object [ ("minutes", Message.Int 0) ]) with
    | Error _ -> true
    | Ok () -> false);
  (* wake matrix *)
  let minute = 60_000. in
  let now = 100. *. minute in
  let decide ?stored ?(own = false) ?(unattended = false)
      ?(running = false) events =
    CW.decide_wake ~now_ms:now ~stored ~own ~unattended ~running events
  in
  let streak count at last : CW.streak = { CW.count; at; last } in
  let review = event "e1" "ses_1" in
  let ci = event ~kind:"workflow_run" "e2" "ses_1" in
  let d = decide [ review ] in
  check "first wake resumes" (d.resume && not d.paused);
  check "first wake counts"
    (d.next_streak.count = 1. && d.next_streak.at = [ now ]);
  (* window: 4 recent -> resumes but paused; 5 recent -> held *)
  let recent n = List.init n (fun i -> now -. float_of_int (i + 1) *. minute) in
  let d = decide ~stored:(streak 4. (recent 4) (Some now)) [ review ] in
  check "fifth wake paused" (d.resume && d.paused);
  let d = decide ~stored:(streak 5. (recent 5) (Some now)) [ review ] in
  check "sixth held" ((not d.resume) && d.paused && d.next_streak.count = 5.);
  (* prompt limit *)
  let d = decide ~stored:(streak 19. [] (Some now)) [ review ] in
  check "20th paused" (d.resume && d.paused);
  let d = decide ~stored:(streak 20. [] (Some now)) [ review ] in
  check "21st held" (not d.resume && d.paused);
  (* own words reset; 30 quiet minutes reset *)
  let d =
    decide ~stored:(streak 20. (recent 5) (Some now)) ~own:true [ review ]
  in
  check "own resets" (d.resume && not d.paused && d.next_streak.count = 1.);
  let d =
    decide
      ~stored:(streak 20. (recent 5) (Some (now -. 30. *. minute)))
      [ review ]
  in
  check "30min resets" (d.resume && d.next_streak.count = 1.);
  let d =
    decide
      ~stored:(streak 20. [] (Some (now -. 29. *. minute)))
      [ review ]
  in
  check "29min keeps" (not d.resume);
  (* unattended skips prompt limit, never window *)
  let d =
    decide ~stored:(streak 25. [] (Some now)) ~unattended:true [ review ]
  in
  check "unattended past 20" (d.resume && not d.paused);
  let d =
    decide ~stored:(streak 25. (recent 5) (Some now)) ~unattended:true
      [ ci ]
  in
  check "unattended CI windowed" (not d.resume);
  (* CI: counts toward prompt, not window; batch with review counts *)
  let d = decide ~stored:(streak 5. (recent 5) (Some now)) [ ci ] in
  check "CI wakes full window" (d.resume && not d.paused);
  check "CI not windowed" (List.length d.next_streak.at = 5);
  let d = decide ~stored:(streak 20. [] (Some now)) [ ci ] in
  check "CI held at 21st" (not d.resume);
  let d =
    decide ~stored:(streak 5. (recent 4) (Some now)) [ ci; review ]
  in
  check "mixed batch windowed" (d.resume && d.paused);
  check "mixed batch counts window" (List.length d.next_streak.at = 5);
  (* running steers, never counts, never paused *)
  let d =
    decide ~stored:(streak 20. (recent 5) (Some now)) ~running:true
      [ review ]
  in
  check "running resumes unpaused" (d.resume && not d.paused);
  (* old stored count without window reads as none *)
  check "streak decode legacy"
    (CW.decode_streak
       (Some (Json.Object [ ("count", Json.Number "7") ]))
    = None);
  check "streak roundtrip"
    (match
       CW.decode_streak (Some (CW.encode_streak (streak 3. [ 1.; 2. ] (Some 9.))))
     with
    | Some decoded ->
        decoded.count = 3. && decoded.at = [ 1.; 2. ] && decoded.last = Some 9.
    | None -> false);
  (* ack chunks *)
  let ids = List.init 2500 (fun i -> "e" ^ string_of_int i) in
  check "chunks" (List.map List.length (CW.chunks ids) = [ 1000; 1000; 500 ]);
  check "chunks empty" (CW.chunks [] = []);
  (* decoders *)
  let frame =
    {|{"type":"snapshot","events":[{"id":"e1","watchID":"ew_1","sessionID":"ses_1","source":"github","kind":"review","actor":{"login":"octocat","bot":false,"self":true},"title":"acme/app#1","body":"hi","url":"https://x","status":null,"extra":1}]}|}
  in
  (match CW.decode_server_message frame with
  | Some [ decoded ] ->
      check "frame decode"
        (decoded.id = "e1" && decoded.actor_self = Some true
        && decoded.status = None)
  | _ -> check "frame decode" false);
  check "frame bad type" (CW.decode_server_message {|{"type":"x","events":[]}|} = None);
  check "frame garbage" (CW.decode_server_message "nope" = None);
  (match
     CW.decode_poll
       (Json.Object
          [ ("cursor", Json.String "1.7"); ("events", Json.Array []) ])
   with
  | Some ("1.7", []) -> ()
  | _ -> check "poll decode" false);
  (* text shaping *)
  check "line controls" (CW.line "a\nb\tc\x01d" = "a b c d");
  check "fence" (CW.fence "a ``` b" = "````text\na ``` b\n````");
  check "describe own"
    (contains
       (CW.describe (event ~self:true "e1" "ses_1"))
       "You reviewed acme/app#1 on GitHub");
  check "describe other"
    (contains (CW.describe review) "octocat reviewed acme/app#1 on GitHub");
  check "describe bot not own"
    (contains
       (CW.describe (event ~self:true ~bot:true "e1" "ses_1"))
       "octocat (a bot) reviewed");
  check "describe status"
    (CW.describe (event ~kind:"workflow_run" ~status:(Some "failed") "e1" "ses_1")
    = "acme/app#1 on GitHub: failed \
       (https://github.com/acme/app/pull/1). " ^ CW.not_from_user);
  check "describe channel post"
    (contains
       (CW.describe
          (event ~kind:"channel_post" ~source:"slack" ~title:"#general" "e1"
             "ses_1"))
       "posted in #general on Slack");
  check "describe mcp event"
    (contains
       (CW.describe
          (event ~kind:"event" ~source:"linear" ~title:"linear issue.created"
             "e1" "ses_1"))
       "linear issue.created (https://github.com/acme/app/pull/1).");
  check "settles"
    (CW.settles (event ~kind:"workflow_job" "e" "s")
    && not (CW.settles review)
    && not (CW.settles (event ~kind:"event" "e" "s"))
    && not (CW.settles (event ~kind:"channel_post" "e" "s")));
  check "synthetic id"
    (String.starts_with ~prefix:"msg_watch_" (CW.synthetic_id [ "a"; "b" ])
    && String.length (CW.synthetic_id [ "a" ]) = 36);
  (* watch body *)
  check "body target"
    (CW.watch_body (Json.Object [ ("target", Json.String "x") ])
    = Some [ ("target", Json.String "x") ]);
  check "body both refused"
    (CW.watch_body
       (Json.Object
          [
            ("target", Json.String "x");
            ("server", Json.String "s");
            ("event", Json.String "e");
          ])
    = None);
  check "body server"
    (match
       CW.watch_body
         (Json.Object
            [ ("server", Json.String "s"); ("event", Json.String "e") ])
     with
    | Some fields -> List.assoc_opt "arguments" fields = Some (Json.Object [])
    | None -> false);
  (* problem messages *)
  check "problem limit"
    (CW.problem_message ~status:403
       (Some (Json.Object [ ("limit", Json.Number "25") ]))
    = "This member already keeps the most watches Console allows (25). \
       Stop one with unwatch first.");
  check "problem 404"
    (CW.problem_message ~status:404 None
    = "Event watches are off for this OpenCode Console workspace.");
  check "problem message"
    (CW.problem_message ~status:403
       (Some (Json.Object [ ("message", Json.String "nope") ]))
    = "nope");
  check "problem status"
    (CW.problem_message ~status:500 None = "OpenCode Console answered 500");
  (* event types shaping *)
  let long = String.make 400 'x' in
  let types =
    CW.shape_event_types
      [
        {
          CW.server = "linear";
          name = "issue.created";
          description = Some ("  a\n b  " ^ long);
          input_schema = Json.Object [];
        };
      ]
  in
  (match types with
  | [ shaped ] ->
      check "description cut"
        (match shaped.description with
        | Some text -> String.length text = 300 && String.starts_with ~prefix:"a b x" text
        | None -> false)
  | _ -> check "description cut" false);
  check "events empty content"
    (CW.event_types_content []
    = "No event types to watch: connect a server that offers them in \
       Extensions.");
  (* shell targets *)
  let target command output =
    CW.shell_target command ~exit_code:(Some 0) ~output
  in
  check "gh pr create"
    (target "gh pr create --fill"
       "https://github.com/acme/app/pull/42\n"
    = Some (CW.Target "https://github.com/acme/app/pull/42"));
  check "gh pr create two urls"
    (target "gh pr create"
       "https://github.com/a/b/pull/1 https://github.com/a/b/pull/2"
    = None);
  check "gh pr create failed"
    (CW.shell_target "gh pr create" ~exit_code:(Some 1)
       ~output:"https://github.com/a/b/pull/1"
    = None);
  check "git push"
    (target "git push origin main"
       "To https://github.com/Acme/App.git\n   abc123..def456  main -> main\n"
    = Some (CW.Branch { repo = "acme/app"; branch = "main" }));
  check "git push new branch ssh"
    (target "git -C repo push -u origin feat"
       "To git@github.com:acme/app.git\n * [new branch]      feat -> feat\n"
    = Some (CW.Branch { repo = "acme/app"; branch = "feat" }));
  check "git push two branches"
    (target "git push"
       "To https://github.com/acme/app.git\n   a1..b2  x -> x\n   c3..d4  y -> y\n"
    = None);
  check "artifact share"
    (target "opencode-console artifact share ./dist"
       "Shared my-report: https://example.com/a/my-report\n"
    = Some (CW.Artifact_comments "my-report"));
  check "artifact share json"
    (target "npx @opencode/console@1.2.3 artifact share"
       {|{"slug":"my-report","url":"https://x"}|}
    = Some (CW.Artifact_comments "my-report"));
  check "plain command" (target "ls -la" "file" = None);
  (* the original's boundary regex matches after any space *)
  check "echo gh matches upstream"
    (target "echo gh pr create" "https://github.com/a/b/pull/1"
    = Some (CW.Target "https://github.com/a/b/pull/1"));
  check "xgh not command"
    (target "xgh pr create" "https://github.com/a/b/pull/1" = None);
  (* settle: held, flushed by a written event, timer expiry *)
  let sent = ref [] in
  let settler =
    CW.make_settler ~settle_after:0.2 ~max_settle_after:0.5
      ~send:(fun events -> sent := !sent @ [ List.map (fun e -> e.CW.id) events ])
      ~alive:(fun () -> true) ~now:Unix.gettimeofday ()
  in
  CW.settle_handle settler [ event ~kind:"workflow_run" "s1" "ses_1" ];
  check "settle holds" (!sent = []);
  CW.settle_handle settler [ event "r1" "ses_1" ];
  check "settle flushes with written" (!sent = [ [ "s1"; "r1" ] ]);
  CW.settle_handle settler [ event ~kind:"check" "s2" "ses_1" ];
  Unix.sleepf 0.6;
  check "settle timer" (!sent = [ [ "s1"; "r1" ]; [ "s2" ] ]);
  print_endline "par225 pure ok"

(* ---------- fake Console over 127.0.0.1 ---------- *)

let requests = ref []
let acks = ref []
let refuse_create = ref false
let poll_pages = ref []

let json_response status body =
  Printf.sprintf
    "HTTP/1.1 %d X\r\ncontent-type: application/json\r\ncontent-length: %d\r\nconnection: close\r\n\r\n%s"
    status (String.length body) body

let watch_json id session_id routing =
  Printf.sprintf
    {|{"id":"%s","sessionID":"%s","routingKey":"%s","mode":"sliding","expiresAt":"2027-01-01T00:00:00.000Z"}|}
    id session_id routing

let handle_request request =
  let head, body =
    match String.index_opt request '\r' with
    | _ -> (
        let rec find i =
          if i + 4 <= String.length request
             && String.sub request i 4 = "\r\n\r\n"
          then i
          else find (i + 1)
        in
        let i = find 0 in
        ( String.sub request 0 i,
          String.sub request (i + 4) (String.length request - i - 4) ))
  in
  let first = List.hd (String.split_on_char '\n' head) in
  let parts = String.split_on_char ' ' (String.trim first) in
  let method_ = List.nth parts 0 and path = List.nth parts 1 in
  requests := (method_, path, body) :: !requests;
  let starts prefix = String.starts_with ~prefix path in
  if method_ = "POST" && path = "/api/event-watches" then
    if !refuse_create then
      json_response 403 {|{"message":"Connect GitHub first"}|}
    else
      let json = match Json.parse body with Ok json -> json | Error _ -> Json.Null in
      let session_id =
        Option.value (CW.string_field json "sessionID") ~default:""
      in
      (match CW.string_field json "server" with
      | Some server ->
          json_response 200
            (Printf.sprintf
               {|{"id":"ew_mcp","sessionID":"%s","routingKey":"mcp:abc:def","mode":"sliding","expiresAt":"2027-01-01T00:00:00.000Z","serverSlug":"%s","eventType":"%s","arguments":%s}|}
               session_id server
               (Option.value (CW.string_field json "event") ~default:"")
               (Json.to_string
                  (Option.value (Json.find "arguments" json)
                     ~default:(Json.Object []))))
      | None -> json_response 200 (watch_json "ew_new" session_id "github:acme/app#1"))
  else if method_ = "GET" && path = "/api/event-watches" then
    json_response 200
      (Printf.sprintf {|{"watches":[%s,%s]}|}
         (watch_json "ew_mine" "ses_1" "github:acme/app#1")
         (watch_json "ew_other" "ses_elsewhere" "github:acme/app#2"))
  else if method_ = "DELETE" && starts "/api/event-watches?sessionID=" then
    json_response 200 {|{"cancelled":1}|}
  else if method_ = "DELETE" && starts "/api/event-watches/" then
    json_response 200 {|{"cancelled":1}|}
  else if method_ = "GET" && path = "/api/event-watches/types" then
    json_response 200
      {|{"types":[{"server":"linear","name":"issue.created","description":"  A   new\nissue ","inputSchema":{"type":"object"}}]}|}
  else if method_ = "GET" && starts "/api/event-watches/events" then begin
    Unix.sleepf 0.05;
    match !poll_pages with
    | page :: rest ->
        poll_pages := rest;
        json_response 200 page
    | [] -> json_response 200 {|{"cursor":"1.9","events":[]}|}
  end
  else if method_ = "POST" && path = "/api/event-watches/ack" then begin
    (match Json.parse body with
    | Ok json -> (
        match Json.find "ids" json with
        | Some (Json.Array ids) ->
            acks :=
              !acks
              @ List.filter_map
                  (function Json.String id -> Some id | _ -> None)
                  ids
        | _ -> ())
    | Error _ -> ());
    json_response 204 ""
  end
  else json_response 404 {|{"message":"not found"}|}

let serve () =
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt socket Unix.SO_REUSEADDR true;
  Unix.bind socket (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen socket 16;
  let port =
    match Unix.getsockname socket with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "no port"
  in
  ignore
    (Thread.create
       (fun () ->
         while true do
           let client, _ = Unix.accept socket in
           ignore
             (Thread.create
                (fun () ->
                  let buffer = Buffer.create 4096 in
                  let chunk = Bytes.create 4096 in
                  let rec read () =
                    let text = Buffer.contents buffer in
                    let complete =
                      match String.index_opt text '\r' with
                      | None -> false
                      | Some _ -> (
                          let rec find i =
                            if i + 4 <= String.length text
                               && String.sub text i 4 = "\r\n\r\n"
                            then Some i
                            else if i + 4 <= String.length text then find (i + 1)
                            else None
                          in
                          match find 0 with
                          | None -> false
                          | Some i ->
                              let head = String.sub text 0 i in
                              let length =
                                String.split_on_char '\n' head
                                |> List.find_map (fun line ->
                                       let line =
                                         String.lowercase_ascii
                                           (String.trim line)
                                       in
                                       if
                                         String.starts_with
                                           ~prefix:"content-length:" line
                                       then
                                         int_of_string_opt
                                           (String.trim
                                              (String.sub line 15
                                                 (String.length line - 15)))
                                       else None)
                                |> Option.value ~default:0
                              in
                              String.length text >= i + 4 + length)
                    in
                    if complete then text
                    else
                      match Unix.read client chunk 0 (Bytes.length chunk) with
                      | 0 -> Buffer.contents buffer
                      | n ->
                          Buffer.add_subbytes buffer chunk 0 n;
                          read ()
                  in
                  let response = handle_request (read ()) in
                  let bytes = Bytes.of_string response in
                  ignore (Unix.write client bytes 0 (Bytes.length bytes));
                  Unix.close client)
                ())
         done)
       ());
  port

(* Tiny HTTP client for the host transport. *)
let http_client ~method_ ~url ~headers ~body ~timeout:_ =
  let authority_end =
    match String.index_from_opt url 7 '/' with
    | Some i -> i
    | None -> String.length url
  in
  let authority = String.sub url 7 (authority_end - 7) in
  let path =
    if authority_end < String.length url then
      String.sub url authority_end (String.length url - authority_end)
    else "/"
  in
  let host, port =
    match String.split_on_char ':' authority with
    | [ host; port ] -> (host, int_of_string port)
    | _ -> failwith "authority"
  in
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.connect socket
    (Unix.ADDR_INET (Unix.inet_addr_of_string host, port));
  let body = Option.value body ~default:"" in
  let request =
    Printf.sprintf
      "%s %s HTTP/1.1\r\nhost: %s\r\ncontent-length: %d\r\n%s\r\n%s"
      method_ path authority (String.length body)
      (String.concat ""
         (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") headers))
      body
  in
  let bytes = Bytes.of_string request in
  ignore (Unix.write socket bytes 0 (Bytes.length bytes));
  let buffer = Buffer.create 4096 in
  let chunk = Bytes.create 4096 in
  let rec read () =
    match Unix.read socket chunk 0 (Bytes.length chunk) with
    | 0 -> Buffer.contents buffer
    | n ->
        Buffer.add_subbytes buffer chunk 0 n;
        read ()
  in
  let raw = read () in
  Unix.close socket;
  match Http_engine.split_head raw with
  | Some (status, headers, body) -> Ok (status, headers, body)
  | None -> Error "bad response"

let storage = Hashtbl.create 16
let synthetics = ref []
let sessions = Hashtbl.create 4

let wait_until name condition =
  let deadline = Unix.gettimeofday () +. 10. in
  let rec go () =
    if condition () then ()
    else if Unix.gettimeofday () > deadline then
      failwith ("par225: timeout " ^ name)
    else begin
      Unix.sleepf 0.05;
      go ()
    end
  in
  go ()

let () =
  (* No sqrequest: the upgrade is refused, polls carry events. *)
  Unix.putenv "PATH" "/nonexistent";
  Hashtbl.replace sessions "ses_1" (false, None);
  Hashtbl.replace sessions "ses_child" (false, Some "ses_1");
  CW.install_host
    {
      CW.storage_get = (fun key -> Hashtbl.find_opt storage key);
      storage_set = (fun key value -> Hashtbl.replace storage key value);
      storage_remove = (fun key -> Hashtbl.remove storage key);
      storage_scan =
        (fun ~prefix ~limit ->
          Hashtbl.fold
            (fun key value acc ->
              if String.starts_with ~prefix key then (key, value) :: acc
              else acc)
            storage []
          |> List.filteri (fun i _ -> i < limit));
      session = (fun id -> Hashtbl.find_opt sessions id);
      synthetic =
        (fun ~session_id ~id ~text ~description ~metadata ~delivery
             ~resume ->
          if
            List.exists
              (fun (existing, _, _, _, _, _, _) -> existing = id)
              !synthetics
          then false
          else begin
            synthetics :=
              !synthetics
              @ [ (id, session_id, text, description, metadata, delivery, resume) ];
            true
          end);
      http = http_client;
    };
  let port = serve () in
  let event_json id session_id =
    Printf.sprintf
      {|{"id":"%s","watchID":"ew_mine","sessionID":"%s","source":"github","kind":"review","actor":{"login":"octocat","bot":false},"title":"acme/app#1","body":"ship it","url":"https://github.com/acme/app/pull/1","status":"approved"}|}
      id session_id
  in
  poll_pages :=
    [
      Printf.sprintf {|{"cursor":"1.1","events":[%s]}|}
        (event_json "evt_1" "ses_1");
      (* replay after a lost ack: same id, conflict, acked again *)
      Printf.sprintf {|{"cursor":"1.2","events":[%s]}|}
        (event_json "evt_1" "ses_1");
      (* another machine's session: left unacknowledged *)
      Printf.sprintf {|{"cursor":"1.3","events":[%s]}|}
        (event_json "evt_other" "ses_elsewhere");
    ];
  CW.sync
    (Some
       {
         CW.key = "test-workspace";
         server = Printf.sprintf "http://127.0.0.1:%d" port;
         headers = (fun () -> Some [ ("authorization", "Bearer secret") ]);
       });
  check "active" (CW.is_active ());
  (* tools *)
  let execute path input =
    CW.execute ~session_id:"ses_1" path input
  in
  (match
     execute "console_watch.watch"
       (Message.Object [ ("target", Message.String "acme/app#1") ])
   with
  | Ok (content, Some _output) ->
      check "watch content"
        (content
        = "Watching github:acme/app#1 until 2027-01-01T00:00:00.000Z \
           (ew_new). This session wakes when it changes.")
  | _ -> check "watch content" false);
  (match
     execute "console_watch.watch"
       (Message.Object
          [
            ("server", Message.String "linear");
            ("event", Message.String "issue.created");
            ("arguments", Message.Object [ ("team", Message.String "eng") ]);
            ("unattended", Message.Bool true);
          ])
   with
  | Ok (content, _) ->
      check "watch mcp label"
        (contains content "Watching linear issue.created {\"team\":\"eng\"}");
      check "unattended mark"
        (Hashtbl.find_opt storage "watch-unattended:ew_mcp"
        = Some (Json.Bool true))
  | _ -> check "watch mcp label" false);
  (match
     execute "console_watch.watch"
       (Message.Object
          [
            ("target", Message.String "x");
            ("server", Message.String "s");
            ("event", Message.String "e");
          ])
   with
  | Error message -> check "watch both refused" (message = CW.watch_body_error)
  | Ok _ -> check "watch both refused" false);
  (match execute "console_watch.watches" (Message.Object []) with
  | Ok (content, _) ->
      check "watches mine only"
        (content = "ew_mine: github:acme/app#1 until 2027-01-01T00:00:00.000Z")
  | _ -> check "watches mine only" false);
  (match
     execute "console_watch.unwatch"
       (Message.Object [ ("id", Message.String "ew_other") ])
   with
  | Error message ->
      check "unwatch not owned" (message = "This session has no watch ew_other")
  | Ok _ -> check "unwatch not owned" false);
  (match
     execute "console_watch.unwatch"
       (Message.Object [ ("id", Message.String "ew_mine") ])
   with
  | Ok (content, _) -> check "unwatch" (content = "Stopped watch ew_mine.")
  | _ -> check "unwatch" false);
  (match execute "console_watch.events" (Message.Object []) with
  | Ok (content, _) ->
      check "events content"
        (content
        = "linear issue.created: A new issue Arguments: {\"type\":\"object\"}")
  | _ -> check "events content" false);
  (* poll delivery + replay conflict + foreign session *)
  wait_until "ack evt_1 twice"
    (fun () -> List.length (List.filter (fun id -> id = "evt_1") !acks) >= 2);
  Unix.sleepf 0.5;
  check "foreign not acked" (not (List.mem "evt_other" !acks));
  let wakes =
    List.filter
      (fun (_, _, _, _, metadata, _, _) ->
        Json.find "source" metadata = Some (Json.String "console.watch")
        && Json.find "events" metadata <> None)
      !synthetics
  in
  check "one wake" (List.length wakes = 1);
  (match wakes with
  | [ (id, session_id, text, description, _, delivery, resume) ] ->
      check "wake id" (id = CW.synthetic_id [ "evt_1" ]);
      check "wake session" (session_id = "ses_1" && delivery = "steer" && resume);
      check "wake text" (contains text "octocat reviewed acme/app#1");
      check "wake description" (description = Some "acme/app#1 on GitHub")
  | _ -> check "wake shape" false);
  check "streak stored"
    (match CW.decode_streak (Hashtbl.find_opt storage "watch-streak:ses_1") with
    | Some streak -> streak.count = 1.
    | None -> false);
  (* prompt resets the streak *)
  CW.on_prompt "ses_1";
  check "prompt resets" (Hashtbl.find_opt storage "watch-streak:ses_1" = None);
  (* shell hook: gh pr create watched; refusal told once *)
  CW.on_shell ~session_id:"ses_1" ~command:"gh pr create --fill"
    ~exit_code:(Some 0) ~output:"https://github.com/acme/app/pull/9\n";
  wait_until "shell watch created"
    (fun () ->
      List.exists
        (fun (method_, path, body) ->
          method_ = "POST" && path = "/api/event-watches"
          && contains body "pull/9")
        !requests);
  refuse_create := true;
  CW.on_shell ~session_id:"ses_1" ~command:"git push"
    ~exit_code:(Some 0)
    ~output:"To https://github.com/acme/app.git\n   a1..b2  main -> main\n";
  wait_until "refusal told"
    (fun () ->
      List.exists
        (fun (_, _, text, _, _, _, _) -> contains text "Connect GitHub first")
        !synthetics);
  CW.on_shell ~session_id:"ses_1" ~command:"git push"
    ~exit_code:(Some 0)
    ~output:"To https://github.com/acme/app.git\n   a1..b2  main -> main\n";
  Unix.sleepf 0.5;
  check "refusal once"
    (List.length
       (List.filter
          (fun (_, _, text, _, _, _, _) -> contains text "Connect GitHub first")
          !synthetics)
    = 1);
  refuse_create := false;
  (* artifact share from a subagent watches the root session *)
  CW.on_shell ~session_id:"ses_child"
    ~command:"opencode-console artifact share ./dist" ~exit_code:(Some 0)
    ~output:"Shared my-report: https://example.com/a/my-report\n";
  wait_until "artifact watch root"
    (fun () ->
      List.exists
        (fun (method_, path, body) ->
          method_ = "POST" && path = "/api/event-watches"
          && contains body "ArtifactComments"
          && contains body "\"sessionID\":\"ses_1\"")
        !requests);
  (* deleted session: watches cancelled, later events acked *)
  Hashtbl.remove sessions "ses_1";
  CW.on_session_deleted "ses_1";
  wait_until "cancel deleted"
    (fun () ->
      List.exists
        (fun (method_, path, _) ->
          method_ = "DELETE"
          && path = "/api/event-watches?sessionID=ses_1")
        !requests);
  check "deleted mark"
    (Hashtbl.find_opt storage "watch-deleted:ses_1" <> None);
  poll_pages :=
    [
      Printf.sprintf {|{"cursor":"1.4","events":[%s]}|}
        (event_json "evt_late" "ses_1");
    ];
  wait_until "late acked" (fun () -> List.mem "evt_late" !acks);
  (* sync off: tools gone *)
  CW.sync None;
  check "inactive" (not (CW.is_active ()));
  (match execute "console_watch.watches" (Message.Object []) with
  | Error _ -> ()
  | Ok _ -> check "inactive execute" false);
  print_endline "par225 ok"
