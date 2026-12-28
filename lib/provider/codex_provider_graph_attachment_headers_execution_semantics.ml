(* Completeness deepening round 53 (2026-12-25):
   agent-graph-store + attachment-store + http-headers-helper
   execution本体, semantic 1:1 at 52baeae.  Transcribes
   agent-graph-store/src whole (lib re-exports; types
   ThreadSpawnEdgeStatus open/closed snake_case; error
   InvalidRequest/Internal Display wordings; store trait:
   upsert replaces parent+status with child at most one
   persisted parent and discoverable before child metadata,
   set-status missing child successful no-op, children stable
   order with exact status filter or all, descendants
   breadth-first depth then thread id with the filter applied
   to every traversed edge; local LocalAgentGraphStore over
   StateRuntime: Debug debug_struct sqlite non-exhaustive,
   new stores the Arc, each op delegates to the matching
   state method -- children/descendants split filtered vs
   unfiltered state calls -- status identity-mapped onto
   DirectionalThreadSpawnEdgeStatus, every state failure
   mapped Internal with Display text, InvalidRequest never
   produced locally; ThreadId Uuid::parse_str spellings
   normalized to lowercase hyphenated Display binds) plus
   attachment-store/src/lib.rs whole (result/future aliases;
   PreparedImageInfo width/height u32 + sanitized color
   Rgb8/Rgba8/L8/La8/Other present only from the sanitizer;
   trait upload / upload_prepared_image default delegating
   to upload ignoring info / resolve / is_resolvable default
   true retaining provider-owned ids, false only on confirmed
   missing; UploadContent Image{file_name,tags,data} and
   ToolAudio{declared_mime_type,data} with data redacted in
   Debug; UploadRequest thread_id/ephemeral/content Debug;
   ResolveRequest file_id/tags/download_url_ttl contract --
   absent ttl omits file_url and may serve cached metadata,
   present ttl URL valid at least ttl after resolve;
   AttachmentMetadata all-Option default+skip-none serde,
   format_specific internally tagged kind=image|audio
   lowercase, ImageMetadata width/height u32, AudioMetadata
   duration_ms u64, Debug file_url redacted; UploadResult
   externally tagged Inline{bytes}/File{file_id} Debug bytes
   redacted; InlineAttachmentStore upload returns exact bytes
   for both contents, resolve always NotFound with backtick
   wording, is_resolvable inherited true; error kind
   NotFound/InvalidAttachment/Backend, new/kind/Display =
   message, no source) plus http-headers-helper/src/lib.rs
   whole (10s timeout, 64KiB cap; HelperProcess drop kills
   the Unix process group / Windows job then start_kill;
   executable_command re-export of background_command;
   shell_command sh -c vs COMSPEC-or-cmd.exe /Q /D /C with
   the command as one quoted raw arg; run: process_group(0)
   on Unix, stdin null, stdout piped, stderr null,
   kill_on_drop, Windows job create_without_breakaway before
   contained spawn with containment wording, spawn failure
   wording, Unix pid unavailable wording, stdout take
   unavailable wording, capped read of 64KiB+1 inside the
   timeout, oversize error before waiting for exit, exit
   status wording, timeout wording, errors never expose
   helper output; parse_headers: UTF-8 gate, str::trim
   Unicode whitespace, wire-order map entries so exact
   duplicates reach the case-insensitive duplicate check,
   trailing data rejected, HeaderName token validation,
   HeaderValue validation with sensitive marking, duplicate
   wording).  Process/socket/clock primitives are host
   callbacks with the same ordering.  Overlap registered
   only: shaping from Codex_agent_graph_model_ids,
   Codex_attachment_diagnostics_timing and the headers
   section of Codex_analytics_statsig_otel; nothing replaced.
   ococ overlap unchanged. *)

module Graph = Codex_agent_graph_model_ids
module Attach = Codex_attachment_diagnostics_timing
module Otel = Codex_analytics_statsig_otel
module J = Codex_json

let registry =
  [
    "graph lib reexports error local store types";
    "graph status open closed snake case serde";
    "graph error invalid internal display wordings";
    "graph upsert replaces parent and status";
    "graph child at most one persisted parent";
    "graph edge discoverable before child metadata";
    "graph set status missing child noop ok";
    "graph children stable order exact filter";
    "graph children no filter all statuses";
    "graph descendants breadth first depth then id";
    "graph descendants filter every traversed edge";
    "graph descendants duplicates preserved union all";
    "graph local debug sqlite non exhaustive";
    "graph local new stores state runtime arc";
    "graph local upsert delegates state status map";
    "graph local set status delegates state";
    "graph local children filtered state method";
    "graph local children unfiltered state method";
    "graph local descendants filtered state method";
    "graph local descendants unfiltered state method";
    "graph local failures internal display text";
    "graph local invalid request never produced";
    "graph thread id uuid spellings normalized";
    "attach prepared info dimensions sanitized color";
    "attach sanitized color variants five";
    "attach trait upload prepared delegates upload";
    "attach trait is resolvable default true";
    "attach is resolvable false confirmed missing only";
    "attach upload content image audio shapes";
    "attach upload content debug data redacted";
    "attach upload request debug fields";
    "attach resolve ttl absent omits file url";
    "attach resolve ttl present validity after resolve";
    "attach metadata option default skip none serde";
    "attach metadata strict decode dup type kind";
    "attach format specific tagged image audio lower";
    "attach image audio metadata u32 u64 fields";
    "attach metadata debug file url redacted";
    "attach upload result externally tagged serde";
    "attach upload result strict decode u8 bytes";
    "attach upload result debug bytes redacted";
    "attach inline upload exact bytes both contents";
    "attach inline resolve not found wording kind";
    "attach inline is resolvable inherited true";
    "attach error kind new display no source";
    "headers timeout 10s cap 64 kib constants";
    "headers drop kills group job then child";
    "headers executable command background reexport";
    "headers shell unix sh dash c";
    "headers shell windows comspec quoted raw arg";
    "headers run process group stdin stdout stderr";
    "headers run kill on drop containment order";
    "headers windows job create before spawn wording";
    "headers spawn failure wording no output";
    "headers unix pid unavailable wording";
    "headers stdout unavailable wording";
    "headers capped read cap plus one byte";
    "headers oversize before wait exit status";
    "headers exit status wording after read";
    "headers timeout wording whole read wait";
    "headers parse utf8 gate wording";
    "headers parse unicode trim object";
    "headers parse wire order exact duplicates";
    "headers parse trailing data rejected";
    "headers parse name token validation wording";
    "headers parse value validation sensitive mark";
    "headers parse duplicate case insensitive wording";
    "headers parse non object strings wording";
    "headers errors never expose helper output";
  ]

let registry_count = List.length registry

(* ---------- agent-graph-store executed ---------- *)

type graph_op =
  | Graph_upsert
  | Graph_set_status
  | Graph_children of bool (* filtered *)
  | Graph_descendants of bool

(* Local delegation: which state-runtime method each op calls. *)
let graph_state_method = function
  | Graph_upsert -> "upsert_thread_spawn_edge"
  | Graph_set_status -> "set_thread_spawn_edge_status"
  | Graph_children true -> "list_thread_spawn_children_with_status"
  | Graph_children false -> "list_thread_spawn_children"
  | Graph_descendants true -> "list_thread_spawn_descendants_with_status"
  | Graph_descendants false -> "list_thread_spawn_descendants"

(* Every state failure maps to Internal; InvalidRequest is
   never produced by the local implementation. *)
let graph_local_result = function
  | Ok value -> Ok value
  | Error message -> Error (Graph.Internal message)

(* Descendants over an edge list with a step budget: upstream
   UNION ALL has no visited set, so a persisted cycle does
   not terminate there either; the budget only bounds this
   transcription's checks. *)
let graph_descendants_bounded ~edges ~root ~status_filter ~budget =
  let children_of parent =
    edges
    |> List.filter (fun (child, p, status) ->
           ignore child;
           p = parent
           && (match status_filter with
               | None -> true
               | Some filter -> status = filter))
    |> List.map (fun (child, _, _) -> child)
    |> List.sort String.compare
  in
  let rec walk depth parents acc steps =
    if steps > budget then None
    else
      let next = List.concat_map children_of parents in
      match next with
      | [] ->
          Some
            (List.sort
               (fun (d1, c1) (d2, c2) ->
                 match compare d1 d2 with
                 | 0 -> String.compare c1 c2
                 | n -> n)
               acc
            |> List.map snd)
      | _ ->
          walk (depth + 1) next
            (List.map (fun c -> (depth, c)) next @ acc)
            (steps + 1)
  in
  walk 1 [ root ] [] 0

(* ---------- attachment-store executed ---------- *)

(* Trait defaults executed over a host store record. *)
type attach_store = {
  upload : Attach.upload_request -> (Attach.upload_result, Attach.attachment_error) result;
  resolve :
    Attach.resolve_request ->
    (Attach.attachment_metadata, Attach.attachment_error) result;
}

let attach_upload_prepared store request _info = store.upload request

let attach_is_resolvable_default _file_id = true

let attach_inline_store =
  { upload = Attach.inline_store_upload;
    resolve = Attach.inline_store_resolve }

(* Resolve contract verdict for a metadata reply. *)
let attach_resolve_contract_ok ~ttl_present metadata =
  if ttl_present then metadata.Attach.amd_file_url <> None
  else metadata.Attach.amd_file_url = None

(* ---------- http-headers-helper executed ---------- *)

type headers_run_input = {
  windows : bool;
  containment : (unit, string) result;
  spawn : (unit, string) result;
  pid_available : bool;
  stdout_available : bool;
  read_result : (int, string) result; (* bytes read under the cap+1 *)
  timed_out : bool;
  exit_success : bool;
  exit_status : string;
}

let headers_run_ok_input =
  {
    windows = false;
    containment = Ok ();
    spawn = Ok ();
    pid_available = true;
    stdout_available = true;
    read_result = Ok 2;
    timed_out = false;
    exit_success = true;
    exit_status = "exit status: 0";
  }

(* Returns (result, events).  Oversize is decided from the
   capped read before the wait, so it beats both a hanging
   process (timeout) and the exit status; the timeout wraps
   read+wait as one future. *)
let headers_run input =
  let events = ref [] in
  let log event = events := event :: !events in
  let finish result = (result, List.rev !events) in
  log "stdin_null_stdout_piped_stderr_null_kill_on_drop";
  let containment_step =
    if input.windows then begin
      log "job_create_without_breakaway";
      match input.containment with
      | Error message ->
          Error ("headers helper containment failed: " ^ message)
      | Ok () -> Ok ()
    end
    else begin
      log "process_group_0";
      Ok ()
    end
  in
  match containment_step with
  | Error _ as error -> finish error
  | Ok () -> begin
      log (if input.windows then "spawn_contained" else "spawn");
      match input.spawn with
      | Error message ->
          finish (Error ("headers helper failed to start: " ^ message))
      | Ok () ->
          if (not input.windows) && not input.pid_available then
            finish
              (Error "headers helper process id was unavailable")
          else if not input.stdout_available then
            finish (Error "headers helper stdout was unavailable")
          else begin
            log "read_capped_64kib_plus_1";
            match input.read_result with
            | Error _ as error -> finish error
            | Ok bytes ->
                if bytes > Otel.headers_helper_max_output_bytes then
                  finish (Error "headers helper output exceeds 64 KiB")
                else if input.timed_out then
                  finish
                    (Error "headers helper timed out after 10 seconds")
                else begin
                  log "wait_exit";
                  if input.exit_success then finish (Ok bytes)
                  else
                    finish
                      (Error
                         ("headers helper exited with status "
                          ^ input.exit_status))
                end
          end
    end

(* Drop: kill the whole tree first, then the child handle. *)
let headers_drop_events ~windows =
  [ (if windows then "job_terminate" else "kill_process_group");
    "child_start_kill" ]

(* ---------- production agreement ---------- *)

let production_agrees () =
  let store = Graph.memory_agent_graph_store () in
  let id n = Printf.sprintf "00000000-0000-0000-0000-%012d" n in
  Graph.edge_status_to_string Graph.Open = "open"
  && Graph.edge_status_of_string "closed" = Some Graph.Closed
  && Graph.edge_status_of_string "Open" = None
  && Graph.agent_graph_store_error_display
       (Graph.Invalid_request "bad")
     = "invalid agent graph store request: bad"
  && Graph.agent_graph_store_error_display (Graph.Internal "db")
     = "agent graph store internal error: db"
  && graph_state_method (Graph_children true)
     = "list_thread_spawn_children_with_status"
  && graph_state_method (Graph_descendants false)
     = "list_thread_spawn_descendants"
  && graph_local_result (Error "db gone")
     = Error (Graph.Internal "db gone")
  (* upsert replace + normalized ThreadId spellings *)
  && store.Graph.upsert_thread_spawn_edge ~parent:(id 1) ~child:(id 2)
       ~status:Graph.Open
     = Ok ()
  && store.Graph.upsert_thread_spawn_edge
       ~parent:(String.uppercase_ascii (id 3))
       ~child:("{" ^ String.uppercase_ascii (id 2) ^ "}")
       ~status:Graph.Closed
     = Ok ()
  && store.Graph.list_thread_spawn_children ~parent:(id 1)
       ~status_filter:None
     = Ok []
  && store.Graph.list_thread_spawn_children ~parent:(id 3)
       ~status_filter:(Some Graph.Closed)
     = Ok [ id 2 ]
  && store.Graph.set_thread_spawn_edge_status ~child:(id 99)
       ~status:Graph.Closed
     = Ok ()
  && graph_descendants_bounded
       ~edges:
         [ (id 21, id 20, Graph.Open); (id 22, id 20, Graph.Open);
           (id 24, id 21, Graph.Open); (id 23, id 22, Graph.Closed);
           (id 25, id 20, Graph.Closed);
           (id 26, id 25, Graph.Closed) ]
       ~root:(id 20) ~status_filter:(Some Graph.Open) ~budget:16
     = Some [ id 21; id 22; id 24 ]
  && graph_descendants_bounded
       ~edges:
         [ (id 21, id 20, Graph.Open); (id 22, id 20, Graph.Open);
           (id 24, id 21, Graph.Open); (id 23, id 22, Graph.Closed);
           (id 25, id 20, Graph.Closed);
           (id 26, id 25, Graph.Closed) ]
       ~root:(id 20) ~status_filter:None ~budget:16
     = Some [ id 21; id 22; id 25; id 23; id 24; id 26 ]
  (* attachment defaults, inline store, strict serde, debug *)
  && attach_is_resolvable_default "provider-id"
  && Attach.attachment_is_resolvable_decision `Confirmed_missing
     = false
  && attach_upload_prepared attach_inline_store
       { Attach.ur_thread_id = "t"; ur_ephemeral = false;
         ur_content =
           Attach.Upload_tool_audio
             { declared_mime_type = "audio/wav"; data = "RIFF" } }
       { Attach.pii_width = 1; pii_height = 1;
         pii_sanitized_color = Some Attach.Color_rgba8 }
     = Ok (Attach.Upload_inline "RIFF")
  && (match
        attach_inline_store.resolve
          { Attach.rr_file_id = "file_123"; rr_tags = [];
            rr_download_url_ttl_ms = None }
      with
     | Error e ->
         e.Attach.ae_kind = Attach.Attachment_not_found
         && e.Attach.ae_message
            = "attachment `file_123` was not found"
     | Ok _ -> false)
  && Attach.attachment_metadata_of_json
       (J.obj [ ("size_bytes", J.Num "18446744073709551615") ])
     = Some
         { Attach.attachment_metadata_default with
           amd_size_bytes = Some (-1L) }
  && Attach.attachment_metadata_of_json
       (J.obj [ ("size_bytes", J.Num "-1") ])
     = None
  && Attach.attachment_metadata_of_json
       (J.obj [ ("file_name", J.str "a"); ("file_name", J.str "b") ])
     = None
  && Attach.attachment_metadata_of_json
       (J.obj
          [ ( "format_specific",
              J.obj [ ("kind", J.str "video") ] ) ])
     = None
  && Attach.attachment_metadata_of_json
       (J.obj [ ("unknown", J.int 1); ("digest", J.null) ])
     = Some Attach.attachment_metadata_default
  && Attach.upload_result_of_json
       (J.obj
          [ ( "Inline",
              J.obj [ ("bytes", J.arr [ J.int 0; J.int 255 ]) ] ) ])
     = Some (Attach.Upload_inline "\000\255")
  && Attach.upload_result_of_json
       (J.obj
          [ ( "Inline",
              J.obj [ ("bytes", J.arr [ J.int 256 ]) ] ) ])
     = None
  && Attach.upload_result_of_json
       (J.obj [ ("File", J.obj [ ("file_id", J.str "f1") ]);
                ("Inline", J.obj [ ("bytes", J.arr []) ]) ])
     = None
  && Attach.upload_content_debug
       (Attach.Upload_image
          { file_name = Some "a\"b.png"; tags = []; data = "secret" })
     = "Image { file_name: Some(\"a\\\"b.png\"), tags: {}, data: \
        \"<redacted>\" }"
  && Attach.attachment_metadata_debug
       { Attach.attachment_metadata_default with
         amd_format_specific =
           Some
             (Attach.Format_image
                { im_width = Some 3; im_height = None });
         amd_file_url = Some "https://x/?signed=secret" }
     = "AttachmentMetadata { file_name: None, digest: None, \
        size_bytes: None, mime_type: None, format_specific: \
        Some(Image(ImageMetadata { width: Some(3), height: None })), \
        file_url: Some(\"<redacted>\") }"
  && attach_resolve_contract_ok ~ttl_present:false
       Attach.attachment_metadata_default
  && not
       (attach_resolve_contract_ok ~ttl_present:true
          Attach.attachment_metadata_default)
  (* headers helper run/parse ladders *)
  && Otel.headers_helper_timeout_ms = 10_000
  && Otel.headers_helper_max_output_bytes = 64 * 1024
  && Otel.headers_helper_shell_argv ~windows:false ~comspec:None
       ~command:"get-headers"
     = [ "sh"; "-c"; "get-headers" ]
  && Otel.headers_helper_shell_argv ~windows:true ~comspec:None
       ~command:"get-headers --x"
     = [ "cmd.exe"; "/Q"; "/D"; "/C"; "\"get-headers --x\"" ]
  && headers_run
       { headers_run_ok_input with
         read_result = Ok (64 * 1024 + 1);
         timed_out = true;
         exit_success = false }
     |> fst = Error "headers helper output exceeds 64 KiB"
  && Otel.headers_helper_run_decision ~spawn_error:None
       ~output_bytes:(64 * 1024 + 1) ~exit_success:false
       ~exit_status:"exit status: 1" ~elapsed_ms:20_000
     = Otel.Headers_helper_error "headers helper output exceeds 64 KiB"
  && headers_run
       { headers_run_ok_input with
         windows = true;
         containment = Error "job denied" }
     |> fst
     = Error "headers helper containment failed: job denied"
  && headers_run { headers_run_ok_input with pid_available = false }
     |> fst = Error "headers helper process id was unavailable"
  && headers_drop_events ~windows:false
     = [ "kill_process_group"; "child_start_kill" ]
  && Otel.headers_helper_parse
       "\xc2\xa0{\"Authorization\":\"secret\"}\xe3\x80\x80"
     = Otel.Headers_helper_ok [ ("Authorization", "secret") ]
  && Otel.headers_helper_parse
       "{\"Authorization\":\"secret\",\"Authorization\":\"secret\"}"
     = Otel.Headers_helper_error
         "headers helper returned duplicate header names"
  && Otel.headers_helper_parse "{\"bad name\":\"secret\"}"
     = Otel.Headers_helper_error
         "headers helper returned an invalid header name"
  && Otel.headers_helper_parse "[\"secret\"]"
     = Otel.Headers_helper_error
         "headers helper must output a JSON object of strings"
