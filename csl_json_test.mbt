///|
test "sort entries by year desc, year asc, author, title, and cite key" {
  let src =
    #|@article{c2020, author = {Charlie Brown}, title = {Zebra Study}, journal = {J}, year = {2020}}
    #|@article{a2026, author = {Alice Wang}, title = {Alpha Design}, journal = {J}, year = {2026}}
    #|@article{b2023, author = {Bob Adams}, title = {Middle Method}, journal = {J}, year = {2023}}
  let db = @moonbib.parse_bibtex(src).database
  assert_true(
    @moonbib.sort_entries(db, @moonbib.YearDesc).keys() ==
    ["a2026", "b2023", "c2020"],
  )
  assert_true(
    @moonbib.sort_entries(db, @moonbib.YearAsc).keys() ==
    ["c2020", "b2023", "a2026"],
  )
  assert_true(
    @moonbib.sort_entries(db, @moonbib.Author).keys() ==
    ["b2023", "c2020", "a2026"],
  )
  assert_true(
    @moonbib.sort_entries(db, @moonbib.Title).keys() ==
    ["a2026", "b2023", "c2020"],
  )
  assert_true(
    @moonbib.sort_entries(db, @moonbib.CiteKey).keys() ==
    ["a2026", "b2023", "c2020"],
  )
}

///|
test "filter by year range, entry type, and author" {
  let src =
    #|@article{p1, author = {Donald Knuth}, title = {Art}, journal = {J}, year = {1984}}
    #|@inproceedings{p2, author = {Ashish Vaswani}, title = {Attention}, booktitle = {NeurIPS}, year = {2017}}
    #|@article{p3, author = {张三 and 李四}, title = {编译器优化}, journal = {软件学报}, year = {2026}}
  let db = @moonbib.parse_bibtex(src).database
  assert_true(
    @moonbib.filter_by_year_range(db, 2000, 2026).keys() == ["p2", "p3"],
  )
  assert_true(
    @moonbib.filter_by_type(db, @moonbib.InProceedings).keys() == ["p2"],
  )
  assert_true(@moonbib.filter_by_author(db, "knuth").keys() == ["p1"])
  assert_true(@moonbib.filter_by_author(db, "张三").keys() == ["p3"])
}

///|
test "keyword search matches across title, keywords, and abstract" {
  let src =
    #|@article{r1, author = {Alice}, title = {Static Analysis for {WebAssembly}}, journal = {PLDI}, year = {2025}, keywords = {wasm, compiler}}
    #|@article{r2, author = {Bob}, title = {Database Indexing}, journal = {VLDB}, year = {2026}, abstract = {Evaluates WebAssembly UDF performance.}}
    #|@article{r3, author = {Carol}, title = {Organic Chemistry}, journal = {Nature}, year = {2024}}
  let db = @moonbib.parse_bibtex(src).database
  assert_true(@moonbib.search_entries(db, "webassembly").keys() == ["r1", "r2"])
  assert_true(@moonbib.search_entries(db, "compiler").keys() == ["r1"])
  assert_true(@moonbib.search_entries(db, "chemistry").keys() == ["r3"])
}

///|
test "CSL-JSON export produces valid JSON parseable by core/json" {
  let src =
    #|@article{knuth1984,
    #|  author = {Donald E. Knuth},
    #|  title = {Literate Programming},
    #|  journal = {The Computer Journal},
    #|  year = {1984},
    #|  volume = {27},
    #|  number = {2},
    #|  pages = {97--111},
    #|  doi = {https://doi.org/10.1093/comjnl/27.2.97}
    #|}
    #|@article{cn2026,
    #|  author = {张三},
    #|  title = {文献引擎设计},
    #|  journal = {软件学报},
    #|  year = {2026}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  let json_text = @moonbib.to_csl_json(db)
  let parsed = try! @json.parse(json_text)
  match parsed {
    Array(items) => {
      inspect(items.length(), content="2")
      assert_true(json_text.contains("\"type\": \"article-journal\""))
      assert_true(json_text.contains("\"DOI\": \"10.1093/comjnl/27.2.97\""))
      assert_true(json_text.contains("\"family\": \"Knuth\""))
      assert_true(json_text.contains("\"literal\": \"张三\""))
    }
    _ => fail("expected top-level JSON array")
  }
}
