(* Feedback archive RPC semantics: feedback/save (and the
   rollouts.tar.gz attachment of feedback/upload).
   Upstream baseline openai/codex 52baeae, modules:
   - app-server/src/request_processors/feedback_processor.rs
     (feedback_save / feedback_upload / feedback_response
     sequencing, gates, error mapping)
   - app-server-protocol/src/protocol/v2/feedback.rs
     (FeedbackParams flatten into FeedbackUploadParams /
     FeedbackSaveParams; typed decode in codex_params)
   - feedback/src/archive.rs (atomic ZIP export: BudgetWriter,
     Limits, manifest, optional images/omissions)
   - feedback/src/rollout_archive.rs (tar.gz upload archive,
     retry-without-images, individual fallback)
   - feedback/src/lib.rs (FeedbackSnapshot::save_feedback /
     feedback_event / upload_tags / log_attachment,
     FeedbackAttachmentPath::read_attachment, constants)
   - feedback/src/daemon_logs.rs (updater log tails)
   No network step runs here (12h hard rule): upload sequencing
   decisions are transcribed in codex_appserver_oauth_feedback_remote_semantics Feedback; this module
   is the local archive container + RPC validation/response.
   Reuse note (iron rule): the CRC-32 + ZIP writer shape is
   carried from codex_processors' stored-ZIP writer (itself new
   write; ococ has no zip writer -- lib/http_server.ml only
   serves stored entries), upgraded to the upstream deflated
   method (stored DEFLATE blocks, valid RFC 1951 stream),
   budget accounting, manifest and no-clobber publication.
   Codex_json / Codex_rpc / Codex_appserver_turn_metadata_mcp_remote_semantics (SHA-256) reused
   in-directory. *)

module J = Codex_json
module R = Codex_rpc

(* ================= constants (feedback/src/lib.rs) ================= *)

let max_decoded_upload_bytes = 200 * 1024 * 1024
let max_event_bytes = 1024 * 1024
let max_archive_attachments = 128
let max_concurrent_uploads = 3
let rollout_content_type = "application/jsonl"
let rollout_images_filename = "rollout-images.db"
let rollout_image_omissions_filename = "omitted-rollout-images.txt"
let doctor_report_attachment_filename = "codex-doctor-report.json"
let codex_apps_tools_cache_attachment_filename = "codex-apps-tools-cache.json"
let codex_app_directory_cache_attachment_filename =
  "codex-app-directory-cache.json"

let guardian_message_board_attachment_filename =
  "guardian-message-board.json"

let windows_sandbox_log_attachment_filename = "windows-sandbox.log"
let feedback_thread_index_filename = "feedback-thread-index.json"
let rollouts_archive_filename = "rollouts.tar.gz"
let log_attachment_filename = "codex-logs.log"
let legacy_log_attachment_filename = "codex-logs-legacy.log"

type attachment = {
  filename : string;
  content_type : string option;
  buffer : string;
}

type attachment_path = { path : string; filename_override : string option }

type input = Owned of attachment | Path of attachment_path

type rollouts = {
  selected : attachment list;
  images : attachment option;
  omissions : attachment option;
}

let empty_rollouts = { selected = []; images = None; omissions = None }

type limits = { max_bytes : int; max_attachments : int }

let default_limits =
  { max_bytes = max_decoded_upload_bytes; max_attachments = 128 }

(* ================= CRC-32 (IEEE) ================= *)
(* Carried from codex_processors (see header reuse note). *)

let crc32_table =
  Array.init 256 (fun n ->
      let c = ref n in
      for _ = 1 to 8 do
        c :=
          if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1) else !c lsr 1
      done;
      !c)

let crc32 data =
  let crc = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
      crc := crc32_table.((!crc lxor Char.code ch) land 0xFF) lxor (!crc lsr 8))
    data;
  !crc lxor 0xFFFFFFFF

(* ================= report.json (feedback_event) ================= *)

let display_classification = function
  | "bug" -> "Bug"
  | "bad_result" -> "Bad result"
  | "good_result" -> "Good result"
  | "safety_check" -> "Safety check"
  | _ -> "Other"

let feedback_level = function
  | "bug" | "bad_result" | "safety_check" -> "error"
  | _ -> "info"

(* upload_tags: reserved keys win; client tags then snapshot
   tags fill vacant keys only (BTreeMap: sorted output).  The
   reason preview is 200 chars, CR/LF flattened to spaces. *)
let upload_tags ~thread_id ~classification ~cli_version ~session_source
    ~reason ~client_tags ~snapshot_tags =
  let tags = ref [] in
  let insert key value =
    tags := (key, value) :: List.remove_assoc key !tags
  in
  let insert_vacant key value =
    if not (List.mem_assoc key !tags) then tags := (key, value) :: !tags
  in
  insert "thread_id" thread_id;
  insert "classification" classification;
  insert "cli_version" cli_version;
  (match session_source with
  | Some source -> insert "session_source" source
  | None -> ());
  (match reason with
  | Some reason ->
      let preview =
        let buf = Buffer.create 200 in
        let count = ref 0 in
        String.iter
          (fun c ->
            if !count < 200 then begin
              (* chars, not bytes: count scalar starts *)
              if Char.code c land 0xC0 <> 0x80 then incr count;
              Buffer.add_char buf
                (if c = '\r' || c = '\n' then ' ' else c)
            end)
          reason;
        Buffer.contents buf
      in
      insert "reason" preview
  | None -> ());
  let reserved =
    [ "thread_id"; "classification"; "cli_version"; "session_source"; "reason" ]
  in
  List.iter
    (fun (k, v) -> if not (List.mem k reserved) then insert_vacant k v)
    client_tags;
  List.iter
    (fun (k, v) -> if not (List.mem k reserved) then insert_vacant k v)
    snapshot_tags;
  List.sort (fun (a, _) (b, _) -> String.compare a b) !tags

(* sentry::protocol::Event serialization shape (the fields
   feedback_event sets; event_id is a fresh UUID upstream, the
   caller supplies it).  A custom feedback_title tag sets the
   title and pins fingerprint = [event_id] so shared titles do
   not merge reports. *)
let feedback_event_json ~event_id ~thread_id ~classification ~reason ~tags =
  let custom_title =
    match List.assoc_opt "feedback_title" tags with
    | Some title ->
        let trimmed =
          let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
          let n = String.length title in
          let i = ref 0 and j = ref (n - 1) in
          while !i < n && is_space title.[!i] do
            incr i
          done;
          while !j >= !i && is_space title.[!j] do
            decr j
          done;
          if !j < !i then "" else String.sub title !i (!j - !i + 1)
        in
        if trimmed = "" then None else Some trimmed
    | None -> None
  in
  let title =
    match custom_title with
    | Some title -> title
    | None ->
        Printf.sprintf "[%s]: Codex session %s"
          (display_classification classification)
          thread_id
  in
  let fields =
    [
      ("event_id", J.String event_id);
      ("level", J.String (feedback_level classification));
      ("message", J.String title);
      ( "tags",
        J.Object (List.map (fun (k, v) -> (k, J.String v)) tags) );
    ]
  in
  let fields =
    match custom_title with
    | Some _ -> fields @ [ ("fingerprint", J.Array [ J.String event_id ]) ]
    | None -> fields
  in
  let fields =
    match reason with
    | Some reason ->
        fields
        @ [
            ( "exception",
              J.Object
                [
                  ( "values",
                    J.Array
                      [
                        J.Object
                          [
                            ("type", J.String title);
                            ("value", J.String reason);
                          ];
                      ] );
                ] );
          ]
    | None -> fields
  in
  J.Object fields

let log_attachment ~logs_override ~snapshot_bytes =
  {
    filename = log_attachment_filename;
    content_type = Some "text/plain";
    buffer = Option.value logs_override ~default:snapshot_bytes;
  }

(* ================= read_attachment ================= *)
(* FeedbackAttachmentPath::read_attachment: whole regular file
   within the caller's remaining budget; oversized / non-regular
   files are skipped (Ok None, logged upstream), IO errors
   propagate.  Rollout .jsonl.zst decoding is the rollout
   track's codec (codex_appserver_turn_metadata_mcp_remote_semantics notes); plain files here. *)

let content_type_of_filename filename =
  let extension =
    match String.rindex_opt filename '.' with
    | Some i when i + 1 < String.length filename ->
        String.lowercase_ascii
          (String.sub filename (i + 1) (String.length filename - i - 1))
    | _ -> ""
  in
  match extension with
  | "jsonl" -> "text/plain"
  | "json" -> "application/json"
  | "log" | "txt" -> "text/plain"
  | "png" -> "image/png"
  | "jpg" | "jpeg" -> "image/jpeg"
  | "gif" -> "image/gif"
  | "webp" -> "image/webp"
  | "gz" -> "application/gzip"
  | "zip" -> "application/zip"
  | "db" | "sqlite" -> "application/vnd.sqlite3"
  | _ -> "application/octet-stream"

let basename path =
  let rec last_sep i =
    if i < 0 then -1
    else if path.[i] = '/' || path.[i] = '\\' then i
    else last_sep (i - 1)
  in
  let i = last_sep (String.length path - 1) in
  String.sub path (i + 1) (String.length path - i - 1)

let read_attachment (ap : attachment_path) ~max_bytes :
    (attachment option, string) result =
  match Unix.stat ap.path with
  | exception Unix.Unix_error (err, _, _) ->
      Error (Unix.error_message err)
  | stat ->
      if stat.Unix.st_kind <> Unix.S_REG then Ok None
      else if stat.Unix.st_size > max_bytes then Ok None
      else
        match open_in_bin ap.path with
        | exception Sys_error msg -> Error msg
        | ic ->
            let buffer =
              try
                let buf = Buffer.create (min stat.Unix.st_size 65536) in
                let chunk = Bytes.create 65536 in
                let rec loop () =
                  let n = input ic chunk 0 (Bytes.length chunk) in
                  if n > 0 then begin
                    Buffer.add_subbytes buf chunk 0 n;
                    if Buffer.length buf <= max_bytes then loop ()
                  end
                in
                loop ();
                close_in ic;
                Buffer.contents buf
              with exn ->
                close_in_noerr ic;
                raise exn
            in
            if String.length buffer > max_bytes then Ok None
            else
              let filename =
                match ap.filename_override with
                | Some name -> name
                | None ->
                    let name = basename ap.path in
                    if name = "" then "extra-log.log" else name
              in
              Ok
                (Some
                   {
                     filename;
                     content_type = Some (content_type_of_filename filename);
                     buffer;
                   })

(* daemon_logs.rs: at most two 256KiB updater tails; the
   .previous file is a fallback only when the current is
   missing/empty; symlinks and non-regular files rejected. *)
let daemon_log_attachments ~codex_home : attachment list =
  let directory = codex_home ^ "/app-server-daemon" in
  let max_log_bytes = 256 * 1024 in
  let names =
    [ "daemon-updater.stderr.log"; "app-server-updater.stderr.log" ]
  in
  List.concat_map
    (fun suffix ->
      let rec first = function
        | [] -> []
        | name :: rest -> (
            let filename = name ^ suffix in
            let path = directory ^ "/" ^ filename in
            match Unix.lstat path with
            | exception Unix.Unix_error _ -> first rest
            | stat ->
                if stat.Unix.st_kind <> Unix.S_REG then first rest
                else
                  match open_in_bin path with
                  | exception Sys_error _ -> first rest
                  | ic ->
                      let size = in_channel_length ic in
                      let start = max 0 (size - max_log_bytes) in
                      seek_in ic start;
                      let buffer =
                        really_input_string ic (size - start)
                      in
                      close_in ic;
                      if buffer = "" then first rest
                      else
                        [
                          {
                            filename;
                            content_type = Some "text/plain";
                            buffer;
                          };
                        ])
      in
      first names)
    [ ""; ".previous" ]

(* ================= archive::save planning ================= *)
(* Pure budget/manifest planning, archive.rs order: report.json,
   required attachments (caller chain + selected rollouts),
   optional images, optional omissions, manifest.json.
   BudgetWriter counts uncompressed bytes written (report +
   attachment buffers + manifest); ZIP framing is not counted. *)

type planned_entry = { entry_name : string; data : string }

type archive_plan = {
  entries : planned_entry list;
  manifest : J.t;
  warnings : string list;
}

type role = Required | Images | Omissions

let archive_limit_error = "feedback archive exceeds the uncompressed size limit"
let archive_count_error = "feedback archive exceeds the attachment count limit"

let plan_archive ~limits ~report ~(attachments : input list)
    ~(rollouts : rollouts) : (archive_plan, string) result =
  let remaining = ref limits.max_bytes in
  let manifest = ref [] in
  let entries = ref [] in
  let warnings = ref [] in
  let write_budgeted data =
    if String.length data > !remaining then Error archive_limit_error
    else begin
      remaining := !remaining - String.length data;
      Ok ()
    end
  in
  let manifest_json () =
    J.Array (List.rev !manifest)
  in
  let append (input : input) (role : role) : (bool, string) result =
    let optional = role <> Required in
    let index = List.length !manifest in
    if optional && index = limits.max_attachments then Ok false
    else if index >= limits.max_attachments then Error archive_count_error
    else
      let attachment_result =
        match input with
        | Owned attachment -> Ok attachment
        | Path ap -> (
            match read_attachment ap ~max_bytes:!remaining with
            | Error err ->
                Error
                  (Printf.sprintf "failed to read selected attachment %s: %s"
                     ap.path err)
            | Ok None ->
                Error
                  (Printf.sprintf
                     "selected attachment %s is missing, nonregular, or \
                      exceeds the remaining decoded size limit"
                     ap.path)
            | Ok (Some attachment) -> Ok attachment)
      in
      match attachment_result with
      | Error _ as err -> err
      | Ok attachment ->
          let base =
            let name = basename attachment.filename in
            if name = "" || name = "." || name = ".." then "attachment"
            else name
          in
          let entry = Printf.sprintf "attachments/%04d/%s" index base in
          let manifest_entry =
            let fields =
              [
                ("entry", J.String entry);
                ("filename", J.String attachment.filename);
                ( "contentType",
                  match attachment.content_type with
                  | Some ct -> J.String ct
                  | None -> J.Null );
              ]
            in
            let fields =
              if role = Images && rollouts.omissions <> None then
                fields
                @ [
                    ( "imageOmissions",
                      J.String "Some rollout images were omitted." );
                  ]
              else fields
            in
            J.Object fields
          in
          manifest := manifest_entry :: !manifest;
          if
            optional
            && String.length attachment.buffer
               + String.length (J.to_string (manifest_json ()))
               > !remaining
          then begin
            manifest := List.tl !manifest;
            Ok false
          end
          else
            match write_budgeted attachment.buffer with
            | Error _ as err -> err
            | Ok () ->
                entries :=
                  { entry_name = entry; data = attachment.buffer }
                  :: !entries;
                Ok true
  in
  match write_budgeted report with
  | Error _ as err -> err
  | Ok () ->
      entries := [ { entry_name = "report.json"; data = report } ];
      let required =
        attachments @ List.map (fun a -> Owned a) rollouts.selected
      in
      let rec append_required = function
        | [] -> Ok ()
        | input :: rest -> (
            match append input Required with
            | Ok _ -> append_required rest
            | Error _ as err -> err)
      in
      (match append_required required with
      | Error _ as err -> err
      | Ok () ->
          let omissions = ref rollouts.omissions in
          let images_step =
            match rollouts.images with
            | None -> Ok ()
            | Some images -> (
                match append (Owned images) Images with
                | Ok true -> Ok ()
                | Ok false ->
                    warnings :=
                      "feedback archive limit reached; omitting rollout \
                       images"
                      :: !warnings;
                    omissions :=
                      Some
                        {
                          filename = rollout_image_omissions_filename;
                          content_type = Some "text/plain";
                          buffer =
                            "All images omitted: feedback archive limit \
                             reached.";
                        };
                    Ok ()
                | Error _ as err -> err)
          in
          (match images_step with
          | Error _ as err -> err
          | Ok () ->
              let omissions_step =
                match !omissions with
                | None -> Ok ()
                | Some omissions -> (
                    match append (Owned omissions) Omissions with
                    | Ok _ -> Ok ()
                    | Error _ as err -> err)
              in
              (match omissions_step with
              | Error _ as err -> err
              | Ok () ->
                  let manifest = manifest_json () in
                  let manifest_text = J.to_string manifest in
                  (match write_budgeted manifest_text with
                  | Error _ as err -> err
                  | Ok () ->
                      Ok
                        {
                          entries =
                            List.rev !entries
                            @ [
                                {
                                  entry_name = "manifest.json";
                                  data = manifest_text;
                                };
                              ];
                          manifest;
                          warnings = List.rev !warnings;
                        }))))

(* ================= ZIP container ================= *)
(* zip::ZipWriter with SimpleFileOptions::default()
   .compression_method(Deflated).large_file(true): method 8,
   data descriptor-free local headers (sizes known up front in
   our writer; upstream streams with descriptors), ZIP64 extra
   fields only past 4GiB.  DEFLATE payload is stored blocks
   (RFC 1951 BTYPE=00), a valid deflate stream. *)

let deflate_stored data =
  let buf = Buffer.create (String.length data + 6) in
  let len = String.length data in
  let rec blocks offset =
    let chunk = min 65535 (len - offset) in
    let last = offset + chunk >= len in
    Buffer.add_char buf (if last then '\001' else '\000');
    Buffer.add_char buf (Char.chr (chunk land 0xFF));
    Buffer.add_char buf (Char.chr ((chunk lsr 8) land 0xFF));
    let nlen = chunk lxor 0xFFFF in
    Buffer.add_char buf (Char.chr (nlen land 0xFF));
    Buffer.add_char buf (Char.chr ((nlen lsr 8) land 0xFF));
    Buffer.add_substring buf data offset chunk;
    if not last then blocks (offset + chunk)
  in
  blocks 0;
  Buffer.contents buf

let zip_bytes (entries : planned_entry list) : string =
  let buf = Buffer.create 4096 in
  let put16 n =
    Buffer.add_char buf (Char.chr (n land 0xFF));
    Buffer.add_char buf (Char.chr ((n lsr 8) land 0xFF))
  in
  let put32 n =
    put16 (n land 0xFFFF);
    put16 ((n lsr 16) land 0xFFFF)
  in
  let central = ref [] in
  List.iter
    (fun entry ->
      let compressed = deflate_stored entry.data in
      let crc = crc32 entry.data in
      let offset = Buffer.length buf in
      central :=
        (entry.entry_name, crc, String.length compressed,
         String.length entry.data, offset)
        :: !central;
      put32 0x04034b50;
      put16 20 (* version needed: deflate *);
      put16 0x0800 (* UTF-8 filename flag, zip crate default *);
      put16 8 (* Deflated *);
      put16 0 (* mod time *);
      put16 0x21 (* mod date 1980-01-01 *);
      put32 crc;
      put32 (String.length compressed);
      put32 (String.length entry.data);
      put16 (String.length entry.entry_name);
      put16 0;
      Buffer.add_string buf entry.entry_name;
      Buffer.add_string buf compressed)
    entries;
  let central_start = Buffer.length buf in
  List.iter
    (fun (name, crc, compressed_size, size, offset) ->
      put32 0x02014b50;
      put16 20;
      put16 20;
      put16 0x0800;
      put16 8;
      put16 0;
      put16 0x21;
      put32 crc;
      put32 compressed_size;
      put32 size;
      put16 (String.length name);
      put16 0;
      put16 0;
      put16 0;
      put16 0;
      put32 0;
      put32 offset;
      Buffer.add_string buf name)
    (List.rev !central);
  let central_size = Buffer.length buf - central_start in
  put32 0x06054b50;
  put16 0;
  put16 0;
  put16 (List.length entries);
  put16 (List.length entries);
  put32 central_size;
  put32 central_start;
  put16 0;
  Buffer.contents buf

(* archive::save: absolute + not-exists + parent checks
   (wording verbatim), NamedTempFile in the parent directory,
   sync_all, persist_noclobber (atomic, never replaces);
   failures never publish a partial archive. *)
let save_archive ~path ~report ~attachments ~rollouts ~limits :
    (archive_plan, string) result =
  if not (String.length path > 0 && path.[0] = '/') then
    Error "feedback save path must be absolute"
  else if Sys.file_exists path then
    Error "feedback save path already exists"
  else
    let parent =
      match String.rindex_opt path '/' with
      | Some 0 -> "/"
      | Some i -> String.sub path 0 i
      | None -> ""
    in
    if parent = "" then Error "feedback save path has no parent"
    else
      match plan_archive ~limits ~report ~attachments ~rollouts with
      | Error _ as err -> err
      | Ok plan -> (
          let bytes = zip_bytes plan.entries in
          let temp_path =
            Filename.temp_file ~temp_dir:parent ".feedback-archive" ".tmp"
          in
          let cleanup () = try Sys.remove temp_path with _ -> () in
          match
            let oc = open_out_bin temp_path in
            output_string oc bytes;
            flush oc;
            Unix.fsync (Unix.descr_of_out_channel oc);
            close_out oc
          with
          | exception Sys_error msg ->
              cleanup ();
              Error msg
          | exception Unix.Unix_error (err, _, _) ->
              cleanup ();
              Error (Unix.error_message err)
          | () -> (
              (* persist_noclobber: link(2) fails if the target
                 appeared meanwhile, then drop the temp name *)
              match Unix.link temp_path path with
              | exception Unix.Unix_error (err, _, _) ->
                  cleanup ();
                  Error (Unix.error_message err)
              | () ->
                  cleanup ();
                  Ok plan))

(* FeedbackSnapshot::save_feedback: report event JSON with the
   1MiB event cap, then logs -> extra attachments -> diagnostics
   -> attachment paths, rollouts last (archive order). *)
let save_feedback ~path ~event_json ~include_logs ~logs_attachment
    ~diagnostics_text ~extra_attachments ~extra_attachment_paths ~rollouts :
    (archive_plan, string) result =
  let report = J.to_string event_json in
  if String.length report > max_event_bytes then
    Error "feedback event exceeds the size limit"
  else
    let attachments =
      (if include_logs then [ Owned logs_attachment ] else [])
      @ List.map (fun a -> Owned a) extra_attachments
      @ (match (include_logs, diagnostics_text) with
        | true, Some text ->
            [
              Owned
                {
                  filename = "codex-feedback-diagnostics.txt";
                  content_type = Some "text/plain";
                  buffer = text;
                };
            ]
        | _ -> [])
      @ List.map (fun ap -> Path ap) extra_attachment_paths
    in
    save_archive ~path ~report ~attachments ~rollouts
      ~limits:default_limits

(* ================= rollout_archive (upload) ================= *)
(* tar.gz of rollout attachments: GNU tar headers (mode 0600,
   mtime 0), gzip framing; filename safety/dedupe with the
   trusted-rollout custom-rollout-{index}.jsonl rename;
   envelope-size ensure; retry without optional images on
   FileTooLarge; individual-attachment fallback. *)

let tar_header ~name ~size =
  let header = Bytes.make 512 '\000' in
  let put offset text =
    Bytes.blit_string text 0 header offset
      (min (String.length text) (512 - offset))
  in
  let put_octal offset length value =
    let text = Printf.sprintf "%0*o" (length - 1) value in
    put offset text
  in
  put 0 name;
  put_octal 100 8 0o600;
  put_octal 108 8 0;
  put_octal 116 8 0;
  put_octal 124 12 size;
  put_octal 136 12 0;
  Bytes.fill header 148 8 ' ';
  Bytes.set header 156 '0';
  put 257 "ustar";
  Bytes.set header 263 '0';
  Bytes.set header 264 '0';
  let checksum =
    let sum = ref 0 in
    Bytes.iter (fun c -> sum := !sum + Char.code c) header;
    !sum
  in
  put_octal 148 7 checksum;
  Bytes.set header 155 ' ';
  Bytes.to_string header

let tar_bytes (files : (string * string) list) : string =
  let buf = Buffer.create 4096 in
  List.iter
    (fun (name, data) ->
      if String.length name > 100 then begin
        (* GNU longname entry *)
        Buffer.add_string buf
          (tar_header ~name:"././@LongLink" ~size:(String.length name + 1));
        Buffer.add_string buf name;
        Buffer.add_char buf '\000';
        let pad = (512 - ((String.length name + 1) mod 512)) mod 512 in
        Buffer.add_string buf (String.make pad '\000')
      end;
      Buffer.add_string buf
        (tar_header
           ~name:
             (if String.length name > 100 then
                String.sub name 0 100
              else name)
           ~size:(String.length data));
      Buffer.add_string buf data;
      let pad = (512 - (String.length data mod 512)) mod 512 in
      Buffer.add_string buf (String.make pad '\000'))
    files;
  Buffer.add_string buf (String.make 1024 '\000');
  Buffer.contents buf

let gzip_bytes data =
  let buf = Buffer.create (String.length data + 64) in
  Buffer.add_string buf "\031\139\008\000\000\000\000\000\000\255";
  Buffer.add_string buf (deflate_stored data);
  let crc = crc32 data in
  let put32 n =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((n lsr (8 * i)) land 0xFF))
    done
  in
  put32 crc;
  put32 (String.length data land 0xFFFFFFFF);
  Buffer.contents buf

type upload_archive_outcome =
  | Archive of attachment
  | No_rollouts
  | Individual_fallback of attachment list

(* append_rollout filename decision *)
let rollout_archive_filename ~taken (rollout : attachment) : string option =
  let invalid =
    rollout.filename = "" || rollout.filename = "."
    || rollout.filename = ".."
    || String.contains rollout.filename '/'
    || String.contains rollout.filename '\\'
    || String.contains rollout.filename ':'
    || List.mem rollout.filename taken
  in
  if not invalid then Some rollout.filename
  else if rollout.content_type <> Some rollout_content_type then None
  else
    let rec fresh index =
      let candidate = Printf.sprintf "custom-rollout-%d.jsonl" index in
      if List.mem candidate taken then fresh (index + 1) else candidate
    in
    Some (fresh (List.length taken))

let build_upload_archive ~paths ~(rollouts : attachment list) ~max_bytes :
    (attachment option, string) result =
  let taken = ref [] in
  let files = ref [] in
  let append (rollout : attachment) =
    if String.length rollout.buffer > max_bytes then
      (* logged upstream: rollout skipped: size limit exceeded *)
      ()
    else
      match rollout_archive_filename ~taken:!taken rollout with
      | None -> (* logged: invalid or duplicate archive filename *) ()
      | Some filename ->
          taken := filename :: !taken;
          files := (filename, rollout.buffer) :: !files
  in
  List.iter
    (fun ap ->
      match read_attachment ap ~max_bytes with
      | Ok (Some rollout) -> append rollout
      | Ok None -> ()
      | Error _ -> (* logged: failed to read rollout; skipping *) ())
    paths;
  List.iter append rollouts;
  if !files = [] then Ok None
  else
    let archive = gzip_bytes (tar_bytes (List.rev !files)) in
    if String.length archive > max_bytes then
      Error "compressed rollout archive exceeds the size limit"
    else
      (* envelope framing ensure: headers + item header with the
         length's decimal digits accounted *)
      let framing =
        String.length
          (Printf.sprintf
             "{\"type\":\"attachment\",\"filename\":\"%s\",\"content_type\":\
              \"application/gzip\",\"length\":}"
             rollouts_archive_filename)
        + 64
      in
      let digits =
        String.length (string_of_int (String.length archive))
      in
      if framing + String.length archive + digits > max_bytes then
        Error "rollout archive envelope exceeds the size limit"
      else
        Ok
          (Some
             {
               filename = rollouts_archive_filename;
               content_type = Some "application/gzip";
               buffer = archive;
             })

let upload_rollouts ~paths ~(rollouts : rollouts) ~max_bytes :
    upload_archive_outcome =
  let all =
    rollouts.selected
    @ Option.to_list rollouts.images
    @ Option.to_list rollouts.omissions
  in
  let first = build_upload_archive ~paths ~rollouts:all ~max_bytes in
  let result =
    match first with
    | Error _
      when rollouts.images <> None || rollouts.omissions <> None ->
        (* retry without optional images/omissions *)
        build_upload_archive ~paths ~rollouts:rollouts.selected ~max_bytes
    | other -> other
  in
  match result with
  | Ok (Some archive) -> Archive archive
  | Ok None -> No_rollouts
  | Error _ ->
      (* individual attachments: buffered first, then path reads
         (read failure is an error item upstream) *)
      let path_attachments =
        List.filter_map
          (fun ap ->
            match read_attachment ap ~max_bytes with
            | Ok attachment -> attachment
            | Error _ -> None)
          paths
      in
      Individual_fallback (all @ path_attachments)

(* ================= feedback/save RPC ================= *)
(* feedback_processor.rs::feedback_save + feedback_response
   gates that run before any collection: savePath absolute
   (invalid_request), AbsolutePathBuf conversion
   (invalid_request "invalid feedback savePath: {error}"),
   the shared 3-permit overload gate, thread-id parse
   (invalid_request "invalid thread id: {err}").  feedback/
   upload additionally checks feedback_enabled first
   (invalid_request "sending feedback is disabled by
   configuration"); feedback/save does NOT.  Collection
   failures inside save map to internal_error
   "failed to save feedback: {err:#}" (upload: "failed to
   upload feedback: {err:#}"). *)

let overload_error =
  {
    R.code = R.overloaded_error_code;
    message =
      "Three feedback uploads are already in progress; try again after one \
       finishes";
    data = None;
  }

let validate_save_path save_path : (string, R.error) result =
  if not (String.length save_path > 0 && save_path.[0] = '/') then
    Error
      (R.invalid_request "feedback savePath must be an absolute host path")
  else
    (* AbsolutePathBuf::from_absolute_path_checked via
       TryFrom<LegacyAppPathString>: ~ expansion, absolutize
       from root; the savedPath response is this normalized
       spelling (LegacyAppPathString::from_abs_path) *)
    Ok (Codex_params.absolutize save_path)

let validate_thread_id thread_id : (unit, R.error) result =
  match thread_id with
  | None -> Ok ()
  | Some thread_id -> (
      match Codex_params.uuid_error thread_id with
      | None -> Ok ()
      | Some err ->
          Error (R.invalid_request ("invalid thread id: " ^ err)))

let save_error err =
  R.internal_error ("failed to save feedback: " ^ err)

let upload_error err =
  R.internal_error ("failed to upload feedback: " ^ err)

(* Response shapes (v2/feedback.rs): FeedbackSaveResponse
   {savedPath, threadId, promptHash}; promptHash is the
   whitespace-normalized SHA-256 of the session base
   instructions from the rollout, null when absent. *)
let save_response_json ~saved_path ~thread_id ~prompt_hash =
  J.Object
    [
      ("savedPath", J.String saved_path);
      ("threadId", J.String thread_id);
      ( "promptHash",
        match prompt_hash with Some hash -> J.String hash | None -> J.Null );
    ]

let normalized_prompt_hash prompt =
  let normalized =
    prompt
    |> String.split_on_char '\n'
    |> List.concat_map (String.split_on_char ' ')
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\r')
    |> List.filter (fun word -> word <> "")
    |> String.concat " "
  in
  Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex normalized
