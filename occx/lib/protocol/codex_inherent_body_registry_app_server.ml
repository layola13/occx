(* Completeness round 38 (2026-12-25), protocol line:
   inherent-method body occurrence registry (app-server-protocol).  Layer:
   the bodies of the 1,458 inherent methods of round 37
   (the inherent-method body occurrence census named at
   the end of rounds 36 and 37).  Method: upstream codex
   52baeae, owned crates as before; each body is the
   textual span between the method's braces in masked
   source (comments and string/raw-string/char literals
   masked), counted once as written -- 13 bodies sit
   inside macro_rules definitions and are counted as
   written, not per expansion, and the 31 CodexErr
   macro-generated items are registered from their
   expanded bodies (14 associated-const initializers,
   17 tuple-constructor fn bodies; round 37 had
   mis-expanded the 14 consts as fn signatures, corrected
   this round).  One entry per method: crate, file,
   method line, self type, name, body start line, body
   end line, body kind (source / macro-definition /
   expanded-const / expanded-tuple-fn), and the 28 lens
   counts in the order of
   Codex_inherent_body_surface.lens_order: 14 primary
   lenses (let, macro, if, match, for, while, loop,
   return, break, continue, question, await, async_block,
   unsafe) then 14 secondary lenses (let_mut, if_let,
   while_let, let_else, semicolon, match_arm, method_call,
   clone, to_string, unwrap, expect, closure_approx,
   move_closure, else).  Semantics in
   codex_inherent_body_surface.ml; counts in
   codex_inherent_body_census.ml.  ococ overlap
   registered only; nothing reused. *)

(* crate, file, method line, self type, name, body start
   line, body end line, body kind, lens counts. *)
type inherent_body_entry =
  string * string * int * string * string * int * int
  * string * int list

let entries : inherent_body_entry list =
  [

    ("app-server-protocol", "src/export.rs", 95, "GeneratedSchema", "namespace", 95, 97, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/export.rs", 99, "GeneratedSchema", "logical_name", 99, 101, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/export.rs", 103, "GeneratedSchema", "value", 103, 105, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/export.rs", 1035, "Depth", "is_top_level", 1035, 1037, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 69, "AuthMode", "has_chatgpt_account", 69, 78, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 81, "AuthMode", "uses_codex_backend", 81, 90, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 259, "ClientRequest", "id", 259, 263, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 265, "ClientRequest", "method_name", 265, 269, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 271, "ClientRequest", "serialization_scope", 271, 282, "macro-definition", [1; 1; 0; 1; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 322, "ClientResponse", "id", 322, 326, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 328, "ClientResponse", "method", 328, 332, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 0; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 334, "ClientResponse", "into_jsonrpc_parts", 336, 345, "macro-definition", [1; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 358, "ClientResponsePayload", "into_client_response", 358, 374, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 376, "ClientResponsePayload", "into_jsonrpc_parts", 379, 381, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 383, "ClientResponsePayload", "to_jsonrpc_parts", 386, 388, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 1786, "ServerRequest", "id", 1786, 1790, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 1792, "ServerRequest", "response_from_result", 1795, 1807, "macro-definition", [1; 0; 0; 1; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 1826, "ServerResponse", "id", 1826, 1830, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 1832, "ServerResponse", "method", 1832, 1842, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 7; 0; 1; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 1852, "ServerRequestPayload", "request_with_id", 1852, 1856, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/common.rs", 1959, "ServerNotification", "to_params", 1959, 1963, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 61, "CommandExecutionPresentation", "from_raw", 61, 66, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 383, "FileUpdateChange", "move_path", 383, 388, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 390, "FileUpdateChange", "move_path_uri", 390, 395, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 398, "FileUpdateChange", "display_paths", 398, 437, "source", [9; 3; 4; 1; 1; 0; 0; 3; 0; 0; 0; 0; 0; 0; 1; 1; 0; 1; 12; 2; 27; 0; 2; 0; 0; 4; 0; 1]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 439, "FileUpdateChange", "display_label", 439, 441, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 444, "FileUpdateChange", "diff_body", 444, 449, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 8; 0; 0; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 49, "LiveThreadProjection", "all_items", 49, 54, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 58, "LiveThreadProjection", "in_progress_items_only", 58, 63, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 66, "LiveThreadProjection", "set_completed_agent_message_retention", 69, 73, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 75, "LiveThreadProjection", "reset", 75, 77, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 80, "LiveThreadProjection", "observe", 80, 182, "source", [8; 0; 10; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 8; 0; 0; 20; 13; 19; 1; 0; 0; 0; 9; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 186, "LiveThreadProjection", "start_turn", 186, 192, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 194, "LiveThreadProjection", "current_turn_id", 194, 196, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 198, "LiveThreadProjection", "current_turn_snapshot", 198, 206, "source", [2; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 2; 0; 1; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 209, "LiveThreadProjection", "evicted_agent_message_ids", 209, 214, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 1; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 216, "LiveThreadProjection", "in_progress_items", 216, 235, "source", [2; 0; 0; 0; 0; 0; 0; 1; 0; 0; 1; 0; 0; 0; 0; 0; 0; 1; 3; 0; 8; 3; 0; 0; 0; 2; 0; 1]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 237, "LiveThreadProjection", "in_progress_started_at_ms", 237, 244, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 7; 0; 0; 0; 0; 4; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 246, "LiveThreadProjection", "has_in_progress_item", 246, 248, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 251, "LiveThreadProjection", "release_saved_mcp_results", 251, 274, "source", [4; 0; 1; 0; 1; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 3; 0; 3; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 276, "LiveThreadProjection", "upsert_item", 276, 288, "source", [1; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 2; 0; 6; 1; 0; 0; 0; 1; 0; 1]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 290, "LiveThreadProjection", "update_item", 290, 299, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 1; 0; 4; 0; 0; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 312, "LiveTurn", "new", 316, 339, "source", [2; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 3; 0; 7; 1; 0; 0; 0; 1; 0; 1]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 341, "LiveTurn", "item", 341, 344, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 346, "LiveTurn", "item_mut", 346, 349, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 351, "LiveTurn", "upsert_item", 351, 388, "source", [7; 2; 5; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 10; 0; 17; 0; 0; 0; 0; 1; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 93, "ItemTimes", "legacy_start", 93, 98, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 100, "ItemTimes", "legacy_completion", 100, 105, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 155, "ThreadHistoryChangeSet", "is_empty", 155, 159, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 181, "ThreadHistoryTurnMetadata", "from_pending_turn", 181, 192, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 5; 5; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 209, "ThreadHistoryChangeAccumulator", "push", 209, 219, "source", [0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 221, "ThreadHistoryChangeAccumulator", "finish", 221, 227, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 6; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 229, "ThreadHistoryChangeAccumulator", "push_item_change", 229, 239, "source", [2; 0; 1; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 5; 0; 8; 1; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 241, "ThreadHistoryChangeAccumulator", "push_turn_change", 241, 250, "source", [1; 0; 1; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 4; 0; 6; 1; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 252, "ThreadHistoryChangeAccumulator", "push_removed_turn_id", 252, 274, "source", [3; 0; 3; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 5; 0; 12; 2; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 295, "ThreadHistoryBuilder", "new", 295, 304, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 306, "ThreadHistoryBuilder", "reset", 306, 308, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 310, "ThreadHistoryBuilder", "finish", 310, 313, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 4; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 317, "ThreadHistoryBuilder", "active_turn_metadata_snapshot", 317, 322, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 325, "ThreadHistoryBuilder", "active_turn_id", 325, 330, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 7; 0; 0; 0; 0; 3; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 332, "ThreadHistoryBuilder", "turn_snapshot", 332, 343, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 7; 0; 0; 0; 0; 3; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 349, "ThreadHistoryBuilder", "active_turn_position", 349, 357, "source", [0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 0; 0; 0; 0; 0; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 359, "ThreadHistoryBuilder", "active_turn_id_if_explicit", 359, 364, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 1; 0; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 366, "ThreadHistoryBuilder", "active_turn_start_index", 366, 370, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 374, "ThreadHistoryBuilder", "handle_event", 374, 434, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 43; 40; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 436, "ThreadHistoryBuilder", "handle_rollout_item", 436, 456, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 4; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 460, "ThreadHistoryBuilder", "handle_event_with_changes", 460, 462, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 466, "ThreadHistoryBuilder", "handle_rollout_item_with_changes", 469, 471, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 476, "ThreadHistoryBuilder", "handle_rollout_items_with_changes", 479, 485, "source", [1; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 2; 0; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 487, "ThreadHistoryBuilder", "collect_changes", 487, 504, "source", [2; 1; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 0; 0; 6; 0; 7; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 506, "ThreadHistoryBuilder", "handle_response_item", 506, 530, "source", [2; 0; 1; 0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 6; 0; 5; 0; 0; 0; 0; 0; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 532, "ThreadHistoryBuilder", "handle_user_message", 532, 549, "source", [3; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 4; 0; 7; 1; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 551, "ThreadHistoryBuilder", "handle_agent_message", 551, 579, "source", [2; 0; 1; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 0; 16; 8; 0; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 581, "ThreadHistoryBuilder", "handle_agent_reasoning", 581, 619, "source", [8; 1; 5; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 10; 0; 14; 3; 0; 0; 0; 1; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 621, "ThreadHistoryBuilder", "handle_agent_reasoning_raw_content", 621, 659, "source", [8; 1; 5; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 10; 0; 14; 3; 0; 0; 0; 1; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 661, "ThreadHistoryBuilder", "handle_item_started", 661, 669, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 671, "ThreadHistoryBuilder", "handle_item_completed", 671, 679, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 681, "ThreadHistoryBuilder", "record_item_times", 687, 701, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 703, "ThreadHistoryBuilder", "handle_materialized_item_lifecycle", 707, 743, "source", [3; 1; 2; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 5; 4; 5; 1; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 745, "ThreadHistoryBuilder", "handle_web_search_begin", 745, 753, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 2; 1; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 755, "ThreadHistoryBuilder", "handle_web_search_end", 755, 763, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 5; 4; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 765, "ThreadHistoryBuilder", "handle_exec_command_begin", 765, 769, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 771, "ThreadHistoryBuilder", "handle_exec_command_end", 771, 780, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 782, "ThreadHistoryBuilder", "handle_guardian_assessment", 782, 803, "source", [2; 0; 0; 1; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 4; 4; 4; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 805, "ThreadHistoryBuilder", "handle_apply_patch_approval_request", 805, 815, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 4; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 817, "ThreadHistoryBuilder", "handle_patch_apply_begin", 817, 824, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 3; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 826, "ThreadHistoryBuilder", "handle_patch_apply_end", 826, 833, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 3; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 835, "ThreadHistoryBuilder", "handle_dynamic_tool_call_request", 838, 854, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 8; 4; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 856, "ThreadHistoryBuilder", "handle_dynamic_tool_call_response", 856, 878, "source", [3; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 0; 10; 4; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 880, "ThreadHistoryBuilder", "handle_mcp_tool_call_begin", 880, 915, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 18; 13; 0; 0; 0; 1; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 917, "ThreadHistoryBuilder", "handle_mcp_tool_call_end", 917, 974, "source", [4; 0; 2; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 6; 2; 25; 17; 0; 0; 0; 1; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 976, "ThreadHistoryBuilder", "handle_view_image_tool_call", 976, 983, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 3; 2; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 985, "ThreadHistoryBuilder", "handle_image_generation_begin", 985, 1004, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 2; 1; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1006, "ThreadHistoryBuilder", "handle_image_generation_end", 1006, 1023, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 11; 10; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1025, "ThreadHistoryBuilder", "handle_collab_agent_spawn_begin", 1028, 1042, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 6; 4; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1044, "ThreadHistoryBuilder", "handle_collab_agent_spawn_end", 1047, 1078, "source", [7; 1; 1; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 8; 5; 12; 6; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1080, "ThreadHistoryBuilder", "handle_collab_agent_interaction_begin", 1083, 1097, "source", [2; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 5; 2; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1099, "ThreadHistoryBuilder", "handle_collab_agent_interaction_end", 1102, 1122, "source", [5; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 6; 2; 9; 4; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1124, "ThreadHistoryBuilder", "handle_sub_agent_activity", 1127, 1138, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 7; 4; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1140, "ThreadHistoryBuilder", "handle_collab_waiting_begin", 1143, 1161, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 6; 1; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1163, "ThreadHistoryBuilder", "handle_collab_waiting_end", 1166, 1212, "source", [7; 2; 2; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 1; 1; 0; 0; 8; 0; 15; 2; 2; 0; 0; 2; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1214, "ThreadHistoryBuilder", "handle_collab_close_begin", 1217, 1231, "source", [2; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 4; 1; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1233, "ThreadHistoryBuilder", "handle_collab_close_end", 1233, 1258, "source", [5; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 6; 2; 8; 3; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1260, "ThreadHistoryBuilder", "handle_collab_resume_begin", 1263, 1277, "source", [2; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 4; 1; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1279, "ThreadHistoryBuilder", "handle_collab_resume_end", 1282, 1307, "source", [5; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 6; 2; 8; 3; 2; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1309, "ThreadHistoryBuilder", "handle_context_compacted", 1309, 1312, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1314, "ThreadHistoryBuilder", "handle_entered_review_mode", 1317, 1330, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 8; 2; 1; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1332, "ThreadHistoryBuilder", "handle_exited_review_mode", 1335, 1345, "source", [2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 6; 1; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1347, "ThreadHistoryBuilder", "upsert_review_mode_item", 1347, 1363, "source", [3; 0; 1; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 9; 0; 10; 0; 1; 0; 0; 2; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1365, "ThreadHistoryBuilder", "handle_error", 1365, 1380, "source", [4; 0; 3; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 6; 0; 6; 1; 0; 0; 0; 1; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1382, "ThreadHistoryBuilder", "handle_turn_aborted", 1382, 1417, "source", [10; 0; 5; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 5; 0; 0; 16; 0; 16; 2; 0; 0; 0; 3; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1419, "ThreadHistoryBuilder", "handle_turn_started", 1419, 1430, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 6; 0; 9; 3; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1432, "ThreadHistoryBuilder", "handle_turn_complete", 1432, 1482, "source", [10; 2; 7; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 5; 0; 0; 22; 0; 16; 3; 0; 0; 0; 3; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1489, "ThreadHistoryBuilder", "handle_compacted", 1489, 1491, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1493, "ThreadHistoryBuilder", "handle_thread_rollback", 1493, 1517, "source", [3; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 8; 0; 24; 2; 0; 0; 0; 3; 0; 3]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1519, "ThreadHistoryBuilder", "finish_current_turn", 1519, 1526, "source", [1; 0; 2; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 2; 0; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1528, "ThreadHistoryBuilder", "new_turn", 1528, 1554, "source", [2; 1; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 3; 0; 1; 0; 0; 1; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1556, "ThreadHistoryBuilder", "ensure_turn", 1556, 1568, "source", [2; 1; 2; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 5; 0; 4; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1570, "ThreadHistoryBuilder", "push_item_in_current_turn", 1570, 1581, "source", [5; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 6; 0; 7; 2; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1583, "ThreadHistoryBuilder", "turn_mut", 1583, 1588, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 5; 0; 0; 0; 0; 3; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1590, "ThreadHistoryBuilder", "upsert_item_in_turn_id", 1590, 1592, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1594, "ThreadHistoryBuilder", "upsert_item_in_current_turn", 1594, 1596, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1598, "ThreadHistoryBuilder", "upsert_item", 1598, 1619, "source", [7; 1; 2; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 1; 0; 1; 10; 0; 10; 2; 0; 0; 0; 0; 0; 2]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1621, "ThreadHistoryBuilder", "is_tracking_changes", 1621, 1623, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1625, "ThreadHistoryBuilder", "record_changed_item", 1625, 1632, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 1; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1634, "ThreadHistoryBuilder", "record_changed_pending_turn", 1634, 1638, "source", [0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1640, "ThreadHistoryBuilder", "record_changed_turn", 1640, 1644, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 1; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1646, "ThreadHistoryBuilder", "record_removed_turn_ids", 1646, 1650, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 1; 0; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1652, "ThreadHistoryBuilder", "next_item_id", 1652, 1656, "source", [1; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1658, "ThreadHistoryBuilder", "build_user_inputs", 1658, 1784, "source", [18; 0; 7; 2; 5; 0; 0; 0; 0; 4; 0; 0; 0; 0; 5; 3; 0; 2; 31; 4; 68; 8; 0; 0; 0; 7; 0; 7]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1830, "TurnItemIndex", "push", 1830, 1837, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 2; 0; 7; 0; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1839, "TurnItemIndex", "position", 1843, 1855, "source", [1; 0; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 3; 0; 11; 0; 1; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1857, "TurnItemIndex", "lookup", 1861, 1868, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 6; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1870, "TurnItemIndex", "remove", 1870, 1877, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 5; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1879, "TurnItemIndex", "upsert", 1883, 1892, "source", [2; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 3; 0; 4; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1919, "PendingTurn", "record_item_times", 1919, 1927, "source", [1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 7; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1929, "PendingTurn", "opened_explicitly", 1929, 1932, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1934, "PendingTurn", "with_status", 1934, 1937, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1939, "PendingTurn", "with_started_at", 1939, 1942, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/turn_items_view.rs", 10, "TurnItemsView", "project_items", 10, 44, "source", [2; 6; 1; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 7; 22; 4; 0; 0; 0; 5; 0; 0]);
    ("app-server-protocol", "src/protocol/turn_items_view.rs", 47, "TurnItemsView", "is_delivered_prompt", 47, 92, "source", [6; 0; 1; 1; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 1; 0; 1; 8; 4; 18; 0; 0; 0; 0; 4; 0; 2]);
    ("app-server-protocol", "src/protocol/v2/apps.rs", 146, "AppInfo", "category", 146, 160, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 11; 0; 0; 0; 0; 5; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/config.rs", 117, "ConfigLayerSource", "precedence", 117, 135, "source", [0; 0; 1; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 9; 1; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/protocol/v2/config.rs", 273, "ForcedChatgptWorkspaceIds", "into_vec", 273, 278, "source", [0; 1; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 219, "CommandAction", "into_core", 219, 240, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 242, "CommandAction", "from_core_with_cwd", 242, 259, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 294, "ThreadItem", "new", 298, 315, "source", [3; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 2; 0; 6; 0; 0; 0; 0; 2; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 318, "ThreadItem", "untimed", 318, 322, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 324, "ThreadItem", "completed", 328, 335, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 337, "ThreadItem", "id", 337, 339, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 603, "ThreadItemPayload", "image_view", 603, 606, "source", [1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 608, "ThreadItemPayload", "id", 608, 630, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1523, "ItemStartedNotification", "new", 1528, 1535, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1622, "ItemCompletedNotification", "new", 1628, 1636, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1837, "CommandExecutionRequestApprovalParams", "strip_experimental_fields", 1837, 1842, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 424, "McpServerElicitationAction", "to_core", 424, 430, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/model.rs", 52, "MultiAgentVersion", "to_core", 52, 58, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/model_provider_error.rs", 41, "ModelProviderError", "title", 41, 47, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 453, "ActivePermissionProfile", "new", 453, 458, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 460, "ActivePermissionProfile", "read_only", 460, 462, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 669, "SandboxPolicy", "permission_profile_template", 671, 673, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 676, "SandboxPolicy", "permission_profile_for_cwd", 679, 681, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 683, "SandboxPolicy", "permission_profile", 686, 724, "source", [3; 0; 3; 1; 0; 0; 0; 1; 0; 0; 2; 0; 0; 0; 0; 1; 0; 0; 5; 2; 13; 0; 0; 0; 0; 3; 0; 1]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 727, "SandboxPolicy", "try_to_core", 727, 769, "source", [1; 1; 1; 2; 0; 0; 0; 1; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 2; 6; 6; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 812, "ExecPolicyAmendment", "into_core", 812, 814, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 840, "NetworkPolicyAmendment", "into_core", 840, 845, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 164, "ThreadRealtimeItem", "from_persisted", 164, 260, "source", [3; 0; 0; 5; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 16; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 42, "$Name", "to_core", 42, 44, "macro-definition", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 252, "AskForApproval", "to_core", 252, 271, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 343, "ApprovalsReviewer", "to_core", 343, 348, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 370, "SandboxMode", "to_core", 370, 376, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 259, "ThreadStartResponse", "instruction_source_path_uris", 259, 261, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 573, "ThreadResumeResponse", "instruction_source_path_uris", 573, 575, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 785, "ThreadForkResponse", "instruction_source_path_uris", 785, 787, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 1262, "ThreadMemoryMode", "as_str", 1262, 1267, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 1269, "ThreadMemoryMode", "to_core", 1269, 1274, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 432, "Turn", "item_payloads", 434, 436, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 0; 0; 0; 0; 1; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 432, "TextElement", "new", 432, 437, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 439, "TextElement", "set_placeholder", 439, 441, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 443, "TextElement", "placeholder", 443, 445, "source", [0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 535, "UserInput", "into_core", 535, 562, "source", [0; 0; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 11; 3; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 602, "UserInput", "text_char_count", 602, 612, "source", [0; 0; 0; 1; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 2; 2; 0; 0; 0; 0; 0; 0; 0]);
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 22, "FilePatch", "new", 22, 69, "source", [7; 2; 1; 1; 1; 0; 0; 2; 0; 0; 3; 0; 0; 0; 1; 0; 0; 0; 10; 2; 9; 0; 0; 0; 0; 0; 0; 1]);
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 72, "FilePatch", "finish", 72, 106, "source", [6; 0; 3; 0; 3; 0; 0; 4; 0; 0; 1; 0; 0; 0; 1; 0; 0; 0; 13; 0; 12; 0; 0; 0; 0; 1; 0; 1]);
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 168, "Receipt<'a>", "new", 172, 207, "source", [10; 0; 3; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 4; 1; 0; 0; 11; 0; 16; 0; 0; 0; 0; 3; 0; 0]);
  ]
