(* Stage-1 hybrid permission gate (user decision 2026-12-23,
   revisitable): exec_command first attempts run under the OS
   sandbox (assembly sandbox_prefix, root-wired to this binary's
   sandbox arm); a sandbox denial retries unsandboxed only after
   this gate approves escalation.  The gate is opencode-style popup
   interaction reusing ococ lib/permission.ml semantics
   (Allow/Deny/Ask ruleset, last-match wins, wildcard pattern
   matching, Once/Always/Reject replies, non-interactive reject
   feedback) with codex approval overlay wording and keybindings
   (occx/lib/tui/codex_approval.ml, transcribed from upstream
   approval_overlay.rs; keys y/a/p/d/esc/n).
   Mapping: AskForApproval + execpolicy prefix_rule evaluation
   become a permission ruleset; Once = approve, Always =
   approve-for-session and amend the prefix_rule (in-memory
   session policy; amendment persistence semantics transcribed
   in the sandbox track), Reject = deny.  Registered deviation in
   CONTRACT.md / P0.md until the sandbox layer lands. *)

module Cfg = Codex_config.Codex_config_toml_types
module Execpolicy = Codex_sandbox.Codex_execpolicy
module Dangerous = Codex_sandbox.Codex_dangerous_command
module Approval = Codex_tui.Codex_approval

type effect = Allow | Deny | Ask
type rule = { action : string; resource : string; effect : effect }
type ruleset = rule list
type reply = Once | Always | Reject

(* Wildcard matching after ococ lib/permission.ml wildcard_match:
   '*' matches any run, '?' one char, and a trailing " *" also
   matches the bare prefix. *)
let wildcard_match input pattern =
  let rec go i j =
    if j = String.length pattern then i = String.length input
    else
      match pattern.[j] with
      | '*' ->
          let rec try_from k =
            k <= String.length input && (go k (j + 1) || try_from (k + 1))
          in
          try_from i
      | '?' -> i < String.length input && go (i + 1) (j + 1)
      | c -> i < String.length input && input.[i] = c && go (i + 1) (j + 1)
  in
  let len = String.length pattern in
  if len >= 2 && pattern.[len - 2] = ' ' && pattern.[len - 1] = '*' then
    go 0 0 || input = String.sub pattern 0 (len - 2)
  else go 0 0

(* ococ permission evaluate: last matching rule wins, default Ask *)
let evaluate rules action resource =
  List.fold_left
    (fun found rule ->
      if
        wildcard_match action rule.action
        && wildcard_match resource rule.resource
      then rule.effect
      else found)
    Ask rules

let effect_of_execpolicy = function
  | Execpolicy.Allow -> Allow
  | Execpolicy.Prompt | Execpolicy.Prompt_user -> Ask
  | Execpolicy.Forbidden -> Deny

(* execpolicy prefix_rule -> permission rule: resource is the
   rendered prefix plus a wildcard tail. *)
let rules_of_execpolicy (policy : Execpolicy.policy) =
  List.map
    (fun (rule : Execpolicy.prefix_rule) ->
      let prefix =
        rule.pattern.first
        :: List.map Execpolicy.render_pattern_token rule.pattern.rest
      in
      {
        action = "exec_command";
        resource = String.concat " " prefix ^ " *";
        effect = effect_of_execpolicy rule.decision;
      })
    policy.rules

(* AskForApproval -> base rules.  Stage 1 has no sandbox, so the
   base mirrors upstream intent without it: never = allow all;
   on-request = allow ordinary commands, ask on escalation or
   dangerous commands; untrusted = ask unless an execpolicy
   allow prefix matches; granular = ask on escalation only when
   sandbox_approval is enabled, otherwise deny escalation. *)
let base_rules ~approval ~escalated ~dangerous =
  let rule effect = { action = "exec_command"; resource = "*"; effect } in
  match approval with
  | Cfg.Never -> [ rule Allow ]
  | Cfg.On_request ->
      if escalated || dangerous then [ rule Ask ] else [ rule Allow ]
  | Cfg.Unless_trusted -> [ rule Ask ]
  | Cfg.Granular g ->
      if escalated then
        if g.sandbox_approval then [ rule Ask ] else [ rule Deny ]
      else if dangerous then [ rule Ask ]
      else [ rule Allow ]

type session = {
  mutable execpolicy : Execpolicy.policy;
  mutable amendments : ruleset;
}

let create_session () =
  { execpolicy = Execpolicy.empty_policy; amendments = [] }

let split_words cmd =
  String.split_on_char ' ' cmd |> List.filter (fun s -> s <> "")

let evaluate_command session ~approval ~cmd ~escalated =
  let dangerous =
    Dangerous.is_dangerous_command [ "/bin/sh"; "-c"; cmd ]
  in
  let rules =
    base_rules ~approval ~escalated ~dangerous
    @ rules_of_execpolicy session.execpolicy
    @ session.amendments
    @
    (* dangerous commands ask even when a prefix allows them,
       except under approval_policy=never *)
    if dangerous && approval <> Cfg.Never then
      [ { action = "exec_command"; resource = "*"; effect = Ask } ]
    else []
  in
  evaluate rules "exec_command" cmd

(* Always: approve-for-session + amend prefix_rule (session
   policy and ruleset amendment; file persistence semantics in
   the sandbox track, wiring post-transcription). *)
let amend session ~prefix =
  (match
     Execpolicy.add_prefix_rule session.execpolicy prefix
       Execpolicy.Allow
   with
  | Ok policy -> session.execpolicy <- policy
  | Error _ -> ());
  session.amendments <-
    session.amendments
    @ [
        {
          action = "exec_command";
          resource = String.concat " " prefix ^ " *";
          effect = Allow;
        };
      ]

let noninteractive_feedback =
  "This non-interactive run cannot ask the user for permission, \
   so the request was rejected. Continue without this action."

(* ---- popup (codex overlay wording/keys, opencode interaction) -- *)

let render_popup ~cmd ~prefix ~selected =
  let options =
    Approval.exec_options
      ~available_decisions:
        [
          Approval.Accept;
          Approval.Accept_with_execpolicy_amendment
            (String.concat " " prefix);
          Approval.Accept_for_session;
          Approval.Decline;
          Approval.Cancel;
        ]
      ~network:false ~additional_permissions:false
  in
  let buf = Buffer.create 512 in
  Buffer.add_string buf
    "\nWould you like to run the following command?\n\n";
  Buffer.add_string buf ("  " ^ cmd ^ "\n\n");
  List.iteri
    (fun i (opt : Approval.option_) ->
      Buffer.add_string buf
        (Printf.sprintf "%s %d. %s\n"
           (if i = selected then "›" else " ")
           (i + 1) opt.label))
    options;
  Buffer.add_string buf
    "\nPress enter to confirm or esc to cancel  (y once, a always, \
     n reject)\n";
  (Buffer.contents buf, options)

let reply_of_decision = function
  | Approval.Command Approval.Accept -> Some Once
  | Approval.Command
      (Approval.Accept_for_session
      | Approval.Accept_with_execpolicy_amendment _) ->
      Some Always
  | Approval.Command (Approval.Decline | Approval.Cancel) -> Some Reject
  | _ -> None

(* Interactive popup on /dev/tty when available; otherwise the
   opencode non-interactive reject.  Returns the reply. *)
let ask_popup ~cmd ~prefix =
  let tty =
    try Some (Unix.openfile "/dev/tty" [ Unix.O_RDWR ] 0)
    with Unix.Unix_error _ -> None
  in
  match tty with
  | None -> Reject
  | Some fd ->
      let write s =
        (* The TUI leaves the tty in raw mode (OPOST/ONLCR off), so a
           bare \n moves down without returning to column 0 and each
           popup line stair-steps right.  Emit explicit \r\n. *)
        let buf = Buffer.create (String.length s + 16) in
        String.iter
          (fun c ->
            if c = '\n' then Buffer.add_string buf "\r\n"
            else Buffer.add_char buf c)
          s;
        let b = Bytes.of_string (Buffer.contents buf) in
        ignore (Unix.write fd b 0 (Bytes.length b))
      in
      let saved = Unix.tcgetattr fd in
      let raw =
        {
          saved with
          Unix.c_icanon = false;
          c_echo = false;
          c_vmin = 1;
          c_vtime = 0;
        }
      in
      Unix.tcsetattr fd Unix.TCSANOW raw;
      let selected = ref 0 in
      let rec loop () =
        let text, options = render_popup ~cmd ~prefix ~selected:!selected in
        (* Redraw on a tick: the TUI working spinner repaints the
           alternate screen while the turn thread blocks here, so a
           single write is overwritten and the popup invisible. *)
        write ("\027[H\027[2J" ^ text);
        let ready, _, _ = Unix.select [ fd ] [] [] 0.25 in
        if ready = [] then loop ()
        else
        let buf = Bytes.create 8 in
        let n = Unix.read fd buf 0 8 in
        if n = 0 then Reject
        else
          let s = Bytes.sub_string buf 0 n in
          match s with
          | "y" -> Once
          | "a" | "p" -> Always
          | "n" | "d" | "c" | "\027" -> Reject
          | "\r" | "\n" -> (
              match
                reply_of_decision (List.nth options !selected).decision
              with
              | Some r -> r
              | None -> Reject)
          | "j" | "\027[B" ->
              selected := min (!selected + 1) (List.length options - 1);
              loop ()
          | "k" | "\027[A" ->
              selected := max (!selected - 1) 0;
              loop ()
          | _ -> loop ()
      in
      let result = try loop () with _ -> Reject in
      Unix.tcsetattr fd Unix.TCSANOW saved;
      Unix.close fd;
      result

(* Full gate: evaluate, popup on Ask, apply Always amendment.
   Ok () = run it; Error msg = tool output for the model. *)
let gate session ~approval ~cmd ~escalated ~prefix =
  match evaluate_command session ~approval ~cmd ~escalated with
  | Allow -> Ok ()
  | Deny ->
      Error
        "exec_command denied by permission policy (execpolicy \
         forbidden or granular approval disabled)"
  | Ask -> (
      match ask_popup ~cmd ~prefix with
      | Once -> Ok ()
      | Always ->
          amend session ~prefix;
          Ok ()
      | Reject -> Error noninteractive_feedback)
