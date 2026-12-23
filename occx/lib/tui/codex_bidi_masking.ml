(* resolve_paragraphs: URL/literal masking + colour-prose
   guards, round 9.
   Upstream: codex-rs/tui at 52baeae,
   src/terminal_hyperlinks/bidi.rs resolve_paragraphs /
   prepare_message / session_lines / paint_rows guards in
   project(), over src/terminal_hyperlinks.rs
   web_link_ranges / web_destination / sanitized_destination
   / trailing_url_end / is_leading_punctuation /
   push_link_range / push_styled_content, source.rs
   LogicalLineSource, markdown_copy.rs CopyLine
   (code/code_source/table/heading/literal_ranges) and
   markdown_copy/table.rs TableLine (rtl_width,
   source_fragments).  Rounds 7-8 transcribed the gate's
   pure part (Codex_unicode_context.bidi_resolve_allowed),
   the UAX #9 level resolution
   (Codex_bidi_paragraph.paragraph_bidi_info) and the
   grapheme visual projection; this module transcribes the
   caller that was left: paragraph grouping by shared
   source text, the RTL-table grid branch, the disguise /
   shell-operator gate in situ, URL masking, heading
   handling, the '&' and colour ('#') prose checks with
   literal-range masking, base-level forcing, and the
   project()-side colour row guards.  Semantics only: no
   screen capture, no run, per the hard rule.
   ococ reuse: no bidi/masking engine in ococ lib
   (mini/notty paint, permission popup, tui_util grapheme
   engine); reused here are Codex_unicode_context
   (bidi_class, contains_rtl_or_arabic_number,
   has_disguising_zero_width, raise_level -- over the ococ
   tui_util grapheme engine carried in
   Codex_buffer_depth), Codex_bidi_paragraph (levels),
   Codex_fuzzy_match.codepoints/encode_cp and
   Codex_buffer_depth.in_ranges, per CONTRACT section 6
   (no dune dependency on the ococ main library).
   New-written: grouping, masking, colour-prose checks,
   web-link range scan (the WHATWG Url::parse inside
   web_destination is approximated to scheme+host shape;
   full URL parsing is the config track's surface and is
   registered in COVERAGE.md). *)

module UC = Codex_unicode_context
module BP = Codex_bidi_paragraph

(* ---- source model (source.rs / markdown_copy.rs) ---- *)

(* One table cell fragment: (output byte range in the
   grid source text, cell source).  The cell source is
   modelled by what resolve_paragraphs reads: its own
   previously resolved bidi levels (annotate_cell resolves
   each cell as a paragraph before wrapping) and the byte
   range of the cell text those levels index. *)
type table_fragment = {
  output : int * int; (* byte range, end exclusive *)
  cell_bidi : int array option;
  cell_range : int * int;
}

type copy_info = {
  code : bool; (* CopyLine.code *)
  code_source : bool; (* CopyLine.code_source.is_some() *)
  has_table : bool; (* CopyLine.table.is_some() *)
  rtl_width : int option; (* TableLine.rtl_width *)
  table_fragments : table_fragment list;
  heading : int; (* CopyLine.heading: generated marker bytes *)
  literal_ranges : (int * int) list; (* CopyLine.literal_ranges *)
}

let empty_copy =
  { code = false; code_source = false; has_table = false;
    rtl_width = None; table_fragments = []; heading = 0;
    literal_ranges = [] }

(* LogicalLineSource, reduced to the fields
   resolve_paragraphs reads/writes.  [text_id] models
   Arc::ptr_eq(&a.text, &b.text): wrapped fragments of one
   logical line share the Arc<str>, distinct lines never
   group even with equal text.  [labelled_body] is
   labelled_body.is_some() (selectable label + original
   body); [bidi] is the shared Arc<[Level]> written back
   to every line of the group. *)
type source = {
  text : string;
  text_id : int;
  mutable message : bool;
  copy : copy_info option;
  labelled_body : bool;
  mutable bidi : int array option;
}

type line = { source : source option }

let make_source ~text_id text =
  { text; text_id; message = false; copy = None;
    labelled_body = false; bidi = None }

(* prepare_message: mark every sourced line as message
   prose (agent_message_consolidation / annotate_cell
   call this before resolve). *)
let prepare_message lines =
  List.iter
    (fun l ->
      match l.source with Some s -> s.message <- true | None -> ())
    lines

(* ---- Rust char predicates used by the colour checks ----
   char::is_alphabetic = Unicode Alphabetic (derived,
   includes Other_Alphabetic); char::is_alphanumeric =
   is_alphabetic || is_numeric (Nd/Nl/No).  Tables
   generated mechanically from local UCD 15.1.0
   DerivedCoreProperties.txt / UnicodeData.txt. *)

let alphabetic_ranges : (int * int) array = [|
  (0x41, 0x5A); (0x61, 0x7A); (0xAA, 0xAA); (0xB5, 0xB5);
  (0xBA, 0xBA); (0xC0, 0xD6); (0xD8, 0xF6); (0xF8, 0x2C1);
  (0x2C6, 0x2D1); (0x2E0, 0x2E4); (0x2EC, 0x2EC); (0x2EE, 0x2EE);
  (0x345, 0x345); (0x370, 0x374); (0x376, 0x377); (0x37A, 0x37D);
  (0x37F, 0x37F); (0x386, 0x386); (0x388, 0x38A); (0x38C, 0x38C);
  (0x38E, 0x3A1); (0x3A3, 0x3F5); (0x3F7, 0x481); (0x48A, 0x52F);
  (0x531, 0x556); (0x559, 0x559); (0x560, 0x588); (0x5B0, 0x5BD);
  (0x5BF, 0x5BF); (0x5C1, 0x5C2); (0x5C4, 0x5C5); (0x5C7, 0x5C7);
  (0x5D0, 0x5EA); (0x5EF, 0x5F2); (0x610, 0x61A); (0x620, 0x657);
  (0x659, 0x65F); (0x66E, 0x6D3); (0x6D5, 0x6DC); (0x6E1, 0x6E8);
  (0x6ED, 0x6EF); (0x6FA, 0x6FC); (0x6FF, 0x6FF); (0x710, 0x73F);
  (0x74D, 0x7B1); (0x7CA, 0x7EA); (0x7F4, 0x7F5); (0x7FA, 0x7FA);
  (0x800, 0x817); (0x81A, 0x82C); (0x840, 0x858); (0x860, 0x86A);
  (0x870, 0x887); (0x889, 0x88E); (0x8A0, 0x8C9); (0x8D4, 0x8DF);
  (0x8E3, 0x8E9); (0x8F0, 0x93B); (0x93D, 0x94C); (0x94E, 0x950);
  (0x955, 0x963); (0x971, 0x983); (0x985, 0x98C); (0x98F, 0x990);
  (0x993, 0x9A8); (0x9AA, 0x9B0); (0x9B2, 0x9B2); (0x9B6, 0x9B9);
  (0x9BD, 0x9C4); (0x9C7, 0x9C8); (0x9CB, 0x9CC); (0x9CE, 0x9CE);
  (0x9D7, 0x9D7); (0x9DC, 0x9DD); (0x9DF, 0x9E3); (0x9F0, 0x9F1);
  (0x9FC, 0x9FC); (0xA01, 0xA03); (0xA05, 0xA0A); (0xA0F, 0xA10);
  (0xA13, 0xA28); (0xA2A, 0xA30); (0xA32, 0xA33); (0xA35, 0xA36);
  (0xA38, 0xA39); (0xA3E, 0xA42); (0xA47, 0xA48); (0xA4B, 0xA4C);
  (0xA51, 0xA51); (0xA59, 0xA5C); (0xA5E, 0xA5E); (0xA70, 0xA75);
  (0xA81, 0xA83); (0xA85, 0xA8D); (0xA8F, 0xA91); (0xA93, 0xAA8);
  (0xAAA, 0xAB0); (0xAB2, 0xAB3); (0xAB5, 0xAB9); (0xABD, 0xAC5);
  (0xAC7, 0xAC9); (0xACB, 0xACC); (0xAD0, 0xAD0); (0xAE0, 0xAE3);
  (0xAF9, 0xAFC); (0xB01, 0xB03); (0xB05, 0xB0C); (0xB0F, 0xB10);
  (0xB13, 0xB28); (0xB2A, 0xB30); (0xB32, 0xB33); (0xB35, 0xB39);
  (0xB3D, 0xB44); (0xB47, 0xB48); (0xB4B, 0xB4C); (0xB56, 0xB57);
  (0xB5C, 0xB5D); (0xB5F, 0xB63); (0xB71, 0xB71); (0xB82, 0xB83);
  (0xB85, 0xB8A); (0xB8E, 0xB90); (0xB92, 0xB95); (0xB99, 0xB9A);
  (0xB9C, 0xB9C); (0xB9E, 0xB9F); (0xBA3, 0xBA4); (0xBA8, 0xBAA);
  (0xBAE, 0xBB9); (0xBBE, 0xBC2); (0xBC6, 0xBC8); (0xBCA, 0xBCC);
  (0xBD0, 0xBD0); (0xBD7, 0xBD7); (0xC00, 0xC0C); (0xC0E, 0xC10);
  (0xC12, 0xC28); (0xC2A, 0xC39); (0xC3D, 0xC44); (0xC46, 0xC48);
  (0xC4A, 0xC4C); (0xC55, 0xC56); (0xC58, 0xC5A); (0xC5D, 0xC5D);
  (0xC60, 0xC63); (0xC80, 0xC83); (0xC85, 0xC8C); (0xC8E, 0xC90);
  (0xC92, 0xCA8); (0xCAA, 0xCB3); (0xCB5, 0xCB9); (0xCBD, 0xCC4);
  (0xCC6, 0xCC8); (0xCCA, 0xCCC); (0xCD5, 0xCD6); (0xCDD, 0xCDE);
  (0xCE0, 0xCE3); (0xCF1, 0xCF3); (0xD00, 0xD0C); (0xD0E, 0xD10);
  (0xD12, 0xD3A); (0xD3D, 0xD44); (0xD46, 0xD48); (0xD4A, 0xD4C);
  (0xD4E, 0xD4E); (0xD54, 0xD57); (0xD5F, 0xD63); (0xD7A, 0xD7F);
  (0xD81, 0xD83); (0xD85, 0xD96); (0xD9A, 0xDB1); (0xDB3, 0xDBB);
  (0xDBD, 0xDBD); (0xDC0, 0xDC6); (0xDCF, 0xDD4); (0xDD6, 0xDD6);
  (0xDD8, 0xDDF); (0xDF2, 0xDF3); (0xE01, 0xE3A); (0xE40, 0xE46);
  (0xE4D, 0xE4D); (0xE81, 0xE82); (0xE84, 0xE84); (0xE86, 0xE8A);
  (0xE8C, 0xEA3); (0xEA5, 0xEA5); (0xEA7, 0xEB9); (0xEBB, 0xEBD);
  (0xEC0, 0xEC4); (0xEC6, 0xEC6); (0xECD, 0xECD); (0xEDC, 0xEDF);
  (0xF00, 0xF00); (0xF40, 0xF47); (0xF49, 0xF6C); (0xF71, 0xF83);
  (0xF88, 0xF97); (0xF99, 0xFBC); (0x1000, 0x1036); (0x1038, 0x1038);
  (0x103B, 0x103F); (0x1050, 0x108F); (0x109A, 0x109D); (0x10A0, 0x10C5);
  (0x10C7, 0x10C7); (0x10CD, 0x10CD); (0x10D0, 0x10FA); (0x10FC, 0x1248);
  (0x124A, 0x124D); (0x1250, 0x1256); (0x1258, 0x1258); (0x125A, 0x125D);
  (0x1260, 0x1288); (0x128A, 0x128D); (0x1290, 0x12B0); (0x12B2, 0x12B5);
  (0x12B8, 0x12BE); (0x12C0, 0x12C0); (0x12C2, 0x12C5); (0x12C8, 0x12D6);
  (0x12D8, 0x1310); (0x1312, 0x1315); (0x1318, 0x135A); (0x1380, 0x138F);
  (0x13A0, 0x13F5); (0x13F8, 0x13FD); (0x1401, 0x166C); (0x166F, 0x167F);
  (0x1681, 0x169A); (0x16A0, 0x16EA); (0x16EE, 0x16F8); (0x1700, 0x1713);
  (0x171F, 0x1733); (0x1740, 0x1753); (0x1760, 0x176C); (0x176E, 0x1770);
  (0x1772, 0x1773); (0x1780, 0x17B3); (0x17B6, 0x17C8); (0x17D7, 0x17D7);
  (0x17DC, 0x17DC); (0x1820, 0x1878); (0x1880, 0x18AA); (0x18B0, 0x18F5);
  (0x1900, 0x191E); (0x1920, 0x192B); (0x1930, 0x1938); (0x1950, 0x196D);
  (0x1970, 0x1974); (0x1980, 0x19AB); (0x19B0, 0x19C9); (0x1A00, 0x1A1B);
  (0x1A20, 0x1A5E); (0x1A61, 0x1A74); (0x1AA7, 0x1AA7); (0x1ABF, 0x1AC0);
  (0x1ACC, 0x1ACE); (0x1B00, 0x1B33); (0x1B35, 0x1B43); (0x1B45, 0x1B4C);
  (0x1B80, 0x1BA9); (0x1BAC, 0x1BAF); (0x1BBA, 0x1BE5); (0x1BE7, 0x1BF1);
  (0x1C00, 0x1C36); (0x1C4D, 0x1C4F); (0x1C5A, 0x1C7D); (0x1C80, 0x1C88);
  (0x1C90, 0x1CBA); (0x1CBD, 0x1CBF); (0x1CE9, 0x1CEC); (0x1CEE, 0x1CF3);
  (0x1CF5, 0x1CF6); (0x1CFA, 0x1CFA); (0x1D00, 0x1DBF); (0x1DE7, 0x1DF4);
  (0x1E00, 0x1F15); (0x1F18, 0x1F1D); (0x1F20, 0x1F45); (0x1F48, 0x1F4D);
  (0x1F50, 0x1F57); (0x1F59, 0x1F59); (0x1F5B, 0x1F5B); (0x1F5D, 0x1F5D);
  (0x1F5F, 0x1F7D); (0x1F80, 0x1FB4); (0x1FB6, 0x1FBC); (0x1FBE, 0x1FBE);
  (0x1FC2, 0x1FC4); (0x1FC6, 0x1FCC); (0x1FD0, 0x1FD3); (0x1FD6, 0x1FDB);
  (0x1FE0, 0x1FEC); (0x1FF2, 0x1FF4); (0x1FF6, 0x1FFC); (0x2071, 0x2071);
  (0x207F, 0x207F); (0x2090, 0x209C); (0x2102, 0x2102); (0x2107, 0x2107);
  (0x210A, 0x2113); (0x2115, 0x2115); (0x2119, 0x211D); (0x2124, 0x2124);
  (0x2126, 0x2126); (0x2128, 0x2128); (0x212A, 0x212D); (0x212F, 0x2139);
  (0x213C, 0x213F); (0x2145, 0x2149); (0x214E, 0x214E); (0x2160, 0x2188);
  (0x24B6, 0x24E9); (0x2C00, 0x2CE4); (0x2CEB, 0x2CEE); (0x2CF2, 0x2CF3);
  (0x2D00, 0x2D25); (0x2D27, 0x2D27); (0x2D2D, 0x2D2D); (0x2D30, 0x2D67);
  (0x2D6F, 0x2D6F); (0x2D80, 0x2D96); (0x2DA0, 0x2DA6); (0x2DA8, 0x2DAE);
  (0x2DB0, 0x2DB6); (0x2DB8, 0x2DBE); (0x2DC0, 0x2DC6); (0x2DC8, 0x2DCE);
  (0x2DD0, 0x2DD6); (0x2DD8, 0x2DDE); (0x2DE0, 0x2DFF); (0x2E2F, 0x2E2F);
  (0x3005, 0x3007); (0x3021, 0x3029); (0x3031, 0x3035); (0x3038, 0x303C);
  (0x3041, 0x3096); (0x309D, 0x309F); (0x30A1, 0x30FA); (0x30FC, 0x30FF);
  (0x3105, 0x312F); (0x3131, 0x318E); (0x31A0, 0x31BF); (0x31F0, 0x31FF);
  (0x3400, 0x4DBF); (0x4E00, 0xA48C); (0xA4D0, 0xA4FD); (0xA500, 0xA60C);
  (0xA610, 0xA61F); (0xA62A, 0xA62B); (0xA640, 0xA66E); (0xA674, 0xA67B);
  (0xA67F, 0xA6EF); (0xA717, 0xA71F); (0xA722, 0xA788); (0xA78B, 0xA7CA);
  (0xA7D0, 0xA7D1); (0xA7D3, 0xA7D3); (0xA7D5, 0xA7D9); (0xA7F2, 0xA805);
  (0xA807, 0xA827); (0xA840, 0xA873); (0xA880, 0xA8C3); (0xA8C5, 0xA8C5);
  (0xA8F2, 0xA8F7); (0xA8FB, 0xA8FB); (0xA8FD, 0xA8FF); (0xA90A, 0xA92A);
  (0xA930, 0xA952); (0xA960, 0xA97C); (0xA980, 0xA9B2); (0xA9B4, 0xA9BF);
  (0xA9CF, 0xA9CF); (0xA9E0, 0xA9EF); (0xA9FA, 0xA9FE); (0xAA00, 0xAA36);
  (0xAA40, 0xAA4D); (0xAA60, 0xAA76); (0xAA7A, 0xAABE); (0xAAC0, 0xAAC0);
  (0xAAC2, 0xAAC2); (0xAADB, 0xAADD); (0xAAE0, 0xAAEF); (0xAAF2, 0xAAF5);
  (0xAB01, 0xAB06); (0xAB09, 0xAB0E); (0xAB11, 0xAB16); (0xAB20, 0xAB26);
  (0xAB28, 0xAB2E); (0xAB30, 0xAB5A); (0xAB5C, 0xAB69); (0xAB70, 0xABEA);
  (0xAC00, 0xD7A3); (0xD7B0, 0xD7C6); (0xD7CB, 0xD7FB); (0xF900, 0xFA6D);
  (0xFA70, 0xFAD9); (0xFB00, 0xFB06); (0xFB13, 0xFB17); (0xFB1D, 0xFB28);
  (0xFB2A, 0xFB36); (0xFB38, 0xFB3C); (0xFB3E, 0xFB3E); (0xFB40, 0xFB41);
  (0xFB43, 0xFB44); (0xFB46, 0xFBB1); (0xFBD3, 0xFD3D); (0xFD50, 0xFD8F);
  (0xFD92, 0xFDC7); (0xFDF0, 0xFDFB); (0xFE70, 0xFE74); (0xFE76, 0xFEFC);
  (0xFF21, 0xFF3A); (0xFF41, 0xFF5A); (0xFF66, 0xFFBE); (0xFFC2, 0xFFC7);
  (0xFFCA, 0xFFCF); (0xFFD2, 0xFFD7); (0xFFDA, 0xFFDC); (0x10000, 0x1000B);
  (0x1000D, 0x10026); (0x10028, 0x1003A); (0x1003C, 0x1003D); (0x1003F, 0x1004D);
  (0x10050, 0x1005D); (0x10080, 0x100FA); (0x10140, 0x10174); (0x10280, 0x1029C);
  (0x102A0, 0x102D0); (0x10300, 0x1031F); (0x1032D, 0x1034A); (0x10350, 0x1037A);
  (0x10380, 0x1039D); (0x103A0, 0x103C3); (0x103C8, 0x103CF); (0x103D1, 0x103D5);
  (0x10400, 0x1049D); (0x104B0, 0x104D3); (0x104D8, 0x104FB); (0x10500, 0x10527);
  (0x10530, 0x10563); (0x10570, 0x1057A); (0x1057C, 0x1058A); (0x1058C, 0x10592);
  (0x10594, 0x10595); (0x10597, 0x105A1); (0x105A3, 0x105B1); (0x105B3, 0x105B9);
  (0x105BB, 0x105BC); (0x10600, 0x10736); (0x10740, 0x10755); (0x10760, 0x10767);
  (0x10780, 0x10785); (0x10787, 0x107B0); (0x107B2, 0x107BA); (0x10800, 0x10805);
  (0x10808, 0x10808); (0x1080A, 0x10835); (0x10837, 0x10838); (0x1083C, 0x1083C);
  (0x1083F, 0x10855); (0x10860, 0x10876); (0x10880, 0x1089E); (0x108E0, 0x108F2);
  (0x108F4, 0x108F5); (0x10900, 0x10915); (0x10920, 0x10939); (0x10980, 0x109B7);
  (0x109BE, 0x109BF); (0x10A00, 0x10A03); (0x10A05, 0x10A06); (0x10A0C, 0x10A13);
  (0x10A15, 0x10A17); (0x10A19, 0x10A35); (0x10A60, 0x10A7C); (0x10A80, 0x10A9C);
  (0x10AC0, 0x10AC7); (0x10AC9, 0x10AE4); (0x10B00, 0x10B35); (0x10B40, 0x10B55);
  (0x10B60, 0x10B72); (0x10B80, 0x10B91); (0x10C00, 0x10C48); (0x10C80, 0x10CB2);
  (0x10CC0, 0x10CF2); (0x10D00, 0x10D27); (0x10E80, 0x10EA9); (0x10EAB, 0x10EAC);
  (0x10EB0, 0x10EB1); (0x10F00, 0x10F1C); (0x10F27, 0x10F27); (0x10F30, 0x10F45);
  (0x10F70, 0x10F81); (0x10FB0, 0x10FC4); (0x10FE0, 0x10FF6); (0x11000, 0x11045);
  (0x11071, 0x11075); (0x11080, 0x110B8); (0x110C2, 0x110C2); (0x110D0, 0x110E8);
  (0x11100, 0x11132); (0x11144, 0x11147); (0x11150, 0x11172); (0x11176, 0x11176);
  (0x11180, 0x111BF); (0x111C1, 0x111C4); (0x111CE, 0x111CF); (0x111DA, 0x111DA);
  (0x111DC, 0x111DC); (0x11200, 0x11211); (0x11213, 0x11234); (0x11237, 0x11237);
  (0x1123E, 0x11241); (0x11280, 0x11286); (0x11288, 0x11288); (0x1128A, 0x1128D);
  (0x1128F, 0x1129D); (0x1129F, 0x112A8); (0x112B0, 0x112E8); (0x11300, 0x11303);
  (0x11305, 0x1130C); (0x1130F, 0x11310); (0x11313, 0x11328); (0x1132A, 0x11330);
  (0x11332, 0x11333); (0x11335, 0x11339); (0x1133D, 0x11344); (0x11347, 0x11348);
  (0x1134B, 0x1134C); (0x11350, 0x11350); (0x11357, 0x11357); (0x1135D, 0x11363);
  (0x11400, 0x11441); (0x11443, 0x11445); (0x11447, 0x1144A); (0x1145F, 0x11461);
  (0x11480, 0x114C1); (0x114C4, 0x114C5); (0x114C7, 0x114C7); (0x11580, 0x115B5);
  (0x115B8, 0x115BE); (0x115D8, 0x115DD); (0x11600, 0x1163E); (0x11640, 0x11640);
  (0x11644, 0x11644); (0x11680, 0x116B5); (0x116B8, 0x116B8); (0x11700, 0x1171A);
  (0x1171D, 0x1172A); (0x11740, 0x11746); (0x11800, 0x11838); (0x118A0, 0x118DF);
  (0x118FF, 0x11906); (0x11909, 0x11909); (0x1190C, 0x11913); (0x11915, 0x11916);
  (0x11918, 0x11935); (0x11937, 0x11938); (0x1193B, 0x1193C); (0x1193F, 0x11942);
  (0x119A0, 0x119A7); (0x119AA, 0x119D7); (0x119DA, 0x119DF); (0x119E1, 0x119E1);
  (0x119E3, 0x119E4); (0x11A00, 0x11A32); (0x11A35, 0x11A3E); (0x11A50, 0x11A97);
  (0x11A9D, 0x11A9D); (0x11AB0, 0x11AF8); (0x11C00, 0x11C08); (0x11C0A, 0x11C36);
  (0x11C38, 0x11C3E); (0x11C40, 0x11C40); (0x11C72, 0x11C8F); (0x11C92, 0x11CA7);
  (0x11CA9, 0x11CB6); (0x11D00, 0x11D06); (0x11D08, 0x11D09); (0x11D0B, 0x11D36);
  (0x11D3A, 0x11D3A); (0x11D3C, 0x11D3D); (0x11D3F, 0x11D41); (0x11D43, 0x11D43);
  (0x11D46, 0x11D47); (0x11D60, 0x11D65); (0x11D67, 0x11D68); (0x11D6A, 0x11D8E);
  (0x11D90, 0x11D91); (0x11D93, 0x11D96); (0x11D98, 0x11D98); (0x11EE0, 0x11EF6);
  (0x11F00, 0x11F10); (0x11F12, 0x11F3A); (0x11F3E, 0x11F40); (0x11FB0, 0x11FB0);
  (0x12000, 0x12399); (0x12400, 0x1246E); (0x12480, 0x12543); (0x12F90, 0x12FF0);
  (0x13000, 0x1342F); (0x13441, 0x13446); (0x14400, 0x14646); (0x16800, 0x16A38);
  (0x16A40, 0x16A5E); (0x16A70, 0x16ABE); (0x16AD0, 0x16AED); (0x16B00, 0x16B2F);
  (0x16B40, 0x16B43); (0x16B63, 0x16B77); (0x16B7D, 0x16B8F); (0x16E40, 0x16E7F);
  (0x16F00, 0x16F4A); (0x16F4F, 0x16F87); (0x16F8F, 0x16F9F); (0x16FE0, 0x16FE1);
  (0x16FE3, 0x16FE3); (0x16FF0, 0x16FF1); (0x17000, 0x187F7); (0x18800, 0x18CD5);
  (0x18D00, 0x18D08); (0x1AFF0, 0x1AFF3); (0x1AFF5, 0x1AFFB); (0x1AFFD, 0x1AFFE);
  (0x1B000, 0x1B122); (0x1B132, 0x1B132); (0x1B150, 0x1B152); (0x1B155, 0x1B155);
  (0x1B164, 0x1B167); (0x1B170, 0x1B2FB); (0x1BC00, 0x1BC6A); (0x1BC70, 0x1BC7C);
  (0x1BC80, 0x1BC88); (0x1BC90, 0x1BC99); (0x1BC9E, 0x1BC9E); (0x1D400, 0x1D454);
  (0x1D456, 0x1D49C); (0x1D49E, 0x1D49F); (0x1D4A2, 0x1D4A2); (0x1D4A5, 0x1D4A6);
  (0x1D4A9, 0x1D4AC); (0x1D4AE, 0x1D4B9); (0x1D4BB, 0x1D4BB); (0x1D4BD, 0x1D4C3);
  (0x1D4C5, 0x1D505); (0x1D507, 0x1D50A); (0x1D50D, 0x1D514); (0x1D516, 0x1D51C);
  (0x1D51E, 0x1D539); (0x1D53B, 0x1D53E); (0x1D540, 0x1D544); (0x1D546, 0x1D546);
  (0x1D54A, 0x1D550); (0x1D552, 0x1D6A5); (0x1D6A8, 0x1D6C0); (0x1D6C2, 0x1D6DA);
  (0x1D6DC, 0x1D6FA); (0x1D6FC, 0x1D714); (0x1D716, 0x1D734); (0x1D736, 0x1D74E);
  (0x1D750, 0x1D76E); (0x1D770, 0x1D788); (0x1D78A, 0x1D7A8); (0x1D7AA, 0x1D7C2);
  (0x1D7C4, 0x1D7CB); (0x1DF00, 0x1DF1E); (0x1DF25, 0x1DF2A); (0x1E000, 0x1E006);
  (0x1E008, 0x1E018); (0x1E01B, 0x1E021); (0x1E023, 0x1E024); (0x1E026, 0x1E02A);
  (0x1E030, 0x1E06D); (0x1E08F, 0x1E08F); (0x1E100, 0x1E12C); (0x1E137, 0x1E13D);
  (0x1E14E, 0x1E14E); (0x1E290, 0x1E2AD); (0x1E2C0, 0x1E2EB); (0x1E4D0, 0x1E4EB);
  (0x1E7E0, 0x1E7E6); (0x1E7E8, 0x1E7EB); (0x1E7ED, 0x1E7EE); (0x1E7F0, 0x1E7FE);
  (0x1E800, 0x1E8C4); (0x1E900, 0x1E943); (0x1E947, 0x1E947); (0x1E94B, 0x1E94B);
  (0x1EE00, 0x1EE03); (0x1EE05, 0x1EE1F); (0x1EE21, 0x1EE22); (0x1EE24, 0x1EE24);
  (0x1EE27, 0x1EE27); (0x1EE29, 0x1EE32); (0x1EE34, 0x1EE37); (0x1EE39, 0x1EE39);
  (0x1EE3B, 0x1EE3B); (0x1EE42, 0x1EE42); (0x1EE47, 0x1EE47); (0x1EE49, 0x1EE49);
  (0x1EE4B, 0x1EE4B); (0x1EE4D, 0x1EE4F); (0x1EE51, 0x1EE52); (0x1EE54, 0x1EE54);
  (0x1EE57, 0x1EE57); (0x1EE59, 0x1EE59); (0x1EE5B, 0x1EE5B); (0x1EE5D, 0x1EE5D);
  (0x1EE5F, 0x1EE5F); (0x1EE61, 0x1EE62); (0x1EE64, 0x1EE64); (0x1EE67, 0x1EE6A);
  (0x1EE6C, 0x1EE72); (0x1EE74, 0x1EE77); (0x1EE79, 0x1EE7C); (0x1EE7E, 0x1EE7E);
  (0x1EE80, 0x1EE89); (0x1EE8B, 0x1EE9B); (0x1EEA1, 0x1EEA3); (0x1EEA5, 0x1EEA9);
  (0x1EEAB, 0x1EEBB); (0x1F130, 0x1F149); (0x1F150, 0x1F169); (0x1F170, 0x1F189);
  (0x20000, 0x2A6DF); (0x2A700, 0x2B739); (0x2B740, 0x2B81D); (0x2B820, 0x2CEA1);
  (0x2CEB0, 0x2EBE0); (0x2EBF0, 0x2EE5D); (0x2F800, 0x2FA1D); (0x30000, 0x3134A);
  (0x31350, 0x323AF);
|]
let numeric_ranges : (int * int) array = [|
  (0x30, 0x39); (0xB2, 0xB3); (0xB9, 0xB9); (0xBC, 0xBE);
  (0x660, 0x669); (0x6F0, 0x6F9); (0x7C0, 0x7C9); (0x966, 0x96F);
  (0x9E6, 0x9EF); (0x9F4, 0x9F9); (0xA66, 0xA6F); (0xAE6, 0xAEF);
  (0xB66, 0xB6F); (0xB72, 0xB77); (0xBE6, 0xBF2); (0xC66, 0xC6F);
  (0xC78, 0xC7E); (0xCE6, 0xCEF); (0xD58, 0xD5E); (0xD66, 0xD78);
  (0xDE6, 0xDEF); (0xE50, 0xE59); (0xED0, 0xED9); (0xF20, 0xF33);
  (0x1040, 0x1049); (0x1090, 0x1099); (0x1369, 0x137C); (0x16EE, 0x16F0);
  (0x17E0, 0x17E9); (0x17F0, 0x17F9); (0x1810, 0x1819); (0x1946, 0x194F);
  (0x19D0, 0x19DA); (0x1A80, 0x1A89); (0x1A90, 0x1A99); (0x1B50, 0x1B59);
  (0x1BB0, 0x1BB9); (0x1C40, 0x1C49); (0x1C50, 0x1C59); (0x2070, 0x2070);
  (0x2074, 0x2079); (0x2080, 0x2089); (0x2150, 0x2182); (0x2185, 0x2189);
  (0x2460, 0x249B); (0x24EA, 0x24FF); (0x2776, 0x2793); (0x2CFD, 0x2CFD);
  (0x3007, 0x3007); (0x3021, 0x3029); (0x3038, 0x303A); (0x3192, 0x3195);
  (0x3220, 0x3229); (0x3248, 0x324F); (0x3251, 0x325F); (0x3280, 0x3289);
  (0x32B1, 0x32BF); (0xA620, 0xA629); (0xA6E6, 0xA6EF); (0xA830, 0xA835);
  (0xA8D0, 0xA8D9); (0xA900, 0xA909); (0xA9D0, 0xA9D9); (0xA9F0, 0xA9F9);
  (0xAA50, 0xAA59); (0xABF0, 0xABF9); (0xFF10, 0xFF19); (0x10107, 0x10133);
  (0x10140, 0x10178); (0x1018A, 0x1018B); (0x102E1, 0x102FB); (0x10320, 0x10323);
  (0x10341, 0x10341); (0x1034A, 0x1034A); (0x103D1, 0x103D5); (0x104A0, 0x104A9);
  (0x10858, 0x1085F); (0x10879, 0x1087F); (0x108A7, 0x108AF); (0x108FB, 0x108FF);
  (0x10916, 0x1091B); (0x109BC, 0x109BD); (0x109C0, 0x109CF); (0x109D2, 0x109FF);
  (0x10A40, 0x10A48); (0x10A7D, 0x10A7E); (0x10A9D, 0x10A9F); (0x10AEB, 0x10AEF);
  (0x10B58, 0x10B5F); (0x10B78, 0x10B7F); (0x10BA9, 0x10BAF); (0x10CFA, 0x10CFF);
  (0x10D30, 0x10D39); (0x10E60, 0x10E7E); (0x10F1D, 0x10F26); (0x10F51, 0x10F54);
  (0x10FC5, 0x10FCB); (0x11052, 0x1106F); (0x110F0, 0x110F9); (0x11136, 0x1113F);
  (0x111D0, 0x111D9); (0x111E1, 0x111F4); (0x112F0, 0x112F9); (0x11450, 0x11459);
  (0x114D0, 0x114D9); (0x11650, 0x11659); (0x116C0, 0x116C9); (0x11730, 0x1173B);
  (0x118E0, 0x118F2); (0x11950, 0x11959); (0x11C50, 0x11C6C); (0x11D50, 0x11D59);
  (0x11DA0, 0x11DA9); (0x11F50, 0x11F59); (0x11FC0, 0x11FD4); (0x12400, 0x1246E);
  (0x16A60, 0x16A69); (0x16AC0, 0x16AC9); (0x16B50, 0x16B59); (0x16B5B, 0x16B61);
  (0x16E80, 0x16E96); (0x1D2C0, 0x1D2D3); (0x1D2E0, 0x1D2F3); (0x1D360, 0x1D378);
  (0x1D7CE, 0x1D7FF); (0x1E140, 0x1E149); (0x1E2F0, 0x1E2F9); (0x1E4F0, 0x1E4F9);
  (0x1E8C7, 0x1E8CF); (0x1E950, 0x1E959); (0x1EC71, 0x1ECAB); (0x1ECAD, 0x1ECAF);
  (0x1ECB1, 0x1ECB4); (0x1ED01, 0x1ED2D); (0x1ED2F, 0x1ED3D); (0x1F100, 0x1F10C);
  (0x1FBF0, 0x1FBF9);
|]

let is_alphabetic cp = Codex_buffer_depth.in_ranges cp alphabetic_ranges

let is_numeric cp = Codex_buffer_depth.in_ranges cp numeric_ranges

let is_alphanumeric cp = is_alphabetic cp || is_numeric cp

(* char::is_whitespace (Unicode White_Space property):
   split_whitespace tokenisation for web_link_ranges and
   the colour word check. *)
let is_whitespace cp =
  match cp with
  | 0x09 | 0x0A | 0x0B | 0x0C | 0x0D | 0x20 | 0x85 | 0xA0 | 0x1680
  | 0x2028 | 0x2029 | 0x202F | 0x205F | 0x3000 ->
      true
  | _ -> cp >= 0x2000 && cp <= 0x200A

(* char::is_control = general category Cc. *)
let is_control cp = cp < 0x20 || (cp >= 0x7F && cp <= 0x9F)

(* Byte offsets of each code point, plus end offset. *)
let cp_offsets text =
  let cps = Codex_fuzzy_match.codepoints text in
  let offs = ref [] and pos = ref 0 in
  List.iter
    (fun cp ->
      offs := !pos :: !offs;
      pos := !pos + UC.utf8_len cp)
    cps;
  (Array.of_list cps, Array.of_list (List.rev !offs), !pos)

(* split_whitespace: maximal non-whitespace runs as
   (byte_start, byte_end).  Rust also drops the empty
   pieces a leading/trailing separator would produce. *)
let whitespace_tokens text =
  let cps, offs, total = cp_offsets text in
  let n = Array.length cps in
  let byte_at i = if i < n then offs.(i) else total in
  let toks = ref [] and i = ref 0 in
  while !i < n do
    if is_whitespace cps.(!i) then incr i
    else begin
      let s = !i in
      while !i < n && not (is_whitespace cps.(!i)) do
        incr i
      done;
      toks := (byte_at s, byte_at !i) :: !toks
    end
  done;
  List.rev !toks

let find_sub_from text needle from =
  let n = String.length text and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub text i m = needle then Some i
    else go (i + 1)
  in
  if m = 0 then Some from else go (max 0 from)

(* ---- web_link_ranges (terminal_hyperlinks.rs) ---- *)

let max_hyperlink_destination_bytes = 8 * 1024

(* sanitized_destination: over-long destinations are
   rejected outright; control chars are stripped (not
   rejected) before parsing. *)
let sanitized_destination destination =
  if String.length destination > max_hyperlink_destination_bytes then None
  else
    let buf = Buffer.create (String.length destination) in
    List.iter
      (fun cp ->
        if not (is_control cp) then Codex_fuzzy_match.encode_cp buf cp)
      (Codex_fuzzy_match.codepoints destination);
    Some (Buffer.contents buf)

(* web_destination: Url::parse + scheme http/https +
   host present.  Approximated to the shape the masking
   consumer observes: case-insensitive scheme, "://",
   non-empty authority whose host part (after optional
   userinfo@, before optional :port) is non-empty and
   made of host characters; the returned destination is
   the sanitized input unchanged (upstream returns
   safe_destination, not the parsed/normalised URL). *)
let web_destination destination =
  match sanitized_destination destination with
  | None -> None
  | Some safe ->
      let lower = String.lowercase_ascii safe in
      let rest =
        if String.length lower >= 7 && String.sub lower 0 7 = "http://"
        then Some (String.sub safe 7 (String.length safe - 7))
        else if
          String.length lower >= 8 && String.sub lower 0 8 = "https://"
        then Some (String.sub safe 8 (String.length safe - 8))
        else None
      in
      (match rest with
       | None -> None
       | Some rest ->
           let authority_end =
             let rec go i =
               if i >= String.length rest then i
               else
                 match rest.[i] with
                 | '/' | '?' | '#' -> i
                 | _ -> go (i + 1)
             in
             go 0
           in
           let authority = String.sub rest 0 authority_end in
           let hostport =
             match String.rindex_opt authority '@' with
             | Some at ->
                 String.sub authority (at + 1)
                   (String.length authority - at - 1)
             | None -> authority
           in
           let host =
             if String.length hostport > 0 && hostport.[0] = '[' then
               match String.index_opt hostport ']' with
               | Some close -> String.sub hostport 1 (close - 1)
               | None -> ""
             else
               match String.index_opt hostport ':' with
               | Some colon -> String.sub hostport 0 colon
               | None -> hostport
           in
           if host = "" then None else Some safe)

let is_leading_punctuation cp =
  match cp with
  | 0x28 | 0x29 | 0x5B | 0x5D | 0x7B | 0x7D | 0x3C | 0x3E | 0x2C | 0x2E
  | 0x3B | 0x21 | 0x27 | 0x22 ->
      true
  | _ -> false

(* trailing_url_end: byte length kept after trimming
   trailing punctuation.  Closers trim only while their
   balance over the whole candidate is negative (an
   unmatched closer); ',' '.' ';' '!' '\'' '"' always
   trim; '?' trims only when the char before it is an
   unmatched closer.  Balances are counted once over the
   candidate and mutated as trimming proceeds. *)
let trailing_url_end candidate =
  let balances = Array.make 4 0 in
  let slot = function
    | 0x28 | 0x29 -> Some 0
    | 0x5B | 0x5D -> Some 1
    | 0x7B | 0x7D -> Some 2
    | 0x3C | 0x3E -> Some 3
    | _ -> None
  in
  let cps = Array.of_list (Codex_fuzzy_match.codepoints candidate) in
  Array.iter
    (fun cp ->
      match (slot cp, cp) with
      | Some s, (0x28 | 0x5B | 0x7B | 0x3C) -> balances.(s) <- balances.(s) + 1
      | Some s, _ -> balances.(s) <- balances.(s) - 1
      | None, _ -> ())
    cps;
  let kept = ref (Array.length cps) in
  let trimming = ref true in
  while !trimming && !kept > 0 do
    let cp = cps.(!kept - 1) in
    let trim =
      match cp with
      | 0x29 | 0x5D | 0x7D | 0x3E ->
          let s = match slot cp with Some s -> s | None -> 0 in
          let unmatched = balances.(s) < 0 in
          balances.(s) <- balances.(s) + 1;
          unmatched
      | 0x2C | 0x2E | 0x3B | 0x21 | 0x27 | 0x22 -> true
      | 0x3F ->
          if !kept < 2 then false
          else
            (match cps.(!kept - 2) with
             | 0x29 -> balances.(0) < 0
             | 0x5D -> balances.(1) < 0
             | 0x7D -> balances.(2) < 0
             | 0x3E -> balances.(3) < 0
             | _ -> false)
      | _ -> false
    in
    if trim then decr kept else trimming := false
  done;
  let bytes = ref 0 in
  for i = 0 to !kept - 1 do
    bytes := !bytes + UC.utf8_len cps.(i)
  done;
  !bytes

(* web_link_ranges: whitespace tokens, leading-punctuation
   trim, trailing trim, web_destination gate.  The token
   search resumes from search_from so repeated identical
   tokens map to successive occurrences. *)
let web_link_ranges text =
  let search_from = ref 0 in
  List.filter_map
    (fun (tok_start, tok_end) ->
      let raw_token = String.sub text tok_start (tok_end - tok_start) in
      match find_sub_from text raw_token !search_from with
      | None -> None
      | Some raw_start ->
          search_from := raw_start + String.length raw_token;
          let cps, offs, total = cp_offsets raw_token in
          let n = Array.length cps in
          let rec first_non_punct i =
            if i >= n then total
            else if is_leading_punctuation cps.(i) then first_non_punct (i + 1)
            else offs.(i)
          in
          let trimmed_start = first_non_punct 0 in
          let trimmed_end =
            trailing_url_end
              (String.sub raw_token trimmed_start
                 (String.length raw_token - trimmed_start))
            + trimmed_start
          in
          if trimmed_start >= trimmed_end then None
          else
            let range = (raw_start + trimmed_start, raw_start + trimmed_end) in
            let candidate =
              String.sub text (fst range) (snd range - fst range)
            in
            (match web_destination candidate with
             | None -> None
             | Some destination -> Some (range, destination)))
    (whitespace_tokens text)

(* Masking: replace the byte range with 'a' repeated
   range.len() times.  Byte length is preserved exactly
   (a multi-byte char becomes one 'a' per byte), so every
   other byte offset -- literal ranges, heading, stored
   levels -- stays valid; the masked run is a strong-L
   token (class L, no neutrals) for ParagraphBidiInfo. *)
let mask_range text (start, stop) =
  if start < 0 || stop < start || stop > String.length text then text
  else
    let buf = Bytes.of_string text in
    for i = start to stop - 1 do
      Bytes.set buf i 'a'
    done;
    Bytes.to_string buf

let mask_ranges text ranges = List.fold_left mask_range text ranges

(* ---- colour-prose checks (bidi.rs) ---- *)

(* rtl_prose: at least one alphabetic R/AL char, and
   every char is R/AL/NSM/EN/AN, a space, or one of the
   listed quote / sentence punctuation marks.  Note the
   asymmetry: digits (EN/AN) may appear but do not by
   themselves make prose; a single L letter or shell
   metacharacter disqualifies the whole part. *)
let rtl_prose part =
  let cps = Codex_fuzzy_match.codepoints part in
  List.exists
    (fun cp ->
      is_alphabetic cp
      && (match UC.bidi_class cp with UC.Bidi_r | UC.Bidi_al -> true | _ -> false))
    cps
  && List.for_all
       (fun cp ->
         (match UC.bidi_class cp with
          | UC.Bidi_r | UC.Bidi_al | UC.Bidi_nsm | UC.Bidi_en | UC.Bidi_an ->
              true
          | _ -> false)
         || cp = 0x20
         || List.mem cp
              [ 0xAB; 0xBB; 0x201C; 0x201D; 0x2E; 0x2C; 0x3A; 0x60C; 0x61F ])
       cps

(* Word check before literal masking (check_colors):
   every whitespace word of the body must contain an
   alphanumeric non-NSM char and must not start with an
   NSM (a leading mark travels with the separating
   space).  This is what stops a bare '#' word or a
   punctuation-only word from letting a shell comment
   move across a command on paste. *)
let colour_words_ok body =
  List.for_all
    (fun (s, e) ->
      let word = String.sub body s (e - s) in
      let cps = Codex_fuzzy_match.codepoints word in
      let starts_nsm =
        match cps with
        | cp :: _ -> UC.bidi_class cp = UC.Bidi_nsm
        | [] -> false
      in
      (not starts_nsm)
      && List.exists
           (fun cp -> is_alphanumeric cp && UC.bidi_class cp <> UC.Bidi_nsm)
           cps)
    (whitespace_tokens body)

let is_ascii_hexdigit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

(* Punctuation that stays attached to a colour literal:
   '.', ',', ':', U+060C, U+061F (byte sequences). *)
let colour_trailing_punct = [ "."; ","; ":"; "\xd8\x8c"; "\xd8\x9f" ]

let strip_colour_trailing text from =
  let n = String.length text in
  let rec go i =
    let matched =
      List.find_opt
        (fun p ->
          let m = String.length p in
          i + m <= n && String.sub text i m = p)
        colour_trailing_punct
    in
    match matched with Some p -> go (i + String.length p) | None -> i
  in
  go from

type skip_reason =
  | No_source
  | Not_message
  | Code_or_table_or_code_source
  | Shell_operator
  | No_rtl_or_arabic_number
  | Disguising_zero_width
  | Heading_out_of_range
  | Ampersand_in_body
  | Colour_with_labelled_body
  | Colour_word_check
  | Colour_literal_not_hex
  | Colour_literal_bad_length
  | Colour_literal_not_hex_digits
  | Colour_prose_before
  | Colour_space_after
  | Colour_tail_not_rtl_prose
  | Table_raise_overflow

type outcome =
  | Resolved_table of int array
  | Resolved_prose of {
      masked_text : string;
      base_forced_ltr : bool;
      heading : int;
      levels : int array;
    }
  | Skipped of skip_reason

(* Grouping: chunk_by_mut on adjacent lines whose
   sources share the same text Arc.  A line without a
   source never groups with its neighbour. *)
let group_lines lines =
  let same a b =
    match (a.source, b.source) with
    | Some sa, Some sb -> sa.text_id = sb.text_id
    | _ -> false
  in
  let rec go acc current = function
    | [] -> List.rev (List.rev current :: acc)
    | l :: rest ->
        (match current with
         | prev :: _ when same prev l -> go acc (l :: current) rest
         | _ -> go (List.rev current :: acc) [ l ] rest)
  in
  match lines with [] -> [] | first :: rest -> go [] [ first ] rest

let set_group_bidi group levels =
  List.iter
    (fun l ->
      match l.source with Some s -> s.bidi <- Some levels | None -> ())
    group

(* RTL table branch: level 1 reverses the grid; each
   cell's own levels nest two deeper so the cell keeps
   its reading order independent of adjacent cells.
   Cells with no resolved levels fill LTR before the
   raise; a fragment whose output range falls outside
   the grid text (wrapping trimmed a whitespace-only
   cell) is skipped; any raise past Level 125 abandons
   the whole paragraph (continue 'paragraph) leaving
   bidi unset. *)
let resolve_table_group group source copy =
  let levels = Array.make (String.length source.text) UC.level_rtl in
  let overflow = ref false in
  List.iter
    (fun frag ->
      if not !overflow then begin
        let out_start, out_end = frag.output in
        if out_start >= 0 && out_end <= Array.length levels
           && out_start <= out_end
        then begin
          (match frag.cell_bidi with
           | Some cell_levels ->
               let cs, ce = frag.cell_range in
               for i = 0 to out_end - out_start - 1 do
                 if cs + i < Array.length cell_levels && cs + i < ce then
                   levels.(out_start + i) <- cell_levels.(cs + i)
               done
           | None ->
               for i = out_start to out_end - 1 do
                 levels.(i) <- UC.level_ltr
               done);
          for i = out_start to out_end - 1 do
            match UC.raise_level levels.(i) 2 with
            | Some raised -> levels.(i) <- raised
            | None -> overflow := true
          done
        end
      end)
    copy.table_fragments;
  if !overflow then Skipped Table_raise_overflow
  else begin
    set_group_bidi group levels;
    Resolved_table levels
  end

(* The prose branch, in upstream order.  Every [continue]
   is a Skipped with the reason named; bidi is left
   untouched (None for a fresh source) on skip. *)
let resolve_prose_group group source =
  let copy = source.copy in
  let gate_skip =
    if not source.message then Some Not_message
    else if
      match copy with
      | Some c -> c.code || c.has_table || c.code_source
      | None -> false
    then Some Code_or_table_or_code_source
    else if UC.contains_shell_operator source.text then Some Shell_operator
    else if not (UC.contains_rtl_or_arabic_number source.text) then
      Some No_rtl_or_arabic_number
    else if UC.has_disguising_zero_width source.text then
      Some Disguising_zero_width
    else None
  in
  match gate_skip with
  | Some reason -> Skipped reason
  | None ->
      (* URLs first: strong-LTR tokens, offsets preserved.
         Note masking happens on the whole text, heading
         included, before the heading slice is taken. *)
      let text =
        mask_ranges source.text
          (List.map fst (web_link_ranges source.text))
      in
      let heading =
        if source.labelled_body then 0
        else match copy with Some c -> c.heading | None -> 0
      in
      if heading < 0 || heading > String.length text then
        Skipped Heading_out_of_range
      else
        let body = String.sub text heading (String.length text - heading) in
        let check_colors = String.contains body '#' in
        if String.contains body '&' then Skipped Ampersand_in_body
        else if check_colors && source.labelled_body then
          Skipped Colour_with_labelled_body
        else if check_colors && not (colour_words_ok body) then
          Skipped Colour_word_check
        else begin
          (* Literal ranges in copy order.  Without '#',
             each in-range literal is masked plainly.
             With '#', every literal must be a complete
             inline colour (# + 3/4/6/8 hex digits) sitting
             between runs of RTL prose: prose before it
             (from prose_start, initially the heading) must
             end with a space and be rtl_prose, and a space
             must follow the colour plus any attached
             trailing punctuation, which is folded into
             the masked range.  Any failure abandons the
             paragraph, even if earlier literals masked. *)
          let literals =
            match copy with Some c -> c.literal_ranges | None -> []
          in
          let text = ref text in
          let prose_start = ref heading in
          let failure = ref None in
          List.iter
            (fun (range_start, range_end) ->
              if !failure = None then begin
                let range = ref (range_start, range_end) in
                if check_colors then begin
                  let hex =
                    if
                      range_start >= 0 && range_end <= String.length !text
                      && range_start < range_end
                      && !text.[range_start] = '#'
                    then
                      Some
                        (String.sub !text (range_start + 1)
                           (range_end - range_start - 1))
                    else None
                  in
                  match hex with
                  | None -> failure := Some Colour_literal_not_hex
                  | Some hex ->
                      let rest_start =
                        if range_end <= String.length !text then
                          strip_colour_trailing !text range_end
                        else range_end
                      in
                      if not (List.mem (String.length hex) [ 3; 4; 6; 8 ]) then
                        failure := Some Colour_literal_bad_length
                      else if
                        not
                          (let ok = ref true in
                           String.iter
                             (fun c ->
                               if not (is_ascii_hexdigit c) then ok := false)
                             hex;
                           !ok)
                      then failure := Some Colour_literal_not_hex_digits
                      else if
                        not
                          (!prose_start <= range_start
                          && range_start <= String.length !text
                          &&
                          let part =
                            String.sub !text !prose_start
                              (range_start - !prose_start)
                          in
                          String.length part > 0
                          && part.[String.length part - 1] = ' '
                          && rtl_prose part)
                      then failure := Some Colour_prose_before
                      else if
                        not
                          (rest_start < String.length !text
                          && !text.[rest_start] = ' ')
                      then failure := Some Colour_space_after
                      else begin
                        range := (range_start, rest_start);
                        prose_start := rest_start
                      end
                end;
                if !failure = None then begin
                  let s, e = !range in
                  if s >= 0 && e <= String.length !text && s <= e then
                    text := mask_range !text (s, e)
                end
              end)
            literals;
          match !failure with
          | Some reason -> Skipped reason
          | None ->
              if
                check_colors
                && not
                     (!prose_start <= String.length !text
                     && rtl_prose
                          (String.sub !text !prose_start
                             (String.length !text - !prose_start)))
              then Skipped Colour_tail_not_rtl_prose
              else begin
                (* '&' can only survive inside a masked URL
                   here (body '&' already skipped; heading
                   '&' is outside body): force LTR base so
                   the masked URL stays at level 0 and no
                   text moves across that boundary. *)
                let base_forced_ltr = String.contains source.text '&' in
                let base_level =
                  if base_forced_ltr then Some UC.level_ltr else None
                in
                let info = BP.paragraph_bidi_info ?base_level !text in
                let levels = Array.copy info.BP.byte_levels in
                for i = 0 to min heading (Array.length levels) - 1 do
                  levels.(i) <- UC.level_ltr
                done;
                set_group_bidi group levels;
                Resolved_prose
                  { masked_text = !text; base_forced_ltr; heading; levels }
              end
        end

let resolve_group group =
  match group with
  | [] -> Skipped No_source
  | first :: _ ->
      (match first.source with
       | None -> Skipped No_source
       | Some source ->
           let table_branch =
             if source.message then
               match source.copy with
               | Some c when c.has_table && c.rtl_width <> None -> Some c
               | _ -> None
             else None
           in
           (match table_branch with
            | Some copy -> resolve_table_group group source copy
            | None -> resolve_prose_group group source))

(* resolve_paragraphs: per group, in line order. *)
let resolve_paragraphs lines = List.map resolve_group (group_lines lines)

(* session_lines: resolve only when bidi layout is
   enabled for the session; lines pass through either
   way (identity here). *)
let session_lines ~enabled lines =
  if enabled then ignore (resolve_paragraphs lines);
  lines

(* ---- project() colour row guards (bidi.rs) ---- *)

(* check_colors for a row: first literal range starts
   with '#'.  Only the first literal is consulted. *)
let row_check_colors source =
  match source.copy with
  | Some c ->
      (match c.literal_ranges with
       | (start, _) :: _ ->
           start >= 0 && start < String.length source.text
           && source.text.[start] = '#'
       | [] -> false)
  | None -> false

(* A hard wrap must not expose a fragment as a separate
   shell word: when colours are checked, both row range
   boundaries (interior ones) must touch a space on at
   least one side. *)
let row_colour_boundary_ok source (range_start, range_end) =
  if not (row_check_colors source) then true
  else
    let n = String.length source.text in
    List.for_all
      (fun at ->
        at <= 0 || at >= n
        || source.text.[at - 1] = ' '
        || source.text.[at] = ' ')
      [ range_start; range_end ]

(* First visible body cell vs logical body start: whether
   the physical row starts with '#' must match whether
   the logical body (trimmed) starts with '#', so a
   colour at either wrap edge preserves comment-ness in
   scrollback.  [first_grapheme] is the first non-blank
   body grapheme in visual order. *)
let first_body_cell_colour_ok ~body ~first_grapheme =
  let trimmed =
    let i = ref 0 in
    while
      !i < String.length body
      && (body.[!i] = ' ' || body.[!i] = '\t' || body.[!i] = '\n'
         || body.[!i] = '\r')
    do
      incr i
    done;
    String.sub body !i (String.length body - !i)
  in
  let starts_hash s = String.length s > 0 && s.[0] = '#' in
  starts_hash first_grapheme = starts_hash trimmed

(* push_styled_content / push_link_range merging, as
   used by project(): adjacent spans with equal style
   coalesce; adjacent link ranges from the same
   occurrence coalesce.  Style is opaque here (equality
   only), matching upstream's Style == check. *)
let push_styled_content spans content style =
  match List.rev spans with
  | (text, s) :: rest when s = style ->
      List.rev ((text ^ content, s) :: rest)
  | _ -> spans @ [ (content, style) ]

type link_range = { columns : int * int; occurrence : int }

let push_link_range links (start, stop) occurrence =
  if start >= stop then links
  else
    match List.rev links with
    | prev :: rest
      when prev.occurrence = occurrence && snd prev.columns = start ->
        List.rev ({ prev with columns = (fst prev.columns, stop) } :: rest)
    | _ -> links @ [ { columns = (start, stop); occurrence } ]
