(* Filesystem deny-read constraints: composition + policy apply.

   Upstream correspondence (baseline 52baeae):
   - config/src/filesystem_constraints.rs
     FilesystemConstraints::apply_to_policy (literal paths become
     URIs, glob spellings and entry order preserved, invalid
     denials error before the policy is changed, existing entries
     are not duplicated);
   - config/src/requirements_layers/permissions.rs
     DenyReadMergeState (high-priority-first union, duplicates
     dropped, empty layers contribute nothing);
   - config/src/path_context.rs ConfigPathContext (each layer's
     own base/home/convention facts resolve its patterns; a
     supplied context with no home never falls back to the native
     home);
   - config_requirements.rs FilesystemDenyReadPattern::from_input
     (relative resolves against base, ~/ against home, glob
     detection).

   Convention is explicit data (Posix | Windows) so foreign
   denials are rejected rather than reinterpreted under the host
   convention, exactly as apply_to_policy requires. *)

type convention = Posix | Windows

type deny_read_pattern = { text : string; glob : bool }

type path_context = {
  convention : convention;
  base_dir : string option; (* native spelling: /a/b or C:\a\b *)
  home_dir : string option;
}

type policy_entry = { path : string; access : [ `Write | `Deny | `Read ] }

type policy = {
  kind : string;
  glob_scan_max_depth : int option;
  entries : policy_entry list;
}

let contains_glob text =
  String.exists (fun c -> c = '*' || c = '?' || c = '[') text

let pattern_of_text text = { text; glob = contains_glob text }

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let is_windows_drive_root s =
  String.length s >= 2
  && ((s.[0] >= 'A' && s.[0] <= 'Z') || (s.[0] >= 'a' && s.[0] <= 'z'))
  && s.[1] = ':'

let is_unc s = starts_with "\\\\" s || starts_with "//" s

(* Split on either separator, dropping empty and "." segments and
   folding ".." lexically (AbsolutePathBuf normalization). *)
let segments_of s =
  let parts =
    String.split_on_char '/'
      (String.map (fun c -> if c = '\\' then '/' else c) s)
  in
  let rec go acc = function
    | [] -> List.rev acc
    | ("" | ".") :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with _ :: acc' -> go acc' rest | [] -> go acc rest)
    | part :: rest -> go (part :: acc) rest
  in
  go [] parts

(* Join [pattern] onto [root] (native spelling), preserving glob
   segments verbatim. *)
let join_native convention root pattern =
  let sep = match convention with Windows -> "\\" | Posix -> "/" in
  let root = if root = "" then sep else root in
  let trimmed =
    let n = String.length root in
    if n > 1 && (root.[n - 1] = '/' || root.[n - 1] = '\\') then
      String.sub root 0 (n - 1)
    else root
  in
  (* A drive root keeps its separator: C:\ + private. *)
  let trimmed =
    if is_windows_drive_root trimmed && String.length trimmed = 2 then
      trimmed ^ sep
    else trimmed
  in
  if trimmed = sep || (is_windows_drive_root trimmed && String.length trimmed = 3)
  then trimmed ^ pattern
  else trimmed ^ sep ^ pattern

let strip_dot_prefix pattern =
  if starts_with "./" pattern then
    String.sub pattern 2 (String.length pattern - 2)
  else if starts_with ".\\" pattern then
    String.sub pattern 2 (String.length pattern - 2)
  else pattern

(* FilesystemDenyReadPattern::from_input under supplied facts.
   Absolute spellings (POSIX /, Windows drive, UNC) pass through
   normalized only in separator spelling for globs; relative and
   ~/ spellings resolve against the layer's own base/home. *)
(* Windows supplied-fact grammar (path_context_tests): drive-relative
   C:private resolves against the base cwd on the same drive,
   root-relative \private keeps the base drive, and glob segments
   are joined with '/' while literal segments keep '\\'.  A drive
   root before a glob keeps both separators (D:\\/*.key). *)
let windows_segments text =
  List.filter
    (fun part -> part <> "" && part <> ".")
    (String.split_on_char '/'
       (String.map (fun c -> if c = '\\' then '/' else c) text))

let windows_join_segments drive segments =
  let rec go acc = function
    | [] -> acc
    | segment :: rest ->
        let separator =
          if contains_glob segment then
            if acc = drive ^ ":" then "\\/" else "/"
          else "\\"
        in
        go (acc ^ separator ^ segment) rest
  in
  match segments with
  | [] -> drive ^ ":\\"
  | _ -> go (drive ^ ":") segments

let resolve_windows_pattern context pattern =
  let base_drive =
    match context.base_dir with
    | Some base when is_windows_drive_root base -> Some (String.sub base 0 1)
    | _ -> None
  in
  if is_windows_drive_root pattern then
    let drive = String.sub pattern 0 1 in
    let rest = String.sub pattern 2 (String.length pattern - 2) in
    if rest = "" then Ok (pattern_of_text (drive ^ ":\\"))
    else if rest.[0] = '\\' || rest.[0] = '/' then
      Ok (pattern_of_text (windows_join_segments drive (windows_segments rest)))
    else
      match (base_drive, context.base_dir) with
      | Some base_drive, Some base
        when String.lowercase_ascii base_drive = String.lowercase_ascii drive ->
          Ok
            (pattern_of_text
               (windows_join_segments drive
                  (windows_segments (String.sub base 2 (String.length base - 2))
                  @ windows_segments rest)))
      | _ ->
          Error
            "missing base directory for drive-relative deny_read pattern"
  else if
    String.length pattern > 1 && pattern.[0] = '\\' && pattern.[1] <> '\\'
  then
    match base_drive with
    | Some drive ->
        Ok
          (pattern_of_text
             (windows_join_segments drive (windows_segments pattern)))
    | None -> Error "missing base directory for deny_read pattern"
  else Error "not a windows-rooted deny_read pattern"

let resolve_pattern context pattern =
  if pattern = "" then Error "empty deny_read pattern"
  else if
    context.convention = Windows
    && (is_windows_drive_root pattern
       || (String.length pattern > 1 && pattern.[0] = '\\'
          && pattern.[1] <> '\\'))
  then resolve_windows_pattern context pattern
  else if starts_with "~/" pattern || starts_with "~\\" pattern then
    match context.home_dir with
    | None -> Error "missing home directory for deny_read pattern"
    | Some home ->
        let rest = String.sub pattern 2 (String.length pattern - 2) in
        Ok
          (pattern_of_text
             (join_native context.convention home (strip_dot_prefix rest)))
  else if pattern = "~" then
    match context.home_dir with
    | None -> Error "missing home directory for deny_read pattern"
    | Some home -> Ok (pattern_of_text home)
  else if
    starts_with "/" pattern || is_windows_drive_root pattern || is_unc pattern
  then Ok (pattern_of_text pattern)
  else
    match context.base_dir with
    | None -> Error "missing base directory for deny_read pattern"
    | Some base ->
        Ok
          (pattern_of_text
             (join_native context.convention base (strip_dot_prefix pattern)))

(* DenyReadMergeState: layers arrive low-to-high; the union is
   high-priority-first with first occurrence winning.  Each layer
   resolves under its own context before merging, so identical
   relative spellings from different bases stay distinct while
   identical resolved spellings deduplicate. *)
let compose_deny_read layers =
  let rec resolve_layers acc = function
    | [] -> Ok (List.rev acc)
    | (context, patterns) :: rest -> (
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | pattern :: patterns -> (
              match resolve_pattern context pattern with
              | Ok resolved -> go (resolved :: acc) patterns
              | Error e -> Error e)
        in
        match go [] patterns with
        | Ok resolved -> resolve_layers (resolved :: acc) rest
        | Error e -> Error e)
  in
  match resolve_layers [] layers with
  | Error e -> Error e
  | Ok resolved_layers ->
      let union =
        List.fold_left
          (fun acc layer ->
            List.fold_left
              (fun acc pattern ->
                if List.exists (fun p -> p.text = pattern.text) acc then acc
                else acc @ [ pattern ])
              acc layer)
          [] (List.rev resolved_layers)
      in
      Ok union

(* Literal denial -> file URI spelling (PathUri::to_url):
   POSIX /a/b -> file:///a/b; Windows C:\a -> file:///C:/a,
   C:\ -> file:///C:/, UNC \\server\share\ -> file://server/share
   (share-root spelling matches Core's existing URI form). *)
let literal_to_uri convention text =
  match convention with
  | Posix ->
      if starts_with "/" text then
        Ok ("file://" ^ "/" ^ String.concat "/" (segments_of text))
      else
        Error
          (Printf.sprintf
             "invalid permissions.filesystem.deny_read path: %s is not an \
              absolute POSIX path"
             text)
  | Windows ->
      if is_unc text then
        match segments_of text with
        | server :: share :: rest ->
            Ok
              ("file://" ^ String.lowercase_ascii server ^ "/" ^ share
              ^ if rest = [] then ""
                else "/" ^ String.concat "/" rest)
        | _ ->
            Error
              (Printf.sprintf
                 "invalid permissions.filesystem.deny_read path: %s is not \
                  a UNC share path"
                 text)
      else if is_windows_drive_root text then
        let drive = String.make 1 (Char.uppercase_ascii text.[0]) in
        let rest = String.sub text 2 (String.length text - 2) in
        Ok
          ("file:///" ^ drive ^ ":/" ^ String.concat "/" (segments_of rest))
      else
        Error
          (Printf.sprintf
             "invalid permissions.filesystem.deny_read path: %s is not an \
              absolute Windows path"
             text)

(* apply_to_policy: validate/convert every denial first (an
   invalid or foreign-convention denial errors before the policy
   changes), then append Deny entries not already present, in
   order, leaving kind/depth/existing entries untouched.  Glob
   spellings are preserved verbatim as native patterns. *)
let apply_to_policy ~convention deny_read policy =
  let rec convert acc = function
    | [] -> Ok (List.rev acc)
    | pattern :: rest ->
        if pattern.glob then
          (* A glob rooted in the other convention is foreign too. *)
          let foreign =
            match convention with
            | Posix -> is_windows_drive_root pattern.text || is_unc pattern.text
            | Windows -> starts_with "/" pattern.text && not (is_unc pattern.text)
          in
          if foreign then
            Error
              (Printf.sprintf
                 "invalid permissions.filesystem.deny_read path: %s does \
                  not match the executor path convention"
                 pattern.text)
          else convert ({ path = pattern.text; access = `Deny } :: acc) rest
        else (
          match literal_to_uri convention pattern.text with
          | Ok uri -> convert ({ path = uri; access = `Deny } :: acc) rest
          | Error e -> Error e)
  in
  match convert [] deny_read with
  | Error e -> Error e
  | Ok entries ->
      let merged =
        List.fold_left
          (fun acc entry ->
            if List.mem entry acc then acc else acc @ [ entry ])
          policy.entries entries
      in
      Ok { policy with entries = merged }
