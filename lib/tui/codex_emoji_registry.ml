(* Newer-RGI / GitHub-shortcode registration +
   reactions picker construction, round 10.
   Upstream: codex-rs/tui at 52baeae, src/dot/reactions.rs
   (CHOICES, picker(), choice search values) and
   src/dot/typing.rs (emojis::get validity gate), over
   emojis 0.9.1 (Cargo.toml/Cargo.lock).  The crate's
   emoji data is newer than the local UCD 15.1 pin
   (Codex_emoji_rgi) and its GitHub shortcodes have no
   UCD source at any version; the crate source is not
   vendored and the hard rule bans network access, so
   this module transcribes everything the upstream tree
   itself evidences and registers the rest as absence --
   nothing is invented:
   - the only shortcodes evidenced in-tree are
     :thumbsup: and :+1: for U+1F44D, from the picker
     search test in dot/dot_tests.rs;
   - ":sparkles: :tada:" in markdown_render_tests.rs is
     literal markdown fixture text, not shortcode data,
     and is NOT registered as aliases;
   - every other alias, and every RGI sequence newer
     than 15.1, is Absent_at_pin: locally
     indistinguishable from not-an-emoji, which is
     exactly the registered delta (Codex_ucd_delta).
   ococ reuse: no emoji table in ococ lib (mini/notty/
   permission/tui_util are paint/editor/grapheme);
   Codex_emoji_rgi get/iter/skin_tone_variants and
   Codex_ucd_delta picker_search_value are reused, per
   CONTRACT section 6.  Note Codex_analytics_backtrack_panels carries an
   older CHOICES transcription; the list below is the
   52baeae one and supersedes it. *)

module ER = Codex_emoji_rgi
module UD = Codex_ucd_delta

let picker_id = "dot-reaction" (* reactions::PICKER_ID *)
let latest_hint = "+ react to latest" (* reactions::LATEST_HINT *)

(* reactions.rs CHOICES verbatim: (emoji, name, aliases).
   Order is picker order. *)
let choices =
  [ ("👍", "Thumbs up", "like yes approve");
    ("❤️", "Heart", "love");
    ("🙌", "Raised hands", "hooray yay celebrate");
    ("😂", "Laugh", "funny joy tears");
    ("😢", "Cry", "sad crying");
    ("😮", "Surprise", "wow surprised");
    ("🫡", "Salute", "saluting face") ]

(* ---- shortcode registry (in-tree evidence only) ---- *)

type shortcode_entry = {
  alias : string; (* without the surrounding colons *)
  emoji : string;
  source : string;
}

let known_shortcodes =
  [ { alias = "thumbsup"; emoji = "👍";
      source = "dot/dot_tests.rs picker search test" };
    { alias = "+1"; emoji = "👍";
      source = "dot/dot_tests.rs picker search test" } ]

(* What is deliberately not registered, and why. *)
let unregistered_shortcode_mentions =
  [ (":sparkles: :tada:",
     "markdown_render_tests.rs fixture text; no alias \
      mapping evidenced");
    ("rocket",
     "dot_tests.rs search query matched by CLDR name, \
      not a shortcode") ]

type shortcode_lookup =
  | Known_shortcode of shortcode_entry
  | Absent_shortcode (* may exist in emojis 0.9.1; no local source *)

let lookup_shortcode alias =
  match List.find_opt (fun e -> e.alias = alias) known_shortcodes with
  | Some entry -> Known_shortcode entry
  | None -> Absent_shortcode

(* Emoji::shortcodes() at the evidence level: known
   aliases for this emoji, in registry order.  Upstream
   returns the crate's full GitHub alias list; the
   difference is the registered delta, and it only
   affects picker search matching on ":alias:" tokens. *)
let shortcodes_of emoji =
  List.filter_map
    (fun e -> if e.emoji = emoji then Some e.alias else None)
    known_shortcodes

(* emojis::get_by_shortcode shape: exact alias, no
   colons.  Only evidenced aliases resolve. *)
let get_by_shortcode alias =
  match lookup_shortcode alias with
  | Known_shortcode entry -> ER.get entry.emoji
  | Absent_shortcode -> None

(* Search-token shape appended per shortcode in
   reactions.rs: " :{alias}:". *)
let shortcode_search_token alias = " :" ^ alias ^ ":"

(* ---- picker construction (reactions::picker) ---- *)

type picker_item = {
  display_name : string; (* "{emoji}  {name}", or name for remove *)
  search_value : string;
  description : string option; (* Remove / Retry delivery *)
  is_current : bool;
  dismiss_on_select : bool;
  reaction : string option; (* payload; None = remove *)
}

(* choice(): search = "{emoji} {name} {aliases}" plus,
   when emojis::get succeeds, " {CLDR name}" and one
   " :{alias}:" per shortcode.  A selected emoji's
   payload is None (remove) unless delivery is
   unconfirmed, when selecting retries the same emoji. *)
let choice ~current ~unconfirmed ~shortcodes_of_emoji emoji name aliases =
  let selected = current = Some emoji in
  let reaction =
    if emoji <> "" && ((not selected) || unconfirmed) then Some emoji
    else None
  in
  let search =
    UD.picker_search_value ~emoji ~name ~aliases
      ~shortcodes:(shortcodes_of_emoji emoji)
  in
  { display_name =
      (if emoji = "" then name else emoji ^ "  " ^ name);
    search_value = search;
    description =
      (if selected then
         Some (if unconfirmed then "Retry delivery" else "Remove")
       else None);
    is_current = selected;
    dismiss_on_select = true;
    reaction }

(* common list: CHOICES, with the viewer's current
   reaction inserted at the front when emojis::get
   recognises it and it is not already a choice (name =
   CLDR name, aliases = ""), and a remove entry appended
   whenever there is a current reaction at all -- even
   one get() does not recognise (e.g. newer RGI: the
   remove entry appears, the insert does not). *)
let common_choices current =
  let common = ref choices in
  (match current with
   | Some current_emoji ->
       (match ER.get current_emoji with
        | Some info
          when not (List.exists (fun (e, _, _) -> e = current_emoji) !common) ->
            common := (current_emoji, info.ER.name, "") :: !common
        | _ -> ());
       common := !common @ [ ("", "Remove my reaction", "clear delete") ]
   | None -> ());
  !common

(* Emoji::skin_tones(): None when the emoji takes no
   modifier, otherwise base first then tone variants.
   reactions.rs chains skip(1) -- the variants only. *)
let skin_tones emoji =
  match ER.skin_tone_variants emoji with
  | [] -> None
  | variants -> Some (emoji :: variants)

(* items = common choices; search_items = common choices
   plus every iter() entry and its skin-tone variants
   (skip(1)) that is not already a common choice.
   Dedup is against common ONLY: a tone variant appears
   twice in search_items when it is both a variant of
   its base and its own iter() entry -- transcribed,
   not cleaned up.  initial_selected_idx points at the
   current item only when delivery is unconfirmed. *)
type picker = {
  items : picker_item list;
  search_items : picker_item list;
  initial_selected_idx : int option;
  is_searchable : bool;
  auto_number_shortcuts : bool;
  search_placeholder : string;
}

let build_picker ~current ~unconfirmed =
  let common = common_choices current in
  let make (emoji, name, aliases) =
    choice ~current ~unconfirmed ~shortcodes_of_emoji:shortcodes_of
      emoji name aliases
  in
  let items = List.map make common in
  let search_items = ref (List.rev (List.map make common)) in
  List.iter
    (fun (info : ER.emoji_info) ->
      let variants =
        match skin_tones info.ER.as_str with
        | Some (_base :: variants) -> variants
        | _ -> []
      in
      List.iter
        (fun entry ->
          if not (List.exists (fun (e, _, _) -> e = entry) common) then begin
            let name =
              match ER.get entry with
              | Some entry_info -> entry_info.ER.name
              | None -> info.ER.name
            in
            search_items :=
              choice ~current ~unconfirmed
                ~shortcodes_of_emoji:shortcodes_of entry name ""
              :: !search_items
          end)
        (info.ER.as_str :: variants))
    (ER.iter ());
  let initial_selected_idx =
    if not unconfirmed then None
    else
      let rec find i = function
        | [] -> None
        | item :: rest ->
            if item.is_current then Some i else find (i + 1) rest
      in
      find 0 items
  in
  { items;
    search_items = List.rev !search_items;
    initial_selected_idx;
    is_searchable = true;
    auto_number_shortcuts = false;
    search_placeholder = "Search or paste emoji" }

(* Message::set_reaction: insert or remove the actor's
   entry; the reactions map itself is created on demand
   and never deleted when emptied. *)
let set_reaction reactions actor emoji =
  let reactions =
    List.filter (fun (a, _) -> a <> actor) reactions
  in
  match emoji with
  | Some e -> reactions @ [ (actor, e) ]
  | None -> reactions

(* ---- typing gate (dot/typing.rs) ---- *)

(* Inline label emoji: image.emoji wins when image.type
   is "emoji" AND emojis::get accepts it; otherwise
   inline.emoji through the same gate; the stored value
   is the crate's canonical as_str.  A newer-RGI payload
   fails both arms locally and the label drops its
   emoji -- registered delta, not a parse error. *)
let typing_label_emoji ~image_type ~image_emoji ~inline_emoji =
  let gated = function
    | Some s -> Option.map (fun (info : ER.emoji_info) -> info.ER.as_str) (ER.get s)
    | None -> None
  in
  match
    if image_type = Some "emoji" then gated image_emoji else None
  with
  | Some _ as hit -> hit
  | None -> gated inline_emoji

(* Heartbeat lifetimes by shape (typing.rs): inline
   label 6s, tool typing 30s, plain typing 8s. *)
let heartbeat_seconds ~has_inline_label ~tool_typing =
  if has_inline_label then 6 else if tool_typing then 30 else 8

(* ---- newer-RGI registration ---- *)

(* Classification of a candidate sequence against the
   pin.  Absent_may_be_newer is the honest answer for
   anything not in the 15.1 tables: it may be a newer
   RGI sequence, a newer qualification of a known
   sequence, or not emoji at all. *)
type candidate_class =
  | Rgi_at_pin of ER.emoji_info
  | Known_non_rgi_at_pin of ER.qualification
  | Absent_may_be_newer

let classify_candidate s =
  match ER.get s with
  | Some info -> Rgi_at_pin info
  | None ->
      (match ER.qualification s with
       | ER.Not_emoji_sequence -> Absent_may_be_newer
       | q -> Known_non_rgi_at_pin q)

(* Per-surface consequence of a newer RGI sequence,
   transcribed from the call sites. *)
let newer_rgi_consequences =
  [ ("emojis::get (typing gate)",
     "payload emoji dropped; label keeps text only");
    ("emojis::get (reactions current insert)",
     "current reaction not inserted at picker front; \
      remove entry still appended");
    ("emojis::iter (picker search_items)",
     "sequence absent from search; CLDR order of \
      neighbours shifts when it appears");
    ("Emoji::shortcodes (picker search)",
     "no :alias: tokens locally for any emoji beyond \
      the two evidenced aliases");
    ("Emoji::name (choice search/display)",
     "CLDR name unavailable; common-choice names are \
      the hardcoded CHOICES names") ]

(* The registration form an upgrade fills in: exactly
   the fields emojis 0.9.1 would supply, so obtaining
   the crate data (post-hard-rule) is a data drop, not
   a redesign.  Empty today by construction. *)
type newer_rgi_entry = {
  sequence : string;
  cldr_name : string;
  group : string;
  subgroup : string;
  shortcodes : string list;
  skin_tone_variants : string list;
}

let newer_rgi_entries : newer_rgi_entry list = []

let registry_is_honest =
  newer_rgi_entries = []
  && List.for_all
       (fun e -> ER.get e.emoji <> None)
       known_shortcodes
