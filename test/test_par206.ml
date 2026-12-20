(* par206: upstream 2.6.6 nested subagents, compaction timing,
   version identity.
   - plugin/agent.ts: general no longer denies subagent (explore
     still does); session/subagent-depth.ts default limit 2, so a
     subagent can spawn its own subagent, a grandchild cannot.
   - explore description/prompt wording (2.6.6).
   - Compaction header (routes/session CompactionMessage, cli-rs
     compaction.rs): label + cancelled + usage in/out only; the
     original shows no compaction duration (message time carries
     created only). Idle-compaction timing constants are locked
     in test_compact2; the constants themselves are checked here.
   - --version identity tracks the aligned release: 2.6.6. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par206: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let () =
  (* Version identity. *)
  check "release identity 2.6.6"
    (Cli_wire.release_identity () = ("latest", "2.6.6"));

  (* Nested subagents: permissions. *)
  let builtins = Agent.builtins ~home:"/home/test" () in
  let get id = List.find (fun (info : Agent.info) -> info.id = id) builtins in
  let effect info =
    (Permission.evaluate
       (Permission.from_rules [ info.Agent.permissions ])
       "subagent" "*")
      .effect
  in
  check "general may subagent" (effect (get "general") <> Permission.Deny);
  check "explore subagent deny" (effect (get "explore") = Permission.Deny);
  check "general question deny"
    ((Permission.evaluate
        (Permission.from_rules [ (get "general").permissions ])
        "question" "*")
       .effect
     = Permission.Deny);

  (* Explore wording 2.6.6. *)
  let explore = get "explore" in
  check "explore description"
    (match explore.description with
     | Some text -> contains text "Read-only search agent for broad searches"
     | None -> false);
  check "explore prompt line"
    (match explore.system with
     | Some text ->
         contains text
           "Read the relevant parts of files (search matches and targeted \
            line ranges) rather than whole files"
     | None -> false);

  (* Depth: root -> child -> grandchild allowed, great-grandchild
     refused at the default limit 2. *)
  check "default depth 2" (Tool_task.Subagent.default_depth_limit = 2);
  let store = Session_store.create_store () in
  let registry = Agent.registry_of builtins in
  let make_session ?parentID agent =
    match Session_store.create store ?parentID ~agent ~title:agent () with
    | Ok session -> session
    | Error _ -> failwith "par206: session create"
  in
  let root = make_session "build" in
  let spawn parent_id =
    Tool_task.Subagent.execute ~store ~agents:registry
      ~authorize:(fun _ -> true) ~parent_session_id:parent_id
      ~admit:(fun _ -> Ok ())
      ~start_job:(fun _ -> ())
      ~on_progress:(fun _ -> ())
      {
        Tool_task.Subagent.agent = "general";
        description = "nested";
        prompt = "work";
        model = None;
        session_id = None;
      }
  in
  let child_id =
    match spawn root.Session.id with
    | Ok result -> result.output.session_id
    | Error message -> failwith ("par206: child spawn: " ^ message)
  in
  let grandchild_id =
    match spawn child_id with
    | Ok result -> result.output.session_id
    | Error message -> failwith ("par206: grandchild spawn: " ^ message)
  in
  let grandchild = Option.get (Session_store.get store grandchild_id) in
  check "grandchild parent" (grandchild.parentID = Some child_id);
  (match spawn grandchild_id with
   | Ok _ -> failwith "par206: great-grandchild spawn should be refused"
   | Error message ->
       check "depth refusal wording"
         (contains message "Subagent depth limit reached (2)"));

  (* Compaction timing constants (compaction.ts). *)
  check "precompute lead" (Compaction.precompute_lead = 60_000);
  check "cache lifetime" (Compaction.cache_lifetime_ms = 5 * 60_000);
  check "cache margin" (Compaction.cache_margin_ms = 30_000);
  check "cache lifetime default"
    (Compaction.cache_lifetime None = 5 * 60_000);
  check "cache lifetime 1h"
    (Compaction.cache_lifetime (Some "1h") = 3_600_000);

  (* Compaction divider: label + usage, no duration. *)
  let tokens : Message.tokens =
    {
      input = 1000.;
      output = 200.;
      reasoning = 50.;
      cache_read = 9000.;
      cache_write = 0.;
    }
  in
  let message =
    Message.Compaction
      {
        base = Message.base ();
        reason = "auto";
        status =
          Message.Compaction_completed
            {
              model = None;
              credentialID = None;
              native_messages = None;
              native_extra = [];
              summary = "summary text";
              cost = None;
              tokens = Some tokens;
            };
      }
  in
  let lines =
    String.concat "\n"
      (Tui_message.message_lines ~color:false ~width:80 message)
  in
  check "compaction label" (contains lines "Compaction");
  check "compaction usage" (contains lines "10000 in");
  check "compaction usage out" (contains lines "250 out");
  check "compaction summary" (contains lines "summary text");
  print_endline "par206 ok"
