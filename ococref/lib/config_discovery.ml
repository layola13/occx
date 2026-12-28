(* Config discovery mirrors opencode
   packages/core/src/config/discovery.ts (Linux paths). *)

let names = [ "opencode.json"; "opencode.jsonc" ]

type sources = {
  system : (string * bool) option;
  global : string option;
  explicit : string option;
  direct : string list;
  project : (string * bool) list;
  claude : string list;
  agents : string list;
}

let join = Platform.Paths.join

let is_dir path = try Sys.is_directory path with Sys_error _ -> false

let exists path = Sys.file_exists path

let normalize path =
  let absolute =
    if String.length path > 0 && path.[0] = '/' then path
    else join (Sys.getcwd ()) path
  in
  let parts = String.split_on_char '/' absolute in
  let rec go acc = function
    | [] -> List.rev acc
    | "" :: rest | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with _ :: tail -> go tail rest | [] -> go [] rest)
    | part :: rest -> go (part :: acc) rest
  in
  "/" ^ String.concat "/" (go [] parts)

let resolve path =
  try Unix.realpath path with Unix.Unix_error _ -> normalize path

(* Node path.normalize (POSIX): "." and empty segments collapse,
   ".." pops a normal segment, leading ".." survives on relative
   paths and is dropped at the root; empty becomes ".". *)
let node_normalize path =
  let absolute = String.length path > 0 && path.[0] = '/' in
  let parts = String.split_on_char '/' path in
  let rec go acc = function
    | [] -> List.rev acc
    | "" :: rest | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with
        | ".." :: _ -> go (".." :: acc) rest
        | _ :: tail -> go tail rest
        | [] -> if absolute then go [] rest else go [ ".." ] rest)
    | part :: rest -> go (part :: acc) rest
  in
  match go [] parts with
  | [] -> if absolute then "/" else "."
  | segments ->
      (if absolute then "/" else "") ^ String.concat "/" segments

(* Node path.dirname on an already-normalized path. *)
let node_dirname dir =
  if dir = "/" then "/"
  else
    match String.rindex_opt dir '/' with
    | None -> "."
    | Some 0 -> "/"
    | Some i -> String.sub dir 0 i

(* Node path.join: concatenation, then normalize. *)
let node_join dir name = node_normalize (dir ^ "/" ^ name)

(* Directories from [start] up to the root, nearest first, matching
   FSUtil.up with targets ["."]: the start is normalized lexically
   (a relative start stays relative, so "." walks to itself and
   ".." walks through "."), then path.dirname until fixed point. *)
let directories_up start =
  let rec go dir acc =
    let acc = dir :: acc in
    let up = node_dirname dir in
    if up = dir then List.rev acc else go up acc
  in
  go (node_normalize start) []

let dedup list =
  let seen = Hashtbl.create 16 in
  List.filter
    (fun item ->
      if Hashtbl.mem seen item then false
      else begin
        Hashtbl.add seen item ();
        true
      end)
    list

let system_directory = "/etc/opencode"

let discover ?(global_enabled = true) ?(project_enabled = true)
    ?(claude_enabled = true) ?explicit ~(paths : Platform.Paths.t) ~start () =
  let global_directory = paths.config in
  let global_claude = join paths.home ".claude" in
  let global_agents = join paths.home ".agents" in
  let config_directories = [ system_directory; global_directory ] in
  let global_roots =
    List.map resolve (config_directories @ [ global_claude; global_agents ])
  in
  let global_files =
    List.concat_map
      (fun dir -> List.map (fun name -> resolve (join dir name)) names)
      config_directories
  in
  let current = resolve start in
  let directories =
    if not project_enabled then []
    else if
      List.mem current
        (List.map resolve config_directories)
    then [ node_normalize start ]
    else directories_up start
  in
  (* Candidate order per directory in the original:
     .claude, .agents, .opencode, then names reversed. *)
  let candidates =
    [ ".claude"; ".agents"; ".opencode" ] @ List.rev names
  in
  let discovered =
    List.concat_map
      (fun dir ->
        List.map
          (fun name ->
            let item = node_join dir name in
            (item, resolve item, not (exists item)))
          candidates)
      directories
  in
  let visible_entries =
    List.filter
      (fun (_, resolved, _) ->
        if global_enabled then
          (not (List.mem resolved global_roots))
          && not (List.mem resolved global_files)
        else
          not
            (List.exists
               (fun root ->
                 resolved = root
                 || String.length resolved > String.length root
                    && String.sub resolved 0 (String.length root + 1)
                       = root ^ "/")
               global_roots))
      discovered
  in
  let visible = List.map (fun (item, _, _) -> item) visible_entries in
  let basename = Filename.basename in
  {
    system =
      (if global_enabled then Some (system_directory, is_dir system_directory)
       else None);
    global = (if global_enabled then Some global_directory else None);
    explicit = Option.map normalize explicit;
    direct =
      if not project_enabled then []
      else
        visible
      |> List.filter (fun item ->
             not (List.mem (basename item) [ ".agents"; ".claude"; ".opencode" ]))
      |> List.rev;
    project =
      if not project_enabled then []
      else
        visible_entries
      |> List.filter (fun (item, _, _) -> basename item = ".opencode")
      |> List.rev
      |> List.map (fun (item, _, missing) ->
             (item, if missing then false else is_dir item));
    claude =
      if not claude_enabled then []
      else
        dedup
        ((if global_enabled then [ global_claude ] else [])
        @ (visible
           |> List.filter (fun item -> basename item = ".claude")
           |> List.rev));
    agents =
      dedup
        ((if global_enabled then [ global_agents ] else [])
        @ (visible
           |> List.filter (fun item -> basename item = ".agents")
           |> List.rev));
  }

let global_files (paths : Platform.Paths.t) =
  List.map (fun name -> join paths.config name) names
