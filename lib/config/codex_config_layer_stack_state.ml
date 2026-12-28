(* Config layer stack state, loader support, fingerprint, host name,
   project root markers, path context (OCCX-006/023).

   Upstream correspondence (baseline 52baeae):
   - ConfigLayerEntry / ConfigLayerStack / ConfigLoadOptions /
     LoaderOverrides / ProjectLayers: config/src/state.rs
   - version_for_toml (canonical JSON, sha256:<hex>):
     config/src/fingerprint.rs
   - project_root_markers_from_config / default [".git"]:
     config/src/project_root_markers.rs (error wording verbatim)
   - host_name / os_host_name normalization: config/src/host_name.rs
   - ConfigPathContext: config/src/path_context.rs
   - loader order, SYSTEM_CONFIG_TOML_FILE_UNIX,
     PROJECT_LOCAL_CONFIG_DENYLIST, ProjectTrustDecision +
     disabled_reason wording: config/src/loader/mod.rs;
     loader/{local,layer_io,project_discovery,application,
     managed_requirements,test_support}.rs shapes in surface
     inventory.
   - loader/macos.rs managed preferences: forced-only read protocol
     (is_forced checked before and after copy, string-only, base64
     TOML), constants and error wording; the CoreFoundation FFI
     itself is injected as callbacks (inert on Linux, where upstream
     does not compile this module either).
   - loader/windows.rs namespace probe + loader/mod.rs
     windows_codex_system_dir / registry path constants; owner/ACL
     checks injected (windows-sandbox crate, inert on Linux).
   - codex_home_symlink.rs allowed_symlinked_codex_home.

   Reuse note: ococ lib/platform.ml hostname/path helpers carry
   opencode XDG semantics; only the gethostname approach is followed.
   SHA-256 is implemented here (no ococ crypto dependency in this
   library; sqrequest crypto is a separate binary). *)

module T = Codex_toml
module L = Codex_config_layer_source

(* ---------- SHA-256 (FIPS 180-4) ---------- *)

let sha256_bytes input =
  let k =
    [|
      0x428a2f98l; 0x71374491l; 0xb5c0fbcfl; 0xe9b5dba5l; 0x3956c25bl;
      0x59f111f1l; 0x923f82a4l; 0xab1c5ed5l; 0xd807aa98l; 0x12835b01l;
      0x243185bel; 0x550c7dc3l; 0x72be5d74l; 0x80deb1fel; 0x9bdc06a7l;
      0xc19bf174l; 0xe49b69c1l; 0xefbe4786l; 0x0fc19dc6l; 0x240ca1ccl;
      0x2de92c6fl; 0x4a7484aal; 0x5cb0a9dcl; 0x76f988dal; 0x983e5152l;
      0xa831c66dl; 0xb00327c8l; 0xbf597fc7l; 0xc6e00bf3l; 0xd5a79147l;
      0x06ca6351l; 0x14292967l; 0x27b70a85l; 0x2e1b2138l; 0x4d2c6dfcl;
      0x53380d13l; 0x650a7354l; 0x766a0abbl; 0x81c2c92el; 0x92722c85l;
      0xa2bfe8a1l; 0xa81a664bl; 0xc24b8b70l; 0xc76c51a3l; 0xd192e819l;
      0xd6990624l; 0xf40e3585l; 0x106aa070l; 0x19a4c116l; 0x1e376c08l;
      0x2748774cl; 0x34b0bcb5l; 0x391c0cb3l; 0x4ed8aa4al; 0x5b9cca4fl;
      0x682e6ff3l; 0x748f82eel; 0x78a5636fl; 0x84c87814l; 0x8cc70208l;
      0x90befffal; 0xa4506cebl; 0xbef9a3f7l; 0xc67178f2l;
    |]
  in
  let h =
    [|
      0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
      0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l;
    |]
  in
  let rotr x n =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))
  in
  let len = String.length input in
  let bit_len = Int64.mul (Int64.of_int len) 8L in
  let padded_len = ((len + 9 + 63) / 64) * 64 in
  let msg = Bytes.make padded_len '\x00' in
  Bytes.blit_string input 0 msg 0 len;
  Bytes.set msg len '\x80';
  for i = 0 to 7 do
    Bytes.set msg (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let w = Array.make 64 0l in
  for block = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = block * 64 + i * 4 in
      w.(i) <-
        List.fold_left
          (fun acc j ->
            Int32.logor (Int32.shift_left acc 8)
              (Int32.of_int (Char.code (Bytes.get msg (o + j)))))
          0l [ 0; 1; 2; 3 ]
    done;
    for i = 16 to 63 do
      let s0 =
        Int32.logxor (rotr w.(i - 15) 7)
          (Int32.logxor (rotr w.(i - 15) 18)
             (Int32.shift_right_logical w.(i - 15) 3))
      in
      let s1 =
        Int32.logxor (rotr w.(i - 2) 17)
          (Int32.logxor (rotr w.(i - 2) 19)
             (Int32.shift_right_logical w.(i - 2) 10))
      in
      w.(i) <-
        Int32.add w.(i - 16)
          (Int32.add s0 (Int32.add w.(i - 7) s1))
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 63 do
      let s1 =
        Int32.logxor (rotr !e 6) (Int32.logxor (rotr !e 11) (rotr !e 25))
      in
      let ch =
        Int32.logxor (Int32.logand !e !f)
          (Int32.logand (Int32.lognot !e) !g)
      in
      let temp1 =
        Int32.add !hh
          (Int32.add s1 (Int32.add ch (Int32.add k.(i) w.(i))))
      in
      let s0 =
        Int32.logxor (rotr !a 2) (Int32.logxor (rotr !a 13) (rotr !a 22))
      in
      let maj =
        Int32.logxor (Int32.logand !a !b)
          (Int32.logxor (Int32.logand !a !c) (Int32.logand !b !c))
      in
      let temp2 = Int32.add s0 maj in
      hh := !g;
      g := !f;
      f := !e;
      e := Int32.add !d temp1;
      d := !c;
      c := !b;
      b := !a;
      a := Int32.add temp1 temp2
    done;
    h.(0) <- Int32.add h.(0) !a;
    h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c;
    h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e;
    h.(5) <- Int32.add h.(5) !f;
    h.(6) <- Int32.add h.(6) !g;
    h.(7) <- Int32.add h.(7) !hh
  done;
  let out = Bytes.create 32 in
  Array.iteri
    (fun i word ->
      for j = 0 to 3 do
        Bytes.set out (i * 4 + j)
          (Char.chr
             (Int32.to_int
                (Int32.logand
                   (Int32.shift_right_logical word (24 - 8 * j))
                   0xffl)))
      done)
    h;
  Bytes.to_string out

let sha256_hex input =
  let digest = sha256_bytes input in
  let buf = Buffer.create 64 in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  Buffer.contents buf

(* HMAC-SHA256 (RFC 2104).  Shape follows ococ
   lib/provider_bedrock.ml hmac_sha256 (used by lib/push_crypto.ml);
   reimplemented over the local SHA-256 because CONTRACT.md section 6
   forbids a dune dependency on the ococ main library. *)
let hmac_sha256 ~key message =
  let key =
    if String.length key > 64 then sha256_bytes key else key
  in
  let block pad =
    String.init 64 (fun i ->
        Char.chr
          ((if i < String.length key then Char.code key.[i] else 0)
           lxor pad))
  in
  sha256_bytes (block 0x5c ^ sha256_bytes (block 0x36 ^ message))

(* Base64 STANDARD alphabet with padding (Rust base64 crate
   general_purpose::STANDARD, as used by loader/macos.rs and
   cloud-config cache.rs).  ococ has scattered base64 helpers tied to
   opencode surfaces; none is a standalone engine module, so this is
   new code with the upstream error classes. *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode input =
  let n = String.length input in
  let buf = Buffer.create (((n + 2) / 3) * 4) in
  let rec go i =
    if i < n then begin
      let remaining = n - i in
      let b0 = Char.code input.[i] in
      let b1 = if remaining > 1 then Char.code input.[i + 1] else 0 in
      let b2 = if remaining > 2 then Char.code input.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[b0 lsr 2];
      Buffer.add_char buf base64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if remaining > 1 then
           base64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if remaining > 2 then base64_alphabet.[b2 land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

(* Rust base64 DecodeError Display wording. *)
let base64_decode input =
  let n = String.length input in
  let value_of i c =
    match String.index_opt base64_alphabet c with
    | Some v -> Ok v
    | None ->
        Error (Printf.sprintf "Invalid symbol %d, offset %d." (Char.code c) i)
  in
  if n mod 4 = 1 then Error "Encoded text cannot have a 6-bit remainder."
  else
    let padding =
      if n >= 2 && input.[n - 1] = '=' && input.[n - 2] = '=' then 2
      else if n >= 1 && input.[n - 1] = '=' then 1
      else 0
    in
    if padding > 0 && n mod 4 <> 0 then Error "Invalid padding"
    else
      let body_len = n - padding in
      let rec collect i acc =
        if i >= body_len then Ok (List.rev acc)
        else
          match value_of i input.[i] with
          | Error e -> Error e
          | Ok v -> collect (i + 1) (v :: acc)
      in
      match collect 0 [] with
      | Error e -> Error e
      | Ok values ->
          let arr = Array.of_list values in
          let out_len = (body_len * 6) / 8 in
          let out = Bytes.create out_len in
          let acc = ref 0 and bits = ref 0 and pos = ref 0 in
          Array.iter
            (fun v ->
              acc := (!acc lsl 6) lor v;
              bits := !bits + 6;
              if !bits >= 8 then begin
                bits := !bits - 8;
                Bytes.set out !pos
                  (Char.chr ((!acc lsr !bits) land 0xff));
                incr pos
              end)
            arr;
          Ok (Bytes.to_string out)

let utf8_valid s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      let cont j = j < n && Char.code s.[j] land 0xc0 = 0x80 in
      if c < 0x80 then go (i + 1)
      else if c >= 0xc2 && c <= 0xdf then cont (i + 1) && go (i + 2)
      else if c >= 0xe0 && c <= 0xef then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c >= 0xf0 && c <= 0xf4 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* canonical JSON of a TOML value (keys sorted recursively), matching
   serde_json::to_value + sort_all_objects for fingerprinting *)
let canonical_json value =
  let buf = Buffer.create 256 in
  let escape s =
    Buffer.add_char buf '"';
    String.iter
      (fun c ->
        match c with
        | '"' -> Buffer.add_string buf "\\\""
        | '\\' -> Buffer.add_string buf "\\\\"
        | '\n' -> Buffer.add_string buf "\\n"
        | '\r' -> Buffer.add_string buf "\\r"
        | '\t' -> Buffer.add_string buf "\\t"
        | c when c < '\x20' ->
            Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
        | c -> Buffer.add_char buf c)
      s;
    Buffer.add_char buf '"'
  in
  let rec emit = function
    | T.String s -> escape s
    | T.Integer i -> Buffer.add_string buf (Int64.to_string i)
    | T.Float f ->
        Buffer.add_string buf
          (if Float.is_integer f then Printf.sprintf "%.1f" f
           else Printf.sprintf "%g" f)
    | T.Boolean b -> Buffer.add_string buf (if b then "true" else "false")
    | T.Datetime (s, _) -> escape s
    | T.Array xs ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i x ->
            if i > 0 then Buffer.add_char buf ',';
            emit x)
          xs;
        Buffer.add_char buf ']'
    | T.Table entries ->
        let entries =
          List.sort (fun (a, _) (b, _) -> String.compare a b) entries
        in
        Buffer.add_char buf '{';
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_char buf ',';
            escape k;
            Buffer.add_char buf ':';
            emit v)
          entries;
        Buffer.add_char buf '}'
  in
  emit value;
  Buffer.contents buf

let version_for_toml value = "sha256:" ^ sha256_hex (canonical_json value)

(* ---------- layer entry / stack ---------- *)

type config_layer_entry = {
  name : L.config_layer_source;
  config : T.value;
  version : string;
  disabled_reason : string option;
  raw_toml : string option;
  base_dir : string option;
}

let layer_entry name config =
  {
    name;
    config;
    version = version_for_toml config;
    disabled_reason = None;
    raw_toml = None;
    base_dir = None;
  }

let layer_entry_disabled name config reason =
  { (layer_entry name config) with disabled_reason = Some reason }

let layer_is_disabled entry = entry.disabled_reason <> None

let config_folder entry =
  let parent file =
    match String.rindex_opt file '/' with
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub file 0 i)
    | None -> None
  in
  match entry.name with
  | L.System { file } -> parent file
  | L.User { file; _ } -> parent file
  | L.Project { dot_codex_folder } -> Some dot_codex_folder
  | _ -> None

type loader_overrides = {
  editing_user_config : bool;
  use_memories : bool option;
  packaged_defaults_path : string option;
  default_cwd : string option;
  user_config_path : string option;
  user_config_profile : string option;
  managed_config_path : string option;
  system_config_path : string option;
  system_requirements_path : string option;
  ignore_managed_requirements : bool;
  ignore_login_requirements : bool;
  ignore_user_config : bool;
  ignore_project_config : bool;
  ignore_user_and_project_exec_policy_rules : bool;
}

let default_loader_overrides =
  {
    editing_user_config = false;
    use_memories = None;
    packaged_defaults_path = None;
    default_cwd = None;
    user_config_path = None;
    user_config_profile = None;
    managed_config_path = None;
    system_config_path = None;
    system_requirements_path = None;
    ignore_managed_requirements = false;
    ignore_login_requirements = false;
    ignore_user_config = false;
    ignore_project_config = false;
    ignore_user_and_project_exec_policy_rules = false;
  }

type config_layer_stack = {
  layers : config_layer_entry list; (* low to high precedence *)
  user_config_generation : int64;
}

(* state.rs iterators: layers_* yield enabled layers only,
   all_layers_* include disabled ones. *)
let all_layers_low_to_high stack = stack.layers
let all_layers_high_to_low stack = List.rev stack.layers

let layers_low_to_high stack =
  List.filter (fun entry -> not (layer_is_disabled entry)) stack.layers

let layers_high_to_low stack = List.rev (layers_low_to_high stack)

let effective_config stack =
  List.fold_left
    (fun acc entry ->
      if layer_is_disabled entry then acc
      else Codex_config_merge.merge_toml_values acc entry.config)
    (T.Table []) stack.layers

(* with_session_config (state.rs): insert a SessionFlags layer after
   every layer whose precedence is <= SessionFlags. *)
let with_session_config stack config =
  let session_precedence = L.precedence L.Session_flags in
  let rec insert acc = function
    | [] -> List.rev (layer_entry L.Session_flags config :: acc)
    | entry :: rest when L.precedence entry.name <= session_precedence ->
        insert (entry :: acc) rest
    | rest -> List.rev acc @ (layer_entry L.Session_flags config :: rest)
  in
  { stack with layers = insert [] stack.layers }

(* with_session_section / with_session_mcp_servers (state.rs):
   the highest enabled session layer gains the section, every other
   enabled session layer loses it; with no session layer a new one
   carrying only the section is inserted.  An empty mcp_servers
   table therefore restores inherited servers. *)
let with_session_section stack key value =
  let is_session entry =
    entry.name = L.Session_flags && not (layer_is_disabled entry)
  in
  let session_index =
    List.fold_left
      (fun acc (index, entry) -> if is_session entry then Some index else acc)
      None
      (List.mapi (fun index entry -> (index, entry)) stack.layers)
  in
  match session_index with
  | None -> Ok (with_session_config stack (T.Table [ (key, value) ]))
  | Some session_index ->
      let rec go index acc = function
        | [] -> Ok { stack with layers = List.rev acc }
        | entry :: rest ->
            if not (is_session entry) then go (index + 1) (entry :: acc) rest
            else
              match entry.config with
              | T.Table entries ->
                  let entries =
                    if index = session_index then
                      (key, value)
                      :: List.filter (fun (k, _) -> k <> key) entries
                    else List.filter (fun (k, _) -> k <> key) entries
                  in
                  go (index + 1)
                    (layer_entry L.Session_flags (T.Table entries) :: acc)
                    rest
              | _ -> Error "session config must be a table"
      in
      go 0 [] stack.layers

(* validate_http_headers_helper_grants (mcp_header_helper.rs):
   a non-empty http_headers_helper_env_vars list is a grant that
   only user/administrator layers may make, with URL and absolute
   helper path in the same entry and valid env var names. *)
let validate_http_headers_helper_grants entry =
  match T.get "mcp_servers" entry.config with
  | Some (T.Table servers) ->
      let accepts =
        match entry.name with
        | L.User _ | L.System _ | L.Enterprise_managed _ | L.Mdm _
        | L.Legacy_managed_config_toml_from_file _
        | L.Legacy_managed_config_toml_from_mdm ->
            true
        | L.Packaged_defaults _ | L.Project _ | L.Session_flags -> false
      in
      let rec go = function
        | [] -> Ok ()
        | (name, server) :: rest -> (
            let names =
              match T.get "http_headers_helper_env_vars" server with
              | Some (T.Array []) -> None
              | other -> other
            in
            match names with
            | None -> go rest
            | Some names ->
                let error reason =
                  Error
                    (Printf.sprintf
                       "mcp_servers.%s.http_headers_helper_env_vars %s in %s"
                       name reason
                       (L.format_config_layer_source entry.name
                          L.config_toml_file))
                in
                if not accepts then
                  error "requires user or administrator config"
                else if
                  (match T.get "url" server with
                   | Some (T.String _) -> false
                   | _ -> true)
                  || (match T.get "http_headers_helper" server with
                      | Some (T.String path) ->
                          not (String.starts_with ~prefix:"/" path)
                      | _ -> true)
                then
                  error
                    "requires a URL and an absolute helper path in the \
                     same entry"
                else if
                  match names with
                  | T.Array xs ->
                      not
                        (List.for_all
                           (function
                             | T.String name ->
                                 name <> ""
                                 && not (String.contains name '=')
                                 && not (String.contains name '\x00')
                             | _ -> false)
                           xs)
                  | _ -> true
                then
                  error "must be a list of valid environment variable names"
                else go rest)
      in
      go servers
  | _ -> Ok ()

let with_session_mcp_servers stack servers =
  match with_session_section stack "mcp_servers" servers with
  | Error _ as e -> e
  | Ok updated ->
      let rec validate = function
        | [] -> Ok updated
        | entry :: rest ->
            if layer_is_disabled entry then validate rest
            else
              match validate_http_headers_helper_grants entry with
              | Ok () -> validate rest
              | Error _ as e -> e
      in
      validate updated.layers

(* origins: dotted leaf path -> layer source that last set it.
   Credential-provider leaves under features.network_proxy.credentials
   and profiles.<name>.features.network_proxy.credentials, and
   tui.status_line_provider are retained only when still present in
   the effective config: a higher provider claiming the same env
   source displaces the lower provider during merge, so its origins
   must not survive (state.rs origins_with_include). *)
let origins stack =
  let table = Hashtbl.create 64 in
  let rec record_into table path value source =
    match value with
    | T.Table entries ->
        List.iter
          (fun (k, v) -> record_into table (path @ [ k ]) v source)
          entries
    | T.Array xs ->
        List.iteri
          (fun i v -> record_into table (path @ [ string_of_int i ]) v source)
          xs
    | T.Boolean _ ->
        if path <> [] then (
          Hashtbl.replace table (String.concat "." path) source;
          (* A boolean feature toggle also owns its .enabled leaf
             (state.rs origins attribution). *)
          match path with
          | [ "features"; _ ] ->
              Hashtbl.replace table
                (String.concat "." (path @ [ "enabled" ]))
                source
          | _ -> ())
    | _ ->
        if path <> [] then
          Hashtbl.replace table (String.concat "." path) source
  in
  List.iter
    (fun entry ->
      if not (layer_is_disabled entry) then
        record_into table [] entry.config entry.name)
    stack.layers;
  let provider_paths =
    "features.network_proxy.credentials."
    :: List.concat_map
         (fun entry ->
           match T.get "profiles" entry.config with
           | Some (T.Table profiles) ->
               List.map
                 (fun (name, _) ->
                   "profiles." ^ name
                   ^ ".features.network_proxy.credentials.")
                 profiles
           | _ -> [])
         stack.layers
  in
  let starts_with prefix path =
    String.length path >= String.length prefix
    && String.sub path 0 (String.length prefix) = prefix
  in
  let needs_effective_origin path =
    path = "tui.status_line_provider"
    || starts_with "tui.status_line_provider." path
    || List.exists (fun prefix -> starts_with prefix path) provider_paths
  in
  let any_needs =
    Hashtbl.fold (fun path _ acc -> acc || needs_effective_origin path) table false
  in
  if any_needs then (
    let effective_origins = Hashtbl.create 64 in
    (match List.rev stack.layers with
    | [] -> ()
    | highest :: _ ->
        record_into effective_origins [] (effective_config stack) highest.name);
    let displaced =
      Hashtbl.fold
        (fun path _ acc ->
          if needs_effective_origin path && not (Hashtbl.mem effective_origins path)
          then path :: acc
          else acc)
        table []
    in
    List.iter (Hashtbl.remove table) displaced);
  table

(* ---------- loader constants / trust ---------- *)

let system_config_toml_file_unix = "/etc/codex/config.toml"
let system_requirements_toml_file_unix = "/etc/codex/requirements.toml"
let legacy_managed_config_toml_file_unix = "/etc/codex/managed_config.toml"

let project_local_config_denylist =
  [
    "openai_base_url";
    "chatgpt_base_url";
    "apps_mcp_product_sku";
    "responses_api_metadata";
    "model_provider";
    "model_providers";
    "notify";
    "profile";
    "profiles";
    "experimental_realtime_webrtc_call_base_url";
    "experimental_realtime_ws_base_url";
    "otel";
  ]

type project_trust_decision = {
  trust_level : Codex_config_toml_types.trust_level option;
  trust_key : string;
}

let disabled_reason_for_decision decision ~user_config_file =
  match decision.trust_level with
  | Some Codex_config_toml_types.Trusted -> None
  | Some Codex_config_toml_types.Untrusted ->
      Some
        (Printf.sprintf
           "%s is marked as untrusted in the effective configuration. To \
            load project-local config, hooks, and exec policies, update \
            its trust setting. If that setting is managed by your \
            organization, contact your administrator."
           decision.trust_key)
  | None ->
      Some
        (Printf.sprintf
           "To load project-local config, hooks, and exec policies, add %s \
            as a trusted project in %s."
           decision.trust_key user_config_file)

(* ---------- project root markers ---------- *)

let default_project_root_markers = [ ".git" ]

let project_root_markers_from_config config =
  match T.get "project_root_markers" config with
  | None -> Ok None
  | Some (T.Array entries) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | T.String s :: rest -> go (s :: acc) rest
        | _ -> Error "project_root_markers must be an array of strings"
      in
      go [] entries
  | Some _ -> Error "project_root_markers must be an array of strings"

(* ---------- host name ---------- *)

(* Rust str::trim strips the Unicode White_Space property,
   not just ASCII whitespace (round 51: String.trim kept an
   NBSP / ideographic-space padding in the name).  Strict
   UTF-8 decoding: overlong / surrogate / out-of-range
   sequences are not code points and never trim. *)
let host_name_rust_trim s =
  let n = String.length s in
  let byte i = Char.code s.[i] in
  let cont i = i < n && byte i land 0xc0 = 0x80 in
  let decode i =
    if i >= n then None
    else
      let b0 = byte i in
      if b0 < 0x80 then Some (b0, 1)
      else if b0 >= 0xc2 && b0 <= 0xdf && cont (i + 1) then
        Some (((b0 land 0x1f) lsl 6) lor (byte (i + 1) land 0x3f), 2)
      else if b0 >= 0xe0 && b0 <= 0xef && cont (i + 1) && cont (i + 2)
      then
        let b1 = byte (i + 1) in
        if (b0 = 0xe0 && b1 < 0xa0) || (b0 = 0xed && b1 > 0x9f) then
          None
        else
          Some
            ( ((b0 land 0x0f) lsl 12)
              lor ((b1 land 0x3f) lsl 6)
              lor (byte (i + 2) land 0x3f),
              3 )
      else if
        b0 >= 0xf0 && b0 <= 0xf4 && cont (i + 1) && cont (i + 2)
        && cont (i + 3)
      then
        let b1 = byte (i + 1) in
        if (b0 = 0xf0 && b1 < 0x90) || (b0 = 0xf4 && b1 > 0x8f) then
          None
        else
          Some
            ( ((b0 land 0x07) lsl 18)
              lor ((b1 land 0x3f) lsl 12)
              lor ((byte (i + 2) land 0x3f) lsl 6)
              lor (byte (i + 3) land 0x3f),
              4 )
      else None
  in
  let is_ws cp =
    Codex_config_unicode.property_matches "White_Space" cp
  in
  let start = ref 0 in
  let rec advance () =
    match decode !start with
    | Some (cp, len) when is_ws cp ->
        start := !start + len;
        advance ()
    | _ -> ()
  in
  advance ();
  let stop = ref n in
  let rec retreat () =
    let i = ref (!stop - 1) in
    while !i > !start && byte !i land 0xc0 = 0x80 do
      decr i
    done;
    if !i < !start then ()
    else
      match decode !i with
      | Some (cp, len) when !i + len = !stop && is_ws cp ->
          stop := !i;
          retreat ()
      | _ -> ()
  in
  if !stop > !start then retreat ();
  if !stop <= !start then "" else String.sub s !start (!stop - !start)

let normalize_host_name hostname =
  let trimmed = host_name_rust_trim hostname in
  let rec strip s =
    if s <> "" && s.[String.length s - 1] = '.' then
      strip (String.sub s 0 (String.length s - 1))
    else s
  in
  let normalized = String.lowercase_ascii (strip trimmed) in
  if normalized = "" then None else Some normalized

let os_host_name () =
  try normalize_host_name (Unix.gethostname ()) with _ -> None

(* canonical FQDN via DNS is best-effort upstream; kernel name fallback *)
let host_name = os_host_name

(* ---------- path context ---------- *)

type path_convention = Posix_paths | Windows_paths

type config_path_context = {
  convention : path_convention;
  base_dir : string option;
  user_home_dir : string option;
}

let resolve_config_path context input =
  let is_absolute =
    String.length input > 0
    && (input.[0] = '/'
       || (context.convention = Windows_paths
          && String.length input >= 3
          && input.[1] = ':'
          && (input.[2] = '/' || input.[2] = '\\')))
  in
  if is_absolute then Ok input
  else if
    input = "~"
    || (String.length input > 1 && input.[0] = '~' && input.[1] = '/')
  then
    match context.user_home_dir with
    | Some home ->
        Ok
          (home
          ^ String.sub input 1 (String.length input - 1))
    | None -> Error "home-relative config path requires a home directory"
  else
    match context.base_dir with
    | Some base -> Ok (base ^ "/" ^ input)
    | None -> Error "relative config path requires a base directory"

(* ---------- macOS managed preferences (loader/macos.rs) ---------- *)

let managed_preferences_application_id = "com.openai.codex"
let managed_preferences_config_key = "config_toml_base64"
let managed_preferences_requirements_key = "requirements_toml_base64"

let managed_preferences_requirements_source () =
  Codex_config_requirements.Mdm_managed_preferences
    {
      domain = managed_preferences_application_id;
      key = managed_preferences_requirements_key;
    }

(* CFType value classes relevant to the forced-string check. *)
type managed_preference_value = Preference_string of string | Preference_other

(* load_managed_preference_with: ordinary user defaults must never
   become trusted layers -- only forced values, re-checked after the
   copy because the two CoreFoundation calls are not atomic.  The FFI
   calls are injected; on Linux upstream does not compile macos.rs. *)
let load_managed_preference_with ~key_name ~is_forced ~copy_value =
  if not (is_forced ()) then Ok None
  else
    match copy_value () with
    | None -> Ok None
    | Some value ->
        if not (is_forced ()) then Ok None
        else
          match value with
          | Preference_string s -> Ok (Some s)
          | Preference_other ->
              Error
                (Printf.sprintf
                   "Managed preference %s:%s must be a string"
                   managed_preferences_application_id key_name)

let decode_managed_preferences_base64 encoded =
  match base64_decode encoded with
  | Error e -> Error e
  | Ok bytes ->
      if utf8_valid bytes then Ok bytes
      else Error "invalid utf-8 sequence"

(* parse_managed_requirements_base64 *)
let parse_managed_requirements_base64 encoded =
  decode_managed_preferences_base64 encoded

type managed_admin_config_layer = { config : T.value; raw_toml : string }

(* parse_managed_config_base64 minus the strict/named-source
   diagnostic hook, which the loader supplies via [named_source_error]
   (LayerOptions::named_source_error upstream). *)
let parse_managed_config_base64 ?(named_source_error = fun _ _ _ -> None)
    encoded =
  match decode_managed_preferences_base64 encoded with
  | Error e -> Error e
  | Ok raw_toml -> (
      let source_name =
        managed_preferences_application_id ^ ":"
        ^ managed_preferences_config_key
      in
      match T.parse raw_toml with
      | Error e -> Error e.message
      | Ok (T.Table _ as parsed) -> (
          match named_source_error source_name raw_toml parsed with
          | Some error -> Error error
          | None -> Ok { config = parsed; raw_toml })
      | Ok _ -> Error "managed config root must be a table")

(* load_managed_admin_config_layer / _requirements_layer override arm:
   an explicit base64 override (tests / MDM shim) trims, empty means
   no layer.  The spawn_blocking arm upstream only moves the FFI read
   off the async runtime; wording for its failures: *)
let managed_config_load_task_cancelled = "Managed config load task was cancelled"
let managed_requirements_load_task_cancelled =
  "Managed requirements load task was cancelled"

let failed_to_load_managed_config = "Failed to load managed config"
let failed_to_load_managed_requirements = "Failed to load managed requirements"
let failed_to_synchronize_managed_preferences =
  "Failed to synchronize managed preferences"

let load_managed_admin_config_layer_override ?named_source_error override =
  match override with
  | None -> Ok None
  | Some encoded ->
      let trimmed = String.trim encoded in
      if trimmed = "" then Ok None
      else
        match
          parse_managed_config_base64 ?named_source_error trimmed
        with
        | Ok layer -> Ok (Some layer)
        | Error e -> Error e

(* [codex_home] is the layer base_dir: relative path requirements
   in the MDM layer resolve against it (managed_preferences_
   requirements_resolve_paths_against_codex_home). *)
let load_managed_admin_requirements_layer_override ?codex_home override =
  match override with
  | None -> Ok None
  | Some encoded ->
      let trimmed = String.trim encoded in
      if trimmed = "" then Ok None
      else
        match parse_managed_requirements_base64 trimmed with
        | Ok contents ->
            Ok
              (Some
                 {
                   Codex_config_requirements.source =
                     managed_preferences_requirements_source ();
                   contents;
                   base_dir = codex_home;
                 })
        | Error e -> Error e

(* has_managed_preferences over injected preference reads *)
let has_managed_preferences ~load_preference =
  match load_preference managed_preferences_config_key with
  | Error e -> Error e
  | Ok (Some _) -> Ok true
  | Ok None -> (
      match load_preference managed_preferences_requirements_key with
      | Error e -> Error e
      | Ok value -> Ok (value <> None))

(* ---------- Windows system namespace (loader/windows.rs) ---------- *)

let default_program_data_dir_windows = "C:\\ProgramData"
let windows_policies_registry_key = "SOFTWARE\\Policies\\OpenAI\\Codex"
let windows_requirements_path_value_name = "RequirementsPath"

(* windows_codex_system_dir: ProgramData known folder, default on
   failure, then OpenAI\Codex. *)
let windows_codex_system_dir program_data =
  let program_data =
    match program_data with
    | Some dir -> dir
    | None -> default_program_data_dir_windows
  in
  program_data ^ "\\OpenAI\\Codex"

type windows_system_config_namespace_probe =
  | Probe_missing
  | Probe_expected
  | Probe_unexpected_type
  | Probe_unexpected_owner
  | Probe_standard_user_mutation_acl
  | Probe_check_error

(* probe_directory with the windows-sandbox owner/ACL checks injected
   as (is_dir, trusted_owner, mutation_allow) results. *)
let probe_windows_directory ~is_dir ~trusted_owner ~mutation_allow =
  if not is_dir then Probe_unexpected_type
  else
    match trusted_owner with
    | Error () -> Probe_check_error
    | Ok false -> Probe_unexpected_owner
    | Ok true -> (
        match mutation_allow with
        | Error () -> Probe_check_error
        | Ok false -> Probe_expected
        | Ok true -> Probe_standard_user_mutation_acl)

(* probe_windows_system_config_namespace decision order: system file
   presence, then parent (OpenAI) directory, then Codex directory.
   [try_exists] results mirror Rust io::Result<bool> per file. *)
let probe_windows_system_config_namespace ~config_toml_exists
    ~requirements_toml_exists ~parent_probe ~codex_probe =
  let has_system_file =
    match (config_toml_exists, requirements_toml_exists) with
    | Ok true, _ | _, Ok true -> Some true
    | Ok false, Ok false -> Some false
    | _ -> None
  in
  match has_system_file with
  | None -> Probe_check_error
  | Some false -> Probe_missing
  | Some true -> (
      match parent_probe with
      | None -> Probe_check_error
      | Some result when result <> Probe_expected -> result
      | Some _ -> codex_probe)

(* ---------- codex_home_symlink.rs ---------- *)

(* allowed_symlinked_codex_home: opt-in comes only from the first
   enabled plain user layer (profile = None) low-to-high; a missing
   or non-bool key there ends the lookup even if a later layer sets
   it.  The CODEX_HOME alias goes through
   AbsolutePathBuf::from_absolute_path (round 52: the old version
   required a leading '/' and returned the raw spelling, so a
   relative, "~"-prefixed or unnormalized alias that canonicalizes
   to the resolved home was dropped or kept unnormalized):
   "~"/"~/..." expands against the home directory, a relative path
   absolutizes against the cwd, and "." / ".." / duplicate and
   trailing separators normalize away before canonicalize compares
   against the already-resolved home.  Env/cwd/home/canonicalize
   are injected facts; the Windows drive/UNC arms stay platform
   capture behind the supplied-facts path modules. *)
let symlink_alias_normalize path =
  let segments =
    List.fold_left
      (fun acc segment ->
        match segment with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | segment -> segment :: acc)
      [] (String.split_on_char '/' path)
  in
  "/" ^ String.concat "/" (List.rev segments)

let symlink_alias_from_absolute_path ~cwd ~home_dir path =
  let expanded =
    match home_dir with
    | Some home when path = "~" -> home
    | Some home
      when String.length path >= 2 && path.[0] = '~' && path.[1] = '/' ->
        let rest = String.sub path 2 (String.length path - 2) in
        let rec strip i =
          if i < String.length rest && rest.[i] = '/' then strip (i + 1)
          else String.sub rest i (String.length rest - i)
        in
        let rest = strip 0 in
        if rest = "" then home else home ^ "/" ^ rest
    | _ -> path
  in
  if expanded <> "" && expanded.[0] = '/' then
    Some (symlink_alias_normalize expanded)
  else
    match cwd with
    | Some cwd -> Some (symlink_alias_normalize (cwd ^ "/" ^ expanded))
    | None -> None

let allowed_symlinked_codex_home_with_facts ~stack ~codex_home
    ~env_codex_home ~cwd ~home_dir ~canonicalize =
  let user_layer =
    List.find_opt
      (fun entry ->
        match entry.name with
        | L.User { profile = None; _ } -> true
        | _ -> false)
      (layers_low_to_high stack)
  in
  match user_layer with
  | None -> None
  | Some entry -> (
      match T.get "allow_symlinked_codex_home" entry.config with
      | Some (T.Boolean true) ->
          let alias =
            match env_codex_home with
            | Some path when path <> "" -> (
                match
                  symlink_alias_from_absolute_path ~cwd ~home_dir path
                with
                | Some alias when canonicalize alias = Some codex_home ->
                    Some alias
                | _ -> None)
            | _ -> None
          in
          Some (Option.value alias ~default:codex_home)
      | _ -> None)

let allowed_symlinked_codex_home_with ~stack ~codex_home ~env_codex_home
    ~canonicalize =
  allowed_symlinked_codex_home_with_facts ~stack ~codex_home
    ~env_codex_home
    ~cwd:(try Some (Sys.getcwd ()) with _ -> None)
    ~home_dir:
      (match Sys.getenv_opt "HOME" with
      | Some "" -> None
      | home -> home)
    ~canonicalize

let allowed_symlinked_codex_home ~stack ~codex_home =
  allowed_symlinked_codex_home_with ~stack ~codex_home
    ~env_codex_home:(Sys.getenv_opt "CODEX_HOME")
    ~canonicalize:(fun path ->
      try Some (Unix.realpath path) with _ -> None)
