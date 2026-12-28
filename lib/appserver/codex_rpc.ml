(* JSON-RPC wire types transcribed from upstream
   codex-rs/app-server-protocol/src/rpc.rs and error codes from
   codex-rs/app-server/src/error_code.rs (baseline 52baeae).

   Upstream note, verbatim from rpc.rs: "We do not do true JSON-RPC
   2.0, as we neither send nor expect the \"jsonrpc\": \"2.0\" field."
   So request = {"id":..,"method":..,"params":..?,"trace":..?},
   notification = {"method":..,"params":..?},
   response = {"id":..,"result":..},
   error = {"error":{"code":..,"data":..?,"message":..},"id":..}
   (field order follows the serde struct declaration order). *)

module J = Codex_json

(* pub const JSONRPC_VERSION: &str = "2.0"; (unused on the wire) *)
let jsonrpc_version = "2.0"

(* #[serde(untagged)] pub enum RequestId { String(String), Integer(i64) } *)
type request_id = String_id of string | Integer_id of int64

let request_id_to_json = function
  | String_id s -> J.String s
  | Integer_id n -> J.Number (Int64.to_string n)

let request_id_of_json = function
  | J.String s -> Some (String_id s)
  | J.Number text -> (
      try Some (Integer_id (Int64.of_string text)) with _ -> None)
  | _ -> None

let request_id_to_string = function
  | String_id s -> s
  | Integer_id n -> Int64.to_string n

(* pub struct JSONRPCErrorError { code: i64, data: Option<Value>,
   message: String } *)
type error = { code : int; message : string; data : J.t option }

let error_to_json e =
  let fields = [ ("code", J.int e.code) ] in
  let fields =
    match e.data with
    | None -> fields
    | Some data -> fields @ [ ("data", data) ]
  in
  J.Object (fields @ [ ("message", J.String e.message) ])

(* error_code.rs constants, verbatim. *)
let invalid_request_error_code = -32600
let method_not_found_error_code = -32601
let invalid_params_error_code = -32602
let internal_error_code = -32603
let overloaded_error_code = -32001
let input_too_large_error_code = "input_too_large"

let make_error code message = { code; message; data = None }
let invalid_request message = make_error invalid_request_error_code message
let method_not_found message = make_error method_not_found_error_code message
let invalid_params message = make_error invalid_params_error_code message
let internal_error message = make_error internal_error_code message

(* error_code.rs::server_draining_error *)
let server_draining_error () =
  {
    (invalid_request "Server is draining; retry after reconnecting") with
    data = Some (J.Object [ ("reason", J.String "serverShuttingDown") ]);
  }

(* app-server-transport transport/mod.rs overload error, verbatim. *)
let overloaded_error () =
  make_error overloaded_error_code "Server overloaded; retry later."

(* experimental_api.rs::experimental_required_message, verbatim:
   format!("{reason} requires experimentalApi capability") *)
let experimental_required_message reason =
  reason ^ " requires experimentalApi capability"

(* #[serde(untagged)] pub enum JSONRPCMessage
     { Request, Notification, Response, Error } *)
type message =
  | Request of {
      id : request_id;
      method_ : string;
      params : J.t option;
      trace : J.t option;
    }
  | Notification of { method_ : string; params : J.t option }
  | Response of { id : request_id; result : J.t }
  | Error_message of { id : request_id; error : error }

let message_to_json = function
  | Request { id; method_; params; trace } ->
      let fields =
        [ ("id", request_id_to_json id); ("method", J.String method_) ]
      in
      let fields =
        match params with
        | None -> fields
        | Some p -> fields @ [ ("params", p) ]
      in
      let fields =
        match trace with
        | None -> fields
        | Some t -> fields @ [ ("trace", t) ]
      in
      J.Object fields
  | Notification { method_; params } ->
      let fields = [ ("method", J.String method_) ] in
      let fields =
        match params with
        | None -> fields
        | Some p -> fields @ [ ("params", p) ]
      in
      J.Object fields
  | Response { id; result } ->
      J.Object [ ("id", request_id_to_json id); ("result", result) ]
  | Error_message { id; error } ->
      J.Object
        [ ("error", error_to_json error); ("id", request_id_to_json id) ]

(* Untagged decode in upstream variant order (unit
   round 19): Request, Notification, Response, Error,
   first variant whose required fields decode wins.
   A malformed trace or an id that is neither string
   nor i64 fails only the Request variant, so a
   string-method line falls through to the log-only
   Notification (no execution, no response); a
   non-string method can still decode as Response or
   Error.  Returns None when serde would fail every
   variant; the transport then drops the line
   (parse_incoming_message logs "Failed to deserialize
   JSONRPCMessage: {err}" and returns None). *)
module EF = Codex_appserver_unit_envelope_fallthrough_value_semantics
module DK = Codex_appserver_unit_duplicate_key_value_semantics

(* Envelope parse preserves members for duplicate
   struct arms (unit round 20); Value subtrees are
   serde_json::Value maps, last value wins (round 17),
   normalized before typed decode/guards/side effects. *)
let value_field key json =
  match J.find key json with
  | Some v -> Some (DK.normalize_value v)
  | None -> None

let message_of_json json =
  let id =
    match J.find "id" json with
    | Some v -> request_id_of_json v
    | None -> None
  in
  match (EF.classify_envelope json, id, J.string_field "method" json) with
  | EF.Request, Some id, Some method_ ->
      Some
        (Request
           {
             id;
             method_;
             params = value_field "params" json;
             trace = value_field "trace" json;
           })
  | EF.Notification, _, Some method_ ->
      Some (Notification { method_; params = value_field "params" json })
  | EF.Response, Some id, _ -> (
      match value_field "result" json with
      | Some result -> Some (Response { id; result })
      | None -> None)
  | EF.Error_message, Some id, _ -> (
      match J.find "error" json with
      | Some (J.Object _ as e) -> (
          match (J.find "code" e, J.string_field "message" e) with
          | Some (J.Number code), Some message ->
              let code =
                try int_of_string code
                with _ ->
                  (* i64 code outside OCaml int range:
                     clamp (implementation detail) *)
                  if String.length code > 0 && code.[0] = '-' then
                    min_int
                  else max_int
              in
              Some
                (Error_message
                   { id; error = { code; message; data = value_field "data" e } })
          | _ -> None)
      | _ -> None)
  | _ -> None
