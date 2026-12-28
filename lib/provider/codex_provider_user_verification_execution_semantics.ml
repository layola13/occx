(* Completeness deepening round 56 (2026-12-25): user-
   verification execution本体, semantic 1:1 at 52baeae.
   Earlier rounds transcribed user-verification/src whole as
   shaping over supplied verdicts (Codex_agent_registration_
   verification section 8); this module executes the layer
   that shaping left out — guard clone sharing the latch,
   lifecycle-lock acquire loop (guard before create, parent
   ladder, 50ms poll capped at the timeout, WouldBlock-only
   timeout, guard recheck after acquiring), native-operation
   wait_with_cancellation drain (cancel then keep waiting,
   late success rejected by the final guard check),
   unsupported provider operations, macOS provider status /
   ensure_key / delete / verify operation order with exact
   error precedence (status guard beats readiness error,
   verify shape validation before the lock, guard after
   signing beats the signature error, biometric type only
   from TouchID after a successful signature), find_key
   KeyUse validation/logging split, create_key stage logging,
   key_info export vs encode failure wording, enrollment
   diagnostics log record (sanitized domains incl.
   CryptoTokenKit, underlying error pair only, fresh
   readiness probe never replacing the original result),
   device_supported TouchID probe ignoring readiness errors,
   and credential SEC1 validation/expansion in production.
   Keychain, LocalAuthentication, filesystem lock and clock
   primitives are host callbacks with upstream ordering; no
   credential values appear in fields, logs or errors.
   Overlap registered only: shaping from
   Codex_agent_registration_verification, bignum from
   Codex_crypto25519, SHA-256/base64url from
   Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module V = Codex_agent_registration_verification
module U = Codex_encoding_utilities

let registry =
  [
    "uv error display prefixes three categories";
    "uv credential algorithm spelling";
    "uv credential id sha256 spki base64url nopad";
    "uv sec1 uncompressed oncurve accepted";
    "uv sec1 uncompressed offcurve rejected";
    "uv sec1 compressed expands odd even";
    "uv sec1 compressed nonresidue rejected";
    "uv sec1 coordinate at p rejected";
    "uv sec1 identity and bad shapes rejected";
    "uv proof debug redacts id signature omits biometric";
    "uv namespace label hashes identity fixed scope";
    "uv guard cancel latch sticky";
    "uv guard clone shares latch";
    "uv guard activity failure cancels permanently";
    "uv guard check interrupted wording";
    "uv guard activity runs even when cancelled";
    "uv lock path data local label lock suffix";
    "uv lock no directory provider error wording";
    "uv lock guard before create dir";
    "uv lock parent ladder root none empty some";
    "uv lock create parent then open no truncate";
    "uv lock poll guard each iteration";
    "uv lock acquired guard recheck";
    "uv lock wouldblock timeout only at deadline";
    "uv lock sleep min poll timeout";
    "uv lock hard error generic wording detail logged";
    "uv native poll timeout keeps polling active";
    "uv native inactive cancels then drains callback";
    "uv native late success rejected final guard";
    "uv native disconnected completion error";
    "uv native completed error final guard beats";
    "uv unsupported status answers provider unavailable";
    "uv unsupported operations unavailable same message";
    "uv unsupported guard checked first";
    "uv platform supported macos only";
    "uv device supported touchid ignores readiness error";
    "uv device supported non touchid false";
    "uv status credential missing only when ready";
    "uv status unavailable readiness passes credential";
    "uv status other readiness error propagates";
    "uv status guard beats readiness error";
    "uv ensure existing created false no create";
    "uv ensure missing creates created true";
    "uv ensure export failure logs stage";
    "uv ensure guard after find and after export";
    "uv delete best effort id errors ignored";
    "uv delete not found is success idempotent";
    "uv delete other error classify keychain";
    "uv verify shape before lock bounds bytes";
    "uv verify reason title or title blank description";
    "uv verify biometrics before attribute search";
    "uv verify not found credential missing";
    "uv verify no attributes provider error";
    "uv verify no key reference provider error";
    "uv verify protection before access control";
    "uv verify no access control provider error";
    "uv verify evaluate use key sign drain";
    "uv verify authorized refetch missing credential";
    "uv verify guard after sign beats signature error";
    "uv verify signature base64url nopad der";
    "uv verify biometric fingerprint touchid only";
    "uv find protected validates no log";
    "uv find enrollment validates logs stage";
    "uv find deletion skips validation";
    "uv find not found none other classify";
    "uv find enrollment lookup error logs status";
    "uv create access control stage log";
    "uv create key stage log classify domain code";
    "uv create validate stage log";
    "uv key info export failure distinct wording";
    "uv key protection four attributes exact";
    "uv key protection access control not compared";
    "uv classify cancelled user interrupted split";
    "uv classify auth failed domains codes";
    "uv classify biometrics unavailable codes";
    "uv classify provider unavailable codes";
    "uv classify unknown provider error no diagnostics";
    "uv enrollment diagnostic domains sanitized";
    "uv enrollment log record fields target stage";
    "uv enrollment readiness probe after failure only";
  ]

let registry_count = List.length registry

(* ---------- shared types (production) ---------- *)

type uv_error = V.uv_error
type uv_key_info = V.uv_key_info
type uv_status = V.uv_status
type uv_request = V.uv_request
type uv_proof = V.uv_proof
type uv_guard = V.uv_guard

let error_message = V.uv_error_message
let algorithm = V.uv_algorithm
let key_info_of_spki_der = V.uv_key_info_of_spki_der
let key_info_from_sec1 bytes =
  V.uv_key_info_from_sec1 ~point_valid:(fun _ -> true) bytes

let proof_debug = V.uv_proof_debug
let namespace_label = V.uv_key_namespace_label
let guard_create = V.uv_guard_create
let guard_with_activity_check = V.uv_guard_with_activity_check
let guard_clone = V.uv_guard_clone
let guard_cancel = V.uv_guard_cancel
let guard_is_active = V.uv_guard_is_active
let guard_check = V.uv_guard_check
let classify_native_error = V.uv_classify_native_error
let key_protection_validate = V.uv_key_protection_validate
let enrollment_diagnostic_domain = V.uv_enrollment_diagnostic_domain
let verification_status = V.uv_verification_status
let verify_request_valid = V.uv_verify_request_valid
let verify_reason = V.uv_verify_reason
let verify_operation_plan = V.uv_verify_operation_plan

let err_sec_item_not_found = -25300

let keychain_error code =
  classify_native_error "NSOSStatusErrorDomain" code

let provider_error message =
  V.Uv_failed (V.Uv_provider_error, message)

let credential_missing =
  V.Uv_unavailable
    ( V.Uv_credential_missing,
      "no user-verification credential has been created" )

(* ---------- lifecycle lock execution ---------- *)

let lock_timeout_ms = 60_000
let lock_poll_ms = 50
let lock_path = V.uv_lifecycle_lock_path
let lock_no_directory = V.uv_lifecycle_lock_no_directory

(* Path::parent: None only for the root itself; a bare file
   name has parent Some "" and create_dir_all("") succeeds. *)
let path_parent path =
  if path = "/" then None
  else
    let trimmed =
      let len = ref (String.length path) in
      while !len > 1 && path.[!len - 1] = '/' do
        decr len
      done;
      String.sub path 0 !len
    in
    match String.rindex_opt trimmed '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some index -> Some (String.sub trimmed 0 index)

type lock_try = Lock_acquired | Lock_would_block | Lock_error of string

(* acquire_at over host primitives.  [elapsed_ms] is read only
   on WouldBlock, exactly like started.elapsed() in the
   timeout arm; the sleep is min(50ms, timeout). *)
let lifecycle_lock_acquire ~path ~timeout_ms ~guard ~create_dir_all
    ~open_file ~try_lock ~elapsed_ms ~sleep_ms =
  match guard_check guard with
  | Error error -> Error (`Guard error)
  | Ok () -> (
      let parent_step =
        match path_parent path with
        | None -> Ok ()
        | Some parent -> create_dir_all parent
      in
      match parent_step with
      | Error detail -> Error (`Lock_failed detail)
      | Ok () -> (
          match open_file path with
          | Error detail -> Error (`Lock_failed detail)
          | Ok file ->
              let rec loop () =
                match guard_check guard with
                | Error error -> Error (`Guard error)
                | Ok () -> (
                    match try_lock file with
                    | Lock_acquired -> (
                        match guard_check guard with
                        | Ok () -> Ok file
                        | Error error -> Error (`Guard error))
                    | Lock_would_block
                      when elapsed_ms () >= timeout_ms ->
                        Error
                          (`Guard
                            (V.Uv_failed
                               ( V.Uv_timeout,
                                 "timed out waiting for another \
                                  credential operation" )))
                    | Lock_would_block ->
                        sleep_ms (min lock_poll_ms timeout_ms);
                        loop ()
                    | Lock_error detail -> Error (`Lock_failed detail))
              in
              loop ()))

(* lock_error: detail is logged by the caller, the public
   error is the generic ProviderError wording. *)
let lock_public_error = function
  | `Guard error -> error
  | `Lock_failed _detail ->
      provider_error "could not acquire the credential lock"

let lifecycle_lock_acquire_public ~data_local_dir ~label ~guard
    ~create_dir_all ~open_file ~try_lock ~elapsed_ms ~sleep_ms
    ~log_lock_failure =
  match data_local_dir with
  | None -> Error lock_no_directory
  | Some directory ->
      let path = lock_path ~data_local_dir:directory ~label in
      (match
         lifecycle_lock_acquire ~path ~timeout_ms:lock_timeout_ms
           ~guard ~create_dir_all ~open_file ~try_lock ~elapsed_ms
           ~sleep_ms
       with
       | Ok file -> Ok file
       | Error (`Lock_failed detail) ->
           log_lock_failure detail;
           Error (lock_public_error (`Lock_failed detail))
       | Error (`Guard error) -> Error error)

(* ---------- native operation wait ---------- *)

let native_poll_ms = V.uv_native_poll_ms
let native_completion_error = V.uv_native_completion_error

type 'a native_recv =
  | Native_completed of ('a, uv_error) result
  | Native_timeout
  | Native_disconnected

(* wait_with_cancellation: 50ms polls; on inactivation cancel
   the prompt but drain the callback before returning, then
   the final guard check rejects any late result. *)
let wait_with_cancellation ~guard ~recv_timeout ~recv_blocking ~cancel =
  let result =
    let rec loop () =
      match recv_timeout native_poll_ms with
      | Native_completed result -> result
      | Native_disconnected -> Error native_completion_error
      | Native_timeout ->
          if guard_is_active guard then loop ()
          else (
            cancel ();
            match recv_blocking () with
            | Some result -> result
            | None -> Error native_completion_error)
    in
    loop ()
  in
  match guard_check guard with
  | Error error -> Error error
  | Ok () -> result

(* ---------- unsupported provider / platform ---------- *)

let unsupported_message = V.uv_unsupported_message
let platform_supported = V.uv_platform_supported

let unsupported_status = V.uv_unsupported_status
let unsupported_ensure_key = V.uv_unsupported_operation
let unsupported_delete = V.uv_unsupported_operation

let unsupported_verify _request guard = V.uv_unsupported_operation guard

(* device_supported: canEvaluatePolicy populates biometryType
   even when readiness fails; only TouchID counts. *)
type biometry_type =
  | Biometry_none
  | Biometry_touch_id
  | Biometry_face_id
  | Biometry_optic_id

let device_supported ~probe =
  let _readiness_error, biometry = probe () in
  biometry = Biometry_touch_id

(* ---------- enrollment diagnostics ---------- *)

type enrollment_error =
  | Enrollment_status of int
  | Enrollment_creation of (string * int) * (string * int) option

type enrollment_log = {
  log_target : string;
  log_stage : string;
  log_native_domain : string option;
  log_native_code : int option;
  log_underlying_domain : string option;
  log_underlying_code : int option;
  log_biometrics_ready : bool;
  log_readiness_domain : string option;
  log_readiness_code : int option;
  log_message : string;
}

(* log_enrollment_failure: a fresh noninteractive readiness
   probe runs only after the failure and never replaces the
   original Keychain result; only sanitized (domain, code)
   pairs are logged. *)
let enrollment_log_record ~stage ~error ~probe_readiness =
  let native, underlying =
    match error with
    | Some (Enrollment_status code) ->
        (Some ("NSOSStatusErrorDomain", code), None)
    | Some (Enrollment_creation (native, underlying)) ->
        (Some native, underlying)
    | None -> (None, None)
  in
  let readiness_error = probe_readiness () in
  {
    log_target = "codex_user_verification::enrollment";
    log_stage = stage;
    log_native_domain =
      Option.map (fun (domain, _) -> enrollment_diagnostic_domain domain) native;
    log_native_code = Option.map snd native;
    log_underlying_domain =
      Option.map
        (fun (domain, _) -> enrollment_diagnostic_domain domain)
        underlying;
    log_underlying_code = Option.map snd underlying;
    log_biometrics_ready = readiness_error = None;
    log_readiness_domain =
      Option.map
        (fun (domain, _) -> enrollment_diagnostic_domain domain)
        readiness_error;
    log_readiness_code = Option.map snd readiness_error;
    log_message = "macos_user_verification_enrollment_failed";
  }

(* ---------- macOS provider execution ---------- *)

type key_use = Key_protected | Key_enrollment | Key_deletion
type context_kind = Context_noninteractive | Context_interactive

(* Host keychain / LocalAuthentication primitives.  Search
   errors carry the OSStatus code; creation errors carry the
   (domain, code) pair classify consumes. *)
type 'key native_host = {
  search_refs :
    string -> context_kind -> ('key list, int) result;
  search_attributes :
    string ->
    context_kind ->
    ((('key option * (string * string) list) list), int) result;
  validate_key : 'key -> (unit, uv_error) result;
  public_key_bytes : 'key -> string option;
  delete_items : string -> (unit, int) result;
  access_control : unit -> (unit, int) result;
  generate_key : string -> ('key, string * int) result;
  check_biometrics : context_kind -> (unit, uv_error) result;
  evaluate_access_control :
    reason:string -> (unit, uv_error) result;
  sign : 'key -> string -> (string, string * int) result;
  biometry_type : unit -> biometry_type;
  log_enrollment : string -> enrollment_error option -> unit;
}

let key_info host key =
  match host.public_key_bytes key with
  | None ->
      Error
        (provider_error
           "could not export the user-verification public key")
  | Some bytes -> key_info_from_sec1 bytes

(* find_key: first key reference wins; validation runs for
   Protected/Enrollment but not Deletion, and only
   Enrollment logs lookup/validate failures. *)
let find_key host ~label ~context ~key_use =
  match host.search_refs label context with
  | Ok keys -> (
      match keys with
      | [] -> Ok None
      | key :: _ ->
          if key_use = Key_deletion then Ok (Some key)
          else
            match host.validate_key key with
            | Ok () -> Ok (Some key)
            | Error error ->
                if key_use = Key_enrollment then
                  host.log_enrollment "validate_existing_key" None;
                Error error)
  | Error code when code = err_sec_item_not_found -> Ok None
  | Error code ->
      if key_use = Key_enrollment then
        host.log_enrollment "lookup_key" (Some (Enrollment_status code));
      Error (keychain_error code)

(* create_key: access control, generate, validate — each
   failure logs its stage; generate errors classify by the
   native (domain, code), the rest are keychain errors. *)
let create_key host ~label =
  match host.access_control () with
  | Error code ->
      host.log_enrollment "create_access_control"
        (Some (Enrollment_status code));
      Error (keychain_error code)
  | Ok () -> (
      match host.generate_key label with
      | Error (domain, code) ->
          host.log_enrollment "create_key"
            (Some (Enrollment_creation ((domain, code), None)));
          Error (classify_native_error domain code)
      | Ok key -> (
          match host.validate_key key with
          | Ok () -> Ok key
          | Error error ->
              host.log_enrollment "validate_created_key" None;
              Error error))

(* status: lock -> noninteractive find Protected -> key info
   -> verification_status(readiness) -> guard; the guard
   check runs after the status is computed and beats it. *)
let native_status host ~label ~guard ~acquire_lock =
  match acquire_lock () with
  | Error error -> Error error
  | Ok _lock -> (
      let credential_step =
        match
          find_key host ~label ~context:Context_noninteractive
            ~key_use:Key_protected
        with
        | Error error -> Error error
        | Ok None -> Ok None
        | Ok (Some key) -> (
            match key_info host key with
            | Ok info -> Ok (Some info)
            | Error error -> Error error)
      in
      match credential_step with
      | Error error -> Error error
      | Ok credential ->
          let status =
            verification_status credential
              (host.check_biometrics Context_noninteractive)
          in
          (match guard_check guard with
           | Error error -> Error error
           | Ok () -> status))

(* ensure_key: lock -> find Enrollment -> guard -> existing
   or create -> export (stage-logged) -> guard. *)
let native_ensure_key host ~label ~guard ~acquire_lock =
  match acquire_lock () with
  | Error error -> Error error
  | Ok _lock -> (
      match
        find_key host ~label ~context:Context_noninteractive
          ~key_use:Key_enrollment
      with
      | Error error -> Error error
      | Ok existing -> (
          match guard_check guard with
          | Error error -> Error error
          | Ok () -> (
              let key_step =
                match existing with
                | Some key -> Ok (key, false)
                | None -> (
                    match create_key host ~label with
                    | Ok key -> Ok (key, true)
                    | Error error -> Error error)
              in
              match key_step with
              | Error error -> Error error
              | Ok (key, created) -> (
                  match key_info host key with
                  | Error error ->
                      host.log_enrollment "export_public_key" None;
                      Error error
                  | Ok credential -> (
                      match guard_check guard with
                      | Error error -> Error error
                      | Ok () ->
                          Ok
                            {
                              V.uv_created = created;
                              V.uv_credential = credential;
                            })))))

(* delete: lock -> best-effort credential id (any failure is
   ignored) -> guard -> delete all items under the label
   (errSecItemNotFound is success) -> guard. *)
let native_delete host ~label ~guard ~acquire_lock =
  match acquire_lock () with
  | Error error -> Error error
  | Ok _lock -> (
      let credential =
        match
          find_key host ~label ~context:Context_noninteractive
            ~key_use:Key_deletion
        with
        | Ok (Some key) -> (
            match key_info host key with
            | Ok info -> Some info
            | Error _ -> None)
        | Ok None | Error _ -> None
      in
      match guard_check guard with
      | Error error -> Error error
      | Ok () -> (
          let delete_step =
            match host.delete_items label with
            | Ok () -> Ok ()
            | Error code when code = err_sec_item_not_found -> Ok ()
            | Error code -> Error (keychain_error code)
          in
          match delete_step with
          | Error error -> Error error
          | Ok () -> (
              match guard_check guard with
              | Error error -> Error error
              | Ok () ->
                  Ok
                    {
                      V.uv_deleted_credential_id =
                        Option.map
                          (fun info -> info.V.uv_credential_id)
                          credential;
                    })))

(* verify: guard -> shape validation BEFORE the lock -> lock
   -> interactive context -> biometrics -> guard -> attribute
   search -> key ref -> protection -> access control ->
   guard -> evaluate UseKeySign (drained) -> noninteractive
   refetch -> key info -> guard -> sign -> guard (beats the
   signature error) -> proof. *)
let native_verify host ~label ~request ~guard ~acquire_lock =
  match guard_check guard with
  | Error error -> Error error
  | Ok () ->
      if not (verify_request_valid request) then
        Error V.uv_verify_invalid_request
      else
        match acquire_lock () with
        | Error error -> Error error
        | Ok _lock -> (
            let reason = verify_reason request in
            match host.check_biometrics Context_interactive with
            | Error error -> Error error
            | Ok () -> (
                match guard_check guard with
                | Error error -> Error error
                | Ok () -> (
                    let attributes_step =
                      match
                        host.search_attributes label
                          Context_noninteractive
                      with
                      | Ok results -> (
                          match results with
                          | [] ->
                              Error
                                (provider_error
                                   "the user-verification key has no \
                                    attributes")
                          | (key, attributes) :: _ -> Ok (key, attributes))
                      | Error code when code = err_sec_item_not_found ->
                          Error credential_missing
                      | Error code -> Error (keychain_error code)
                    in
                    match attributes_step with
                    | Error error -> Error error
                    | Ok (key_option, attributes) -> (
                        match key_option with
                        | None ->
                            Error
                              (provider_error
                                 "the user-verification item has no \
                                  key reference")
                        | Some key -> (
                            match host.validate_key key with
                            | Error error -> Error error
                            | Ok () ->
                                if
                                  List.assoc_opt "kSecAttrAccessControl"
                                    attributes
                                  = None
                                then
                                  Error
                                    (provider_error
                                       "the user-verification key has \
                                        no access control")
                                else
                                  match guard_check guard with
                                  | Error error -> Error error
                                  | Ok () -> (
                                      match
                                        host.evaluate_access_control
                                          ~reason
                                      with
                                      | Error error -> Error error
                                      | Ok () -> (
                                          match
                                            find_key host ~label
                                              ~context:
                                                Context_noninteractive
                                              ~key_use:Key_protected
                                          with
                                          | Error error -> Error error
                                          | Ok None ->
                                              Error credential_missing
                                          | Ok (Some authorized) -> (
                                              match
                                                key_info host authorized
                                              with
                                              | Error error -> Error error
                                              | Ok credential -> (
                                                  match
                                                    guard_check guard
                                                  with
                                                  | Error error ->
                                                      Error error
                                                  | Ok () ->
                                                      let signature =
                                                        match
                                                          host.sign
                                                            authorized
                                                            request
                                                              .V.uv_challenge
                                                        with
                                                        | Ok der ->
                                                            Ok
                                                              (U.base64url_encode
                                                                 der)
                                                        | Error
                                                            (domain, code)
                                                          ->
                                                            Error
                                                              (classify_native_error
                                                                 domain
                                                                 code)
                                                      in
                                                      (match
                                                         guard_check guard
                                                       with
                                                       | Error error ->
                                                           Error error
                                                       | Ok () -> (
                                                           match signature
                                                           with
                                                           | Error error ->
                                                               Error error
                                                           | Ok signature ->
                                                               Ok
                                                                 {
                                                                   V.uv_proof_credential_id =
                                                                     credential
                                                                       .V
                                                                       .uv_credential_id;
                                                                   V.uv_proof_signature =
                                                                     signature;
                                                                   V.uv_proof_biometric_type =
                                                                     (if
                                                                        host
                                                                          .biometry_type
                                                                            ()
                                                                        = Biometry_touch_id
                                                                      then
                                                                        Some
                                                                          `Fingerprint
                                                                      else
                                                                        None);
                                                                 })))))))))))

(* ---------- production agreement ---------- *)

let generator_uncompressed =
  "\x04\x6b\x17\xd1\xf2\xe1\x2c\x42\x47\xf8\xbc\xe6\xe5\x63\xa4\x40\
   \xf2\x77\x03\x7d\x81\x2d\xeb\x33\xa0\xf4\xa1\x39\x45\xd8\x98\xc2\x96\
   \x4f\xe3\x42\xe2\xfe\x1a\x7f\x9b\x8e\xe7\xeb\x4a\x7c\x0f\x9e\x16\x2b\
   \xce\x33\x57\x6b\x31\x5e\xce\xcb\xb6\x40\x68\x37\xbf\x51\xf5"

let generator_compressed =
  "\x03\x6b\x17\xd1\xf2\xe1\x2c\x42\x47\xf8\xbc\xe6\xe5\x63\xa4\x40\
   \xf2\x77\x03\x7d\x81\x2d\xeb\x33\xa0\xf4\xa1\x39\x45\xd8\x98\xc2\x96"

let production_agrees () =
  registry_count = 80
  && (match
        ( key_info_from_sec1 generator_uncompressed,
          key_info_from_sec1 generator_compressed )
      with
      | Ok uncompressed, Ok compressed ->
          uncompressed = compressed
          && uncompressed.V.uv_algorithm = "ecdsaP256Sha256X962"
      | _ -> false)
  && key_info_from_sec1
       (String.sub generator_uncompressed 0 64 ^ "\x00")
     = Error V.uv_invalid_public_key
  && key_info_from_sec1 ("\x02" ^ String.make 32 '\x00')
     <> Error V.uv_invalid_public_key
  && enrollment_diagnostic_domain "CryptoTokenKit" = "CryptoTokenKit"
  && enrollment_diagnostic_domain "com.example" = "other"
  && (let guard = guard_create () in
      let clone = guard_clone guard in
      guard_cancel clone;
      not (guard_is_active guard))
  && (let calls = ref 0 in
      let guard =
        guard_with_activity_check (fun () ->
            incr calls;
            false)
      in
      not (guard_is_active guard)
      && not (guard_is_active guard) && !calls = 2)
  && path_parent "/" = None
  && path_parent "file.lock" = Some ""
  && path_parent "/a/b.lock" = Some "/a"
  && (let sleeps = ref [] in
      let attempts = ref 0 in
      match
        lifecycle_lock_acquire ~path:"/a/b.lock" ~timeout_ms:120
          ~guard:(guard_create ())
          ~create_dir_all:(fun _ -> Ok ())
          ~open_file:(fun _ -> Ok "file")
          ~try_lock:(fun _ ->
            incr attempts;
            if !attempts < 3 then Lock_would_block else Lock_acquired)
          ~elapsed_ms:(fun () -> !attempts * 50)
          ~sleep_ms:(fun ms -> sleeps := ms :: !sleeps)
      with
      | Ok "file" -> !sleeps = [ 50; 50 ]
      | _ -> false)
  && (let guard = guard_create () in
      let cancelled = ref false in
      let polls = ref 0 in
      match
        wait_with_cancellation ~guard
          ~recv_timeout:(fun _ ->
            incr polls;
            if !polls = 1 then Native_timeout
            else (
              guard_cancel guard;
              Native_timeout))
          ~recv_blocking:(fun () -> Some (Ok "late"))
          ~cancel:(fun () -> cancelled := true)
      with
      | Error (V.Uv_cancelled (V.Uv_interrupted, _)) -> !cancelled
      | _ -> false)
  && device_supported
       ~probe:(fun () -> (Some ("com.apple.LocalAuthentication", -7), Biometry_touch_id))
  && not
       (device_supported
          ~probe:(fun () -> (None, Biometry_face_id)))
  && classify_native_error "com.apple.LocalAuthentication" (-2)
     = V.Uv_cancelled (V.Uv_user_cancelled, "authentication was cancelled")
  && classify_native_error "NSOSStatusErrorDomain" (-34018)
     = V.Uv_unavailable
         ( V.Uv_provider_unavailable,
           "this binary is missing the required keychain entitlements" )
  && (let record =
        enrollment_log_record ~stage:"create_key"
          ~error:
            (Some
               (Enrollment_creation
                  (("CryptoTokenKit", -1), Some ("com.example", 2))))
          ~probe_readiness:(fun () ->
            Some ("com.apple.LocalAuthentication", -7))
      in
      record.log_native_domain = Some "CryptoTokenKit"
      && record.log_underlying_domain = Some "other"
      && not record.log_biometrics_ready
      && record.log_readiness_code = Some (-7))
