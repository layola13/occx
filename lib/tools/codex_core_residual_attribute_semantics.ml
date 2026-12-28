(* Completeness deepening round 28 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg/allow/expect/thiserror/
   instrument layers are closed, so this round clears
   #[cfg_attr(...)] (5 non-derive, plus the 10 derive
   ones bodied in round 22 re-bodied here so the
   cfg_attr denominator closes at 15) and the next
   sibling-attribute layer -- every remaining residual
   attribute path in the masked census over the 18
   owning crates (upstream 52baeae; string/comment/
   char-literal masked; 4,837 attributes over 33 paths,
   the rest already bodied or the test-marker layer
   test/tokio::test/test_case closed in earlier
   rounds): default 21, ignore 10, arg 10,
   traced_test 6 + tracing_test::traced_test 1,
   serial 5, tokio::main 5, clap 4, must_use 3,
   track_caller 3, divan::bench 2, link 2, command 2,
   serde_as 2, should_panic 1, starlark_module 1,
   recursion_limit 1 (inner).  With cfg_attr 15 this
   round bodies 94 occurrences semantic 1:1, closing
   the attribute surface; private [use] imports
   (~10,960 rough grep) remain the largest later
   declaration layer and are not claimed.  This module
   bodies the core/tools + core/unified_exec share (10 occurrences,
   9 files; cfg_attr 4, default 3, must_use 2, tracing_test::traced_test 1; owners fn 5, variant 3, struct 2)
   semantic 1:1: each attribute is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), path, argument
   text verbatim (whitespace collapsed), ordered
   top-level argument keys, cfg_attr condition and
   applied attribute, the named string value where the
   attribute carries one (must_use/ignore message,
   link/command name, should_panic expected,
   serde_as conversion, tokio::main flavor,
   recursion_limit), owner kind and owner declaration
   line verbatim (whitespace collapsed; the inner
   attribute owns its file).  [category] classifies
   each path, [applies] evaluates cfg_attr conditions
   under a caller-supplied leaf predicate as rustc
   does, [runs_by_default]/[serial_group]/
   [recursion_limit] are the test/compiler decisions;
   host effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no cfg_attr or
   residual-attribute surface; registered only, no
   replacement. *)

type residual_attr = {
  source : string; header : string; path : string;
  args : string; keys : string list;
  condition : string option; applied : string option;
  value : string option; owner_kind : string; owner : string; }
let run ~check attr = check attr
let count_path path attrs =
  List.length (List.filter (fun a -> a.path = path) attrs)
let count_owner_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_with_key key attrs =
  List.length (List.filter (has_key key) attrs)
(* Semantic category of each residual attribute path:
   cfg_attr is conditional application of another
   attribute; default picks the derived-Default variant;
   must_use/track_caller are usage diagnostics;
   ignore/serial/traced_test/should_panic govern test
   execution; divan::bench registers a benchmark;
   tokio::main builds the async runtime entry point;
   link names the native library of an extern block;
   arg/clap/command are clap's CLI surface; serde_as
   selects serde_with conversions; starlark_module
   registers Starlark globals; recursion_limit raises
   the compiler recursion limit for its file. *)
let category attr =
  match attr.path with
  | "cfg_attr" -> "conditional"
  | "default" -> "derive-default"
  | "must_use" -> "usage"
  | "track_caller" -> "caller-location"
  | "ignore" | "serial" | "traced_test"
  | "tracing_test::traced_test" | "should_panic" -> "test"
  | "divan::bench" -> "bench"
  | "tokio::main" -> "runtime-entry"
  | "link" -> "ffi"
  | "arg" | "clap" | "command" -> "cli"
  | "serde_as" -> "serialization"
  | "starlark_module" -> "macro-registration"
  | "recursion_limit" -> "compiler-limit"
  | _ -> "other"
let count_category cat attrs =
  List.length (List.filter (fun a -> category a = cat) attrs)
let is_cfg_attr attr = attr.path = "cfg_attr"
let count_cfg_attr attrs =
  List.length (List.filter is_cfg_attr attrs)
(* The attribute cfg_attr applies when its condition
   holds, e.g. [allow(dead_code)] or [derive(PartialEq)];
   its path is the leading path of [applied]. *)
let applied_path attr =
  match attr.applied with
  | None -> None
  | Some applied ->
      let n = String.length applied in
      let rec go i =
        if i < n
           && (match applied.[i] with
               | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | ':'
                 -> true
               | _ -> false)
        then go (i + 1)
        else i
      in
      Some (String.sub applied 0 (go 0))
let count_applied_path path attrs =
  List.length
    (List.filter (fun a -> applied_path a = Some path) attrs)
(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [windows], [target_os = "linux"])
   or [all(...)] / [any(...)] / [not(...)] over nested
   conditions.  The caller supplies leaf truth, exactly
   as rustc supplies the target/test configuration. *)
type cfg_expr =
  | Leaf of string
  | All of cfg_expr list
  | Any of cfg_expr list
  | Not of cfg_expr
let parse_condition condition =
  let n = String.length condition in
  let pos = ref 0 in
  let skip () =
    while !pos < n && condition.[!pos] = ' ' do incr pos done
  in
  let ident () =
    skip ();
    let start = !pos in
    while !pos < n
          && (match condition.[!pos] with
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
              | _ -> false)
    do incr pos done;
    String.sub condition start (!pos - start)
  in
  let expect c =
    skip ();
    if !pos < n && condition.[!pos] = c then incr pos
    else failwith ("cfg condition: expected " ^ String.make 1 c)
  in
  let rec expr () =
    let name = ident () in
    skip ();
    if !pos < n && condition.[!pos] = '(' then begin
      incr pos;
      let args = args () in
      expect ')';
      match name with
      | "all" -> All args
      | "any" -> Any args
      | "not" ->
        (match args with
         | [ single ] -> Not single
         | _ -> failwith "cfg condition: not takes one argument")
      | _ -> failwith ("cfg condition: unknown combinator " ^ name)
    end else if !pos < n && condition.[!pos] = '=' then begin
      incr pos; skip (); expect '"';
      let start = !pos in
      while !pos < n && condition.[!pos] <> '"' do incr pos done;
      let value = String.sub condition start (!pos - start) in
      expect '"';
      Leaf (name ^ " = \"" ^ value ^ "\"")
    end else Leaf name
  and args () =
    skip ();
    if !pos < n && condition.[!pos] = ')' then []
    else
      let first = expr () in
      skip ();
      if !pos < n && condition.[!pos] = ',' then begin
        incr pos; first :: args ()
      end else [ first ]
  in
  let parsed = expr () in
  skip ();
  if !pos <> n then failwith "cfg condition: trailing input";
  parsed
let rec eval_expr ~predicate = function
  | Leaf leaf -> predicate leaf
  | All args -> List.for_all (eval_expr ~predicate) args
  | Any args -> List.exists (eval_expr ~predicate) args
  | Not arg -> not (eval_expr ~predicate arg)
(* Whether the attribute is in effect under the caller's
   cfg configuration: unconditional attributes always
   apply; cfg_attr applies exactly when its condition
   holds, and then its [applied] attribute takes effect
   on the owner. *)
let applies ~predicate attr =
  match attr.condition with
  | None -> true
  | Some condition ->
      eval_expr ~predicate (parse_condition condition)
let is_test_attr attr = category attr = "test"
(* #[ignore] tests do not run unless explicitly
   requested (the child-process and capacity tests);
   every other residual attribute leaves its owner
   running by default. *)
let runs_by_default attr = attr.path <> "ignore"
let serial_group attr =
  if attr.path = "serial" then
    match attr.keys with group :: _ -> Some group | [] -> None
  else None
let is_default_variant attr = attr.path = "default"
let recursion_limit attr =
  if attr.path = "recursion_limit" then
    match attr.value with
    | Some v -> int_of_string_opt v
    | None -> None
  else None

let bodied_occurrences = 10

module CoreSrcToolsApprovals = struct
  let must_use_approval_result () : residual_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[must_use]";
      path = "must_use"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "struct";
      owner = "pub(crate) struct ApprovalResult {" }
  let all = [
    must_use_approval_result ();
  ]
end

module CoreSrcToolsContext = struct
  let default_all () : residual_attr =
    { source = "core/src/tools/context.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "All," }
  let all = [
    default_all ();
  ]
end

module CoreSrcToolsExecutedToolCalls = struct
  let default_unobserved () : residual_attr =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Unobserved," }
  let all = [
    default_unobserved ();
  ]
end

module CoreSrcToolsNetworkApprovalTests = struct
  let tracing_test_traced_test_blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call () : residual_attr =
    { source = "core/src/tools/network_approval_tests.rs";
      header = "#[tracing_test::traced_test]";
      path = "tracing_test::traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call() {" }
  let all = [
    tracing_test_traced_test_blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call ();
  ]
end

module CoreSrcToolsRegistry = struct
  let default_disabled () : residual_attr =
    { source = "core/src/tools/registry.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Disabled," }
  let all = [
    default_disabled ();
  ]
end

module CoreSrcToolsRouter = struct
  let cfg_attr_has_terminal_controls () : residual_attr =
    { source = "core/src/tools/router.rs";
      header = "#[cfg_attr(not(test), allow(dead_code))]";
      path = "cfg_attr"; args = "not(test), allow(dead_code)";
      keys = ["dead_code"];
      condition = Some "not(test)";
      applied = Some "allow(dead_code)";
      value = None;
      owner_kind = "fn";
      owner = "pub(crate) fn has_terminal_controls(&self) -> bool {" }
  let cfg_attr_can_manage_children () : residual_attr =
    { source = "core/src/tools/router.rs";
      header = "#[cfg_attr(not(test), allow(dead_code))]";
      path = "cfg_attr"; args = "not(test), allow(dead_code)";
      keys = ["dead_code"];
      condition = Some "not(test)";
      applied = Some "allow(dead_code)";
      value = None;
      owner_kind = "fn";
      owner = "pub(crate) fn can_manage_children(&self) -> bool {" }
  let all = [
    cfg_attr_has_terminal_controls ();
    cfg_attr_can_manage_children ();
  ]
end

module CoreSrcToolsCodeModeDelegate = struct
  let must_use_starting_cell () : residual_attr =
    { source = "core/src/tools/code_mode/delegate.rs";
      header = "#[must_use = \"dropping the guard closes cell dispatch\"]";
      path = "must_use"; args = "= \"dropping the guard closes cell dispatch\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "dropping the guard closes cell dispatch";
      owner_kind = "struct";
      owner = "pub(super) struct StartingCell<'a> {" }
  let all = [
    must_use_starting_cell ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsTests = struct
  let cfg_attr_spawn_agent_reapplies_runtime_sandbox_after_role_config () : residual_attr =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[cfg_attr(target_os = \"linux\", ignore)]";
      path = "cfg_attr"; args = "target_os = \"linux\", ignore";
      keys = [];
      condition = Some "target_os = \"linux\"";
      applied = Some "ignore";
      value = None;
      owner_kind = "fn";
      owner = "async fn spawn_agent_reapplies_runtime_sandbox_after_role_config() {" }
  let all = [
    cfg_attr_spawn_agent_reapplies_runtime_sandbox_after_role_config ();
  ]
end

module CoreSrcUnifiedExecModTests = struct
  let cfg_attr_completed_local_commands_preserve_exit_code () : residual_attr =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[cfg_attr(target_os = \"linux\", test_case::test_case(true; \"PTY with non-UTF-8 sandbox launcher\"))]";
      path = "cfg_attr"; args = "target_os = \"linux\", test_case::test_case(true; \"PTY with non-UTF-8 sandbox launcher\")";
      keys = ["true"];
      condition = Some "target_os = \"linux\"";
      applied = Some "test_case::test_case(true; \"PTY with non-UTF-8 sandbox launcher\")";
      value = None;
      owner_kind = "fn";
      owner = "async fn completed_local_commands_preserve_exit_code(tty: bool) -> anyhow::Result<()> {" }
  let all = [
    cfg_attr_completed_local_commands_preserve_exit_code ();
  ]
end

let all_attrs =
  CoreSrcToolsApprovals.all
  @ CoreSrcToolsContext.all
  @ CoreSrcToolsExecutedToolCalls.all
  @ CoreSrcToolsNetworkApprovalTests.all
  @ CoreSrcToolsRegistry.all
  @ CoreSrcToolsRouter.all
  @ CoreSrcToolsCodeModeDelegate.all
  @ CoreSrcToolsHandlersMultiAgentsTests.all
  @ CoreSrcUnifiedExecModTests.all
