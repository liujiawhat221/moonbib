///|
/// Sorting criteria for bibliography entries.
#derive(Eq, Debug)
pub(all) enum SortKey {
  CiteKey
  YearDesc
  YearAsc
  Author
  Title
}

///|
fn clone_db_metadata(src : BibDatabase) -> BibDatabase {
  let dst = BibDatabase::new()
  for k, v in src.strings {
    dst.strings[k] = v
  }
  for p in src.preambles {
    dst.preambles.push(p)
  }
  for c in src.comments {
    dst.comments.push(c)
  }
  dst
}

///|
fn entry_year_num(entry : BibEntry) -> Int32 {
  match entry.year() {
    Some(y) =>
      match parse_positive_int(y) {
        Some(n) => n
        None => 0
      }
    None => 0
  }
}

///|
fn entry_first_author_key(entry : BibEntry) -> String {
  let authors = entry_authors(entry)
  if authors.length() > 0 {
    ascii_lower(authors[0].family)
  } else {
    ""
  }
}

///|
/// Lexicographical (dictionary-order) string comparison by Unicode scalar value.
fn lex_compare(a : String, b : String) -> Int32 {
  let ca = a.to_array()
  let cb = b.to_array()
  let na = ca.length()
  let nb = cb.length()
  let limit = if na < nb { na } else { nb }
  for i = 0; i < limit; i = i + 1 {
    if ca[i] < cb[i] {
      return -1
    } else if ca[i] > cb[i] {
      return 1
    }
  }
  na.compare(nb)
}

///|
fn compare_entries_by(a : BibEntry, b : BibEntry, key : SortKey) -> Int32 {
  let primary = match key {
    CiteKey => lex_compare(ascii_lower(a.cite_key), ascii_lower(b.cite_key))
    YearDesc => entry_year_num(b).compare(entry_year_num(a))
    YearAsc => entry_year_num(a).compare(entry_year_num(b))
    Author => lex_compare(entry_first_author_key(a), entry_first_author_key(b))
    Title =>
      lex_compare(
        normalize_title(clean_field(a, "title")),
        normalize_title(clean_field(b, "title")),
      )
  }
  if primary != 0 {
    primary
  } else {
    lex_compare(ascii_lower(a.cite_key), ascii_lower(b.cite_key))
  }
}

///|
/// Return a new `BibDatabase` with entries sorted according to `key`.
pub fn sort_entries(db : BibDatabase, key : SortKey) -> BibDatabase {
  let out = clone_db_metadata(db)
  let items : Array[BibEntry] = []
  for entry in db.entries {
    items.push(entry.clone())
  }
  items.sort_by(fn(a, b) { compare_entries_by(a, b, key) })
  for entry in items {
    out.add_entry(entry)
  }
  out
}

///|
/// Return a new `BibDatabase` containing only entries whose numeric year falls within `[min_year, max_year]`.
pub fn filter_by_year_range(
  db : BibDatabase,
  min_year : Int32,
  max_year : Int32,
) -> BibDatabase {
  let out = clone_db_metadata(db)
  for entry in db.entries {
    let y = entry_year_num(entry)
    if y >= min_year && y <= max_year {
      out.add_entry(entry.clone())
    }
  }
  out
}

///|
/// Return a new `BibDatabase` containing only entries matching `entry_type`.
pub fn filter_by_type(db : BibDatabase, entry_type : EntryType) -> BibDatabase {
  let out = clone_db_metadata(db)
  for entry in db.entries {
    if entry.entry_type == entry_type {
      out.add_entry(entry.clone())
    }
  }
  out
}

///|
/// Return a new `BibDatabase` containing entries where any author matches `query` (case-insensitive substring).
pub fn filter_by_author(db : BibDatabase, query : String) -> BibDatabase {
  let needle = ascii_lower(trim_ws(query))
  let out = clone_db_metadata(db)
  if needle.length() == 0 {
    return out
  }
  for entry in db.entries {
    let authors = entry_authors(entry)
    let mut matched = false
    for a in authors {
      if ascii_lower(a.full_name()).contains(needle) ||
        ascii_lower(a.family).contains(needle) {
        matched = true
        break
      }
    }
    if matched {
      out.add_entry(entry.clone())
    }
  }
  out
}

///|
/// Search entries across cite key, title, author, journal, booktitle, keywords, and abstract (case-insensitive).
pub fn search_entries(db : BibDatabase, keyword : String) -> BibDatabase {
  let needle = ascii_lower(trim_ws(keyword))
  let out = clone_db_metadata(db)
  if needle.length() == 0 {
    for entry in db.entries {
      out.add_entry(entry.clone())
    }
    return out
  }
  let fields_to_scan = [
    "title", "author", "journal", "booktitle", "keywords", "abstract",
  ]
  for entry in db.entries {
    let mut matched = ascii_lower(entry.cite_key).contains(needle)
    if !matched {
      for field in fields_to_scan {
        match entry.get(field) {
          Some(v) =>
            if ascii_lower(decode_latex(v)).contains(needle) {
              matched = true
              break
            }
          None => ()
        }
      }
    }
    if matched {
      out.add_entry(entry.clone())
    }
  }
  out
}
