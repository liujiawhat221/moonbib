///|
fn ascii_upper_str(s : String) -> String {
  let sb = StringBuilder()
  for ch in s {
    match ch {
      'a'..<='z' => sb.write_char((ch.to_int() - 32).unsafe_to_char())
      'ä' => sb.write_char('Ä')
      'ö' => sb.write_char('Ö')
      'ü' => sb.write_char('Ü')
      'á' => sb.write_char('Á')
      'é' => sb.write_char('É')
      'í' => sb.write_char('Í')
      'ó' => sb.write_char('Ó')
      'ú' => sb.write_char('Ú')
      'à' => sb.write_char('À')
      'è' => sb.write_char('È')
      'ñ' => sb.write_char('Ñ')
      'ç' => sb.write_char('Ç')
      'å' => sb.write_char('Å')
      'ø' => sb.write_char('Ø')
      'æ' => sb.write_char('Æ')
      'œ' => sb.write_char('Œ')
      'š' => sb.write_char('Š')
      'č' => sb.write_char('Č')
      'ř' => sb.write_char('Ř')
      'ž' => sb.write_char('Ž')
      'ł' => sb.write_char('Ł')
      'ő' => sb.write_char('Ő')
      'ű' => sb.write_char('Ű')
      _ => sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
/// Split a string by whitespace outside `{...}` braces.
fn split_ws_tokens(s : String) -> Array[String] {
  let result : Array[String] = []
  let chars = s.to_array()
  let len = chars.length()
  let sb = StringBuilder()
  let mut depth = 0
  let mut i = 0
  while i < len {
    let ch = chars[i]
    if ch == '{' {
      depth = depth + 1
      sb.write_char(ch)
    } else if ch == '}' {
      if depth > 0 {
        depth = depth - 1
      }
      sb.write_char(ch)
    } else if depth == 0 && is_ws_char(ch) {
      let tok = sb.to_string()
      if tok.length() > 0 {
        result.push(tok)
        sb.reset()
      }
    } else {
      sb.write_char(ch)
    }
    i = i + 1
  }
  let tail = sb.to_string()
  if tail.length() > 0 {
    result.push(tail)
  }
  result
}

///|
/// Split a raw BibTeX author list on top-level `and` (case-insensitive, respecting `{...}`).
fn split_top_level_and(raw : String) -> Array[String] {
  let result : Array[String] = []
  let chars = raw.to_array()
  let len = chars.length()
  let sb = StringBuilder()
  let mut depth = 0
  let mut i = 0
  while i < len {
    let ch = chars[i]
    if ch == '{' {
      depth = depth + 1
      sb.write_char(ch)
      i = i + 1
      continue
    }
    if ch == '}' {
      if depth > 0 {
        depth = depth - 1
      }
      sb.write_char(ch)
      i = i + 1
      continue
    }
    // Check top-level `<ws>and<ws>`
    if depth == 0 && is_ws_char(ch) {
      let mut j = i
      while j < len && is_ws_char(chars[j]) {
        j = j + 1
      }
      if j + 3 <= len {
        let c0 = chars[j]
        let c1 = chars[j + 1]
        let c2 = chars[j + 2]
        let is_and = (c0 == 'a' || c0 == 'A') &&
          (c1 == 'n' || c1 == 'N') &&
          (c2 == 'd' || c2 == 'D')
        if is_and && j + 3 < len && is_ws_char(chars[j + 3]) {
          let part = trim_ws(sb.to_string())
          if part.length() > 0 {
            result.push(part)
          }
          sb.reset()
          i = j + 3
          while i < len && is_ws_char(chars[i]) {
            i = i + 1
          }
          continue
        }
      }
    }
    sb.write_char(ch)
    i = i + 1
  }
  let tail = trim_ws(sb.to_string())
  if tail.length() > 0 {
    result.push(tail)
  }
  result
}

///|
/// Split a string by top-level commas (outside `{...}`).
fn split_top_level_commas(s : String) -> Array[String] {
  let result : Array[String] = []
  let sb = StringBuilder()
  let mut depth = 0
  for ch in s {
    if ch == '{' {
      depth = depth + 1
      sb.write_char(ch)
    } else if ch == '}' {
      if depth > 0 {
        depth = depth - 1
      }
      sb.write_char(ch)
    } else if ch == ',' && depth == 0 {
      result.push(trim_ws(sb.to_string()))
      sb.reset()
    } else {
      sb.write_char(ch)
    }
  }
  result.push(trim_ws(sb.to_string()))
  result
}

///|
/// Check if the entire string is wrapped in a single matching `{...}` pair (institutional author).
fn is_brace_wrapped_single(s : String) -> Bool {
  let chars = s.to_array()
  let len = chars.length()
  if len < 2 || chars[0] != '{' || chars[len - 1] != '}' {
    return false
  }
  let mut depth = 0
  for i = 0; i < len; i = i + 1 {
    if chars[i] == '{' {
      depth = depth + 1
    } else if chars[i] == '}' {
      depth = depth - 1
      if depth == 0 && i < len - 1 {
        return false
      }
    }
  }
  depth == 0
}

///|
/// Return true if a word begins with an ASCII lowercase letter (BibTeX `von` particle heuristic).
fn starts_with_lower(word : String) -> Bool {
  for ch in word {
    if is_ascii_alpha(ch) {
      return ch >= 'a' && ch <= 'z'
    }
  }
  false
}

///|
fn join_words(words : Array[String], start : Int32, end : Int32) -> String {
  let sb = StringBuilder()
  for i = start; i < end; i = i + 1 {
    if i > start {
      sb.write_char(' ')
    }
    sb.write_string(decode_latex(words[i]))
  }
  trim_ws(sb.to_string())
}

///|
/// Split `[von] Last` words into `(particle, family)`.
fn split_von_last(words : Array[String]) -> (String, String) {
  let n = words.length()
  if n == 0 {
    return ("", "")
  }
  if n == 1 {
    return ("", decode_latex(words[0]))
  }
  // Find last lowercase word before the final word
  let mut last_lower = -1
  for i = 0; i < n - 1; i = i + 1 {
    if starts_with_lower(words[i]) {
      last_lower = i
    }
  }
  if last_lower >= 0 {
    (join_words(words, 0, last_lower + 1), join_words(words, last_lower + 1, n))
  } else {
    ("", join_words(words, 0, n))
  }
}

///|
/// Parse a single author segment into a structured `Author`.
fn parse_single_author(raw : String) -> Author {
  let trimmed = trim_ws(raw)
  if trimmed.length() == 0 {
    return Author::new("")
  }
  // Institutional / brace-protected corporate author: {IEEE Computer Society}
  if is_brace_wrapped_single(trimmed) {
    return Author::new(trim_ws(decode_latex(trimmed)))
  }
  let comma_parts = split_top_level_commas(trimmed)
  if comma_parts.length() >= 3 {
    // Format: von Last, Jr., First
    let (particle, family) = split_von_last(split_ws_tokens(comma_parts[0]))
    let suffix = trim_ws(decode_latex(comma_parts[1]))
    let given = trim_ws(decode_latex(comma_parts[2]))
    return Author::new(family, given~, particle~, suffix~)
  }
  if comma_parts.length() == 2 {
    // Format: von Last, First
    let (particle, family) = split_von_last(split_ws_tokens(comma_parts[0]))
    let given = trim_ws(decode_latex(comma_parts[1]))
    return Author::new(family, given~, particle~)
  }
  // Format: First von Last (or CJK single token)
  let decoded = trim_ws(decode_latex(trimmed))
  if contains_cjk(decoded) && split_ws_tokens(trimmed).length() == 1 {
    return Author::new(decoded)
  }
  let words = split_ws_tokens(trimmed)
  let n = words.length()
  if n == 0 {
    return Author::new("")
  }
  if n == 1 {
    return Author::new(decode_latex(words[0]))
  }
  // Find first and last lowercase von-particle among words[0..n-1]
  let mut first_lower = -1
  let mut last_lower = -1
  for i = 0; i < n - 1; i = i + 1 {
    if starts_with_lower(words[i]) {
      if first_lower == -1 {
        first_lower = i
      }
      last_lower = i
    }
  }
  if first_lower >= 0 {
    let given = join_words(words, 0, first_lower)
    let particle = join_words(words, first_lower, last_lower + 1)
    let family = join_words(words, last_lower + 1, n)
    Author::new(family, given~, particle~)
  } else {
    let given = join_words(words, 0, n - 1)
    let family = decode_latex(words[n - 1])
    Author::new(family, given~)
  }
}

///|
/// Parse a BibTeX author field string into an array of structured `Author` values.
pub fn parse_authors(raw : String) -> Array[Author] {
  let parts = split_top_level_and(raw)
  let authors : Array[Author] = []
  for part in parts {
    let author = parse_single_author(part)
    if author.family.length() > 0 || author.given.length() > 0 {
      authors.push(author)
    }
  }
  authors
}

///|
/// Extract uppercase initials from a Western given name (e.g., "Donald Ervin" -> "D. E." or "D E").
pub fn author_initials(
  given : String,
  with_dots~ : Bool = true,
  with_spaces~ : Bool = true,
) -> String {
  let tokens = split_ws_tokens(given)
  let parts : Array[String] = []
  for tok in tokens {
    // Handle hyphenated given names like "Jean-Luc" -> "J.-L." or "J L"
    let sub_sb = StringBuilder()
    let mut need_initial = true
    let mut had_part = false
    for ch in tok {
      if ch == '-' {
        if had_part && with_dots {
          sub_sb.write_char('-')
        } else if had_part && with_spaces {
          sub_sb.write_char(' ')
        }
        need_initial = true
      } else if need_initial && (is_ascii_alpha(ch) || ch.to_int() >= 0x00C0) {
        let up = match ch {
          'a'..<='z' => (ch.to_int() - 32).unsafe_to_char()
          _ => ch
        }
        sub_sb.write_char(up)
        if with_dots {
          sub_sb.write_char('.')
        }
        need_initial = false
        had_part = true
      }
    }
    let piece = sub_sb.to_string()
    if piece.length() > 0 {
      parts.push(piece)
    }
  }
  let sb = StringBuilder()
  for i = 0; i < parts.length(); i = i + 1 {
    if i > 0 && with_spaces {
      sb.write_char(' ')
    }
    sb.write_string(parts[i])
  }
  sb.to_string()
}

///|
fn family_with_particle(author : Author) -> String {
  if author.particle.length() > 0 {
    author.particle + " " + author.family
  } else {
    author.family
  }
}

///|
/// Format a single author according to GB/T 7714-2015:
/// - CJK: full name as-is (e.g., `张三`)
/// - Western: uppercase surname + space-separated dotless initials (e.g., `KNUTH D E`)
fn format_single_gbt7714(author : Author) -> String {
  if author.is_cjk() {
    author.full_name()
  } else if author.given.length() == 0 {
    ascii_upper_str(family_with_particle(author))
  } else {
    let sur = ascii_upper_str(family_with_particle(author))
    let inits = author_initials(author.given, with_dots=false, with_spaces=true)
    if inits.length() > 0 {
      sur + " " + inits
    } else {
      sur
    }
  }
}

///|
/// Format an author list according to GB/T 7714-2015 (up to 3 authors, followed by `等` or `et al.`).
pub fn format_authors_gbt7714(authors : Array[Author]) -> String {
  let n = authors.length()
  if n == 0 {
    return ""
  }
  let limit = if n > 3 { 3 } else { n }
  let sb = StringBuilder()
  for i = 0; i < limit; i = i + 1 {
    if i > 0 {
      sb.write_string(", ")
    }
    sb.write_string(format_single_gbt7714(authors[i]))
  }
  if n > 3 {
    if authors[0].is_cjk() {
      sb.write_string(", 等")
    } else {
      sb.write_string(", et al.")
    }
  }
  sb.to_string()
}

///|
fn format_single_ieee(author : Author) -> String {
  if author.is_cjk() {
    author.full_name()
  } else if author.given.length() == 0 {
    family_with_particle(author)
  } else {
    let inits = author_initials(author.given, with_dots=true, with_spaces=true)
    let base = inits + " " + family_with_particle(author)
    if author.suffix.length() > 0 {
      base + ", " + author.suffix
    } else {
      base
    }
  }
}

///|
/// Format an author list according to IEEE style (`A. Author`, `A. Author and B. Author`, `et al.` for 7+).
pub fn format_authors_ieee(authors : Array[Author]) -> String {
  let n = authors.length()
  if n == 0 {
    return ""
  }
  if n == 1 {
    return format_single_ieee(authors[0])
  }
  if n == 2 {
    return format_single_ieee(authors[0]) +
      " and " +
      format_single_ieee(authors[1])
  }
  if n >= 7 {
    return format_single_ieee(authors[0]) + " et al."
  }
  let sb = StringBuilder()
  for i = 0; i < n; i = i + 1 {
    if i == n - 1 {
      sb.write_string(", and ")
    } else if i > 0 {
      sb.write_string(", ")
    }
    sb.write_string(format_single_ieee(authors[i]))
  }
  sb.to_string()
}

///|
fn format_single_apa7(author : Author) -> String {
  if author.is_cjk() {
    author.full_name()
  } else if author.given.length() == 0 {
    family_with_particle(author)
  } else {
    let inits = author_initials(author.given, with_dots=true, with_spaces=true)
    let base = family_with_particle(author) + ", " + inits
    if author.suffix.length() > 0 {
      base + ", " + author.suffix
    } else {
      base
    }
  }
}

///|
/// Format an author list according to APA 7th edition (`Author, A., & Author, B.`).
pub fn format_authors_apa7(authors : Array[Author]) -> String {
  let n = authors.length()
  if n == 0 {
    return ""
  }
  if n == 1 {
    return format_single_apa7(authors[0])
  }
  let sb = StringBuilder()
  for i = 0; i < n; i = i + 1 {
    if i == n - 1 {
      sb.write_string(", & ")
    } else if i > 0 {
      sb.write_string(", ")
    }
    sb.write_string(format_single_apa7(authors[i]))
  }
  sb.to_string()
}

///|
fn format_single_chicago_first(author : Author) -> String {
  if author.is_cjk() || author.given.length() == 0 {
    author.full_name()
  } else {
    let base = family_with_particle(author) + ", " + author.given
    if author.suffix.length() > 0 {
      base + ", " + author.suffix
    } else {
      base
    }
  }
}

///|
/// Format an author list according to Chicago Notes & Bibliography style.
pub fn format_authors_chicago(authors : Array[Author]) -> String {
  let n = authors.length()
  if n == 0 {
    return ""
  }
  if n == 1 {
    return format_single_chicago_first(authors[0])
  }
  let sb = StringBuilder()
  sb.write_string(format_single_chicago_first(authors[0]))
  for i = 1; i < n; i = i + 1 {
    if i == n - 1 {
      sb.write_string(", and ")
    } else {
      sb.write_string(", ")
    }
    sb.write_string(authors[i].full_name())
  }
  sb.to_string()
}
