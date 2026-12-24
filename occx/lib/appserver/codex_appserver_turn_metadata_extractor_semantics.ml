(* Completeness deepening round 12 (overall round 11, appserver
   line): behavioral 1:1 transcription of the turn-metadata
   extractor / cache Partial modules that earlier rounds only
   noted generically (backend/long-tail notes):
   app-server-protocol turn_metadata_extractors/{mod,activity,
   agents,attachments,file_edits,images,mcp,native,pages,
   tool_cards} and app-server turn_metadata/{schema,reader,
   worker} (openai/codex 52baeae).  Ordered-fact derivation,
   decline (None) conditions, display-field-only tool cards,
   provider credits and resource occurrences, file-edit rename
   attribution, and the cache publish/page decisions; live
   rollout/SQLite/thread-store backends stay in COVERAGE.md.
   Overlap registered only: ococ lib/sqlite_store.ml overlaps in
   sqlite-child shape and lib/json.ml in JSON accessor shape; no
   ococ code linked or copied.  web_search.rs was deepened in an
   earlier round and is not repeated here. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server-protocol/src/turn_metadata_extractors/mod.rs", 50);
    ( "app-server-protocol/src/turn_metadata_extractors/activity.rs",
      71 );
    ("app-server-protocol/src/turn_metadata_extractors/agents.rs", 114);
    ( "app-server-protocol/src/turn_metadata_extractors/attachments.rs",
      55 );
    ( "app-server-protocol/src/turn_metadata_extractors/file_edits.rs",
      107 );
    ("app-server-protocol/src/turn_metadata_extractors/images.rs", 36);
    ("app-server-protocol/src/turn_metadata_extractors/mcp.rs", 372);
    ("app-server-protocol/src/turn_metadata_extractors/native.rs", 139);
    ("app-server-protocol/src/turn_metadata_extractors/pages.rs", 129);
    ( "app-server-protocol/src/turn_metadata_extractors/tool_cards.rs",
      321 );
    ("app-server/src/turn_metadata/schema.rs", 20);
    ("app-server/src/turn_metadata/reader.rs", 188);
    ("app-server/src/turn_metadata/worker.rs", 244);
  ]

(* ---------- shared helpers ---------- *)

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub needle s =
  let nn = String.length needle and ns = String.length s in
  let rec go i =
    i + nn <= ns && (String.sub s i nn = needle || go (i + 1))
  in
  nn = 0 || go 0

let lowercase s = String.lowercase_ascii s

let split_once_sub needle s =
  let nn = String.length needle and ns = String.length s in
  let rec go i =
    if i + nn > ns then None
    else if String.sub s i nn = needle then
      Some (String.sub s 0 i, String.sub s (i + nn) (ns - i - nn))
    else go (i + 1)
  in
  go 0

let rsplit_once_sub needle s =
  let nn = String.length needle and ns = String.length s in
  let rec go i =
    if i < 0 then None
    else if i + nn <= ns && String.sub s i nn = needle then
      Some (String.sub s 0 i, String.sub s (i + nn) (ns - i - nn))
    else go (i - 1)
  in
  go (ns - nn)

(* UTF-16 code units of a UTF-8 string (Desktop counts these). *)
let utf16_units s =
  let n = String.length s in
  let rec go i units =
    if i >= n then units
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1) (units + 1)
      else if c < 0xE0 then go (i + 2) (units + 1)
      else if c < 0xF0 then go (i + 3) (units + 1)
      else go (i + 4) (units + 2)
  in
  go 0 0

(* Byte index where the UTF-16 count first exceeds [limit]. *)
let utf16_truncate_at s limit =
  let n = String.length s in
  let rec go i units =
    if i >= n then n
    else
      let c = Char.code s.[i] in
      let len, add =
        if c < 0x80 then (1, 1)
        else if c < 0xE0 then (2, 1)
        else if c < 0xF0 then (3, 1)
        else (4, 2)
      in
      if units + add > limit then i else go (i + len) (units + add)
  in
  go 0 0

(* ---------- extractors/mod.rs ---------- *)

let format_tag = 4096

(* extract(): an empty item id declines the whole item; routing
   is by payload kind, everything else falls to activity, and a
   decline anywhere makes the turn unavailable (None), never a
   partial record list. *)
let extract_route ~item_id ~kind =
  if item_id = "" then None
  else
    Some
      (match kind with
       | "userMessage" -> `Attachments
       | "webSearch" -> `Web_search
       | "imageGeneration" -> `Images
       | "subAgentActivity" | "collabAgentToolCall" -> `Agents
       | "mcpToolCall" -> `Mcp
       | "dynamicToolCall" -> `Native_dynamic
       | _ -> `Activity)

(* ---------- activity.rs ---------- *)

(* Reasoning with an all-empty summary emits nothing; any
   non-empty section emits the Reasoning marker (raw content is
   never consulted). *)
let activity_reasoning summary =
  if List.for_all (fun s -> s = "") summary then `No_record
  else `Reasoning

(* A command is a marker unless a read/search/list action path
   touches a skill root: a .codex/.agents/plugins segment and a
   skills/skill.md segment (case-insensitive, either slash);
   unknown actions never decline. *)
let is_skill_path path =
  let parts =
    String.split_on_char '/'
      (String.map (fun c -> if c = '\\' then '/' else c) (trim path))
  in
  let has names =
    List.exists
      (fun part ->
        List.exists
          (fun name -> lowercase part = name)
          names)
      parts
  in
  has [ ".codex"; ".agents"; "plugins" ]
  && has [ "skills"; "skill.md" ]

let activity_command actions =
  let declines =
    List.exists
      (function
        | `Read (path, name) -> is_skill_path path || is_skill_path name
        | `Search path | `List_files path -> (
            match path with
            | Some p -> is_skill_path p
            | None -> false)
        | `Unknown -> false)
      actions
  in
  if declines then `Decline else `Command

(* Commentary: only a plain commentary-phase agent message with
   no moderation/delivery/questions/memory citation, no
   directive lines, no private-use marker, no dagger citation
   and no file-citation token; blank commentary emits nothing,
   anything else declines. *)
let activity_commentary ~phase ~text ~has_extras =
  let directive_line =
    List.exists
      (fun line ->
        let t = trim line in
        starts_with "::" t
        || (contains_sub "::" line
           && (contains_sub "{" line || contains_sub "[" line)))
      (String.split_on_char '\n' text)
  in
  if phase <> Some "commentary" || has_extras || directive_line
     || contains_sub "\xee\x80\x80" text
     || contains_sub "\xe2\x80\xa0L" text
     || contains_sub ":codex-file-citation" text
  then `Decline
  else if trim text = "" then `No_record
  else `Commentary

let activity_other = function
  | "sleep" -> `No_record
  | _ -> `Decline

(* ---------- agents.rs ---------- *)

(* Assignment preview: page-comment context is stripped to the
   request after "## My request:" (a second such heading
   declines); otherwise the last "## My request:" /
   "## My request for Codex:" tail wins.  The excerpt is at
   most 256 UTF-16 units at a character boundary; a truncated
   excerpt containing '[' or '<' declines (partial link or
   directive), as does an empty request. *)
let agent_preview prompt =
  let request =
    match split_once_sub "\n</page-comment-context>\n" prompt with
    | Some (_, tail) -> (
        match split_once_sub "## My request:\n" tail with
        | Some (_, request) ->
            if contains_sub "## My request" request then None
            else Some request
        | None -> None)
    | None ->
        let tail =
          match rsplit_once_sub "## My request:" prompt with
          | Some (_, tail) -> tail
          | None -> prompt
        in
        let tail =
          match rsplit_once_sub "## My request for Codex:" tail with
          | Some (_, tail) -> tail
          | None -> tail
        in
        Some tail
  in
  match request with
  | None -> None
  | Some request ->
      let request = trim request in
      if request = "" then None
      else
        let end_ = utf16_truncate_at request 256 in
        let excerpt = String.sub request 0 end_ in
        if
          end_ < String.length request
          && (contains_sub "[" excerpt || contains_sub "<" excerpt)
        then None
        else Some excerpt

(* Collaboration record: model is kept only for spawn_agent; an
   assignment exists only with receivers and a non-blank prompt;
   preview_deferred marks an assignment whose preview declined.
   Participants keep receiver order with their index and state;
   additional states follow sorted by thread id with no index. *)
let agent_assignment ~receiver_count ~prompt =
  match prompt with
  | Some p when receiver_count > 0 && trim p <> "" -> Some p
  | _ -> None

let agent_preview_deferred ~assignment ~preview =
  assignment <> None && preview = None

let agent_model_kept ~tool = tool = "spawnAgent"

let agent_participants ~receivers ~states =
  let indexed =
    List.mapi
      (fun i id ->
        ( id,
          Some i,
          List.find_map
            (fun (k, v) -> if k = id then Some v else None)
            states ))
      receivers
  in
  let additional =
    List.filter (fun (id, _) -> not (List.mem id receivers)) states
    |> List.sort (fun (a, _) (b, _) -> compare a b)
    |> List.map (fun (id, status) -> (id, None, Some status))
  in
  indexed @ additional

(* ---------- attachments.rs ---------- *)

type attachment_outcome =
  | Attach_record
  | Attach_skip
  | Attach_steer
  | Attach_steer_inline_image
  | Attach_decline

(* Summary (opening prompt): local images keep their path and
   original content index, everything else is skipped, audio
   declines.  Steer: inline rollout/data images become
   SteerInlineImage (image_ref filled later), other inputs ride
   whole; client_id is taken by the first emitted record only. *)
let attachment_decision ~kind ~in_summary ~inline_rollout_or_data =
  match kind with
  | "audio" | "localAudio" -> Attach_decline
  | "localImage" when in_summary -> Attach_record
  | _ when in_summary -> Attach_skip
  | "image" when inline_rollout_or_data -> Attach_steer_inline_image
  | _ -> Attach_steer

let is_data_url url =
  String.length url >= 5
  && lowercase (String.sub url 0 5) = "data:"

let client_id_taken ~already_taken ~emitted =
  emitted && not already_taken

(* ---------- images.rs ---------- *)

(* Generated image facts keep prompt presence, never pixels or
   the prompt: file_id only for file refs, image_ref filled
   later, and has_panorama_prompt from a case-insensitive
   360/equirectangular/panorama scan (None without a prompt). *)
let generated_image_file_id = function
  | `File id -> Some id
  | `Inline -> None

let has_panorama_prompt = function
  | None -> None
  | Some prompt ->
      let p = lowercase prompt in
      Some
        (contains_sub "360" p || contains_sub "equirectangular" p
        || contains_sub "panorama" p)

(* ---------- file_edits.rs ---------- *)

(* A patch record exists only for a completed file change with
   a non-empty id and changes; renamed_to only from an update
   move_path; counts start absent.  The budget is the payload
   size minus the record/item envelope overhead (saturating). *)
let file_patch_gate ~status ~item_id ~change_count =
  status = "completed" && item_id <> "" && change_count > 0

let file_patch_renamed_to = function
  | `Update_move path -> Some path
  | `Add | `Delete | `Update -> None

let file_patch_budget ~payload_bytes ~record_envelope_bytes
    ~item_envelope_bytes =
  let overhead =
    max 0 (record_envelope_bytes - item_envelope_bytes)
  in
  max 0 (payload_bytes - overhead)

type file_edit = {
  path : string;
  renamed_to : string option;
  added : int option;
  removed : int option;
}

(* finish(): counts are attached to the last occurrence of each
   destination, tracking origin through a single rename; a
   second rename of an already-renamed origin, a duplicate
   destination, an unmatched net edit, an origin mismatch, or
   leftover destinations all decline. *)
let file_edits_finish patches edits =
  let last = ref [] in
  let failed = ref false in
  List.iter
    (fun files ->
      List.iter
        (fun file ->
          if not !failed then
            let origin =
              match
                List.find_opt
                  (fun (dest, _) -> dest = file.path)
                  !last
              with
              | Some (_, origin) ->
                  last :=
                    List.filter
                      (fun (dest, _) -> dest <> file.path)
                      !last;
                  origin
              | None -> file.path
            in
            if file.renamed_to <> None && origin <> file.path then
              failed := true
            else
              let destination =
                match file.renamed_to with
                | Some d -> d
                | None -> file.path
              in
              if
                List.exists
                  (fun (dest, _) -> dest = destination)
                  !last
              then failed := true
              else last := (destination, origin) :: !last)
        files)
    patches;
  if !failed then None
  else
    let assigned = ref [] in
    let ok =
      List.for_all
        (fun edit ->
          let destination =
            match edit.renamed_to with
            | Some d -> d
            | None -> edit.path
          in
          match
            List.find_opt (fun (dest, _) -> dest = destination) !last
          with
          | Some (_, origin) when origin = edit.path ->
              last :=
                List.filter (fun (dest, _) -> dest <> destination) !last;
              assigned := (destination, edit.added, edit.removed) :: !assigned;
              true
          | _ -> false)
        edits
    in
    if ok && !last = [] then Some (List.rev !assigned) else None

(* ---------- native.rs ---------- *)

(* Dynamic calls are extracted only for the codex_app namespace
   or the two unnamespaced environment tools; success means
   completed status and success=true.  A present optional field
   must have its declared type; a missing one defaults. *)
let native_dynamic_gate ~namespace ~tool =
  namespace = Some "codex_app"
  || (namespace = None
     && (tool = "request_environment_input"
        || tool = "finalize_environment"))

let native_success ~status ~success =
  status = "completed" && success = Some true

(* Environment cards: review only on success with mode=review;
   setup keeps name/access, networkEnabled default false,
   repositories/secretNames required, networkDomains optional
   (missing vs null preserved). *)
let native_environment_card ~tool ~success ~mode =
  match tool with
  | "request_environment_input" ->
      if success && mode = Some "review" then Some `Environment_review
      else None
  | "finalize_environment" -> Some `Environment_setup
  | _ -> None

(* Created task (success only, first text block only): kind
   defaults codex; hostId only for codex when present and
   non-blank; threadId wins, else chatgpt needs a non-blank
   clientThreadId and codex a client-new-thread: prefixed one;
   any other kind declines. *)
let native_created_task ~success ~kind ~host_id_present ~host_id
    ~thread_id ~client_thread_id =
  if not success then None
  else
    let kind = match kind with Some k -> k | None -> "codex" in
    let nonblank = function
      | Some s when trim s <> "" -> Some (trim s)
      | _ -> None
    in
    let host =
      match kind with
      | "codex" when host_id_present -> (
          match nonblank host_id with
          | Some h -> `Host (Some h)
          | None -> `Decline)
      | "codex" | "chatgpt" -> `Host None
      | _ -> `Decline
    in
    match host with
    | `Decline -> None
    | `Host host ->
        let thread = nonblank thread_id in
        let client =
          if thread <> None then `Client None
          else if kind = "chatgpt" then
            match nonblank client_thread_id with
            | Some c -> `Client (Some c)
            | None -> `Decline
          else
            match client_thread_id with
            | Some c when starts_with "client-new-thread:" c ->
                `Client (Some c)
            | _ -> `Decline
        in
        (match client with
         | `Decline -> None
         | `Client client -> Some (kind, thread, client, host))

(* Automation update (success only): at most one JSON object
   among text blocks (a status sentence may precede it; two
   objects decline), args exactly {id, mode} with a non-blank
   id; view needs a null result, delete a matching mode,
   non-blank automationId, a deleteStatus string and a valid
   or null snapshot. *)
let native_automation_gate ~success ~object_blocks ~arg_count ~id =
  success && object_blocks <= 1 && arg_count = 2 && trim id <> ""

let native_automation_card ~mode ~result_is_null ~result_mode
    ~automation_id ~delete_status_is_string ~snapshot_valid =
  match mode with
  | "view" when result_is_null -> Some `Automation_view
  | "delete"
    when result_mode = Some "delete" && trim automation_id <> ""
         && delete_status_is_string && snapshot_valid ->
      Some `Automation_delete
  | _ -> None

(* ---------- tool_cards.rs (shared) ---------- *)

(* Result envelope precedence for Pages/Sites; a malformed
   first payload still wins over later envelopes. *)
let payload_envelope_keys =
  [
    "structuredContent";
    "structured_content";
    "result.structuredContent";
    "result.structured_content";
    "result";
  ]

let payload_of value =
  let result =
    match J.find "result" value with Some r -> r | None -> J.Null
  in
  let candidates =
    [
      J.find "structuredContent" value;
      J.find "structured_content" value;
      J.find "structuredContent" result;
      J.find "structured_content" result;
      Some result;
    ]
  in
  match
    List.find_map
      (function Some v when v <> J.Null -> Some v | _ -> None)
      candidates
  with
  | Some v -> v
  | None -> value

let card_label value =
  match value with
  | J.String s when trim s <> "" -> Some (trim s)
  | _ -> None

(* Drive detection: adjacent google+drive words, case-insensitive,
   split on non-alphanumerics. *)
let is_drive_name name =
  let words =
    let buf = Buffer.create 8 in
    let acc = ref [] in
    String.iter
      (fun c ->
        if
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
        then Buffer.add_char buf c
        else if Buffer.length buf > 0 then (
          acc := Buffer.contents buf :: !acc;
          Buffer.clear buf))
      name;
    if Buffer.length buf > 0 then acc := Buffer.contents buf :: !acc;
    List.rev !acc
  in
  let rec pairs = function
    | a :: (b :: _ as rest) ->
        (lowercase a = "google" && lowercase b = "drive")
        || pairs rest
    | _ -> false
  in
  pairs words

let drive_url_keys =
  [
    "documentUrl";
    "document_url";
    "fileUrl";
    "file_url";
    "presentationUrl";
    "presentation_url";
    "spreadsheetUrl";
    "spreadsheet_url";
    "display_url";
    "url";
    "webViewLink";
    "web_view_link";
  ]

(* Drive card from the outer structured result only: distinct
   web URLs in key order (first is the source), no URLs means
   NoCard, title from title/display_title/name/properties.title,
   mime from mimeType then mime_type. *)
let drive_urls result web_url_ok =
  List.fold_left
    (fun acc key ->
      match J.find key result with
      | Some (J.String url) when not (List.mem url acc) ->
          if web_url_ok url then acc @ [ url ] else acc
      | _ -> acc)
    [] drive_url_keys

let drive_title result =
  let properties =
    match J.find "properties" result with
    | Some p -> p
    | None -> J.Null
  in
  List.find_map card_label
    [
      (match J.find "title" result with Some v -> v | None -> J.Null);
      (match J.find "display_title" result with
       | Some v -> v
       | None -> J.Null);
      (match J.find "name" result with Some v -> v | None -> J.Null);
      (match J.find "title" properties with
       | Some v -> v
       | None -> J.Null);
    ]

(* Sites detection: codex_apps sites./sites_ tools, or a bundled
   /sites/ / connectors://sites/ resource URI. *)
let bundled_sites_uri_prefix =
  "/connector_20205bf7d4e99a89d7154bb849718324/implicit_link::connector_20205bf7d4e99a89d7154bb849718324/"

let is_site ~server ~tool ~uri =
  (server = "codex_apps"
  && (starts_with "sites." tool || starts_with "sites_" tool))
  ||
  match uri with
  | Some uri ->
      starts_with bundled_sites_uri_prefix uri
      || starts_with "/sites/" uri
      || starts_with "connectors://sites/" uri
  | None -> false

(* Site schedule: success with an automation object, non-blank
   id/title, and every next-run time a valid RFC3339 with 'T' at
   10, no lowercase z, no leap second; only the first time is
   kept, an empty list becomes absent. *)
let site_schedule_time_ok time rfc3339_ok =
  String.length time > 10 && time.[10] = 'T'
  && not (ends_with "z" time)
  && not (String.length time >= 19 && String.sub time 17 2 = "60")
  && rfc3339_ok time

let site_schedule_gate ~success ~automation_is_object ~id ~title =
  success && automation_is_object && trim id <> "" && trim title <> ""

(* Schedule suggestion: null clears, invalid leaves untouched;
   title 1..200, prompt 1..8000, schedule null or 1..1000
   UTF-16 units after trim; only title+schedule are kept. *)
let schedule_suggestion ~is_null ~title ~prompt ~schedule =
  if is_null then Some None
  else
    match (title, prompt) with
    | Some title, Some prompt ->
        let title = trim title and prompt = trim prompt in
        let schedule_ok =
          match schedule with
          | None -> true
          | Some s ->
              let n = utf16_units s in
              n >= 1 && n <= 1000
        in
        if
          utf16_units title >= 1 && utf16_units title <= 200
          && utf16_units prompt >= 1 && utf16_units prompt <= 8000
          && schedule_ok
        then Some (Some (title, schedule))
        else None
    | _ -> None

(* Site publication display fields only; URL fields must be web
   URLs when strings; error collapses to a boolean; has_mcp
   keeps missing/null/bool distinction; mcp_connection needs an
   object with null or non-empty plugin_id. *)
let site_display_fields =
  [
    "project_id";
    "id";
    "version_id";
    "type";
    "updated_at";
    "kind";
    "status";
    "slug";
    "title";
    "is_current";
    "is_async_publication";
    "has_mcp";
    "current_live_url";
    "current_preview_url";
    "deployment_url";
    "url";
    "error";
    "mcp_connection";
  ]

let site_error_flag error = error <> J.Null

let site_has_mcp value =
  match value with
  | None -> None
  | Some J.Null -> Some None
  | Some (J.Bool b) -> Some (Some b)
  | Some _ -> None

(* Browser surface: browserUse/computerUse kinds only (null
   source = no surface, anything else declines); history binds
   only on matching browser id and backend/provider pairing,
   and handoff or persistable screenshot declines; open tabs
   must all carry web URLs; title only without a surface or
   with a bound browser id. *)
let browser_surface_kind = function
  | Some "browserUse" -> `Browser_use
  | Some "computerUse" -> `Computer_use
  | None -> `None_surface
  | Some _ -> `Decline

let browser_history_binds ~browser_id ~history_browser_id ~backend
    ~provider =
  browser_id <> None && browser_id = history_browser_id
  &&
  match (backend, provider) with
  | Some "iab", Some "iab" -> true
  | Some "chrome", Some ("chrome" | "edge") -> true
  | _ -> false

let browser_title_kept ~has_surface ~browser_id =
  (not has_surface) || browser_id <> None

(* WebMCP calls: listTools only as webmcp_list_tools, invokeTool
   with a non-blank name; known fields must have their types,
   truncated flags must be exactly true; has_details from
   invoke inputJson or any outputJson.  A malformed call drops
   the whole list. *)
let web_mcp_call_kind ~kind ~name =
  match kind with
  | "listTools" when name = "webmcp_list_tools" -> Some `List_tools
  | "invokeTool" when trim name <> "" -> Some `Invoke_tool
  | _ -> None

let web_mcp_has_details ~invoke ~input_json_is_string
    ~output_json_is_string =
  (invoke && input_json_is_string) || output_json_is_string

(* ---------- pages.rs ---------- *)

(* Pages action: app action name (else tool) with chatgpt_space./
   chatgpt_space_/pages_ prefixes stripped, gated to pages/
   codex_apps servers with the pages connector (or no app) and
   a pages server, an app, or a stripped name; otherwise an
   implicit-link URI supplies the action. *)
let pages_action_name action =
  let prefixes = [ "chatgpt_space."; "chatgpt_space_"; "pages_" ] in
  match
    List.find_map
      (fun prefix ->
        if starts_with prefix action then
          Some
            (String.sub action (String.length prefix)
               (String.length action - String.length prefix))
        else None)
      prefixes
  with
  | Some name -> (name, true)
  | None -> (action, false)

let pages_action_gate ~server ~connector_id ~has_app ~stripped =
  (server = "pages" || server = "codex_apps")
  && ((not has_app) || connector_id = Some "connector_openai_pages")
  && (server = "pages" || has_app || stripped)

let pages_implicit_action uri =
  let prefix =
    "/connector_openai_pages/implicit_link::connector_openai_pages/"
  in
  if starts_with prefix uri then
    Some
      (String.sub uri (String.length prefix)
         (String.length uri - String.length prefix))
  else None

(* Page card activities by tool; unknown tools are NoCard.
   Titles follow confirmed operations in request order. *)
let page_activity = function
  | "create_space" | "create_page" | "create_canvas"
  | "create_presentation" | "create_spreadsheet" ->
      Some "created"
  | "move_page" | "edit_page" | "patch_page" -> Some "updated"
  | "read_page" | "read_page_changes" -> Some "read"
  | _ -> None

(* read_page: content page_id must equal the requested id; a
   metadata title fills a missing content title.
   read_page_changes: id match, numeric through_sequence,
   boolean truncated, resync_required absent-or-false; the
   title is dropped when truncated. *)
let page_read_gate ~requested_id ~content_id = requested_id = content_id

let page_changes_gate ~requested_id ~result_id ~through_is_number
    ~truncated ~resync_required =
  requested_id = result_id && through_is_number
  && (truncated = None || truncated = Some true
     || truncated = Some false)
  && (resync_required = None || resync_required = Some false)

(* edit/patch: with operation_results, rejected rows are
   skipped, any other non-applied status declines, at least one
   applied row is required, and the latest applied set_title
   wins; without results, a numeric new_sequence and the last
   set_title operation decide. *)
let page_edit_title_index ~results ~operations =
  match results with
  | Some rows ->
      let applied = ref false and latest = ref None in
      let ok =
        List.for_all
          (fun (index, status) ->
            if status = Some "rejected" then true
            else if status <> None && status <> Some "applied" then
              false
            else (
              applied := true;
              (match List.nth_opt operations index with
               | Some "set_title" ->
                   latest :=
                     (match !latest with
                      | Some prev -> Some (max prev index)
                      | None -> Some index)
               | _ -> ());
              true))
          rows
      in
      if ok && !applied then Some !latest else None
  | None ->
      let rec last i acc = function
        | [] -> acc
        | op :: rest ->
            last (i + 1) (if op = "set_title" then Some i else acc) rest
      in
      Some (last 0 None operations)

(* ---------- mcp.rs extractor ---------- *)

let resource_activities_key = "openai/resourceActivities"

(* Collect gate: non-blank server/tool, completed needs a result
   and no error, in-progress declines; failed calls still record
   with empty resources and empty provider credits. *)
let mcp_collect_gate ~server ~tool ~status ~has_result ~has_error =
  trim server <> "" && trim tool <> ""
  && not (status = "completed" && ((not has_result) || has_error))
  && status <> "inProgress"

(* Receipt unwrap: a codex_apps proxy envelope (content array,
   isError bool, meta, structuredContent) replaces content/
   structured and non-null meta; the mcp_tool_execution_error
   shape also marks error; failed status is always error.
   Declared activities and Sources always read the outer meta. *)
let mcp_receipt_unwrap ~server ~has_proxy_envelope ~inner_meta_null =
  server = "codex_apps" && has_proxy_envelope && not inner_meta_null

let mcp_receipt_error ~proxy_is_error ~execution_error_shape ~status =
  proxy_is_error || execution_error_shape || status = "failed"

(* Provider credits: only with a codex_apps connector and a
   declared tool source (error yields an empty list); version 1,
   at most 32 credits; icons survive only as at most 8 https
   icons with src at most 16384 bytes and light/dark/absent
   theme, otherwise the icon list is dropped whole. *)
let provider_credits_gate ~error ~has_connector ~has_source =
  if error then `Empty
  else if has_connector && has_source then `Parse
  else `Absent

let provider_credits_valid ~version ~count =
  version = 1 && count <= 32

let provider_icons_kept icons =
  List.length icons <= 8
  && List.for_all
       (fun (src, scheme, theme) ->
         String.length src <= 16384 && scheme = "https"
         && (theme = None || theme = Some "light"
            || theme = Some "dark"))
       icons

(* Resources: failed = empty; declared activities must be
   version 1 (any other declared shape declines); undeclared
   falls back to legacy extraction.  Every resource needs a
   non-blank id, non-empty activities and a web URL; activities
   are sorted and deduped, occurrence order preserved. *)
let mcp_resources_source ~status ~declared_version =
  if status = "failed" then `Empty
  else
    match declared_version with
    | Some 1 -> `Declared
    | Some _ -> `Decline
    | None -> `Legacy

let mcp_resource_valid ~id ~activity_count ~web_url_ok =
  trim id <> "" && activity_count > 0 && web_url_ok

let sort_dedup_activities activities =
  let sorted = List.sort compare activities in
  List.fold_right
    (fun a acc -> match acc with b :: _ when b = a -> acc | _ -> a :: acc)
    sorted []

(* Display: requires_full_item on error, citation inline
   resources, findata company pages, a UI uri, widget session
   ids, any result template, or a legacy uri that is neither
   rooted nor connectors://.  Stored uri prefers UI, then
   context, legacy, template, and drops the context uri itself;
   data: or credentialed URIs decline. *)
let mcp_requires_full_item ~error ~citation_inline ~findata_pages
    ~ui_uri ~widget_session ~template ~legacy_uri =
  error || citation_inline || findata_pages || ui_uri <> None
  || widget_session || template <> None
  ||
  match legacy_uri with
  | Some uri ->
      not (starts_with "/" uri) && not (starts_with "connectors://" uri)
  | None -> false

let mcp_stored_uri ~ui_uri ~context_uri ~legacy_uri ~template =
  let chosen =
    match ui_uri with
    | Some _ -> ui_uri
    | None -> (
        match context_uri with
        | Some _ -> context_uri
        | None -> (
            match legacy_uri with
            | Some _ -> legacy_uri
            | None -> template))
  in
  if chosen = context_uri && chosen <> None then None else chosen

let mcp_uri_unsafe ~scheme ~username ~has_password =
  scheme = "data" || username <> "" || has_password

(* Card routing precedence: full-item, site schedule, native
   codex_app tools, browser repls, Pages, then site/drive
   (both together declines), else NoCard.  A hosted
   cloud_asb create_thread without plugin/app also requires the
   full item. *)
let mcp_card_route ~requires_full_item ~site_schedule ~server ~tool
    ~pages_action ~is_site ~is_drive =
  if requires_full_item then `No_card
  else if site_schedule then `Site_schedule
  else if
    server = "codex_app"
    && List.mem tool
         [
           "create_thread";
           "automation_update";
           "request_environment_input";
           "finalize_environment";
         ]
  then `Native
  else if server = "node_repl" || server = "cua_repl" then `Browser
  else if pages_action then `Pages
  else if is_site && is_drive then `Decline
  else if is_site then `Site
  else if is_drive then `Drive
  else `No_card

let mcp_hosted_task_full_item ~server ~tool ~plugin_id ~has_app =
  server = "cloud_asb_thread_management" && tool = "create_thread"
  && plugin_id = None && not has_app

let site_schedule_route ~server ~connector_id ~action_name ~plugin_id
    ~tool =
  if server = "codex_apps" then
    connector_id = Some "connector_20205bf7d4e99a89d7154bb849718324"
    && action_name = Some "create_schedule"
  else
    plugin_id = Some "sites@openai-curated-remote"
    && (tool = "create_schedule" || tool = "sites_create_schedule")

(* web_url: http/https with a host and no credentials. *)
let web_url_ok ~scheme ~has_host ~username ~has_password =
  (scheme = "http" || scheme = "https") && has_host && username = ""
  && not has_password

(* Legacy resources: the comparable tool name keeps alphanumerics
   lowercased and collapses other runs to '-'; only notion-fetch
   (read), *notion-create-pages and *figma-create-new-file
   (created) extract, from the first matching JSON text block. *)
let legacy_comparable tool =
  let buf = Buffer.create (String.length tool) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
      then Buffer.add_char buf (Char.lowercase_ascii c)
      else if
        Buffer.length buf = 0
        || Buffer.nth buf (Buffer.length buf - 1) <> '-'
      then Buffer.add_char buf '-')
    (trim tool);
  Buffer.contents buf

let legacy_resource_kind tool =
  let name = legacy_comparable tool in
  if name = "notion-fetch" then Some "read"
  else if ends_with "notion-create-pages" name then Some "created"
  else if ends_with "figma-create-new-file" name then Some "created"
  else None

(* Figma title from 'File "<title>" created successfully[.]';
   a malformed message declines, an absent message is no title. *)
let figma_title message =
  match message with
  | None -> Some None
  | Some message -> (
      if not (starts_with "File \"" message) then None
      else
        let rest =
          String.sub message 6 (String.length message - 6)
        in
        match rsplit_once_sub "\" created successfully" rest with
        | Some (title, end_) when end_ = "" || end_ = "." ->
            let title = trim title in
            if title = "" then None else Some (Some title)
        | _ -> None)

(* ---------- turn_metadata/schema.rs ---------- *)

let cache_schema =
  "\n\
   DROP TABLE IF EXISTS facts;\n\
   DROP TABLE IF EXISTS turns;\n\
   CREATE TABLE turns (\n\
   \    id INTEGER PRIMARY KEY,\n\
   \    rollout TEXT NOT NULL, turn_id TEXT NOT NULL,\n\
   \    position INTEGER NOT NULL, final_agent_ordinal INTEGER,\n\
   \    UNIQUE(rollout,turn_id)\n\
   );\n\
   CREATE INDEX private_turns ON turns(rollout) WHERE position<0;\n\
   CREATE TABLE facts (\n\
   \    turn INTEGER NOT NULL REFERENCES turns(id) ON DELETE CASCADE,\n\
   \    ordinal INTEGER NOT NULL, fact_index INTEGER NOT NULL, item_id TEXT,\n\
   \    payload BLOB,\n\
   \    PRIMARY KEY(turn,ordinal,fact_index)\n\
   );\n\
   CREATE INDEX unsupported ON facts(turn) WHERE payload IS NULL;\n"

(* ---------- turn_metadata/reader.rs ---------- *)

let page_records = 128
let read_wait_ms = 50
let reader_turn_page_size = 16

(* Limit defaults to and clamps into 1..128. *)
let metadata_limit = function
  | None -> page_records
  | Some n -> max 1 (min page_records n)

(* Cursor scope: a Thread cursor only without a turn_id, a Turn
   cursor only for the same thread and turn; anything else
   (including unparseable) is the verbatim invalid-cursor error.
   A legacy Thread cursor without rollout defaults to the
   thread itself. *)
let metadata_cursor_decision ~cursor_kind ~turn_id_present
    ~same_thread ~same_turn =
  match cursor_kind with
  | `None -> Ok `From_start
  | `Thread when not turn_id_present -> Ok `Thread_cursor
  | `Turn when same_thread && same_turn -> Ok `Turn_cursor
  | _ -> Error "invalid metadata cursor for this listing"

let metadata_invalid_thread_error detail =
  Printf.sprintf "invalid thread id: %s" detail

let metadata_cursor_encode_error detail =
  Printf.sprintf "failed to encode metadata cursor: %s" detail

(* The reader opens only when some turn has a metadata source,
   bounded by one 50ms wait covering pool setup and checkout,
   and only over an initialized cache. *)
let metadata_reader_open ~any_source ~initialized ~within_wait =
  any_source && initialized && within_wait

(* Listing walks descending turns (archived included, 16 at a
   time); the after-key applies only to the anchored turn from
   the same rollout; turns without records are reported
   unavailable; a full page returns its cursor immediately. *)
let metadata_after_applies ~anchor_matches ~source_matches =
  anchor_matches && source_matches

(* Records page: facts after the key, final-agent ordinal
   excluded, any unsupported (NULL payload) fact makes the turn
   unavailable, limit+1 rows detect the next page, and the
   cursor is Thread-anchored when the turn has an anchor else
   Turn-scoped.  A matched turn with no facts is an empty page,
   not unavailable. *)
let metadata_records_decision ~has_source ~has_unsupported ~row_count
    ~limit ~has_anchor =
  if not has_source then `Unavailable
  else if has_unsupported then `Unavailable
  else if row_count > limit then
    if has_anchor then `Page_with_thread_cursor
    else `Page_with_turn_cursor
  else `Page

(* ---------- turn_metadata/worker.rs ---------- *)

let max_repeated_id_bytes = 256
let worker_channel_capacity = 32

(* The change channel reserves its last slot for history:
   file-edit (counts) changes are dropped when capacity is 1,
   other changes always try to send.  A non-local store or
   disabled metadata means no worker. *)
let worker_change_admitted ~is_file_edits ~capacity =
  (not is_file_edits) || capacity > 1

let worker_starts ~is_local_store ~metadata_enabled ~subscribed =
  is_local_store && metadata_enabled && subscribed

(* Continuity: an active turn continues only across a byte-exact
   range start; a gap discards it.  Only a completed turn whose
   completion position confirms count/prompt publishes; a save
   failure keeps the turn unpublished and uncontinued. *)
let worker_continues ~next_byte ~range_start = next_byte = range_start

let worker_publish_decision ~status ~position_confirmed =
  status = "completed" && position_confirmed

(* In-summary prompt: the first user message, or a first-item
   function-call output, before any prompt id is known; that
   output itself is filtered from extraction. *)
let worker_in_summary ~prompt_known ~kind ~count =
  (not prompt_known)
  && (kind = "userMessage"
     || (count = 1 && kind = "functionCallOutput"))

(* File changes become patches (counts reset until the final
   snapshot finishes them); an unrepresentable patch drops the
   active turn.  Command cwd is remembered for later patches. *)
let worker_counts_ready ~finish_ok = finish_ok

(* Repeated-id bound: turn/item/client ids over 256 bytes skip
   image references, and multi-fact records for an oversized
   item id decline; single-fact records still publish. *)
let worker_oversized_ids ~turn_id_len ~item_id_len ~client_id_len =
  turn_id_len > max_repeated_id_bytes
  || item_id_len > max_repeated_id_bytes
  ||
  match client_id_len with
  | Some n -> n > max_repeated_id_bytes
  | None -> false

let worker_records_kept ~fact_count ~item_id_len =
  fact_count <= 1 || item_id_len <= max_repeated_id_bytes

let worker_image_refs ~in_summary ~oversized =
  not (in_summary || oversized)

(* Image references land only on steer-inline-image and
   generated-image records at their index; other records are
   untouched. *)
let worker_ref_target = function
  | "steerInlineImage" | "generatedImage" -> true
  | _ -> false
