(* Local encrypted secrets backend.
   Upstream: secrets/src/{lib,local,local_error}.rs (sanitizer in
   Codex_backend), keyring-store via Codex_keyring.
   Reuse: Codex_age for the age scrypt file format (Rust `age`
   crate upstream), Codex_keyring secret-tool store (ococ
   credential mechanism), Codex_encoding_utilities.sha256 for cache/account
   hashes. Error stages/messages verbatim from local_error.rs /
   local.rs `at(stage, message)` contexts. *)

module J = Codex_json
module U = Codex_encoding_utilities
module K = Codex_keyring
module B = Codex_backend

let secrets_version = 1
let keyring_service = "codex"

type local_secrets_namespace =
  | Managed_secrets
  | Codex_auth_ns
  | Mcp_oauth
  | Gateway_oauth

let namespace_filename = function
  | Managed_secrets -> "local.age"
  | Codex_auth_ns -> "codex_auth.age"
  | Mcp_oauth -> "mcp_oauth.age"
  | Gateway_oauth -> "gateway_oauth.age"

(* local_error.rs LocalContext *)
type local_error = {
  stage : string;
  message : string;
  decrypt_reason : string option;
}

let at stage message = { stage; message; decrypt_reason = None }

let local_failure e = Some (e.stage, e.decrypt_reason)

type secrets_file = { version : int; secrets : (string * string) list }

let empty_secrets_file = { version = secrets_version; secrets = [] }

let secrets_file_to_json f =
  let sorted = List.sort (fun (a, _) (b, _) -> String.compare a b) f.secrets in
  J.obj
    [ ("version", J.int f.version);
      ("secrets", J.obj (List.map (fun (k, v) -> (k, J.str v)) sorted)) ]

(* Strict SecretsFile decode (serde derive): version is a u8
   (Number::as_u64 spelling, "-0" is zero, <= 255), secrets a
   BTreeMap<String, String>; missing/mistyped fields fail, a
   duplicated known field (escaped spelling included) fails,
   unknown fields duplicated or not are ignored, duplicate map
   keys keep the last value and entries come out in BTreeMap
   key order. *)
let secrets_file_of_json j =
  match j with
  | J.Obj fields -> (
      let count key =
        List.length (List.filter (fun (k, _) -> k = key) fields)
      in
      if count "version" > 1 || count "secrets" > 1 then None
      else
        let version =
          match List.assoc_opt "version" fields with
          | Some value -> (
              match J.as_u64 value with
              | Some raw when Int64.unsigned_compare raw 255L <= 0 ->
                  Some (Int64.to_int raw)
              | _ -> None)
          | None -> None
        in
        match (version, List.assoc_opt "secrets" fields) with
        | Some version, Some (J.Obj entries) ->
            let rec collect acc = function
              | [] ->
                  Some
                    (List.sort
                       (fun (a, _) (b, _) -> String.compare a b)
                       acc)
              | (k, J.Str s) :: rest ->
                  collect ((k, s) :: List.remove_assoc k acc) rest
              | _ -> None
            in
            Option.map
              (fun secrets -> { version; secrets })
              (collect [] entries)
        | _ -> None)
  | _ -> None

(* lib.rs compute_keyring_account / environment_id_from_cwd *)
let hex_of_bytes s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) s;
  Buffer.contents buf

let canonical_path path =
  try Unix.realpath path with Unix.Unix_error _ -> path

let compute_keyring_account ~codex_home namespace =
  let canonical = canonical_path codex_home in
  let hex = hex_of_bytes (U.sha256 canonical) in
  let short = String.sub hex 0 (min 16 (String.length hex)) in
  let home_account = "secrets|" ^ short in
  match namespace with
  | Gateway_oauth -> home_account ^ "|gateway-oauth"
  | Managed_secrets | Codex_auth_ns | Mcp_oauth -> home_account

let environment_id_from_cwd ~cwd ~git_repo_root =
  let from_root =
    match git_repo_root with
    | Some root ->
        let name = String.trim (Filename.basename root) in
        if name <> "" then Some name else None
    | None -> None
  in
  match from_root with
  | Some name -> name
  | None ->
      let canonical = canonical_path cwd in
      let hex = hex_of_bytes (U.sha256 canonical) in
      "cwd-" ^ String.sub hex 0 12

(* parse_canonical_key *)
let parse_canonical_key canonical_key =
  match String.split_on_char '/' canonical_key with
  | [ "global"; name ] -> (
      match B.secret_name_create name with
      | Ok name -> Some (B.Global, name)
      | Error _ -> None)
  | [ "env"; environment_id; name ] -> (
      match (B.secret_name_create name, B.secret_scope_environment environment_id) with
      | Ok name, Ok scope -> Some (scope, name)
      | _ -> None)
  | _ -> None

(* ---------- backend ---------- *)

type cached_secrets = {
  path : string;
  ciphertext_hash : string;
  passphrase_hash : string;
  file : secrets_file;
}

(* Namespace caches: managed/codex-auth/mcp are process-global
   upstream; gateway is per-backend. *)
let managed_cache : cached_secrets option ref = ref None
let codex_auth_cache : cached_secrets option ref = ref None
let mcp_oauth_cache : cached_secrets option ref = ref None

type backend = {
  codex_home : string;
  namespace : local_secrets_namespace;
  load_key : service:string -> account:string -> (string option, string) result;
  save_key : service:string -> account:string -> value:string -> (unit, string) result;
  gateway_cache : cached_secrets option ref;
}

let make_backend ~codex_home ~namespace ~load_key ~save_key =
  { codex_home; namespace; load_key; save_key; gateway_cache = ref None }

let backend_of_keyring_store (module S : K.KEYRING_STORE) ~codex_home ~namespace =
  make_backend ~codex_home ~namespace
    ~load_key:(fun ~service ~account ->
      match S.load ~service ~account with
      | Ok v -> Ok v
      | Error e -> Error (K.credential_store_error_to_string e))
    ~save_key:(fun ~service ~account ~value ->
      match S.save ~service ~account ~value with
      | Ok () -> Ok ()
      | Error e -> Error (K.credential_store_error_to_string e))

let secrets_dir b = Filename.concat b.codex_home "secrets"

let secrets_path b =
  Filename.concat (secrets_dir b) (namespace_filename b.namespace)

let decrypted_cache b =
  match b.namespace with
  | Managed_secrets -> managed_cache
  | Codex_auth_ns -> codex_auth_cache
  | Mcp_oauth -> mcp_oauth_cache
  | Gateway_oauth -> b.gateway_cache

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 8192
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

type snapshot = { backend : backend; ciphertext : string }

let read_snapshot b =
  let path = secrets_path b in
  try Ok (Some { backend = b; ciphertext = read_file path })
  with
  | Sys_error _ when not (Sys.file_exists path) -> Ok None
  | Sys_error msg ->
      Error
        (at "file_read"
           (Printf.sprintf "failed to read secrets file at %s: %s" path msg))

let load_passphrase b =
  let account = compute_keyring_account ~codex_home:b.codex_home b.namespace in
  match b.load_key ~service:keyring_service ~account with
  | Ok v -> Ok v
  | Error cause ->
      (* anyhow context chain: the underlying keyring cause
         renders after the context (storage_error tests). *)
      Error
        (at "keyring_load"
           (Printf.sprintf
              "failed to load secrets key from keyring for %s: %s" account
              cause))

let generate_passphrase () = Codex_age.b64_encode_padded (U.random_bytes 32)

let load_or_create_passphrase b =
  match load_passphrase b with
  | Error e -> Error e
  | Ok (Some existing) -> Ok existing
  | Ok None ->
      let generated = generate_passphrase () in
      let account = compute_keyring_account ~codex_home:b.codex_home b.namespace in
      (match b.save_key ~service:keyring_service ~account ~value:generated with
       | Ok () -> Ok generated
       | Error cause ->
           Error
             (at "keyring_create"
                ("failed to persist secrets key in keyring: " ^ cause)))

let decrypt_file b ~ciphertext ~passphrase =
  let path = secrets_path b in
  let ciphertext_hash = U.sha256 ciphertext in
  let passphrase_hash = U.sha256 passphrase in
  let cache = decrypted_cache b in
  match !cache with
  | Some c
    when c.path = path && c.ciphertext_hash = ciphertext_hash
         && c.passphrase_hash = passphrase_hash ->
      Ok c.file
  | _ -> (
      match Codex_age.decrypt_with_passphrase ~passphrase ciphertext with
      | Error de ->
          Error
            {
              stage = "decrypt";
              message = "failed to decrypt secrets file";
              decrypt_reason = Codex_age.decrypt_error_reason de;
            }
      | Ok plaintext -> (
          match J.of_string plaintext with
          | Error _ ->
              Error
                (at "deserialize"
                   (Printf.sprintf
                      "failed to deserialize decrypted secrets file at %s" path))
          | Ok j -> (
              match secrets_file_of_json j with
              | None ->
                  Error
                    (at "deserialize"
                       (Printf.sprintf
                          "failed to deserialize decrypted secrets file at %s" path))
              | Some parsed ->
                  let parsed =
                    if parsed.version = 0 then { parsed with version = secrets_version }
                    else parsed
                  in
                  if parsed.version > secrets_version then
                    Error
                      (at "version_check"
                         (Printf.sprintf
                            "secrets file version %d is newer than supported version %d"
                            parsed.version secrets_version))
                  else begin
                    cache :=
                      Some { path; ciphertext_hash; passphrase_hash; file = parsed };
                    Ok parsed
                  end)))

let snapshot_open snap =
  match load_passphrase snap.backend with
  | Error e -> Error e
  | Ok None ->
      Error
        (at "key_missing"
           "missing keyring passphrase for the existing encrypted secrets file")
  | Ok (Some passphrase) -> (
      match decrypt_file snap.backend ~ciphertext:snap.ciphertext ~passphrase with
      | Ok file -> Ok (file, passphrase)
      | Error e -> Error e)

let snapshot_get snap scope name =
  match snapshot_open snap with
  | Error e -> Error e
  | Ok (file, _) -> Ok (List.assoc_opt (B.secret_canonical_key scope name) file.secrets)

let write_file_atomically path contents =
  let dir = Filename.dirname path in
  let filename = Filename.basename path in
  let nonce = int_of_float (Unix.gettimeofday () *. 1e9) in
  let tmp_path =
    Filename.concat dir
      (Printf.sprintf ".%s.tmp-%d-%d" filename (Unix.getpid ()) nonce)
  in
  (* Stage wording verbatim from write_file_atomically:
     create/write are file_write, sync is file_sync, and a
     failed rename is file_replace (upstream
     saves_cache_committed_contents_and_preserve_them_after_a_
     failed_commit pins the file_replace stage). *)
  let stage_error stage message e =
    Error
      (at stage
         (Printf.sprintf "%s: %s" message (Unix.error_message e)))
  in
  match
    (try
       Ok
         (Unix.openfile tmp_path
            [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ] 0o600)
     with Unix.Unix_error (e, _, _) ->
       stage_error "file_write"
         (Printf.sprintf "failed to create temp secrets file at %s" tmp_path)
         e)
  with
  | Error e -> Error e
  | Ok fd ->
      let bytes = Bytes.of_string contents in
      let rec write_all off =
        if off < Bytes.length bytes then
          let written = Unix.write fd bytes off (Bytes.length bytes - off) in
          write_all (off + written)
      in
      let written =
        try
          write_all 0;
          Ok ()
        with Unix.Unix_error (e, _, _) ->
          stage_error "file_write"
            (Printf.sprintf "failed to write temp secrets file at %s" tmp_path)
            e
      in
      let synced =
        match written with
        | Error e -> Error e
        | Ok () -> (
            try
              Unix.fsync fd;
              Ok ()
            with Unix.Unix_error (e, _, _) ->
              stage_error "file_sync"
                (Printf.sprintf "failed to sync temp secrets file at %s"
                   tmp_path)
                e)
      in
      (try Unix.close fd with Unix.Unix_error _ -> ());
      (match synced with
       | Error e ->
           (try Sys.remove tmp_path with Sys_error _ -> ());
           Error e
       | Ok () -> (
           try
             Unix.rename tmp_path path;
             Ok ()
           with Unix.Unix_error (e, _, _) ->
             (try Sys.remove tmp_path with Sys_error _ -> ());
             stage_error "file_replace"
               (Printf.sprintf
                  "failed to atomically replace secrets file at %s with %s"
                  path tmp_path)
               e))

let save_file b file passphrase =
  let dir = secrets_dir b in
  let mkdir_result =
    try
      let rec mkdir_p p =
        if p <> "" && p <> "." && not (Sys.file_exists p) then begin
          mkdir_p (Filename.dirname p);
          Unix.mkdir p 0o700
        end
      in
      mkdir_p dir;
      Ok ()
    with Unix.Unix_error (e, _, _) ->
      Error
        (at "directory_create"
           (Printf.sprintf "failed to create secrets dir %s: %s" dir
              (Unix.error_message e)))
  in
  match mkdir_result with
  | Error e -> Error e
  | Ok () ->
      let plaintext = J.to_string (secrets_file_to_json file) in
      let ciphertext =
        Codex_age.encrypt_with_passphrase ~passphrase plaintext
      in
      let path = secrets_path b in
      (match write_file_atomically path ciphertext with
       | Error e -> Error e
       | Ok () ->
           let cache = decrypted_cache b in
           if file.version = secrets_version then
             cache :=
               Some
                 {
                   path;
                   ciphertext_hash = U.sha256 ciphertext;
                   passphrase_hash = U.sha256 passphrase;
                   file;
                 }
           else if
             match !cache with Some c -> c.path = path | None -> false
           then cache := None;
           Ok ())

let set b scope name value =
  if value = "" then Error (at "set" "secret value must not be empty")
  else
    let canonical_key = B.secret_canonical_key scope name in
    let opened =
      match read_snapshot b with
      | Error e -> Error e
      | Ok (Some snap) -> snapshot_open snap
      | Ok None -> (
          match load_or_create_passphrase b with
          | Ok passphrase -> Ok (empty_secrets_file, passphrase)
          | Error e -> Error e)
    in
    match opened with
    | Error e -> Error e
    | Ok (file, passphrase) ->
        let secrets =
          (canonical_key, value)
          :: List.remove_assoc canonical_key file.secrets
        in
        save_file b { file with secrets } passphrase

let get b scope name =
  match read_snapshot b with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some snap) -> snapshot_get snap scope name

let delete b scope name =
  let canonical_key = B.secret_canonical_key scope name in
  match read_snapshot b with
  | Error e -> Error e
  | Ok None -> Ok false
  | Ok (Some snap) -> (
      match snapshot_open snap with
      | Error e -> Error e
      | Ok (file, passphrase) ->
          let removed = List.mem_assoc canonical_key file.secrets in
          if not removed then Ok false
          else
            match
              save_file b
                { file with secrets = List.remove_assoc canonical_key file.secrets }
                passphrase
            with
            | Ok () -> Ok true
            | Error e -> Error e)

let list b scope_filter =
  match read_snapshot b with
  | Error e -> Error e
  | Ok None -> Ok []
  | Ok (Some snap) -> (
      match snapshot_open snap with
      | Error e -> Error e
      | Ok (file, _) ->
          let keys =
            List.sort String.compare (List.map fst file.secrets)
          in
          Ok
            (List.filter_map
               (fun canonical_key ->
                 match parse_canonical_key canonical_key with
                 | None -> None (* upstream warns and skips *)
                 | Some (scope, name) -> (
                     match scope_filter with
                     | Some filter when filter <> scope -> None
                     | _ -> Some (scope, name)))
               keys))
