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
   become a permission ruleset.  The two upstream "don't ask
   again" decisions stay distinct (lion severity fix
   2026-12-25): For_session = ReviewDecision::ApprovedForSession,
   cached under the exact approval key (canonical command +
   cwd + tty + sandbox_permissions + additional_permissions,
   approvals.rs cache_keys / sandboxing.rs with_cached_approval)
   and nothing else; Amendment =
   ApprovedExecpolicyAmendment, appending the proposed
   prefix_rule to $CODEX_HOME/rules/default.rules
   (exec_policy.rs append_amendment_and_update /
   default_policy_path) and updating the in-memory policy.
   Reject = deny.  The gate never opens /dev/tty itself: the
   caller supplies the ask channel (TUI overlay, app-server
   client request); no channel = explicit reject, mirroring
   upstream exec (approval_warning.rs: non-interactive runs
   immediately reject approval requests). *)

module Cfg = Codex_config.Codex_config_toml_types
module Toml = Codex_config.Codex_toml
module Execpolicy = Codex_sandbox.Codex_execpolicy
module Dangerous = Codex_sandbox.Codex_dangerous_command
module Approval = Codex_tui.Codex_approval

type effect = Allow | Deny | Ask
type rule = { action : string; resource : string; effect : effect }
type ruleset = rule list
(* Amendment carries the execpolicy prefix to persist: the
   client-returned amendment on app-server, the proposed prefix
   ([] = use the gate's proposed prefix) on the TUI popup.
   Abort is upstream ReviewDecision::Abort (cancel): distinct
   from Reject (decline, turn continues) -- the turn is
   interrupted, so the session refuses further gated actions. *)
type reply =
  | Once
  | For_session
  | Amendment of string list
  | Reject
  | Abort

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
  | Cfg.Never -> if escalated then [ rule Deny ] else [ rule Allow ]
  | Cfg.On_request ->
      if escalated || dangerous then [ rule Ask ] else [ rule Allow ]
  | Cfg.Unless_trusted -> [ rule Ask ]
  | Cfg.Granular g ->
      if escalated then
        if g.sandbox_approval then [ rule Ask ] else [ rule Deny ]
      else if dangerous then [ rule Ask ]
      else [ rule Allow ]

(* UnifiedExecApprovalKey (runtimes/unified_exec.rs): the exact
   session-cache key.  [command] is the canonical command string
   as supplied by the handler (the shell script); [executable]
   upstream is command.first() and is covered by [command]. *)
type approval_key = {
  command : string;
  cwd : string;
  tty : bool;
  sandbox_permissions : string;
  additional_permissions : string;
}

type session = {
  mutable execpolicy : Execpolicy.policy;
  mutable amendments : ruleset;
  mutable approved_for_session : approval_key list;
  mutable codex_home : string option;
  mutable aborted : bool;
}

let create_session ?codex_home () =
  {
    execpolicy = Execpolicy.empty_policy;
    amendments = [];
    approved_for_session = [];
    codex_home;
    aborted = false;
  }

(* Cancel aborts one turn only: the runtime is rebuilt per turn
   and clears the flag, so the next turn on the same thread /
   TUI session is not poisoned by the previous interrupt. *)
let begin_turn session = session.aborted <- false

let set_codex_home session codex_home =
  session.codex_home <- Some codex_home

let split_words cmd =
  String.split_on_char ' ' cmd |> List.filter (fun s -> s <> "")

(* Evaluation decision precedence (execpolicy policy.rs
   Evaluation): the most restrictive matched decision wins
   (Forbidden > PromptUser > Prompt > Allow), regardless of
   rule order or layer; a later allow rule never overrides an
   earlier forbidden rule, and the requirements overlay cannot
   be diluted by user/project allow rules.  Prompt prompts are
   then filtered by prompt_is_rejected_by_policy
   (core/src/exec_policy.rs): Never rejects rule prompts,
   Granular.rules=false rejects rule prompts, and
   Granular.sandbox_approval=false rejects escalation prompts
   (but a dangerous-command prompt within existing permissions
   may still surface).  Dangerous heuristics apply only to
   unmatched commands; Never forbids them outright. *)
let evaluate_command session ~approval ~cmd ~key ~escalated =
  let dangerous =
    Dangerous.is_dangerous_command [ "/bin/sh"; "-c"; cmd ]
  in
  let matched =
    List.filter_map
      (fun rule ->
        if
          wildcard_match "exec_command" rule.action
          && wildcard_match cmd rule.resource
        then Some rule.effect
        else None)
      (rules_of_execpolicy session.execpolicy @ session.amendments)
  in
  let decision =
    if List.mem Deny matched then Deny
    else if List.mem Ask matched then
      (* prompt_is_rule = true *)
      match approval with
      | Cfg.Never -> Deny
      | Cfg.Granular g when not g.rules -> Deny
      | _ -> Ask
    else if List.mem Allow matched then Allow
    else if dangerous then
      match approval with Cfg.Never -> Deny | _ -> Ask
    else
      evaluate (base_rules ~approval ~escalated ~dangerous)
        "exec_command" cmd
  in
  match decision with
  | Deny -> Deny
  | _ when List.mem key session.approved_for_session ->
      (* with_cached_approval: an exact-key session approval
         skips prompting; it never overrides a forbidden rule
         or an auto-rejected prompt (checked above) and never
         matches a different command, cwd, tty, or permission
         shape. *)
      Allow
  | effect -> effect

(* AskForApproval Debug names as upstream error wording renders
   them (preparation.rs / handlers/mod.rs). *)
let approval_debug_name = function
  | Cfg.Never -> "Never"
  | Cfg.On_request -> "OnRequest"
  | Cfg.Unless_trusted -> "UnlessTrusted"
  | Cfg.Granular _ -> "Granular"

(* prompt_is_rejected_by_policy for a sandbox-approval prompt
   (not a rules prompt): Never and Granular without
   sandbox_approval auto-reject instead of asking. *)
let sandbox_prompt_rejected = function
  | Cfg.Never -> true
  | Cfg.Granular g -> not g.sandbox_approval
  | Cfg.On_request | Cfg.Unless_trusted -> false

(* Approvable::wants_no_sandbox_approval, exec default
   (sandboxing.rs): a sandbox-denied command retries
   unsandboxed only under UnlessTrusted or Granular with
   sandbox_approval; under OnRequest/Never the denial stands
   with no prompt. *)
let exec_wants_no_sandbox_approval = function
  | Cfg.Unless_trusted -> true
  | Cfg.Granular g -> g.sandbox_approval
  | Cfg.Never | Cfg.On_request -> false

(* Amendment: append the proposed prefix_rule to
   $CODEX_HOME/rules/default.rules (append_amendment_and_update)
   and update the in-memory policy so later matching commands
   skip prompting.  Persistence failure is reported to stderr
   and the in-memory amendment still applies for this session,
   matching upstream's update-then-store ordering closely
   enough for the stage-1 gate; the command itself was already
   approved by the user either way. *)
let amend session ~prefix =
  (match session.codex_home with
  | Some home ->
      let policy_path =
        Filename.concat (Filename.concat home "rules") "default.rules"
      in
      (match
         Execpolicy.blocking_append_allow_prefix_rule ~policy_path prefix
       with
      | Ok () -> ()
      | Error _ ->
          prerr_string
            "warning: failed to persist execpolicy amendment\n";
          flush stderr)
  | None -> ());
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

(* ReviewDecision::denied("rejected by user") feedback. *)
let denied_feedback =
  "The user rejected this action. Continue without this action."

let abort_feedback =
  "The user cancelled this action and interrupted the turn. \
   Continue without this action."

(* ---- exec-policy rules loading (core/src/exec_policy.rs
   policy_files / collect_policy_files / load_exec_policy /
   load_exec_policy_with_warning) ----

   Folders are the enabled config layers' config folders in
   low-to-high precedence (Loader.exec_policy_folders); each
   contributes its rules/*.rules regular files in sorted order,
   parsed sequentially into one policy.  The requirements
   [rules] prefix_rules overlay merges on top.  A parse error
   degrades to the requirements-only policy with a warning
   (never to an empty policy when requirements rules exist);
   read errors are fatal. *)

let collect_policy_files folder =
  let dir = Filename.concat folder "rules" in
  match (try Ok (Sys.readdir dir) with Sys_error msg -> Error msg) with
  | Error msg ->
      if Sys.file_exists dir then
        Error
          (Printf.sprintf "failed to read rules files from %s: %s" dir
             msg)
      else Ok []
  | Ok entries ->
      Ok
        (entries |> Array.to_list
        |> List.filter_map (fun entry ->
               let path = Filename.concat dir entry in
               if
                 Filename.check_suffix entry ".rules"
                 &&
                 match Unix.lstat path with
                 | { Unix.st_kind = Unix.S_REG; _ } -> true
                 | _ -> false
                 | exception Unix.Unix_error _ -> false
               then Some path
               else None)
        |> List.sort String.compare)

let read_policy_file path =
  try
    let ic = open_in_bin path in
    let contents =
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic))
    in
    Ok contents
  with Sys_error msg ->
    Error (Printf.sprintf "failed to read rules file %s: %s" path msg)

(* RequirementsExecPolicyToml::to_policy
   (config/src/requirements_exec_policy.rs): decision is
   required and allow is not permitted in requirements.toml;
   pattern tokens are {token} or {any_of} tables. *)
let requirements_policy raw =
  match Toml.get_path [ "rules"; "prefix_rules" ] raw with
  | None -> Ok Execpolicy.empty_policy
  | Some (Toml.Array []) -> Error "rules prefix_rules cannot be empty"
  | Some (Toml.Array items) ->
      let trim = String.trim in
      let rec go index acc = function
        | [] ->
            Ok
              {
                Execpolicy.empty_policy with
                rules = List.concat (List.rev acc);
              }
        | item :: rest -> (
            let pattern =
              match Toml.get "pattern" item with
              | Some (Toml.Array tokens) -> tokens
              | _ -> []
            in
            if pattern = [] then
              Error
                (Printf.sprintf
                   "rules prefix_rule at index %d has an empty pattern"
                   index)
            else
              let tokens =
                List.mapi
                  (fun token_index token ->
                    let single =
                      match Toml.get "token" token with
                      | Some (Toml.String s) -> Some s
                      | _ -> None
                    in
                    let any_of =
                      match Toml.get "any_of" token with
                      | Some (Toml.Array xs) ->
                          Some
                            (List.filter_map
                               (function
                                 | Toml.String s -> Some s | _ -> None)
                               xs)
                      | _ -> None
                    in
                    let invalid reason =
                      Error
                        (Printf.sprintf
                           "rules prefix_rule at index %d has an                             invalid pattern token at index %d: %s"
                           index token_index reason)
                    in
                    match (single, any_of) with
                    | Some s, None ->
                        if trim s = "" then invalid "token cannot be empty"
                        else Ok (Execpolicy.Single s)
                    | None, Some [] -> invalid "any_of cannot be empty"
                    | None, Some alts ->
                        if List.exists (fun a -> trim a = "") alts then
                          invalid "any_of cannot include empty tokens"
                        else Ok (Execpolicy.Alts alts)
                    | Some _, Some _ ->
                        invalid "set either token or any_of, not both"
                    | None, None -> invalid "set either token or any_of")
                  pattern
              in
              match
                List.find_map
                  (function Error e -> Some e | Ok _ -> None)
                  tokens
              with
              | Some e -> Error e
              | None -> (
                  let tokens =
                    List.filter_map
                      (function Ok t -> Some t | Error _ -> None)
                      tokens
                  in
                  let justification =
                    match Toml.get "justification" item with
                    | Some (Toml.String s) -> Some s
                    | _ -> None
                  in
                  if
                    match justification with
                    | Some s -> trim s = ""
                    | None -> false
                  then
                    Error
                      (Printf.sprintf
                         "rules prefix_rule at index %d has an empty                           justification"
                         index)
                  else
                    match Toml.get "decision" item with
                    | None ->
                        Error
                          (Printf.sprintf
                             "rules prefix_rule at index %d is missing                               a decision"
                             index)
                    | Some (Toml.String "allow") ->
                        Error
                          (Printf.sprintf
                             "rules prefix_rule at index %d has                               decision 'allow', which is not permitted                               in requirements.toml: Codex merges these                               rules with other config and uses the most                               restrictive result (use 'prompt',                               'prompt-user', or 'forbidden')"
                             index)
                    | Some (Toml.String decision) -> (
                        let decision =
                          match decision with
                          | "prompt" -> Some Execpolicy.Prompt
                          | "prompt-user" -> Some Execpolicy.Prompt_user
                          | "forbidden" -> Some Execpolicy.Forbidden
                          | _ -> None
                        in
                        match (decision, tokens) with
                        | Some decision, first :: rest_tokens ->
                            let canonical_matching =
                              Toml.get "canonical_matching" item
                              = Some (Toml.Boolean true)
                            in
                            let heads =
                              Execpolicy.pattern_token_alternatives first
                            in
                            let rules =
                              List.map
                                (fun head ->
                                  {
                                    Execpolicy.pattern =
                                      {
                                        Execpolicy.canonical_matching;
                                        first = head;
                                        rest = rest_tokens;
                                      };
                                    decision;
                                    justification;
                                  })
                                heads
                            in
                            go (index + 1) (rules :: acc) rest
                        | _ ->
                            Error
                              (Printf.sprintf
                                 "rules prefix_rule at index %d has an                                   invalid decision"
                                 index))
                    | Some _ ->
                        Error
                          (Printf.sprintf
                             "rules prefix_rule at index %d has an                               invalid decision"
                             index)))
      in
      go 0 [] items
  | Some _ -> Error "missing field `prefix_rules` in rules"

(* Returns Ok (Some warning) on the parse-error degradation,
   Ok None on a clean load, Error on read/requirements errors. *)
let load_exec_policy session ~folders ~requirements =
  let ( let* ) = Result.bind in
  let* overlay =
    match requirements with
    | None -> Ok Execpolicy.empty_policy
    | Some raw -> requirements_policy raw
  in
  let* paths =
    List.fold_left
      (fun acc folder ->
        let* acc = acc in
        let* files = collect_policy_files folder in
        Ok (acc @ files))
      (Ok []) folders
  in
  let builder = Execpolicy.new_policy_builder () in
  let rec parse_all = function
    | [] -> Ok None
    | path :: rest -> (
        let* contents = read_policy_file path in
        match
          Execpolicy.parse_into builder ~policy_identifier:path contents
        with
        | Ok () -> parse_all rest
        | Error err ->
            Ok
              (Some
                 (Printf.sprintf "failed to parse rules file %s: %s"
                    path (Execpolicy.error_to_string err))))
  in
  let* warning = parse_all paths in
  session.execpolicy <-
    (match warning with
    | Some _ -> overlay
    | None ->
        Execpolicy.merge_overlay (Execpolicy.builder_build builder)
          overlay);
  Ok warning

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
  | Approval.Command Approval.Accept_for_session -> Some For_session
  | Approval.Command (Approval.Accept_with_execpolicy_amendment _) ->
      Some (Amendment [])
  | Approval.Command Approval.Decline -> Some Reject
  | Approval.Command Approval.Cancel -> Some Abort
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
      (* Bottom-pane placement like upstream approval_overlay:
         anchor at the last row and draw upward, clearing only
         the popup's own rows.  No full-screen clear and no
         periodic redraw (the old \027[2J tick flickered);
         repaint only when the selection moves.  In the TUI
         this fallback is not used at all: the integrator
         supplies the overlay ask (see gate ?ask). *)
      let draw first =
        let text, options =
          render_popup ~cmd ~prefix ~selected:!selected
        in
        let lines = String.split_on_char '\n' text in
        let n = List.length lines in
        let buf = Buffer.create 1024 in
        if first then
          Buffer.add_string buf
            (Printf.sprintf "\027[999;1H\027[%dA" (n - 1))
        else Buffer.add_string buf (Printf.sprintf "\027[%dA" (n - 1));
        List.iteri
          (fun i line ->
            Buffer.add_string buf "\r\027[2K";
            Buffer.add_string buf line;
            if i < n - 1 then Buffer.add_string buf "\n")
          lines;
        write (Buffer.contents buf);
        options
      in
      let rec loop first =
        let options = draw first in
        let buf = Bytes.create 8 in
        let n = Unix.read fd buf 0 8 in
        if n = 0 then Reject
        else
          let s = Bytes.sub_string buf 0 n in
          match s with
          | "y" -> Once
          | "a" -> For_session
          | "p" -> Amendment []
          | "n" | "d" -> Reject
          | "c" | "\027" -> Abort
          | "\r" | "\n" -> (
              match
                reply_of_decision (List.nth options !selected).decision
              with
              | Some r -> r
              | None -> Reject)
          | "j" | "\027[B" ->
              selected := min (!selected + 1) (List.length options - 1);
              loop false
          | "k" | "\027[A" ->
              selected := max (!selected - 1) 0;
              loop false
          | _ -> loop false
      in
      let result = try loop true with _ -> Reject in
      Unix.tcsetattr fd Unix.TCSANOW saved;
      Unix.close fd;
      result

(* Full gate: evaluate, ask on Ask through the caller-supplied
   channel, apply the distinct session/amendment decisions.
   No ask channel (exec, app-server without a client approval
   route) rejects explicitly and never touches /dev/tty.
   Ok () = run it; Error msg = tool output for the model. *)
let gate ?ask ?(retry = false) ?(patch = false) session ~approval ~cmd
    ~cwd ~tty ~sandbox_permissions ~additional_permissions ~escalated
    ~prefix =
  let key =
    { command = cmd; cwd; tty; sandbox_permissions; additional_permissions }
  in
  if session.aborted then
    (* A previous cancel aborted this turn: no further gated
       action runs (upstream interrupts the turn outright). *)
    Error abort_feedback
  else if escalated && patch && sandbox_prompt_rejected approval then
    (* assess_patch_safety rejects_sandbox_approval: Never /
       Granular without sandbox_approval reject an out-of-sandbox
       patch outright instead of asking (or silently allowing). *)
    Error
      "writing outside of the project; rejected by user approval \
       settings"
  else if escalated && retry && not (exec_wants_no_sandbox_approval approval)
  then
    (* orchestrator.rs: no no-sandbox retry under OnRequest/Never;
       the caller surfaces the original sandbox denial. *)
    Error "command failed; retry without sandbox?"
  else if
    escalated && (not retry) && (not patch)
    && sandbox_permissions = "with_additional_permissions"
    && approval <> Cfg.On_request
  then
    (* normalize_and_validate_additional_permissions *)
    Error
      (Printf.sprintf
         "approval policy is %s; reject command — you cannot request \
          additional permissions unless the approval policy is OnRequest"
         (approval_debug_name approval))
  else if
    escalated && (not retry) && (not patch)
    && sandbox_prompt_rejected approval
  then
    (* preparation.rs: an escalated request whose prompt the
       policy auto-rejects is an error, never a silent
       unsandboxed run under the Never-allow base rule. *)
    Error
      (Printf.sprintf
         "approval policy is %s; reject command — you cannot ask for \
          escalated permissions if the approval policy is %s"
         (approval_debug_name approval)
         (approval_debug_name approval))
  else
  match evaluate_command session ~approval ~cmd ~key ~escalated with
  | Allow -> Ok ()
  | Deny ->
      Error
        "exec_command denied by permission policy (execpolicy \
         forbidden or granular approval disabled)"
  | Ask -> (
      match ask with
      | None -> Error noninteractive_feedback
      | Some ask -> (
          match ask ~cmd ~prefix with
          | Once -> Ok ()
          | For_session ->
              session.approved_for_session <-
                key :: session.approved_for_session;
              Ok ()
          | Amendment returned ->
              (* A patch approval carries no execpolicy amendment
                 upstream; an empty prefix would amend to a
                 match-all rule.  Both skip persistence, the
                 approved action itself still runs. *)
              let amendment_prefix =
                if returned = [] then prefix else returned
              in
              if (not patch) && amendment_prefix <> [] then
                amend session ~prefix:amendment_prefix;
              Ok ()
          | Reject -> Error denied_feedback
          | Abort ->
              session.aborted <- true;
              Error abort_feedback))
