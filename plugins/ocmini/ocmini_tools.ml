(* ocmini plugin: dialogue settings tool definitions, injected
   only into the ocmini/muse/codex waterfall frontends' model
   turns via the generic frontend context hook (never into occ
   TUI/mini/serve/run, whose tool surface stays 1:1 with the
   original). Dialogue settings are decided by the model, not
   by regex matching in the frontend: the model calls one of
   these tools, the plugin validates/decides (waterfall_actions)
   and the host executes the generic core action, whose receipt
   the model relays to the user.

   Model/agent lists are never hardcoded here: list_models /
   list_agents and switch validation resolve against the live
   catalog/config snapshot the host sends with each tool call,
   so upstream or customer-added models work without a code
   change. *)

type definition = {
  name : string;
  description : string;
  properties : (string * string * string) list;
  required : string list;
}

let tool ~name ~description properties required =
  { name; description; properties; required }

let schema_json definition =
  Json.Object
    [
      ("type", Json.String "object");
      ( "properties",
        Json.Object
          (List.map
             (fun (key, kind, desc) ->
               ( key,
                 Json.Object
                   [
                     ("type", Json.String kind);
                     ("description", Json.String desc);
                   ] ))
             definition.properties) );
      ( "required",
        Json.Array
          (List.map (fun key -> Json.String key) definition.required) );
      ("additionalProperties", Json.Bool false);
    ]

let definition_json definition =
  Json.Object
    [
      ("name", Json.String definition.name);
      ("description", Json.String definition.description);
      ("inputSchema", schema_json definition);
    ]

let definitions_json definitions =
  Json.Array (List.map definition_json definitions)

let definitions =
  [
    tool ~name:"switch_model"
      ~description:
        "Switch the model used by this ocmini session. Call this when \
         the user asks to change/switch/use a different model, in any \
         language. The argument may be a full provider/model id or a \
         name fragment (e.g. \"ember\"); it is resolved and validated \
         against the live catalog of currently available chat models. \
         Never invent a model id: if unsure what exists, call \
         list_models first. The new model takes effect from the next \
         step/turn."
      [ ("model", "string", "Model id (provider/model) or name fragment") ]
      [ "model" ];
    tool ~name:"list_models"
      ~description:
        "List the chat models currently available to this ocmini \
         session, resolved live from the catalog and connected \
         providers. Call this when the user asks which models exist, \
         or before switch_model when the requested model is ambiguous."
      [] [];
    tool ~name:"switch_agent"
      ~description:
        "Switch the agent (mode) used by this ocmini session, e.g. \
         build or plan. Validated against the live agent registry; \
         call list_agents if unsure."
      [ ("agent", "string", "Agent id") ] [ "agent" ];
    tool ~name:"list_agents"
      ~description:
        "List the agents currently available in this ocmini session, \
         resolved live from the agent registry/config."
      [] [];
    tool ~name:"set_variant"
      ~description:
        "Set the model variant / thinking effort for this ocmini \
         session (e.g. low, medium, high, max, depending on the \
         current model). Pass \"default\" to clear the variant."
      [ ("variant", "string", "Variant id, or \"default\" to clear") ]
      [ "variant" ];
    tool ~name:"change_directory"
      ~description:
        "Change the working directory of this ocmini session. Call \
         this when the user asks to cd / switch directory / work in \
         another folder. This is not for switching git branches."
      [ ("path", "string", "Directory path (absolute, relative, or ~/...)") ]
      [ "path" ];
    tool ~name:"new_session"
      ~description:
        "Start a new ocmini session (fresh conversation), keeping the \
         current model/agent/directory selection."
      [] [];
    tool ~name:"compact"
      ~description:
        "Compact (summarize) the current session context to free up \
         context window."
      [] [];
    tool ~name:"status"
      ~description:
        "Report the current ocmini session status: model, agent, \
         variant, working directory, session id and token usage."
      [] [];
    tool ~name:"set_thinking"
      ~description:
        "Show or hide thinking/reasoning content in the ocmini \
         waterfall display."
      [ ("enabled", "boolean", "true to show, false to hide") ]
      [ "enabled" ];
    tool ~name:"set_tools"
      ~description:
        "Show or hide tool call lines in the ocmini waterfall display."
      [ ("enabled", "boolean", "true to show, false to hide") ]
      [ "enabled" ];
    tool ~name:"goal"
      ~description:
        "Manage the session goal: action is one of set, view, pause, \
         resume, clear. For set, pass the objective text."
      [
        ("action", "string", "set | view | pause | resume | clear");
        ("objective", "string", "Goal objective (only for action=set)");
      ]
      [ "action" ];
  ]

let names = List.map (fun definition -> definition.name) definitions

(* Appended to the system prompt for ocmini turns only. *)
let instruction =
  "You are running inside ocmini, a dialogue-first frontend: there is \
   no settings UI, so the user changes settings by talking to you. \
   When the user asks (in any language) to change a setting — model, \
   agent, variant/thinking effort, working directory, clearing the \
   conversation, compaction, goal, display options, or to see \
   status/available models/agents — call the matching settings \
   tool (switch_model, list_models, switch_agent, list_agents, \
   set_variant, change_directory, new_session, compact, status, \
   set_thinking, set_tools, goal) \
   instead of merely describing it, and only confirm after the tool \
   result returns. Reply in the user's language. Never invent model \
   or agent ids: the available set changes over time, so call \
   list_models/list_agents when unsure, and let switch validation \
   reject unavailable ones. Be careful with ambiguous requests: \
   switching a git branch is not switching a model — use the shell \
   tool for git operations and do not call switch_model for branch \
   names. ocmini has exactly one conversation, resumed on every \
   start: there is no session list and no switching sessions; \
   new_session archives the old transcript and resets the same \
   conversation in place, and long context is handled by \
   compaction. Only call settings tools when the user actually \
   asked for that change."
