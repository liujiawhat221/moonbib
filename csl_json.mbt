///|
fn author_to_csl_json(author : Author) -> Json {
  let obj : Map[String, Json] = Map([])
  if author.is_cjk() || author.given.length() == 0 {
    obj["literal"] = Json::string(author.full_name())
  } else {
    obj["family"] = Json::string(author.family)
    obj["given"] = Json::string(author.given)
    if author.particle.length() > 0 {
      obj["non-dropping-particle"] = Json::string(author.particle)
    }
    if author.suffix.length() > 0 {
      obj["suffix"] = Json::string(author.suffix)
    }
  }
  Json::object(obj)
}

///|
/// Convert a single `BibEntry` into a spec-compliant CSL-JSON object.
pub fn entry_to_csl_json(entry : BibEntry) -> Json {
  let obj : Map[String, Json] = Map([])
  obj["id"] = Json::string(entry.cite_key)
  obj["type"] = Json::string(entry.entry_type.csl_type())
  let title = clean_field(entry, "title")
  if title.length() > 0 {
    obj["title"] = Json::string(title)
  }
  let authors = entry_authors(entry)
  if authors.length() > 0 {
    let arr : Array[Json] = []
    for a in authors {
      arr.push(author_to_csl_json(a))
    }
    obj["author"] = Json::array(arr)
  }
  match entry.year() {
    Some(y) =>
      match parse_positive_int(y) {
        Some(yr_num) => {
          let inner = Json::array([Json::number(yr_num.to_double())])
          let date_parts : Map[String, Json] = Map([])
          date_parts["date-parts"] = Json::array([inner])
          obj["issued"] = Json::object(date_parts)
        }
        None => ()
      }
    None => ()
  }
  let container = match entry.journal() {
    Some(j) if trim_ws(j).length() > 0 => trim_ws(decode_latex(j))
    _ => clean_field(entry, "booktitle")
  }
  if container.length() > 0 {
    obj["container-title"] = Json::string(container)
  }
  let vol = clean_field(entry, "volume")
  if vol.length() > 0 {
    obj["volume"] = Json::string(vol)
  }
  let num = clean_field(entry, "number")
  if num.length() > 0 {
    obj["issue"] = Json::string(num)
  }
  match entry.pages() {
    Some(p) if trim_ws(p).length() > 0 =>
      obj["page"] = Json::string(format_pages_clean(p, false))
    _ => ()
  }
  let pub_str = clean_field(entry, "publisher")
  if pub_str.length() > 0 {
    obj["publisher"] = Json::string(pub_str)
  }
  match entry.doi() {
    Some(d) if trim_ws(d).length() > 0 =>
      obj["DOI"] = Json::string(normalize_doi(d))
    _ => ()
  }
  let url = clean_field(entry, "url")
  if url.length() > 0 {
    obj["URL"] = Json::string(url)
  }
  let abs = clean_field(entry, "abstract")
  if abs.length() > 0 {
    obj["abstract"] = Json::string(abs)
  }
  Json::object(obj)
}

///|
/// Export a `BibDatabase` to a pretty-printed CSL-JSON string compatible with Zotero, Pandoc, and Citeproc.
pub fn to_csl_json(db : BibDatabase, indent~ : Int32 = 2) -> String {
  let items : Array[Json] = []
  for entry in db.entries {
    items.push(entry_to_csl_json(entry))
  }
  Json::array(items).stringify(indent~)
}
