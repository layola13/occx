(* History-cell auxiliary + transcript-view auxiliary
   semantic state (tui support line D, 2026-12-27).
   Upstream: history_cell/{base,computer_activity,
   dynamic,hook_cell,mcp,messages,patches,plans,
   request_user_input,search,separators,session,
   warnings} tests and transcript_view/{activity,
   bookmark,composer_gap,copy_on_select,diff_source}
   tests.  Fail-open first: hook context never leaks
   to any surface, image labels never link another
   machine, copy feedback never claims delivery it
   did not get, stale copy completions never clear a
   newer pending copy, Escape closes the innermost
   interaction first. *)

(* ---------- text width / truncation ---------- *)

let decode_utf8 s i =
  let b = Char.code s.[i] in
  if b < 0x80 then (b, 1)
  else if b < 0xE0 && i + 1 < String.length s then
    (((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F), 2)
  else if b < 0xF0 && i + 2 < String.length s then
    ( ((b land 0x0F) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
      lor (Char.code s.[i + 2] land 0x3F),
      3 )
  else if i + 3 < String.length s then
    ( ((b land 0x07) lsl 18)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
      lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
      lor (Char.code s.[i + 3] land 0x3F),
      4 )
  else (0xFFFD, 1)

let codepoint_width cp =
  if cp = 0x200D || (cp >= 0x300 && cp <= 0x36F) then 0
  else if
    (cp >= 0x1100 && cp <= 0x115F)
    || (cp >= 0x2E80 && cp <= 0x9FFF)
    || (cp >= 0xA000 && cp <= 0xA4CF)
    || (cp >= 0xAC00 && cp <= 0xD7A3)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xFE30 && cp <= 0xFE4F)
    || (cp >= 0xFF00 && cp <= 0xFF60)
    || (cp >= 0x1F300 && cp <= 0x1FAFF)
    || (cp >= 0x20000 && cp <= 0x3FFFD)
  then 2
  else 1

let display_width s =
  let rec go i acc =
    if i >= String.length s then acc
    else
      let cp, n = decode_utf8 s i in
      go (i + n) (acc + codepoint_width cp)
  in
  go 0 0

(* Truncate to [width] columns with a trailing ellipsis,
   1:1 with the history-cell narrow summaries. *)
let truncate_ellipsis width s =
  if display_width s <= width then s
  else if width <= 0 then ""
  else
    let budget = width - 1 in
    let rec go i acc =
      if i >= String.length s then i
      else
        let cp, n = decode_utf8 s i in
        let w = codepoint_width cp in
        if acc + w > budget then i else go (i + n) (acc + w)
    in
    String.sub s 0 (go 0 0) ^ "…"

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub s sub =
  let ls = String.length s and lb = String.length sub in
  let rec go i =
    i + lb <= ls && (String.sub s i lb = sub || go (i + 1))
  in
  lb = 0 || go 0

let split_lines s =
  if s = "" then []
  else
    let parts = String.split_on_char '\n' s in
    match List.rev parts with
    | "" :: rest -> List.rev rest
    | _ -> parts

let trim s =
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && is_ws s.[!i] do incr i done;
  while !j >= !i && is_ws s.[!j] do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* ---------- base: prefixed wrapping source ranges ---------- *)

type wrapped_row = {
  source_id : int; (* identity of the hard line *)
  source_text : string;
  range_start : int;
  range_end : int;
  prefix : string;
  visible : string;
}

(* Wrap each hard line under [first_prefix]/[rest_prefix];
   every row keeps a contiguous source range, gutters are
   never part of the source, repeated hard lines stay
   distinct identities.  Width 0 renders nothing. *)
let prefixed_wrap ~width ~first_prefix ~rest_prefix hard_lines =
  if width <= 0 then []
  else
    List.concat
      (List.mapi
         (fun id source ->
           let rec go pos first acc =
             let prefix = if first then first_prefix else rest_prefix in
             let avail = max 1 (width - display_width prefix) in
             let remaining = String.length source - pos in
             if remaining <= avail then
               List.rev
                 ({ source_id = id; source_text = source;
                    range_start = pos;
                    range_end = String.length source; prefix;
                    visible =
                      prefix ^ String.sub source pos remaining }
                  :: acc)
             else
               (* break at last space within budget, else hard *)
               let limit = pos + avail in
               let rec find_space i =
                 if i <= pos then limit
                 else if source.[i - 1] = ' ' then i
                 else find_space (i - 1)
               in
               let cut = find_space limit in
               go cut false
                 ({ source_id = id; source_text = source;
                    range_start = pos; range_end = cut; prefix;
                    visible = prefix ^ String.sub source pos (cut - pos) }
                  :: acc)
           in
           go 0 true [])
         hard_lines)

(* ---------- dynamic tool cell ---------- *)

type dynamic_status = Dyn_pending | Dyn_completed | Dyn_failed

let dynamic_header status name =
  match status with
  | Dyn_pending -> "• Calling " ^ name
  | Dyn_completed -> "• Called " ^ name
  | Dyn_failed -> "• Failed " ^ name

(* Compact preview keeps the last 3 output lines and
   reports how many earlier lines are hidden. *)
let preview_last limit lines =
  let n = List.length lines in
  if n <= limit then (0, lines)
  else
    ( n - limit,
      List.filteri (fun i _ -> i >= n - limit) lines )

let dynamic_compact ~width status name output =
  let header = truncate_ellipsis width (dynamic_header status name) in
  match output with
  | None ->
      if status = Dyn_completed then
        [ header; "  └ (output unavailable)" ]
      else [ header ]
  | Some text ->
      let lines = split_lines text in
      let hidden, kept = preview_last 3 lines in
      let hidden_row =
        if hidden = 0 then []
        else
          [ truncate_ellipsis width
              (Printf.sprintf "  … %d earlier lines hidden" hidden) ]
      in
      header :: hidden_row
      @ List.mapi
          (fun i line ->
            truncate_ellipsis width
              ((if i = 0 then "  └ " else "    ") ^ line))
          kept

(* ---------- hook cell ---------- *)

type hook_entry_kind = Hook_context | Hook_warning | Hook_stop
                     | Hook_feedback | Hook_error

type hook_status = Hook_completed | Hook_blocked | Hook_failed
                 | Hook_stopped | Hook_running

let hook_is_quiet_success status entries =
  status = Hook_completed
  && List.for_all (fun (k, _) -> k = Hook_context) entries

(* Context entries are model-facing only: they never
   reach display, transcript or raw surfaces. *)
let hook_visible_entries entries =
  List.filter (fun (k, _) -> k <> Hook_context) entries

let strip_ansi s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = '[' then (
        let j = ref (i + 2) in
        while !j < n && not (s.[!j] >= '@' && s.[!j] <= '~') do
          incr j
        done;
        go (min n (!j + 1)))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let hook_completed_lines status entries =
  if hook_is_quiet_success status entries then []
  else
    let visible = hook_visible_entries entries in
    match status with
    | Hook_completed ->
        List.concat_map
          (fun (_, text) ->
            match split_lines (strip_ansi text) with
            | [] -> []
            | first :: rest ->
                ("↳ Hook · " ^ first)
                :: List.map (fun l -> if l = "" then "" else "    " ^ l) rest
                @ (if ends_with ~suffix:"\n" text then [ "" ] else []))
          visible
    | Hook_failed | Hook_blocked | Hook_stopped ->
        let header =
          match status with
          | Hook_failed -> "• Hook failed"
          | Hook_blocked -> "• Blocked by hook"
          | _ -> "• Hook stopped"
        in
        header
        :: List.concat_map
             (fun (_, text) ->
               match split_lines (strip_ansi text) with
               | [] -> []
               | first :: rest ->
                   ("  └ " ^ first)
                   :: List.map (fun l -> "    " ^ l) rest)
             visible
    | Hook_running -> []

let hook_bullet_style = function
  | Hook_completed -> (`Green, true)
  | Hook_blocked | Hook_failed | Hook_stopped -> (`Red, true)
  | Hook_running -> (`Reset, false)

(* Running summary: nothing before reveal; a single
   distinct revealed message wins, otherwise generic
   singular/plural; elapsed suffix from 5s. *)
let hook_running_summary ~revealed ~elapsed_secs messages =
  if not revealed then None
  else
    let distinct =
      List.fold_left
        (fun acc m ->
          match m with
          | None -> acc
          | Some text ->
              let t = trim text in
              if t = "" || List.mem t acc then acc else acc @ [ t ])
        [] messages
    in
    let all_named =
      List.for_all
        (function Some t -> trim t <> "" | None -> false)
        messages
    in
    let base =
      match (distinct, all_named, List.length messages) with
      | [ only ], true, _ -> only
      | _, _, 1 -> "Running hook"
      | _ -> "Running hooks"
    in
    Some
      (if elapsed_secs >= 5 && base = "Running hook" then
         Printf.sprintf "%s (%ds)" base elapsed_secs
       else base)

(* ---------- MCP inventory / preview / projection ---------- *)

type mcp_runtime = Mcp_unknown | Mcp_starting | Mcp_failed
                 | Mcp_disabled | Mcp_not_started | Mcp_connected
                 | Mcp_cancelled | Mcp_auth_required

let mcp_status_label = function
  | Mcp_unknown -> "unknown"
  | Mcp_starting -> "starting"
  | Mcp_failed -> "failed"
  | Mcp_disabled -> "disabled"
  | Mcp_not_started -> "not started"
  | Mcp_connected -> "connected"
  | Mcp_cancelled -> "cancelled"
  | Mcp_auth_required -> "authentication required"

type status_tone = Tone_attention | Tone_dim | Tone_success
                 | Tone_failure | Tone_accent

let mcp_status_tone = function
  | Mcp_auth_required -> Tone_attention
  | Mcp_connected -> Tone_success
  | Mcp_failed -> Tone_failure
  | Mcp_starting -> Tone_accent
  | Mcp_unknown | Mcp_cancelled | Mcp_not_started | Mcp_disabled ->
      Tone_dim

(* Older app servers omit runtimeStatus: notLoggedIn
   means authentication required, oAuth stays unknown;
   an explicit runtime status always wins. *)
let mcp_effective_status ~runtime ~auth_status =
  match runtime with
  | Some s -> s
  | None ->
      if auth_status = "notLoggedIn" then Mcp_auth_required
      else Mcp_unknown

type mcp_server_row = {
  server_name : string;
  environment : string option;
  status : mcp_runtime;
  tool_count : int;
}

let mcp_inventory_lines rows =
  let sorted =
    List.sort
      (fun a b ->
        compare (a.server_name, a.environment)
          (b.server_name, b.environment))
      rows
  in
  [ "/mcp"; ""; "🔌  MCP Tools"; "" ]
  @ List.map
      (fun r ->
        let env =
          match r.environment with
          | Some e -> " (environment " ^ e ^ ")"
          | None -> ""
        in
        Printf.sprintf "  • %s%s: %s (%d tool%s)" r.server_name env
          (mcp_status_label r.status) r.tool_count
          (if r.tool_count = 1 then "" else "s"))
      sorted
  @ [ ""; "  Use /mcp verbose for tools and resources." ]

(* One shared preview limit across content blocks:
   compact keeps the last rows, history the first rows
   plus an omission hint, transcript keeps everything. *)
let mcp_preview_views ~header blocks =
  let lines = List.concat_map split_lines blocks in
  let _, compact_kept = preview_last 3 lines in
  let history_kept = List.filteri (fun i _ -> i < 3) lines in
  let omitted = List.length lines - List.length history_kept in
  let render kept extra =
    header
    :: (List.mapi
          (fun i l -> (if i = 0 then "  └ " else "    ") ^ l)
          kept
        @ extra)
  in
  ( render compact_kept [],
    render history_kept
      (if omitted > 0 then
         [ Printf.sprintf "    +%d lines (⌃t to view transcript)"
             omitted ]
       else []),
    render lines [] )

(* Code-mode display strips the script banner; the
   transcript and raw views retain it verbatim. *)
let code_mode_display_lines blocks =
  let strip_banner text =
    let prefix = "Script completed\nOutput:\n" in
    if starts_with ~prefix text then
      String.sub text (String.length prefix)
        (String.length text - String.length prefix)
    else text
  in
  List.concat_map
    (fun b -> split_lines (strip_banner b))
    blocks
  |> List.filter (fun l -> l <> "")

(* Row budget after wrapping: header + 3 output rows +
   omission hint, whatever the wrapped length. *)
let code_mode_budget ~width ~header wrapped_rows =
  let kept = List.filteri (fun i _ -> i < 3) wrapped_rows in
  let omitted = List.length wrapped_rows - List.length kept in
  truncate_ellipsis width header
  :: (List.mapi
        (fun i l ->
          truncate_ellipsis width
            ((if i = 0 then "  └ " else "    ") ^ l))
        kept
      @ [ truncate_ellipsis width
            (Printf.sprintf "    +%d lines (⌃t to view transcript)"
               omitted) ])

type mcp_block =
  | Block_text of string
  | Block_image of string (* base64 or data URL payload *)
  | Block_audio
  | Block_resource of string
  | Block_resource_link of string
  | Block_unknown of string (* rendered JSON fallback *)

let format_json_compact text =
  (* already-compact JSON in fixtures renders unchanged;
     non-JSON text passes through *)
  text

let mcp_block_render = function
  | Block_text t -> format_json_compact t
  | Block_image _ -> "Returned image"
  | Block_audio -> "<audio content>"
  | Block_resource uri -> "embedded resource: " ^ uri
  | Block_resource_link uri -> "link: " ^ uri
  | Block_unknown json -> format_json_compact json

let base64_decode s =
  let table =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let value c =
    match String.index_opt table c with
    | Some v -> v
    | None -> -1
  in
  let buf = Buffer.create (String.length s * 3 / 4) in
  let acc = ref 0 and bits = ref 0 in
  String.iter
    (fun c ->
      if c <> '=' && c <> '\n' && c <> '\r' then
        let v = value c in
        if v >= 0 then (
          acc := (!acc lsl 6) lor v;
          bits := !bits + 6;
          if !bits >= 8 then (
            bits := !bits - 8;
            Buffer.add_char buf
              (Char.chr ((!acc lsr !bits) land 0xFF)))))
    s;
  Buffer.contents buf

(* An image marker requires a complete image: PNG
   signature plus terminal IEND chunk; a truncated
   payload still renders as text but sets no marker. *)
let image_payload_complete payload =
  let data =
    let prefix = "data:image/png;base64," in
    if starts_with ~prefix payload then
      String.sub payload (String.length prefix)
        (String.length payload - String.length prefix)
    else payload
  in
  let bytes = base64_decode data in
  String.length bytes > 8
  && String.sub bytes 0 8 = "\x89PNG\r\n\x1a\n"
  && contains_sub bytes "IEND"

(* ---------- messages: sanitizer, images, cache ---------- *)

type sanitize_allocation =
  | Borrowed
  | Reused_buffer
  | Preallocated of int (* capacity >= original length *)

(* Strip CSI/OSC/DCS/APC sequences and C0/C1 controls
   (tab/newline survive).  Borrowed input stays borrowed
   even when edge-trimmed; owned clean/edge-trimmed
   input reuses its buffer; multi-fragment results are
   preallocated to at least the original length. *)
let sanitize_user_text ~owned text =
  let n = String.length text in
  let buf = Buffer.create n in
  let fragments = ref 0 in
  let in_fragment = ref false in
  let emit c =
    if not !in_fragment then (
      incr fragments;
      in_fragment := true);
    Buffer.add_char buf c
  in
  let rec go i =
    if i < n then
      let cp, len = decode_utf8 text i in
      if cp = 0x1B && i + 1 < n then (
        in_fragment := false;
        match text.[i + 1] with
        | '[' ->
            let j = ref (i + 2) in
            while !j < n && not (text.[!j] >= '@' && text.[!j] <= '~') do
              incr j
            done;
            go (min n (!j + 1))
        | ']' | 'P' | 'X' | '^' | '_' ->
            let j = ref (i + 2) in
            while
              !j < n && text.[!j] <> '\x07'
              && not (text.[!j] = '\x1b' && !j + 1 < n && text.[!j + 1] = '\\')
            do
              incr j
            done;
            if !j < n && text.[!j] = '\x07' then go (!j + 1)
            else go (min n (!j + 2))
        | _ -> go (i + 1))
      else if cp = 0x9B then (
        in_fragment := false;
        let j = ref (i + len) in
        while !j < n && not (text.[!j] >= '@' && text.[!j] <= '~') do
          incr j
        done;
        go (min n (!j + 1)))
      else if cp = 0x9D || cp = 0x90 || cp = 0x98 || cp = 0x9E || cp = 0x9F
      then (
        in_fragment := false;
        let j = ref (i + len) in
        let stop = ref false in
        while !j < n && not !stop do
          let c2, l2 = decode_utf8 text !j in
          if c2 = 0x9C || c2 = 0x07 then stop := true
          else j := !j + l2
        done;
        let _, l2 = if !j < n then decode_utf8 text !j else (0, 0) in
        go (!j + l2))
      else if (cp < 0x20 && cp <> 0x09 && cp <> 0x0A) || (cp >= 0x7F && cp <= 0x9F)
      then (
        in_fragment := false;
        go (i + len))
      else (
        for k = 0 to len - 1 do emit text.[i + k] done;
        go (i + len))
  in
  go 0;
  let result = Buffer.contents buf in
  let allocation =
    if not owned then Borrowed
    else if !fragments <= 1 then Reused_buffer
    else Preallocated n
  in
  (result, allocation)

(* Image placeholders: numbers already present in the
   prompt are kept; attached images take the smallest
   unused numbers, listed above the prompt. *)
let image_label_numbers ~existing ~attached =
  let used = ref existing in
  List.init attached (fun _ ->
      let rec next k = if List.mem k !used then next (k + 1) else k in
      let k = next 1 in
      used := k :: !used;
      k)

type render_cache_key = {
  cache_width : int;
  theme_revision : int;
  terminal_fg : (int * int * int) option;
}

let cache_hit key stored = key = stored

let markdown_cacheable markdown =
  not
    (contains_sub markdown "::codex-inline-vis"
     || contains_sub markdown "\u{e200}visualize")

let file_citation_label path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

(* Spoken artifacts link only files that really exist
   in the workspace; ordinary cells never invent file
   links, existing URLs keep their destination. *)
let spoken_artifact_links ~exists ~spoken tokens =
  List.filter_map
    (fun (text, start_col, end_col) ->
      if starts_with ~prefix:"http" text then
        Some (start_col, end_col, text, false)
      else if spoken && exists text then
        Some (start_col, end_col, "file://" ^ text, true)
      else None)
    tokens

(* ---------- patches / images ---------- *)

let patch_header ~files ~added ~removed =
  if files = 1 then
    Printf.sprintf "• Edited 1 file (+%d -%d)" added removed
  else Printf.sprintf "• Edited %d files (+%d -%d)" files added removed

let patch_failure_lines ~compact diagnostics =
  let header = "✘ Failed to apply patch" in
  let body =
    if diagnostics = "" then [ "(error details unavailable)" ]
    else
      let lines = split_lines diagnostics in
      if compact then List.filteri (fun i _ -> i < 3) lines else lines
  in
  header
  :: List.mapi
       (fun i l -> (if i = 0 then "  └ " else "    ") ^ l)
       body

type path_convention = Posix | Windows

(* Generated-image linking: no owner or a remote
   environment never links; a foreign-convention local
   path links for display but is not a local file;
   UNC shares and non-UTF8 tails never link. *)
let generated_image_decision ~wire ~server ~native =
  match wire with
  | None -> (false, None)
  | Some w ->
      if not (starts_with ~prefix:"env://local/" w) then (false, None)
      else
        let path =
          String.sub w 12 (String.length w - 12)
        in
        if starts_with ~prefix:"/" path then (false, None)
          (* env://local//server/share *)
        else if contains_sub path "%" then
          (* non-UTF8 percent tail: local bytes kept, no link *)
          let decoded =
            let buf = Buffer.create (String.length path) in
            let rec go i =
              if i < String.length path then
                if path.[i] = '%' && i + 2 < String.length path then (
                  Buffer.add_char buf
                    (Char.chr
                       (int_of_string
                          ("0x" ^ String.sub path (i + 1) 2)));
                  go (i + 3))
                else (
                  Buffer.add_char buf path.[i];
                  go (i + 1))
            in
            go 0;
            Buffer.contents buf
          in
          (false, Some ("/" ^ decoded))
        else if server <> native then (true, None)
        else (false, None)

let viewed_image_basename path =
  let normalized =
    String.map (fun c -> if c = '\\' then '/' else c) path
  in
  file_citation_label normalized

(* ---------- request user input / web search ---------- *)

let request_input_lines ~question ~answers ~interrupted =
  let answered = if answers = [] then 0 else 1 in
  let header =
    Printf.sprintf "• Questions %d/1 answered%s" answered
      (if interrupted then " (interrupted)" else "")
  in
  if interrupted then
    [ header;
      "  • " ^ question ^ " (unanswered)";
      "  ↳ interrupted with 1 unanswered" ]
  else
    header :: ("  • " ^ question)
    :: List.map
         (fun a ->
           if starts_with ~prefix:"user_note: " a then
             "    note: "
             ^ String.sub a 11 (String.length a - 11)
           else "    answer: " ^ a)
         answers

type web_action =
  | Web_open of string option
  | Web_find of string option * string option
  | Web_search of string list
  | Web_other of string (* legacy query *)

let web_action_label = function
  | Web_open (Some url) -> "Opened " ^ url
  | Web_open None -> "Opened page"
  | Web_find (Some url, Some pattern) when pattern <> "" ->
      Printf.sprintf "Searched for '%s' in %s" pattern url
  | Web_find (None, Some pattern) when pattern <> "" ->
      Printf.sprintf "Searched for '%s'" pattern
  | Web_find (Some url, _) -> "Searched page " ^ url
  | Web_find (None, _) -> "Searched page"
  | Web_search queries ->
      "Searched the web for " ^ String.concat ", " queries
  | Web_other query -> "Searched the web for " ^ query

(* ---------- separators (completion metadata) ---------- *)

let duration_label secs =
  if secs < 1 then "<1s"
  else if secs < 60 then Printf.sprintf "%ds" secs
  else if secs < 3600 then
    Printf.sprintf "%dm %ds" (secs / 60) (secs mod 60)
  else
    Printf.sprintf "%dh %dm %ds" (secs / 3600)
      (secs mod 3600 / 60) (secs mod 60)

let month_name = function
  | 1 -> "Jan" | 2 -> "Feb" | 3 -> "Mar" | 4 -> "Apr"
  | 5 -> "May" | 6 -> "Jun" | 7 -> "Jul" | 8 -> "Aug"
  | 9 -> "Sep" | 10 -> "Oct" | 11 -> "Nov" | _ -> "Dec"

type clock_format = Twelve_hour | Twenty_four_hour

(* [completed] and [viewed] are (year, month, day,
   hour, minute).  Same-day shows time only, another
   day adds the date, another year adds the year. *)
let completion_label ~elapsed ~completed ~viewed ~format ~metrics =
  let cy, cm, cd, ch, cmin = completed in
  let vy, vm, vd, _, _ = viewed in
  let time =
    match format with
    | Twenty_four_hour -> Printf.sprintf "%02d:%02d" ch cmin
    | Twelve_hour ->
        let h12 = if ch mod 12 = 0 then 12 else ch mod 12 in
        Printf.sprintf "%d:%02d %s" h12 cmin
          (if ch < 12 then "AM" else "PM")
  in
  let stamp =
    if (cy, cm, cd) = (vy, vm, vd) then time
    else if cy = vy then
      Printf.sprintf "%s %d at %s" (month_name cm) cd time
    else
      Printf.sprintf "%s %d, %d at %s" (month_name cm) cd cy time
  in
  let parts =
    (match elapsed with
     | Some secs -> [ "Worked for " ^ duration_label secs ]
     | None -> [])
    @ [ stamp ]
    @ (match metrics with Some m -> [ m ] | None -> [])
  in
  String.concat " • " parts

let wrap_label ~width label =
  if width <= 0 then []
  else
    let indent = if width > 2 then "  " else "" in
    let budget = max 1 (width - String.length indent) in
    (* hard-break words longer than the budget *)
    let words =
      List.concat_map
        (fun w ->
          if display_width w <= budget then [ w ]
          else
            let rec chunks i acc =
              if i >= String.length w then List.rev acc
              else
                let take = min budget (String.length w - i) in
                chunks (i + take) (String.sub w i take :: acc)
            in
            chunks 0 [])
        (String.split_on_char ' ' label)
    in
    let rec go current acc = function
      | [] -> List.rev (current :: acc)
      | w :: rest ->
          let candidate =
            if current = "" then w else current ^ " " ^ w
          in
          if display_width candidate <= budget then
            go candidate acc rest
          else go w (current :: acc) rest
    in
    List.map (fun l -> indent ^ l) (go "" [] words)

(* ---------- session header / warnings ---------- *)

type history_state = Hist_complete | Hist_partial
                   | Hist_loading_older | Hist_loading_beginning
                   | Hist_failed

(* Session information is visible only once every older
   page is loaded. *)
let session_header_visible = function
  | Hist_complete -> true
  | Hist_partial | Hist_loading_older | Hist_loading_beginning
  | Hist_failed -> false

type warning_entry = {
  warning_id : string;
  warning_source : string;
  warning_details : string;
}

(* Deduplicate by identity; MCP summaries for one server
   merge their details, replay adds nothing. *)
let dedup_warnings entries =
  List.fold_left
    (fun acc e ->
      if List.exists (fun x -> x.warning_id = e.warning_id) acc then
        List.map
          (fun x ->
            if x.warning_id = e.warning_id
               && not (contains_sub x.warning_details e.warning_details)
            then
              { x with
                warning_details =
                  x.warning_details ^ "\n\n" ^ e.warning_details }
            else x)
          acc
      else acc @ [ e ])
    [] entries

(* ---------- computer activity group ---------- *)

type computer_call = {
  call_id : string;
  call_title : string;
  call_start : int;
  call_result : (string, string) result option;
  call_has_image : bool;
}

type computer_group = { calls : computer_call list }

let computer_start group call =
  if List.exists (fun c -> c.call_id = call.call_id) group.calls
  then group (* duplicate start ignored *)
  else { calls = group.calls @ [ call ] }

let computer_complete group call result has_image =
  let finished =
    { call with call_result = Some result; call_has_image = has_image }
  in
  if List.exists (fun c -> c.call_id = call.call_id) group.calls
  then
    { calls =
        List.map
          (fun c ->
            if c.call_id = call.call_id then
              { finished with call_start = c.call_start }
            else c)
          group.calls }
  else { calls = group.calls @ [ finished ] }

let computer_prepend older live =
  { calls = older.calls @ live.calls }

let computer_is_active group =
  List.exists (fun c -> c.call_result = None) group.calls

(* Interruption fails only the pending calls. *)
let computer_mark_failed group =
  { calls =
      List.map
        (fun c ->
          match c.call_result with
          | None -> { c with call_result = Some (Error "interrupted") }
          | Some _ -> c)
        group.calls }

let computer_successes group =
  List.map
    (fun c ->
      match c.call_result with
      | Some (Ok _) -> Some true
      | Some (Error _) -> Some false
      | None -> None)
    group.calls

let computer_preview ~width text =
  let collapsed =
    text |> String.split_on_char '\n' |> List.map trim
    |> List.filter (fun l -> l <> "") |> String.concat " "
  in
  truncate_ellipsis width collapsed

(* Header + prioritized rows: failures first, then
   image captures, then a remainder count; transcript
   order itself never changes. *)
let computer_header group =
  let n = List.length group.calls in
  let failed =
    List.length
      (List.filter
         (fun c ->
           match c.call_result with
           | Some (Error _) -> true
           | _ -> false)
         group.calls)
  in
  let verb = if computer_is_active group then "Using" else "Used" in
  Printf.sprintf "• %s computer · %d action%s%s" verb n
    (if n = 1 then "" else "s")
    (if failed > 0 then Printf.sprintf " · %d failed" failed else "")

let computer_prioritized_rows group =
  let failures =
    List.filter_map
      (fun c ->
        match c.call_result with
        | Some (Error e) ->
            Some
              (Printf.sprintf "Failed: %s — %s" c.call_title
                 (match split_lines e with
                  | [] -> ""
                  | l :: _ -> l))
        | _ -> None)
      group.calls
  in
  let images =
    List.filter_map
      (fun c ->
        if c.call_has_image then
          Some ("Captured screenshot · " ^ c.call_title)
        else None)
      group.calls
  in
  let shown = failures @ images in
  let rest = List.length group.calls - List.length shown in
  shown
  @ (if rest > 0 && shown <> [] then
       [ Printf.sprintf "%d more · ⌃t" rest ]
     else [])

(* ---------- transcript activity / escape / bookmark ---------- *)

(* Unseen activity only for genuinely new visible rows:
   empty tail cells and unchanged live revisions do not
   count; seeing the tail clears it. *)
let unseen_activity ~following ~new_rows ~tail_visible =
  if tail_visible then false
  else if following then false
  else new_rows > 0

type escape_state = {
  has_selection : bool;
  search_editing : bool;
  following : bool;
}

(* Escape closes selection, then search, then returns
   to latest; at latest with nothing open it is inert. *)
let escape_step state =
  if state.has_selection then
    ({ state with has_selection = false }, `Changed)
  else if state.search_editing then
    ({ state with search_editing = false }, `Changed)
  else if not state.following then
    ({ state with following = true }, `Changed)
  else (state, `Inert)

type bookmark = {
  bm_position : int;
  bm_saved_position : int;
  bm_detailed : bool;
  bm_following : bool;
  bm_group_snapshot : string list;
}

(* Cancel restores both positions, the presentation and
   the group as it was when browsing began, whatever
   resize/pagination/replacement happened meanwhile. *)
let restore_bookmark bm =
  (bm.bm_position, bm.bm_saved_position, bm.bm_detailed,
   bm.bm_following, bm.bm_group_snapshot)

(* ---------- copy feedback / copy on select ---------- *)

type copy_status = Copy_pending of int | Copy_busy
                 | Copy_confirmed | Copy_unconfirmed
                 | Copy_failed

type copy_feedback = {
  feedback_status : copy_status;
  feedback_chars : int;
  feedback_expires : int option; (* pending never expires *)
}

(* Busy never replaces a pending copy. *)
let show_copy_feedback current status chars now =
  match (current, status) with
  | Some { feedback_status = Copy_pending _; _ }, Copy_busy ->
      current
  | _ ->
      Some
        { feedback_status = status; feedback_chars = chars;
          feedback_expires =
            (match status with
             | Copy_pending _ -> None
             | _ -> Some (now + 5)) }

let copy_feedback_label status chars width =
  let labels =
    match status with
    | Copy_confirmed ->
        [ Printf.sprintf "Copied %d chars to host clipboard" chars;
          Printf.sprintf "Copied %d chars" chars; "Copied" ]
    | Copy_pending _ ->
        [ Printf.sprintf "Copying %d chars…" chars;
          "Copying…"; "Copying…" ]
    | Copy_busy ->
        [ "Copy already in progress"; "Copy in progress";
          "Copy busy" ]
    | Copy_unconfirmed ->
        [ "Copy sent to terminal · paste to verify";
          "Copy sent · verify paste"; "Copy unconfirmed" ]
    | Copy_failed ->
        [ "Copy failed · try again"; "Copy failed"; "Copy failed" ]
  in
  match
    List.find_opt (fun l -> display_width l <= width - 1) labels
  with
  | Some l -> l
  | None -> List.nth labels 2

(* Right-aligned with one trailing column; pending
   returns no expiry delay. *)
let render_copy_feedback feedback width now =
  match feedback with
  | None -> None
  | Some fb ->
      (match fb.feedback_expires with
       | Some expiry when expiry <= now -> None
       | _ ->
           let label =
             copy_feedback_label fb.feedback_status fb.feedback_chars
               width
           in
           let pad =
             max 0 (width - 1 - display_width label)
           in
           Some (String.make pad ' ' ^ label ^ " "))

(* Completion tickets: matching id completes the
   feedback, an older id is stale and ignored, a newer
   completion proves the pending request is gone. *)
let finish_copy_feedback feedback completion_id result now =
  match feedback with
  | Some { feedback_status = Copy_pending id; feedback_chars; _ } ->
      if id = completion_id then
        show_copy_feedback None result feedback_chars now
      else if id < completion_id then None
      else feedback
  | other -> other

(* Selection is cleared only after confirmed delivery
   when clear-on-copy is configured. *)
let selection_survives_copy ~clear_selection result =
  not (clear_selection && result = Copy_confirmed)

type release_action = Release_changed | Release_copy of string
                    | Release_primary of string
                    | Release_open_link of string

(* Copy-on-select fires on release only, never on drag;
   a plain click on a link still opens it; an empty
   drag copies nothing; X11 PRIMARY is published on
   release regardless of auto-copy. *)
let release_decision ~copy_on_select ~primary ~dragged ~selected
    ~link =
  match (link, dragged, selected) with
  | Some url, false, _ -> Release_open_link url
  | _, _, "" -> Release_changed
  | _, _, text ->
      if copy_on_select then Release_copy text
      else if primary then Release_primary text
      else Release_changed

let click_selection ~clicks ~word ~line =
  match clicks with
  | 1 -> None
  | 2 -> Some word
  | _ -> Some line

(* Tip links: only a modified left-press inside the
   rendered target opens; any replacement, resize or
   feedback overlay releases the stale target. *)
let tip_link_click ~target_live ~modified ~is_press ~inside url =
  if target_live && modified && is_press && inside then
    Some url
  else None

(* ---------- diff copy source ---------- *)

(* Copy text keeps signs and indentation, drops line
   number gutters, and is invariant under rewrap. *)
let diff_copy_body rows =
  List.map
    (fun (sign, code) -> sign ^ code)
    rows
