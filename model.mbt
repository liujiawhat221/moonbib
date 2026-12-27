///|
/// Convert ASCII uppercase letters to lowercase while preserving all other Unicode characters.
fn ascii_lower(s : String) -> String {
  let sb = StringBuilder()
  for ch in s {
    match ch {
      'A'..<='Z' => sb.write_char((ch.to_int() + 32).unsafe_to_char())
      _ => sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
/// Check whether a Unicode scalar value belongs to common CJK ranges.
fn is_cjk_char(ch : Char) -> Bool {
  let cp = ch.to_int()
  (cp >= 0x4E00 && cp <= 0x9FFF) ||
  (cp >= 0x3400 && cp <= 0x4DBF) ||
  (cp >= 0xF900 && cp <= 0xFAFF)
}

///|
/// Check whether a string contains at least one CJK character.
fn contains_cjk(s : String) -> Bool {
  for ch in s {
    if is_cjk_char(ch) {
      return true
    }
  }
  false
}

///|
/// Trim leading and trailing ASCII whitespace characters.
fn trim_ws(s : String) -> String {
  let chars = s.to_array()
  let len = chars.length()
  let mut start = 0
  while start < len && is_ws_char(chars[start]) {
    start = start + 1
  }
  let mut end = len
  while end > start && is_ws_char(chars[end - 1]) {
    end = end - 1
  }
  let sb = StringBuilder()
  for i = start; i < end; i = i + 1 {
    sb.write_char(chars[i])
  }
  sb.to_string()
}

///|
fn is_ws_char(ch : Char) -> Bool {
  ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n'
}

///|
/// Standard BibTeX / academic bibliography entry types.
#derive(Eq, Debug)
pub(all) enum EntryType {
  Article
  Book
  InProceedings
  InCollection
  PhdThesis
  MastersThesis
  TechReport
  Misc
  Unpublished
  Proceedings
  Booklet
  Manual
  Other(String)
}

///|
/// Parse an entry type name case-insensitively (e.g., "article", "InProceedings", "conference").
pub fn EntryType::from_string(name : String) -> EntryType {
  let lower = ascii_lower(trim_ws(name))
  match lower {
    "article" => Article
    "book" => Book
    "inproceedings" | "conference" => InProceedings
    "incollection" | "inbook" => InCollection
    "phdthesis" => PhdThesis
    "mastersthesis" => MastersThesis
    "techreport" => TechReport
    "misc" | "online" | "electronic" => Misc
    "unpublished" => Unpublished
    "proceedings" => Proceedings
    "booklet" => Booklet
    "manual" => Manual
    _ => Other(lower)
  }
}

///|
/// Canonical lowercase BibTeX entry type name.
pub fn EntryType::to_bibtex_name(self : EntryType) -> String {
  match self {
    Article => "article"
    Book => "book"
    InProceedings => "inproceedings"
    InCollection => "incollection"
    PhdThesis => "phdthesis"
    MastersThesis => "mastersthesis"
    TechReport => "techreport"
    Misc => "misc"
    Unpublished => "unpublished"
    Proceedings => "proceedings"
    Booklet => "booklet"
    Manual => "manual"
    Other(s) => s
  }
}

///|
/// Document type identifier code under GB/T 7714-2015 (e.g., J, M, C, D, R, EB/OL).
pub fn EntryType::gbt7714_code(self : EntryType) -> String {
  match self {
    Article => "J"
    Book | Booklet | Manual => "M"
    InProceedings | Proceedings => "C"
    InCollection => "M"
    PhdThesis | MastersThesis => "D"
    TechReport => "R"
    Misc => "EB/OL"
    Unpublished => "Z"
    Other(_) => "Z"
  }
}

///|
/// CSL-JSON item type name corresponding to this entry type.
pub fn EntryType::csl_type(self : EntryType) -> String {
  match self {
    Article => "article-journal"
    Book | Booklet | Manual => "book"
    InProceedings => "paper-conference"
    InCollection => "chapter"
    PhdThesis | MastersThesis => "thesis"
    TechReport => "report"
    Proceedings => "book"
    Unpublished => "manuscript"
    Misc | Other(_) => "webpage"
  }
}

///|
/// Structured author representation supporting Western (First von Last, Jr.) and CJK names.
#derive(Eq, Debug)
pub(all) struct Author {
  family : String
  given : String
  particle : String
  suffix : String
}

///|
/// Construct an Author value.
pub fn Author::new(
  family : String,
  given~ : String = "",
  particle~ : String = "",
  suffix~ : String = "",
) -> Author {
  { family, given, particle, suffix, }
}

///|
/// Returns true if the author's name contains CJK characters.
pub fn Author::is_cjk(self : Author) -> Bool {
  contains_cjk(self.family) || contains_cjk(self.given)
}

///|
/// Return the natural full display name of the author.
pub fn Author::full_name(self : Author) -> String {
  if self.is_cjk() {
    if self.given.length() > 0 {
      self.family + self.given
    } else {
      self.family
    }
  } else {
    let parts : Array[String] = []
    if self.given.length() > 0 {
      parts.push(self.given)
    }
    if self.particle.length() > 0 {
      parts.push(self.particle)
    }
    if self.family.length() > 0 {
      parts.push(self.family)
    }
    if self.suffix.length() > 0 {
      parts.push(self.suffix)
    }
    let sb = StringBuilder()
    for i = 0; i < parts.length(); i = i + 1 {
      if i > 0 {
        sb.write_char(' ')
      }
      sb.write_string(parts[i])
    }
    sb.to_string()
  }
}

///|
/// Single bibliography entry with deterministic field ordering and source line number.
#derive(Eq, Debug)
pub(all) struct BibEntry {
  entry_type : EntryType
  cite_key : String
  fields : Map[String, String]
  field_order : Array[String]
  line : Int32
}

///|
/// Create an empty bibliography entry.
pub fn BibEntry::new(
  entry_type : EntryType,
  cite_key : String,
  line~ : Int32 = 1,
) -> BibEntry {
  { entry_type, cite_key, fields: {}, field_order: [], line, }
}

///|
/// Set or update a field value (field keys are normalized to lowercase).
pub fn BibEntry::set(self : BibEntry, key : String, value : String) -> Unit {
  let k = ascii_lower(trim_ws(key))
  if !self.fields.contains(k) {
    self.field_order.push(k)
  }
  self.fields[k] = value
}

///|
/// Look up a field value case-insensitively.
pub fn BibEntry::get(self : BibEntry, key : String) -> String? {
  self.fields.get(ascii_lower(trim_ws(key)))
}

///|
/// Return true if a field exists (case-insensitive).
pub fn BibEntry::has(self : BibEntry, key : String) -> Bool {
  self.fields.contains(ascii_lower(trim_ws(key)))
}

///|
/// Deep-clone a BibEntry.
pub fn BibEntry::clone(self : BibEntry) -> BibEntry {
  let copy = BibEntry::new(self.entry_type, self.cite_key, line=self.line)
  for k in self.field_order {
    match self.fields.get(k) {
      Some(v) => copy.set(k, v)
      None => ()
    }
  }
  copy
}

///|
pub fn BibEntry::title(self : BibEntry) -> String? {
  self.get("title")
}

///|
pub fn BibEntry::year(self : BibEntry) -> String? {
  self.get("year")
}

///|
pub fn BibEntry::doi(self : BibEntry) -> String? {
  self.get("doi")
}

///|
pub fn BibEntry::url(self : BibEntry) -> String? {
  self.get("url")
}

///|
pub fn BibEntry::journal(self : BibEntry) -> String? {
  self.get("journal")
}

///|
pub fn BibEntry::booktitle(self : BibEntry) -> String? {
  self.get("booktitle")
}

///|
pub fn BibEntry::publisher(self : BibEntry) -> String? {
  self.get("publisher")
}

///|
pub fn BibEntry::volume(self : BibEntry) -> String? {
  self.get("volume")
}

///|
pub fn BibEntry::number(self : BibEntry) -> String? {
  self.get("number")
}

///|
pub fn BibEntry::pages(self : BibEntry) -> String? {
  self.get("pages")
}

///|
pub fn BibEntry::authors_raw(self : BibEntry) -> String? {
  self.get("author")
}

///|
pub fn BibEntry::school(self : BibEntry) -> String? {
  self.get("school")
}

///|
pub fn BibEntry::institution(self : BibEntry) -> String? {
  self.get("institution")
}

///|
pub fn BibEntry::editor(self : BibEntry) -> String? {
  self.get("editor")
}

///|
pub fn BibEntry::abstract_text(self : BibEntry) -> String? {
  self.get("abstract")
}

///|
pub fn BibEntry::keywords(self : BibEntry) -> String? {
  self.get("keywords")
}

///|
/// A collection of bibliography entries along with BibTeX `@string`, `@preamble`, and `@comment` metadata.
#derive(Eq, Debug)
pub(all) struct BibDatabase {
  entries : Array[BibEntry]
  strings : Map[String, String]
  preambles : Array[String]
  comments : Array[String]
}

///|
/// Create an empty bibliography database.
pub fn BibDatabase::new() -> BibDatabase {
  { entries: [], strings: {}, preambles: [], comments: [], }
}

///|
/// Number of bibliography entries in the database.
pub fn BibDatabase::len(self : BibDatabase) -> Int32 {
  self.entries.length()
}

///|
/// Return true when the database contains no entries.
pub fn BibDatabase::is_empty(self : BibDatabase) -> Bool {
  self.entries.is_empty()
}

///|
/// Append an entry to the database.
pub fn BibDatabase::add_entry(self : BibDatabase, entry : BibEntry) -> Unit {
  self.entries.push(entry)
}

///|
/// Find the first entry matching the given cite key (case-insensitive).
pub fn BibDatabase::find_by_key(self : BibDatabase, key : String) -> BibEntry? {
  let target = ascii_lower(trim_ws(key))
  for entry in self.entries {
    if ascii_lower(entry.cite_key) == target {
      return Some(entry)
    }
  }
  None
}

///|
/// List all cite keys in entry order.
pub fn BibDatabase::keys(self : BibDatabase) -> Array[String] {
  let result : Array[String] = []
  for entry in self.entries {
    result.push(entry.cite_key)
  }
  result
}

///|
/// Parser error or warning with 1-based line and column coordinates.
#derive(Eq, Debug)
pub(all) struct ParseDiagnostic {
  line : Int32
  column : Int32
  message : String
}

///|
/// Result of parsing a BibTeX or RIS document.
#derive(Eq, Debug)
pub(all) struct ParseResult {
  database : BibDatabase
  diagnostics : Array[ParseDiagnostic]
}

///|
/// Return true if any parse diagnostics were recorded.
pub fn ParseResult::has_errors(self : ParseResult) -> Bool {
  !self.diagnostics.is_empty()
}
