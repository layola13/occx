(* Completeness deepening round 55 (2026-12-25): install-context
   + codex-home/home-dir + build-info/environment-id execution
  本体, semantic 1:1 at 52baeae.  Earlier rounds transcribed
   these surfaces as shaping over supplied verdicts
   (Codex_voice_host_install_context section 8,
   Codex_remote_client_home sections 7-9); this module executes
   install-context/src/lib.rs whole (env-override precedence,
   OnceLock current(), package-layout discovery incl. the
   Windows root layout and the MacOS bundle arm, standalone /
   Brew / Other method ladder, executable stamp, package
   manifest strict serde, rg / bundled-resource /
   code-mode-host resolution), codex-home instructions/mod.rs
   whole (candidate walk over metadata/read outcomes, lossy
   UTF-8, Unicode trim, last-good retention and once-per-active
   warnings), utils/home-dir find_codex_home (non-UTF8 env is
   unset, empty env is unset, metadata/canonicalize error kinds
   and wordings, default ~/.codex absolutized), build-info
   lib.rs whole (OnceLock get/initialize first-wins, resolve,
   from_version, display/display_version, serde shape and
   strict decode, build_id) and environment-id plus the
   model-facing environment ID spelling (padded groups of
   three, case-insensitive prefix, exact digit width).
   Filesystem, environment and clock primitives are injected
   records with upstream ordering; no credential values appear.
   Overlap registered only: shaping from the two modules above
   and semver from Codex_local_providers_websocket; nothing
   replaced.  DEMO web_search/default tool supply and the
   permissions bridge are untouched.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module V = Codex_voice_host_install_context
module H = Codex_remote_client_home
module L = Codex_local_providers_websocket

let registry =
  [
    "install env override precedence vite pnpm npm bun";
    "install env override empty value still present";
    "install current once lock first resolution wins";
    "install from exe override keeps layout and stamp";
    "install from exe no exe other no layout no stamp";
    "install layout canonicalize failure none";
    "install layout bin dir package metadata required";
    "install layout resources path dirs only when existing";
    "install layout exe in resources sibling bin";
    "install layout macos bundle contents name checks";
    "install layout windows root layout version entrypoint";
    "install layout windows root mismatch falls through";
    "install layout unknown exe dir none";
    "install standalone package dir under releases root";
    "install standalone legacy exe parent under releases";
    "install standalone outside releases none";
    "install standalone resources only when dir exists";
    "install standalone platform windows unix";
    "install brew macos homebrew prefixes componentwise";
    "install brew non macos other";
    "install stamp len mtime match mismatch unavailable";
    "install manifest read parse failure none";
    "install manifest duplicate version rejected unknown kept";
    "install manifest version strict semver build retained";
    "install rg package path dir first";
    "install rg standalone resources second";
    "install rg bare default windows exe suffix";
    "install bundled resource package then standalone";
    "install bundled resource absolute name replaces base";
    "install code mode bundled resource preferred";
    "install code mode beside bin release exe dir";
    "install code mode fallback exe parent unconditional";
    "install code mode no exe bare name";
    "install path parent root none bare empty";
    "install path starts with root and component boundary";
    "home instructions override before default";
    "home instructions not file notfound silent skip";
    "home instructions metadata error warns continues";
    "home instructions read error warns continues";
    "home instructions read notfound silent skip";
    "home instructions lossy utf8 replacement";
    "home instructions unicode trim empty falls through";
    "home instructions first nonempty source path";
    "home state warnings only retains last good";
    "home state confirmed absence clears last good";
    "home state warnings once while active again after";
    "home state duplicate warnings reported once";
    "home dir env missing notfound wording";
    "home dir env metadata error kind preserved";
    "home dir env file invalid input wording";
    "home dir env canonicalize error kind wording";
    "home dir env empty or nonutf8 uses default";
    "home dir default home missing notfound";
    "home dir default relative home absolutized normalized";
    "build get initialize once lock first wins";
    "build resolve manifest version else zero target kept";
    "build from version parsed unknown commit";
    "build from version zero keeps whole string";
    "build from version unparsable zero commit string";
    "build display version dev source release";
    "build display source commit else bare version";
    "build serde encode target skipped when none";
    "build serde decode strict duplicates types defaults";
    "build id forty hex target sha256 lowercase";
    "build id rejects short nonhex empty target";
    "environment pair registered model prefix";
    "environment model id padded groups of three";
    "environment model id parse case width overflow";
    "semver prerelease build identifier validation";
  ]

let registry_count = List.length registry

(* ---------- path execution (Path semantics, unix spelling) ---------- *)

let path_parent path =
  let n = ref (String.length path) in
  while !n > 1 && path.[!n - 1] = '/' do
    decr n
  done;
  let path = String.sub path 0 !n in
  if path = "/" || path = "" then None
  else
    match String.rindex_opt path '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)

let path_file_name path =
  let n = ref (String.length path) in
  while !n > 1 && path.[!n - 1] = '/' do
    decr n
  done;
  let path = String.sub path 0 !n in
  match String.rindex_opt path '/' with
  | None -> if path = "" then None else Some path
  | Some i ->
      let name = String.sub path (i + 1) (String.length path - i - 1) in
      if name = "" then None else Some name

let path_join dir name =
  if name <> "" && name.[0] = '/' then name
  else if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

let path_starts_with ~prefix path =
  if prefix = "/" then path <> "" && path.[0] = '/'
  else
    U.starts_with ~prefix path
    && (String.length path = String.length prefix
       || path.[String.length prefix] = '/')

let absolutize ~cwd path =
  let joined =
    if path <> "" && path.[0] = '/' then path else cwd ^ "/" ^ path
  in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | part -> part :: acc)
      [] (String.split_on_char '/' joined)
  in
  "/" ^ String.concat "/" (List.rev parts)

(* ---------- install-context execution ---------- *)

type fs = {
  canonicalize : string -> string option;
  is_dir : string -> bool;
  is_file : string -> bool;
  read_file : string -> string option;
  stamp : string -> (int64 * int) option;
}

type layout = {
  package_dir : string;
  bin_dir : string;
  resources_dir : string option;
  path_dir : string option;
}

type method_ =
  | Standalone of string * string option * [ `Unix | `Windows ]
  | Npm
  | Bun
  | Pnpm
  | Vite_plus
  | Brew
  | Other

type context = {
  method_ : method_;
  layout : layout option;
  executable_stamp : (int64 * int) option;
}

let bin_dirname = "bin"
let package_metadata_filename = "codex-package.json"
let path_dirname = "codex-path"
let releases_dirname = "releases"
let resources_dirname = "codex-resources"
let standalone_packages_dirname = "standalone"

let code_mode_host_name windows =
  if windows then "codex-code-mode-host.exe" else "codex-code-mode-host"

let default_rg_command windows = if windows then "rg.exe" else "rg"

let method_override_of_env ~vite_plus ~pnpm ~npm ~bun =
  if vite_plus then Some Vite_plus
  else if pnpm then Some Pnpm
  else if npm then Some Npm
  else if bun then Some Bun
  else None

let layout_from_bin_dir fs bin_dir =
  if not (fs.is_dir bin_dir) then None
  else
    match path_parent bin_dir with
    | None -> None
    | Some package_dir ->
        if not (fs.is_file (path_join package_dir package_metadata_filename))
        then None
        else
          let existing name =
            let dir = path_join package_dir name in
            if fs.is_dir dir then Some dir else None
          in
          Some
            { package_dir;
              bin_dir;
              resources_dir = existing resources_dirname;
              path_dir = existing path_dirname }

let layout_from_exe fs ~windows exe_path =
  match fs.canonicalize exe_path with
  | None -> None
  | Some canonical_exe -> (
      match path_parent canonical_exe with
      | None -> None
      | Some exe_dir ->
          let windows_root =
            if not windows then None
            else
              match
                fs.read_file (path_join exe_dir package_metadata_filename)
              with
              | None -> None
              | Some contents -> (
                  match J.of_string contents with
                  | Error _ -> None
                  | Ok json ->
                      if
                        J.get "layoutVersion" json = Some (J.Num "1")
                        && J.get_string "entrypoint" json
                           = path_file_name canonical_exe
                      then
                        let existing name =
                          let dir = path_join exe_dir name in
                          if fs.is_dir dir then Some dir else None
                        in
                        Some
                          { package_dir = exe_dir;
                            bin_dir = exe_dir;
                            resources_dir = existing resources_dirname;
                            path_dir = existing path_dirname }
                      else None)
          in
          match windows_root with
          | Some _ as layout -> layout
          | None -> (
              match path_file_name exe_dir with
              | Some name when name = bin_dirname ->
                  layout_from_bin_dir fs exe_dir
              | Some name when name = resources_dirname -> (
                  match path_parent exe_dir with
                  | None -> None
                  | Some package_dir ->
                      layout_from_bin_dir fs (path_join package_dir bin_dirname))
              | Some "MacOS" -> (
                  match path_parent exe_dir with
                  | None -> None
                  | Some contents -> (
                      match path_parent contents with
                      | None -> None
                      | Some bundle ->
                          if
                            path_file_name contents <> Some "Contents"
                            || path_file_name bundle <> Some "CodexCLI.app"
                          then None
                          else
                            match path_parent bundle with
                            | None -> None
                            | Some outer ->
                                layout_from_bin_dir fs
                                  (path_join outer bin_dirname)))
              | _ -> None))

let standalone_method fs ~windows ~exe_path ~codex_home ~layout =
  match codex_home with
  | None -> None
  | Some home -> (
      match fs.canonicalize home with
      | None -> None
      | Some canonical_home -> (
          let release_dir =
            match layout with
            | Some layout -> Some layout.package_dir
            | None -> (
                match fs.canonicalize exe_path with
                | None -> None
                | Some canonical -> path_parent canonical)
          in
          match release_dir with
          | None -> None
          | Some release_dir ->
              let releases_root =
                path_join
                  (path_join
                     (path_join canonical_home "packages")
                     standalone_packages_dirname)
                  releases_dirname
              in
              if not (path_starts_with ~prefix:releases_root release_dir)
              then None
              else
                let resources = path_join release_dir resources_dirname in
                Some
                  (Standalone
                     ( release_dir,
                       (if fs.is_dir resources then Some resources else None),
                       if windows then `Windows else `Unix ))))

let install_method_from_exe fs ~windows ~is_macos ~exe_path ~codex_home
    ~layout =
  match standalone_method fs ~windows ~exe_path ~codex_home ~layout with
  | Some method_ -> method_
  | None ->
      if
        is_macos
        && (path_starts_with ~prefix:"/opt/homebrew" exe_path
           || path_starts_with ~prefix:"/usr/local" exe_path)
      then Brew
      else Other

let from_exe fs ~windows ~is_macos ~current_exe ~method_override ~codex_home =
  let layout =
    Option.bind current_exe (layout_from_exe fs ~windows)
  in
  let method_ =
    match method_override with
    | Some method_ -> method_
    | None -> (
        match current_exe with
        | Some exe_path ->
            install_method_from_exe fs ~windows ~is_macos ~exe_path
              ~codex_home ~layout
        | None -> Other)
  in
  { method_;
    layout;
    executable_stamp = Option.bind current_exe fs.stamp }

type once_context = { mutable cached : context option }

let current_once once compute =
  match once.cached with
  | Some context -> context
  | None ->
      let context = compute () in
      once.cached <- Some context;
      context

let matches_executable_stamp fs context path =
  match (context.executable_stamp, fs.stamp path) with
  | Some stored, Some current -> Some (stored = current)
  | _ -> None

let package_manifest fs context =
  match context.layout with
  | None -> None
  | Some layout -> (
      match
        fs.read_file (path_join layout.package_dir package_metadata_filename)
      with
      | None -> None
      | Some contents -> (
          match J.of_string contents with
          | Ok (J.Obj fields) -> (
              match List.filter (fun (key, _) -> key = "version") fields with
              | [ (_, J.Str version) ] -> L.semver_parse version
              | _ -> None)
          | _ -> None))

let bundled_resource fs context file_name =
  let from_dir = function
    | None -> None
    | Some dir ->
        let candidate = path_join dir file_name in
        if fs.is_file candidate then Some candidate else None
  in
  match
    from_dir
      (match context.layout with
       | Some layout -> layout.resources_dir
       | None -> None)
  with
  | Some _ as found -> found
  | None ->
      from_dir
        (match context.method_ with
         | Standalone (_, resources, _) -> resources
         | _ -> None)

let rg_command fs ~windows context =
  let default = default_rg_command windows in
  let from_dir = function
    | None -> None
    | Some dir ->
        let candidate = path_join dir default in
        if fs.is_file candidate then Some candidate else None
  in
  match
    from_dir
      (match context.layout with Some layout -> layout.path_dir | None -> None)
  with
  | Some path -> path
  | None -> (
      match
        from_dir
          (match context.method_ with
           | Standalone (_, resources, _) -> resources
           | _ -> None)
      with
      | Some path -> path
      | None -> default)

let code_mode_host_program fs ~windows ~current_exe context =
  let name = code_mode_host_name windows in
  match bundled_resource fs context name with
  | Some path -> path
  | None ->
      let executable_dir =
        match context.layout with
        | Some layout -> Some layout.bin_dir
        | None -> (
            match context.method_ with
            | Standalone (release_dir, _, _) -> Some release_dir
            | _ ->
                Option.bind current_exe (fun exe ->
                    Option.bind (path_parent exe) fs.canonicalize))
      in
      let beside =
        match executable_dir with
        | Some dir ->
            let candidate = path_join dir name in
            if fs.is_file candidate then Some candidate else None
        | None -> None
      in
      (match beside with
       | Some path -> path
       | None -> (
           match current_exe with
           | Some exe -> (
               match path_parent exe with
               | Some parent -> path_join parent name
               | None -> name)
           | None -> name))

(* ---------- codex-home instructions execution ---------- *)

type candidate_outcome =
  | Metadata_not_file
  | Metadata_not_found
  | Metadata_error of string
  | Read_not_found
  | Read_error of string
  | Contents of string

type loaded = {
  instructions : (string * string) option;
  warnings : string list;
}

let load_instructions ~codex_home outcomes =
  let candidates = [ "AGENTS.override.md"; "AGENTS.md" ] in
  let rec go warnings = function
    | [] -> { instructions = None; warnings = List.rev warnings }
    | (candidate, outcome) :: rest -> (
        let path = path_join codex_home candidate in
        let warn err =
          go
            (Printf.sprintf
               "Failed to read global AGENTS.md instructions from `%s`: %s"
               path err
            :: warnings)
            rest
        in
        match outcome with
        | Metadata_not_file | Metadata_not_found | Read_not_found ->
            go warnings rest
        | Metadata_error err | Read_error err -> warn err
        | Contents contents ->
            let trimmed = H.home_trim (H.home_utf8_lossy contents) in
            if trimmed = "" then go warnings rest
            else
              { instructions = Some (trimmed, path);
                warnings = List.rev warnings })
  in
  go [] (List.combine candidates outcomes)

type home_state = {
  mutable last_successful : (string * string) option;
  mutable active_warnings : string list;
}

let home_state_create () = { last_successful = None; active_warnings = [] }

let home_apply state loaded =
  let instructions =
    if loaded.instructions <> None || loaded.warnings = [] then begin
      state.last_successful <- loaded.instructions;
      loaded.instructions
    end
    else state.last_successful
  in
  let previous = state.active_warnings in
  let active = ref [] in
  let reported =
    List.filter
      (fun warning ->
        if List.mem warning !active then false
        else begin
          active := warning :: !active;
          not (List.mem warning previous)
        end)
      loaded.warnings
  in
  state.active_warnings <- List.rev !active;
  { instructions; warnings = reported }

(* ---------- find_codex_home execution ---------- *)

type home_fs = {
  metadata : string -> (bool, string * string) result;
    (* Ok is_dir, or Error (kind, display) *)
  canonicalize_home : string -> (string, string * string) result;
}

let find_codex_home home_fs ~codex_home_env ~home_dir ~cwd =
  let env =
    match codex_home_env with
    | Some value when value <> "" && U.utf8_is_valid value -> Some value
    | _ -> None
  in
  match env with
  | Some value -> (
      match home_fs.metadata value with
      | Error ("not_found", _) ->
          Error
            ( "not_found",
              Printf.sprintf
                "CODEX_HOME points to %s, but that path does not exist"
                (H.home_debug_quote value) )
      | Error (kind, err) ->
          Error
            ( kind,
              Printf.sprintf "failed to read CODEX_HOME %s: %s"
                (H.home_debug_quote value) err )
      | Ok false ->
          Error
            ( "invalid_input",
              Printf.sprintf
                "CODEX_HOME points to %s, but that path is not a directory"
                (H.home_debug_quote value) )
      | Ok true -> (
          match home_fs.canonicalize_home value with
          | Ok canonical -> Ok (absolutize ~cwd canonical)
          | Error (kind, err) ->
              Error
                ( kind,
                  Printf.sprintf "failed to canonicalize CODEX_HOME %s: %s"
                    (H.home_debug_quote value) err )))
  | None -> (
      match home_dir with
      | Some home -> Ok (absolutize ~cwd (path_join home ".codex"))
      | None -> Error ("not_found", "Could not find home directory"))

(* ---------- build-info execution ---------- *)

type build_info = {
  version : L.semver;
  build_commit : string;
  target : string option;
}

let zero_version =
  { L.sv_major = 0; sv_minor = 0; sv_patch = 0; sv_pre = []; sv_build = [] }

let is_source_build info =
  info.version.L.sv_major = 0 && info.version.L.sv_minor = 0
  && info.version.L.sv_patch = 0

let build_resolve ~manifest_version ~build_commit ~target =
  { version = Option.value manifest_version ~default:zero_version;
    build_commit;
    target = Some target }

let build_from_version version =
  match L.semver_parse version with
  | Some parsed ->
      { version = parsed;
        build_commit =
          (if
             parsed.L.sv_major = 0 && parsed.L.sv_minor = 0
             && parsed.L.sv_patch = 0
           then version
           else "unknown");
        target = None }
  | None -> { version = zero_version; build_commit = version; target = None }

let build_display_version info =
  if info.build_commit = "dev" then "dev"
  else if is_source_build info then "v" ^ info.build_commit
  else "v" ^ L.semver_to_string info.version

let build_display info =
  if is_source_build info then info.build_commit
  else L.semver_to_string info.version

let build_to_json info =
  J.obj
    ([ ("version", J.str (L.semver_to_string info.version));
       ("build_commit", J.str info.build_commit) ]
    @ (match info.target with
       | Some target -> [ ("target", J.str target) ]
       | None -> []))

let build_of_json = function
  | J.Obj fields ->
      let known key = List.filter (fun (k, _) -> k = key) fields in
      (match (known "version", known "build_commit", known "target") with
       | [ (_, J.Str version) ], [ (_, J.Str build_commit) ], target -> (
           match L.semver_parse version with
           | None -> None
           | Some version -> (
               match target with
               | [] | [ (_, J.Null) ] ->
                   Some { version; build_commit; target = None }
               | [ (_, J.Str target) ] ->
                   Some { version; build_commit; target = Some target }
               | _ -> None))
       | _ -> None)
  | _ -> None

type once_build = { mutable cached_build : build_info option }

let build_get_or_initialize once compute =
  match once.cached_build with
  | Some info -> info
  | None ->
      let info = compute () in
      once.cached_build <- Some info;
      info

let build_id ~build_commit ~target =
  H.build_id ~build_commit ~target

(* ---------- environment-id execution ---------- *)

let model_environment_prefix = "env"

let padded_digits value =
  let digits = Int64.to_string value in
  let width = ((String.length digits + 2) / 3) * 3 in
  String.make (width - String.length digits) '0' ^ digits

let model_environment_display value =
  model_environment_prefix ^ padded_digits value

let model_environment_parse text =
  let invalid = Error "expected a model environment name such as env731" in
  if String.length text <= 3 then invalid
  else
    let digits = String.sub text 3 (String.length text - 3) in
    if
      not
        (String.for_all (fun c -> c >= '0' && c <= '9') digits)
    then invalid
    else
      match Int64.of_string_opt digits with
      | None -> invalid
      | Some value ->
          if
            String.lowercase_ascii text
            = model_environment_display value
          then Ok value
          else invalid

type environment_pair = { registered : string; model : int64 }

let environment_pair registered model = { registered; model }

(* ---------- production agreement ---------- *)

let production_agrees () =
  let fs =
    { canonicalize = (fun path -> Some path);
      is_dir =
        (fun path ->
          List.mem path
            [ "/pkg/bin"; "/pkg/codex-resources"; "/pkg/codex-path";
              "/home/.codex/packages/standalone/releases/1.0";
              "/home/.codex/packages/standalone/releases/1.0/codex-resources" ]);
      is_file =
        (fun path ->
          List.mem path
            [ "/pkg/codex-package.json"; "/pkg/codex-path/rg";
              "/pkg/bin/codex-code-mode-host" ]);
      read_file =
        (fun path ->
          if path = "/pkg/codex-package.json" then
            Some "{\"version\":\"1.2.3+build.5\",\"extra\":true}"
          else None);
      stamp = (fun _ -> Some (42L, 7)) }
  in
  let context =
    from_exe fs ~windows:false ~is_macos:false
      ~current_exe:(Some "/pkg/bin/codex") ~method_override:None
      ~codex_home:(Some "/home/.codex")
  in
  context.method_ = Other
  && (match context.layout with
      | Some layout ->
          layout.package_dir = "/pkg"
          && layout.resources_dir = Some "/pkg/codex-resources"
          && layout.path_dir = Some "/pkg/codex-path"
      | None -> false)
  && rg_command fs ~windows:false context = "/pkg/codex-path/rg"
  && code_mode_host_program fs ~windows:false
       ~current_exe:(Some "/pkg/bin/codex") context
     = "/pkg/bin/codex-code-mode-host"
  && (match package_manifest fs context with
      | Some version -> L.semver_to_string version = "1.2.3+build.5"
      | None -> false)
  && V.ic_parent "/" = None
  && V.ic_parent "codex" = Some ""
  && V.ic_starts_with ~prefix:"/" "/opt/homebrew/bin/codex"
  && not (V.ic_starts_with ~prefix:"/opt/homebrew" "/opt/homebrew2/codex")
  && V.ic_join "/pkg/codex-resources" "/abs/tool" = "/abs/tool"
  && V.ic_package_manifest_version
       ~layout:
         (Some
            { V.ic_package_dir = "/pkg";
              ic_bin_dir = "/pkg/bin";
              ic_resources_dir = None;
              ic_path_dir = None })
       ~read_file:(fun _ ->
         Some "{\"version\":\"1.0.0\",\"version\":\"2.0.0\"}")
     = None
  && L.semver_parse "1.0.0-01" = None
  && L.semver_parse "1.0.0-alpha_beta" = None
  && L.semver_parse "1.0.0+" = None
  && (match L.semver_parse "1.0.0-rc.1+build.01" with
      | Some version -> L.semver_to_string version = "1.0.0-rc.1+build.01"
      | None -> false)
  && H.home_trim "\xc2\xa0hi\xe3\x80\x80" = "hi"
  && H.home_utf8_lossy "a\xffb" = "a\xef\xbf\xbdb"
  && (let loaded =
        load_instructions ~codex_home:"/home/.codex"
          [ Contents "\xc2\xa0"; Contents "  rule  " ]
      in
      loaded.instructions = Some ("rule", "/home/.codex/AGENTS.md"))
  && (let state = home_state_create () in
      let first =
        home_apply state
          { instructions = Some ("rule", "/h/AGENTS.md"); warnings = [] }
      in
      let second =
        home_apply state
          { instructions = None; warnings = [ "w"; "w" ] }
      in
      let third =
        home_apply state { instructions = None; warnings = [ "w" ] }
      in
      first.warnings = [] && second.instructions = first.instructions
      && second.warnings = [ "w" ] && third.warnings = [])
  && build_display_version (build_from_version "0.0.0+meta") = "v0.0.0+meta"
  && build_display (build_from_version "1.2.3") = "1.2.3"
  && build_of_json
       (J.obj
          [ ("version", J.str "1.2.3"); ("build_commit", J.str "abc");
            ("target", J.null); ("extra", J.int 1) ])
     = Some
         { version =
             { L.sv_major = 1; sv_minor = 2; sv_patch = 3; sv_pre = [];
               sv_build = [] };
           build_commit = "abc";
           target = None }
  && model_environment_display 7L = "env007"
  && model_environment_display 1000L = "env001000"
  && model_environment_parse "ENV007" = Ok 7L
  && model_environment_parse "env7" <> Ok 7L
  && model_environment_parse "env+007" <> Ok 7L
  && (let once = { cached = None } in
      let first = current_once once (fun () -> context) in
      let second =
        current_once once (fun () ->
            { method_ = Npm; layout = None; executable_stamp = None })
      in
      first = second && second.method_ = Other)
