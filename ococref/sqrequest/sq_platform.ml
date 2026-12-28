(* Platform interface for the standalone sqrequest program.
   It cannot link the main program's Platform library (separate
   binary, size/fingerprint isolation), so this mirrors the
   same contract for the pieces sqrequest needs: identity,
   CSPRNG, CA anchors, socket timeout encoding.  Keep the
   policy shapes in sync with lib/platform.ml Platform.Ca. *)

type os = Windows | Cygwin | Darwin | Linux | Other_unix

let os =
  match Sys.os_type with
  | "Win32" -> Windows
  | "Cygwin" -> Cygwin
  | _ -> (
      (* No uname stub in this binary; the bundle candidates
         below cover Darwin/Linux alike, and identity beyond
         Windows only selects CA bundle paths. *)
      try
        let ic = open_in "/etc/ssl/cert.pem" in
        close_in ic;
        if Sys.file_exists "/System/Library/CoreServices" then Darwin
        else Linux
      with Sys_error _ -> Linux)

let is_windows = os = Windows

module Random = struct
  (* BCryptGenRandom on Windows, /dev/urandom on POSIX
     (sq_stubs.c). *)
  external bytes : int -> bytes = "caml_sq_random_bytes"

  let string n = Bytes.to_string (bytes n)
end

module Ca = struct
  (* Windows ROOT store via crypt32 as PEM; None elsewhere
     (sq_stubs.c). *)
  external system_store_pem : unit -> string option
    = "caml_sq_system_ca_pem"

  let env_vars = [ "SQREQUEST_CA_FILE"; "SSL_CERT_FILE" ]

  let bundle_candidates_for = function
    | Windows -> []
    | Darwin -> [ "/etc/ssl/cert.pem" ]
    | Linux | Cygwin | Other_unix ->
        [
          "/etc/ssl/certs/ca-certificates.crt";
          "/etc/pki/tls/certs/ca-bundle.crt";
          "/etc/ssl/cert.pem";
        ]
end

(* OCaml win32unix passes a struct timeval to setsockopt, but
   Windows SO_RCVTIMEO/SO_SNDTIMEO expect a DWORD millisecond
   count and read tv_sec as milliseconds (60.0 -> 60ms, CI
   gate ETIMEDOUT); encode the millisecond count in the
   tv_sec field there. *)
let sockopt_timeout_value secs =
  if is_windows then float_of_int (int_of_float (secs *. 1000.)) else secs
