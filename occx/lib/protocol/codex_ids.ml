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

(* Uuid::parse_str accepts exactly the simple (32 hex),
   hyphenated (8-4-4-4-12), braced hyphenated and
   urn:uuid: hyphenated forms; a misplaced or extra hyphen
   is a parse error, never an alias spelling of the same
   identity.  Normalized to lowercase hyphenated, matching
   Uuid Display. *)
let normalize_uuid s =
  let hyphenated_hex body =
    if
      String.length body = 36
      && body.[8] = '-' && body.[13] = '-' && body.[18] = '-'
      && body.[23] = '-'
    then
      Some
        (String.sub body 0 8 ^ String.sub body 9 4 ^ String.sub body 14 4
       ^ String.sub body 19 4 ^ String.sub body 24 12)
    else None
  in
  let hex =
    if String.length s = 32 then Some s
    else if String.length s = 36 then hyphenated_hex s
    else if
      String.length s = 38 && s.[0] = '{' && s.[37] = '}'
    then hyphenated_hex (String.sub s 1 36)
    else if
      String.length s = 45
      && String.sub s 0 9 = "urn:uuid:"
    then hyphenated_hex (String.sub s 9 36)
    else None
  in
  match hex with
  | Some h when String.for_all is_hex h ->
      let h = String.lowercase_ascii h in
      Ok
        (Printf.sprintf "%s-%s-%s-%s-%s" (String.sub h 0 8)
           (String.sub h 8 4) (String.sub h 12 4) (String.sub h 16 4)
           (String.sub h 20 12))
  | _ -> Error (Printf.sprintf "invalid UUID: %s" s)

let random_bytes n =
  let ic = open_in_bin "/dev/urandom" in
  let buf = Bytes.create n in
  really_input ic buf 0 n;
  close_in ic;
  buf

(* Uuid::now_v7: 48-bit unix millis, version 7, variant 10xx, and a
   74-bit counter (rand_a 12 bits, rand_b 62 bits) reseeded at random
   each new millisecond and incremented within the millisecond, as
   the uuid crate's shared ContextV7 does: "All UUIDs generated
   through this method by the same process are guaranteed to be
   ordered by their creation." A purely random suffix breaks that
   guarantee for ids minted in the same millisecond (e.g. attachment
   copies listed ORDER BY created_at, id), so the counter state is
   kept here; a clock step backwards reuses the last millisecond,
   and counter overflow advances it. *)
let new_uuid_v7 =
  let v7_last_ms = ref (-1L) in
  let v7_last_rand_a = ref 0 in
  let v7_last_rand_b = ref 0L in
  fun () ->
    let now_ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
    if now_ms > !v7_last_ms then begin
      let b = random_bytes 10 in
      let byte i = Char.code (Bytes.get b i) in
      v7_last_ms := now_ms;
      v7_last_rand_a := ((byte 0 land 0x0f) lsl 8) lor byte 1;
      let rand_b = ref (Int64.of_int (byte 2 land 0x3f)) in
      for i = 3 to 9 do
        rand_b :=
          Int64.logor (Int64.shift_left !rand_b 8) (Int64.of_int (byte i))
      done;
      v7_last_rand_b := !rand_b
    end
    else begin
      let rand_b = Int64.succ !v7_last_rand_b in
      if rand_b < Int64.shift_left 1L 62 then v7_last_rand_b := rand_b
      else begin
        v7_last_rand_b := 0L;
        if !v7_last_rand_a < 0xfff then incr v7_last_rand_a
        else begin
          v7_last_ms := Int64.succ !v7_last_ms;
          v7_last_rand_a := 0
        end
      end
    end;
    let ms_hex = Printf.sprintf "%012Lx" !v7_last_ms in
    Printf.sprintf "%s-%s-7%03x-%02x%02x-%012Lx" (String.sub ms_hex 0 8)
      (String.sub ms_hex 8 4) !v7_last_rand_a
      (0x80 lor Int64.to_int (Int64.shift_right_logical !v7_last_rand_b 56))
      (Int64.to_int
         (Int64.logand (Int64.shift_right_logical !v7_last_rand_b 48) 0xffL))
      (Int64.logand !v7_last_rand_b 0x0000_ffff_ffff_ffffL)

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
