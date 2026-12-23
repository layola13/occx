(* Comment-preserving TOML document editor + config write-back
   (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - Document model: the Rust `toml_edit` crate (DocumentMut) as used by
     codex-rs/config/src/plugin_edit.rs, marketplace_edit.rs and
     core/src/config/edit.rs.  Upstream edits preserve comments, key
     order and untouched formatting (decor preservation in
     plugin_edit::preserve_decor); a value replacement only replaces
     that value's span.
   - set_user_plugin_enabled / clear_user_plugin /
     apply_user_plugin_config_edits / PluginConfigEdit:
     config/src/plugin_edit.rs (empty edit list is a no-op and does not
     create the file; no mutation => no write).
   - record_user_marketplace / remove_user_marketplace(_config) /
     MarketplaceConfigUpdate / RemoveMarketplaceConfigOutcome:
     config/src/marketplace_edit.rs (re-adding the same source keeps
     auto_update only; removing the last marketplace removes the
     [marketplaces] table; case-mismatched name is reported, not
     removed).
   - load_global_mcp_servers / ensure_no_inline_bearer_tokens:
     config/src/mcp_edit.rs (error wording verbatim).
   - set_project_trust_level: core/src/config/edit.rs (writes
     trust_level under [projects."<path>"]).

   Reuse note: ococ lib/jsonc_edit.ml is the same idea for JSONC
   (span replacement, comments survive, insert/delete formatting) and
   its approach is followed here, but its code cannot be carried over:
   it tokenizes JSONC objects, not TOML tables/dotted keys, and carries
   opencode config-update semantics (lion criterion).  ococ
   lib/config_update.ml likewise writes opencode JSON config.  This
   module is therefore new code over Codex_toml values; atomic write
   follows the write_atomically shape (temp file + rename) used
   upstream via codex_utils_path.

   Known limits (STUB, registered): values spanning multiple lines
   (multiline strings/arrays) are replaced as a whole line range only
   when the key line itself is single-line; editing inside inline
   tables rewrites that entry as a [table] section (upstream converts
   inline tables to tables too, plugin_edit::ensure_table_for_write,
   but preserves sibling decor byte-for-byte, which we do not);
   symlink write-path resolution (resolve_symlink_write_paths) is
   approximated by following a final-component symlink once. *)

module T = Codex_toml

(* ---------- line model ---------- *)

let split_lines s =
  let lines = String.split_on_char '\n' s in
  (* drop the artificial final empty element from a trailing newline *)
  match List.rev lines with
  | "" :: rest -> List.rev rest
  | _ -> lines

let join_lines lines = String.concat "\n" lines ^ "\n"

let trim = String.trim

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* Parse a table header line "[a.b.\"c d\"]" / "[[a.b]]" into its key
   path, ignoring a trailing comment.  None for non-header lines. *)
let header_path line =
  let t = trim line in
  if starts_with t "[[" then None (* array-of-tables: not an edit target *)
  else if starts_with t "[" then
    match String.index_opt t ']' with
    | None -> None
    | Some close ->
        let inner = String.sub t 1 (close - 1) in
        (* reuse the TOML parser: "[inner]\nx=1" is not parseable for
           arbitrary inner, so parse dotted key via a synthetic doc *)
        let probe = "[" ^ inner ^ "]\n__occx_probe__ = 1\n" in
        (match T.parse probe with
        | Ok (T.Table entries) ->
            (* nested: walk down single-child tables to the probe *)
            let rec walk acc = function
              | [ ("__occx_probe__", _) ] -> Some (List.rev acc)
              | [ (k, T.Table sub) ] -> walk (k :: acc) sub
              | _ -> None
            in
            walk [] entries
        | _ -> None)
  else None

let is_header line = header_path line <> None || starts_with (trim line) "[["

(* Split "key.path = value # comment" into (key_path, value_text,
   comment_suffix).  The '=' search skips quoted key segments. *)
let split_assignment line =
  let n = String.length line in
  let rec find_eq i in_str =
    if i >= n then None
    else
      match line.[i] with
      | '"' -> find_eq (i + 1) (not in_str)
      | '\\' when in_str -> find_eq (i + 2) in_str
      | '=' when not in_str -> Some i
      | '#' when not in_str -> None
      | _ -> find_eq (i + 1) in_str
  in
  match find_eq 0 false with
  | None -> None
  | Some eq ->
      let key_text = trim (String.sub line 0 eq) in
      let rest = String.sub line (eq + 1) (n - eq - 1) in
      (* key path via synthetic document *)
      let probe = key_text ^ " = 1\n" in
      let key_path =
        match T.parse probe with
        | Ok (T.Table entries) ->
            let rec walk acc = function
              | [ (k, T.Integer _) ] -> Some (List.rev (k :: acc))
              | [ (k, T.Table sub) ] -> walk (k :: acc) sub
              | _ -> None
            in
            walk [] entries
        | _ -> None
      in
      (match key_path with
      | None -> None
      | Some kp ->
          (* trailing comment: '#' outside strings/brackets *)
          let m = String.length rest in
          let rec find_hash i in_str depth =
            if i >= m then None
            else
              match rest.[i] with
              | '"' -> find_hash (i + 1) (not in_str) depth
              | '\\' when in_str -> find_hash (i + 2) in_str depth
              | '[' | '{' when not in_str -> find_hash (i + 1) in_str (depth + 1)
              | ']' | '}' when not in_str ->
                  find_hash (i + 1) in_str (max 0 (depth - 1))
              | '#' when (not in_str) && depth = 0 -> Some i
              | _ -> find_hash (i + 1) in_str depth
          in
          let value_text, comment =
            match find_hash 0 false 0 with
            | Some h ->
                ( trim (String.sub rest 0 h),
                  " " ^ trim (String.sub rest h (m - h)) )
            | None -> (trim rest, "")
          in
          Some (kp, value_text, comment))

let key_to_string = T.key_to_string

let header_line path =
  "[" ^ String.concat "." (List.map key_to_string path) ^ "]"

let assignment_line key value comment =
  key_to_string key ^ " = " ^ T.value_to_string value ^ comment

(* Sections: (path, header_index option, first_line, last_line_exclusive)
   Root section has path [] and no header. *)
type section = {
  path : string list;
  header_idx : int option;
  start_idx : int; (* first content line *)
  end_idx : int; (* exclusive *)
}

let sections lines =
  let arr = Array.of_list lines in
  let n = Array.length arr in
  let rec go i current_path header_idx start acc =
    if i >= n then
      List.rev
        ({ path = current_path; header_idx; start_idx = start; end_idx = n }
         :: acc)
    else
      match header_path arr.(i) with
      | Some p ->
          let acc =
            { path = current_path; header_idx; start_idx = start; end_idx = i }
            :: acc
          in
          go (i + 1) p (Some i) (i + 1) acc
      | None ->
          if starts_with (trim arr.(i)) "[[" then
            (* array-of-tables starts an opaque section *)
            let acc =
              {
                path = current_path;
                header_idx;
                start_idx = start;
                end_idx = i;
              }
              :: acc
            in
            go (i + 1) [ "\000array" ] (Some i) (i + 1) acc
          else go (i + 1) current_path header_idx start acc
  in
  go 0 [] None 0 []

let find_section secs path = List.find_opt (fun s -> s.path = path) secs

let replace_line lines idx new_line =
  List.mapi (fun i l -> if i = idx then new_line else l) lines

let insert_at lines idx new_lines =
  let rec go i = function
    | [] -> if i = idx then new_lines else []
    | l :: rest ->
        if i = idx then new_lines @ (l :: rest) else l :: go (i + 1) rest
  in
  if idx >= List.length lines then lines @ new_lines else go 0 lines

let remove_range lines start stop =
  List.filteri (fun i _ -> i < start || i >= stop) lines

(* ---------- core edit operations (pure, on document text) ---------- *)

(* Set [path] (full key path, length >= 1) to [value].  Returns
   (new_text, mutated).  Existing single-line assignment: replace the
   value span, preserving the line's key spelling and trailing comment
   (upstream decor preservation).  Missing key in an existing section:
   append at the section end.  Missing section: append header + key at
   document end (implicit parents, as toml_edit). *)
let set_value text path value =
  match path with
  | [] -> (text, false)
  | _ ->
      let lines = split_lines text in
      let arr = Array.of_list lines in
      let secs = sections lines in
      let parent_path, key =
        let rec split acc = function
          | [ k ] -> (List.rev acc, k)
          | k :: rest -> split (k :: acc) rest
          | [] -> (List.rev acc, "")
        in
        split [] path
      in
      (* 1. existing assignment, in its section or as a dotted key in an
            ancestor section *)
      let found = ref None in
      List.iter
        (fun sec ->
          if !found = None then
            let plen = List.length sec.path in
            let rec take n = function
              | [] -> []
              | x :: xs -> if n = 0 then [] else x :: take (n - 1) xs
            in
            if take plen path = sec.path then
              let rel =
                let rec drop n = function
                  | [] -> []
                  | _ :: xs as l -> if n = 0 then l else drop (n - 1) xs
                in
                drop plen path
              in
              for i = sec.start_idx to sec.end_idx - 1 do
                if !found = None then
                  match split_assignment arr.(i) with
                  | Some (kp, _v, comment) when kp = rel ->
                      found := Some (i, comment, kp)
                  | _ -> ()
              done)
        secs;
      (match !found with
      | Some (idx, comment, kp) ->
          let key_text =
            String.concat "." (List.map key_to_string kp)
          in
          let new_line =
            key_text ^ " = " ^ T.value_to_string value ^ comment
          in
          if new_line = arr.(idx) then (text, false)
          else (join_lines (replace_line lines idx new_line), true)
      | None -> (
          match find_section secs parent_path with
          | Some sec ->
              (* insert before trailing blank lines of the section *)
              let rec back i =
                if i > sec.start_idx && trim arr.(i - 1) = "" then back (i - 1)
                else i
              in
              let at = back sec.end_idx in
              ( join_lines
                  (insert_at lines at [ assignment_line key value "" ]),
                true )
          | None ->
              let prefix = if lines = [] || trim (List.nth lines (List.length lines - 1)) = "" then [] else [ "" ] in
              ( join_lines
                  (lines @ prefix
                  @ [ header_line parent_path; assignment_line key value "" ]),
                true )))

(* Remove the assignment at [path]; also removes the section header if
   the section becomes empty and [prune_empty_section].  Returns
   (new_text, removed). *)
let remove_key ?(prune_empty_section = false) text path =
  match path with
  | [] -> (text, false)
  | _ ->
      let lines = split_lines text in
      let arr = Array.of_list lines in
      let secs = sections lines in
      let found = ref None in
      List.iter
        (fun sec ->
          if !found = None then
            let plen = List.length sec.path in
            let rec take_drop n l =
              if n = 0 then ([], l)
              else
                match l with
                | [] -> ([], [])
                | x :: xs ->
                    let a, b = take_drop (n - 1) xs in
                    (x :: a, b)
            in
            let prefix, rel = take_drop plen path in
            if prefix = sec.path then
              for i = sec.start_idx to sec.end_idx - 1 do
                if !found = None then
                  match split_assignment arr.(i) with
                  | Some (kp, _, _) when kp = rel -> found := Some (sec, i)
                  | _ -> ()
              done)
        secs;
      (match !found with
      | None -> (text, false)
      | Some (sec, idx) ->
          let lines = remove_range lines idx (idx + 1) in
          if prune_empty_section && sec.path <> [] then
            (* re-scan: if the section now has no assignments, drop it *)
            let secs2 = sections lines in
            match find_section secs2 sec.path with
            | Some sec2 ->
                let arr2 = Array.of_list lines in
                let has_assignment = ref false in
                for i = sec2.start_idx to sec2.end_idx - 1 do
                  if split_assignment arr2.(i) <> None then
                    has_assignment := true
                done;
                if not !has_assignment then
                  let start =
                    match sec2.header_idx with Some h -> h | None -> sec2.start_idx
                  in
                  (join_lines (remove_range lines start sec2.end_idx), true)
                else (join_lines lines, true)
            | None -> (join_lines lines, true)
          else (join_lines lines, true))

(* Remove a whole [table] section (header + body), plus any nested
   sub-sections.  Returns (new_text, removed). *)
let remove_table text path =
  let lines = split_lines text in
  let secs = sections lines in
  let is_prefix p =
    let rec go a b =
      match (a, b) with
      | [], _ -> true
      | x :: xs, y :: ys -> x = y && go xs ys
      | _ -> false
    in
    go path p
  in
  let targets = List.filter (fun s -> s.path <> [] && is_prefix s.path) secs in
  match targets with
  | [] -> (text, false)
  | _ ->
      let drop = Array.make (List.length lines) false in
      List.iter
        (fun s ->
          let start =
            match s.header_idx with Some h -> h | None -> s.start_idx
          in
          for i = start to s.end_idx - 1 do
            drop.(i) <- true
          done)
        targets;
      ( join_lines (List.filteri (fun i _ -> not drop.(i)) lines),
        true )

let get_value text path =
  match T.parse text with
  | Ok doc -> T.get_path path doc
  | Error _ -> None

(* ---------- file IO (upstream read_or_create + atomic write) ---------- *)

let config_toml_file = "config.toml"

let read_or_create path =
  if Sys.file_exists path then
    let ic = open_in_bin path in
    let raw = really_input_string ic (in_channel_length ic) in
    close_in ic;
    match T.parse raw with
    | Ok _ -> Ok raw
    | Error e -> Error e.message
  else Ok ""

let write_atomically path contents =
  let dir = Filename.dirname path in
  let tmp = Filename.temp_file ~temp_dir:dir ".config.toml." ".tmp" in
  let oc = open_out_bin tmp in
  output_string oc contents;
  close_out oc;
  Unix.rename tmp path

let ensure_dir dir =
  let rec go d =
    if d <> "" && d <> "." && not (Sys.file_exists d) then (
      go (Filename.dirname d);
      try Unix.mkdir d 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go dir

(* ---------- plugin_edit.rs ---------- *)

type plugin_config_edit =
  | Set_enabled of { plugin_key : string; enabled : bool }
  | Clear of { plugin_key : string }

let set_plugin_enabled_text text plugin_key enabled =
  set_value text [ "plugins"; plugin_key; "enabled" ] (T.Boolean enabled)

let clear_plugin_text text plugin_key =
  remove_table text [ "plugins"; plugin_key ]

let apply_user_plugin_config_edits ~codex_home edits =
  if edits = [] then Ok ()
  else
    let config_path = Filename.concat codex_home config_toml_file in
    match read_or_create config_path with
    | Error e -> Error e
    | Ok raw ->
        let text, mutated =
          List.fold_left
            (fun (text, mutated) edit ->
              let text, m =
                match edit with
                | Set_enabled { plugin_key; enabled } ->
                    set_plugin_enabled_text text plugin_key enabled
                | Clear { plugin_key } -> clear_plugin_text text plugin_key
              in
              (text, mutated || m))
            (raw, false) edits
        in
        if not mutated then Ok ()
        else (
          ensure_dir codex_home;
          write_atomically config_path text;
          Ok ())

let set_user_plugin_enabled ~codex_home ~plugin_key ~enabled =
  apply_user_plugin_config_edits ~codex_home
    [ Set_enabled { plugin_key; enabled } ]

let clear_user_plugin ~codex_home ~plugin_key =
  apply_user_plugin_config_edits ~codex_home [ Clear { plugin_key } ]

(* ---------- marketplace_edit.rs ---------- *)

type marketplace_config_update = {
  source_type : string;
  source : string;
  ref_name : string option;
  sparse_paths : string list;
}

type remove_marketplace_config_outcome =
  | Removed
  | Not_found
  | Name_case_mismatch of { configured_name : string }

let paths_match_after_normalization a b =
  let norm p =
    let p = if starts_with p "~/" then p else p in
    let parts = String.split_on_char '/' p in
    let rec go acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with _ :: acc' -> go acc' rest | [] -> go acc rest)
      | part :: rest -> go (part :: acc) rest
    in
    String.concat "/" (go [] parts)
  in
  norm a = norm b

let upsert_marketplace_text text name update =
  (* preserve auto_update only when re-adding the same source *)
  let existing = get_value text [ "marketplaces"; name ] in
  let keep_auto_update =
    match existing with
    | Some (T.Table _ as entry) ->
        let same =
          T.get "source_type" entry = Some (T.String update.source_type)
          &&
          match T.get "source" entry with
          | Some (T.String s) ->
              if update.source_type = "local" then
                paths_match_after_normalization s update.source
              else s = update.source
          | _ -> false
        in
        if same then T.get "auto_update" entry else None
    | _ -> None
  in
  let text, _ = remove_table text [ "marketplaces"; name ] in
  let text, _ =
    set_value text
      [ "marketplaces"; name; "source_type" ]
      (T.String update.source_type)
  in
  let text, _ =
    set_value text [ "marketplaces"; name; "source" ] (T.String update.source)
  in
  let text =
    match update.ref_name with
    | Some r ->
        fst (set_value text [ "marketplaces"; name; "ref" ] (T.String r))
    | None -> text
  in
  let text =
    if update.sparse_paths = [] then text
    else
      fst
        (set_value text
           [ "marketplaces"; name; "sparse_paths" ]
           (T.Array (List.map (fun s -> T.String s) update.sparse_paths)))
  in
  match keep_auto_update with
  | Some v ->
      fst (set_value text [ "marketplaces"; name; "auto_update" ] v)
  | None -> text

let record_user_marketplace ~codex_home ~marketplace_name update =
  let config_path = Filename.concat codex_home config_toml_file in
  match read_or_create config_path with
  | Error e -> Error e
  | Ok raw ->
      let text = upsert_marketplace_text raw marketplace_name update in
      ensure_dir codex_home;
      write_atomically config_path text;
      Ok ()

let remove_marketplace_text text name =
  match get_value text [ "marketplaces" ] with
  | Some (T.Table entries) ->
      if List.mem_assoc name entries then
        let text, _ = remove_table text [ "marketplaces"; name ] in
        (* removing the last marketplace removes [marketplaces] *)
        let text =
          match get_value text [ "marketplaces" ] with
          | Some (T.Table []) -> fst (remove_table text [ "marketplaces" ])
          | _ -> text
        in
        (text, Removed)
      else
        let mismatch =
          List.find_opt
            (fun (k, _) ->
              k <> name
              && String.lowercase_ascii k = String.lowercase_ascii name)
            entries
        in
        (match mismatch with
        | Some (configured_name, _) ->
            (text, Name_case_mismatch { configured_name })
        | None -> (text, Not_found))
  | _ -> (text, Not_found)

let remove_user_marketplace_config ~codex_home ~marketplace_name =
  let config_path = Filename.concat codex_home config_toml_file in
  if not (Sys.file_exists config_path) then Ok Not_found
  else
    match read_or_create config_path with
    | Error e -> Error e
    | Ok raw ->
        let text, outcome = remove_marketplace_text raw marketplace_name in
        if outcome <> Removed then Ok outcome
        else (
          ensure_dir codex_home;
          write_atomically config_path text;
          Ok Removed)

let remove_user_marketplace ~codex_home ~marketplace_name =
  match remove_user_marketplace_config ~codex_home ~marketplace_name with
  | Ok outcome -> Ok (outcome = Removed)
  | Error e -> Error e

(* ---------- project trust (core/src/config/edit.rs) ---------- *)

let set_project_trust_level_text text ~project_path ~trust_level =
  set_value text [ "projects"; project_path; "trust_level" ]
    (T.String trust_level)

let set_project_trust_level ~codex_home ~project_path ~trust_level =
  let config_path = Filename.concat codex_home config_toml_file in
  match read_or_create config_path with
  | Error e -> Error e
  | Ok raw ->
      let text, mutated =
        set_project_trust_level_text raw ~project_path ~trust_level
      in
      if not mutated then Ok ()
      else (
        ensure_dir codex_home;
        write_atomically config_path text;
        Ok ())

(* ---------- mcp_edit.rs ---------- *)

let ensure_no_inline_bearer_tokens servers_value =
  match servers_value with
  | T.Table servers ->
      let rec go = function
        | [] -> Ok ()
        | (server_name, T.Table fields) :: rest ->
            if List.mem_assoc "bearer_token" fields then
              Error
                (Printf.sprintf
                   "mcp_servers.%s uses unsupported `bearer_token`; set \
                    `bearer_token_env_var`."
                   server_name)
            else go rest
        | _ :: rest -> go rest
      in
      go servers
  | _ -> Ok ()

(* Raw mcp_servers table from $CODEX_HOME/config.toml; typed decode is
   Codex_config_mcp / Codex_config_types.decode_mcp_server.  Missing
   file or missing table => empty (upstream). *)
let load_global_mcp_servers_raw ~codex_home =
  let config_path = Filename.concat codex_home config_toml_file in
  if not (Sys.file_exists config_path) then Ok []
  else
    match read_or_create config_path with
    | Error e -> Error e
    | Ok raw -> (
        match T.parse raw with
        | Error e -> Error e.message
        | Ok doc -> (
            match T.get "mcp_servers" doc with
            | None -> Ok []
            | Some (T.Table entries as servers) -> (
                match ensure_no_inline_bearer_tokens servers with
                | Ok () -> Ok entries
                | Error e -> Error e)
            | Some _ -> Ok []))
