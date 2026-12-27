///|
fn has_rule(report : @moonbib.ValidationReport, rule : String) -> Bool {
  for issue in report.issues {
    if issue.rule == rule {
      return true
    }
  }
  false
}

///|
test "valid article passes with zero errors and warnings" {
  let src =
    #|@article{knuth1984,
    #|  author = {Donald E. Knuth},
    #|  title = {Literate Programming},
    #|  journal = {The Computer Journal},
    #|  year = {1984},
    #|  pages = {97--111},
    #|  doi = {10.1093/comjnl/27.2.97},
    #|  url = {https://academic.oup.com/comjnl/article/27/2/97/343217}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_true(report.is_valid())
  inspect(report.error_count(), content="0")
  inspect(report.warning_count(), content="0")
  inspect(report.format_text(), content="OK: 0 errors, 0 warnings.")
}

///|
test "detect duplicate cite keys" {
  let src =
    #|@misc{sameKey, title = {First}}
    #|@misc{SAMEKEY, title = {Second}}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_false(report.is_valid())
  assert_true(has_rule(report, "duplicate-key"))
}

///|
test "detect missing required fields for article and book" {
  let src =
    #|@article{a1,
    #|  author = {Alice},
    #|  title = {Incomplete Article}
    #|}
    #|@book{b1,
    #|  title = {No Author Or Editor},
    #|  publisher = {Press},
    #|  year = {2025}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_false(report.is_valid())
  assert_true(has_rule(report, "missing-required-field"))
  inspect(report.error_count(), content="3")
}

///|
test "book with editor but no author is valid" {
  let src =
    #|@book{ed2026,
    #|  editor = {Jane Editor},
    #|  title = {Collected Essays},
    #|  publisher = {Springer},
    #|  year = {2026}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_true(report.is_valid())
}

///|
test "detect invalid year, DOI, URL, and descending page range" {
  let src =
    #|@article{badmeta,
    #|  author = {Bob},
    #|  title = {Bad Metadata},
    #|  journal = {Test Journal},
    #|  year = {20xx},
    #|  doi = {not-a-doi},
    #|  url = {ftp://insecure.example.com/file},
    #|  pages = {250--100}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_true(report.is_valid())
  assert_true(has_rule(report, "invalid-year"))
  assert_true(has_rule(report, "invalid-doi"))
  assert_true(has_rule(report, "invalid-url"))
  assert_true(has_rule(report, "invalid-pages"))
  inspect(report.warning_count(), content="4")
}

///|
test "detect empty field and unbalanced braces" {
  let db = @moonbib.BibDatabase::new()
  let e = @moonbib.BibEntry::new(@moonbib.Misc, "brace_test")
  e.set("title", "Unbalanced {Title")
  e.set("note", "   ")
  db.add_entry(e)
  let report = @moonbib.validate(db)
  assert_false(report.is_valid())
  assert_true(has_rule(report, "unbalanced-braces"))
  assert_true(has_rule(report, "empty-field"))
}

///|
test "detect unresolved crossref target" {
  let src =
    #|@inproceedings{orphan,
    #|  author = {Carol},
    #|  title = {Orphan Paper},
    #|  booktitle = {Some Conf},
    #|  year = {2026},
    #|  crossref = {nonexistent2026}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_true(has_rule(report, "unresolved-crossref"))
}

///|
test "format_text includes summary counts" {
  let src =
    #|@article{warn_only,
    #|  author = {Dan},
    #|  title = {Valid Title},
    #|  journal = {Science},
    #|  year = {2026},
    #|  doi = {bad_doi}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  let text = report.format_text()
  assert_true(text.contains("[WARN] warn_only (invalid-doi)"))
  assert_true(text.contains("Summary: 0 error(s), 1 warning(s)."))
}
