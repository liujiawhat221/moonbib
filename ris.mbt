///|
fn split_lines(input : String) -> Array[String] {
  let lines : Array[String] = []
  let sb = StringBuilder()
  let chars = input.to_array()
  let len = chars.length()
  let mut i = 0
  while i < len {
    let ch = chars[i]
    if ch == '\r' {
      lines.push(sb.to_string())
      sb.reset()
      if i + 1 < len && chars[i + 1] == '\n' {
        i = i + 2
      } else {
        i = i + 1
      }
    } else if ch == '\n' {
      lines.push(sb.to_string())
      sb.reset()
      i = i + 1
    } else {
      sb.write_char(ch)
      i = i + 1
    }
  }
  lines.push(sb.to_string())
  lines
}

///|
fn ris_type_to_entry_type(code : String) -> EntryType {
  match ascii_upper_str(trim_ws(code)) {
    "JOUR" | "EJOUR" | "JFULL" => Article
    "CONF" | "CPAPER" => InProceedings
    "BOOK" | "EBOOK" => Book
    "CHAP" | "ECHAP" => InCollection
    "THES" => PhdThesis
    "RPRT" => TechReport
    "UNPB" => Unpublished
    "ELEC" | "GEN" | "DATA" | "COMP" => Misc
    other => Other(ascii_lower(other))
  }
}

///|
fn entry_type_to_ris_type(entry_type : EntryType) -> String {
  match entry_type {
    Article => "JOUR"
    InProceedings => "CPAPER"
    Proceedings => "CONF"
    Book | Booklet | Manual => "BOOK"
    InCollection => "CHAP"
    PhdThesis | MastersThesis => "THES"
    TechReport => "RPRT"
    Unpublished => "UNPB"
    Misc => "GEN"
    Other(_) => "GEN"
  }
}

///|
/// Extract a 4-digit year from RIS date strings like `2026/05/12/` or `2026`.
fn extract_ris_year(raw : String) -> String {
  let chars = trim_ws(raw).to_array()
  let sb = StringBuilder()
  for ch in chars {
    if ch >= '0' && ch <= '9' {
      sb.write_char(ch)
      if sb.to_string().length() == 4 {
        return sb.to_string()
      }
    } else if sb.to_string().length() > 0 {
      break
    }
  }
  trim_ws(raw)
}

///|
/// Parse a RIS tagged line of form `XX  - value` (or `XX - value`).
fn parse_ris_line(line : String) -> (String, String)? {
  let chars = line.to_array()
  let len = chars.length()
  if len < 5 {
    return None
  }
  if !is_ascii_alnum(chars[0]) || !is_ascii_alnum(chars[1]) {
    return None
  }
  // Standard RIS uses "TY  - " (2 spaces, hyphen); accept 1-2 spaces before '-'
  let mut i = 2
  let mut spaces = 0
  while i < len && chars[i] == ' ' {
    spaces = spaces + 1
    i = i + 1
  }
  if spaces == 0 || i >= len || chars[i] != '-' {
    return None
  }
  i = i + 1
  if i < len && chars[i] == ' ' {
    i = i + 1
  }
  let tag_sb = StringBuilder()
  tag_sb.write_char(chars[0])
  tag_sb.write_char(chars[1])
  let val_sb = StringBuilder()
  for j = i; j < len; j = j + 1 {
    val_sb.write_char(chars[j])
  }
  Some((ascii_upper_str(tag_sb.to_string()), trim_ws(val_sb.to_string())))
}

///|
fn first_alnum_word(s : String) -> String {
  let sb = StringBuilder()
  for ch in s {
    if is_ascii_alnum(ch) {
      let lc = match ch {
        'A'..<='Z' => (ch.to_int() + 32).unsafe_to_char()
        _ => ch
      }
      sb.write_char(lc)
    } else if is_cjk_char(ch) {
      sb.write_char(ch)
    } else if sb.to_string().length() > 0 {
      break
    }
  }
  sb.to_string()
}

///|
fn generate_cite_key(
  authors : Array[String],
  year : String,
  title : String,
  fallback_index : Int32,
) -> String {
  let lead = if authors.length() > 0 {
    let parsed = parse_authors(authors[0])
    if parsed.length() > 0 {
      first_alnum_word(parsed[0].family)
    } else {
      first_alnum_word(authors[0])
    }
  } else {
    ""
  }
  let word = first_alnum_word(decode_latex(title))
  let yr = if year.length() > 0 { year } else { "nd" }
  if lead.length() > 0 || word.length() > 0 {
    lead + yr + word
  } else {
    "ref" + fallback_index.to_string()
  }
}

///|
priv struct RisRecordBuilder {
  entry_type : EntryType
  line : Int32
  mut id : String
  authors : Array[String]
  keywords : Array[String]
  mut title : String
  mut journal : String
  mut secondary_title : String
  mut year : String
  mut volume : String
  mut issue : String
  mut start_page : String
  mut end_page : String
  mut publisher : String
  mut doi : String
  mut url : String
  mut sn : String
  mut abstract_text : String
}

///|
fn RisRecordBuilder::new(
  entry_type : EntryType,
  line : Int32,
) -> RisRecordBuilder {
  {
    entry_type,
    line,
    id: "",
    authors: [],
    keywords: [],
    title: "",
    journal: "",
    secondary_title: "",
    year: "",
    volume: "",
    issue: "",
    start_page: "",
    end_page: "",
    publisher: "",
    doi: "",
    url: "",
    sn: "",
    abstract_text: "",
  }
}

///|
fn RisRecordBuilder::into_entry(
  self : RisRecordBuilder,
  index : Int32,
) -> BibEntry {
  let cite_key = if self.id.length() > 0 {
    self.id
  } else {
    generate_cite_key(self.authors, self.year, self.title, index)
  }
  let entry = BibEntry::new(self.entry_type, cite_key, line=self.line)
  if self.authors.length() > 0 {
    let sb = StringBuilder()
    for i = 0; i < self.authors.length(); i = i + 1 {
      if i > 0 {
        sb.write_string(" and ")
      }
      sb.write_string(self.authors[i])
    }
    entry.set("author", sb.to_string())
  }
  if self.title.length() > 0 {
    entry.set("title", self.title)
  }
  if self.entry_type == Article {
    if self.journal.length() > 0 {
      entry.set("journal", self.journal)
    } else if self.secondary_title.length() > 0 {
      entry.set("journal", self.secondary_title)
    }
  } else if self.secondary_title.length() > 0 {
    entry.set("booktitle", self.secondary_title)
  } else if self.journal.length() > 0 {
    entry.set("journal", self.journal)
  }
  if self.year.length() > 0 {
    entry.set("year", self.year)
  }
  if self.volume.length() > 0 {
    entry.set("volume", self.volume)
  }
  if self.issue.length() > 0 {
    entry.set("number", self.issue)
  }
  if self.start_page.length() > 0 && self.end_page.length() > 0 {
    entry.set("pages", self.start_page + "--" + self.end_page)
  } else if self.start_page.length() > 0 {
    entry.set("pages", self.start_page)
  }
  if self.publisher.length() > 0 {
    entry.set("publisher", self.publisher)
  }
  if self.doi.length() > 0 {
    entry.set("doi", self.doi)
  }
  if self.url.length() > 0 {
    entry.set("url", self.url)
  }
  if self.sn.length() > 0 {
    if self.entry_type == Book || self.entry_type == InCollection {
      entry.set("isbn", self.sn)
    } else {
      entry.set("issn", self.sn)
    }
  }
  if self.abstract_text.length() > 0 {
    entry.set("abstract", self.abstract_text)
  }
  if self.keywords.length() > 0 {
    let sb = StringBuilder()
    for i = 0; i < self.keywords.length(); i = i + 1 {
      if i > 0 {
        sb.write_string(", ")
      }
      sb.write_string(self.keywords[i])
    }
    entry.set("keywords", sb.to_string())
  }
  entry
}

///|
/// Parse a RIS bibliography document into a `BibDatabase` with diagnostics.
pub fn parse_ris(input : String) -> ParseResult {
  let db = BibDatabase::new()
  let diagnostics : Array[ParseDiagnostic] = []
  let lines = split_lines(input)
  let mut current : RisRecordBuilder? = None
  let mut last_tag = ""
  for idx = 0; idx < lines.length(); idx = idx + 1 {
    let line_no = idx + 1
    let raw_line = lines[idx]
    let trimmed = trim_ws(raw_line)
    if trimmed.length() == 0 {
      continue
    }
    match parse_ris_line(raw_line) {
      Some((tag, value)) => {
        if tag == "TY" {
          match current {
            Some(prev) => {
              diagnostics.push({
                line: line_no,
                column: 1,
                message: "new RIS record started before previous record ended with ER",
              })
              db.add_entry(prev.into_entry(db.len() + 1))
            }
            None => ()
          }
          current = Some(
            RisRecordBuilder::new(ris_type_to_entry_type(value), line_no),
          )
          last_tag = "TY"
          continue
        }
        if tag == "ER" {
          match current {
            Some(rec) => {
              db.add_entry(rec.into_entry(db.len() + 1))
              current = None
            }
            None =>
              diagnostics.push({
                line: line_no,
                column: 1,
                message: "unexpected ER tag outside a RIS record",
              })
          }
          last_tag = ""
          continue
        }
        match current {
          None =>
            diagnostics.push({
              line: line_no,
              column: 1,
              message: "RIS tag '" + tag + "' appeared before TY",
            })
          Some(rec) => {
            last_tag = tag
            match tag {
              "ID" => rec.id = value
              "AU" | "A1" => if value.length() > 0 { rec.authors.push(value) }
              "TI" | "T1" => if rec.title.length() == 0 { rec.title = value }
              "JO" | "JF" | "J2" | "JA" =>
                if rec.journal.length() == 0 || tag == "JF" {
                  rec.journal = value
                }
              "T2" | "BT" =>
                if rec.secondary_title.length() == 0 {
                  rec.secondary_title = value
                }
              "PY" | "Y1" =>
                if rec.year.length() == 0 {
                  rec.year = extract_ris_year(value)
                }
              "VL" => rec.volume = value
              "IS" => rec.issue = value
              "SP" => rec.start_page = value
              "EP" => rec.end_page = value
              "PB" => rec.publisher = value
              "DO" => rec.doi = value
              "UR" | "L2" => if rec.url.length() == 0 { rec.url = value }
              "SN" => rec.sn = value
              "AB" | "N2" =>
                if rec.abstract_text.length() == 0 {
                  rec.abstract_text = value
                } else {
                  rec.abstract_text = rec.abstract_text + " " + value
                }
              "KW" => if value.length() > 0 { rec.keywords.push(value) }
              _ => ()
            }
          }
        }
      }
      None =>
        // Continuation line appended to previous abstract or title
        match current {
          Some(rec) =>
            if last_tag == "AB" || last_tag == "N2" {
              rec.abstract_text = rec.abstract_text + " " + trimmed
            } else if last_tag == "TI" || last_tag == "T1" {
              rec.title = rec.title + " " + trimmed
            }
          None => ()
        }
    }
  }
  match current {
    Some(rec) => {
      diagnostics.push({
        line: lines.length(),
        column: 1,
        message: "unterminated RIS record missing closing ER tag",
      })
      db.add_entry(rec.into_entry(db.len() + 1))
    }
    None => ()
  }
  { database: db, diagnostics, }
}

///|
fn split_page_range(pages : String) -> (String, String) {
  let clean = trim_ws(decode_latex(pages))
  let chars = clean.to_array()
  let len = chars.length()
  for i = 0; i < len; i = i + 1 {
    if chars[i] == '-' || chars[i] == '–' {
      let start_sb = StringBuilder()
      for j = 0; j < i; j = j + 1 {
        start_sb.write_char(chars[j])
      }
      let mut k = i + 1
      while k < len && (chars[k] == '-' || chars[k] == '–') {
        k = k + 1
      }
      let end_sb = StringBuilder()
      for j = k; j < len; j = j + 1 {
        end_sb.write_char(chars[j])
      }
      return (trim_ws(start_sb.to_string()), trim_ws(end_sb.to_string()))
    }
  }
  (clean, "")
}

///|
fn write_ris_field(sb : StringBuilder, tag : String, val : String) -> Unit {
  if val.length() > 0 {
    sb.write_string(tag)
    sb.write_string("  - ")
    sb.write_string(val)
    sb.write_char('\n')
  }
}

///|
/// Serialize a `BibDatabase` into standard RIS format.
pub fn serialize_ris(db : BibDatabase) -> String {
  let sb = StringBuilder()
  for i = 0; i < db.entries.length(); i = i + 1 {
    if i > 0 {
      sb.write_char('\n')
    }
    let e = db.entries[i]
    write_ris_field(sb, "TY", entry_type_to_ris_type(e.entry_type))
    write_ris_field(sb, "ID", e.cite_key)
    match e.authors_raw() {
      Some(raw_authors) => {
        let authors = parse_authors(raw_authors)
        for a in authors {
          if a.is_cjk() || a.given.length() == 0 {
            write_ris_field(sb, "AU", a.full_name())
          } else {
            write_ris_field(sb, "AU", family_with_particle(a) + ", " + a.given)
          }
        }
      }
      None => ()
    }
    match e.title() {
      Some(t) => write_ris_field(sb, "TI", decode_latex(t))
      None => ()
    }
    match e.journal() {
      Some(j) => write_ris_field(sb, "JO", decode_latex(j))
      None => ()
    }
    match e.booktitle() {
      Some(b) => write_ris_field(sb, "T2", decode_latex(b))
      None => ()
    }
    match e.year() {
      Some(y) => write_ris_field(sb, "PY", y)
      None => ()
    }
    match e.volume() {
      Some(v) => write_ris_field(sb, "VL", v)
      None => ()
    }
    match e.number() {
      Some(n) => write_ris_field(sb, "IS", n)
      None => ()
    }
    match e.pages() {
      Some(p) => {
        let (sp, ep) = split_page_range(p)
        write_ris_field(sb, "SP", sp)
        write_ris_field(sb, "EP", ep)
      }
      None => ()
    }
    match e.publisher() {
      Some(pb) => write_ris_field(sb, "PB", decode_latex(pb))
      None => ()
    }
    match e.doi() {
      Some(d) => write_ris_field(sb, "DO", normalize_doi(d))
      None => ()
    }
    match e.url() {
      Some(u) => write_ris_field(sb, "UR", u)
      None => ()
    }
    match e.get("issn") {
      Some(sn) => write_ris_field(sb, "SN", sn)
      None =>
        match e.get("isbn") {
          Some(sn) => write_ris_field(sb, "SN", sn)
          None => ()
        }
    }
    match e.abstract_text() {
      Some(ab) => write_ris_field(sb, "AB", decode_latex(ab))
      None => ()
    }
    match e.keywords() {
      Some(kws) => {
        let parts = split_top_level_commas(kws)
        for kw in parts {
          write_ris_field(sb, "KW", kw)
        }
      }
      None => ()
    }
    sb.write_string("ER  -\n")
  }
  sb.to_string()
}
