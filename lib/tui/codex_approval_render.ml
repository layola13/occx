(* Approval overlay rendering + stage-1 hybrid gate mapping.
   Upstream: codex-rs/tui/src/bottom_pane/approval_overlay.rs
   (headers, option rows "› 1. Yes, proceed (y)" shape,
   reason/command detail lines), approval keymap
   (y/a/p/d/esc/n/c/o, ctrl-a fullscreen).
   Stage-1 hybrid (user decision 2026-12-23, CONTRACT.md §9):
   opencode popup interaction (Once/Always/Reject) with codex
   wording/keybindings. Mapping: Once = Accept (y),
   Always = Accept_for_session / prefix amendment (a/p),
   Reject = Decline/Cancel (d/esc/n).
   ococ reuse: lib/permission.ml Allow/Deny/Ask ruleset +
   Once/Always/Reject is the interaction engine (already
   wired in occx/lib/codex_permission.ml, integrator-owned);
   this module is the codex-wording render layer over
   Codex_approval state. New because approval_overlay
   presentation is codex surface. *)

open Codex_approval

type hybrid_choice = Once | Always | Reject

let hybrid_of_decision = function
  | Command Accept | File_change Accept
  | Permissions Grant_for_turn
  | Permissions Grant_for_turn_with_strict_auto_review
  | Mcp_elicitation `Accept -> Once
  | Command Accept_for_session | File_change Accept_for_session
  | Command (Accept_with_execpolicy_amendment _)
  | Command (Apply_network_policy_amendment `Allow)
  | Permissions Grant_for_session -> Always
  | Command Decline | Command Cancel
  | Command (Apply_network_policy_amendment `Deny)
  | File_change Decline | File_change Cancel
  | File_change (Accept_with_execpolicy_amendment _)
  | File_change (Apply_network_policy_amendment _)
  | Permissions Deny_permissions
  | Mcp_elicitation `Decline | Mcp_elicitation `Cancel -> Reject

let hybrid_label = function
  | Once -> "Once" | Always -> "Always" | Reject -> "Reject"

(* Shortcut key label per approval keymap action (Linux).
   The displayed hint is the primary binding: decline
   shows esc, MCP decline (esc reserved for cancel)
   shows n, MCP cancel shows esc. *)
let shortcut_label = function
  | "approve" -> "y"
  | "approve_for_session" -> "a"
  | "approve_for_prefix" -> "p"
  | "deny" -> "d"
  | "decline" -> "esc"
  | "decline_without_esc" -> "n"
  | "cancel" -> "c"
  | "cancel_with_esc" -> "esc"
  | "strict_auto_review_r" -> "r"
  | "open_fullscreen" -> "^a"
  | "open_thread" -> "o"
  | other -> other

(* Overlay title per request kind (build_options titles
   in approval_overlay.rs, verbatim). *)
let header = function
  | Exec { network_host = Some host; _ } ->
      Printf.sprintf "Do you want to approve network access to \"%s\"?" host
  | Exec _ -> "Would you like to run the following command?"
  | Permissions_req _ -> "Would you like to grant these permissions?"
  | Apply_patch _ -> "Would you like to make the following edits?"
  | Mcp_elicitation_req { server_name; _ } ->
      "Codex cannot display this form from " ^ server_name ^ "."

let shell_quote arg =
  if arg = "" then "''"
  else if
    String.for_all
      (fun c ->
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || List.mem c [ '_'; '-'; '.'; '/'; ':'; '='; '+'; ','; '@' ])
      arg
  then arg
  else "'" ^ String.concat "'\\''" (String.split_on_char '\'' arg) ^ "'"

(* strip_bash_lc_and_escape: a bash -lc wrapper shows
   only its script; other argv is shell-quoted. *)
let command_line = function
  | [ _shell; "-lc"; script ] | [ _shell; "-c"; script ] -> script
  | [ single ] -> single
  | command -> String.concat " " (List.map shell_quote command)

let detail_lines = function
  | Exec { command; reason; network_host; _ } ->
      (match reason with Some r -> [ "Reason: " ^ r ] | None -> [])
      @ (match network_host with
         | Some _ -> []
         | None -> [ "$ " ^ command_line command ])
  | Permissions_req { reason; _ } ->
      (match reason with Some r -> [ "Reason: " ^ r ] | None -> [])
  | Apply_patch { changed_files; reason; _ } ->
      let description =
        match reason with
        | Some r when r <> "" -> r
        | _ -> "Apply proposed file edits"
      in
      ("Description: " ^ description)
      :: (match changed_files with
          | [] -> [ "Destination: unavailable" ]
          | files -> List.map (fun f -> "Destination: " ^ f) files)
  | Mcp_elicitation_req { server_name; message; _ } ->
      [ "Server: " ^ server_name; ""; message ]

(* Header block (title + detail header) as upstream
   ListSelectionView measures it: title wrapped at the
   inner width with a two-space indent, blank, then the
   build_header lines (Environment/Reason/command for
   exec, Description/Destination for patch, Server/
   message for MCP), each wrapped -- never truncated --
   so a narrow terminal reflows instead of clipping the
   command or the reason.  Network approvals omit the
   command line (build_header). *)
let header_lines ~width req =
  let wrap text =
    Codex_text.wrap_text
      { (Codex_text.wrap_options width) with
        initial_indent = "  "; subsequent_indent = "  " }
      text
  in
  let block lines =
    List.concat_map (fun l -> if l = "" then [ "" ] else wrap l) lines
  in
  wrap (header req)
  @ [ "" ]
  @
  match req with
  | Exec { command; reason; network_host; _ } ->
      block
        ([ "Environment: local" ]
         @ (match reason with
            | Some r -> [ ""; "Reason: " ^ r ]
            | None -> [])
         @ (match network_host with
            | Some _ -> [ "" ]
            | None -> [ ""; "$ " ^ command_line command ]))
  | Permissions_req { reason; _ } ->
      block
        (match reason with Some r -> [ "Reason: " ^ r ] | None -> [])
  | Apply_patch _ -> block (detail_lines req)
  | Mcp_elicitation_req _ -> block (detail_lines req)

let option_lines ~width t req =
  options_for req
  |> List.mapi (fun i (o : option_) ->
         let marker = if i = t.selected then "\xe2\x80\xba " else "  " in
         let first = Printf.sprintf "%s%d. " marker (i + 1) in
         Codex_text.wrap_text
           { (Codex_text.wrap_options width) with
             initial_indent = first;
             subsequent_indent =
               String.make (Codex_text.display_width first) ' ' }
           (Printf.sprintf "%s (%s)" o.label
              (shortcut_label o.shortcut_action)))
  |> List.concat

(* Footer hint composed by the overlay state machine
   (approval_footer_hint via Codex_approval), wrapped
   at the pane width. *)
let hint_lines ~width req =
  Codex_text.wrap_text
    { (Codex_text.wrap_options width) with
      initial_indent = "  "; subsequent_indent = "  " }
    (Codex_approval.footer_hint_text req)

(* Bottom-pane frame shape (approval_overlay snapshots):
   header, blank pair, numbered options, blank, hint. *)
let render_lines ?(width = 80) t =
  match t.current with
  | None -> []
  | Some req ->
      header_lines ~width req
      @ [ ""; "" ]
      @ option_lines ~width t req
      @ [ "" ]
      @ hint_lines ~width req

(* Height-fitted frame (list_selection_view clipping):
   when the header does not fit the pane, options and
   hint stay fully visible, the header is cut from the
   bottom, and an elision row "[... N lines]" (N = the
   full header height) sits directly above the options.
   No view-all hint: ctrl-a fullscreen is not wired in
   this port, so the row must not advertise it. *)
let render_lines_fitted ~width ~max_height t =
  match t.current with
  | None -> []
  | Some req ->
      let full = render_lines ~width t in
      if List.length full <= max_height then full
      else
        let header = header_lines ~width req in
        let options = option_lines ~width t req in
        let hint = hint_lines ~width req in
        let reserve = List.length options + List.length hint + 1 in
        let header_budget = max 0 (max_height - reserve) in
        let shown_header =
          List.filteri (fun i _ -> i < header_budget) header
        in
        let elision =
          Printf.sprintf "  [\xe2\x80\xa6 %d lines]"
            (List.length header)
        in
        let fitted = shown_header @ [ elision ] @ options @ hint in
        if List.length fitted <= max_height then fitted
        else
          (* Degenerate height: keep the tail so the
             selected row and hint survive. *)
          let len = List.length fitted in
          List.filteri (fun i _ -> i >= len - max 0 max_height) fitted

(* Hybrid three-choice view of the same request: first
   Once/Always/Reject option each (opencode interaction). *)
let hybrid_options req =
  let options = options_for req in
  List.filter_map
    (fun choice ->
      List.find_opt
        (fun (o : option_) -> hybrid_of_decision o.decision = choice)
        options
      |> Option.map (fun o -> (choice, o)))
    [ Once; Always; Reject ]

(* --- detail formatting depth (approval_overlay.rs) --- *)
let detail_lines_full ~width req =
  let wrap text =
    Codex_text.wrap_text
      { (Codex_text.wrap_options width) with
        initial_indent = "  "; subsequent_indent = "  " }
      text
  in
  match req with
  | Exec { command; reason; network_host; has_additional_permissions; _ } ->
      (match reason with Some r -> wrap r | None -> [])
      @ (match network_host with
         | Some host -> [ "  Host: " ^ host ]
         | None -> [])
      @ (if has_additional_permissions then
           [ "  Additional permissions requested" ]
         else [])
      @ [ "  $ " ^ command_line command ]
  | Permissions_req { reason; _ } ->
      (match reason with Some r -> wrap r | None -> [])
  | Apply_patch _ as req ->
      List.concat_map
        (fun l -> if l = "" then [ "" ] else wrap l)
        (detail_lines req)
  | Mcp_elicitation_req { server_name; message; has_required_fields; _ } ->
      [ "  Server: " ^ server_name ]
      @ wrap message
      @ (if has_required_fields then
           [ "  This request has required fields." ]
         else [])
