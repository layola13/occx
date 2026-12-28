(* Protocol round 20, part 4: history heartbeat.rs +
   compaction_checkpoint.rs live bodies (T2 protocol,
   2026-12-23; transcription only, hard rule until
   2026-12-24 07:36 CST).

   Upstream: codex-rs/history/src/heartbeat.rs
   (UserInputOrigin, Heartbeat envelope parse with its
   size/charset bounds) and compaction_checkpoint.rs
   (latest/from_item/is_usable/is_compatible_with).
   Earlier rounds named both files in census tables;
   the bodies were unnamed in this track (round-20
   pub-fn census). Constants and envelope wording
   verbatim (copy-first).

   Representation: ResponseItem wire JSON (Codex_json).
   Unknown origins, extra content, oversized inputs and
   unfamiliar wrappers stay unchanged (decline).

   Reuse (iron rule): Codex_json (ococ lib/json.ml
   shape); ococ has no heartbeat/checkpoint code with
   codex semantics; no dune dependency on the ococ
   library. *)

module J = Codex_json

let heartbeat_content_kind = "user.heartbeat"

(* ---------- UserInputOrigin ---------- *)

type user_input_origin = Origin_user | Origin_heartbeat

let user_input_origin_default = Origin_user

let user_input_origin_to_wire = function
  | Origin_user -> "user"
  | Origin_heartbeat -> "heartbeat"

let user_input_origin_of_wire = function
  | "heartbeat" -> Origin_heartbeat
  | _ -> Origin_user

let user_input_origin_from_turn_trigger = function
  | Some "automation_heartbeat_scheduled" -> Origin_heartbeat
  | _ -> Origin_user

(* from_message: user-role message whose passthrough
   metadata content_item_kinds is exactly
   [HEARTBEAT_CONTENT_KIND]. Kinds serialize as strings
   (ContentItemKind newtype). *)
let user_input_origin_from_message item =
  if
    J.opt_string item "type" = Some "message"
    && J.opt_string item "role" = Some "user"
  then
    match
      J.find "internal_chat_message_metadata_passthrough" item
    with
    | Some metadata -> (
        match J.find "content_item_kinds" metadata with
        | Some (J.Array [ J.String kind ])
          when kind = heartbeat_content_kind ->
            Origin_heartbeat
        | _ -> Origin_user)
    | None -> Origin_user
  else Origin_user

let user_input_origin_is_user = function
  | Origin_user -> true
  | Origin_heartbeat -> false

(* ---------- Heartbeat envelope ---------- *)

(* A bounded scheduler envelope. Instruction equality
   excludes only invocation time. *)
type heartbeat = {
  hb_automation_id : string;
  hb_timestamp : string;
  hb_instructions : string;
}

let heartbeat_equal_ignoring_time a b =
  a.hb_automation_id = b.hb_automation_id
  && a.hb_instructions = b.hb_instructions

let strip_suffix s suffix =
  let n = String.length s and m = String.length suffix in
  if n >= m && String.sub s (n - m) m = suffix then
    Some (String.sub s 0 (n - m))
  else None

let strip_prefix s prefix =
  let n = String.length s and m = String.length prefix in
  if n >= m && String.sub s 0 m = prefix then
    Some (String.sub s m (n - m))
  else None

let split_once s sep =
  let n = String.length s and m = String.length sep in
  let rec find i =
    if i + m > n then None
    else if String.sub s i m = sep then
      Some
        ( String.sub s 0 i,
          String.sub s (i + m) (n - i - m) )
    else find (i + 1)
  in
  find 0

(* Rust str::lines().count(): lines split on \n, a
   trailing \n does not add an empty final line, and
   \r\n terminators are stripped (count unaffected). *)
let lines_count s =
  if s = "" then 0
  else
    let count = ref 1 in
    String.iter
      (fun c -> if c = '\n' then incr count)
      s;
    if s.[String.length s - 1] = '\n' then decr count;
    !count

let all_bytes s pred =
  let ok = ref true in
  String.iter (fun c -> if not (pred c) then ok := false) s;
  !ok

let is_ascii_alphanumeric c =
  (c >= '0' && c <= '9')
  || (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')

(* Heartbeat::parse. Size gate first: reserve the
   retained section's order label and its per-line
   "user: " prefix (6 bytes/line + 64); oversized
   definitions keep their existing representation in
   every consumer. The scheduler terminates the
   envelope with a newline; body whitespace preserved. *)
let heartbeat_parse text =
  let size =
    String.length text + (lines_count text * 6) + 64
  in
  if size > 3600 then None
  else
    let text =
      Option.value (strip_suffix text "\n") ~default:text
    in
    match strip_prefix text "<heartbeat>\n  <automation_id>" with
    | None -> None
    | Some rest -> (
        match
          split_once rest
            "</automation_id>\n  <current_time_iso>"
        with
        | None -> None
        | Some (automation_id, rest) -> (
            match
              split_once rest
                "</current_time_iso>\n  <instructions>\n"
            with
            | None -> None
            | Some (timestamp, rest) -> (
                match
                  strip_suffix rest
                    "\n  </instructions>\n</heartbeat>"
                with
                | None -> None
                | Some instructions ->
                    if
                      automation_id = ""
                      || String.length automation_id > 128
                      || not
                           (all_bytes automation_id
                              (fun c ->
                                is_ascii_alphanumeric c
                                || c = '-' || c = '_'))
                      || timestamp = ""
                      || String.length timestamp > 64
                      || not
                           (all_bytes timestamp (fun c ->
                                (c >= '0' && c <= '9')
                                || c = 'T' || c = 'Z'
                                || c = ':' || c = '.'
                                || c = '+' || c = '-'))
                    then None
                    else
                      Some
                        { hb_automation_id = automation_id;
                          hb_timestamp = timestamp;
                          hb_instructions = instructions })))

(* Heartbeat::from_message: origin gate, then exactly
   one InputText content item. *)
let heartbeat_from_message item =
  if user_input_origin_from_message item <> Origin_heartbeat
  then None
  else
    match J.find "content" item with
    | Some (J.Array [ content ])
      when J.opt_string content "type" = Some "input_text" ->
        heartbeat_parse
          (Option.value (J.opt_string content "text")
             ~default:"")
    | _ -> None

(* ---------- CompactionCheckpoint ---------- *)

(* Borrows the latest opaque checkpoint and its recorded
   producer as one history item. Malformed checkpoints
   remain visible so consumers cannot fall back to an
   older grant. *)
type compaction_checkpoint = {
  cc_item : J.t;
  cc_model_hash : string option;
}

let compaction_checkpoint_from_item item model_hash =
  match J.opt_string item "type" with
  | Some ("compaction" | "context_compaction") ->
      Some { cc_item = item; cc_model_hash = model_hash }
  | _ -> None

(* latest: scan envelopes newest-first; the first
   checkpoint-shaped item wins even if malformed.
   Envelope metadata carries compaction_model_hash. *)
let compaction_checkpoint_latest envelopes =
  let rec scan = function
    | [] -> None
    | envelope :: rest ->
        let item =
          Option.value (J.find "item" envelope)
            ~default:envelope
        in
        let model_hash =
          match J.find "metadata" envelope with
          | Some metadata ->
              J.opt_string metadata "compaction_model_hash"
          | None -> None
        in
        (match
           compaction_checkpoint_from_item item model_hash
         with
         | Some _ as found -> found
         | None -> scan rest)
  in
  scan (List.rev envelopes)

(* is_usable: id present and encrypted_content present
   (context_compaction) / non-empty. *)
let compaction_checkpoint_is_usable checkpoint =
  let item = checkpoint.cc_item in
  let has_id =
    match J.find "id" item with
    | Some (J.String _) -> true
    | _ -> false
  in
  if not has_id then false
  else
    match J.opt_string item "encrypted_content" with
    | Some content -> content <> ""
    | None -> false

(* is_compatible_with: missing producer metadata stays
   unknown, including when the active model changes;
   empty producer hash never matches. *)
let compaction_checkpoint_is_compatible_with checkpoint
    reviewer_model_hash =
  match (checkpoint.cc_model_hash, reviewer_model_hash) with
  | Some producer, Some reviewer ->
      producer <> "" && producer = reviewer
  | _ -> false
