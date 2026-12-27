///|
test "parse standard RIS journal article record" {
  let ris =
    #|TY  - JOUR
    #|ID  - vaswani2017
    #|AU  - Vaswani, Ashish
    #|AU  - Shazeer, Noam
    #|TI  - Attention Is All You Need
    #|JF  - Advances in Neural Information Processing Systems
    #|PY  - 2017/12/04/
    #|VL  - 30
    #|SP  - 5998
    #|EP  - 6008
    #|DO  - 10.48550/arXiv.1706.03762
    #|KW  - transformer
    #|KW  - attention
    #|ER  -
  let res = @moonbib.parse_ris(ris)
  assert_false(res.has_errors())
  inspect(res.database.len(), content="1")
  let e = res.database.entries[0]
  assert_true(e.entry_type == @moonbib.Article)
  inspect(e.cite_key, content="vaswani2017")
  assert_true(e.authors_raw() == Some("Vaswani, Ashish and Shazeer, Noam"))
  assert_true(e.year() == Some("2017"))
  assert_true(e.pages() == Some("5998--6008"))
  assert_true(e.keywords() == Some("transformer, attention"))
}

///|
test "parse RIS auto-generates deterministic cite key when ID missing" {
  let ris =
    #|TY  - CPAPER
    #|AU  - Knuth, Donald E.
    #|TI  - Structured Programming with go to Statements
    #|T2  - ACM Computing Surveys
    #|PY  - 1974
    #|ER  -
  let res = @moonbib.parse_ris(ris)
  assert_false(res.has_errors())
  let e = res.database.entries[0]
  assert_true(e.entry_type == @moonbib.InProceedings)
  inspect(e.cite_key, content="knuth1974structured")
  assert_true(e.booktitle() == Some("ACM Computing Surveys"))
}

///|
test "parse RIS handles multiline continuation abstract and CRLF" {
  let ris = "TY  - JOUR\r\nID  - multi1\r\nAU  - 张三\r\nTI  - 中文文献测试\r\nJO  - 软件学报\r\nPY  - 2026\r\nAB  - First line of abstract\r\nsecond continuation line.\r\nER  -\r\n"
  let res = @moonbib.parse_ris(ris)
  assert_false(res.has_errors())
  let e = res.database.entries[0]
  assert_true(
    e.abstract_text() ==
    Some("First line of abstract second continuation line."),
  )
}

///|
test "parse RIS reports missing ER diagnostic and still keeps entry" {
  let ris =
    #|TY  - BOOK
    #|ID  - unclosed1
    #|AU  - Cormen, Thomas H.
    #|TI  - Introduction to Algorithms
    #|PB  - MIT Press
    #|PY  - 2022
  let res = @moonbib.parse_ris(ris)
  assert_true(res.has_errors())
  inspect(res.database.len(), content="1")
  assert_true(res.database.entries[0].entry_type == @moonbib.Book)
}

///|
test "BibTeX to RIS and back to BibDatabase round-trip" {
  let bib =
    #|@article{he2016resnet,
    #|  author = {Kaiming He and Xiangyu Zhang and Shaoqing Ren and Jian Sun},
    #|  title = {Deep Residual Learning for Image Recognition},
    #|  journal = {IEEE CVPR},
    #|  year = {2016},
    #|  pages = {770--778},
    #|  doi = {https://doi.org/10.1109/CVPR.2016.90}
    #|}
  let parsed_bib = @moonbib.parse_bibtex(bib)
  let ris_text = @moonbib.serialize_ris(parsed_bib.database)
  let parsed_ris = @moonbib.parse_ris(ris_text)
  assert_false(parsed_ris.has_errors())
  inspect(parsed_ris.database.len(), content="1")
  let e = parsed_ris.database.entries[0]
  inspect(e.cite_key, content="he2016resnet")
  assert_true(e.title() == Some("Deep Residual Learning for Image Recognition"))
  assert_true(e.pages() == Some("770--778"))
  assert_true(e.doi() == Some("10.1109/cvpr.2016.90"))
  let authors = @moonbib.parse_authors(e.authors_raw().unwrap())
  inspect(authors.length(), content="4")
  inspect(authors[0].family, content="He")
}
