(* auth login/logout/export/import/switch flow logic, mirroring
   opencode: packages/cli/src/commands/handlers/auth/{login,logout,
   switch,export,import,account,shared,form}.ts, the LoginParams in
   commands.ts (target, --method, repeatable --answer key=value, at
   most 100), and the Integration method/attempt shapes in
   packages/schema/src/integration.ts. The server client, prompts and
   browser opening are injected callbacks, so the whole flow is a
   mockable state machine; no real login happens here. *)

(* --- Integration methods (Integration.Method) --- *)

type form_field = {
  key : string;
  field_type : string; (* string|number|integer|boolean|multiselect|external *)
  title : string option;
  description : string option;
  required : bool;
  hidden : bool;
  when_ : (string * string * Json.t) list; (* key, "eq"|"neq", value *)
  format : string option; (* email|uri|date|date-time *)
  min_length : int option;
  max_length : int option;
  pattern : string option;
  minimum : float option;
  maximum : float option;
  min_items : int option;
  max_items : int option;
  options : (string * string) list; (* value, label *)
  has_options : bool;
      (* ui/form.rs FormStringField.options is Some, even when
         empty: a string field with options=[] is a select (only
         Skip, or nothing when required), not a text prompt, and
         validation rejects every value without custom *)
  option_descriptions : (string * string) list; (* value, description *)
  placeholder : string option;
  custom : bool;
  default : Json.t option;
  url : string option; (* external fields *)
}

let form_field ?title ?description ?(required = false) ?(hidden = false)
    ?(when_ = []) ?format ?min_length ?max_length ?pattern ?minimum ?maximum
    ?min_items ?max_items ?(options = []) ?has_options
    ?(option_descriptions = []) ?placeholder ?(custom = false) ?default ?url
    ~key field_type =
  {
    key;
    field_type;
    title;
    description;
    required;
    hidden;
    when_;
    format;
    min_length;
    max_length;
    pattern;
    minimum;
    maximum;
    min_items;
    max_items;
    options;
    has_options = Option.value has_options ~default:(options <> []);
    option_descriptions;
    placeholder;
    custom;
    default;
    url;
  }

type method_ =
  | Key_method of { label : string option; form : form_field list option }
  | OAuth_method of {
      id : string;
      label : string;
      form : form_field list option;
    }
  | Command_method of { id : string; label : string; command : string list }
  | External_method of {
      id : string;
      label : string;
      form : form_field list option;
    }
  | Env_method of { names : string list }

type integration = {
  id : string;
  name : string;
  metadata_source : string option;
  methods : method_ list;
  connections : Auth_models.connection list;
  experimental_status : Auth_models.status option;
}

let method_id = function
  | Key_method _ -> "key"
  | OAuth_method { id; _ } -> id
  | Command_method { id; _ } -> id
  | External_method { id; _ } -> id
  | Env_method _ -> "env"

let method_label integration = function
  | Key_method { label; _ } ->
      Option.value label
        ~default:(Printf.sprintf "Enter your %s API key" integration.name)
  | OAuth_method { label; _ } -> label
  | Command_method { label; _ } -> label
  | External_method { label; _ } -> label
  | Env_method _ -> "env"

let method_form = function
  | Key_method { form; _ } -> form
  | OAuth_method { form; _ } -> form
  | External_method { form; _ } -> form
  | Command_method _ | Env_method _ -> None

(* shared.ts connectMethods: drop env, key methods sort last (stable). *)
let connect_methods integration =
  integration.methods
  |> List.filter (function Env_method _ -> false | _ -> true)
  |> List.stable_sort (fun a b ->
         compare
           (match a with Key_method _ -> 1 | _ -> 0)
           (match b with Key_method _ -> 1 | _ -> 0))

(* shared.ts loadIntegrations order: opencode-go first, stable. *)
let sort_integrations integrations =
  List.stable_sort
    (fun a b ->
      compare
        (if a.id = "opencode-go" then 0 else 1)
        (if b.id = "opencode-go" then 0 else 1))
    integrations

let strip_trailing_slashes text =
  let len = ref (String.length text) in
  while !len > 0 && text.[!len - 1] = '/' do
    decr len
  done;
  String.sub text 0 !len

(* shared.ts resolveIntegration. *)
let resolve_integration integrations target =
  let normalized = strip_trailing_slashes target in
  match List.find_opt (fun item -> item.id = normalized) integrations with
  | Some integration -> Ok integration
  | None -> (
      let matches =
        List.filter
          (fun item ->
            String.lowercase_ascii item.name
            = String.lowercase_ascii normalized)
          integrations
      in
      match matches with
      | [ integration ] -> Ok integration
      | [] -> Error (Printf.sprintf "Integration not found: %s" target)
      | _ ->
          Error
            (Printf.sprintf "Integration name \"%s\" is ambiguous: %s" target
               (String.concat ", " (List.map (fun item -> item.id) matches))))

(* shared.ts resolveMethod. *)
let resolve_method methods target =
  let normalized = String.lowercase_ascii target in
  let matches =
    List.filter
      (function
        | Key_method { label; _ } ->
            normalized = "key"
            || (match label with
                | Some label -> String.lowercase_ascii label = normalized
                | None -> false)
        | OAuth_method { id; label; _ }
        | Command_method { id; label; _ }
        | External_method { id; label; _ } ->
            id = target || String.lowercase_ascii label = normalized
        | Env_method _ -> false)
      methods
  in
  match matches with
  | [ method_ ] -> Ok method_
  | [] ->
      let available = String.concat ", " (List.map method_id methods) in
      Error
        (Printf.sprintf "Authentication method not found: %s%s" target
           (if available = "" then "" else ". Available: " ^ available))
  | _ ->
      Error (Printf.sprintf "Authentication method \"%s\" is ambiguous" target)

(* login.ts loginChoices. *)
let integration_priority =
  [
    ("opencode-go", 0);
    ("opencode", 1);
    ("google-ai-plan", 2);
    ("openai", 3);
    ("anthropic", 4);
    ("claude-agent", 5);
    ("github-copilot", 6);
    ("google", 7);
  ]

type choice = {
  value : string;
  label : string;
  category : string; (* "MCP" | "Popular" | "Services" *)
  connected : bool;
}

let login_choices integrations =
  let priority id =
    Option.value (List.assoc_opt id integration_priority)
      ~default:(List.length integration_priority)
  in
  integrations
  |> List.filter (fun integration -> connect_methods integration <> [])
  |> List.filter (fun integration ->
         integration.id <> "opencode-go"
         || List.exists
              (function
                | Auth_models.Credential_connection _ -> true
                | Auth_models.Env_connection _ -> false)
              integration.connections)
  |> List.stable_sort (fun a b ->
         let mcp item = if item.metadata_source = Some "mcp" then 0 else 1 in
         match compare (mcp a) (mcp b) with
         | 0 -> (
             match compare (priority a.id) (priority b.id) with
             | 0 -> (
                 match String.compare a.name b.name with
                 | 0 -> String.compare a.id b.id
                 | other -> other)
             | other -> other)
         | other -> other)
  |> List.map (fun integration ->
         {
           value = integration.id;
           label = integration.name;
           category =
             (if integration.metadata_source = Some "mcp" then "MCP"
              else if List.mem_assoc integration.id integration_priority then
                "Popular"
              else "Services");
           connected = integration.connections <> [];
         })

(* --- Form answers (auth/form.ts answerForm) --- *)

type answer = (string * Json.t) list

(* auth/form.ts active(): an array answer includes
   String(condition.value) -- a number condition reads in JS
   spelling (1.0 -> "1", 1e2 -> "100", 1e21 -> "1e+21"), not the
   raw JSON text it arrived as; a scalar compares strictly. *)
let field_active field answer =
  if field.field_type = "external" || field.when_ = [] then true
  else
    List.for_all
      (fun (key, op, expected) ->
        match List.assoc_opt key answer with
        | None -> false
        | Some value ->
            let matches =
              match value with
              | Json.Array items ->
                  List.exists
                    (fun item ->
                      match (item, expected) with
                      | Json.String text, Json.String want -> text = want
                      | Json.String text, Json.Number want -> (
                          match float_of_string_opt want with
                          | Some number -> text = Json.js_number_text number
                          | None -> text = want)
                      | Json.String text, Json.Bool want ->
                          text = string_of_bool want
                      | _ -> Json.equal item expected)
                    items
              | _ -> Json.equal value expected
            in
            if op = "eq" then matches else not matches)
      field.when_

let is_url text =
  let starts prefix =
    String.length text > String.length prefix
    && String.sub text 0 (String.length prefix) = prefix
  in
  starts "http://" || starts "https://"

(* util/form.ts email: /^[^\s@]+@[^\s@]+\.[^\s@]+$/ -- the
   domain dot needs text on both sides of SOME dot (".a.b" and
   "a.." pass, ".com" / "com." / "." do not), and \s is the JS
   whitespace set (tab, NBSP, FEFF, ...), not just the space.
   ui/form.rs email() agrees on the dot rule. *)
let valid_email text =
  match String.split_on_char '@' text with
  | [ local; domain ] ->
      local <> ""
      && (let len = String.length domain in
          let rec dot i =
            i < len - 1 && ((domain.[i] = '.' && i > 0) || dot (i + 1))
          in
          dot 0)
      && not
           (List.exists
              (fun (cp, _) -> Tui_util.is_js_whitespace cp)
              (Tui_util.codepoints text))
  | _ -> false

let valid_date text =
  let digit index = text.[index] >= '0' && text.[index] <= '9' in
  String.length text = 10
  && text.[4] = '-' && text.[7] = '-'
  && List.for_all digit [ 0; 1; 2; 3; 5; 6; 8; 9 ]
  &&
  let year = int_of_string (String.sub text 0 4) in
  let month = int_of_string (String.sub text 5 2) in
  let day = int_of_string (String.sub text 8 2) in
  let leap = year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0) in
  let days =
    match month with
    | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
    | 4 | 6 | 9 | 11 -> 30
    | 2 -> if leap then 29 else 28
    | _ -> 0
  in
  month >= 1 && month <= 12 && day >= 1 && day <= days

let form_pattern_match pattern value =
  (* Translate the JS pattern subset to a matcher over bytes:
     ^ $ . * + ? {n} {n,} {n,m} [...] [^...] (?:...) (...) | \d \w
     \s and escaped literals. Returns None for a pattern outside
     the subset (the caller reports Invalid pattern). *)
  let plen = String.length pattern in
  let vlen = String.length value in
  let pos = ref 0 in
  let fail = ref false in
  (* node: matcher list; each matcher is char -> bool, with
     quantifier bounds; groups/alternation flatten to a choice of
     sequences, so parse into (sequence list) alternatives. *)
  let rec parse_alt () =
    let first = parse_seq () in
    if !pos < plen && pattern.[!pos] = '|' then (
      incr pos;
      first :: parse_alt ())
    else [ first ]
  and parse_seq () =
    if !pos >= plen || pattern.[!pos] = '|' || pattern.[!pos] = ')' then []
    else
      let atom = parse_atom () in
      let lo, hi = parse_quantifier () in
      (atom, lo, hi) :: parse_seq ()
  and parse_quantifier () =
    if !pos >= plen then (1, 1)
    else
      match pattern.[!pos] with
      | '*' ->
          incr pos;
          if !pos < plen && pattern.[!pos] = '?' then incr pos;
          (0, max_int)
      | '+' ->
          incr pos;
          if !pos < plen && pattern.[!pos] = '?' then incr pos;
          (1, max_int)
      | '?' ->
          incr pos;
          if !pos < plen && pattern.[!pos] = '?' then incr pos;
          (0, 1)
      | '{' -> (
          let start = !pos in
          incr pos;
          let read_int () =
            let n = ref None in
            while
              !pos < plen && pattern.[!pos] >= '0' && pattern.[!pos] <= '9'
            do
              n :=
                Some
                  ((Option.value !n ~default:0 * 10)
                  + (Char.code pattern.[!pos] - Char.code '0'));
              incr pos
            done;
            !n
          in
          match read_int () with
          | Some lo when !pos < plen && pattern.[!pos] = '}' ->
              incr pos;
              (lo, lo)
          | Some lo when !pos < plen && pattern.[!pos] = ',' -> (
              incr pos;
              match read_int () with
              | hi when !pos < plen && pattern.[!pos] = '}' ->
                  incr pos;
                  (lo, Option.value hi ~default:max_int)
              | _ ->
                  pos := start;
                  (1, 1))
          | _ ->
              pos := start;
              (1, 1))
      | _ -> (1, 1)
  and parse_atom () =
    if !pos >= plen then (
      fail := true;
      `Char (fun _ -> false))
    else
      match pattern.[!pos] with
      | '^' ->
          incr pos;
          `Anchor_start
      | '$' ->
          incr pos;
          `Anchor_end
      | '.' ->
          incr pos;
          `Char (fun c -> c <> '\n')
      | '(' ->
          incr pos;
          if !pos + 1 < plen && pattern.[!pos] = '?' && pattern.[!pos + 1] = ':'
          then pos := !pos + 2
          else if !pos < plen && pattern.[!pos] = '?' then fail := true;
          let alternatives = parse_alt () in
          if !pos < plen && pattern.[!pos] = ')' then incr pos
          else fail := true;
          `Group alternatives
      | '[' ->
          incr pos;
          let negated =
            if !pos < plen && pattern.[!pos] = '^' then (
              incr pos;
              true)
            else false
          in
          let ranges = ref [] in
          let first = ref true in
          while
            !pos < plen && (pattern.[!pos] <> ']' || !first)
          do
            first := false;
            let lo = class_char () in
            if
              !pos + 1 < plen && pattern.[!pos] = '-'
              && pattern.[!pos + 1] <> ']'
            then (
              incr pos;
              let hi = class_char () in
              ranges := (lo, hi) :: !ranges)
            else ranges := (lo, lo) :: !ranges
          done;
          if !pos < plen && pattern.[!pos] = ']' then incr pos
          else fail := true;
          let ranges = !ranges in
          `Char
            (fun c ->
              let inside =
                List.exists (fun (lo, hi) -> c >= lo && c <= hi) ranges
              in
              if negated then not inside else inside)
      | '\\' ->
          incr pos;
          if !pos >= plen then (
            fail := true;
            `Char (fun _ -> false))
          else
            let c = pattern.[!pos] in
            incr pos;
            (match c with
             | 'd' -> `Char (fun c -> c >= '0' && c <= '9')
             | 'D' -> `Char (fun c -> not (c >= '0' && c <= '9'))
             | 'w' ->
                 `Char
                   (fun c ->
                     (c >= 'a' && c <= 'z')
                     || (c >= 'A' && c <= 'Z')
                     || (c >= '0' && c <= '9')
                     || c = '_')
             | 'W' ->
                 `Char
                   (fun c ->
                     not
                       ((c >= 'a' && c <= 'z')
                       || (c >= 'A' && c <= 'Z')
                       || (c >= '0' && c <= '9')
                       || c = '_'))
             | 's' ->
                 `Char
                   (fun c ->
                     c = ' ' || c = '\t' || c = '\n' || c = '\r'
                     || c = '\012')
             | 'S' ->
                 `Char
                   (fun c ->
                     not
                       (c = ' ' || c = '\t' || c = '\n' || c = '\r'
                       || c = '\012'))
             | 'n' -> `Char (fun c -> c = '\n')
             | 'r' -> `Char (fun c -> c = '\r')
             | 't' -> `Char (fun c -> c = '\t')
             | other -> `Char (fun c -> c = other))
      | c ->
          incr pos;
          `Char (fun x -> x = c)
  and class_char () =
    if !pos >= plen then (
      fail := true;
      '\000')
    else
      let c = pattern.[!pos] in
      incr pos;
      if c = '\\' && !pos < plen then (
        let escaped = pattern.[!pos] in
        incr pos;
        match escaped with 'n' -> '\n' | 'r' -> '\r' | 't' -> '\t' | x -> x)
      else c
  in
  let alternatives = parse_alt () in
  if !fail || !pos <> plen then None
  else
    (* Backtracking match of one alternative sequence against the
       value starting at [start]; JS RegExp.test is unanchored. *)
    let rec match_seq seq index k =
      match seq with
      | [] -> k index
      | (atom, lo, hi) :: rest ->
          let rec repeat count index =
            let can_more =
              count < hi
              &&
              match atom with
              | `Anchor_start -> index = 0 && count = 0
              | `Anchor_end -> index = vlen && count = 0
              | `Char test -> index < vlen && test value.[index]
              | `Group _ -> true
            in
            let step () =
              match atom with
              | `Anchor_start | `Anchor_end -> repeat (count + 1) index
              | `Char _ -> repeat (count + 1) (index + 1)
              | `Group alternatives ->
                  List.exists
                    (fun alt ->
                      match_seq alt index (fun next ->
                          next > index && repeat (count + 1) next))
                    alternatives
            in
            (count >= lo && match_seq rest index k)
            || (can_more && step ())
          in
          repeat 0 index
    in
    let rec search start =
      if start > vlen then false
      else if
        List.exists
          (fun alt -> match_seq alt start (fun _ -> true))
          alternatives
      then true
      else search (start + 1)
    in
    Some (search 0)

let form_valid_url_shape value =
  (* util/form.ts validURL: new URL(value) succeeds. The WHATWG
     parser trims leading/trailing C0-or-space and drops tab/LF/CR
     anywhere; a scheme is required; the special schemes
     (http/https/ws/wss/ftp) need a non-empty host (any run of
     slashes/backslashes, or none, before the authority) with a
     numeric port <= 65535 when present; other schemes accept an
     opaque rest, even empty ("a:") or with spaces. ui/form.rs
     goes through the same WHATWG parser (url crate). *)
  let normalized =
    let len = String.length value in
    let rec first i =
      if i < len && value.[i] <= ' ' then first (i + 1) else i
    in
    let rec last i =
      if i > 0 && value.[i - 1] <= ' ' then last (i - 1) else i
    in
    let lo = first 0 and hi = last len in
    if lo >= hi then ""
    else
      String.sub value lo (hi - lo)
      |> String.to_seq
      |> Seq.filter (fun c -> c <> '\t' && c <> '\n' && c <> '\r')
      |> String.of_seq
  in
  let len = String.length normalized in
  let rec scheme_end i =
    if i >= len then None
    else if normalized.[i] = ':' then Some i
    else if
      (normalized.[i] >= 'a' && normalized.[i] <= 'z')
      || (normalized.[i] >= 'A' && normalized.[i] <= 'Z')
      || (i > 0
          && ((normalized.[i] >= '0' && normalized.[i] <= '9')
             || normalized.[i] = '+' || normalized.[i] = '-'
             || normalized.[i] = '.'))
    then scheme_end (i + 1)
    else None
  in
  match scheme_end 0 with
  | Some index when index > 0 ->
      let scheme =
        String.lowercase_ascii (String.sub normalized 0 index)
      in
      if
        not
          (List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp" ])
      then true
      else
        let rest =
          String.sub normalized (index + 1) (len - index - 1)
        in
        let rec skip_slashes i =
          if i < String.length rest && (rest.[i] = '/' || rest.[i] = '\\')
          then skip_slashes (i + 1)
          else i
        in
        let authority_start = skip_slashes 0 in
        let authority =
          let rec stop i =
            if
              i < String.length rest
              && not
                   (List.mem rest.[i] [ '/'; '\\'; '?'; '#' ])
            then stop (i + 1)
            else i
          in
          String.sub rest authority_start
            (stop authority_start - authority_start)
        in
        let host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let host, port =
          if String.starts_with ~prefix:"[" host_port then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 0 (close + 1) in
                let tail =
                  String.sub host_port (close + 1)
                    (String.length host_port - close - 1)
                in
                if tail = "" then (host, None)
                else if String.starts_with ~prefix:":" tail then
                  ( host,
                    Some
                      (String.sub tail 1 (String.length tail - 1)) )
                else (host, Some tail)
            | None -> (host_port, Some "invalid")
          else
            match String.rindex_opt host_port ':' with
            | Some colon ->
                ( String.sub host_port 0 colon,
                  Some
                    (String.sub host_port (colon + 1)
                       (String.length host_port - colon - 1)) )
            | None -> (host_port, None)
        in
        host <> "" && host <> "[]"
        && not
             (String.exists
                (fun c ->
                  c <= ' ' || List.mem c [ '<'; '>'; '^'; '`'; '{'; '|'; '}' ])
                host)
        &&
        (match port with
         | None | Some "" -> true
         | Some digits ->
             String.for_all
               (fun c -> c >= '0' && c <= '9')
               digits
             &&
             (match int_of_string_opt digits with
              | Some number -> number <= 65535
              | None -> false))
  | _ -> false

(* api-types js.rs parse_url (deviation A10-ascii-hosts): a
   special-scheme host (http/https/ws/wss/ftp, plus file://) that
   is not ASCII after percent-decoding is rejected before the
   WHATWG parse, with its own message naming the raw input; the
   userinfo is not part of the host, the port is. Non-special
   schemes keep their opaque rest, non-ASCII included. *)
let form_url_non_ascii_host value =
  let normalized =
    let len = String.length value in
    let rec first i =
      if i < len && value.[i] <= ' ' then first (i + 1) else i
    in
    let rec last i =
      if i > 0 && value.[i - 1] <= ' ' then last (i - 1) else i
    in
    let lo = first 0 and hi = last len in
    if lo >= hi then ""
    else
      String.sub value lo (hi - lo)
      |> String.to_seq
      |> Seq.filter (fun c -> c <> '\t' && c <> '\n' && c <> '\r')
      |> String.of_seq
  in
  match String.index_opt normalized ':' with
  | None -> false
  | Some colon -> (
      let scheme =
        String.lowercase_ascii (String.sub normalized 0 colon)
      in
      let rest =
        String.sub normalized (colon + 1)
          (String.length normalized - colon - 1)
      in
      let slash c = c = '/' || c = '\\' in
      let authority_source =
        if List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp" ]
        then
          let rec skip i =
            if i < String.length rest && slash rest.[i] then skip (i + 1)
            else i
          in
          let start = skip 0 in
          Some (String.sub rest start (String.length rest - start))
        else if
          scheme = "file" && String.length rest >= 2 && slash rest.[0]
          && slash rest.[1]
        then Some (String.sub rest 2 (String.length rest - 2))
        else None
      in
      match authority_source with
      | None -> false
      | Some source ->
          let authority =
            let rec stop i =
              if
                i < String.length source
                && not (slash source.[i] || source.[i] = '?' || source.[i] = '#')
              then stop (i + 1)
              else i
            in
            String.sub source 0 (stop 0)
          in
          let host_port =
            match String.rindex_opt authority '@' with
            | Some at ->
                String.sub authority (at + 1)
                  (String.length authority - at - 1)
            | None -> authority
          in
          let hex_digit c =
            if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
            else if c >= 'a' && c <= 'f' then
              Some (Char.code c - Char.code 'a' + 10)
            else if c >= 'A' && c <= 'F' then
              Some (Char.code c - Char.code 'A' + 10)
            else None
          in
          let rec decodes_ascii i =
            if i >= String.length host_port then true
            else if Char.code host_port.[i] >= 0x80 then false
            else if
              host_port.[i] = '%' && i + 2 < String.length host_port
            then
              match (hex_digit host_port.[i + 1], hex_digit host_port.[i + 2]) with
              | Some hi, Some lo -> hi * 16 + lo < 0x80 && decodes_ascii (i + 1)
              | _ -> decodes_ascii (i + 1)
            else decodes_ascii (i + 1)
          in
          not (decodes_ascii 0))

(* ui/form.rs validate, uri arm: the non-ASCII-host error text
   verbatim, else "Expected a URL"; [None] when valid. *)
let form_url_error value =
  if form_url_non_ascii_host value then
    Some
      (value
       ^ ": a host name must be ASCII; write an international name \
          in its punycode (xn--) form")
  else if form_valid_url_shape value then None
  else Some "Expected a URL"

let form_valid_url value = form_url_error value = None

let form_valid_date_time value =
  (* util/form.ts date-time: new Date(value) parses; ui/form.rs
     date_time() accepts RFC 3339, "YYYY-MM-DDTHH:MM[:SS[.f]]",
     "YYYY-MM-DD HH:MM:SS" and a bare date. Both reject a bare
     separator or trailing garbage ("2026-01-01T", "...Tgarbage",
     "2026-01-01 25:99"), so the time part is fully checked:
     HH:MM with optional :SS, fractional seconds, and a Z or
     +-HH:MM / +-HHMM zone. *)
  let len = String.length value in
  let digit i = i < len && value.[i] >= '0' && value.[i] <= '9' in
  let num i n =
    if List.for_all digit (List.init n (fun k -> i + k)) then
      Some (int_of_string (String.sub value i n))
    else None
  in
  if len < 10 || not (valid_date (String.sub value 0 10)) then false
  else if len = 10 then true
  else if not (List.mem value.[10] [ 'T'; 't'; ' ' ]) then false
  else
    match (num 11 2, num 14 2) with
    | Some hour, Some minute
      when len >= 16 && value.[13] = ':' && hour <= 23 && minute <= 59
      ->
        let zone i =
          if i = len then true
          else if (value.[i] = 'Z' || value.[i] = 'z') && i + 1 = len
          then true
          else if value.[i] = '+' || value.[i] = '-' then
            match (num (i + 1) 2, num (i + 4) 2, num (i + 3) 2) with
            | Some zh, Some zm, _
              when i + 6 = len && value.[i + 3] = ':' && zh <= 23
                   && zm <= 59 ->
                true
            | Some zh, _, Some zm
              when i + 5 = len && zh <= 23 && zm <= 59 ->
                true
            | _ -> false
          else false
        in
        let fraction i =
          if i < len && value.[i] = '.' then
            let rec digits j =
              if digit j then digits (j + 1) else j
            in
            let stop = digits (i + 1) in
            stop > i + 1 && zone stop
          else zone i
        in
        if len = 16 then true
        else if value.[16] = ':' then
          match num 17 2 with
          | Some second when second <= 59 -> fraction 19
          | _ -> false
        else zone 16
    | _ -> false


(* JS string length counts UTF-16 code units; minLength/
   maxLength compare against that, not UTF-8 bytes. *)
let utf16_length text =
  let length = String.length text in
  let rec loop i units =
    if i >= length then units
    else
      let byte = Char.code text.[i] in
      if byte < 0x80 then loop (i + 1) (units + 1)
      else if byte < 0xe0 then loop (i + 2) (units + 1)
      else if byte < 0xf0 then loop (i + 3) (units + 1)
      else loop (i + 4) (units + 2)
  in
  loop 0 0

(* form.ts validateText + formValidateValue essentials. Returns the
   bare message; callers prefix "<key>: ". *)
let validate_value field value =
  (* tui/src/util/form.ts formValidateValue, wording verbatim. *)
  match value with
  | None -> if field.required then Some "Answer required" else None
  | Some value ->
      if
        field.required
        && (value = Json.String "" || value = Json.Array [])
      then
        Some
          (if field.field_type = "multiselect" then
             "Select at least one option"
           else "Answer required")
      else
        (match field.field_type with
         | "string" -> (
             match value with
             | Json.String text ->
                 if
                   match field.min_length with
                   | Some min -> utf16_length text < min
                   | None -> false
                 then
                   Some
                     (Printf.sprintf "Must be at least %d characters"
                        (Option.get field.min_length))
                 else if
                   match field.max_length with
                   | Some max -> utf16_length text > max
                   | None -> false
                 then
                   Some
                     (Printf.sprintf "Must be at most %d characters"
                        (Option.get field.max_length))
                 else if
                   match field.pattern with
                   | Some pattern -> form_pattern_match pattern text <> Some true
                   | None -> false
                 then
                   let pattern = Option.get field.pattern in
                   Some
                     (match form_pattern_match pattern text with
                      | None -> "Invalid pattern: " ^ pattern
                      | _ -> "Must match pattern: " ^ pattern)
                 else if
                   field.format = Some "email" && not (valid_email text)
                 then Some "Expected an email address"
                 else if
                   field.format = Some "uri" && form_url_error text <> None
                 then form_url_error text
                 else if
                   field.format = Some "date" && not (valid_date text)
                 then Some "Expected a date (YYYY-MM-DD)"
                 else if
                   field.format = Some "date-time"
                   && not (form_valid_date_time text)
                 then Some "Expected a date and time"
                 else if
                   field.has_options && not field.custom
                   && not
                        (List.exists
                           (fun (option, _) -> option = text)
                           field.options)
                 then Some "Select an available option"
                 else None
             | _ -> Some "Expected text")
         | "number" | "integer" -> (
             match Json.as_float value with
             | None -> Some "Expected a number"
             | Some number ->
                 if not (Float.is_finite number) then
                   Some "Expected a number"
                 else if
                   field.field_type = "integer"
                   && not (Float.is_integer number)
                 then Some "Expected an integer"
                 else if
                   match field.minimum with
                   | Some minimum -> number < minimum
                   | None -> false
                 then
                   Some
                     ("Must be at least "
                     ^ Json.js_number_text (Option.get field.minimum))
                 else if
                   match field.maximum with
                   | Some maximum -> number > maximum
                   | None -> false
                 then
                   Some
                     ("Must be at most "
                     ^ Json.js_number_text (Option.get field.maximum))
                 else None)
         | "boolean" -> (
             match value with
             | Json.Bool _ -> None
             | _ -> Some "Expected yes or no")
         | "multiselect" -> (
             match value with
             | Json.Array items ->
                 if
                   match field.min_items with
                   | Some min -> List.length items < min
                   | None -> false
                 then
                   Some
                     (Printf.sprintf "Select at least %d"
                        (Option.get field.min_items))
                 else if
                   match field.max_items with
                   | Some max -> List.length items > max
                   | None -> false
                 then
                   Some
                     (Printf.sprintf "Select at most %d"
                        (Option.get field.max_items))
                 else if
                   (not field.custom)
                   && List.exists
                        (fun item ->
                          not
                            (List.exists
                               (fun (option, _) ->
                                 Json.String option = item)
                               field.options))
                        items
                 then Some "Select only available options"
                 else None
             | _ -> Some "Expected selections")
         | _ -> None)

(* answerForm: --answer key=value parsing, unknown/inactive/external
   errors verbatim; missing values come from [prompt_field] (the
   interactive prompt in the CLI wiring), hidden fields take their
   default. [fields = None] with no answers yields [None]. *)
let answer_form ?(prompt_field = fun _ -> Error "interactive prompt required")
    fields supplied =
  let supplied_map = ref [] in
  let rec parse = function
    | [] -> Ok ()
    | item :: rest -> (
        match String.index_opt item '=' with
        | Some separator when separator >= 1 ->
            let key = String.sub item 0 separator in
            let value =
              String.sub item (separator + 1)
                (String.length item - separator - 1)
            in
            let known =
              match fields with
              | Some fields -> List.exists (fun field -> field.key = key) fields
              | None -> false
            in
            if not known then Error (Printf.sprintf "Unknown form field: %s" key)
            else (
              supplied_map := (key, value) :: List.remove_assoc key !supplied_map;
              parse rest)
        | _ -> Error "Expected --answer key=value")
  in
  match parse supplied with
  | Error _ as error -> error
  | Ok () -> (
      match fields with
      | None -> Ok None
      | Some fields ->
          let rec loop answer = function
            | [] -> Ok (Some (List.rev answer))
            | field :: rest ->
                if not (field_active field answer) then
                  if List.mem_assoc field.key !supplied_map then
                    Error
                      (Printf.sprintf "Form field is not active: %s" field.key)
                  else loop answer rest
                else
                  let provided = List.assoc_opt field.key !supplied_map in
                  let value_result =
                    match provided with
                    | Some input ->
                        if field.field_type = "external" then
                          Error
                            (Printf.sprintf
                               "External form field requires interactive \
                                confirmation: %s"
                               field.key)
                        else if field.field_type = "string" then
                          Ok (Some (Json.String input))
                        else (
                          match Json.parse input with
                          | Ok (Json.Object _ as value) ->
                              (* form.ts spreads objects into arrays; only
                                 array-like answers survive that in
                                 practice, keep the parsed value. *)
                              Ok (Some value)
                          | Ok value -> Ok (Some value)
                          | Error _ ->
                              Error
                                (Printf.sprintf
                                   "Expected a JSON value for form field: %s"
                                   field.key))
                    | None ->
                        if field.field_type <> "external" && field.hidden then
                          Ok field.default
                        else prompt_field field
                  in
                  (match value_result with
                   | Error _ as error -> error
                   | Ok value ->
                       let invalid =
                         if field.field_type = "external" then None
                         else validate_value field value
                       in
                       (match invalid with
                        | Some message ->
                            Error (Printf.sprintf "%s: %s" field.key message)
                        | None ->
                            loop
                              (match value with
                               | Some value -> (field.key, value) :: answer
                               | None -> answer)
                              rest))
          in
          loop [] fields)

(* --- Login flow (login.ts) --- *)

type attempt = {
  attempt_id : string; (* "con_" ^ ascending *)
  url : string;
  instructions : string;
  mode : string; (* "auto" | "code" *)
  paste : bool;
  notice : string option;
  created_ms : int;
  expires_ms : int;
}

type attempt_status =
  | Pending
  | Complete
  | Failed of string
  | Expired

type command_attempt = {
  command_attempt_id : string;
  command_created_ms : int;
  command_expires_ms : int;
}

type command_status =
  | Command_pending of string option
  | Command_complete
  | Command_failed of string
  | Command_expired

(* UI events the clack prompts/spinners/log lines produce, in order. *)
type event =
  | Intro of string
  | Outro of string
  | Spinner_start of string
  | Spinner_stop of string * int (* message, code *)
  | Log_info of string
  | Log_step of string
  | Log_success of string
  | Log_error of string
  | Log_message of string
  | Open_url of string

type client = {
  load_integrations : unit -> (integration list, string) result;
  wellknown_add : string -> (unit, string) result;
  connect_key :
    integration_id:string ->
    key:string ->
    answer:answer option ->
    (unit, string) result;
  connect_external :
    integration_id:string ->
    method_id:string ->
    answer:answer option ->
    (unit, string) result;
  oauth_connect :
    integration_id:string ->
    method_id:string ->
    answer:answer option ->
    label:string option ->
    (attempt, string) result;
  oauth_status :
    integration_id:string -> attempt_id:string -> (attempt_status, string) result;
  oauth_complete :
    integration_id:string ->
    attempt_id:string ->
    code:string ->
    (unit, string) result;
  oauth_cancel : integration_id:string -> attempt_id:string -> unit;
  command_connect :
    integration_id:string ->
    method_id:string ->
    (command_attempt, string) result;
  command_status :
    integration_id:string ->
    attempt_id:string ->
    (command_status, string) result;
  command_cancel : integration_id:string -> attempt_id:string -> unit;
  (* Interactive prompts; Error carries the prompt failure message. *)
  select_integration : choice list -> (string, string) result;
  select_method : (string * string) list -> (string, string) result;
  prompt_secret : string -> (string, string) result;
  prompt_code : string -> (string, string) result;
  prompt_field : form_field -> (Json.t option, string) result;
  sleep_ms : int -> unit;
  emit : event -> unit;
}

type login_input = {
  target : string option;
  method_target : string option;
  answers : string list;
  interactive : bool; (* stdin and stdout are TTYs *)
}

let ( let* ) = Result.bind

let require_interactive input message =
  if input.interactive then Ok () else Error message

let is_wellknown_url target =
  let starts prefix =
    String.length target > String.length prefix
    && String.sub target 0 (String.length prefix) = prefix
  in
  starts "http://" || starts "https://"

let find_integration client input =
  let* () =
    match input.target with
    | Some target when is_wellknown_url target ->
        client.emit (Spinner_start "Discovering authentication provider...");
        (match client.wellknown_add target with
         | Ok () ->
             client.emit
               (Spinner_stop ("Authentication provider discovered", 0));
             Ok ()
         | Error _ as error ->
             client.emit (Spinner_stop ("Discovery failed", 1));
             error)
    | _ -> Ok ()
  in
  let* integrations = client.load_integrations () in
  let integrations = sort_integrations integrations in
  match input.target with
  | Some target -> resolve_integration integrations target
  | None ->
      let choices = login_choices integrations in
      if choices = [] then
        Error "No authentication integrations are available"
      else
        let* id = client.select_integration choices in
        resolve_integration integrations id

let choose_method client input methods =
  match input.method_target with
  | Some target -> resolve_method methods target
  | None -> (
      match methods with
      | [ method_ ] -> Ok method_
      | _ ->
          let* () =
            require_interactive input
              "Pass --method when running without an interactive terminal"
          in
          let options =
            List.map
              (fun method_ ->
                match method_ with
                | Key_method { label; _ } ->
                    ("key", Option.value label ~default:"API key")
                | OAuth_method { id; label; _ }
                | Command_method { id; label; _ }
                | External_method { id; label; _ } ->
                    (id, label)
                | Env_method _ -> ("env", "env"))
              methods
          in
          let* id = client.select_method options in
          resolve_method methods id)

let with_spinner client start ok_message fail_message run =
  client.emit (Spinner_start start);
  match run () with
  | Ok value ->
      client.emit (Spinner_stop (ok_message, 0));
      Ok value
  | Error _ as error ->
      client.emit (Spinner_stop (fail_message, 1));
      error

let key_login client input integration label answer =
  let* () =
    require_interactive input "API key input requires an interactive terminal"
  in
  let message =
    Option.value label
      ~default:(Printf.sprintf "Enter your %s API key" integration.name)
  in
  let* key = client.prompt_secret message in
  if key = "" then Error "Required"
  else
    with_spinner client "Saving credential..."
      (Printf.sprintf "Connected to %s" integration.name)
      "Authentication failed"
      (fun () ->
        client.connect_key ~integration_id:integration.id ~key ~answer)

let external_login client integration method_id answer =
  with_spinner client "Saving credential..."
    (Printf.sprintf "Connected to %s" integration.name)
    "Authentication failed"
    (fun () ->
      client.connect_external ~integration_id:integration.id ~method_id
        ~answer)

let wait_for_oauth client integration_id attempt_id =
  let rec loop () =
    let* status = client.oauth_status ~integration_id ~attempt_id in
    match status with
    | Pending ->
        client.sleep_ms 500;
        loop ()
    | status -> Ok status
  in
  loop ()

let oauth_login client input integration method_id answer =
  client.emit (Spinner_start "Starting authorization...");
  match
    client.oauth_connect ~integration_id:integration.id ~method_id ~answer
      ~label:None
  with
  | Error _ as error ->
      client.emit (Spinner_stop ("Authentication failed", 1));
      error
  | Ok attempt ->
      (* Finalizer: cancel the attempt on the way out, success or not
         (login.ts addFinalizer, errors ignored). *)
      let finish result =
        client.oauth_cancel ~integration_id:integration.id
          ~attempt_id:attempt.attempt_id;
        result
      in
      client.emit (Spinner_stop ("Authorization started", 0));
      client.emit (Log_info attempt.instructions);
      (match attempt.notice with
       | Some notice -> client.emit (Log_info notice)
       | None -> ());
      client.emit (Log_info attempt.url);
      if input.interactive then client.emit (Open_url attempt.url);
      let result =
        if attempt.mode = "code" then
          let* () =
            require_interactive input
              "This login requires an interactive terminal to enter the \
               authorization code"
          in
          let* code = client.prompt_code "Paste the authorization code" in
          if code = "" then Error "Required"
          else
            with_spinner client "Completing authorization..."
              (Printf.sprintf "Connected to %s" integration.name)
              "Authentication failed"
              (fun () ->
                client.oauth_complete ~integration_id:integration.id
                  ~attempt_id:attempt.attempt_id ~code)
        else (
          client.emit (Log_step "Waiting for authorization...");
          (* The original races the status wait against a paste prompt
             when the attempt allows it; the mockable sequence checks
             status first, then offers the paste prompt once per
             pending round. *)
          let rec wait () =
            let* status =
              client.oauth_status ~integration_id:integration.id
                ~attempt_id:attempt.attempt_id
            in
            match status with
            | Pending ->
                if attempt.paste && input.interactive then
                  let* code =
                    client.prompt_code
                      "If the browser can't reach this machine, paste the \
                       URL it was redirected to"
                  in
                  if code = "" then Error "Required"
                  else
                    match
                      client.oauth_complete ~integration_id:integration.id
                        ~attempt_id:attempt.attempt_id ~code
                    with
                    | Ok () -> wait_for_oauth client integration.id attempt.attempt_id
                    | Error message ->
                        client.emit (Log_error message);
                        wait ()
                else (
                  client.sleep_ms 500;
                  wait ())
            | status -> Ok status
          in
          let* status = wait () in
          match status with
          | Complete ->
              client.emit
                (Log_success
                   (Printf.sprintf "Connected to %s" integration.name));
              Ok ()
          | Failed message -> Error message
          | Expired | Pending -> Error "Authorization expired")
      in
      finish result

let command_login client integration method_id =
  client.emit (Spinner_start "Starting authentication command...");
  match client.command_connect ~integration_id:integration.id ~method_id with
  | Error _ as error ->
      client.emit (Spinner_stop ("Authentication failed", 1));
      error
  | Ok started ->
      let finish result =
        client.command_cancel ~integration_id:integration.id
          ~attempt_id:started.command_attempt_id;
        result
      in
      client.emit (Spinner_stop ("Authentication command started", 0));
      client.emit (Log_step "Waiting for authentication command...");
      let printed = ref 0 in
      let update message =
        let end_index =
          match String.rindex_opt message '\n' with
          | Some index -> index + 1
          | None -> 0
        in
        if end_index > !printed then (
          let output =
            String.trim
              (String.sub message !printed (end_index - !printed))
          in
          printed := end_index;
          if output <> "" then client.emit (Log_message output))
      in
      let rec wait () =
        let* status =
          client.command_status ~integration_id:integration.id
            ~attempt_id:started.command_attempt_id
        in
        match status with
        | Command_pending message ->
            (match message with Some message -> update message | None -> ());
            client.sleep_ms 500;
            wait ()
        | status -> Ok status
      in
      let result =
        let* status = wait () in
        match status with
        | Command_complete ->
            client.emit
              (Log_success (Printf.sprintf "Connected to %s" integration.name));
            Ok ()
        | Command_failed message -> Error message
        | Command_expired | Command_pending _ ->
            Error "Authentication expired"
      in
      finish result

let login client input =
  let* () =
    match input.target with
    | Some _ -> Ok ()
    | None ->
        require_interactive input
          "Pass an integration ID or name when running without an \
           interactive terminal"
  in
  client.emit (Intro "Connect an integration");
  let* integration = find_integration client input in
  let methods = connect_methods integration in
  if methods = [] then
    Error
      (Printf.sprintf "%s has no interactive login methods" integration.name)
  else
    let* method_ = choose_method client input methods in
    let form =
      match method_ with Command_method _ -> None | _ -> method_form method_
    in
    let* answer =
      answer_form ~prompt_field:client.prompt_field form input.answers
    in
    let* () =
      match method_ with
      | Key_method { label; _ } ->
          key_login client input integration label answer
      | Command_method { id; _ } -> command_login client integration id
      | External_method { id; _ } -> external_login client integration id answer
      | OAuth_method { id; _ } ->
          oauth_login client input integration id answer
      | Env_method _ ->
          Error
            (Printf.sprintf "%s has no interactive login methods"
               integration.name)
    in
    client.emit (Outro "Done");
    Ok ()

(* --- Logout / switch (account.ts + logout.ts + switch.ts) --- *)

let credential_connections integration =
  List.filter_map
    (function
      | Auth_models.Credential_connection { id; label; _ } -> Some (id, label)
      | Auth_models.Env_connection _ -> None)
    integration.connections

let env_connection_names integration =
  List.filter_map
    (function
      | Auth_models.Env_connection { name; _ } -> Some name
      | Auth_models.Credential_connection _ -> None)
    integration.connections

let choose_account_integration integrations target =
  match target with
  | Some target -> resolve_integration integrations target
  | None ->
      let configured =
        List.filter
          (fun integration -> credential_connections integration <> [])
          integrations
      in
      if configured = [] then Error "No stored credentials found"
      else
        (* The picker itself is CLI wiring; callers pass the picked id
           back as [target]. *)
        Error "Select integration"

let choose_credential integration action target =
  let credentials = credential_connections integration in
  if credentials = [] then
    let environment = env_connection_names integration in
    if environment <> [] && action = "log out" then
      Error
        (Printf.sprintf
           "%s is authenticated through %s; unset the environment variable \
            to disconnect"
           integration.name (String.concat ", " environment))
    else
      Error (Printf.sprintf "No stored credentials for %s" integration.name)
  else
    match target with
    | Some target -> (
        match List.find_opt (fun (id, _) -> id = target) credentials with
        | Some (id, _) -> Ok id
        | None -> (
            let matches =
              List.filter
                (fun (_, label) ->
                  String.lowercase_ascii label
                  = String.lowercase_ascii target)
                credentials
            in
            match matches with
            | [ (id, _) ] -> Ok id
            | [] ->
                Error
                  (Printf.sprintf "Credential not found for %s: %s"
                     integration.name target)
            | _ ->
                Error
                  (Printf.sprintf
                     "Credential label \"%s\" is ambiguous. Use an ID: %s"
                     target
                     (String.concat ", " (List.map fst matches)))))
    | None -> Error (Printf.sprintf "Select %s account to %s" integration.name action)

type account_input = {
  account_target : string option;
  credential_target : string option;
  account_interactive : bool;
}

let account_flow ~intro ~action ~progress ~success ~failure ~perform client
    input =
  let require message =
    if input.account_interactive then Ok () else Error message
  in
  let* () =
    match input.account_target with
    | Some _ -> Ok ()
    | None ->
        require
          "Pass an integration ID or name when running without an \
           interactive terminal"
  in
  let* () =
    match input.credential_target with
    | Some _ -> Ok ()
    | None ->
        require
          "Pass a credential ID or label when running without an \
           interactive terminal"
  in
  client.emit (Intro intro);
  let* integrations = client.load_integrations () in
  let* integration =
    choose_account_integration (sort_integrations integrations)
      input.account_target
  in
  let* credential_id =
    choose_credential integration action input.credential_target
  in
  let* () =
    with_spinner client progress
      (Printf.sprintf "%s %s" success integration.name)
      failure
      (fun () -> perform credential_id)
  in
  client.emit (Outro "Done");
  Ok ()

let logout ~remove client input =
  account_flow ~intro:"Log out of an account" ~action:"log out"
    ~progress:"Removing credential..." ~success:"Removed account from"
    ~failure:"Failed to remove credential" ~perform:remove client input

let switch ~activate client input =
  account_flow ~intro:"Switch account" ~action:"switch to"
    ~progress:"Switching account..." ~success:"Switched account for"
    ~failure:"Failed to switch account" ~perform:activate client input

(* --- Export / import (export.ts + import.ts) --- *)

let export_warning =
  "Warning: the output contains secrets; redirect it to a file or pipe it \
   to auth import"

(* Returns (stderr warning option, stdout text). *)
let export_output ~tty ~integrations ~target entries =
  let* integration_id =
    match target with
    | None -> Ok None
    | Some target ->
        let* integration = resolve_integration integrations target in
        Ok (Some integration.id)
  in
  let credentials =
    List.filter
      (fun (entry : Credential.entry) ->
        match integration_id with
        | None -> true
        | Some id -> entry.integration_id = id)
      entries
  in
  Ok
    ( (if tty then Some export_warning else None),
      Json.to_string_pretty
        (Json.Array (List.map Credential.entry_to_json credentials))
      ^ "\n" )

let import_no_input_error =
  "Pipe auth export output into stdin or pass a file to import"

(* Import into the credential store: existing ids are skipped (the
   original also treats a create conflict as skipped); the exported
   active selection is adopted only for integrations new to the
   destination. Returns the stderr summary line. *)
let import_text store text =
  let* json =
    match Json.parse text with
    | Ok json -> Ok json
    | Error _ -> Error "Expected a valid JSON string"
  in
  let* items =
    match json with
    | Json.Array items -> Ok items
    | _ -> Error "Expected array"
  in
  let* credentials =
    List.fold_left
      (fun acc item ->
        let* entries = acc in
        let* entry = Credential.entry_of_json item in
        Ok (entries @ [ entry ]))
      (Ok []) items
  in
  let existing = Credential.all store in
  let existing_ids = List.map (fun entry -> entry.Credential.id) existing in
  let existing_integrations =
    List.map (fun entry -> entry.Credential.integration_id) existing
  in
  let imported = ref 0 in
  let seen_ids = ref existing_ids in
  List.iter
    (fun (entry : Credential.entry) ->
      if not (List.mem entry.id !seen_ids) then (
        seen_ids := entry.id :: !seen_ids;
        let activate =
          entry.active
          && not (List.mem entry.integration_id existing_integrations)
        in
        ignore
          (Credential.create store ~id:entry.id ~label:entry.label
             ~activate ~integration_id:entry.integration_id entry.value);
        incr imported))
    credentials;
  let total = List.length credentials in
  Ok
    (Printf.sprintf "Imported %d %s%s" !imported
       (if !imported = 1 then "credential" else "credentials")
       (if total > !imported then
          Printf.sprintf ", skipped %d already present" (total - !imported)
        else ""))
