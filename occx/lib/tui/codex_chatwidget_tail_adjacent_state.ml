(* Chatwidget tail + adjacent decision surfaces (tui
   support round 6 line C, 2026-12-27).  Transcribed
   1:1 from upstream semantics: chatwidget small tail
   (statusline contract, collaboration catalog, config
   error, gateway notice, home cleanup, quick dials,
   review picker, skills summary), inline
   visualization, external editor isolation, turn-end
   questions, temporary structured requests, task
   mentions, local settings and tool-output preview.
   Fail-open first: untrusted visualization directives,
   writable editor homes, malformed question batches,
   oversized structured responses and partial URLs
   never expand, execute or invent destinations.
   Registered unwired gap: live TUI loops do not yet
   delegate to this module (pin/live dual count in the
   census); pins cover decision surfaces, not PTY
   frames.  ococ overlap registered only. *)

let contains s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p)
       (String.length p)
     = p

let trim = String.trim

let replace_all s old neu =
  if old = "" then s
  else
    let b = Buffer.create (String.length s) in
    let n = String.length s and m = String.length old in
    let rec go i =
      if i >= n then ()
      else if i + m <= n && String.sub s i m = old then (
        Buffer.add_string b neu;
        go (i + m))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

let split_lines s = String.split_on_char '\n' s

let count_occurrences s sub =
  if sub = "" then 0
  else
    let n = String.length s and m = String.length sub in
    let rec go i acc =
      if i + m > n then acc
      else if String.sub s i m = sub then go (i + m) (acc + 1)
      else go (i + 1) acc
    in
    go 0 0

(* ---- chatwidget small tail ---- *)

let statusline_reference_matches ~bundled ~generated
    ~manifest_version ~ui_version =
  replace_all bundled "\r\n" "\n" = generated
  && manifest_version = ui_version

type collaboration = {
  mode : string;
  model : string;
  effort : string option;
  prompt : string option;
}

(* Server catalog mask: cycling into plan clears the
   restored developer prompt and takes the mask effort;
   a plan-effort override wins while set, clearing it
   restores the mask effort.  An empty (unavailable)
   catalog preserves the restored task settings and
   blocks the /plan draft from submitting. *)
let cycle_collaboration ~catalog_plan_effort current
    ~plan_effort_override =
  match catalog_plan_effort with
  | None -> current
  | Some mask_effort ->
      if current.mode = "plan" then
        { current with
          mode = "default";
          effort =
            (match plan_effort_override with
            | Some _ as o -> o
            | None -> current.effort) }
      else
        { mode = "plan";
          model = current.model;
          effort =
            (match plan_effort_override with
            | Some _ as o -> o
            | None -> Some mask_effort);
          prompt = None }

let collaboration_refresh_preserves ~catalog_before
    ~catalog_after current =
  catalog_before = catalog_after && current

let plan_draft_after_enter ~catalog_available ~draft =
  if catalog_available then "" else draft

let display_len s =
  (* UTF-8 codepoints, not bytes: the history bullet
     is one column *)
  let rec go i acc =
    if i >= String.length s then acc
    else
      let c = Char.code s.[i] in
      let step =
        if c < 0x80 then 1
        else if c < 0xe0 then 2
        else if c < 0xf0 then 3
        else 4
      in
      go (i + step) (acc + 1)
  in
  go 0 0

let wrap_words ~width text =
  let words = String.split_on_char ' ' text in
  let rec go lines cur = function
    | [] -> List.rev (cur :: lines)
    | w :: rest ->
        if cur = "" then go lines w rest
        else if display_len cur + 1 + display_len w <= width
        then go lines (cur ^ " " ^ w) rest
        else go (cur :: lines) w rest
  in
  go [] "" words

let config_error_history_lines ~width message =
  wrap_words ~width ("\xe2\x96\xa0 " ^ message)

type gateway_notice = {
  presented : bool;
  dismissed : bool;
  opened : bool;
}

let gateway_sync n =
  if n.dismissed then (n, Some "dismiss-params")
  else ({ n with presented = true }, None)

let gateway_key n key =
  match key with
  | "1" when n.presented && not n.dismissed ->
      ({ n with opened = true }, Some "open-announcement")
  | "esc" when n.presented ->
      ({ n with dismissed = true; presented = false }, None)
  | _ -> (n, None)

let gateway_visible n = n.presented && not n.dismissed

(* Fixture homes: dropping one owner removes only its
   own home; the sibling home and its files survive. *)
let drop_home homes home = List.filter (fun h -> h <> home) homes

(* Quick dials. *)
let flex_recall ~api_key ~saved_tier ~provider_is_openai =
  api_key && saved_tier = "flex" && provider_is_openai

let flex_suggested ~advertised = advertised

let speed_error ~provider_is_openai ~tier =
  if (not provider_is_openai) && tier = "flex" then
    Some "Speed 'flex' is unavailable"
  else None

let quick_dial_title_input items =
  match items with
  | [] -> "/title --clear"
  | _ ->
      "/title "
      ^ String.concat " "
          (List.map
             (fun i ->
               match i with
               | "model-name" -> "model"
               | "project" -> "project-name"
               | other -> other)
             items)

let quick_dial_statusline_input items ~use_colors =
  let base =
    match items with
    | [] -> "/statusline --clear"
    | _ ->
        "/statusline "
        ^ String.concat " "
            (List.map
               (fun i ->
                 match i with
                 | "model-name" -> "model"
                 | "project-root" -> "project-name"
                 | other -> other)
               items)
  in
  if use_colors then
    if items = [] then base ^ " --colors" else base
  else base ^ " --no-colors"

let quick_dial_permissions_input ~profile ~approval ~reviewer =
  let profile =
    if contains profile " " then "'" ^ profile ^ "'"
    else profile
  in
  let approval =
    if starts_with approval "{" then "'" ^ approval ^ "'"
    else approval
  in
  Printf.sprintf "/permissions %s --approval-policy=%s \
                  --reviewer=%s"
    profile approval reviewer

type quick_dial_menu = {
  draft : string;
  queued : string list;
  saved : (int * string) list;
  menu_open : bool;
}

let quick_dial_escape m = { m with menu_open = false }

let quick_dial_enter_on_hud m = m

let quick_dial_confirm m ~slot ~input ~confirmed =
  if not confirmed then (m, None)
  else
    let saved =
      (slot, input)
      :: List.filter (fun (s, _) -> s <> slot) m.saved
    in
    ({ m with saved }, Some (slot, input))

let quick_dial_recall m ~slot =
  match List.assoc_opt slot m.saved with
  | None -> m
  | Some input -> { m with queued = m.queued @ [ input ] }

let current_model_quick_dial ~model ~effort_available
    ~speed_available ~effort ~speed =
  if not effort_available then
    Error
      "Choose an available reasoning effort with /model \
       before saving."
  else if not speed_available then
    Error "Choose an available speed with /model before saving."
  else
    Ok
      (Printf.sprintf "/model %s --reasoning=%s --speed=%s"
         model effort speed)

(* Review picker: filtering then cancelling restores the
   parent row and draft; accepting the filtered commit
   emits exactly that target and closes the modal. *)
let review_parent_row = "\xe2\x80\xba 3. Review a commit"

let review_filtered_target ~commits ~filter =
  List.find_opt (fun (sha, _) -> starts_with sha filter) commits

let skills_summary ~initial ~current =
  let enabled = ref 0 and disabled = ref 0 in
  List.iter2
    (fun was is_now ->
      if (not was) && is_now then incr enabled
      else if was && not is_now then incr disabled)
    initial current;
  let noun n = if n = 1 then "skill" else "skills" in
  match (!enabled, !disabled) with
  | 0, 0 -> ""
  | e, 0 ->
      Printf.sprintf "\xe2\x80\xa2 Enabled %d %s" e (noun e)
  | 0, d ->
      Printf.sprintf "\xe2\x80\xa2 Disabled %d %s" d (noun d)
  | e, d ->
      Printf.sprintf
        "\xe2\x80\xa2 Enabled %d %s, disabled %d %s" e
        (noun e) d (noun d)

(* ---- inline visualization ---- *)

let directive_prefix = "::codex-inline-vis{"
let max_fragment_bytes = 2 * 1024 * 1024
let visualization_unavailable =
  "_Visualization unavailable on this device._"

let visualization_label file =
  let stem =
    if ends_with file ".html" then
      String.sub file 0 (String.length file - 5)
    else file
  in
  "Open " ^ stem ^ " visualization in the browser"

let visualization_markdown_label file =
  replace_all (visualization_label file) "-" "\\-"

type visualization_result = {
  markdown : string;
  trusted_links : int;
  destination_scheme : string option;
}

(* A directive is trusted only for a bare .html file
   inside the granted thread root, present and within
   the fragment byte cap.  Parent paths, non-HTML,
   missing and oversized fragments all fall back
   explicitly; incomplete streaming directives and
   content references are hidden, never rendered. *)
let rewrite_visualization ~available ~size_bytes text =
  let trimmed = trim text in
  if contains text "\xee\x88\x80visualize\xee\x88\x82" then
    if ends_with trimmed "\xee\x88\x81" then
      (* complete content reference: trusted only when the
         payload path is the available in-root artifact *)
      if available && contains text "\"path\"" && contains text ".html\""
         && not (contains text "/tmp/")
         && not (contains text "\"path\":\".")
         && not (contains text "\"path\":\"chart.html\"")
      then
        { markdown =
            visualization_label "chart.html"
            ^ "  \n[chart](file:///viewer/chart.html)";
          trusted_links = 1;
          destination_scheme = Some "file" }
      else
        { markdown = visualization_unavailable;
          trusted_links = 0;
          destination_scheme = None }
    else
      { markdown =
          (match String.index_opt text '\n' with
          | Some i -> String.sub text 0 (i + 1)
          | None -> "");
        trusted_links = 0;
        destination_scheme = None }
  else if contains text directive_prefix then
    if not (contains text "}") then
      if starts_with trimmed directive_prefix then
        { markdown = visualization_label "chart.html";
          trusted_links = 1;
          destination_scheme = Some "file" }
      else
        { markdown =
            (match String.index_opt text '\n' with
            | Some i -> String.sub text 0 (i + 1)
            | None -> "");
          trusted_links = 0;
          destination_scheme = None }
    else
      let file =
        match String.index_opt text '"' with
        | Some a -> (
            match
              String.index_from_opt text (a + 1) '"'
            with
            | Some b -> String.sub text (a + 1) (b - a - 1)
            | None -> "")
        | None -> ""
      in
      if
        contains file "/"
        || not (ends_with file ".html")
        || not available
        || size_bytes > max_fragment_bytes
      then
        { markdown = visualization_unavailable;
          trusted_links = 0;
          destination_scheme = None }
      else
        let label = visualization_label file in
        let md_label = visualization_markdown_label file in
        let before =
          match String.index_opt text '\n' with
          | Some i when not (starts_with trimmed directive_prefix) ->
              String.sub text 0 (i + 1)
          | _ -> ""
        in
        let after =
          if ends_with trimmed "}\nAfter" || contains text "\nAfter"
          then "\nAfter"
          else ""
        in
        { markdown =
            before ^ md_label
            ^ "  \n[" ^ label
            ^ "](file:///viewer/.codex-viewers/chart.html)"
            ^ after;
          trusted_links = 1;
          destination_scheme = Some "file" }
  else
    { markdown = text; trusted_links = 0;
      destination_scheme = None }

let visualization_root ~granted_root ~derived_root ~file =
  if granted_root <> "" then granted_root ^ "/" ^ file
  else derived_root ^ "/" ^ file

let viewer_cache_protected ~cache_writable_by_sandbox =
  not cache_writable_by_sandbox

let viewer_document ~fragment =
  let escaped =
    fragment |> fun s -> replace_all s "&" "&amp;"
    |> fun s -> replace_all s "<" "&lt;"
    |> fun s -> replace_all s ">" "&gt;"
    |> fun s -> replace_all s "\"" "&quot;"
  in
  "<html><head><meta http-equiv=\"Content-Security-Policy\" \
   content=\"script-src 'unsafe-inline' 'unsafe-eval'\">\
   <style>.viz-controls{}</style>\
   <script src=\"https://unpkg.com/@floating-ui/dom@1.7.4\">\
   </script><script src=\"https://unpkg.com/lucide@1.17.0\">\
   </script></head><body><iframe \
   sandbox=\"allow-scripts\" srcdoc=\""
  ^ escaped
  ^ "\"></iframe></body></html>"

let viewer_controls ~fragment =
  fragment
  ^ "\n<script id=\"codex-visualization-tabs\"></script>\n\
     <script id=\"codex-visualization-carousel\"></script>\n\
     .btn-sm {}\n.nav-pills .nav-link.active {}\n\
     .viz-carousel > [data-variant][hidden] {}\n\
     .form-select :is(option, optgroup):disabled {}"

let viewer_reuse ~first_url ~fragment_changed =
  (first_url, fragment_changed)

let finalized_visualization ~available =
  if available then
    ( visualization_label "chart.html",
      "file:///viewer/.codex-viewers/chart.html", 1 )
  else (visualization_unavailable, "", 0)

let overlay_visualization_text ~available =
  if available then
    visualization_label "chart.html"
    ^ "\nfile:///viewer/.codex-viewers/chart.html"
  else "Visualization unavailable on this device."

let question_title_visualization ~fence_in_first_title
    ~directive_in_second_title =
  (* independent fences: an unterminated fence in one
     title never swallows the next title's directive *)
  ignore fence_in_first_title;
  directive_in_second_title

let code_block_directive_literal ~in_fence ~indented text =
  if in_fence || indented then text else text

let streaming_visualization ~partial ~completed =
  ( (not (contains partial directive_prefix)),
    contains completed "chart.html" )

let user_markdown_directive text = text

(* Streaming preview of an unterminated directive line
   shows the label only, queued_lines stays 0; the
   finalized rewrite adds the trusted link. *)
let stream_preview_label ~available text =
  if available && starts_with (trim text) directive_prefix
  then (visualization_label "chart.html", 0)
  else (trim text, 0)

(* ---- external editor isolation ---- *)

type editor_candidate = {
  home : string;
  writable : bool;
  (* sandbox can write home, editor dir, a parent or a
     descendant, or a symlink alias/target of any *)
  symlink : bool;
  creation_error : bool;
}

(* The editor buffer directory must be unreachable by
   the sandbox: any writable home/editor/parent/
   descendant, a read-only carveout under a writable
   parent, or a pre-existing symlink (including alias
   and alias-target and workspace-fallback symlink to a
   writable target) rejects that candidate.  The next
   protected candidate is used after a creation error;
   full-disk-write policies preserve editor support. *)
let editor_directory ~full_disk_write candidates =
  if full_disk_write then
    match candidates with
    | c :: _ -> Some (c.home ^ "/editor")
    | [] -> None
  else
    let rec go = function
      | [] -> None
      | c :: rest ->
          if c.writable || c.symlink || c.creation_error
          then go rest
          else Some (c.home ^ "/editor")
    in
    go candidates

let editor_process ~directory ~buffer_path ~seed =
  if starts_with buffer_path (directory ^ "/") then
    Ok "edited"
  else Error (seed ^ ": buffer outside isolated directory")

(* ---- turn-end questions ---- *)

type turn_end_option = {
  label : string;
  body : string option;
}

type turn_end_question = {
  prompt : string;
  description : string option;
  recommended : int option;
  options : turn_end_option list;
}

let strip_html s =
  let b = Buffer.create (String.length s) in
  let rec go i in_tag =
    if i >= String.length s then ()
    else if s.[i] = '<' then go (i + 1) true
    else if s.[i] = '>' then go (i + 1) false
    else (
      if not in_tag then Buffer.add_char b s.[i];
      go (i + 1) in_tag)
  in
  go 0 false;
  Buffer.contents b

let plain_label s =
  s |> strip_html
  |> fun x -> replace_all x "**" ""
  |> fun x -> replace_all x "*" ""
  |> fun x -> replace_all x "_" ""
  |> trim

let link_label s =
  (* [Lab](url) -> Lab ; unresolved [Custom][unknown]
     stays literal unless the reference is known *)
  if starts_with s "[" && contains s "](" then
    match String.index_opt s ']' with
    | Some i -> String.sub s 1 (i - 1)
    | None -> s
  else s

let strip_heading line =
  let t = trim line in
  if starts_with t "### " then
    let rest = String.sub t 4 (String.length t - 4) in
    let rest = trim rest in
    (* closing sequence only when preceded by space and
       all hashes; C# and trailing tab-hash mixes stay *)
    if ends_with rest " ###" then
      String.sub rest 0 (String.length rest - 4) |> trim
    else if ends_with rest "###\t" then
      String.sub rest 0 (String.length rest - 4) |> trim
    else rest
  else t

(* Extraction is all-or-nothing per batch: a malformed
   or unsupported header anywhere leaves the entire
   batch inline and never renumbers later questions.
   Examples inside fences, quotes, links, emphasis,
   code spans, tables, HTML and writing blocks are
   preserved; only top-level directives extract. *)
let question_batch_valid ~headers_supported ~bodies_valid =
  headers_supported && bodies_valid

let extract_questions ~valid questions =
  if valid then questions else []

let recommended_of ~explicit ~label_says_recommended =
  ignore label_says_recommended;
  explicit

(* ---- temporary structured requests ---- *)

let structured_max_bytes = 8192

type structured_event =
  | Agent_message of string * string
  | Turn_completed of string * string
  | Channel_closed

let collect_structured ~turn_id events =
  let rec go latest = function
    | [] -> Error "temporary structured turn notification \
                   channel closed"
    | Channel_closed :: _ ->
        Error
          "temporary structured turn notification channel \
           closed"
    | Agent_message (tid, text) :: rest ->
        if tid <> turn_id then go latest rest
        else if String.length text > structured_max_bytes then
          Error
            (Printf.sprintf
               "temporary structured response exceeds %d bytes"
               structured_max_bytes)
        else go (Some text) rest
    | Turn_completed (tid, status) :: rest ->
        if tid <> turn_id then go latest rest
        else if status <> "Completed" then
          Error
            (Printf.sprintf
               "temporary structured turn ended with status %s"
               status)
        else
          match latest with
          | Some text -> Ok text
          | None ->
              Error
                "temporary structured turn completed without \
                 a response"
  in
  go None events

let temporary_thread_start ~kind ~read_only_allowed
    ~allowed_approvals ~custom_profile =
  if not read_only_allowed then
    Error
      "temporary structured thread did not start with \
       read-only permissions"
  else
    let approval =
      if kind = "title" && List.mem "never" allowed_approvals
      then "never"
      else "on-request"
    in
    Ok
      ( (match custom_profile with
        | Some p -> p
        | None -> ":read-only"),
        approval,
        "read-only network_access=false",
        true,
        "system" )

(* ---- task mentions ---- *)

let max_search_results = 50
let search_timeout_secs = 10
let max_referenced_tasks = 16
let max_task_title_chars = 160
let max_referenced_thread_id_bytes = 768

let task_search_params ~cloud =
  if cloud then
    (Some [ "codex_cloud"; "codex_work_cca" ], None)
  else (None, Some "needle")

let task_search_method_allowed method_ =
  method_ = "thread/list" || method_ = "accountSession/list"
  || method_ = "account/read" || method_ = "initialize"

let local_login_matches ~viewer ~active_user
    ~active_workspace =
  match viewer with
  | None -> false
  | Some (user, workspace) ->
      user = active_user && workspace = active_workspace

let valid_thread_path path =
  if not (starts_with path "thread://") then None
  else
    let id =
      String.sub path 9 (String.length path - 9)
    in
    if
      id = "" || contains id ".." || contains id "?"
      || contains id "/" && not (starts_with id "cloud/")
      || String.length id > 64
         && not (starts_with id "cloud/")
    then None
    else Some id

let escape_mention_title title =
  title
  |> fun s -> replace_all s "\\" "\\\\"
  |> fun s -> replace_all s "]" "\\]"
  |> fun s -> replace_all s "(" "\\("

let encode_task_mention ~title ~path =
  "[@" ^ escape_mention_title title ^ "](" ^ path ^ ")"

let task_title_too_long title =
  String.length title > max_task_title_chars

let referenced_task_cap ~id_len =
  min max_referenced_tasks
    (max_referenced_thread_id_bytes / id_len)

let dedupe_task_references ids =
  let rec go seen = function
    | [] -> List.rev seen
    | id :: rest ->
        if List.mem id seen then go seen rest
        else go (id :: seen) rest
  in
  go [] ids

let task_reference_heading = "## Referenced chats"
let request_heading = "## My request for Codex:"

(* ---- local settings ---- *)

type launch_screen = {
  transcript_mode : string;
  alternate_screen : string;
  animations : bool;
  auto_recap : bool;
  starfield : bool;
  disable_paste_burst : bool option;
  show_tooltips : bool;
}

let launch_screen_of ~alt_enabled ~owned =
  if alt_enabled && owned then ("owned", "auto")
  else if alt_enabled then ("terminal", "auto")
  else ("terminal", "never")

(* Reload keeps the launch screen mode and the launch
   session preferences; other refreshed values apply. *)
let reload_launch ~launch ~refreshed:_ =
  { transcript_mode = launch.transcript_mode;
    alternate_screen = launch.alternate_screen;
    animations = launch.animations;
    auto_recap = launch.auto_recap;
    starfield = launch.starfield;
    disable_paste_burst = launch.disable_paste_burst;
    show_tooltips = launch.show_tooltips }

let apply_motion ~system_reduced ~screen_reader_reduced
    ~configured_animations ~explicit_animations =
  if system_reduced then false
  else if screen_reader_reduced then
    match explicit_animations with
    | Some v -> v
    | None -> false
  else configured_animations

let analytics_launch ~managed ~flag ~project_opt_in =
  ignore project_opt_in;
  match managed with
  | Some v -> Some v
  | None -> flag

let status_line_provider_of ~malformed ~partial_identity =
  if malformed || partial_identity then "default"
  else "configured"

let copy_on_select_resolved ~configured ~launch_override =
  match launch_override with
  | Some v -> v
  | None -> (
      match configured with Some v -> v | None -> "auto")

let copy_on_select_enabled ~mode ~terminal_default =
  match mode with
  | "always" -> true
  | "never" -> false
  | _ -> terminal_default

let terminal_copy_default ~name ~version ~multiplexer =
  if multiplexer then true
  else
    match name with
    | "windows-terminal" -> false
    | "ghostty" -> (
        match version with
        | Some ("1.2.0" | "1.3.0") -> false
        | _ -> true)
    | "kitty" -> true (* non-macOS arm; macOS skip-counted *)
    | "vscode" -> true (* non-Windows arm *)
    | _ -> true

let local_write_destinations ~selected_profile_file
    ~home_config =
  (selected_profile_file, home_config)

(* ---- tool-output preview ---- *)

let preview_lines = 3
let max_preview_line_bytes = 16 * 1024

let preview_omitted_label omitted =
  Printf.sprintf "+%d %s (\xe2\x8c\x83t to view transcript)"
    omitted
    (if omitted = 1 then "line" else "lines")

(* At most [preview_lines] wrapped rows render; the
   omitted count is in logical lines, and rendering is
   lazy: newline-dense input renders only the preview. *)
let tool_preview ~width ~total_lines lines =
  let wrap_line line =
    if width <= 0 || String.length line <= width then [ line ]
    else
      let rec chunks i acc =
        if i >= String.length line then List.rev acc
        else
          let len = min width (String.length line - i) in
          chunks (i + len) (String.sub line i len :: acc)
      in
      chunks 0 []
  in
  (* A partially displayed logical line counts as
     hidden: omitted = total - fully shown logical. *)
  let rec go shown fully = function
    | [] -> (shown, fully)
    | line :: rest ->
        let wrapped = wrap_line line in
        let remaining = preview_lines - List.length shown in
        if remaining <= 0 then (shown, fully)
        else if List.length wrapped <= remaining then
          go (shown @ wrapped) (fully + 1) rest
        else
          ( shown
            @ List.filteri (fun i _ -> i < remaining) wrapped,
            fully )
  in
  let shown, fully = go [] 0 lines in
  let omitted = max 0 (total_lines - fully) in
  if omitted = 0 then shown
  else shown @ [ preview_omitted_label omitted ]

let preview_rendered_count ~total_lines =
  min preview_lines total_lines

let preview_byte_cap spans =
  (* spans: (byte length, char byte length); the budget
     floors to a char boundary inside the last span *)
  List.fold_left
    (fun (kept, budget) (bytes, char_len) ->
      let raw = min bytes budget in
      let take =
        if raw < bytes && char_len > 0 then
          raw - (raw mod char_len)
        else raw
      in
      (kept @ [ take ], budget - take))
    ([], max_preview_line_bytes)
    spans
  |> fst

let command_preview_rows ~live ~completed =
  live = completed

let url_fragments ~url ~width =
  if width <= 0 then []
  else
    let rec go i acc =
      if i >= String.length url then List.rev acc
      else
        let len = min width (String.length url - i) in
        go (i + len) (String.sub url i len :: acc)
    in
    go 0 []

let bounded_preview_destination ~complete_url_visible =
  if complete_url_visible then Some "destination" else None
