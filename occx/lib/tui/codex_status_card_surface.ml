(* Status card surface: report state, token/context spans,
   rate-limit rows, permission label, tab/full-report section
   assembly and copy text.
   Upstream: status/card.rs non-test residual body
   (22 declarations; cfg(test) new_status_output* included as
   registered) at 52baeae.  Lines are styled span lists;
   account/model/directory composition, rate-limit data
   composition, thread-usage rows and final wrapping are host
   hooks with upstream guard order preserved.
   ococ overlap: tui_dialog card shape; content is codex. *)

let chatgpt_usage_url = "https://chatgpt.com/settings/usage"
let tab_titles = [ "Overview"; "Configuration"; "Session" ]

type span = { span_text : string; span_style : string }
type line = span list
let span text style = { span_text = text; span_style = style }
let plain text = span text ""
let dim text = span text "dim"
let line_text l = String.concat "" (List.map (fun s -> s.span_text) l)
let line_width l =
  List.fold_left (fun a s -> a + String.length s.span_text) 0 l

type status_context_window_data = {
  percent_remaining : int;
  tokens_in_context : int;
  window : int;
}

type status_token_usage_data = {
  total : int;
  input : int;
  output : int;
  context_window : status_context_window_data option;
}

type account_display =
  | Account_chatgpt of {
      email : string option;
      plan : string option;
      workspace : string option;
    }
  | Account_api_key

type rate_limit_value =
  | Limit_window of {
      percent_used : float;
      less_than_one_percent_left : bool;
      resets_at : string option;
      details : string option;
    }
  | Limit_text of string

type rate_limit_row = {
  field_id : string option;
  row_label : string;
  row_value : rate_limit_value;
}

type rate_limit_data =
  | Limits_available of rate_limit_row list
  | Limits_stale of rate_limit_row list
  | Limits_unavailable
  | Limits_missing

type status_rate_limit_state = {
  account : account_display option;
  rate_limits : rate_limit_data;
  refreshing_rate_limits : bool;
}

let update_quota_plan state quota_plan_display =
  match (state.account, quota_plan_display) with
  | Some (Account_chatgpt a), Some plan ->
      { state with
        account = Some (Account_chatgpt { a with plan = Some plan }) }
  | _ -> state

type status_layout = Layout_tabs | Layout_full_report

type remote_connection = {
  is_local_daemon : bool;
  address : string;
  version : string option;
}

type status_report = {
  model_id : string;
  model_name : string;
  model_details : string list;
  directory : string;
  permissions : string;
  agents_summary : string;
  collaboration_mode : string option;
  model_provider : string option;
  remote_connection : remote_connection option;
  uses_chatgpt_quota : bool;
  thread_name : string option;
  session_id : string option;
  forked_from : string option;
  token_usage : status_token_usage_data;
  rate_limit_state : status_rate_limit_state;
  thread_usage_labels : string list;
  thread_usage_rows : (string * line) list;
}

let usage_url report ~member_usage_hidden =
  if report.uses_chatgpt_quota && not member_usage_hidden then
    Some chatgpt_usage_url
  else None

let trim_end s =
  let n = ref (String.length s) in
  while !n > 0
        && (s.[!n - 1] = ' ' || s.[!n - 1] = '\t' || s.[!n - 1] = '\r')
  do
    decr n
  done;
  String.sub s 0 !n

let trim s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\t') do
    incr i
  done;
  trim_end (String.sub s !i (n - !i))

let copy_text_of_lines lines =
  trim (String.concat "\n" (List.map (fun l -> trim_end (line_text l)) lines))

(* reserve_thread_usage_label_width / set_thread_usage delegate
   to StatusThreadUsage; represented as explicit effects. *)
type thread_usage_effect =
  | Reserve_label_width
  | Set_estimate of string option * string option

let reserve_thread_usage_label_width _report = Reserve_label_width
let set_thread_usage _report estimate plan = Set_estimate (estimate, plan)

let finish_rate_limit_refresh report ~snapshot_count ~compose_single
    ~compose_many ~quota_plan_display =
  let rate_limits =
    if snapshot_count <= 1 then compose_single () else compose_many ()
  in
  let state =
    { report.rate_limit_state with rate_limits;
                                  refreshing_rate_limits = false }
  in
  { report with
    rate_limit_state = update_quota_plan state quota_plan_display }

let format_tokens_compact value =
  let value = max 0 value in
  if value = 0 then "0"
  else if value < 1_000 then string_of_int value
  else
    let v = float_of_int value in
    let scaled, suffix =
      if value >= 999_500_000_000 then (v /. 1e12, "T")
      else if value >= 999_500_000 then (v /. 1e9, "B")
      else if value >= 999_500 then (v /. 1e6, "M")
      else (v /. 1e3, "K")
    in
    let decimals =
      if scaled < 10.0 then 2 else if scaled < 100.0 then 1 else 0
    in
    let text = Printf.sprintf "%.*f" decimals scaled in
    let text =
      if String.contains text '.' then trim_end
        (let t = ref text in
         while String.length !t > 0 && !t.[String.length !t - 1] = '0' do
           t := String.sub !t 0 (String.length !t - 1)
         done;
         if String.length !t > 0 && !t.[String.length !t - 1] = '.' then
           String.sub !t 0 (String.length !t - 1)
         else !t)
      else text
    in
    text ^ suffix

let token_usage_spans report =
  let u = report.token_usage in
  [ plain (format_tokens_compact u.total); plain " total ";
    dim " ("; dim (format_tokens_compact u.input); dim " input";
    dim " + "; dim (format_tokens_compact u.output); dim " output";
    dim ")" ]

let context_window_spans report =
  Option.map
    (fun c ->
      [ plain (Printf.sprintf "%d%% left" c.percent_remaining);
        dim " ("; dim (format_tokens_compact c.tokens_in_context);
        dim " used / "; dim (format_tokens_compact c.window); dim ")" ])
    report.token_usage.context_window

(* FieldFormatter (status/format.rs) shape. *)
type field_formatter = {
  indent : string;
  label_width : int;
  value_offset : int;
  value_indent : string;
}

let formatter_from_labels labels max_label_width indent =
  let label_width =
    List.fold_left (fun a l -> max a (String.length l)) 0 labels
    |> min max_label_width
  in
  let value_offset = String.length indent + label_width + 1 + 2 in
  { indent; label_width; value_offset;
    value_indent = String.make value_offset ' ' }

let formatter_value_width f available = max 0 (available - f.value_offset)

let label_span f label =
  let pad = max 0 (f.label_width - String.length label) in
  span (f.indent ^ label ^ ":" ^ String.make (pad + 2) ' ') "label"

let full_spans f label value_spans = label_span f label :: value_spans
let continuation f spans = dim f.value_indent :: spans

type report_row = {
  field : (string * string * string) option; (* id, label, value *)
  row_lines : line list;
}

let row f label spans =
  { field = Some (label, label, line_text spans);
    row_lines = [ full_spans f label spans ] }

let row_with_value f label spans value =
  { field = Some (label, label, value);
    row_lines = [ full_spans f label spans ] }

let spacer_row = { field = None; row_lines = [ [] ] }

let wrap_words ~width text =
  (* textwrap Options::break_words(false) shape. *)
  let width = max 1 width in
  let words =
    List.filter (fun w -> w <> "") (String.split_on_char ' ' text)
  in
  let rec go cur cur_len = function
    | [] -> if cur = [] then [] else [ String.concat " " (List.rev cur) ]
    | w :: rest ->
        let wl = String.length w in
        if cur = [] then go [ w ] wl rest
        else if cur_len + 1 + wl <= width then
          go (w :: cur) (cur_len + 1 + wl) rest
        else
          String.concat " " (List.rev cur) :: go [ w ] wl rest
  in
  go [] 0 words

let format_status_limit_summary percent_remaining =
  Printf.sprintf "%.0f%% left" percent_remaining

let render_status_limit_progress_bar percent_remaining =
  let segments = 20 in
  let filled =
    int_of_float
      (Float.round (percent_remaining /. 100.0 *. float_of_int segments))
    |> max 0 |> min segments
  in
  "["
  ^ String.concat ""
      (List.init segments (fun i -> if i < filled then "█" else "░"))
  ^ "]"

let format_limit_rows _report rows available_inner_width formatter =
  List.map
    (fun r ->
      let lines, value =
        match r.row_value with
        | Limit_window w ->
            let percent_remaining =
              Float.max 0.0 (Float.min 100.0 (100.0 -. w.percent_used))
            in
            let summary =
              if w.less_than_one_percent_left then "<1% left"
              else format_status_limit_summary percent_remaining
            in
            let full_value_spans =
              [ plain (render_status_limit_progress_bar percent_remaining);
                plain " "; plain summary ]
            in
            (* Narrow: keep the percentage, drop the fixed bar. *)
            let value_spans =
              if line_width full_value_spans
                 <= formatter_value_width formatter available_inner_width
              then full_value_spans
              else [ plain summary ]
            in
            let base_spans = full_spans formatter r.row_label value_spans in
            let value = ref summary in
            let lines = ref [] in
            (match w.resets_at with
             | Some resets_at ->
                 let reset_text = "(resets " ^ resets_at ^ ")" in
                 value := !value ^ " " ^ reset_text;
                 let inline_spans =
                   base_spans @ [ dim " "; dim reset_text ]
                 in
                 if line_width inline_spans <= available_inner_width then
                   lines := [ inline_spans ]
                 else begin
                   lines := [ base_spans ];
                   let reset_width =
                     max 1
                       (formatter_value_width formatter
                          available_inner_width)
                   in
                   lines :=
                     !lines
                     @ List.map
                         (fun wrapped ->
                           continuation formatter [ dim wrapped ])
                         (wrap_words ~width:reset_width reset_text)
                 end
             | None -> lines := [ base_spans ]);
            (match w.details with
             | Some details ->
                 value := !value ^ " " ^ details;
                 let detail_width =
                   max 1
                     (formatter_value_width formatter available_inner_width)
                 in
                 lines :=
                   !lines
                   @ List.map
                       (fun wrapped ->
                         continuation formatter [ dim wrapped ])
                       (wrap_words ~width:detail_width details)
             | None -> ());
            (!lines, !value)
        | Limit_text text ->
            ( [ full_spans formatter r.row_label [ plain text ] ], text )
      in
      { field =
          Option.map (fun id -> (id, r.row_label, value)) r.field_id;
        row_lines = lines })
    rows

let rate_limit_rows report state available_inner_width formatter =
  match state.rate_limits with
  | Limits_available [] ->
      [ row formatter "Limits"
          [ dim "not available for this account" ] ]
  | Limits_available rows ->
      format_limit_rows report rows available_inner_width formatter
  | Limits_stale rows ->
      format_limit_rows report rows available_inner_width formatter
      @ [ row formatter "Warning"
            [ dim
                (if state.refreshing_rate_limits then
                   "limits may be stale - run /status again shortly."
                 else "limits may be stale - start new turn to refresh.") ] ]
  | Limits_unavailable ->
      [ row formatter "Limits"
          [ dim "not available for this account" ] ]
  | Limits_missing ->
      [ row formatter "Limits"
          [ dim
              (if state.refreshing_rate_limits then
                 "refresh requested; run /status again shortly."
               else "data not available yet") ] ]

let push_label labels seen label =
  if List.mem label seen then (labels, seen)
  else (labels @ [ label ], label :: seen)

let collect_rate_limit_labels _report state seen labels =
  let add_all labels seen ls =
    List.fold_left
      (fun (labels, seen) l -> push_label labels seen l)
      (labels, seen) ls
  in
  match state.rate_limits with
  | Limits_available [] -> push_label labels seen "Limits"
  | Limits_available rows ->
      add_all labels seen (List.map (fun r -> r.row_label) rows)
  | Limits_stale rows ->
      let labels, seen =
        add_all labels seen (List.map (fun r -> r.row_label) rows)
      in
      push_label labels seen "Warning"
  | Limits_unavailable | Limits_missing -> push_label labels seen "Limits"

let workspace_root_suffix workspace_roots cwd =
  let extra =
    List.filter (fun root -> root <> cwd) workspace_roots
  in
  if extra = [] then None
  else Some (" [" ^ String.concat ", " extra ^ "]")

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let decorate_workspace_sandbox_label sandbox suffix =
  match suffix with
  | Some suffix when starts_with ~prefix:"workspace" sandbox ->
      sandbox ^ suffix
  | _ -> sandbox

let built_in_read_only = ":read-only"
let built_in_workspace = ":workspace"
let built_in_danger_full_access = ":danger-full-access"

(* approval_policy: "untrusted"|"on_request"|"granular"|"never";
   permission_profile_disabled: profile == Disabled. *)
let status_permissions_label active_id ~permission_profile_disabled
    ~approval_policy ~sandbox ~approval ~workspace_root_suffix:suffix =
  let suffix_or_empty = Option.value suffix ~default:"" in
  match active_id with
  | Some id when id = built_in_read_only ->
      let label =
        if sandbox = "read-only with network access" then
          "Read Only with network access"
        else "Read Only"
      in
      Some (Printf.sprintf "%s (%s)" label approval)
  | Some id when id = built_in_workspace -> (
      match sandbox with
      | "workspace" ->
          Some (Printf.sprintf "Workspace%s (%s)" suffix_or_empty approval)
      | "workspace with network access" ->
          Some
            (Printf.sprintf "Workspace with network access%s (%s)"
               suffix_or_empty approval)
      | _ -> None)
  | Some id
    when id = built_in_danger_full_access && permission_profile_disabled ->
      Some
        (if approval_policy = "never" then "Full Access"
         else Printf.sprintf "No Sandbox (%s)" approval)
  | Some id ->
      Some
        (match suffix with
         | Some roots when starts_with ~prefix:"workspace" sandbox ->
             Printf.sprintf "Profile %s (workspace roots%s, %s)" id roots
               approval
         | _ -> Printf.sprintf "Profile %s (%s)" id approval)
  | None -> None

let status_permissions_label_full active_id ~permission_profile_disabled
    ~approval_policy ~sandbox ~approval ~workspace_root_suffix:suffix =
  match
    status_permissions_label active_id ~permission_profile_disabled
      ~approval_policy ~sandbox ~approval ~workspace_root_suffix:suffix
  with
  | Some label -> label
  | None ->
      let suffix_or_empty = Option.value suffix ~default:"" in
      if sandbox = "read-only" then
        Printf.sprintf "Read Only (%s)" approval
      else if approval_policy = "on_request" && sandbox = "workspace" then
        Printf.sprintf "Workspace%s (%s)" suffix_or_empty approval
      else if approval_policy = "never" && permission_profile_disabled
      then "Full Access"
      else
        Printf.sprintf "Custom (%s, %s)"
          (decorate_workspace_sandbox_label sandbox suffix)
          approval

(* Constructor inputs mirroring StatusReport::new's config
   reads; composition helpers are hooks. *)
type new_inputs = {
  cwd : string;
  model_id : string;
  model_name : string;
  model_provider_id : string option;
  wire_api_responses : bool;
  reasoning_effort : string option;
  reasoning_effort_override : string option option;
  reasoning_summary : string option;
  remote_connection : remote_connection option;
  permissions_label : string option; (* None: no confirmed snapshot *)
  account : account_display option;
  workspace_matches_provider : bool;
  uses_chatgpt_quota : bool;
  session_id : string option;
  thread_name : string option;
  forked_from : string option;
  collaboration_mode : string option;
  agents_summary : string;
  total_usage : int * int * int; (* blended, non-cached input, output *)
  context_window : status_context_window_data option;
  rate_limits : rate_limit_data;
  quota_plan_display : string option;
  refreshing_rate_limits : bool;
  compose_model_display : string -> (string * string) list -> string * string list;
}

let new_status_report inputs =
  let model_provider =
    match inputs.model_provider_id with
    | Some id when trim id <> "" -> Some id
    | _ -> None
  in
  let config_entries =
    [ ("workdir", inputs.cwd); ("model", inputs.model_name) ]
    @ (match model_provider with
       | Some id -> [ ("provider", id) ]
       | None -> [])
  in
  let config_entries =
    if inputs.wire_api_responses then
      let effort =
        match inputs.reasoning_effort_override with
        | Some override -> override
        | None -> inputs.reasoning_effort
      in
      config_entries
      @ [ ("reasoning effort", Option.value effort ~default:"none") ]
      @ (if inputs.remote_connection = None then
           [ ( "reasoning summaries",
               Option.value inputs.reasoning_summary ~default:"auto" ) ]
         else [])
    else config_entries
  in
  let model_name, model_details =
    inputs.compose_model_display inputs.model_name config_entries
  in
  let permissions =
    Option.value inputs.permissions_label ~default:"Unknown"
  in
  let account =
    match (inputs.workspace_matches_provider, inputs.account) with
    | false, Some (Account_chatgpt a) ->
        Some (Account_chatgpt { a with workspace = None })
    | _, account -> account
  in
  let total, input, output = inputs.total_usage in
  let rate_limit_state =
    update_quota_plan
      { account; rate_limits = inputs.rate_limits;
        refreshing_rate_limits = inputs.refreshing_rate_limits }
      inputs.quota_plan_display
  in
  { model_id = inputs.model_id; model_name; model_details;
    directory = inputs.cwd; permissions;
    agents_summary = inputs.agents_summary;
    collaboration_mode = inputs.collaboration_mode; model_provider;
    remote_connection = inputs.remote_connection;
    uses_chatgpt_quota = inputs.uses_chatgpt_quota;
    thread_name = inputs.thread_name; session_id = inputs.session_id;
    forked_from = inputs.forked_from;
    token_usage =
      { total; input; output; context_window = inputs.context_window };
    rate_limit_state; thread_usage_labels = []; thread_usage_rows = [] }

(* cfg(test) upstream wrappers: single snapshot, no remote,
   agents "<none>", not refreshing. *)
let new_status_output_with_rate_limits inputs =
  new_status_report
    { inputs with remote_connection = None; agents_summary = "<none>" }

let new_status_output inputs = new_status_output_with_rate_limits inputs

type status_tab = {
  tab_lines : line list;
  tab_fields : ((int * int) * (string * string * string)) list;
}

let layout_rows formatter rows available_width indent =
  ignore (formatter, available_width, indent);
  let lines = List.concat_map (fun r -> r.row_lines) rows in
  let fields =
    let rec go idx acc = function
      | [] -> List.rev acc
      | r :: rest ->
          let n = List.length r.row_lines in
          let acc =
            match r.field with
            | Some f -> ((idx, idx + n), f) :: acc
            | None -> acc
          in
          go (idx + n) acc rest
    in
    go 0 [] rows
  in
  { tab_lines = lines; tab_fields = fields }

let render_sections report width layout ~member_usage_hidden
    ~directory_display ~title_lines ~usage_lines =
  if width = 0 then
    [ { tab_lines = []; tab_fields = [] };
      { tab_lines = []; tab_fields = [] };
      { tab_lines = []; tab_fields = [] } ]
  else
    let tabbed = layout = Layout_tabs in
    let state = report.rate_limit_state in
    let account_value =
      Option.map
        (function
          | Account_chatgpt { email; plan; _ } -> (
              match (email, plan) with
              | Some email, Some plan -> email ^ " (" ^ plan ^ ")"
              | Some email, None -> email
              | None, Some plan -> plan
              | None, None -> "ChatGPT")
          | Account_api_key ->
              "API key configured (run codex login to use ChatGPT)")
        state.account
    in
    let workspace =
      match state.account with
      | Some (Account_chatgpt { workspace; _ }) -> workspace
      | _ -> None
    in
    let labels0 = [ "Model"; "Directory"; "Permissions"; "Agents.md" ] in
    let labels, seen = (labels0, labels0) in
    let add (labels, seen) cond label =
      if cond then push_label labels seen label else (labels, seen)
    in
    let thread_name =
      match report.thread_name with
      | Some name when name <> "" -> Some name
      | _ -> None
    in
    let ls = (labels, seen) in
    let ls = add ls (report.model_provider <> None) "Model provider" in
    let ls = add ls (account_value <> None) "Account" in
    let ls = add ls (workspace <> None) "ChatGPT workspace" in
    let ls = add ls (thread_name <> None) "Thread name" in
    let ls = add ls (report.session_id <> None) "Session" in
    let ls =
      add ls
        (report.session_id <> None && report.forked_from <> None)
        "Forked from"
    in
    let ls =
      add ls (report.collaboration_mode <> None) "Collaboration mode"
    in
    let ls = add ls true "Token usage" in
    let ls =
      add ls (report.token_usage.context_window <> None) "Context window"
    in
    let show_member_usage = not member_usage_hidden in
    let show_rate_limits =
      (not report.uses_chatgpt_quota) || show_member_usage
    in
    let labels, seen =
      if show_rate_limits then
        collect_rate_limit_labels report state (snd ls) (fst ls)
      else ls
    in
    let labels, _seen =
      if show_member_usage then
        List.fold_left
          (fun (labels, seen) l -> push_label labels seen l)
          (labels, seen) report.thread_usage_labels
      else (labels, seen)
    in
    let max_label_width, field_indent =
      if tabbed then (width / 3, "") else (max_int, "  ")
    in
    let formatter =
      formatter_from_labels labels max_label_width field_indent
    in
    let value_width = formatter_value_width formatter width in
    let server =
      match report.remote_connection with
      | None -> []
      | Some remote ->
          let value =
            if remote.is_local_daemon then [ plain "Local background server" ]
            else
              [ plain remote.address ]
              @ (match remote.version with
                 | Some v -> [ dim (" (" ^ v ^ ")") ]
                 | None -> [])
          in
          [ row_with_value formatter "Server" value (line_text value) ]
          @ (if tabbed then [] else [ spacer_row ])
    in
    let model_spans =
      [ plain report.model_name ]
      @ (if report.model_details <> [] then
           [ dim " ("; dim (String.concat ", " report.model_details);
             dim ")" ]
         else [])
    in
    let model =
      row_with_value formatter "Model" model_spans report.model_id
    in
    let overview = if tabbed then server @ [ model ] else [ spacer_row ] in
    let configuration =
      server @ [ model ]
      @ (match report.model_provider with
         | Some p -> [ row formatter "Model provider" [ plain p ] ]
         | None -> [])
      @ [ row_with_value formatter "Directory"
            [ plain directory_display ] report.directory;
          row formatter "Permissions" [ plain report.permissions ];
          row formatter "Agents.md" [ plain report.agents_summary ] ]
    in
    let session =
      (match account_value with
       | Some v -> [ row formatter "Account" [ plain v ] ]
       | None -> [])
      @ (match workspace with
         | Some w -> [ row formatter "ChatGPT workspace" [ plain w ] ]
         | None -> [])
      @ (match thread_name with
         | Some n -> [ row formatter "Thread name" [ plain n ] ]
         | None -> [])
      @ (match report.collaboration_mode with
         | Some m -> [ row formatter "Collaboration mode" [ plain m ] ]
         | None -> [])
      @ (match report.session_id with
         | Some id -> [ row formatter "Session" [ plain id ] ]
         | None -> [])
      @ (if report.session_id <> None then
           match report.forked_from with
           | Some f -> [ row formatter "Forked from" [ plain f ] ]
           | None -> []
         else [])
    in
    let overview =
      (* Hide token usage only for ChatGPT subscribers. *)
      match state.account with
      | Some (Account_chatgpt _) -> overview
      | _ -> overview @ [ row formatter "Token usage" (token_usage_spans report) ]
    in
    let overview =
      match context_window_spans report with
      | None -> overview
      | Some spans ->
          let value = line_text spans in
          let spans =
            if tabbed then
              match report.token_usage.context_window with
              | Some context ->
                  let bar =
                    render_status_limit_progress_bar
                      (float_of_int context.percent_remaining)
                  in
                  if line_width spans + String.length bar / 3 < value_width
                  then plain (bar ^ " ") :: spans
                  else spans
              | None -> spans
            else spans
          in
          overview
          @ [ row_with_value formatter "Context window" spans value ]
    in
    let overview =
      if show_rate_limits then
        overview @ rate_limit_rows report state width formatter
      else overview
    in
    let overview =
      if show_member_usage && report.thread_usage_rows <> [] then
        overview @ [ spacer_row ]
        @ List.map
            (fun (label, spans) -> row formatter label spans)
            report.thread_usage_rows
      else overview
    in
    let indent =
      if width >= String.length field_indent + 2 then field_indent else ""
    in
    let rendered =
      if tabbed then []
      else
        title_lines indent
        @ [ [] ]
        @ (match usage_url report ~member_usage_hidden with
           | Some url -> usage_lines indent url @ [ [] ]
           | None -> [])
    in
    let configuration =
      if rendered <> [] then
        { field = None; row_lines = rendered } :: configuration
      else configuration
    in
    List.map
      (fun rows -> layout_rows formatter rows width indent)
      [ overview; configuration; session ]

let copy_text report ~member_usage_hidden ~directory_display ~title_lines
    ~usage_lines =
  match
    render_sections report max_int Layout_full_report ~member_usage_hidden
      ~directory_display ~title_lines ~usage_lines
  with
  | [ overview; configuration; session ] ->
      copy_text_of_lines
        (configuration.tab_lines @ session.tab_lines @ overview.tab_lines)
  | _ -> ""
