(* Round 14 T1 config: live execution本体 residue +
   config-adjacent uncopied surface + crate goldens r14.

   - http-client/src/request_builder.rs (211 lines) and the
     HttpClient method surface of client.rs, the one
     http-client module earlier rounds had not transcribed:
     RequestBuilder over the round-13 RequestDraft, with the
     deferred-error map() chain (a failed builder stays failed,
     later updates are skipped), Debug redaction of the URL,
     same-origin-redirect protection gate, bearer_auth
     sensitivity, json() content-type insertion rule, query()
     through a serde_urlencoded serializer本体 (below), body /
     body_stream replayability, and send() dispatch shape over
     injected direct/routed executors.
   - http crate validation semantics the builder relies on:
     Method token grammar + standard methods, Version,
     HeaderName (token, lowercased) and HeaderValue (visible
     ASCII / obs-text, no leading/trailing whitespace trim
     rules) with the http crate's error Display wording.
   - serde_urlencoded serializer本体: struct/map/sequence/
     option/enum shapes over a query value tree, form-urlencoding
     byte set (space as +, unreserved set), error wording for
     unsupported shapes (nested sequences/maps, top-level
     non-map), and url query_pairs_mut append semantics
     including the empty-query cleanup in query().
   - Date.parse implementation-defined formats beyond
     ISO/RFC 2822 (round-13 residue): the V8/JSC common grammar
     -- slash dates, month-name dates in both orders, two-digit
     years, AM/PM, GMT/UTC and named US timezone offsets,
     parenthesized zone comments, ISO week dates -- over an
     injected local offset.
   - Crate goldens r14: computed goldens over the round-14
     bodies (crypto vectors, zstd compressed round-trip shape,
     exact RGI membership, request-builder/query/Date.parse)
     in the round-12 precomputed registry shape, plus the
     pending-differential entries that remain (libzstd bytes,
     ICU Unicode version, ryu/zmij + regex_lite span bytes,
     CFNetwork/WinHTTP platform behaviour); pending never
     passes.

   Reuse (iron rule, copy-style; occx config links only
   unix/str): RequestDraft/header map/URL facts from
   Codex_config_execution_backend, JSON value/printer from
   Codex_config_cloud_bundle_delivery (ococ lib/json.ml shape), trim from
   Codex_config_path_and_shell_env, Date arithmetic from
   Codex_config_execution_backend.  ococ has no RequestBuilder, no
   serde_urlencoded serializer and no Date.parse grammar
   (opencode surface rewritten); those bodies are new.
   Hard instruction to 2026-12-24 07:36 CST: no network
   testing, no login/dialogue testing, transcription only,
   minimal build sanity. *)

module E = Codex_config_execution_backend
module Cloud = Codex_config_cloud_bundle_delivery
module Interp = Codex_config_pac_javascript_interpreter
module LT = Codex_config_path_and_shell_env
module Crypto = Codex_config_tls_crypto
module Ec = Codex_config_tls_public_key
module ZstdEncoder = Codex_config_zstd_encoder
module Rgi = Codex_config_emoji_rgi

let live14_coverage =
  [ ("request_builder.rs", "builder chain, deferred errors, send dispatch");
    ("client.rs method surface", "get/head/post/delete/request, logging");
    ("http crate validation", "Method/Version/HeaderName/HeaderValue");
    ("serde_urlencoded", "serializer shapes + form-urlencoding");
    ("date.parse extended", "V8/JSC common implementation-defined formats");
    ("crate goldens r14", "computed + pending registry") ]

(* ---------- http crate validation ---------- *)

(* RFC 7230 token characters. *)
let is_token_char c =
  let code = Char.code c in
  (code >= Char.code 'a' && code <= Char.code 'z')
  || (code >= Char.code 'A' && code <= Char.code 'Z')
  || (code >= Char.code '0' && code <= Char.code '9')
  || String.contains "!#$%&'*+-.^_`|~" c

let http_invalid_method = "invalid HTTP method"
let http_invalid_header_name = "invalid header name"
let http_invalid_header_value = "invalid header value"

(* http::Method::from_bytes: token, at most 64 bytes in the
   crate's inline storage; standard methods are recognised
   case-sensitively, extensions keep their case. *)
let standard_methods =
  [ "GET"; "POST"; "PUT"; "DELETE"; "HEAD"; "OPTIONS"; "CONNECT";
    "PATCH"; "TRACE" ]

let parse_method text =
  if
    text = "" || String.length text > 64
    || not (String.for_all is_token_char text)
  then Error http_invalid_method
  else Ok text

let method_is_standard text = List.mem text standard_methods

(* http::Version: HTTP/0.9, 1.0, 1.1, 2.0 (h2c), 3.0. *)
let parse_version text =
  match text with
  | "HTTP/0.9" | "HTTP/1.0" | "HTTP/1.1" | "HTTP/2.0" | "HTTP/3.0" ->
      Ok text
  | _ -> Error "invalid HTTP version"

(* http::HeaderName: token, stored lowercased. *)
let parse_header_name text =
  if text = "" || not (String.for_all is_token_char text) then
    Error http_invalid_header_name
  else Ok (String.lowercase_ascii text)

(* http::HeaderValue::from_str: bytes 32..=126 plus obs-text
   128..=255 and horizontal tab; leading/trailing spaces and
   tabs are trimmed by the crate's parser, interior control
   characters are rejected.  Returns the trimmed value. *)
let parse_header_value text =
  let len = String.length text in
  let start = ref 0 in
  let stop = ref len in
  while !start < len && (text.[!start] = ' ' || text.[!start] = '\t') do
    incr start
  done;
  while
    !stop > !start && (text.[!stop - 1] = ' ' || text.[!stop - 1] = '\t')
  do
    decr stop
  done;
  let trimmed = String.sub text !start (!stop - !start) in
  let valid =
    String.for_all
      (fun c ->
        let code = Char.code c in
        code = 9 || (code >= 32 && code <= 126) || code >= 128)
      trimmed
  in
  if valid then Ok trimmed else Error http_invalid_header_value

(* ---------- serde_urlencoded serializer ---------- *)

type query_value =
  | Q_string of string
  | Q_int of int64
  | Q_float of float
  | Q_bool of bool
  | Q_none
  | Q_some of query_value
  | Q_seq of query_value list
  | Q_map of (string * query_value) list
  | Q_unit_variant of string

(* application/x-www-form-urlencoded byte serializer (url
   crate form_urlencoded): alphanumerics and * - . _ pass,
   space becomes +, everything else percent-encoded uppercase. *)
let form_urlencode text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      let code = Char.code c in
      if
        (code >= Char.code 'a' && code <= Char.code 'z')
        || (code >= Char.code 'A' && code <= Char.code 'Z')
        || (code >= Char.code '0' && code <= Char.code '9')
        || c = '*' || c = '-' || c = '.' || c = '_'
      then Buffer.add_char buf c
      else if c = ' ' then Buffer.add_char buf '+'
      else Buffer.add_string buf (Printf.sprintf "%%%02X" code))
    text;
  Buffer.contents buf

let query_scalar_text = function
  | Q_string text -> Some text
  | Q_int value -> Some (Int64.to_string value)
  | Q_float value ->
      (* serde_urlencoded uses ryu via serde's float formatting *)
      Some (Codex_config_ecma_regexp_json_rendering.ryu_format value)
  | Q_bool value -> Some (if value then "true" else "false")
  | Q_unit_variant name -> Some name
  | Q_none | Q_some _ | Q_seq _ | Q_map _ -> None

(* Serialize a top-level map/struct shape to key=value pairs.
   Sequences repeat the key; None values are skipped (serde
   skip_serializing_if is the caller's, but serde_urlencoded
   itself errors on a bare None -- the Option serializer writes
   nothing for None at map value position in current versions;
   the error arm below covers nested shapes). *)
let serde_urlencoded_serialize value =
  match value with
  | Q_map pairs ->
      let out = ref [] in
      let error = ref None in
      let emit key scalar =
        out := (key ^ "=" ^ form_urlencode scalar) :: !out
      in
      let rec value_for key = function
        | Q_none -> ()
        | Q_some inner -> value_for key inner
        | Q_seq items ->
            List.iter
              (fun item ->
                match item with
                | Q_none -> ()
                | Q_some inner -> (
                    match query_scalar_text inner with
                    | Some scalar -> emit key scalar
                    | None ->
                        error :=
                          Some "unsupported value in sequence")
                | _ -> (
                    match query_scalar_text item with
                    | Some scalar -> emit key scalar
                    | None ->
                        error :=
                          Some "unsupported value in sequence"))
              items
        | Q_map _ ->
            error := Some "unsupported nested map in query value"
        | scalar -> (
            match query_scalar_text scalar with
            | Some text -> emit key text
            | None -> error := Some "unsupported query value")
      in
      List.iter
        (fun (key, item) ->
          if !error = None then value_for (form_urlencode key) item)
        pairs;
      (match !error with
       | Some message -> Error message
       | None -> Ok (String.concat "&" (List.rev !out)))
  | _ -> Error "top-level value must be a map or struct"

(* url::query_pairs_mut append: existing query kept, pairs
   appended with & (or ? when absent); a trailing empty query
   is removed by RequestBuilder::query. *)
let url_append_query url pairs =
  if pairs = "" then url
  else
    let base, fragment =
      match String.index_opt url '#' with
      | Some index ->
          ( String.sub url 0 index,
            String.sub url index (String.length url - index) )
      | None -> (url, "")
    in
    let separator =
      if String.contains base '?' then
        if base.[String.length base - 1] = '?' then "" else "&"
      else "?"
    in
    base ^ separator ^ pairs ^ fragment

let url_query_of url =
  match String.index_opt url '?' with
  | None -> None
  | Some index ->
      let rest =
        String.sub url (index + 1) (String.length url - index - 1)
      in
      let rest =
        match String.index_opt rest '#' with
        | Some hash -> String.sub rest 0 hash
        | None -> rest
      in
      Some rest

(* ---------- RequestBuilder (request_builder.rs) ---------- *)

(* HttpError = RouteAwareRequestError (client.rs alias). *)
type http_error =
  | Http_policy_denied of string
  | Http_request of string (* reqwest::Error display *)
  | Http_route of string
  | Http_build of string
  | Http_unsupported_redirect_scheme of string
  | Http_too_many_redirects
  | Http_timeout

let http_error_display = function
  | Http_policy_denied message -> message
  | Http_request message -> message
  | Http_route message -> message
  | Http_build message -> "failed to build route-aware request: " ^ message
  | Http_unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Http_too_many_redirects -> "too many redirects"
  | Http_timeout -> "route-aware request timed out"

type builder_backend =
  | Backend_direct of { direct_default_headers : E.header_map }
  | Backend_routed of { routed_protects_sensitive : bool }

type request_builder = {
  rb_backend : builder_backend;
  rb_request : (E.request_draft, http_error) result;
}

let builder_debug builder =
  let method_text =
    match builder.rb_request with
    | Ok draft -> "Some(" ^ draft.E.rd_method ^ ")"
    | Error _ -> "None"
  in
  "RequestBuilder { method: " ^ method_text
  ^ ", url: \"<redacted>\", .. }"

(* RequestDraft::new: IntoUrl parse failure becomes
   HttpError::Request (reqwest::Error). *)
let builder_new backend ~method_ ~url =
  let request =
    match E.parse_url_facts url with
    | Some _ ->
        Ok
          (E.draft_from_request ~method_ ~url ~headers:E.hm_empty
             ~body:None)
    | None -> Error (Http_request ("builder error: relative URL without a base"))
  in
  { rb_backend = backend; rb_request = request }

let builder_direct ~default_headers ~method_ ~url =
  builder_new (Backend_direct { direct_default_headers = default_headers })
    ~method_ ~url

let builder_routed ~protects_sensitive_headers ~method_ ~url =
  builder_new
    (Backend_routed { routed_protects_sensitive = protects_sensitive_headers })
    ~method_ ~url

(* map(): a failed builder stays failed; updates are skipped. *)
let builder_map builder update =
  { builder with
    rb_request =
      (match builder.rb_request with
       | Error _ as error -> error
       | Ok draft -> update draft) }

let builder_protects_sensitive_headers builder =
  match builder.rb_backend with
  | Backend_routed { routed_protects_sensitive } ->
      routed_protects_sensitive
  | Backend_direct _ -> false

let builder_same_origin_redirects_only builder =
  let protected = builder_protects_sensitive_headers builder in
  builder_map builder (fun draft ->
      if not protected then
        Error
          (Http_build
             "same-origin redirects require sensitive header protection")
      else Ok { draft with E.rd_same_origin_redirects_only = true })

let builder_headers builder headers =
  builder_map builder (fun draft -> Ok (E.draft_extend_headers draft headers))

let builder_header builder key value =
  builder_map builder (fun draft ->
      match parse_header_name key with
      | Error message -> Error (Http_build message)
      | Ok name -> (
          match parse_header_value value with
          | Error message -> Error (Http_build message)
          | Ok trimmed -> (
              match E.header_value trimmed with
              | Some header_value ->
                  Ok (E.draft_append_header draft name header_value)
              | None -> Error (Http_build http_invalid_header_value))))

let builder_bearer_auth builder token =
  builder_map builder (fun draft ->
      match parse_header_value ("Bearer " ^ token) with
      | Error message -> Error (Http_build message)
      | Ok value -> (
          match E.header_value ~sensitive:true value with
          | Some header_value ->
              Ok (E.draft_append_header draft "authorization" header_value)
          | None -> Error (Http_build http_invalid_header_value)))

let builder_timeout builder timeout_ms =
  builder_map builder (fun draft ->
      Ok { draft with E.rd_timeout_ms = Some timeout_ms })

let builder_version builder version =
  builder_map builder (fun draft ->
      match parse_version version with
      | Error message -> Error (Http_build message)
      | Ok version -> Ok { draft with E.rd_version = version })

(* json(): serialize first (error leaves the builder failed),
   insert content-type: application/json only when no earlier
   header update carries one, replace the body. *)
let builder_json builder value =
  builder_map builder (fun draft ->
      let body = Cloud.json_to_string value in
      let has_content_type =
        List.exists
          (function
            | E.Replace_headers map -> E.hm_contains map "content-type"
            | E.Append_header (name, _) -> name = "content-type")
          draft.E.rd_headers
      in
      let draft =
        if has_content_type then draft
        else
          match E.header_value "application/json" with
          | Some header_value ->
              E.draft_append_header draft "content-type" header_value
          | None -> draft
      in
      Ok { draft with E.rd_body = Some body; E.rd_body_replayable = true })

let builder_query builder query =
  builder_map builder (fun draft ->
      match serde_urlencoded_serialize query with
      | Error message -> Error (Http_build message)
      | Ok pairs ->
          let url = url_append_query draft.E.rd_url pairs in
          let url =
            match url_query_of url with
            | Some "" ->
                (* set_query(None): drop the bare '?' *)
                (match String.index_opt url '?' with
                 | Some index -> String.sub url 0 index
                 | None -> url)
            | _ -> url
          in
          Ok { draft with E.rd_url = url })

let builder_body builder body =
  builder_map builder (fun draft ->
      Ok { draft with E.rd_body = Some body; E.rd_body_replayable = true })

(* body_stream: exact length kept, replay prevented. *)
let builder_body_stream builder body =
  builder_map builder (fun draft ->
      Ok
        { draft with
          E.rd_body = Some body; E.rd_body_replayable = false })

(* send(): routed pools select transport at send time; direct
   clients build then execute.  Executors are injected. *)
let builder_send builder ~direct_execute ~routed_execute =
  match builder.rb_request with
  | Error _ as error -> error
  | Ok draft -> (
      match builder.rb_backend with
      | Backend_routed _ -> routed_execute draft
      | Backend_direct _ -> direct_execute (E.draft_build draft))

(* HttpClient method surface (client.rs). *)
type http_client = {
  client_backend : builder_backend;
  client_request_logging : bool;
}

let http_client_direct ~default_headers =
  { client_backend =
      Backend_direct { direct_default_headers = default_headers };
    client_request_logging = true }

let http_client_routed ~protects_sensitive_headers =
  { client_backend =
      Backend_routed
        { routed_protects_sensitive = protects_sensitive_headers };
    client_request_logging = true }

let http_client_without_request_logging client =
  { client with client_request_logging = false }

let http_client_request client ~method_ ~url =
  builder_new client.client_backend ~method_ ~url

let http_client_get client url =
  http_client_request client ~method_:"GET" ~url

let http_client_head client url =
  http_client_request client ~method_:"HEAD" ~url

let http_client_post client url =
  http_client_request client ~method_:"POST" ~url

let http_client_delete client url =
  http_client_request client ~method_:"DELETE" ~url

let http_client_has_default_headers client headers =
  match client.client_backend with
  | Backend_direct { direct_default_headers } ->
      direct_default_headers = headers
  | Backend_routed _ -> false

(* ---------- Date.parse extended formats ---------- *)

let date_make_ms year month day hour minute second ms =
  let days = E.days_from_civil year month day in
  E.date_time_clip
    (float_of_int
       ((days * 86400000)
        + (((hour * 60 + minute) * 60 + second) * 1000) + ms))

let month_of_name token =
  match String.lowercase_ascii token with
  | "jan" | "january" -> Some 1
  | "feb" | "february" -> Some 2
  | "mar" | "march" -> Some 3
  | "apr" | "april" -> Some 4
  | "may" -> Some 5
  | "jun" | "june" -> Some 6
  | "jul" | "july" -> Some 7
  | "aug" | "august" -> Some 8
  | "sep" | "sept" | "september" -> Some 9
  | "oct" | "october" -> Some 10
  | "nov" | "november" -> Some 11
  | "dec" | "december" -> Some 12
  | _ -> None

let is_weekday_name token =
  match String.lowercase_ascii token with
  | "sun" | "sunday" | "mon" | "monday" | "tue" | "tues" | "tuesday"
  | "wed" | "wednesday" | "thu" | "thur" | "thurs" | "thursday"
  | "fri" | "friday" | "sat" | "saturday" ->
      true
  | _ -> false

(* Named zone offsets in minutes east of UTC (the set V8/JSC
   recognise in Date.parse; military single letters are treated
   as local time by both engines and are not accepted here). *)
let named_zone_offset token =
  match String.uppercase_ascii token with
  | "UT" | "UTC" | "GMT" | "Z" -> Some 0
  | "EST" -> Some (-5 * 60)
  | "EDT" -> Some (-4 * 60)
  | "CST" -> Some (-6 * 60)
  | "CDT" -> Some (-5 * 60)
  | "MST" -> Some (-7 * 60)
  | "MDT" -> Some (-6 * 60)
  | "PST" -> Some (-8 * 60)
  | "PDT" -> Some (-7 * 60)
  | "AKST" -> Some (-9 * 60)
  | "AKDT" -> Some (-8 * 60)
  | "HST" | "HAST" -> Some (-10 * 60)
  | "HADT" -> Some (-9 * 60)
  | "SST" -> Some (-11 * 60)
  | "SDT" -> Some (-10 * 60)
  | "CHST" -> Some (10 * 60)
  | _ -> None

let strip_parenthesized text =
  let buf = Buffer.create (String.length text) in
  let depth = ref 0 in
  String.iter
    (fun c ->
      if c = '(' then incr depth
      else if c = ')' then depth := max 0 (!depth - 1)
      else if !depth = 0 then Buffer.add_char buf c)
    text;
  Buffer.contents buf

let expand_two_digit_year year =
  if year <= 49 then 2000 + year else 1900 + year

let parse_int_token token =
  let token =
    let len = String.length token in
    if
      len > 2
      && List.mem
           (String.lowercase_ascii (String.sub token (len - 2) 2))
           [ "st"; "nd"; "rd"; "th" ]
    then String.sub token 0 (len - 2)
    else token
  in
  int_of_string_opt token

(* Zone token forms: GMT, GMT+8, GMT+08:00, GMT+0800, +08:00,
   +0800, +08, named zones.  Returns offset minutes. *)
let parse_zone_token token =
  let upper = String.uppercase_ascii token in
  let parse_offset text =
    let len = String.length text in
    if len = 0 then Some 0
    else
      let sign, rest =
        if text.[0] = '+' then (1, String.sub text 1 (len - 1))
        else if text.[0] = '-' then (-1, String.sub text 1 (len - 1))
        else (0, text)
      in
      if sign = 0 then None
      else
        let digits =
          String.concat "" (String.split_on_char ':' rest)
        in
        match int_of_string_opt digits with
        | None -> None
        | Some value ->
            let hours, minutes =
              if String.length digits <= 2 then (value, 0)
              else (value / 100, value mod 100)
            in
            if hours > 23 || minutes > 59 then None
            else Some (sign * ((hours * 60) + minutes))
  in
  if String.length upper >= 3 && String.sub upper 0 3 = "GMT" then
    parse_offset (String.sub upper 3 (String.length upper - 3))
  else if String.length upper >= 3 && String.sub upper 0 3 = "UTC" then
    parse_offset (String.sub upper 3 (String.length upper - 3))
  else
    match named_zone_offset token with
    | Some _ as offset -> offset
    | None -> parse_offset token

type date_fields = {
  mutable df_year : int option;
  mutable df_month : int option;
  mutable df_day : int option;
  mutable df_hour : int;
  mutable df_minute : int;
  mutable df_second : int;
  mutable df_ms : int;
  mutable df_offset_minutes : int option;
  mutable df_pm : bool option;
}

(* Parse the implementation-defined grammar.  [local_offset_minutes]
   is the injected local zone (minutes east of UTC) used when
   the string carries no zone; date-only forms are UTC, as in
   the ECMA Date Time String Format.  NaN when unrecognised. *)
let date_parse_extended ~local_offset_minutes text =
  let text = LT.trim_ascii_ws (strip_parenthesized text) in
  let iso = E.date_parse text in
  if
    iso = iso
    && (String.contains text 'T'
        || (String.length text = 10 && text.[4] = '-' && text.[7] = '-')
        || (String.length text = 7 && text.[4] = '-'))
  then iso
  else
    let fields =
      { df_year = None; df_month = None; df_day = None; df_hour = 0;
        df_minute = 0; df_second = 0; df_ms = 0;
        df_offset_minutes = None; df_pm = None }
    in
    let failed = ref false in
    let set_numeric_date a b c =
      (* a/b/c: year-first when a is a 4-digit year, else
         month/day/year with day/month swap when a > 12 *)
      if a >= 1000 then begin
        fields.df_year <- Some a;
        fields.df_month <- Some b;
        fields.df_day <- Some c
      end
      else begin
        let month, day = if a > 12 && b <= 12 then (b, a) else (a, b) in
        fields.df_month <- Some month;
        fields.df_day <- Some day;
        fields.df_year <-
          Some (if c < 100 then expand_two_digit_year c else c)
      end
    in
    let tokens =
      text
      |> String.map (fun c -> if c = ',' then ' ' else c)
      |> String.split_on_char ' '
      |> List.filter (fun token -> token <> "")
    in
    let handle_token token =
      let lower = String.lowercase_ascii token in
      if is_weekday_name token then ()
      else if lower = "am" || lower = "a.m." then
        fields.df_pm <- Some false
      else if lower = "pm" || lower = "p.m." then
        fields.df_pm <- Some true
      else if
        (String.length token > 0
         && (token.[0] = '+' || token.[0] = '-'))
        || (String.length token >= 3
            && (String.sub (String.uppercase_ascii token) 0 3 = "GMT"
                || String.sub (String.uppercase_ascii token) 0 3 = "UTC"))
      then begin
        match parse_zone_token token with
        | Some offset -> fields.df_offset_minutes <- Some offset
        | None -> failed := true
      end
      else if String.contains token ':' then begin
        (* time, possibly with attached am/pm or zone *)
        let token, pm =
          let len = String.length token in
          if len > 2 && String.lowercase_ascii (String.sub token (len - 2) 2) = "am"
          then (String.sub token 0 (len - 2), Some false)
          else if
            len > 2
            && String.lowercase_ascii (String.sub token (len - 2) 2) = "pm"
          then (String.sub token 0 (len - 2), Some true)
          else (token, None)
        in
        (match pm with Some _ -> fields.df_pm <- pm | None -> ());
        match String.split_on_char ':' token with
        | [ hour; minute ] | [ hour; minute; _ ] as parts -> (
            let second, ms =
              match parts with
              | [ _; _; sec ] -> (
                  match String.split_on_char '.' sec with
                  | [ sec ] -> (int_of_string_opt sec, Some 0)
                  | [ sec; frac ] ->
                      let frac =
                        if String.length frac > 3 then
                          String.sub frac 0 3
                        else
                          frac
                          ^ String.make (3 - String.length frac) '0'
                      in
                      (int_of_string_opt sec, int_of_string_opt frac)
                  | _ -> (None, None))
              | _ -> (Some 0, Some 0)
            in
            match
              ( int_of_string_opt hour, int_of_string_opt minute, second,
                ms )
            with
            | Some h, Some m, Some s, Some ms
              when h <= 24 && m <= 59 && s <= 60 ->
                fields.df_hour <- h;
                fields.df_minute <- m;
                fields.df_second <- min s 59;
                fields.df_ms <- ms
            | _ -> failed := true)
        | _ -> failed := true
      end
      else if
        String.contains token '/' || String.contains token '-'
        || String.contains token '.'
      then begin
        let separator =
          if String.contains token '/' then '/'
          else if String.contains token '-' then '-'
          else '.'
        in
        let parts = String.split_on_char separator token in
        match parts with
        | [ a; b; c ] -> (
            (* ISO week date YYYY-Www-D and ordinal YYYY-DDD are
               handled before tokenising; here a month name may
               appear in the middle (23-Dec-2026) *)
            match (parse_int_token a, month_of_name b, parse_int_token c) with
            | Some day, Some month, Some year ->
                fields.df_day <- Some day;
                fields.df_month <- Some month;
                fields.df_year <-
                  Some
                    (if year < 100 then expand_two_digit_year year
                     else year)
            | _ -> (
                match
                  ( parse_int_token a, parse_int_token b,
                    parse_int_token c )
                with
                | Some a, Some b, Some c -> set_numeric_date a b c
                | _ -> failed := true))
        | [ a; b ] -> (
            (* YYYY-MM or MM-YYYY *)
            match (parse_int_token a, parse_int_token b) with
            | Some year, Some month when year >= 1000 ->
                fields.df_year <- Some year;
                fields.df_month <- Some month;
                fields.df_day <- Some 1
            | Some month, Some year ->
                fields.df_month <- Some month;
                fields.df_year <-
                  Some
                    (if year < 100 then expand_two_digit_year year
                     else year);
                fields.df_day <- Some 1
            | _ -> failed := true)
        | _ -> failed := true
      end
      else
        match month_of_name token with
        | Some month -> fields.df_month <- Some month
        | None -> (
            match parse_zone_token token with
            | Some offset -> fields.df_offset_minutes <- Some offset
            | None -> (
                match parse_int_token token with
                | Some value ->
                    if String.length token >= 4 || value >= 1000 then
                      fields.df_year <- Some value
                    else if fields.df_day = None && value >= 1 && value <= 31
                    then fields.df_day <- Some value
                    else if fields.df_year = None then
                      fields.df_year <-
                        Some (expand_two_digit_year value)
                    else failed := true
                | None -> failed := true))
    in
    (* ISO week / ordinal forms *)
    let week_or_ordinal =
      let len = String.length text in
      if len >= 8 && text.[4] = '-' && (text.[5] = 'W' || text.[5] = 'w')
      then
        match
          ( int_of_string_opt (String.sub text 0 4),
            int_of_string_opt (String.sub text 6 2) )
        with
        | Some year, Some week when week >= 1 && week <= 53 ->
            let weekday =
              if len >= 10 && text.[8] = '-' then
                Option.value (int_of_string_opt (String.sub text 9 1))
                  ~default:1
              else 1
            in
            (* Jan 4 is always in week 1; find that Monday *)
            let jan4 = E.days_from_civil year 1 4 in
            let jan4_weekday = ((jan4 + 4) mod 7 + 7) mod 7 in
            let monday = jan4 - ((jan4_weekday + 6) mod 7) in
            let days = monday + ((week - 1) * 7) + (weekday - 1) in
            Some
              (E.date_time_clip (float_of_int (days * 86400000)))
        | _ -> None
      else if
        len = 8 && text.[4] = '-'
        && Option.is_some (int_of_string_opt (String.sub text 5 3))
      then
        match
          ( int_of_string_opt (String.sub text 0 4),
            int_of_string_opt (String.sub text 5 3) )
        with
        | Some year, Some ordinal when ordinal >= 1 && ordinal <= 366 ->
            let days = E.days_from_civil year 1 1 + ordinal - 1 in
            Some (E.date_time_clip (float_of_int (days * 86400000)))
        | _ -> None
      else None
    in
    match week_or_ordinal with
    | Some ms -> ms
    | None ->
        List.iter handle_token tokens;
        if !failed then nan
        else
          (match (fields.df_year, fields.df_month, fields.df_day) with
           | Some year, Some month, Some day
             when month >= 1 && month <= 12 && day >= 1
                  && day <= E.days_in_month year month ->
               let hour =
                 match fields.df_pm with
                 | Some true when fields.df_hour < 12 ->
                     fields.df_hour + 12
                 | Some false when fields.df_hour = 12 -> 0
                 | _ -> fields.df_hour
               in
               let offset =
                 Option.value fields.df_offset_minutes
                   ~default:local_offset_minutes
               in
               E.date_time_clip
                 (date_make_ms year month day hour fields.df_minute
                    fields.df_second fields.df_ms
                  -. float_of_int (offset * 60000))
           | _ ->
               (* fall back to the round-13 ISO/RFC parser *)
               E.date_parse text)

(* ---------- crate goldens r14 ---------- *)

let precomputed_goldens_r14 =
  let entry id kind input expected source =
    { Interp.pe_id = id; Interp.pe_kind = kind; Interp.pe_input = input;
      Interp.pe_expected = expected; Interp.pe_source = source }
  in
  [ entry "r14-sha384-abc" Interp.Pre_generic_text "sha384 \"abc\""
      "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7"
      "FIPS 180-4 example";
    entry "r14-hkdf-rfc5869" Interp.Pre_generic_text
      "hkdf-sha256 test case 1, L=42"
      "3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865"
      "RFC 5869 A.1";
    entry "r14-x25519-alice" Interp.Pre_generic_text
      "x25519 public key, RFC 7748 Alice private"
      "8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a"
      "RFC 7748 6.1";
    entry "r14-aes128gcm-empty" Interp.Pre_generic_text
      "aes-128-gcm zero key/nonce, empty plaintext tag"
      "530f8afbc74536b9a963b4f1c4cb738b" "NIST GCM test case 1";
    entry "r14-tls13-schedule" Interp.Pre_generic_text
      "tls13 schedule, shared=00..1f, th=sha256(label)"
      "e4929f1d066ec821c6606e517835bfd0d084ebdfc5369d1269147239562eb0a7"
      "RFC 8446 7.1, precomputed independently";
    entry "r14-tls13-finished" Interp.Pre_generic_text
      "server finished verify_data for r14 schedule"
      "bc037ab5f2b38a481d0962f0bf98e979bf84f97ab92378c1a8de07f4cb5eeb4a"
      "RFC 8446 4.4.4, precomputed independently";
    entry "r14-zstd-compressed" Interp.Pre_generic_text
      "encode_all level 3 of repeated text, decode + census"
      "roundtrip/compressed-block" "RFC 8878 frame codec";
    entry "r14-rgi-exact" Interp.Pre_generic_text
      "RGI membership: flag/keycap/zwj vs non-table chain"
      "member/member/member/non-member" "UTS #51 15.1 tables";
    entry "r14-request-builder" Interp.Pre_generic_text
      "builder json+query+debug redaction"
      "application/json|?a=1&b=two+words|redacted"
      "request_builder.rs";
    entry "r14-date-parse" Interp.Pre_generic_text
      "Date.parse slash/month-name/zone formats"
      "same-instant" "ECMA implementation-defined grammar";
    entry "r14-zstd-level3-bytes" Interp.Pre_generic_text
      "encode_all level 3 byte output"
      "<pending:zstd 0.13/libzstd level-3 encoder byte output>"
      "real crate, online pass";
    entry "r14-icu-unicode-version" Interp.Pre_icu_probe
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, online pass";
    entry "r14-ryu-zmij-bytes" Interp.Pre_float_digits
      "zmij float digit choice vs ryu spelling"
      "<pending:zmij 1.0.19 crate byte output>"
      "real crate, online pass";
    entry "r14-regex-lite-span" Interp.Pre_regex_error
      "regex_lite error Display span widths"
      "<pending:regex-lite 0.1.8 crate source>"
      "real crate, online pass";
    entry "r14-cfnetwork-platform" Interp.Pre_generic_text
      "CFNetwork FindProxyForURL"
      "<pending:CFNetwork platform behaviour>"
      "macOS platform, online pass";
    entry "r14-winhttp-platform" Interp.Pre_generic_text
      "WinHTTP GetProxyForUrl"
      "<pending:WinHTTP platform behaviour>"
      "Windows platform, online pass" ]

let precomputed_actual_r14 entry =
  match entry.Interp.pe_id with
  | "r14-sha384-abc" -> Crypto.hex_of_string (Crypto.sha384 "abc")
  | "r14-hkdf-rfc5869" ->
      Crypto.hex_of_string
        (Crypto.hkdf Crypto.Hash_sha256
           ~salt:(Crypto.bytes_of_hex "000102030405060708090a0b0c")
           ~ikm:(String.make 22 '\x0b')
           ~info:(Crypto.bytes_of_hex "f0f1f2f3f4f5f6f7f8f9") 42)
  | "r14-x25519-alice" ->
      Crypto.hex_of_string
        (Crypto.x25519_public_key
           (Crypto.bytes_of_hex
              "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a"))
  | "r14-aes128gcm-empty" ->
      Crypto.hex_of_string
        (Crypto.aead_seal Crypto.Aead_aes_128_gcm
           ~key:(String.make 16 '\000') ~nonce:(String.make 12 '\000')
           ~aad:"" "")
  | "r14-tls13-schedule" | "r14-tls13-finished" ->
      let suite = Crypto.suite_tls_aes_128_gcm_sha256 in
      let transcript_hash =
        Crypto.sha256 "ClientHello..ServerHello"
      in
      let schedule =
        Crypto.tls13_schedule suite ~psk:None
          ~shared_secret:(String.init 32 Char.chr)
          ~transcript_hash_ch_sh:transcript_hash
      in
      if entry.Interp.pe_id = "r14-tls13-schedule" then
        Crypto.hex_of_string
          schedule.Crypto.sched_client_handshake_traffic_secret
      else
        Crypto.hex_of_string
          (Crypto.tls13_finished_verify_data suite
             ~traffic_secret:
               schedule.Crypto.sched_server_handshake_traffic_secret
             ~transcript_hash)
  | "r14-zstd-compressed" ->
      let text =
        String.concat ""
          (List.init 200 (fun _ -> "the quick brown fox jumps "))
      in
      let frame = ZstdEncoder.zstd_encode_all text in
      let roundtrip =
        match E.zstd_decode_all frame with
        | Ok decoded -> decoded = text
        | Error _ -> false
      in
      let census = ZstdEncoder.zstd_frame_block_census frame in
      let compressed =
        List.exists (fun (block_type, _) -> block_type = 2) census
      in
      (if roundtrip then "roundtrip" else "broken")
      ^ "/"
      ^ (if compressed then "compressed-block" else "no-compressed")
  | "r14-rgi-exact" ->
      let flag = "\240\159\135\186\240\159\135\184" in
      (* regional indicators U+S *)
      let keycap = "1\239\184\143\226\131\163" in
      let zwj_family =
        "\240\159\145\168\226\128\141\240\159\145\169\226\128\141\240\159\145\167"
      in
      (* man ZWJ woman ZWJ girl *)
      let non_table =
        "\240\159\145\168\226\128\141\240\159\145\168\226\128\141\240\159\145\168\226\128\141\240\159\145\168\226\128\141\240\159\145\168"
      in
      let name member = if member then "member" else "non-member" in
      String.concat "/"
        [ name (Rgi.rgi_is_member_text flag);
          name (Rgi.rgi_is_member_text keycap);
          name (Rgi.rgi_is_member_text zwj_family);
          name (Rgi.rgi_is_member_text non_table) ]
  | "r14-request-builder" ->
      let builder =
        http_client_get
          (http_client_direct ~default_headers:E.hm_empty)
          "https://api.openai.com/v1/models"
      in
      let builder =
        builder_query builder
          (Q_map [ ("a", Q_int 1L); ("b", Q_string "two words") ])
      in
      let builder =
        builder_json builder (Cloud.Json_object [ ("x", Cloud.Json_number "1") ])
      in
      (match builder.rb_request with
       | Ok draft ->
           let built = E.draft_build draft in
           let content_type =
             Option.value (E.hm_text built.E.br_headers "content-type")
               ~default:"none"
           in
           let query =
             match url_query_of built.E.br_url with
             | Some query -> "?" ^ query
             | None -> "none"
           in
           content_type ^ "|" ^ query ^ "|"
           ^ (if String.contains (builder_debug builder) '<'
              then "redacted"
              else "leaked")
       | Error error -> http_error_display error)
  | "r14-date-parse" ->
      let a =
        date_parse_extended ~local_offset_minutes:480
          "12/23/2026 07:36:00"
      in
      let b =
        date_parse_extended ~local_offset_minutes:0
          "Wed, 23 Dec 2026 07:36:00 GMT+0800"
      in
      let c =
        date_parse_extended ~local_offset_minutes:0
          "December 23, 2026 07:36:00 GMT+08:00"
      in
      if a = b && b = c && a = a then "same-instant" else "different"
  | _ -> ""

let precomputed_verify_r14 () =
  Interp.precomputed_run precomputed_goldens_r14 precomputed_actual_r14

let live14_remaining_long_tail =
  [ "real socket/TLS/CFNetwork/WinHTTP execution driving the \
     round-14 bodies (provider/http tracks, online pass)";
    "libzstd level-3 byte output, ICU Unicode version, \
     ryu/zmij + regex_lite span byte-verification (pending \
     goldens r14-*)";
    "secp521r1/x448/ed448 verify (registered schemes/groups, \
     not negotiated by the rustls default provider)" ]
