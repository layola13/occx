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
     loader/{local,layer_io,project_discovery,application,macos,
     windows,managed_requirements,test_support}.rs shapes in surface
     inventory; macOS MDM / Windows namespace probing are platform
     STUBs on Linux (registered below).
   - codex_home_symlink (macOS only upstream): config/src/codex_home_symlink.rs

   Reuse note: ococ lib/platform.ml hostname/path helpers carry
   opencode XDG semantics; only the gethostname approach is followed.
   SHA-256 is implemented here (no ococ crypto dependency in this
   library; sqrequest crypto is a separate binary). *)

module T = Codex_toml
module L = Codex_config_layer

(* ---------- SHA-256 (FIPS 180-4) ---------- *)

let sha256_hex input =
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
  Array.to_list h
  |> List.map (Printf.sprintf "%08lx")
  |> String.concat ""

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

let layers_low_to_high stack = stack.layers
let layers_high_to_low stack = List.rev stack.layers

let effective_config stack =
  List.fold_left
    (fun acc entry ->
      if layer_is_disabled entry then acc
      else Codex_config_merge.merge_toml_values acc entry.config)
    (T.Table []) stack.layers

(* origins: dotted leaf path -> layer source that last set it *)
let origins stack =
  let table = Hashtbl.create 64 in
  let rec record path value source =
    match value with
    | T.Table entries ->
        List.iter
          (fun (k, v) -> record (path @ [ k ]) v source)
          entries
    | T.Array xs ->
        List.iteri
          (fun i v -> record (path @ [ string_of_int i ]) v source)
          xs
    | _ ->
        if path <> [] then
          Hashtbl.replace table (String.concat "." path) source
  in
  List.iter
    (fun entry ->
      if not (layer_is_disabled entry) then record [] entry.config entry.name)
    stack.layers;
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
  trust_level : Codex_config_types.trust_level option;
  trust_key : string;
}

let disabled_reason_for_decision decision ~user_config_file =
  match decision.trust_level with
  | Some Codex_config_types.Trusted -> None
  | Some Codex_config_types.Untrusted ->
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

let normalize_host_name hostname =
  let trimmed = String.trim hostname in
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

(* STUB: macOS managed preferences (loader/macos.rs), Windows system
   config namespace probe (loader/windows.rs) and macOS
   codex_home_symlink.rs are platform-gated upstream and inert on
   Linux; registered here so the checklist accounts for them. *)
let platform_stub_reason =
  "STUB: loader/macos.rs + loader/windows.rs + codex_home_symlink.rs \
   platform-gated, inert on Linux"
