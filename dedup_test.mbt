///|
test "title similarity handles exact, near-duplicate, and unrelated titles" {
  assert_true(
    @moonbib.title_similarity(
      "{Attention} Is All You Need", "attention is all you need!",
    ) ==
    1.0,
  )
  let sim_near = @moonbib.title_similarity(
    "Deep Residual Learning for Image Recognition", "Deep Residual Learning for Image Recognition (CVPR)",
  )
  assert_true(sim_near > 0.8)
  let sim_diff = @moonbib.title_similarity(
    "Literate Programming", "Quantum Error Correction",
  )
  assert_true(sim_diff == 0.0)
}

///|
test "deduplicate by identical normalized DOI and merge missing fields" {
  let src =
    #|@article{scholar_copy,
    #|  author = {Ashish Vaswani},
    #|  title = {Attention Is All You Need},
    #|  year = {2017},
    #|  doi = {https://doi.org/10.48550/ARXIV.1706.03762},
    #|  abstract = {The dominant sequence transduction models...}
    #|}
    #|@inproceedings{zotero_copy,
    #|  author = {Ashish Vaswani and Noam Shazeer},
    #|  title = {Attention is all you need},
    #|  booktitle = {NeurIPS},
    #|  year = {2017},
    #|  pages = {5998--6008},
    #|  doi = {10.48550/arXiv.1706.03762},
    #|  url = {https://arxiv.org/abs/1706.03762}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  let (clean, report) = @moonbib.deduplicate(db)
  inspect(clean.len(), content="1")
  inspect(report.removed_count, content="1")
  inspect(report.groups.length(), content="1")
  // zotero_copy has more fields so it becomes primary, and inherits abstract from scholar_copy
  let merged = clean.entries[0]
  inspect(merged.cite_key, content="zotero_copy")
  assert_true(merged.pages() == Some("5998--6008"))
  assert_true(
    merged.abstract_text() ==
    Some("The dominant sequence transduction models..."),
  )
}

///|
test "deduplicate by similar title and same year without DOI" {
  let src =
    #|@article{cn1,
    #|  author = {张三 and 李四},
    #|  title = {基于大语言模型的软件测试综述},
    #|  journal = {软件学报},
    #|  year = {2026}
    #|}
    #|@article{cn2,
    #|  author = {张三 and 李四},
    #|  title = {基于大语言模型的软件测试综述！},
    #|  journal = {软件学报},
    #|  year = {2026},
    #|  pages = {1--18}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  let (clean, report) = @moonbib.deduplicate(db)
  inspect(clean.len(), content="1")
  inspect(report.removed_count, content="1")
  assert_true(clean.entries[0].pages() == Some("1--18"))
}

///|
test "do not merge same title from different years without DOI" {
  let src =
    #|@inproceedings{v1,
    #|  author = {Alice},
    #|  title = {MoonBit Compiler Architecture},
    #|  booktitle = {Workshop},
    #|  year = {2025}
    #|}
    #|@article{v2,
    #|  author = {Alice},
    #|  title = {MoonBit Compiler Architecture},
    #|  journal = {TOPLAS},
    #|  year = {2026}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  let groups = @moonbib.find_duplicates(db)
  inspect(groups.length(), content="0")
  let (clean, report) = @moonbib.deduplicate(db)
  inspect(clean.len(), content="2")
  inspect(report.removed_count, content="0")
}

///|
test "detect duplicate cite keys even with minimal fields" {
  let src =
    #|@misc{dup1, title = {Draft A}}
    #|@misc{dup1, title = {Draft A}, url = {https://example.com}}
  let db = @moonbib.parse_bibtex(src).database
  let groups = @moonbib.find_duplicates(db)
  inspect(groups.length(), content="1")
  assert_true(groups[0].reason == @moonbib.SameCiteKey)
}
