///|
test "end-to-end pipeline: BibTeX + RIS merge, validate, dedup, sort, cite, CSL-JSON" {
  let bib =
    #|@string{jos = "软件学报"}
    #|@article{cn_paper,
    #|  author = {张三 and 李四 and 王五 and 赵六},
    #|  title = {基于 {MoonBit} 的学术文献处理引擎},
    #|  journal = jos,
    #|  year = {2026},
    #|  volume = {37},
    #|  number = {4},
    #|  pages = {120--135},
    #|  doi = {10.13328/j.cnki.jos.007001}
    #|}
    #|@inproceedings{vaswani_bib,
    #|  author = {Ashish Vaswani and Noam Shazeer},
    #|  title = {Attention Is All You Need},
    #|  booktitle = {NeurIPS},
    #|  year = {2017},
    #|  pages = {5998--6008},
    #|  doi = {https://doi.org/10.48550/arXiv.1706.03762}
    #|}
  let ris =
    #|TY  - JOUR
    #|ID  - vaswani_ris
    #|AU  - Vaswani, Ashish
    #|TI  - Attention is all you need
    #|JF  - NeurIPS
    #|PY  - 2017
    #|DO  - 10.48550/ARXIV.1706.03762
    #|AB  - Sequence transduction based solely on attention mechanisms.
    #|ER  -
    #|
    #|TY  - JOUR
    #|ID  - he2016
    #|AU  - He, Kaiming
    #|AU  - Zhang, Xiangyu
    #|TI  - Deep Residual Learning for Image Recognition
    #|JF  - IEEE CVPR
    #|PY  - 2016
    #|SP  - 770
    #|EP  - 778
    #|DO  - 10.1109/CVPR.2016.90
    #|ER  -
  let r1 = @moonbib.parse_bibtex(bib)
  let r2 = @moonbib.parse_ris(ris)
  assert_false(r1.has_errors())
  assert_false(r2.has_errors())
  let combined = r1.database
  for e in r2.database.entries {
    combined.add_entry(e)
  }
  inspect(combined.len(), content="4")
  assert_true(@moonbib.validate(combined).is_valid())
  let (deduped, dedup_report) = @moonbib.deduplicate(combined)
  inspect(dedup_report.removed_count, content="1")
  inspect(deduped.len(), content="3")
  let vaswani = deduped.find_by_key("vaswani_bib").unwrap()
  assert_true(
    vaswani.abstract_text() ==
    Some("Sequence transduction based solely on attention mechanisms."),
  )
  let sorted = @moonbib.sort_entries(deduped, @moonbib.YearDesc)
  assert_true(sorted.keys() == ["cn_paper", "vaswani_bib", "he2016"])
  let gbt = @moonbib.format_bibliography(sorted, @moonbib.Gbt7714)
  assert_true(gbt.contains("[1] 张三, 李四, 王五, 等."))
  assert_true(gbt.contains("[2] VASWANI A, SHAZEER N."))
  let ieee = @moonbib.format_bibliography(sorted, @moonbib.Ieee)
  assert_true(ieee.contains("[3] K. He and X. Zhang"))
  let apa = @moonbib.format_bibliography(sorted, @moonbib.Apa7)
  assert_true(apa.contains("He, K., & Zhang, X. (2016)."))
  let csl = @moonbib.to_csl_json(sorted)
  let parsed_csl = try! @json.parse(csl)
  match parsed_csl {
    Array(items) => inspect(items.length(), content="3")
    _ => fail("expected JSON array")
  }
}

///|
test "latex: macron, breve, ring, dot, caron, and unknown commands" {
  inspect(
    @moonbib.decode_latex("\\={a}\\={o}\\u{g}\\r{u}\\.{z}"),
    content="āōğůż",
  )
  inspect(@moonbib.decode_latex("\\v{c}\\v{s}\\v{z}"), content="čšž")
  inspect(@moonbib.decode_latex("\\c{S}ahin"), content="Şahin")
  inspect(@moonbib.decode_latex("\\unknowncmd Hello"), content="Hello")
  inspect(@moonbib.decode_latex(""), content="")
}

///|
test "latex: nested formatting macros and literal url underscores" {
  inspect(
    @moonbib.decode_latex("\\textbf{Bold \\emph{Italic}}"),
    content="Bold Italic",
  )
  inspect(
    @moonbib.decode_latex("\\texttt{my\\_var} and \\url{https://a.b/x_y}"),
    content="my_var and https://a.b/x_y",
  )
  inspect(
    @moonbib.decode_latex("\\textendash{} and \\textemdash{}"),
    content="– and —",
  )
}

///|
test "latex: DOI normalization edge cases" {
  inspect(@moonbib.normalize_doi("doi.org/10.1000/ABC"), content="10.1000/abc")
  inspect(
    @moonbib.normalize_doi("http://doi.org/10.1000/Test"),
    content="10.1000/test",
  )
  inspect(
    @moonbib.normalize_doi("https://dx.doi.org/10.1000/DX"),
    content="10.1000/dx",
  )
  inspect(@moonbib.normalize_doi(""), content="")
}

///|
test "latex: encode preserves ordinary text and escapes all five specials" {
  inspect(@moonbib.encode_latex("Plain Text 2026"), content="Plain Text 2026")
  inspect(@moonbib.encode_latex("&%$#_"), content="\\&\\%\\$\\#\\_")
}

///|
test "author: multi-word von particle van der Waals" {
  let authors = @moonbib.parse_authors("Johannes Diderik van der Waals")
  inspect(authors.length(), content="1")
  assert_true(
    authors[0] ==
    @moonbib.Author::new("Waals", given="Johannes Diderik", particle="van der"),
  )
  inspect(authors[0].full_name(), content="Johannes Diderik van der Waals")
}

///|
test "author: IEEE 7+ authors collapses to first author et al." {
  let authors = @moonbib.parse_authors(
    "A. One and B. Two and C. Three and D. Four and E. Five and F. Six and G. Seven",
  )
  inspect(authors.length(), content="7")
  inspect(@moonbib.format_authors_ieee(authors), content="A. One et al.")
}

///|
test "author: IEEE 6 authors lists all six with serial comma" {
  let authors = @moonbib.parse_authors(
    "A. One and B. Two and C. Three and D. Four and E. Five and F. Six",
  )
  inspect(
    @moonbib.format_authors_ieee(authors),
    content="A. One, B. Two, C. Three, D. Four, E. Five, and F. Six",
  )
}

///|
test "author: GB/T 7714 exactly 3 authors has no et al. or 等" {
  let zh3 = @moonbib.parse_authors("张三 and 李四 and 王五")
  inspect(
    @moonbib.format_authors_gbt7714(zh3),
    content="张三, 李四, 王五",
  )
  let en3 = @moonbib.parse_authors("Alice Smith and Bob Jones and Carol Lee")
  inspect(
    @moonbib.format_authors_gbt7714(en3),
    content="SMITH A, JONES B, LEE C",
  )
}

///|
test "author: empty and whitespace-only input" {
  assert_true(@moonbib.parse_authors("").is_empty())
  assert_true(@moonbib.parse_authors("   \t\n  ").is_empty())
  inspect(@moonbib.format_authors_gbt7714([]), content="")
  inspect(@moonbib.format_authors_ieee([]), content="")
  inspect(@moonbib.format_authors_apa7([]), content="")
  inspect(@moonbib.format_authors_chicago([]), content="")
}

///|
test "author: Chicago 3 authors and corporate author formatting" {
  let a3 = @moonbib.parse_authors(
    "Donald Knuth and Leslie Lamport and Guy Steele",
  )
  inspect(
    @moonbib.format_authors_chicago(a3),
    content="Knuth, Donald, Leslie Lamport, and Guy Steele",
  )
  let corp = @moonbib.parse_authors("{World Health Organization}")
  inspect(
    @moonbib.format_authors_apa7(corp),
    content="World Health Organization",
  )
  inspect(
    @moonbib.format_authors_gbt7714(corp),
    content="WORLD HEALTH ORGANIZATION",
  )
}

///|
test "author: suffix formatting in IEEE, APA 7th, and Chicago" {
  let jr = @moonbib.parse_authors("King, Jr., Martin Luther")
  inspect(@moonbib.format_authors_ieee(jr), content="M. L. King, Jr.")
  inspect(@moonbib.format_authors_apa7(jr), content="King, M. L., Jr.")
  inspect(
    @moonbib.format_authors_chicago(jr),
    content="King, Martin Luther, Jr.",
  )
}

///|
test "bibtex: diagnostics for missing entry type, missing brace, missing equals" {
  let r1 = @moonbib.parse_bibtex("@{key, title={A}}")
  assert_true(r1.has_errors())
  let r2 = @moonbib.parse_bibtex("@article key, title={A}}")
  assert_true(r2.has_errors())
  let r3 = @moonbib.parse_bibtex("@article{k, title {A}}")
  assert_true(r3.has_errors())
}

///|
test "bibtex: unterminated brace and unterminated quote diagnostics" {
  let r1 = @moonbib.parse_bibtex("@misc{k1, title = {unclosed}")
  assert_true(r1.has_errors())
  let r2 = @moonbib.parse_bibtex("@misc{k2, title = \"unclosed}")
  assert_true(r2.has_errors())
}

///|
test "bibtex: minimal empty entry with no fields" {
  let r = @moonbib.parse_bibtex("@misc{empty_entry}")
  assert_false(r.has_errors())
  inspect(r.database.len(), content="1")
  inspect(r.database.entries[0].cite_key, content="empty_entry")
  inspect(
    @moonbib.serialize_entry_bibtex(r.database.entries[0]),
    content="@misc{empty_entry\n}",
  )
}

///|
test "bibtex: custom indent serialization and deterministic sorted @string" {
  let src =
    #|@string{zeta = "Zeta Journal"}
    #|@string{alpha = "Alpha Journal"}
    #|@article{k1, author = {A}, title = {T}, journal = alpha, year = 2026}
  let db = @moonbib.parse_bibtex(src).database
  let text = @moonbib.serialize_bibtex(db, indent=4)
  assert_true(text.contains("    author = {A}"))
  assert_true(text.has_prefix("@string{alpha = {Alpha Journal}}"))
}

///|
test "bibtex: all 12 built-in month macros expand properly" {
  let src =
    #|@misc{m1, month = jan}
    #|@misc{m2, month = feb}
    #|@misc{m3, month = mar}
    #|@misc{m4, month = apr}
    #|@misc{m5, month = may}
    #|@misc{m6, month = jun}
    #|@misc{m7, month = jul}
    #|@misc{m8, month = aug}
    #|@misc{m9, month = sep}
    #|@misc{m10, month = oct}
    #|@misc{m11, month = nov}
    #|@misc{m12, month = dec}
  let db = @moonbib.parse_bibtex(src).database
  assert_true(db.entries[0].get("month") == Some("January"))
  assert_true(db.entries[5].get("month") == Some("June"))
  assert_true(db.entries[11].get("month") == Some("December"))
}

///|
test "ris: all major reference types map accurately" {
  let ris =
    #|TY  - BOOK
    #|ID  - b1
    #|TI  - Book One
    #|SN  - 978-0-262-04630-5
    #|ER  -
    #|
    #|TY  - CHAP
    #|ID  - c1
    #|TI  - Chapter One
    #|ER  -
    #|
    #|TY  - THES
    #|ID  - t1
    #|TI  - Thesis One
    #|ER  -
    #|
    #|TY  - RPRT
    #|ID  - r1
    #|TI  - Report One
    #|ER  -
    #|
    #|TY  - UNPB
    #|ID  - u1
    #|TI  - Unpublished One
    #|ER  -
    #|
    #|TY  - ELEC
    #|ID  - e1
    #|TI  - Electronic One
    #|ER  -
  let res = @moonbib.parse_ris(ris)
  assert_false(res.has_errors())
  inspect(res.database.len(), content="6")
  assert_true(res.database.entries[0].entry_type == @moonbib.Book)
  assert_true(res.database.entries[0].get("isbn") == Some("978-0-262-04630-5"))
  assert_true(res.database.entries[1].entry_type == @moonbib.InCollection)
  assert_true(res.database.entries[2].entry_type == @moonbib.PhdThesis)
  assert_true(res.database.entries[3].entry_type == @moonbib.TechReport)
  assert_true(res.database.entries[4].entry_type == @moonbib.Unpublished)
  assert_true(res.database.entries[5].entry_type == @moonbib.Misc)
}

///|
test "ris: diagnostics for stray ER, tag before TY, and consecutive TY without ER" {
  let ris =
    #|AU  - Stray Author
    #|ER  -
    #|TY  - JOUR
    #|ID  - rec1
    #|TI  - First Record
    #|TY  - JOUR
    #|ID  - rec2
    #|TI  - Second Record
    #|ER  -
  let res = @moonbib.parse_ris(ris)
  assert_true(res.has_errors())
  inspect(res.diagnostics.length(), content="3")
  inspect(res.database.len(), content="2")
}

///|
test "ris: fallback cite key ref1 when author and title are absent" {
  let ris =
    #|TY  - GEN
    #|PY  - 2026
    #|ER  -
  let res = @moonbib.parse_ris(ris)
  assert_false(res.has_errors())
  inspect(res.database.entries[0].cite_key, content="ref1")
}

///|
test "ris: single page without EP and CJK serialization round-trip" {
  let bib =
    #|@article{single_page,
    #|  author = {张三},
    #|  title = {单页短文},
    #|  journal = {计算机研究与发展},
    #|  year = {2026},
    #|  pages = {42},
    #|  issn = {1000-1239}
    #|}
  let ris_text = @moonbib.serialize_ris(@moonbib.parse_bibtex(bib).database)
  assert_true(ris_text.contains("SP  - 42\n"))
  assert_false(ris_text.contains("EP  -"))
  let back = @moonbib.parse_ris(ris_text)
  assert_false(back.has_errors())
  assert_true(back.database.entries[0].pages() == Some("42"))
  assert_true(back.database.entries[0].get("issn") == Some("1000-1239"))
}

///|
test "validator: thesis, techreport, incollection, and proceedings required fields" {
  let src =
    #|@phdthesis{th1, author = {A}, title = {T}, year = {2025}}
    #|@techreport{tr1, author = {A}, title = {T}, year = {2025}}
    #|@incollection{ic1, author = {A}, title = {T}, year = {2025}}
    #|@proceedings{pr1, year = {2025}}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_false(report.is_valid())
  // th1 missing school (1), tr1 missing institution (1), ic1 missing booktitle & publisher (2), pr1 missing title (1)
  inspect(report.error_count(), content="5")
}

///|
test "validator: year boundary checks (1400, 2100 valid; 1399, 2101 invalid)" {
  let src =
    #|@misc{y_ok1, title = {A}, year = {1400}}
    #|@misc{y_ok2, title = {B}, year = {2100}}
    #|@misc{y_bad1, title = {C}, year = {1399}}
    #|@misc{y_bad2, title = {D}, year = {2101}}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_true(report.is_valid())
  inspect(report.warning_count(), content="2")
}

///|
test "validator: sub-registrant DOI and escaped braces inside fields are accepted" {
  let src =
    #|@article{valid_special,
    #|  author = {Alice},
    #|  title = {Escaped \{ Brace Test},
    #|  journal = {Journal},
    #|  year = {2026},
    #|  doi = {10.1000.12/sub-reg.2026},
    #|  pages = {10--10}
    #|}
  let report = @moonbib.validate(@moonbib.parse_bibtex(src).database)
  assert_true(report.is_valid())
  inspect(report.warning_count(), content="0")
}

///|
test "validator: severity labels" {
  inspect(@moonbib.Error.label(), content="ERROR")
  inspect(@moonbib.Warning.label(), content="WARN")
  inspect(@moonbib.Info.label(), content="INFO")
}

///|
test "dedup: three-way duplicate cluster merges complementary metadata from all copies" {
  let src =
    #|@article{copy1,
    #|  author = {Alice Smith},
    #|  title = {Unified Compiler Verification},
    #|  journal = {TOPLAS},
    #|  year = {2026},
    #|  doi = {10.1145/1234567}
    #|}
    #|@article{copy2,
    #|  author = {Alice Smith},
    #|  title = {Unified Compiler Verification},
    #|  year = {2026},
    #|  doi = {https://doi.org/10.1145/1234567},
    #|  pages = {1--30}
    #|}
    #|@article{copy3,
    #|  author = {Alice Smith},
    #|  title = {Unified Compiler Verification},
    #|  year = {2026},
    #|  doi = {10.1145/1234567},
    #|  url = {https://dl.acm.org/doi/10.1145/1234567},
    #|  abstract = {Comprehensive study on verification.}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  let (clean, report) = @moonbib.deduplicate(db)
  inspect(clean.len(), content="1")
  inspect(report.removed_count, content="2")
  let e = clean.entries[0]
  assert_true(e.journal() == Some("TOPLAS"))
  assert_true(e.pages() == Some("1--30"))
  assert_true(e.url() == Some("https://dl.acm.org/doi/10.1145/1234567"))
  assert_true(e.abstract_text() == Some("Comprehensive study on verification."))
}

///|
test "dedup: preserves @string, @preamble, and @comment metadata" {
  let src =
    #|@string{acm = "ACM"}
    #|@preamble{"\def\foo{}"}
    #|@comment{keep me}
    #|@misc{k1, title = {Unique}}
  let db = @moonbib.parse_bibtex(src).database
  let (clean, report) = @moonbib.deduplicate(db)
  inspect(report.removed_count, content="0")
  assert_true(clean.strings.get("acm") == Some("ACM"))
  inspect(clean.preambles.length(), content="1")
  inspect(clean.comments.length(), content="1")
}

///|
test "dedup: empty titles have zero similarity" {
  assert_true(@moonbib.title_similarity("", "Nonempty") == 0.0)
  assert_true(@moonbib.title_similarity("   ", "   ") == 0.0)
}

///|
test "formatter: TechReport, MastersThesis, and Misc without year" {
  let src =
    #|@techreport{tr2026,
    #|  author = {Bob Lee},
    #|  title = {Memory Safety Benchmarks},
    #|  institution = {IDEA Research},
    #|  year = {2026}
    #|}
    #|@mastersthesis{ms2025,
    #|  author = {李明},
    #|  title = {静态类型推导研究},
    #|  school = {清华大学},
    #|  address = {北京},
    #|  year = {2025}
    #|}
    #|@misc{web_nd,
    #|  author = {{MoonBit Team}},
    #|  title = {MoonBit Language Tour},
    #|  url = {https://tour.moonbitlang.com}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  inspect(
    @moonbib.format_citation(db.entries[0], @moonbib.Gbt7714, index=0),
    content="LEE B. Memory Safety Benchmarks[R]. IDEA Research, 2026.",
  )
  inspect(
    @moonbib.format_citation(db.entries[0], @moonbib.Apa7),
    content="Lee, B. (2026). Memory Safety Benchmarks. IDEA Research.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Gbt7714, index=1),
    content="[1] 李明. 静态类型推导研究[D]. 北京: 清华大学, 2025.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Ieee, index=1),
    content="[1] 李明, \"静态类型推导研究,\" M.S. thesis, 清华大学, 2025.",
  )
  inspect(
    @moonbib.format_citation(db.entries[2], @moonbib.Apa7),
    content="MoonBit Team (n.d.). MoonBit Language Tour. https://tour.moonbitlang.com",
  )
}

///|
test "formatter: Chicago book, inproceedings, and misc" {
  let src =
    #|@book{b1,
    #|  author = {Brian W. Kernighan and Dennis M. Ritchie},
    #|  title = {The C Programming Language},
    #|  publisher = {Prentice Hall},
    #|  year = {1988}
    #|}
    #|@inproceedings{c1,
    #|  author = {Ada Lovelace},
    #|  title = {Notes on the Analytical Engine},
    #|  booktitle = {Historical Proceedings},
    #|  publisher = {London Press},
    #|  pages = {1--50},
    #|  year = {1843}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  inspect(
    @moonbib.format_citation(db.entries[0], @moonbib.Chicago),
    content="Kernighan, Brian W., and Dennis M. Ritchie. The C Programming Language. Prentice Hall, 1988.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Chicago),
    content="Lovelace, Ada. \"Notes on the Analytical Engine.\" In Historical Proceedings, 1–50. London Press, 1843.",
  )
}

///|
test "formatter: IEEE book and online misc entry" {
  let src =
    #|@book{b1,
    #|  author = {Thomas H. Cormen},
    #|  title = {Introduction to Algorithms},
    #|  publisher = {MIT Press},
    #|  year = {2022}
    #|}
    #|@misc{m1,
    #|  author = {Alice},
    #|  title = {Online Spec},
    #|  year = {2026},
    #|  url = {https://example.org/spec}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  inspect(
    @moonbib.format_citation(db.entries[0], @moonbib.Ieee, index=1),
    content="[1] T. H. Cormen, Introduction to Algorithms. MIT Press, 2022.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Ieee, index=2),
    content="[2] Alice, \"Online Spec,\" 2026. [Online]. Available: https://example.org/spec",
  )
}

///|
test "query: empty keyword returns all entries, empty author returns none" {
  let src =
    #|@misc{a, author = {Alice}, title = {One}, year = {2025}}
    #|@misc{b, author = {Bob}, title = {Two}, year = {2026}}
  let db = @moonbib.parse_bibtex(src).database
  inspect(@moonbib.search_entries(db, "   ").len(), content="2")
  inspect(@moonbib.filter_by_author(db, "   ").len(), content="0")
}

///|
test "query: sort tie-breaks deterministically by cite key" {
  let src =
    #|@article{z_key, author = {Alice}, title = {Same}, journal = {J}, year = {2026}}
    #|@article{a_key, author = {Alice}, title = {Same}, journal = {J}, year = {2026}}
  let db = @moonbib.parse_bibtex(src).database
  assert_true(
    @moonbib.sort_entries(db, @moonbib.YearDesc).keys() == ["a_key", "z_key"],
  )
  assert_true(
    @moonbib.sort_entries(db, @moonbib.Author).keys() == ["a_key", "z_key"],
  )
  assert_true(
    @moonbib.sort_entries(db, @moonbib.Title).keys() == ["a_key", "z_key"],
  )
}

///|
test "csl-json: particle, suffix, publisher, URL, abstract, and booktitle container" {
  let src =
    #|@inproceedings{van2026,
    #|  author = {de Gaulle, Jr., Charles},
    #|  title = {Systems Design},
    #|  booktitle = {SOSP 2026},
    #|  publisher = {ACM},
    #|  year = {2026},
    #|  url = {https://example.com/sosp},
    #|  abstract = {Short abstract.}
    #|}
  let db = @moonbib.parse_bibtex(src).database
  let text = @moonbib.to_csl_json(db)
  let parsed = try! @json.parse(text)
  match parsed {
    Array(arr) => inspect(arr.length(), content="1")
    _ => fail("expected array")
  }
  assert_true(text.contains("\"non-dropping-particle\": \"de\""))
  assert_true(text.contains("\"suffix\": \"Jr.\""))
  assert_true(text.contains("\"container-title\": \"SOSP 2026\""))
  assert_true(text.contains("\"publisher\": \"ACM\""))
  assert_true(text.contains("\"URL\": \"https://example.com/sosp\""))
  assert_true(text.contains("\"abstract\": \"Short abstract.\""))
}

///|
test "csl-json: empty database exports empty JSON array" {
  let text = @moonbib.to_csl_json(@moonbib.BibDatabase::new())
  let parsed = try! @json.parse(text)
  match parsed {
    Array(arr) => inspect(arr.length(), content="0")
    _ => fail("expected empty JSON array")
  }
}

///|
test "model: editor, school, institution, abstract accessors" {
  let e = @moonbib.BibEntry::new(@moonbib.TechReport, "rep1")
  e.set("editor", "Ed One")
  e.set("school", "Peking University")
  e.set("institution", "CAS")
  e.set("abstract", "Summary text")
  assert_true(e.editor() == Some("Ed One"))
  assert_true(e.school() == Some("Peking University"))
  assert_true(e.institution() == Some("CAS"))
  assert_true(e.abstract_text() == Some("Summary text"))
}

///|
test "entry_type: booklet, manual, proceedings, unpublished mappings" {
  assert_true(@moonbib.EntryType::from_string("booklet") == @moonbib.Booklet)
  assert_true(@moonbib.EntryType::from_string("manual") == @moonbib.Manual)
  assert_true(
    @moonbib.EntryType::from_string("proceedings") == @moonbib.Proceedings,
  )
  assert_true(
    @moonbib.EntryType::from_string("unpublished") == @moonbib.Unpublished,
  )
  assert_true(
    @moonbib.EntryType::from_string("inbook") == @moonbib.InCollection,
  )
  inspect(@moonbib.Booklet.to_bibtex_name(), content="booklet")
  inspect(@moonbib.Manual.to_bibtex_name(), content="manual")
  inspect(@moonbib.Proceedings.to_bibtex_name(), content="proceedings")
  inspect(@moonbib.Unpublished.to_bibtex_name(), content="unpublished")
  inspect(@moonbib.TechReport.csl_type(), content="report")
  inspect(@moonbib.Unpublished.csl_type(), content="manuscript")
  inspect(@moonbib.Misc.csl_type(), content="webpage")
}

///|
test "formatter: GB/T 7714 article with issue number only (no volume)" {
  let src =
    #|@article{no_vol,
    #|  author = {王明},
    #|  title = {无卷号期刊测试},
    #|  journal = {中国科学},
    #|  year = {2026},
    #|  number = {3},
    #|  pages = {15--22}
    #|}
  let entry = @moonbib.parse_bibtex(src).database.entries[0]
  inspect(
    @moonbib.format_citation(entry, @moonbib.Gbt7714, index=1),
    content="[1] 王明. 无卷号期刊测试[J]. 中国科学, 2026(3): 15-22.",
  )
}

///|
test "formatter: GB/T 7714 fallback to editor when author missing" {
  let src =
    #|@book{ed_book,
    #|  editor = {Jane Editor},
    #|  title = {Handbook of Compilers},
    #|  publisher = {Springer},
    #|  year = {2026}
    #|}
  let entry = @moonbib.parse_bibtex(src).database.entries[0]
  inspect(
    @moonbib.format_citation(entry, @moonbib.Gbt7714, index=1),
    content="[1] EDITOR J. Handbook of Compilers[M]. Springer, 2026.",
  )
}

///|
test "formatter: APA 7th book, conference without publisher, and MastersThesis" {
  let src =
    #|@book{b1, author = {John Doe}, title = {Book Title}, publisher = {O'Reilly}, year = {2024}}
    #|@inproceedings{c1, author = {John Doe}, title = {Conf Paper}, booktitle = {ICSE}, year = {2025}}
    #|@mastersthesis{m1, author = {John Doe}, title = {My Thesis}, school = {Stanford}, year = {2023}}
  let db = @moonbib.parse_bibtex(src).database
  inspect(
    @moonbib.format_citation(db.entries[0], @moonbib.Apa7),
    content="Doe, J. (2024). Book Title. O'Reilly.",
  )
  inspect(
    @moonbib.format_citation(db.entries[1], @moonbib.Apa7),
    content="Doe, J. (2025). Conf Paper. In ICSE.",
  )
  inspect(
    @moonbib.format_citation(db.entries[2], @moonbib.Apa7),
    content="Doe, J. (2023). My Thesis. [Master's thesis, Stanford].",
  )
}

///|
test "bibtex: crossref missing parent leaves child intact without crashing" {
  let src =
    #|@inproceedings{p1,
    #|  author = {Alice},
    #|  title = {Standalone},
    #|  booktitle = {Conf},
    #|  year = {2026},
    #|  crossref = {missing_parent}
    #|}
  let res = @moonbib.parse_bibtex(src)
  assert_false(res.has_errors())
  assert_true(res.database.entries[0].title() == Some("Standalone"))
}

///|
test "query: search matches cite key and Chinese journal name" {
  let src =
    #|@article{special_key_99, author = {李雷}, title = {测试}, journal = {计算机学报}, year = {2026}}
  let db = @moonbib.parse_bibtex(src).database
  assert_true(@moonbib.search_entries(db, "special_key_99").len() == 1)
  assert_true(@moonbib.search_entries(db, "计算机学报").len() == 1)
  assert_true(@moonbib.search_entries(db, "nonexistent").len() == 0)
}
