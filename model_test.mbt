///|
test "entry type parsing and mappings" {
  assert_true(@moonbib.EntryType::from_string("Article") == @moonbib.Article)
  assert_true(
    @moonbib.EntryType::from_string("INPROCEEDINGS") == @moonbib.InProceedings,
  )
  assert_true(
    @moonbib.EntryType::from_string("conference") == @moonbib.InProceedings,
  )
  assert_true(
    @moonbib.EntryType::from_string("PhdThesis") == @moonbib.PhdThesis,
  )
  assert_true(
    @moonbib.EntryType::from_string("mastersthesis") == @moonbib.MastersThesis,
  )
  assert_true(@moonbib.EntryType::from_string("online") == @moonbib.Misc)
  assert_true(
    @moonbib.EntryType::from_string("dataset") == @moonbib.Other("dataset"),
  )
  inspect(@moonbib.Article.to_bibtex_name(), content="article")
  inspect(@moonbib.InProceedings.to_bibtex_name(), content="inproceedings")
  inspect(@moonbib.Other("preprint").to_bibtex_name(), content="preprint")
}

///|
test "entry type GB/T 7714 and CSL mappings" {
  inspect(@moonbib.Article.gbt7714_code(), content="J")
  inspect(@moonbib.Book.gbt7714_code(), content="M")
  inspect(@moonbib.InProceedings.gbt7714_code(), content="C")
  inspect(@moonbib.PhdThesis.gbt7714_code(), content="D")
  inspect(@moonbib.TechReport.gbt7714_code(), content="R")
  inspect(@moonbib.Misc.gbt7714_code(), content="EB/OL")
  inspect(@moonbib.Unpublished.gbt7714_code(), content="Z")
  inspect(@moonbib.Article.csl_type(), content="article-journal")
  inspect(@moonbib.InProceedings.csl_type(), content="paper-conference")
  inspect(@moonbib.InCollection.csl_type(), content="chapter")
  inspect(@moonbib.PhdThesis.csl_type(), content="thesis")
}

///|
test "author display name for Western names" {
  let knuth = @moonbib.Author::new("Knuth", given="Donald E.")
  inspect(knuth.full_name(), content="Donald E. Knuth")
  assert_false(knuth.is_cjk())

  let beethoven = @moonbib.Author::new(
    "Beethoven",
    given="Ludwig",
    particle="van",
  )
  inspect(beethoven.full_name(), content="Ludwig van Beethoven")

  let jr = @moonbib.Author::new("Ford", given="Henry", suffix="Jr.")
  inspect(jr.full_name(), content="Henry Ford Jr.")
}

///|
test "author display name for CJK names" {
  let zh1 = @moonbib.Author::new("张三")
  assert_true(zh1.is_cjk())
  inspect(zh1.full_name(), content="张三")

  let zh2 = @moonbib.Author::new("王", given="小明")
  assert_true(zh2.is_cjk())
  inspect(zh2.full_name(), content="王小明")
}

///|
test "bib entry case-insensitive field access and ordering" {
  let entry = @moonbib.BibEntry::new(@moonbib.Article, "knuth1984", line=10)
  entry.set("Title", "Literate Programming")
  entry.set("YEAR", "1984")
  entry.set("journal", "The Computer Journal")
  entry.set("title", "Literate Programming (2nd)")
  assert_true(entry.title() == Some("Literate Programming (2nd)"))
  assert_true(entry.year() == Some("1984"))
  assert_true(entry.journal() == Some("The Computer Journal"))
  assert_true(entry.doi() == None)
  assert_true(entry.has("TITLE"))
  assert_false(entry.has("doi"))
  assert_true(entry.field_order == ["title", "year", "journal"])
}

///|
test "bib entry convenience accessors" {
  let entry = @moonbib.BibEntry::new(@moonbib.InProceedings, "vaswani2017")
  entry.set("author", "Vaswani, Ashish")
  entry.set("booktitle", "NeurIPS")
  entry.set("publisher", "Curran Associates")
  entry.set("volume", "30")
  entry.set("number", "1")
  entry.set("pages", "5998--6008")
  entry.set("url", "https://arxiv.org/abs/1706.03762")
  entry.set("keywords", "transformer, attention")
  assert_true(entry.authors_raw() == Some("Vaswani, Ashish"))
  assert_true(entry.booktitle() == Some("NeurIPS"))
  assert_true(entry.publisher() == Some("Curran Associates"))
  assert_true(entry.volume() == Some("30"))
  assert_true(entry.number() == Some("1"))
  assert_true(entry.pages() == Some("5998--6008"))
  assert_true(entry.url() == Some("https://arxiv.org/abs/1706.03762"))
  assert_true(entry.keywords() == Some("transformer, attention"))
}

///|
test "bib entry clone independence" {
  let e1 = @moonbib.BibEntry::new(@moonbib.Book, "taocp1")
  e1.set("title", "The Art of Computer Programming")
  let e2 = e1.clone()
  e2.set("year", "1968")
  assert_false(e1.has("year"))
  assert_true(e2.has("year"))
}

///|
test "bib database queries and keys" {
  let db = @moonbib.BibDatabase::new()
  assert_true(db.is_empty())
  let e1 = @moonbib.BibEntry::new(@moonbib.Article, "Alpha2025")
  let e2 = @moonbib.BibEntry::new(@moonbib.Book, "Beta2026")
  db.add_entry(e1)
  db.add_entry(e2)
  assert_false(db.is_empty())
  inspect(db.len(), content="2")
  assert_true(db.keys() == ["Alpha2025", "Beta2026"])
  assert_true(db.find_by_key("alpha2025") is Some(_))
  assert_true(db.find_by_key("missing") is None)
}

///|
test "parse result diagnostics flag" {
  let ok_res : @moonbib.ParseResult = {
    database: @moonbib.BibDatabase::new(),
    diagnostics: [],
  }
  assert_false(ok_res.has_errors())
  let err_res : @moonbib.ParseResult = {
    database: @moonbib.BibDatabase::new(),
    diagnostics: [{ line: 3, column: 5, message: "unexpected token", }],
  }
  assert_true(err_res.has_errors())
}
