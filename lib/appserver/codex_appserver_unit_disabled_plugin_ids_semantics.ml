(* Unit-test transcription round 23 (appserver line):
   disabledPluginIds saved-list sticky arms, semantic 1:1
   from upstream app-server-protocol v2/thread.rs
   (ThreadSettingsUpdateParams.disabled_plugin_ids and
   ThreadSettings.disabled_plugin_ids: "Replace this
   thread's disabled plugin IDs.  Omitted/null preserves
   the list; [] clears it"; ThreadStart/Resume/Fork
   responses carry the saved list from the config
   snapshot), v2/turn.rs (TurnStartParams
   .disabled_plugin_ids, same replace/preserve/clear
   contract, sticky for subsequent turns),
   app-server/src/request_processors/turn_processor.rs
   (build_thread_settings_overrides: disabled_plugin_ids
   is one of the has_any_overrides arms and lands in
   ThreadSettingsOverrides; thread_settings_update_inner
   shares the builder) and thread_lifecycle.rs /
   thread_processor.rs (resume/fork/start responses read
   config_snapshot.disabled_plugin_ids; a fork inherits
   the source snapshot selection).

   Arms transcribed:
   - thread/settings/update and turn/start replace the
     saved list when present (including [] clearing it);
     absent/null preserves.  A rejected request (typed
     decode: non-array or non-string entries) lands
     nothing: no turn, no notification, no sticky
     approval/cwd change, previous list intact.
   - The saved list is the one echoed everywhere: the
     thread/settings/updated snapshot, and the
     thread/start, thread/resume (running and cold) and
     thread/fork response tails.  It is never silently
     reset to [] by a response tail or dropped by a
     turn/start override (fail-open: the client asked to
     disable plugins and the server reported none
     disabled).
   - thread/fork inherits the source list on the child;
     clearing the child's list does not reach back to
     the source.  thread/start has no disabledPluginIds
     param upstream, so a fresh thread starts empty.

   Lion four-class: pure semantic = the patch decision
   below (preserve vs replace) and the wire projection;
   mock IO = in-process dispatch probes in
   codex_selftest.ml (settings/update, turn/start,
   resume running/cold, fork, with notification and
   response-tail side effects observed); blocked = live
   plugin-capability filtering behind the saved list
   (upstream itself registers "does not yet filter
   plugin capabilities"), the fork-boundary settings
   snapshot restore (no per-turn settings snapshots in
   the store; plain fork inherits the current list),
   rollout persistence of the list across process
   restart, and the 14 native census arms (13 windows /
   1 macOS, cfg re-audited this round, none
   fake-converted); implementation detail = duplicate
   or unknown plugin ids are kept verbatim (upstream
   stores the Vec<String> as given).
   ococ overlap: none (no app-server disabled-plugin
   surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/protocol/v2/thread.rs";
    "app-server-protocol/src/protocol/v2/turn.rs";
    "app-server/src/request_processors/turn_processor.rs";
    "app-server/src/request_processors/thread_lifecycle.rs";
    "app-server/src/request_processors/thread_processor.rs";
  ]

(* Option<Vec<String>> patch: absent/null preserves,
   a present array replaces (empty clears).  Wrong-typed
   values never reach here (typed decode rejects the
   whole request first); they preserve defensively so a
   loose caller can never widen the list by accident. *)
type patch = Preserve | Replace of string list

let patch_of_params params =
  match J.find "disabledPluginIds" params with
  | None | Some J.Null -> Preserve
  | Some (J.Array entries) ->
      let rec strings acc = function
        | [] -> Some (List.rev acc)
        | J.String value :: rest -> strings (value :: acc) rest
        | _ :: _ -> None
      in
      (match strings [] entries with
      | Some values -> Replace values
      | None -> Preserve)
  | Some _ -> Preserve

let apply_patch ~current params =
  match patch_of_params params with
  | Preserve -> current
  | Replace values -> values

let to_json values =
  J.Array (List.map (fun value -> J.String value) values)

(* Plain fork inherits the source selection; the
   boundary-snapshot restore stays registered blocked
   (see header). *)
let at_fork ~current = current
