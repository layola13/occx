(* Completeness deepening round 72 (appserver line, dispatch
   round 71): blocked-arm re-audit plus the catalog list
   production-arm wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry against the source tree):
   - app-server-daemon backend windows_tests (4):
     backend/mod.rs gates [cfg(windows)] pub(crate) mod
     windows; the tests live under it transitively
     (windows.rs #[path = "windows_tests.rs"]).
   - app-server-daemon prepare_install_windows_tests (2):
     prepare_install.rs gates [cfg(windows)] mod windows
     (prepare_install_windows.rs, whose test module is
     prepare_install_windows_tests.rs); the junction test
     also carries its own cfg(windows), the publish-retry
     test none.
   - process_exec_processor_tests
     windows_terminal_reports_exit_before_closing_the_console
     (1): [cfg(windows)] on the test fn.
   - config_manager_service_tests managed-preferences (1):
     [cfg(target_os = "macos")] on the test fn and loader.
   - feedback_processor windows_sandbox_log_attachment (1):
     [cfg(target_os = "windows")] on test and helper.
   - suite/v2/windows_sandbox_setup
     setup_validates_permissions_before_provisioning (5 with
     test cases): [cfg(target_os = "windows")] on the test fn
     (#[cfg(target_os = "windows")] at line 115).
   All 14 are genuine native windows/macOS arms; none is
   convertible on this host and none is fake-converted.
   Rescan criteria stay registered per arm in the verdict
   registry (basis deepening66+67+68+69+70+71+72).

   Wiring layer: the catalog list arms (skills/list,
   hooks/list, plugin/{list,search,installed},
   app/{list,installed}, permissionProfile/list;
   request_processors/catalog_processor.rs,
   plugins/search.rs, apps_processor.rs over protocol
   v2/{plugin,plugin_search,apps,permissions}.rs) answered
   fail-open while their decision cores sat unwired:
   - permissionProfile/list ignored cursor/limit/cwd and
     always returned every profile with nextCursor null.
     Upstream paginates with the shared algebra: limit
     defaults to the total, clamped to at least 1 and at
     most the total; cursor parses as usize ("invalid
     cursor: {cursor}"), a start past the total rejects
     "cursor {start} exceeds total permission profiles
     {total}", nextCursor is the end offset only while a
     further row remains.  limit is Option<u32> at decode.
   - plugin/search answered empty success with no
     searchTerm at all; the field is required, scope is the
     global/workspace/personal enum, cwds are
     AbsolutePathBuf (a relative/tilde root rejects at
     decode, before the empty-term short-circuit), limit is
     Option<u32> clamped 1..=1000 with default 16, and a
     whitespace-only term trims to the empty response.
   - plugin/list and plugin/installed accepted relative
     cwds, unknown marketplaceKinds values and non-boolean
     forceRefetch; cwds decode as AbsolutePathBuf,
     marketplaceKinds as the five-kind enum.
   - app/list and app/installed accepted any threadId;
     upstream loads the named thread first (ThreadId parse,
     then "thread not found: {id}") before the apps feature
     gate, so an unknown thread rejects even when the gate
     would answer empty.  app/list cursor pagination
     ("invalid cursor", "cursor {start} exceeds total apps
     {total}") runs inside paginate_apps, after the
     apps_enabled_for_auth gate (Feature::Apps and ChatGPT
     backend auth): with the gate closed the empty response
     short-circuits before cursor parsing, and that order
     is preserved.  app/installed answers {apps: [...]},
     not the app/list {data, nextCursor} shape.
   - hooks/list ignored threadId entirely; upstream
     rejects threadId together with non-empty cwds
     ("specify either threadId or cwds"), parses the id,
     and rejects an unknown thread instead of fabricating
     an entry for the session cwd.
   - skills/list and hooks/list silently dropped non-string
     cwds entries and non-boolean forceReload; cwds are
     Vec<PathBuf> (relative allowed, unlike the plugin
     AbsolutePathBuf roots) and a wrong-typed field rejects
     at decode instead of falling back to the session cwd.
   Live marketplace/app/hook catalogs, config-layer
   resolution for permissionProfile cwd and remote plugin
   search stay behind these decisions.
   Overlap registered only: ococ has no app-server catalog
   list surface; no ococ code linked. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/catalog_processor.rs", 845);
    ("app-server/src/request_processors/plugins/search.rs", 354);
    ("app-server/src/request_processors/apps_processor.rs", 497);
    ("app-server-protocol/src/protocol/v2/plugin.rs", 1063);
    ("app-server-protocol/src/protocol/v2/plugin_search.rs", 47);
    ("app-server-protocol/src/protocol/v2/apps.rs", 271);
    ("app-server-protocol/src/protocol/v2/permissions.rs", 894);
  ]

(* ---- serde field decode decisions ----
   Option<T> fields accept absent and null; a plain field
   with #[serde(default)] (bool, Vec) accepts absent only,
   null rejects.  Wording follows the local decode-error
   convention of the earlier wiring rounds. *)

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let bool_default params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

(* Option<u32>: a JSON number token that is not a
   non-negative integer within u32 rejects at decode. *)
let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number token) ->
      let digits =
        token <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') token
      in
      let stripped =
        let rec strip i =
          if i < String.length token && token.[i] = '0' then
            strip (i + 1)
          else String.sub token i (String.length token - i)
        in
        if digits then strip 0 else token
      in
      if
        digits
        && (String.length stripped < 10
           || (String.length stripped = 10
              && stripped <= "4294967295"))
      then
        Ok
          (Some
             (if stripped = "" then 0 else int_of_string stripped))
      else Error (type_error name "u32")
  | Some _ -> Error (type_error name "u32")

let absolute_path_error =
  "Invalid request: AbsolutePathBuf deserialized without a base path"

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

let string_items name items =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | J.String value :: rest -> go (value :: acc) rest
    | _ :: _ -> Error (type_error name "a sequence of strings")
  in
  go [] items

(* Option<Vec<AbsolutePathBuf>> (plugin cwds): absent/null
   is None; one relative/tilde root rejects the whole set
   at decode (no deserialization base in the app-server). *)
let optional_absolute_paths params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) -> (
      match string_items name items with
      | Error _ as error -> error
      | Ok paths ->
          if List.for_all is_absolute_path paths then Ok (Some paths)
          else Error absolute_path_error)
  | Some _ -> Error (type_error name "a sequence of strings")

(* Option<Vec<String>> (installSuggestionPluginNames). *)
let optional_strings params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) -> (
      match string_items name items with
      | Error _ as error -> error
      | Ok values -> Ok (Some values))
  | Some _ -> Error (type_error name "a sequence of strings")

(* Vec<PathBuf> with #[serde(default)] (skills/hooks cwds):
   absent is the empty list (the caller substitutes the
   session cwd), relative paths are allowed, null and
   non-string entries reject. *)
let path_list_default params name =
  match J.find name params with
  | None -> Ok []
  | Some (J.Array items) -> string_items name items
  | Some _ -> Error (type_error name "a sequence of strings")

(* Option<enum>: unknown variant rejects at decode. *)
let optional_enum params name variants =
  match optional_string params name with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some value) ->
      if List.mem value variants then Ok (Some value)
      else
        Error
          (Printf.sprintf "unknown variant `%s` for `%s`" value name)

let optional_enum_list params name variants =
  match optional_strings params name with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some values) -> (
      match
        List.find_opt (fun value -> not (List.mem value variants)) values
      with
      | Some value ->
          Error
            (Printf.sprintf "unknown variant `%s` for `%s`" value name)
      | None -> Ok (Some values))

let plugin_search_scopes = [ "global"; "workspace"; "personal" ]

let plugin_marketplace_kinds =
  [
    "local";
    "vertical";
    "workspace-directory";
    "shared-with-me";
    "created-by-me-remote";
  ]

(* ---- shared cursor/limit pagination algebra ----
   catalog_processor permission_profile_list_response and
   apps_processor paginate_apps: cursor parses as usize
   (an optional leading '+' and leading zeros parse, an
   overflow past u64 rejects as an invalid cursor), the
   effective limit is the requested limit or the total,
   clamped to at least 1, and nextCursor is the end offset
   only while a further row remains.  Returns
   (start, end, next_cursor). *)
let parse_cursor cursor =
  let body =
    if String.length cursor > 0 && cursor.[0] = '+' then
      String.sub cursor 1 (String.length cursor - 1)
    else cursor
  in
  let digits =
    body <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') body
  in
  if not digits then None
  else
    let stripped =
      let rec strip i =
        if i < String.length body && body.[i] = '0' then strip (i + 1)
        else String.sub body i (String.length body - i)
      in
      strip 0
    in
    let normalized = if stripped = "" then "0" else stripped in
    if
      String.length normalized > 20
      || (String.length normalized = 20
         && normalized > "18446744073709551615")
    then None
    else Some normalized

let paginate ~noun ~total ~cursor ~limit =
  let start =
    match cursor with
    | None -> Ok "0"
    | Some cursor -> (
        match parse_cursor cursor with
        | Some normalized -> Ok normalized
        | None -> Error (Printf.sprintf "invalid cursor: %s" cursor))
  in
  match start with
  | Error _ as error -> error
  | Ok start_text ->
      let start_value = int_of_string_opt start_text in
      let exceeds =
        match start_value with
        | Some start -> start > total
        | None -> true
      in
      if exceeds then
        Error
          (Printf.sprintf "cursor %s exceeds total %s %d" start_text
             noun total)
      else
        let start = Option.value start_value ~default:0 in
        let effective_limit =
          min total (max 1 (Option.value limit ~default:total))
        in
        let end_ = min total (start + effective_limit) in
        let next_cursor =
          if end_ < total then Some (string_of_int end_) else None
        in
        Ok (start, end_, next_cursor)

(* plugin/search limit: default 16, clamped 1..=1000; a
   whitespace-only search term trims to the empty response
   before any catalog or config work. *)
let plugin_search_limit = function
  | None -> 16
  | Some limit -> max 1 (min 1000 limit)

let trim text =
  let len = String.length text in
  let start = ref 0 in
  while
    !start < len
    && (text.[!start] = ' ' || text.[!start] = '\t'
       || text.[!start] = '\n' || text.[!start] = '\r')
  do
    incr start
  done;
  let stop = ref len in
  while
    !stop > !start
    && (text.[!stop - 1] = ' ' || text.[!stop - 1] = '\t'
       || text.[!stop - 1] = '\n' || text.[!stop - 1] = '\r')
  do
    decr stop
  done;
  String.sub text !start (!stop - !start)

(* hooks/list mode decision: threadId and non-empty cwds
   together reject before the thread lookup. *)
let hooks_mode ~thread_id ~cwds =
  match thread_id with
  | Some _ when cwds <> [] ->
      Error "specify either threadId or cwds"
  | _ -> Ok ()

(* ThreadId display form for the lookup and the not-found
   wording: a parsed UUID prints hyphenated lowercase
   regardless of the input form (urn:uuid: prefix, simple
   32-hex, uppercase).  None when the input is not 32 hex
   digits once hyphens are removed; the caller reports the
   parse error wording. *)
let normalize_thread_id thread_id =
  let body =
    if
      String.length thread_id >= 9
      && String.sub thread_id 0 9 = "urn:uuid:"
    then String.sub thread_id 9 (String.length thread_id - 9)
    else thread_id
  in
  let hex =
    String.concat "" (String.split_on_char '-' body)
    |> String.lowercase_ascii
  in
  let is_hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  in
  if String.length hex = 32 && String.for_all is_hex hex then
    Some
      (Printf.sprintf "%s-%s-%s-%s-%s" (String.sub hex 0 8)
         (String.sub hex 8 4) (String.sub hex 12 4)
         (String.sub hex 16 4) (String.sub hex 20 12))
  else None
