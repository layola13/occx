(* Credential-broker environment key surfaces + MXC residual
   bodies, completeness deepening round 53 (sandbox line).

   Clears the last absent-by-name ledger entries: network-proxy
   host_bindings, env_entry, matches_value,
   brokered_credential_value_env_keys,
   brokered_credential_env_keys, and mxc-sandbox unicode_paths,
   log_launch.  Their neighbouring bodies in
   credential_broker/environment.rs (context capture / fallback /
   child-environment restore, environment metadata, marker
   update, dummy/marker/binding/provider-context key listing,
   provider-source allowance) are embodied here under upstream
   names, semantic 1:1 against codex 52baeae.  The broker marker
   is untrusted input upstream: malformed JSON, unsupported keys
   and user-replaced values are ignored, never repaired -- that
   allowance is kept exactly, not tightened.

   Env is an association list; upstream HashMap iteration order
   is unspecified where it matters (duplicate spellings under
   Windows case-insensitive matching), so order-sensitive
   results follow the caller's list order and say so.
   on_windows mirrors cfg!(windows) in env_key_matches: exact
   match elsewhere.  platform_verified stays false: the MXC
   bodies are Windows-host semantics transcribed, not run. *)

let platform_verified = false

let credential_broker_active_env_key =
  "CODEX_NETWORK_PROXY_CREDENTIAL_BROKER_ACTIVE"

let brokered_credentials_env_key =
  "CODEX_NETWORK_PROXY_BROKERED_CREDENTIALS"

let brokered_credential_alias_marker_prefix = "@alias:"
let min_embedded_credential_length = 16

type env = (string * string) list

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  m = 0
  || (let rec go i =
        i + m <= n && (String.sub s i m = sub || go (i + 1))
      in
      go 0)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

(* ---- credential_broker.rs env helpers ---- *)

let env_key_matches ~on_windows candidate expected =
  if on_windows then
    String.lowercase_ascii candidate = String.lowercase_ascii expected
  else candidate = expected

(* env_entry: first matching entry, actual key spelling kept. *)
let env_entry ~on_windows env key =
  List.find_opt
    (fun (candidate, _) -> env_key_matches ~on_windows candidate key)
    env

let env_value ~on_windows env key =
  Option.map snd (env_entry ~on_windows env key)

(* set_env_value: Windows first retains-out every spelling of
   the key; elsewhere plain insert (replace exact). *)
let set_env_value ~on_windows env key value =
  let kept =
    if on_windows then
      List.filter
        (fun (candidate, _) ->
          not (env_key_matches ~on_windows candidate key))
        env
    else List.filter (fun (candidate, _) -> candidate <> key) env
  in
  kept @ [ (key, value) ]

let remove_env_value ~on_windows env key =
  if on_windows then
    List.filter
      (fun (candidate, _) ->
        not (env_key_matches ~on_windows candidate key))
      env
  else List.filter (fun (candidate, _) -> candidate <> key) env

(* host_bindings: current binding chained with additional
   bindings.  fallback_host_bindings are deliberately NOT in
   this iterator upstream (they only feed retain/clear logic
   elsewhere); kept excluded, not "fixed". *)
type 'binding credential_record_bindings = {
  host_binding : 'binding;
  additional_host_bindings : 'binding list;
  fallback_host_bindings : 'binding list;
}

let host_bindings record =
  record.host_binding :: record.additional_host_bindings

(* configured.rs valid_environment_key: [A-Za-z_] then
   [A-Za-z0-9_]*, ASCII only. *)
let valid_environment_key key =
  String.length key > 0
  && (key.[0] = '_'
      || (key.[0] >= 'A' && key.[0] <= 'Z')
      || (key.[0] >= 'a' && key.[0] <= 'z'))
  &&
  let rec go i =
    i >= String.length key
    || ((key.[i] = '_'
         || (key.[i] >= 'A' && key.[i] <= 'Z')
         || (key.[i] >= 'a' && key.[i] <= 'z')
         || (key.[i] >= '0' && key.[i] <= '9'))
        && go (i + 1))
  in
  go 1

(* configured.rs matches_value: any pattern's full_matcher
   (anchored both ends) matches; a substring match is not a
   value match.  Delegates to the live table's compiled
   patterns. *)
let matches_value provider value =
  Codex_credential_broker_live_table.provider_matches_value provider
    value

(* ---- marker JSON: serde_json Vec<(String, String)> ---- *)

(* Strict-enough serde_json reader for an array of 2-string
   arrays: whitespace, string escapes incl. \uXXXX surrogate
   pairs; anything else (numbers, objects, 1-/3-tuples,
   trailing content, raw control chars, lone surrogates) is a
   parse failure, which upstream treats as an empty marker. *)
let parse_marker_entries text =
  let n = String.length text in
  let pos = ref 0 in
  let fail = ref false in
  let peek () = if !pos < n then Some text.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t'
          || text.[!pos] = '\n' || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect c =
    skip_ws ();
    match peek () with
    | Some actual when actual = c -> incr pos
    | _ -> fail := true
  in
  let utf8 buf code =
    if code < 0x80 then Buffer.add_char buf (Char.chr code)
    else if code < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xC0 lor (code lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
    end
    else if code < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xE0 lor (code lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xF0 lor (code lsr 18)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 12) land 0x3F)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
    end
  in
  let hex4 () =
    if !pos + 4 > n then begin
      fail := true;
      0
    end
    else
      let value = ref 0 in
      for i = 0 to 3 do
        let c = text.[!pos + i] in
        let digit =
          if c >= '0' && c <= '9' then Char.code c - Char.code '0'
          else if c >= 'a' && c <= 'f' then
            Char.code c - Char.code 'a' + 10
          else if c >= 'A' && c <= 'F' then
            Char.code c - Char.code 'A' + 10
          else begin
            fail := true;
            0
          end
        in
        value := (!value * 16) + digit
      done;
      pos := !pos + 4;
      !value
  in
  let parse_string () =
    skip_ws ();
    (match peek () with
     | Some '"' -> incr pos
     | _ -> fail := true);
    let buf = Buffer.create 16 in
    let rec loop () =
      if !fail then ()
      else
        match peek () with
        | None -> fail := true
        | Some '"' -> incr pos
        | Some '\\' ->
            incr pos;
            (match peek () with
             | None -> fail := true
             | Some esc ->
                 incr pos;
                 (match esc with
                  | '"' -> Buffer.add_char buf '"'
                  | '\\' -> Buffer.add_char buf '\\'
                  | '/' -> Buffer.add_char buf '/'
                  | 'b' -> Buffer.add_char buf '\b'
                  | 'f' -> Buffer.add_char buf '\012'
                  | 'n' -> Buffer.add_char buf '\n'
                  | 'r' -> Buffer.add_char buf '\r'
                  | 't' -> Buffer.add_char buf '\t'
                  | 'u' ->
                      let code = hex4 () in
                      if code >= 0xD800 && code <= 0xDBFF then begin
                        if
                          !pos + 1 < n
                          && text.[!pos] = '\\'
                          && text.[!pos + 1] = 'u'
                        then begin
                          pos := !pos + 2;
                          let low = hex4 () in
                          if low >= 0xDC00 && low <= 0xDFFF then
                            utf8 buf
                              (0x10000
                               + ((code - 0xD800) lsl 10)
                               + (low - 0xDC00))
                          else fail := true
                        end
                        else fail := true
                      end
                      else if code >= 0xDC00 && code <= 0xDFFF then
                        fail := true
                      else utf8 buf code
                  | _ -> fail := true));
            loop ()
        | Some c when Char.code c < 0x20 -> fail := true
        | Some c ->
            Buffer.add_char buf c;
            incr pos;
            loop ()
    in
    loop ();
    Buffer.contents buf
  in
  expect '[';
  skip_ws ();
  let entries = ref [] in
  (match peek () with
   | Some ']' -> incr pos
   | _ ->
       let rec items () =
         expect '[';
         let key = parse_string () in
         expect ',';
         let value = parse_string () in
         expect ']';
         entries := (key, value) :: !entries;
         skip_ws ();
         match peek () with
         | Some ',' ->
             incr pos;
             items ()
         | Some ']' -> incr pos
         | _ -> fail := true
       in
       items ());
  skip_ws ();
  if !pos <> n then fail := true;
  if !fail then None else Some (List.rev !entries)

let marker_entries ~on_windows env =
  match env_value ~on_windows env brokered_credentials_env_key with
  | None -> []
  | Some marker -> (
      match parse_marker_entries marker with
      | Some entries -> entries
      | None -> [])

let valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else
        let len, min_code =
          if c >= 0xC2 && c <= 0xDF then (2, 0x80)
          else if c >= 0xE0 && c <= 0xEF then (3, 0x800)
          else if c >= 0xF0 && c <= 0xF4 then (4, 0x10000)
          else (0, 0)
        in
        if len = 0 || i + len > n then false
        else
          let code = ref (c land (0x7F lsr len)) in
          let ok = ref true in
          for j = 1 to len - 1 do
            let cc = Char.code s.[i + j] in
            if cc < 0x80 || cc > 0xBF then ok := false
            else code := (!code lsl 6) lor (cc land 0x3F)
          done;
          !ok && !code >= min_code && !code <= 0x10FFFF
          && not (!code >= 0xD800 && !code <= 0xDFFF)
          && go (i + len)
  in
  go 0

(* serde_json::to_string for Vec<(String,String)>: compact,
   short escapes for \b \f \n \r \t, \u00XX for other control
   chars, non-ASCII passed through.  None mirrors the
   unreachable serialize-error arm (invalid UTF-8 cannot be a
   Rust String). *)
let render_marker_entries entries =
  if
    List.exists
      (fun (k, v) -> not (valid_utf8 k && valid_utf8 v))
      entries
  then None
  else
    let escape buf s =
      Buffer.add_char buf '"';
      String.iter
        (fun c ->
          match c with
          | '"' -> Buffer.add_string buf "\\\""
          | '\\' -> Buffer.add_string buf "\\\\"
          | '\b' -> Buffer.add_string buf "\\b"
          | '\012' -> Buffer.add_string buf "\\f"
          | '\n' -> Buffer.add_string buf "\\n"
          | '\r' -> Buffer.add_string buf "\\r"
          | '\t' -> Buffer.add_string buf "\\t"
          | c when Char.code c < 0x20 ->
              Buffer.add_string buf
                (Printf.sprintf "\\u%04x" (Char.code c))
          | c -> Buffer.add_char buf c)
        s;
      Buffer.add_char buf '"'
    in
    let buf = Buffer.create 64 in
    Buffer.add_char buf '[';
    List.iteri
      (fun i (k, v) ->
        if i > 0 then Buffer.add_char buf ',';
        Buffer.add_char buf '[';
        escape buf k;
        Buffer.add_char buf ',';
        escape buf v;
        Buffer.add_char buf ']')
      entries;
    Buffer.add_char buf ']';
    Some (Buffer.contents buf)

(* ---- provider tables (providers.rs via policy module) ---- *)

module Policy = Codex_credential_broker_policy

let credential_env_keys = Policy.credential_env_keys

let credential_context_env_keys ~on_windows brokered_keys =
  Policy.credential_providers
  |> List.filter (fun provider ->
         List.exists
           (fun env_vars ->
             List.exists
               (fun key ->
                 List.exists
                   (fun brokered ->
                     env_key_matches ~on_windows brokered key)
                   brokered_keys)
               env_vars)
           provider.Policy.source_env_vars)
  |> List.concat_map (fun provider -> provider.Policy.context_env_vars)

let credential_binding_env_keys ~on_windows brokered_keys =
  Policy.credential_providers
  |> List.concat_map (fun provider ->
         List.combine provider.Policy.source_env_vars
           provider.Policy.source_binding_env_vars)
  |> List.filter (fun (env_vars, _) ->
         List.exists
           (fun key ->
             List.exists
               (fun brokered ->
                 env_key_matches ~on_windows brokered key)
               brokered_keys)
           env_vars)
  |> List.concat_map snd

let credential_broker_provider_context_env_keys =
  List.concat_map
    (fun provider -> provider.Policy.context_env_vars)
    Policy.credential_providers

let is_credential_broker_provider_env_key ~on_windows key =
  List.exists
    (fun provider ->
      List.exists
        (fun candidate -> env_key_matches ~on_windows key candidate)
        (List.concat provider.Policy.source_env_vars
         @ provider.Policy.context_env_vars))
    Policy.credential_providers

(* ---- environment.rs key listing ---- *)

let marked_credential_dummy_env_keys ~on_windows env =
  marker_entries ~on_windows env
  |> List.filter_map (fun (key, dummy_value) ->
         match env_entry ~on_windows env key with
         | Some (actual_key, actual_value)
           when actual_value = dummy_value ->
             Some actual_key
         | _ -> None)

let brokered_credential_dummy_env_keys ~on_windows env =
  let keys =
    marked_credential_dummy_env_keys ~on_windows env
    |> List.filter (fun key ->
           List.exists
             (fun candidate ->
               env_key_matches ~on_windows key candidate)
             credential_env_keys)
  in
  let context_bound key =
    List.exists
      (fun provider ->
        List.exists2
          (fun env_vars binding_env_vars ->
            List.exists
              (fun candidate ->
                env_key_matches ~on_windows key candidate)
              env_vars
            && List.exists
                 (fun context ->
                   env_value ~on_windows env context <> None)
                 binding_env_vars)
          provider.Policy.source_env_vars
          provider.Policy.source_binding_env_vars)
      Policy.credential_providers
  in
  List.sort
    (fun left right ->
      let by_context =
        compare (context_bound right) (context_bound left)
      in
      if by_context <> 0 then by_context
      else String.compare left right)
    keys

let brokered_credential_marker_env_keys ~on_windows env =
  if
    env_value ~on_windows env credential_broker_active_env_key
    <> Some "1"
  then []
  else
    let entries = marker_entries ~on_windows env in
    let dummy_values =
      entries
      |> List.filter (fun (key, value) ->
             valid_environment_key key && value <> "")
      |> List.map snd
    in
    let keys =
      entries
      |> List.filter_map (fun (key, value) ->
             if valid_environment_key key then
               if value <> "" then Some key else None
             else
               match
                 strip_prefix
                   ~prefix:brokered_credential_alias_marker_prefix key
               with
               | None -> None
               | Some alias_key ->
                   let known_alias =
                     List.exists
                       (fun dummy -> contains_sub value dummy)
                       dummy_values
                   in
                   if known_alias && valid_environment_key alias_key
                   then Some alias_key
                   else None)
    in
    List.sort_uniq String.compare keys

let brokered_credential_value_env_keys ~on_windows env =
  if
    env_value ~on_windows env credential_broker_active_env_key
    <> Some "1"
  then []
  else
    let marked_values =
      marker_entries ~on_windows env
      |> List.filter (fun (key, dummy_value) ->
             dummy_value <> ""
             && (valid_environment_key key
                 || (match
                       strip_prefix
                         ~prefix:
                           brokered_credential_alias_marker_prefix key
                     with
                     | Some alias -> valid_environment_key alias
                     | None -> false)))
    in
    env
    |> List.filter (fun (key, _) ->
           not
             (env_key_matches ~on_windows key
                credential_broker_active_env_key)
           && not
                (env_key_matches ~on_windows key
                   brokered_credentials_env_key))
    |> List.filter (fun (key, value) ->
           List.exists
             (fun (marked_key, dummy) ->
               value = dummy
               || (String.length dummy
                   >= min_embedded_credential_length
                   || (match
                         strip_prefix
                           ~prefix:
                             brokered_credential_alias_marker_prefix
                           marked_key
                       with
                       | Some alias_key ->
                           env_key_matches ~on_windows key alias_key
                       | None -> false))
                  && contains_sub value dummy)
             marked_values)
    |> List.map fst
    |> List.sort String.compare

let brokered_credential_binding_env_keys ~on_windows env =
  let brokered_keys =
    brokered_credential_dummy_env_keys ~on_windows env
  in
  credential_binding_env_keys ~on_windows brokered_keys
  |> List.filter (fun key -> env_value ~on_windows env key <> None)

(* brokered_credential_env_keys: AWS snapshot keys first (the
   managed-CA predicate is injected, as in the signing
   module), then canonical credential keys that are brokered,
   then present context keys.  No dedup upstream. *)
let brokered_credential_env_keys ~on_windows
    ~is_managed_ca_bundle_path env =
  let active =
    env_value ~on_windows env credential_broker_active_env_key
    = Some "1"
  in
  if not active then []
  else
    let aws_keys =
      match
        Codex_aws_sigv4_signing.snapshot_env_keys
          ~on_windows ~is_managed_ca_bundle_path env
      with
      | Some keys -> keys
      | None -> []
    in
    let brokered_keys =
      brokered_credential_dummy_env_keys ~on_windows env
    in
    let credential_keys =
      List.filter
        (fun key ->
          List.exists
            (fun brokered ->
              env_key_matches ~on_windows brokered key)
            brokered_keys)
        credential_env_keys
    in
    let context_keys =
      credential_context_env_keys ~on_windows brokered_keys
      |> List.filter (fun key -> env_value ~on_windows env key <> None)
    in
    aws_keys @ credential_keys @ context_keys

(* ---- marker update + environment metadata ---- *)

type credential_record = {
  env_var : string;
  dummy_value : string;
  configured_provider : bool;
  contains_embedded_value : string -> string -> bool;
}

type credential_alias = { alias_env_var : string; alias_dummy : string }

let push_unique_key ~on_windows keys key =
  if
    List.exists
      (fun candidate -> env_key_matches ~on_windows candidate key)
      keys
  then keys
  else keys @ [ key ]

let update_brokered_credentials_marker ~on_windows ~credentials
    ~aliases env =
  let present =
    List.filter
      (fun credential ->
        List.exists
          (fun (key, value) ->
            not
              (env_key_matches ~on_windows key
                 credential_broker_active_env_key)
            && not
                 (env_key_matches ~on_windows key
                    brokered_credentials_env_key)
            && (value = credential.dummy_value
                || credential.contains_embedded_value value
                     credential.dummy_value))
          env)
      credentials
  in
  let brokered =
    List.map
      (fun credential -> (credential.env_var, credential.dummy_value))
      present
    @ List.concat_map
        (fun alias ->
          present
          |> List.filter (fun credential ->
                 alias.alias_dummy = credential.dummy_value
                 || credential.contains_embedded_value alias.alias_dummy
                      credential.dummy_value)
          |> List.map (fun credential ->
                 ( brokered_credential_alias_marker_prefix
                   ^ alias.alias_env_var,
                   credential.dummy_value )))
        aliases
  in
  let brokered =
    List.sort_uniq
      (fun (k1, v1) (k2, v2) ->
        let by_key = String.compare k1 k2 in
        if by_key <> 0 then by_key else String.compare v1 v2)
      brokered
  in
  match render_marker_entries brokered with
  | Some marker ->
      set_env_value ~on_windows env brokered_credentials_env_key marker
  | None -> remove_env_value ~on_windows env brokered_credentials_env_key

type configured_provider_keys = {
  config_env_keys : string list;
  config_url_prefix_from_env : string option;
}

type credential_broker_environment = {
  credential_keys : string list;
  binding_keys : string list;
  context_keys : string list;
  provider_keys : string list;
  provider_context_keys : string list;
  configured_provider_context_keys : string list;
}

let empty_environment =
  { credential_keys = []; binding_keys = []; context_keys = [];
    provider_keys = []; provider_context_keys = [];
    configured_provider_context_keys = [] }

(* CredentialBrokerState::environment *)
let environment ~on_windows ~enabled ~credentials
    ~configured_providers env =
  let provider_keys =
    List.fold_left
      (push_unique_key ~on_windows)
      []
      (credential_env_keys
       @ credential_broker_provider_context_env_keys)
  in
  let provider_context_keys =
    List.fold_left (push_unique_key ~on_windows) []
      credential_broker_provider_context_env_keys
  in
  let provider_keys, provider_context_keys,
      configured_provider_context_keys =
    List.fold_left
      (fun (pk, pck, cpck) provider ->
        let pk =
          List.fold_left (push_unique_key ~on_windows) pk
            provider.config_env_keys
        in
        match provider.config_url_prefix_from_env with
        | None -> (pk, pck, cpck)
        | Some key ->
            ( push_unique_key ~on_windows pk key,
              push_unique_key ~on_windows pck key,
              push_unique_key ~on_windows cpck key ))
      (provider_keys, provider_context_keys, [])
      configured_providers
  in
  let metadata =
    { empty_environment with
      provider_keys; provider_context_keys;
      configured_provider_context_keys }
  in
  if not enabled then metadata
  else
    let credential_keys =
      brokered_credential_dummy_env_keys ~on_windows env
    in
    let marked = marker_entries ~on_windows env in
    let credential_keys =
      List.fold_left
        (fun keys credential ->
          if
            credential.configured_provider
            && env_value ~on_windows env credential.env_var
               = Some credential.dummy_value
            && List.exists
                 (fun (key, value) ->
                   env_key_matches ~on_windows key credential.env_var
                   && value = credential.dummy_value)
                 marked
          then push_unique_key ~on_windows keys credential.env_var
          else keys)
        credential_keys credentials
    in
    let context_keys =
      credential_context_env_keys ~on_windows credential_keys
      |> List.filter (fun key -> env_value ~on_windows env key <> None)
      |> List.fold_left (push_unique_key ~on_windows) []
    in
    let binding_keys =
      credential_binding_env_keys ~on_windows credential_keys
      |> List.filter (fun key -> env_value ~on_windows env key <> None)
      |> List.fold_left (push_unique_key ~on_windows) []
    in
    let context_keys, binding_keys =
      List.fold_left
        (fun (ck, bk) provider ->
          if
            List.exists
              (fun provider_key ->
                List.exists
                  (fun credential_key ->
                    env_key_matches ~on_windows provider_key
                      credential_key)
                  credential_keys)
              provider.config_env_keys
          then
            match provider.config_url_prefix_from_env with
            | Some key when env_value ~on_windows env key <> None ->
                ( push_unique_key ~on_windows ck key,
                  push_unique_key ~on_windows bk key )
            | _ -> (ck, bk)
          else (ck, bk))
        (context_keys, binding_keys)
        configured_providers
    in
    { metadata with credential_keys; binding_keys; context_keys }

(* ---- CredentialBrokerContext ---- *)

type credential_broker_context = env

let context_from_env env = env
let context_debug _context = "CredentialBrokerContext(<redacted>)"

(* std::env::var fails on a non-unicode value, so capture drops
   such a process-env hint instead of retaining raw bytes as a
   destination.  Overrides are HashMap<String, String> upstream
   and always unicode, so only the process-env arm is checked.
   Round 12 unit-test pin
   credential_broker_context_accepts_non_unicode_environment
   caught the retained-bytes deviation. *)
let is_valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then cont (i + 1) && go (i + 2)
      else if c = 0xE0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xA0
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if (c >= 0xE1 && c <= 0xEC) || c = 0xEE || c = 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xED then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if c = 0xF0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xF1 && c <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xF4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* capture: provider context keys chained with configured
   url_prefix_from_env keys; overrides win over process env
   (injected lookup); absent keys dropped, duplicates collapse
   in the HashMap (last wins, first position kept here). *)
let capture_context ~on_windows ~configured_url_prefix_keys ~overrides
    ~process_env =
  let keys =
    credential_broker_provider_context_env_keys
    @ configured_url_prefix_keys
  in
  List.fold_left
    (fun acc key ->
      let value =
        match env_value ~on_windows overrides key with
        | Some _ as found -> found
        | None -> (
            match process_env key with
            | Some value when is_valid_utf8 value -> Some value
            | _ -> None)
      in
      match value with
      | None -> acc
      | Some value -> set_env_value ~on_windows:false acc key value)
    [] keys

(* with_fallbacks: a present value, including empty, overrides
   the trusted fallback.  Returns the env and whether it was
   copied (Cow::Owned) or borrowed unchanged. *)
let with_fallbacks ~on_windows context env =
  List.fold_left
    (fun (env, owned) (key, value) ->
      if env_value ~on_windows env key = None then
        (set_env_value ~on_windows env key value, true)
      else (env, owned))
    (env, false) context

(* prepare_child_environment: context values override routing
   inputs during preparation, then the child's visible values
   are restored exactly (original spelling included); keys
   that were absent are removed again.  Prepare failure
   propagates and no restore runs upstream. *)
let prepare_child_environment ~on_windows context ~prepare env =
  let previous =
    List.map
      (fun (key, _) -> (key, env_entry ~on_windows env key))
      context
  in
  let routed =
    List.fold_left
      (fun env (key, value) -> set_env_value ~on_windows env key value)
      env context
  in
  match prepare routed with
  | Error _ as error -> error
  | Ok prepared ->
      let restored =
        List.fold_left
          (fun env (key, previous) ->
            let env = remove_env_value ~on_windows env key in
            match previous with
            | Some (actual_key, value) -> env @ [ (actual_key, value) ]
            | None -> env)
          prepared previous
      in
      Ok restored

(* credential_broker_provider_sources_allowed: every recognized
   credential in the value must have an allowed source key.
   recognized_match is matching.rs recognized_credential_match,
   injected: (provider, value, virtualized, start) -> the
   recognized credential text at that prefix occurrence. *)
let match_indices value prefix =
  let n = String.length value and m = String.length prefix in
  let rec go i acc =
    if i + m > n then List.rev acc
    else if String.sub value i m = prefix then go (i + 1) (i :: acc)
    else go (i + 1) acc
  in
  if m = 0 then [] else go 0 []

let credential_broker_provider_sources_allowed ~on_windows
    ~recognized_match ~value ~virtualized ~source_env ~is_allowed =
  let recognized = ref false in
  let providers =
    List.filter
      (fun provider ->
        List.exists
          (fun prefix ->
            List.exists
              (fun start ->
                recognized_match provider value virtualized start
                <> None)
              (match_indices value prefix))
          provider.Policy.credential_prefixes)
      Policy.credential_providers
  in
  let allowed =
    List.for_all
      (fun provider ->
        recognized := true;
        let source_keys = List.concat provider.Policy.source_env_vars in
        let actual_sources =
          List.filter
            (fun source ->
              match env_value ~on_windows source_env source with
              | Some source_value ->
                  String.length source_value
                  >= provider.Policy.minimum_credential_len
                  && contains_sub value source_value
              | None -> false)
            source_keys
        in
        let unattributed =
          List.exists
            (fun prefix ->
              List.exists
                (fun start ->
                  match
                    recognized_match provider value virtualized start
                  with
                  | None -> false
                  | Some credential ->
                      not
                        (List.exists
                           (fun source ->
                             match
                               env_value ~on_windows source_env source
                             with
                             | None -> false
                             | Some source_value ->
                                 credential = source_value
                                 || (match
                                       strip_prefix
                                         ~prefix:source_value credential
                                     with
                                     | Some suffix ->
                                         starts_with ~prefix:"_" suffix
                                         || starts_with ~prefix:"-"
                                              suffix
                                     | None -> false))
                           actual_sources))
                (match_indices value prefix))
            provider.Policy.credential_prefixes
        in
        if actual_sources = [] || unattributed then
          List.for_all is_allowed source_keys
        else
          List.for_all
            (fun source ->
              List.exists
                (fun equivalent ->
                  env_value ~on_windows source_env source
                  = env_value ~on_windows source_env equivalent
                  && is_allowed equivalent)
                actual_sources)
            actual_sources)
      providers
  in
  allowed && !recognized

(* ---- mxc-sandbox residual bodies ---- *)

type policy_error = Non_unicode_policy_path

let policy_error_message = function
  | Non_unicode_policy_path ->
      "MXC requires Unicode filesystem policy paths"

(* policy.rs unicode_paths: NativePaths values (uri keys
   discarded, duplicates kept), each must be Unicode, sorted
   ascending.  First non-Unicode path fails the whole call. *)
let unicode_paths paths =
  let rec convert acc = function
    | [] -> Ok (List.sort String.compare (List.rev acc))
    | path :: rest ->
        if valid_utf8 path then convert (path :: acc) rest
        else Error Non_unicode_policy_path
  in
  convert [] paths

(* windows.rs log_launch: the note handed to
   log_runtime_note; the file write is the Windows host
   effect, not claimed here. *)
let log_launch ~pid event = Printf.sprintf "MXC pid=%d %s" pid event

(* ---- census + negative/constraint probes ---- *)

let deepened_bodies =
  [ "environment::CredentialBrokerContext::from";
    "environment::CredentialBrokerContext::debug";
    "environment::CredentialBrokerContext::prepare_child_environment";
    "environment::CredentialBrokerContext::capture";
    "environment::CredentialBrokerContext::with_fallbacks";
    "environment::CredentialBrokerState::environment";
    "environment::push_unique_key";
    "environment::update_brokered_credentials_marker";
    "environment::brokered_credential_dummy_env_keys";
    "environment::marked_credential_dummy_env_keys";
    "environment::brokered_credential_marker_env_keys";
    "environment::brokered_credential_value_env_keys";
    "environment::brokered_credential_binding_env_keys";
    "environment::credential_broker_provider_context_env_keys";
    "environment::credential_broker_provider_sources_allowed";
    "environment::is_credential_broker_provider_env_key";
    "environment::brokered_credential_env_keys";
    "credential_broker::host_bindings";
    "credential_broker::env_entry";
    "credential_broker::env_value";
    "credential_broker::set_env_value";
    "credential_broker::remove_env_value";
    "credential_broker::env_key_matches";
    "configured::matches_value";
    "configured::valid_environment_key";
    "mxc policy::unicode_paths";
    "mxc windows::log_launch" ]

let deepened_count = List.length deepened_bodies

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let active = (credential_broker_active_env_key, "1")

let marker pairs =
  ( brokered_credentials_env_key,
    match render_marker_entries pairs with
    | Some rendered -> rendered
    | None -> "[]" )

let dummy16 = "sk-masked0123456789"
let short_dummy = "sk-short"

let configured_provider_for_probes () =
  let config =
    { Codex_credential_broker_live_table.config_env =
        [ "CUSTOM_TOKEN" ];
      config_patterns = [ "tok-[0-9]{4}" ];
      config_url_prefixes = [ "https://api.example.com/" ];
      config_url_prefix_from_env = None;
      config_auth = [];
      config_header = None;
      config_prefix = None }
  in
  Codex_credential_broker_live_table.compile_configured_provider
    ~next_int:(fun bound -> bound / 2)
    ~destination_ok:(fun _ -> true)
    ~is_builtin_source_key:(fun _ -> false)
    "custom" config

let negative_probes =
  [ probe "env-entry exact on linux"
      (env_entry ~on_windows:false
         [ ("openai_api_key", "lower"); ("OPENAI_API_KEY", "upper") ]
         "OPENAI_API_KEY"
       = Some ("OPENAI_API_KEY", "upper"));
    probe "env-entry case-insensitive only on windows"
      (env_entry ~on_windows:true [ ("openai_api_key", "lower") ]
         "OPENAI_API_KEY"
       = Some ("openai_api_key", "lower")
       && env_entry ~on_windows:false [ ("openai_api_key", "lower") ]
            "OPENAI_API_KEY"
          = None);
    probe "env-entry absent"
      (env_entry ~on_windows:false [] "X" = None);
    probe "set-env-value linux keeps other spelling"
      (set_env_value ~on_windows:false
         [ ("openai_api_key", "lower") ] "OPENAI_API_KEY" "upper"
       = [ ("openai_api_key", "lower"); ("OPENAI_API_KEY", "upper") ]);
    probe "set-env-value windows drops other spellings"
      (set_env_value ~on_windows:true
         [ ("openai_api_key", "lower"); ("OTHER", "x") ]
         "OPENAI_API_KEY" "upper"
       = [ ("OTHER", "x"); ("OPENAI_API_KEY", "upper") ]);
    probe "remove-env-value linux exact only"
      (remove_env_value ~on_windows:false
         [ ("openai_api_key", "lower"); ("OPENAI_API_KEY", "upper") ]
         "OPENAI_API_KEY"
       = [ ("openai_api_key", "lower") ]);
    probe "host-bindings excludes fallback"
      (host_bindings
         { host_binding = "a";
           additional_host_bindings = [ "b"; "c" ];
           fallback_host_bindings = [ "z" ] }
       = [ "a"; "b"; "c" ]);
    probe "valid-environment-key shapes"
      (valid_environment_key "_A1"
       && valid_environment_key "a"
       && not (valid_environment_key "")
       && not (valid_environment_key "1KEY")
       && not (valid_environment_key "A-B")
       && not (valid_environment_key "A B")
       && not (valid_environment_key "@alias:X"));
    probe "matches-value anchored full only"
      (match configured_provider_for_probes () with
       | Ok provider ->
           matches_value provider "tok-1234"
           && not (matches_value provider "xtok-1234")
           && not (matches_value provider "tok-12345")
           && not (matches_value provider "tok-123")
           && not (matches_value provider "")
       | Error _ -> false);
    probe "marker parse malformed is empty"
      (marker_entries ~on_windows:false
         [ (brokered_credentials_env_key, "not json") ]
       = []
       && marker_entries ~on_windows:false
            [ (brokered_credentials_env_key, "[[\"A\"]]") ]
          = []
       && marker_entries ~on_windows:false
            [ (brokered_credentials_env_key, "[[\"A\",\"b\",\"c\"]]") ]
          = []
       && marker_entries ~on_windows:false
            [ (brokered_credentials_env_key, "[[\"A\",1]]") ]
          = []
       && marker_entries ~on_windows:false
            [ (brokered_credentials_env_key, "[[\"A\",\"b\"]] tail") ]
          = []);
    probe "marker parse escapes and surrogate pair"
      (parse_marker_entries
         "[[\"A\",\"x\\n\\u0041\\ud83e\\udd80\"]]"
       = Some [ ("A", "x\nA\xf0\x9f\xa6\x80") ]
       && parse_marker_entries "[[\"A\",\"\\ud83e\"]]" = None
       && parse_marker_entries "[[\"A\",\"\\x\"]]" = None);
    probe "marker render serde escapes"
      (render_marker_entries [ ("A", "x\"\\\b\012\n\r\t\001") ]
       = Some "[[\"A\",\"x\\\"\\\\\\b\\f\\n\\r\\t\\u0001\"]]");
    probe "marked dummy keys require current value match"
      (marked_credential_dummy_env_keys ~on_windows:false
         [ marker [ ("OPENAI_API_KEY", dummy16) ];
           ("OPENAI_API_KEY", "user-replaced") ]
       = []
       && marked_credential_dummy_env_keys ~on_windows:false
            [ marker [ ("OPENAI_API_KEY", dummy16) ];
              ("OPENAI_API_KEY", dummy16) ]
          = [ "OPENAI_API_KEY" ]);
    probe "dummy keys filter unsupported marker keys"
      (brokered_credential_dummy_env_keys ~on_windows:false
         [ marker
             [ ("CUSTOM_TOKEN", dummy16); ("OPENAI_API_KEY", dummy16) ];
           ("CUSTOM_TOKEN", dummy16);
           ("OPENAI_API_KEY", dummy16) ]
       = [ "OPENAI_API_KEY" ]);
    probe "dummy keys context-bound sort first"
      (brokered_credential_dummy_env_keys ~on_windows:false
         [ marker
             [ ("GH_TOKEN", dummy16);
               ("GH_ENTERPRISE_TOKEN", dummy16) ];
           ("GH_TOKEN", dummy16);
           ("GH_ENTERPRISE_TOKEN", dummy16);
           ("GH_HOST", "github.example.com") ]
       = [ "GH_ENTERPRISE_TOKEN"; "GH_TOKEN" ]);
    probe "dummy keys no marker no keys"
      (brokered_credential_dummy_env_keys ~on_windows:false
         [ ("OPENAI_API_KEY", dummy16) ]
       = []);
    probe "marker keys require active exactly 1"
      (brokered_credential_marker_env_keys ~on_windows:false
         [ (credential_broker_active_env_key, "true");
           marker [ ("OPENAI_API_KEY", dummy16) ] ]
       = []
       && brokered_credential_marker_env_keys ~on_windows:false
            [ marker [ ("OPENAI_API_KEY", dummy16) ] ]
          = []);
    probe "marker keys alias known only via dummy containment"
      (brokered_credential_marker_env_keys ~on_windows:false
         [ active;
           marker
             [ ("OPENAI_API_KEY", dummy16);
               ("@alias:AUTH_HEADER", "Bearer " ^ dummy16);
               ("@alias:OTHER", "Bearer unrelated") ] ]
       = [ "AUTH_HEADER"; "OPENAI_API_KEY" ]);
    probe "marker keys empty dummy and invalid key dropped"
      (brokered_credential_marker_env_keys ~on_windows:false
         [ active;
           marker
             [ ("OPENAI_API_KEY", ""); ("1BAD", dummy16);
               ("GH_TOKEN", dummy16); ("GH_TOKEN", dummy16) ] ]
       = [ "GH_TOKEN" ]);
    probe "marker keys survive absent env values"
      (brokered_credential_marker_env_keys ~on_windows:false
         [ active;
           marker
             [ ("OPENAI_API_KEY", dummy16);
               ("@alias:AUTH_HEADER", dummy16) ] ]
       = [ "AUTH_HEADER"; "OPENAI_API_KEY" ]);
    probe "value keys exact and embedded long dummy"
      (brokered_credential_value_env_keys ~on_windows:false
         [ active;
           marker [ ("OPENAI_API_KEY", dummy16) ];
           ("OPENAI_API_KEY", dummy16);
           ("AUTH_HEADER", "Bearer " ^ dummy16);
           ("PLAIN", "nothing") ]
       = [ "AUTH_HEADER"; "OPENAI_API_KEY" ]);
    probe "value keys short dummy embedded not counted"
      (brokered_credential_value_env_keys ~on_windows:false
         [ active;
           marker [ ("OPENAI_API_KEY", short_dummy) ];
           ("OPENAI_API_KEY", short_dummy);
           ("AUTH_HEADER", "Bearer " ^ short_dummy) ]
       = [ "OPENAI_API_KEY" ]);
    probe "value keys short dummy alias embedded counted"
      (brokered_credential_value_env_keys ~on_windows:false
         [ active;
           marker
             [ ("OPENAI_API_KEY", short_dummy);
               ("@alias:AUTH_HEADER", short_dummy) ];
           ("AUTH_HEADER", "Bearer " ^ short_dummy);
           ("OTHER", "Bearer " ^ short_dummy) ]
       = [ "AUTH_HEADER" ]);
    probe "value keys exclude broker bookkeeping keys"
      (brokered_credential_value_env_keys ~on_windows:false
         [ active;
           marker [ ("OPENAI_API_KEY", dummy16) ];
           (credential_broker_active_env_key, dummy16) ]
       = []);
    probe "value keys require active"
      (brokered_credential_value_env_keys ~on_windows:false
         [ marker [ ("OPENAI_API_KEY", dummy16) ];
           ("OPENAI_API_KEY", dummy16) ]
       = []);
    probe "binding keys present only"
      (brokered_credential_binding_env_keys ~on_windows:false
         [ marker [ ("OPENAI_API_KEY", dummy16) ];
           ("OPENAI_API_KEY", dummy16) ]
       = []
       && brokered_credential_binding_env_keys ~on_windows:false
            [ marker [ ("OPENAI_API_KEY", dummy16) ];
              ("OPENAI_API_KEY", dummy16);
              ("OPENAI_BASE_URL", "https://api.openai.com") ]
          = [ "OPENAI_BASE_URL" ]);
    probe "provider context keys order"
      (credential_broker_provider_context_env_keys
       = [ "GH_HOST"; "OPENAI_BASE_URL" ]);
    probe "is provider env key exact on linux"
      (is_credential_broker_provider_env_key ~on_windows:false
         "GH_TOKEN"
       && is_credential_broker_provider_env_key ~on_windows:false
            "OPENAI_BASE_URL"
       && not
            (is_credential_broker_provider_env_key ~on_windows:false
               "gh_token")
       && is_credential_broker_provider_env_key ~on_windows:true
            "gh_token"
       && not
            (is_credential_broker_provider_env_key ~on_windows:false
               "CUSTOM_TOKEN"));
    probe "brokered env keys registered only"
      (brokered_credential_env_keys ~on_windows:false
         ~is_managed_ca_bundle_path:(fun _ -> false)
         [ active;
           marker [ ("OPENAI_API_KEY", dummy16) ];
           ("OPENAI_API_KEY", dummy16);
           ("GH_TOKEN", "<redacted>");
           ("GH_HOST", "github.example.com") ]
       = [ "OPENAI_API_KEY" ]);
    probe "brokered env keys inactive empty"
      (brokered_credential_env_keys ~on_windows:false
         ~is_managed_ca_bundle_path:(fun _ -> true)
         [ marker [ ("OPENAI_API_KEY", dummy16) ];
           ("OPENAI_API_KEY", dummy16);
           ("AWS_SECRET_ACCESS_KEY",
            Codex_aws_sigv4_signing.dummy_secret) ]
       = []);
    probe "brokered env keys aws snapshot first"
      (match
         brokered_credential_env_keys ~on_windows:false
           ~is_managed_ca_bundle_path:(fun _ -> false)
           [ active;
             marker [ ("OPENAI_API_KEY", dummy16) ];
             ("OPENAI_API_KEY", dummy16);
             ("OPENAI_BASE_URL", "https://api.openai.com");
             ("AWS_SECRET_ACCESS_KEY",
              Codex_aws_sigv4_signing.dummy_secret) ]
       with
       | "AWS_ACCESS_KEY_ID" :: _ as keys ->
           List.mem "OPENAI_API_KEY" keys
           && List.mem "OPENAI_BASE_URL" keys
           && List.length keys = 7
       | _ -> false);
    probe "push unique key spelling rules"
      (push_unique_key ~on_windows:false [ "GH_TOKEN" ] "gh_token"
       = [ "GH_TOKEN"; "gh_token" ]
       && push_unique_key ~on_windows:true [ "GH_TOKEN" ] "gh_token"
          = [ "GH_TOKEN" ]);
    probe "update marker sorts dedups alias entries"
      (let env =
         update_brokered_credentials_marker ~on_windows:false
           ~credentials:
             [ { env_var = "OPENAI_API_KEY";
                 dummy_value = dummy16;
                 configured_provider = false;
                 contains_embedded_value =
                   (fun text value -> contains_sub text value) } ]
           ~aliases:
             [ { alias_env_var = "AUTH_HEADER";
                 alias_dummy = "Bearer " ^ dummy16 };
               { alias_env_var = "OPENAI_API_KEY";
                 alias_dummy = dummy16 } ]
           [ ("OPENAI_API_KEY", dummy16);
             ("AUTH_HEADER", "Bearer " ^ dummy16) ]
       in
       env_value ~on_windows:false env brokered_credentials_env_key
       = render_marker_entries
           [ ("@alias:AUTH_HEADER", dummy16);
             ("@alias:OPENAI_API_KEY", dummy16);
             ("OPENAI_API_KEY", dummy16) ]);
    probe "update marker absent credential not recorded"
      (let env =
         update_brokered_credentials_marker ~on_windows:false
           ~credentials:
             [ { env_var = "OPENAI_API_KEY";
                 dummy_value = dummy16;
                 configured_provider = false;
                 contains_embedded_value =
                   (fun text value -> contains_sub text value) } ]
           ~aliases:[] [ ("OPENAI_API_KEY", "user-value") ]
       in
       env_value ~on_windows:false env brokered_credentials_env_key
       = Some "[]");
    probe "environment disabled metadata only"
      (let meta =
         environment ~on_windows:false ~enabled:false ~credentials:[]
           ~configured_providers:
             [ { config_env_keys = [ "CUSTOM_TOKEN" ];
                 config_url_prefix_from_env = Some "CUSTOM_URL" } ]
           [ ("OPENAI_API_KEY", dummy16) ]
       in
       meta.credential_keys = []
       && meta.binding_keys = [] && meta.context_keys = []
       && List.mem "CUSTOM_TOKEN" meta.provider_keys
       && meta.configured_provider_context_keys = [ "CUSTOM_URL" ]);
    probe "environment configured credential needs marker"
      (let credential =
         { env_var = "CUSTOM_TOKEN";
           dummy_value = dummy16;
           configured_provider = true;
           contains_embedded_value =
             (fun text value -> contains_sub text value) }
       in
       let providers =
         [ { config_env_keys = [ "CUSTOM_TOKEN" ];
             config_url_prefix_from_env = Some "CUSTOM_URL" } ]
       in
       let without_marker =
         environment ~on_windows:false ~enabled:true
           ~credentials:[ credential ] ~configured_providers:providers
           [ ("CUSTOM_TOKEN", dummy16); ("CUSTOM_URL", "https://x") ]
       in
       let with_marker =
         environment ~on_windows:false ~enabled:true
           ~credentials:[ credential ] ~configured_providers:providers
           [ active;
             marker [ ("CUSTOM_TOKEN", dummy16) ];
             ("CUSTOM_TOKEN", dummy16);
             ("CUSTOM_URL", "https://x") ]
       in
       without_marker.credential_keys = []
       && with_marker.credential_keys = [ "CUSTOM_TOKEN" ]
       && with_marker.context_keys = [ "CUSTOM_URL" ]
       && with_marker.binding_keys = [ "CUSTOM_URL" ]);
    probe "context debug redacted"
      (context_debug [ ("GH_HOST", "secret-host") ]
       = "CredentialBrokerContext(<redacted>)");
    probe "capture overrides win process fallback"
      (capture_context ~on_windows:false
         ~configured_url_prefix_keys:[ "CUSTOM_URL" ]
         ~overrides:[ ("GH_HOST", "override.example.com") ]
         ~process_env:(function
           | "GH_HOST" -> Some "process.example.com"
           | "CUSTOM_URL" -> Some "https://process.example.com"
           | _ -> None)
       = [ ("GH_HOST", "override.example.com");
           ("CUSTOM_URL", "https://process.example.com") ]);
    probe "with fallbacks present empty wins"
      (with_fallbacks ~on_windows:false
         [ ("GH_HOST", "fallback.example.com") ]
         [ ("GH_HOST", "") ]
       = ([ ("GH_HOST", "") ], false)
       && with_fallbacks ~on_windows:false
            [ ("GH_HOST", "fallback.example.com") ] []
          = ([ ("GH_HOST", "fallback.example.com") ], true));
    probe "prepare child restores visible values"
      (match
         prepare_child_environment ~on_windows:false
           [ ("GH_HOST", "hint.example.com");
             ("CUSTOM_URL", "https://hint.example.com") ]
           ~prepare:(fun env ->
             if
               env_value ~on_windows:false env "GH_HOST"
               = Some "hint.example.com"
             then Ok (env @ [ ("CHILD", "1") ])
             else Error "hint missing")
           [ ("GH_HOST", "visible.example.com") ]
       with
       | Ok env ->
           env_value ~on_windows:false env "GH_HOST"
           = Some "visible.example.com"
           && env_value ~on_windows:false env "CUSTOM_URL" = None
           && env_value ~on_windows:false env "CHILD" = Some "1"
       | Error _ -> false);
    probe "prepare child failure propagates"
      (prepare_child_environment ~on_windows:false
         [ ("GH_HOST", "hint.example.com") ]
         ~prepare:(fun _ -> Error "boom") []
       = Error "boom");
    probe "sources allowed unrecognized is false"
      (not
         (credential_broker_provider_sources_allowed ~on_windows:false
            ~recognized_match:(fun _ _ _ _ -> None)
            ~value:"plain text" ~virtualized:"plain text"
            ~source_env:[] ~is_allowed:(fun _ -> true)));
    probe "sources allowed attributed source"
      (let real = "sk-" ^ String.make 48 'a' in
       credential_broker_provider_sources_allowed ~on_windows:false
         ~recognized_match:(fun _ value _ start ->
           if start = 0 then Some value else None)
         ~value:real ~virtualized:"sk-masked"
         ~source_env:[ ("OPENAI_API_KEY", real) ]
         ~is_allowed:(fun key -> key = "OPENAI_API_KEY"));
    probe "sources allowed unattributed needs all sources"
      (let real = "sk-" ^ String.make 48 'b' in
       not
         (credential_broker_provider_sources_allowed ~on_windows:false
            ~recognized_match:(fun _ value _ start ->
              if start = 0 then Some value else None)
            ~value:real ~virtualized:"sk-masked" ~source_env:[]
            ~is_allowed:(fun _ -> false)));
    probe "unicode paths sorted duplicates kept"
      (unicode_paths [ "C:\\b"; "C:\\a"; "C:\\b" ]
       = Ok [ "C:\\a"; "C:\\b"; "C:\\b" ]
       && unicode_paths [] = Ok []);
    probe "unicode paths non-unicode fails whole call"
      (unicode_paths [ "C:\\ok"; "C:\\\xff" ]
       = Error Non_unicode_policy_path
       && policy_error_message Non_unicode_policy_path
          = "MXC requires Unicode filesystem policy paths");
    probe "log launch format"
      (log_launch ~pid:4242 "phase=spawn prep_ms=3"
       = "MXC pid=4242 phase=spawn prep_ms=3") ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes
  && not platform_verified
