///|
/// Supported academic citation formatting standards.
#derive(Eq, Debug)
pub(all) enum CitationStyle {
  Gbt7714
  Ieee
  Apa7
  Chicago
}

///|
/// Normalize BibTeX double-dash page ranges (`10--20`) to single hyphen (`10-20`) for GB/T 7714 or en-dash (`10–20`) for Western styles.
fn format_pages_clean(pages : String, use_en_dash : Bool) -> String {
  let (sp, ep) = split_page_range(pages)
  if sp.length() > 0 && ep.length() > 0 {
    if use_en_dash {
      sp + "–" + ep
    } else {
      sp + "-" + ep
    }
  } else {
    trim_ws(decode_latex(pages))
  }
}

///|
fn entry_authors(entry : BibEntry) -> Array[Author] {
  match entry.authors_raw() {
    Some(raw) if trim_ws(raw).length() > 0 => parse_authors(raw)
    _ =>
      match entry.editor() {
        Some(ed) if trim_ws(ed).length() > 0 => parse_authors(ed)
        _ => []
      }
  }
}

///|
fn clean_field(entry : BibEntry, key : String) -> String {
  match entry.get(key) {
    Some(v) => trim_ws(decode_latex(v))
    None => ""
  }
}

///|
/// Format a single entry according to GB/T 7714-2015 (Information and documentation — Rules for bibliographic references).
fn format_gbt7714(entry : BibEntry, index : Int32) -> String {
  let sb = StringBuilder()
  if index > 0 {
    sb.write_char('[')
    sb.write_string(index.to_string())
    sb.write_string("] ")
  }
  let authors = entry_authors(entry)
  let author_str = format_authors_gbt7714(authors)
  if author_str.length() > 0 {
    sb.write_string(author_str)
    if author_str.has_suffix(".") {
      sb.write_char(' ')
    } else {
      sb.write_string(". ")
    }
  }
  let title = clean_field(entry, "title")
  let doc_code = entry.entry_type.gbt7714_code()
  sb.write_string(title)
  sb.write_char('[')
  sb.write_string(doc_code)
  sb.write_string("]. ")
  let year = clean_field(entry, "year")
  let vol = clean_field(entry, "volume")
  let num = clean_field(entry, "number")
  let pages = match entry.pages() {
    Some(p) if trim_ws(p).length() > 0 => format_pages_clean(p, false)
    _ => ""
  }
  match entry.entry_type {
    Article => {
      let journal = clean_field(entry, "journal")
      if journal.length() > 0 {
        sb.write_string(journal)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      if vol.length() > 0 {
        sb.write_string(", ")
        sb.write_string(vol)
        if num.length() > 0 {
          sb.write_char('(')
          sb.write_string(num)
          sb.write_char(')')
        }
      } else if num.length() > 0 {
        sb.write_string("(")
        sb.write_string(num)
        sb.write_char(')')
      }
      if pages.length() > 0 {
        sb.write_string(": ")
        sb.write_string(pages)
      }
      sb.write_char('.')
    }
    InProceedings | InCollection => {
      let container = clean_field(entry, "booktitle")
      let publisher = clean_field(entry, "publisher")
      if container.length() > 0 {
        sb.write_string(container)
      }
      if publisher.length() > 0 {
        sb.write_string(". ")
        sb.write_string(publisher)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      if pages.length() > 0 {
        sb.write_string(": ")
        sb.write_string(pages)
      }
      sb.write_char('.')
    }
    Book | Booklet | Manual | Proceedings => {
      let address = clean_field(entry, "address")
      let publisher = clean_field(entry, "publisher")
      if address.length() > 0 {
        sb.write_string(address)
        sb.write_string(": ")
      }
      if publisher.length() > 0 {
        sb.write_string(publisher)
      }
      if year.length() > 0 {
        if publisher.length() > 0 {
          sb.write_string(", ")
        }
        sb.write_string(year)
      }
      if pages.length() > 0 {
        sb.write_string(": ")
        sb.write_string(pages)
      }
      sb.write_char('.')
    }
    PhdThesis | MastersThesis => {
      let address = clean_field(entry, "address")
      let school = clean_field(entry, "school")
      if address.length() > 0 {
        sb.write_string(address)
        sb.write_string(": ")
      }
      if school.length() > 0 {
        sb.write_string(school)
      }
      if year.length() > 0 {
        if school.length() > 0 {
          sb.write_string(", ")
        }
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    TechReport => {
      let inst = clean_field(entry, "institution")
      if inst.length() > 0 {
        sb.write_string(inst)
      }
      if year.length() > 0 {
        if inst.length() > 0 {
          sb.write_string(", ")
        }
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    _ => {
      if year.length() > 0 {
        sb.write_char('(')
        sb.write_string(year)
        sb.write_string("). ")
      }
      let url = clean_field(entry, "url")
      if url.length() > 0 {
        sb.write_string(url)
        sb.write_char('.')
      }
    }
  }
  match entry.doi() {
    Some(d) if trim_ws(d).length() > 0 => {
      sb.write_string(" DOI:")
      sb.write_string(normalize_doi(d))
      sb.write_char('.')
    }
    _ => ()
  }
  sb.to_string()
}

///|
/// Format a single entry according to IEEE citation style.
fn format_ieee(entry : BibEntry, index : Int32) -> String {
  let sb = StringBuilder()
  if index > 0 {
    sb.write_char('[')
    sb.write_string(index.to_string())
    sb.write_string("] ")
  }
  let authors = format_authors_ieee(entry_authors(entry))
  if authors.length() > 0 {
    sb.write_string(authors)
    sb.write_string(", ")
  }
  let title = clean_field(entry, "title")
  let year = clean_field(entry, "year")
  let vol = clean_field(entry, "volume")
  let num = clean_field(entry, "number")
  let pages = match entry.pages() {
    Some(p) if trim_ws(p).length() > 0 => format_pages_clean(p, true)
    _ => ""
  }
  match entry.entry_type {
    Article => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(",\" ")
      let journal = clean_field(entry, "journal")
      if journal.length() > 0 {
        sb.write_string(journal)
      }
      if vol.length() > 0 {
        sb.write_string(", vol. ")
        sb.write_string(vol)
      }
      if num.length() > 0 {
        sb.write_string(", no. ")
        sb.write_string(num)
      }
      if pages.length() > 0 {
        sb.write_string(", pp. ")
        sb.write_string(pages)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    InProceedings | InCollection => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(",\" in ")
      let container = clean_field(entry, "booktitle")
      if container.length() > 0 {
        sb.write_string(container)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      if pages.length() > 0 {
        sb.write_string(", pp. ")
        sb.write_string(pages)
      }
      sb.write_char('.')
    }
    Book | Booklet | Manual | Proceedings => {
      sb.write_string(title)
      let publisher = clean_field(entry, "publisher")
      if publisher.length() > 0 {
        sb.write_string(". ")
        sb.write_string(publisher)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    PhdThesis | MastersThesis => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(",\" ")
      let kind = if entry.entry_type == PhdThesis {
        "Ph.D. dissertation"
      } else {
        "M.S. thesis"
      }
      sb.write_string(kind)
      let school = clean_field(entry, "school")
      if school.length() > 0 {
        sb.write_string(", ")
        sb.write_string(school)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    _ => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(",\"")
      if year.length() > 0 {
        sb.write_char(' ')
        sb.write_string(year)
      }
      sb.write_char('.')
      let url = clean_field(entry, "url")
      if url.length() > 0 {
        sb.write_string(" [Online]. Available: ")
        sb.write_string(url)
      }
    }
  }
  match entry.doi() {
    Some(d) if trim_ws(d).length() > 0 => {
      sb.write_string(" doi: ")
      sb.write_string(normalize_doi(d))
      sb.write_char('.')
    }
    _ => ()
  }
  sb.to_string()
}

///|
/// Format a single entry according to APA 7th edition.
fn format_apa7(entry : BibEntry) -> String {
  let sb = StringBuilder()
  let authors = format_authors_apa7(entry_authors(entry))
  if authors.length() > 0 {
    sb.write_string(authors)
    sb.write_char(' ')
  }
  let year = clean_field(entry, "year")
  sb.write_char('(')
  if year.length() > 0 {
    sb.write_string(year)
  } else {
    sb.write_string("n.d.")
  }
  sb.write_string("). ")
  let title = clean_field(entry, "title")
  sb.write_string(title)
  sb.write_string(". ")
  let vol = clean_field(entry, "volume")
  let num = clean_field(entry, "number")
  let pages = match entry.pages() {
    Some(p) if trim_ws(p).length() > 0 => format_pages_clean(p, true)
    _ => ""
  }
  match entry.entry_type {
    Article => {
      let journal = clean_field(entry, "journal")
      if journal.length() > 0 {
        sb.write_string(journal)
      }
      if vol.length() > 0 {
        sb.write_string(", ")
        sb.write_string(vol)
        if num.length() > 0 {
          sb.write_char('(')
          sb.write_string(num)
          sb.write_char(')')
        }
      }
      if pages.length() > 0 {
        sb.write_string(", ")
        sb.write_string(pages)
      }
      sb.write_char('.')
    }
    InProceedings | InCollection => {
      let container = clean_field(entry, "booktitle")
      if container.length() > 0 {
        sb.write_string("In ")
        sb.write_string(container)
      }
      if pages.length() > 0 {
        sb.write_string(" (pp. ")
        sb.write_string(pages)
        sb.write_char(')')
      }
      let publisher = clean_field(entry, "publisher")
      if publisher.length() > 0 {
        sb.write_string(". ")
        sb.write_string(publisher)
      }
      sb.write_char('.')
    }
    Book | Booklet | Manual | Proceedings => {
      let publisher = clean_field(entry, "publisher")
      if publisher.length() > 0 {
        sb.write_string(publisher)
        sb.write_char('.')
      }
    }
    PhdThesis | MastersThesis => {
      let label = if entry.entry_type == PhdThesis {
        "[Doctoral dissertation"
      } else {
        "[Master's thesis"
      }
      sb.write_string(label)
      let school = clean_field(entry, "school")
      if school.length() > 0 {
        sb.write_string(", ")
        sb.write_string(school)
      }
      sb.write_string("].")
    }
    TechReport => {
      let inst = clean_field(entry, "institution")
      if inst.length() > 0 {
        sb.write_string(inst)
        sb.write_char('.')
      }
    }
    _ => ()
  }
  match entry.doi() {
    Some(d) if trim_ws(d).length() > 0 => {
      sb.write_string(" https://doi.org/")
      sb.write_string(normalize_doi(d))
    }
    _ =>
      match entry.url() {
        Some(u) if trim_ws(u).length() > 0 => {
          sb.write_char(' ')
          sb.write_string(trim_ws(u))
        }
        _ => ()
      }
  }
  trim_ws(sb.to_string())
}

///|
/// Format a single entry according to Chicago Notes & Bibliography style.
fn format_chicago(entry : BibEntry) -> String {
  let sb = StringBuilder()
  let authors = format_authors_chicago(entry_authors(entry))
  if authors.length() > 0 {
    sb.write_string(authors)
    if authors.has_suffix(".") {
      sb.write_char(' ')
    } else {
      sb.write_string(". ")
    }
  }
  let title = clean_field(entry, "title")
  let year = clean_field(entry, "year")
  let vol = clean_field(entry, "volume")
  let num = clean_field(entry, "number")
  let pages = match entry.pages() {
    Some(p) if trim_ws(p).length() > 0 => format_pages_clean(p, true)
    _ => ""
  }
  match entry.entry_type {
    Article => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(".\" ")
      let journal = clean_field(entry, "journal")
      if journal.length() > 0 {
        sb.write_string(journal)
      }
      if vol.length() > 0 {
        sb.write_char(' ')
        sb.write_string(vol)
      }
      if num.length() > 0 {
        sb.write_string(", no. ")
        sb.write_string(num)
      }
      if year.length() > 0 {
        sb.write_string(" (")
        sb.write_string(year)
        sb.write_char(')')
      }
      if pages.length() > 0 {
        sb.write_string(": ")
        sb.write_string(pages)
      }
      sb.write_char('.')
    }
    InProceedings | InCollection => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(".\" In ")
      let container = clean_field(entry, "booktitle")
      if container.length() > 0 {
        sb.write_string(container)
      }
      if pages.length() > 0 {
        sb.write_string(", ")
        sb.write_string(pages)
      }
      let publisher = clean_field(entry, "publisher")
      if publisher.length() > 0 {
        sb.write_string(". ")
        sb.write_string(publisher)
      }
      if year.length() > 0 {
        sb.write_string(", ")
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    Book | Booklet | Manual | Proceedings => {
      sb.write_string(title)
      sb.write_string(". ")
      let publisher = clean_field(entry, "publisher")
      if publisher.length() > 0 {
        sb.write_string(publisher)
        if year.length() > 0 {
          sb.write_string(", ")
        }
      }
      if year.length() > 0 {
        sb.write_string(year)
      }
      sb.write_char('.')
    }
    _ => {
      sb.write_char('"')
      sb.write_string(title)
      sb.write_string(".\"")
      if year.length() > 0 {
        sb.write_char(' ')
        sb.write_string(year)
        sb.write_char('.')
      }
    }
  }
  match entry.doi() {
    Some(d) if trim_ws(d).length() > 0 => {
      sb.write_string(" https://doi.org/")
      sb.write_string(normalize_doi(d))
      sb.write_char('.')
    }
    _ => ()
  }
  trim_ws(sb.to_string())
}

///|
/// Format a single `BibEntry` in the requested academic `CitationStyle`.
/// For numbered styles (`Gbt7714`, `Ieee`), pass a 1-based `index` (or `0` to omit the `[n]` prefix).
pub fn format_citation(
  entry : BibEntry,
  style : CitationStyle,
  index~ : Int32 = 1,
) -> String {
  match style {
    Gbt7714 => format_gbt7714(entry, index)
    Ieee => format_ieee(entry, index)
    Apa7 => format_apa7(entry)
    Chicago => format_chicago(entry)
  }
}

///|
/// Format an entire `BibDatabase` into a newline-separated bibliography list.
pub fn format_bibliography(db : BibDatabase, style : CitationStyle) -> String {
  let sb = StringBuilder()
  for i = 0; i < db.entries.length(); i = i + 1 {
    if i > 0 {
      sb.write_char('\n')
    }
    sb.write_string(format_citation(db.entries[i], style, index=i + 1))
  }
  sb.to_string()
}
