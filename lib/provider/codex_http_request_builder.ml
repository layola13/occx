(* HTTP request builder / draft, native-roots loader and
   custom-CA client-build fallback.
   Upstream: http-client/src/{request_builder,request_draft,
   native_roots,client_builder}.rs.  Split from
   Codex_http_engine (included back there) to keep both files
   under the size cap. *)

module Builder_hc = Codex_http_client
module Builder_uu = Codex_encoding_utilities

(* ---------- request_builder.rs / request_draft.rs ---------- *)

type draft_header = {
  draft_name : string;
  draft_value : string;
  draft_sensitive : bool;
}

type header_update =
  | Replace_headers of draft_header list
  | Append_header of draft_header

type request_builder = {
  builder_meth : string;
  builder_url : string;
  builder_updates : header_update list;
  builder_body : string option;
  builder_timeout_ms : int64 option;
  builder_same_origin_only : bool;
  builder_protects_sensitive : bool;
  builder_error : string option;
}

let request_builder_create ~protects_sensitive meth url =
  {
    builder_meth = meth;
    builder_url = url;
    builder_updates = [];
    builder_body = None;
    builder_timeout_ms = None;
    builder_same_origin_only = false;
    builder_protects_sensitive = protects_sensitive;
    builder_error = None;
  }

let direct_request_builder meth url =
  request_builder_create ~protects_sensitive:false meth url

let builder_map builder update =
  match builder.builder_error with
  | Some _ -> builder
  | None -> update builder

let builder_same_origin_redirects_only builder =
  builder_map builder (fun builder ->
      if not builder.builder_protects_sensitive then
        {
          builder with
          builder_error =
            Some "same-origin redirects require sensitive header protection";
        }
      else { builder with builder_same_origin_only = true })

let builder_header builder name value =
  builder_map builder (fun builder ->
      {
        builder with
        builder_updates =
          builder.builder_updates
          @ [
              Append_header
                {
                  draft_name = String.lowercase_ascii name;
                  draft_value = value;
                  draft_sensitive =
                    String.lowercase_ascii name = "authorization";
                };
            ];
      })

let builder_headers builder headers =
  builder_map builder (fun builder ->
      {
        builder with
        builder_updates =
          builder.builder_updates
          @ [
              Replace_headers
                (List.map
                   (fun (name, value) ->
                     {
                       draft_name = String.lowercase_ascii name;
                       draft_value = value;
                       draft_sensitive = false;
                     })
                   headers);
            ];
      })

let builder_json builder value =
  builder_map builder (fun builder ->
      let has_content_type =
        List.exists
          (function
            | Replace_headers headers ->
                List.exists
                  (fun header -> header.draft_name = "content-type")
                  headers
            | Append_header header -> header.draft_name = "content-type")
          builder.builder_updates
      in
      let builder =
        if has_content_type then builder
        else
          {
            builder with
            builder_updates =
              builder.builder_updates
              @ [
                  Append_header
                    {
                      draft_name = "content-type";
                      draft_value = "application/json";
                      draft_sensitive = false;
                    };
                ];
          }
      in
      { builder with builder_body = Some (Codex_json.to_string value) })

let builder_timeout builder timeout_ms =
  builder_map builder (fun builder ->
      { builder with builder_timeout_ms = Some timeout_ms })

let builder_body builder body =
  builder_map builder (fun builder -> { builder with builder_body = Some body })

type built_request = {
  built_meth : string;
  built_url : string;
  built_headers : draft_header list;
  built_body : string option;
  built_timeout_ms : int64 option;
  built_same_origin_only : bool;
}

let base64_standard_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create (((String.length s + 2) / 3) * 4) in
  let rec go i =
    if i < String.length s then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < String.length s then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < String.length s then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < String.length s then
           alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < String.length s then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

(* Replay header operations in order (Replace inserts,
   Append appends), then URL authentication fills an absent
   Authorization header with percent-decoded Basic
   credentials. *)
let builder_build builder =
  match builder.builder_error with
  | Some message -> Error message
  | None ->
      let headers =
        List.fold_left
          (fun headers update ->
            match update with
            | Append_header header -> headers @ [ header ]
            | Replace_headers replacements ->
                let seen = ref [] in
                List.fold_left
                  (fun headers header ->
                    let headers =
                      if List.mem header.draft_name !seen then headers
                      else begin
                        seen := header.draft_name :: !seen;
                        List.filter
                          (fun existing ->
                            existing.draft_name <> header.draft_name)
                          headers
                      end
                    in
                    headers @ [ header ])
                  headers replacements)
          [] builder.builder_updates
      in
      let headers =
        match Builder_hc.parse_url builder.builder_url with
        | Some url
          when (url.Builder_hc.username <> "" || url.Builder_hc.password <> None)
               && not
                    (List.exists
                       (fun header -> header.draft_name = "authorization")
                       headers) ->
            let username =
              Builder_uu.utf8_lossy (Builder_uu.percent_decode url.Builder_hc.username)
            in
            let password =
              Builder_uu.utf8_lossy
                (Builder_uu.percent_decode (Option.value url.Builder_hc.password ~default:""))
            in
            headers
            @ [
                {
                  draft_name = "authorization";
                  draft_value =
                    "Basic "
                    ^ base64_standard_encode (username ^ ":" ^ password);
                  draft_sensitive = true;
                };
              ]
        | _ -> headers
      in
      Ok
        {
          built_meth = builder.builder_meth;
          built_url = builder.builder_url;
          built_headers = headers;
          built_body = builder.builder_body;
          built_timeout_ms = builder.builder_timeout_ms;
          built_same_origin_only = builder.builder_same_origin_only;
        }

let request_builder_debug builder =
  Printf.sprintf
    "RequestBuilder { method: Some(%s), url: \"<redacted>\", .. }"
    builder.builder_meth

(* ---------- native_roots.rs loader ---------- *)

(* Concurrent loads share one in-flight generation; a
   completed load is never reused, and a panicking load does
   not poison later reads. *)
type 'a native_roots_loader = {
  roots_mutex : Mutex.t;
  roots_condition : Condition.t;
  mutable roots_in_flight :
    (('a, exn) result option ref) option;
}

let native_roots_loader_create () =
  {
    roots_mutex = Mutex.create ();
    roots_condition = Condition.create ();
    roots_in_flight = None;
  }

let native_roots_load loader load =
  Mutex.lock loader.roots_mutex;
  match loader.roots_in_flight with
  | Some outcome ->
      while !outcome = None do
        Condition.wait loader.roots_condition loader.roots_mutex
      done;
      let result = Option.get !outcome in
      Mutex.unlock loader.roots_mutex;
      (match result with Ok value -> value | Error exn -> raise exn)
  | None ->
      let outcome = ref None in
      loader.roots_in_flight <- Some outcome;
      Mutex.unlock loader.roots_mutex;
      let result = try Ok (load ()) with exn -> Error exn in
      Mutex.lock loader.roots_mutex;
      outcome := Some result;
      loader.roots_in_flight <- None;
      Condition.broadcast loader.roots_condition;
      Mutex.unlock loader.roots_mutex;
      (match result with Ok value -> value | Error exn -> raise exn)

type root_cert_store = { root_certificates : string list }

let root_cert_store_empty = { root_certificates = [] }
let root_cert_store_len store = List.length store.root_certificates

let root_cert_store_add_pem store pem =
  let count = Builder_hc.count_pem_certificates pem in
  {
    root_certificates =
      store.root_certificates @ List.init count (fun _ -> "certificate");
  }

(* ---------- client_builder.rs custom-CA fallback ---------- *)

type built_client = {
  client_default_headers : (string * string) list;
  client_request_logging : bool;
  client_custom_ca_error : Builder_hc.build_custom_ca_error option;
}

(* build_with_custom_ca_fallback_using: a custom-CA failure
   falls back to system roots with the builder configuration
   (default headers, logging) preserved. *)
let build_with_custom_ca_fallback_using builder build =
  match build () with
  | Ok () ->
      {
        client_default_headers = builder.Builder_hc.default_headers;
        client_request_logging = builder.Builder_hc.request_logging;
        client_custom_ca_error = None;
      }
  | Error error ->
      {
        client_default_headers = builder.Builder_hc.default_headers;
        client_request_logging = builder.Builder_hc.request_logging;
        client_custom_ca_error = Some error;
      }

