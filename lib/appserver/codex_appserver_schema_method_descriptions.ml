(* Method-arm descriptions (T8 appserver, differential fix
   round 14): doc comments on the common.rs macro entries
   (client_request_definitions / server_request_definitions
   / server_notification_definitions at 52baeae), which
   schemars emits as the oneOf arm description with doc
   lines joined by a space.  Deprecated server requests
   have no explicit wire name in the macro; theirs is the
   camelCase variant name. *)

let descriptions =
  [
    ("applyPatchApproval", "DEPRECATED APIs below Request to approve a patch. This request is used for Turns started via the legacy APIs (i.e. SendUserTurn, SendUserMessage).");
    ("attestation/generate", "Generate a fresh upstream attestation result on demand.");
    ("collaborationMode/list", "Lists collaboration mode presets.");
    ("command/exec", "Execute a standalone command (argv vector) under the server's sandbox.");
    ("command/exec/outputDelta", "Stream base64-encoded stdout/stderr chunks for a running `command/exec` session.");
    ("command/exec/resize", "Resize a running PTY-backed `command/exec` session by client-supplied `processId`.");
    ("command/exec/terminate", "Terminate a running `command/exec` session by client-supplied `processId`.");
    ("command/exec/write", "Write stdin bytes to a running `command/exec` session or close stdin.");
    ("environment/add", "Adds or replaces a remote environment by id for later selection.");
    ("environment/info", "Reads information from a configured execution environment.");
    ("environment/status", "Reads the current status of a configured execution environment.");
    ("error", "NEW NOTIFICATIONS");
    ("execCommandApproval", "Request to exec a command. This request is used for Turns started via the legacy APIs (i.e. SendUserTurn, SendUserMessage).");
    ("getAuthStatus", "DEPRECATED in favor of GetAccount");
    ("getConversationSummary", "DEPRECATED APIs below");
    ("item/commandExecution/requestApproval", "NEW APIs Sent when approval is requested for a specific command execution. This request is used for Turns started via turn/start.");
    ("item/fileChange/outputDelta", "Deprecated legacy apply_patch output stream notification.");
    ("item/fileChange/requestApproval", "Sent when approval is requested for a specific file change. This request is used for Turns started via turn/start.");
    ("item/permissions/requestApproval", "Request approval for additional permissions from the user.");
    ("item/plan/delta", "EXPERIMENTAL - proposed plan streaming deltas for plan items.");
    ("item/tool/call", "Execute a dynamic tool call on the client.");
    ("item/tool/requestUserInput", "EXPERIMENTAL - Request input from the user for a tool call.");
    ("mcpServer/elicitation/request", "Request input for an MCP server elicitation.");
    ("mock/experimentalMethod", "Test-only method used to validate experimental gating.");
    ("process/exited", "Final exit notification for a `process/spawn` session.");
    ("process/kill", "Terminate a running `process/spawn` session by client-supplied `processHandle`.");
    ("process/outputDelta", "Stream base64-encoded stdout/stderr chunks for a running `process/spawn` session.");
    ("process/resizePty", "Resize a running PTY-backed `process/spawn` session by client-supplied `processHandle`.");
    ("process/spawn", "Spawn a standalone process (argv vector) without a Codex sandbox.");
    ("process/writeStdin", "Write stdin bytes to a running `process/spawn` session or close stdin.");
    ("rawResponse/completed", "This event is internal-only. Used by clients that need exact upstream usage.");
    ("rawResponseItem/completed", "This event is internal-only. Used by Codex Cloud.");
    ("rollout/compress", "Start a best-effort background compression pass for cold local rollouts.");
    ("server/diagnostics", "Read content-free, process-local diagnostics.");
    ("thread/compacted", "Deprecated: Use `ContextCompaction` item type instead.");
    ("thread/decrement_elicitation", "Decrement the thread-local out-of-band elicitation counter.  When the count reaches zero, timeout accounting resumes for the thread.");
    ("thread/environment/attach", "Add a prepared environment to a thread with an active turn (stdio host only).");
    ("thread/guardianReview", "Assess a supplied tool call against an idle thread's history without executing it.");
    ("thread/increment_elicitation", "Increment the thread-local out-of-band elicitation counter.  This is used by external helpers to pause timeout accounting while a user approval or other elicitation is pending outside the app-server request flow.");
    ("thread/inject_items", "Append raw Responses API items to the thread history without starting a user turn.");
    ("thread/search/stream", "Search with best-effort incremental `thread/search/partial` notifications. The final response is authoritative for results, ordering, and cursors.");
    ("thread/search/stream/cancel", "Cancel a `thread/search/stream` request on this connection.");
    ("thread/start", "NEW APIs");
    ("windows/worldWritableWarning", "Notifies the user of world-writable directories on Windows, which cannot be protected by the sandbox.");
  ]

let description_of wire = List.assoc_opt wire descriptions
