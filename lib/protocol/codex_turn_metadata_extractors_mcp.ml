(* Protocol round 19, part 2: MCP/native/pages/tool-card
   turn-metadata extractors + extract dispatch (T2
   protocol, 2026-12-23; transcription only, hard rule
   until 2026-12-24 07:36 CST).

   Upstream: codex-rs/app-server-protocol/src/
   turn_metadata_extractors/{mcp,native,pages,tool_cards,
   mod}.rs. Display fields only: private arguments and
   result bodies stay in history; a malformed payload
   declines extraction (None) rather than guessing, and
   several paths deliberately keep the full item
   (requires_full_item) instead of summarizing.

   Reuse: record/card types + JSON helpers from part 1
   (Codex_turn_metadata_records), Codex_json.
   ococ has no MCP card extraction with codex semantics;
   no dune dependency on the ococ library. Embedded
   connector ids / meta keys / wording verbatim
   (copy-first, masking later; values in code only). *)

module T = Codex_turn_metadata_records
module J = Codex_json

open T

type card_extraction = Card of tool_card | No_card

(* ---------- url crate web_url gate (mcp.rs) ----------
   Url::parse + scheme http/https + host present +
   username empty + password none. Fix round 9: the
   previous gate rejected tab/newline and any userinfo,
   kept the raw path, and did no host normalization.
   This is the WHATWG special-scheme parser the url
   crate runs: leading/trailing C0-or-space trim,
   tab/LF/CR removal, backslash as slash, missing-slash
   authority, last-@ userinfo (empty username with no
   password passes the gate), port validation and
   default-port removal, IPv4 number forms, IPv6
   literals, IDNA host conversion (transcribed
   Codex_idna_bidi_contextj, url-crate options),
   dot-segment path normalization and the special-
   scheme percent-encode sets for path/query/fragment.
   Remaining delta: IDNA table version (registered
   #20/#70), not URL structure. *)

type parsed_url = {
  pu_scheme : string;
  pu_host : string;
  pu_rest : string; (* :port/path?query#frag, normalized *)
}

let url_is_c0_or_space c = Char.code c <= 0x20

let url_percent_encode buf encode_set s =
  String.iter
    (fun c ->
      let code = Char.code c in
      if code < 0x20 || code > 0x7E || String.contains encode_set c
      then Buffer.add_string buf (Printf.sprintf "%%%02X" code)
      else Buffer.add_char buf c)
    s

let url_percent_decode s =
  let n = String.length s in
  let buf = Buffer.create n in
  let hex c =
    if c >= '0' && c <= '9' then Char.code c - 48
    else if c >= 'a' && c <= 'f' then Char.code c - 87
    else if c >= 'A' && c <= 'F' then Char.code c - 55
    else -1
  in
  let rec go i =
    if i < n then
      if
        s.[i] = '%' && i + 2 < n && hex s.[i + 1] >= 0
        && hex s.[i + 2] >= 0
      then (
        Buffer.add_char buf
          (Char.chr ((hex s.[i + 1] * 16) + hex s.[i + 2]));
        go (i + 3))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* WHATWG IPv4 parser: 1-4 dot parts, decimal / 0x hex /
   leading-0 octal, last part spans the remaining bytes. *)
let url_parse_ipv4 host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if parts = [] || List.length parts > 4 then None
  else
    let parse_part part =
      if part = "" then None
      else
        let radix, digits =
          if
            String.length part >= 2
            && part.[0] = '0'
            && (part.[1] = 'x' || part.[1] = 'X')
          then (16, String.sub part 2 (String.length part - 2))
          else if String.length part >= 2 && part.[0] = '0' then
            (8, String.sub part 1 (String.length part - 1))
          else (10, part)
        in
        if digits = "" then Some 0L
        else
          let value = ref 0L and ok = ref true in
          String.iter
            (fun c ->
              let d =
                if c >= '0' && c <= '9' then Char.code c - 48
                else if c >= 'a' && c <= 'f' then Char.code c - 87
                else if c >= 'A' && c <= 'F' then Char.code c - 55
                else -1
              in
              if d < 0 || d >= radix then ok := false
              else
                value :=
                  Int64.add
                    (Int64.mul !value (Int64.of_int radix))
                    (Int64.of_int d);
              if !value > 0xFFFFFFFFL then ok := false)
            digits;
          if !ok then Some !value else None
    in
    let rec collect acc = function
      | [] -> Some (List.rev acc)
      | part :: rest -> (
          match parse_part part with
          | Some v -> collect (v :: acc) rest
          | None -> None)
    in
    match collect [] parts with
    | None -> None
    | Some numbers ->
        let count = List.length numbers in
        let last = List.nth numbers (count - 1) in
        let limit =
          Int64.shift_left 1L (8 * (5 - count))
        in
        if last >= limit then None
        else if
          List.exists
            (fun v -> v > 255L)
            (List.filteri (fun i _ -> i < count - 1) numbers)
        then None
        else
          let addr =
            List.fold_left
              (fun acc (i, v) ->
                if i < count - 1 then
                  Int64.add acc
                    (Int64.shift_left v (8 * (3 - i)))
                else Int64.add acc v)
              0L
              (List.mapi (fun i v -> (i, v)) numbers)
          in
          Some
            (Printf.sprintf "%Ld.%Ld.%Ld.%Ld"
               (Int64.shift_right_logical addr 24)
               (Int64.logand (Int64.shift_right_logical addr 16) 255L)
               (Int64.logand (Int64.shift_right_logical addr 8) 255L)
               (Int64.logand addr 255L))

let url_ends_in_number host =
  let parts = String.split_on_char '.' host in
  let last =
    match List.rev parts with
    | "" :: prev :: _ -> prev
    | last :: _ -> last
    | [] -> ""
  in
  last <> ""
  && (String.for_all
        (fun c -> c >= '0' && c <= '9')
        last
      || url_parse_ipv4 last <> None
         && String.length last >= 2
         && last.[0] = '0')

(* IPv6 literal: validate and render in the url crate's
   compressed form (longest zero run of >= 2, lowercase). *)
let url_parse_ipv6 inner =
  let parse_groups s =
    if s = "" then Some []
    else
      let parts = String.split_on_char ':' s in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] when String.contains last '.' -> (
            match url_parse_ipv4 last with
            | Some dotted -> (
                match
                  List.map int_of_string_opt
                    (String.split_on_char '.' dotted)
                with
                | [ Some a; Some b; Some c; Some d ] ->
                    Some
                      (List.rev acc
                      @ [ (a lsl 8) lor b; (c lsl 8) lor d ])
                | _ -> None)
            | None -> None)
        | part :: rest ->
            if
              part = "" || String.length part > 4
              || not
                   (String.for_all
                      (fun c ->
                        (c >= '0' && c <= '9')
                        || (c >= 'a' && c <= 'f')
                        || (c >= 'A' && c <= 'F'))
                      part)
            then None
            else
              go (int_of_string ("0x" ^ part) :: acc) rest
      in
      go [] parts
  in
  let double =
    let rec find i =
      if i + 1 >= String.length inner then None
      else if inner.[i] = ':' && inner.[i + 1] = ':' then Some i
      else find (i + 1)
    in
    find 0
  in
  let groups =
    match double with
    | None -> (
        match parse_groups inner with
        | Some gs when List.length gs = 8 -> Some gs
        | _ -> None)
    | Some i -> (
        let left = String.sub inner 0 i in
        let right =
          String.sub inner (i + 2) (String.length inner - i - 2)
        in
        if String.contains right ':' && starts_with right ":"
        then None
        else
          match (parse_groups left, parse_groups right) with
          | Some l, Some r
            when List.length l + List.length r < 8 ->
              Some
                (l
                @ List.init
                    (8 - List.length l - List.length r)
                    (fun _ -> 0)
                @ r)
          | _ -> None)
  in
  match groups with
  | None -> None
  | Some gs ->
      if List.exists (fun g -> g > 0xFFFF) gs then None
      else
        let arr = Array.of_list gs in
        (* longest run of zeros, length >= 2, first wins *)
        let best_start = ref (-1) and best_len = ref 0 in
        let i = ref 0 in
        while !i < 8 do
          if arr.(!i) = 0 then (
            let start = !i in
            while !i < 8 && arr.(!i) = 0 do
              incr i
            done;
            if !i - start > !best_len then (
              best_len := !i - start;
              best_start := start))
          else incr i
        done;
        if !best_len < 2 then best_start := -1;
        let buf = Buffer.create 32 in
        Buffer.add_char buf '[';
        let i = ref 0 in
        while !i < 8 do
          if !i = !best_start then (
            if !i = 0 then Buffer.add_string buf "::"
            else Buffer.add_char buf ':';
            i := !i + !best_len;
            if !i >= 8 && !best_start > 0 then
              Buffer.add_char buf ':')
          else (
            if !i > 0 && Buffer.contents buf <> "["
               && not
                    (String.length (Buffer.contents buf) >= 2
                    && String.sub
                         (Buffer.contents buf)
                         (String.length (Buffer.contents buf) - 1)
                         1
                       = ":")
            then Buffer.add_char buf ':';
            Buffer.add_string buf (Printf.sprintf "%x" arr.(!i));
            incr i)
        done;
        if gs = [ 0; 0; 0; 0; 0; 0; 0; 0 ] then Some "[::]"
        else Buffer.contents buf ^ "]" |> Option.some

let url_normalize_host raw_host =
  if raw_host = "" then None
  else if raw_host.[0] = '[' then
    if
      String.length raw_host >= 2
      && raw_host.[String.length raw_host - 1] = ']'
    then
      url_parse_ipv6
        (String.sub raw_host 1 (String.length raw_host - 2))
    else None
  else
    let decoded = url_percent_decode raw_host in
    (* forbidden domain codepoints (WHATWG) *)
    let forbidden =
      String.exists
        (fun c ->
          Char.code c <= 0x20 || Char.code c = 0x7F
          || String.contains "#%/:?@[\\]^|" c)
        decoded
    in
    if forbidden then None
    else if url_ends_in_number decoded then
      url_parse_ipv4 decoded
    else
      match
        Codex_idna_bidi_contextj.domain_to_ascii_checked
          Codex_idna_mapping_table.uts46_options_url decoded
      with
      | Ok ascii -> Some ascii
      | Error _ -> None

let url_normalize_path raw_path =
  (* split query/fragment first *)
  let path, query, fragment =
    let split_at chars s =
      let rec go i =
        if i >= String.length s then (s, None)
        else if String.contains chars s.[i] then
          ( String.sub s 0 i,
            Some
              ( s.[i],
                String.sub s (i + 1) (String.length s - i - 1) ) )
        else go (i + 1)
      in
      go 0
    in
    let before_frag, frag = split_at "#" raw_path in
    let path, query = split_at "?" before_frag in
    ( path,
      (match query with
       | Some (_, q) -> Some q
       | None -> None),
      match frag with Some (_, f) -> Some f | None -> None )
  in
  let segments =
    String.split_on_char '/' path
    |> List.map (fun seg ->
           String.map (fun c -> if c = '\\' then '/' else c) seg)
    |> List.concat_map (String.split_on_char '/')
  in
  let is_dot seg =
    let lower = String.lowercase_ascii seg in
    seg = "." || lower = "%2e"
  in
  let is_double_dot seg =
    let lower = String.lowercase_ascii seg in
    seg = ".." || lower = "%2e." || lower = ".%2e"
    || lower = "%2e%2e"
  in
  let rec process acc trailing = function
    | [] -> (List.rev acc, trailing)
    | seg :: rest ->
        if is_double_dot seg then
          process
            (match acc with _ :: tl -> tl | [] -> [])
            true rest
        else if is_dot seg then process acc true rest
        else process (seg :: acc) false rest
  in
  (* first segment is empty (path starts with /) or the
     whole path when the authority ran to the end *)
  let segments =
    match segments with "" :: rest -> rest | segs -> segs
  in
  let kept, trailing = process [] false segments in
  let buf = Buffer.create 64 in
  List.iter
    (fun seg ->
      Buffer.add_char buf '/';
      url_percent_encode buf "\"<>`^{}" seg)
    kept;
  if kept = [] || trailing then Buffer.add_char buf '/';
  (match query with
   | Some q ->
       Buffer.add_char buf '?';
       url_percent_encode buf "\"<>`#" q
   | None -> ());
  (match fragment with
   | Some f ->
       Buffer.add_char buf '#';
       url_percent_encode buf "\"<>`" f
   | None -> ());
  Buffer.contents buf

let parse_url raw =
  (* C0-or-space trim, then tab/LF/CR removal *)
  let trimmed =
    let n = String.length raw in
    let start = ref 0 and stop = ref n in
    while !start < n && url_is_c0_or_space raw.[!start] do
      incr start
    done;
    while !stop > !start && url_is_c0_or_space raw.[!stop - 1] do
      decr stop
    done;
    String.sub raw !start (!stop - !start)
  in
  let cleaned =
    let buf = Buffer.create (String.length trimmed) in
    String.iter
      (fun c ->
        if c <> '\t' && c <> '\n' && c <> '\r' then
          Buffer.add_char buf c)
      trimmed;
    Buffer.contents buf
  in
  match split_once cleaned ":" with
  | None -> None
  | Some (scheme_raw, rest) ->
      let scheme = String.lowercase_ascii scheme_raw in
      let scheme_valid =
        scheme <> ""
        && scheme.[0] >= 'a' && scheme.[0] <= 'z'
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z')
               || (c >= '0' && c <= '9')
               || c = '+' || c = '-' || c = '.')
             scheme
      in
      if
        not scheme_valid || (scheme <> "http" && scheme <> "https")
      then None
      else
        (* special scheme: skip any run of / and \ *)
        let rest =
          let i = ref 0 in
          while
            !i < String.length rest
            && (rest.[!i] = '/' || rest.[!i] = '\\')
          do
            incr i
          done;
          String.sub rest !i (String.length rest - !i)
        in
        let authority_end =
          let rec go i =
            if i >= String.length rest then i
            else
              match rest.[i] with
              | '/' | '\\' | '?' | '#' -> i
              | _ -> go (i + 1)
          in
          go 0
        in
        let authority = String.sub rest 0 authority_end in
        let tail =
          String.sub rest authority_end
            (String.length rest - authority_end)
        in
        (* userinfo ends at the last @ *)
        let userinfo, host_port =
          match String.rindex_opt authority '@' with
          | None -> (None, authority)
          | Some i ->
              ( Some (String.sub authority 0 i),
                String.sub authority (i + 1)
                  (String.length authority - i - 1) )
        in
        let credentials_ok =
          match userinfo with
          | None -> true
          | Some info -> (
              (* username empty and password absent *)
              match split_once info ":" with
              | None -> info = ""
              | Some _ -> false)
        in
        if not credentials_ok then None
        else
          let host_raw, port_raw =
            if starts_with host_port "[" then
              match find_sub host_port "]" with
              | Some i ->
                  ( String.sub host_port 0 (i + 1),
                    String.sub host_port (i + 1)
                      (String.length host_port - i - 1) )
              | None -> (host_port, "")
            else
              match split_once host_port ":" with
              | Some (h, p) -> (h, ":" ^ p)
              | None -> (host_port, "")
          in
          let port =
            if port_raw = "" then Some ""
            else if port_raw = ":" then Some ""
            else
              let digits =
                String.sub port_raw 1 (String.length port_raw - 1)
              in
              if
                digits = ""
                || not
                     (String.for_all
                        (fun c -> c >= '0' && c <= '9')
                        digits)
              then None
              else
                match int_of_string_opt digits with
                | Some value when value <= 65535 ->
                    if
                      (scheme = "http" && value = 80)
                      || (scheme = "https" && value = 443)
                    then Some ""
                    else Some (":" ^ string_of_int value)
                | _ -> None
          in
          (match (url_normalize_host host_raw, port) with
           | Some host, Some port ->
               Some
                 { pu_scheme = scheme;
                   pu_host = host;
                   pu_rest = port ^ url_normalize_path tail }
           | _ -> None)

let web_url raw =
  match parse_url raw with
  | Some u -> Some (u.pu_scheme ^ "://" ^ u.pu_host ^ u.pu_rest)
  | None -> None

let web_url_value j =
  match as_str j with
  | Some raw -> (match web_url raw with Some _ -> Some raw | None -> None)
  | None -> None

(* Any parseable URL with data scheme or userinfo makes
   display() decline (mcp.rs display): Url::parse succeeds
   and (scheme == data || username non-empty || password
   present). Fix round 9: scheme/authority scanning now
   follows the same trim/tab-removal and last-@ rules;
   opaque-path schemes (mailto:, data:) carry no
   userinfo. *)
let url_has_credentials_or_data raw =
  let trimmed =
    let buf = Buffer.create (String.length raw) in
    String.iter
      (fun c ->
        if c <> '\t' && c <> '\n' && c <> '\r' then
          Buffer.add_char buf c)
      raw;
    Buffer.contents buf
  in
  let trimmed =
    let n = String.length trimmed in
    let start = ref 0 and stop = ref n in
    while !start < n && url_is_c0_or_space trimmed.[!start] do
      incr start
    done;
    while !stop > !start && url_is_c0_or_space trimmed.[!stop - 1] do
      decr stop
    done;
    String.sub trimmed !start (!stop - !start)
  in
  match split_once trimmed ":" with
  | None -> false
  | Some (scheme_raw, rest) ->
      let scheme = String.lowercase_ascii scheme_raw in
      let scheme_valid =
        scheme <> ""
        && scheme.[0] >= 'a' && scheme.[0] <= 'z'
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z')
               || (c >= '0' && c <= '9')
               || c = '+' || c = '-' || c = '.')
             scheme
      in
      if not scheme_valid then false
      else if scheme = "data" then true
      else if
        List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp"; "file" ]
      then
        (* special schemes always have an authority *)
        let rest =
          let i = ref 0 in
          while
            !i < String.length rest
            && (rest.[!i] = '/' || rest.[!i] = '\\')
          do
            incr i
          done;
          String.sub rest !i (String.length rest - !i)
        in
        let authority =
          let rec go i =
            if i >= String.length rest then rest
            else
              match rest.[i] with
              | '/' | '\\' | '?' | '#' -> String.sub rest 0 i
              | _ -> go (i + 1)
          in
          go 0
        in
        (match String.rindex_opt authority '@' with
         | None -> false
         | Some i ->
             let info = String.sub authority 0 i in
             info <> "" || String.contains info ':')
      else if starts_with rest "//" then
        let rest = String.sub rest 2 (String.length rest - 2) in
        let authority =
          let rec go i =
            if i >= String.length rest then rest
            else
              match rest.[i] with
              | '/' | '?' | '#' -> String.sub rest 0 i
              | _ -> go (i + 1)
          in
          go 0
        in
        (match String.rindex_opt authority '@' with
         | None -> false
         | Some i ->
             let info = String.sub authority 0 i in
             info <> "" || String.contains info ':')
      else false

(* ---------- strict-ish serde decoders ----------
   Missing fields can default where upstream declares
   it; a present field must have the declared type.
   unwrap_or_skip fields are absent-or-value: a present
   null / wrong-typed value fails the whole decode
   (serde_with::rust::unwrap_or_skip on Option<T>). *)

let dec_string j = as_str j
let dec_bool j = J.as_bool j

let dec_string_list j =
  match as_array j with
  | Some xs ->
      let rec go = function
        | [] -> Some []
        | x :: rest -> (
            match (as_str x, go rest) with
            | Some s, Some ss -> Some (s :: ss)
            | _ -> None)
      in
      go xs
  | None -> None

let dec_u32 j =
  match j with
  | J.Number n -> (
      try
        let v = Int64.of_string n in
        if v >= 0L && v <= 4294967295L then Some (Int64.to_int v)
        else None
      with _ -> None)
  | _ -> None

let dec_u64 j =
  match j with
  | J.Number n -> (
      try
        let v = Int64.of_string n in
        if v >= 0L then Some v else None
      with _ -> None)
  | _ -> None

(* native::optional: absent -> Ok None; present must
   deserialize (including explicit null for Option<T>
   targets is handled by callers' decoders). *)
let optional_field obj key dec =
  match J.find key obj with
  | None -> Some None
  | Some v -> (match dec v with Some x -> Some (Some x) | None -> None)

(* None = decode failure; Some None = absent; Some (Some s)
   = present string. *)
let unwrap_or_skip_string obj key =
  match J.find key obj with
  | None -> Some None
  | Some v -> (match as_str v with Some s -> Some (Some s) | None -> None)

let dec_site_automation j =
  match (dec_string (get "id" j), dec_string (get "title" j),
         dec_bool (get "is_enabled" j), dec_string (get "schedule" j))
  with
  | Some id, Some title, Some is_enabled, Some schedule ->
      let display =
        match J.find "display_schedule" j with
        | None | Some J.Null -> Some None
        | Some v -> (
            match as_str v with Some s -> Some (Some s) | None -> None)
      in
      let next =
        match J.find "next_run_times" j with
        | None | Some J.Null -> Some None
        | Some v -> (
            match dec_string_list v with
            | Some ts -> Some (Some ts)
            | None -> None)
      in
      (match (display, next) with
       | Some display_schedule, Some next_run_times ->
           Some
             { sa_id = id; sa_title = title; sa_is_enabled = is_enabled;
               sa_schedule = schedule; sa_display_schedule = display_schedule;
               sa_next_run_times = next_run_times }
       | _ -> None)
  | _ -> None

let dec_browser_tab j =
  match
    ( dec_u64 (get "id" j), unwrap_or_skip_string j "title",
      unwrap_or_skip_string j "url",
      unwrap_or_skip_string j "faviconUrl" )
  with
  | Some id, Some title, Some url, Some favicon_url ->
      Some
        { bt_id = id; bt_title = title; bt_url = url;
          bt_favicon_url = favicon_url }
  | _ -> None

let dec_browser_history j =
  match (dec_string (get "provider" j), dec_string (get "browser_id" j))
  with
  | Some provider, Some browser_id ->
      Some { bh_provider = provider; bh_browser_id = browser_id }
  | _ -> None

let dec_computer_use_app j =
  if is_null j then Some None
  else
    match as_str (get "kind" j) with
    | Some "appId" -> (
        match dec_string (get "appId" j) with
        | Some id -> Some (Some (App_id id))
        | None -> None)
    | Some "displayName" -> (
        match dec_string (get "displayName" j) with
        | Some name -> Some (Some (Display_name name))
        | None -> None)
    | _ -> None

let dec_automation_snapshot j =
  if is_null j then Some None
  else
    match
      ( (match as_str (get "kind" j) with
         | Some k -> automation_kind_of_string k
         | None -> None),
        dec_string (get "name" j),
        dec_string (get "rrule" j) )
    with
    | Some kind, Some name, Some rrule ->
        Some (Some { asn_kind = kind; asn_name = name; asn_rrule = rrule })
    | _ -> None

let dec_external_resource j =
  match (dec_string (get "id" j), dec_string (get "url" j),
         as_array (get "activities" j))
  with
  | Some id, Some url, Some acts ->
      let rec go = function
        | [] -> Some []
        | x :: rest -> (
            match
              ( (match as_str x with
                 | Some s -> resource_activity_of_string s
                 | None -> None),
                go rest )
            with
            | Some a, Some aa -> Some (a :: aa)
            | _ -> None)
      in
      (match
         ( go acts, unwrap_or_skip_string j "title",
           unwrap_or_skip_string j "mimeType" )
       with
       | Some activities, Some title, Some mime_type ->
           Some
             { er_id = id; er_url = url; er_title = title;
               er_mime_type = mime_type; er_activities = activities }
       | _ -> None)
  | _ -> None

let dec_provider_credit j =
  match (dec_string (get "id" j), dec_string (get "title" j)) with
  | Some id, Some title ->
      (* icons: DefaultOnError -- any decode failure
         degrades the whole field to None. *)
      let icons =
        match J.find "icons" j with
        | None | Some J.Null -> None
        | Some v -> (
            match as_array v with
            | None -> None
            | Some xs ->
                let rec go = function
                  | [] -> Some []
                  | x :: rest -> (
                      match
                        ( dec_string (get "src" x),
                          unwrap_or_skip_string x "theme", go rest )
                      with
                      | Some src, Some theme, Some ss ->
                          Some ({ pi_src = src; pi_theme = theme } :: ss)
                      | _ -> None)
                in
                go xs)
      in
      (match
         ( unwrap_or_skip_string j "accessMode",
           match J.find "delayMinutes" j with
           | None -> Some None
           | Some v -> (
               match dec_u32 v with
               | Some minutes -> Some (Some minutes)
               | None -> None) )
       with
       | Some access_mode, Some delay_minutes ->
           Some
             { pc_id = id; pc_title = title; pc_icons = icons;
               pc_access_mode = access_mode;
               pc_delay_minutes = delay_minutes }
       | _ -> None)
  | _ -> None

let dec_list dec j =
  match as_array j with
  | None -> None
  | Some xs ->
      let rec go = function
        | [] -> Some []
        | x :: rest -> (
            match (dec x, go rest) with
            | Some v, Some vs -> Some (v :: vs)
            | _ -> None)
      in
      go xs

(* chrono DateTime::parse_from_rfc3339 shape check
   (fix round 11, #86): YYYY-MM-DDTHH:MM:SS[.frac]
   (Z|+-HH:MM[:SS]), real calendar date, leap-second 60
   rejected by caller pre-checks for the seconds field
   spelling. Chrono's %:z offset accepts optional offset
   seconds and any fraction digit count (truncated to
   nanoseconds); FixedOffset range is strictly inside
   +-24h, so 23:59:59 is the largest valid offset. *)
let rfc3339_valid s =
  let n = String.length s in
  let digit i = i < n && s.[i] >= '0' && s.[i] <= '9' in
  let num i len =
    let rec go k acc =
      if k = len then Some acc
      else if digit (i + k) then
        go (k + 1) ((acc * 10) + (Char.code s.[i + k] - 48))
      else None
    in
    go 0 0
  in
  if n < 20 then false
  else
    match
      ( num 0 4, num 5 2, num 8 2, num 11 2, num 14 2, num 17 2 )
    with
    | Some year, Some month, Some day, Some hour, Some minute, Some second
      when s.[4] = '-' && s.[7] = '-' && (s.[10] = 'T' || s.[10] = 't')
           && s.[13] = ':' && s.[16] = ':' ->
        let leap =
          year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
        in
        let days_in_month =
          match month with
          | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
          | 4 | 6 | 9 | 11 -> 30
          | 2 -> if leap then 29 else 28
          | _ -> 0
        in
        if month < 1 || month > 12 || day < 1 || day > days_in_month
           || hour > 23 || minute > 59 || second > 60
        then false
        else
          let i = ref 19 in
          if !i < n && s.[!i] = '.' then (
            incr i;
            let start = !i in
            while !i < n && digit !i do incr i done;
            if !i = start then i := -1);
          if !i < 0 || !i >= n then false
          else if s.[!i] = 'Z' || s.[!i] = 'z' then !i = n - 1
          else if s.[!i] = '+' || s.[!i] = '-' then
            (* +-HH:MM with chrono's optional :SS offset
               seconds; no other trailing bytes. *)
            (!i + 6 = n
             || (!i + 9 = n && s.[!i + 6] = ':'))
            && s.[!i + 3] = ':'
            && (match (num (!i + 1) 2, num (!i + 4) 2) with
                | Some h, Some m ->
                    h <= 23 && m <= 59
                    && (!i + 6 = n
                        || (match num (!i + 7) 2 with
                            | Some sec -> sec <= 59
                            | None -> false))
                | _ -> false)
          else false
    | _ -> false

(* ---------- tool_cards.rs ---------- *)

(* Pages/Sites result envelope: first non-null wins,
   even when malformed. *)
let payload value =
  let result = get "result" value in
  let candidates =
    [ get "structuredContent" value;
      get "structured_content" value;
      get "structuredContent" result;
      get "structured_content" result;
      result ]
  in
  match List.find_opt (fun v -> not (is_null v)) candidates with
  | Some v -> v
  | None -> value

let is_drive name =
  let words =
    let buf = Buffer.create 16 in
    let acc = ref [] in
    let flush () =
      if Buffer.length buf > 0 then (
        acc := Buffer.contents buf :: !acc;
        Buffer.clear buf)
    in
    String.iter
      (fun c ->
        if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
        then Buffer.add_char buf c
        else flush ())
      name;
    flush ();
    List.rev !acc
  in
  let rec pairs = function
    | a :: (b :: _ as rest) ->
        (eq_ignore_case a "google" && eq_ignore_case b "drive")
        || pairs rest
    | _ -> false
  in
  pairs words

let drive_card result_json : card_extraction option =
  (* result = McpToolCallResult; sources read from the
     outer structuredContent even for proxy calls. *)
  let result =
    match J.find "structuredContent" result_json with
    | Some v -> v
    | None -> J.Null
  in
  let keys =
    [ "documentUrl"; "document_url"; "fileUrl"; "file_url";
      "presentationUrl"; "presentation_url"; "spreadsheetUrl";
      "spreadsheet_url"; "display_url"; "url"; "webViewLink";
      "web_view_link" ]
  in
  let rec collect urls = function
    | [] -> Some (List.rev urls)
    | key :: rest -> (
        match as_str (get key result) with
        | Some url when not (List.mem url urls) -> (
            match web_url url with
            | Some _ -> collect (url :: urls) rest
            | None -> None)
        | _ -> collect urls rest)
  in
  match collect [] keys with
  | None -> None
  | Some [] -> Some No_card
  | Some urls ->
      let title =
        List.find_map label_of
          [ get "title" result;
            get "display_title" result;
            get "name" result;
            get_path [ "properties"; "title" ] result ]
      in
      let mime_type =
        match label_of (get "mimeType" result) with
        | Some _ as v -> v
        | None -> label_of (get "mime_type" result)
      in
      Some (Card (Card_drive { urls; title; mime_type }))

let is_site server tool uri =
  let bundled =
    "/connector_20205bf7d4e99a89d7154bb849718324/implicit_link::connector_20205bf7d4e99a89d7154bb849718324/"
  in
  (server = "codex_apps"
   && (starts_with tool "sites." || starts_with tool "sites_"))
  || (match uri with
      | Some uri ->
          starts_with uri bundled || starts_with uri "/sites/"
          || starts_with uri "connectors://sites/"
      | None -> false)

let site_schedule_card result : tool_card option =
  if not (eq_bool (get "success" result) true)
     || not (is_object (get "automation" result))
  then None
  else
    match dec_site_automation (get "automation" result) with
    | None -> None
    | Some automation ->
        if trim automation.sa_id = "" || trim automation.sa_title = ""
        then None
        else
          let times_ok, automation =
            match automation.sa_next_run_times with
            | None -> (true, automation)
            | Some times ->
                let valid time =
                  String.length time > 10 && time.[10] = 'T'
                  && not (ends_with time "z")
                  && not
                       (String.length time >= 19
                        && String.sub time 17 2 = "60")
                  && rfc3339_valid time
                in
                if not (List.for_all valid times) then (false, automation)
                else
                  let truncated =
                    match times with [] -> [] | t :: _ -> [ t ]
                  in
                  ( true,
                    { automation with
                      sa_next_run_times =
                        (if truncated = [] then None else Some truncated) }
                  )
          in
          if times_ok then Some (Card_site_schedule automation) else None

let schedule_suggestion value : site_schedule_suggestion option option =
  if is_null value then Some None
  else
    match (as_str (get "title" value), as_str (get "prompt" value)) with
    | Some title_raw, Some prompt_raw ->
        let title = trim title_raw and prompt = trim prompt_raw in
        let schedule = get "schedule" value in
        let schedule_ok =
          is_null schedule
          || (match as_str schedule with
              | Some s ->
                  let len = utf16_len s in
                  len >= 1 && len <= 1000
              | None -> false)
        in
        let title_len = utf16_len title and prompt_len = utf16_len prompt in
        if title_len >= 1 && title_len <= 200 && prompt_len >= 1
           && prompt_len <= 8000 && schedule_ok
        then
          Some
            (Some
               { sss_title = title; sss_schedule = text schedule })
        else None
    | _ -> None

let site_fields site : site_publication option =
  if not (is_object site) then None
  else
    let url key =
      match get key site with
      | J.String _ as v -> (
          match web_url_value v with
          | Some u -> Some (Some u)
          | None -> None)
      | _ -> Some None
    in
    match
      ( url "current_live_url", url "current_preview_url",
        url "deployment_url", url "url" )
    with
    | Some current_live_url, Some current_preview_url, Some deployment_url,
      Some url_v ->
        let connection = get "mcp_connection" site in
        Some
          { sp_project_id = text (get "project_id" site);
            sp_id = text (get "id" site);
            sp_version_id = text (get "version_id" site);
            sp_type = text (get "type" site);
            sp_updated_at = text (get "updated_at" site);
            sp_kind = text (get "kind" site);
            sp_status = text (get "status" site);
            sp_slug = text (get "slug" site);
            sp_title = text (get "title" site);
            sp_is_current = J.as_bool (get "is_current" site);
            sp_is_async_publication =
              J.as_bool (get "is_async_publication" site);
            sp_has_mcp =
              (match J.find "has_mcp" site with
               | Some v when is_null v || is_bool v -> Some (J.as_bool v)
               | _ -> None);
            sp_current_live_url = current_live_url;
            sp_current_preview_url = current_preview_url;
            sp_deployment_url = deployment_url;
            sp_url = url_v;
            sp_error =
              (if is_null (get "error" site) then None else Some true);
            sp_mcp_connection =
              is_object connection
              && (is_null (get "plugin_id" connection)
                  || (match as_str (get "plugin_id" connection) with
                      | Some s -> s <> ""
                      | None -> false)) }
    | _ -> None

let site_card result arguments : tool_card option =
  let site = payload result in
  match site_fields site with
  | None -> None
  | Some publication ->
      let deployment =
        if is_object (get "deployment" site) then
          match site_fields (get "deployment" site) with
          | Some d -> Some (Some d)
          | None -> None
        else Some None
      in
      (match deployment with
       | None -> None
       | Some deployment ->
           Some
             (Card_site
                { project_id =
                    (if publication.sp_project_id = None then
                       match J.find "project_id" arguments with
                       | Some v -> text v
                       | None -> None
                     else None);
                  receipt =
                    { sr_publication = publication;
                      sr_deployment = deployment;
                      sr_schedule_suggestion =
                        (match J.find "schedule_suggestion" site with
                         | Some v -> schedule_suggestion v
                         | None -> None) } }))

let web_mcp_call call : web_mcp_call option =
  match (as_str (get "name" call), as_str (get "kind" call)) with
  | Some name, Some kind_raw ->
      let kind =
        match kind_raw with
        | "listTools" when name = "webmcp_list_tools" -> Some List_tools
        | "invokeTool" when trim name <> "" -> Some Invoke_tool
        | _ -> None
      in
      (match (kind, as_object call) with
       | Some kind, Some fields ->
           let invoke = kind = Invoke_tool in
           let field_ok (key, value) =
             match key with
             | "sourceHostname" ->
                 is_object value = false
                 && (match as_str value with
                     | Some s -> s <> ""
                     | None -> false)
             | "title" | "description" | "outputJson" ->
                 as_str value <> None
             | "readOnlyHint" | "hasDetails" -> is_bool value
             | "outputTruncated" -> eq_bool value true
             | "inputJson" -> (not invoke) || as_str value <> None
             | "inputTruncated" -> (not invoke) || eq_bool value true
             | _ -> true
           in
           if not (List.for_all field_ok fields) then None
           else
             Some
               { wmc_kind = kind;
                 wmc_name = name;
                 wmc_title = text (get "title" call);
                 wmc_source_hostname = text (get "sourceHostname" call);
                 wmc_has_details =
                   (invoke && as_str (get "inputJson" call) <> None)
                   || as_str (get "outputJson" call) <> None }
       | _ -> None)
  | _ -> None

let browser_card meta arguments : tool_card option =
  let source = get_path [ "codex/toolSurface" ] meta in
  let page_url = ref None in
  let surface : tool_surface option option =
    match as_str (get "kind" source) with
    | Some "browserUse" ->
        let string_field key =
          match J.find key source with
          | None -> Some None
          | Some v -> (
              match as_str v with
              | Some s -> Some (Some s)
              | None -> None)
        in
        (match
           ( string_field "backend", string_field "browserFamily",
             string_field "extensionInstanceId",
             (match J.find "sessionEnded" source with
              | None -> Some None
              | Some v -> (
                  match J.as_bool v with
                  | Some b -> Some (Some b)
                  | None -> None)) )
         with
         | Some backend, Some browser_family, Some extension_instance_id,
           Some session_ended ->
             let web_mcp_calls =
               match as_array (get "webMcpCalls" source) with
               | None -> None
               | Some calls -> dec_list web_mcp_call (J.Array calls)
             in
             let surface0 =
               { bus_backend = backend;
                 bus_browser_family = browser_family;
                 bus_extension_instance_id = extension_instance_id;
                 bus_browser_id = None;
                 bus_history = None;
                 bus_session_ended = session_ended;
                 bus_open_tabs = None;
                 bus_web_mcp_calls = web_mcp_calls }
             in
             let history = get "history" source in
             let with_history : browser_use_surface option =
               match as_str (get "browserId" source) with
               | Some id
                 when id <> "" && eq_str (get "browser_id" history) id
                      && (match
                            ( as_str (get "backend" source),
                              as_str (get "provider" history) )
                          with
                          | Some "iab", Some "iab" -> true
                          | Some "chrome", Some ("chrome" | "edge") -> true
                          | _ -> false) ->
                   if not (is_null (get "handoff" history))
                      || (eq_bool (get "screenshot" history) true
                          && eq_bool
                               (get_path [ "screenshot"; "canPersist" ]
                                  source)
                               true)
                   then None (* decline whole card *)
                   else
                     (match dec_browser_history history with
                      | Some h ->
                          Some
                            { surface0 with bus_browser_id = Some id;
                                            bus_history = Some h }
                      | None -> None)
               | _ -> Some surface0
             in
             (match with_history with
              | None -> None
              | Some surface1 ->
                  let with_tabs =
                    match J.find "openTabs" source with
                    | None -> Some surface1
                    | Some tabs_json -> (
                        match dec_list dec_browser_tab tabs_json with
                        | None -> None
                        | Some tabs ->
                            let urls_ok =
                              List.for_all
                                (fun tab ->
                                  List.for_all
                                    (fun u ->
                                      match u with
                                      | None -> true
                                      | Some u -> web_url u <> None)
                                    [ tab.bt_url; tab.bt_favicon_url ])
                                tabs
                            in
                            if urls_ok then
                              Some { surface1 with bus_open_tabs = Some tabs }
                            else None)
                  in
                  (match with_tabs with
                   | None -> None
                   | Some surface2 ->
                       let url_candidate =
                         match J.find "url" (get "browser_use" meta) with
                         | Some _ as v -> v
                         | None ->
                             J.find "pageUrl" (get "screenshot" source)
                       in
                       (match url_candidate with
                        | None -> Some (Some (Browser_use surface2))
                        | Some u -> (
                            match web_url_value u with
                            | Some url ->
                                page_url := Some url;
                                Some (Some (Browser_use surface2))
                            | None -> None))))
         | _ -> None)
    | Some "computerUse" -> (
        match dec_computer_use_app (get "app" source) with
        | Some app -> Some (Some (Computer_use app))
        | None -> None)
    | None when is_null source -> Some None
    | _ -> None
  in
  match surface with
  | None -> None
  | Some surface ->
      let title =
        match surface with
        | None -> label_of (get "title" arguments)
        | Some (Browser_use b) when b.bus_browser_id <> None ->
            label_of (get "title" arguments)
        | Some _ -> None
      in
      Some
        (Card_browser_tool
           { surface;
             page_url = !page_url;
             title;
             computer_use_chrome =
               eq_bool (get "codex/computerUseChrome" meta) true })

(* ---------- native.rs ---------- *)

let native_card tool args texts success : tool_card option =
  match tool with
  | "request_environment_input"
    when success && eq_str (get "mode" args) "review" ->
      Some Card_environment_review
  | "finalize_environment" -> (
      match
        ( text (get "name" args), text (get "access" args),
          optional_field args "networkEnabled" dec_bool,
          dec_string_list (get "repositories" args),
          dec_string_list (get "secretNames" args),
          optional_field args "networkDomains" dec_string_list )
      with
      | Some name, Some access, Some network_enabled, Some repositories,
        Some secret_names, Some network_domains ->
          Some
            (Card_environment_setup
               { name; access;
                 network_enabled =
                   (match network_enabled with
                    | Some b -> b | None -> false);
                 success; repositories; secret_names; network_domains })
      | _ -> None)
  | "create_thread" when success -> (
      match texts with
      | [] -> None
      | first :: _ -> (
          match parse_json first with
          | None -> None
          | Some result -> (
              match optional_field result "kind" dec_string with
              | None -> None
              | Some kind_opt ->
                  let kind =
                    match kind_opt with Some k -> k | None -> "codex"
                  in
                  let nonblank key =
                    match as_str (get key result) with
                    | Some s ->
                        let t = trim s in
                        if t = "" then None else Some t
                    | None -> None
                  in
                  let host_id : string option option =
                    if kind = "codex" && J.find "hostId" result <> None
                    then
                      match nonblank "hostId" with
                      | Some h -> Some (Some h)
                      | None -> None
                    else if kind = "codex" || kind = "chatgpt" then
                      Some None
                    else None
                  in
                  (match host_id with
                   | None -> None
                   | Some host_id ->
                       let thread_id = nonblank "threadId" in
                       let client_thread_id : string option option =
                         if thread_id <> None then Some None
                         else if kind = "chatgpt" then
                           match nonblank "clientThreadId" with
                           | Some c -> Some (Some c)
                           | None -> None
                         else
                           match as_str (get "clientThreadId" result) with
                           | Some id
                             when starts_with id "client-new-thread:" ->
                               Some (Some id)
                           | _ -> None
                       in
                       (match client_thread_id with
                        | None -> None
                        | Some client_thread_id ->
                            Some
                              (Card_created_task
                                 { kind;
                                   thread_id;
                                   client_thread_id;
                                   host_id;
                                   target =
                                     text
                                       (get_path
                                          [ "target"; "environment";
                                            "type" ]
                                          args) }))))))
  | "automation_update" when success -> (
      let objects =
        List.filter (fun s -> contains_char s '{') texts
      in
      let result =
        match objects with
        | [] -> Some J.Null
        | [ body ] -> parse_json body
        | _ -> None
      in
      match (result, as_str (get "id" args), as_object args) with
      | Some result, Some id_raw, Some fields ->
          let id = trim id_raw in
          if id = "" || List.length fields <> 2 then None
          else
            (match as_str (get "mode" args) with
             | Some "view" when is_null result ->
                 Some (Card_automation_view { automation_id = id })
             | Some "delete" when eq_str (get "mode" result) "delete" -> (
                 match as_str (get "automationId" result) with
                 | None -> None
                 | Some automation_id_raw ->
                     let automation_id = trim automation_id_raw in
                     let snapshot = get "snapshot" result in
                     let snapshot_ok =
                       is_null snapshot
                       || (as_str (get "kind" snapshot) <> None
                           && (match as_str (get "name" snapshot) with
                               | Some s -> trim s <> ""
                               | None -> false)
                           && (match as_str (get "rrule" snapshot) with
                               | Some s -> trim s <> ""
                               | None -> false))
                     in
                     if automation_id = ""
                        || as_str (get "deleteStatus" result) = None
                        || not snapshot_ok
                     then None
                     else
                       (match
                          ( (match as_str (get "deleteStatus" result) with
                             | Some s ->
                                 automation_delete_status_of_string s
                             | None -> None),
                            dec_automation_snapshot snapshot )
                        with
                        | Some status, Some snapshot ->
                            Some
                              (Card_automation_delete
                                 { automation_id; status; snapshot })
                        | _ -> None))
             | _ -> None)
      | _ -> None)
  | _ -> None

let collect_dynamic item : record option =
  let namespace = as_str (get "namespace" item) in
  let tool = match as_str (get "tool" item) with
    | Some t -> t | None -> "" in
  let allowed =
    match namespace with
    | Some "codex_app" -> true
    | None ->
        tool = "request_environment_input" || tool = "finalize_environment"
    | Some _ -> false
  in
  if not allowed then None
  else
    let content_items =
      match as_array (get "contentItems" item) with
      | Some xs -> xs
      | None -> []
    in
    let texts =
      List.filter_map
        (fun entry ->
          if eq_str (get "type" entry) "inputText" then
            as_str (get "text" entry)
          else None)
        content_items
    in
    let success =
      eq_str (get "status" item) "completed"
      && eq_bool (get "success" item) true
    in
    match native_card tool (get "arguments" item) texts success with
    | Some card -> Some (Rec_tool_card card)
    | None -> None

(* ---------- pages.rs ---------- *)

let text_blocks content =
  List.filter_map
    (fun part ->
      if eq_str (get "type" part) "text" then Some (get "text" part)
      else None)
    content

let pages_action server tool app_context uri =
  let action =
    match app_context with
    | Some app -> (
        match as_str (get "actionName" app) with
        | Some a -> a
        | None -> tool)
    | None -> tool
  in
  let name =
    List.find_map
      (fun prefix -> strip_prefix action prefix)
      [ "chatgpt_space."; "chatgpt_space_"; "pages_" ]
  in
  let connector_ok =
    match app_context with
    | None -> true
    | Some app -> eq_str (get "connectorId" app) "connector_openai_pages"
  in
  if (server = "pages" || server = "codex_apps") && connector_ok
     && (server = "pages" || app_context <> None || name <> None)
  then Some (match name with Some n -> n | None -> action)
  else
    match uri with
    | Some uri ->
        strip_prefix uri
          "/connector_openai_pages/implicit_link::connector_openai_pages/"
    | None -> None

let page_card tool args result : card_extraction option =
  let page_title page =
    match as_str (get "page_id" page) with
    | Some s when s <> "" ->
        (* Option<String> deserialize: null -> None,
           string -> Some, anything else declines. *)
        (match get "title" page with
         | J.Null -> Some None
         | J.String t -> Some (Some t)
         | _ -> None)
    | _ -> None
  in
  let metadata = get "metadata" result in
  let page_id = get "page_id" args in
  let outcome : (J.t * string option * resource_activity) option option =
    match tool with
    | "create_space" -> (
        match text (get "name" result) with
        | Some name ->
            Some (Some (get "root_page_id" result, Some name, Created))
        | None -> None)
    | "create_page" | "create_canvas" | "create_presentation"
    | "create_spreadsheet" -> (
        match page_title metadata with
        | Some title ->
            Some (Some (get "page_id" metadata, title, Created))
        | None -> None)
    | "move_page" -> (
        match page_title metadata with
        | Some title ->
            Some (Some (get "page_id" metadata, title, Updated))
        | None -> None)
    | "read_page" ->
        let content = get "content" result in
        if page_id <> get "page_id" content then None
        else
          (match page_title content with
           | None -> None
           | Some title ->
               if J.find "metadata" result <> None then
                 match page_title metadata with
                 | None -> None
                 | Some meta_title ->
                     let title =
                       match title with
                       | Some _ as t -> t
                       | None -> meta_title
                     in
                     Some (Some (page_id, title, Read))
               else Some (Some (page_id, title, Read)))
    | "read_page_changes" ->
        if page_id <> get "page_id" result
           || not (is_number (get "through_sequence" result))
           || (match J.find "truncated" result with
               | Some v -> not (is_bool v)
               | None -> false)
           || (match J.find "resync_required" result with
               | Some v -> not (eq_bool v false)
               | None -> false)
        then None
        else
          (match page_title result with
           | None -> None
           | Some title ->
               let title =
                 if eq_bool (get "truncated" result) true then None
                 else title
               in
               Some (Some (page_id, title, Read)))
    | "edit_page" | "patch_page" ->
        let operations = get "operations" args in
        let title_index : int option option =
          match J.find "operation_results" result with
          | Some rows -> (
              match as_array rows with
              | None -> None
              | Some rows ->
                  let rec go applied latest = function
                    | [] -> if applied then Some latest else None
                    | row :: rest -> (
                        match dec_u64 (get "operation_index" row) with
                        | None -> None
                        | Some idx64 ->
                            let index = Int64.to_int idx64 in
                            if eq_str (get "status" row) "rejected" then
                              go applied latest rest
                            else if
                              (match J.find "status" row with
                               | Some s -> not (eq_str s "applied")
                               | None -> false)
                            then None
                            else
                              let ops =
                                match as_array operations with
                                | Some xs -> xs
                                | None -> []
                              in
                              let op =
                                if index < List.length ops then
                                  List.nth ops index
                                else J.Null
                              in
                              let latest =
                                if eq_str (get "op" op) "set_title" then
                                  match latest with
                                  | Some l -> Some (max l index)
                                  | None -> Some index
                                else latest
                              in
                              go true latest rest)
                  in
                  go false None rows)
          | None ->
              if not (is_number (get "new_sequence" result)) then None
              else
                let ops =
                  match as_array operations with
                  | Some xs -> xs
                  | None -> []
                in
                let rec rposition i = function
                  | [] -> None
                  | op :: rest ->
                      if eq_str (get "op" op) "set_title" then
                        match rposition (i + 1) rest with
                        | Some _ as v -> v
                        | None -> Some i
                      else rposition (i + 1) rest
                in
                Some (rposition 0 ops)
        in
        (match title_index with
         | None -> None
         | Some title_index ->
             let title =
               match title_index with
               | None -> None
               | Some i ->
                   let ops =
                     match as_array operations with
                     | Some xs -> xs
                     | None -> []
                   in
                   if i < List.length ops then
                     text (get "title" (List.nth ops i))
                   else None
             in
             Some (Some (page_id, title, Updated)))
    | _ -> Some None (* NoCard *)
  in
  match outcome with
  | None -> None
  | Some None -> Some No_card
  | Some (Some (id, title, activity)) -> (
      match text id with
      | Some page_id when page_id <> "" ->
          Some (Card (Card_page { page_id; title; activity }))
      | _ -> None)

(* ---------- mcp.rs ---------- *)

let resource_activities_key = "openai/resourceActivities"

type receipt = {
  rc_outer_structured : J.t;
  rc_outer_meta : J.t;
  rc_meta : J.t;
  rc_structured : J.t;
  rc_content : J.t list;
  rc_error : bool;
}

let receipt_new server result status =
  let outer_structured =
    match result with
    | Some r -> (
        match J.find "structuredContent" r with
        | Some v -> v
        | None -> J.Null)
    | None -> J.Null
  in
  let outer_meta =
    match result with
    | Some r -> (
        match J.find "_meta" r with Some v -> v | None -> J.Null)
    | None -> J.Null
  in
  let content0 =
    match result with
    | Some r -> (
        match as_array (get "content" r) with
        | Some xs -> xs
        | None -> [])
    | None -> []
  in
  let structured = ref outer_structured in
  let meta = ref outer_meta in
  let content = ref content0 in
  let error = ref false in
  if server = "codex_apps" then (
    (match
       ( as_array (get "content" !structured),
         J.as_bool (get "isError" !structured),
         J.find "meta" !structured,
         J.find "structuredContent" !structured )
     with
     | Some blocks, Some is_error, Some inner_meta, Some inner ->
         content := blocks;
         error := is_error;
         structured := inner;
         if not (is_null inner_meta) then meta := inner_meta
     | _ -> ());
    if as_str (get "error" !structured) <> None
       && as_str (get "error_code" !structured) <> None
       && eq_str (get_path [ "error_data"; "type" ] !structured)
            "mcp_tool_execution_error"
       && eq_bool
            (get_path [ "error_data"; "result"; "isError" ] !structured)
            true
    then error := true);
  { rc_outer_structured = outer_structured;
    rc_outer_meta = outer_meta;
    rc_meta = !meta;
    rc_structured = !structured;
    rc_content = !content;
    rc_error = !error || status = "failed" }

let display receipt connector context_uri ui_uri legacy_uri =
  let meta = receipt.rc_outer_meta in
  let template =
    List.find_map
      (fun m ->
        match as_str (get_path [ "ui"; "resourceUri" ] m) with
        | Some _ as v -> v
        | None -> (
            match as_str (get "ui/resourceUri" m) with
            | Some _ as v -> v
            | None -> as_str (get "openai/outputTemplate" m)))
      [ meta; receipt.rc_meta ]
  in
  let inline = as_object (get "openai/inline-resources" meta) in
  let company_pages =
    as_array (get "company_pages" receipt.rc_outer_structured)
  in
  let requires_full_item =
    receipt.rc_error
    || (match inline with
        | Some rows ->
            List.exists
              (fun (_, row) ->
                eq_str (get "mimeType" row)
                  "application/vnd.openai.citation+json"
                && J.find "value" row <> None)
              rows
        | None -> false)
    || (connector = Some "connector_openai_findata"
        && (match company_pages with
            | Some pages -> pages <> []
            | None -> false))
    || ui_uri <> None
    || as_str (get "openai/widgetSessionId" meta) <> None
    || as_str (get "openai/widgetSessionId" receipt.rc_meta) <> None
    || template <> None
    || (match legacy_uri with
        | Some uri ->
            not (starts_with uri "/")
            && not (starts_with uri "connectors://")
        | None -> false)
  in
  let resource_uri =
    match ui_uri with
    | Some _ as v -> v
    | None -> (
        match context_uri with
        | Some _ as v -> v
        | None -> (
            match legacy_uri with
            | Some _ as v -> v
            | None -> template))
  in
  let stored_uri =
    match resource_uri with
    | Some uri when Some uri <> context_uri -> Some uri
    | _ -> None
  in
  let bad_uri =
    List.exists
      (fun uri -> url_has_credentials_or_data uri)
      (List.filter_map (fun x -> x) [ stored_uri; context_uri ])
  in
  if bad_uri then None else Some (stored_uri, requires_full_item)

let provider_credits source =
  let value = get "providers" source in
  if not (eq_num (get "version" source) 1.0) then None
  else
    match as_array value with
    | Some xs when List.length xs <= 32 -> (
        match dec_list dec_provider_credit value with
        | None -> None
        | Some credits ->
            Some
              (List.map
                 (fun credit ->
                   let icons =
                     match credit.pc_icons with
                     | None -> None
                     | Some icons ->
                         if
                           List.length icons <= 8
                           && List.for_all
                                (fun icon ->
                                  String.length icon.pi_src <= 16384
                                  && (match parse_url icon.pi_src with
                                      | Some u -> u.pu_scheme = "https"
                                      | None -> false)
                                  && (match icon.pi_theme with
                                      | None -> true
                                      | Some ("light" | "dark") -> true
                                      | Some _ -> false))
                                icons
                         then Some icons
                         else None
                   in
                   { credit with pc_icons = icons })
                 credits))
    | _ -> None

let legacy_resources tool content : external_resource list option =
  let comparable =
    let buf = Buffer.create 32 in
    String.iter
      (fun c ->
        if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
        then Buffer.add_char buf (Char.lowercase_ascii c)
        else if
          Buffer.length buf = 0
          || Buffer.nth buf (Buffer.length buf - 1) <> '-'
        then Buffer.add_char buf '-')
      (trim tool);
    Buffer.contents buf
  in
  let read = comparable = "notion-fetch" in
  let pages = ends_with comparable "notion-create-pages" in
  let figma = ends_with comparable "figma-create-new-file" in
  if not read && not pages && not figma then Some []
  else
    let activity = if read then Read else Created in
    let resource id url title =
      { er_id = id; er_url = url; er_title = title;
        er_mime_type = None; er_activities = [ activity ] }
    in
    let values =
      List.filter_map
        (fun block ->
          match as_str block with
          | Some s -> parse_json s
          | None -> None)
        (text_blocks content)
    in
    let rec go = function
      | [] -> Some []
      | value :: rest ->
          if read && eq_str (get_path [ "metadata"; "type" ] value) "page"
          then
            match (text (get "url" value), text (get "title" value)) with
            | Some url, Some title ->
                let id =
                  match text (get "id" value) with
                  | Some id -> id
                  | None -> url
                in
                Some [ resource id url (Some title) ]
            | _ -> None
          else if pages && as_array (get "pages" value) <> None then
            let rows =
              match as_array (get "pages" value) with
              | Some xs -> xs
              | None -> []
            in
            let rec collect = function
              | [] -> Some []
              | page :: rest -> (
                  match
                    ( text (get "id" page), text (get "url" page),
                      text (get_path [ "properties"; "title" ] page),
                      collect rest )
                  with
                  | Some id, Some url, Some title, Some rs ->
                      Some (resource id url (Some title) :: rs)
                  | _ -> None)
            in
            collect rows
          else if figma && text (get "file_url" value) <> None then
            let url =
              match text (get "file_url" value) with
              | Some u -> u
              | None -> ""
            in
            let title : string option option =
              match J.find "message" value with
              | None -> Some None
              | Some message -> (
                  match as_str message with
                  | None -> None
                  | Some message -> (
                      match strip_prefix message "File \"" with
                      | None -> None
                      | Some rest -> (
                          match
                            rsplit_once rest "\" created successfully"
                          with
                          | None -> None
                          | Some (title, ending) ->
                              if ending <> "" && ending <> "." then None
                              else
                                let title = trim title in
                                if title = "" then Some None
                                else Some (Some title))))
            in
            (match (title, text (get "file_key" value)) with
             | Some title, Some key -> Some [ resource key url title ]
             | _ -> None)
          else go rest
    in
    go values

let resources tool status result declared =
  let initial : external_resource list option =
    if status = "failed" then Some []
    else
      match declared with
      | Some value when eq_num (get "version" value) 1.0 ->
          dec_list dec_external_resource (get "resources" value)
      | Some _ -> None
      | None -> (
          match result with
          | None -> None
          | Some r ->
              let content =
                match as_array (get "content" r) with
                | Some xs -> xs
                | None -> []
              in
              legacy_resources tool content)
  in
  match initial with
  | None -> None
  | Some resources ->
      let rec normalize = function
        | [] -> Some []
        | resource :: rest ->
            if trim resource.er_id = "" || resource.er_activities = []
            then None
            else
              (match (web_url resource.er_url, normalize rest) with
               | Some url, Some rs ->
                   let activities =
                     List.sort_uniq
                       (fun a b ->
                         compare (resource_activity_rank a)
                           (resource_activity_rank b))
                       resource.er_activities
                   in
                   Some
                     ({ resource with er_url = url;
                                      er_activities = activities }
                     :: rs)
               | _ -> None)
      in
      normalize resources

let collect_mcp item : record list option =
  let server = match as_str (get "server" item) with
    | Some s -> s | None -> "" in
  let tool = match as_str (get "tool" item) with
    | Some s -> s | None -> "" in
  let status = match as_str (get "status" item) with
    | Some s -> s | None -> "" in
  let result =
    match J.find "result" item with
    | Some (J.Object _ as r) -> Some r
    | _ -> None
  in
  let has_error =
    match J.find "error" item with
    | Some v -> not (is_null v)
    | None -> false
  in
  if trim server = "" || trim tool = ""
     || (status = "completed" && (result = None || has_error))
     || status = "inProgress"
  then None
  else
    let receipt = receipt_new server result status in
    let app_context =
      match J.find "appContext" item with
      | Some (J.Object _ as c) -> Some c
      | _ -> None
    in
    let connector =
      if server = "codex_apps" then
        match app_context with
        | Some app -> as_str (get "connectorId" app)
        | None -> None
      else None
    in
    let providers : provider_credit list option option =
      if receipt.rc_error then Some (Some [])
      else
        match J.find "openai/toolSource" receipt.rc_meta with
        | Some source when connector <> None -> (
            match provider_credits source with
            | Some credits -> Some (Some credits)
            | None -> None)
        | _ -> Some None
    in
    let declared = J.find resource_activities_key receipt.rc_outer_meta in
    match (providers, resources tool status result declared) with
    | Some providers, Some resources ->
        let context_uri =
          match app_context with
          | Some app -> as_str (get "resourceUri" app)
          | None -> None
        in
        let ui_uri =
          match J.find "mcpAppUi" item with
          | Some ui -> as_str (get "resourceUri" ui)
          | None -> None
        in
        let legacy_uri = as_str (get "mcpAppResourceUri" item) in
        (match display receipt connector context_uri ui_uri legacy_uri with
         | None -> None
         | Some (stored_uri, requires_full_item0) ->
             let plugin_id = as_str (get "pluginId" item) in
             let requires_full_item =
               requires_full_item0
               || (server = "cloud_asb_thread_management"
                   && tool = "create_thread" && plugin_id = None
                   && app_context = None)
             in
             let site_schedule =
               if server = "codex_apps" then
                 connector
                 = Some "connector_20205bf7d4e99a89d7154bb849718324"
                 && (match app_context with
                     | Some app ->
                         as_str (get "actionName" app)
                         = Some "create_schedule"
                     | None -> false)
               else
                 plugin_id = Some "sites@openai-curated-remote"
                 && (tool = "create_schedule"
                     || tool = "sites_create_schedule")
             in
             let resource_uri =
               match stored_uri with
               | Some _ as v -> v
               | None -> context_uri
             in
             let arguments = get "arguments" item in
             let extraction : card_extraction option =
               if requires_full_item then Some No_card
               else if site_schedule then
                 (match site_schedule_card receipt.rc_structured with
                  | Some card -> Some (Card card)
                  | None -> None)
               else if
                 server = "codex_app"
                 && List.mem tool
                      [ "create_thread"; "automation_update";
                        "request_environment_input";
                        "finalize_environment" ]
               then
                 let texts =
                   List.filter_map as_str (text_blocks receipt.rc_content)
                 in
                 (match native_card tool arguments texts true with
                  | Some card -> Some (Card card)
                  | None -> None)
               else if server = "node_repl" || server = "cua_repl" then
                 (match browser_card receipt.rc_meta arguments with
                  | Some card -> Some (Card card)
                  | None -> None)
               else
                 match pages_action server tool app_context resource_uri
                 with
                 | Some action ->
                     let candidates =
                       receipt.rc_structured
                       :: text_blocks receipt.rc_content
                     in
                     let rec try_candidates = function
                       | [] -> None
                       | value :: rest ->
                           let decoded =
                             match as_str value with
                             | Some s -> parse_json s
                             | None -> None
                           in
                           let result_v =
                             payload
                               (match decoded with
                                | Some d -> d
                                | None -> value)
                           in
                           (match page_card action arguments result_v with
                            | Some _ as found -> found
                            | None -> try_candidates rest)
                     in
                     try_candidates candidates
                 | None ->
                     let site = is_site server tool resource_uri in
                     let drive =
                       is_drive server || is_drive tool
                       || (match plugin_id with
                           | Some p -> is_drive p
                           | None -> false)
                     in
                     (match (site, drive) with
                      | true, true -> None
                      | true, false -> (
                          match site_card receipt.rc_structured arguments
                          with
                          | Some card -> Some (Card card)
                          | None -> None)
                      | false, true -> (
                          match result with
                          | Some r -> drive_card r
                          | None -> None)
                      | false, false -> Some No_card)
             in
             (match extraction with
              | None -> None
              | Some extraction ->
                  let card =
                    match extraction with
                    | Card c -> Some c
                    | No_card -> None
                  in
                  Some
                    [ Rec_mcp_tool_call
                        { mt_server = server;
                          mt_tool = tool;
                          mt_plugin_id = plugin_id;
                          mt_app_context = app_context;
                          mt_resource_uri = stored_uri;
                          mt_requires_full_item = requires_full_item;
                          mt_card = card;
                          mt_providers = providers;
                          mt_has_explicit_resource_activities =
                            declared <> None;
                          mt_resources = resources } ]))
    | _ -> None

(* ---------- mod.rs extract dispatch ---------- *)

let extract item in_summary : record list option =
  if item_id item = "" then None
  else
    match item_type item with
    | Some "userMessage" ->
        let content =
          match as_array (get "content" item) with
          | Some xs -> xs
          | None -> []
        in
        collect_attachments content (as_str (get "clientId" item))
          in_summary
    | Some "webSearch" -> Some (collect_web_search item)
    | Some "imageGeneration" -> Some (collect_image item)
    | Some ("subAgentActivity" | "collabAgentToolCall") ->
        collect_agents item
    | Some "mcpToolCall" -> collect_mcp item
    | Some "dynamicToolCall" -> (
        match collect_dynamic item with
        | Some record -> Some [ record ]
        | None -> None)
    | _ -> collect_activity item
