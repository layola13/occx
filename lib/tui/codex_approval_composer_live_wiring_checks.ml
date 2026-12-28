(* Live-wiring checks (close round B): representative
   state transitions for the approval overlay, composer
   history-search and warning-notice clusters, driven
   through the real dispatch / paint entries
   (Codex_approval.handle_key as called by the blocking
   prompt loop, Codex_composer.handle_key,
   Codex_approval_render.render_lines,
   Codex_composer.history_search_footer,
   Codex_render.hint_line_of_app) rather than calling
   the transcribed state machines directly.  The
   decisions behind these entries are delegated to
   Codex_approval_overlay_surface,
   Codex_composer_history_search_state and
   Codex_composer_inline_status respectively. *)

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub hay i m = needle || go (i + 1))
    in
    go 0

let exec_req id =
  Codex_approval.Exec
    { thread_id = "thread-1";
      id;
      command = [ "ls" ];
      reason = None;
      available_decisions =
        [ Codex_approval.Accept;
          Codex_approval.Accept_for_session;
          Codex_approval.Decline;
          Codex_approval.Cancel ];
      network_host = None;
      has_additional_permissions = false }

let permissions_req =
  Codex_approval.Permissions_req
    { thread_id = "thread-1"; request_id = "perm-1"; reason = None }

let mcp_req =
  Codex_approval.Mcp_elicitation_req
    { thread_id = "thread-1";
      server_name = "srv";
      request_id = "mcp-1";
      message = "form";
      has_required_fields = false }

let key c = Codex_key.plain (Codex_key.Char c)
let esc = Codex_key.plain Codex_key.Esc
let enter = Codex_key.plain Codex_key.Enter
let ctrl c = Codex_key.with_ctrl (Codex_key.Char c)

let decided_id = function
  | Codex_approval.Decided (Codex_approval.Exec { id; _ }, _, _) ->
      Some id
  | _ -> None

let current_id (t : Codex_approval.t) =
  match t.current with
  | Some (Codex_approval.Exec { id; _ }) -> Some id
  | Some (Codex_approval.Permissions_req _) -> Some "perm-1"
  | Some (Codex_approval.Mcp_elicitation_req _) -> Some "mcp-1"
  | Some (Codex_approval.Apply_patch { id; _ }) -> Some id
  | None -> None

(* Approval: shortcut decide advances pop-from-back,
   esc on permissions denies only the current request,
   n selects the Cancel row and advances, esc on exec
   aborts and clears the queue. *)
let approval_queue_transitions () =
  let t = Codex_approval.enqueue Codex_approval.empty (exec_req "a") in
  let t = Codex_approval.enqueue t (exec_req "b") in
  let t = Codex_approval.enqueue t permissions_req in
  match Codex_approval.handle_key t (key 'y') with
  | Codex_approval.Decided
      (_, Codex_approval.Command Codex_approval.Accept, t) ->
      current_id t = Some "perm-1"
      && List.length t.queue = 1
      &&
      (match Codex_approval.handle_key t esc with
       | Codex_approval.Decided
           ( _,
             Codex_approval.Permissions
               Codex_approval.Deny_permissions,
             t ) ->
           current_id t = Some "b" && t.queue = []
           &&
           (match Codex_approval.handle_key t (key 'n') with
            | Codex_approval.Decided
                (_, Codex_approval.Command Codex_approval.Cancel, t) ->
                t.current = None && t.done_
            | _ -> false)
       | _ -> false)
  | _ -> false

let approval_esc_clears_queue () =
  let t = Codex_approval.enqueue Codex_approval.empty (exec_req "a") in
  let t = Codex_approval.enqueue t (exec_req "b") in
  match Codex_approval.handle_key t esc with
  | Codex_approval.Decided
      (_, Codex_approval.Command Codex_approval.Cancel, t) ->
      t.current = None && t.queue = [] && t.done_
  | _ -> false

(* Permissions grant arms stay distinct from deny
   through the overlay effect stream. *)
let approval_permissions_grants () =
  let decide_with k =
    let t =
      Codex_approval.enqueue Codex_approval.empty permissions_req
    in
    match Codex_approval.handle_key t k with
    | Codex_approval.Decided (_, Codex_approval.Permissions d, _) ->
        Some d
    | _ -> None
  in
  decide_with (key 'y') = Some Codex_approval.Grant_for_turn
  && decide_with (key 'r')
     = Some Codex_approval.Grant_for_turn_with_strict_auto_review
  && decide_with (key 'a') = Some Codex_approval.Grant_for_session
  && decide_with (key 'd') = Some Codex_approval.Deny_permissions

(* MCP cancel row (c) advances instead of clearing. *)
let approval_mcp_cancel_advances () =
  let t = Codex_approval.enqueue Codex_approval.empty mcp_req in
  let t = Codex_approval.enqueue t (exec_req "b") in
  match Codex_approval.handle_key t (key 'c') with
  | Codex_approval.Decided
      (_, Codex_approval.Mcp_elicitation `Cancel, t) ->
      current_id t = Some "b" && not t.done_
  | _ -> false

(* Approval paint: footer hint composed by the overlay
   state machine reaches render_lines. *)
let approval_footer_hint_paint () =
  let t = Codex_approval.enqueue Codex_approval.empty (exec_req "a") in
  let lines = Codex_approval_render.render_lines ~width:80 t in
  List.exists
    (fun line ->
      contains line "Press enter to confirm or esc to cancel")
    lines

(* Composer history search through handle_key: Ctrl+R
   opens, typing previews the newest match, Ctrl+R
   steps older, Ctrl+S steps back, Enter accepts the
   preview as draft; footer text follows the session. *)
let composer_history_search_transitions () =
  let c = Codex_composer.create () in
  let c = Codex_composer.record_history c "git status" in
  let c = Codex_composer.record_history c "git diff" in
  let c = Codex_composer.record_history c "ls -la" in
  let press c ev = fst (Codex_composer.handle_key c ev) in
  let c = press c (ctrl 'r') in
  let c = press c (key 'g') in
  let c = press c (key 'i') in
  let c = press c (key 't') in
  Codex_composer.text c = "git diff"
  && (match Codex_composer.history_search_footer c with
      | Some footer -> contains footer "enter accept"
      | None -> false)
  &&
  let c = press c (ctrl 'r') in
  Codex_composer.text c = "git status"
  &&
  let c = press c (ctrl 's') in
  Codex_composer.text c = "git diff"
  &&
  let c = press c enter in
  Codex_composer.text c = "git diff"
  && c.history_search = None

(* No-match query keeps the saved draft preview, Enter
   stays in search, Esc restores the draft. *)
let composer_history_search_no_match () =
  let c = Codex_composer.create () in
  let c = Codex_composer.record_history c "git status" in
  let press c ev = fst (Codex_composer.handle_key c ev) in
  let c = press c (key 'd') in
  let c = press c (key 'r') in
  let c = press c (ctrl 'r') in
  let c = press c (key 'z') in
  let c = press c (key 'z') in
  Codex_composer.text c = "dr"
  && (match Codex_composer.history_search_footer c with
      | Some footer -> contains footer "no match"
      | None -> false)
  &&
  let c = press c enter in
  c.history_search <> None
  &&
  let c = press c esc in
  Codex_composer.text c = "dr" && c.history_search = None

(* Warning notice paint: full form at wide width,
   compact form when the hint row narrows. *)
let warning_notice_paint () =
  let app = Codex_app.create ~width:80 ~height:24 in
  let label = "\xe2\x9a\xa0 2 warnings \xc2\xb7 f2 to view" in
  let wide =
    Codex_render.hint_line_of_app ~width:80 ~warning_label:label app
  in
  let narrow =
    Codex_render.hint_line_of_app ~width:30 ~warning_label:label app
  in
  contains wide "2 warnings"
  && contains narrow "\xe2\x9a\xa0 2 \xc2\xb7 f2"
  && not (contains narrow "warnings")


(* --- close round B follow-up: bucket-1 wiring --- *)

let type_text c text =
  let c = ref c in
  String.iter
    (fun ch -> c := fst (Codex_composer.handle_key !c (key ch)))
    text;
  !c

let side_composer () =
  { (Codex_composer.create ()) with
    side_conversation_active = true }

(* Side slash gate through handle_key: /rename and /model
   are rejected with upstream wording, draft retained,
   nothing dispatched; /copy (side-available) dispatches. *)
let side_slash_gate () =
  let c = type_text (side_composer ()) "/rename x" in
  let c', result = Codex_composer.handle_key c enter in
  result
  = Codex_composer.Side_unavailable
      "Side conversations are ephemeral and cannot be renamed."
  && Codex_composer.text c' = "/rename x"
  &&
  let c = type_text (side_composer ()) "/model" in
  let _, result = Codex_composer.handle_key c enter in
  (match result with
   | Codex_composer.Side_unavailable m ->
       contains m "'/model' is unavailable in side conversations"
   | _ -> false)
  &&
  let c = type_text (side_composer ()) "/copy" in
  let _, result = Codex_composer.handle_key c enter in
  match result with
  | Codex_composer.Command cmd -> cmd.command = "copy"
  | _ -> false

(* Side popup offers only side-available commands. *)
let side_popup_filter () =
  let c = type_text (side_composer ()) "/mo" in
  c.popup = None
  || (match c.popup with
      | Some p ->
          List.for_all
            (fun (name, _) -> name <> "model" && name <> "rename")
            p.popup_entries
      | None -> true)

(* Side shell: !ls submits literally, never Run_shell,
   at both composer and chatwidget entries. *)
let side_shell_literal () =
  let c = type_text (side_composer ()) "!ls" in
  (not c.shell_mode)
  &&
  let _, result = Codex_composer.handle_key c enter in
  result = Codex_composer.Submitted "!ls"
  &&
  let chat =
    { (Codex_chatwidget.create ()) with
      active_side_conversation = true }
  in
  let _, effects =
    Codex_chatwidget.handle_input_result chat
      (Codex_composer.Submitted "!ls")
  in
  effects = [ Codex_chatwidget.Start_turn "!ls" ]

(* Side_unavailable commits the upstream error cell. *)
let side_unavailable_notice () =
  let chat = Codex_chatwidget.create () in
  let chat, effects =
    Codex_chatwidget.handle_input_result chat
      (Codex_composer.Side_unavailable
         "'/model' is unavailable in side conversations. Press \
          Ctrl+C to return to the main thread first.")
  in
  effects = [ Codex_chatwidget.Redraw ]
  && List.exists
       (fun cell ->
         match cell with
         | Codex_history_cell.Notice { text } ->
             contains text "unavailable in side conversations"
         | _ -> false)
       chat.transcript.committed

(* Paste during history search lands in the query
   (sanitized), previews the match, and survives the
   next search key instead of being overwritten. *)
let paste_into_history_query () =
  let c = Codex_composer.create () in
  let c = Codex_composer.record_history c "git status" in
  let c = fst (Codex_composer.handle_key c (ctrl 'r')) in
  let c = Codex_composer.paste c "\x1b[31mgit" in
  Codex_composer.text c = "git status"
  && (match Codex_composer.history_search_footer c with
      | Some footer -> contains footer "git"
      | None -> false)
  &&
  let c = fst (Codex_composer.handle_key c (key ' ')) in
  Codex_composer.text c = "git status"

(* $HOME is a shell variable: no skill popup opens over
   it even with a matching skill candidate; $hom does. *)
let dollar_shell_var_no_popup () =
  let c =
    { (Codex_composer.create ()) with
      skill_candidates = [ ("home skill", Some "x") ] }
  in
  let c = type_text c "$HOME" in
  c.popup = None
  && Codex_composer.text c = "$HOME"
  &&
  let c =
    { (Codex_composer.create ()) with
      skill_candidates = [ ("home skill", Some "x") ] }
  in
  let c = type_text c "$hom" in
  c.popup <> None

(* Parent-owned allowlist is the catalog gate, keyed by
   command name: /setup-default-sandbox (ElevateSandbox)
   and /agents bare are allowed, /model is blocked. *)
let parent_owned_catalog_gate () =
  let parent () =
    { (Codex_composer.create ()) with blocks_direct_input = true }
  in
  let c = type_text (parent ()) "/setup-default-sandbox" in
  let _, result = Codex_composer.handle_key c enter in
  (match result with
   | Codex_composer.Command cmd ->
       cmd.command = "setup-default-sandbox"
   | _ -> false)
  &&
  let c = type_text (parent ()) "/model" in
  let _, result = Codex_composer.handle_key c enter in
  result = Codex_composer.Parent_owned_input_blocked
  &&
  let c = type_text (parent ()) "/agents" in
  let _, result = Codex_composer.handle_key c enter in
  match result with
  | Codex_composer.Command cmd -> cmd.command = "agents"
  | _ -> false

let all_pins =
  [ ("approval queue transitions", approval_queue_transitions ());
    ("approval esc clears queue", approval_esc_clears_queue ());
    ("approval permissions grants", approval_permissions_grants ());
    ("approval mcp cancel advances", approval_mcp_cancel_advances ());
    ("approval footer hint paint", approval_footer_hint_paint ());
    ( "composer history search transitions",
      composer_history_search_transitions () );
    ( "composer history search no match",
      composer_history_search_no_match () );
    ("warning notice paint", warning_notice_paint ());
    ("side slash gate", side_slash_gate ());
    ("side popup filter", side_popup_filter ());
    ("side shell literal", side_shell_literal ());
    ("side unavailable notice", side_unavailable_notice ());
    ("paste into history query", paste_into_history_query ());
    ("dollar shell var no popup", dollar_shell_var_no_popup ());
    ("parent owned catalog gate", parent_owned_catalog_gate ()) ]
