(* Keyring credential store, second-pass breadth.
   Upstream: keyring-store/src/lib.rs (KeyringStore trait,
   DefaultKeyringStore, CredentialStoreError),
   keyring-store/src/error_kind.rs (io kind classification),
   keyring-store/src/secret_service_read.rs (Linux Secret
   Service read path), login/src/auth/storage.rs (KEYRING_SERVICE
   "Codex Auth", compute_store_key "cli|<sha256[..16]>").
   Reuse: ococ has no OS keyring module (auth is file-based), so
   this is new code; mechanism on Linux is the libsecret
   `secret-tool` CLI (same Secret Service D-Bus API the upstream
   keyring crate uses), driven as a subprocess with the secret on
   stdin only — never argv, never logged. When secret-tool is
   absent the store reports unavailable, matching upstream
   NoStorageAccess behaviour for Auto-mode fallback. *)

type credential_store_error =
  | No_entry
  | Bad_encoding
  | Ambiguous of int
  | Too_long
  | Locked
  | Unavailable
  (* KeyringError::PlatformFailure carrying an io::Error: the
     typed kind survives classification (error_kind.rs walks
     the source chain), the cause renders in Display/Debug. *)
  | Platform_failure of string * string
  | Other of string

let credential_store_error_to_string = function
  | No_entry -> "No matching entry found in secure storage"
  | Bad_encoding -> "Data is not UTF-8 encoded"
  | Ambiguous n -> Printf.sprintf "Entry is matched by %d credentials" n
  | Too_long -> "The credential value is too long for secure storage"
  | Locked -> "The secret service collection is locked"
  | Unavailable -> "Secure storage is unavailable"
  | Platform_failure (_, cause) ->
      "Platform secure storage failure: " ^ cause
  | Other msg -> msg

(* error_kind.rs classify: Locked -> WouldBlock,
   Unavailable -> NotConnected, a platform failure carrying an
   io::Error keeps that error's kind, else Other. *)
type io_error_kind =
  | Would_block
  | Not_connected
  | Permission_denied_kind
  | Other_kind

let classify = function
  | Locked -> Would_block
  | Unavailable -> Not_connected
  | Platform_failure ("PermissionDenied", _) -> Permission_denied_kind
  | Platform_failure ("NotConnected", _) -> Not_connected
  | Platform_failure ("WouldBlock", _) -> Would_block
  | _ -> Other_kind

(* io::ErrorKind spelling of the classified error, for callers
   building an io error from a credential-store failure. *)
let credential_store_error_kind_name error =
  match error with
  | Platform_failure (kind, _) -> kind
  | _ -> (
      match classify error with
      | Would_block -> "WouldBlock"
      | Not_connected -> "NotConnected"
      | Permission_denied_kind -> "PermissionDenied"
      | Other_kind -> "Other")

(* failure_reason telemetry strings, verbatim. *)
let failure_reason = function
  | Bad_encoding -> Some "bad_encoding"
  | Ambiguous _ -> Some "ambiguous"
  | Too_long -> Some "too_long"
  | _ -> None

(* error_kind.rs native-code arms, walked down the error chain
   without examining messages: macOS errSec codes, Windows
   credential error codes, Linux secret-service Locked /
   Unavailable.  Ambiguous stays Other (NoStorageAccess alone
   does not prove a locked store). *)
type native_error_kind =
  | Kind_not_connected
  | Kind_permission_denied
  | Kind_unsupported
  | Kind_timed_out
  | Kind_would_block
  | Kind_other

let classify_macos_code = function
  | -25291 -> Kind_not_connected (* errSecNotAvailable *)
  | -25292 | -25293 -> Kind_permission_denied
  | -4 -> Kind_unsupported (* errSecUnimplemented *)
  | _ -> Kind_other

let classify_windows_code = function
  | 1312 -> Kind_not_connected (* ERROR_NO_SUCH_LOGON_SESSION *)
  | 5 -> Kind_permission_denied (* ERROR_ACCESS_DENIED *)
  | 50 -> Kind_unsupported (* ERROR_NOT_SUPPORTED *)
  | 1460 -> Kind_timed_out (* ERROR_TIMEOUT *)
  | _ -> Kind_other

let classify_secret_service = function
  | `Locked -> Some Kind_would_block
  | `Unavailable -> Some Kind_not_connected
  | `Other -> None

(* failure_reason macOS native arms (PlatformFailure /
   NoStorageAccess carrying a security-framework error). *)
let failure_reason_macos_code = function
  | -25299 -> Some "duplicate_entry"
  | -25308 -> Some "interaction_not_allowed"
  | -128 -> Some "user_canceled"
  | _ -> None

(* secret_service_read.rs headless gate: the no-dialog read
   only runs with no DISPLAY/WAYLAND_DISPLAY and a credential
   whose target attribute is exactly "default"; every other
   shape falls back to the entry's own get_password. *)
let secret_service_headless_gate ~has_display ~target =
  (not has_display) && target = Some "default"

module type KEYRING_STORE = sig
  val load :
    service:string -> account:string -> (string option, credential_store_error) result

  val save :
    service:string ->
    account:string ->
    value:string ->
    (unit, credential_store_error) result

  val delete :
    service:string -> account:string -> (bool, credential_store_error) result
end

(* In-memory store: upstream Ephemeral mode + tests. *)
module Memory_store : KEYRING_STORE = struct
  let table : (string * string, string) Hashtbl.t = Hashtbl.create 16

  let load ~service ~account = Ok (Hashtbl.find_opt table (service, account))

  let save ~service ~account ~value =
    Hashtbl.replace table (service, account) value;
    Ok ()

  let delete ~service ~account =
    let existed = Hashtbl.mem table (service, account) in
    Hashtbl.remove table (service, account);
    Ok existed
end

(* secret-tool subprocess store (Linux Secret Service).
   Attributes: service=<service> username=<account>
   target=default, label "<service>" — the same attribute
   triple upstream's keyring crate writes and its headless
   secret-service read searches by. *)
let find_secret_tool () =
  match Sys.getenv_opt "OCCX_SECRET_TOOL_PATH" with
  | Some p when p <> "" -> Some p
  | _ -> (
      match Sys.getenv_opt "PATH" with
      | None -> None
      | Some path ->
          String.split_on_char ':' path
          |> List.find_map (fun dir ->
                 let p = Filename.concat dir "secret-tool" in
                 try
                   Unix.access p [ Unix.X_OK ];
                   Some p
                 with Unix.Unix_error _ -> None))

let run_secret_tool args stdin_data =
  match find_secret_tool () with
  | None -> Error Unavailable
  | Some prog -> (
      let stdin_r, stdin_w = Unix.pipe () in
      let stdout_r, stdout_w = Unix.pipe () in
      let stderr_r, stderr_w = Unix.pipe () in
      List.iter Unix.set_close_on_exec [ stdin_w; stdout_r; stderr_r ];
      let pid =
        Unix.create_process prog (Array.of_list (prog :: args)) stdin_r
          stdout_w stderr_w
      in
      Unix.close stdin_r;
      Unix.close stdout_w;
      Unix.close stderr_w;
      (match stdin_data with
      | Some data ->
          let b = Bytes.of_string data in
          let rec go off =
            if off < Bytes.length b then
              go (off + Unix.write stdin_w b off (Bytes.length b - off))
          in
          (try go 0 with Unix.Unix_error _ -> ())
      | None -> ());
      Unix.close stdin_w;
      let read_all fd =
        let buf = Buffer.create 1024 in
        let chunk = Bytes.create 4096 in
        (try
           let rec go () =
             let n = Unix.read fd chunk 0 (Bytes.length chunk) in
             if n > 0 then begin
               Buffer.add_subbytes buf chunk 0 n;
               go ()
             end
           in
           go ()
         with Unix.Unix_error _ -> ());
        Buffer.contents buf
      in
      let out = read_all stdout_r in
      Unix.close stdout_r;
      let err = read_all stderr_r in
      Unix.close stderr_r;
      let _, status = Unix.waitpid [] pid in
      match status with
      | Unix.WEXITED 0 -> Ok out
      | _ ->
          let lower = String.lowercase_ascii err in
          let contains sub =
            let n = String.length lower and m = String.length sub in
            let rec go i =
              i + m <= n && (String.sub lower i m = sub || go (i + 1))
            in
            go 0
          in
          if contains "locked" then Error Locked
          else if contains "no such" || contains "not found" then
            Error No_entry
          else if status = Unix.WEXITED 1 && String.trim err = "" then
            Error No_entry
          else Error (Other (String.trim err)))

module Secret_service_store : KEYRING_STORE = struct
  let load ~service ~account =
    match
      run_secret_tool
        [ "lookup"; "service"; service; "username"; account; "target"; "default" ]
        None
    with
    | Ok value ->
        (* secret-tool appends a trailing newline *)
        let value =
          if value <> "" && value.[String.length value - 1] = '\n' then
            String.sub value 0 (String.length value - 1)
          else value
        in
        Ok (Some value)
    | Error No_entry -> Ok None
    | Error e -> Error e

  let save ~service ~account ~value =
    match
      run_secret_tool
        [
          "store";
          "--label=" ^ service;
          "service";
          service;
          "username";
          account;
          "target";
          "default";
        ]
        (Some value)
    with
    | Ok _ -> Ok ()
    | Error e -> Error e

  let delete ~service ~account =
    match load ~service ~account with
    | Ok None -> Ok false
    | Error e -> Error e
    | Ok (Some _) -> (
        match
          run_secret_tool
            [ "clear"; "service"; service; "username"; account; "target";
              "default" ]
            None
        with
        | Ok _ -> Ok true
        | Error No_entry -> Ok false
        | Error e -> Error e)
end

let keyring_available () = find_secret_tool () <> None

(* ---------- login/src/auth/storage.rs key derivation ---------- *)

let keyring_service = "Codex Auth"
let codex_auth_secret_name = "CODEX_AUTH"

(* compute_store_key: "cli|" + first 16 hex chars of
   sha256(canonical codex_home path). *)
let compute_store_key codex_home =
  let canonical =
    try Unix.realpath codex_home with Unix.Unix_error _ -> codex_home
  in
  let digest = Codex_encoding_utilities.sha256 canonical in
  let hex =
    let buf = Buffer.create 64 in
    String.iter
      (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      digest;
    Buffer.contents buf
  in
  "cli|" ^ String.sub hex 0 16

(* Secrets keyring backend: Codex_secrets_local. *)
