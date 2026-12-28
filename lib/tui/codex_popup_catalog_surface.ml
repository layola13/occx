(* Skill (mention) popup + slash command popup surface:
   cloud-skill preparation, fuzzy mention matching/tiers,
   frequency ordering, command filtering/availability and
   row construction.
   Upstream: bottom_pane/skill_popup.rs (16) and
   bottom_pane/command_popup.rs (16) non-test residual bodies
   at 52baeae.  Fuzzy scoring/folding and command catalog
   facts are host hooks; ordering/guards follow upstream.
   ococ overlap: tui_dialog picker shape; semantics are codex. *)

let max_popup_rows = 8
let mention_name_truncate_len = 28

type mention_item = {
  display_name : string;
  description : string option;
  insert_text : string;
  search_terms : string list;
  path : string option;
  category_tag : string option;
  sort_rank : int;
}

type account_skill = {
  skill_name : string;
  skill_description : string option;
  skill_plugin_name : string option;
  skill_uri : string option;
}

type cloud_skill_list = { entries : account_skill list }

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n') do
    incr i
  done;
  while !j > !i
        && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t' || s.[!j - 1] = '\n')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    String.sub s (String.length prefix) (String.length s - String.length prefix)
  else s

let is_mention_name_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '-' || c = '_' || c = ':'

let prepare_cloud_skills skills =
  let skills =
    List.filter
      (fun skill ->
        trim skill.skill_name <> ""
        && (String.for_all is_mention_name_char skill.skill_name
            || (skill.skill_plugin_name <> None
                && String.length skill.skill_name <= 64
                && not (String.contains skill.skill_name '<')
                && not (String.contains skill.skill_name '>')
                && not
                     (String.exists
                        (fun c -> Char.code c < 0x20)
                        skill.skill_name))))
      skills
  in
  let counts =
    List.fold_left
      (fun acc skill ->
        let n =
          Option.value (List.assoc_opt skill.skill_name acc) ~default:0
        in
        (skill.skill_name, n + 1) :: List.remove_assoc skill.skill_name acc)
      [] skills
  in
  List.map
    (fun skill ->
      let count =
        Option.value (List.assoc_opt skill.skill_name counts) ~default:0
      in
      if count > 1 then
        match skill.skill_uri with
        | Some uri ->
            let id =
              uri
              |> strip_prefix ~prefix:"skill://user/"
              |> strip_prefix ~prefix:"skill://system/"
            in
            { skill with
              skill_description =
                Some
                  (match skill.skill_description with
                   | Some description -> id ^ " · " ^ description
                   | None -> id) }
        | None -> skill
      else skill)
    skills

type mention_match = {
  display_name_indices : int list option;
  match_score : int;
}

type match_tier = Tier_exact | Tier_prefix | Tier_fuzzy

let tier_rank = function Tier_exact -> 0 | Tier_prefix -> 1 | Tier_fuzzy -> 2

let fuzzy_match_query item query ~fuzzy_match =
  match fuzzy_match item.display_name query with
  | Some (indices, score) ->
      Some { display_name_indices = Some indices; match_score = score }
  | None ->
      let scores =
        List.filter_map
          (fun term ->
            if term = item.display_name then None
            else Option.map snd (fuzzy_match term query))
          item.search_terms
      in
      (match scores with
       | [] -> None
       | _ ->
           Some
             { display_name_indices = None;
               match_score = List.fold_left min max_int scores })

let match_tier item folded_query ~fold_for_match =
  let display_name = fold_for_match item.display_name in
  let insert_name =
    fold_for_match (strip_prefix ~prefix:"$" item.insert_text)
  in
  if display_name = folded_query || insert_name = folded_query then
    Tier_exact
  else if starts_with ~prefix:folded_query display_name
          || starts_with ~prefix:folded_query insert_name
  then Tier_prefix
  else Tier_fuzzy

type scroll_state = { selected_idx : int option; scroll_top : int }

let clamp_selection state len =
  let selected_idx =
    match state.selected_idx with
    | Some idx when len > 0 -> Some (min idx (len - 1))
    | Some _ -> None
    | None -> if len > 0 then Some 0 else None
  in
  { state with selected_idx }

type skill_popup = {
  query : string;
  mentions : mention_item list;
  frequencies : (string * int) list;
  plugin_cache_roots : string list;
  skill_state : scroll_state;
}

let plugin_skill_key popup path =
  let relative =
    List.find_map
      (fun root ->
        let root =
          if String.ends_with ~suffix:"/" root then root else root ^ "/"
        in
        if starts_with ~prefix:root path then
          Some
            (String.sub path (String.length root)
               (String.length path - String.length root))
        else None)
      popup.plugin_cache_roots
  in
  match relative with
  | None -> None
  | Some relative -> (
      match String.split_on_char '/' relative with
      | marketplace :: plugin :: _version :: rest
        when rest <> []
             && List.nth rest (List.length rest - 1) = "SKILL.md" ->
          Some
            ("plugin-skill://" ^ marketplace ^ "/" ^ plugin ^ "/*/"
             ^ String.concat "/" rest)
      | _ -> None)

let with_frequencies_skill popup ~codex_home ~canonical_root ~frequencies =
  let popup =
    match codex_home with
    | None -> popup
    | Some home ->
        let root = home ^ "/plugins/cache" in
        let roots =
          (match canonical_root root with
           | Some canonical -> [ canonical ]
           | None -> [])
          @ [ root ]
        in
        { popup with plugin_cache_roots = popup.plugin_cache_roots @ roots }
  in
  let frequencies =
    List.fold_left
      (fun acc (path, count) ->
        let key =
          Option.value (plugin_skill_key popup path) ~default:path
        in
        let prev = Option.value (List.assoc_opt key acc) ~default:0 in
        (key, prev + count) :: List.remove_assoc key acc)
      popup.frequencies frequencies
  in
  { popup with frequencies }

let filtered_skill popup ~fuzzy_match ~fold_for_match =
  let filter = trim popup.query in
  let folded_filter = fold_for_match filter in
  let matches =
    List.filter_map
      (fun (idx, mention) ->
        if filter = "" then Some (idx, None, 0)
        else
          Option.map
            (fun m -> (idx, m.display_name_indices, m.match_score))
            (fuzzy_match_query mention filter ~fuzzy_match))
      (List.mapi (fun i m -> (i, m)) popup.mentions)
  in
  let key (idx, indices, score) =
    let mention = List.nth popup.mentions idx in
    let tier =
      if filter = "" then Tier_fuzzy
      else match_tier mention folded_filter ~fold_for_match
    in
    let frequency =
      match mention.path with
      | Some path ->
          let key =
            Option.value (plugin_skill_key popup path) ~default:path
          in
          Option.value (List.assoc_opt key popup.frequencies) ~default:0
      | None -> 0
    in
    ( tier_rank tier, -frequency, indices = None, score,
      mention.sort_rank, mention.display_name )
  in
  List.stable_sort (fun a b -> compare (key a) (key b)) matches

let filtered_items_skill popup ~fuzzy_match ~fold_for_match =
  List.map (fun (idx, _, _) -> idx)
    (filtered_skill popup ~fuzzy_match ~fold_for_match)

let selected_mention popup ~fuzzy_match ~fold_for_match =
  let matches = filtered_items_skill popup ~fuzzy_match ~fold_for_match in
  Option.bind popup.skill_state.selected_idx (fun idx ->
      Option.bind (List.nth_opt matches idx) (fun mention_idx ->
          List.nth_opt popup.mentions mention_idx))

let set_mentions popup mentions ~fuzzy_match ~fold_for_match =
  if popup.mentions = mentions then popup
  else
    let selected =
      selected_mention popup ~fuzzy_match ~fold_for_match
    in
    let popup = { popup with mentions } in
    let popup =
      match selected with
      | Some selected -> (
          let filtered =
            filtered_items_skill popup ~fuzzy_match ~fold_for_match
          in
          let rec pos i = function
            | [] -> None
            | idx :: rest ->
                let item = List.nth popup.mentions idx in
                if item.path = selected.path
                   && (item.path <> None
                       || item.insert_text = selected.insert_text)
                then Some i
                else pos (i + 1) rest
          in
          match pos 0 filtered with
          | Some index ->
              { popup with
                skill_state =
                  { popup.skill_state with selected_idx = Some index } }
          | None -> popup)
      | None -> popup
    in
    let len =
      List.length (filtered_items_skill popup ~fuzzy_match ~fold_for_match)
    in
    { popup with skill_state = clamp_selection popup.skill_state len }

type display_row = {
  row_name : string;
  row_name_prefix : string;
  row_match_indices : int list option;
  row_description : string option;
  row_category_tag : string option;
  row_is_disabled : bool;
  row_disabled_reason : string option;
}

let truncate_text text len =
  if String.length text <= len then text
  else if len <= 1 then String.sub text 0 (max 0 len)
  else String.sub text 0 (len - 1) ^ "…"

let rows_from_matches_skill popup matches =
  List.mapi
    (fun visible_idx (idx, indices, _score) ->
      let mention = List.nth popup.mentions idx in
      { row_name =
          truncate_text mention.display_name mention_name_truncate_len;
        row_name_prefix =
          (if popup.skill_state.selected_idx = Some visible_idx then "› "
           else "  ");
        row_match_indices = indices;
        row_description =
          (match mention.description with
           | Some description when description <> "" -> Some description
           | _ -> None);
        row_category_tag = mention.category_tag;
        row_is_disabled = false; row_disabled_reason = None })
    matches

let calculate_required_height_skill popup ~fuzzy_match ~fold_for_match =
  let rows =
    rows_from_matches_skill popup
      (filtered_skill popup ~fuzzy_match ~fold_for_match)
  in
  let visible = max 1 (min max_popup_rows (List.length rows)) in
  visible + 3

let skill_popup_hint_line = "enter insert · esc close"

(* ---- command_popup.rs ---- *)

let alias_commands = [ ("quit", "exit"); ("btw", "side") ]
let command_column_width = ("auto_all_rows", None)

type command_item =
  | Item_builtin of string
  | Item_service_tier of { tier_name : string; tier_description : string }

let command_name = function
  | Item_builtin name -> name
  | Item_service_tier { tier_name; _ } -> tier_name

type command_popup_flags = {
  disconnected : bool;
  collaboration_modes_enabled : bool;
  connectors_enabled : bool;
  plugins_command_enabled : bool;
  token_activity_command_enabled : bool;
  service_tier_commands_enabled : bool;
  daybreak_command_description : string option;
  goal_command_enabled : bool;
  persistent_command_description : string option;
  pets_command_enabled : bool;
  dots_enabled : bool;
  voice_command_enabled : bool;
  worktrees_enabled : bool;
  windows_degraded_sandbox_active : bool;
  side_conversation_active : bool;
}

type command_popup = {
  popup_disconnected : bool;
  command_filter : string option;
  commands : command_item list;
  popup_side_conversation_active : bool;
  command_state : scroll_state;
  model_command_description : string option;
  persistent_command_description : string option;
  daybreak_command_description : string option;
}

let with_frequencies_command popup frequencies =
  let frequencies =
    List.fold_left
      (fun acc (alias, primary) ->
        let count =
          Option.value (List.assoc_opt alias acc) ~default:0
          + Option.value (List.assoc_opt primary acc) ~default:0
        in
        (primary, count)
        :: (alias, count)
        :: List.remove_assoc primary (List.remove_assoc alias acc))
      frequencies alias_commands
  in
  (* Stable sort keeps menu order for ties. *)
  { popup with
    commands =
      List.stable_sort
        (fun a b ->
          compare
            (Option.value
               (List.assoc_opt (command_name b) frequencies)
               ~default:0)
            (Option.value
               (List.assoc_opt (command_name a) frequencies)
               ~default:0))
        popup.commands }

let requires_explicit_selection = function
  | Item_builtin ("exit" | "quit" | "logout") -> true
  | _ -> false

let unavailable_reason popup item ~available_when_disconnected
    ~available_in_side_conversation =
  if popup.popup_disconnected
     && not
          (match item with
           | Item_builtin name -> available_when_disconnected name
           | Item_service_tier _ -> false)
  then Some "requires a server connection"
  else if popup.popup_side_conversation_active
          && not
               (match item with
                | Item_builtin name -> available_in_side_conversation name
                | Item_service_tier _ -> false)
  then Some "not available in a side conversation"
  else None

let filtered_command popup ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  let filter = Option.value popup.command_filter ~default:"" in
  if filter = "" then
    List.filter_map
      (fun command ->
        let is_alias =
          match command with
          | Item_builtin name ->
              List.exists (fun (alias, _) -> alias = name) alias_commands
          | Item_service_tier _ -> false
        in
        if is_alias then None
        else if
          unavailable_reason popup command ~available_when_disconnected
            ~available_in_side_conversation
          <> None
        then None
        else Some (command, None))
      popup.commands
  else
    let filter_lower = String.lowercase_ascii filter in
    let filter_chars = String.length filter in
    let exact, prefix =
      List.fold_left
        (fun (exact, prefix) command ->
          match match_command_name (command_name command) filter_lower with
          | Some `Exact ->
              (exact @ [ (command, Some (List.init filter_chars (fun i -> i))) ],
               prefix)
          | Some `Prefix ->
              (exact,
               prefix
               @ [ (command, Some (List.init filter_chars (fun i -> i))) ])
          | None -> (exact, prefix))
        ([], []) popup.commands
    in
    let out = exact @ prefix in
    if popup.popup_side_conversation_active || popup.popup_disconnected
    then
      List.stable_sort
        (fun (a, _) (b, _) ->
          compare
            (unavailable_reason popup a ~available_when_disconnected
               ~available_in_side_conversation
             <> None)
            (unavailable_reason popup b ~available_when_disconnected
               ~available_in_side_conversation
             <> None))
        out
    else out

let filtered_items_command popup ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  List.map fst
    (filtered_command popup ~available_when_disconnected
       ~available_in_side_conversation ~match_command_name)

let current_item popup ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  Option.bind popup.command_state.selected_idx (fun idx ->
      List.nth_opt
        (filtered_items_command popup ~available_when_disconnected
           ~available_in_side_conversation ~match_command_name)
        idx)

let restore_selection popup selected ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  let items =
    filtered_items_command popup ~available_when_disconnected
      ~available_in_side_conversation ~match_command_name
  in
  let rec pos i = function
    | [] -> None
    | item :: rest ->
        if Some item = selected then Some i else pos (i + 1) rest
  in
  { popup with
    command_state =
      { selected_idx = pos 0 items; scroll_top = 0 } }

let set_disconnected popup disconnected ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  let selected =
    current_item popup ~available_when_disconnected
      ~available_in_side_conversation ~match_command_name
  in
  (* Never retarget a pending Enter. *)
  restore_selection
    { popup with popup_disconnected = disconnected }
    selected ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name

let on_composer_text_change popup text ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  let first_line =
    match String.split_on_char '\n' text with
    | first :: _ -> first
    | [] -> ""
  in
  let filter =
    match strip_prefix ~prefix:"/" first_line with
    | rest when rest <> first_line -> (
        match
          List.filter (fun w -> w <> "")
            (String.split_on_char ' ' rest)
        with
        | first :: _ -> first
        | [] -> "")
    | _ -> ""
  in
  if popup.command_filter = Some filter then popup
  else
    let popup =
      { popup with command_filter = Some filter;
                   command_state = { selected_idx = None; scroll_top = 0 } }
    in
    let items =
      filtered_items_command popup ~available_when_disconnected
        ~available_in_side_conversation ~match_command_name
    in
    match items with
    | first :: _
      when requires_explicit_selection first
           && String.lowercase_ascii filter
              <> String.lowercase_ascii (command_name first) ->
        popup
    | _ ->
        { popup with
          command_state =
            clamp_selection popup.command_state (List.length items) }

let blocks_submit_fallback popup ~available_when_disconnected
    ~available_in_side_conversation ~match_command_name =
  (popup.popup_disconnected || popup.command_state.selected_idx = None)
  && filtered_items_command popup ~available_when_disconnected
       ~available_in_side_conversation ~match_command_name
     <> []

let rows_from_matches_command popup matches ~available_when_disconnected
    ~available_in_side_conversation ~description_of =
  List.mapi
    (fun index (item, indices) ->
      let description =
        match item with
        | Item_builtin "feedback" when popup.popup_disconnected ->
            "show the current thread ID"
        | Item_builtin "model" ->
            Option.value popup.model_command_description
              ~default:(description_of item)
        | Item_builtin "goal"
          when popup.persistent_command_description <> None ->
            "use persistent mode for long-running tasks"
        | Item_builtin "persistent" ->
            Option.value popup.persistent_command_description
              ~default:(description_of item)
        | Item_builtin "daybreak" ->
            Option.value popup.daybreak_command_description
              ~default:(description_of item)
        | _ -> description_of item
      in
      let disabled_reason =
        unavailable_reason popup item ~available_when_disconnected
          ~available_in_side_conversation
      in
      { row_name = "/" ^ command_name item;
        row_name_prefix =
          (if popup.command_state.selected_idx = Some index
              && disabled_reason = None
           then "› "
           else "  ");
        row_match_indices =
          Option.map (List.map (fun i -> i + 1)) indices;
        row_description = Some description; row_category_tag = None;
        row_is_disabled = disabled_reason <> None;
        row_disabled_reason = disabled_reason })
    matches

let calculate_required_height_command popup width
    ~available_when_disconnected ~available_in_side_conversation
    ~match_command_name ~description_of ~measure_rows_height =
  let rows =
    rows_from_matches_command popup
      (filtered_command popup ~available_when_disconnected
         ~available_in_side_conversation ~match_command_name)
      ~available_when_disconnected ~available_in_side_conversation
      ~description_of
  in
  measure_rows_height rows popup.command_state max_popup_rows width
    command_column_width

let unselected_tab_completion popup items ~available_when_disconnected
    ~available_in_side_conversation =
  match items with
  | [ item ] ->
      if popup.command_state.selected_idx = None
         && (match popup.command_filter with
             | Some filter -> filter <> ""
             | None -> false)
         && requires_explicit_selection item
         && unavailable_reason popup item ~available_when_disconnected
              ~available_in_side_conversation
            = None
      then Some item
      else None
  | _ -> None
