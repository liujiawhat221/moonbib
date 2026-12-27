///|
fn is_ascii_alpha(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')
}

///|
fn is_ascii_alnum(ch : Char) -> Bool {
  is_ascii_alpha(ch) || (ch >= '0' && ch <= '9')
}

///|
/// Apply a single-character LaTeX diacritic accent command to a base letter.
fn apply_diacritic(accent : Char, base : Char) -> Char? {
  match (accent, base) {
    // Umlaut / diaeresis: \"a
    ('"', 'a') => Some('ä')
    ('"', 'e') => Some('ë')
    ('"', 'i') => Some('ï')
    ('"', 'o') => Some('ö')
    ('"', 'u') => Some('ü')
    ('"', 'y') => Some('ÿ')
    ('"', 'A') => Some('Ä')
    ('"', 'E') => Some('Ë')
    ('"', 'I') => Some('Ï')
    ('"', 'O') => Some('Ö')
    ('"', 'U') => Some('Ü')
    ('"', 'Y') => Some('Ÿ')
    // Acute: \'e
    ('\'', 'a') => Some('á')
    ('\'', 'e') => Some('é')
    ('\'', 'i') => Some('í')
    ('\'', 'o') => Some('ó')
    ('\'', 'u') => Some('ú')
    ('\'', 'y') => Some('ý')
    ('\'', 'c') => Some('ć')
    ('\'', 'n') => Some('ń')
    ('\'', 's') => Some('ś')
    ('\'', 'z') => Some('ź')
    ('\'', 'A') => Some('Á')
    ('\'', 'E') => Some('É')
    ('\'', 'I') => Some('Í')
    ('\'', 'O') => Some('Ó')
    ('\'', 'U') => Some('Ú')
    ('\'', 'Y') => Some('Ý')
    ('\'', 'C') => Some('Ć')
    ('\'', 'N') => Some('Ń')
    ('\'', 'S') => Some('Ś')
    ('\'', 'Z') => Some('Ź')
    // Grave: \`e
    ('`', 'a') => Some('à')
    ('`', 'e') => Some('è')
    ('`', 'i') => Some('ì')
    ('`', 'o') => Some('ò')
    ('`', 'u') => Some('ù')
    ('`', 'A') => Some('À')
    ('`', 'E') => Some('È')
    ('`', 'I') => Some('Ì')
    ('`', 'O') => Some('Ò')
    ('`', 'U') => Some('Ù')
    // Circumflex: \^o
    ('^', 'a') => Some('â')
    ('^', 'e') => Some('ê')
    ('^', 'i') => Some('î')
    ('^', 'o') => Some('ô')
    ('^', 'u') => Some('û')
    ('^', 'A') => Some('Â')
    ('^', 'E') => Some('Ê')
    ('^', 'I') => Some('Î')
    ('^', 'O') => Some('Ô')
    ('^', 'U') => Some('Û')
    // Tilde: \~n
    ('~', 'a') => Some('ã')
    ('~', 'n') => Some('ñ')
    ('~', 'o') => Some('õ')
    ('~', 'A') => Some('Ã')
    ('~', 'N') => Some('Ñ')
    ('~', 'O') => Some('Õ')
    // Macron: \=a
    ('=', 'a') => Some('ā')
    ('=', 'e') => Some('ē')
    ('=', 'i') => Some('ī')
    ('=', 'o') => Some('ō')
    ('=', 'u') => Some('ū')
    ('=', 'A') => Some('Ā')
    ('=', 'E') => Some('Ē')
    ('=', 'I') => Some('Ī')
    ('=', 'O') => Some('Ō')
    ('=', 'U') => Some('Ū')
    // Dot above: \.z
    ('.', 'c') => Some('ċ')
    ('.', 'e') => Some('ė')
    ('.', 'g') => Some('ġ')
    ('.', 'I') => Some('İ')
    ('.', 'z') => Some('ż')
    ('.', 'Z') => Some('Ż')
    // Cedilla: \c{c}
    ('c', 'c') => Some('ç')
    ('c', 'C') => Some('Ç')
    ('c', 's') => Some('ş')
    ('c', 'S') => Some('Ş')
    // Caron / hacek: \v{s}
    ('v', 'c') => Some('č')
    ('v', 'C') => Some('Č')
    ('v', 'r') => Some('ř')
    ('v', 'R') => Some('Ř')
    ('v', 's') => Some('š')
    ('v', 'S') => Some('Š')
    ('v', 'z') => Some('ž')
    ('v', 'Z') => Some('Ž')
    // Breve: \u{a}
    ('u', 'a') => Some('ă')
    ('u', 'A') => Some('Ă')
    ('u', 'g') => Some('ğ')
    ('u', 'G') => Some('Ğ')
    // Ring above: \r{a}
    ('r', 'a') => Some('å')
    ('r', 'A') => Some('Å')
    ('r', 'u') => Some('ů')
    ('r', 'U') => Some('Ů')
    // Double acute: \H{o}
    ('H', 'o') => Some('ő')
    ('H', 'O') => Some('Ő')
    ('H', 'u') => Some('ű')
    ('H', 'U') => Some('Ű')
    _ => None
  }
}

///|
/// Read the target letter after a diacritic command, supporting `{x}`, `{\i}`, or bare `x`.
fn read_accent_target(chars : Array[Char], pos : Int32) -> (Char, Int32)? {
  let len = chars.length()
  let mut p = pos
  while p < len && chars[p] == ' ' {
    p = p + 1
  }
  if p >= len {
    return None
  }
  if chars[p] == '{' {
    let mut inner = p + 1
    // Handle {\i} or {\j}
    if inner + 1 < len &&
      chars[inner] == '\\' &&
      (chars[inner + 1] == 'i' || chars[inner + 1] == 'j') {
      let base = chars[inner + 1]
      inner = inner + 2
      if inner < len && chars[inner] == '}' {
        return Some((base, inner + 1))
      }
    }
    if inner + 1 < len && chars[inner + 1] == '}' {
      return Some((chars[inner], inner + 2))
    }
    return None
  }
  if chars[p] == '\\' &&
    p + 1 < len &&
    (chars[p + 1] == 'i' || chars[p + 1] == 'j') {
    return Some((chars[p + 1], p + 2))
  }
  Some((chars[p], p + 1))
}

///|
/// Extract a balanced `{...}` group starting at `pos` (where `chars[pos] == '{'`).
fn read_braced_group(chars : Array[Char], pos : Int32) -> (String, Int32)? {
  let len = chars.length()
  if pos >= len || chars[pos] != '{' {
    return None
  }
  let sb = StringBuilder()
  let mut depth = 1
  let mut i = pos + 1
  while i < len && depth > 0 {
    let ch = chars[i]
    if ch == '\\' && i + 1 < len {
      sb.write_char(ch)
      sb.write_char(chars[i + 1])
      i = i + 2
      continue
    }
    if ch == '{' {
      depth = depth + 1
      sb.write_char(ch)
    } else if ch == '}' {
      depth = depth - 1
      if depth > 0 {
        sb.write_char(ch)
      }
    } else {
      sb.write_char(ch)
    }
    i = i + 1
  }
  if depth == 0 {
    Some((sb.to_string(), i))
  } else {
    None
  }
}

///|
/// Decode LaTeX accents, ligatures, escaped symbols, typography, and protective BibTeX braces into clean Unicode text.
pub fn decode_latex(input : String) -> String {
  let chars = input.to_array()
  let len = chars.length()
  let sb = StringBuilder()
  let mut i = 0
  while i < len {
    let ch = chars[i]
    if ch == '\\' && i + 1 < len {
      let next = chars[i + 1]
      // Punctuation diacritics: \" \' \` \^ \~ \= \.
      if next == '"' ||
        next == '\'' ||
        next == '`' ||
        next == '^' ||
        next == '~' ||
        next == '=' ||
        next == '.' {
        match read_accent_target(chars, i + 2) {
          Some((base, next_pos)) =>
            match apply_diacritic(next, base) {
              Some(composed) => {
                sb.write_char(composed)
                i = next_pos
                continue
              }
              None => {
                sb.write_char(base)
                i = next_pos
                continue
              }
            }
          None => {
            sb.write_char(next)
            i = i + 2
            continue
          }
        }
      }
      // Escaped special symbols: \& \% \$ \# \_ \{ \} \\
      if next == '&' ||
        next == '%' ||
        next == '$' ||
        next == '#' ||
        next == '_' ||
        next == '{' ||
        next == '}' ||
        next == '\\' {
        sb.write_char(next)
        i = i + 2
        continue
      }
      // Alphabetic control sequence: \cmd
      if is_ascii_alpha(next) {
        let cmd_sb = StringBuilder()
        let mut j = i + 1
        while j < len && is_ascii_alpha(chars[j]) {
          cmd_sb.write_char(chars[j])
          j = j + 1
        }
        let cmd = cmd_sb.to_string()
        // Letter-named diacritics: \c, \v, \u, \r, \H
        if cmd == "c" || cmd == "v" || cmd == "u" || cmd == "r" || cmd == "H" {
          let accent_ch = cmd.to_array()[0]
          match read_accent_target(chars, j) {
            Some((base, next_pos)) => {
              match apply_diacritic(accent_ch, base) {
                Some(composed) => sb.write_char(composed)
                None => sb.write_char(base)
              }
              i = next_pos
              continue
            }
            None => ()
          }
        }
        // Ligatures and special letters
        let special = match cmd {
          "aa" => Some("å")
          "AA" => Some("Å")
          "o" => Some("ø")
          "O" => Some("Ø")
          "ae" => Some("æ")
          "AE" => Some("Æ")
          "oe" => Some("œ")
          "OE" => Some("Œ")
          "ss" => Some("ß")
          "l" => Some("ł")
          "L" => Some("Ł")
          "i" => Some("ı")
          "textendash" => Some("–")
          "textemdash" => Some("—")
          _ => None
        }
        match special {
          Some(replacement) => {
            sb.write_string(replacement)
            // Consume optional empty brace pair {} or trailing space after control word
            if j + 1 < len && chars[j] == '{' && chars[j + 1] == '}' {
              i = j + 2
            } else if j < len && chars[j] == ' ' {
              i = j + 1
            } else {
              i = j
            }
            continue
          }
          None => ()
        }
        // Formatting wrappers: \emph{...}, \textbf{...}, etc.
        if cmd == "emph" ||
          cmd == "textbf" ||
          cmd == "textit" ||
          cmd == "texttt" ||
          cmd == "textrm" ||
          cmd == "textsc" ||
          cmd == "text" ||
          cmd == "url" {
          let mut k = j
          while k < len && chars[k] == ' ' {
            k = k + 1
          }
          match read_braced_group(chars, k) {
            Some((inner, next_pos)) => {
              if cmd == "url" {
                sb.write_string(inner)
              } else {
                sb.write_string(decode_latex(inner))
              }
              i = next_pos
              continue
            }
            None => ()
          }
        }
        // Unknown command: skip command name and consume optional space
        if j < len && chars[j] == ' ' {
          i = j + 1
        } else {
          i = j
        }
        continue
      }
      // Fallback: write escaped char
      sb.write_char(next)
      i = i + 2
      continue
    }
    // Strip protective BibTeX braces
    if ch == '{' || ch == '}' {
      i = i + 1
      continue
    }
    // Non-breaking space ~
    if ch == '~' {
      sb.write_char(' ')
      i = i + 1
      continue
    }
    // Typographic dashes: --- and --
    if ch == '-' && i + 2 < len && chars[i + 1] == '-' && chars[i + 2] == '-' {
      sb.write_char('—')
      i = i + 3
      continue
    }
    if ch == '-' && i + 1 < len && chars[i + 1] == '-' {
      sb.write_char('–')
      i = i + 2
      continue
    }
    sb.write_char(ch)
    i = i + 1
  }
  sb.to_string()
}

///|
/// Escape special LaTeX/BibTeX characters for safe serialization.
pub fn encode_latex(input : String) -> String {
  let sb = StringBuilder()
  for ch in input {
    match ch {
      '&' | '%' | '$' | '#' | '_' => {
        sb.write_char('\\')
        sb.write_char(ch)
      }
      _ => sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
/// Normalize a title for duplicate comparison: decode LaTeX, lowercase ASCII, strip punctuation, and collapse whitespace.
pub fn normalize_title(input : String) -> String {
  let decoded = decode_latex(input)
  let sb = StringBuilder()
  let mut prev_space = true
  for ch in decoded {
    let lower_ch = match ch {
      'A'..<='Z' => (ch.to_int() + 32).unsafe_to_char()
      _ => ch
    }
    if is_ascii_alnum(lower_ch) ||
      is_cjk_char(lower_ch) ||
      lower_ch.to_int() >= 0x00C0 {
      if lower_ch == '—' ||
        lower_ch == '–' ||
        lower_ch == '，' ||
        lower_ch == '。' ||
        lower_ch == '：' ||
        lower_ch == '；' ||
        lower_ch == '（' ||
        lower_ch == '）' ||
        lower_ch == '《' ||
        lower_ch == '》' {
        if !prev_space {
          sb.write_char(' ')
          prev_space = true
        }
      } else {
        sb.write_char(lower_ch)
        prev_space = false
      }
    } else if !prev_space {
      sb.write_char(' ')
      prev_space = true
    }
  }
  trim_ws(sb.to_string())
}

///|
/// Strip known URL / `doi:` prefixes and lowercase a DOI string.
pub fn normalize_doi(input : String) -> String {
  let trimmed = trim_ws(input)
  let lower = ascii_lower(trimmed)
  let prefixes = [
    "https://doi.org/", "http://doi.org/", "https://dx.doi.org/", "http://dx.doi.org/",
    "doi.org/", "doi:",
  ]
  for prefix in prefixes {
    if lower.has_prefix(prefix) {
      let chars = lower.to_array()
      let sb = StringBuilder()
      for i = prefix.length(); i < chars.length(); i = i + 1 {
        sb.write_char(chars[i])
      }
      return trim_ws(sb.to_string())
    }
  }
  lower
}
