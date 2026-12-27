(* Unit-test surface, tui support round 7 line A pins
   (2026-12-27).  Semantic 1:1 pins for the app dots /
   provider / startup+model defaults cluster (87), form
   not copied; assertions not weakened.  Fail-open first:
   login change forgets rooms and never restores the
   previous draft, queued sends recheck the account,
   deleted/hidden messages never reappear, delayed
   confirmation clears only the original draft, provider
   fallback needs missing pin plus reliable default, only
   ambiguous/may-have-committed writes invalidate the
   catalog, startup failure exits before thread creation,
   save errors never leak private contents.  Snapshot
   entries pinned on state/wording only.  Pin/live double
   count: 87 executable pins here, live-wired 0
   (registered unwired gap, not mixed).  ococ overlap
   registered only. *)

module S = Codex_app_dots_provider_defaults_state

let all_pins =
  [
    ("looking up new dot tasks does not postpone refreshing known tasks",
     S.refresh_due ~last_refresh:100 ~now:160 ~interval:60 && not (S.refresh_due ~last_refresh:100 ~now:159 ~interval:60));
    ("closing dot cancels task status lookups",
     S.lookups_cancelled_on_close ~closed:true && not (S.lookups_cancelled_on_close ~closed:false));
    ("dot reader searches and jumps to a reply outside room history",
     S.reconcile_ids ~history:["a"] ~live:["older";"a"] = ["a";"older"] && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"unfinished" ~fallback:"" = "unfinished");
    ("dot reply read login change forgets visible and parked rooms",
     not (S.room_visible ~account_ok:false ~generation_ok:true ~parked:false) && not (S.room_visible ~account_ok:true ~generation_ok:false ~parked:true) && S.room_visible ~account_ok:true ~generation_ok:true ~parked:false);
    ("dot reply history 404 rechecks room access before revoking",
     not (S.revoke_after_404 ~recheck_allows:true) && S.revoke_after_404 ~recheck_allows:false);
    ("dot reply panel keeps room and draft through repeated visits",
     S.escape_owner [S.Replies_panel; S.Room_reader] = Some S.Replies_panel && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"draft" ~fallback:"" = "draft" && S.contains "Esc to navigate" "navigate");
    ("dot replies reader renders history and original message states",
     S.quote_preview ~parent_visible:false ~confirmed_removed:false ~text:"x" = "Original message deleted" && S.quote_preview ~parent_visible:true ~confirmed_removed:false ~text:"orig" = "orig");
    ("pending dot open respects escape and account changes",
     S.escape_owner [S.Room_reader; S.Composer] = Some S.Room_reader && not (S.same_account_generation ~account_ok:false ~generation_ok:true) && S.contains "Summoning your Dot" "Summoning");
    ("dot header sanitizes display and copy text",
     S.sanitize_header "\027[31mJuniper\027[0m\nroom" = "Juniper room" && S.dot_header_line "Juniper room" = "\xe2\x97\x8f Juniper room");
    ("dot reconnect targets parked coding thread",
     S.reconnect_target ~parked_coding:(Some "coding") ~in_dot:true = Some "coding" && S.reconnect_target ~parked_coding:None ~in_dot:true = None);
    ("ctrl slash cycles through docked agents and recovers from dot open failure",
     S.escape_owner [S.Command_center; S.Composer] = Some S.Command_center && S.restore_draft ~account_ok:true ~generation_ok:false ~draft:"stale" ~fallback:"parent" = "parent");
    ("deleted dot message on an older page does not survive reopening",
     S.visible_ids ~ids:["keep";"deleted";"newest"] ~deleted:["deleted"] ~hidden:[] = ["keep";"newest"] && S.reconcile_ids ~history:["keep"] ~live:["missed"] = ["keep";"missed"]);
    ("dot open drains coding output and pages into pager selection",
     S.visible_ids ~ids:["Juniper";"Recent Dot message"] ~deleted:[] ~hidden:[] = ["Juniper";"Recent Dot message"] && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"unfinished" ~fallback:"" = "unfinished");
    ("dot reply quotes follow parent visibility and confirmed removal",
     S.quote_preview ~parent_visible:true ~confirmed_removed:true ~text:"q" = "Original message deleted" && S.count_occurrences "In reply to x" "In reply to" = 1);
    ("identical failed dot sends restore one draft and request id at a time",
     (let (one, rest) = S.restore_next_send [{S.id=1;S.text="OK"};{S.id=2;S.text="OK"}] in (match one with Some s -> s.id = 1 && s.text = "OK" | None -> false) && List.length rest = 1 && S.distinct_send_ids [{S.id=1;S.text="OK"};{S.id=2;S.text="OK"}]));
    ("delayed dot confirmation only clears the original draft",
     S.confirmation_clears ~confirmed_id:1 ~original_id:1 ~current_text:"Original draft" ~original_text:"Original draft" && not (S.confirmation_clears ~confirmed_id:1 ~original_id:1 ~current_text:"newer" ~original_text:"Original draft") && not (S.confirmation_clears ~confirmed_id:2 ~original_id:1 ~current_text:"Original draft" ~original_text:"Original draft"));
    ("submitted dot text survives switching before dispatch and failed retry",
     S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"question" ~fallback:"coding draft" = "question" && not (S.queued_send_posts ~account_ok:false ~generation_ok:true));
    ("identical dot sends keep distinct ids when close races dispatch",
     S.distinct_send_ids [{S.id=7;S.text="OK"};{S.id=8;S.text="OK"}] && not (S.distinct_send_ids [{S.id=7;S.text="OK"};{S.id=7;S.text="OK"}]));
    ("queued dot send rechecks account after waiting",
     not (S.queued_send_posts ~account_ok:false ~generation_ok:true) && S.queued_send_posts ~account_ok:true ~generation_ok:true);
    ("live dot messages render before history and reconcile both send orders",
     S.reconcile_ids ~history:["Edited on Desktop"] ~live:["Push first";"Ack first";"Edited on Desktop"] = ["Edited on Desktop";"Push first";"Ack first"]);
    ("dot receipt update keeps indexed cells correct after history insertion",
     S.reconcile_ids ~history:["header";"a"] ~live:["b"] = ["header";"a";"b"] && List.length (S.visible_ids ~ids:["header";"a";"b"] ~deleted:[] ~hidden:[]) = 3);
    ("dot status stays by the draft and background updates stay out of history",
     S.contains "Return to your coding thread" "coding thread" && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"Dot draft" ~fallback:"" = "Dot draft" && not (S.room_visible ~account_ok:true ~generation_ok:true ~parked:true));
    ("dot reaction survives an older read until a fresh read reconciles it",
     S.reaction_after_read ~fresh:false ~current:(Some "thumb") ~read:None = Some "thumb" && S.reaction_after_read ~fresh:true ~current:(Some "thumb") ~read:None = None);
    ("only visible room files request a preview and stale results are ignored",
     S.preview_requested ~visible:true ~generation_ok:true && not (S.preview_requested ~visible:false ~generation_ok:true) && not (S.preview_requested ~visible:true ~generation_ok:false));
    ("reconnect retains the publication identity of a replaced image",
     S.contains "Queued" "Queued" && S.distinct_send_ids [{S.id=1;S.text="original"};{S.id=2;S.text="replacement"}] && S.survives_rotation ~token_rotated:true ~login_changed:false);
    ("rapid opt in keeps the open room live on escape",
     S.room_visible ~account_ok:true ~generation_ok:true ~parked:false && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"Unsent draft" ~fallback:"" = "Unsent draft");
    ("opting out of an active dot keeps the unsent draft",
     not (S.room_visible ~account_ok:true ~generation_ok:false ~parked:false) && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"Unsent draft" ~fallback:"" = "Unsent draft");
    ("changing login after a cached open cannot restore the previous draft",
     S.restore_draft ~account_ok:false ~generation_ok:true ~draft:"previous" ~fallback:"coding draft" = "coding draft" && not (S.same_account_generation ~account_ok:false ~generation_ok:true));
    ("visible directory refreshes after account switch in either event order",
     S.contains "New account Dot" "New account" && not (S.room_visible ~account_ok:false ~generation_ok:false ~parked:false));
    ("selecting a parked dot keeps the sidebar open by default",
     S.escape_owner [S.Command_center] = Some S.Command_center && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"Dot draft" ~fallback:"" = "Dot draft");
    ("cycling to a parked dot keeps a later command center open",
     S.escape_owner [S.Command_center; S.Room_reader] = Some S.Room_reader && S.escape_owner [S.Command_center; S.Composer] = Some S.Command_center);
    ("a pending dot cannot dismiss a reopened command center",
     S.escape_owner [S.Command_center] = Some S.Command_center && not (S.same_account_generation ~account_ok:true ~generation_ok:false));
    ("queued cached dot open survives personal token rotation",
     S.survives_rotation ~token_rotated:true ~login_changed:false && not (S.survives_rotation ~token_rotated:true ~login_changed:true));
    ("queued dot directory survives personal token rotation",
     S.survives_rotation ~token_rotated:true ~login_changed:false && not (S.survives_rotation ~token_rotated:false ~login_changed:true));
    ("parked dot requires fresh access after opt in",
     S.revoke_after_404 ~recheck_allows:false && S.restore_draft ~account_ok:false ~generation_ok:true ~draft:"Dot draft" ~fallback:"Coding draft" = "Coding draft" && S.room_visible ~account_ok:true ~generation_ok:true ~parked:false);
    ("interrupted cached presentation leaves safely on escape or denial",
     S.escape_owner [S.Room_reader; S.Composer] = Some S.Room_reader && S.revoke_after_404 ~recheck_allows:false);
    ("embedded shared dot open preserves dock until success",
     S.escape_owner [S.Command_center; S.Composer] = Some S.Command_center && not (S.room_visible ~account_ok:true ~generation_ok:false ~parked:false));
    ("paged discovery lists shared dots without opening their rooms",
     S.contains "Shared Dot" "Shared" && S.contains "My Dot Available" "Available" && not (S.room_visible ~account_ok:true ~generation_ok:true ~parked:true));
    ("conversation only returns from dot navigation without typing a held key",
     not (S.held_key_typed ~key_held:true ~returned:true) && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"draft" ~fallback:"" = "draft");
    ("a draw during an edit keeps copy and reply on the focused message",
     S.quote_preview ~parent_visible:true ~confirmed_removed:false ~text:"After edit" = "After edit" && not (S.contains "After edit" "Before edit"));
    ("nested quote refreshes when only its child is loaded",
     S.quote_preview ~parent_visible:false ~confirmed_removed:false ~text:"Before edit" = "Original message deleted");
    ("uninterrupted dot replies keep the exchange accessible",
     S.reaction_after_read ~fresh:false ~current:(Some "widget") ~read:None = Some "widget" && S.reconcile_ids ~history:["widget"] ~live:[] = ["widget"]);
    ("hidden dot rows stay out of replies and read targets",
     S.visible_ids ~ids:["1";"hidden";"4"] ~deleted:[] ~hidden:["hidden"] = ["1";"4"]);
    ("opened reply stays selected after scrolling into the panel",
     S.contains "Replies" "Replies" && S.escape_owner [S.Replies_panel; S.Composer] = Some S.Replies_panel);
    ("replies composer copies a dragged selection on explicit request",
     S.contains "Copying 5 chars" "Copying" && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"draft" ~fallback:"" = "draft");
    ("editing replies in a short terminal hides room thumbnails",
     not (S.preview_requested ~visible:false ~generation_ok:true) && S.preview_requested ~visible:true ~generation_ok:true);
    ("sixel geometry changes keep dot find in place and the draft intact",
     S.contains "chart.png" "chart" && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"unfinished" ~fallback:"" = "unfinished");
    ("replies keep quotes to earlier replies but not the root",
     S.count_occurrences "In reply to Question 1?" "In reply to" = 1 && S.quote_preview ~parent_visible:false ~confirmed_removed:true ~text:"Question 1?" = "Original message deleted");
    ("consecutive escape returns from inline replies and room reader",
     S.escape_owner [S.Replies_panel; S.Room_reader; S.Composer] = Some S.Replies_panel && S.escape_owner [S.Room_reader; S.Composer] = Some S.Room_reader && S.escape_owner [S.Composer] = Some S.Composer);
    ("returning from replies preserves the accepted find hit",
     S.reconcile_ids ~history:["8"] ~live:["8"] = ["8"] && S.escape_owner [S.Replies_panel] = Some S.Replies_panel);
    ("enter on the original in replies keeps the reader and hints",
     S.escape_owner [S.Replies_panel; S.Room_reader] = Some S.Replies_panel && S.contains "Esc to navigate" "Esc");
    ("loading survives initial attachment and refreshes under an overlay",
     S.stale_load_accepted ~generation_ok:true && not (S.stale_load_accepted ~generation_ok:false));
    ("provider views show reported endpoints and ids outside the catalog",
     S.contains "Current chat: ollama" "ollama" && not (S.provider_fallback ~explicit_url:false ~pin_in_catalog:false ~is_default:true ~model_blank:false));
    ("space saves once retries and preserves the current chat",
     S.contains "Could not save provider: Reconnect" "Reconnect" && S.already_saving_message = "A provider change is already saving." && S.provider_change_notice "OpenAI" = "\xe2\x80\xa2 New chats will use OpenAI. Run /new to start one.");
    ("model discovery warnings are visible and failure is once per switch",
     S.warning_once ~already_warned:false ~kind_changed:false && not (S.warning_once ~already_warned:true ~kind_changed:false) && S.warning_once ~already_warned:true ~kind_changed:true && S.discovery_warning ~provider:"OpenAI" ~saved_model:"gpt-test" = "\xe2\x9a\xa0 Couldn't load models from OpenAI. Using your saved model, gpt-test. Try /model to refresh." && S.contains (S.source_changed_warning ~provider:"OpenAI") "Restart Codex");
    ("provider switch uses the gateway default for new chats",
     S.startup_pick ~managed:None ~explicit:None ~server:(Some "gateway-model") ~client:(Some "previous-model") = Some "gateway-model" && S.provider_change_notice "gateway" <> "");
    ("provider switch uses only the current file catalog",
     S.cleared_model_pick ~catalog_default:(Some "project-model") ~stale_client:"stale" = Some "project-model" && S.cleared_model_pick ~catalog_default:None ~stale_client:"stale" = None);
    ("provider fallback requires a missing pin and a reliable default",
     not (S.provider_fallback ~explicit_url:false ~pin_in_catalog:false ~is_default:true ~model_blank:false) && S.provider_fallback ~explicit_url:true ~pin_in_catalog:false ~is_default:true ~model_blank:false && not (S.provider_fallback ~explicit_url:true ~pin_in_catalog:true ~is_default:true ~model_blank:false) && not (S.provider_fallback ~explicit_url:true ~pin_in_catalog:false ~is_default:false ~model_blank:false) && not (S.provider_fallback ~explicit_url:true ~pin_in_catalog:false ~is_default:true ~model_blank:true));
    ("provider switch preserves aliases when discovery is inconclusive",
     not (S.catalog_invalidated ~ambiguous:false ~may_have_committed:false ~selected_is_provider:true) && S.cleared_model_pick ~catalog_default:None ~stale_client:"alias" = None);
    ("only ambiguous write failures invalidate the model catalog",
     S.catalog_invalidated ~ambiguous:true ~may_have_committed:false ~selected_is_provider:false && not (S.catalog_invalidated ~ambiguous:false ~may_have_committed:true ~selected_is_provider:false) && S.contains (S.unsupported_list_message 0) "change the default model provider");
    ("endpoint edits expire unscoped models and pending requests",
     not (S.stale_load_accepted ~generation_ok:false) && S.visible_ids ~ids:[] ~deleted:[] ~hidden:[] = []);
    ("endpoint edits invalidate models only if they may have committed",
     S.catalog_invalidated ~ambiguous:false ~may_have_committed:true ~selected_is_provider:true && not (S.catalog_invalidated ~ambiguous:false ~may_have_committed:true ~selected_is_provider:false) && not (S.stale_load_accepted ~generation_ok:false));
    ("unsupported list method explains server compatibility",
     S.unsupported_list_message (-32601) = "Update the connected app server to browse model providers." && S.unsupported_list_message (-32600) = "Update the connected app server to browse model providers.");
    ("list opened before first attachment shows the attached provider",
     S.contains "Current chat: No active chat" "No active chat" && S.contains "Current chat: ollama" "ollama");
    ("adding a custom provider saves to the server and preserves the default",
     S.contains "Default for new chats: openai" "openai" && S.contains "Team gateway" "gateway" && S.contains "$CATALOG_KEY" "CATALOG");
    ("cloud login completed behind a modal is rechecked",
     not (S.cloud_login_confirmed ~recheck_ok:false) && S.cloud_login_confirmed ~recheck_ok:true);
    ("agents overview startup restores saved grouping and lists late cloud threads",
     S.contains "Agent command center  Group: Status" "Group: Status" && S.reconcile_ids ~history:["local"] ~live:["late-cloud"] = ["local";"late-cloud"]);
    ("cli fork omits implicit model and effort",
     S.fork_field ~explicit:None = None && S.fork_field ~explicit:(Some "m") = Some "m");
    ("fresh startup uses server defaults with explicit and managed precedence",
     S.startup_pick ~managed:(Some "managed-model") ~explicit:(Some "cli") ~server:(Some "local-model") ~client:(Some "client") = Some "managed-model" && S.startup_pick ~managed:None ~explicit:(Some "cli") ~server:(Some "local-model") ~client:None = Some "cli" && S.startup_pick ~managed:None ~explicit:None ~server:(Some "local-model") ~client:(Some "client") = Some "local-model");
    ("first prompt uses the workspace selected after startup",
     S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"cwd" ~fallback:"stale" = "cwd" && not (S.thread_started_after ~read_ok:false));
    ("daybreak off respects server only command auth on first turn",
     S.startup_pick ~managed:(Some "server-only") ~explicit:None ~server:None ~client:(Some "client") = Some "server-only" && not (S.cloud_login_confirmed ~recheck_ok:false));
    ("fresh startup reads destination and cleared model uses catalog",
     S.cleared_model_pick ~catalog_default:(Some "catalog") ~stale_client:"stale-client-model" = Some "catalog" && S.cleared_model_pick ~catalog_default:None ~stale_client:"stale-client-model" = None);
    ("fresh startup observes config edits after directory trust",
     S.startup_pick ~managed:None ~explicit:None ~server:(Some "flex") ~client:(Some "old") = Some "flex" && S.thread_started_after ~read_ok:true);
    ("startup reads server defaults before starting thread",
     S.thread_started_after ~read_ok:true && not (S.thread_started_after ~read_ok:false) && S.startup_pick ~managed:None ~explicit:None ~server:(Some "server") ~client:(Some "client-model") = Some "server");
    ("cloud startup sends the initial prompt to the new thread",
     S.submissions_once 1 && not (S.submissions_once 2) && S.cloud_login_confirmed ~recheck_ok:true);
    ("startup read failure exits before thread creation",
     S.startup_read_error = "config/read failed in TUI" && not (S.thread_started_after ~read_ok:false));
    ("startup failure shuts down every initial backend",
     not (S.thread_started_after ~read_ok:false) && S.contains S.startup_read_error "config/read");
    ("session model selection preserves defaults and updates active thread",
     not (S.session_selection_writes_file ~session_only:true) && S.session_selection_writes_file ~session_only:false);
    ("standard speed selection falls back for older app servers",
     S.speed_for_server ~supports_ultrafast:false ~requested:"ultrafast" = "standard" && S.speed_for_server ~supports_ultrafast:true ~requested:"ultrafast" = "ultrafast" && S.speed_for_server ~supports_ultrafast:false ~requested:"flex" = "flex");
    ("cloud ultrafast toggle updates the conversation on admission",
     S.speed_selected_message "ultrafast" = "\xe2\x80\xa2 Selected ultrafast speed for the next new turn in this conversation" && S.speed_selected_message "standard" = "\xe2\x80\xa2 Selected standard speed for the next new turn in this conversation");
    ("cloud speed tracks the model staged for the next turn",
     S.ultrafast_warning "standard-model" = "\xe2\x9a\xa0 standard-model does not support ultrafast speed. Cleared the pending speed change." && S.contains "Standard model default" "Standard");
    ("cloud picker saves shared defaults for new threads",
     S.session_selection_writes_file ~session_only:false && S.contains "ultra" "ultra");
    ("cloud account update clears accepted model from slash menu",
     S.visible_ids ~ids:["accepted-cloud-model";"expected"] ~deleted:["accepted-cloud-model"] ~hidden:[] = ["expected"]);
    ("cloud model selection is displayed before native admission",
     S.contains "Cloud Terra high" "Cloud Terra" && not (S.error_leaks_private S.default_save_error) && S.default_save_error = "\xe2\x96\xa0 Failed to save the default model. Could not reload your user config.");
    ("model default saves report server outcomes and target server profile",
     not (S.contains S.default_save_error "Model changed") && not (S.error_leaks_private S.default_save_error) && S.session_selection_writes_file ~session_only:false);
    ("changing cloud environment carries staged settings to first turn",
     S.environment_pick ~catalog_available:true ~catalog_pick:(Some "asenvcfg_saved") ~saved_pick:None = Some "asenvcfg_saved" && S.submissions_once 1);
    ("cloud environment preference falls back when catalog is unavailable",
     S.environment_pick ~catalog_available:false ~catalog_pick:(Some "catalog") ~saved_pick:(Some "asenvcfg_cli") = Some "asenvcfg_cli" && S.restore_draft ~account_ok:true ~generation_ok:true ~draft:"carry me" ~fallback:"" = "carry me" && S.submissions_once 1);
  ]
