(* Unit-test surface, fourteenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for app
   session_lifecycle_requests (66) + safety_buffering
   (14) + side_chat_policy (13) + permission_selection
   (6) + patch_approval (5) = 104, form not copied;
   assertions not weakened.  Fail-open first:
   approve-for-me/permission selections only for their
   confirmed thread, dynamic/MCP tools only own
   namespace approval-gated verified caller, safety
   retry rejects unsupported permissions before
   interrupting, patch approval accepts once for its
   turn+item, settled replay never reopens, admitted
   input never resent, delete/archive/cd never apply
   on failure.  Snapshot entries pinned on
   state/wording only.  Negative probes permanent.
   ococ overlap registered only. *)

module S = Codex_app_lifecycle_safety_state

let all_pins =
  [ (* ---- session_lifecycle_requests (66) ---- *)
    ("diff result matches server session thread cwd",
     S.result_matches ~session:"s" ~thread:"t" ~cwd:"/w"
       ~want_session:"s" ~want_thread:"t" ~want_cwd:"/w"
     && not
          (S.result_matches ~session:"s" ~thread:"other" ~cwd:"/w"
             ~want_session:"s" ~want_thread:"t" ~want_cwd:"/w"));
    ("late startup skills do not overwrite refresh",
     S.installs ~generation:2 ~current:2
     && not (S.installs ~generation:1 ~current:2));
    ("cloud refreshes account skills without list rpc",
     S.cloud_skills_refresh ~cloud:true ~lookup_pending:true
     = (true, false, true)
     && S.cloud_skills_refresh ~cloud:false ~lookup_pending:false
        = (false, false, false));
    ("cloud enter recovers drafts from receipts",
     S.receipt_recovery ~admitted:true ~duplicate:false = (false, "")
     && S.receipt_recovery ~admitted:false ~duplicate:true
        = (false, "")
     && S.receipt_recovery ~admitted:false ~duplicate:false
        = (true, "draft"));
    ("failed cloud interrupt retried same turn",
     S.interrupt_retry ~failed:true ~turn:"running"
       ~running_turn:"running"
     && not
          (S.interrupt_retry ~failed:true ~turn:"other"
             ~running_turn:"running"));
    ("passive correction preserves rendered markdown",
     S.correction_append ~printed:"An answer"
       ~corrected:"An answer\n\n**More detail**"
     = "\n\n**More detail**");
    ("passive correction retires deferred fragment",
     S.fragment_retired ~corrected:"• Recovered reply"
       ~fragment:"Recovered"
     && not (S.fragment_retired ~corrected:"x" ~fragment:"y"));
    ("recovered native tail prints before pending reply",
     S.recovered_order ~recovered:"• Recovered reply"
       ~pending:"pending"
     = [ "• Recovered reply"; "pending" ]);
    ("quiet cloud recovery keeps the draft",
     S.cloud_recovery_notice `Timeout
     = "■ Cloud could not restore the reply stream in time. Your draft is still here."
     && S.cloud_recovery_notice `Sign_in_changed
        = "■ Your cloud sign-in changed or expired. Sign in again to access this conversation."
     && S.cloud_recovery_notice `Network_blocked
        = "■ The current network policy blocks cloud reconnection."
     && not (S.recovery_submits ~history_ok:false ~admitted:false)
     && not (S.recovery_submits ~history_ok:true ~admitted:true));
    ("cloud recovery discards reply cut short by steers",
     S.steer_cut_reply ~cut_short:true ~fragment:"The build is"
       ~final:"Linux passed"
     = (false, "Linux passed")
     && S.steer_cut_reply ~cut_short:false ~fragment:"f" ~final:"g"
        = (true, "f"));
    ("question draft survives partial preload",
     S.question_draft_survives ~outcome_arrived:false
     && not (S.question_draft_survives ~outcome_arrived:true));
    ("replayed start question cannot reopen settled",
     not (S.replay_reopens ~settled:true ~newer:false)
     && S.replay_reopens ~settled:false ~newer:true);
    ("superseded draft suppresses replayed skip",
     S.skip_suppressed ~superseded:true ~replayed:true
     && not (S.skip_suppressed ~superseded:false ~replayed:true));
    ("question replay drafts only same successful turn",
     S.draft_kept ~turn:"current" ~current:"current" ~completed:true
     && not
          (S.draft_kept ~turn:"newer" ~current:"current"
             ~completed:true)
     && not
          (S.draft_kept ~turn:"current" ~current:"current"
             ~completed:false));
    ("cloud async question reply uses cloud admission",
     S.cloud_question_admission ~malformed:true ~receipt:true
       ~remote_answer:false
     = `Hold_disconnected
     && S.cloud_question_admission ~malformed:false ~receipt:false
          ~remote_answer:false
        = `Hold_queue
     && S.cloud_question_admission ~malformed:false ~receipt:true
          ~remote_answer:false
        = `Admit
     && S.cloud_question_admission ~malformed:false ~receipt:true
          ~remote_answer:true
        = `Needs_history);
    ("startup prompt retries before queued input",
     S.startup_order ~attachment_lost:true = [ "startup"; "queued" ]
     && S.startup_order ~attachment_lost:false = [ "queued" ]);
    ("startup loss holds input preserves order",
     S.held_submissions ~disconnected:true ~queued:[ "initial" ] = []
     && S.held_submissions ~disconnected:false ~queued:[ "initial" ]
        = [ "initial" ]
     && S.lost_access_notice
        = "■ Your account no longer has access to this cloud conversation.");
    ("reopening disconnected resumes only unsent",
     S.resume_submissions ~admitted:true ~unsent:[ "x" ] = []
     && S.resume_submissions ~admitted:false ~unsent:[ "x" ] = [ "x" ]);
    ("resume picker reconciles admitted steers",
     not S.resume_sends_turn
     && S.resume_submissions ~admitted:true ~unsent:[ "steer" ] = []);
    ("conventional steer defers review holds lost reply",
     S.steer_confirmed ~receipt_id:"c1" ~client_id:"c1"
     && not (S.steer_confirmed ~receipt_id:"c2" ~client_id:"c1"));
    ("queued start rejection restores draft",
     S.start_rejection ~rejected:true ~draft:"queued draft"
     = ("queued draft", [])
     && S.start_rejection ~rejected:false ~draft:"d" = ("", [ "d" ]));
    ("daybreak refusal switch only offered no resend",
     S.daybreak_switch ~offered:true ~read_ok:false
       ~current_model:"cur" ~target_model:"tgt"
     = ("cur", false, false)
     && S.daybreak_switch ~offered:true ~read_ok:true
          ~current_model:"cur" ~target_model:"tgt"
        = ("tgt", true, false));
    ("daybreak command persists confirms each selection",
     S.daybreak_persist ~enabled:true ~supported:true
       ~chatgpt_account:true
     && not
          (S.daybreak_persist ~enabled:true ~supported:true
             ~chatgpt_account:false)
     && S.contains (S.daybreak_unsupported_notice "standard-only")
          "Daybreak support for model standard-only");
    ("returning side chat reads parent only reattaching",
     S.parent_read ~reattaching:true
     && not (S.parent_read ~reattaching:false));
    ("same thread retry keeps subscription restores draft",
     S.same_thread_retry ~same_thread:true = (true, false, true)
     && S.same_thread_retry ~same_thread:false = (false, true, true));
    ("fork keeps collapsed question draft in source",
     S.fork_question_draft ~source:"Northern Europe"
     = ("Northern Europe", "", false));
    ("oss daemon resume rejects another provider",
     not (S.provider_resume_ok ~loaded:"openai" ~requested:"ollama")
     && S.provider_resume_ok ~loaded:"openai" ~requested:"openai");
    ("approve for me only initially resumed thread",
     S.approve_for_me_applies ~initial_thread:"t" ~thread:"t"
       ~restricted:false
     && not
          (S.approve_for_me_applies ~initial_thread:"t" ~thread:"o"
             ~restricted:false)
     && not
          (S.approve_for_me_applies ~initial_thread:"t" ~thread:"t"
             ~restricted:true)
     && not (S.path_readable ~private_path:true)
     && S.path_readable ~private_path:false);
    ("first prompt counts once before after resume",
     S.first_prompt_count ~resumed:false = 1
     && S.first_prompt_count ~resumed:true = 1);
    ("read only history hides statusline until resume",
     not (S.statusline_visible ~read_only:true
            ~interactive_resume:false)
     && S.statusline_visible ~read_only:true ~interactive_resume:true);
    ("cloud resume current directory no cwd override",
     not (S.cwd_override_needed ~current:"/w" ~target:"/w")
     && S.cwd_override_needed ~current:"/w" ~target:"/x");
    ("resume picker host directory local and cloud",
     S.picker_providers ~switched:false = [ "current" ]);
    ("remote resume picker lists all providers switch",
     S.picker_providers ~switched:true = []);
    ("delete current thread navigates only after success",
     S.delete_navigates ~succeeded:true
     && not (S.delete_navigates ~succeeded:false));
    ("external transport dynamic tools task mentions",
     S.dynamic_namespace = "codex_tui"
     && S.task_mention_found ~registered:true ~title:"Bluebird"
     && not (S.task_mention_found ~registered:false ~title:"Bluebird"));
    ("embedded archive completes after command center",
     S.archive_opens_center ~requested:true
     && S.archive_clears ~succeeded:true);
    ("archive opens center before server replies",
     S.archive_opens_center ~requested:true
     && S.archive_keeps_session ~cleanup_failed:false
          ~server_failed:true
     && not
          (S.archive_keeps_session ~cleanup_failed:false
             ~server_failed:false));
    ("archive progress keeps session cleanup fails",
     S.archive_keeps_session ~cleanup_failed:true ~server_failed:false);
    ("fullscreen archive progress terminal shrink",
     S.archive_keeps_session ~cleanup_failed:true ~server_failed:false
     && not (S.archive_clears ~succeeded:false));
    ("archive current thread returns to agents",
     S.archive_clears ~succeeded:true
     && not (S.archive_clears ~succeeded:false));
    ("local daemon approval gated mcp both paths",
     S.mcp_tool_count = 9 && S.mcp_default_approval = "approve"
     && S.mcp_tool_approval = "prompt"
     && S.mcp_unauthorized_status = 401
     && S.mcp_authorized ~token:"tok" ~expected:"tok"
     && not (S.mcp_authorized ~token:"forged" ~expected:"tok")
     && not (S.mcp_authorized ~token:"" ~expected:"tok")
     && S.forged_caller_notice = "Unverified task caller"
     && S.contains S.reconnecting_tool_notice "tool was not sent");
    ("local mcp respects configured managed requirements",
     S.mcp_injected ~name_taken:false ~managed_forbids:false
     && not (S.mcp_injected ~name_taken:true ~managed_forbids:false)
     && not (S.mcp_injected ~name_taken:false ~managed_forbids:true));
    ("older external starts without unsupported tools",
     S.legacy_start_attempts
     = [ ("namespace", "paginated"); ("null", "paginated");
         ("null", "null") ]);
    ("embedded dispatches only its own dynamic tools",
     S.dynamic_dispatch ~namespace:"codex_tui" ~own:true
     && not (S.dynamic_dispatch ~namespace:"codex_tui" ~own:false)
     && not (S.dynamic_dispatch ~namespace:"other" ~own:true));
    ("dynamic ignore other namespaces dispatch tui",
     S.dynamic_dispatch ~namespace:"codex_tui" ~own:true
     && not (S.dynamic_dispatch ~namespace:"agent" ~own:true)
     && S.legacy_delegation_rejected);
    ("older pagination reconciles review prompts",
     S.review_marker_page ~marker_page:0 ~loaded_pages:2
     && not (S.review_marker_page ~marker_page:2 ~loaded_pages:2));
    ("transcript alt beginning loads every older page",
     S.history_page_limit_positive
     && S.review_marker_page ~marker_page:0 ~loaded_pages:4);
    ("legacy history negotiates once resume fork",
     S.legacy_negotiation_attempts = [ "paginated"; "null" ]
     && not (S.legacy_reprobed ~negotiated:true));
    ("legacy start retries unsupported paginated variant",
     S.legacy_retry ~unsupported_variant:true ~method_not_found:false
     && not
          (S.legacy_retry ~unsupported_variant:false
             ~method_not_found:false));
    ("legacy resume retries generic method not found",
     S.legacy_retry ~unsupported_variant:false ~method_not_found:true);
    ("legacy fork avoids unsupported fields",
     S.legacy_retry ~unsupported_variant:true ~method_not_found:true
     && S.legacy_negotiation_attempts = [ "paginated"; "null" ]);
    ("paginated fork survives hydration failure",
     S.fork_requests_on_hydration_failure = 1);
    ("underfilled scrollback fetches without transcript",
     S.scrollback_loading = "Loading earlier messages…"
     && S.scrollback_earlier = "Earlier messages available."
     && not S.scrollback_opens_transcript);
    ("paginated workflows never full thread history",
     not (S.full_history_requested ~paginated:true));
    ("overview stop uses history mode turn lookup",
     S.stop_include_turns ~legacy:false = [ false ]);
    ("overview seeds loaded when listing unavailable",
     S.overview_seed_reads = 1);
    ("overview stop full history after legacy",
     S.stop_include_turns ~legacy:true = [ false; true ]);
    ("cold subagent excludes inherited parent history",
     S.subagent_history ~child:"child-only paginated history"
       ~parent:"parent-only paginated history"
     = "child-only paginated history"
     && S.subagent_history ~child:"parent-only" ~parent:"parent-only"
        = "");
    ("managed worktree bind owner only fork history",
     S.contains S.worktree_refusal
       "Cannot fork into this worktree because developer instructions differ"
     && S.worktree_history_inherited ~fork:true
     && not (S.worktree_history_inherited ~fork:false));
    ("changing directory preserves trust permissions hooks",
     S.cd_applies ~blocked:false ~trust_ok:true
     && not (S.cd_applies ~blocked:true ~trust_ok:true)
     && S.cd_approval ~trusted:false = "untrusted"
     && S.cd_approval ~trusted:true = "on_request"
     && S.contains (S.cd_blocker_notice `Trust_changed)
          "Folder trust changed"
     && S.cd_blocker_notice `Profile
        = "■ Permission profile cannot be preserved by /cd."
     && S.cd_blocker_notice `Mcp_loading
        = "■ MCP inventory is still loading.");
    ("fresh session keeps name draft cycling backends",
     S.fresh_session_kept ~name:"Add User" ~draft:"unsent draft"
     = ("Add User", "unsent draft"));
    ("lifecycle avoids redundant subagent metadata reads",
     S.metadata_reads ~cached:true = (0, 0)
     && S.metadata_reads ~cached:false = (1, 1));
    ("external writer escape preserves explicit quits",
     not (S.external_writer_exits ~explicit_quit:false)
     && S.external_writer_exits ~explicit_quit:true);
    ("command center read only failure preservation",
     not S.read_only_starts_turn
     && S.summary_history_notice
        = "• Showing up to 100 recent prompts and final replies. Intermediate messages and tool activity are unavailable.");
    ("provider error preserves partial history notice",
     S.provider_error_notice ~partial:true = S.summary_history_notice
     && S.provider_error_notice ~partial:false = "");
    ("snapshot switch discards queued previous history",
     S.switch_render ~previous:"Previous thread transcript"
       ~next:"Next thread prompt"
     = "Next thread prompt");
    (* ---- safety_buffering (14) ---- *)
    ("safety recourse handles policy block",
     S.safety_notice ~domain:"cyber" ~error_domain:"bio"
     = S.safety_generic_notice
     && S.contains (S.safety_notice ~domain:"bio" ~error_domain:"bio")
          "research and safety considerations."
     && S.safety_trigger = "safety_recourse_follow_up");
    ("active interrupt nonblocking coalesces repeated",
     S.interrupt_requests ~repeated:true = 1
     && S.interrupt_requests ~repeated:false = 1);
    ("overview acknowledges inactive steer before interrupt",
     S.steer_ack_order = [ "acknowledge"; "interrupt" ]);
    ("returning running task restores partial reply",
     S.partial_reply ~prefix:"" ~parts:[ "One"; "two"; "three" ]
     = "One two three"
     && S.count_occurrences "One two three" "One two" = 1
     && S.approval_routed ~owner:"a" ~foreground:"a"
     && not (S.approval_routed ~owner:"a" ~foreground:"b"));
    ("cold command center releases older idle roots",
     S.idle_root_released ~oldest:"old" ~current:"cur"
     && not (S.idle_root_released ~oldest:"cur" ~current:"cur"));
    ("embedded switch routes background approval draft",
     S.background_approval_owner ~session:"s1" ~current:"s1"
     && not (S.background_approval_owner ~session:"s1" ~current:"s2")
     && S.reset_blocked ~protected_modal:true
     && not (S.reset_blocked ~protected_modal:false));
    ("safety retry forks previous faster settings",
     S.safety_retry_model = "faster" && S.safety_retry_effort = "low"
     && S.retry_prompt_count ~source:1 ~retry:1 = (1, 1));
    ("safety retry preserves committed steer",
     S.committed_steer_count = 1);
    ("safety retry forks first no duplicate prompt",
     S.retry_prompt_count ~source:1 ~retry:1 = (1, 1)
     && S.safety_retry_allowed ~attempt:1);
    ("safety retry can retry first turn second time",
     S.safety_retry_allowed ~attempt:2
     && not (S.safety_retry_allowed ~attempt:3));
    ("safety retry replays older interruption notices",
     S.interruption_notice_replayed ~interrupted_previous:true
     && not (S.interruption_notice_replayed
               ~interrupted_previous:false));
    ("safety retry branch failure preserves draft",
     S.branch_failure_keeps ~failed:true ~draft:"unsent" = "unsent"
     && S.branch_failure_keeps ~failed:false ~draft:"unsent" = "");
    ("safety retry rejects unsupported before interrupt",
     S.safety_retry_rejects ~permissions_supported:false
     && not (S.safety_retry_rejects ~permissions_supported:true));
    ("safety retry preserves unconfirmed permissions",
     S.unconfirmed_permissions_kept ~confirmed:false
     && not (S.unconfirmed_permissions_kept ~confirmed:true));
    (* ---- side_chat_policy (13) ---- *)
    ("temporary side sends policy first request",
     S.contains (S.side_policy ~temporary:true) "<side_conversation>"
     && S.contains (S.side_policy ~temporary:true) "Scheduled updates");
    ("saved side preserves prefix retires persistent",
     S.parent_prefix_preserved ~parent:"parent" ~child:"parent side"
     && not (S.parent_prefix_preserved ~parent:"parent" ~child:"x")
     && S.persistent_retired_notice
        = "The previously provided persistent-mode instructions no longer apply."
     && S.side_reasoning_effort = "disabled");
    ("temporary side archive warns keeps on failure",
     S.side_archive_warning
     = "This will discard unsent input and lose this temporary chat’s history."
     && S.side_archive_keeps ~cleanup_failed:true
     && not (S.side_archive_keeps ~cleanup_failed:false));
    ("saved side title only first direct input",
     S.side_title ~first_direct:"Why is CI failing"
       ~parent_name:"Release plan"
     = "Why is CI failing");
    ("parked side finishes original backend",
     S.side_backend_kept ~original:"b1" ~current:"b1"
     && not (S.side_backend_kept ~original:"b1" ~current:"b2"));
    ("lagged side buffers detached editor unchanged",
     S.side_editor_kept ~detached:true);
    ("side history page survives backend reconnect",
     S.side_backend_kept ~original:"b1" ~current:"b1"
     && S.side_editor_kept ~detached:true);
    ("leaving selected side other root preserves editor",
     S.side_editor_kept ~detached:true
     && S.pasted_input_kept ~source_draft:"side draft" = "side draft");
    ("reopening saved side search only cold resume",
     S.side_search_restored ~cold_resume:true
     && not (S.side_search_restored ~cold_resume:false));
    ("pending scrollback keeps pasted source draft",
     S.pasted_input_kept ~source_draft:"pasted" = "pasted");
    ("scrollback cycles saved sides after resume",
     not (S.side_cycle_leaks ~transcript:"Side question")
     && S.side_cycle_leaks ~transcript:"Main-only prompt");
    ("overview delete only verified saved sides",
     S.side_delete_verified ~verified:true
     && not (S.side_delete_verified ~verified:false)
     && S.side_delete_error "x" = "thread not loaded: x");
    ("reselecting rebound side restores evicted history",
     S.rebound_history_count ~text:"Answer" ~answer:"Answer" = 1
     && not (S.side_cycle_leaks ~transcript:"Saved side question"));
    (* ---- permission_selection (6) ---- *)
    ("statusline embedded enforcement ambiguous sandbox",
     S.ambiguous_sandbox_profile = ("managed", "offline"));
    ("builtin permission adopts server settings",
     S.permission_adopted ~confirmed:true
     && not (S.permission_adopted ~confirmed:false)
     && S.permission_requested_notice ":workspace"
        = "• Permission selection requested: :workspace");
    ("matching builtin submits pending prompt",
     S.pending_prompt_submits ~matching:true ~confirmed:true
     && not (S.pending_prompt_submits ~matching:true ~confirmed:false)
     && not (S.pending_prompt_submits ~matching:false ~confirmed:true));
    ("inline server holds queued until confirmation",
     S.queued_prompt_held ~confirmed:false
     && not (S.queued_prompt_held ~confirmed:true));
    ("custom uses server definition preserves rejection",
     S.custom_permission_state ~rejected:true ~prior:"prior"
       ~server:"other"
     = "prior"
     && S.custom_permission_state ~rejected:false ~prior:"prior"
          ~server:"other"
        = "other"
     && S.reject_again_noop ~already_rejected:true);
    ("accepted permissions survive directory change",
     S.accepted_permissions_kept ~accepted:true ~notified:false
     && not (S.accepted_permissions_kept ~accepted:false
               ~notified:false));
    (* ---- patch_approval (5) ---- *)
    ("active patch pager preserves accepts once",
     S.patch_accepts ~already_decided:false
     && not (S.patch_accepts ~already_decided:true));
    ("active patch cancel resolved replay",
     not (S.patch_decision_sent ~resolved:true ~cancelled:true)
     && S.patch_decision_sent ~resolved:false ~cancelled:true);
    ("active patch preserves deferred startup protection",
     S.startup_protection_kept ~deferred:true
     && not (S.startup_protection_kept ~deferred:false));
    ("replayed patch pager recovers stored changes",
     S.replayed_patch_changes ~stored:[ "a-added.txt" ]
     = [ "a-added.txt" ]);
    ("patch lookup keeps turn item identity",
     S.patch_lookup ~turn:"turn" ~item:"item" ~want_turn:"turn"
       ~want_item:"item" ~changes:[ "c" ]
     = Some [ "c" ]
     && S.patch_lookup ~turn:"" ~item:"item" ~want_turn:"turn"
          ~want_item:"item" ~changes:[ "c" ]
        = Some [ "c" ]
     && S.patch_lookup ~turn:"another-turn" ~item:"item"
          ~want_turn:"turn" ~want_item:"item" ~changes:[ "c" ]
        = None
     && S.patch_lookup ~turn:"turn" ~item:"another-item"
          ~want_turn:"turn" ~want_item:"item" ~changes:[ "c" ]
        = None) ]
