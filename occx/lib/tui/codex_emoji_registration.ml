(* Newer-RGI / GitHub-shortcode registration semantics,
   round 11.  Upstream: codex-rs/tui at 52baeae; the
   emojis 0.9.1 crate is consumed at exactly two
   places (grep-verified): dot/reactions.rs
   (get/iter/skin_tones/name/shortcodes, picker
   construction transcribed round 10 in
   Codex_emoji_registry) and dot/typing.rs (get as
   validity gate).  The crate's data is newer than
   the local emoji 15.1 pin and its GitHub shortcodes
   have no UCD source at any version; the crate
   source is not vendored and the hard rule bans
   network access until 2026-12-24 07:36 CST.  Round
   10 registered the absence honestly (two evidenced
   aliases, empty newer-RGI form).  This module
   transcribes the registration semantics around that
   absence: what evidence may register an alias or a
   sequence, the form validation an intake must pass,
   how registered data would flow into every consumer
   surface, CLDR-order insertion (iter interleaves,
   never appends), skin-tone variant derivation
   rules, upgrade completeness against a sequence
   diff, and the deciding goldens.  Nothing is
   invented: every registry below starts from the
   round-10 evidence and the intake gates reject
   unsourced entries by construction.
   ococ reuse: no emoji table in ococ lib (mini/notty/
   permission/tui_util are paint/popup/editor/
   grapheme).  Reused: Codex_emoji_rgi get/iter/
   qualification/skin_tone_variants, Codex_emoji_
   registry choices/picker/known_shortcodes,
   Codex_ucd_delta delta kinds + sequence diff,
   Codex_golden_registry provenance gate, per
   CONTRACT section 6. *)

module ER = Codex_emoji_rgi
module REG = Codex_emoji_registry
module UD = Codex_ucd_delta
module GR = Codex_golden_registry

(* ---- evidence: what may register data ---- *)

(* The only sources that may put an alias or a newer
   sequence into the registry.  In-tree test evidence
   is what round 10 used; crate source and the UCD
   emoji-test file are post-hard-rule acquisitions.
   Memory of GitHub's alias list, other projects'
   tables recalled from training, and fixture text
   that merely contains colons are explicitly not
   evidence -- registering from them would be
   invention with extra steps. *)
type evidence =
  | Upstream_test_at_baseline of string
    (* file + test, e.g. dot/dot_tests.rs picker
       search: ":thumbsup:" and ":+1:" -> thumbs up *)
  | Crate_source_data of string
    (* emojis 0.9.1 source obtained post-hard-rule;
       carries crate version in the citation *)
  | Ucd_emoji_test of string
    (* emoji-test.txt at a stated version > 15.1;
       registers sequences, never shortcodes *)
  | Oracle_observation of string
    (* picker search behaviour of the oracle binary;
       registers only the observed alias, and only
       with GR provenance complete *)

let evidence_may_register_shortcodes = function
  | Upstream_test_at_baseline _ | Crate_source_data _
  | Oracle_observation _ -> true
  | Ucd_emoji_test _ -> false
  (* shortcodes are GitHub data; UCD has none *)

let evidence_may_register_sequences = function
  | Crate_source_data _ | Ucd_emoji_test _ -> true
  | Upstream_test_at_baseline _ | Oracle_observation _ -> false
  (* a search hit proves an alias, not RGI membership,
     CLDR name, group or order *)

(* Deliberately not evidence, restated from round 10
   with the reason each fails the gate above. *)
let rejected_evidence =
  [ (":sparkles: :tada:",
     "markdown_render_tests.rs:1910 fixture text; no \
      alias-to-emoji mapping is asserted");
    ("rocket",
     "dot_tests.rs query matched by CLDR name; the \
      test does not evidence a :rocket: alias");
    ("recalled GitHub alias list",
     "no local source; hard rule bans fetching one");
    ("newer Unicode release notes from memory",
     "sequence set, names and CLDR order must come \
      from the data file, not recollection") ]

(* ---- shortcode intake ---- *)

type shortcode_intake = {
  alias : string; (* without colons, as stored *)
  emoji : string;
  evidence : evidence;
}

type intake_rejection =
  | Empty_alias
  | Alias_contains_colon_or_space
    (* the search token is " :{alias}:"; a colon or
       space inside the alias breaks token shape *)
  | Alias_not_ascii
    (* evidenced aliases are ASCII; a non-ASCII alias
       would need crate-source evidence specifically *)
  | Emoji_absent_at_pin_and_unregistered
    (* alias for a sequence we cannot name yet:
       register the sequence first, then its aliases *)
  | Duplicate_alias of string (* existing emoji *)
  | Evidence_cannot_register_shortcodes
  | Capture_before_hard_rule_deadline

let alias_shape_ok alias =
  alias <> ""
  && String.for_all
       (fun c -> c <> ':' && c <> ' ' && Char.code c < 0x80)
       alias

(* Intake against a registry (round-10 known list plus
   whatever an upgrade has added).  [registered_newer]
   is the set of newer sequences already registered,
   so an alias for a newer emoji is accepted only
   after its sequence intake. *)
let intake_shortcode ~now_cst ~registered_newer registry intake =
  if
    (match intake.evidence with
     | Crate_source_data _ | Oracle_observation _ ->
         not (GR.capture_allowed ~now_cst)
     | Upstream_test_at_baseline _ | Ucd_emoji_test _ -> false)
  then Error Capture_before_hard_rule_deadline
  else if not (evidence_may_register_shortcodes intake.evidence)
  then Error Evidence_cannot_register_shortcodes
  else if intake.alias = "" then Error Empty_alias
  else if
    String.exists (fun c -> c = ':' || c = ' ') intake.alias
  then Error Alias_contains_colon_or_space
  else if String.exists (fun c -> Char.code c >= 0x80) intake.alias
  then Error Alias_not_ascii
  else if
    ER.get intake.emoji = None
    && not (List.mem intake.emoji registered_newer)
  then Error Emoji_absent_at_pin_and_unregistered
  else
    match
      List.find_opt
        (fun (e : REG.shortcode_entry) -> e.alias = intake.alias)
        registry
    with
    | Some existing when existing.emoji <> intake.emoji ->
        Error (Duplicate_alias existing.emoji)
    | Some _ -> Ok registry (* idempotent re-registration *)
    | None ->
        Ok
          (registry
          @ [ { REG.alias = intake.alias;
                emoji = intake.emoji;
                source =
                  (match intake.evidence with
                   | Upstream_test_at_baseline s -> s
                   | Crate_source_data s -> s
                   | Ucd_emoji_test s -> s
                   | Oracle_observation s -> s) } ])

(* Alias multiplicity semantics, from the one
   evidenced example: one emoji may carry several
   aliases (thumbsup and +1 both map to U+1F44D) and
   shortcodes() order is registry order, which is
   the order search tokens are appended in
   reactions.rs.  Whether one alias may map to two
   emoji in the crate is unknown locally; the intake
   above rejects it until crate data says otherwise,
   because get_by_shortcode must stay a function. *)
let aliases_per_emoji registry emoji =
  List.filter_map
    (fun (e : REG.shortcode_entry) ->
      if e.emoji = emoji then Some e.alias else None)
    registry

let evidenced_alias_count = List.length REG.known_shortcodes

(* ---- newer-RGI sequence intake ---- *)

(* The round-10 form, plus the fields intake needs:
   CLDR order key and evidence.  Order is not
   derivable locally -- iter() interleaves newer
   sequences by CLDR order among the 15.1 set, so an
   entry without an order position cannot be placed
   and must not be appended at the end (that would
   silently change picker search ordering for every
   neighbour). *)
type sequence_intake = {
  sequence : string;
  cldr_name : string;
  group : string;
  subgroup : string;
  shortcodes : string list;
  skin_tone_variants : string list;
  cldr_order_after : string option;
    (* sequence of the iter() neighbour this entry
       follows in CLDR order; None only for a new
       first entry, which needs explicit evidence *)
  evidence : evidence;
}

type sequence_rejection =
  | Already_rgi_at_pin
  | Known_non_rgi_at_pin of ER.qualification
    (* minimally/unqualified/component at 15.1: a
       requalification, registered as such, not as a
       new sequence *)
  | Missing_cldr_name
  | Missing_group_or_subgroup
  | Missing_cldr_order
  | Evidence_cannot_register_sequences
  | Sequence_capture_before_deadline
  | Skin_tone_variant_not_modifier_form

(* Skin-tone variants of a newer base: each variant
   must be the base with a modifier inserted -- the
   exact insertion point (after the base code point,
   before ZWJ tails) is crate data; locally we can
   only check the weak form: variant starts with the
   base's first code point and contains exactly one
   modifier code point U+1F3FB..U+1F3FF that the base
   lacks.  Anything stronger would be invention. *)
let skin_tone_variant_plausible ~base variant =
  let modifiers = ER.skin_tones in
  let count_modifiers s =
    List.length
      (List.filter
         (fun cp -> List.mem cp modifiers)
         (Codex_fuzzy_match.codepoints s))
  in
  variant <> base
  && count_modifiers variant = count_modifiers base + 1

let intake_sequence ~now_cst intake =
  if not (GR.capture_allowed ~now_cst) then
    Error Sequence_capture_before_deadline
  else if not (evidence_may_register_sequences intake.evidence)
  then Error Evidence_cannot_register_sequences
  else
    match REG.classify_candidate intake.sequence with
    | REG.Rgi_at_pin _ -> Error Already_rgi_at_pin
    | REG.Known_non_rgi_at_pin q ->
        Error (Known_non_rgi_at_pin q)
    | REG.Absent_may_be_newer ->
        if intake.cldr_name = "" then Error Missing_cldr_name
        else if intake.group = "" || intake.subgroup = "" then
          Error Missing_group_or_subgroup
        else if intake.cldr_order_after = None then
          Error Missing_cldr_order
        else if
          not
            (List.for_all
               (skin_tone_variant_plausible ~base:intake.sequence)
               intake.skin_tone_variants)
        then Error Skin_tone_variant_not_modifier_form
        else Ok intake

(* Requalification intake: a sequence known at the
   pin with a non-RGI qualification whose status
   changed.  Registered separately because the
   consumer effect differs: get() starts succeeding
   for a spelling users may already send, and
   qualify() targets move. *)
type requalification = {
  sequence : string;
  at_pin : ER.qualification;
  newer : string; (* qualification name from the source *)
  evidence : evidence;
}

(* ---- how registered data flows to consumers ---- *)

(* With a registry (aliases + newer sequences), the
   consumer surfaces recompute exactly as upstream:
   search value gains " :alias:" tokens, typing gate
   accepts registered sequences, picker common-list
   insert recognises a registered current reaction,
   search_items gains the sequence at its CLDR
   position.  These functions take the registry as
   data so the flow is transcribed now and the data
   drop later changes no code. *)
type registry = {
  shortcodes : REG.shortcode_entry list;
  newer : sequence_intake list;
}

let empty_registry =
  { shortcodes = REG.known_shortcodes; newer = [] }

let registry_get registry s =
  match ER.get s with
  | Some info -> Some info.ER.name
  | None ->
      List.find_map
        (fun (e : sequence_intake) ->
          if e.sequence = s then Some e.cldr_name else None)
        registry.newer

let registry_typing_gate registry s = registry_get registry s <> None

let registry_search_value registry ~emoji ~name ~aliases =
  UD.picker_search_value ~emoji ~name ~aliases
    ~shortcodes:(aliases_per_emoji registry.shortcodes emoji)

(* iter() with newer entries interleaved: each newer
   entry is inserted after its CLDR neighbour;
   entries whose neighbour is itself newer chain in
   registration order.  An entry whose neighbour is
   absent from both sets is a registration error,
   surfaced here rather than appended silently. *)
let registry_iter registry =
  let base = List.map (fun (i : ER.emoji_info) -> i.ER.as_str) (ER.iter ()) in
  let rec insert_after neighbour entry = function
    | [] -> None
    | x :: xs ->
        if x = neighbour then Some (x :: entry :: xs)
        else
          (match insert_after neighbour entry xs with
           | Some rest -> Some (x :: rest)
           | None -> None)
  in
  List.fold_left
    (fun acc entry ->
      match (acc, entry.cldr_order_after) with
      | Error _ as err, _ -> err
      | Ok _, None -> Error entry.sequence
      | Ok seqs, Some neighbour ->
          (match insert_after neighbour entry.sequence seqs with
           | Some seqs -> Ok seqs
           | None -> Error entry.sequence))
    (Ok base) registry.newer

(* Picker consequences of one newer sequence, per
   surface, as checkable predicates over the
   registry rather than prose. *)
type surface_effect = {
  surface : string;
  before_registration : string;
  after_registration : string;
}

let surface_effects =
  [ { surface = "dot/typing.rs get gate";
      before_registration = "payload emoji dropped, text-only label";
      after_registration = "canonical as_str kept in label" };
    { surface = "dot/reactions.rs current insert";
      before_registration =
        "current reaction not inserted; remove entry still appended";
      after_registration =
        "inserted at common front with CLDR name, aliases empty" };
    { surface = "dot/reactions.rs iter search_items";
      before_registration = "absent from search";
      after_registration =
        "present at CLDR position; skin-tone variants chained \
         skip(1), dedup against common only" };
    { surface = "dot/reactions.rs shortcodes search tokens";
      before_registration = "no :alias: token matches";
      after_registration =
        "one \" :alias:\" token per registered alias, registry order" };
    { surface = "width / grapheme (non-emojis consumers)";
      before_registration =
        "per-component width fallback for non-RGI combination";
      after_registration =
        "RGI sequence width; decided by unicode-width data, \
         not by this registry" } ]

(* ---- upgrade completeness ---- *)

(* When crate/UCD data arrives, Codex_ucd_delta
   sequence_set_diff names added/removed sequences.
   The upgrade is complete only when every added
   sequence has a sequence intake, every removed
   sequence has a requalification record, and every
   shortcode in the source has an alias intake --
   none silently absorbed (round-10 classification
   gate). *)
type upgrade_audit = {
  added_without_intake : string list;
  removed_without_requalification : string list;
  aliases_without_intake : string list;
}

let audit_upgrade registry requalifications
    (diff : UD.sequence_diff) source_aliases =
  let registered =
    List.map (fun (e : sequence_intake) -> e.sequence) registry.newer
  in
  { added_without_intake =
      List.filter (fun s -> not (List.mem s registered)) diff.added;
    removed_without_requalification =
      List.filter
        (fun s ->
          not
            (List.exists
               (fun (r : requalification) -> r.sequence = s)
               requalifications))
        diff.removed;
    aliases_without_intake =
      List.filter
        (fun alias ->
          not
            (List.exists
               (fun (e : REG.shortcode_entry) -> e.alias = alias)
               registry.shortcodes))
        source_aliases }

let upgrade_complete audit =
  audit.added_without_intake = []
  && audit.removed_without_requalification = []
  && audit.aliases_without_intake = []

(* ---- deciding goldens ---- *)

let deciding_cases : GR.deciding_case list =
  [ { id = "emoji-shortcode-full-list";
      convention = "UCD pin";
      probe =
        "emojis 0.9.1 shortcodes() for every RGI emoji, \
         from crate source";
      pinned_expectation =
        "two evidenced aliases (thumbsup, +1); all other \
         search values have no :alias: tokens";
      alternative_expectation =
        "full GitHub alias lists appended per emoji in \
         crate order";
      decided_by = [ GR.Crate_source_data ];
      status = GR.Registered_awaiting_capture };
    { id = "emoji-newer-rgi-set";
      convention = "UCD pin";
      probe =
        "emojis 0.9.1 iter() sequence set diffed against \
         the 15.1 RGI set (sequence_set_diff)";
      pinned_expectation = "15.1 set, CLDR order at pin";
      alternative_expectation =
        "added sequences interleaved by CLDR order, \
         removed sequences requalified";
      decided_by = [ GR.Crate_source_data ];
      status = GR.Registered_awaiting_capture };
    { id = "emoji-picker-alias-search";
      convention = "pty byte-exact";
      probe =
        "oracle picker search for an alias query beyond \
         the evidenced two, provenance recorded";
      pinned_expectation = "no match on :alias: token";
      alternative_expectation = "match via crate shortcode token";
      decided_by = [ GR.Oracle_binary_pty ];
      status = GR.Registered_awaiting_capture } ]

(* Honesty invariant, restated as a checkable
   predicate over the shipped registry: no newer
   sequences, exactly the evidenced aliases, every
   alias target RGI at pin. *)
let shipped_registry_is_honest =
  empty_registry.newer = []
  && evidenced_alias_count = 2
  && List.for_all
       (fun (e : REG.shortcode_entry) -> ER.get e.emoji <> None)
       empty_registry.shortcodes
  && REG.registry_is_honest
