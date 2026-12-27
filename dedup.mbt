///|
/// Why two or more entries were matched as duplicates.
#derive(Eq, Debug)
pub(all) enum DuplicateReason {
  SameCiteKey
  SameDoi(String)
  SimilarTitleAndYear(Double)
}

///|
/// A group of duplicate bibliography entries with one primary representative.
#derive(Eq, Debug)
pub(all) struct DuplicateGroup {
  primary_key : String
  duplicate_keys : Array[String]
  reason : DuplicateReason
}

///|
/// Summary report returned by `deduplicate`.
#derive(Eq, Debug)
pub(all) struct DedupReport {
  groups : Array[DuplicateGroup]
  removed_count : Int32
}

///|
fn title_tokens(title : String) -> Map[String, Bool] {
  let norm = normalize_title(title)
  let set : Map[String, Bool] = Map([])
  let tokens = split_ws_tokens(norm)
  for tok in tokens {
    if tok.length() > 0 {
      // For CJK tokens without spaces, add individual characters so similarity works on Chinese titles too
      if contains_cjk(tok) {
        for ch in tok {
          let sb = StringBuilder()
          sb.write_char(ch)
          set[sb.to_string()] = true
        }
      } else {
        set[tok] = true
      }
    }
  }
  set
}

///|
/// Compute Jaccard token similarity in `[0.0, 1.0]` between two titles.
pub fn title_similarity(a : String, b : String) -> Double {
  let na = normalize_title(a)
  let nb = normalize_title(b)
  if na.length() == 0 || nb.length() == 0 {
    return 0.0
  }
  if na == nb {
    return 1.0
  }
  let sa = title_tokens(a)
  let sb = title_tokens(b)
  let mut inter = 0
  let mut union_count = 0
  for k, _ in sa {
    union_count = union_count + 1
    if sb.contains(k) {
      inter = inter + 1
    }
  }
  for k, _ in sb {
    if !sa.contains(k) {
      union_count = union_count + 1
    }
  }
  if union_count == 0 {
    0.0
  } else {
    inter.to_double() / union_count.to_double()
  }
}

///|
fn match_duplicate_reason(a : BibEntry, b : BibEntry) -> DuplicateReason? {
  // 1. Same cite key (case-insensitive)
  if ascii_lower(a.cite_key) == ascii_lower(b.cite_key) {
    return Some(SameCiteKey)
  }
  // 2. Same normalized DOI
  match (a.doi(), b.doi()) {
    (Some(da), Some(db)) => {
      let nda = normalize_doi(da)
      let ndb = normalize_doi(db)
      if nda.length() > 0 && nda == ndb {
        return Some(SameDoi(nda))
      }
    }
    _ => ()
  }
  // 3. Similar title + matching year (or missing year on one side when exact title match)
  match (a.title(), b.title()) {
    (Some(ta), Some(tb)) => {
      let sim = title_similarity(ta, tb)
      let year_ok = match (a.year(), b.year()) {
        (Some(ya), Some(yb)) => trim_ws(ya) == trim_ws(yb)
        _ => sim >= 0.99
      }
      if year_ok && sim >= 0.85 {
        return Some(SimilarTitleAndYear(sim))
      }
    }
    _ => ()
  }
  None
}

///|
fn count_populated_fields(entry : BibEntry) -> Int32 {
  let mut count = 0
  for k in entry.field_order {
    match entry.fields.get(k) {
      Some(v) if trim_ws(v).length() > 0 => count = count + 1
      _ => ()
    }
  }
  count
}

///|
/// Merge missing non-empty fields from `secondary` into `primary` without overwriting existing fields.
fn merge_into(primary : BibEntry, secondary : BibEntry) -> Unit {
  for k in secondary.field_order {
    match secondary.fields.get(k) {
      Some(v) if trim_ws(v).length() > 0 =>
        if !has_non_empty(primary, k) {
          primary.set(k, v)
        }
      _ => ()
    }
  }
}

///|
/// Detect groups of duplicate entries in a `BibDatabase` without mutating it.
pub fn find_duplicates(db : BibDatabase) -> Array[DuplicateGroup] {
  let n = db.entries.length()
  let visited : Array[Bool] = Array::make(n, false)
  let groups : Array[DuplicateGroup] = []
  for i = 0; i < n; i = i + 1 {
    if visited[i] {
      continue
    }
    let cluster : Array[Int32] = [i]
    let mut first_reason : DuplicateReason? = None
    for j = i + 1; j < n; j = j + 1 {
      if visited[j] {
        continue
      }
      match match_duplicate_reason(db.entries[i], db.entries[j]) {
        Some(reason) => {
          visited[j] = true
          cluster.push(j)
          if first_reason is None {
            first_reason = Some(reason)
          }
        }
        None => ()
      }
    }
    if cluster.length() > 1 {
      visited[i] = true
      // Select richest entry in cluster as primary
      let mut best_idx = cluster[0]
      let mut best_score = count_populated_fields(db.entries[best_idx])
      for idx in cluster {
        let sc = count_populated_fields(db.entries[idx])
        if sc > best_score {
          best_score = sc
          best_idx = idx
        }
      }
      let dup_keys : Array[String] = []
      for idx in cluster {
        if idx != best_idx {
          dup_keys.push(db.entries[idx].cite_key)
        }
      }
      groups.push({
        primary_key: db.entries[best_idx].cite_key,
        duplicate_keys: dup_keys,
        reason: match first_reason {
          Some(r) => r
          None => SameCiteKey
        },
      })
    }
  }
  groups
}

///|
/// Deduplicate a `BibDatabase`, keeping the richest record for each duplicate group and merging missing metadata fields.
pub fn deduplicate(db : BibDatabase) -> (BibDatabase, DedupReport) {
  let n = db.entries.length()
  let visited : Array[Bool] = Array::make(n, false)
  let out = BibDatabase::new()
  for k, v in db.strings {
    out.strings[k] = v
  }
  for p in db.preambles {
    out.preambles.push(p)
  }
  for c in db.comments {
    out.comments.push(c)
  }
  let groups : Array[DuplicateGroup] = []
  let mut removed = 0
  for i = 0; i < n; i = i + 1 {
    if visited[i] {
      continue
    }
    let cluster : Array[Int32] = [i]
    let mut first_reason : DuplicateReason? = None
    for j = i + 1; j < n; j = j + 1 {
      if visited[j] {
        continue
      }
      match match_duplicate_reason(db.entries[i], db.entries[j]) {
        Some(reason) => {
          visited[j] = true
          cluster.push(j)
          if first_reason is None {
            first_reason = Some(reason)
          }
        }
        None => ()
      }
    }
    visited[i] = true
    if cluster.length() == 1 {
      out.add_entry(db.entries[i].clone())
    } else {
      let mut best_idx = cluster[0]
      let mut best_score = count_populated_fields(db.entries[best_idx])
      for idx in cluster {
        let sc = count_populated_fields(db.entries[idx])
        if sc > best_score {
          best_score = sc
          best_idx = idx
        }
      }
      let merged = db.entries[best_idx].clone()
      let dup_keys : Array[String] = []
      for idx in cluster {
        if idx != best_idx {
          merge_into(merged, db.entries[idx])
          dup_keys.push(db.entries[idx].cite_key)
          removed = removed + 1
        }
      }
      out.add_entry(merged)
      groups.push({
        primary_key: merged.cite_key,
        duplicate_keys: dup_keys,
        reason: match first_reason {
          Some(r) => r
          None => SameCiteKey
        },
      })
    }
  }
  (out, { groups, removed_count: removed, })
}
