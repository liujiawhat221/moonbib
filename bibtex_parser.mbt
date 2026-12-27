///|
priv struct BibScanner {
  chars : Array[Char]
  len : Int32
  mut pos : Int32
  mut line : Int32
  mut col : Int32
  strings : Map[String, String]
  diagnostics : Array[ParseDiagnostic]
}

///|
fn default_month_strings() -> Map[String, String] {
  {
    "jan": "January",
    "feb": "February",
    "mar": "March",
    "apr": "April",
    "may": "May",
    "jun": "June",
    "jul": "July",
    "aug": "August",
    "sep": "September",
    "oct": "October",
    "nov": "November",
    "dec": "December",
  }
}

///|
fn BibScanner::new(input : String) -> BibScanner {
  let chars = input.to_array()
  {
    chars,
    len: chars.length(),
    pos: 0,
    line: 1,
    col: 1,
    strings: default_month_strings(),
    diagnostics: [],
  }
}

///|
fn BibScanner::eof(self : BibScanner) -> Bool {
  self.pos >= self.len
}

///|
fn BibScanner::peek(self : BibScanner) -> Char? {
  if self.pos < self.len {
    Some(self.chars[self.pos])
  } else {
    None
  }
}

///|
fn BibScanner::advance(self : BibScanner) -> Char? {
  if self.pos >= self.len {
    return None
  }
  let ch = self.chars[self.pos]
  self.pos = self.pos + 1
  if ch == '\n' {
    self.line = self.line + 1
    self.col = 1
  } else {
    self.col = self.col + 1
  }
  Some(ch)
}

///|
fn BibScanner::add_error(self : BibScanner, message : String) -> Unit {
  self.diagnostics.push({ line: self.line, column: self.col, message, })
}

///|
fn BibScanner::skip_ws_and_comments(self : BibScanner) -> Unit {
  while !self.eof() {
    match self.peek() {
      Some(ch) if is_ws_char(ch) => ignore(self.advance())
      Some('%') =>
        while !self.eof() {
          match self.advance() {
            Some('\n') => break
            _ => ()
          }
        }
      _ => break
    }
  }
}

///|
fn is_ident_char(ch : Char) -> Bool {
  is_ascii_alnum(ch) || ch == '_' || ch == '-' || ch == ':' || ch == '.'
}

///|
fn is_cite_key_char(ch : Char) -> Bool {
  !is_ws_char(ch) &&
  ch != ',' &&
  ch != '}' &&
  ch != ')' &&
  ch != '{' &&
  ch != '(' &&
  ch != '=' &&
  ch != '#' &&
  ch != '"' &&
  ch != '%'
}

///|
fn BibScanner::read_ident(self : BibScanner) -> String {
  let sb = StringBuilder()
  while !self.eof() {
    match self.peek() {
      Some(ch) if is_ident_char(ch) => {
        sb.write_char(ch)
        ignore(self.advance())
      }
      _ => break
    }
  }
  sb.to_string()
}

///|
fn BibScanner::read_cite_key(self : BibScanner) -> String {
  let sb = StringBuilder()
  while !self.eof() {
    match self.peek() {
      Some(ch) if is_cite_key_char(ch) => {
        sb.write_char(ch)
        ignore(self.advance())
      }
      _ => break
    }
  }
  sb.to_string()
}

///|
fn BibScanner::read_braced_value(self : BibScanner) -> String {
  // Consume opening '{'
  ignore(self.advance())
  let sb = StringBuilder()
  let mut depth = 1
  while !self.eof() && depth > 0 {
    match self.advance() {
      Some('\\') => {
        sb.write_char('\\')
        match self.advance() {
          Some(esc) => sb.write_char(esc)
          None => break
        }
      }
      Some('{') => {
        depth = depth + 1
        sb.write_char('{')
      }
      Some('}') => {
        depth = depth - 1
        if depth > 0 {
          sb.write_char('}')
        }
      }
      Some(ch) => sb.write_char(ch)
      None => break
    }
  }
  if depth > 0 {
    self.add_error("unterminated '{' in BibTeX value")
  }
  sb.to_string()
}

///|
fn BibScanner::read_quoted_value(self : BibScanner) -> String {
  // Consume opening '"'
  ignore(self.advance())
  let sb = StringBuilder()
  let mut brace_depth = 0
  let mut closed = false
  while !self.eof() {
    match self.advance() {
      Some('\\') => {
        sb.write_char('\\')
        match self.advance() {
          Some(esc) => sb.write_char(esc)
          None => break
        }
      }
      Some('{') => {
        brace_depth = brace_depth + 1
        sb.write_char('{')
      }
      Some('}') => {
        if brace_depth > 0 {
          brace_depth = brace_depth - 1
        }
        sb.write_char('}')
      }
      Some('"') if brace_depth == 0 => {
        closed = true
        break
      }
      Some(ch) => sb.write_char(ch)
      None => break
    }
  }
  if !closed {
    self.add_error("unterminated '\"' in BibTeX value")
  }
  sb.to_string()
}

///|
fn collapse_internal_ws(s : String) -> String {
  let sb = StringBuilder()
  let mut prev_ws = false
  for ch in s {
    if is_ws_char(ch) {
      if !prev_ws {
        sb.write_char(' ')
        prev_ws = true
      }
    } else {
      sb.write_char(ch)
      prev_ws = false
    }
  }
  sb.to_string()
}

///|
fn BibScanner::read_single_value_atom(self : BibScanner) -> String {
  self.skip_ws_and_comments()
  match self.peek() {
    Some('{') => collapse_internal_ws(self.read_braced_value())
    Some('"') => collapse_internal_ws(self.read_quoted_value())
    Some(_) => {
      let token = self.read_ident()
      let lower = ascii_lower(token)
      match self.strings.get(lower) {
        Some(expanded) => expanded
        None => token
      }
    }
    None => ""
  }
}

///|
fn BibScanner::read_value_expr(self : BibScanner) -> String {
  let sb = StringBuilder()
  sb.write_string(self.read_single_value_atom())
  while !self.eof() {
    self.skip_ws_and_comments()
    match self.peek() {
      Some('#') => {
        ignore(self.advance())
        sb.write_string(self.read_single_value_atom())
      }
      _ => break
    }
  }
  trim_ws(sb.to_string())
}

///|
fn BibScanner::read_balanced_raw(
  self : BibScanner,
  open_ch : Char,
  close_ch : Char,
) -> String {
  ignore(self.advance())
  let sb = StringBuilder()
  let mut depth = 1
  while !self.eof() && depth > 0 {
    match self.advance() {
      Some(ch) if ch == open_ch => {
        depth = depth + 1
        sb.write_char(ch)
      }
      Some(ch) if ch == close_ch => {
        depth = depth - 1
        if depth > 0 {
          sb.write_char(ch)
        }
      }
      Some(ch) => sb.write_char(ch)
      None => break
    }
  }
  sb.to_string()
}

///|
fn resolve_crossrefs(db : BibDatabase) -> Unit {
  for i = 0; i < db.entries.length(); i = i + 1 {
    match db.entries[i].get("crossref") {
      Some(parent_key) =>
        match db.find_by_key(parent_key) {
          Some(parent) =>
            for field_name in parent.field_order {
              if field_name != "crossref" && !db.entries[i].has(field_name) {
                match parent.fields.get(field_name) {
                  Some(v) => db.entries[i].set(field_name, v)
                  None => ()
                }
              }
            }
          None => ()
        }
      None => ()
    }
  }
}

///|
/// Parse a BibTeX source document into a `BibDatabase` with structured diagnostics.
/// Supports `@string` macros, `#` concatenation, `@preamble`, `@comment`, `{}`/`()` delimiters, and `crossref` inheritance.
pub fn parse_bibtex(input : String) -> ParseResult {
  let scanner = BibScanner::new(input)
  let db = BibDatabase::new()
  while !scanner.eof() {
    // Scan forward to next '@' (ignoring free text and '%' comments outside entries)
    match scanner.peek() {
      Some('%') =>
        while !scanner.eof() {
          match scanner.advance() {
            Some('\n') => break
            _ => ()
          }
        }
      Some('@') => {
        let entry_line = scanner.line
        ignore(scanner.advance())
        scanner.skip_ws_and_comments()
        let raw_type = scanner.read_ident()
        if raw_type.length() == 0 {
          scanner.add_error("expected entry type after '@'")
          continue
        }
        let lower_type = ascii_lower(raw_type)
        scanner.skip_ws_and_comments()
        let (open_ch, close_ch) = match scanner.peek() {
          Some('{') => ('{', '}')
          Some('(') => ('(', ')')
          _ => {
            scanner.add_error("expected '{' or '(' after @" + raw_type)
            continue
          }
        }
        if lower_type == "comment" {
          let body = trim_ws(scanner.read_balanced_raw(open_ch, close_ch))
          if body.length() > 0 {
            db.comments.push(body)
          }
          continue
        }
        if lower_type == "preamble" {
          ignore(scanner.advance())
          let val = scanner.read_value_expr()
          scanner.skip_ws_and_comments()
          match scanner.peek() {
            Some(c) if c == close_ch => ignore(scanner.advance())
            _ => scanner.add_error("expected closing delimiter for @preamble")
          }
          db.preambles.push(val)
          continue
        }
        if lower_type == "string" {
          ignore(scanner.advance())
          scanner.skip_ws_and_comments()
          let macro_name = ascii_lower(scanner.read_ident())
          scanner.skip_ws_and_comments()
          match scanner.peek() {
            Some('=') => {
              ignore(scanner.advance())
              let macro_val = scanner.read_value_expr()
              scanner.strings[macro_name] = macro_val
              db.strings[macro_name] = macro_val
            }
            _ => scanner.add_error("expected '=' in @string definition")
          }
          scanner.skip_ws_and_comments()
          match scanner.peek() {
            Some(c) if c == close_ch => ignore(scanner.advance())
            _ => scanner.add_error("expected closing delimiter for @string")
          }
          continue
        }
        // Standard bibliography entry
        ignore(scanner.advance())
        scanner.skip_ws_and_comments()
        let cite_key = scanner.read_cite_key()
        if cite_key.length() == 0 {
          scanner.add_error("missing citation key for @" + raw_type)
        }
        let entry = BibEntry::new(
          EntryType::from_string(lower_type),
          cite_key,
          line=entry_line,
        )
        scanner.skip_ws_and_comments()
        match scanner.peek() {
          Some(',') => ignore(scanner.advance())
          Some(c) if c == close_ch => {
            ignore(scanner.advance())
            db.add_entry(entry)
            continue
          }
          _ =>
            scanner.add_error(
              "expected ',' after citation key '" + cite_key + "'",
            )
        }
        // Parse field = value pairs
        let mut entry_closed = false
        while !scanner.eof() {
          scanner.skip_ws_and_comments()
          match scanner.peek() {
            Some(c) if c == close_ch => {
              ignore(scanner.advance())
              entry_closed = true
              break
            }
            Some(',') => {
              ignore(scanner.advance())
              continue
            }
            Some('@') => {
              scanner.add_error(
                "missing closing delimiter for entry '" + cite_key + "'",
              )
              entry_closed = true
              break
            }
            Some(_) => {
              let field_name = scanner.read_ident()
              if field_name.length() == 0 {
                scanner.add_error(
                  "unexpected character in entry '" + cite_key + "'",
                )
                ignore(scanner.advance())
                continue
              }
              scanner.skip_ws_and_comments()
              match scanner.peek() {
                Some('=') => {
                  ignore(scanner.advance())
                  let field_val = scanner.read_value_expr()
                  entry.set(field_name, field_val)
                }
                _ =>
                  scanner.add_error(
                    "expected '=' after field '" + field_name + "'",
                  )
              }
              scanner.skip_ws_and_comments()
              match scanner.peek() {
                Some(',') => ignore(scanner.advance())
                Some(c) if c == close_ch => {
                  ignore(scanner.advance())
                  entry_closed = true
                  break
                }
                _ => ()
              }
            }
            None => break
          }
        }
        if !entry_closed {
          scanner.add_error("unexpected EOF inside entry '" + cite_key + "'")
        }
        db.add_entry(entry)
      }
      _ => ignore(scanner.advance())
    }
  }
  resolve_crossrefs(db)
  { database: db, diagnostics: scanner.diagnostics, }
}

///|
fn make_spaces(count : Int32) -> String {
  let sb = StringBuilder()
  for i = 0; i < count; i = i + 1 {
    sb.write_char(' ')
  }
  sb.to_string()
}

///|
/// Serialize a single `BibEntry` into formatted BibTeX syntax.
pub fn serialize_entry_bibtex(entry : BibEntry, indent~ : Int32 = 2) -> String {
  let pad = make_spaces(indent)
  let sb = StringBuilder()
  sb.write_char('@')
  sb.write_string(entry.entry_type.to_bibtex_name())
  sb.write_char('{')
  sb.write_string(entry.cite_key)
  let n = entry.field_order.length()
  if n > 0 {
    sb.write_string(",\n")
  } else {
    sb.write_char('\n')
  }
  for i = 0; i < n; i = i + 1 {
    let k = entry.field_order[i]
    let v = match entry.fields.get(k) {
      Some(s) => s
      None => ""
    }
    sb.write_string(pad)
    sb.write_string(k)
    sb.write_string(" = {")
    sb.write_string(v)
    sb.write_char('}')
    if i + 1 < n {
      sb.write_char(',')
    }
    sb.write_char('\n')
  }
  sb.write_char('}')
  sb.to_string()
}

///|
/// Serialize an entire `BibDatabase` (including `@string`, `@preamble`, and all entries) into formatted BibTeX.
pub fn serialize_bibtex(db : BibDatabase, indent~ : Int32 = 2) -> String {
  let sb = StringBuilder()
  let mut wrote_block = false
  // Deterministic sorted order for @string keys
  let string_keys : Array[String] = []
  for k, _ in db.strings {
    string_keys.push(k)
  }
  string_keys.sort_by(fn(a, b) { lex_compare(a, b) })
  for k in string_keys {
    match db.strings.get(k) {
      Some(v) => {
        if wrote_block {
          sb.write_string("\n\n")
        }
        sb.write_string("@string{")
        sb.write_string(k)
        sb.write_string(" = {")
        sb.write_string(v)
        sb.write_string("}}")
        wrote_block = true
      }
      None => ()
    }
  }
  for p in db.preambles {
    if wrote_block {
      sb.write_string("\n\n")
    }
    sb.write_string("@preamble{\"")
    sb.write_string(p)
    sb.write_string("\"}")
    wrote_block = true
  }
  for entry in db.entries {
    if wrote_block {
      sb.write_string("\n\n")
    }
    sb.write_string(serialize_entry_bibtex(entry, indent~))
    wrote_block = true
  }
  sb.to_string()
}
