(* Secrets local store: semantic transcription of the
   secrets crate (lib.rs / local.rs / local_error.rs;
   sanitizer lives in Codex_config_feature_configs).
   The encrypted file is the age scrypt format
   (age-encryption.org/v1, scrypt recipient stanza,
   header MAC, STREAM payload) so files written by the
   upstream binary decrypt here and vice versa.

   Work-factor deviation, registered honestly: upstream
   age targets logN=18; occx encrypts at logN=14 because
   the pure-OCaml scrypt on the shared VM costs ~1.4s at
   14 and ~26s at 18.  Decryption accepts any logN up to
   the upstream excessive-work bound (22) and rejects
   above it before doing the work.

   Cache authority (the fail-open surface): every read
   re-reads the ciphertext file and re-loads the keyring
   passphrase; the decrypted snapshot is served only when
   path, ciphertext hash and passphrase hash all match.
   Saves publish only committed contents; a failed atomic
   replace leaves the previous snapshot in place. *)

module Inj = Codex_config_callback_boundaries
module Crypto = Codex_config_tls_crypto
module Cloud = Codex_config_cloud_bundle_delivery
module State = Codex_config_layer_stack_state
module Fingerprint = Codex_config_fingerprint_precision
module Mock = Codex_config_headers_helper_keyring

(* ---------- errors (local_error.rs) ---------- *)

type local_error = {
  stage : string option;
  reason : string option;
  message : string;
}

let error_at stage message = { stage = Some stage; reason = None; message }

let error_plain message = { stage = None; reason = None; message }

(* local_failure: fixed labels only, never diagnostic text *)
let local_failure error =
  match error.stage with
  | None -> None
  | Some stage -> Some (stage, error.reason)

let with_context stage context = function
  | Ok value -> Ok value
  | Error error ->
      Error
        { stage = Some stage;
          reason = error.reason;
          message = context ^ ": " ^ error.message }

(* ---------- names and scopes (lib.rs) ---------- *)

let secret_name_of_string raw =
  let trimmed = Fingerprint.rust_trim raw in
  if trimmed = "" then Error (error_plain "secret name must not be empty")
  else if
    not
      (String.for_all
         (fun ch ->
           (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9') || ch = '_')
         trimmed)
  then
    Error
      (error_plain "secret name must contain only A-Z, 0-9, or _")
  else Ok trimmed

type secret_scope = Global | Environment of string

let environment_scope raw =
  let trimmed = Fingerprint.rust_trim raw in
  if trimmed = "" then
    Error (error_plain "environment id must not be empty")
  else Ok (Environment trimmed)

let canonical_key scope name =
  match scope with
  | Global -> "global/" ^ name
  | Environment environment_id -> "env/" ^ environment_id ^ "/" ^ name

type secret_list_entry = { entry_scope : secret_scope; entry_name : string }

let parse_canonical_key key =
  match String.split_on_char '/' key with
  | [ "global"; name ] -> (
      match secret_name_of_string name with
      | Ok name -> Some { entry_scope = Global; entry_name = name }
      | Error _ -> None)
  | [ "env"; environment_id; name ] -> (
      match (environment_scope environment_id, secret_name_of_string name) with
      | Ok scope, Ok name -> Some { entry_scope = scope; entry_name = name }
      | _ -> None)
  | _ -> None

(* ---------- environment id / keyring account (lib.rs) ---------- *)

let canonical_path path =
  match Unix.realpath path with
  | canonical -> canonical
  | exception Unix.Unix_error _ -> path

let sha256_hex_prefix length text =
  String.sub (State.sha256_hex text) 0 length

let git_repo_root cwd =
  let rec ascend dir =
    if Sys.file_exists (dir ^ "/.git") then Some dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then None else ascend parent
  in
  ascend (canonical_path cwd)

let environment_id_from_cwd cwd =
  let from_repo =
    match git_repo_root cwd with
    | None -> None
    | Some root ->
        let name =
          Fingerprint.rust_trim
            (Fingerprint.utf8_lossy (Filename.basename root))
        in
        if name = "" then None else Some name
  in
  match from_repo with
  | Some name -> name
  | None -> "cwd-" ^ sha256_hex_prefix 12 (canonical_path cwd)

type namespace =
  | Managed_secrets
  | Codex_auth
  | Mcp_oauth
  | Gateway_oauth

let keyring_service = "codex"

let compute_keyring_account ~codex_home namespace =
  let home_account =
    "secrets|" ^ sha256_hex_prefix 16 (canonical_path codex_home)
  in
  match namespace with
  | Gateway_oauth -> home_account ^ "|gateway-oauth"
  | Managed_secrets | Codex_auth | Mcp_oauth -> home_account

(* ---------- scrypt (RFC 7914, r=8 p=1 shapes) ---------- *)

let mask32 = 0xffffffff

let rotl32 x n = ((x lsl n) lor (x lsr (32 - n))) land mask32

let salsa20_8 b o =
  let x0 = b.(o) and x1 = b.(o + 1) and x2 = b.(o + 2) and x3 = b.(o + 3)
  and x4 = b.(o + 4) and x5 = b.(o + 5) and x6 = b.(o + 6)
  and x7 = b.(o + 7) and x8 = b.(o + 8) and x9 = b.(o + 9)
  and x10 = b.(o + 10) and x11 = b.(o + 11) and x12 = b.(o + 12)
  and x13 = b.(o + 13) and x14 = b.(o + 14) and x15 = b.(o + 15) in
  let rec rounds n x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 x10 x11 x12 x13 x14 x15 =
    if n = 0 then (x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    else
      let x4 = x4 lxor rotl32 ((x0 + x12) land mask32) 7 in
      let x8 = x8 lxor rotl32 ((x4 + x0) land mask32) 9 in
      let x12 = x12 lxor rotl32 ((x8 + x4) land mask32) 13 in
      let x0 = x0 lxor rotl32 ((x12 + x8) land mask32) 18 in
      let x9 = x9 lxor rotl32 ((x5 + x1) land mask32) 7 in
      let x13 = x13 lxor rotl32 ((x9 + x5) land mask32) 9 in
      let x1 = x1 lxor rotl32 ((x13 + x9) land mask32) 13 in
      let x5 = x5 lxor rotl32 ((x1 + x13) land mask32) 18 in
      let x14 = x14 lxor rotl32 ((x10 + x6) land mask32) 7 in
      let x2 = x2 lxor rotl32 ((x14 + x10) land mask32) 9 in
      let x6 = x6 lxor rotl32 ((x2 + x14) land mask32) 13 in
      let x10 = x10 lxor rotl32 ((x6 + x2) land mask32) 18 in
      let x3 = x3 lxor rotl32 ((x15 + x11) land mask32) 7 in
      let x7 = x7 lxor rotl32 ((x3 + x15) land mask32) 9 in
      let x11 = x11 lxor rotl32 ((x7 + x3) land mask32) 13 in
      let x15 = x15 lxor rotl32 ((x11 + x7) land mask32) 18 in
      let x1 = x1 lxor rotl32 ((x0 + x3) land mask32) 7 in
      let x2 = x2 lxor rotl32 ((x1 + x0) land mask32) 9 in
      let x3 = x3 lxor rotl32 ((x2 + x1) land mask32) 13 in
      let x0 = x0 lxor rotl32 ((x3 + x2) land mask32) 18 in
      let x6 = x6 lxor rotl32 ((x5 + x4) land mask32) 7 in
      let x7 = x7 lxor rotl32 ((x6 + x5) land mask32) 9 in
      let x4 = x4 lxor rotl32 ((x7 + x6) land mask32) 13 in
      let x5 = x5 lxor rotl32 ((x4 + x7) land mask32) 18 in
      let x11 = x11 lxor rotl32 ((x10 + x9) land mask32) 7 in
      let x8 = x8 lxor rotl32 ((x11 + x10) land mask32) 9 in
      let x9 = x9 lxor rotl32 ((x8 + x11) land mask32) 13 in
      let x10 = x10 lxor rotl32 ((x9 + x8) land mask32) 18 in
      let x12 = x12 lxor rotl32 ((x15 + x14) land mask32) 7 in
      let x13 = x13 lxor rotl32 ((x12 + x15) land mask32) 9 in
      let x14 = x14 lxor rotl32 ((x13 + x12) land mask32) 13 in
      let x15 = x15 lxor rotl32 ((x14 + x13) land mask32) 18 in
      rounds (n - 1) x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 x10 x11 x12 x13 x14 x15
  in
  let y0, y1, y2, y3, y4, y5, y6, y7, y8, y9, y10, y11, y12, y13, y14, y15 =
    rounds 4 x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 x10 x11 x12 x13 x14 x15
  in
  b.(o) <- (x0 + y0) land mask32;
  b.(o + 1) <- (x1 + y1) land mask32;
  b.(o + 2) <- (x2 + y2) land mask32;
  b.(o + 3) <- (x3 + y3) land mask32;
  b.(o + 4) <- (x4 + y4) land mask32;
  b.(o + 5) <- (x5 + y5) land mask32;
  b.(o + 6) <- (x6 + y6) land mask32;
  b.(o + 7) <- (x7 + y7) land mask32;
  b.(o + 8) <- (x8 + y8) land mask32;
  b.(o + 9) <- (x9 + y9) land mask32;
  b.(o + 10) <- (x10 + y10) land mask32;
  b.(o + 11) <- (x11 + y11) land mask32;
  b.(o + 12) <- (x12 + y12) land mask32;
  b.(o + 13) <- (x13 + y13) land mask32;
  b.(o + 14) <- (x14 + y14) land mask32;
  b.(o + 15) <- (x15 + y15) land mask32

(* r = 8: B is 2r 64-byte blocks = 256 words *)
let block_mix b y =
  let x = Array.sub b (15 * 16) 16 in
  for i = 0 to 15 do
    for j = 0 to 15 do
      x.(j) <- x.(j) lxor b.(i * 16 + j)
    done;
    salsa20_8 x 0;
    Array.blit x 0 y (i * 16) 16
  done;
  for i = 0 to 7 do
    Array.blit y (2 * i * 16) b (i * 16) 16
  done;
  for i = 0 to 7 do
    Array.blit y ((2 * i + 1) * 16) b ((8 + i) * 16) 16
  done

let words_of_bytes data offset =
  Array.init 256 (fun i ->
      let o = offset + (i * 4) in
      Char.code data.[o]
      lor (Char.code data.[o + 1] lsl 8)
      lor (Char.code data.[o + 2] lsl 16)
      lor (Char.code data.[o + 3] lsl 24))

let bytes_of_words words =
  let out = Bytes.create (Array.length words * 4) in
  Array.iteri
    (fun i word ->
      Bytes.set out (i * 4) (Char.chr (word land 0xff));
      Bytes.set out ((i * 4) + 1) (Char.chr ((word lsr 8) land 0xff));
      Bytes.set out ((i * 4) + 2) (Char.chr ((word lsr 16) land 0xff));
      Bytes.set out ((i * 4) + 3) (Char.chr ((word lsr 24) land 0xff)))
    words;
  Bytes.to_string out

let pbkdf2_hmac_sha256 ~password ~salt ~length =
  let rec block index acc =
    if String.length acc >= length then String.sub acc 0 length
    else
      let suffix =
        String.init 4 (fun i ->
            Char.chr ((index lsr (8 * (3 - i))) land 0xff))
      in
      block (index + 1) (acc ^ Crypto.hmac 0 password (salt ^ suffix))
  in
  block 1 ""

let scrypt ~password ~salt ~log_n ~length =
  let n = 1 lsl log_n in
  let initial =
    pbkdf2_hmac_sha256 ~password ~salt ~length:1024
  in
  let b = words_of_bytes initial 0 in
  let y = Array.make 256 0 in
  let v = Array.make (n * 256) 0 in
  for i = 0 to n - 1 do
    Array.blit b 0 v (i * 256) 256;
    block_mix b y
  done;
  for _ = 0 to n - 1 do
    let j = b.(15 * 16) land (n - 1) in
    for k = 0 to 255 do
      b.(k) <- b.(k) lxor v.((j * 256) + k)
    done;
    block_mix b y
  done;
  pbkdf2_hmac_sha256 ~password ~salt:(bytes_of_words b) ~length

(* ---------- age scrypt format ---------- *)

let encrypt_log_n = 14
let max_decrypt_log_n = 22

let random_bytes length =
  let channel = open_in_bin "/dev/urandom" in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel length)

let base64_no_pad data =
  let encoded = State.base64_encode data in
  let rec strip i =
    if i > 0 && encoded.[i - 1] = '=' then strip (i - 1) else i
  in
  String.sub encoded 0 (strip (String.length encoded))

let base64_no_pad_decode text =
  let remainder = String.length text mod 4 in
  if remainder = 1 then Error "invalid base64 length"
  else
    let padded =
      if remainder = 0 then text
      else text ^ String.make (4 - remainder) '='
    in
    State.base64_decode padded

let hkdf_sha256 ~ikm ~salt ~info ~length =
  let salt = if salt = "" then String.make 32 '\000' else salt in
  let prk = Crypto.hmac 0 salt ikm in
  let rec expand counter previous acc =
    if String.length acc >= length then String.sub acc 0 length
    else
      let block =
        Crypto.hmac 0 prk (previous ^ info ^ String.make 1 (Char.chr counter))
      in
      expand (counter + 1) block (acc ^ block)
  in
  expand 1 "" ""

let aead_encrypt ~key ~nonce plaintext =
  let ciphertext, tag =
    Crypto.chacha_aead_encrypt ~key ~nonce ~aad:"" plaintext
  in
  ciphertext ^ tag

let aead_decrypt ~key ~nonce data =
  let length = String.length data in
  if length < 16 then None
  else
    let ciphertext = String.sub data 0 (length - 16) in
    let tag = String.sub data (length - 16) 16 in
    let plaintext, expected =
      Crypto.chacha_aead_decrypt ~key ~nonce ~aad:"" ciphertext
    in
    if Crypto.ct_equal tag expected then Some plaintext else None

let stream_chunk_size = 64 * 1024

let stream_nonce counter last =
  let nonce = Bytes.make 12 '\000' in
  let rec fill i value =
    if i >= 0 then begin
      Bytes.set nonce i (Char.chr (value land 0xff));
      fill (i - 1) (value lsr 8)
    end
  in
  fill 10 counter;
  Bytes.set nonce 11 (if last then '\001' else '\000');
  Bytes.to_string nonce

let age_encrypt ~passphrase plaintext =
  let file_key = random_bytes 16 in
  let salt = random_bytes 16 in
  let wrapping_key =
    scrypt ~password:passphrase
      ~salt:("age-encryption.org/v1/scrypt" ^ salt)
      ~log_n:encrypt_log_n ~length:32
  in
  let wrapped =
    aead_encrypt ~key:wrapping_key ~nonce:(String.make 12 '\000') file_key
  in
  let header =
    Printf.sprintf "age-encryption.org/v1\n-> scrypt %s %d\n%s\n---"
      (base64_no_pad salt) encrypt_log_n (base64_no_pad wrapped)
  in
  let mac_key =
    hkdf_sha256 ~ikm:file_key ~salt:"" ~info:"header" ~length:32
  in
  let mac = Crypto.hmac 0 mac_key header in
  let payload_nonce = random_bytes 16 in
  let payload_key =
    hkdf_sha256 ~ikm:file_key ~salt:payload_nonce ~info:"payload"
      ~length:32
  in
  let buf = Buffer.create (String.length plaintext + 256) in
  Buffer.add_string buf header;
  Buffer.add_string buf (" " ^ base64_no_pad mac ^ "\n");
  Buffer.add_string buf payload_nonce;
  let total = String.length plaintext in
  let rec chunks counter offset =
    let remaining = total - offset in
    let take = min stream_chunk_size remaining in
    let last = offset + take >= total in
    let chunk = String.sub plaintext offset take in
    Buffer.add_string buf
      (aead_encrypt ~key:payload_key
         ~nonce:(stream_nonce counter last)
         chunk);
    if not last then chunks (counter + 1) (offset + take)
  in
  chunks 0 0;
  Buffer.contents buf

type decrypt_failure =
  | Decryption_failed
  | Invalid_header
  | Invalid_mac
  | No_matching_keys
  | Excessive_work
  | Unknown_format

let decrypt_reason = function
  | Decryption_failed -> "decryption_failed"
  | Invalid_header | Invalid_mac -> "invalid_ciphertext"
  | No_matching_keys -> "key_decryption_failed"
  | Excessive_work -> "excessive_work"
  | Unknown_format -> "unknown_format"

let age_decrypt ~passphrase ciphertext =
  let prefix = "age-encryption.org/v1\n" in
  let total = String.length ciphertext in
  if total < String.length prefix
     || String.sub ciphertext 0 (String.length prefix) <> prefix
  then Error Unknown_format
  else
    (* Split header lines until the "---" footer line; the
       payload is binary and starts after its newline. *)
    let rec read_lines pos acc =
      if pos >= total then Error Invalid_header
      else
        match String.index_from_opt ciphertext pos '\n' with
        | None -> Error Invalid_header
        | Some newline ->
            let line = String.sub ciphertext pos (newline - pos) in
            if String.length line >= 3 && String.sub line 0 3 = "---" then
              Ok (List.rev acc, line, pos, newline + 1)
            else read_lines (newline + 1) (line :: acc)
    in
    match read_lines (String.length prefix) [] with
    | Error failure -> Error failure
    | Ok (lines, footer, footer_start, payload_start) -> (
        let stanzas =
          let rec group current acc = function
            | [] ->
                List.rev
                  (match current with
                   | None -> acc
                   | Some stanza -> stanza :: acc)
            | line :: rest ->
                if String.length line >= 3 && String.sub line 0 3 = "-> " then
                  group (Some (line, []))
                    (match current with
                     | None -> acc
                     | Some stanza -> stanza :: acc)
                    rest
                else
                  (match current with
                   | None -> group None acc rest
                   | Some (head, body) ->
                       group (Some (head, body @ [ line ])) acc rest)
          in
          group None [] lines
        in
        let scrypt_stanza =
          List.find_map
            (fun (head, body) ->
              match String.split_on_char ' ' head with
              | [ "->"; "scrypt"; salt_b64; log_n_text ] ->
                  Some (salt_b64, log_n_text, String.concat "" body)
              | _ -> None)
            stanzas
        in
        match scrypt_stanza with
        | None -> Error No_matching_keys
        | Some (salt_b64, log_n_text, wrapped_b64) -> (
            match
              ( base64_no_pad_decode salt_b64,
                int_of_string_opt log_n_text,
                base64_no_pad_decode wrapped_b64 )
            with
            | Ok salt, Some log_n, Ok wrapped ->
                if log_n > max_decrypt_log_n then Error Excessive_work
                else if log_n < 1 then Error Invalid_header
                else
                  let wrapping_key =
                    scrypt ~password:passphrase
                      ~salt:("age-encryption.org/v1/scrypt" ^ salt)
                      ~log_n ~length:32
                  in
                  (match
                     aead_decrypt ~key:wrapping_key
                       ~nonce:(String.make 12 '\000') wrapped
                   with
                   | None -> Error Decryption_failed
                   | Some file_key ->
                       let mac_b64 =
                         if String.length footer > 4 then
                           String.sub footer 4 (String.length footer - 4)
                         else ""
                       in
                       (match base64_no_pad_decode mac_b64 with
                        | Error _ -> Error Invalid_mac
                        | Ok mac ->
                            let mac_key =
                              hkdf_sha256 ~ikm:file_key ~salt:""
                                ~info:"header" ~length:32
                            in
                            let header_bytes =
                              String.sub ciphertext 0 (footer_start + 3)
                            in
                            if
                              not
                                (Crypto.ct_equal mac
                                   (Crypto.hmac 0 mac_key header_bytes))
                            then Error Invalid_mac
                            else if total - payload_start < 16 then
                              Error Decryption_failed
                            else
                              let payload_nonce =
                                String.sub ciphertext payload_start 16
                              in
                              let payload_key =
                                hkdf_sha256 ~ikm:file_key
                                  ~salt:payload_nonce ~info:"payload"
                                  ~length:32
                              in
                              let body_start = payload_start + 16 in
                              let rec chunks counter offset acc =
                                let remaining = total - offset in
                                if remaining < 16 then
                                  Error Decryption_failed
                                else
                                  let take =
                                    min (stream_chunk_size + 16) remaining
                                  in
                                  let last = offset + take >= total in
                                  (match
                                     aead_decrypt ~key:payload_key
                                       ~nonce:
                                         (stream_nonce counter last)
                                       (String.sub ciphertext offset take)
                                   with
                                   | None -> Error Decryption_failed
                                   | Some plaintext ->
                                       if last then
                                         Ok (acc ^ plaintext)
                                       else if
                                         take <> stream_chunk_size + 16
                                       then Error Decryption_failed
                                       else
                                         chunks (counter + 1)
                                           (offset + take)
                                           (acc ^ plaintext))
                              in
                              chunks 0 body_start ""))
            | _ -> Error Invalid_header))

(* ---------- local backend (local.rs) ---------- *)

let secrets_version = 1

type secrets_file = {
  file_version : int;
  file_secrets : (string * string) list; (* sorted by key *)
}

let empty_secrets_file = { file_version = secrets_version; file_secrets = [] }

let secrets_file_to_json file =
  Cloud.json_to_string
    (Cloud.Json_object
       [ ("version", Cloud.Json_number (string_of_int file.file_version));
         ( "secrets",
           Cloud.Json_object
             (List.map
                (fun (key, value) -> (key, Cloud.Json_string value))
                file.file_secrets) ) ])

let secrets_file_of_json text =
  match Cloud.json_parse text with
  | Error message -> Error message
  | Ok value -> (
      match (Cloud.json_get "version" value, Cloud.json_get "secrets" value) with
      | Some (Cloud.Json_number version_text), Some (Cloud.Json_object entries)
        -> (
          match int_of_string_opt version_text with
          | Some version ->
              let rec collect acc = function
                | [] -> Ok (List.rev acc)
                | (key, Cloud.Json_string secret) :: rest ->
                    collect ((key, secret) :: acc) rest
                | _ -> Error "secrets values must be strings"
              in
              (match collect [] entries with
               | Ok secrets ->
                   Ok
                     { file_version = version;
                       file_secrets =
                         List.sort
                           (fun (a, _) (b, _) -> String.compare a b)
                           secrets }
               | Error message -> Error message)
          | None -> Error "version must be an integer")
      | _ -> Error "missing version or secrets field")

type cached_secrets = {
  cached_path : string;
  cached_ciphertext_hash : string;
  cached_passphrase_hash : string;
  cached_file : secrets_file;
}

(* Shared namespace caches; gateway snapshots are scoped to
   a backend and its clones. *)
let managed_cache : cached_secrets option ref = ref None
let codex_auth_cache : cached_secrets option ref = ref None
let mcp_oauth_cache : cached_secrets option ref = ref None

type backend = {
  codex_home : string;
  keyring : Inj.keyring_store;
  backend_namespace : namespace;
  gateway_cache : cached_secrets option ref;
}

let make_backend ~codex_home ~keyring namespace =
  { codex_home;
    keyring;
    backend_namespace = namespace;
    gateway_cache = ref None }

let clone_backend backend = { backend with codex_home = backend.codex_home }

let secrets_dir backend = backend.codex_home ^ "/secrets"

let secrets_path backend =
  let filename =
    match backend.backend_namespace with
    | Managed_secrets -> "local.age"
    | Codex_auth -> "codex_auth.age"
    | Mcp_oauth -> "mcp_oauth.age"
    | Gateway_oauth -> "gateway_oauth.age"
  in
  secrets_dir backend ^ "/" ^ filename

let decrypted_cache backend =
  match backend.backend_namespace with
  | Managed_secrets -> managed_cache
  | Codex_auth -> codex_auth_cache
  | Mcp_oauth -> mcp_oauth_cache
  | Gateway_oauth -> backend.gateway_cache

(* Test-visible cache identity (upstream Arc::ptr_eq). *)
let decrypted_cache_file backend =
  match !(decrypted_cache backend) with
  | Some cached -> Some cached.cached_file
  | None -> None

let decrypted_cache_path backend =
  match !(decrypted_cache backend) with
  | Some cached -> Some cached.cached_path
  | None -> None

let clear_decrypted_cache backend = decrypted_cache backend := None

let io_message error =
  Mock.io_error_display20 error

let read_snapshot backend =
  let path = secrets_path backend in
  match
    let channel = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () -> In_channel.input_all channel)
  with
  | ciphertext -> Ok (Some ciphertext)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
  | exception Unix.Unix_error (error, _, _) ->
      Error
        (error_at "file_read"
           (Printf.sprintf "failed to read secrets file at %s: %s" path
              (io_message error)))
  | exception Sys_error message ->
      if Sys.file_exists path then
        Error
          (error_at "file_read"
             (Printf.sprintf "failed to read secrets file at %s: %s" path
                message))
      else Ok None

let load_passphrase backend =
  let account =
    compute_keyring_account ~codex_home:backend.codex_home
      backend.backend_namespace
  in
  match backend.keyring.Inj.keyring_load ~service:keyring_service ~account with
  | Ok loaded -> Ok loaded
  | Error error ->
      Error
        (error_at "keyring_load"
           (Printf.sprintf
              "failed to load secrets key from keyring for %s: %s" account
              (Inj.keyring_error_message error)))

let generate_passphrase () =
  match random_bytes 32 with
  | bytes -> Ok (State.base64_encode bytes)
  | exception Sys_error message ->
      Error
        (error_at "key_generate"
           ("failed to generate random secrets key: " ^ message))

let load_or_create_passphrase backend =
  match load_passphrase backend with
  | Error error -> Error error
  | Ok (Some existing) -> Ok existing
  | Ok None -> (
      match generate_passphrase () with
      | Error error -> Error error
      | Ok generated -> (
          let account =
            compute_keyring_account ~codex_home:backend.codex_home
              backend.backend_namespace
          in
          match
            backend.keyring.Inj.keyring_save ~service:keyring_service
              ~account ~value:generated
          with
          | Ok () -> Ok generated
          | Error error ->
              Error
                (error_at "keyring_create"
                   ("failed to persist secrets key in keyring: "
                   ^ Inj.keyring_error_message error))))

let decrypt_file backend ciphertext passphrase =
  let path = secrets_path backend in
  let ciphertext_hash = Crypto.sha256 ciphertext in
  let passphrase_hash = Crypto.sha256 passphrase in
  let cache = decrypted_cache backend in
  match !cache with
  | Some cached
    when cached.cached_path = path
         && cached.cached_ciphertext_hash = ciphertext_hash
         && cached.cached_passphrase_hash = passphrase_hash ->
      Ok cached.cached_file
  | _ -> (
      match age_decrypt ~passphrase ciphertext with
      | Error failure ->
          Error
            { stage = Some "decrypt";
              reason = Some (decrypt_reason failure);
              message = "failed to decrypt secrets file" }
      | Ok plaintext -> (
          match secrets_file_of_json plaintext with
          | Error message ->
              Error
                (error_at "deserialize"
                   (Printf.sprintf
                      "failed to deserialize decrypted secrets file at %s: %s"
                      path message))
          | Ok parsed ->
              let parsed =
                if parsed.file_version = 0 then
                  { parsed with file_version = secrets_version }
                else parsed
              in
              if parsed.file_version > secrets_version then
                Error
                  (error_at "version_check"
                     (Printf.sprintf
                        "secrets file version %d is newer than supported \
                         version %d"
                        parsed.file_version secrets_version))
              else begin
                cache :=
                  Some
                    { cached_path = path;
                      cached_ciphertext_hash = ciphertext_hash;
                      cached_passphrase_hash = passphrase_hash;
                      cached_file = parsed };
                Ok parsed
              end))

let open_snapshot backend ciphertext =
  match load_passphrase backend with
  | Error error -> Error error
  | Ok None ->
      Error
        (error_at "key_missing"
           "missing keyring passphrase for the existing encrypted secrets \
            file")
  | Ok (Some passphrase) -> (
      match decrypt_file backend ciphertext passphrase with
      | Ok file -> Ok (file, passphrase)
      | Error error -> Error error)

let write_file_atomically path contents =
  let dir = Filename.dirname path in
  let filename = Filename.basename path in
  let nonce =
    Int64.of_float (Unix.gettimeofday () *. 1_000_000_000.0)
  in
  let tmp_path =
    Printf.sprintf "%s/.%s.tmp-%d-%Ld" dir filename (Unix.getpid ()) nonce
  in
  let write_tmp () =
    let fd =
      Unix.openfile tmp_path
        [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
        0o600
    in
    Fun.protect
      ~finally:(fun () -> Unix.close fd)
      (fun () ->
        let rec write_all offset =
          if offset < String.length contents then
            let written =
              Unix.write_substring fd contents offset
                (String.length contents - offset)
            in
            write_all (offset + written)
        in
        write_all 0;
        Unix.fsync fd)
  in
  match write_tmp () with
  | exception Unix.Unix_error (error, _, _) ->
      Error
        (error_at "file_write"
           (Printf.sprintf "failed to create temp secrets file at %s: %s"
              tmp_path (io_message error)))
  | () -> (
      match Unix.rename tmp_path path with
      | () -> Ok ()
      | exception Unix.Unix_error (error, _, _) ->
          (try Unix.unlink tmp_path with Unix.Unix_error _ -> ());
          Error
            (error_at "file_replace"
               (Printf.sprintf
                  "failed to atomically replace secrets file at %s with %s: \
                   %s"
                  path tmp_path (io_message error))))

let save_file backend file passphrase =
  let dir = secrets_dir backend in
  let rec mkdir_all path =
    if Sys.file_exists path then Ok ()
    else
      match mkdir_all (Filename.dirname path) with
      | Error error -> Error error
      | Ok () -> (
          match Unix.mkdir path 0o700 with
          | () -> Ok ()
          | exception Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
          | exception Unix.Unix_error (error, _, _) ->
              Error
                (error_at "directory_create"
                   (Printf.sprintf "failed to create secrets dir %s: %s"
                      dir (io_message error))))
  in
  match mkdir_all dir with
  | Error error -> Error error
  | Ok () ->
      let plaintext = secrets_file_to_json file in
      let ciphertext = age_encrypt ~passphrase plaintext in
      let path = secrets_path backend in
      (match write_file_atomically path ciphertext with
       | Error error -> Error error
       | Ok () ->
           let cache = decrypted_cache backend in
           if file.file_version = secrets_version then
             cache :=
               Some
                 { cached_path = path;
                   cached_ciphertext_hash = Crypto.sha256 ciphertext;
                   cached_passphrase_hash = Crypto.sha256 passphrase;
                   cached_file = file }
           else if
             match !cache with
             | Some cached -> cached.cached_path = path
             | None -> false
           then cache := None;
           Ok ())

let set_secret backend scope name value =
  if value = "" then Error (error_plain "secret value must not be empty")
  else
    let key = canonical_key scope name in
    let opened =
      match read_snapshot backend with
      | Error error -> Error error
      | Ok (Some ciphertext) -> open_snapshot backend ciphertext
      | Ok None -> (
          match load_or_create_passphrase backend with
          | Ok passphrase -> Ok (empty_secrets_file, passphrase)
          | Error error -> Error error)
    in
    match opened with
    | Error error -> Error error
    | Ok (file, passphrase) ->
        let secrets =
          (key, value)
          :: List.filter (fun (existing, _) -> existing <> key)
               file.file_secrets
        in
        save_file backend
          { file with
            file_secrets =
              List.sort (fun (a, _) (b, _) -> String.compare a b) secrets }
          passphrase

let get_secret backend scope name =
  match read_snapshot backend with
  | Error error -> Error error
  | Ok None -> Ok None
  | Ok (Some ciphertext) -> (
      match open_snapshot backend ciphertext with
      | Error error -> Error error
      | Ok (file, _) ->
          Ok (List.assoc_opt (canonical_key scope name) file.file_secrets))

let snapshot_get backend ciphertext scope name =
  match open_snapshot backend ciphertext with
  | Error error -> Error error
  | Ok (file, _) ->
      Ok (List.assoc_opt (canonical_key scope name) file.file_secrets)

let delete_secret backend scope name =
  let key = canonical_key scope name in
  match read_snapshot backend with
  | Error error -> Error error
  | Ok None -> Ok false
  | Ok (Some ciphertext) -> (
      match open_snapshot backend ciphertext with
      | Error error -> Error error
      | Ok (file, passphrase) ->
          if not (List.mem_assoc key file.file_secrets) then Ok false
          else
            (match
               save_file backend
                 { file with
                   file_secrets =
                     List.filter
                       (fun (existing, _) -> existing <> key)
                       file.file_secrets }
                 passphrase
             with
             | Ok () -> Ok true
             | Error error -> Error error))

let list_secrets backend scope_filter =
  match read_snapshot backend with
  | Error error -> Error error
  | Ok None -> Ok []
  | Ok (Some ciphertext) -> (
      match open_snapshot backend ciphertext with
      | Error error -> Error error
      | Ok (file, _) ->
          Ok
            (List.filter_map
               (fun (key, _) ->
                 match parse_canonical_key key with
                 | None -> None
                 | Some entry -> (
                     match scope_filter with
                     | Some scope when scope <> entry.entry_scope -> None
                     | _ -> Some entry))
               file.file_secrets))

(* ---------- manager (lib.rs) ---------- *)

type backend_kind = Local

type manager = { manager_backend : backend }

let manager_with_keyring ~codex_home ~keyring namespace =
  { manager_backend = make_backend ~codex_home ~keyring namespace }

let manager_set manager = set_secret manager.manager_backend
let manager_get manager = get_secret manager.manager_backend
let manager_delete manager = delete_secret manager.manager_backend
let manager_list manager = list_secrets manager.manager_backend

(* MockKeyringStore adapter: the upstream mock is keyed by
   account only, service ignored (headers/keyring module). *)
let keyring_store_of_mock store_ref : Inj.keyring_store =
  { Inj.keyring_load =
      (fun ~service ~account ->
        let store, result = Mock.mock_load20 !store_ref ~service ~account in
        store_ref := store;
        result);
    Inj.keyring_save =
      (fun ~service ~account ~value ->
        let store, result =
          Mock.mock_save20 !store_ref ~service ~account ~value
        in
        store_ref := store;
        result);
    Inj.keyring_delete =
      (fun ~service ~account ->
        let store, result =
          Mock.mock_delete20 !store_ref ~service ~account
        in
        store_ref := store;
        result) }
