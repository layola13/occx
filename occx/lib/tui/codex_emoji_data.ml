(* emoji-data table semantics, round 15: the
   emojis 0.9.1 crate surface as consumed by the TUI.

   Upstream: codex-rs/tui at 52baeae, Cargo.toml
   emojis = "0.9.1" (Cargo.lock: phf 0.13.1), consumed
   at exactly two sites (grep-verified round 11):
   src/dot/reactions.rs (get / iter / skin_tones /
   name / shortcodes in picker construction) and
   src/dot/typing.rs (get as a validity gate, as_str
   as canonicalization).  The crate source is not
   vendored and the hard rule bans network access
   until 2026-12-24 07:36 CST, so the table body
   here is the local UCD 15.1 RGI table
   (Codex_emoji_rgi) plus the round-10 evidenced
   shortcodes (Codex_emoji_registry); everything the
   crate would add beyond that pin is registered as
   absence with deciding goldens, never invented.
   This module transcribes the table semantics: API
   shape, iteration order, skin-tone variant shape,
   picker search construction, typing gate, and
   invariants computed over the actual table.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ has no emoji table (mini/notty/
   permission/tui_util are paint/popup/editor/
   grapheme).  Reused in code: Codex_emoji_rgi
   get/iter/skin_tone_variants/qualification,
   Codex_emoji_registry choices/known_shortcodes,
   Codex_emoji_registration evidence gates,
   Codex_grapheme_emoji_sequence modifier-base
   predicate.  Estimate: 0 lines moved. *)

module ER = Codex_emoji_rgi
module REG = Codex_emoji_registry
module GE = Codex_grapheme_emoji_sequence

(* ---- crate pin ---- *)

let crate_name = "emojis"
let crate_version = "0.9.1"
let crate_dependency = "phf 0.13.1"
(* perfect-hash table: get/get_by_shortcode are
   exact-key lookups, no normalization, no prefix
   matching, no case folding *)
let local_table_pin = "UCD emoji 15.1 (Codex_emoji_rgi)"

(* ---- API shape (as consumed) ---- *)

type emoji = {
  as_str : string;
  name : string; (* CLDR name *)
  shortcodes : string list;
  skin_tones : emoji list option;
  (* None: takes no modifier.  Some (base :: five
     variants): reactions.rs does
     skin_tones().into_iter().flatten().skip(1),
     so element 0 is the unmodified base itself *)
  group : string;
  subgroup : string;
  index : int; (* CLDR / iter order position *)
}

let rec emoji_of_info (info : ER.emoji_info) =
  let variants = ER.skin_tone_variants info.ER.as_str in
  { as_str = info.ER.as_str;
    name = info.ER.name;
    shortcodes = REG.shortcodes_of info.ER.as_str;
    skin_tones =
      (match variants with
       | [] -> None
       | _ ->
           Some
             (emoji_of_info info
              :: List.filter_map
                   (fun v ->
                     match ER.get v with
                     | Some vi -> Some (emoji_of_info vi)
                     | None -> None)
                   variants));
    group = info.ER.group;
    subgroup = info.ER.subgroup;
    index = info.ER.index }

(* emojis::get: exact fully-qualified RGI sequence
   only.  Minimally-qualified / unqualified spellings
   (missing VS16), components, and newer-than-pin
   sequences are all None, indistinguishably. *)
let get s =
  match ER.get s with
  | Some info -> Some (emoji_of_info info)
  | None -> None

(* emojis::iter: RGI set in CLDR order.  Skin-tone
   variants are separate entries in this order AND
   reachable via skin_tones(); the picker dedups
   only against its common list, so a variant can
   appear both as its own iter entry and chained
   from its base -- search_items may contain
   duplicates by construction upstream. *)
let iter () = List.map emoji_of_info (ER.iter ())

(* emojis::get_by_shortcode is NOT consumed upstream
   (only Emoji::shortcodes() is); transcribed for
   table completeness over evidenced aliases. *)
let get_by_shortcode alias =
  match REG.get_by_shortcode alias with
  | Some info -> Some (emoji_of_info info)
  | None -> None

(* ---- picker construction (reactions.rs) ---- *)

(* choice(): search value is "{emoji} {name}
   {aliases}" plus, when emojis::get succeeds,
   " {CLDR name}" and " :{alias}:" per shortcode.
   Display name is "{emoji}  {name}" (two spaces),
   or the bare name for the empty-emoji remove row.
   Selecting the current reaction removes it
   (reaction None) unless unconfirmed, where it
   retries delivery; description mirrors that. *)
type picker_choice = {
  display_name : string;
  search_value : string;
  description : string option;
  is_current : bool;
  reaction : string option;
  dismiss_on_select : bool;
}

let picker_choice ~current ~unconfirmed (emoji, name, aliases) =
  let selected = current = Some emoji in
  let reaction =
    if emoji <> "" && ((not selected) || unconfirmed) then
      Some emoji
    else None
  in
  let search = ref (emoji ^ " " ^ name ^ " " ^ aliases) in
  (match get emoji with
   | Some info ->
       search := !search ^ " " ^ info.name;
       List.iter
         (fun alias ->
           search := !search ^ REG.shortcode_search_token alias)
         info.shortcodes
   | None -> ());
  { display_name =
      (if emoji = "" then name else emoji ^ "  " ^ name);
    search_value = !search;
    description =
      (if selected then
         Some (if unconfirmed then "Retry delivery" else "Remove")
       else None);
    is_current = selected;
    reaction;
    dismiss_on_select = true }

(* picker() common list: CHOICES verbatim; a current
   reaction not in CHOICES is inserted at the FRONT
   with its CLDR name (only when emojis::get knows
   it -- an unknown current emoji gets no row of its
   own but still gets the remove row); the remove
   row ("", "Remove my reaction", "clear delete")
   is appended whenever there is a current reaction.
   initial_selected_idx points at the current row
   only when unconfirmed. *)
let common_choices current =
  let common = REG.choices in
  match current with
  | None -> common
  | Some cur ->
      let common =
        match get cur with
        | Some info
          when not (List.exists (fun (e, _, _) -> e = cur) common) ->
            (cur, info.name, "") :: common
        | _ -> common
      in
      common @ [ ("", "Remove my reaction", "clear delete") ]

let initial_selected_idx ~unconfirmed choices =
  if not unconfirmed then None
  else
    let rec go i = function
      | [] -> None
      | c :: rest -> if c.is_current then Some i else go (i + 1) rest
    in
    go 0 choices

(* search_items: common suggestions first, then every
   iter() entry and its skin-tone variants (skip
   base) not already in common, each as a choice
   with CLDR name and no aliases.  Membership test
   is against common only, not against already-added
   search items. *)
let search_item_emoji_strings current =
  let common = common_choices current in
  let in_common s = List.exists (fun (e, _, _) -> e = s) common in
  let from_iter =
    List.concat_map
      (fun e ->
        let variants =
          match e.skin_tones with
          | None -> []
          | Some (_base :: rest) -> rest
          | Some [] -> []
        in
        List.filter_map
          (fun entry ->
            if in_common entry.as_str then None
            else Some entry.as_str)
          (e :: variants))
      (iter ())
  in
  List.map (fun (e, _, _) -> e) common @ from_iter

(* Picker view constants. *)
let picker_id = REG.picker_id
let latest_hint = REG.latest_hint
let search_placeholder = "Search or paste emoji"
let picker_searchable = true
let picker_auto_number_shortcuts = false

(* ---- typing gate (typing.rs) ---- *)

(* Inline label emoji: image.emoji counts only when
   image.type = "emoji"; that candidate is tried
   first, then inline.emoji; each must pass
   emojis::get, and the stored value is the crate's
   canonical as_str (identity for exact matches --
   get never normalizes a minimally-qualified
   spelling into acceptance). *)
let typing_emoji ~image_type ~image_emoji ~inline_emoji =
  let first =
    match (image_type, image_emoji) with
    | Some "emoji", Some e -> get e
    | _ -> None
  in
  let chosen =
    match first with
    | Some _ as v -> v
    | None -> (
        match inline_emoji with
        | Some e -> get e
        | None -> None)
  in
  match chosen with Some e -> Some e.as_str | None -> None

(* ---- table invariants over the actual table ---- *)

(* These are computed, not asserted from memory:
   each is a predicate the integrator/selftest can
   evaluate post-hard-rule; transcription does not
   run them. *)

let table_count = ER.rgi_count

let iter_indices_sequential =
  let rec go i = function
    | [] -> true
    | e :: rest -> e.index = i && go (i + 1) rest
  in
  go 0 (iter ())

let iter_strings_unique =
  let strs = List.map (fun e -> e.as_str) (iter ()) in
  List.length strs = List.length (List.sort_uniq compare strs)

(* Every iter entry round-trips through get to the
   same index: the sorted index and the CLDR table
   agree. *)
let get_iter_roundtrip =
  List.for_all
    (fun e ->
      match get e.as_str with
      | Some g -> g.index = e.index && g.name = e.name
      | None -> false)
    (iter ())

(* Skin-tone shape: Some lists have exactly six
   entries (base + five tones in tone order), every
   variant is itself RGI, carries exactly the
   expected tone, and strips back to the base. *)
let skin_tone_shape_ok =
  List.for_all
    (fun e ->
      match e.skin_tones with
      | None -> ER.skin_tone_variants e.as_str = []
      | Some entries ->
          List.length entries = 6
          && (List.hd entries).as_str = e.as_str
          && List.for_all
               (fun v -> ER.without_skin_tones v.as_str
                         = Some e.as_str)
               (List.tl entries))
    (iter ())

(* Qualification partition: RGI entries are
   Fully_qualified; the minimally/unqualified/
   component sets are disjoint from RGI and from
   each other in membership outcome (qualification
   returns exactly one class). *)
let qualification_partition_ok =
  List.for_all
    (fun e -> ER.qualification e.as_str = ER.Fully_qualified)
    (iter ())

(* Sequence-type sets are subsets of RGI (basic /
   keycap / flag / tag / modifier / ZWJ), counted
   from the generated tables. *)
let sequence_type_counts =
  [ ("basic", ER.basic_emoji_count);
    ("keycap", ER.keycap_count);
    ("flag", ER.flag_count);
    ("tag", ER.tag_count);
    ("modifier", ER.modifier_sequence_count);
    ("zwj", ER.zwj_sequence_count);
    ("minimally_qualified", ER.minimally_qualified_count);
    ("unqualified", ER.unqualified_count);
    ("component", ER.component_count) ]

(* CHOICES all resolve in the table except none:
   every common reaction is a known emoji, so its
   search value always gains the CLDR name. *)
let choices_all_known =
  List.for_all (fun (e, _, _) -> get e <> None) REG.choices

(* Evidenced shortcodes resolve and round-trip:
   :thumbsup: and :+1: both name U+1F44D, and its
   shortcodes() contains both in registry order. *)
let evidenced_shortcodes_ok =
  (match get_by_shortcode "thumbsup" with
   | Some e -> e.as_str = "👍"
   | None -> false)
  && (match get_by_shortcode "+1" with
      | Some e -> e.as_str = "👍"
      | None -> false)
  && (match get "👍" with
      | Some e -> e.shortcodes = [ "thumbsup"; "+1" ]
      | None -> false)

(* ---- delta registration vs the crate ---- *)

type table_delta =
  | Newer_rgi_sequences
    (* crate data newer than 15.1: sequences get()
       accepts upstream that are None here; picker
       search misses them, typing gate drops them *)
  | Full_github_shortcodes
    (* shortcodes() upstream is the full GitHub list;
       here only evidenced aliases, so ":alias:"
       search tokens are missing for the rest *)
  | Crate_name_spelling
    (* CLDR name revisions after 15.1 would change
       search values and inserted-current row names *)
  | Iter_order_newer
    (* new sequences interleave in CLDR order, never
       append; search_items order shifts accordingly *)

let table_deltas =
  [ Newer_rgi_sequences; Full_github_shortcodes;
    Crate_name_spelling; Iter_order_newer ]

(* What does NOT delta: get exactness, skin_tones
   shape, picker construction, typing gate, CHOICES
   order, remove-row and retry semantics -- those
   are upstream code, transcribed above. *)

(* ---- corners ---- *)

let corner_get_exactness =
  get "" = None
  && get "a" = None
  && get "👍" <> None
  && get "👍🏽" <> None
(* modifier sequence is its own RGI entry *)
  && get "❤" = None
(* bare U+2764 without VS16 is not fully qualified *)
  && get "❤️" <> None

let corner_skin_tones =
  (match get "👍" with
   | Some e -> (
       match e.skin_tones with
       | Some entries -> List.length entries = 6
       | None -> false)
   | None -> false)
  && (match get "😂" with
      | Some e -> e.skin_tones = None
      | None -> false)
  && (match get "👍🏽" with
      | Some e -> e.skin_tones = None
      | None -> false)
(* already-toned entry takes no further variants *)

let corner_picker =
  let c =
    picker_choice ~current:(Some "👍") ~unconfirmed:false
      ("👍", "Thumbs up", "like yes approve")
  in
  c.is_current && c.reaction = None
  && c.description = Some "Remove"
  && c.display_name = "👍  Thumbs up"
  && (let c =
        picker_choice ~current:(Some "👍") ~unconfirmed:true
          ("👍", "Thumbs up", "like yes approve")
      in
      c.reaction = Some "👍"
      && c.description = Some "Retry delivery")
  && (let c =
        picker_choice ~current:(Some "👍") ~unconfirmed:false
          ("", "Remove my reaction", "clear delete")
      in
      c.display_name = "Remove my reaction"
      && c.reaction = None && not c.is_current)
  && common_choices None = REG.choices
  && List.length (common_choices (Some "👍"))
     = List.length REG.choices + 1
  && List.length (common_choices (Some "🚀"))
     = List.length REG.choices + 2
(* unknown-to-CHOICES current inserts at front *)

let corner_typing =
  typing_emoji ~image_type:(Some "emoji")
    ~image_emoji:(Some "👍") ~inline_emoji:(Some "😂")
  = Some "👍"
  && typing_emoji ~image_type:(Some "photo")
       ~image_emoji:(Some "👍") ~inline_emoji:(Some "😂")
     = Some "😂"
  && typing_emoji ~image_type:None ~image_emoji:None
       ~inline_emoji:(Some "not-an-emoji") = None
  && typing_emoji ~image_type:(Some "emoji")
       ~image_emoji:(Some "❤") ~inline_emoji:None = None

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "emoji-crate-newer-rgi-membership";
      source = "emojis 0.9.1 crate source (post-hard-rule)";
      probe = "sequences added after emoji 15.1";
      pinned =
        "absent at pin: get None, picker/typing treat \
         as not-an-emoji";
      alternative =
        "crate accepts; registration intake adds them \
         in CLDR order" };
    { id = "emoji-crate-shortcode-table";
      source = "emojis 0.9.1 crate source (post-hard-rule)";
      probe = "full GitHub alias list per emoji";
      pinned = "only :thumbsup: / :+1: evidenced";
      alternative = "every alias gains a search token" };
    { id = "emoji-crate-skin-tones-shape";
      source = "emojis 0.9.1 crate source / oracle picker";
      probe = "multi-person ZWJ skin_tones() entries";
      pinned =
        "base + five same-tone variants, mixed tones \
         only via iter";
      alternative = "mixed-tone combinations in skin_tones" };
    { id = "emoji-picker-search-duplicates";
      source = "oracle pty frame, reaction picker search";
      probe = "variant reachable via iter and via base";
      pinned = "duplicates kept; dedup only vs common";
      alternative = "search_items globally deduplicated" };
    { id = "emoji-typing-gate-canonical";
      source = "oracle / upstream typing tests";
      probe = "minimally-qualified inline emoji";
      pinned = "dropped: get exactness, no qualify()";
      alternative = "qualified to RGI and accepted" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)

let _ = GE.is_emoji_modifier_base
