(* Typed BrowserUseRequirementsToml / ComputerUseRequirementsToml
   (config/src/browser_computer_use_requirements.rs, round 61).

   The requirements variants previously had only field-name lists
   plus the raw-table is_empty approximation in
   codex_config_requirements_typed_surface; the config.toml
   variants (browser_use.rs / computer_use.rs) were typed in
   round 56.  None of these structs carries deny_unknown_fields
   except RequestHeaderToml, so serde ignores unknown keys
   (repeated and ill-typed included), reports the first
   present-field error in document order, rejects a duplicated
   known field before decoding its second value, and only then
   reports a missing required field (request header name/value,
   windows exe publisher/product/access) in declaration order.
   Origins / bundle_ids / aumids are BTreeMaps, so decoded
   entries are key-sorted with an exact-duplicate key keeping
   the last value after decoding every sighting.  Only
   AllowDenyRequirementToml derives Serialize upstream, so
   there is no encode arm; Debug is the derived spelling, with
   RequestHeaderToml's hand-written redacted value.

   Reuse note: ococ has no browser/computer-use requirements
   surface (registration only, no linking). *)

module T = Codex_toml
module Ext = Codex_config_extensions

let ( let* ) = Result.bind

type allow_deny = Ext.allow_deny = Allow | Deny

type access_approval_lifetime = Turn | Thread

let access_approval_lifetime_of_string = function
  | "turn" -> Some Turn
  | "thread" -> Some Thread
  | _ -> None

let access_approval_lifetime_debug = function
  | Turn -> "Turn"
  | Thread -> "Thread"

let decode_access_approval_lifetime = function
  (* derive enum: a TOML datetime deserializes as its string
     spelling (round 84) *)
  | T.String s | T.Datetime (s, _) -> (
      match access_approval_lifetime_of_string s with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf
               "unknown variant `%s`, expected `turn` or `thread`" s))
  | v ->
      Ext.bc_invalid v "enum BrowserUseAccessApprovalLifetimeToml"

type browser_origin_policy_requirements = {
  access : allow_deny option;
  downloads : allow_deny option;
  uploads : allow_deny option;
  full_cdp_access : allow_deny option;
  auto_review : allow_deny option;
  persistent_approval : bool option;
  access_approval_lifetime : access_approval_lifetime option;
}

let default_browser_origin_policy_requirements =
  {
    access = None;
    downloads = None;
    uploads = None;
    full_cdp_access = None;
    auto_review = None;
    persistent_approval = None;
    access_approval_lifetime = None;
  }

let browser_origin_policy_requirements_is_empty p =
  p.access = None && p.downloads = None && p.uploads = None
  && p.full_cdp_access = None && p.auto_review = None
  && p.persistent_approval = None
  && p.access_approval_lifetime = None

type request_header = { name : string; value : string }

type browser_extension_requirements = {
  request_headers : request_header list option;
}

type browser_use_requirements = {
  extension : browser_extension_requirements option;
  allow_webmcp : bool option;
  bypass_network_sandbox_policy : bool option;
  allow_history_access : bool option;
  disable_auto_review : bool option;
  allow_global_persistent_approval : bool option;
  default_origin_policy : browser_origin_policy_requirements option;
  origins : (string * browser_origin_policy_requirements) list option;
}

let default_browser_use_requirements =
  {
    extension = None;
    allow_webmcp = None;
    bypass_network_sandbox_policy = None;
    allow_history_access = None;
    disable_auto_review = None;
    allow_global_persistent_approval = None;
    default_origin_policy = None;
    origins = None;
  }

(* BrowserUseRequirementsToml::is_empty: a present extension
   without request_headers, a present all-None default policy
   and present origins whose policies are all empty still
   count as empty; any present scalar (false included) or a
   present request_headers list (empty included) does not. *)
let browser_use_requirements_is_empty r =
  (match r.extension with
   | None -> true
   | Some extension -> extension.request_headers = None)
  && r.allow_webmcp = None
  && r.bypass_network_sandbox_policy = None
  && r.allow_history_access = None
  && r.disable_auto_review = None
  && r.allow_global_persistent_approval = None
  && (match r.default_origin_policy with
      | None -> true
      | Some policy -> browser_origin_policy_requirements_is_empty policy)
  && match r.origins with
     | None -> true
     | Some origins ->
         List.for_all
           (fun (_, policy) ->
             browser_origin_policy_requirements_is_empty policy)
           origins

type computer_use_macos_requirements = {
  bundle_ids : (string * allow_deny) list option;
}

type computer_use_windows_exe_requirement = {
  publisher_name : string;
  product_name : string;
  binary_name : string option;
  exe_access : allow_deny;
}

type computer_use_windows_requirements = {
  aumids : (string * allow_deny) list option;
  exes : computer_use_windows_exe_requirement list option;
}

type computer_use_requirements = {
  allow_locked_computer_use : bool option;
  allow_persistent_approval : bool option;
  default_app_access : allow_deny option;
  macos : computer_use_macos_requirements option;
  windows : computer_use_windows_requirements option;
}

let default_computer_use_requirements =
  {
    allow_locked_computer_use = None;
    allow_persistent_approval = None;
    default_app_access = None;
    macos = None;
    windows = None;
  }

(* ComputerUseRequirementsToml::is_empty: present-but-empty
   bundle_ids / aumids maps and exes list still count as
   empty; any present scalar (false / deny included) does not. *)
let computer_use_requirements_is_empty r =
  r.allow_locked_computer_use = None
  && r.allow_persistent_approval = None
  && r.default_app_access = None
  && (match r.macos with
      | None -> true
      | Some macos -> (
          match macos.bundle_ids with None -> true | Some [] -> true
          | Some _ -> false))
  && match r.windows with
     | None -> true
     | Some windows ->
         (match windows.aumids with
          | None -> true
          | Some [] -> true
          | Some _ -> false)
         && match windows.exes with
            | None -> true
            | Some [] -> true
            | Some _ -> false

(* ---------- decode ---------- *)

let opt_field decode set =
  fun acc v ->
    let* decoded = Ext.bc_opt decode v in
    Ok (set acc decoded)

let allow_deny_field set = opt_field Ext.bc_allow_deny set
let bool_field set = opt_field Ext.bc_bool set

let decode_browser_origin_policy_requirements value =
  Ext.bc_struct "BrowserUseOriginPolicyToml"
    [
      ("access", allow_deny_field (fun a v -> { a with access = v }));
      ("downloads", allow_deny_field (fun a v -> { a with downloads = v }));
      ("uploads", allow_deny_field (fun a v -> { a with uploads = v }));
      ( "full_cdp_access",
        allow_deny_field (fun a v -> { a with full_cdp_access = v }) );
      ("auto_review", allow_deny_field (fun a v -> { a with auto_review = v }));
      ( "persistent_approval",
        bool_field (fun a v -> { a with persistent_approval = v }) );
      ( "access_approval_lifetime",
        opt_field decode_access_approval_lifetime
          (fun a v -> { a with access_approval_lifetime = v }) );
    ]
    default_browser_origin_policy_requirements value

(* RequestHeaderToml is the one deny_unknown_fields struct in
   the file: an unknown key errors at its sighting, in
   document order against ill-typed known fields. *)
let decode_request_header value =
  let* name, header_value =
    Ext.app_struct "RequestHeaderToml"
      [
        ( "name",
          fun (_n, v) raw ->
            let* decoded = Ext.bc_opt Ext.bc_string raw in
            Ok (decoded, v) );
        ( "value",
          fun (n, _v) raw ->
            let* decoded = Ext.bc_opt Ext.bc_string raw in
            Ok (n, decoded) );
      ]
      (None, None) value
  in
  match (name, header_value) with
  | None, _ -> Error "missing field `name`"
  | _, None -> Error "missing field `value`"
  | Some name, Some value -> Ok { name; value }

let decode_list decode = function
  | T.Array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* decoded = decode item in
            go (decoded :: acc) rest
      in
      go [] items
  | v -> Ext.bc_invalid v "a sequence"

let decode_browser_extension_requirements value =
  Ext.bc_struct "BrowserUseExtensionRequirementsToml"
    [
      ( "request_headers",
        opt_field (decode_list decode_request_header)
          (fun _acc v -> { request_headers = v }) );
    ]
    { request_headers = None } value

let decode_origin_policy_map = function
  | T.Table entries ->
      let rec go acc = function
        | [] ->
            Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) acc)
        | (origin, policy) :: rest ->
            let* policy = decode_browser_origin_policy_requirements policy in
            go
              ((origin, policy)
              :: List.filter (fun (k, _) -> k <> origin) acc)
              rest
      in
      go [] entries
  | v -> Ext.bc_invalid v "a map"

let decode_browser_use_requirements value =
  Ext.bc_struct "BrowserUseRequirementsToml"
    [
      ( "extension",
        opt_field decode_browser_extension_requirements
          (fun a v -> { a with extension = v }) );
      ("allow_webmcp", bool_field (fun a v -> { a with allow_webmcp = v }));
      ( "bypass_network_sandbox_policy",
        bool_field (fun a v -> { a with bypass_network_sandbox_policy = v })
      );
      ( "allow_history_access",
        bool_field (fun a v -> { a with allow_history_access = v }) );
      ( "disable_auto_review",
        bool_field (fun a v -> { a with disable_auto_review = v }) );
      ( "allow_global_persistent_approval",
        bool_field (fun a v -> { a with allow_global_persistent_approval = v })
      );
      ( "default_origin_policy",
        opt_field decode_browser_origin_policy_requirements
          (fun a v -> { a with default_origin_policy = v }) );
      ( "origins",
        opt_field decode_origin_policy_map (fun a v -> { a with origins = v })
      );
    ]
    default_browser_use_requirements value

let decode_computer_use_windows_exe_requirement value =
  let* publisher_name, product_name, binary_name, exe_access =
    Ext.bc_struct "ComputerUseWindowsExeRequirementToml"
      [
        ( "publisher_name",
          fun (_p, q, b, a) v ->
            let* decoded = Ext.bc_opt Ext.bc_string v in
            Ok (decoded, q, b, a) );
        ( "product_name",
          fun (p, _q, b, a) v ->
            let* decoded = Ext.bc_opt Ext.bc_string v in
            Ok (p, decoded, b, a) );
        ( "binary_name",
          fun (p, q, _b, a) v ->
            let* decoded = Ext.bc_opt Ext.bc_string v in
            Ok (p, q, decoded, a) );
        ( "access",
          fun (p, q, b, _a) v ->
            let* decoded = Ext.bc_opt Ext.bc_allow_deny v in
            Ok (p, q, b, decoded) );
      ]
      (None, None, None, None) value
  in
  match (publisher_name, product_name, exe_access) with
  | None, _, _ -> Error "missing field `publisher_name`"
  | _, None, _ -> Error "missing field `product_name`"
  | _, _, None -> Error "missing field `access`"
  | Some publisher_name, Some product_name, Some exe_access ->
      Ok { publisher_name; product_name; binary_name; exe_access }

let decode_computer_use_requirements value =
  Ext.bc_struct "ComputerUseRequirementsToml"
    [
      ( "allow_locked_computer_use",
        bool_field (fun a v -> { a with allow_locked_computer_use = v }) );
      ( "allow_persistent_approval",
        bool_field (fun a v -> { a with allow_persistent_approval = v }) );
      ( "default_app_access",
        allow_deny_field (fun a v -> { a with default_app_access = v }) );
      ( "macos",
        opt_field
          (Ext.bc_struct "ComputerUseMacosRequirementsToml"
             [
               ( "bundle_ids",
                 opt_field Ext.bc_allow_deny_map
                   (fun _acc v -> { bundle_ids = v }) );
             ]
             { bundle_ids = None })
          (fun a v -> { a with macos = v }) );
      ( "windows",
        opt_field
          (Ext.bc_struct "ComputerUseWindowsRequirementsToml"
             [
               ( "aumids",
                 opt_field Ext.bc_allow_deny_map
                   (fun a v -> { a with aumids = v }) );
               ( "exes",
                 opt_field
                   (decode_list decode_computer_use_windows_exe_requirement)
                   (fun a v -> { a with exes = v }) );
             ]
             { aumids = None; exes = None })
          (fun a v -> { a with windows = v }) );
    ]
    default_computer_use_requirements value

(* ---------- Debug (derived spellings) ---------- *)

let debug_opt = Ext.bc_debug_opt

let debug_browser_origin_policy_requirements
    (p : browser_origin_policy_requirements) =
  Printf.sprintf
    "BrowserUseOriginPolicyToml { access: %s, downloads: %s, uploads: \
     %s, full_cdp_access: %s, auto_review: %s, persistent_approval: \
     %s, access_approval_lifetime: %s }"
    (debug_opt Ext.allow_deny_debug p.access)
    (debug_opt Ext.allow_deny_debug p.downloads)
    (debug_opt Ext.allow_deny_debug p.uploads)
    (debug_opt Ext.allow_deny_debug p.full_cdp_access)
    (debug_opt Ext.allow_deny_debug p.auto_review)
    (debug_opt string_of_bool p.persistent_approval)
    (debug_opt access_approval_lifetime_debug p.access_approval_lifetime)

(* Hand-written upstream Debug: the value is always redacted. *)
let debug_request_header (h : request_header) =
  Printf.sprintf "RequestHeaderToml { name: %s, value: \"[REDACTED]\" }"
    (T.rust_debug_string h.name)

let debug_browser_use_requirements (r : browser_use_requirements) =
  Printf.sprintf
    "BrowserUseRequirementsToml { extension: %s, allow_webmcp: %s, \
     bypass_network_sandbox_policy: %s, allow_history_access: %s, \
     disable_auto_review: %s, allow_global_persistent_approval: %s, \
     default_origin_policy: %s, origins: %s }"
    (debug_opt
       (fun (e : browser_extension_requirements) ->
         Printf.sprintf
           "BrowserUseExtensionRequirementsToml { request_headers: %s }"
           (debug_opt
              (fun headers ->
                "["
                ^ String.concat ", " (List.map debug_request_header headers)
                ^ "]")
              e.request_headers))
       r.extension)
    (debug_opt string_of_bool r.allow_webmcp)
    (debug_opt string_of_bool r.bypass_network_sandbox_policy)
    (debug_opt string_of_bool r.allow_history_access)
    (debug_opt string_of_bool r.disable_auto_review)
    (debug_opt string_of_bool r.allow_global_persistent_approval)
    (debug_opt debug_browser_origin_policy_requirements
       r.default_origin_policy)
    (debug_opt
       (fun origins ->
         "{"
         ^ String.concat ", "
             (List.map
                (fun (origin, policy) ->
                  T.rust_debug_string origin ^ ": "
                  ^ debug_browser_origin_policy_requirements policy)
                (Ext.bc_sorted origins))
         ^ "}")
       r.origins)

let debug_allow_deny_map entries =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (k, v) -> T.rust_debug_string k ^ ": " ^ Ext.allow_deny_debug v)
         (Ext.bc_sorted entries))
  ^ "}"

let debug_computer_use_windows_exe_requirement
    (e : computer_use_windows_exe_requirement) =
  Printf.sprintf
    "ComputerUseWindowsExeRequirementToml { publisher_name: %s, \
     product_name: %s, binary_name: %s, access: %s }"
    (T.rust_debug_string e.publisher_name)
    (T.rust_debug_string e.product_name)
    (debug_opt T.rust_debug_string e.binary_name)
    (Ext.allow_deny_debug e.exe_access)

let debug_computer_use_requirements (r : computer_use_requirements) =
  Printf.sprintf
    "ComputerUseRequirementsToml { allow_locked_computer_use: %s, \
     allow_persistent_approval: %s, default_app_access: %s, macos: \
     %s, windows: %s }"
    (debug_opt string_of_bool r.allow_locked_computer_use)
    (debug_opt string_of_bool r.allow_persistent_approval)
    (debug_opt Ext.allow_deny_debug r.default_app_access)
    (debug_opt
       (fun (m : computer_use_macos_requirements) ->
         Printf.sprintf "ComputerUseMacosRequirementsToml { bundle_ids: %s }"
           (debug_opt debug_allow_deny_map m.bundle_ids))
       r.macos)
    (debug_opt
       (fun (w : computer_use_windows_requirements) ->
         Printf.sprintf
           "ComputerUseWindowsRequirementsToml { aumids: %s, exes: %s }"
           (debug_opt debug_allow_deny_map w.aumids)
           (debug_opt
              (fun exes ->
                "["
                ^ String.concat ", "
                    (List.map debug_computer_use_windows_exe_requirement exes)
                ^ "]")
              w.exes))
       r.windows)
