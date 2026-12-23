(* UTS #46 domain-to-ASCII wiring plan, tui side,
   round 11.  Upstream: codex-rs/tui at 52baeae,
   terminal_hyperlinks.rs web_destination ->
   url 2.5.9 Url::parse -> domain_to_ascii ->
   idna 1.1.0 / idna_adapter 1.2.1 UTS #46 with
   WHATWG parameters (CheckHyphens=false,
   CheckBidi=true, CheckJoiners=true,
   Transitional=false, UseSTD3ASCIIRules=false).
   Round 10 transcribed the WHATWG parser in
   Codex_url_whatwg with a domain_to_ascii subset
   (label splitting incl. U+3002/U+FF0E/U+FF61,
   ASCII/fullwidth folding, deviation code points
   kept, small ignored set, forbidden-domain
   rejection, length limits, xn-- validation,
   RFC 3492 punycode) and registered the delta:
   the full IdnaMappingTable + NFC + RFC 5893 +
   CONTEXTJ/O already exists in the config track
   (occx/lib/config/codex_config_idna.ml, Unicode
   15.1.0, plus label/domain validation in
   Codex_config_model_provider.url_domain_to_ascii).
   Per CONTRACT section 6 there is no cross-library
   dune dependency in transcription rounds, so this
   module transcribes the wiring semantics: the
   exact adapter shape, what must stay on the tui
   side of the boundary, every observable divergence
   between the subset and the full implementation
   (derived by reading both, probe by probe), the
   error-kind consequences, and the integration
   steps with their gates.  The injected-function
   adapter below is the wiring: root (occx_lib,
   which already depends on both libraries) supplies
   Codex_config_model_provider.url_domain_to_ascii,
   or the integrator adds the dune dependency --
   either way the semantics are the ones here.
   ococ reuse: no URL/IDNA parser in ococ lib
   (mini/notty/permission/tui_util paint/popup/
   editor/grapheme; sqrequest's TLS SAN idna_label
   is ASCII folding + punycode, out of scope there).
   Reused: Codex_url_whatwg domain_to_ascii subset +
   parse_host + web_destination, Codex_fuzzy_match
   codepoints/encode_cp, Codex_golden_registry
   deciding-case shape, per CONTRACT section 6. *)

module UW = Codex_url_whatwg
module FM = Codex_fuzzy_match
module GR = Codex_golden_registry

(* ---- the two signatures being wired ---- *)

(* Tui side (round 10): code points in (already
   percent-decoded and strict-UTF-8-decoded by
   parse_host), ASCII domain or Idna_error out.
   Empty input yields Ok "" -- parse_host turns that
   into Empty_host, or Empty_host_value for file. *)
type tui_domain_to_ascii =
  int list -> (string, UW.parse_error) result

(* Config side: percent-decoded domain string in,
   ASCII domain or unit error out
   (Codex_config_model_provider.url_domain_to_ascii,
   over Codex_config_idna.uts46_map / nfc /
   punycode_encode / punycode_decode).  Empty input
   is Error there: its label split keeps one empty
   label and empty labels fail.  That single
   difference is why the adapter is not a bare
   eta-expansion. *)
type config_domain_to_ascii = string -> (string, unit) result

let string_of_cps cps =
  let buf = Buffer.create 32 in
  List.iter (FM.encode_cp buf) cps;
  Buffer.contents buf

(* The adapter.  Three boundary rules:
   1. Empty code-point list maps to Ok "" without
      calling config, preserving parse_host's
      Empty_host / file Empty_host_value semantics
      (a bare wiring would turn file:/// into
      Idna_error and http:// into the wrong error).
   2. Config's unit error maps to Idna_error, the
      url crate ParseError for domain-to-ASCII
      failure; no other parse_error is produced here.
   3. Nothing else is normalised at the boundary:
      label separators U+3002/U+FF0E/U+FF61, trailing
      root dot, deviation code points and STD3
      punctuation are all config's business now, and
      the forbidden-domain post-check plus
      ends-in-a-number IPv4 detection stay in
      parse_host on the ASCII result, exactly as
      upstream's host parser orders them. *)
let adapt (config : config_domain_to_ascii) : tui_domain_to_ascii =
 fun cps ->
  if cps = [] then Ok ""
  else
    match config (string_of_cps cps) with
    | Ok ascii -> Ok ascii
    | Error () -> Error UW.Idna_error

(* What stays tui-side after wiring, in parse_host
   order (round 10, unchanged): percent-decode,
   strict UTF-8 decode (failure is Idna_error),
   domain-to-ASCII (this adapter), empty-host rule,
   forbidden-domain code points on the ASCII result
   (Invalid_domain_character), ends-in-a-number
   IPv4.  Wiring changes only the third step. *)
type host_step =
  | Percent_decode
  | Strict_utf8_decode
  | Domain_to_ascii_step
  | Empty_host_rule
  | Forbidden_domain_postcheck
  | Ends_in_number_ipv4

let host_pipeline =
  [ Percent_decode; Strict_utf8_decode; Domain_to_ascii_step;
    Empty_host_rule; Forbidden_domain_postcheck;
    Ends_in_number_ipv4 ]

(* ---- divergence registry: subset vs full ---- *)

(* Each entry: a probe domain (code points), the
   subset outcome (computed here by the round-10
   code, never asserted from memory), the full
   outcome (derived from reading
   Codex_config_idna + url_domain_to_ascii), and the
   consumer consequence.  web_destination returns
   the sanitized input unchanged, so for hyperlink
   acceptance only Ok/Error matters; host_str /
   serialize consumers see the ASCII form itself. *)
type divergence = {
  probe_id : string;
  probe_cps : int list;
  subset_outcome : string;
  full_outcome : string;
  consequence : string;
}

let subset_outcome cps =
  match UW.domain_to_ascii cps with
  | Ok ascii -> "Ok " ^ ascii
  | Error _ -> "Error Idna_error"

let divergences =
  [ { probe_id = "idna-uppercase-non-ascii";
      probe_cps = [ 0x00c0; 0x2e; 0x63; 0x6f; 0x6d ];
      (* A-grave .com *)
      subset_outcome = "computed";
      full_outcome =
        "IdnaMappingTable maps U+00C0 to U+00E0 before \
         punycode: a different xn-- label";
      consequence =
        "host_str/serialize differ; web_destination \
         acceptance unchanged (both Ok)" };
    { probe_id = "idna-nfc-composition";
      probe_cps = [ 0x65; 0x0301; 0x2e; 0x63; 0x6f; 0x6d ];
      (* e + combining acute .com *)
      subset_outcome = "computed";
      full_outcome =
        "NFC composes to U+00E9 first: shorter xn-- label";
      consequence = "serialized host differs; acceptance same" };
    { probe_id = "idna-leading-combining-mark";
      probe_cps = [ 0x0301; 0x2e; 0x63; 0x6f; 0x6d ];
      subset_outcome = "computed";
      full_outcome =
        "Error: label starts with a combining mark \
         (UTS #46 validity)";
      consequence =
        "web_destination flips Ok -> None: a hyperlink \
         the subset accepts is rejected upstream" };
    { probe_id = "idna-disallowed-codepoint";
      probe_cps = [ 0xfffd; 0x2e; 0x63; 0x6f; 0x6d ];
      (* replacement character .com *)
      subset_outcome = "computed";
      full_outcome =
        "Error: U+FFFD is disallowed in the \
         IdnaMappingTable; mapping step fails";
      consequence = "acceptance flips Ok -> None" };
    { probe_id = "idna-contextj-zwj";
      probe_cps = [ 0x61; 0x200d; 0x62; 0x2e; 0x63; 0x6f; 0x6d ];
      (* a ZWJ b .com *)
      subset_outcome = "computed";
      full_outcome =
        "Error: CheckJoiners -- ZWJ not preceded by a \
         virama (ccc=9) fails CONTEXTJ";
      consequence = "acceptance flips Ok -> None" };
    { probe_id = "idna-bidicheck-mixed-label";
      probe_cps = [ 0x05d0; 0x61; 0x2e; 0x63; 0x6f; 0x6d ];
      (* Hebrew alef + a .com *)
      subset_outcome = "computed";
      full_outcome =
        "Error: CheckBidi -- RTL label containing L \
         fails RFC 5893";
      consequence = "acceptance flips Ok -> None" };
    { probe_id = "idna-xn-mapped-stability";
      probe_cps = [];
      (* constructed: xn-- label decoding to U+00C0 *)
      subset_outcome =
        "Ok: subset xn-- validation only re-encodes";
      full_outcome =
        "Error: decoded label is not mapping/NFC-stable \
         (U+00C0 maps to U+00E0), round-trip fails";
      consequence = "acceptance flips Ok -> None" };
    { probe_id = "idna-empty-domain";
      probe_cps = [];
      subset_outcome = "Ok \"\" (parse_host empty-host rule)";
      full_outcome =
        "Error at the config function; adapter rule 1 \
         restores Ok \"\"";
      consequence =
        "without the adapter rule, file:/// and the \
         http:// error kind both break" };
    { probe_id = "idna-percent-error-kind";
      probe_cps = [ 0x61; 0x25; 0x62; 0x2e; 0x63; 0x6f; 0x6d ];
      (* a%b.com *)
      subset_outcome =
        "Error Idna_error: subset rejects forbidden \
         domain code points before encoding";
      full_outcome =
        "domain_to_ascii Ok (UseSTD3ASCIIRules=false); \
         parse_host post-check rejects with \
         Invalid_domain_character";
      consequence =
        "error kind changes to the upstream one; \
         acceptance (None) unchanged" };
    { probe_id = "idna-std3-underscore";
      probe_cps = [ 0x5f; 0x64; 0x6d; 0x61; 0x72; 0x63 ];
      (* _dmarc *)
      subset_outcome = "computed";
      full_outcome =
        "Ok: STD3 rules off, underscore is valid and \
         not a forbidden domain code point";
      consequence =
        "no divergence; wiring must not add STD3 \
         rejection the subset never had" } ]

(* Probes with concrete code points get their subset
   outcome computed, so the registry cannot drift
   from the round-10 implementation it describes. *)
let divergence_with_computed_subset d =
  if d.probe_cps = [] then d
  else { d with subset_outcome = subset_outcome d.probe_cps }

let computed_divergences =
  List.map divergence_with_computed_subset divergences

(* ---- parameters, pinned on both sides ---- *)

(* The WHATWG parameter set is identical in the tui
   subset header, Codex_config_idna
   (check_hyphens/check_bidi/check_joiners/
   transitional_processing/use_std3_ascii_rules) and
   upstream url::domain_to_ascii.  Wiring must not
   re-decide any of them; in particular transitional
   processing stays off, so U+00DF, U+03C2, U+200C
   and U+200D are kept (deviation), and CheckHyphens
   stays off, so leading/trailing hyphens and
   third/fourth-position hyphens outside xn-- are
   accepted. *)
type uts46_parameters = {
  check_hyphens : bool;
  check_bidi : bool;
  check_joiners : bool;
  transitional_processing : bool;
  use_std3_ascii_rules : bool;
}

let whatwg_parameters =
  { check_hyphens = false; check_bidi = true;
    check_joiners = true; transitional_processing = false;
    use_std3_ascii_rules = false }

let unicode_pin = "15.1.0"
(* Codex_config_idna.unicode_version; the tui tables
   pin the same version, so wiring introduces no new
   UCD delta.  The crate side (idna_adapter/icu) may
   carry newer data for post-15.1 code points: those
   read as disallowed at the pin -- already in the
   Codex_ucd_delta registry, not a wiring concern. *)

(* ---- integration steps and gates ---- *)

type wiring_option =
  | Inject_from_root
    (* occx_lib depends on codex_config and codex_tui
       already; root passes url_domain_to_ascii into
       a parameterised parse.  No new dune edge, tui
       stays testable with the subset as default. *)
  | Dune_dependency_tui_to_config
    (* codex_tui gains (libraries codex_config);
       acyclic today (config does not depend on tui)
       but pulls the whole config library into every
       tui consumer and contradicts CONTRACT section 6
       track separation until the integrator ratifies. *)

let recommended_option = Inject_from_root

type wiring_step = {
  step : string;
  detail : string;
  gate : string;
}

let wiring_steps =
  [ { step = "parameterise parse_host";
      detail =
        "Codex_url_whatwg.parse_host / parse / \
         web_destination take an optional \
         domain_to_ascii; default is the round-10 \
         subset so existing callers are unchanged";
      gate = "dune build occx/lib/tui clean; no caller edits" };
    { step = "root injects config implementation";
      detail =
        "occx_lib wiring passes adapt \
         Codex_config_model_provider.url_domain_to_ascii \
         at the single tui entry point";
      gate =
        "integrator-owned files only; tui track does \
         not edit root (this round included)" };
    { step = "divergence probes become conformance cases";
      detail =
        "every computed_divergences probe runs through \
         web_destination with the injected function and \
         must show the full_outcome";
      gate =
        "post-hard-rule: conformance run, not \
         transcription; cases registered below" };
    { step = "subset retained as fallback";
      detail =
        "the round-10 subset stays as the default \
         parameter and as the documented delta if \
         injection is ever removed";
      gate = "no deletion of domain_to_ascii subset" } ]

(* Deciding cases for the wiring, in the round-11
   golden shape.  The oracle decides acceptance for
   the flip probes; crate source is not needed
   because both implementations are already local --
   these are conformance cases, not data gaps. *)
let deciding_cases : GR.deciding_case list =
  List.map
    (fun d ->
      { GR.id = d.probe_id;
        convention = "UTS #46 wiring";
        probe = "web_destination over the probe domain";
        pinned_expectation = d.subset_outcome;
        alternative_expectation = d.full_outcome;
        decided_by = [ GR.Oracle_binary_pty ];
        status = GR.Registered_awaiting_capture })
    computed_divergences

(* Acceptance-flip summary: which divergences change
   web_destination's answer, which only change the
   serialized host, which only the error kind.  This
   is the user-visible stake of the wiring. *)
type flip_kind =
  | Acceptance_flip
  | Serialization_only
  | Error_kind_only
  | No_divergence

let flip_kind_of = function
  | "idna-uppercase-non-ascii" | "idna-nfc-composition" ->
      Serialization_only
  | "idna-percent-error-kind" -> Error_kind_only
  | "idna-std3-underscore" -> No_divergence
  | _ -> Acceptance_flip

let acceptance_flip_count =
  List.length
    (List.filter
       (fun d -> flip_kind_of d.probe_id = Acceptance_flip)
       divergences)
