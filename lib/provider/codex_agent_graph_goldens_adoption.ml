(* Provider agent graph goldens adoption semantics.
   Goldens registry extension, root adoption trace, and the
   precision-corner checks for agent_graph/json_cache. Register only: no
   differential execution, no network/login/dialogue. *)
module J = Codex_json
module Agent_graph = Codex_agent_graph_model_ids
module Json_cache = Codex_json_cache_utilities

(* (crate, .rs files, lines, .snap files, test files),
   measured at 52baeae. Differing goldens never auto-accepted. *)
let goldens_registry_agent_graph =
  [ ("agent-graph-store", 5, 481, 0, 2);
    ("utils/model-facing-id", 4, 593, 0, 1);
    ("utils/json-equality", 2, 334, 0, 2);
    ("utils/json-to-toml", 1, 83, 0, 1);
    ("utils/cached-str", 1, 116, 0, 1);
    ("utils/head-tail-buffer", 2, 261, 0, 2);
    ("utils/fuzzy-match", 1, 177, 0, 1);
    ("utils/approval-presets", 1, 77, 0, 0);
    ("utils/elapsed", 1, 71, 0, 1);
    ("utils/cache", 3, 272, 0, 2);
    ("utils/oss", 1, 114, 0, 1) ]

let goldens_totals_agent_graph =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, s, _) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_agent_graph

let goldens_registry_r21_valid =
  goldens_totals_agent_graph = (22, 2579, 0)
  && List.for_all
       (fun (_, files, lines, snaps, tests) ->
         files > 0 && lines > 0 && snaps = 0 && tests <= files)
       goldens_registry_agent_graph

let root_adoption_r21_phases =
  [ "agent_graph_store_local";
    "model_facing_id_generator";
    "model_id_bindings";
    "json_equality_compare";
    "json_to_toml_convert";
    "cached_str_intern";
    "head_tail_buffer";
    "fuzzy_match_filter";
    "approval_presets_builtin";
    "elapsed_format";
    "blocking_lru_cache";
    "oss_provider_ready" ]

let root_trace_r21_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], extra :: _ -> Error ("unknown phase: " ^ extra)
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_r21_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_r21_phases phases

let precision_r21_checks =
  let open Agent_graph in
  let open Json_cache in
  [ ( "blake3 empty vector and xof prefix",
      Blake3.to_hex (Blake3.hash "")
      = "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262"
      && String.sub (Blake3.hash_xof "abc" 64) 0 32 = Blake3.hash "abc" );
    ( "edge status serde snake_case",
      edge_status_to_string Open = "open"
      && edge_status_of_string "closed" = Some Closed
      && edge_status_of_string "Open" = None
      && J.to_string (edge_status_to_json Closed) = "\"closed\"" );
    ( "agent graph error display",
      agent_graph_store_error_display (Invalid_request "x")
      = "invalid agent graph store request: x"
      && agent_graph_store_error_display (internal_error "y")
         = "agent graph store internal error: y" );
    ( "graph children order and status filter",
      let store = memory_agent_graph_store () in
      ignore
        (store.upsert_thread_spawn_edge ~parent:"p" ~child:"c2"
           ~status:Closed);
      ignore
        (store.upsert_thread_spawn_edge ~parent:"p" ~child:"c1"
           ~status:Open);
      store.list_thread_spawn_children ~parent:"p" ~status_filter:None
      = Ok [ "c1"; "c2" ]
      && store.list_thread_spawn_children ~parent:"p"
           ~status_filter:(Some Open)
         = Ok [ "c1" ] );
    ( "graph upsert replaces parent, set-status missing is noop",
      let store = memory_agent_graph_store () in
      ignore
        (store.upsert_thread_spawn_edge ~parent:"p1" ~child:"c"
           ~status:Open);
      ignore
        (store.upsert_thread_spawn_edge ~parent:"p2" ~child:"c"
           ~status:Closed);
      ignore (store.set_thread_spawn_edge_status ~child:"ghost" ~status:Open);
      store.list_thread_spawn_children ~parent:"p1" ~status_filter:None
      = Ok []
      && store.list_thread_spawn_children ~parent:"p2"
           ~status_filter:(Some Closed)
         = Ok [ "c" ] );
    ( "graph descendants breadth-first with per-edge filter",
      let store = memory_agent_graph_store () in
      let add parent child status =
        ignore (store.upsert_thread_spawn_edge ~parent ~child ~status)
      in
      add "root" "b" Open;
      add "root" "a" Open;
      add "a" "d" Open;
      add "b" "c" Closed;
      add "root" "e" Closed;
      add "e" "f" Closed;
      store.list_thread_spawn_descendants ~root:"root" ~status_filter:None
      = Ok [ "a"; "b"; "e"; "c"; "d"; "f" ]
      && store.list_thread_spawn_descendants ~root:"root"
           ~status_filter:(Some Open)
         = Ok [ "a"; "b"; "d" ]
      && store.list_thread_spawn_descendants ~root:"root"
           ~status_filter:(Some Closed)
         = Ok [ "e"; "f" ] );
    ( "graph sql plan binds",
      (ags_upsert_plan ~parent:"p" ~child:"c" ~status:Open).ags_binds
      = [ "p"; "c"; "open" ]
      && (ags_set_status_plan ~child:"c" ~status:Closed).ags_binds
         = [ "closed"; "c" ]
      && (ags_descendants_plan ~root:"r" ~status_filter:(Some Open)).ags_binds
         = [ "r"; "open"; "open" ]
      && (ags_children_plan ~parent:"p" ~status_filter:None).ags_binds
         = [ "p" ] );
    ( "model id digits padding groups of three",
      mf_padded_digits 0L = "000"
      && mf_padded_digits 7L = "007"
      && mf_padded_digits 1000L = "001000"
      && mf_padded_digits 999999L = "999999"
      && mf_padded_digits 1000000L = "001000000" );
    ( "model id first pool is a permutation of 0..999",
      let gen = mf_generator_new ~seed:42L ~salt:"environment" in
      let values =
        List.init 1000 (fun _ -> (mf_fetch_next gen).mf_value)
      in
      List.sort Int64.compare values
      = List.init 1000 Int64.of_int
      && mf_next_ordinal gen = 1000L );
    ( "model id second pool range and determinism",
      let gen = mf_generator_starting_at ~seed:42L ~salt:"env" ~next_ordinal:1000L in
      let id = mf_fetch_next gen in
      id.mf_ordinal = 1000L
      && Int64.unsigned_compare id.mf_value 1000L >= 0
      && Int64.unsigned_compare id.mf_value 999999L <= 0
      && (mf_fetch_next
            (mf_generator_starting_at ~seed:42L ~salt:"env"
               ~next_ordinal:1000L))
           .mf_value
         = id.mf_value );
    ( "model id snapshot restore and id_at",
      let gen = mf_generator_new ~seed:7L ~salt:"tool" in
      let first = mf_fetch_next gen in
      let state = mf_snapshot gen in
      mf_state_id_at state 0L = Ok first
      && (match mf_restore { state with mf_state_version = 2l } with
          | Error (Unsupported_version 2l) -> true
          | _ -> false)
      && (match mf_restore { state with mf_state_salt = "" } with
          | Error Invalid_salt -> true
          | _ -> false) );
    ( "model environment id parse canonical gate",
      model_environment_id_of_string "env731" = Ok 731L
      && model_environment_id_of_string "ENV731" = Ok 731L
      && Result.is_error (model_environment_id_of_string "env0731")
      && Result.is_error (model_environment_id_of_string "env+731")
      && Result.is_error (model_environment_id_of_string "env")
      && model_environment_id_display 731L = "env731" );
    ( "model id bindings assign lookup insertion order",
      let key1 = model_id_key_new ~kind:"env" (J.obj [ ("b", J.int 2); ("a", J.int 1) ]) in
      let key2 = model_id_key_new ~kind:"env" (J.obj [ ("a", J.int 1); ("b", J.int 2) ]) in
      key1.mik_key = key2.mik_key
      && model_id_key_lookup key1 [] = Ok None
      && (match model_id_key_get_or_assign key1 [] ~seed:(fun () -> 9L) with
          | Ok (id, maps) ->
              id.mf_ordinal = 0L
              && model_id_key_lookup key2 maps = Ok (Some id)
          | Error _ -> false) );
    ( "json equality key order and formatting",
      json_equivalent "{\"a\":1,\"b\":[1,2]}" "{ \"b\" : [ 1 , 2 ] , \"a\" : 1 }"
      && not (json_equivalent "[1,2]" "[2,1]")
      && json_equivalent "\"\\u0061\"" "\"a\"" );
    ( "json equality decimal parts keep zero sign",
      json_equivalent "0.0120" "12e-3"
      && json_equivalent "100" "1e2"
      && not (json_equivalent "-0" "0")
      && json_equivalent "-0.0" "-0e5"
      && not (json_equivalent "1e9999999999999999999" "1") );
    ( "json equality repeated keys decline ambiguity",
      not (json_equivalent "{\"a\":1,\"a\":2}" "{\"a\":2,\"a\":1}")
      && not
           (json_equivalent "{\"a\":1,\"b\":2,\"a\":3}"
              "{\"b\":2,\"a\":1,\"a\":3}")
      && json_equivalent "{\"a\":1,\"a\":2}" "{\"a\":1,\"a\":2}" );
    ( "json to toml null number object",
      json_to_toml J.Null = Toml_string ""
      && json_to_toml (J.Num "123") = Toml_integer 123L
      && json_to_toml (J.Num "1.25") = Toml_float 1.25
      && json_to_toml (J.obj [ ("outer", J.obj [ ("inner", J.int 2) ]) ])
         = Toml_table [ ("outer", Toml_table [ ("inner", Toml_integer 2L) ]) ] );
    ( "cached str inline and shared storage",
      let long = cached_str_of_string "local message override" in
      let decoded =
        match cached_str_of_json (J.str "local message override") with
        | Some s -> s
        | None -> cached_str_default
      in
      (not (cached_str_is_inline long))
      && cached_str_as_str long == cached_str_as_str decoded
      && cached_str_is_inline (cached_str_of_string "short")
      && J.to_string (cached_str_to_json long)
         = "\"local message override\"" );
    ( "head tail buffer cap and marker",
      let buf = head_tail_buffer_new 10 in
      htb_push_chunk buf "0123456789ABCDE";
      htb_to_bytes buf = "01234ABCDE"
      && htb_omitted_bytes buf = 5
      && htb_total_bytes buf = 15
      && htb_to_bytes_with_omission_marker buf
         = "01234\n... 5 bytes omitted ...\nABCDE" );
    ( "head tail push buffer preserves summary",
      let a = head_tail_buffer_new 10 in
      let b = head_tail_buffer_new 10 in
      htb_push_chunk a "0123456789";
      htb_push_chunk b "abcdefghij";
      htb_push_buffer a b;
      htb_to_bytes a = "01234fghij" && htb_omitted_bytes a = 10 );
    ( "fuzzy match scores and indices",
      fuzzy_match "hello" "hl" = Some ([ 0; 2 ], -99l)
      && fuzzy_match "abc" "abc" = Some ([ 0; 1; 2 ], -100l)
      && fuzzy_match "a-b-c" "abc" = Some ([ 0; 2; 4 ], -98l)
      && fuzzy_match "anything" "" = Some ([], Int32.max_int)
      && fuzzy_match "FooBar" "foO" = Some ([ 0; 1; 2 ], -100l) );
    ( "fuzzy match unicode fold corners",
      fuzzy_match "İstanbul" "is" = Some ([ 0; 1 ], -99l)
      && fuzzy_match "straße" "strasse" = None
      && fuzzy_match "ΟΣ" "ος" = Some ([ 0; 1 ], -100l)
      && fuzzy_match "ſ" "s" = Some ([ 0 ], -100l)
      && fold_for_match "Foo" = "foo" );
    ( "approval presets builtin table",
      let presets = builtin_approval_presets () in
      List.map (fun p -> p.ap_id) presets
      = [ "read-only"; "auto"; "full-access" ]
      && (List.nth presets 2).ap_approval = Never
      && builtin_permission_profile_for_active
           (active_permission_profile_new ":workspace")
         = Some Profile_workspace_write
      && builtin_permission_profile_for_active
           { app_id = ":workspace"; app_extends = Some ":read-only" }
         = None );
    ( "elapsed formatting boundaries",
      format_elapsed_millis 0 = "0ms"
      && format_elapsed_millis 250 = "250ms"
      && format_elapsed_millis 1500 = "1.50s"
      && format_elapsed_millis 59999 = "60.00s"
      && format_elapsed_millis 75000 = "1m 15s"
      && format_elapsed_millis 3601000 = "60m 01s" );
    ( "lru promotion eviction and previous value",
      let cache = blocking_lru_cache_new ~in_runtime:true 2 in
      ignore (blc_insert cache "a" 1);
      ignore (blc_insert cache "b" 2);
      ignore (blc_get cache "a");
      ignore (blc_insert cache "c" 3);
      blc_get cache "b" = None
      && blc_get cache "a" = Some 1
      && blc_insert cache "a" 10 = Some 1
      && blc_remove cache "a" = Some 10 );
    ( "cache outside runtime is a no-op",
      let cache = blocking_lru_cache_new ~in_runtime:false 2 in
      blc_get_or_insert_with cache "k" (fun () -> 5) = 5
      && blc_get cache "k" = None
      && blc_insert cache "k" 5 = None
      && blocking_lru_cache_try_with_capacity ~in_runtime:true 0 = None );
    ( "cache get_or_init shares entry",
      let cache = blocking_lru_cache_new ~in_runtime:true 4 in
      let calls = ref 0 in
      let init () =
        incr calls;
        7
      in
      blc_get_or_init cache "k" init = 7
      && blc_get_or_init cache "k" init = 7
      && !calls = 1
      && String.length (sha1_digest "abc") = 20 );
    ( "oss default models and ready plan asymmetry",
      get_default_model_for_oss_provider "lmstudio" <> None
      && get_default_model_for_oss_provider "unknown-provider" = None
      && (match
            ensure_oss_provider_ready_plan ~provider_id:"ollama"
              ~provider_present:true ~provider_base_url:None ~model:None
          with
          | Oss_ready_error { oss_kind = "invalid_data"; _ } -> true
          | _ -> false)
      && (match
            ensure_oss_provider_ready_plan ~provider_id:"lmstudio"
              ~provider_present:true ~provider_base_url:None ~model:None
          with
          | Oss_ready_error
              { oss_kind = "other";
                oss_message = "OSS setup failed: oss provider must have a base_url" } ->
              true
          | _ -> false)
      && ensure_oss_provider_ready_plan ~provider_id:"other"
           ~provider_present:false ~provider_base_url:None ~model:None
         = Oss_ready_noop ) ]

let precision_r21_count = List.length precision_r21_checks

let precision_r21_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_r21_checks
