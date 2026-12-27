///|
test "parse First Last and multiple authors" {
  let authors = @moonbib.parse_authors("Donald Ervin Knuth and Leslie Lamport")
  inspect(authors.length(), content="2")
  assert_true(authors[0] == @moonbib.Author::new("Knuth", given="Donald Ervin"))
  assert_true(authors[1] == @moonbib.Author::new("Lamport", given="Leslie"))
}

///|
test "parse Last, First and Last, Jr., First forms" {
  let a1 = @moonbib.parse_authors("Knuth, Donald E.")
  inspect(a1.length(), content="1")
  assert_true(a1[0] == @moonbib.Author::new("Knuth", given="Donald E."))

  let a2 = @moonbib.parse_authors("Ford, Jr., Henry")
  inspect(a2.length(), content="1")
  assert_true(
    a2[0] == @moonbib.Author::new("Ford", given="Henry", suffix="Jr."),
  )
}

///|
test "parse von particles in both formats" {
  let a1 = @moonbib.parse_authors("Ludwig van Beethoven")
  assert_true(
    a1[0] == @moonbib.Author::new("Beethoven", given="Ludwig", particle="van"),
  )

  let a2 = @moonbib.parse_authors("de Gaulle, Charles")
  assert_true(
    a2[0] == @moonbib.Author::new("Gaulle", given="Charles", particle="de"),
  )
}

///|
test "parse brace-protected corporate authors containing and" {
  let authors = @moonbib.parse_authors(
    "{Barnes and Noble} and {IEEE Computer Society}",
  )
  inspect(authors.length(), content="2")
  assert_true(authors[0] == @moonbib.Author::new("Barnes and Noble"))
  assert_true(authors[1] == @moonbib.Author::new("IEEE Computer Society"))
}

///|
test "parse CJK authors and case-insensitive AND separator" {
  let authors = @moonbib.parse_authors("张三 AND 李四 and 王五")
  inspect(authors.length(), content="3")
  assert_true(authors[0].is_cjk())
  inspect(authors[0].full_name(), content="张三")
  inspect(authors[1].full_name(), content="李四")
  inspect(authors[2].full_name(), content="王五")
}

///|
test "author initials including hyphenated given names" {
  inspect(@moonbib.author_initials("Donald Ervin"), content="D. E.")
  inspect(
    @moonbib.author_initials("Donald Ervin", with_dots=false, with_spaces=true),
    content="D E",
  )
  inspect(@moonbib.author_initials("Jean-Luc"), content="J.-L.")
}

///|
test "format authors GB/T 7714-2015 for Western and CJK" {
  let en4 = @moonbib.parse_authors(
    "Ashish Vaswani and Noam Shazeer and Niki Parmar and Jakob Uszkoreit",
  )
  inspect(
    @moonbib.format_authors_gbt7714(en4),
    content="VASWANI A, SHAZEER N, PARMAR N, et al.",
  )
  let zh4 = @moonbib.parse_authors("张三 and 李四 and 王五 and 赵六")
  inspect(
    @moonbib.format_authors_gbt7714(zh4),
    content="张三, 李四, 王五, 等",
  )
}

///|
test "format authors IEEE style" {
  let two = @moonbib.parse_authors("Donald E. Knuth and Leslie Lamport")
  inspect(
    @moonbib.format_authors_ieee(two),
    content="D. E. Knuth and L. Lamport",
  )
  let three = @moonbib.parse_authors("A. Smith and B. Jones and C. Lee")
  inspect(
    @moonbib.format_authors_ieee(three),
    content="A. Smith, B. Jones, and C. Lee",
  )
}

///|
test "format authors APA 7th and Chicago styles" {
  let two = @moonbib.parse_authors("Donald E. Knuth and Leslie Lamport")
  inspect(
    @moonbib.format_authors_apa7(two),
    content="Knuth, D. E., & Lamport, L.",
  )
  inspect(
    @moonbib.format_authors_chicago(two),
    content="Knuth, Donald E., and Leslie Lamport",
  )
}
