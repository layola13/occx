(* Token-activity palette, sub-agent status feed, remote
   connection status/version notices and agents-overview
   detail previews surface.  Upstream:
   analytics/activity_chart/palette.rs (8 residual
   declarations), app/agent_status_feed.rs (8),
   status/remote_connection.rs (7) and
   app/agents_overview_details.rs (7) non-test bodies at
   52baeae.  Host theme/terminal/hash effects are explicit
   inputs; bounds, wording and guard order follow upstream.
   ococ overlap: tui_message/mini status shapes registered
   only; palette and preview policy are codex surface. *)

(* Upstream declarations transcribed: EMPTY_CELL_GLYPH, ACTIVE_CELL_GLYPH, BAR_CELL_GLYPH,
   TokenActivityPalette, for_level, for_bar_level,
   theme_activity_style, activity_anchor_rgb,
   AGENT_STATUS_PREVIEW_LINES, AGENT_STATUS_PREVIEW_ITEMS,
   AGENT_STATUS_PREVIEW_GRAPHEMES, AGENT_STATUS_PREVIEW_INDENT,
   AgentStatusHistoryCell, AgentStatusThreadPreview, from_store,
   indent_preview_line, RemoteConnectionStatus, ServerVersionNotice,
   remote_connection_status_value, server_version_notice_for_tui,
   hash_identity_part, server_version_notice_key,
   pending_server_version_notice, preview_agent_message,
   preview_markdown, AgentsOverviewActivity, ReasoningPreview,
   track_agents_overview_activity, agents_overview_request_preview,
   request_preview *)

(* ---- analytics/activity_chart/palette.rs ---- *)

let empty_cell_glyph = "\xe2\x96\xa1"
let active_cell_glyph = "\xe2\x96\xa0"
let bar_cell_glyph = "\xe2\x96\x88"

type rgb = int * int * int

type token_activity_palette = {
  tap_styles : rgb option list; (* five levels *)
  tap_bar_style : rgb option;
  tap_uses_color : bool;
  tap_fallback_active : string;
}

let blend (r1, g1, b1) (r2, g2, b2) alpha =
  let mix a b =
    int_of_float
      (float_of_int a *. alpha
       +. float_of_int b *. (1.0 -. alpha)
       +. 0.5)
  in
  (mix r1 r2, mix g1 g2, mix b1 b2)

let is_light_bg (r, g, b) =
  (* host color::is_light decides; luminance stand-in *)
  (r * 299 + g * 587 + b * 114) / 1000 > 127

(* from_parts: missing fg/bg/anchor or Ansi16/Unknown
   falls back to dim-empty + theme active style with the
   filled/hollow glyph pair; otherwise a five-step blend
   (empty from fg, actives from the anchor) and a 0.78 bar. *)
let palette_from_parts ~default_fg ~default_bg ~color_level
    ~anchor ~fallback_active =
  let fallback =
    { tap_styles = [ None; None; None; None; None ];
      tap_bar_style = None; tap_uses_color = false;
      tap_fallback_active = fallback_active }
  in
  match (default_fg, default_bg, anchor) with
  | Some fg, Some bg, Some anchor
    when color_level <> "Ansi16" && color_level <> "Unknown" ->
      let empty_alpha = if is_light_bg bg then 0.18 else 0.14 in
      let alphas = [ empty_alpha; 0.22; 0.42; 0.68; 1.00 ] in
      let styles =
        List.mapi
          (fun index alpha ->
            Some
              (blend (if index = 0 then fg else anchor) bg alpha))
          alphas
      in
      { tap_styles = styles;
        tap_bar_style = Some (blend anchor bg 0.78);
        tap_uses_color = true;
        tap_fallback_active = fallback_active }
  | _ -> fallback

(* for_level clamps to 4 *)
let for_level palette level =
  List.nth palette.tap_styles (min level 4)

(* for_bar_level: level 0 is the empty style *)
let for_bar_level palette level =
  if level = 0 then for_level palette 0 else palette.tap_bar_style

(* glyph: non-Daily views are space/full-block; Daily
   truecolor uses one glyph and lets color carry intensity,
   low-color uses hollow for empty. *)
let palette_glyph palette ~view ~level =
  if view <> "Daily" then
    if level = 0 then " " else bar_cell_glyph
  else if palette.tap_uses_color || level > 0 then active_cell_glyph
  else empty_cell_glyph

(* theme_activity_style scopes, accent fallback, bold *)
let theme_activity_scopes =
  [ "entity.name.type"; "support.type"; "variable" ]

let theme_activity_style ~scoped ~accent =
  (match scoped with Some style -> style | None -> accent) ^ "+bold"

(* activity_anchor_rgb: only an Rgb foreground anchors *)
let activity_anchor_rgb = function
  | Some (`Rgb rgb) -> Some rgb
  | _ -> None

(* ---- app/agent_status_feed.rs ---- *)

let agent_status_preview_lines = 3
let agent_status_preview_items = 6
let agent_status_preview_graphemes = 240
let agent_status_preview_indent = 4

type agent_status_thread_preview = {
  astp_agent_path : string;
  astp_activity : string list;
}

type agent_status_history_cell = {
  ashc_entries : agent_status_thread_preview list;
}

let truncate_chars text max_chars =
  if String.length text <= max_chars then text
  else String.sub text 0 max_chars

let bounded_summary summary =
  let summary = truncate_chars summary agent_status_preview_graphemes in
  let words =
    String.split_on_char ' ' summary
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.filter (fun w -> w <> "")
  in
  match words with
  | [] -> None
  | _ -> Some (String.concat " " words)

(* activity_summary per payload kind; user/hook/function
   output/sleep and several collab actions are silent. *)
let activity_summary = function
  | `Agent_message text | `Plan text -> bounded_summary text
  | `Reasoning summaries ->
      (match List.rev summaries with
       | last :: _ -> bounded_summary last
       | [] -> None)
  | `Command command ->
      bounded_summary
        ("$ "
         ^ truncate_chars command
             (agent_status_preview_graphemes - 2))
  | `File_change count ->
      bounded_summary (Printf.sprintf "Updated %d file(s)" count)
  | `Mcp (server, tool) ->
      bounded_summary ("MCP " ^ server ^ "/" ^ tool)
  | `Dynamic_tool (namespace, tool) ->
      let tool =
        match namespace with
        | Some ns -> ns ^ "/" ^ tool
        | None -> tool
      in
      bounded_summary ("Tool " ^ tool)
  | `Collab tool ->
      (match tool with
       | "SendMessage" | "FollowupTask" | "InterruptAgent"
       | "ListAgents" ->
           None
       | "SpawnAgent" -> Some "Spawned an agent"
       | "SendInput" -> Some "Sent input to an agent"
       | "ResumeAgent" -> Some "Resumed an agent"
       | "Wait" -> Some "Waited for an agent"
       | "CloseAgent" -> Some "Closed an agent"
       | _ -> None)
  | `Sub_agent_activity (kind, path) ->
      let action =
        match kind with
        | "Started" -> "Started"
        | "Interacted" -> "Contacted"
        | "Interrupted" -> "Interrupted"
        | _ -> "Completed"
      in
      bounded_summary (action ^ " " ^ path)
  | `Web_search query -> bounded_summary ("Web search: " ^ query)
  | `Image_view (path, environment) ->
      (match bounded_summary ("Viewed " ^ path) with
       | None -> None
       | Some summary ->
           Some
             (match environment with
              | Some env -> summary ^ " (" ^ env ^ ")"
              | None -> summary))
  | `Image_generation -> Some "Generated an image"
  | `Entered_review -> Some "Entered review mode"
  | `Exited_review -> Some "Exited review mode"
  | `Context_compaction -> Some "Compacted context"
  | `Silent -> None

(* from_store/from_events: newest first, item ids deduped,
   at most six summaries, then reversed to chronological. *)
let from_store ~agent_path events_newest_first =
  let rec go seen activity = function
    | [] -> List.rev activity
    | _ when List.length activity = agent_status_preview_items ->
        List.rev activity
    | (id, payload) :: rest ->
        if List.mem id seen then go seen activity rest
        else
          (match activity_summary payload with
           | Some summary -> go (id :: seen) (summary :: activity) rest
           | None -> go (id :: seen) activity rest)
  in
  { astp_agent_path = agent_path;
    astp_activity = go [] [] events_newest_first }

(* indent_preview_line *)
let indent_preview_line line = "    " ^ line

(* display_lines: header, per-entry title + last three
   wrapped preview lines indented, blank separators with
   the trailing blank popped. *)
let agent_status_display_lines ~wrap entries =
  let header = [ "/subagents"; "Sub-agents running"; "" ] in
  if entries = [] then
    header @ [ "  \xe2\x80\xa2 No sub-agents running." ]
  else
    let body =
      List.concat_map
        (fun entry ->
          let title =
            "  \xe2\x80\xa2 `" ^ entry.astp_agent_path ^ "`"
          in
          let wrapped =
            List.concat_map wrap entry.astp_activity
            |> List.filter
                (fun line ->
                  Codex_markdown_table_render.trim_whitespace
                    line
                  <> "")
          in
          let kept =
            let excess =
              List.length wrapped - agent_status_preview_lines
            in
            if excess <= 0 then wrapped
            else
              let rec drop n = function
                | [] -> []
                | _ :: xs when n > 0 -> drop (n - 1) xs
                | xs -> xs
              in
              drop excess wrapped
          in
          title
          :: (if kept = [] then [ "    No recent activity yet." ]
              else List.map indent_preview_line kept)
          @ [ "" ])
        entries
    in
    let body =
      match List.rev body with "" :: rest -> List.rev rest | _ -> body
    in
    header @ body

(* ---- status/remote_connection.rs ---- *)

type remote_connection_status = {
  rcs_address : string;
  rcs_version : string option;
  rcs_is_local_daemon : bool;
  rcs_is_managed_daemon : bool;
}

type server_version_notice = {
  svn_message : string;
  svn_offer_update : bool;
}

type app_server_target =
  | Embedded
  | Cloud
  | Local_daemon of string (* endpoint display *)
  | Remote of string

(* remote_connection_status_value: embedded has none;
   cloud is literal; websocket URLs are sanitized (invalid
   becomes a placeholder), unix sockets get unix://;
   version gains a v prefix; managed-daemon starts false. *)
let remote_connection_status_value target ~server_version
    ~sanitized =
  let address =
    match target with
    | Embedded -> None
    | Cloud -> Some "Cloud"
    | Local_daemon endpoint | Remote endpoint ->
        Some
          (match sanitized with
           | Some url -> url
           | None ->
               if String.length endpoint >= 7
                  && String.sub endpoint 0 7 = "unix://"
               then endpoint
               else "<invalid websocket URL>")
  in
  match address with
  | None -> None
  | Some address ->
      Some
        { rcs_address = address;
          rcs_version =
            Option.map (fun v -> "v" ^ v) server_version;
          rcs_is_local_daemon =
            (match target with Local_daemon _ -> true | _ -> false);
          rcs_is_managed_daemon = false }

(* server_version_notice wording; absent server or an
   unremarkable comparison is silent. *)
let server_version_notice ~client ~server ~kind =
  match (server, kind) with
  | Some server, Some kind ->
      let comparison =
        match kind with
        | `Older -> "older than"
        | `Different -> "different from"
      in
      Some
        (Printf.sprintf
           "A background Codex service is running v%s, %s your Codex CLI v%s."
           server comparison client)
  | _ -> None

(* server_version_notice_for_tui gates on the setting *)
let server_version_notice_for_tui ~show ~client ~server ~kind =
  if show then server_version_notice ~client ~server ~kind else None

(* hash_identity_part: tag, little-endian u64 length, value *)
let hash_identity_part ~tag ~value =
  let len = String.length value in
  let bytes = Bytes.create 8 in
  for i = 0 to 7 do
    Bytes.set bytes i (Char.chr ((len lsr (8 * i)) land 0xff))
  done;
  tag ^ Bytes.to_string bytes ^ value

let routing_query_names =
  [ "workspace"; "project"; "tenant"; "environment"; "namespace";
    "organization"; "org"; "account"; "route"; "instance"; "region";
    "deployment"; "cluster" ]

(* server_version_notice_key identity parts: server-home
   first, then unix:/websocket: (credentials, query and
   fragment stripped, routing params kept)/embedded:; the
   key is "{sha256:x}:{client}-{server}" and exists only
   when a notice would show. *)
let server_version_notice_key_parts target ~server_home
    ~endpoint_part =
  (match server_home with
   | Some home -> [ hash_identity_part ~tag:"server-home:" ~value:home ]
   | None -> [])
  @ [ (match (target, endpoint_part) with
       | (Local_daemon _ | Remote _), Some part -> part
       | _ -> hash_identity_part ~tag:"embedded:" ~value:"") ]

let server_version_notice_key ~digest_hex ~client ~server =
  digest_hex ^ ":" ^ client ^ "-" ^ server

(* pending_server_version_notice: update offered only for
   a local daemon when daemon updates are allowed; a key
   equal to last_shown suppresses. *)
let pending_server_version_notice ~show ~target
    ~daemon_updates_allowed ~client ~server ~kind ~key ~last_shown =
  match
    server_version_notice_for_tui ~show ~client ~server ~kind
  with
  | None -> None
  | Some message ->
      if last_shown = Some key then None
      else
        Some
          ( { svn_message = message;
              svn_offer_update =
                daemon_updates_allowed
                && (match target with
                    | Local_daemon _ -> true
                    | _ -> false) },
            key )

(* ---- app/agents_overview_details.rs ---- *)

let preview_chars = 512

let take_chars text n =
  if String.length text <= n then text else String.sub text 0 n

(* preview_markdown keeps newlines/tabs, drops other
   control characters, caps at 512 chars; Markdown is
   retained until the panel width is known. *)
let preview_markdown text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if Char.code c >= 32 || c = '\n' || c = '\t' then
        Buffer.add_char buf c)
    text;
  take_chars (Buffer.contents buf) preview_chars

(* preview_agent_message normalizes Markdown first *)
let preview_agent_message ~normalize text =
  preview_markdown (normalize text)

(* preview_text flattens all whitespace to spaces *)
let preview_text text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if c = ' ' || c = '\n' || c = '\t' || c = '\r' then
        Buffer.add_char buf ' '
      else if Char.code c >= 32 then Buffer.add_char buf c)
    text;
  take_chars (Buffer.contents buf) preview_chars

type reasoning_preview = {
  rp_turn_id : string;
  rp_item_id : string;
  rp_summary_index : int;
  rp_buffer : string;
  rp_header : string option;
}

type agents_overview_activity = {
  aoa_latest_prompt : string option;
  aoa_reasoning : reasoning_preview option;
  aoa_last_message : string option;
}

let empty_overview_activity =
  { aoa_latest_prompt = None; aoa_reasoning = None;
    aoa_last_message = None }

(* track_agents_overview_activity gates: unknown thread,
   and unattached unparked Cloud streams, are ignored --
   observing never attaches or fetches history. *)
let overview_track_gate ~known_thread ~cloud_owner ~attached
    ~parked =
  known_thread && ((not cloud_owner) || attached || parked)

type overview_notification =
  | Reasoning_delta of string * string * int * string
  | User_message_completed of string * bool (* text, legacy *)
  | Agent_message_completed of string
  | Reasoning_cleared_event
  | Status_not_active
  | Other_overview_notification

(* Reasoning deltas accumulate into a bounded buffer until
   a bold header extracts; a new turn/item/index resets.
   Agent completion stores the preview and clears
   reasoning; turn/item/status boundaries clear it. *)
let track_agents_overview_activity activity ~extract_bold
    notification =
  match notification with
  | Reasoning_delta (turn_id, item_id, index, delta) ->
      let had_header =
        match activity.aoa_reasoning with
        | Some r -> r.rp_header <> None
        | None -> false
      in
      let reasoning =
        match activity.aoa_reasoning with
        | Some r
          when r.rp_turn_id = turn_id && r.rp_item_id = item_id
               && r.rp_summary_index = index ->
            r
        | _ ->
            { rp_turn_id = turn_id; rp_item_id = item_id;
              rp_summary_index = index; rp_buffer = "";
              rp_header = None }
      in
      if reasoning.rp_header <> None then (activity, false)
      else
        let remaining =
          max 0 (preview_chars - String.length reasoning.rp_buffer)
        in
        let buffer =
          reasoning.rp_buffer ^ take_chars delta remaining
        in
        let header =
          Option.map preview_text (extract_bold buffer)
        in
        ( { activity with
            aoa_reasoning =
              Some { reasoning with rp_buffer = buffer;
                                    rp_header = header } },
          had_header || header <> None )
  | User_message_completed (text, legacy) ->
      if legacy then
        ( { activity with
            aoa_latest_prompt = Some (preview_markdown text) },
          true )
      else (activity, false)
  | Agent_message_completed text ->
      ( { activity with
          aoa_last_message =
            Some (preview_agent_message ~normalize:(fun s -> s) text);
          aoa_reasoning = None },
        true )
  | Reasoning_cleared_event | Status_not_active ->
      ( { activity with aoa_reasoning = None },
        activity.aoa_reasoning <> None )
  | Other_overview_notification -> (activity, false)

(* request_preview: approval reason/command, elicitation
   message (never user-verification), first question. *)
let request_preview = function
  | `Command_approval (reason, command) ->
      Option.map preview_text
        (match reason with Some _ -> reason | None -> command)
  | `File_change_approval reason | `Permissions_approval reason ->
      Option.map preview_text reason
  | `Elicitation_message message -> Some (preview_text message)
  | `User_verification -> None
  | `Tool_question question -> Option.map preview_text question
  | `Other_request -> None

(* agents_overview_request_preview: dispatched requests
   first, then live-channel replayable snapshot requests. *)
let agents_overview_request_preview ~dispatched ~live_buffer =
  let rec first = function
    | [] -> None
    | x :: xs ->
        (match request_preview x with
         | Some _ as found -> found
         | None -> first xs)
  in
  match first dispatched with
  | Some _ as found -> found
  | None -> first live_buffer

(* Detail source priority: urgency group first, ties prefer
   available current detail over history. *)
let overview_priority ~group_rank ~has_detail =
  (group_rank, not has_detail)

let overview_needs_attention_lines ~is_child ~request ~flags
    ~system_error =
  (if is_child then [] else [ ""; "Needs attention" ])
  @ (match request with Some r -> [ r ] | None -> [])
  @ [ "Open task to review." ]
  @ (if List.mem "WaitingOnApproval" flags then
       [ "Waiting for approval." ]
     else [])
  @ (if List.mem "WaitingOnUserInput" flags then
       [ "Waiting for your response." ]
     else [])
  @ if system_error then [ "Task encountered an error." ] else []
