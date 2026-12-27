///|
/// Diagnostic severity level for bibliography validation issues.
#derive(Eq, Debug)
pub(all) enum Severity {
  Error
  Warning
  Info
}

///|
pub fn Severity::label(self : Severity) -> String {
  match self {
    Error => "ERROR"
    Warning => "WARN"
    Info => "INFO"
  }
}

///|
/// A single validation issue discovered in a bibliography entry.
#derive(Eq, Debug)
pub(all) struct ValidationIssue {
  cite_key : String
  rule : String
  severity : Severity
  message : String
}

///|
/// Aggregated bibliography validation report.
#derive(Eq, Debug)
pub(all) struct ValidationReport {
  issues : Array[ValidationIssue]
}

///|
/// Count of `Error`-level issues.
pub fn ValidationReport::error_count(self : ValidationReport) -> Int32 {
  let mut count = 0
  for issue in self.issues {
    if issue.severity == Error {
      count = count + 1
    }
  }
  count
}

///|
/// Count of `Warning`-level issues.
pub fn ValidationReport::warning_count(self : ValidationReport) -> Int32 {
  let mut count = 0
  for issue in self.issues {
    if issue.severity == Warning {
      count = count + 1
    }
  }
  count
}

///|
/// Return true when there are zero `Error`-level issues.
pub fn ValidationReport::is_valid(self : ValidationReport) -> Bool {
  self.error_count() == 0
}

///|
/// Render the validation report as human-readable diagnostic lines.
pub fn ValidationReport::format_text(self : ValidationReport) -> String {
  if self.issues.is_empty() {
    return "OK: 0 errors, 0 warnings."
  }
  let sb = StringBuilder()
  for issue in self.issues {
    sb.write_char('[')
    sb.write_string(issue.severity.label())
    sb.write_string("] ")
    sb.write_string(issue.cite_key)
    sb.write_string(" (")
    sb.write_string(issue.rule)
    sb.write_string("): ")
    sb.write_string(issue.message)
    sb.write_char('\n')
  }
  sb.write_string("Summary: ")
  sb.write_string(self.error_count().to_string())
  sb.write_string(" error(s), ")
  sb.write_string(self.warning_count().to_string())
  sb.write_string(" warning(s).")
  sb.to_string()
}

///|
fn parse_positive_int(s : String) -> Int32? {
  let t = trim_ws(s)
  if t.length() == 0 {
    return None
  }
  let mut acc = 0
  for ch in t {
    if ch >= '0' && ch <= '9' {
      acc = acc * 10 + (ch.to_int() - '0'.to_int())
    } else {
      return None
    }
  }
  Some(acc)
}

///|
fn is_valid_doi_format(raw : String) -> Bool {
  let doi = normalize_doi(raw)
  if !doi.has_prefix("10.") {
    return false
  }
  let chars = doi.to_array()
  let len = chars.length()
  let mut i = 3
  let mut registrant_digits = 0
  while i < len && chars[i] != '/' {
    if chars[i] >= '0' && chars[i] <= '9' {
      registrant_digits = registrant_digits + 1
    } else if chars[i] == '.' {
      // sub-registrant separator allowed (e.g. 10.1000.12/...)
      ()
    } else {
      return false
    }
    i = i + 1
  }
  registrant_digits >= 4 && i < len - 1 && chars[i] == '/'
}

///|
fn is_valid_url_format(raw : String) -> Bool {
  let lower = ascii_lower(trim_ws(raw))
  (lower.has_prefix("http://") && lower.length() > 7) ||
  (lower.has_prefix("https://") && lower.length() > 8)
}

///|
fn has_balanced_braces(s : String) -> Bool {
  let chars = s.to_array()
  let len = chars.length()
  let mut depth = 0
  let mut i = 0
  while i < len {
    let ch = chars[i]
    if ch == '\\' && i + 1 < len {
      i = i + 2
      continue
    }
    if ch == '{' {
      depth = depth + 1
    } else if ch == '}' {
      depth = depth - 1
      if depth < 0 {
        return false
      }
    }
    i = i + 1
  }
  depth == 0
}

///|
fn has_non_empty(entry : BibEntry, field : String) -> Bool {
  match entry.get(field) {
    Some(v) => trim_ws(v).length() > 0
    None => false
  }
}

///|
fn check_required_fields(
  entry : BibEntry,
  issues : Array[ValidationIssue],
) -> Unit {
  let reqs : Array[String] = match entry.entry_type {
    Article => ["author", "title", "journal", "year"]
    InProceedings => ["author", "title", "booktitle", "year"]
    InCollection => ["author", "title", "booktitle", "publisher", "year"]
    PhdThesis | MastersThesis => ["author", "title", "school", "year"]
    TechReport => ["author", "title", "institution", "year"]
    Proceedings => ["title", "year"]
    Unpublished => ["author", "title"]
    Book => ["title", "publisher", "year"]
    Booklet | Manual => ["title"]
    Misc | Other(_) => []
  }
  for field in reqs {
    if !has_non_empty(entry, field) {
      issues.push({
        cite_key: entry.cite_key,
        rule: "missing-required-field",
        severity: Error,
        message: "missing required field '" +
        field +
        "' for @" +
        entry.entry_type.to_bibtex_name(),
      })
    }
  }
  // Book requires either author or editor
  if entry.entry_type == Book &&
    !has_non_empty(entry, "author") &&
    !has_non_empty(entry, "editor") {
    issues.push({
      cite_key: entry.cite_key,
      rule: "missing-required-field",
      severity: Error,
      message: "missing required field 'author' or 'editor' for @book",
    })
  }
}

///|
/// Validate all entries in a `BibDatabase` against 9 academic bibliography lint rules.
pub fn validate(db : BibDatabase) -> ValidationReport {
  let issues : Array[ValidationIssue] = []
  let seen_keys : Map[String, Bool] = Map([])
  let all_keys : Map[String, Bool] = Map([])
  for entry in db.entries {
    all_keys[ascii_lower(entry.cite_key)] = true
  }
  for entry in db.entries {
    let lower_key = ascii_lower(entry.cite_key)
    // Rule 1: duplicate-key
    if seen_keys.contains(lower_key) {
      issues.push({
        cite_key: entry.cite_key,
        rule: "duplicate-key",
        severity: Error,
        message: "duplicate citation key '" + entry.cite_key + "'",
      })
    } else {
      seen_keys[lower_key] = true
    }
    // Rule 2: missing-required-field
    check_required_fields(entry, issues)
    // Rule 3 & 4: empty-field & unbalanced-braces
    for k in entry.field_order {
      match entry.fields.get(k) {
        Some(v) =>
          if trim_ws(v).length() == 0 {
            issues.push({
              cite_key: entry.cite_key,
              rule: "empty-field",
              severity: Warning,
              message: "field '" + k + "' is empty",
            })
          } else if !has_balanced_braces(v) {
            issues.push({
              cite_key: entry.cite_key,
              rule: "unbalanced-braces",
              severity: Error,
              message: "field '" + k + "' has unbalanced braces",
            })
          }
        None => ()
      }
    }
    // Rule 5: invalid-year
    match entry.year() {
      Some(y) if trim_ws(y).length() > 0 =>
        match parse_positive_int(y) {
          Some(num) if num >= 1400 && num <= 2100 => ()
          _ =>
            issues.push({
              cite_key: entry.cite_key,
              rule: "invalid-year",
              severity: Warning,
              message: "implausible or non-numeric year '" + y + "'",
            })
        }
      _ => ()
    }
    // Rule 6: invalid-doi
    match entry.doi() {
      Some(d) if trim_ws(d).length() > 0 =>
        if !is_valid_doi_format(d) {
          issues.push({
            cite_key: entry.cite_key,
            rule: "invalid-doi",
            severity: Warning,
            message: "malformed DOI '" + d + "'",
          })
        }
      _ => ()
    }
    // Rule 7: invalid-url
    match entry.url() {
      Some(u) if trim_ws(u).length() > 0 =>
        if !is_valid_url_format(u) {
          issues.push({
            cite_key: entry.cite_key,
            rule: "invalid-url",
            severity: Warning,
            message: "URL should start with http:// or https://: '" + u + "'",
          })
        }
      _ => ()
    }
    // Rule 8: invalid-pages
    match entry.pages() {
      Some(p) if trim_ws(p).length() > 0 => {
        let (sp, ep) = split_page_range(p)
        if sp.length() > 0 && ep.length() > 0 {
          match (parse_positive_int(sp), parse_positive_int(ep)) {
            (Some(s_num), Some(e_num)) if s_num > e_num =>
              issues.push({
                cite_key: entry.cite_key,
                rule: "invalid-pages",
                severity: Warning,
                message: "descending page range '" + p + "'",
              })
            _ => ()
          }
        }
      }
      _ => ()
    }
    // Rule 9: unresolved-crossref
    match entry.get("crossref") {
      Some(xref) if trim_ws(xref).length() > 0 =>
        if !all_keys.contains(ascii_lower(trim_ws(xref))) {
          issues.push({
            cite_key: entry.cite_key,
            rule: "unresolved-crossref",
            severity: Warning,
            message: "unresolved crossref target '" + xref + "'",
          })
        }
      _ => ()
    }
  }
  { issues, }
}
