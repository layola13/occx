(* Upstream unit-test assertion-semantics pins for the
   config-adjacent utils crates whose bodies live in this
   partition: utils/fuzzy-match (8 fns), utils/head-tail-buffer
   (6), utils/json-to-toml (6), utils/json-equality (6),
   utils/cached-str (2), utils/cache (4, incl. the
   initialization suite), utils/git-discovery (4),
   utils/sandbox-summary (6) and utils/sleep-inhibitor (4):
   46 cases, a separate series beside the 640-case registry
   and the features / home-keyring-secrets / path-crates
   series, same convention.  Input -> output/state/error
   semantics only; no upstream test code is transcribed.

   Lion four-class split of the 46:
   - pure semantic: fuzzy indices/scores, head/tail budgets,
     json-to-toml arms, json-equality equivalence and its
     declines, cached-str wire/inline/sharing, sandbox
     summary wording, sleep-inhibitor state/effects;
   - mock IO: git completed-discovery no-cache over a real
     temp directory through the production root finder;
   - state-machine arms run through the production models,
     not blocked: cache runtime gate (disabled without a
     runtime), get_or_init eviction interleaving, git probe
     sharing/cancellation/capacity, blocked-probe shutdown
     retention, saturated-instance independence;
   - blocked: 0.  Implementation detail: thread/runtime
     scheduling is pinned by the observable state outcomes
     upstream asserts (resident order, in-flight retention,
     shared results), not by timing.

   Negative probes ride inside the checks: sharp-s does not
   expand to ss, a zero budget drops everything, repeated
   JSON keys and signed zero decline equivalence, a disabled
   cache stores nothing, cancelling every git waiter frees
   no capacity, an extra-root-only write stays custom
   permissions, opaque subpath writes stay custom. *)

module Fuzzy = Codex_config.Codex_config_fuzzy_matching
module Buffer = Codex_config.Codex_config_capped_output_buffer
module Json = Codex_config.Codex_config_json_value_conversion
module Toml = Codex_config.Codex_toml
module Cache = Codex_config.Codex_config_blocking_lru_cache
module Git = Codex_config.Codex_config_git_root_discovery
module Summary = Codex_config.Codex_config_sandbox_summary
module Sleep = Codex_config.Codex_config_sleep_inhibition

let results : (string, bool) Hashtbl.t = Hashtbl.create 64

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let repeat n s =
  let buf = Stdlib.Buffer.create (n * String.length s) in
  for _ = 1 to n do
    Stdlib.Buffer.add_string buf s
  done;
  Stdlib.Buffer.contents buf

(* ---------- utils/fuzzy-match (8) ---------- *)

let () =
  check "ascii_basic_indices"
    (Fuzzy.fuzzy_match "hello" "hl" = Some ([ 0; 2 ], -99));
  check "unicode_dotted_i_istanbul_highlighting"
    (Fuzzy.fuzzy_match "İstanbul" "is" = Some ([ 0; 1 ], -99));
  check "unicode_german_sharp_s_casefold"
    (Fuzzy.fuzzy_match "straße" "strasse" = None);
  check "prefer_contiguous_match_over_spread"
    (Fuzzy.fuzzy_match "abc" "abc" = Some ([ 0; 1; 2 ], -100)
    && Fuzzy.fuzzy_match "a-b-c" "abc" = Some ([ 0; 2; 4 ], -98));
  check "start_of_string_bonus_applies"
    (Fuzzy.fuzzy_match "file_name" "file"
     = Some ([ 0; 1; 2; 3 ], -100)
    && Fuzzy.fuzzy_match "my_file_name" "file"
       = Some ([ 3; 4; 5; 6 ], 0));
  check "empty_needle_matches_with_max_score_and_no_indices"
    (Fuzzy.fuzzy_match "anything" "" = Some ([], Fuzzy.i32_max));
  check "case_insensitive_matching"
    (Fuzzy.fuzzy_match "FooBar" "foO" = Some ([ 0; 1; 2 ], -100)
    && Fuzzy.fuzzy_match "ΟΣ" "ΟΣ" = Some ([ 0; 1 ], -100)
    && Fuzzy.fuzzy_match "ΟΣ" "ος" = Some ([ 0; 1 ], -100)
    && Fuzzy.fuzzy_match "ος" "σ" = Some ([ 1 ], 0)
    && Fuzzy.fuzzy_match "ſ" "s" = Some ([ 0 ], -100));
  check "indices_are_deduped_for_multichar_lowercase_expansion"
    (Fuzzy.fuzzy_match "İ" "i̇" = Some ([ 0 ], -100))

(* ---------- utils/head-tail-buffer (6) ---------- *)

let () =
  let buf = Buffer.capped_buffer_default 10 in
  Buffer.push_chunk buf "0123456789";
  let before = Buffer.omitted_bytes buf in
  Buffer.push_chunk buf "ab";
  check "keeps_prefix_and_suffix_when_over_budget"
    (before = 0 && Buffer.omitted_bytes buf = 2
    && Buffer.buffer_to_bytes buf = "01234789ab"
    && Buffer.buffer_to_bytes_with_omission_marker buf
       = "01234\n... 2 bytes omitted ...\n789ab");
  let buf = Buffer.capped_buffer_default 0 in
  Buffer.push_chunk buf "abc";
  check "max_bytes_zero_drops_everything"
    (Buffer.retained_bytes buf = 0 && Buffer.omitted_bytes buf = 3
    && Buffer.buffer_to_bytes buf = "");
  let buf = Buffer.capped_buffer_default 1 in
  Buffer.push_chunk buf "abc";
  check "head_budget_zero_keeps_only_last_byte_in_tail"
    (Buffer.retained_bytes buf = 1 && Buffer.omitted_bytes buf = 2
    && Buffer.buffer_to_bytes buf = "c");
  let buf = Buffer.capped_buffer_default 10 in
  Buffer.push_chunk buf "0123456789";
  Buffer.push_chunk buf "ABCDEFGHIJK";
  check "chunk_larger_than_tail_budget_keeps_only_tail_end"
    (Buffer.buffer_to_bytes buf = "01234GHIJK"
    && Buffer.omitted_bytes buf > 0);
  let buf = Buffer.capped_buffer_default 10 in
  Buffer.push_chunk buf "01";
  Buffer.push_chunk buf "234";
  let head_only = Buffer.buffer_to_bytes buf in
  Buffer.push_chunk buf "567";
  Buffer.push_chunk buf "89";
  let full = Buffer.buffer_to_bytes buf in
  let omitted_full = Buffer.omitted_bytes buf in
  Buffer.push_chunk buf "a";
  check "fills_head_then_tail_across_multiple_chunks"
    (head_only = "01234" && full = "0123456789" && omitted_full = 0
    && Buffer.buffer_to_bytes buf = "012346789a"
    && Buffer.omitted_bytes buf = 1);
  let buf = Buffer.capped_buffer_default 10 in
  String.iter
    (fun byte ->
      Buffer.push_chunk buf "";
      Buffer.push_chunk buf (String.make 1 byte))
    "0123456789ab";
  check "empty_and_tiny_chunks_have_bounded_metadata"
    (Buffer.retained_bytes buf = 10 && Buffer.omitted_bytes buf = 2)

(* ---------- utils/json-to-toml (6) ---------- *)

let () =
  check "json_number_to_toml"
    (Json.json_to_toml (Json.Json_number "123") = Toml.Integer 123L);
  check "json_array_to_toml"
    (Json.json_to_toml
       (Json.Json_array [ Json.Json_bool true; Json.Json_number "1" ])
     = Toml.Array [ Toml.Boolean true; Toml.Integer 1L ]);
  check "json_bool_to_toml"
    (Json.json_to_toml (Json.Json_bool false) = Toml.Boolean false);
  check "json_float_to_toml"
    (Json.json_to_toml (Json.Json_number "1.25") = Toml.Float 1.25);
  check "json_null_to_toml"
    (Json.json_to_toml Json.Json_null = Toml.String "");
  check "json_object_nested"
    (Json.json_to_toml
       (Json.Json_object
          [ ("outer", Json.Json_object [ ("inner", Json.Json_number "2") ])
          ])
     = Toml.Table [ ("outer", Toml.Table [ ("inner", Toml.Integer 2L) ]) ])

(* ---------- utils/json-equality (6) ---------- *)

(* Upstream asserts symmetry inside its helper; keep it. *)
let equivalent left right =
  Json.json_equivalent left right && Json.json_equivalent right left

let not_equivalent left right =
  (not (Json.json_equivalent left right))
  && not (Json.json_equivalent right left)

let () =
  check
    "reordered_fields_can_skip_over_nested_or_flat_values_after_a_common_prefix"
    (equivalent
       "{\"id\":1,\"a\":[{\"s\":\"\\\\\\\"],{\",\"t\":[[]]},{}],\"b\":{\"\\u006b\":\"x\"},\"c\":null}"
       "{ \"id\":1.0,\"c\":null,\"b\":{\"k\":\"\\u0078\"},\"\\u0061\":[{\"t\":[ [] ],\"s\":\"\\\\\\\"],{\"},{}] }");
  let leaf = "[" ^ repeat 32768 "1," ^ "0]" in
  let left = repeat 60 "{\"first\":true,\"v\":" ^ leaf ^ repeat 60 "}" in
  let right =
    repeat 60 "{\"v\": " ^ leaf ^ repeat 60 ",\"first\":true}"
  in
  check "deeply_nested_objects_can_reorder_around_a_large_value_at_every_level"
    (equivalent left right);
  let deep = repeat 1000 "[" ^ "0" ^ repeat 1000 "]" in
  check "requires_identical_subtrees_at_the_recursion_limit"
    (equivalent ("[" ^ deep ^ "]") ("[ " ^ deep ^ "]")
    (* centre 0 becomes 0.0 beyond the recursion limit *)
    && not_equivalent deep
         (String.sub deep 0 1001 ^ ".0" ^ String.sub deep 1001 1000));
  check "different_values_and_repeated_keys_do_not_disappear"
    (List.for_all
       (fun (left, right) -> not_equivalent left right)
       [ ("9007199254740993", "9007199254740992");
         ("[1.00000000000000001]", "[1]");
         ("1.25000000000000001", "1.25");
         ("1e-500", "0");
         ("-0", "0");
         ("-0.0", "0");
         ("[-0e3]", "[0]");
         ("10e9223372036854775807", "1");
         ("-1.0", "1");
         ("\"1.0\"", "1");
         ("[2,1]", "[1,2]");
         ("[1]", "[1,2]");
         ("\"a b\"", "\"ab\"");
         ("{\"a\":2,\"a\":1}", "{\"a\":1}");
         ("{\"a\":1,\"b\":0}", "{\"b\":0,\"\\u0061\":2,\"a\":1}");
         ("{\"a\":1,\"b\":0}", "{\"b\":0,\"c\":1}");
         ("{\"a\":[],\"b\":{}}", "{\"b\":[],\"a\":{}}") ]);
  let rows = repeat 20000 "{\"a\":1,\"b\":2}," in
  let other_rows = repeat 20000 "{\"b\":2,\"a\":1}," in
  check "large_arrays_can_contain_reordered_objects_and_equivalent_decimals"
    (equivalent ("[" ^ rows ^ "1]") ("[" ^ other_rows ^ "1.0]"));
  let fields =
    List.init 1000 (fun i -> Printf.sprintf "\"k%d\":%d" i i)
  in
  check "wide_objects_can_match_with_reordered_fields"
    (equivalent
       ("{" ^ String.concat "," fields ^ "}")
       ("{" ^ String.concat ", " (List.rev fields) ^ "}"))

(* ---------- utils/cached-str (2) ---------- *)

let () =
  let text = Json.cached_str_of_string "local message override" in
  let wire = "\"" ^ Json.cached_str_serialize text ^ "\"" in
  let decoded = Json.cached_str_deserialize "local message override" in
  let cloned = Json.cached_str_clone text in
  check "long_strings_share_storage_across_roundtrips_and_clones"
    (wire = "\"local message override\""
    && Json.cached_str_as_str text == Json.cached_str_as_str decoded
    && Json.cached_str_as_str text == Json.cached_str_as_str cloned);
  let short = Json.cached_str_deserialize "é" in
  check "short_text_borrows_without_allocation"
    (Json.cached_str_is_inline short
    && Json.cached_str_as_cow short = "é"
    && Json.cached_str_as_cow short == Json.cached_str_as_str short)

(* ---------- utils/cache (4) ---------- *)

let () =
  let cache = Cache.blocking_lru_new 2 in
  let miss = Cache.blocking_get cache "first" in
  ignore (Cache.blocking_insert cache "first" 1);
  check "stores_and_retrieves_values"
    (miss = None && Cache.blocking_get cache "first" = Some 1);
  let cache = Cache.blocking_lru_new 2 in
  ignore (Cache.blocking_insert cache "a" 1);
  ignore (Cache.blocking_insert cache "b" 2);
  let promoted = Cache.blocking_get cache "a" in
  ignore (Cache.blocking_insert cache "c" 3);
  check "evicts_least_recently_used"
    (promoted = Some 1 && Cache.blocking_get cache "b" = None
    && Cache.blocking_get cache "a" = Some 1
    && Cache.blocking_get cache "c" = Some 3);
  let cache = Cache.blocking_lru_with_runtime 2 false in
  ignore (Cache.blocking_insert cache "first" 1);
  let get_after_insert = Cache.blocking_get cache "first" in
  let computed =
    Cache.blocking_get_or_insert_with cache "first" (fun () -> 2)
  in
  let get_after_compute = Cache.blocking_get cache "first" in
  let removed = Cache.blocking_remove cache "first" in
  Cache.blocking_clear cache;
  let with_mut_result =
    Cache.blocking_with_mut cache (fun inner ->
        ignore (Cache.lru_put inner "tmp" 3);
        Cache.lru_get inner "tmp")
  in
  check "disabled_without_runtime"
    (get_after_insert = None && computed = 2 && get_after_compute = None
    && removed = None && with_mut_result = Some 3
    && Cache.blocking_get cache "tmp" = None
    && Cache.blocking_lock cache = None);
  (* Initialization interleaving, driven through the public
     cell operations: a busy cell is resident but unset while
     other keys read/initialize and evict it; a fresh cell
     then initializes for the same key and the evicted
     initializer still completes with its own value. *)
  let cache = Cache.blocking_lru_new 2 in
  let hot = Cache.blocking_get_or_init cache "hot" (fun () -> 3) in
  let busy_cell =
    Cache.blocking_get_or_insert_with cache "busy" (fun () ->
        Cache.once_cell_new ())
  in
  let busy_unset = Cache.once_cell_get busy_cell in
  let hot_again =
    Cache.blocking_get_or_init cache "hot" (fun () -> -1)
  in
  let other = Cache.blocking_get_or_init cache "other" (fun () -> 5) in
  let busy_evicted = Cache.blocking_get cache "busy" in
  let busy_second =
    Cache.blocking_get_or_init cache "busy" (fun () -> 7)
  in
  let busy_first = Cache.once_cell_get_or_init busy_cell (fun () -> 7) in
  let resident =
    Cache.blocking_with_mut cache (fun inner ->
        List.map
          (fun (key, cell) -> (key, Cache.once_cell_get cell))
          (Cache.lru_iter inner))
  in
  check "initialization_keeps_other_keys_available_through_eviction"
    (hot = 3 && busy_unset = None && hot_again = 3 && other = 5
    && busy_evicted = None && busy_second = 7 && busy_first = 7
    && resident = [ ("busy", Some 7); ("other", Some 5) ])

(* ---------- utils/git-discovery (4) ---------- *)

let started_probe = function
  | Git.Discover_started probe -> Some probe
  | Git.Discover_joined _ | Git.Discover_wait_for_capacity -> None

let joined_probe = function
  | Git.Discover_joined probe -> Some probe
  | Git.Discover_started _ | Git.Discover_wait_for_capacity -> None

let waits = function
  | Git.Discover_wait_for_capacity -> true
  | Git.Discover_started _ | Git.Discover_joined _ -> false

let () =
  let discovery = Git.git_root_discovery_new ~capacity:2 () in
  let first = started_probe (Git.discover_step discovery "/ws/first") in
  let duplicate = joined_probe (Git.discover_step discovery "/ws/first") in
  let second = started_probe (Git.discover_step discovery "/ws/second") in
  let shared =
    match (first, duplicate, second) with
    | Some f, Some d, Some s -> f == d && f != s
    | _ -> false
  in
  (* Cancelling every waiter of the first probe frees no
     capacity while its worker is blocked. *)
  Option.iter Git.discover_cancel first;
  Option.iter Git.discover_cancel duplicate;
  let third_waits = waits (Git.discover_step discovery "/ws/third") in
  let cancelled_waits =
    waits (Git.discover_step discovery "/ws/first/cancelled")
  in
  let no_new_probe =
    Git.in_flight_cwds discovery = [ "/ws/first"; "/ws/second" ]
  in
  (* The same directory still joins its probe at full capacity. *)
  let retry = joined_probe (Git.discover_step discovery "/ws/first") in
  let follower = joined_probe (Git.discover_step discovery "/ws/first") in
  let rejoined =
    match (first, retry, follower) with
    | Some f, Some r, Some fo -> f == r && f == fo
    | _ -> false
  in
  Option.iter
    (fun probe -> Git.probe_complete discovery probe (Some "/ws/first"))
    first;
  Option.iter
    (fun probe -> Git.probe_complete discovery probe (Some "/ws/second"))
    second;
  let third = started_probe (Git.discover_step discovery "/ws/third") in
  Option.iter
    (fun probe -> Git.probe_complete discovery probe (Some "/ws/third"))
    third;
  let results_ok =
    Option.map Git.probe_await retry = Some (Some (Some "/ws/first"))
    && Option.map Git.probe_await follower = Some (Some (Some "/ws/first"))
    && Option.map Git.probe_await second = Some (Some (Some "/ws/second"))
    && Option.map Git.probe_await third = Some (Some (Some "/ws/third"))
    && Git.in_flight_count discovery = 0
  in
  check "root_discovery_shares_probes_across_callers_and_cancellation"
    (shared && third_waits && cancelled_waits && no_new_probe && rejoined
    && results_ok)

let temp_dir () =
  let dir = Filename.temp_file "occx-config-utils-" "" in
  Unix.unlink dir;
  Unix.mkdir dir 0o700;
  Unix.realpath dir

let real_git_facts =
  { Git.is_dir =
      (fun path ->
        match Unix.stat path with
        | st -> st.Unix.st_kind = Unix.S_DIR
        | exception Unix.Unix_error _ -> false);
    path_exists = Sys.file_exists;
    dot_git_is_dir =
      (fun path ->
        match Unix.stat path with
        | st -> st.Unix.st_kind = Unix.S_DIR
        | exception Unix.Unix_error _ -> false) }

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents)

let () =
  let cwd = temp_dir () in
  let discovery = Git.git_root_discovery_new ~capacity:1 () in
  let find_root = Git.get_git_repo_root real_git_facts in
  let before = Git.discover_with_finder discovery find_root cwd in
  Unix.mkdir (cwd ^ "/.git") 0o700;
  write_file (cwd ^ "/.git/HEAD") "ref: refs/heads/main\n";
  let during = Git.discover_with_finder discovery find_root cwd in
  Unix.unlink (cwd ^ "/.git/HEAD");
  Unix.rmdir (cwd ^ "/.git");
  let after = Git.discover_with_finder discovery find_root cwd in
  Unix.rmdir cwd;
  check "completed_root_discoveries_are_not_cached"
    (before = `Completed None && during = `Completed (Some cwd)
    && after = `Completed None);
  let cwd = temp_dir () in
  let saturated = Git.git_root_discovery_new ~capacity:1 () in
  let blocked = started_probe (Git.discover_step saturated cwd) in
  let available = Git.git_root_discovery_default () in
  let independent =
    Git.discover_with_finder available
      (Git.get_git_repo_root real_git_facts)
      cwd
  in
  Option.iter
    (fun probe -> Git.probe_complete saturated probe (Some cwd))
    blocked;
  let blocked_result = Option.map Git.probe_await blocked in
  Unix.rmdir cwd;
  check "saturated_discovery_does_not_block_other_instances"
    (blocked <> None && independent = `Completed None
    && blocked_result = Some (Some (Some cwd)));
  (* A blocked probe is retained through waiter cancellation:
     dropping the waiter (runtime shutdown upstream) neither
     waits for nor removes the outstanding entry. *)
  let discovery = Git.git_root_discovery_new ~capacity:1 () in
  let probe = started_probe (Git.discover_step discovery "/ws") in
  Option.iter Git.discover_cancel probe;
  let outstanding = Git.in_flight_count discovery in
  Option.iter
    (fun p -> Git.probe_complete discovery p (Some "/ws"))
    probe;
  check "blocked_root_discovery_does_not_delay_runtime_shutdown"
    (outstanding = 1 && Git.in_flight_count discovery = 0
    && Option.map Git.probe_await probe = Some (Some (Some "/ws")))

(* ---------- utils/sandbox-summary (6) ---------- *)

let facts ?(full_disk = false) ?(opaque = false)
    ?(convention = Some Summary.Convention_posix)
    ?(native = fun path -> path) writable =
  { Summary.has_full_disk_write_access = full_disk;
    can_write_path = (fun path -> List.mem path writable);
    cwd_is_opaque = opaque;
    cwd_convention = convention;
    inferred_native_path_string = native }

let () =
  check "summarizes_external_sandbox_without_network_access_suffix"
    (Summary.summarize_permission_profile (facts [])
       (Summary.Profile_external Summary.Network_restricted)
       "/repo" [ "/repo" ]
     = "external-sandbox");
  check "summarizes_read_only_with_enabled_network"
    (Summary.summarize_permission_profile (facts [])
       (Summary.read_only_profile Summary.Network_enabled)
       "/repo" [ "/repo" ]
     = "read-only (network access enabled)");
  let profile =
    Summary.workspace_write_profile ~exclude_tmpdir_env_var:true
      ~exclude_slash_tmp:true Summary.Network_enabled
  in
  let cwd = "/repo/workdir" in
  let roots = [ cwd; "/repo" ] in
  check "workspace_write_summary_still_includes_network_access"
    (Summary.summarize_permission_profile (facts roots) profile cwd roots
     = "workspace-write [workdir, /repo] (network access enabled)"
    && Summary.summarize_permission_profile_category (facts roots) profile
         cwd roots
       = "workspace-write (network access enabled)");
  let cwd = "/repo" in
  let extra_root = "/repo-extra" in
  let hidden_root = "/Users/test/.codex/memories" in
  let entry path access = Summary.sandbox_entry path access in
  let profile =
    Summary.managed_profile
      [ entry (Summary.Path_special Summary.Special_root) Summary.Access_read;
        entry
          (Summary.Path_special (Summary.Special_project_roots None))
          Summary.Access_write;
        entry (Summary.Path_special Summary.Special_slash_tmp)
          Summary.Access_write;
        entry (Summary.Path_special Summary.Special_tmpdir)
          Summary.Access_write;
        entry (Summary.Path_concrete hidden_root) Summary.Access_write ]
      Summary.Network_restricted
  in
  check
    "permission_profile_summary_uses_runtime_workspace_roots_and_hides_internal_writes"
    (Summary.summarize_permission_profile
       (facts [ cwd; extra_root; hidden_root ])
       profile cwd [ cwd; extra_root ]
     = "workspace-write [workdir, /tmp, $TMPDIR, /repo-extra]");
  let executor_cases =
    [ ("file:///workspace/repo", "file:///workspace/shared%20files",
       "/workspace/shared files",
       "workspace-write [workdir, /workspace/shared files]");
      ("file:///C:/workspace/repo", "file:///C:/workspace/shared%20files",
       "C:\\workspace\\shared files",
       "workspace-write [workdir, C:\\workspace\\shared files]");
      ("file://server/share/repo", "file://server/share/shared%20files",
       "\\\\server\\share\\shared files",
       "workspace-write [workdir, \\\\server\\share\\shared files]");
      ("file:///C:/repo", "file:///C:/REPO", "C:\\REPO",
       "workspace-write [workdir, C:\\REPO]") ]
  in
  check "permission_profile_summary_preserves_executor_workspace_paths"
    (List.for_all
       (fun (cwd, extra_root, native_extra, expected) ->
         let roots = [ cwd; extra_root ] in
         let profile =
           Summary.workspace_write_profile ~exclude_tmpdir_env_var:true
             ~exclude_slash_tmp:true Summary.Network_restricted
         in
         let case_facts =
           facts
             ~native:(fun path ->
               if path = extra_root then native_extra else path)
             roots
         in
         let extra_only =
           Summary.managed_profile
             [ entry (Summary.Path_concrete extra_root)
                 Summary.Access_write ]
             Summary.Network_restricted
         in
         Summary.summarize_permission_profile case_facts profile cwd roots
         = expected
         && Summary.summarize_permission_profile_category case_facts profile
              cwd roots
            = "workspace-write"
         && Summary.summarize_permission_profile case_facts extra_only cwd
              roots
            = "custom permissions"
         && Summary.summarize_permission_profile_category case_facts
              extra_only cwd roots
            = "custom permissions")
       executor_cases);
  check "permission_profile_summary_keeps_opaque_workspace_subpath_writes_custom"
    (List.for_all
       (fun subpath ->
         let profile =
           Summary.managed_profile
             [ entry
                 (Summary.Path_special
                    (Summary.Special_project_roots (Some subpath)))
                 Summary.Access_write ]
             Summary.Network_restricted
         in
         Summary.summarize_permission_profile
           (facts ~opaque:true [])
           profile "/C:/repo" [ "/C:/repo" ]
         = "custom permissions")
       [ "src"; ""; "." ])

(* ---------- utils/sleep-inhibitor (4) ---------- *)

let () =
  let inhibitor = Sleep.sleep_inhibitor_new true in
  let acquired = Sleep.set_turn_running inhibitor true in
  let running = Sleep.is_turn_running inhibitor in
  let released = Sleep.set_turn_running inhibitor false in
  check "sleep_inhibitor_toggles_without_panicking"
    (acquired = Sleep.Effect_acquire && running
    && released = Sleep.Effect_release
    && not (Sleep.is_turn_running inhibitor));
  let inhibitor = Sleep.sleep_inhibitor_new false in
  let first = Sleep.set_turn_running inhibitor true in
  let running = Sleep.is_turn_running inhibitor in
  let second = Sleep.set_turn_running inhibitor false in
  check "sleep_inhibitor_disabled_does_not_panic"
    (first = Sleep.Effect_release && running
    && second = Sleep.Effect_release
    && not (Sleep.is_turn_running inhibitor));
  let inhibitor = Sleep.sleep_inhibitor_new true in
  (* sequential lets: OCaml list-literal evaluation order is
     unspecified, upstream calls are ordered *)
  let e1 = Sleep.set_turn_running inhibitor true in
  let e2 = Sleep.set_turn_running inhibitor true in
  let e3 = Sleep.set_turn_running inhibitor true in
  let e4 = Sleep.set_turn_running inhibitor false in
  let effects = [ e1; e2; e3; e4 ] in
  check "sleep_inhibitor_multiple_true_calls_are_idempotent"
    (effects
     = [ Sleep.Effect_acquire; Sleep.Effect_acquire;
         Sleep.Effect_acquire; Sleep.Effect_release ]
    && not (Sleep.is_turn_running inhibitor));
  let inhibitor = Sleep.sleep_inhibitor_new true in
  let e1 = Sleep.set_turn_running inhibitor true in
  let e2 = Sleep.set_turn_running inhibitor false in
  let e3 = Sleep.set_turn_running inhibitor true in
  let e4 = Sleep.set_turn_running inhibitor false in
  let effects = [ e1; e2; e3; e4 ] in
  check "sleep_inhibitor_can_toggle_multiple_times"
    (effects
     = [ Sleep.Effect_acquire; Sleep.Effect_release;
         Sleep.Effect_acquire; Sleep.Effect_release ]
    && not (Sleep.is_turn_running inhibitor))

(* ---------- registry ---------- *)

let registry =
  [ "ascii_basic_indices";
    "unicode_dotted_i_istanbul_highlighting";
    "unicode_german_sharp_s_casefold";
    "prefer_contiguous_match_over_spread";
    "start_of_string_bonus_applies";
    "empty_needle_matches_with_max_score_and_no_indices";
    "case_insensitive_matching";
    "indices_are_deduped_for_multichar_lowercase_expansion";
    "keeps_prefix_and_suffix_when_over_budget";
    "max_bytes_zero_drops_everything";
    "head_budget_zero_keeps_only_last_byte_in_tail";
    "chunk_larger_than_tail_budget_keeps_only_tail_end";
    "fills_head_then_tail_across_multiple_chunks";
    "empty_and_tiny_chunks_have_bounded_metadata";
    "json_number_to_toml";
    "json_array_to_toml";
    "json_bool_to_toml";
    "json_float_to_toml";
    "json_null_to_toml";
    "json_object_nested";
    "reordered_fields_can_skip_over_nested_or_flat_values_after_a_common_prefix";
    "deeply_nested_objects_can_reorder_around_a_large_value_at_every_level";
    "requires_identical_subtrees_at_the_recursion_limit";
    "different_values_and_repeated_keys_do_not_disappear";
    "large_arrays_can_contain_reordered_objects_and_equivalent_decimals";
    "wide_objects_can_match_with_reordered_fields";
    "long_strings_share_storage_across_roundtrips_and_clones";
    "short_text_borrows_without_allocation";
    "stores_and_retrieves_values";
    "evicts_least_recently_used";
    "disabled_without_runtime";
    "initialization_keeps_other_keys_available_through_eviction";
    "root_discovery_shares_probes_across_callers_and_cancellation";
    "completed_root_discoveries_are_not_cached";
    "saturated_discovery_does_not_block_other_instances";
    "blocked_root_discovery_does_not_delay_runtime_shutdown";
    "summarizes_external_sandbox_without_network_access_suffix";
    "summarizes_read_only_with_enabled_network";
    "workspace_write_summary_still_includes_network_access";
    "permission_profile_summary_uses_runtime_workspace_roots_and_hides_internal_writes";
    "permission_profile_summary_preserves_executor_workspace_paths";
    "permission_profile_summary_keeps_opaque_workspace_subpath_writes_custom";
    "sleep_inhibitor_toggles_without_panicking";
    "sleep_inhibitor_disabled_does_not_panic";
    "sleep_inhibitor_multiple_true_calls_are_idempotent";
    "sleep_inhibitor_can_toggle_multiple_times" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d utils unit cases registered; %d checks executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
