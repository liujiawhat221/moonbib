///|
test "parse basic article entry with braces and bare year" {
  let src =
    #|@article{knuth1984,
    #|  author = {Donald E. Knuth},
    #|  title = {Literate Programming},
    #|  journal = {The Computer Journal},
    #|  year = 1984,
    #|  volume = {27},
    #|  number = {2},
    #|  pages = {97--111},
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  inspect(res.database.len(), content="1")
  let e = res.database.entries[0]
  assert_true(e.entry_type == @moonbib.Article)
  inspect(e.cite_key, content="knuth1984")
  assert_true(e.title() == Some("Literate Programming"))
  assert_true(e.year() == Some("1984"))
  assert_true(e.pages() == Some("97--111"))
}

///|
test "parse @string macros, built-in months, and # concatenation" {
  let src =
    #|@string{icml = "International Conference on Machine Learning"}
    #|@inproceedings{smith2025,
    #|  author = "Alice Smith",
    #|  title = "Fast " # "{MoonBit}" # " Compilers",
    #|  booktitle = icml,
    #|  month = jul,
    #|  year = 2025
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  let e = res.database.entries[0]
  assert_true(
    e.booktitle() == Some("International Conference on Machine Learning"),
  )
  assert_true(e.title() == Some("Fast {MoonBit} Compilers"))
  assert_true(e.get("month") == Some("July"))
}

///|
test "parse parentheses delimiters and nested braces inside quotes" {
  let src =
    #|@book(taocp1,
    #|  author = "Knuth, Donald E.",
    #|  title = "The Art of {Computer} Programming, \"Vol. 1\"",
    #|  publisher = {Addison-Wesley},
    #|  year = 1968
    #|)
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  let e = res.database.entries[0]
  assert_true(e.entry_type == @moonbib.Book)
  inspect(e.cite_key, content="taocp1")
  assert_true(e.publisher() == Some("Addison-Wesley"))
}

///|
test "parse @preamble, @comment, and % line comments" {
  let src =
    #|% Leading comment ignored
    #|@comment{Draft bibliography file}
    #|@preamble{"\newcommand{\noopsort}[1]{}"}
    #|@misc{web2026,
    #|  % inline comment
    #|  title = {MoonBit Documentation},
    #|  url = {https://docs.moonbitlang.com},
    #|  year = {2026}
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  inspect(res.database.comments.length(), content="1")
  inspect(res.database.preambles.length(), content="1")
  inspect(res.database.len(), content="1")
  assert_true(res.database.entries[0].title() == Some("MoonBit Documentation"))
}

///|
test "resolve crossref field inheritance without overwriting child fields" {
  let src =
    #|@inproceedings{paper1,
    #|  author = {Jane Doe},
    #|  title = {Child Paper Title},
    #|  pages = {10--20},
    #|  crossref = {conf2026}
    #|}
    #|@proceedings{conf2026,
    #|  title = {Proceedings of POPL 2026},
    #|  booktitle = {Proceedings of POPL 2026},
    #|  publisher = {ACM},
    #|  year = {2026}
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  let child = res.database.find_by_key("paper1").unwrap()
  assert_true(child.title() == Some("Child Paper Title"))
  assert_true(child.booktitle() == Some("Proceedings of POPL 2026"))
  assert_true(child.publisher() == Some("ACM"))
  assert_true(child.year() == Some("2026"))
}

///|
test "graceful error recovery on malformed entry" {
  let src =
    #|@article{broken
    #|  title = {Missing comma and closing brace}
    #|@article{valid2026,
    #|  author = {Bob Lee},
    #|  title = {Valid Paper},
    #|  journal = {Journal of Testing},
    #|  year = {2026}
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_true(res.has_errors())
  assert_true(res.database.find_by_key("valid2026") is Some(_))
}

///|
test "serialize bibtex and round-trip parse" {
  let src =
    #|@string{jcss = {Journal of Computer and System Sciences}}
    #|@article{turing1936,
    #|  author = {Alan M. Turing},
    #|  title = {On Computable Numbers},
    #|  journal = jcss,
    #|  year = {1936}
    #|}
  let parsed1 = @moonbib.parse_bibtex(src)
  let rendered = @moonbib.serialize_bibtex(parsed1.database)
  let parsed2 = @moonbib.parse_bibtex(rendered)
  assert_false(parsed2.has_errors())
  inspect(parsed2.database.len(), content="1")
  assert_true(
    parsed2.database.entries[0].journal() ==
    Some("Journal of Computer and System Sciences"),
  )
  assert_true(
    parsed2.database.entries[0].title() == Some("On Computable Numbers"),
  )
}

///|
test "parse Chinese bibliography entry and multiline title" {
  let src =
    #|@article{zhang2026moonbit,
    #|  author = {张三 and 李四},
    #|  title = {基于 {MoonBit} 的
    #|    高性能静态分析框架},
    #|  journal = {软件学报},
    #|  year = {2026},
    #|  volume = {37},
    #|  number = {4},
    #|  pages = {120--135}
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  let e = res.database.entries[0]
  assert_true(
    e.title() == Some("基于 {MoonBit} 的 高性能静态分析框架"),
  )
  assert_true(e.journal() == Some("软件学报"))
}

///|
test "custom @string overrides default month macro" {
  let src =
    #|@string{jan = "一月"}
    #|@article{custom_month,
    #|  author = {王五},
    #|  title = {自定义月份宏测试},
    #|  journal = {计算机学报},
    #|  month = jan,
    #|  year = {2026}
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  assert_true(res.database.entries[0].get("month") == Some("一月"))
}

///|
test "parse empty input returns empty database without errors" {
  let res = @moonbib.parse_bibtex("   % just a comment\n  ")
  assert_false(res.has_errors())
  assert_true(res.database.is_empty())
}
