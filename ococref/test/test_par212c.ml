(* par212c: permission list does not boot an idle location
   (157f7bbe), persistent-shell configured shell (46334e0f),
   quiet-cancel (243b76b9), video job resume on configure
   (0b2bfa57), transcription word/segment times (46051850),
   audio chat model validation/routing/catalog (76c51c8a).
   The language-model transcription path and the background
   video recovery notice layer are not covered here: both are
   reported partial in the par212c report. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par212c: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let parse body =
  match Json.parse body with Ok json -> json | Error _ -> failwith body

let string_field name json =
  match Json.find name json with
  | Some (Json.String value) -> value
  | _ -> ""

let request_of ?(body = "") method_ path =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let temp_dir name =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s-%d" name (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

(* ---------- 1. permission list does not boot idle location ---------- *)

let test_permission_list () =
  let dir = temp_dir "par212c-perm" in
  let gone = Filename.concat dir "gone" in
  (try Unix.mkdir gone 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.6.6" store
  in
  let call ?(body = "") method_ path =
    Http_server.handle ~handler:(Server_handlers.handler ctx)
      (request_of ~body method_ path)
  in
  (match
     Session_store.create store ~id:"ses_par212c"
       ~location:{ Session.directory = gone; workspaceID = None }
       ()
   with
   | Ok _ -> ()
   | Error _ -> failwith "par212c: session create");
  Unix.rmdir gone;
  let opened () =
    Server_gap.opened_locations Server_gap.default_state
    |> List.map (fun (directory, _, _) -> directory)
  in
  let before = opened () in
  let response = call "GET" "/api/session/ses_par212c/permission" in
  check "perm list deleted dir 200" (response.status = 200);
  check "perm list deleted dir empty" (response.body = {|{"data":[]}|});
  check "perm list opened unchanged" (opened () = before);
  (* A named location is ignored too: it is not recorded. *)
  let response =
    call "GET"
      ("/api/session/ses_par212c/permission?location[directory]=" ^ dir)
  in
  check "perm list named loc 200" (response.status = 200);
  check "perm list named loc unopened" (opened () = before);
  (* get still runs under the session-location middleware. *)
  let response = call "GET" "/api/session/ses_par212c/permission/per_nope" in
  check "perm get 404" (response.status = 404);
  check "perm get boots session dir" (List.mem gone (opened ()))

(* ---------- 2. persistent-shell configured shell ---------- *)

let test_configured_shell () =
  let dir = temp_dir "par212c-pty" in
  let state = Server_gap.make_state ~directory:dir () in
  let seen = ref [] in
  Server_gap.configured_shell_hook :=
    (fun ~session_id ~request_directory ->
      seen := (session_id, request_directory) :: !seen;
      Some "/bin/sh");
  let call ?(body = "") method_ path =
    Http_server.handle ~handler:(Server_gap.handler state)
      (request_of ~body method_ path)
  in
  (* No command: the configured shell is used. *)
  let response =
    call ~body:(Printf.sprintf {|{"cwd":%S,"args":[],"title":"t","env":{}}|} dir) "POST"
      "/api/experimental/session/ses_par212c/terminal"
  in
  check ("persistent create 200 " ^ string_of_int response.status ^ " " ^ response.body) (response.status = 200);
  let data =
    match Json.find "data" (parse response.body) with
    | Some data -> data
    | None -> failwith "par212c: persistent data"
  in
  check "persistent configured command"
    (string_field "command" data = "/bin/sh");
  check "hook saw session + requested dir"
    (!seen = [ ("ses_par212c", dir) ]);
  (* Explicit command: the hook is not consulted. *)
  seen := [];
  let response =
    call
      ~body:(Printf.sprintf {|{"cwd":%S,"command":"/bin/sh","args":[],"title":"t","env":{}}|} dir)
      "POST" "/api/experimental/session/ses_par212c/terminal"
  in
  check "persistent explicit 200" (response.status = 200);
  check "hook not consulted for explicit command" (!seen = []);
  ignore (call "POST" "/api/experimental/persistent-pty/shutdown");
  Server_gap.configured_shell_hook :=
    (fun ~session_id:_ ~request_directory:_ -> None)

(* ---------- 3. quiet-cancel ---------- *)

let test_quiet_cancel () =
  Background_jobs.clear ();
  let notified = ref [] in
  Background_jobs.notify_hook :=
    Some (fun job -> notified := job.Background_jobs.id :: !notified);
  (* Non-quiet: watch delivers the cancelled notice. *)
  let loud =
    Background_jobs.register ~session_id:"ses_par212c"
      ~kind:Background_jobs.Shell ~id:"job_loud" ()
  in
  Background_jobs.watch loud;
  check "loud cancel"
    (Background_jobs.cancel ~quiet:false "ses_par212c" "job_loud"
    = Background_jobs.Cancelled_now);
  check "loud not quiet" (not loud.quiet_cancelled);
  Thread.delay 0.6;
  check "loud notice delivered" (List.mem "job_loud" !notified);
  (* Quiet: no notice, gone from list/pending. *)
  let quiet =
    Background_jobs.register ~session_id:"ses_par212c"
      ~kind:Background_jobs.Shell ~id:"job_quiet" ()
  in
  Background_jobs.watch quiet;
  check "quiet cancel"
    (Background_jobs.cancel ~quiet:true "ses_par212c" "job_quiet"
    = Background_jobs.Cancelled_now);
  check "quiet flag" quiet.quiet_cancelled;
  Thread.delay 0.6;
  check "quiet no notice" (not (List.mem "job_quiet" !notified));
  check "quiet not in all_jobs"
    (not
       (List.exists
          (fun (job : Background_jobs.job) -> job.id = "job_quiet")
          (Background_jobs.all_jobs ())));
  check "quiet not claimable"
    (not
       (List.exists
          (fun (job : Background_jobs.job) -> job.id = "job_quiet")
          (Background_jobs.claimable "ses_par212c")));
  (* cancel_any quiet plumbing. *)
  let any =
    Background_jobs.register ~session_id:"ses_par212c"
      ~kind:Background_jobs.Image ~id:"job_any" ()
  in
  ignore
    (Background_jobs.cancel_any ~quiet:false "job_any");
  check "cancel_any non-quiet" (not any.quiet_cancelled);
  (* job.cancel route: quiet query parsing + extra hook. *)
  let dir = temp_dir "par212c-job" in
  let state = Server_gap.make_state ~directory:dir () in
  let extra = ref [] in
  Server_gap.extra_job_cancel :=
    (fun id ~quiet ->
      extra := (id, quiet) :: !extra;
      true);
  let call path =
    Http_server.handle ~handler:(Server_gap.handler state)
      (request_of "POST" path)
  in
  let routed =
    Background_jobs.register ~session_id:"ses_par212c"
      ~kind:Background_jobs.Video ~id:"job_routed" ()
  in
  let response = call "/api/experimental/job/job_routed/cancel?quiet=yes" in
  check "quiet=yes 400" (response.status = 400);
  check "quiet=yes query kind" (contains response.body {|"kind":"Query"|});
  check "quiet=yes job still running"
    (routed.status = Background_jobs.Running);
  let response = call "/api/experimental/job/job_routed/cancel?quiet=true" in
  check "quiet=true 204" (response.status = 204);
  check "quiet=true flag" routed.quiet_cancelled;
  let response = call "/api/experimental/job/job_unknown/cancel" in
  check "quiet absent 204" (response.status = 204);
  check "extra hook quiet absent=false"
    (!extra = [ ("job_unknown", false) ]);
  let response =
    call "/api/experimental/job/job_unknown2/cancel?quiet=false"
  in
  check "quiet=false 204" (response.status = 204);
  check "extra hook quiet=false"
    (List.hd !extra = ("job_unknown2", false));
  Server_gap.extra_job_cancel := (fun _ ~quiet:_ -> false);
  Background_jobs.notify_hook := None;
  Background_jobs.clear ()

(* ---------- 5/6. transcription ---------- *)

let model ?package ?(input = [ "text"; "audio" ]) ~id ~type_ () :
    Models_catalog.model_info =
  {
    id;
    model_id = id;
    provider_id = "openai";
    canonical = None;
    type_;
    family = None;
    name = id;
    package;
    settings = None;
    headers = None;
    body = None;
    capabilities =
      {
        Models_catalog.tools = true;
        input;
        output = [ "text" ];
        temperature = None;
        reasoning_updates = None;
        reasoning_block_binding = None;
        tools_async = None;
        tools_freeform = None;
        tools_updates = [];
        system_updates = None;
      };
    variants = [];
    released = 1_700_000_000_000.;
    cost = [];
    status = "active";
    enabled = true;
    speed = None;
    promotion = None;
    limit_context = 0;
    limit_input = None;
    limit_output = 0;
  }

let catalog : Models_catalog.catalog =
  [
    {
      provider =
        {
          (Models_catalog.empty_provider "openai") with
          name = "openai";
          package = "@opencode/ai/providers/openai";
        };
      models =
        [
          model ~id:"whisper-1" ~type_:"transcription" ();
          model ~id:"whisper-large" ~type_:"transcription" ();
          model ~id:"jeff-asr" ~type_:"transcription" ();
          model ~id:"gpt-4o-transcribe-diarize" ~type_:"transcription" ();
          model ~id:"gpt-4o-mini-transcribe" ~type_:"transcription" ();
          model ~id:"dedicated-1" ~type_:"transcription"
            ~package:"@opencode/ai/providers/openai/transcriptions"
            ();
          model ~id:"chat-audio" ~type_:"chat"
            ~package:"aisdk:@ai-sdk/openai"
            ~input:[ "text"; "audio"; "image" ] ();
          model ~id:"chat-text" ~type_:"chat"
            ~package:"aisdk:@ai-sdk/openai" ~input:[ "text" ] ();
        ];
      environment = [ "OPENAI_API_KEY" ];
    };
  ]

let requests = ref []

let mock_http (request : Provider_transport.request) =
  requests := request :: !requests;
  Ok
    ( { Provider_transport.status = 200; headers = [] },
      {|{"text":"hello world","language":"en","duration":1.5,|} ^ 
      {|"segments":[{"text":" hello ","start":0,"end":0.5},|} ^
      {|{"text":"world","start":0.5,"end":1.5}],|} ^
      {|"words":[{"word":" hello","start":0,"end":0.5},|} ^
      {|{"word":"world ","start":0.5,"end":1.5}],|} ^
      {|"usage":{"input_tokens":3,"output_tokens":4},|} ^
      {|"native":{"x":1}}|} )

let make_env () =
  Generate_ops.make_env ~catalog
    ~credentials:(Credential.create_store ())
    ~getenv:(function "OPENAI_API_KEY" -> Some "sk-test" | _ -> None)
    ~http:mock_http
    ~text_generate:(fun ~prompt ~model:_ -> Ok prompt)
    ()

let payload text = parse text

let transcription_payload ?(extra = "") model_id =
  payload
    (Printf.sprintf
       {|{"model":{"providerID":"openai","id":%S},|} model_id
    ^ {|"audio":{"data":"aGVsbG8=","mime":"audio/wav"}|} ^ extra ^ "}")

let keys json =
  match json with
  | Json.Object fields -> List.map fst fields
  | _ -> []

let test_transcription () =
  let ops = Generate_ops.generate_ops (make_env ()) in
  (* word timestamps: verbose_json fields, trimmed segments,
     untrimmed words, field order. *)
  requests := [];
  (match
     ops.transcription
       (transcription_payload ~extra:{|,"timestamps":"word"|} "whisper-1")
   with
   | Ok json ->
       check "transcription order"
         (keys json
         = [ "text"; "language"; "duration"; "segments"; "words";
             "tokens"; "native" ]);
       let segments =
         match Json.find "segments" json with
         | Some (Json.Array (first :: _)) -> first
         | _ -> failwith "par212c: segments"
       in
       check "segment trimmed" (string_field "text" segments = "hello");
       check "segment startSeconds"
         (Json.find "startSeconds" segments = Some (Json.Number "0"));
       let words =
         match Json.find "words" json with
         | Some (Json.Array (first :: _)) -> first
         | _ -> failwith "par212c: words"
       in
       check "word untrimmed" (string_field "text" words = " hello");
       let body = (List.hd !requests).body in
       check "verbose_json sent" (contains body "verbose_json");
       check "granularity sent"
         (contains body "timestamp_granularities[]" && contains body "word")
   | Error _ -> failwith "par212c: whisper word");
  (* No timestamps requested: no segments/words in the result. *)
  (match ops.transcription (transcription_payload "whisper-1") with
   | Ok json ->
       check "no timings without request"
         (Json.find "segments" json = None
         && Json.find "words" json = None)
   | Error _ -> failwith "par212c: whisper plain");
  (* Capabilities. *)
  let expect_unsupported model_id granularity =
    match
      ops.transcription
        (transcription_payload
           ~extra:(Printf.sprintf {|,"timestamps":%S|} granularity)
           model_id)
    with
    | Error (Server_media.Invalid_request { message; _ }) ->
        check
          ("capability " ^ model_id ^ " " ^ granularity)
          (message
          = Printf.sprintf "%s does not return %s timestamps" model_id
              granularity)
    | _ -> failwith ("par212c: capability " ^ model_id)
  in
  expect_unsupported "gpt-4o-mini-transcribe" "segment";
  expect_unsupported "gpt-4o-mini-transcribe" "word";
  expect_unsupported "gpt-4o-transcribe-diarize" "word";
  List.iter
    (fun (model_id, granularity) ->
      match
        ops.transcription
          (transcription_payload
             ~extra:(Printf.sprintf {|,"timestamps":%S|} granularity)
             model_id)
      with
      | Ok _ -> ()
      | Error _ ->
          failwith ("par212c: capability ok " ^ model_id ^ granularity))
    [ ("whisper-large", "segment"); ("whisper-large", "word");
      ("jeff-asr", "word"); ("gpt-4o-transcribe-diarize", "segment") ];
  (* Validation order (76c51c8a). *)
  let expect_invalid name payload field message =
    match ops.transcription payload with
    | Error (Server_media.Invalid_request { message = m; field = f }) ->
        check name (m = message && f = Some field)
    | _ -> failwith ("par212c: " ^ name)
  in
  expect_invalid "audio empty first"
    (payload
       {|{"model":{"providerID":"openai","id":"whisper-1"},"audio":{"data":"","mime":"text/plain"}}|})
    "audio" "Audio data must not be empty";
  expect_invalid "mime not audio"
    (payload
       {|{"model":{"providerID":"openai","id":"whisper-1"},"audio":{"data":"aGk=","mime":" Text/Plain "}}|})
    "audio.mime" "Audio mime must be an audio media type";
  expect_invalid "image empty"
    (transcription_payload
       ~extra:{|,"images":[{"data":"","mime":"image/png"}]|} "whisper-1")
    "images" "Image data must not be empty";
  (* Dedicated model + image context. *)
  expect_invalid "dedicated images"
    (transcription_payload
       ~extra:{|,"images":[{"data":"aGk=","mime":"image/png"}]|}
       "dedicated-1")
    "images" "openai/dedicated-1 does not support image context";
  (* Chat model without audio input. *)
  (match ops.transcription (transcription_payload "chat-text") with
   | Error
       (Server_media.Unsupported_model { capability; message; _ }) ->
       check "chat no audio capability" (capability = "transcription");
       check "chat no audio message"
         (message
         = "openai/chat-text is a chat model without audio input, not a \
            transcription model")
   | _ -> failwith "par212c: chat-text");
  (* Chat model with audio: language-model path (par214d); this
     env wires no language_generate, so it reports unavailable
     rather than dropping the audio into a text prompt. *)
  (match ops.transcription (transcription_payload "chat-audio") with
   | Error (Server_media.Unavailable { message; _ }) ->
       check "chat audio language path"
         (message = "Generation credentials are unavailable")
   | _ -> failwith "par212c: chat-audio");
  (* Catalog fallback: transcription with only chat-completions. *)
  let route =
    Models_catalog.decode_route ~provider_id:"acme" ~model_id:"m1"
      ~type_:"transcription" ~recommended:None
      (payload
         {|{"api":{"chat-completions":{"base_url":"https://example.com/v1","sdk":{"aisdk":"@ai-sdk/openai-compatible"}}}}|})
  in
  (match route with
   | Some route ->
       check "catalog chat fallback package" (route.package <> None);
       check "catalog chat fallback base"
         (route.base_url = Some "https://example.com/v1")
   | None -> failwith "par212c: catalog fallback");
  (* Dedicated API still wins over the fallback. *)
  let route =
    Models_catalog.decode_route ~provider_id:"openai" ~model_id:"whisper-1"
      ~type_:"transcription" ~recommended:None
      (payload
         {|{"api":{"chat-completions":{"sdk":{"aisdk":"@ai-sdk/openai"}},"transcriptions":{"sdk":{"opencodeai":"@opencode/ai/providers/openai/transcriptions"}}}}|})
  in
  (match route with
   | Some route ->
       check "catalog dedicated wins"
         (route.package
         = Some "@opencode/ai/providers/openai/transcriptions")
   | None -> failwith "par212c: catalog dedicated");
  (* Provider fields / decode units. *)
  let fields =
    Provider_media.openai_transcription_fields
      (Provider_media.transcription_request ~model:"whisper-1"
         ~timestamps:"segment" ())
  in
  check "segment fields"
    (List.assoc_opt "response_format" fields = Some "verbose_json"
    && List.assoc_opt "timestamp_granularities[]" fields = Some "segment");
  (match
     Provider_media.decode_transcription
       (Option.get (Provider_media.find_route "openai-transcription"))
       (payload {|{"text":"hi","segments":[],"words":[]}|})
   with
   | Ok result ->
       check "empty timings none"
         (result.segments = None && result.words = None)
   | Error _ -> failwith "par212c: decode empty timings")

(* ---------- 5. pv schema: transcription + speech live ---------- *)

let test_pv () =
  let state = Server_media.make_state () in
  state.generate_ops <-
    {
      Server_media.unavailable_ops with
      transcription = (fun _ -> Ok (Json.Object [ ("text", Json.String "hi") ]));
      speech = (fun _ -> Ok ("audio/mpeg", "AUDIO"));
    };
  let call ?(body = "") path =
    Http_server.handle ~handler:(Server_media.handler state)
      (request_of ~body "POST" path)
  in
  let response =
    call
      ~body:
        {|{"model":{"providerID":"p","id":"m"},"audio":{"data":"aGk=","mime":"audio/wav"},"timestamps":"word","images":[]}|}
      "/api/experimental/generate/transcription"
  in
  check "transcription route live" (response.status = 200);
  let response =
    call
      ~body:
        {|{"model":{"providerID":"p","id":"m"},"audio":{"data":"aGk=","mime":"audio/wav"},"timestamps":"char"}|}
      "/api/experimental/generate/transcription"
  in
  check "timestamps enum 400" (response.status = 400);
  let response =
    call ~body:{|{"model":{"providerID":"p","id":"m"}}|}
      "/api/experimental/generate/transcription"
  in
  check "audio required 400" (response.status = 400);
  check "audio missing key" (contains response.body "audio");
  let response =
    call
      ~body:
        {|{"model":{"providerID":"p","id":"m"},"audio":{"data":"aGk=","mime":"audio/wav"},"images":{}}|}
      "/api/experimental/generate/transcription"
  in
  check "images array 400" (response.status = 400);
  let response =
    call ~body:{|{"model":{"providerID":"p","id":"m"},"text":"hello"}|}
      "/api/experimental/generate/speech"
  in
  check "speech route live" (response.status = 200 && response.body = "AUDIO");
  let response =
    call ~body:{|{"model":{"providerID":"p","id":"m"}}|}
      "/api/experimental/generate/speech"
  in
  check "speech text required 400" (response.status = 400)

(* ---------- 4. video resume on configure ---------- *)

let test_video_configure () =
  (* No database: configure skips polling silently, twice. *)
  let env = make_env () in
  Generate_ops.configure env;
  Generate_ops.configure env;
  (* With a database and no running jobs: polling starts and a
     second configure is idempotent. *)
  let dir = temp_dir "par212c-video" in
  let db =
    match Sqlite_store.open_store (Filename.concat dir "test.db") with
    | Ok db -> db
    | Error error -> failwith (Sqlite_store.error_to_string error)
  in
  let env =
    Generate_ops.make_env ~catalog
      ~credentials:(Credential.create_store ())
      ~getenv:(fun _ -> None) ~http:mock_http
      ~text_generate:(fun ~prompt ~model:_ -> Ok prompt)
      ~db ~directory:dir ()
  in
  Generate_ops.configure env;
  Generate_ops.configure env

let () =
  test_permission_list ();
  test_configured_shell ();
  test_quiet_cancel ();
  test_transcription ();
  test_pv ();
  test_video_configure ();
  print_endline "par212c ok"
