(* Completeness deepening round 24 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde layers are closed, so this
   round opens the next sibling-attribute layer --
   every #[cfg(...)] / #![cfg(...)] gate, the
   conditional-compilation surface each owning-crate
   module, fn, import, item, field and statement
   declares.  Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal
   masked) finds 543 cfg attributes (514 outer + 29
   inner, 258 source files; conditions test 272,
   unix 118, windows 83, not(windows) 19,
   target_os = "macos" 15, target_os = "linux" 10,
   the rest nested all/any/not or codex_bazel;
   owners module 222, fn 120, use 48, statement 47,
   inner 29, item 26, block 20, expression 14,
   field 13, arm 3, variant 1; every attribute
   single-line at line start after indent, no inline
   remainder; 94 headers absent verbatim from prior
   body text, 449 already present in production
   bodies and re-bodied here so the layer denominator
   closes; 1 duplicate (source, header, owner)
   triple bodied as separate bindings).  This module
   bodies the remaining crates (tools, apply-patch, file-system, file-search, file-watcher, exec-server-protocol, shell-command, execpolicy, git-utils; ext/goal has none) share
   (152 occurrences, 64 files, 2 inner;
   owners module 55, fn 43, statement 14, use 10, field 8, item 8, block 6, expression 5, inner 2, arm 1; predicate slots
   156: test 66, unix 46, windows 33, target_os = "linux" 6, target_os = "macos" 4, target_os = "windows" 1)
   semantic 1:1: each gate is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), condition,
   ordered leaf predicates, top combinator, owner
   kind and owner declaration line verbatim
   (whitespace collapsed; inner gates own their
   file).  [eval] evaluates the condition under a
   caller-supplied leaf predicate, as rustc does.
   Host effects stay with the caller via [run]'s
   check callback.  ococ overlap: ococ has no
   cfg-attribute surface; registered only, no
   replacement.  allow/expect/error/instrument/
   cfg_attr attributes and private [use] imports are
   later layers, not claimed. *)

type cfg_gate = {
  source : string; header : string; condition : string;
  predicates : string list; combinator : string;
  owner_kind : string; owner : string; }
let bodied_occurrences = 152
let run ~check gate = check gate
let count_kind kind gates =
  List.length (List.filter (fun g -> g.owner_kind = kind) gates)
let count_combinator comb gates =
  List.length (List.filter (fun g -> g.combinator = comb) gates)
let has_predicate pred gate = List.mem pred gate.predicates
let count_predicate pred gates =
  List.length (List.filter (has_predicate pred) gates)
let total_predicates_of gates =
  List.fold_left (fun acc g -> acc + List.length g.predicates) 0 gates
let is_test_gate gate = has_predicate "test" gate
let is_platform_gate gate =
  List.exists
    (fun p ->
      p = "unix" || p = "windows"
      || (String.length p > 9 && String.sub p 0 9 = "target_os"))
    gate.predicates

(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [unix], [target_os = "macos"]) or
   [all(...)] / [any(...)] / [not(...)] over nested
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
let eval ~predicate gate =
  eval_expr ~predicate (parse_condition gate.condition)
let find_owner name gates =
  List.filter
    (fun g ->
      let o = g.owner in
      let rec contains i =
        i + String.length name <= String.length o
        && (String.sub o i (String.length name) = name
            || contains (i + 1))
      in
      contains 0)
    gates

module ToolsSrcCatalogToolMessage = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/catalog_tool_message.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcCodeMode = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/code_mode.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcDynamicTool = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/dynamic_tool.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcImageDetail = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/image_detail.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcIndirectNamespacePrefixes = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/indirect_namespace_prefixes.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcJsonSchema = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/json_schema.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcMcpTool = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/mcp_tool.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcOutputSchema = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/output_schema.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcRequestPluginInstall = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcResponseHistory = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/response_history.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcResponsesApi = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/responses_api.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcToolConfig = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/tool_config.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcToolDefinition = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/tool_definition.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcToolDiscovery = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/tool_discovery.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcToolOutput = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/tool_output.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcToolSearch = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/tool_search.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcToolSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/tool_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcJsonSchemaCompaction = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/json_schema/compaction.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ToolsSrcJsonSchemaTypes = struct
  let cfg_tests () : cfg_gate =
    { source = "tools/src/json_schema/types.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ApplyPatchSrcFileUpdate = struct
  let cfg_tests () : cfg_gate =
    { source = "apply-patch/src/file_update.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ApplyPatchSrcInvocation = struct
  let cfg_tests () : cfg_gate =
    { source = "apply-patch/src/invocation.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_unix_block () : cfg_gate =
    { source = "apply-patch/src/invocation.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_test_delete_symlink_still_verifies () : cfg_gate =
    { source = "apply-patch/src/invocation.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_delete_symlink_still_verifies() {" }
  let all = [
    cfg_tests (); cfg_unix_block ();
    cfg_test_delete_symlink_still_verifies ();
  ]
end

module ApplyPatchSrcLib = struct
  let cfg_tests () : cfg_gate =
    { source = "apply-patch/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_test_failed_move_returns_committed_destination_delta () : cfg_gate =
    { source = "apply-patch/src/lib.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_failed_move_returns_committed_destination_delta() {" }
  let cfg_test_apply_patch_fails_on_write_error () : cfg_gate =
    { source = "apply-patch/src/lib.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_apply_patch_fails_on_write_error() {" }
  let cfg_test_delete_symlink_returns_inexact_delta () : cfg_gate =
    { source = "apply-patch/src/lib.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_delete_symlink_returns_inexact_delta() {" }
  let all = [
    cfg_tests ();
    cfg_test_failed_move_returns_committed_destination_delta ();
    cfg_test_apply_patch_fails_on_write_error ();
    cfg_test_delete_symlink_returns_inexact_delta ();
  ]
end

module ApplyPatchSrcParser = struct
  let cfg_path_buf_ext () : cfg_gate =
    { source = "apply-patch/src/parser.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_absolute_path::test_support::PathBufExt;" }
  let cfg_hunk () : cfg_gate =
    { source = "apply-patch/src/parser.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use Hunk::*;" }
  let all = [
    cfg_path_buf_ext (); cfg_hunk ();
  ]
end

module ApplyPatchSrcSeekSequence = struct
  let cfg_tests () : cfg_gate =
    { source = "apply-patch/src/seek_sequence.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ApplyPatchSrcStreamingParser = struct
  let cfg_tests () : cfg_gate =
    { source = "apply-patch/src/streaming_parser.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ApplyPatchTestsSuiteMod = struct
  let cfg_no_follow () : cfg_gate =
    { source = "apply-patch/tests/suite/mod.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod no_follow;" }
  let cfg_tool () : cfg_gate =
    { source = "apply-patch/tests/suite/mod.rs";
      header = "#[cfg(not(target_os = \"windows\"))]";
      condition = "not(target_os = \"windows\")";
      predicates = ["target_os = \"windows\""]; combinator = "not";
      owner_kind = "module";
      owner = "mod tool;" }
  let all = [
    cfg_no_follow (); cfg_tool ();
  ]
end

module FileSystemSrcLocalLogs = struct
  let cfg_cleanup_lock () : cfg_gate =
    { source = "file-system/src/local_logs.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "_cleanup_lock: std::fs::File," }
  let cfg_unix_block () : cfg_gate =
    { source = "file-system/src/local_logs.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_directory () : cfg_gate =
    { source = "file-system/src/local_logs.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let directory = {" }
  let cfg_cleanup_lock_2 () : cfg_gate =
    { source = "file-system/src/local_logs.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "_cleanup_lock: directory," }
  let all = [
    cfg_cleanup_lock (); cfg_unix_block (); cfg_directory ();
    cfg_cleanup_lock_2 ();
  ]
end

module FileSystemSrcNfs = struct
  let cfg_is_nfs () : cfg_gate =
    { source = "file-system/src/nfs.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn is_nfs(path: &Path) -> io::Result<bool> {" }
  let cfg_is_nfs_2 () : cfg_gate =
    { source = "file-system/src/nfs.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn is_nfs(path: &Path) -> io::Result<bool> {" }
  let cfg_is_nfs_3 () : cfg_gate =
    { source = "file-system/src/nfs.rs";
      header = "#[cfg(not(any(target_os = \"linux\", target_os = \"macos\")))]";
      condition = "not(any(target_os = \"linux\", target_os = \"macos\"))";
      predicates = ["target_os = \"linux\""; "target_os = \"macos\""]; combinator = "not";
      owner_kind = "fn";
      owner = "pub fn is_nfs(_path: &Path) -> io::Result<bool> {" }
  let all = [
    cfg_is_nfs (); cfg_is_nfs_2 (); cfg_is_nfs_3 ();
  ]
end

module FileSearchSrcLib = struct
  let cfg_utf32_str () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use nucleo::Utf32Str;" }
  let cfg_atom_kind () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use nucleo::pattern::AtomKind;" }
  let cfg_pattern () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use nucleo::pattern::Pattern;" }
  let cfg_command_new () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "Command::new(\"ls\")" }
  let cfg_windows_block () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_sort_matches () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn sort_matches(matches: &mut [(u32, String)]) {" }
  let cfg_create_pattern () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn create_pattern(pattern: &str) -> Pattern {" }
  let cfg_tests () : cfg_gate =
    { source = "file-search/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_utf32_str (); cfg_atom_kind (); cfg_pattern (); cfg_command_new ();
    cfg_windows_block (); cfg_sort_matches (); cfg_create_pattern ();
    cfg_tests ();
  ]
end

module FileSearchSrcLibTests = struct
  let cfg_lib_tests_inner () : cfg_gate =
    { source = "file-search/src/lib_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "file-search/src/lib_tests.rs" }
  let cfg_run_classifies_followed_directory_symlink_as_directory () : cfg_gate =
    { source = "file-search/src/lib_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn run_classifies_followed_directory_symlink_as_directory() {" }
  let all = [
    cfg_lib_tests_inner ();
    cfg_run_classifies_followed_directory_symlink_as_directory ();
  ]
end

module FileWatcherSrcFileWatcherTests = struct
  let cfg_native_watcher_reports_changes_after_unwatch_and_rewatch () : cfg_gate =
    { source = "file-watcher/src/file_watcher_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn native_watcher_reports_changes_after_unwatch_and_rewatch() {" }
  let all = [
    cfg_native_watcher_reports_changes_after_unwatch_and_rewatch ();
  ]
end

module FileWatcherSrcLib = struct
  let cfg_register_path () : cfg_gate =
    { source = "file-watcher/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn register_path(&self, path: PathBuf, recursive: bool) -> WatchRegistration {" }
  let cfg_send_paths_for_test () : cfg_gate =
    { source = "file-watcher/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) async fn send_paths_for_test(&self, paths: Vec<PathBuf>) {" }
  let cfg_spawn_event_loop_for_test () : cfg_gate =
    { source = "file-watcher/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn spawn_event_loop_for_test(" }
  let cfg_watch_counts_for_test () : cfg_gate =
    { source = "file-watcher/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn watch_counts_for_test(&self, path: &Path) -> Option<(usize, usize)> {" }
  let cfg_tests () : cfg_gate =
    { source = "file-watcher/src/lib.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_register_path (); cfg_send_paths_for_test ();
    cfg_spawn_event_loop_for_test (); cfg_watch_counts_for_test ();
    cfg_tests ();
  ]
end

module ExecServerProtocolSrcCapabilities = struct
  let cfg_tests () : cfg_gate =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ExecServerProtocolSrcNetworkPolicy = struct
  let cfg_tests () : cfg_gate =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let cfg_windows_mxc () : cfg_gate =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let windows_mxc = codex_mxc_sandbox::is_available();" }
  let cfg_windows_mxc_2 () : cfg_gate =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let windows_mxc = false;" }
  let cfg_tests () : cfg_gate =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_local_environment_info_resolves_relative_temporary_directory () : cfg_gate =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn local_environment_info_resolves_relative_temporary_directory() {" }
  let all = [
    cfg_windows_mxc (); cfg_windows_mxc_2 (); cfg_tests ();
    cfg_local_environment_info_resolves_relative_temporary_directory ();
  ]
end

module ExecServerProtocolSrcRpc = struct
  let cfg_tests () : cfg_gate =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcBash = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/bash.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcParseCommand = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/parse_command.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcPowershell = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/powershell.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_parse_powershell_command_into_plain_commands () : cfg_gate =
    { source = "shell-command/src/powershell.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use super::parse_powershell_command_into_plain_commands;" }
  let cfg_parses_plain_powershell_commands () : cfg_gate =
    { source = "shell-command/src/powershell.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn parses_plain_powershell_commands() {" }
  let cfg_parses_multiple_plain_powershell_commands () : cfg_gate =
    { source = "shell-command/src/powershell.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn parses_multiple_plain_powershell_commands() {" }
  let all = [
    cfg_tests (); cfg_parse_powershell_command_into_plain_commands ();
    cfg_parses_plain_powershell_commands ();
    cfg_parses_multiple_plain_powershell_commands ();
  ]
end

module ShellCommandSrcShellDetect = struct
  let cfg_is_powershell_exe () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn is_powershell_exe(path: &std::path::Path) -> bool {" }
  let cfg_if_is_powershell_exe () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if is_powershell_exe(shell_path) {" }
  let cfg_get_user_shell_path () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn get_user_shell_path() -> Option<PathBuf> {" }
  let cfg_get_user_home_path () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn get_user_home_path() -> Option<PathBuf> {" }
  let cfg_get_user_path () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn get_user_path(field: fn(&libc::passwd) -> *mut libc::c_char) -> Option<PathBuf> {" }
  let cfg_get_user_shell_path_2 () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(not(unix))]";
      condition = "not(unix)";
      predicates = ["unix"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn get_user_shell_path() -> Option<PathBuf> {" }
  let cfg_pwsh_fallback_paths () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "const PWSH_FALLBACK_PATHS: &[&str] = &[r#\"C:\\Program Files\\PowerShell\\7\\pwsh.exe\"#];" }
  let cfg_pwsh_fallback_paths_2 () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "item";
      owner = "const PWSH_FALLBACK_PATHS: &[&str] = &[\"/usr/local/bin/pwsh\"];" }
  let cfg_powershell_fallback_paths () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "const POWERSHELL_FALLBACK_PATHS: &[&str] =" }
  let cfg_powershell_fallback_paths_2 () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "item";
      owner = "const POWERSHELL_FALLBACK_PATHS: &[&str] = &[];" }
  let cfg_path () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let path = std::env::var_os(\"CODEX_POWERSHELL_PATH\").map(PathBuf::from);" }
  let cfg_path_2 () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let path = get_user_shell_path();" }
  let cfg_is_desktop_powershell_path () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn is_desktop_powershell_path(path: &std::path::Path) -> bool {" }
  let cfg_is_windows_image () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn is_windows_image(path: &std::path::Path) -> bool {" }
  let cfg_if_let () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Some(path) = user_shell_path" }
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_windows_shell_tracks_powershell_installation_and_removal () : cfg_gate =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn windows_shell_tracks_powershell_installation_and_removal() -> anyhow::Result<()> {" }
  let all = [
    cfg_is_powershell_exe (); cfg_if_is_powershell_exe ();
    cfg_get_user_shell_path (); cfg_get_user_home_path ();
    cfg_get_user_path (); cfg_get_user_shell_path_2 ();
    cfg_pwsh_fallback_paths (); cfg_pwsh_fallback_paths_2 ();
    cfg_powershell_fallback_paths (); cfg_powershell_fallback_paths_2 ();
    cfg_path (); cfg_path_2 (); cfg_is_desktop_powershell_path ();
    cfg_is_windows_image (); cfg_if_let (); cfg_tests ();
    cfg_windows_shell_tracks_powershell_installation_and_removal ();
  ]
end

module ShellCommandSrcShellSnapshot = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/shell_snapshot.rs";
      header = "#[cfg(all(test, unix))]";
      condition = "all(test, unix)";
      predicates = ["test"; "unix"]; combinator = "all";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcShellSnapshotTests = struct
  let cfg_bin_dash () : cfg_gate =
    { source = "shell-command/src/shell_snapshot_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "expression";
      owner = "\"/bin/dash\"," }
  let cfg_zsh_snapshot_restores_tied_path () : cfg_gate =
    { source = "shell-command/src/shell_snapshot_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn zsh_snapshot_restores_tied_path() -> Result<()> {" }
  let all = [
    cfg_bin_dash (); cfg_zsh_snapshot_restores_tied_path ();
  ]
end

module ShellCommandSrcCommandSafetyIsDangerousCommand = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcCommandSafetyMod = struct
  let cfg_powershell_parser () : cfg_gate =
    { source = "shell-command/src/command_safety/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod powershell_parser;" }
  let all = [
    cfg_powershell_parser ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellParser = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/command_safety/powershell_parser.rs";
      header = "#[cfg(all(test, windows))]";
      condition = "all(test, windows)";
      predicates = ["test"; "windows"]; combinator = "all";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellTreeSitter = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module ShellCommandSrcCommandSafetyWindowsDangerousCommands = struct
  let cfg_tests () : cfg_gate =
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ExecpolicySrcAmend = struct
  let cfg_tests () : cfg_gate =
    { source = "execpolicy/src/amend.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module ExecpolicySrcSandboxMigration = struct
  let cfg_tests () : cfg_gate =
    { source = "execpolicy/src/sandbox_migration.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcApply = struct
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/apply.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcBaseline = struct
  let cfg_file_type_ext () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::windows::fs::FileTypeExt;" }
  let cfg_ok_meta () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "arm";
      owner = "Ok(meta) if meta.file_type().is_symlink_dir() => fs::remove_dir(path)?," }
  let cfg_file_mode () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn file_mode(metadata: &fs::Metadata) -> EntryMode {" }
  let cfg_file_mode_2 () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(not(unix))]";
      condition = "not(unix)";
      predicates = ["unix"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn file_mode(_metadata: &fs::Metadata) -> EntryMode {" }
  let cfg_os_str_to_bstring () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn os_str_to_bstring(value: &OsStr) -> gix::bstr::BString {" }
  let cfg_os_str_to_bstring_2 () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(not(unix))]";
      condition = "not(unix)";
      predicates = ["unix"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn os_str_to_bstring(value: &OsStr) -> gix::bstr::BString {" }
  let cfg_path_to_bytes () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn path_to_bytes(path: &Path) -> Vec<u8> {" }
  let cfg_path_to_bytes_2 () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(not(unix))]";
      condition = "not(unix)";
      predicates = ["unix"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn path_to_bytes(path: &Path) -> Vec<u8> {" }
  let cfg_unix_block () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_not_unix_block () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(not(unix))]";
      condition = "not(unix)";
      predicates = ["unix"]; combinator = "not";
      owner_kind = "block";
      owner = "{" }
  let cfg_recovery_tests () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod recovery_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_write_index_ignores_configured_hooks_path () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn write_index_ignores_configured_hooks_path() {" }
  let cfg_reports_executable_bit_changes_as_modified () : cfg_gate =
    { source = "git-utils/src/baseline.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn reports_executable_bit_changes_as_modified() {" }
  let all = [
    cfg_file_type_ext (); cfg_ok_meta (); cfg_file_mode ();
    cfg_file_mode_2 (); cfg_os_str_to_bstring ();
    cfg_os_str_to_bstring_2 (); cfg_path_to_bytes ();
    cfg_path_to_bytes_2 (); cfg_unix_block (); cfg_not_unix_block ();
    cfg_recovery_tests (); cfg_tests ();
    cfg_write_index_ignores_configured_hooks_path ();
    cfg_reports_executable_bit_changes_as_modified ();
  ]
end

module GitUtilsSrcBranch = struct
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/branch.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcDiffTests = struct
  let cfg_gated_git () : cfg_gate =
    { source = "git-utils/src/diff_tests.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "item";
      owner = "struct GatedGit {" }
  let cfg_impl_gated_git () : cfg_gate =
    { source = "git-utils/src/diff_tests.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "item";
      owner = "impl GatedGit {" }
  let cfg_impl_drop () : cfg_gate =
    { source = "git-utils/src/diff_tests.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "item";
      owner = "impl Drop for GatedGit {" }
  let cfg_untracked_collections_bound_children_independently_and_skip_failed_files () : cfg_gate =
    { source = "git-utils/src/diff_tests.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn untracked_collections_bound_children_independently_and_skip_failed_files() {" }
  let all = [
    cfg_gated_git (); cfg_impl_gated_git (); cfg_impl_drop ();
    cfg_untracked_collections_bound_children_independently_and_skip_failed_files ();
  ]
end

module GitUtilsSrcFsmonitor = struct
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/fsmonitor.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcGitProcess = struct
  let cfg_job_object () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::JobObject;" }
  let cfg_kill_process_group () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::process_group::kill_process_group;" }
  let cfg_process_id () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "process_id: u32," }
  let cfg_job () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "field";
      owner = "job: Option<JobObject>," }
  let cfg_armed () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "armed: bool," }
  let cfg_impl_drop () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "impl Drop for KillGitProcessTreeOnDrop {" }
  let cfg_command_process_group () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "command.process_group(0);" }
  let cfg_child () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let (child, job) = JobObject::spawn_running_background(command).ok()?;" }
  let cfg_child_2 () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let child = command.spawn().ok()?;" }
  let cfg_process_id_2 () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "process_id: child.id()?," }
  let cfg_job_2 () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "field";
      owner = "job," }
  let cfg_armed_2 () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "armed: true," }
  let cfg_process_tree () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let mut process_tree = process_tree;" }
  let cfg_if_let () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Some(job) = &process_tree.job {" }
  let cfg_unix_block () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/git_process.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_job_object (); cfg_kill_process_group (); cfg_process_id ();
    cfg_job (); cfg_armed (); cfg_impl_drop ();
    cfg_command_process_group (); cfg_child (); cfg_child_2 ();
    cfg_process_id_2 (); cfg_job_2 (); cfg_armed_2 (); cfg_process_tree ();
    cfg_if_let (); cfg_unix_block (); cfg_tests ();
  ]
end

module GitUtilsSrcGitProcessTests = struct
  let cfg_stdio () : cfg_gate =
    { source = "git-utils/src/git_process_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::process::Stdio;" }
  let cfg_command () : cfg_gate =
    { source = "git-utils/src/git_process_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let mut command = {" }
  let cfg_command_2 () : cfg_gate =
    { source = "git-utils/src/git_process_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let mut command = {" }
  let cfg_gate () : cfg_gate =
    { source = "git-utils/src/git_process_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let _ = std::process::Command::new(\"kill\")" }
  let cfg_gate_2 () : cfg_gate =
    { source = "git-utils/src/git_process_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let _ = std::process::Command::new(\"taskkill\")" }
  let all = [
    cfg_stdio (); cfg_command (); cfg_command_2 (); cfg_gate ();
    cfg_gate_2 ();
  ]
end

module GitUtilsSrcInfo = struct
  let cfg_diff_tests () : cfg_gate =
    { source = "git-utils/src/info.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod diff_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/info.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_fsmonitor_override_rejects_configured_helper () : cfg_gate =
    { source = "git-utils/src/info.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn fsmonitor_override_rejects_configured_helper() {" }
  let cfg_fsmonitor_override_uses_effective_layered_config_value () : cfg_gate =
    { source = "git-utils/src/info.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn fsmonitor_override_uses_effective_layered_config_value() {" }
  let all = [
    cfg_diff_tests (); cfg_tests ();
    cfg_fsmonitor_override_rejects_configured_helper ();
    cfg_fsmonitor_override_uses_effective_layered_config_value ();
  ]
end

module GitUtilsSrcPlatform = struct
  let cfg_create_symlink () : cfg_gate =
    { source = "git-utils/src/platform.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn create_symlink(" }
  let cfg_create_symlink_2 () : cfg_gate =
    { source = "git-utils/src/platform.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn create_symlink(" }
  let cfg_compile_error_codex () : cfg_gate =
    { source = "git-utils/src/platform.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "compile_error!(\"codex-git symlink support is only implemented for Unix and Windows\");" }
  let all = [
    cfg_create_symlink (); cfg_create_symlink_2 ();
    cfg_compile_error_codex ();
  ]
end

module GitUtilsSrcStatus = struct
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/status.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcStatusTests = struct
  let cfg_status_keys_coalesce_symlink_aliases_of_the_same_worktree () : cfg_gate =
    { source = "git-utils/src/status_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn status_keys_coalesce_symlink_aliases_of_the_same_worktree() {" }
  let all = [
    cfg_status_keys_coalesce_symlink_aliases_of_the_same_worktree ();
  ]
end

module GitUtilsSrcWorktree = struct
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/worktree.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcWorktreeTests = struct
  let cfg_linked_worktree_discovery_preserves_logical_working_directory_aliases () : cfg_gate =
    { source = "git-utils/src/worktree_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn linked_worktree_discovery_preserves_logical_working_directory_aliases() {" }
  let cfg_linked_worktree_discovery_rejects_relative_directory_symlink_escapes () : cfg_gate =
    { source = "git-utils/src/worktree_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn linked_worktree_discovery_rejects_relative_directory_symlink_escapes() {" }
  let all = [

    cfg_linked_worktree_discovery_preserves_logical_working_directory_aliases ();
    cfg_linked_worktree_discovery_rejects_relative_directory_symlink_escapes ();
  ]
end

module GitUtilsSrcInfoRemotes = struct
  let cfg_tests () : cfg_gate =
    { source = "git-utils/src/info/remotes.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module GitUtilsSrcInfoRemotesTests = struct
  let cfg_remotes_tests_inner () : cfg_gate =
    { source = "git-utils/src/info/remotes_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "git-utils/src/info/remotes_tests.rs" }
  let all = [
    cfg_remotes_tests_inner ();
  ]
end

let all_gates =
  ToolsSrcCatalogToolMessage.all @ ToolsSrcCodeMode.all @ ToolsSrcDynamicTool.all @ ToolsSrcImageDetail.all @ ToolsSrcIndirectNamespacePrefixes.all @ ToolsSrcJsonSchema.all @ ToolsSrcMcpTool.all @ ToolsSrcOutputSchema.all @ ToolsSrcRequestPluginInstall.all @ ToolsSrcResponseHistory.all @ ToolsSrcResponsesApi.all @ ToolsSrcToolConfig.all @ ToolsSrcToolDefinition.all @ ToolsSrcToolDiscovery.all @ ToolsSrcToolOutput.all @ ToolsSrcToolSearch.all @ ToolsSrcToolSpec.all @ ToolsSrcJsonSchemaCompaction.all @ ToolsSrcJsonSchemaTypes.all @ ApplyPatchSrcFileUpdate.all @ ApplyPatchSrcInvocation.all @ ApplyPatchSrcLib.all @ ApplyPatchSrcParser.all @ ApplyPatchSrcSeekSequence.all @ ApplyPatchSrcStreamingParser.all @ ApplyPatchTestsSuiteMod.all @ FileSystemSrcLocalLogs.all @ FileSystemSrcNfs.all @ FileSearchSrcLib.all @ FileSearchSrcLibTests.all @ FileWatcherSrcFileWatcherTests.all @ FileWatcherSrcLib.all @ ExecServerProtocolSrcCapabilities.all @ ExecServerProtocolSrcNetworkPolicy.all @ ExecServerProtocolSrcProtocol.all @ ExecServerProtocolSrcRpc.all @ ShellCommandSrcBash.all @ ShellCommandSrcParseCommand.all @ ShellCommandSrcPowershell.all @ ShellCommandSrcShellDetect.all @ ShellCommandSrcShellSnapshot.all @ ShellCommandSrcShellSnapshotTests.all @ ShellCommandSrcCommandSafetyIsDangerousCommand.all @ ShellCommandSrcCommandSafetyMod.all @ ShellCommandSrcCommandSafetyPowershellParser.all @ ShellCommandSrcCommandSafetyPowershellTreeSitter.all @ ShellCommandSrcCommandSafetyWindowsDangerousCommands.all @ ExecpolicySrcAmend.all @ ExecpolicySrcSandboxMigration.all @ GitUtilsSrcApply.all @ GitUtilsSrcBaseline.all @ GitUtilsSrcBranch.all @ GitUtilsSrcDiffTests.all @ GitUtilsSrcFsmonitor.all @ GitUtilsSrcGitProcess.all @ GitUtilsSrcGitProcessTests.all @ GitUtilsSrcInfo.all @ GitUtilsSrcPlatform.all @ GitUtilsSrcStatus.all @ GitUtilsSrcStatusTests.all @ GitUtilsSrcWorktree.all @ GitUtilsSrcWorktreeTests.all @ GitUtilsSrcInfoRemotes.all @ GitUtilsSrcInfoRemotesTests.all
let total_predicates = total_predicates_of all_gates
