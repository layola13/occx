(* Top-level small modules depth (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/{activation_key_guard,
   additional_dirs,app_info,app_server_approval_conversions,
   app_server_connection,assistant_directives,async_question_
   reply,attachment_files,auto_review_denials,backend_banners,
   backend_id,cli,collaboration_modes,command_output,copy_
   input_guard,daemon_recovery,daemon_startup,daemon_
   telemetry,daybreak,device_login,dynamic_tools_response,
   exec_command,experimental_features,file_search,footer_hint,
   gateway_organization_notice,goal_display,goal_files,hooks_
   rpc,ide_context,image_decode,live_call,local_chatgpt_auth,
   main,managed_new_thread_defaults,managed_worktree_tool_
   specs,motion,multi_agents_history,named_session_lookup,npm_
   registry,open_in_codex,permission_discovery,projectless,
   reactive,realtime_call,rendered_selection,screen_reader,
   screen_reader_windows,security_setup,service_tier_
   resolution,session_lock,session_logs,session_queue_
   commands,session_resume,session_start,session_state,
   shimmer,shortcut_help,sidebar_image,sidebar_tab_strip,
   skills_helpers,startup_draft_handoff,startup_draft_layout,
   startup_preflight,startup_presentation,startup_recovery,
   subscription,summary_shimmer,system_motion,system_sleep,
   terminal_size_telemetry,terminal_visualization_
   instructions,text_selection,thread_color,thread_label,
   thread_links,tool_output,transcript_mode,turn_tip,
   unarchive_prompt,update_action,update_versions,updates,
   updates_cache,user_prompt,version,vim_search,windows_
   sandbox,workspace_messages,worktree_browser}.rs at 52baeae.
   ococ reuse: lib/tui_notty.ml terminal, lib/mini.ml loop;
   semantics/wording below are codex. *)

(* ---- version.rs ---- *)
let codex_cli_version_env = "CARGO_PKG_VERSION"

(* ---- activation_key_guard.rs ---- *)
let initial_guard_ms = 1000
let legacy_repeat_guard_ms = 1000

type activation_suppression =
  | Suppress_view_transition
  | Suppress_reported_repeats
  | Suppress_press_only_fallback

type activation_key_guard = {
  guard_key : string;
  block_until_ms : int;
  legacy_repeat_fallback : bool;
  ignore_paired_release : bool;
  guard_active : bool;
}

let guard_blocks g ~key ~now_ms =
  g.guard_active && g.guard_key = key && now_ms < g.block_until_ms

(* ---- additional_dirs.rs ---- *)
(* Warning when additional dirs fall outside writable roots
   under read-only sandbox; none for workspace-write /
   danger-full-access. *)
let additional_dirs_warning ~sandbox_mode dirs =
  match sandbox_mode with
  | "workspace-write" | "danger-full-access" -> None
  | _ ->
      if dirs = [] then None
      else
        Some
          (Printf.sprintf
             "Additional directories are not writable under the current sandbox: %s"
             (String.concat ", " dirs))

(* ---- app_info.rs ---- *)
type app_info = {
  app_id : string;
  app_name : string;
  app_description : string option;
}

(* ---- app_server_approval_conversions.rs ---- *)
let approval_path_must_be_absolute = "path must be absolute"

let validate_approval_path path =
  if String.length path > 0 && path.[0] = '/' then Ok path
  else Error approval_path_must_be_absolute

(* ---- app_server_connection.rs ---- *)
let cloud_reconnect_note =
  "Reopen Codex to reconnect the cloud backend."

let embedded_no_remote =
  "embedded sessions have no remote connection"

let tui_client_name = "codex-tui"

(* ---- assistant_directives.rs ---- *)
type quote_escaping = Escape_literal | Escape_backslash

type assistant_directive = {
  directive_name : string;
  directive_label : string option;
  attributes : (string * string) list;
  raw : string;
}

let is_directive_name_byte c =
  (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '-'
  || c = '_'

(* Parse ::codex-followup{...} style directives. *)
let parse_directive text =
  let prefix = "::" in
  if String.length text <= 2 || String.sub text 0 2 <> prefix then
    None
  else
    let rest = String.sub text 2 (String.length text - 2) in
    let rec name_end i =
      if i < String.length rest && is_directive_name_byte rest.[i]
      then name_end (i + 1)
      else i
    in
    let n = name_end 0 in
    if n = 0 then None
    else
      Some
        {
          directive_name = String.sub rest 0 n;
          directive_label = None;
          attributes = [];
          raw = text;
        }

(* ---- async_question_reply.rs ---- *)
let async_reply_max_field_bytes = 512

type async_question_reply = {
  question_item_id : string;
  reply_question : string;
  reply_answer : string;
}

let truncate_field s =
  if String.length s <= async_reply_max_field_bytes then s
  else String.sub s 0 async_reply_max_field_bytes

let async_replies_text replies =
  String.concat "\n\n"
    (List.map
       (fun r ->
         Printf.sprintf "Re: %s\n%s" r.reply_question r.reply_answer)
       replies)

(* ---- attachment_files.rs ---- *)
let attachment_dir = "attachments"
let approved_plan_filename = "approved-plan.md"

let attachment_no_home_error =
  "App server did not report $CODEX_HOME; cannot create attachment"

let attachment_path ~codex_home ~filename =
  codex_home ^ "/" ^ attachment_dir ^ "/" ^ filename

(* ---- auto_review_denials.rs ---- *)
let max_recent_denials = 10

type recent_denials = { denials : string list }

let push_denial r summary =
  let denials = r.denials @ [ summary ] in
  let n = List.length denials in
  {
    denials =
      if n <= max_recent_denials then denials
      else List.filteri (fun i _ -> i >= n - max_recent_denials) denials;
  }

let denial_summary = function
  | `Terminal_input (process_id, stdin) ->
      Printf.sprintf "send input to terminal %s: %s" process_id stdin
  | `Patch files ->
      if List.length files = 1 then
        "apply_patch touching " ^ List.hd files
      else
        Printf.sprintf "apply_patch touching %d files"
          (List.length files)
  | `Network target -> "network access to " ^ target
  | `Mcp (tool, label) -> Printf.sprintf "MCP %s on %s" tool label
  | `Permission detail -> "permission request: " ^ detail

(* ---- backend_banners.rs ---- *)
let luna_reserve_banner = "luna_reserve"
let luna_reserve_recovery_view_id = "luna-reserve-recovery"

type banner_presentation = Banner_inline | Banner_dismissible

type backend_banner = {
  banner_type : string;
  banner_title : string;
  banner_description : string;
  ctas : (string * string) list;
  reset_at : int option;
  model_slug : string option;
  blocked_model_slug : string option;
}

(* ---- backend_id.rs ---- *)
let foreign_session_message =
  "This session belongs to a different backend. Open the session picker again."

type thread_key = { backend_id : string; thread_id : string }

let thread_key_equal a b =
  a.backend_id = b.backend_id && a.thread_id = b.thread_id

(* ---- cli.rs / main.rs ---- *)
type tui_cli = {
  prompt : string option;
  strict_config : bool;
  resume_picker : bool;
  resume_last : bool;
  no_alt_screen : bool;
  search : bool;
}

let cli_error_line message = "ERROR: " ^ message

(* ---- collaboration_modes.rs ---- *)
type collaboration_mode = Mode_default | Mode_plan

let next_collaboration_mode = function
  | Mode_default -> Mode_plan
  | Mode_plan -> Mode_default

(* ---- command_output.rs ---- *)
let command_poll_interval_ms = 10
let command_max_output_bytes = 4096

let truncate_command_output bytes =
  if String.length bytes <= command_max_output_bytes then bytes
  else String.sub bytes 0 command_max_output_bytes

(* ---- copy_input_guard.rs ---- *)
type copy_input_guard = { guard_armed : bool }

(* ---- daemon_recovery.rs / daemon_startup.rs /
        daemon_telemetry.rs ---- *)
let daemon_failure_hint =
  "To work without the background server, rerun the same command with --no-daemon"

let config_override_exclusion =
  "a command-line configuration override (-c, --enable, or --disable)"

let wsl_drvfs_exclusion =
  "a Windows-mounted WSL CODEX_HOME (DrvFS/9p)"

let oss_endpoint_exclusion =
  "--oss with CODEX_OSS_BASE_URL or CODEX_OSS_PORT"

let custom_oss_provider_exclusion = "--oss with a custom provider"
let gateway_sign_in_exclusion = "custom provider or gateway sign-in"

let elevated_launch_warning =
  "Running as administrator: shared background server disabled."

let daemon_recovery_choices =
  [
    "Run without daemon this time";
    "Restart with these settings (recommended)";
    "Restart with these settings";
  ]

let daemon_incompatible_title =
  "Background server has incompatible feature settings"

let daemon_cannot_use_title = "Cannot use the background server"

type daemon_launch_outcome =
  | Daemon_started
  | Daemon_already_running
  | Daemon_restarted
  | Daemon_failed
  | Daemon_unconfirmed

let daemon_outcome_name = function
  | Daemon_started -> "started"
  | Daemon_already_running -> "already_running"
  | Daemon_restarted -> "restarted"
  | Daemon_failed -> "failed"
  | Daemon_unconfirmed -> "unconfirmed"

let daemon_telemetry_event = "codex.daemon.start"

(* ---- daybreak.rs ---- *)
type daybreak_notice =
  | Notice_apply
  | Notice_astra
  | Notice_disabled
  | Notice_enabled
  | Notice_switch_model of string

let daybreak_models =
  [ "gpt-daybreak-blue-latest"; "gpt-daybreak-red-latest" ]

let is_daybreak_model model =
  List.mem model daybreak_models
  || (String.length model > 11
      && String.sub model 0 11 = "codex-auto-")

(* ---- device_login.rs ---- *)
let gateway_sign_in_failed = "Gateway sign-in failed"

let gateway_sign_in_lost =
  "Lost the gateway sign-in result. Restart Codex to check the connection."

let needs_device_login ~supports_device_auth ~prefer_device =
  supports_device_auth && prefer_device

(* ---- dynamic_tools_response.rs ---- *)
(* serialize: bound a task result to 8,000 bytes without
   cutting JSON.  Oversized values are marked truncated
   and structurally reduced first (turns keep id/status/
   error message and only the last agentMessage item,
   polls keep schemaVersion/thread/cursor/changed/
   latestTurn/latestAssistantMessage, threads keep
   id/kind/title/summary/status -- every entry is kept so
   pagination cursors stay valid); if still oversized, a
   binary search finds the largest per-field character
   limit for text/title/summary/message strings that
   fits, marking each shortened object truncated.  IDs,
   cursors and other protocol fields are never shortened.
   Metadata alone over budget is an error.  The JSON
   value layer below preserves object key order and
   number spelling, as serde_json does here. *)
let dynamic_response_max_bytes = 8_000

type dynamic_json =
  | Dj_null
  | Dj_bool of bool
  | Dj_num of string
  | Dj_str of string
  | Dj_arr of dynamic_json list
  | Dj_obj of (string * dynamic_json) list

let dj_parse s =
  let n = String.length s in
  let i = ref 0 in
  let fail = ref false in
  let peek () = if !i < n then s.[!i] else '\x00' in
  let skip_ws () =
    while
      !i < n
      && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
         || s.[!i] = '\r')
    do
      incr i
    done
  in
  let add_utf8 buf cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then (
      Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    else if cp < 0x10000 then (
      Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    else (
      Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
  in
  let hex4 () =
    if !i + 4 > n then (
      fail := true;
      0)
    else
      let v = ref 0 in
      for k = 0 to 3 do
        let c = s.[!i + k] in
        let d =
          if c >= '0' && c <= '9' then Char.code c - 48
          else if c >= 'a' && c <= 'f' then Char.code c - 87
          else if c >= 'A' && c <= 'F' then Char.code c - 55
          else (
            fail := true;
            0)
        in
        v := (!v * 16) + d
      done;
      i := !i + 4;
      !v
  in
  let parse_string () =
    incr i;
    let buf = Buffer.create 32 in
    let closed = ref false in
    while (not !closed) && !i < n do
      let c = s.[!i] in
      if c = '"' then (
        closed := true;
        incr i)
      else if c = '\\' && !i + 1 < n then (
        let e = s.[!i + 1] in
        i := !i + 2;
        match e with
        | '"' -> Buffer.add_char buf '"'
        | '\\' -> Buffer.add_char buf '\\'
        | '/' -> Buffer.add_char buf '/'
        | 'b' -> Buffer.add_char buf '\x08'
        | 'f' -> Buffer.add_char buf '\x0C'
        | 'n' -> Buffer.add_char buf '\n'
        | 'r' -> Buffer.add_char buf '\r'
        | 't' -> Buffer.add_char buf '\t'
        | 'u' ->
            let cp = hex4 () in
            if cp >= 0xD800 && cp <= 0xDBFF
               && !i + 1 < n && s.[!i] = '\\' && s.[!i + 1] = 'u'
            then (
              i := !i + 2;
              let lo = hex4 () in
              if lo >= 0xDC00 && lo <= 0xDFFF then
                add_utf8 buf
                  (0x10000 + ((cp - 0xD800) * 0x400) + (lo - 0xDC00))
              else fail := true)
            else add_utf8 buf cp
        | _ -> fail := true)
      else (
        Buffer.add_char buf c;
        incr i)
    done;
    if not !closed then fail := true;
    Buffer.contents buf
  in
  let rec value () =
    skip_ws ();
    match peek () with
    | '{' ->
        incr i;
        skip_ws ();
        if peek () = '}' then (
          incr i;
          Dj_obj [])
        else
          let rec members acc =
            skip_ws ();
            if peek () <> '"' then (
              fail := true;
              Dj_obj (List.rev acc))
            else
              let key = parse_string () in
              skip_ws ();
              if peek () <> ':' then fail := true else incr i;
              let v = value () in
              skip_ws ();
              if peek () = ',' then (
                incr i;
                members ((key, v) :: acc))
              else if peek () = '}' then (
                incr i;
                Dj_obj (List.rev ((key, v) :: acc)))
              else (
                fail := true;
                Dj_obj (List.rev ((key, v) :: acc)))
          in
          members []
    | '[' ->
        incr i;
        skip_ws ();
        if peek () = ']' then (
          incr i;
          Dj_arr [])
        else
          let rec elems acc =
            let v = value () in
            skip_ws ();
            if peek () = ',' then (
              incr i;
              elems (v :: acc))
            else if peek () = ']' then (
              incr i;
              Dj_arr (List.rev (v :: acc)))
            else (
              fail := true;
              Dj_arr (List.rev (v :: acc)))
          in
          elems []
    | '"' -> Dj_str (parse_string ())
    | 't' ->
        if String.sub s !i (min 4 (n - !i)) = "true" then (
          i := !i + 4;
          Dj_bool true)
        else (
          fail := true;
          Dj_null)
    | 'f' ->
        if String.sub s !i (min 5 (n - !i)) = "false" then (
          i := !i + 5;
          Dj_bool false)
        else (
          fail := true;
          Dj_null)
    | 'n' ->
        if String.sub s !i (min 4 (n - !i)) = "null" then (
          i := !i + 4;
          Dj_null)
        else (
          fail := true;
          Dj_null)
    | '-' | '0' .. '9' ->
        let start = !i in
        while
          !i < n
          && (let c = s.[!i] in
              (c >= '0' && c <= '9') || c = '-' || c = '+'
              || c = '.' || c = 'e' || c = 'E')
        do
          incr i
        done;
        Dj_num (String.sub s start (!i - start))
    | _ ->
        fail := true;
        Dj_null
  in
  let v = value () in
  skip_ws ();
  if !fail || !i <> n then None else Some v

let dj_print v =
  let buf = Buffer.create 256 in
  let add_string str =
    Buffer.add_char buf '"';
    String.iter
      (fun c ->
        match c with
        | '"' -> Buffer.add_string buf "\\\""
        | '\\' -> Buffer.add_string buf "\\\\"
        | '\n' -> Buffer.add_string buf "\\n"
        | '\r' -> Buffer.add_string buf "\\r"
        | '\t' -> Buffer.add_string buf "\\t"
        | '\x08' -> Buffer.add_string buf "\\b"
        | '\x0C' -> Buffer.add_string buf "\\f"
        | c when Char.code c < 0x20 ->
            Buffer.add_string buf
              (Printf.sprintf "\\u%04x" (Char.code c))
        | c -> Buffer.add_char buf c)
      str;
    Buffer.add_char buf '"'
  in
  let rec go = function
    | Dj_null -> Buffer.add_string buf "null"
    | Dj_bool b -> Buffer.add_string buf (if b then "true" else "false")
    | Dj_num num -> Buffer.add_string buf num
    | Dj_str str -> add_string str
    | Dj_arr items ->
        Buffer.add_char buf '[';
        List.iteri
          (fun idx item ->
            if idx > 0 then Buffer.add_char buf ',';
            go item)
          items;
        Buffer.add_char buf ']'
    | Dj_obj members ->
        Buffer.add_char buf '{';
        List.iteri
          (fun idx (key, item) ->
            if idx > 0 then Buffer.add_char buf ',';
            add_string key;
            Buffer.add_char buf ':';
            go item)
          members;
        Buffer.add_char buf '}'
  in
  go v;
  Buffer.contents buf

let dj_get key = function
  | Dj_obj members -> (
      match List.assoc_opt key members with
      | Some v -> v
      | None -> Dj_null)
  | _ -> Dj_null

(* serde_json value[key] = v: replace in place, else append;
   a non-object becomes an object holding just the key. *)
let dj_set key v = function
  | Dj_obj members ->
      if List.mem_assoc key members then
        Dj_obj
          (List.map
             (fun (k, old) -> if k = key then (k, v) else (k, old))
             members)
      else Dj_obj (members @ [ (key, v) ])
  | _ -> Dj_obj [ (key, v) ]

let dj_error_message v =
  match dj_get "error" v with
  | Dj_obj _ as error ->
      Dj_obj [ ("message", dj_get "message" error) ]
  | _ -> Dj_null

let dj_reduce value =
  let value = dj_set "truncated" (Dj_bool true) value in
  match dj_get "turns" value with
  | Dj_arr turns ->
      let turns =
        List.map
          (fun turn ->
            let answer =
              match dj_get "items" turn with
              | Dj_arr items ->
                  List.fold_left
                    (fun acc item ->
                      if dj_get "type" item = Dj_str "agentMessage"
                      then Some item
                      else acc)
                    None items
              | _ -> None
            in
            Dj_obj
              [ ("id", dj_get "id" turn);
                ("status", dj_get "status" turn);
                ("error", dj_error_message turn);
                ( "items",
                  Dj_arr
                    (match answer with
                     | Some item -> [ item ]
                     | None -> []) );
                ("truncated", Dj_bool true) ])
          turns
      in
      let thread = dj_get "thread" value in
      value
      |> dj_set "turns" (Dj_arr turns)
      |> dj_set "thread"
           (Dj_obj
              [ ("id", dj_get "id" thread);
                ("status", dj_get "status" thread) ])
  | _ -> (
      match dj_get "polls" value with
      | Dj_arr polls ->
          let polls =
            List.map
              (fun poll ->
                let latest =
                  match dj_get "latestTurn" poll with
                  | Dj_obj _ as turn ->
                      Dj_obj
                        [ ("id", dj_get "id" turn);
                          ("status", dj_get "status" turn);
                          ("error", dj_error_message turn) ]
                  | _ -> Dj_null
                in
                Dj_obj
                  [ ("schemaVersion", dj_get "schemaVersion" poll);
                    ("thread", dj_get "thread" poll);
                    ("cursor", dj_get "cursor" poll);
                    ("changed", dj_get "changed" poll);
                    ("latestTurn", latest);
                    ( "latestAssistantMessage",
                      dj_get "latestAssistantMessage" poll );
                    ("truncated", Dj_bool true) ])
              polls
          in
          dj_set "polls" (Dj_arr polls) value
      | _ -> (
          match dj_get "threads" value with
          | Dj_arr threads ->
              let threads =
                List.map
                  (fun thread ->
                    Dj_obj
                      [ ("id", dj_get "id" thread);
                        ("kind", dj_get "kind" thread);
                        ("title", dj_get "title" thread);
                        ("summary", dj_get "summary" thread);
                        ("status", dj_get "status" thread);
                        ("truncated", Dj_bool true) ])
                  threads
              in
              dj_set "threads" (Dj_arr threads) value
          | _ -> value))

(* Character (codepoint) count and prefix, for the
   per-field limit which counts chars, not bytes. *)
let dj_char_count s =
  let count = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr count)
    s;
  !count

let dj_char_prefix s limit =
  let count = ref 0 in
  let cut = ref (String.length s) in
  String.iteri
    (fun idx c ->
      if Char.code c land 0xC0 <> 0x80 then (
        if !count = limit && !cut = String.length s then cut := idx;
        incr count))
    s;
  String.sub s 0 !cut

let rec dj_truncate_content limit = function
  | Dj_obj members ->
      let truncated = ref false in
      let members =
        List.map
          (fun (key, v) ->
            match v with
            | Dj_str text
              when List.mem key [ "text"; "title"; "summary"; "message" ]
                   && dj_char_count text > limit ->
                truncated := true;
                (key, Dj_str (dj_char_prefix text limit))
            | _ -> (key, dj_truncate_content limit v))
          members
      in
      let obj = Dj_obj members in
      if !truncated then dj_set "truncated" (Dj_bool true) obj
      else obj
  | Dj_arr items -> Dj_arr (List.map (dj_truncate_content limit) items)
  | v -> v

let truncate_dynamic_response s =
  match dj_parse s with
  | None -> Error "invalid JSON"
  | Some value ->
      let text = dj_print value in
      if String.length text <= dynamic_response_max_bytes then Ok text
      else
        let value = dj_reduce value in
        let text = dj_print value in
        if String.length text <= dynamic_response_max_bytes then
          Ok text
        else
          let low = ref 0 in
          let high = ref dynamic_response_max_bytes in
          let best = ref None in
          while !low <= !high do
            let limit = !low + ((!high - !low) / 2) in
            let candidate =
              dj_print (dj_truncate_content limit value)
            in
            if String.length candidate <= dynamic_response_max_bytes
            then (
              best := Some candidate;
              low := limit + 1)
            else if limit = 0 then low := !high + 1
            else high := limit - 1
          done;
          (match !best with
           | Some text -> Ok text
           | None ->
               Error "Task response metadata exceeds the output budget")

(* ---- exec_command.rs ---- *)
(* escape_command: shlex::try_join, plain space join when
   any argument contains NUL.  shell_quote is try_quote:
   empty -> '', shell-safe words pass through, otherwise
   single quotes with '\'' escaping. *)
let shell_quote arg =
  if arg = "" then "''"
  else
    let safe c =
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || String.contains "_@%+=:,./-" c
    in
    let rec all i =
      i >= String.length arg || (safe arg.[i] && all (i + 1))
    in
    if all 0 then arg
    else
      "'"
      ^ String.concat "'\\''" (String.split_on_char '\'' arg)
      ^ "'"

let escape_command command =
  if List.exists (fun arg -> String.contains arg '\x00') command
  then String.concat " " command
  else String.concat " " (List.map shell_quote command)

(* split_command_string: shlex split, kept only when the
   re-join round-trips exactly or re-splits to the same
   parts without a Windows drive path (":\\") present;
   otherwise the whole string is one part. *)
let split_command_string command =
  match Codex_slash_prompt_args.shlex_split command with
  | None -> [ command ]
  | Some parts -> (
      let joined =
        let rec go acc = function
          | [] -> Some (String.concat " " (List.rev acc))
          | w :: rest -> (
              match Codex_slash_prompt_args.shlex_try_quote w with
              | Ok q -> go (q :: acc) rest
              | Error _ -> None)
        in
        go [] parts
      in
      match joined with
      | Some round_trip
        when round_trip = command
             || (not
                   (let rec contains i =
                      i + 1 < String.length command
                      && ((command.[i] = ':' && command.[i + 1] = '\\')
                         || contains (i + 1))
                    in
                    contains 0)
                 && Codex_slash_prompt_args.shlex_split round_trip
                    = Some parts) ->
          parts
      | _ -> [ command ])

(* strip_bash_lc_and_escape: extract_shell_command unwraps
   exactly [bash|zsh|sh, -lc|-c, script] (file stem decides
   the shell, so /bin/bash and bash.exe both count) or a
   PowerShell invocation whose flags before -Command/-c
   are only -NoLogo/-NoProfile (case-insensitive);
   anything else is escape_command. *)
let shell_stem shell =
  let base = Filename.basename shell in
  match String.rindex_opt base '.' with
  | Some idx when idx > 0 -> String.sub base 0 idx
  | _ -> base

let extract_shell_script command =
  match command with
  | [ shell; flag; script ]
    when (flag = "-lc" || flag = "-c")
         && List.mem (shell_stem shell) [ "bash"; "zsh"; "sh" ] ->
      Some script
  | shell :: rest
    when List.mem (shell_stem shell) [ "pwsh"; "powershell" ] ->
      let rec scan = function
        | flag :: script :: _
          when String.lowercase_ascii flag = "-command"
               || String.lowercase_ascii flag = "-c" ->
            Some script
        | flag :: rest
          when List.mem (String.lowercase_ascii flag)
                 [ "-nologo"; "-noprofile" ] ->
            scan rest
        | _ -> None
      in
      if List.length rest >= 2 then scan rest else None
  | _ -> None

let strip_bash_lc command =
  match extract_shell_script command with
  | Some script -> script
  | None -> escape_command command

let relativize_to_home ~home path =
  if home <> "" && path = home then "~"
  else if
    home <> "" && String.length path > String.length home
    && String.sub path 0 (String.length home) = home
    && path.[String.length home] = '/'
  then
    "~"
    ^ String.sub path (String.length home)
        (String.length path - String.length home)
  else path

(* ---- experimental_features.rs ---- *)
type feature_write_result = {
  features : string list;
  feature_warning : string option;
}

let experimental_request_failed = "Experimental feature request failed"

let experimental_page_too_large =
  "Experimental feature page exceeds requested limit"

let experimental_repeated_cursor =
  "Experimental feature pagination repeated a cursor"

(* ---- file_search.rs ---- *)
type file_search_state = {
  latest_query : string;
  session_token : int;
}

(* Stale session results are dropped by token. *)
let file_search_accepts state token = state.session_token = token

(* ---- footer_hint.rs ---- *)
type footer_hint =
  | Hint_key of string * string
  | Hint_button of string
  | Hint_status of string

let hint_line hints =
  String.concat " · "
    (List.map
       (function
         | Hint_key (keys, label) -> keys ^ " " ^ label
         | Hint_button label -> label
         | Hint_status text -> text)
       hints)

let shortcut_hint keys label = keys ^ " " ^ label

(* ---- gateway_organization_notice.rs ---- *)
type org_notice = {
  notice_body : string;
  presented : bool;
  dismissed : bool;
}

let org_notice_load_failed_reason = "organizationMessageLoadFailed"

(* ---- goal_display.rs / goal_files.rs ---- *)
let goal_usage_line =
  "Usage: /goal [<objective>|clear|edit|pause|resume]"

type goal_display_status =
  | Goal_display_active
  | Goal_display_paused
  | Goal_display_stalled
  | Goal_display_usage_limited
  | Goal_display_budget_limited
  | Goal_display_complete

let goal_display_status_label = function
  | Goal_display_active -> "active"
  | Goal_display_paused -> "paused"
  | Goal_display_stalled -> "stalled"
  | Goal_display_usage_limited -> "usage limited"
  | Goal_display_budget_limited -> "limited by budget"
  | Goal_display_complete -> "complete"

let goal_display_lines ~objective ~status ~elapsed_seconds
    ~tokens_used ~token_budget =
  [
    "Objective: " ^ objective;
    "Status: " ^ goal_display_status_label status;
    Printf.sprintf "Time: %s."
      (Codex_text.format_elapsed elapsed_seconds);
  ]
  @ (match token_budget with
     | Some budget ->
         [
           Printf.sprintf "Tokens: %s/%s."
             (Codex_status_card.format_tokens_compact tokens_used)
             (Codex_status_card.format_tokens_compact budget);
         ]
     | None -> [])

let goal_file_prefix = "Read the Codex goal objective file at "
let goal_file_suffix = " before continuing."
let goal_file_name = "goal-objective.md"
let goal_empty_error = "Goal objective must not be empty."

let goal_file_reference path =
  goal_file_prefix ^ path ^ goal_file_suffix

(* ---- hooks_rpc.rs ---- *)
type hook_trust_update = { hook_key : string; current_hash : string }

type hooks_list_target = Hooks_thread of string | Hooks_cwd of string

let hook_needs_review ~trusted_hash ~current_hash =
  trusted_hash <> Some current_hash

(* ---- ide_context.rs ---- *)
type ide_position = { line : int; character : int }
type ide_range = { range_start : ide_position; range_end : ide_position }

type ide_file = { file_label : string; file_path : string }

type ide_context = {
  active_file : (ide_file * ide_range * string) option;
  open_tabs : ide_file list;
}

let ide_context_prompt ctx =
  match ctx.active_file with
  | None -> ""
  | Some (file, range, selection) ->
      Printf.sprintf
        "# Context from my IDE setup:\nActive file: %s (lines %d-%d)\n%s"
        file.file_path range.range_start.line range.range_end.line
        selection

(* ---- image_decode.rs ---- *)
let max_preview_edge = 768

(* Fit image preview within MAX_PREVIEW_EDGE, keeping aspect. *)
let preview_size ~width ~height =
  let longest = max width height in
  if longest <= max_preview_edge then (width, height)
  else
    let scale = float_of_int max_preview_edge /. float_of_int longest in
    let fit axis =
      max 1 (int_of_float ((float_of_int axis *. scale) +. 0.5))
    in
    (fit width, fit height)

(* ---- live_call.rs / realtime_call.rs ---- *)
let live_call_model = "gpt-live-1.1-codex"

type call_backend = Backend_local | Backend_local_live
  | Backend_cloud

let voice_sign_in_note = "Sign in with ChatGPT to use voice chat."

(* ---- local_chatgpt_auth.rs ---- *)
type local_chatgpt_auth = {
  account_id : string;
  plan_type : string option;
}

let local_auth_errors =
  [
    "no local auth available";
    "local auth is not a ChatGPT login";
    "local ChatGPT auth is missing token data";
    "local ChatGPT auth is missing chatgpt account id";
  ]

(* ---- managed_new_thread_defaults.rs ---- *)
let managed_default_keys =
  [ "model"; "model_reasoning_effort"; "service_tier" ]

(* ---- managed_worktree_tool_specs.rs ---- *)
let worktree_tool_names =
  [ "create_worktree"; "get_worktree_creation_status"; "list_worktrees" ]

(* ---- motion.rs / shimmer.rs / summary_shimmer.rs /
        system_motion.rs / screen_reader.rs /
        screen_reader_windows.rs ---- *)
let loading_frame_interval_ms = 100

type motion_mode = Motion_animated | Motion_reduced

type reduced_motion_indicator = Indicator_hidden
  | Indicator_static_bullet

let loading_frames = [ "⠋"; "⠙"; "⠹"; "⠸"; "⠼"; "⠴"; "⠦"; "⠧"; "⠇"; "⠏" ]

let loading_glyph ~elapsed_ms ~mode =
  match mode with
  | Motion_reduced -> "•"
  | Motion_animated ->
      let idx =
        elapsed_ms / loading_frame_interval_ms
        mod List.length loading_frames
      in
      List.nth loading_frames idx

let shimmer_start_delay_ms = 600
let shimmer_sweep_seconds = 1.0
let shimmer_interval_seconds = 4.0
let shimmer_fade_seconds = 0.1
let shimmer_reveal_seconds = 0.74
let shimmer_soft_edge_columns = 2.0

let screen_reader_detection_timeout_ms = 450
let windows_narrator_process = "Narrator.exe"

(* Reduced motion / screen reader forces Motion_reduced. *)
let effective_motion ~configured_animations ~screen_reader
    ~system_reduced =
  if screen_reader || system_reduced || not configured_animations
  then Motion_reduced
  else Motion_animated

(* ---- multi_agents_history.rs ---- *)
type collab_cell = {
  collab_label : string;
  unresolved_missing : string list;
}

let collab_needs_names c = c.unresolved_missing <> []

(* ---- named_session_lookup.rs ---- *)
type session_collection = Collection_active | Collection_archived

type ambiguous_session_name =
  | Ambiguous_multiple
  | Ambiguous_paginated of string

(* ---- npm_registry.rs / updates.rs / updates_cache.rs /
        update_versions.rs / update_action.rs ---- *)
let npm_package_url = "https://registry.npmjs.org/@openai%2fcodex"
let homebrew_cask_api_url =
  "https://formulae.brew.sh/api/cask/codex.json"
let latest_release_url =
  "https://api.github.com/repos/openai/codex/releases/latest"
let version_filename = "version.json"

type version_info = {
  latest_version : string;
  last_checked_at : string;
  dismissed_version : string option;
}

(* update_versions.rs parse_version / server_version_
   notice_kind: the loose triple parse and the strict
   semver notice logic live in Codex_update_prompt_
   surface and Codex_terminal_title_status respectively;
   delegate so this surface cannot drift from them. *)
let parse_version = Codex_update_prompt_surface.parse_version

type server_version_notice_kind = Notice_older | Notice_different

let server_version_notice_kind ~client ~server =
  match
    Codex_terminal_title_status.server_version_notice_kind
      ~client ~server
  with
  | Some Codex_terminal_title_status.Notice_older ->
      Some Notice_older
  | Some Codex_terminal_title_status.Notice_different ->
      Some Notice_different
  | None -> None

type update_action =
  | Update_daemon
  | Update_npm_global
  | Update_bun_global
  | Update_vite_plus_global
  | Update_pnpm_global
  | Update_brew
  | Update_standalone_unix
  | Update_standalone_windows

let update_action_command = function
  | Update_daemon -> [ "codex"; "update" ]
  | Update_npm_global -> [ "npm"; "install"; "-g"; "@openai/codex" ]
  | Update_bun_global -> [ "bun"; "install"; "-g"; "@openai/codex" ]
  | Update_vite_plus_global -> [ "vp"; "install"; "-g"; "@openai/codex" ]
  | Update_pnpm_global -> [ "pnpm"; "add"; "-g"; "@openai/codex" ]
  | Update_brew -> [ "brew"; "upgrade"; "--cask"; "codex" ]
  | Update_standalone_unix ->
      [
        "sh"; "-c";
        "s=$(curl -fsSL https://chatgpt.com/codex/install.sh) && CODEX_NON_INTERACTIVE=1 sh -c \"$s\"";
      ]
  | Update_standalone_windows -> [ "codex"; "update" ]

(* ---- open_in_codex.rs ---- *)
let open_in_codex_name = "open_in_codex"
let max_pending_documents = 32

(* ---- permission_discovery.rs ---- *)
let permission_not_available = "Not available on this server"
let permission_disabled_by_requirements = "Disabled by requirements"

let permission_cloud_note =
  "Cloud conversations use server-selected permissions."

(* ---- projectless.rs ---- *)
type projectless_defaults = {
  workspace_write : bool;
  prompt_windows_sandbox : bool;
  approval_policy : string option;
}

(* ---- reactive.rs ---- *)
let retained_reads = 8
let fresh_for_seconds = 15

type 'a snapshot = {
  snapshot_value : 'a option;
  completed_at_ms : int option;
}

let snapshot_is_fresh s now_ms =
  match s.completed_at_ms with
  | Some at -> now_ms - at < fresh_for_seconds * 1000
  | None -> false

let background_read_stopped = "Background read stopped"

(* ---- rendered_selection.rs / text_selection.rs ---- *)
let multi_click_interval_ms = 400

type selection_unit = Select_character | Select_word | Select_line

(* Click count within interval escalates unit. *)
let selection_unit_of_clicks clicks =
  match clicks with
  | 1 -> Select_character
  | 2 -> Select_word
  | _ -> Select_line

(* ---- security_setup.rs ---- *)
type security_notice = {
  notice_title : string;
  notice_description : string;
  action_label : string;
  action_url : string;
}

(* Notice::valid: server-supplied copy and action are only
   shown when bounded, control-free and pointing at
   https://chatgpt.com with no userinfo and no explicit
   (non-default) port.  Blank checks are Rust str::trim
   (Unicode White_Space); lengths are bytes. *)
let security_notice_valid notice =
  let has_control s =
    List.exists
      (fun cp -> cp < 0x20 || (cp >= 0x7f && cp <= 0x9f))
      (Codex_fuzzy_match.codepoints s)
  in
  let non_blank s =
    Codex_markdown_table_render.trim_whitespace s <> ""
  in
  non_blank notice.notice_title
  && String.length notice.notice_title <= 256
  && String.length notice.notice_description <= 2048
  && not (has_control notice.notice_title)
  && not (has_control notice.notice_description)
  && non_blank notice.action_label
  && String.length notice.action_label <= 128
  && not (has_control notice.action_label)
  &&
  match Codex_url_whatwg.parse notice.action_url with
  | Ok url ->
      url.Codex_url_whatwg.scheme = "https"
      && Codex_url_whatwg.host_str url = Some "chatgpt.com"
      && url.Codex_url_whatwg.username = ""
      && url.Codex_url_whatwg.password = None
      && url.Codex_url_whatwg.port = None
  | Error _ -> false

(* ---- service_tier_resolution.rs ---- *)
let normalize_service_tier = function
  | "fast_mode" -> "fast"
  | "ultrafast_mode" -> "ultrafast"
  | other -> other

type server_service_tiers = {
  fast_disabled : bool;
  ultrafast_disabled : bool;
}

let effective_service_tier tiers tier =
  match Option.map normalize_service_tier tier with
  | Some "fast" when tiers.fast_disabled -> None
  | Some "ultrafast" when tiers.ultrafast_disabled -> None
  | other -> other

(* ---- session_lock.rs / system_sleep.rs ---- *)
type sleep_state = { first_sleep_ms : int option;
                     started_ms : int option }

(* ---- session_logs.rs ---- *)
let session_log_target = "codex_tui"

(* ---- session_queue_commands.rs ---- *)
let jsonrpc_invalid_request = -32600
let jsonrpc_method_not_found = -32601
let thread_queue_add_method = "thread/queue/add"

let queue_unsupported_message server =
  Printf.sprintf
    "the %s does not support thread/queue/add; update or restart the %s"
    server server

(* ---- session_resume.rs / session_start.rs /
        unarchive_prompt.rs ---- *)
type resolve_cwd_outcome =
  | Resume_continue of string option
  | Resume_after_prompt of string
  | Resume_exit

let cwds_differ a b = a <> b

let guardian_resume_error parent_id =
  Printf.sprintf
    "Cannot resume a Guardian review thread.\nResume its parent session instead: codex resume %s"
    parent_id

type session_start_action = Start_resume | Start_fork

type session_start_outcome =
  | Started_session
  | Start_command_center
  | Start_exit

type unarchive_choice = Unarchive | Unarchive_cancel | Unarchive_quit

let unarchive_choice_label action = function
  | Unarchive -> "Unarchive and " ^ action
  | Unarchive_cancel -> "Cancel"
  | Unarchive_quit -> "Quit"

(* ---- session_state.rs ---- *)
type thread_session_state = {
  read_only_history : bool;
  thread_settings_confirmed : bool;
  daybreak_enabled : bool;
  state_thread_id : string;
  forked_from_id : string option;
}

let reviewer_label = function
  | "auto_review" -> "Approve for me"
  | _ -> "Ask for approval"

(* ---- shortcut_help.rs ---- *)
let shortcut_column_gap = 4

type shortcut_group = {
  group_title : string;
  entries : (string * string) list;
}

let shortcut_group_lines group =
  group.group_title
  :: List.map
       (fun (key, action) ->
         "  " ^ key
         ^ String.make shortcut_column_gap ' '
         ^ action)
       group.entries

(* ---- sidebar_image.rs / sidebar_tab_strip.rs ---- *)
let sidebar_tab_gap = 1
let sidebar_close_width = 3
let sidebar_min_tab_width = 12
let sidebar_max_tab_width = 22

type sidebar_tab =
  | Tab_chat of string
  | Tab_document of string
  | Tab_subagents

type tab_state = Tab_absent | Tab_active | Tab_inactive

let sidebar_tab_width ~available ~count =
  if count <= 0 then sidebar_max_tab_width
  else
    max sidebar_min_tab_width
      (min sidebar_max_tab_width (available / count))

(* ---- skills_helpers.rs ---- *)
let skill_match_score ~filter ~name =
  Codex_bottom_pane_small_views.mention_rank ~filter name

(* ---- startup_draft_handoff.rs / startup_draft_layout.rs /
        startup_preflight.rs / startup_presentation.rs /
        startup_recovery.rs ---- *)
let startup_draft_timeout =
  "Timed out waiting for terminal input to finish. Restart Codex and paste after startup."

let resuming_session_line = "  Resuming session…"
let forking_session_line = "  Forking session…"

let startup_preflight_files =
  [ "auth.json"; "config.toml"; "environments.toml" ]

type recovery_stage =
  | Recovery_startup
  | Recovery_handed_off
  | Recovery_submitted
  | Recovery_dispatched of string

let unsent_draft_note text = "\nUnsent draft:\n" ^ text ^ "\n"

(* ---- subscription.rs ---- *)
type subscription_display = Display_status | Display_analytics

(* SubscriptionDisplay::Analytics.label (subscription.rs):
   business plans collapse to Business, automation to
   Enterprise, edu plans to Education, unknown to Account;
   the rest matches the status label. *)
let subscription_label display plan =
  match (display, String.lowercase_ascii plan) with
  | Display_analytics, ("business" | "self_serve_business_prolite") ->
      "Business"
  | Display_analytics, "enterprise_cbp_automation" -> "Enterprise"
  | Display_analytics, ("education" | "edu" | "edu_plus" | "edu_pro") ->
      "Education"
  | Display_analytics, other
    when Codex_status_card.plan_type_display_name other = "Unknown" ->
      "Account"
  | _, other -> Codex_status_card.plan_type_display_name other

(* ---- terminal_size_telemetry.rs ---- *)
let terminal_columns_bucket cols =
  if cols < 40 then "under-40"
  else if cols < 80 then "40-79"
  else if cols < 120 then "80-119"
  else if cols < 240 then "120-239"
  else if cols < 480 then "240-479"
  else "480-and-up"

let terminal_rows_bucket rows =
  if rows < 15 then "under-15"
  else if rows < 24 then "15-23"
  else if rows < 40 then "24-39"
  else "120-and-up"

(* ---- terminal_visualization_instructions.rs ---- *)
let terminal_visualization_instructions =
  "- This surface is a terminal. When the formatting rules require a visual, include it as text."

(* ---- thread_color.rs / thread_label.rs / thread_links.rs ---- *)
type thread_label_style = Label_plain | Label_cloud

let thread_label_prefix = function
  | Label_plain -> ""
  | Label_cloud -> "☁️ "

let thread_link thread_id = "codex://threads/" ^ thread_id

(* thread_links.rs thread_id: exact codex://threads/<id>
   only; ThreadId::from_string (Uuid::parse_str) must
   round-trip to the same string, so only the canonical
   lowercase hyphenated UUID form is navigable -- extra
   path/query/fragment, control bytes, braced/urn/uppercase
   forms all reject. *)
let thread_id_of_destination destination =
  let prefix = "codex://threads/" in
  let plen = String.length prefix in
  if String.length destination <= plen
     || String.sub destination 0 plen <> prefix
  then None
  else
    let id =
      String.sub destination plen (String.length destination - plen)
    in
    let is_hex c =
      (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    in
    let canonical =
      String.length id = 36
      && List.for_all
           (fun i ->
             if i = 8 || i = 13 || i = 18 || i = 23 then id.[i] = '-'
             else is_hex id.[i])
           (List.init 36 Fun.id)
    in
    if canonical then Some id else None

(* ---- tool_output.rs ---- *)
let tool_preview_lines = 3
let max_preview_line_bytes = 16 * 1024

type tool_output_preview = {
  preview_lines : string list;
  omitted : int;
  full : bool;
}

let tool_output_preview_of output =
  let lines = String.split_on_char '\n' output in
  let n = List.length lines in
  if n <= tool_preview_lines then
    { preview_lines = lines; omitted = 0; full = true }
  else
    {
      preview_lines =
        List.filteri (fun i _ -> i < tool_preview_lines) lines;
      omitted = n - tool_preview_lines;
      full = false;
    }

let tool_preview_omitted_line omitted =
  let unit = if omitted = 1 then "line" else "lines" in
  Printf.sprintf "… +%d %s" omitted unit

(* ---- transcript_mode.rs / turn_tip.rs ---- *)
type transcript_mode = Transcript_owned | Transcript_terminal

type turn_tip = { tip_line : string }

(* ---- user_prompt.rs ---- *)
let request_heading = "## My request for Codex:"

(* user_prompt.rs extract_prompt_request_with_offset:
   rsplit on the heading (last occurrence wins), request
   trimmed, offset at first non-whitespace byte; no
   heading returns the message untrimmed at 0. *)
let extract_prompt_request message =
  let hl = String.length request_heading in
  let mlen = String.length message in
  let rec find_last i acc =
    if i + hl > mlen then acc
    else if String.sub message i hl = request_heading then
      find_last (i + 1) (Some i)
    else find_last (i + 1) acc
  in
  match find_last 0 None with
  | None -> (message, 0)
  | Some i ->
      let start = i + hl in
      let rest = String.sub message start (mlen - start) in
      let rec leading j =
        if j < String.length rest
           && (match rest.[j] with
               | ' ' | '\t' | '\n' | '\r' | '\x0b' | '\x0c' -> true
               | _ -> false)
        then leading (j + 1)
        else j
      in
      (String.trim rest, start + leading 0)

(* ---- vim_search.rs ---- *)
type search_direction = Direction_forward | Direction_backward

type search_query = {
  query_text : string;
  query_direction : search_direction;
}

(* ---- windows_sandbox.rs ---- *)
type windows_sandbox_config = {
  mxc_selected : bool;
  sandbox_mode : string option;
}

let windows_sandbox_enabled c = c.sandbox_mode <> None

(* ---- workspace_messages.rs ---- *)
let workspace_headline_refresh_seconds = 5 * 60

type workspace_headline_result =
  | Headline_available of string option
  | Headline_feature_disabled

type workspace_message = {
  wm_type : string; (* "Headline" | "Announcement" | ... *)
  wm_body : string;
  wm_archived_at : int option;
}

(* workspace_headline_from_response: feature gate first,
   then the first unarchived Headline whose Unicode-trimmed
   body is non-empty; the trimmed body is shown. *)
let workspace_headline_from_response ~feature_enabled messages =
  if not feature_enabled then Headline_feature_disabled
  else
    Headline_available
      (List.find_map
         (fun message ->
           if
             message.wm_archived_at = None
             && message.wm_type = "Headline"
           then
             let headline =
               Codex_markdown_table_render.trim_whitespace
                 message.wm_body
             in
             if headline = "" then None else Some headline
           else None)
         messages)

(* ---- worktree_browser.rs ---- *)
type worktree_owner =
  | Owner_none
  | Owner_unavailable of string
  | Owner_archived of string
  | Owner_resumable of string

type worktree_action =
  | Worktree_resume of string
  | Worktree_copy of string
  | Worktree_remove of string

let untitled_conversation = "Untitled conversation"
