(* Completeness deepening round 58 (2026-12-25):
   utils/{json-equality,json-to-toml,cached-str,
   head-tail-buffer,fuzzy-match,approval-presets,elapsed,
   cache,oss} execution本体, semantic 1:1 at 52baeae.
   Earlier rounds transcribed these crates as shaping over
   supplied state (Codex_json_cache_utilities verdicts/plans:
   the OSS ready plan, the in-runtime boolean, elapsed over
   a millisecond count); this module executes the layer that
   shaping left out — the json-equality span index driven
   step by step, cached-str interning/clone sharing,
   head-tail push_buffer merging, fuzzy fold/score
   execution, the BlockingLruCache runtime-flavor ladder
   (no runtime = no-op, current-thread = block_in_place
   panic, multi-thread = locked execution, get_or_init
   panicking outside a runtime), elapsed over a u64
   Duration millisecond count with the truncating i64 cast,
   and ensure_oss_provider_ready driven through host
   callbacks with upstream error-wrap order (the Ollama
   connect/version errors return through [?] before the
   outer setup_error wrap; only the final ensure_oss_ready
   error is wrapped, while the LM Studio base_url error is
   wrapped once).  Overlap registered only: shaping from
   Codex_json_cache_utilities, Codex_provider_info and
   Codex_local_providers_websocket; the config partition
   carries its own copy of several of these crates and is
   registered, not touched.  DEMO web_search/default tool
   supply and the permissions bridge are untouched.  ococ
   overlap unchanged. *)

module J = Codex_json
module C = Codex_json_cache_utilities
module Info = Codex_provider_info

let registry =
  [
    "json equality identical text short circuit";
    "json equality key order and formatting ignored";
    "json equality nested reorder after common prefix";
    "json equality decimal spellings equivalent";
    "json equality sign of zero kept";
    "json equality precision beyond f64 declined";
    "json equality huge exponent declined";
    "json equality repeated keys ambiguous declined";
    "json equality array order matters";
    "json equality depth limit identical subtree";
    "json equality depth limit differing leaf declined";
    "json equality span index flat container no entry";
    "json equality span index nested entries counted";
    "json to toml null empty string";
    "json to toml i64 preferred";
    "json to toml float spelling becomes float";
    "json to toml u64 above i64 rounds to float";
    "json to toml nested array and table";
    "cached str inline at seven bytes";
    "cached str interned above seven bytes";
    "cached str clone shares storage";
    "cached str wire transparent string";
    "cached str debug quoted escapes";
    "cached str debug non printable unicode escaped";
    "cached str ts name inline string";
    "head tail fills head then tail";
    "head tail omission marker rendering";
    "head tail zero budget drops everything";
    "head tail chunk larger than tail budget";
    "head tail push buffer preserves summary";
    "head tail push buffer full tail displaces";
    "fuzzy empty needle max score";
    "fuzzy ascii indices and prefix bonus";
    "fuzzy dotted capital i expansion indices";
    "fuzzy sharp s does not expand";
    "fuzzy sigma fold variants";
    "fuzzy fold for match normalization";
    "approval presets table order and wording";
    "approval profile for active builtin ids";
    "approval profile extends or unknown none";
    "elapsed subsecond millis";
    "elapsed seconds two decimals rounding";
    "elapsed duration u64 truncating i64 cast";
    "cache no runtime operations noop";
    "cache multi thread lru promotion eviction";
    "cache current thread block in place panic";
    "cache get or init outside runtime panic";
    "cache get or init evicted initializer reruns";
    "cache sha1 digest vector";
    "oss default model dispatch";
    "oss unknown provider noop provider untouched";
    "oss lmstudio base url error wrapped once";
    "oss lmstudio ensure error wrapped";
    "oss ollama base url error unwrapped kind kept";
    "oss ollama connect version errors unwrapped";
    "oss ollama ensure error wrapped";
  ]

let registry_count = List.length registry

(* ---------- utils/cache runtime-flavor execution ---------- *)

(* lock_if_runtime: Handle::try_current fails outside a
   runtime (None); inside one it calls block_in_place,
   which panics on a current-thread runtime and only
   executes on a multi-thread runtime. *)
type runtime_flavor = No_runtime | Current_thread | Multi_thread

exception Tokio_panic of string

let block_in_place_panic =
  "can call blocking only when running on the multi-threaded runtime"

let lock_if_runtime flavor =
  match flavor with
  | No_runtime -> None
  | Current_thread -> raise (Tokio_panic block_in_place_panic)
  | Multi_thread -> Some ()

(* get_or_init: the entry lookup is a no-op outside a
   runtime (a fresh OnceLock every call), then
   block_in_place panics there and on current-thread. *)
let get_or_init_exec flavor cache key value =
  match flavor with
  | No_runtime | Current_thread ->
      raise (Tokio_panic block_in_place_panic)
  | Multi_thread -> C.blc_get_or_init cache key value

(* ---------- utils/elapsed over Duration ---------- *)

(* format_duration: duration.as_millis() as i64 — the u64
   millisecond count truncates/wraps into i64 before the
   millisecond formatter runs. *)
let format_duration_u64_millis millis =
  if millis < 1000L then Printf.sprintf "%Ldms" millis
  else if millis < 60_000L then
    Printf.sprintf "%.2fs" (Int64.to_float millis /. 1000.0)
  else
    let minutes = Int64.div millis 60_000L in
    let seconds = Int64.div (Int64.rem millis 60_000L) 1000L in
    Printf.sprintf "%Ldm %02Lds" minutes seconds

(* ---------- utils/oss execution ---------- *)

type io_error = { io_kind : string; io_message : string }

type oss_host = {
  lmstudio_ensure :
    string option -> string -> (unit, io_error) result;
  ollama_connect : string -> (unit, io_error) result;
  ollama_ensure_responses : unit -> (unit, io_error) result;
  ollama_ensure : string option -> (unit, io_error) result;
}

let setup_error error =
  {
    io_kind = "other";
    io_message = "OSS setup failed: " ^ error.io_message;
  }

(* ensure_oss_provider_ready: base_url() is evaluated only
   inside the known-provider arms.  The LM Studio arm maps
   a base_url error through setup_error and returns through
   [?] (wrapped once, outer map_err not reached); its
   ensure error reaches the outer wrap.  The Ollama arm
   returns base_url/connect/version errors through [?]
   unwrapped with kind preserved; only the final
   ensure_oss_ready error reaches the outer wrap.  Unknown
   providers are Ok without touching the provider. *)
let ensure_oss_provider_ready_exec host ~provider_id ~provider_present
    ~provider_base_url ~model =
  let base_url () =
    if not provider_present then
      Error
        {
          io_kind = "not_found";
          io_message =
            Printf.sprintf "Built-in provider %s not found" provider_id;
        }
    else
      match provider_base_url with
      | Some url -> Ok url
      | None ->
          Error
            {
              io_kind = "invalid_data";
              io_message = "oss provider must have a base_url";
            }
  in
  if provider_id = Info.lmstudio_oss_provider_id then
    match base_url () with
    | Error e -> Error (setup_error e)
    | Ok url -> (
        match host.lmstudio_ensure model url with
        | Ok () -> Ok ()
        | Error e -> Error (setup_error e))
  else if provider_id = Info.ollama_oss_provider_id then
    match base_url () with
    | Error e -> Error e
    | Ok url -> (
        match host.ollama_connect url with
        | Error e -> Error e
        | Ok () -> (
            match host.ollama_ensure_responses () with
            | Error e -> Error e
            | Ok () -> (
                match host.ollama_ensure model with
                | Ok () -> Ok ()
                | Error e -> Error (setup_error e))))
  else Ok ()

let scripted_oss_host ?(lmstudio = Ok ()) ?(connect = Ok ())
    ?(responses = Ok ()) ?(ollama = Ok ()) () =
  let calls = ref [] in
  let host =
    {
      lmstudio_ensure =
        (fun model url ->
          calls := ("lmstudio", model, url) :: !calls;
          lmstudio);
      ollama_connect =
        (fun url ->
          calls := ("connect", None, url) :: !calls;
          connect);
      ollama_ensure_responses =
        (fun () ->
          calls := ("responses", None, "") :: !calls;
          responses);
      ollama_ensure =
        (fun model ->
          calls := ("ollama", model, "") :: !calls;
          ollama);
    }
  in
  (host, calls)

let production_agrees () =
  registry_count = 56
  && C.json_equivalent "{\"a\":1}" "{\"a\":1}"
  && C.json_equivalent "{ \"b\" : 2, \"a\" : 1 }" "{\"a\":1.0,\"b\":2}"
  && C.json_equivalent
       "{\"id\":1,\"a\":[{\"s\":\"x\",\"t\":[[]]},{}],\"b\":{\"\\u006b\":\"x\"},\"c\":null}"
       "{ \"id\":1.0,\"c\":null,\"b\":{\"k\":\"\\u0078\"},\"\\u0061\":[{\"t\":[ [] ],\"s\":\"x\"},{}] }"
  && C.json_equivalent "\"\\u0061\"" "\"a\""
  && C.json_equivalent "0.0120" "12e-3"
  && C.json_equivalent "100" "1e2"
  && not (C.json_equivalent "-0" "0")
  && not (C.json_equivalent "-0.0" "0")
  && not (C.json_equivalent "9007199254740993" "9007199254740992")
  && not (C.json_equivalent "[1.00000000000000001]" "[1]")
  && not (C.json_equivalent "10e9223372036854775807" "1")
  && not (C.json_equivalent "{\"a\":2,\"a\":1}" "{\"a\":1}")
  && not
       (C.json_equivalent "{\"a\":1,\"b\":0}"
          "{\"b\":0,\"\\u0061\":2,\"a\":1}")
  && not (C.json_equivalent "[2,1]" "[1,2]")
  && (let deep =
        String.make 1000 '[' ^ "0" ^ String.make 1000 ']'
      in
      C.json_equivalent ("[" ^ deep ^ "]") ("[ " ^ deep ^ "]")
      && not
           (C.json_equivalent deep
              (String.make 1000 '[' ^ "0.0" ^ String.make 1000 ']')))
  && C.je_index "[1,2]" = []
  && (match C.je_index "[[1],[2]]" with
      | [ outer ] -> outer.C.je_bytes = 9 && outer.C.je_entries = 1
      | _ -> false)
  && (match C.je_index "[[[1]]]" with
      | [ outer; inner ] ->
          outer.C.je_bytes = 7 && outer.C.je_entries = 2
          && inner.C.je_bytes = 5 && inner.C.je_entries = 1
      | _ -> false)
  && C.json_to_toml J.Null = C.Toml_string ""
  && C.json_to_toml (J.Bool false) = C.Toml_boolean false
  && C.json_to_toml (J.str "x") = C.Toml_string "x"
  && C.json_to_toml (J.int 123) = C.Toml_integer 123L
  && C.json_to_toml (J.Num "-0") = C.Toml_integer 0L
  && C.json_to_toml (J.Num "1e2") = C.Toml_float 100.0
  && C.json_to_toml (J.Num "1.25") = C.Toml_float 1.25
  && C.json_to_toml (J.Num "18446744073709551615")
     = C.Toml_float 18446744073709551616.0
  && C.json_to_toml
       (J.obj [ ("outer", J.obj [ ("inner", J.int 2) ]) ])
     = C.Toml_table [ ("outer", C.Toml_table [ ("inner", C.Toml_integer 2L) ]) ]
  && C.json_to_toml (J.arr [ J.Bool true; J.int 1 ])
     = C.Toml_array [ C.Toml_boolean true; C.Toml_integer 1L ]
  && C.cached_str_is_inline (C.cached_str_of_string "1234567")
  && not (C.cached_str_is_inline (C.cached_str_of_string "12345678"))
  && C.cached_str_is_inline (C.cached_str_of_string "\xc3\xa9")
  && (let text = C.cached_str_of_string "local message override" in
      C.cached_str_shares_storage text (C.cached_str_clone text)
      && C.cached_str_shares_storage text
           (C.cached_str_of_string "local message override")
      && C.cached_str_to_json text = J.str "local message override")
  && C.cached_str_debug (C.cached_str_of_string "a\x01b\"c")
     = "\"a\\u{1}b\\\"c\""
  && C.cached_str_debug (C.cached_str_of_string "a\xc2\x85b")
     = "\"a\\u{85}b\""
  && C.cached_str_debug (C.cached_str_of_string "a\xe2\x80\x8bb")
     = "\"a\\u{200b}b\""
  && C.cached_str_display (C.cached_str_of_string "xy") = "xy"
  && C.cached_str_compare
       (C.cached_str_of_string "abc")
       (C.cached_str_of_string "abd")
     < 0
  && C.cached_str_ts_name = "string" && C.cached_str_ts_inline = "string"
  && (let buf = C.head_tail_buffer_new 10 in
      C.htb_push_chunk buf "0123456789";
      C.htb_omitted_bytes buf = 0
      && (C.htb_push_chunk buf "ab";
          C.htb_to_bytes_with_omission_marker buf
          = "01234\n... 2 bytes omitted ...\n789ab"
          && C.htb_retained_bytes buf = 10
          && C.htb_total_bytes buf = 12))
  && (let buf = C.head_tail_buffer_new 0 in
      C.htb_push_chunk buf "abc";
      C.htb_retained_bytes buf = 0 && C.htb_omitted_bytes buf = 3
      && C.htb_to_bytes buf = "")
  && (let buf = C.head_tail_buffer_new 1 in
      C.htb_push_chunk buf "abc";
      C.htb_to_bytes buf = "c" && C.htb_omitted_bytes buf = 2)
  && (let buf = C.head_tail_buffer_new 10 in
      C.htb_push_chunk buf "0123456789";
      C.htb_push_chunk buf "ABCDEFGHIJK";
      C.htb_to_bytes buf = "01234GHIJK")
  && (let left = C.head_tail_buffer_new 10 in
      let right = C.head_tail_buffer_new 10 in
      C.htb_push_chunk left "0123456789ab";
      C.htb_push_chunk right "cdefghijkl";
      C.htb_push_buffer left right;
      let whole = C.head_tail_buffer_new 10 in
      C.htb_push_chunk whole "0123456789abcdefghijkl";
      C.htb_to_bytes left = C.htb_to_bytes whole
      && C.htb_omitted_bytes left = C.htb_omitted_bytes whole)
  && C.fuzzy_match "anything" "" = Some ([], Int32.max_int)
  && C.fuzzy_match "hello" "hl" = Some ([ 0; 2 ], -99l)
  && C.fuzzy_match "abc" "abc" = Some ([ 0; 1; 2 ], -100l)
  && C.fuzzy_match "a-b-c" "abc" = Some ([ 0; 2; 4 ], -98l)
  && C.fuzzy_match "\xc4\xb0stanbul" "is" = Some ([ 0; 1 ], -99l)
  && C.fuzzy_match "stra\xc3\x9fe" "strasse" = None
  && C.fuzzy_match "\xce\x9f\xce\xa3" "\xce\xbf\xcf\x82"
     = Some ([ 0; 1 ], -100l)
  && C.fuzzy_match "\xcf\x82" "\xcf\x83" = Some ([ 0 ], -100l)
  && C.fuzzy_match "\xc5\xbf" "s" = Some ([ 0 ], -100l)
  && C.fold_for_match "Foo\xc4\xb0" = "fooi\xcc\x87"
  && (match C.builtin_approval_presets () with
      | [ read_only; auto; full ] ->
          read_only.C.ap_id = "read-only"
          && read_only.C.ap_approval = C.On_request
          && read_only.C.ap_active_permission_profile.C.app_id
             = ":read-only"
          && auto.C.ap_id = "auto" && auto.C.ap_label = "Default"
          && full.C.ap_id = "full-access"
          && full.C.ap_approval = C.Never
          && full.C.ap_permission_profile = C.Profile_disabled
      | _ -> false)
  && C.builtin_permission_profile_for_active
       (C.active_permission_profile_new ":workspace")
     = Some C.Profile_workspace_write
  && C.builtin_permission_profile_for_active
       { C.app_id = ":workspace"; C.app_extends = Some ":read-only" }
     = None
  && C.builtin_permission_profile_for_active
       (C.active_permission_profile_new "custom")
     = None
  && C.format_elapsed_millis 0 = "0ms"
  && C.format_elapsed_millis 250 = "250ms"
  && C.format_elapsed_millis 1500 = "1.50s"
  && C.format_elapsed_millis 59999 = "60.00s"
  && C.format_elapsed_millis 75000 = "1m 15s"
  && C.format_elapsed_millis 60000 = "1m 00s"
  && C.format_elapsed_millis 3601000 = "60m 01s"
  && format_duration_u64_millis 1500L = "1.50s"
  && format_duration_u64_millis (-1L) = "-1ms"
  && lock_if_runtime No_runtime = None
  && lock_if_runtime Multi_thread = Some ()
  && (try
        ignore (lock_if_runtime Current_thread);
        false
      with Tokio_panic message -> message = block_in_place_panic)
  && (let cache = C.blocking_lru_cache_new ~in_runtime:false 2 in
      C.blc_insert cache "first" 1 = None
      && C.blc_get cache "first" = None
      && C.blc_get_or_insert_with cache "first" (fun () -> 2) = 2
      && C.blc_remove cache "first" = None
      && C.blc_blocking_lock cache = None)
  && (let cache = C.blocking_lru_cache_new ~in_runtime:true 2 in
      ignore (C.blc_insert cache "a" 1);
      ignore (C.blc_insert cache "b" 2);
      C.blc_get cache "a" = Some 1
      && (ignore (C.blc_insert cache "c" 3);
          C.blc_get cache "b" = None && C.blc_get cache "a" = Some 1))
  && (let cache = C.blocking_lru_cache_new ~in_runtime:false 2 in
      try
        ignore (get_or_init_exec No_runtime cache "k" (fun () -> 7));
        false
      with Tokio_panic _ -> true)
  && (let cache = C.blocking_lru_cache_new ~in_runtime:false 2 in
      try
        ignore (C.blc_get_or_init cache "k" (fun () -> 7));
        false
      with Failure message -> message = block_in_place_panic)
  && (let cache = C.blocking_lru_cache_new ~in_runtime:true 2 in
      get_or_init_exec Multi_thread cache "hot" (fun () -> 3) = 3
      && get_or_init_exec Multi_thread cache "hot" (fun () -> 9) = 3)
  && (let cache = C.blocking_lru_cache_new ~in_runtime:false 2 in
      C.blc_with_mut cache (fun inner ->
          ignore (C.lru_put inner "tmp" 3);
          C.lru_get inner "tmp")
      = Some 3
      && C.blc_get cache "tmp" = None)
  && C.sha1_digest "abc"
     = "\xa9\x99\x3e\x36\x47\x06\x81\x6a\xba\x3e\x25\x71\x78\x50\xc2\x6c\x9c\xd0\xd8\x9d"
  && C.get_default_model_for_oss_provider "lmstudio"
     = Some "openai/gpt-oss-20b"
  && C.get_default_model_for_oss_provider "ollama" = Some "gpt-oss:20b"
  && C.get_default_model_for_oss_provider "unknown-provider" = None
  && (let host, calls = scripted_oss_host () in
      ensure_oss_provider_ready_exec host ~provider_id:"other"
        ~provider_present:false ~provider_base_url:None ~model:None
      = Ok ()
      && !calls = [])
  && (let host, _ = scripted_oss_host () in
      ensure_oss_provider_ready_exec host ~provider_id:"lmstudio"
        ~provider_present:true ~provider_base_url:None ~model:None
      = Error
          {
            io_kind = "other";
            io_message = "OSS setup failed: oss provider must have a base_url";
          })
  && (let host, _ =
        scripted_oss_host
          ~lmstudio:
            (Error { io_kind = "other"; io_message = "load failed" })
          ()
      in
      ensure_oss_provider_ready_exec host ~provider_id:"lmstudio"
        ~provider_present:true
        ~provider_base_url:(Some "http://h/v1") ~model:None
      = Error
          {
            io_kind = "other";
            io_message = "OSS setup failed: load failed";
          })
  && (let host, _ = scripted_oss_host () in
      ensure_oss_provider_ready_exec host ~provider_id:"ollama"
        ~provider_present:true ~provider_base_url:None ~model:None
      = Error
          {
            io_kind = "invalid_data";
            io_message = "oss provider must have a base_url";
          })
  && (let host, calls =
        scripted_oss_host
          ~connect:
            (Error { io_kind = "other"; io_message = "connection error" })
          ()
      in
      ensure_oss_provider_ready_exec host ~provider_id:"ollama"
        ~provider_present:true
        ~provider_base_url:(Some "http://h") ~model:None
      = Error { io_kind = "other"; io_message = "connection error" }
      && List.length !calls = 1)
  && (let host, _ =
        scripted_oss_host
          ~responses:
            (Error
               {
                 io_kind = "other";
                 io_message = "version too old";
               })
          ()
      in
      ensure_oss_provider_ready_exec host ~provider_id:"ollama"
        ~provider_present:true
        ~provider_base_url:(Some "http://h") ~model:None
      = Error { io_kind = "other"; io_message = "version too old" })
  && (let host, calls =
        scripted_oss_host
          ~ollama:
            (Error { io_kind = "other"; io_message = "pull failed" })
          ()
      in
      ensure_oss_provider_ready_exec host ~provider_id:"ollama"
        ~provider_present:true
        ~provider_base_url:(Some "http://h") ~model:(Some "m")
      = Error
          {
            io_kind = "other";
            io_message = "OSS setup failed: pull failed";
          }
      && List.map (fun (name, _, _) -> name) (List.rev !calls)
         = [ "connect"; "responses"; "ollama" ])
