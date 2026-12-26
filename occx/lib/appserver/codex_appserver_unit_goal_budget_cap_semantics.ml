(* Unit-test transcription round 10 (appserver line):
   thread/goal/set configured maximum token budget, semantic
   1:1 from upstream ext/goal/src/api.rs (set_thread_goal:
   GoalTokenBudgetUpdate::Keep leaves the stored budget,
   Set(value) stores value.or(max_goal_token_budget), a new
   goal defaults to max_goal_token_budget, and
   validate_goal_budget runs only when an objective or a
   budget update is present, after objective validation),
   ext/goal/src/tool.rs (validate_goal_budget: positivity
   first, then the exceeds-maximum wording),
   request_processors/thread_goal_processor.rs
   (max_goal_token_budget from the thread config, else the
   server config; thread load / ephemeral gate precede the
   goal service), config/src/config_toml.rs (GoalsToml
   max_goal_token_budget: Option<NonZeroU64> under [goals])
   and core/src/config/mod.rs (a value that does not fit
   i64 is a config error: "goals.max_goal_token_budget
   exceeds the maximum supported token budget").

   Lion four-class: pure semantic = cap/default/keep
   resolution, validation trigger and wording below; mock
   IO = in-process session probes in codex_selftest.ml
   (config.toml [goals] max, over-cap rejection leaves the
   goal untouched, explicit null resolves to the maximum
   instead of clearing, status-only updates keep an
   over-maximum stored budget, malformed maximum fails
   closed); blocked = live goal runtime continuation /
   budget-limited transitions behind a stored budget and
   the 14 native census arms (13 windows / 1 macOS, cfg
   re-audited this round, none fake-converted);
   implementation detail = exact config-load error wording
   for a zero/negative/non-integer maximum (upstream
   NonZeroU64 deserialize failure at startup; here the
   fresh-read config rejects the goal/set instead of
   silently dropping the cap) and the fresh user-config
   read standing in for the upstream thread/server config
   snapshot.

   Guard order transcribed: strict params decode, goals
   feature gate, thread-id parse, thread load, ephemeral
   gate, objective validation, budget positivity, budget
   cap, no-goal gate.  ococ overlap: none (no goal budget
   surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("ext/goal/src/api.rs", 0);
    ("ext/goal/src/tool.rs", 0);
    ("app-server/src/request_processors/thread_goal_processor.rs", 0);
    ("config/src/config_toml.rs", 0);
    ("core/src/config/mod.rs", 0);
  ]

let invalid_request_error_code = -32600

let budget_positive_error = "goal budgets must be positive when provided"

let budget_exceeds_error value maximum =
  Printf.sprintf
    "goal token budget %d exceeds the maximum allowed goal token \
     budget of %d"
    value maximum

let max_config_error =
  "goals.max_goal_token_budget exceeds the maximum supported token \
   budget"

let max_config_invalid_error =
  "invalid goals.max_goal_token_budget: expected a positive integer"

(* [goals] max_goal_token_budget from a parsed user config
   value.  Absent table or absent key = no maximum.  A
   present value must be a positive integer (NonZeroU64);
   anything else is a config error, never a silently
   dropped cap. *)
let max_of_config config =
  match J.find "goals" config with
  | None -> Ok None
  | Some (J.Object _ as goals) -> (
      match J.find "max_goal_token_budget" goals with
      | None -> Ok None
      | Some (J.Number text) -> (
          match int_of_string_opt text with
          | Some value when value > 0 -> Ok (Some value)
          | Some _ -> Error max_config_invalid_error
          | None ->
              (* a digit string that overflows OCaml int is
                 the upstream i64-overflow config error; a
                 float/exponent shape is just invalid *)
              let digits =
                String.length text > 0
                && String.for_all
                     (fun c -> c >= '0' && c <= '9')
                     text
              in
              if digits then Error max_config_error
              else Error max_config_invalid_error)
      | Some _ -> Error max_config_invalid_error)
  | Some _ -> Error max_config_invalid_error

(* validate_goal_budget (ext/goal/src/tool.rs): positivity
   before the cap, both only on a supplied value. *)
let validate_budget ~maximum = function
  | Some value when value <= 0 -> Error budget_positive_error
  | Some value -> (
      match maximum with
      | Some maximum when value > maximum ->
          Error (budget_exceeds_error value maximum)
      | _ -> Ok ())
  | None -> Ok ()

(* set_thread_goal runs validate_goal_budget only when an
   objective or a budget update is present; a status-only
   update never re-validates the stored budget. *)
let validation_applies ~objective_present ~budget_update_present =
  objective_present || budget_update_present

(* Final stored budget: Set(value) stores value, Set(null)
   stores the maximum (clearing only when no maximum is
   configured); Keep stores the existing budget, and a new
   goal (no existing budget) defaults to the maximum. *)
let resolved_budget ~maximum ~existing_goal ~existing_budget
    ~budget_update =
  match budget_update with
  | Some value -> (
      match value with Some _ -> value | None -> maximum)
  | None -> if existing_goal then existing_budget else maximum
