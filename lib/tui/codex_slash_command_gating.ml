(* Slash-command feature gating (unit-test tui round four).
   Upstream: bottom_pane/slash_commands.rs at 52baeae --
   BuiltinCommandFlags, builtins_for_input,
   commands_for_popup, find_builtin_command,
   find_slash_command, queued_slash_action, is_goal_prompt,
   builtin_command_name (extra-o goal), accepts_args.
   Previously occx had only the command table
   (codex_slash) with no feature gating: a disabled
   worktree/dot/voice/goal command still resolved for
   dispatch (fail-open).  This module is the executable
   gating surface; the popup and composer dispatch read
   it.  ococ overlap registered only; no replacement. *)

type flags = {
  collaboration_modes_enabled : bool;
  connectors_enabled : bool;
  plugins_command_enabled : bool;
  token_activity_command_enabled : bool;
  service_tier_commands_enabled : bool;
  daybreak_command_description : string option;
  goal_command_enabled : bool;
  persistent_command_description : string option;
  pets_command_enabled : bool;
  dots_enabled : bool;
  voice_command_enabled : bool;
  worktrees_enabled : bool;
  allow_elevate_sandbox : bool;
  side_conversation_active : bool;
}

let default_flags =
  { collaboration_modes_enabled = false;
    connectors_enabled = false;
    plugins_command_enabled = false;
    token_activity_command_enabled = false;
    service_tier_commands_enabled = false;
    daybreak_command_description = None;
    goal_command_enabled = false;
    persistent_command_description = None;
    pets_command_enabled = false;
    dots_enabled = false;
    voice_command_enabled = false;
    worktrees_enabled = false;
    allow_elevate_sandbox = false;
    side_conversation_active = false }

let all_enabled_flags =
  { collaboration_modes_enabled = true;
    connectors_enabled = true;
    plugins_command_enabled = true;
    token_activity_command_enabled = true;
    service_tier_commands_enabled = true;
    daybreak_command_description = Some "";
    goal_command_enabled = true;
    persistent_command_description = Some "enable persistent mode";
    pets_command_enabled = true;
    dots_enabled = true;
    voice_command_enabled = true;
    worktrees_enabled = true;
    allow_elevate_sandbox = true;
    side_conversation_active = false }

type service_tier_command = {
  tier_id : string;
  tier_name : string;
  tier_description : string;
}

type item =
  | Builtin of Codex_slash.command
  | Service_tier of service_tier_command

let item_command = function
  | Builtin c -> c.Codex_slash.command
  | Service_tier t -> t.tier_name

let item_supports_inline_args = function
  | Builtin c -> c.Codex_slash.supports_inline_args
  | Service_tier _ -> false

let item_available_during_task = function
  | Builtin c -> Codex_slash.available_during_task c
  | Service_tier _ -> true

let goal_controls = [ "clear"; "edit"; "pause"; "resume" ]

let accepts_args item args flags =
  match item with
  | Builtin c
    when c.Codex_slash.variant = "Goal"
         && flags.persistent_command_description <> None ->
      flags.goal_command_enabled
      && List.mem
           (String.lowercase_ascii (String.trim args))
           goal_controls
  | _ -> item_supports_inline_args item

(* builtins_for_input: visible/usable built-ins for the
   current input, enum order preserved. *)
let builtins_for_input flags =
  Codex_slash.built_in ()
  |> List.filter (fun c ->
         let v = c.Codex_slash.variant in
         (flags.allow_elevate_sandbox || v <> "ElevateSandbox")
         && (flags.collaboration_modes_enabled || v <> "Plan")
         && (flags.connectors_enabled || v <> "Apps")
         && (flags.plugins_command_enabled || v <> "Plugins")
         && (flags.token_activity_command_enabled || v <> "Usage")
         && (flags.goal_command_enabled
             || flags.persistent_command_description <> None
             || v <> "Goal")
         && (flags.persistent_command_description <> None
             || v <> "Persistent")
         && (flags.pets_command_enabled || v <> "Pets")
         && (flags.dots_enabled || v <> "Dot")
         && (flags.worktrees_enabled || v <> "Worktree")
         && (flags.voice_command_enabled || v <> "Voice")
         && (flags.daybreak_command_description <> None
             || v <> "Daybreak")
         && ((not flags.side_conversation_active)
             || c.Codex_slash.available_in_side_conversation))

(* commands_for_popup: side conversations show unavailable
   commands without enabling dispatch (side flag cleared
   here); debug* and Apps never appear; service tiers are
   inserted immediately after Model when enabled. *)
let commands_for_popup flags tiers =
  let flags = { flags with side_conversation_active = false } in
  builtins_for_input flags
  |> List.concat_map (fun c ->
         let name = c.Codex_slash.command in
         if
           (String.length name >= 5
           && String.sub name 0 5 = "debug")
           || c.Codex_slash.variant = "Apps"
         then []
         else if
           c.Codex_slash.variant = "Model"
           && flags.service_tier_commands_enabled
         then
           Builtin c :: List.map (fun t -> Service_tier t) tiers
         else [ Builtin c ])

(* builtin_command_name: canonical/alias, plus g + o+ + al
   resolves to Goal. *)
let builtin_command_name name =
  match Codex_slash.of_string name with
  | Some _ as found -> found
  | None ->
      let n = String.length name in
      if
        n >= 4 && name.[0] = 'g'
        && String.sub name (n - 2) 2 = "al"
      then
        let middle = String.sub name 1 (n - 3) in
        if
          middle <> ""
          && String.for_all (fun c -> c = 'o') middle
        then Codex_slash.of_string "goal"
        else None
      else None

(* find_builtin_command: feature gating applies, except
   token-activity, daybreak and side-conversation gating
   are enforced by dispatch, not lookup, so a typed
   command can produce a specific unavailable message. *)
let find_builtin_command name flags =
  match builtin_command_name name with
  | None -> None
  | Some cmd ->
      let flags =
        { flags with
          token_activity_command_enabled = true;
          daybreak_command_description = Some "";
          side_conversation_active = false }
      in
      if
        List.exists
          (fun c ->
            c.Codex_slash.variant = cmd.Codex_slash.variant)
          (builtins_for_input flags)
      then Some cmd
      else None

let find_slash_command name flags tiers =
  match find_builtin_command name flags with
  | Some cmd -> Some (Builtin cmd)
  | None ->
      if flags.service_tier_commands_enabled then
        Option.map
          (fun t -> Service_tier t)
          (List.find_opt (fun t -> t.tier_name = name) tiers)
      else None

type command_match = Exact | Prefix

let match_command_name command lowercase_filter =
  let name = String.lowercase_ascii command in
  if name = lowercase_filter then Some Exact
  else if
    String.length name >= String.length lowercase_filter
    && String.sub name 0 (String.length lowercase_filter)
       = lowercase_filter
  then Some Prefix
  else None

let has_slash_command_prefix name flags tiers =
  let filter = String.lowercase_ascii name in
  List.exists
    (fun item -> match_command_name (item_command item) filter <> None)
    (commands_for_popup flags tiers)

(* parse_slash_name (prompt_args.rs): "/name args" with the
   name token and trimmed args; None when not slash-led. *)
let parse_slash_name text =
  let n = String.length text in
  if n = 0 || text.[0] <> '/' then None
  else
    let rest = String.sub text 1 (n - 1) in
    let name, args =
      match String.index_opt rest ' ' with
      | None -> (rest, "")
      | Some i ->
          ( String.sub rest 0 i,
            String.trim
              (String.sub rest (i + 1) (String.length rest - i - 1)) )
    in
    if name = "" then None else Some (name, args)

type queued_action = Parse_slash | Persistent_command | Literal

let queued_slash_action text flags =
  if flags.persistent_command_description = None then Parse_slash
  else
    match parse_slash_name text with
    | Some (name, args) -> (
        match find_builtin_command name flags with
        | Some cmd
          when cmd.Codex_slash.variant = "Goal"
               || cmd.Codex_slash.variant = "Persistent" ->
            if args = "" then Persistent_command
            else if accepts_args (Builtin cmd) args flags then
              Parse_slash
            else Literal
        | _ -> Parse_slash)
    | None -> Parse_slash

let is_goal_prompt text =
  match parse_slash_name text with
  | Some (name, _) -> (
      match
        builtin_command_name (String.lowercase_ascii name)
      with
      | Some cmd ->
          cmd.Codex_slash.variant = "Goal"
          || cmd.Codex_slash.variant = "Persistent"
      | None -> false)
  | None -> false
