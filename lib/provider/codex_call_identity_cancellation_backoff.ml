(* Call identity, cancellation and retry backoff: 1:1
   semantic transcription of upstream tool-call-id/src/lib.rs
   and async-utils (lib.rs, backoff.rs) at 52baeae.
   Copy-style reuse: Codex_json transparent-string wire shape
   and Codex_retry policy surface referenced; no
   ocaml_opencode_lib link; sqrequest engine unchanged behind
   the verdict records (tokio watch/select execution stays in
   the runtime engine). Embedded upstream constants (stack
   budget, initial delay, backoff factor, jitter range)
   copied 1:1. Transcription only: no network/login/dialogue
   verification. *)

module J = Codex_json

(* ================================================================== *)
(* tool-call-id: ToolCallId transparent newtype                       *)
(* ================================================================== *)

(* Identity of a tool invocation dispatched by Codex,
   including nested Code Mode calls. The model-visible
   Responses ID and the JavaScript runtime's per-cell ID have
   separate roles. Derived Ord/Hash are the inner string's;
   serde is transparent. *)
type tool_call_id = Tool_call_id of string

let tool_call_id_of_string id = Tool_call_id id
let tool_call_id_of_str id = Tool_call_id id
let tool_call_id_as_str (Tool_call_id id) = id
let tool_call_id_into_string (Tool_call_id id) = id

(* Display and Deref<Target = str> both expose the inner
   string unchanged; Borrow<str> keys hash maps by it. *)
let tool_call_id_display = tool_call_id_as_str
let tool_call_id_deref = tool_call_id_as_str
let tool_call_id_borrow = tool_call_id_as_str

let tool_call_id_compare a b =
  String.compare (tool_call_id_as_str a) (tool_call_id_as_str b)

let tool_call_id_equal a b = tool_call_id_compare a b = 0
let tool_call_id_hash id = Hashtbl.hash (tool_call_id_as_str id)

(* Debug derive shape: ToolCallId("...") with Rust string
   escaping approximated by JSON string escaping. *)
let tool_call_id_debug id =
  "ToolCallId(" ^ J.to_string (J.Str (tool_call_id_as_str id)) ^ ")"

let tool_call_id_to_json id = J.Str (tool_call_id_as_str id)

let tool_call_id_of_json = function
  | J.Str id -> Ok (Tool_call_id id)
  | _ -> Error "invalid type: expected a string"

(* ================================================================== *)
(* async-utils lib.rs: stack budget, watch completion, or_cancel      *)
(* ================================================================== *)

(* Stack budget for threads that poll Codex async work. *)
let thread_stack_size_bytes = 16 * 1024 * 1024

(* tokio::sync::watch receiver state as observed by
   has_changed(): Ok(true) when a value was sent since last
   seen, Ok(false) when unchanged, Err when the sender was
   dropped. For operations that signal completion by dropping
   the sender without sending a value, pending_completion
   keeps the receiver only while has_changed() is Ok. *)
type watch_receiver_state =
  | Watch_changed
  | Watch_unchanged
  | Watch_sender_dropped

let watch_has_changed_is_ok = function
  | Watch_changed | Watch_unchanged -> true
  | Watch_sender_dropped -> false

let pending_completion wait =
  match wait with
  | Some state when watch_has_changed_is_ok state -> Some state
  | Some _ | None -> None

(* CancelErr: the single cancellation outcome of or_cancel. *)
type cancel_err = Cancelled

let cancel_err_debug = function Cancelled -> "Cancelled"

(* OrCancelExt::or_cancel is tokio::select! between
   token.cancelled() and the future: whichever completes
   first wins; an already-cancelled token wins over a
   not-yet-ready future. The race verdict over completion
   order (the select itself runs in the runtime engine): *)
type or_cancel_race =
  | Future_completes_first
  | Token_cancelled_first
  | Token_already_cancelled

let or_cancel_verdict race future_value =
  match race with
  | Future_completes_first -> Ok future_value
  | Token_cancelled_first | Token_already_cancelled -> Error Cancelled

(* CancellationToken state transitions: cancel() is sticky
   and idempotent; clones share the same state. *)
type cancellation_token = { mutable token_cancelled : bool }

let cancellation_token_new () = { token_cancelled = false }
let cancellation_token_cancel token = token.token_cancelled <- true
let cancellation_token_is_cancelled token = token.token_cancelled

(* Race classification from token state at poll time: a
   cancelled token reports already-cancelled unless the
   future was already ready in the same poll (select picks
   the ready branch; upstream tests pin cancelled-first for
   a pending future). *)
let or_cancel_race_of token future_ready =
  if future_ready then Future_completes_first
  else if token.token_cancelled then Token_already_cancelled
  else Token_cancelled_first

(* ================================================================== *)
(* async-utils backoff.rs: exponential retry delays with jitter       *)
(* ================================================================== *)

let backoff_initial_delay_ms = 200
let backoff_factor = 2.0
let backoff_jitter_low = 0.9
let backoff_jitter_high = 1.1

(* backoff(attempt): 200 ms doubling per subsequent attempt,
   attempts zero and one both use the initial delay
   (saturating_sub(1) exponent), with up to 10% jitter from
   random_range(0.9..1.1). The jitter draw is injected so the
   arithmetic stays exact: base truncates f64 -> u64, the
   jittered product truncates again to whole milliseconds.
   Overflow of the f64 -> u64 cast saturates at u64::MAX
   upstream; here milliseconds saturate at max_int. *)
(* Upstream exponent is attempt.saturating_sub(1) as i32: the
   u64 -> i32 cast wraps, so attempts above i32::MAX + 1 get a
   negative exponent and the delay collapses toward zero
   (round 56: the exponent grew without bound instead).
   powi is exact for powers of two until overflow to inf /
   underflow to 0, matching 2.0 ** float_of_int here. *)
let backoff_exponent_i32 attempt =
  if attempt <= 0 then 0
  else Int32.to_int (Int32.of_int (attempt - 1))

let backoff_base_ms attempt =
  let exponent = backoff_exponent_i32 attempt in
  let exp = backoff_factor ** float_of_int exponent in
  let base = float_of_int backoff_initial_delay_ms *. exp in
  if base >= float_of_int max_int then max_int else int_of_float base

(* Full u64 form: f64 -> u64 cast saturates at u64::MAX,
   negative/NaN would cast to 0 (jitter draws are in range). *)
let backoff_base_ms_u64 attempt =
  let exponent = backoff_exponent_i32 attempt in
  let base =
    float_of_int backoff_initial_delay_ms
    *. (backoff_factor ** float_of_int exponent)
  in
  if base >= 18446744073709551616.0 then -1L
  else if base <= 0.0 then 0L
  else Int64.of_float base

let backoff_with_jitter_u64 attempt jitter =
  let base = backoff_base_ms_u64 attempt in
  let base_float =
    if base >= 0L then Int64.to_float base
    else Int64.to_float (Int64.shift_right_logical base 1) *. 2.0
         +. (if Int64.logand base 1L = 1L then 1.0 else 0.0)
  in
  let jittered = base_float *. jitter in
  if jittered >= 18446744073709551616.0 then -1L
  else if jittered <= 0.0 then 0L
  else Int64.of_float jittered

let backoff_with_jitter attempt jitter =
  let base = backoff_base_ms attempt in
  let jittered = float_of_int base *. jitter in
  if jittered >= float_of_int max_int then max_int
  else if jittered <= 0.0 then 0
  else int_of_float jittered

(* Jitter bounds for an attempt: [0.9, 1.1) of base, each
   truncated; the exclusive upper bound is approached but
   the draw itself never reaches 1.1. *)
let backoff_bounds_ms attempt =
  ( backoff_with_jitter attempt backoff_jitter_low,
    backoff_with_jitter attempt backoff_jitter_high )

(* Duration shape: whole milliseconds. *)
type duration_ms = int

let backoff_duration_ms = backoff_with_jitter

(* ================================================================== *)
(* Precision checks (registered, not executed this round)             *)
(* ================================================================== *)

let call_identity_cancellation_backoff_checks =
  [
    ( "tool call id transparent",
      tool_call_id_as_str (tool_call_id_of_str "call_1") = "call_1"
      && tool_call_id_to_json (tool_call_id_of_string "call_1")
         = J.Str "call_1"
      && tool_call_id_of_json (J.Str "call_1")
         = Ok (tool_call_id_of_str "call_1") );
    ( "tool call id ordering",
      tool_call_id_compare (tool_call_id_of_str "a")
        (tool_call_id_of_str "b")
      < 0 );
    ("stack budget", thread_stack_size_bytes = 16777216);
    ( "pending completion gate",
      pending_completion (Some Watch_unchanged) = Some Watch_unchanged
      && pending_completion (Some Watch_sender_dropped) = None
      && pending_completion None = None );
    ( "or_cancel verdicts",
      or_cancel_verdict Future_completes_first 42 = Ok 42
      && or_cancel_verdict Token_cancelled_first 7 = Error Cancelled
      && or_cancel_verdict Token_already_cancelled 5 = Error Cancelled );
    ( "backoff attempts zero and one share initial delay",
      backoff_base_ms 0 = 200 && backoff_base_ms 1 = 200
      && backoff_base_ms 2 = 400 && backoff_base_ms 3 = 800
      && backoff_base_ms 10 = 102400 );
    ( "backoff jitter truncation",
      backoff_with_jitter 1 0.9 = 180
      && backoff_bounds_ms 2 = (360, 440) );
  ]

let call_identity_cancellation_backoff_checks_pass =
  List.for_all snd call_identity_cancellation_backoff_checks
