(* Thread / session / rollout identifiers.
   Upstream: codex-rs/protocol/src/thread_id.rs,
             codex-rs/protocol/src/session_id.rs
   Both wrap a UUID; codex-generated ids are UUIDv7 (Uuid::now_v7).
   Serialized as the hyphenated lowercase UUID string.
   ConversationId no longer exists upstream as its own type: the
   conversation id is the ThreadId (see ResumedHistory.conversation_id
   in codex-rs/history/src/lib.rs); kept here as an alias. *)

module J = Codex_json

let is_hex c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

(* Uuid::parse_str accepts hyphenated (and a few other) forms; we accept
   the hyphenated form codex writes, plus bare 32-hex. Normalized to
   lowercase hyphenated, matching Uuid Display. *)
let normalize_uuid s =
  let hex = Buffer.create 32 in
  String.iter (fun c -> if c <> '-' then Buffer.add_char hex c) s;
  let h = String.lowercase_ascii (Buffer.contents hex) in
  if String.length h <> 32 || not (String.for_all is_hex h) then
    Error (Printf.sprintf "invalid UUID: %s" s)
  else
    Ok
      (Printf.sprintf "%s-%s-%s-%s-%s" (String.sub h 0 8) (String.sub h 8 4)
         (String.sub h 12 4) (String.sub h 16 4) (String.sub h 20 12))

let random_bytes n =
  let ic = open_in_bin "/dev/urandom" in
  let buf = Bytes.create n in
  really_input ic buf 0 n;
  close_in ic;
  buf

(* Uuid::now_v7: 48-bit unix millis, version 7, variant 10xx, random rest. *)
let new_uuid_v7 () =
  let ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  let b = random_bytes 10 in
  let byte i = Char.code (Bytes.get b i) in
  let hex2 v = Printf.sprintf "%02x" (v land 0xff) in
  let ms_hex = Printf.sprintf "%012Lx" ms in
  Printf.sprintf "%s-%s-7%s-%s%s-%s%s%s%s%s%s"
    (String.sub ms_hex 0 8) (String.sub ms_hex 8 4)
    (String.sub (hex2 (byte 0) ^ hex2 (byte 1)) 1 3)
    (hex2 (0x80 lor (byte 2 land 0x3f)))
    (hex2 (byte 3)) (hex2 (byte 4)) (hex2 (byte 5)) (hex2 (byte 6))
    (hex2 (byte 7)) (hex2 (byte 8)) (hex2 (byte 9))

module type ID = sig
  type t = string
  val new_id : unit -> t
  val from_string : string -> (t, string) result
  val to_string : t -> string
  val equal : t -> t -> bool
  val to_json : t -> J.t
  val of_json : J.t -> (t, string) result
end

module Make () : ID = struct
  type t = string
  let new_id () = new_uuid_v7 ()
  let from_string = normalize_uuid
  let to_string t = t
  let equal = String.equal
  let to_json t = J.String t
  let of_json = function
    | J.String s -> normalize_uuid s
    | _ -> Error "expected UUID string"
end

module Thread_id = Make ()
module Session_id = Make ()

(* upstream: pub type RolloutId = ThreadId (thread_id.rs) *)
type rollout_id = Thread_id.t

(* upstream: conversation_id fields are ThreadId (history/src/lib.rs) *)
type conversation_id = Thread_id.t

let thread_to_session (t : Thread_id.t) : Session_id.t = t
let session_to_thread (s : Session_id.t) : Thread_id.t = s

(* Default for ThreadId/SessionId is a fresh UUIDv7, never nil. *)
let thread_id_default () : Thread_id.t = Thread_id.new_id ()
let session_id_default () : Session_id.t = Session_id.new_id ()
let nil_uuid = "00000000-0000-0000-0000-000000000000"
