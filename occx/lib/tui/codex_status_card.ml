(* /status card depth transcription (T7 stub-clearing).
   Upstream: codex-rs/tui/src/status/{mod,account,card,
   format,helpers,rate_limits,remote_connection,
   thread_usage}.rs at 52baeae. Borderless summary, values
   wrap without truncating paths/IDs (mod.rs).
   ococ reuse: none (codex surface); token formatting shape
   shared with Codex_text.format_tokens_compact. *)

(* ---- account.rs ---- *)
type account_display = Chatgpt_account | Api_key_account

(* ---- helpers.rs ---- *)
(* SubscriptionDisplay::Status.label (subscription.rs)
   over PlanType::from_raw_value keys: team/self-serve
   usage-based read Business, business reads Enterprise,
   self-serve prolite reads Business Premium, edu/sci
   keep their detail, anything else is Unknown. *)
let plan_type_display_name plan =
  match String.lowercase_ascii plan with
  | "free" -> "Free"
  | "go" -> "Go"
  | "plus" -> "Plus"
  | "pro" -> "Pro 200"
  | "prolite" -> "Pro 100"
  | "promax" -> "Pro 500"
  | "team" | "self_serve_business_usage_based" -> "Business"
  | "business" -> "Enterprise"
  | "self_serve_business_prolite" -> "Business Premium"
  | "enterprise_cbp_automation" -> "Enterprise (Automation)"
  | "enterprise" | "hc" | "ent26"
  | "enterprise_cbp_usage_based" | "hc_consumption" | "law"
  | "finserv" ->
      "Enterprise"
  | "education" | "edu" -> "Edu"
  | "edu_plus" -> "Edu Plus"
  | "edu_pro" -> "Edu Pro"
  | "sci" -> "Academic Researchers"
  | "sci_plus" -> "Academic Researchers Plus"
  | _ -> "Unknown"

(* format_tokens_compact: promote values that would round
   to 1000 in the smaller unit; decimals by magnitude;
   trailing zeros trimmed. *)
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
      if scaled < 10. then 2 else if scaled < 100. then 1 else 0
    in
    let formatted = Printf.sprintf "%.*f" decimals scaled in
    let trimmed =
      if String.contains formatted '.' then
        let rec strip s =
          if s = "" then s
          else if s.[String.length s - 1] = '0' then
            strip (String.sub s 0 (String.length s - 1))
          else if s.[String.length s - 1] = '.' then
            String.sub s 0 (String.length s - 1)
          else s
        in
        strip formatted
      else formatted
    in
    trimmed ^ suffix

(* Directory display: home collapses to ~, middle-truncated
   to max width with ".." prefix form (helpers.rs). *)
let format_directory_display ~home directory max_width =
  let collapsed =
    if home <> "" && directory = home then "~"
    else if
      home <> ""
      && String.length directory > String.length home
      && String.sub directory 0 (String.length home) = home
      && directory.[String.length home] = '/'
    then
      "~"
      ^ String.sub directory (String.length home)
          (String.length directory - String.length home)
    else directory
  in
  match max_width with
  | None -> collapsed
  | Some 0 -> ""
  | Some w ->
      if Codex_text.display_width collapsed <= w then collapsed
      else Codex_text.center_truncate_path collapsed w

let normalize_agents_display_path path =
  (* forward slashes, no trailing slash except root *)
  let p =
    String.map (fun c -> if c = '\\' then '/' else c) path
  in
  if String.length p > 1 && p.[String.length p - 1] = '/' then
    String.sub p 0 (String.length p - 1)
  else p

(* compose_agents_summary: global first, then project paths,
   comma-joined; "<none>" when empty. *)
let compose_agents_summary paths =
  match paths with
  | [] -> "<none>"
  | _ ->
      String.concat ", "
        (List.map normalize_agents_display_path paths)

(* helpers.rs compose_agents_summary(config, paths): a path
   whose parent is the cwd shows as its file name; an
   ancestor-of-cwd parent shows as ../<name> per level up;
   a path under the cwd shows cwd-relative; anything else
   goes through format_directory_display (home collapses).
   Foreign-convention paths show their inferred native
   string verbatim.  Order is caller order (global first). *)
type agents_path = Native_path of string | Foreign_path of string

let compose_agents_summary_paths ~home ~cwd paths =
  let parent_of path =
    match String.rindex_opt path '/' with
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)
    | None -> None
  in
  let file_name_of path =
    match String.rindex_opt path '/' with
    | Some i when i + 1 < String.length path ->
        String.sub path (i + 1) (String.length path - i - 1)
    | _ -> "<unknown>"
  in
  let display = function
    | Foreign_path s -> s
    | Native_path p -> (
        match parent_of p with
        | None -> format_directory_display ~home p None
        | Some parent ->
            if parent = cwd then file_name_of p
            else
              let rec climb cur ups =
                if cur = parent then Some ups
                else
                  match parent_of cur with
                  | Some next when next <> cur -> climb next (ups + 1)
                  | _ -> None
              in
              (match climb cwd 0 with
               | Some ups ->
                   let buf = Buffer.create 16 in
                   for _ = 1 to ups do
                     Buffer.add_string buf "../"
                   done;
                   Buffer.add_string buf (file_name_of p);
                   Buffer.contents buf
               | None ->
                   if
                     String.length p > String.length cwd
                     && String.sub p 0 (String.length cwd) = cwd
                     && p.[String.length cwd] = '/'
                   then
                     normalize_agents_display_path
                       (String.sub p (String.length cwd + 1)
                          (String.length p - String.length cwd - 1))
                   else format_directory_display ~home p None))
  in
  match paths with
  | [] -> "<none>"
  | _ -> String.concat ", " (List.map display paths)

let compose_account_display account ~plan =
  match account with
  | None -> None
  | Some Chatgpt_account ->
      Some
        (match plan with
         | Some p -> "ChatGPT (" ^ plan_type_display_name p ^ ")"
         | None -> "ChatGPT")
  | Some Api_key_account -> Some "API key"

(* ---- format.rs ---- *)
type status_field_id =
  | Field_named of string
  | Field_primary of string * int option
  | Field_secondary of string * int option
  | Field_credits of string
  | Field_monthly of string

type status_field = {
  field_id : status_field_id;
  label : string;
  value : string;
}

type report_row = {
  row_field : status_field option;
  row_lines : string list;
}

let spacer_row = { row_field = None; row_lines = [ "" ] }

type field_formatter = {
  indent : string;
  label_width : int;
  value_offset : int;
}

let formatter_new ~indent ~label_width =
  {
    indent;
    label_width;
    value_offset = String.length indent + label_width + 2;
  }

let formatter_value_width f available =
  max 0 (available - f.value_offset)

(* Label padded to label_width, value wrapped with hanging
   indent at value_offset. *)
let formatter_row f ~label ~value ~available_width =
  let value_width = max 1 (formatter_value_width f available_width) in
  let wrapped =
    Codex_text.wrap_line (Codex_text.wrap_options value_width) value
  in
  let label_padded =
    label
    ^ String.concat "" (List.init ((max 0 (f.label_width - String.length label))) (fun _ -> " "))
  in
  let lines =
    List.mapi
      (fun i l ->
        if i = 0 then f.indent ^ label_padded ^ "  " ^ l
        else String.concat "" (List.init (f.value_offset) (fun _ -> " ")) ^ l)
      wrapped
  in
  {
    row_field =
      Some
        {
          field_id = Field_named label;
          label;
          value;
        };
    row_lines = lines;
  }

type status_tab = {
  tab_lines : string list;
  tab_fields : (int * int * status_field) list;
}

let layout_tab rows =
  let lines, fields, _ =
    List.fold_left
      (fun (lines, fields, offset) row ->
        let fields =
          match row.row_field with
          | Some f ->
              fields
              @ [ (offset, offset + List.length row.row_lines, f) ]
          | None -> fields
        in
        ( lines @ row.row_lines,
          fields,
          offset + List.length row.row_lines ))
      ([], [], 0) rows
  in
  { tab_lines = lines; tab_fields = fields }

(* ---- rate_limits.rs ---- *)
let status_limit_bar_segments = 20
let status_limit_bar_filled = "█"
let status_limit_bar_empty = "░"
let rate_limit_stale_threshold_minutes = 15

type rate_limit_window = {
  used_percent : float;
  resets_at : string option;
  window_minutes : int option;
  captured_age_minutes : int;
}

type credits_snapshot = {
  has_credits : bool;
  unlimited : bool;
  balance : string option;
}

type spend_control = {
  percent_remaining : float option;
  details : string;
  spend_label : string;
  less_than_one_percent_left : bool;
  spend_resets_at : string option;
}

type rate_limit_snapshot = {
  limit_id : string;
  limit_name : string;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : credits_snapshot option;
  individual_limit : spend_control option;
}

type rate_limit_row = {
  row_label : string;
  row_value : string;
}

type rate_limit_data =
  | Limits_available of rate_limit_row list
  | Limits_stale of rate_limit_row list
  | Limits_unavailable
  | Limits_missing

let render_limit_progress_bar percent_remaining segments =
  let pct = max 0. (min 100. percent_remaining) in
  let filled =
    int_of_float (Float.round (pct /. 100. *. float_of_int segments))
  in
  "["
  ^ String.concat "" (List.init filled (fun _ -> status_limit_bar_filled))
  ^ String.concat ""
      (List.init (segments - filled) (fun _ -> status_limit_bar_empty))
  ^ "]"

let render_status_limit_progress_bar pct =
  render_limit_progress_bar pct status_limit_bar_segments

let format_status_limit_summary percent_remaining =
  if percent_remaining < 1. && percent_remaining > 0. then
    "<1% left"
  else Printf.sprintf "%d%% left" (int_of_float (Float.round percent_remaining))

let window_label minutes =
  match minutes with
  | Some 300 -> "5h limit"
  | Some 10080 -> "Weekly limit"
  | Some m when m mod 1440 = 0 ->
      Printf.sprintf "%dd limit" (m / 1440)
  | Some m when m mod 60 = 0 -> Printf.sprintf "%dh limit" (m / 60)
  | Some m -> Printf.sprintf "%dm limit" m
  | None -> "Usage limit"

let window_row ~prefix window =
  let remaining = 100. -. window.used_percent in
  {
    row_label = prefix ^ window_label window.window_minutes;
    row_value =
      render_status_limit_progress_bar remaining
      ^ " "
      ^ format_status_limit_summary remaining
      ^ (match window.resets_at with
         | Some at -> Printf.sprintf " (resets %s)" at
         | None -> "");
  }

let format_credit_balance raw =
  match float_of_string_opt raw with
  | None -> None
  | Some v when v <= 0. -> Some "<$0.01"
  | Some v ->
      let dollars = int_of_float v in
      let cents =
        int_of_float (Float.round ((v -. float_of_int dollars) *. 100.))
      in
      Some (Printf.sprintf "$%d.%02d" dollars cents)

let credit_status_value credits =
  if credits.unlimited then Some "Unlimited"
  else if not credits.has_credits then None
  else
    match credits.balance with
    | Some raw -> (
        match format_credit_balance raw with
        | Some formatted -> Some (formatted ^ " credits")
        | None -> Some "Available")
    | None -> Some "Available"

(* compose_rate_limit_data: missing snapshot -> Missing;
   captured older than stale threshold -> Stale. *)
let compose_rate_limit_data snapshot =
  match snapshot with
  | None -> Limits_missing
  | Some snap ->
      let prefix =
        if snap.limit_id = "codex" then ""
        else snap.limit_name ^ " "
      in
      let rows =
        (match snap.primary with
         | Some w -> [ window_row ~prefix w ]
         | None -> [])
        @ (match snap.secondary with
           | Some w ->
               [
                 {
                   (window_row ~prefix w) with
                   row_label =
                     prefix
                     ^ if snap.primary = None then
                         window_label w.window_minutes
                       else "Secondary usage limit";
                 };
               ]
           | None -> [])
        @ (match snap.credits with
           | Some c -> (
               match credit_status_value c with
               | Some v -> [ { row_label = "Credits"; row_value = v } ]
               | None -> [])
           | None -> [])
        @ (match snap.individual_limit with
           | Some s ->
               [
                 {
                   row_label = s.spend_label;
                   row_value =
                     s.details
                     ^ (match s.spend_resets_at with
                        | Some at ->
                            Printf.sprintf " (resets %s)" at
                        | None -> "");
                 };
               ]
           | None -> [])
      in
      let stale =
        List.exists
          (fun w ->
            w.captured_age_minutes
            > rate_limit_stale_threshold_minutes)
          (List.filter_map
             (fun x -> x)
             [ snap.primary; snap.secondary ])
      in
      if rows = [] then Limits_unavailable
      else if stale then Limits_stale rows
      else Limits_available rows

(* ---- card.rs ---- *)
let chatgpt_usage_url = "https://chatgpt.com/settings/usage"
let tab_titles = [ "Overview"; "Configuration"; "Session" ]

type status_layout = Layout_tabs | Layout_full_report

type context_window_data = {
  percent_remaining : int;
  tokens_in_context : int;
  window : int;
}

type token_usage_data = {
  total : int;
  input : int;
  output : int;
  context_window : context_window_data option;
}

let token_usage_line u =
  Printf.sprintf "%s total  (%s input + %s output)"
    (format_tokens_compact u.total)
    (format_tokens_compact u.input)
    (format_tokens_compact u.output)

let context_window_line u =
  match u.context_window with
  | None -> None
  | Some cw ->
      Some
        (Printf.sprintf "%d%% left (%s used / %s)"
           cw.percent_remaining
           (format_tokens_compact cw.tokens_in_context)
           (format_tokens_compact cw.window))

(* Permission summary wording (card.rs). *)
let status_permission_summary ~sandbox ~network =
  match (sandbox, network) with
  | "read-only", true -> "read-only with network access"
  | "read-only", false -> "read-only"
  | "workspace-write", true -> "workspace with network access"
  | "workspace-write", false -> "workspace"
  | "danger-full-access", _ -> "full access"
  | _, true -> "custom permissions with network access"
  | _, false -> "custom permissions"

let decorate_workspace_sandbox_label sandbox suffix =
  match suffix with
  | Some s -> sandbox ^ " [" ^ s ^ "]"
  | None -> sandbox

type status_report = {
  model_id : string;
  model_name : string;
  model_details : string list;
  directory : string;
  permissions : string;
  agents_summary : string;
  collaboration_mode : string option;
  model_provider : string option;
  uses_chatgpt_quota : bool;
  thread_name : string option;
  session_id : string option;
  forked_from : string option;
  token_usage : token_usage_data;
  rate_limits : rate_limit_data;
  refreshing_rate_limits : bool;
}

let usage_url r =
  if r.uses_chatgpt_quota then Some chatgpt_usage_url else None

let rate_limit_section_lines r =
  match r.rate_limits with
  | Limits_missing -> [ "Limits: data not available yet" ]
  | Limits_unavailable ->
      [ "Limits: not available for this account" ]
  | Limits_available rows | Limits_stale rows ->
      let stale_note =
        match r.rate_limits with
        | Limits_stale _ ->
            [
              "Warning: limits may be stale - run /status again shortly.";
            ]
        | _ -> []
      in
      List.map
        (fun row -> row.row_label ^ ": " ^ row.row_value)
        rows
      @ stale_note
      @ if r.refreshing_rate_limits then
          [ "refresh requested; run /status again shortly." ]
        else []

(* FullReport order: configuration, session, overview
   (card.rs display_lines). *)
let status_sections r =
  let overview =
    [ "model: " ^ r.model_name ]
    @ List.map (fun d -> "  " ^ d) r.model_details
    @ [ "tokens: " ^ token_usage_line r.token_usage ]
    @ (match context_window_line r.token_usage with
       | Some l -> [ "context: " ^ l ]
       | None -> [])
    @ rate_limit_section_lines r
  in
  let configuration =
    [
      "workdir: " ^ r.directory;
      "permissions: " ^ r.permissions;
      "agents: " ^ r.agents_summary;
    ]
    @ (match r.model_provider with
       | Some p -> [ "provider: " ^ p ]
       | None -> [])
    @ (match r.collaboration_mode with
       | Some m -> [ "collaboration: " ^ m ]
       | None -> [])
  in
  let session =
    (match r.thread_name with
     | Some n -> [ "thread: " ^ n ]
     | None -> [])
    @ (match r.session_id with
       | Some id -> [ "session: " ^ id ]
       | None -> [])
    @ (match r.forked_from with
       | Some id -> [ "forked from: " ^ id ]
       | None -> [])
  in
  (overview, configuration, session)

let status_display_lines r =
  let overview, configuration, session = status_sections r in
  configuration @ session @ overview

let status_copy_text r = String.concat "\n" (status_display_lines r)

(* ---- remote_connection.rs ---- *)
type remote_connection = {
  address : string;
  version : string option;
  is_local_daemon : bool;
  is_managed_daemon : bool;
}

let remote_connection_value c =
  c.address
  ^ (match c.version with
     | Some v -> " (v" ^ v ^ ")"
     | None -> "")

(* server_version_notice: older/different comparison against
   client release. *)
let compare_versions a b =
  let parts s =
    String.split_on_char '.' s
    |> List.map (fun p ->
           match int_of_string_opt p with Some n -> n | None -> 0)
  in
  compare (parts a) (parts b)

let server_version_notice ~client ~server =
  match server with
  | None -> None
  | Some server ->
      if server = client then None
      else
        let comparison =
          if compare_versions server client < 0 then "older than"
          else "different from"
        in
        Some
          (Printf.sprintf
             "A background Codex service is running v%s, %s your Codex CLI v%s."
             server comparison client)

(* sanitized_websocket_url: strip userinfo/query/fragment. *)
let sanitized_websocket_url raw =
  let strip_from s chars =
    let rec find i =
      if i >= String.length s then String.length s
      else if List.mem s.[i] chars then i
      else find (i + 1)
    in
    String.sub s 0 (find 0)
  in
  let no_frag = strip_from raw [ '#'; '?' ] in
  match String.index_opt no_frag '@' with
  | None -> Some no_frag
  | Some at -> (
      match String.index_opt no_frag '/' with
      | Some slash when slash < at ->
          (* @ in path, keep *)
          Some no_frag
      | _ ->
          let scheme_end =
            let rec find i =
              if i + 2 < String.length no_frag
                 && String.sub no_frag i 3 = "://"
              then i + 3
              else if i >= String.length no_frag then 0
              else find (i + 1)
            in
            find 0
          in
          Some
            (String.sub no_frag 0 scheme_end
            ^ String.sub no_frag (at + 1)
                (String.length no_frag - at - 1)))

(* ---- thread_usage.rs ---- *)
let reasoning_order =
  [
    "None"; "Minimal"; "Light"; "Medium"; "High"; "Extra High";
    "Max"; "Ultra";
  ]

let speed_order = [ "Fast mode"; "Ultrafast"; "Standard" ]
let models_label = "  Models"
let reasoning_label = "  Reasoning"
let speed_label = "  Speed"
let billed_tokens_label = "  Billed tokens"

type breakdown_dimension = Dim_model | Dim_reasoning | Dim_speed

let dimension_order = function
  | Dim_reasoning -> reasoning_order
  | Dim_speed -> speed_order
  | Dim_model -> []

let compare_breakdown_names dim a b =
  let order = dimension_order dim in
  let pos name =
    let rec find i = function
      | [] -> max_int
      | x :: xs -> if x = name then i else find (i + 1) xs
    in
    find 0 order
  in
  let c = compare (pos a) (pos b) in
  if c <> 0 then c else compare a b

(* format_credit_micros (thread_usage.rs): credits with
   one rounded decimal, K/M/B/T units, negatives clamp
   to zero.  format_estimated_usd_micros: None when
   negative, sub-cent precision below a cent, else ~$
   rounded to cents. *)
let format_credit_micros micros =
  let micros = max micros 0 in
  let units =
    [ (1_000_000_000_000_000_000, "T");
      (1_000_000_000_000_000, "B"); (1_000_000_000_000, "M");
      (1_000_000_000, "K") ]
  in
  let unit, suffix =
    match List.find_opt (fun (unit, _) -> micros >= unit) units with
    | Some found -> found
    | None -> (1_000_000, "")
  in
  let tenths =
    (micros / unit) * 10 + ((micros mod unit) * 10 + unit / 2) / unit
  in
  let whole = tenths / 10 and fraction = tenths mod 10 in
  if fraction = 0 then Printf.sprintf "%d%s" whole suffix
  else Printf.sprintf "%d.%d%s" whole fraction suffix

let format_estimated_usd_micros micros =
  if micros < 0 then None
  else if micros > 0 && micros < 100 then
    Some (Printf.sprintf "~$0.%06d" micros)
  else if micros > 0 && micros < 10_000 then
    Some (Printf.sprintf "~$0.%04d" ((micros + 50) / 100))
  else
    let cents = (micros + 5_000) / 10_000 in
    Some (Printf.sprintf "~$%d.%02d" (cents / 100) (cents mod 100))

(* thread_cost_micros: native USD plans use server-reported
   amount when available. *)
let thread_cost_micros ~native_usd_plan ~native_micros ~estimated_micros =
  if native_usd_plan then
    match native_micros with
    | Some _ as m -> m
    | None -> estimated_micros
  else estimated_micros

type usage_group = {
  group_name : string;
  group_tokens : int;
  group_cost_micros : int option;
}

let grouped_usage_line dim groups =
  let sorted =
    List.sort
      (fun a b -> compare_breakdown_names dim a.group_name b.group_name)
      groups
  in
  match sorted with
  | [] -> None
  | _ ->
      Some
        (String.concat ", "
           (List.map
              (fun g ->
                Printf.sprintf "%s %s" g.group_name
                  (format_tokens_compact g.group_tokens))
              sorted))
