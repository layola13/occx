(* Unit-test transcription round 17 (appserver line):
   duplicate JSON object keys in request params, semantic
   1:1 from upstream app-server-protocol/src/rpc.rs
   (JSONRPCRequest.params is Option<serde_json::Value>),
   app-server-transport/src/transport/mod.rs
   (parse_incoming_message is serde_json::from_str into
   JSONRPCMessage, so params materializes as a Value
   before any typed decode), protocol/common.rs
   (ClientRequest::try_from inserts that Value into a Map
   and serde_json::from_value decodes the typed params
   from it) and serde_json's Map itself (the app-server
   dependency enables no preserve_order feature, so the
   map is a BTreeMap: inserting an existing key replaces
   its value).  Consequence: in every params object, at
   every nesting level, a duplicated key keeps the LAST
   value and the earlier value never reaches typed
   decode, guards or side effects.  A malformed first
   value shadowed by a valid last value is accepted; a
   valid first value shadowed by a malformed last value
   rejects at decode before any write/execution.  The
   same Value rule covers free-form fields (config edit
   value, tool arguments, injected items), map fields
   (enablement, env) and client result values.

   Deviation cluster this round closes: the occx JSON
   parser kept every member and J.find returned the
   FIRST, while the typed params decode rejected a
   duplicated known struct field outright.  So a
   malformed-first/valid-last params object rejected
   where upstream executes, and inside free-form/map
   values the first value silently won where upstream
   persists/applies the last (config value, enablement
   entry).  Fixed by normalizing parsed objects to
   last-value-wins in codex_json (the Value birthplace),
   before params decode, guard order and side effects;
   the decision below is the same normalization for
   already-constructed values.

   Lion four-class: pure semantic = the normalize
   decision below (recursive, arrays keep order and
   duplicates, object keys unique with last value);
   mock IO = in-process dispatch probes in
   codex_selftest.ml (thread/name/set, fs/writeFile,
   config/value/write and experimentalFeature/
   enablement/set duplicate arms in both orders, with
   rename/file/config/enablement side effects checked
   after a rejection); blocked = the live backends
   behind those arms and the 14 native census arms
   (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail = the
   surviving key keeps its first-occurrence position
   instead of BTreeMap sorted order (value semantics
   identical, iteration order approximated), and
   duplicate envelope struct fields (id/method/params)
   still collapse last-wins where upstream's untagged
   struct decode would fall through/drop the message;
   that envelope arm is registered, not fake-fixed.
   ococ overlap: ococ lib/json.ml object accessors are
   the shape reference only; registered, not linked. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/rpc.rs";
    "app-server-transport/src/transport/mod.rs";
    "app-server-protocol/src/protocol/common.rs";
    "serde_json::Value (Map insert replaces)";
  ]

(* serde_json::Value object normalization: every object
   in the tree keeps one entry per key, the last value
   wins; arrays and scalars pass through structurally. *)
let rec normalize_value = function
  | J.Object fields ->
      let rec go acc = function
        | [] -> List.rev acc
        | (key, value) :: rest ->
            let value = normalize_value value in
            if List.mem_assoc key acc then
              go
                (List.map
                   (fun (k, v) -> if k = key then (k, value) else (k, v))
                   acc)
                rest
            else go ((key, value) :: acc) rest
      in
      J.Object (go [] fields)
  | J.Array items -> J.Array (List.map normalize_value items)
  | scalar -> scalar

(* The value typed decode would see for [key] after
   normalization: the last occurrence, never the first. *)
let effective_field key json =
  J.find key (normalize_value json)
