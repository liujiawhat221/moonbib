///|
test "decode common LaTeX diacritics braced and unbraced" {
  inspect(@moonbib.decode_latex("Schr\\\"{o}dinger"), content="Schrödinger")
  inspect(@moonbib.decode_latex("Schr\\\"odinger"), content="Schrödinger")
  inspect(@moonbib.decode_latex("Erd\\H{o}s"), content="Erdős")
  inspect(@moonbib.decode_latex("G\\\"odel"), content="Gödel")
  inspect(@moonbib.decode_latex("Caf\\'e"), content="Café")
  inspect(@moonbib.decode_latex("na\\\"{\\i}ve"), content="naïve")
  inspect(@moonbib.decode_latex("Se\\~{n}or"), content="Señor")
  inspect(@moonbib.decode_latex("Fran\\c{c}ois"), content="François")
  inspect(@moonbib.decode_latex("Dvo\\v{r}\\'{a}k"), content="Dvořák")
  inspect(@moonbib.decode_latex("C\\^{o}te"), content="Côte")
  inspect(@moonbib.decode_latex("\\`{a} la carte"), content="à la carte")
}

///|
test "decode LaTeX ligatures and special letters" {
  inspect(@moonbib.decode_latex("S\\o{}ren"), content="Søren")
  inspect(@moonbib.decode_latex("Stra\\ss{}e"), content="Straße")
  inspect(@moonbib.decode_latex("\\AA{}ngstr\\\"om"), content="Ångström")
  inspect(@moonbib.decode_latex("C\\ae{}sar"), content="Cæsar")
  inspect(@moonbib.decode_latex("\\L{}ukasiewicz"), content="Łukasiewicz")
}

///|
test "decode LaTeX escaped symbols and typography" {
  inspect(
    @moonbib.decode_latex("AT\\&T 100\\% \\$50 \\#1 a\\_b"),
    content="AT&T 100% $50 #1 a_b",
  )
  inspect(@moonbib.decode_latex("pages 10--20"), content="pages 10–20")
  inspect(@moonbib.decode_latex("hello---world"), content="hello—world")
  inspect(@moonbib.decode_latex("A.~B.~Smith"), content="A. B. Smith")
  inspect(@moonbib.decode_latex("\\{literal\\}"), content="{literal}")
}

///|
test "decode LaTeX formatting macros and protective braces" {
  inspect(
    @moonbib.decode_latex("On {DNA} and \\emph{Quantum} \\textbf{Computing}"),
    content="On DNA and Quantum Computing",
  )
  inspect(
    @moonbib.decode_latex("See \\url{https://example.com/a_b}"),
    content="See https://example.com/a_b",
  )
}

///|
test "encode LaTeX special characters" {
  inspect(
    @moonbib.encode_latex("R&D: 50% off #1 $price_tag"),
    content="R\\&D: 50\\% off \\#1 \\$price\\_tag",
  )
}

///|
test "normalize title strips braces, punctuation, and case" {
  inspect(
    @moonbib.normalize_title("{Attention} Is All You Need!"),
    content="attention is all you need",
  )
  inspect(
    @moonbib.normalize_title("  Schr\\\"{o}dinger's   Cat: A Survey  "),
    content="schrödinger s cat a survey",
  )
  inspect(
    @moonbib.normalize_title(
      "基于大模型的《软件工程》研究：综述。",
    ),
    content="基于大模型的 软件工程 研究 综述",
  )
}

///|
test "normalize DOI handles URL prefixes and uppercase" {
  inspect(
    @moonbib.normalize_doi("https://doi.org/10.1145/3292500.3330701"),
    content="10.1145/3292500.3330701",
  )
  inspect(
    @moonbib.normalize_doi("http://dx.doi.org/10.1000/XYZ123"),
    content="10.1000/xyz123",
  )
  inspect(
    @moonbib.normalize_doi("  DOI: 10.1109/CVPR.2016.90  "),
    content="10.1109/cvpr.2016.90",
  )
  inspect(
    @moonbib.normalize_doi("10.48550/arXiv.1706.03762"),
    content="10.48550/arxiv.1706.03762",
  )
}
