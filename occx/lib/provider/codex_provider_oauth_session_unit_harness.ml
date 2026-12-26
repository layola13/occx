(* Provider unit-test surface, round sixteen registry.
   Semantic 1:1 pins beyond the 698 cases registered in
   UNIT-TEST-VERDICT.md (denominator 1,254): the login
   gateway OAuth session cluster -- oauth_session_tests.rs
   (21), oauth_session_login_tests.rs (13),
   oauth_session_device_tests.rs (8),
   oauth_session_storage_tests.rs (3),
   oauth_session_request_tests.rs (2), oauth/client_tests.rs
   (4) and oauth/authorization_tests.rs (1).  Lion four-class
   split: pure semantic 5 (loopback endpoint validation,
   reserved authorization parameters, config/manager Debug
   redaction, callback state-before-code validation,
   insecure/credentialed endpoint rejection), mock IO 47
   (injected token/device send queue driving the production
   manager, browser callback listener over real loopback
   sockets, device grant polling, temp homes with a mock
   keyring and one-shot gates/errors, real threads for
   concurrent refresh/login/cancellation), blocked 0,
   implementation detail 4 arms (the mid-body policy
   revocation and body-read failure pin at the production
   decode/rejection seams the transport supplies, the
   readiness keyring read runs on the probe thread instead
   of a spawn_blocking pool, and most arms use the plaintext
   File credential store where upstream defaults to the
   encrypted Keyring store; the arms that pin encrypted
   storage, keyring failure, or store identity use Keyring).
   Negative rows are permanent: refresh/device/browser
   credentials never appear in errors, Debug output, or
   status events; query credentials omit echoed diagnostics;
   redirects never forward grants; a rejected or logged-out
   credential never becomes reusable without replacement;
   pending rotation never overwrites a newer external login.
   Synthetic values only. *)

module A = Codex_auth
module H = Codex_http_client
module J = Codex_json
module L = Codex_login_flow
module M = Codex_provider_login_oauth_session_execution_semantics
module OS = Codex_oauth_session_store
module P = Codex_provider_info
module S = Codex_secrets_local
module T = Codex_transport
module U = Codex_encoding_utilities


let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let now () = Int64.of_float (Unix.gettimeofday ())
let future () = Int64.add (now ()) 3600L
let past () = Int64.sub (now ()) 1L

let temp_counter = ref 0

let temp_dir () =
  incr temp_counter;
  let dir =
    Filename.concat
      (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut16-%d-%d-%d" (Unix.getpid ()) !temp_counter
         (int_of_float (Unix.gettimeofday () *. 1000.0) mod 100000000))
  in
  Unix.mkdir dir 0o700;
  dir

let mkdir_p dir =
  let rec go d =
    if d <> "" && d <> "." && not (Sys.file_exists d) then begin
      go (Filename.dirname d);
      try Unix.mkdir d 0o700 with Unix.Unix_error _ -> ()
    end
  in
  go dir

let wait_until ?(timeout = 10.0) condition =
  let deadline = Unix.gettimeofday () +. timeout in
  let rec loop () =
    if condition () then true
    else if Unix.gettimeofday () >= deadline then false
    else begin
      Unix.sleepf 0.01;
      loop ()
    end
  in
  loop ()

(* ---------- mock keyring (passphrase store) ---------- *)

type gate = { entered : bool ref; release : bool ref }

let make_gate () = { entered = ref false; release = ref false }

type mock_keyring = {
  values : (string * string) list ref;
  keyring_mutex : Mutex.t;
  load_gate : gate option ref;
  fail_load_once : string option ref;
}

let make_keyring () =
  {
    values = ref [];
    keyring_mutex = Mutex.create ();
    load_gate = ref None;
    fail_load_once = ref None;
  }

let keyring_load_key keyring ~service:_ ~account =
  let gate =
    Mutex.lock keyring.keyring_mutex;
    let gate = !(keyring.load_gate) in
    keyring.load_gate := None;
    Mutex.unlock keyring.keyring_mutex;
    gate
  in
  (match gate with
   | Some gate ->
       gate.entered := true;
       ignore (wait_until ~timeout:30.0 (fun () -> !(gate.release)))
   | None -> ());
  Mutex.lock keyring.keyring_mutex;
  let fail =
    match !(keyring.fail_load_once) with
    | Some target when target = account ->
        keyring.fail_load_once := None;
        true
    | _ -> false
  in
  let value = List.assoc_opt account !(keyring.values) in
  Mutex.unlock keyring.keyring_mutex;
  if fail then Error "mock keyring load failed" else Ok value

let keyring_save_key keyring ~service:_ ~account ~value =
  Mutex.lock keyring.keyring_mutex;
  keyring.values :=
    (account, value) :: List.remove_assoc account !(keyring.values);
  Mutex.unlock keyring.keyring_mutex;
  Ok ()

let keyring_saved_value keyring account =
  Mutex.lock keyring.keyring_mutex;
  let value = List.assoc_opt account !(keyring.values) in
  Mutex.unlock keyring.keyring_mutex;
  value

(* ---------- mock token/device endpoint ---------- *)

type mock_send = {
  requests : T.http_request list ref;
  send_mutex : Mutex.t;
  handler : (T.http_request -> (T.http_response, string) result) ref;
}

let make_send handler =
  { requests = ref []; send_mutex = Mutex.create (); handler = ref handler }

let send_fn mock (req : T.http_request) =
  Mutex.lock mock.send_mutex;
  mock.requests := !(mock.requests) @ [ req ];
  Mutex.unlock mock.send_mutex;
  !(mock.handler) req

let request_count mock = List.length !(mock.requests)

let json_response status body : (T.http_response, string) result =
  Ok { T.status; headers = []; body }

let form_params (req : T.http_request) =
  U.decode_query (Option.value req.T.body ~default:"")

let param req name = List.assoc_opt name (form_params req)

let is_token_request (req : T.http_request) =
  contains req.T.url "/token"

let is_device_request (req : T.http_request) =
  contains req.T.url "/devicecode"

(* ---------- configs and managers ---------- *)

let base_config ?(store = P.File) ?device () : P.oauth_session_config =
  {
    P.authorization_url = "https://issuer.example.test/authorize";
    token_url = "https://issuer.example.test/token";
    device_authorization_url = device;
    client_id = "codex-test";
    resource = Some "https://gateway.example.test/codex";
    scopes = [ "openid"; "gateway.inference" ];
    redirect_port = None;
    credentials_store = store;
  }

let device_config ?(store = P.File) () =
  base_config ~store ~device:"https://issuer.example.test/devicecode" ()

let loopback_config ?(store = P.File) () : P.oauth_session_config =
  {
    P.authorization_url = "http://127.0.0.1:18080/authorize";
    token_url = "http://127.0.0.1:18080/token";
    device_authorization_url = None;
    client_id = "codex-test";
    resource = None;
    scopes = [];
    redirect_port = None;
    credentials_store = store;
  }

let make_manager ~config ~home ~send ~keyring =
  match
    M.manager_create ~config ~codex_home:home ~factory_id:"ut16" ~send
      ~load_key:(keyring_load_key keyring)
      ~save_key:(keyring_save_key keyring)
      ()
  with
  | Ok manager ->
      M.require_explicit_login manager.M.control;
      manager
  | Error e -> failwith ("manager_create: " ^ e.M.message)

let client ?(store = P.File) ?config handler =
  let home = temp_dir () in
  let keyring = make_keyring () in
  let mock = make_send handler in
  let config = Option.value config ~default:(base_config ~store ()) in
  let manager =
    make_manager ~config ~home ~send:(send_fn mock) ~keyring
  in
  (manager, home, keyring, mock)

let stored ?authorization_id access refresh expires_at : OS.stored_token =
  {
    OS.access_token = access;
    authorization_id;
    refresh_token = refresh;
    expires_at;
  }

let save manager token =
  match M.save_token manager token with
  | Ok () -> ()
  | Error e -> failwith ("save_token: " ^ e.M.message)

let save_token manager access refresh expires_at =
  save manager (stored access refresh (Some expires_at))

let load manager =
  match M.load_token manager with
  | Ok token -> token
  | Error e -> failwith ("load_token: " ^ e.M.message)

let is_error = function Ok _ -> false | Error _ -> true

let error_kind = function
  | Error e -> Some e.M.kind
  | Ok _ -> None

let error_message = function
  | Error e -> e.M.message
  | Ok _ -> ""

(* ---------- loopback HTTP client for the callback listener ---------- *)

let http_get url =
  (* http://127.0.0.1:PORT/path?query *)
  let rest = String.sub url 7 (String.length url - 7) in
  let slash = String.index rest '/' in
  let authority = String.sub rest 0 slash in
  let target = String.sub rest slash (String.length rest - slash) in
  let port =
    match String.split_on_char ':' authority with
    | [ _; port ] -> int_of_string port
    | _ -> failwith "http_get port"
  in
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
  let request =
    Printf.sprintf
      "GET %s HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n" target
  in
  let bytes = Bytes.of_string request in
  let rec write off =
    if off < Bytes.length bytes then
      write (off + Unix.write fd bytes off (Bytes.length bytes - off))
  in
  write 0;
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  (try
     while true do
       let n = Unix.read fd chunk 0 (Bytes.length chunk) in
       if n = 0 then raise End_of_file;
       Buffer.add_subbytes buf chunk 0 n
     done
   with End_of_file -> ());
  Unix.close fd;
  let response = Buffer.contents buf in
  let status =
    match String.split_on_char ' ' response with
    | _ :: code :: _ -> int_of_string code
    | _ -> 0
  in
  (status, response)

let query_of_url url =
  match String.index_opt url '?' with
  | Some i -> U.decode_query (String.sub url (i + 1) (String.length url - i - 1))
  | None -> []

let complete_browser_authorization url =
  let params = query_of_url url in
  let redirect = List.assoc "redirect_uri" params in
  let state = List.assoc "state" params in
  ignore
    (Thread.create
       (fun () ->
         ignore
           (http_get
              (Printf.sprintf "%s?code=browser-authorization-code&state=%s"
                 redirect state)))
       ())

(* ---------- status events ---------- *)

type events = {
  collected : (P.oauth_session_config * M.status) list ref;
  events_mutex : Mutex.t;
}

let subscribe manager =
  let events = { collected = ref []; events_mutex = Mutex.create () } in
  let _unsubscribe =
    M.subscribe_status manager.M.control (fun change ->
        Mutex.lock events.events_mutex;
        events.collected :=
          !(events.collected)
          @ [ (change.M.change_config, change.M.change_status) ];
        Mutex.unlock events.events_mutex)
  in
  events

let drain events =
  Mutex.lock events.events_mutex;
  let collected = !(events.collected) in
  events.collected := [];
  Mutex.unlock events.events_mutex;
  collected

let statuses events = List.map snd (drain events)

let spawn f =
  let result = ref None in
  let thread =
    Thread.create
      (fun () ->
        result :=
          Some (try Ok (f ()) with exn -> Error (Printexc.to_string exn)))
      ()
  in
  (thread, result)

let join_spawn (thread, result) =
  Thread.join thread;
  match !result with
  | Some (Ok value) -> value
  | Some (Error message) -> failwith ("spawned probe: " ^ message)
  | None -> failwith "spawned probe produced no result"

let device_challenge_body =
  "{\"device_code\":\"secret-device-code\",\"user_code\":\"ABCD-EFGH\",\
   \"verification_uri\":\"https://login.example/device\",\"expires_in\":60,\
   \"interval\":1}"

let approved_device_body =
  "{\"access_token\":\"device-access\",\"refresh_token\":\"device-refresh\",\
   \"token_type\":\"Bearer\",\"expires_in\":3600}"

let device_handler token_response req =
  if is_device_request req then json_response 200 device_challenge_body
  else if is_token_request req then token_response req
  else json_response 404 "{}"

