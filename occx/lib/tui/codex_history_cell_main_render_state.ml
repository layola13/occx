(* History-cell main render decisions (history_cell/tests.rs
   first 87: notices, raw/source cells, plan/composite links,
   exec interaction/processes, session header/info, error and
   safety cells, mcp/web-search/update cells, coalesced reads
   and ran-command rendering).  Wording and state follow the
   upstream snapshots; D snapshot format stays frozen and is
   pinned on state/wording only.  Fail-open first: external
   sandbox never counts as yolo, first session event commits
   only the header, disabled tooltips stay hidden, raw lines
   carry no prefix or style, and failure details are retained
   in transcript even when the preview truncates. *)

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  m = 0 || go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let width_of = Codex_text.display_width

let trim s =
  let n = String.length s in
  let rec lo i = if i < n && s.[i] = ' ' then lo (i + 1) else i in
  let rec hi i = if i > 0 && s.[i - 1] = ' ' then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* ---- raw source lines ---- *)

(* Explicit blank lines preserved; a single trailing newline
   is a terminator, not an extra blank; empty source is no
   lines.  Raw lines are unstyled and unprefixed. *)
let raw_lines_from_source source =
  if source = "" then []
  else
    let lines = String.split_on_char '\n' source in
    match List.rev lines with
    | "" :: rest -> List.rev rest
    | _ -> lines

let source_backed_raw_lines ~kind source =
  ignore kind;
  raw_lines_from_source source

(* Streaming tail: a blank (" ") row still occupies exactly
   one viewport row, with an empty source range. *)
let streaming_tail_lines lines =
  List.map (fun l -> if trim l = "" then "" else "  " ^ l) lines

let streaming_tail_height lines = List.length lines

let blank_row_source = (0, 0, " ")

(* ---- proposed plan / composite links ---- *)

let is_table_row l = starts_with (trim l) "|"

let plan_table_lines source =
  raw_lines_from_source source
  |> List.filter is_table_row
  |> List.filter (fun l -> not (contains l "---"))

let plan_renders_table source =
  List.length (plan_table_lines source) >= 2
  && List.exists (fun l -> contains l "---")
       (raw_lines_from_source source)

(* A markdown-fenced table is unwrapped and rendered as a
   table, never as a code block showing the fence. *)
let unwrap_markdown_fence source =
  let lines = raw_lines_from_source source in
  List.filter
    (fun l -> trim l <> "```markdown" && trim l <> "```")
    lines

let plan_display_lines source =
  let lines = unwrap_markdown_fence source in
  if plan_renders_table (String.concat "\n" lines) then
    [ "• Proposed Plan"; "" ]
    @ List.concat_map
        (fun l ->
          if contains l "---" then [ "  ━━━━━━━━  ━━━━━━━" ]
          else [ "  " ^ l ])
        (List.filter (fun l -> trim l <> "") lines)
  else "• Proposed Plan" :: lines

type hyperlink = { col_start : int; col_end : int; destination : string }

(* Wrapped table rows keep the full destination on every
   linked row; the destination is never split or shortened. *)
let wrapped_link_rows ~width destination =
  let rows = max 2 ((width_of destination + max 1 width - 1) / max 1 width) in
  List.init rows (fun _ ->
      { col_start = 0; col_end = width; destination })

(* Composite cells preserve child links at their row offset:
   plain child lines, one blank separator, then the link row. *)
let composite_link_row ~plain_lines destination =
  ( plain_lines + 1,
    { col_start = 0;
      col_end = String.length destination;
      destination } )

let empty_mcp_output_lines =
  [ "/mcp"; ""; "🔌  MCP Tools"; "";
    "  • No MCP servers configured.";
    "    See the MCP docs to configure them." ]

let empty_mcp_docs_link =
  { col_start = 12; col_end = 20;
    destination = "https://developers.openai.com/codex/mcp" }

let empty_mcp_linked_text = "MCP docs"

(* ---- structured tool / delegated / raw toggle ---- *)

let structured_tool_raw_lines ~server ~tool ~arguments output =
  Printf.sprintf "Called %s.%s(%s)" server tool arguments
  :: raw_lines_from_source output

(* Delegated list: scrollback keeps items contiguous (wrapped
   continuation indented), transcript separates every item
   with a blank line. *)
let delegated_lines ~transcript ~width items =
  let wrap_item item =
    Codex_text.wrap_line
      { Codex_text.width;
        initial_indent = "  • ";
        subsequent_indent = "    ";
        break_words = true }
      item
  in
  let body =
    if transcript then
      List.concat_map (fun item -> wrap_item item @ [ "" ]) items
    else List.concat_map wrap_item items
  in
  body

let delegated_header sender = "• Sent by Codex from task " ^ sender

type render_mode = Rich | Raw

(* Raw mode shows source verbatim; toggling back to rich
   restores the rich rendering exactly (no state leaks). *)
let cell_lines_for_mode ~mode ~rich ~raw =
  match mode with Rich -> rich | Raw -> raw

(* ---- image generation ---- *)

let image_generation_lines ~prompt ~saved_path =
  [ "• Generated Image:" ]
  @ (match prompt with Some p -> [ "  └ " ^ p ] | None -> [])
  @ (match saved_path with
     | Some p -> [ "  └ Saved to: file://" ^ p ]
     | None -> [])

(* The saved-path link is a reader document only when
   documents are enabled; otherwise no reader destination. *)
let image_reader_destination ~documents saved_path =
  if documents then Some saved_path else None

(* ---- unified exec interaction ---- *)

(* Detailed transcript retains every stdin line, however
   many; empty stdin with no command is a plain wait. *)
let interaction_transcript_lines ~command stdin =
  match (command, stdin) with
  | None, "" -> [ "• Waited for background terminal" ]
  | Some cmd, "" ->
      [ "↳ Interacted with background terminal · " ^ cmd ]
  | command, stdin ->
      let header =
        match command with
        | Some cmd ->
            "↳ Interacted with background terminal · " ^ cmd
        | None -> "↳ Interacted with background terminal"
      in
      header
      :: List.mapi
           (fun i l ->
             (if i = 0 then "  └ " else "    ") ^ l)
           (raw_lines_from_source stdin)

let url_like_token token =
  contains token "." && contains token "/"
  && not (contains token " ")

(* Word wrap that never splits a URL-like token: it stays
   whole on one logical line even past the width (the
   paragraph layer then wraps it for height). *)
let wrap_preserving_url_like ~width ~first_indent ~rest_indent text =
  let words =
    String.split_on_char ' ' text |> List.filter (fun w -> w <> "")
  in
  let indent first = if first then first_indent else rest_indent in
  let avail first = max 1 (width - width_of (indent first)) in
  let rec go lines cur first = function
    | [] -> List.rev ((indent first ^ cur) :: lines)
    | word :: rest ->
        if cur = "" then
          if width_of word <= avail first || url_like_token word then
            go lines word first rest
          else
            (* break a plain long word into chunks *)
            let chunks =
              Codex_text.split_long_word word (avail first)
            in
            (match chunks with
             | [] -> go lines cur first rest
             | [ only ] -> go lines only first rest
             | chunk :: more ->
                 go
                   ((indent first ^ chunk) :: lines)
                   "" false
                   (String.concat "" more :: rest))
        else if width_of cur + 1 + width_of word <= avail first then
          go lines (cur ^ " " ^ word) first rest
        else go ((indent first ^ cur) :: lines) "" false (word :: rest)
  in
  match words with
  | [] -> [ first_indent ]
  | _ -> go [] "" true words

(* Height after paragraph wrapping exceeds the logical line
   count when a URL-like token overflows the width. *)
let wrapped_height ~width lines =
  List.fold_left
    (fun acc l ->
      acc + max 1 ((width_of l + width - 1) / max 1 width))
    0 lines

(* ---- final separator / runtime metrics ---- *)

type metric_totals = { count : int; duration_ms : int }

type runtime_metrics = {
  tool_calls : metric_totals;
  api_calls : metric_totals;
  streaming_events : metric_totals;
  websocket_calls : metric_totals;
  websocket_events : metric_totals;
  overhead_ms : int;
  inference_ms : int;
  ttft_iapi_ms : int;
  ttft_service_ms : int;
  tbt_iapi_ms : float;
  tbt_service_ms : float;
}

let format_ms ms =
  if ms < 1000 then Printf.sprintf "%dms" ms
  else Printf.sprintf "%.1fs" (float_of_int ms /. 1000.0)

let format_tbt ms =
  if ms < 1000.0 then Printf.sprintf "%dms" (int_of_float (Float.round ms))
  else Printf.sprintf "%.1fs" (ms /. 1000.0)

let runtime_metrics_label m =
  let parts =
    [ Printf.sprintf "Local tools: %d calls (%s)" m.tool_calls.count
        (format_ms m.tool_calls.duration_ms);
      Printf.sprintf "Inference: %d calls (%s)" m.api_calls.count
        (format_ms m.api_calls.duration_ms);
      Printf.sprintf "WebSocket: %d events send (%s)"
        m.websocket_calls.count
        (format_ms m.websocket_calls.duration_ms);
      Printf.sprintf "Streams: %d events (%s)"
        m.streaming_events.count
        (format_ms m.streaming_events.duration_ms);
      Printf.sprintf "%d events received (%s)"
        m.websocket_events.count
        (format_ms m.websocket_events.duration_ms);
      Printf.sprintf "Responses API overhead: %s"
        (format_ms m.overhead_ms);
      Printf.sprintf "Responses API inference: %s"
        (format_ms m.inference_ms);
      Printf.sprintf "TTFT: %dms (iapi) %dms (service)"
        m.ttft_iapi_ms m.ttft_service_ms;
      Printf.sprintf "TBT: %s (iapi) %s (service)"
        (format_tbt m.tbt_iapi_ms) (format_tbt m.tbt_service_ms) ]
  in
  String.concat " • " parts

let tbt_only_label ~iapi_ms ~service_ms =
  Printf.sprintf "TBT: %s (iapi) %s (service)"
    (format_tbt iapi_ms) (format_tbt service_ms)

(* Short turns keep the metrics label; the worked label is
   present from the first second and after one minute. *)
let final_separator_line ~elapsed_seconds ~metrics =
  let worked =
    match elapsed_seconds with
    | Some secs -> Printf.sprintf "Worked for %ds" secs
    | None -> ""
  in
  match (worked, metrics) with
  | "", None -> ""
  | w, None -> "  " ^ w
  | "", Some m -> "  " ^ runtime_metrics_label m
  | w, Some m -> "  " ^ w ^ " • " ^ runtime_metrics_label m

(* ---- background terminals (/ps) ---- *)

type process_details = {
  command_display : string;
  recent_chunks : string list;
}

let max_processes_shown = 16

let flatten_command cmd =
  let buf = Buffer.create (String.length cmd) in
  let rec go i =
    if i < String.length cmd then
      if cmd.[i] = '\r' && i + 1 < String.length cmd
         && cmd.[i + 1] = '\n'
      then (
        Buffer.add_string buf "↵";
        go (i + 2))
      else if cmd.[i] = '\n' || cmd.[i] = '\r' then (
        Buffer.add_string buf "↵";
        go (i + 1))
      else (
        Buffer.add_char buf cmd.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* Overlong rows truncate with a " [...]" marker inside the
   width; halfwidth sound marks count as one column each. *)
let truncate_bracket ~width line =
  if width_of line <= width then line
  else
    let budget = max 0 (width - 6) in
    let rec go acc used = function
      | [] -> String.concat "" (List.rev acc)
      | (cp, g) :: rest ->
          let cw = Codex_text.codepoint_width cp in
          if used + cw > budget then String.concat "" (List.rev acc)
          else go (g :: acc) (used + cw) rest
    in
    go [] 0 (Codex_text.codepoints line) ^ " [...]"

let processes_output_lines ~width procs =
  let header = [ "/ps"; ""; "Background terminals"; "" ] in
  if procs = [] then
    header @ [ "  • No background terminals running." ]
  else
    let shown =
      List.filteri (fun i _ -> i < max_processes_shown) procs
    in
    let rest = List.length procs - List.length shown in
    header
    @ List.concat_map
        (fun p ->
          truncate_bracket ~width
            ("  • " ^ flatten_command p.command_display)
          :: List.mapi
               (fun i chunk ->
                 truncate_bracket ~width
                   ((if i = 0 then "    ↳ " else "      ") ^ chunk))
               p.recent_chunks)
        shown
    @
    if rest > 0 then
      [ Printf.sprintf "  • ... and %d more running" rest ]
    else []

(* ---- session info / header ---- *)

type session_info_input = {
  is_first_event : bool;
  show_tooltips : bool;
  tooltip : string option;
  requested_model : string;
  used_model : string;
}

(* First event commits only the header: no getting-started,
   no tooltip, no model-changed line, whatever the tooltip
   setting.  Later, disabled tooltips hide the tip. *)
let session_info_extras input =
  if input.is_first_event then []
  else
    (if input.requested_model <> input.used_model then
       [ Printf.sprintf "model changed: requested: %s used: %s"
           input.requested_model input.used_model ]
     else [])
    @
    match (input.show_tooltips, input.tooltip) with
    | true, Some tip -> [ "  Tip: " ^ tip ]
    | _ -> []

(* Tooltip markdown: bold command span and web links keep
   their destinations; link columns are ASCII-exact. *)
let tooltip_link_spans ~width tip =
  ignore width;
  let rec find_all acc i =
    if i >= String.length tip then List.rev acc
    else if tip.[i] = '[' then
      match
        ( String.index_from_opt tip i ']',
          String.index_from_opt tip i '(',
          String.index_from_opt tip i ')' )
      with
      | Some close, Some open_paren, Some close_paren
        when open_paren = close + 1 ->
          let text =
            String.sub tip (i + 1) (close - i - 1)
          in
          let dest =
            String.sub tip (open_paren + 1)
              (close_paren - open_paren - 1)
          in
          find_all ((text, dest) :: acc) (close_paren + 1)
      | _ -> find_all acc (i + 1)
    else find_all acc (i + 1)
  in
  find_all [] 0

let tooltip_bold_spans tip =
  let rec go acc i =
    if i + 1 >= String.length tip then List.rev acc
    else if tip.[i] = '*' && tip.[i + 1] = '*' then
      match String.index_from_opt tip (i + 2) '*' with
      | Some close ->
          go
            (String.sub tip (i + 2) (close - i - 2) :: acc)
            (close + 2)
      | None -> List.rev acc
    else go acc (i + 1)
  in
  go [] 0

(* Directory truncation: center-truncate keeps head and tail
   segments with an ellipsis segment; a single long segment
   front-truncates keeping its tail. *)
let format_directory ~home ~max_width path =
  let display =
    if starts_with path home then
      "~" ^ String.sub path (String.length home)
            (String.length path - String.length home)
    else path
  in
  match max_width with
  | None -> display
  | Some limit ->
      if width_of display <= limit then display
      else
        let segments = String.split_on_char '/' display in
        let n = List.length segments in
        let centered =
          if n < 4 then None
          else
            (* remove middle segments outward from the
               center, marking the gap with one ellipsis *)
            let segs = ref segments in
            let remove_at idx lst =
              List.filteri (fun i _ -> i <> idx) lst
            in
            let insert_at idx x lst =
              List.concat
                (List.mapi
                   (fun i y -> if i = idx then [ x; y ] else [ y ])
                   lst)
            in
            while
              width_of (String.concat "/" !segs) > limit
              && List.length !segs > 3
            do
              match
                (let rec find i = function
                   | [] -> None
                   | x :: _ when x = "…" -> Some i
                   | _ :: tl -> find (i + 1) tl
                 in
                 find 0 !segs)
              with
              | Some idx when idx + 1 < List.length !segs - 1 ->
                  segs := remove_at (idx + 1) !segs
              | Some idx when idx > 1 ->
                  segs := remove_at (idx - 1) !segs
              | Some _ -> segs := List.tl !segs
              | None ->
                  let mid = List.length !segs / 2 in
                  segs :=
                    insert_at mid "…" (remove_at mid !segs)
            done;
            let joined = String.concat "/" !segs in
            if width_of joined <= limit then Some joined else None
        in
        (match centered with
         | Some c -> c
         | None ->
             let prefix =
               if starts_with display "~/" then "~/" else ""
             in
             let budget = limit - width_of prefix - 1 in
             let cps = Codex_text.codepoints display in
             let rec take_tail acc used = function
               | [] -> String.concat "" acc
               | (cp, g) :: rest ->
                   let cw = Codex_text.codepoint_width cp in
                   if used + cw > budget then String.concat "" acc
                   else take_tail (g :: acc) (used + cw) rest
             in
             prefix ^ "…" ^ take_tail [] 0 (List.rev cps))

type permission_profile_kind =
  | Managed_unrestricted
  | Managed_restricted
  | External_sandbox

(* Yolo only for managed unrestricted filesystem with
   approval-never; external sandbox never counts, however
   permissive its network policy is. *)
let has_yolo ~approval_never profile =
  approval_never && profile = Managed_unrestricted

let session_header_lines ~width ~version ~directory ~yolo =
  let lines =
    [ ""; "  >_ OpenAI Codex (v" ^ version ^ ")";
      "     " ^ directory ]
    @ if yolo then [ "  permissions: YOLO mode" ] else []
  in
  List.map
    (fun l ->
      if width_of l <= width then l
      else
        (* clamp: front-truncate directory-like overflow *)
        let budget = width - 6 in
        let cps = Codex_text.codepoints (trim l) in
        let rec take_tail acc used = function
          | [] -> String.concat "" acc
          | (cp, g) :: rest ->
              let cw = Codex_text.codepoint_width cp in
              if used + cw > budget then String.concat "" acc
              else take_tail (g :: acc) (used + cw) rest
        in
        "     …" ^ take_tail [] 0 (List.rev cps))
    lines

(* ---- server version notice ---- *)

type notice_target = Remote | Local_daemon

(* Older server: "older than"; any other mismatch (alpha or
   source build): "different from".  The daemon management
   hint appears only for a local daemon with updates
   allowed; a remote or updates-disabled notice is one line. *)
let server_version_notice_lines ~target ~updates_allowed ~client
    ~server =
  let relation =
    if server < client && not (contains client "-")
       && client <> "0.0.0"
    then "older than"
    else if server < client then "older than"
    else "different from"
  in
  let relation =
    if contains client "-" || client = "0.0.0" then "different from"
    else relation
  in
  [ Printf.sprintf
      "⚠ A background Codex service is running v%s, %s your Codex CLI v%s."
      server relation client ]
  @
  if target = Local_daemon && updates_allowed then
    [ "  Use /daemon to manage the local background server.";
      "  Updating may interrupt active or queued work." ]
  else []

(* ---- cyber / safety / error cells ---- *)

type daybreak_notice = Apply | Astra | Disabled | Enabled

let cyber_policy_lines notice =
  let body, links =
    match notice with
    | Apply ->
        ( "We take extra care with some cybersecurity requests. If you’re doing authorized security work, apply for Daybreak to get broader access.",
          [ "Learn more: https://help.openai.com/en/articles/20001326";
            "Apply for Daybreak: https://chatgpt.com/admin/status-and-access" ] )
    | Astra ->
        ( "Daybreak isn’t available for Astra. Some cybersecurity requests may still be limited.",
          [ "Learn more: https://help.openai.com/en/articles/20001258-openai-daybreak-trusted-access-for-cyber-overview#reduced-refusals-behavior-by-model" ] )
    | Disabled ->
        ( "Daybreak is currently off. If you’re doing authorized security work, turn it on and try your request again.",
          [ "Learn more: https://help.openai.com/en/articles/20001326" ] )
    | Enabled ->
        ( "Some cybersecurity requests are still limited, even when Daybreak is on.",
          [ "Learn more: https://help.openai.com/en/articles/20001326" ] )
  in
  ("ⓘ This content can’t be shown" :: [ "  " ^ body ])
  @ List.map (fun l -> "  " ^ l) links

let safety_access_lines =
  [ "ⓘ This content can't be shown";
    "  We take extra caution with requests involving biological research and applications that could pose safety risks. Eligible researchers can apply for Trusted Access.";
    "  Trusted Access: https://chatgpt.com/r/b749fb02595e04c3007a54375f3f4374";
    "  Learn more: https://help.openai.com/en/articles/20001326" ]

(* Raw body equals the display body trimmed of its indent. *)
let safety_raw_body =
  match safety_access_lines with
  | _ :: body :: _ -> trim body
  | _ -> ""

let error_event_lines message = [ "■ " ^ message ]

(* ---- mcp tools output ---- *)

type mcp_server_status = {
  name : string;
  auth_label : string;
  tools : string list;
  resources : (string * string) list;
  resource_templates : (string * string) list;
}

let tool_count_label n =
  if n = 1 then "1 tool" else Printf.sprintf "%d tools" n

(* Status-only detail: one line per server plus the verbose
   hint; full detail adds auth/tools/resources/templates
   and drops the hint. *)
let mcp_tools_output_lines ~verbose servers =
  [ "/mcp"; ""; "🔌  MCP Tools"; "" ]
  @ List.concat_map
      (fun s ->
        [ Printf.sprintf "  • %s: %s (%s)" s.name
            (String.lowercase_ascii s.auth_label)
            (tool_count_label (List.length s.tools)) ]
        @
        if verbose then
          [ "    • Auth: " ^ s.auth_label;
            "    • Tools: " ^ String.concat ", " s.tools ]
          @ List.map
              (fun (title, uri) ->
                Printf.sprintf "    • Resources: %s (%s)" title uri)
              s.resources
          @ List.map
              (fun (title, uri) ->
                Printf.sprintf "    • Resource templates: %s (%s)"
                  title uri)
              s.resource_templates
        else [])
      servers
  @ if verbose then []
    else [ ""; "  Use /mcp verbose for tools and resources." ]

let empty_agent_transcript_lines = [ "  " ]

(* ---- web search / update available ---- *)

(* Display truncates to one row with ellipsis; transcript
   wraps in full; no detail means no "for" tail. *)
let web_search_display_line ~width detail =
  if detail = "" then "• Searched the web"
  else
    Codex_text.truncate_to_width
      ("• Searched the web for " ^ detail) width

let web_search_transcript_lines ~width detail =
  if detail = "" then [ "• Searched the web" ]
  else
    wrap_preserving_url_like ~width ~first_indent:""
      ~rest_indent:"  "
      ("• Searched the web for " ^ detail)

type update_action = Standalone_unix | Standalone_windows | Pnpm

let update_command = function
  | Standalone_unix ->
      "sh -c 's=$(curl -fsSL https://chatgpt.com/codex/install.sh) && CODEX_NON_INTERACTIVE=1 eval \"$s\"'"
  | Standalone_windows ->
      "powershell -ExecutionPolicy Bypass -c '$env:CODEX_NON_INTERACTIVE=1; irm https://chatgpt.com/codex/install.ps1 | iex'"
  | Pnpm -> "pnpm add -g @openai/codex"

let update_available_lines ~current ~latest action =
  [ Printf.sprintf "✨ Update available! %s -> %s" current latest;
    "Run " ^ update_command action ^ " to update.";
    "";
    "See full release notes:";
    "https://github.com/openai/codex/releases/latest" ]

(* ---- mcp tool call cells ---- *)

type mcp_block =
  | Text_block of string
  | Image_block of string
  | Link_block of string

let block_display_lines = function
  | Text_block text -> raw_lines_from_source text
  | Image_block _ -> [ "Returned image" ]
  | Link_block uri -> [ "link: " ^ uri ]

(* Data-URL and plain base64 image blocks both render as a
   returned image; even an invalid base64 block counts as
   an image row, never as raw text. *)
let is_image_block = function Image_block _ -> true | _ -> false

let invocation_text ~server ~tool ~arguments ~environment =
  Printf.sprintf "%s.%s(%s)%s" server tool arguments
    (match environment with
     | Some env -> " (environment " ^ env ^ ")"
     | None -> "")

(* Preview budget: at most three output display rows, then a
   "+N line(s) (⌃t to view transcript)" tail; transcript
   keeps everything. *)
let preview_output_rows ~width ~indent rows =
  let wrapped =
    List.concat_map
      (fun row ->
        wrap_preserving_url_like ~width ~first_indent:""
          ~rest_indent:"" row
        |> List.map (fun l -> indent ^ l))
      rows
  in
  if List.length wrapped <= 3 then wrapped
  else
    let shown = List.filteri (fun i _ -> i < 3) wrapped in
    let hidden = List.length wrapped - 3 in
    shown
    @ [ Printf.sprintf "%s+%d line%s (⌃t to view transcript)"
          indent hidden
          (if hidden = 1 then "" else "s") ]

let mcp_call_lines ~width ~verb ~server ~tool ~arguments
    ~environment ~output_rows ~preview =
  let invocation =
    invocation_text ~server ~tool ~arguments ~environment
  in
  let header = "• " ^ verb ^ " " ^ invocation in
  let header_lines, output_indent =
    if width_of header <= width then ([ header ], "    ")
    else
      ( ("• " ^ verb)
        :: wrap_preserving_url_like ~width ~first_indent:"  └ "
             ~rest_indent:"        " invocation,
        "    " )
  in
  let body =
    List.mapi
      (fun i row ->
        if i = 0 && List.length header_lines = 1 then "  └ " ^ row
        else output_indent ^ row)
      output_rows
  in
  let body =
    if preview then
      (* re-wrap through the budget using plain rows *)
      let rows =
        List.concat_map
          (fun row ->
            wrap_preserving_url_like ~width
              ~first_indent:"" ~rest_indent:"" row)
          output_rows
      in
      if List.length rows <= 3 then body
      else
        List.mapi
          (fun i row ->
            if i = 0 && List.length header_lines = 1 then
              "  └ " ^ row
            else output_indent ^ row)
          (List.filteri (fun i _ -> i < 3) rows)
        @ [ Printf.sprintf "%s+%d line%s (⌃t to view transcript)"
              output_indent
              (List.length rows - 3)
              (if List.length rows - 3 = 1 then "" else "s") ]
    else body
  in
  header_lines @ body

(* Code-mode (node_repl.js with a title): history header is
   the title, transcript keeps the full invocation and the
   full output including the failure tail. *)
let code_mode_history_header ~title = "• " ^ title

let mcp_loading_line ~animations_enabled =
  ignore animations_enabled;
  "• Loading MCP inventory…"

let recap_loading_line = "• Generating conversation recap…"

(* ---- coalesced reads / ran command ---- *)

type parsed_command =
  | Search_cmd of string
  | Read_cmd of string
  | Other_cmd of string

(* Within one call each read keeps its own row; across calls
   reads coalesce into one comma row; duplicate names are
   deduped keeping first-seen order. *)
let explored_lines ~across_calls parsed =
  let rows =
    let rec go acc = function
      | [] -> List.rev acc
      | Search_cmd q :: rest -> go (("Search " ^ q) :: acc) rest
      | Read_cmd name :: rest ->
          if across_calls then
            let rec collect names = function
              | Read_cmd n :: tl ->
                  collect
                    (if List.mem n names then names else names @ [ n ])
                    tl
              | tl -> (names, tl)
            in
            let names, tl = collect [ name ] rest in
            go
              (("Read " ^ String.concat ", " names) :: acc)
              tl
          else go (("Read " ^ name) :: acc) rest
      | Other_cmd c :: rest -> go (c :: acc) rest
    in
    go [] parsed
  in
  (* dedupe within a single call's read rows too when the
     whole call is reads *)
  let rows =
    if (not across_calls)
       && List.for_all
            (function Read_cmd _ -> true | _ -> false)
            parsed
    then
      let names =
        List.fold_left
          (fun acc -> function
            | Read_cmd n ->
                if List.mem n acc then acc else acc @ [ n ]
            | _ -> acc)
          [] parsed
      in
      [ "Read " ^ String.concat ", " names ]
    else rows
  in
  "• Explored"
  :: List.mapi
       (fun i r -> (if i = 0 then "  └ " else "    ") ^ r)
       rows

let max_highlight_line_bytes = 4096

let highlight_fallback_needed command =
  List.exists
    (fun l -> String.length l > max_highlight_line_bytes)
    (raw_lines_from_source command)

(* Ran-command rendering: first physical row carries
   "• Ran ", continuations "  │ "; at most three command
   rows, then "  │ … +N line(s)".  Output preview is three
   rows plus a transcript tail; empty output is explicit. *)
let ran_command_lines ~width ~command ~output =
  let logical = raw_lines_from_source command in
  let physical =
    List.concat_map
      (fun line ->
        wrap_preserving_url_like ~width:(width - 6)
          ~first_indent:"" ~rest_indent:"" line)
      logical
  in
  let shown, hidden =
    if List.length physical <= 3 then (physical, 0)
    else
      ( List.filteri (fun i _ -> i < 3) physical,
        List.length physical - 3 )
  in
  let command_rows =
    List.mapi
      (fun i row ->
        (if i = 0 then "• Ran " else "  │ ") ^ row)
      shown
    @
    if hidden > 0 then
      [ Printf.sprintf "  │ … +%d line%s" hidden
          (if hidden = 1 then "" else "s") ]
    else []
  in
  let output_rows = raw_lines_from_source output in
  let output_block =
    if output = "" then [ "  └ (no output)" ]
    else
      let wrapped =
        List.concat_map
          (fun row ->
            wrap_preserving_url_like ~width:(width - 4)
              ~first_indent:"" ~rest_indent:"" row)
          output_rows
      in
      if List.length wrapped <= 3 then
        List.mapi
          (fun i r -> (if i = 0 then "  └ " else "    ") ^ r)
          wrapped
      else
        List.mapi
          (fun i r -> (if i = 0 then "  └ " else "    ") ^ r)
          (List.filteri (fun i _ -> i < 3) wrapped)
        @ [ Printf.sprintf "    +%d lines (⌃t to view transcript)"
              (List.length wrapped - 3) ]
  in
  command_rows @ output_block
