///|
test "format Chinese journal article in GB/T 7714-2015" {
  let src =
    #|@article{zhang2026,
    #|  author = {张三 and 李四 and 王五 and 赵六},
    #|  title = {基于 {MoonBit} 的文献引擎设计},
    #|  journal = {软件学报},
    #|  year = {2026},
    #|  volume = {37},
    #|  number = {4},
    #|  pages = {120--135},
    #|  doi = {10.13328/j.cnki.jos.007001}
    #|}
  let entry = @moonbib.parse_bibtex(src).database.entries[0]
  inspect(
    @moonbib.format_citation(entry, @moonbib.Gbt7714, index=1),
    content="[1] 张三, 李四, 王五, 等. 基于 MoonBit 的文献引擎设计[J]. 软件学报, 2026, 37(4): 120-135. DOI:10.13328/j.cnki.jos.007001.",
  )
}

///|
test "format English journal article in GB/T 7714-2015, IEEE, APA 7th, and Chicago" {
  let src =
    #|@article{knuth1984,
    #|  author = {Donald E. Knuth},
    #|  title = {Literate Programming},
    #|  journal = {The Computer Journal},
    #|  year = {1984},
    #|  volume = {27},
    #|  number = {2},
    #|  pages = {97--111},
    #|  doi = {10.1093/comjnl/27.2.97}
    #|}
  let entry = @moonbib.parse_bibtex(src).database.entries[0]
  inspect(
    @moonbib.format_citation(entry, @moonbib.Gbt7714, index=1),
    content="[1] KNUTH D E. Literate Programming[J]. The Computer Journal, 1984, 27(2): 97-111. DOI:10.1093/comjnl/27.2.97.",
  )
  inspect(
    @moonbib.format_citation(entry, @moonbib.Ieee, index=1),
    content="[1] D. E. Knuth, \"Literate Programming,\" The Computer Journal, vol. 27, no. 2, pp. 97–111, 1984. doi: 10.1093/comjnl/27.2.97.",
  )
  inspect(
    @moonbib.format_citation(entry, @moonbib.Apa7),
    content="Knuth, D. E. (1984). Literate Programming. The Computer Journal, 27(2), 97–111. https://doi.org/10.1093/comjnl/27.2.97",
  )
  inspect(
    @moonbib.format_citation(entry, @moonbib.Chicago),
    content="Knuth, Donald E. \"Literate Programming.\" The Computer Journal 27, no. 2 (1984): 97–111. https://doi.org/10.1093/comjnl/27.2.97.",
  )
}

///|
test "format conference paper across styles" {
  let src =
    #|@inproceedings{vaswani2017,
    #|  author = {Ashish Vaswani and Noam Shazeer},
    #|  title = {Attention Is All You Need},
    #|  booktitle = {NeurIPS},
    #|  publisher = {Curran Associates},
    #|  year = {2017},
    #|  pages = {5998--6008}
    #|}
  let entry = @moonbib.parse_bibtex(src).database.entries[0]
  inspect(
    @moonbib.format_citation(entry, @moonbib.Gbt7714, index=2),
    content="[2] VASWANI A, SHAZEER N. Attention Is All You Need[C]. NeurIPS. Curran Associates, 2017: 5998-6008.",
  )
  inspect(
    @moonbib.format_citation(entry, @moonbib.Ieee, index=2),
    content="[2] A. Vaswani and N. Shazeer, \"Attention Is All You Need,\" in NeurIPS, 2017, pp. 5998–6008.",
  )
  inspect(
    @moonbib.format_citation(entry, @moonbib.Apa7),
    content="Vaswani, A., & Shazeer, N. (2017). Attention Is All You Need. In NeurIPS (pp. 5998–6008). Curran Associates.",
  )
}

///|
test "format book and PhD thesis" {
  let src =
    #|@book{taocp1,
    #|  author = {Donald E. Knuth},
    #|  title = {The Art of Computer Programming},
    #|  publisher = {Addison-Wesley},
    #|  address = {Reading, MA},
    #|  year = {1968}
    #|}
    #|@phdthesis{shannon1940,
    #|  author = {Claude E. Shannon},
    #|  title = {An Algebra for Theoretical Genetics},
    #|  school = {MIT},
    #|  year = {1940}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  inspect(
    @moonbib.format_citation(db.entries[0], @moonbib.Gbt7714, index=1),
    content="[1] KNUTH D E. The Art of Computer Programming[M]. Reading, MA: Addison-Wesley, 1968.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Gbt7714, index=2),
    content="[2] SHANNON C E. An Algebra for Theoretical Genetics[D]. MIT, 1940.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Apa7),
    content="Shannon, C. E. (1940). An Algebra for Theoretical Genetics. [Doctoral dissertation, MIT].",
  )
}

///|
test "format bibliography joins multiple entries with sequential numbering" {
  let src =
    #|@misc{ref1, author = {Alice Smith}, title = {First Resource}, year = {2025}, url = {https://example.com/1}}
    #|@misc{ref2, author = {Bob Jones}, title = {Second Resource}, year = {2026}, url = {https://example.com/2}}
  let db = @moonbib.parse_bibtex(src).database
  let rendered = @moonbib.format_bibliography(db, @moonbib.Gbt7714)
  assert_true(rendered.contains("[1] SMITH A. First Resource[EB/OL]."))
  assert_true(rendered.contains("[2] JONES B. Second Resource[EB/OL]."))
}
