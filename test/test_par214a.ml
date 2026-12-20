(* par214a: Meta Muse Video 2 (meta-video.ts + meta-video.test.ts)
   and Bedrock Converse audio/video lowering
   (bedrock-media.ts / bedrock-converse.test.ts), read as text only.
   Pure protocol layer plus Generate_ops over a mock transport:
   direct Meta, gateway-hosted meta-video (provider=opencode,
   package=meta/videos) and gateway-hosted xai-video. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("FAIL: " ^ name)

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let j text =
  match Json.parse text with
  | Ok json -> json
  | Error _ -> failwith ("bad json: " ^ text)

module V = Ai_media_jobs

(* ---------- provider package table ---------- *)

let () =
  check "meta/videos loadable"
    (Provider_packages.mem_all "@opencode/ai/providers/meta/videos");
  match Provider_packages.get "@opencode/ai/providers/meta/videos" with
  | Some spec ->
      check "meta/videos provider" (spec.provider = "meta");
      check "meta/videos api" (spec.api = "meta-video")
  | None -> check "meta/videos spec" false

(* catalog route: /videos suffix + loadable package keeps the
   gateway model (models-dev.ts route) *)
let () =
  let fixture =
    {|{"opencode":{"id":"opencode","name":"OpenCode","env":["OPENCODE_API_KEY"],"models":{"muse-video-2.0":{"id":"muse-video-2.0","type":"video","name":"Muse Video 2","release_date":"2026-06-01","modalities":{"input":["text"],"output":["video/mp4"]},"capabilities":{"tools":{"supported":false},"reasoning":{"supported":false}},"limit":{"context":1000,"output":100},"cost":{"text":{"input":{"price":0},"output":{"price":0}}},"api":{"meta-video":{"base_url":"https://opencode.test/inference/meta/v1","sdk":{"opencodeai":"@opencode/ai/providers/meta/videos"}}}}}}}|}
  in
  match Models_catalog.decode_catalog_text fixture with
  | Error error -> failwith (Json.error_to_string error)
  | Ok catalog -> (
      match catalog with
      | [ snapshot ] -> (
          match snapshot.models with
          | [ model ] ->
              (* the sole model's package becomes the provider
                 package; model.package is then None (modelInfo) *)
              check "catalog meta video provider package"
                (snapshot.provider.package
                = "@opencode/ai/providers/meta/videos");
              check "catalog meta video type" (model.type_ = "video");
              check "catalog meta video baseURL"
                (match snapshot.provider.settings with
                 | Some settings ->
                     Json.find "baseURL" settings
                     = Some
                         (Json.String
                            "https://opencode.test/inference/meta/v1")
                 | None -> false)
          | _ -> check "catalog meta video models" false)
      | _ -> check "catalog meta video snapshots" false)

(* ---------- meta-video body (meta-video.test.ts start) ---------- *)

let meta_options ?start_frame ?end_frame ?(references = []) ?duration
    ?aspect ?resolution ?sound ?native () =
  V.video_options ~provider:"meta" ~model:"muse-video-2.0"
    ~prompt:"@Image1 walks into @Image2 to the beat of @Audio1, moving like @Video1"
    ?start_frame ?end_frame ~references ?duration ?aspect ?resolution
    ?sound ?native ()

let () =
  let body =
    V.video_body
      (meta_options
         ~start_frame:
           (V.frame_url ~media_type:"image/png"
              "data:image/png;base64,AQID")
         ~references:
           [
             V.frame_url "https://example.test/bar.png";
             V.frame_ref ~media_type:"image/png" ~provider:"meta" "file-img";
             V.frame_url ~media_type:"video/mp4"
               "https://example.test/motion.mp4";
             V.frame_ref ~media_type:"video/mp4" ~provider:"meta"
               "video_prev";
             V.frame_url ~media_type:"audio/mpeg"
               "https://example.test/voice.mp3";
           ]
         ~duration:6. ~aspect:"9:16" ~resolution:"720p"
         ~native:
           (j
              {|{"previous_video":{"video_id":"video_before"},"safety_identifier":"user-1"}|})
         ())
  in
  match body with
  | Error e -> failwith ("meta body: " ^ e.message)
  | Ok body ->
      check "meta body exact"
        (body
        = j
            {|{"model":"muse-video-2.0","prompt":"@Image1 walks into @Image2 to the beat of @Audio1, moving like @Video1","reference_images":[{"image_url":"data:image/png;base64,AQID"},{"image_url":"https://example.test/bar.png"},{"file_id":"file-img"}],"reference_videos":[{"video_url":"https://example.test/motion.mp4"},{"video_id":"video_prev"}],"reference_audios":[{"audio_url":"https://example.test/voice.mp3"}],"duration":6,"ratio":"9:16","resolution":"720p","previous_video":{"video_id":"video_before"},"safety_identifier":"user-1"}|})

let () =
  (* end / sound=false rejected before sending, end first *)
  (match
     V.video_body
       (meta_options
          ~end_frame:(V.frame_url "https://example.test/last.png")
          ~sound:false ())
   with
   | Error e ->
       check "meta end tag" (e.tag = "Unsupported");
       check "meta end op" (e.operation = Some "video.end");
       check "meta end message"
         (e.message
         = "Meta Video has no last-frame input; describe the ending instead")
   | Ok _ -> check "meta end rejected" false);
  (match V.video_body (meta_options ~sound:false ()) with
   | Error e ->
       check "meta sound tag" (e.tag = "Unsupported");
       check "meta sound op" (e.operation = Some "video.sound");
       check "meta sound message"
         (e.message = "Meta Video always generates a soundtrack")
   | Ok _ -> check "meta sound rejected" false);
  (* sound=true and aspect=auto pass through; empty lists omitted *)
  (match V.video_body (meta_options ~sound:true ~aspect:"auto" ()) with
   | Ok body ->
       check "meta ratio auto" (Json.find "ratio" body = Some (Json.String "auto"));
       check "meta no reference_images"
         (Json.find "reference_images" body = None);
       check "meta no sound field" (Json.find "sound" body = None)
   | Error e -> failwith e.message);
  (* foreign ref / non-http url: InvalidRequest (mediaReference) *)
  (match
     V.video_body
       (meta_options
          ~references:
            [ V.frame_ref ~media_type:"image/png" ~provider:"xai" "file_1" ]
          ())
   with
   | Error e ->
       check "meta foreign tag" (e.tag = "InvalidRequest");
       check "meta foreign message"
         (e.message
         = "Meta Video accepts inline bytes, data URLs, http(s) URLs, and meta references; got xai:file_1")
   | Ok _ -> check "meta foreign rejected" false);
  (match
     V.video_body
       (meta_options
          ~references:[ V.frame_url "file:///tmp/clip.mp4" ] ())
   with
   | Error e ->
       check "meta file url tag" (e.tag = "InvalidRequest");
       check "meta file url message"
         (e.message
         = "Meta Video accepts inline bytes, data URLs, http(s) URLs, and meta references")
   | Ok _ -> check "meta file url rejected" false);
  (* meta refs: non-video_ video ref and audio ref are file_id;
     a bare video_ ref is a reference video *)
  (match
     V.video_body
       (meta_options
          ~references:
            [
              V.frame_ref ~media_type:"video/mp4" ~provider:"meta" "file-vid";
              V.frame_ref ~media_type:"audio/mpeg" ~provider:"meta"
                "file-aud";
              V.frame_ref ~provider:"meta" "video_bare";
            ]
          ())
   with
   | Ok body ->
       check "meta ref kinds"
         (Json.find "reference_videos" body
          = Some
              (j {|[{"file_id":"file-vid"},{"video_id":"video_bare"}]|})
         && Json.find "reference_audios" body
            = Some (j {|[{"file_id":"file-aud"}]|}))
   | Error e -> failwith e.message);
  (* native deep-merges over the common fields *)
  (match
     V.video_body
       (meta_options ~aspect:"9:16"
          ~native:(j {|{"ratio":"1:1","moderation":"low","extra":{"a":1}}|})
          ())
   with
   | Ok body ->
       check "meta native ratio wins"
         (Json.find "ratio" body = Some (Json.String "1:1"));
       check "meta native moderation"
         (Json.find "moderation" body = Some (Json.String "low"))
   | Error e -> failwith e.message)

(* ---------- meta status / result ---------- *)

let () =
  check "meta status queued"
    (V.video_status_of ~provider:"meta" "queued" = Some "running");
  check "meta status in_progress"
    (V.video_status_of ~provider:"meta" "in_progress" = Some "running");
  check "meta status completed"
    (V.video_status_of ~provider:"meta" "completed" = Some "completed");
  check "meta status failed"
    (V.video_status_of ~provider:"meta" "failed" = Some "failed");
  check "meta status unknown"
    (V.video_status_of ~provider:"meta" "warming_up" = None);
  check "meta status exact case"
    (V.video_status_of ~provider:"meta" "COMPLETED" = None);
  check "meta status no cancelled"
    (V.video_status_of ~provider:"meta" "cancelled" = None);
  check "meta name" (V.video_name "meta" = "Meta Video");
  (* ai_job_outcomes tables *)
  (match Ai_job_outcomes.meta_video_status (j {|{"id":"video_abc"}|}) with
   | Ai_job_outcomes.Invalid_output message ->
       check "meta outcomes missing status"
         (message = "Meta Video returned an invalid response")
   | _ -> check "meta outcomes missing status" false);
  (match
     Ai_job_outcomes.meta_video_status
       (j
          {|{"status":"failed","error":{"code":"content_policy_violation","message":"Blocked"}}|})
   with
   | Ai_job_outcomes.Failed tag ->
       check "meta outcomes failed tag" (tag = "ContentFilter")
   | _ -> check "meta outcomes failed" false)

let meta_result ?base_url doc =
  V.video_result_of ?base_url ~provider:"meta" ~id:"video_abc" (j doc)

let () =
  (* gateway job: no model/size/seconds, billing cost, 30-day expiry *)
  (match
     meta_result ~base_url:"https://opencode.test/inference/meta/v1"
       {|{"type":"video","id":"video_abc","object":"video","status":"completed","progress":100,"completed_at":1797478488,"usage":{"cost":0.32,"opencode":{"tier":"pay"},"is_byok":false}}|}
   with
   | Ok result ->
       check "meta gateway content url"
         (result.url
         = Some
             "https://opencode.test/inference/meta/v1/videos/video_abc/content");
       check "meta mime" (result.mime = "video/mp4");
       check "meta expires"
         (result.expires_at_ms
         = Some ((1797478488. +. (30. *. 24. *. 60. *. 60.)) *. 1000.));
       check "meta cost usage"
         (result.usage
         = Some (j {|{"cost":{"usd":0.32,"source":"provider"}}|}));
       check "meta gateway native"
         (result.native
         = Some
             (j
                {|{"meta":{"id":"video_abc","usage":{"cost":0.32,"opencode":{"tier":"pay"},"is_byok":false}}}|}))
   | Error e -> failwith e.message);
  (* metered seconds, size, string seconds; input_images 0 dropped *)
  (match
     meta_result ~base_url:"https://meta.test/v1"
       {|{"id":"video_abc","model":"muse-video-2.0","status":"completed","size":"720x1280","seconds":"6","usage":{"output_video_seconds":6,"input_video_seconds":5,"input_images":0}}|}
   with
   | Ok result ->
       check "meta width" (result.width = Some 720);
       check "meta height" (result.height = Some 1280);
       check "meta duration" (result.duration_seconds = Some 6.);
       check "meta no expiry without completed_at"
         (result.expires_at_ms = None);
       check "meta metered usage"
         (result.usage
         = Some
             (j
                {|{"video":{"input":{"seconds":5},"output":{"seconds":6}}}|}));
       check "meta native"
         (result.native
         = Some
             (j
                {|{"meta":{"id":"video_abc","model":"muse-video-2.0","size":"720x1280","seconds":6,"usage":{"output_video_seconds":6,"input_video_seconds":5,"input_images":0}}}|}))
   | Error e -> failwith e.message);
  (* positive input_images; malformed size/seconds dropped *)
  (match
     meta_result
       {|{"id":"video_abc","status":"completed","size":"720X1280","seconds":"soon","usage":{"input_images":3}}|}
   with
   | Ok result ->
       check "meta bad size" (result.width = None && result.height = None);
       check "meta bad seconds" (result.duration_seconds = None);
       check "meta image usage"
         (result.usage
         = Some (j {|{"image":{"input":{"images":3}}}|}));
       check "meta default base content url"
         (result.url
         = Some "https://api.meta.ai/v1/videos/video_abc/content")
   | Error e -> failwith e.message);
  (* zero/negative billing and non-object usage yield no usage *)
  (match
     meta_result
       {|{"id":"video_abc","status":"completed","usage":{"cost":-1,"input_video_seconds":0}}|}
   with
   | Ok result -> check "meta negative cost no usage" (result.usage = None)
   | Error e -> failwith e.message);
  (match
     meta_result {|{"id":"video_abc","status":"completed","usage":"nope"}|}
   with
   | Ok result ->
       check "meta lenient usage" (result.usage = None);
       check "meta lenient native usage"
         (result.native = Some (j {|{"meta":{"id":"video_abc"}}|}))
   | Error e -> failwith e.message);
  (* id is encodeURIComponent'd in the content path *)
  (match
     V.video_result_of ~base_url:"https://meta.test/v1/" ~provider:"meta"
       ~id:"video_a/b!c" (j {|{"status":"completed"}|})
   with
   | Ok result ->
       check "meta content id encoding"
         (result.url
         = Some "https://meta.test/v1/videos/video_a%2Fb!c/content")
   | Error e -> failwith e.message)

let () =
  let failed code message =
    meta_result
      (Printf.sprintf
         {|{"id":"video_abc","status":"failed","error":{"code":"%s","message":"%s"}}|}
         code message)
  in
  List.iter
    (fun (code, message, tag) ->
      match failed code message with
      | Error e ->
          check ("meta failed tag " ^ code) (e.tag = tag);
          check ("meta failed message " ^ code)
            (e.message
            = Printf.sprintf "Meta Video generation failed (%s): %s" code
                message)
      | Ok _ -> check ("meta failed " ^ code) false)
    [
      ("content_policy_violation", "Blocked", "ContentFilter");
      ("invalid_request", "Bad video", "InvalidRequest");
      ("service_overloaded", "Busy", "Provider");
    ];
  (match meta_result {|{"id":"video_abc","status":"failed"}|} with
   | Error e ->
       check "meta failed bare tag" (e.tag = "Provider");
       check "meta failed bare message"
         (e.message = "Meta Video generation failed")
   | Ok _ -> check "meta failed bare" false);
  (* running: JobIncomplete, error.message is the detail *)
  (match
     meta_result
       {|{"id":"video_abc","status":"in_progress","error":{"message":"still rendering"}}|}
   with
   | Error e ->
       check "meta running tag" (e.tag = "JobIncomplete");
       check "meta running detail"
         (e.message
         = "Meta Video generation video_abc has not finished; await it before reading the result: still rendering")
   | Ok _ -> check "meta running" false);
  (match meta_result {|{"id":"video_abc","status":"queued"}|} with
   | Error e ->
       check "meta queued message"
         (e.message
         = "Meta Video generation video_abc has not finished; await it before reading the result")
   | Ok _ -> check "meta queued" false);
  (* unknown / missing status *)
  (match meta_result {|{"id":"video_abc","status":"warming_up"}|} with
   | Error e ->
       check "meta unknown tag" (e.tag = "InvalidOutput");
       check "meta unknown message"
         (e.message
         = {|Meta Video reported an unknown job status: "warming_up"|})
   | Ok _ -> check "meta unknown" false);
  List.iter
    (fun doc ->
      match meta_result doc with
      | Error e ->
          check "meta missing status tag" (e.tag = "InvalidOutput");
          check "meta missing status message"
            (e.message = "Meta Video returned an invalid response")
      | Ok _ -> check "meta missing status" false)
    [
      {|{"id":"video_abc"}|};
      {|{"id":"video_abc","status":42}|};
      {|{"id":"video_abc","status":"completed","size":720}|};
      {|{"id":"video_abc","status":"completed","seconds":{}}|};
      {|{"id":"video_abc","status":"failed","error":"nope"}|};
      {|{"id":"video_abc","status":"completed","completed_at":"soon"}|};
    ];
  (* no cancel/delete endpoint *)
  (match V.video_cancel_spec ~provider:"meta" ~id:"video_abc" with
   | Error e ->
       check "meta cancel tag" (e.tag = "Unsupported");
       check "meta cancel op" (e.operation = Some "video.cancel");
       check "meta cancel message"
         (e.message
         = "meta/meta-video has no way to cancel a video generation")
   | Ok _ -> check "meta cancel unsupported" false);
  (match
     V.video_cancel_spec_host ~host:"opencode" ~provider:"meta" ~id:"video_abc"
   with
   | Error e ->
       check "meta gateway cancel message"
         (e.message
         = "opencode/meta-video has no way to cancel a video generation")
   | Ok _ -> check "meta gateway cancel unsupported" false)

(* ---------- Generate_ops over a mock transport ---------- *)

let model ?(package = None) ?(settings = None) ~provider ~id ~type_ () :
    Models_catalog.model_info =
  {
    id;
    model_id = id;
    provider_id = provider;
    canonical = None;
    type_;
    family = None;
    name = id;
    package;
    settings;
    headers = None;
    body = None;
    capabilities =
      {
        tools = true;
        input = [ "text"; "image" ];
        output = [ "text"; "image" ];
        temperature = None;
        reasoning_updates = None;
        tools_async = None;
        reasoning_block_binding = None;
        tools_freeform = None;
        tools_updates = [];
        system_updates = None;
      };
    variants = [];
    released = 0.;
    cost = [];
    status = "active";
    enabled = true;
    speed = None;
    promotion = None;
    limit_context = 0;
    limit_input = None;
    limit_output = 0;
  }

let snapshot provider models : Models_catalog.snapshot =
  {
    provider =
      {
        (Models_catalog.empty_provider provider) with
        package = "@opencode/ai/providers/" ^ provider;
      };
    models;
    environment = [];
  }

let requests = ref []
let responder = ref (fun _ -> (400, "{}"))

let mock_http (request : Provider_transport.request) =
  requests := request :: !requests;
  let status, body = !responder request in
  Ok ({ Provider_transport.status; headers = [] }, body)

let env_of catalog =
  Generate_ops.make_env ~catalog
    ~credentials:(Credential.create_store ())
    ~getenv:(fun _ -> None) ~http:mock_http
    ~text_generate:(fun ~prompt ~model:_ -> Ok prompt)
    ()

let payload provider id extra =
  j
    (Printf.sprintf {|{"model":{"providerID":"%s","id":"%s"}%s}|} provider id
       extra)

let last () = List.hd !requests
let method_of (request : Provider_transport.request) = request.method_

let auth_header request =
  match Provider_transport.auth_headers request with
  | Ok headers -> Provider_transport.header_value "authorization" headers
  | Error _ -> None

let gen_error_text = function
  | Server_media.Model_not_found { message; _ }
  | Server_media.Unsupported_model { message; _ }
  | Server_media.Invalid_request { message; _ }
  | Server_media.Provider_request { message; _ }
  | Server_media.Unavailable { message; _ }
  | Server_media.Video_not_found { message; _ } -> message

let created_id = function
  | Ok json -> (
      match Json.find "id" json with
      | Some (Json.String id) -> id
      | _ -> failwith "created id")
  | Error (error : Server_media.gen_error) ->
      failwith ("create: " ^ gen_error_text error)

let meta_catalog provider settings =
  [
    snapshot provider
      [
        model ~package:(Some "@opencode/ai/providers/meta/videos")
          ~settings:(Some (j settings)) ~provider ~id:"muse-video-2.0"
          ~type_:"video" ();
      ];
  ]

(* direct Meta: create -> get (completed) -> download -> cancel *)
let () =
  requests := [];
  responder :=
    (fun request ->
      if method_of request = "POST" then
        ( 200,
          {|{"type":"video","id":"video_abc","object":"video","model":"muse-video-2.0","status":"queued","progress":0}|}
        )
      else if contains request.url "/content" then (200, "\001\002\003")
      else
        ( 200,
          {|{"id":"video_abc","model":"muse-video-2.0","status":"completed","size":"720x1280","seconds":"6","completed_at":1797478488,"usage":{"output_video_seconds":6,"input_video_seconds":5,"input_images":0}}|}
        ));
  let env = env_of (meta_catalog "meta" {|{"apiKey":"meta-key"}|}) in
  let ops = Generate_ops.generate_ops env in
  let id =
    created_id
      (ops.video_create
         (payload "meta" "muse-video-2.0"
            {|,"prompt":"walk","start":{"data":"AQID","mime":"image/png"},"references":[{"url":"https://example.test/motion.mp4","mime":"video/mp4"},{"provider":"meta","id":"video_prev","mime":"video/mp4"}],"duration":6,"aspect":"9:16","resolution":"720p","native":{"safety_identifier":"user-1","extra":{"a":1}},"http":{"body":{"extra":{"b":2},"moderation":"low"}}|}))
  in
  check "meta create one call" (List.length !requests = 1);
  check "meta create url"
    ((last ()).url = "https://api.meta.ai/v1/videos");
  check "meta create method" (method_of (last ()) = "POST");
  check "meta create auth" (auth_header (last ()) = Some "Bearer meta-key");
  check "meta create body"
    (j (last ()).body
    = j
        {|{"model":"muse-video-2.0","prompt":"walk","reference_images":[{"image_url":"data:image/png;base64,AQID"}],"reference_videos":[{"video_url":"https://example.test/motion.mp4"},{"video_id":"video_prev"}],"duration":6,"ratio":"9:16","resolution":"720p","safety_identifier":"user-1","extra":{"a":1,"b":2},"moderation":"low"}|});
  (match ops.video_get id with
   | Ok job ->
       check "meta get url"
         ((last ()).url = "https://api.meta.ai/v1/videos/video_abc");
       check "meta get auth" (auth_header (last ()) = Some "Bearer meta-key");
       check "meta get status"
         (Json.find "status" job = Some (Json.String "completed"));
       (match Json.find "videos" job with
        | Some (Json.Array [ video ]) ->
            check "meta get content url"
              (Json.find "url" video
              = Some
                  (Json.String
                     "https://api.meta.ai/v1/videos/video_abc/content"));
            check "meta get width"
              (Json.find "width" video = Some (Json.Number "720"));
            check "meta get height"
              (Json.find "height" video = Some (Json.Number "1280"));
            check "meta get duration"
              (Json.find "durationSeconds" video = Some (Json.Number "6"));
            check "meta get expiresAt present"
              (Json.find "expiresAt" video <> None)
        | _ -> check "meta get videos" false);
       check "meta get usage"
         (Json.find "usage" job
         = Some
             (j
                {|{"video":{"input":{"seconds":5},"output":{"seconds":6}}}|}))
   | Error error ->
       failwith ("meta get: " ^ gen_error_text error));
  (match Generate_ops.video_download env id with
   | Ok (_info, bytes) ->
       check "meta download bytes" (bytes = "\001\002\003");
       check "meta download url"
         ((last ()).url
         = "https://api.meta.ai/v1/videos/video_abc/content");
       check "meta download carries key"
         (auth_header (last ()) = Some "Bearer meta-key")
   | Error error ->
       failwith ("meta download: " ^ gen_error_text error));
  let before = List.length !requests in
  (match Generate_ops.video_cancel env id with
   | Error (Server_media.Invalid_request { message; _ }) ->
       check "meta cancel ops message"
         (message
         = "meta/meta-video has no way to cancel a video generation")
   | _ -> check "meta cancel ops rejected" false);
  check "meta cancel sent nothing" (List.length !requests = before)

(* end/sound rejected before sending; unknown start status runs;
   status reads map queued/in_progress/failed/missing/unknown *)
let () =
  requests := [];
  responder :=
    (fun _ -> (200, {|{"id":"video_abc","status":"warming_up"}|}));
  let env = env_of (meta_catalog "meta" {|{"apiKey":"meta-key"}|}) in
  let ops = Generate_ops.generate_ops env in
  List.iter
    (fun extra ->
      match ops.video_create (payload "meta" "muse-video-2.0" extra) with
      | Error (Server_media.Invalid_request _) -> ()
      | _ -> check "meta preflight rejected" false)
    [
      {|,"prompt":"x","end":{"url":"https://example.test/last.png"}|};
      {|,"prompt":"x","sound":false|};
    ];
  check "meta preflight sent nothing" (!requests = []);
  (* start decode: missing id / non-string status is invalid *)
  List.iter
    (fun doc ->
      responder := (fun _ -> (200, doc));
      match
        ops.video_create (payload "meta" "muse-video-2.0" {|,"prompt":"x"|})
      with
      | Error (Server_media.Provider_request { message; _ }) ->
          check "meta start invalid message"
            (message = "Meta Video returned an invalid response")
      | _ -> check "meta start invalid rejected" false)
    [ {|{"status":"queued"}|}; {|{"id":"video_abc","status":42}|} ];
  responder :=
    (fun _ -> (200, {|{"id":"video_abc","status":"warming_up"}|}));
  let id =
    created_id
      (ops.video_create (payload "meta" "muse-video-2.0" {|,"prompt":"x"|}))
  in
  let get_with doc =
    responder := (fun _ -> (200, doc));
    ops.video_get id
  in
  (match get_with {|{"id":"video_abc","status":"in_progress"}|} with
   | Ok job ->
       check "meta get running"
         (Json.find "status" job = Some (Json.String "running"))
   | Error _ -> check "meta get running" false);
  (match
     get_with
       {|{"id":"video_abc","status":"failed","error":{"code":"content_policy_violation","message":"Blocked"}}|}
   with
   | Ok job ->
       check "meta get failed status"
         (Json.find "status" job = Some (Json.String "error"));
       check "meta get failed message"
         (Json.find "error" job
         = Some
             (Json.String
                "Meta Video generation failed (content_policy_violation): Blocked"))
   | Error _ -> check "meta get failed" false);
  (match get_with {|{"id":"video_abc"}|} with
   | Ok job ->
       check "meta get missing status message"
         (Json.find "error" job
         = Some (Json.String "Meta Video returned an invalid response"))
   | Error _ -> check "meta get missing status" false);
  (match get_with {|{"id":"video_abc","status":"warming_up"}|} with
   | Ok job ->
       check "meta get unknown message"
         (Json.find "error" job
         = Some
             (Json.String
                {|Meta Video reported an unknown job status: "warming_up"|}))
   | Error _ -> check "meta get unknown" false)

(* gateway-hosted meta-video: provider=opencode, package meta/videos *)
let () =
  requests := [];
  responder :=
    (fun request ->
      if method_of request = "POST" then
        (200, {|{"type":"video","id":"video_abc","object":"video","status":"queued"}|})
      else if contains request.url "/content" then (200, "\001\002\003")
      else
        ( 200,
          {|{"type":"video","id":"video_abc","object":"video","status":"completed","completed_at":1797478488,"usage":{"cost":0.32,"opencode":{"tier":"pay"},"is_byok":false}}|}
        ));
  let env =
    env_of
      (meta_catalog "opencode"
         {|{"apiKey":"zen","baseURL":"https://opencode.test/inference/meta/v1"}|})
  in
  let ops = Generate_ops.generate_ops env in
  let id =
    created_id
      (ops.video_create
         (payload "opencode" "muse-video-2.0" {|,"prompt":"x"|}))
  in
  check "gateway meta create url"
    ((last ()).url = "https://opencode.test/inference/meta/v1/videos");
  check "gateway meta auth" (auth_header (last ()) = Some "Bearer zen");
  check "gateway meta body model"
    (Json.find "model" (j (last ()).body)
    = Some (Json.String "muse-video-2.0"));
  (match ops.video_get id with
   | Ok job -> (
       check "gateway meta get url"
         ((last ()).url
         = "https://opencode.test/inference/meta/v1/videos/video_abc");
       match Json.find "videos" job with
       | Some (Json.Array [ video ]) ->
           check "gateway meta content url"
             (Json.find "url" video
             = Some
                 (Json.String
                    "https://opencode.test/inference/meta/v1/videos/video_abc/content"))
       | _ -> check "gateway meta videos" false)
   | Error error ->
       failwith ("gateway meta get: " ^ gen_error_text error));
  (match Generate_ops.video_download env id with
   | Ok (_info, bytes) ->
       check "gateway meta download bytes" (bytes = "\001\002\003");
       check "gateway meta download carries key"
         (auth_header (last ()) = Some "Bearer zen")
   | Error error ->
       failwith
         ("gateway meta download: " ^ gen_error_text error));
  (match Generate_ops.video_cancel env id with
   | Error (Server_media.Invalid_request { message; _ }) ->
       check "gateway meta cancel message"
         (message
         = "opencode/meta-video has no way to cancel a video generation")
   | _ -> check "gateway meta cancel rejected" false)

(* effective package falls back to the provider package when
   model.package is None (sole-model catalog shape) *)
let () =
  requests := [];
  responder :=
    (fun _ -> (200, {|{"id":"video_abc","status":"queued"}|}));
  let catalog =
    [
      {
        Models_catalog.provider =
          {
            (Models_catalog.empty_provider "opencode") with
            package = "@opencode/ai/providers/meta/videos";
            settings =
              Some
                (j
                   {|{"apiKey":"zen","baseURL":"https://opencode.test/inference/meta/v1"}|});
          };
        models =
          [
            model ~provider:"opencode" ~id:"muse-video-2.0" ~type_:"video"
              ();
          ];
        environment = [];
      };
    ]
  in
  let env = env_of catalog in
  let ops = Generate_ops.generate_ops env in
  ignore
    (created_id
       (ops.video_create
          (payload "opencode" "muse-video-2.0" {|,"prompt":"x"|})));
  check "provider-package meta create url"
    ((last ()).url = "https://opencode.test/inference/meta/v1/videos");
  check "provider-package meta auth"
    (auth_header (last ()) = Some "Bearer zen")

(* gateway-hosted xai-video: same protocol resolution, native.mode
   reroute and result width/height *)
let () =
  requests := [];
  responder :=
    (fun request ->
      if method_of request = "POST" then
        (200, {|{"request_id":"req-1","status":"pending"}|})
      else
        ( 200,
          {|{"status":"done","model":"grok-imagine-video-1.5","video":{"url":"https://cdn.test/out.mp4","duration":6,"width":720,"height":1280,"respect_moderation":true}}|}
        ));
  let catalog =
    [
      snapshot "opencode"
        [
          model
            ~package:(Some "@opencode/ai/providers/xai/videos")
            ~settings:
              (Some
                 (j
                    {|{"apiKey":"zen","baseURL":"https://opencode.test/inference/xai/v1"}|}))
            ~provider:"opencode" ~id:"grok-imagine-video-1.5" ~type_:"video"
            ();
        ];
    ]
  in
  let env = env_of catalog in
  let ops = Generate_ops.generate_ops env in
  let id =
    created_id
      (ops.video_create
         (payload "opencode" "grok-imagine-video-1.5"
            {|,"prompt":"x","native":{"mode":"edit","video":{"url":"https://example.test/in.mp4"}}|}))
  in
  check "gateway xai edit url"
    ((last ()).url
    = "https://opencode.test/inference/xai/v1/videos/edits");
  check "gateway xai body drops mode"
    (Json.find "mode" (j (last ()).body) = None);
  (match ops.video_get id with
   | Ok job -> (
       check "gateway xai get url"
         ((last ()).url
         = "https://opencode.test/inference/xai/v1/videos/req-1");
       match Json.find "videos" job with
       | Some (Json.Array [ video ]) ->
           check "gateway xai width"
             (Json.find "width" video = Some (Json.Number "720"));
           check "gateway xai height"
             (Json.find "height" video = Some (Json.Number "1280"))
       | _ -> check "gateway xai videos" false)
   | Error error ->
       failwith ("gateway xai get: " ^ gen_error_text error))

(* service path (kv + blobs): gateway meta job polls, downloads
   the content endpoint with the key, and settles completed *)
let () =
  requests := [];
  responder :=
    (fun request ->
      if method_of request = "POST" then
        (200, {|{"id":"video_abc","status":"queued"}|})
      else if contains request.url "/content" then (200, "METABYTES")
      else
        ( 200,
          {|{"id":"video_abc","status":"completed","size":"720x1280","seconds":6,"usage":{"cost":0.32}}|}
        ));
  let dir =
    let dir = Filename.temp_file "par214a" "" in
    Unix.unlink dir;
    Unix.mkdir dir 0o755;
    dir
  in
  let db =
    match Sqlite_store.open_store (Filename.concat dir "opencode.db") with
    | Ok db ->
        ignore (Sqlite_store.exec db "PRAGMA foreign_keys=OFF;");
        db
    | Error e -> failwith (Sqlite_store.error_to_string e)
  in
  let env =
    Generate_ops.make_env
      ~catalog:
        (meta_catalog "opencode"
           {|{"apiKey":"zen","baseURL":"https://opencode.test/inference/meta/v1"}|})
      ~credentials:(Credential.create_store ())
      ~getenv:(fun _ -> None) ~http:mock_http
      ~text_generate:(fun ~prompt ~model:_ -> Ok prompt)
      ~db ~blob_dir:(Filename.concat dir "blobs") ~directory:dir
      ~video_retry_delay_s:0. ()
  in
  let ops = Generate_ops.generate_ops env in
  let id =
    created_id
      (ops.video_create
         (payload "opencode" "muse-video-2.0"
            {|,"prompt":"x","name":"clip.mp4"|}))
  in
  let rec wait_completed n =
    match ops.video_get id with
    | Ok job when Json.find "status" job = Some (Json.String "completed") ->
        job
    | _ when n > 0 ->
        Thread.delay 0.02;
        Generate_ops.video_tick env;
        wait_completed (n - 1)
    | _ -> failwith "service meta job never completed"
  in
  let job = wait_completed 250 in
  check "service meta blobs"
    (contains (Json.to_string job) "\"blobs\"");
  check "service meta content fetched with key"
    (List.exists
       (fun request ->
         contains request.Provider_transport.url
           "https://opencode.test/inference/meta/v1/videos/video_abc/content"
         && auth_header request = Some "Bearer zen")
       !requests);
  (match Generate_ops.video_download env id with
   | Ok (_info, bytes) -> check "service meta blob bytes" (bytes = "METABYTES")
   | Error error ->
       failwith ("service meta download: " ^ gen_error_text error))

(* ---------- Bedrock Converse audio/video ---------- *)

module B = Provider_bedrock
module Media = Ai_core.Media

let media_part asset =
  Ai_core.Content_part.Media { asset; filename = None; native = None }

let text_part text = Ai_core.Content_part.Text text

let messages_json model messages =
  j
    (Provider_openai.json_to_string
       (Message.Array (B.lower_messages ~model messages)))

let content_of messages index =
  match messages with
  | Json.Array items -> (
      match List.nth_opt items index with
      | Some message -> Json.find "content" message
      | None -> None)
  | _ -> None

let assistant_calls ids =
  B.Assistant
    {
      text = "";
      reasoning = None;
      signature = None;
      redacted = None;
      tool_calls =
        List.map
          (fun id ->
            { Provider_openai.id; name = "read"; input = Message.Object []; native = None })
          ids;
    }

let tool_media id parts =
  B.Tool_result_content { id; content = parts; is_error = false }

let () =
  (* inline audio (x-wav -> wav) and text, user turn *)
  let messages =
    messages_json "mistral.voxtral-small-24b-2507"
      [
        B.User_content
          [
            media_part
              (Media.bytes ~media_type:"audio/x-wav" "\001\002\003");
            text_part "Compare the recordings.";
          ];
      ]
  in
  check "bedrock inline audio"
    (content_of messages 0
    = Some
        (j
           {|[{"audio":{"format":"wav","source":{"bytes":"AQID"}}},{"text":"Compare the recordings."}]|}));
  (* inline + S3 video, user turn *)
  let uri = "s3://example-bucket/clip.mov" in
  let messages =
    messages_json "us.amazon.nova-pro-v1:0"
      [
        B.User_content
          [
            text_part "Compare these clips.";
            media_part
              (Media.bytes ~media_type:"video/mp4" "\001\002\003");
            media_part (Media.url ~media_type:"video/quicktime" uri);
          ];
      ]
  in
  check "bedrock inline+s3 video"
    (content_of messages 0
    = Some
        (j
           {|[{"text":"Compare these clips."},{"video":{"format":"mp4","source":{"bytes":"AQID"}}},{"video":{"format":"mov","source":{"s3Location":{"uri":"s3://example-bucket/clip.mov"}}}}]|}))

let () =
  (* parallel tool audio: placeholders in place, media after all
     parallel results (bedrock-converse.test.ts Voxtral case) *)
  let uri = "s3://example-bucket/interview.wav" in
  let messages =
    messages_json "mistral.voxtral-small-24b-2507"
      [
        B.User_content
          [
            media_part
              (Media.bytes ~media_type:"audio/x-wav" "\001\002\003");
            text_part "Compare the recordings.";
          ];
        assistant_calls [ "readClip1"; "readClip2" ];
        tool_media "readClip1"
          [ media_part (Media.base64 "SUQz" "audio/mpeg") ];
        tool_media "readClip2"
          [
            text_part "Interview";
            media_part (Media.url ~media_type:"audio/wav" uri);
          ];
      ]
  in
  check "bedrock tool audio hoist"
    (content_of messages 2
    = Some
        (j
           {|[{"toolResult":{"toolUseId":"readClip1","content":[{"text":"Audio retrieved."}],"status":"success"}},{"toolResult":{"toolUseId":"readClip2","content":[{"text":"Interview"}],"status":"success"}},{"audio":{"format":"mp3","source":{"bytes":"SUQz"}}},{"audio":{"format":"wav","source":{"s3Location":{"uri":"s3://example-bucket/interview.wav"}}}}]|}));
  (* parallel tool video: Video retrieved. placeholder *)
  let uri = "s3://example-bucket/clip.mov" in
  let messages =
    messages_json "us.amazon.nova-pro-v1:0"
      [
        B.User "Compare these clips.";
        assistant_calls [ "clip"; "other" ];
        tool_media "clip"
          [
            text_part "Third clip";
            media_part (Media.base64 "BAUG" "video/3gpp");
          ];
        tool_media "other"
          [ media_part (Media.url ~media_type:"video/quicktime" uri) ];
      ]
  in
  check "bedrock tool video hoist"
    (content_of messages 2
    = Some
        (j
           {|[{"toolResult":{"toolUseId":"clip","content":[{"text":"Third clip"}],"status":"success"}},{"toolResult":{"toolUseId":"other","content":[{"text":"Video retrieved."}],"status":"success"}},{"video":{"format":"three_gp","source":{"bytes":"BAUG"}}},{"video":{"format":"mov","source":{"s3Location":{"uri":"s3://example-bucket/clip.mov"}}}}]|}))

let () =
  (* rejects: unsupported MIME, invalid base64, non-S3 URL. The
     lowering raises Failure with the original invalidRequest
     wording; Runner_routing.prepare / Runner_provider.prepare
     restore it as provider.invalid-request. *)
  let rejects =
    [
      ( Media.base64 "AQID" "audio/aiff",
        "Bedrock Converse does not support media type audio/aiff" );
      ( Media.base64 "not base64!" "audio/mpeg",
        "Bedrock Converse media data must be valid base64" );
      ( Media.url ~media_type:"audio/wav"
          "https://example.com/interview.wav",
        "Bedrock Converse requires inline media (bytes or base64); url sources must be materialized first"
      );
      ( Media.base64 "AQID" "video/x-msvideo",
        "Bedrock Converse does not support media type video/x-msvideo" );
      ( Media.base64 "not base64!" "video/mp4",
        "Bedrock Converse media data must be valid base64" );
      ( Media.url ~media_type:"video/mp4" "https://example.com/clip.mp4",
        "Bedrock Converse requires inline media (bytes or base64); url sources must be materialized first"
      );
      ( Media.base64 "AQID" "image/svg+xml",
        "Bedrock Converse does not support image media type image/svg+xml"
      );
    ]
  in
  List.iter
    (fun (asset, expected) ->
      match
        B.lower_messages ~model:"us.amazon.nova-pro-v1:0"
          [ B.User_content [ media_part asset ] ]
      with
      | _ -> check ("bedrock reject " ^ expected) false
      | exception Failure message ->
          check ("bedrock reject message: " ^ message) (message = expected))
    rejects

let () = print_endline "test_par214a ok"
