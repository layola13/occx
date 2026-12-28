(* Local slash outcomes, generic picker/onboarding line
   builders, /diff pager, Ctrl-O copy (split from
   codex_dispatch_surfaces for the line cap; upstream
   slash_dispatch.rs / bottom_pane picker surfaces). *)

(* ---- generic picker / slash outcome (moved from
   the session loop to keep it under the line cap) ---- *)

type picker_entry = {
  picker_value : string;
  picker_label : string;
  picker_description : string option;
}

type picker_spec = {
  picker_title : string;
  picker_entries : picker_entry list;
  picker_selected : int;
  picker_numbered : bool;
  picker_hint : string;
  picker_footer_blank : bool;
    (* extra blank row before the hint (experimental) *)
  picker_selected_hints : string list;
    (* per-row hint override (reasoning pickers);
       empty = picker_hint for every row *)
  picker_indent : int;
  picker_keep_composer : bool;
    (* extra left inset (full-access confirmation) *)
  (* returns the follow-up outcome once the user picks *)
  picker_on_select : string -> slash_outcome;
}

and slash_outcome =
  | Slash_done of string list
    (* notice lines committed to the transcript, with a
       "/cmd" echo line before them (status card) *)
  | Slash_notice of string list
    (* notice lines without the echo (goal usage cell) *)
  | Slash_quit
  | Slash_clear
    (* clear transcript, fresh chat (header repaints) *)
  | Slash_picker of picker_spec
  | Slash_skills_list
  | Slash_model_change of {
      model_id : string;
      model_label : string;
      effort : string;
      session_only : bool;
    }
    (* reasoning picker result: session label/notice
       plus config persistence unless session-only *)
  | Slash_permission_requested of string
    (* preset label: session permission state for
       /status + picker current marker *)
  | Slash_skills_toggle
    (* open the $ skill popup (List skills action) *)
  | Slash_unhandled
    (* fall through to the local notice below *)

type local_options = {
  version : string;
  cwd : string;
  cwd_display : string;
  model_label : string;
  session_id : string option;
  status_lines : string list;
  skill_candidates : (string * string option) list;
}


(* Model / reasoning pickers (oracle PTY pass fourteen):
   /model -> Select Model and Effort -> Select Reasoning
   Level for <model> (enter default persists config,
   s = session only, esc back) -> More reasoning...
   opens Advanced Reasoning (Max enter default, Ultra
   enter apply). Current markers come from config
   model/model_reasoning_effort. *)
let model_catalog =
  [ ("gpt-6.1-sol", "GPT-6.1-Sol",
     "Latest workhorse model for coding and everyday work.");
    ("gpt-6-astra", "GPT-6-Astra",
     "Frontier intelligence for the most demanding work.");
    ("gpt-6-sol", "GPT-6-Sol",
     "Previous generation workhorse model.");
    ("gpt-6-luna", "GPT-6-Luna",
     "Fast and affordable model for easier tasks.");
    ("gpt-5.6-sol", "GPT-5.6-Sol",
     "Older generation workhorse model.");
    ("gpt-5.6-terra", "GPT-5.6-Terra",
     "Older balanced model for straightforward work.");
    ("gpt-5.6-luna", "GPT-5.6-Luna",
     "Older fast and efficient model.");
    ("gpt-5.5", "GPT-5.5", "Legacy coding model.") ]

let reasoning_picker model_id model_label =
  let current_effort =
    Codex_session_supply.config_string ""
      "model_reasoning_effort"
  in
  let current_model =
    Codex_session_supply.config_string "" "model"
  in
  let effort_label effort label =
    label
    ^ (if effort = "low" then " (default)" else "")
    ^ (if current_model = Some model_id
          && current_effort = Some effort
       then " (current)"
       else "")
  in
  (* initial selection is the current effort row when
     this model is current (oracle model16 msel frame:
     Medium (current) selected, enter keeps medium);
     otherwise the default row *)
  let selected_of efforts =
    if current_model <> Some model_id then 0
    else
      let rec find i = function
        | [] -> 0
        | effort :: _ when current_effort = Some effort -> i
        | _ :: rest -> find (i + 1) rest
      in
      find 0 efforts
  in
  let advanced =
    { picker_title =
        "Advanced Reasoning\n  \xe2\x9a\xa0 Consumes usage limits faster";
      picker_selected = selected_of [ "max"; "ultra" ];
      picker_numbered = true;
      picker_hint = "enter default \xc2\xb7 s session \xc2\xb7 esc back";
      picker_footer_blank = false;
      picker_selected_hints =
        [ "enter default \xc2\xb7 s session \xc2\xb7 esc back";
          "enter apply \xc2\xb7 s session \xc2\xb7 esc back" ];
      picker_indent = 0;
          picker_keep_composer = false;
      picker_entries =
        [ ("max", "Max",
           "For difficult problems when quality matters more than speed \xc2\xb7 higher usage");
          ("ultra", "Ultra",
           "For demanding work using multiple agents \xc2\xb7 highest usage") ]
        |> List.map (fun (effort, label, desc) ->
               { picker_value =
                   "default\t" ^ model_id ^ "\t" ^ model_label
                   ^ "\t" ^ effort;
                 picker_label = effort_label effort label;
                 picker_description = Some desc });
      picker_on_select =
        (fun v ->
          match String.split_on_char '\t' v with
          | [ mode; id; label; effort ] ->
              Slash_model_change
                { model_id = id; model_label = label; effort;
                  session_only = mode = "session" }
          | _ -> Slash_notice []) }
  in
  { picker_title = "Select Reasoning Level for " ^ model_label;
    picker_selected =
      selected_of [ "low"; "medium"; "high"; "xhigh" ];
    picker_numbered = true;
    picker_hint = "enter default \xc2\xb7 s session \xc2\xb7 esc back";
    picker_footer_blank = false;
    picker_selected_hints =
      [ "enter default \xc2\xb7 s session \xc2\xb7 esc back";
        "enter default \xc2\xb7 s session \xc2\xb7 esc back";
        "enter default \xc2\xb7 s session \xc2\xb7 esc back";
        "enter default \xc2\xb7 s session \xc2\xb7 esc back";
        "enter select \xc2\xb7 esc back" ];
    picker_indent = 0;
          picker_keep_composer = false;
    picker_entries =
      ([ ("low", "Low",
          "Fast responses with lighter reasoning");
         ("medium", "Medium",
          "Balances speed and reasoning depth for everyday tasks");
         ("high", "High",
          "Greater reasoning depth for complex problems");
         ("xhigh", "Extra high",
          "Extra high reasoning depth for complex problems") ]
       |> List.map (fun (effort, label, desc) ->
              { picker_value =
                  "default\t" ^ model_id ^ "\t" ^ model_label
                  ^ "\t" ^ effort;
                picker_label = effort_label effort label;
                picker_description = Some desc }))
      @ [ { picker_value = "more";
            picker_label = "More reasoning\xe2\x80\xa6";
            picker_description =
              Some "Max and Ultra consume usage limits faster" } ];
    picker_on_select =
      (fun v ->
        if v = "more" then Slash_picker advanced
        else
          match String.split_on_char '\t' v with
          | [ mode; id; label; effort ] ->
              Slash_model_change
                { model_id = id; model_label = label; effort;
                  session_only = mode = "session" }
          | _ -> Slash_notice []) }

let model_picker () =
  let current_model =
    Codex_session_supply.config_string "" "model"
  in
  { picker_title = "Select Model and Effort";
    picker_selected = 0;
    picker_numbered = true;
    picker_hint =
      Codex_bottom_pane_live_dispatch.standard_picker_hint;
    picker_footer_blank = false;
    picker_selected_hints = [];
    picker_indent = 0;
          picker_keep_composer = false;
    picker_entries =
      model_catalog
      |> List.map (fun (id, label, desc) ->
             { picker_value = id ^ "\t" ^ label;
               picker_label =
                 label
                 ^ (if current_model = Some id then " (current)"
                    else "");
               picker_description = Some desc });
    picker_on_select =
      (fun v ->
        match String.split_on_char '\t' v with
        | [ id; label ] -> Slash_picker (reasoning_picker id label)
        | _ -> Slash_notice []) }

(* Permissions picker; Full Access first opens the
   indented confirmation (oracle perm14full frame),
   Cancel returns to the preset list. *)
let rec permissions_picker () =
  let perm = Codex_session_supply.permission_state () in
  let presets =
    [ ("Ask for approval",
       "Read and edit workspace files and run commands, with approval required for internet access or edits outside the workspace");
      ("Approve for me",
       "Only ask for actions detected as potentially unsafe");
      ("Full Access",
       "Use with caution: Codex can edit files outside this workspace and access the internet without approval");
      ("Read Only",
       "Read workspace files, with approval required for edits or internet access") ]
    |> List.filter (fun (label, _) ->
           label <> "Approve for me"
           || perm.permission_guardian_enabled)
  in
  let selected =
    match perm.permission_current with
    | None -> 0
    | Some current ->
        let rec find i = function
          | [] -> 0
          | (label, _) :: _ when label = current -> i
          | _ :: rest -> find (i + 1) rest
        in
        find 0 presets
  in
  { picker_title = "Update Model Permissions";
    picker_selected = selected;
    picker_numbered = true;
    picker_hint =
      Codex_bottom_pane_live_dispatch.standard_picker_hint;
    picker_footer_blank = false;
    picker_selected_hints = [];
    picker_indent = 0;
          picker_keep_composer = false;
    picker_entries =
      presets
      |> List.map (fun (label, desc) ->
             { picker_value = label;
               picker_label =
                 (if perm.permission_current = Some label
                  then label ^ " (current)"
                  else label);
               picker_description = Some desc });
    picker_on_select =
      (fun v ->
        if v = "Full Access" then
          Slash_picker
            { picker_title =
                "Enable full access?\nWhen Codex runs with full access, it can edit any file on your\ncomputer and run commands with network, without your approval.\nExercise caution when enabling full access. This significantly\nincreases the risk of data loss, leaks, or unexpected behavior.";
              picker_selected = 0;
              picker_numbered = true;
              picker_hint =
      Codex_bottom_pane_live_dispatch.standard_picker_hint;
              picker_footer_blank = false;
              picker_selected_hints = [];
              picker_indent = 4;
              picker_keep_composer = true;
              picker_entries =
                [ { picker_value = "yes";
                    picker_label = "Yes, continue anyway";
                    picker_description =
                      Some "Apply full access for this session" };
                  { picker_value = "cancel";
                    picker_label = "Cancel";
                    picker_description =
                      Some "Go back without enabling full access" } ];
              picker_on_select =
                (fun choice ->
                  if choice = "yes" then
                    Slash_permission_requested "Full Access"
                  else Slash_picker (permissions_picker ())) }
        else Slash_permission_requested v) }

let local_slash_outcome (options : local_options)
    (cmd : Codex_slash.command) _args =
  match cmd.command with
  | "quit" | "exit" -> Slash_quit
  | "clear" -> Slash_clear
  | "status" ->
      let lines =
        if options.status_lines <> [] then options.status_lines
        else
          (* oracle /status card shape; provider /
             permissions / usage rows are integrator data,
             defaults below match a fresh workspace
             session until root supplies status_lines *)
          [ "  >_ OpenAI Codex (v" ^ options.version ^ ")";
            "";
            "  Model:               "
            ^ (let m = options.model_label in
               if String.length m > 8
                  && String.sub m (String.length m - 8) 8 = " default"
               then String.sub m 0 (String.length m - 8)
               else m)
            ^ " (reasoning none, summaries auto)";
            "  Directory:           " ^ options.cwd_display;
            "  Permissions:         "
            ^ (let perm = Codex_session_supply.permission_state () in
               perm.permission_profile_label ^ " ("
               ^ perm.permission_reviewer_label ^ ")");
            "  Agents.md:           <none>";
            "  Collaboration mode:  Default";
            "  Session:             "
            ^ Option.value options.session_id ~default:"<none>";
            "";
            "  Token usage:         0 total  (0 input + 0 output)";
            "  Limits:              data not available yet" ]
      in
      Slash_done lines
  | "model" -> Slash_picker (model_picker ())
  | "permissions" -> Slash_picker (permissions_picker ())
  | "experimental" ->
      Slash_picker
        { picker_title =
            "Experimental features\n  Checked features are configured on. Some experimental features take effect\n  only in new tasks or after restarting the Codex server.";
          picker_selected = 0;
          picker_numbered = false;
          picker_hint = "space toggle \xc2\xb7 enter save \xc2\xb7 esc save/close";
          picker_footer_blank = true;
          picker_selected_hints = [];
          picker_indent = 0;
          picker_keep_composer = false;
          picker_entries =
            [ ("Analytics plan history", "analytics_plan_history",
               "Preview five-hour and weekly allowance history for consumer accounts in /analytics.");
              ("Bundled tools in login shells",
               "login_shell_package_path",
               "Keep bundled tools such as ripgrep available when login shell startup resets PATH.");
              ("Network proxy", "network_proxy",
               "Apply network proxy restrictions to sandboxed sessions that already have network access.");
              ("Prevent sleep while running", "prevent_idle_sleep",
               "Keep your computer awake while Codex is running a thread.") ]
            |> List.map (fun (label, feature, desc) ->
                   ( (if Codex_session_supply.feature_enabled feature
                      then "[x] "
                      else "[ ] ")
                     ^ label,
                     desc ))
            |> List.map (fun (label, desc) ->
                   { picker_value = label; picker_label = label;
                     picker_description = Some desc });
          picker_on_select =
            (fun _ -> Slash_notice []) }
  | "goal" ->
      (* oracle frame: usage cell, no /goal echo; goal
         state itself is integrator/app-server data *)
      Slash_notice
        [ "\xe2\x80\xa2 Usage: /goal [<objective>|clear|edit|pause|resume] No goal is currently set." ]
  | "feedback" ->
      Slash_picker
        { picker_title = "How was this?";
          picker_selected = 0;
          picker_numbered = true;
          picker_hint =
      Codex_bottom_pane_live_dispatch.standard_picker_hint;
          picker_footer_blank = false;
          picker_selected_hints = [];
          picker_indent = 0;
          picker_keep_composer = false;
          picker_entries =
            [ ("bug",
               "Crash, error message, hang, or broken UI/behavior");
              ("bad result",
               "Output was off-target, incorrect, incomplete, or unhelpful");
              ("good result",
               "Helpful, correct, high\xe2\x80\x91quality, or delightful result worth celebrating");
              ("safety check",
               "Benign usage blocked due to safety checks or refusals");
              ("other",
               "Slowness, feature suggestion, UX feedback, or anything else") ]
            |> List.map (fun (label, desc) ->
                   { picker_value = label; picker_label = label;
                     picker_description = Some desc });
          picker_on_select =
            (fun v ->
              Slash_notice
                [ "\xe2\x80\xa2 Feedback: " ^ v ]) }
  | "skills" ->
      Slash_picker
        { picker_title = "Skills\n  Choose an action";
          picker_selected = 0;
          picker_numbered = true;
          picker_hint =
      Codex_bottom_pane_live_dispatch.standard_picker_hint;
          picker_footer_blank = false;
          picker_selected_hints = [];
          picker_indent = 0;
          picker_keep_composer = false;
          picker_entries =
            [ { picker_value = "list";
                picker_label = "List skills";
                picker_description =
                  Some
                    "Tip: press $ to open this list directly" };
              { picker_value = "toggle";
                picker_label = "Enable/Disable Skills";
                picker_description =
                  Some "Enable or disable skills" } ];
          picker_on_select =
            (fun v ->
              if v = "list" then
                Slash_skills_list
              else Slash_skills_toggle) }
  | "pwd" -> Slash_done [ "  " ^ options.cwd ]
  | _ -> Slash_unhandled


(* generic picker + onboarding line builders *)

let picker_lines ~width spec selected =
  let entries = spec.picker_entries in
  let label_width =
    List.fold_left
      (fun acc e ->
        max acc (Codex_text.display_width e.picker_label))
      0 entries
  in
  let rows =
    entries
    |> List.mapi (fun i e ->
           let marker = if i = selected then "\xe2\x80\xba " else "  " in
           let first =
             if spec.picker_numbered then
               Printf.sprintf "%s%d. %s" marker (i + 1)
                 (match e.picker_description with
                  | Some _ ->
                      Codex_text.pad_to_width e.picker_label
                        (label_width + 2)
                  | None -> e.picker_label)
             else
               Printf.sprintf "%s%s" marker
                 (match e.picker_description with
                  | Some _ ->
                      Codex_text.pad_to_width e.picker_label
                        (label_width + 2)
                  | None -> e.picker_label)
           in
           match e.picker_description with
           | None -> [ first ]
           | Some desc ->
               Codex_text.wrap_text
                 {
                   (Codex_text.wrap_options width) with
                   initial_indent = first;
                   subsequent_indent =
                     String.make (Codex_text.display_width first) ' ';
                 }
                 desc)
    |> List.concat
  in
  let inset = String.make spec.picker_indent ' ' in
  let rows =
    if spec.picker_indent = 0 then rows
    else List.map (fun l -> inset ^ l) rows
  in
  let title_lines =
    String.split_on_char '\n' spec.picker_title
    |> List.map (fun l ->
           if l = "" then l
           else if String.length l > 2 && String.sub l 0 2 = "  "
           then inset ^ l
           else inset ^ "  " ^ l)
  in
  title_lines
  @ (match List.rev title_lines with
     | last :: _
       when String.length last > 15
            && String.sub last 2 14 = "Type to search" ->
         [ "" ]
     | _ -> [ ""; "" ])
  @ rows
  @ (if spec.picker_footer_blank then [ ""; "" ] else [ "" ])
  @ [ inset ^ "  "
      ^ (match List.nth_opt spec.picker_selected_hints selected with
         | Some hint -> hint
         | None -> spec.picker_hint) ]

let sign_in_lines selected =
  let options =
    [ ("Sign in with ChatGPT",
       "Usage included with Plus, Pro, Business, and Enterprise plans");
      ("Sign in with Device Code",
       "Sign in from another device with a one-time code");
      ("Provide your own API key", "Pay for what you use") ]
  in
  [ "  Welcome to Codex, OpenAI's command-line coding agent";
    "";
    "  Sign in with ChatGPT to use Codex as part of your paid plan";
    "  or connect an API key for usage-based billing";
    "" ]
  @ (options
     |> List.mapi (fun i (label, desc) ->
            [ Printf.sprintf "%s%d. %s"
                (if i = selected then "> " else "  ")
                (i + 1) label;
              "     " ^ desc;
              "" ])
     |> List.concat)
  @ [ "  Press enter to continue" ]

let trust_lines ~path selected =
  [ "  Do you trust the contents of this directory?";
    "";
    "  " ^ path;
    "";
    Printf.sprintf "%s1. Yes, continue"
      (if selected = 0 then "> " else "  ");
    Printf.sprintf "%s2. No, quit"
      (if selected = 1 then "> " else "  ");
    "";
    "  Press enter to continue" ]


(* /diff pager (oracle frame): full-screen diff with
   "/ D I F F /..." header, ~ filler, percent rule and
   scroll hints; q/Esc closes. Diff text via the
   integrator shell callback (git diff incl. untracked
   is approximated with diff HEAD + ls-files others). *)
let run_diff_pager ~width ~height ~reader ~write ~run_shell
    ~refresh_size =
  let output, _code =
    try
      run_shell
        "git diff HEAD 2>/dev/null; git ls-files --others --exclude-standard | while read f; do git diff --no-index -- /dev/null \"$f\" 2>/dev/null; done"
    with exn -> (Printexc.to_string exn, 1)
  in
  let lines =
    if String.trim output = "" then [ "No changes detected." ]
    else
      let output =
        if output.[String.length output - 1] = '\n' then
          String.sub output 0 (String.length output - 1)
        else output
      in
      String.split_on_char '\n' output
  in
  let offset = ref 0 in
  let rec loop () =
    let height = max 5 height in
    let body_height = height - 5 in
    let max_offset = max 0 (List.length lines - body_height) in
    offset := max 0 (min !offset max_offset);
    let body =
      lines
      |> List.filteri (fun i _ -> i >= !offset && i < !offset + body_height)
      |> List.map (fun l ->
             Codex_text.truncate_to_width l width)
    in
    let body =
      body
      @ List.init (max 0 (body_height - List.length body)) (fun _ -> "~")
    in
    let pct =
      if max_offset = 0 then 100 else !offset * 100 / max_offset
    in
    let rule =
      let label = Printf.sprintf " %d%% \xe2\x94\x80" pct in
      let fill =
        max 0 (width - Codex_text.display_width label)
      in
      String.concat ""
        (List.init fill (fun _ -> "\xe2\x94\x80"))
      ^ label
    in
    let screen_lines =
      ("/ D I F F "
       ^ String.concat " "
           (List.init (max 0 (width / 2 - 5)) (fun _ -> "/")))
      :: body
      @ [ rule;
          " \xe2\x86\x91/\xe2\x86\x93 to scroll \xc2\xb7 pgup/pgdn to page \xc2\xb7 home/end to jump";
          " q close" ]
    in
    write
      (Codex_render.paint_screen
         (Codex_render.screen_of_styled ~height
            ~cursor_row:0 ~cursor_col:0
            (Codex_render.style_diff_lines screen_lines)));
    match
      Codex_terminal.read_event_timeout reader ~timeout_ms:250
    with
    | None -> loop ()
    | Some Codex_terminal.Resize ->
        refresh_size ();
        loop ()
    | Some (Codex_terminal.Key ev) ->
        let open Codex_key in
        if ev = plain (Char 'q') || ev.code = Esc then ()
        else if ev.code = Down || ev = plain (Char 'j') then (
          offset := !offset + 1;
          loop ())
        else if ev.code = Up || ev = plain (Char 'k') then (
          offset := !offset - 1;
          loop ())
        else if ev.code = Page_down then (
          offset := !offset + body_height;
          loop ())
        else if ev.code = Page_up then (
          offset := !offset - body_height;
          loop ())
        else if ev.code = Home then (
          offset := 0;
          loop ())
        else if ev.code = End then (
          offset := max_offset;
          loop ())
        else loop ()
    | Some _ -> loop ()
  in
  loop ()


(* Ctrl-O copy last agent response (oracle notices);
   clipboard via OSC 52, unconfirmed in tmux. *)
let copy_last_response ~committed ~commit_cell ~commit_notice
    ~paint ~write =
  let last =
    List.fold_left
      (fun acc cell ->
        match cell with
        | Codex_history_cell.Agent_message { text } -> Some text
        | _ -> acc)
      None committed
  in
  match last with
  | None ->
      commit_cell
        (Codex_history_cell.Session_info
           { text =
               "\xe2\x96\xa0 No agent response to copy" });
      paint ()
  | Some text ->
      commit_notice "Copying last message\xe2\x80\xa6";
      paint ();
      (* Live wiring (close round C bucket 1): whole-
         message copy strips terminal controls via the
         pinned transcript search/copy state and goes
         through the capped OSC 52 encoder; the previous
         inline encoder copied raw control bytes to the
         clipboard with no size cap. *)
      let payload =
        Codex_transcript_search_copy_state.strip_controls text
      in
      (match Codex_terminal.osc52_copy payload with
       | Codex_terminal.Copied_osc52 sequence ->
           write sequence;
           commit_notice "Copy unconfirmed; /export saves chat"
       | Codex_terminal.Too_large _ ->
           commit_notice
             "Message too large to copy; /export saves chat");
      paint ()

(* /export transcript (close round C bucket 1): the
   export panel selection previously reported with no
   action, so neither clipboard nor file export was
   reachable from the main path.  Clipboard goes through
   the capped OSC 52 encoder with controls stripped;
   file export writes the upstream default filename in
   the session cwd and never overwrites an existing
   file (replacement needs explicit consent for the
   exact resolved path, per the pinned startup-frame
   transcript state). *)
let transcript_markdown committed =
  let block = function
    | Codex_history_cell.User { message; _ } ->
        Some ("## User\n\n" ^ message)
    | Codex_history_cell.Agent_message { text } ->
        Some ("## Assistant\n\n" ^ text)
    | Codex_history_cell.Agent_streaming_tail { text } ->
        Some ("## Assistant\n\n" ^ text)
    | Codex_history_cell.Notice { text } -> Some text
    | Codex_history_cell.Session_info { text }
      when not
             (Codex_app_startup_frame_transcript_state
              .export_rows [ text ]
              = []) ->
        Some text
    | _ -> None
  in
  String.concat "\n\n" (List.filter_map block committed) ^ "\n"

let export_transcript ~committed ~destination ~cwd
    ~session_id ~write =
  let markdown = transcript_markdown committed in
  match destination with
  | "clipboard" -> (
      let payload =
        Codex_transcript_search_copy_state.strip_controls
          markdown
      in
      match Codex_terminal.osc52_copy payload with
      | Codex_terminal.Copied_osc52 sequence ->
          write sequence;
          "Exported conversation to clipboard"
      | Codex_terminal.Too_large _ ->
          "Export failed: conversation too large for clipboard; \
           save to file instead")
  | _ ->
      let filename =
        match session_id with
        | Some id -> "codex-session-" ^ id ^ ".md"
        | None -> "codex-session.md"
      in
      let path = Filename.concat cwd filename in
      if Sys.file_exists path then
        let allowed =
          Codex_app_startup_frame_transcript_state
          .replacement_allowed ~explicit:false
            ~same_resolved_path:true ~redirected:false
            ~changed_since_resolve:false
        in
        if allowed then "Exported conversation to " ^ path
        else
          "Export failed: " ^ path
          ^ " already exists; not overwritten"
      else
        try
          let oc = open_out_bin path in
          output_string oc markdown;
          close_out oc;
          "Exported conversation to " ^ path
        with Sys_error msg -> "Export failed: " ^ msg
