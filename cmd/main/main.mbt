///|
let showcase_bib : String =
  #|@string{jos = "软件学报"}
  #|@string{neurips = "Advances in Neural Information Processing Systems"}
  #|
  #|@article{zhang2026moonbit,
  #|  author = {张三 and 李四 and 王五 and 赵六},
  #|  title = {基于 {MoonBit} 的学术文献静态分析与格式化引擎},
  #|  journal = jos,
  #|  year = {2026},
  #|  volume = {37},
  #|  number = {4},
  #|  pages = {120--135},
  #|  doi = {10.13328/j.cnki.jos.007001}
  #|}
  #|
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
  #|
  #|@inproceedings{vaswani2017,
  #|  author = {Ashish Vaswani and Noam Shazeer and Niki Parmar and Jakob Uszkoreit},
  #|  title = {Attention Is All You Need},
  #|  booktitle = neurips,
  #|  publisher = {Curran Associates},
  #|  year = {2017},
  #|  pages = {5998--6008},
  #|  doi = {10.48550/arXiv.1706.03762}
  #|}
  #|
  #|@article{vaswani_dup,
  #|  author = {Vaswani, Ashish},
  #|  title = {Attention is all you need!},
  #|  journal = {arXiv preprint},
  #|  year = {2017},
  #|  doi = {10.48550/ARXIV.1706.03762},
  #|  abstract = {The dominant sequence transduction models rely on attention mechanisms.}
  #|}
  #|
  #|@article{schrodinger1935,
  #|  author = {Erwin Schr\"{o}dinger},
  #|  title = {Die gegenw\"{a}rtige Situation in der Quantenmechanik},
  #|  journal = {Naturwissenschaften},
  #|  year = {1935},
  #|  volume = {23},
  #|  pages = {807--812}
  #|}

///|
let showcase_ris : String =
  #|TY  - JOUR
  #|ID  - he2016resnet
  #|AU  - He, Kaiming
  #|AU  - Zhang, Xiangyu
  #|AU  - Ren, Shaoqing
  #|AU  - Sun, Jian
  #|TI  - Deep Residual Learning for Image Recognition
  #|JF  - IEEE CVPR
  #|PY  - 2016
  #|SP  - 770
  #|EP  - 778
  #|DO  - 10.1109/CVPR.2016.90
  #|ER  -

///|
fn load_showcase_db() -> @moonbib.BibDatabase {
  let bib_res = @moonbib.parse_bibtex(showcase_bib)
  let ris_res = @moonbib.parse_ris(showcase_ris)
  let merged = bib_res.database
  for entry in ris_res.database.entries {
    merged.add_entry(entry)
  }
  merged
}

///|
fn parse_style(name : String) -> @moonbib.CitationStyle {
  match name {
    "ieee" | "IEEE" => @moonbib.Ieee
    "apa" | "apa7" | "APA" => @moonbib.Apa7
    "chicago" | "Chicago" => @moonbib.Chicago
    _ => @moonbib.Gbt7714
  }
}

///|
fn print_usage() -> Unit {
  println("moonbib CLI — Pure MoonBit Academic Bibliography Engine")
  println("")
  println("Usage:")
  println("  moon run cmd/main -- [command] [options]")
  println("")
  println("Commands:")
  println(
    "  demo                           Run full end-to-end showcase (default)",
  )
  println(
    "  validate                       Run 9 academic lint rules on showcase dataset",
  )
  println("  dedup                          Detect and merge duplicate entries")
  println(
    "  cite --style <style>           Format citations (gbt7714|ieee|apa7|chicago)",
  )
  println(
    "  to-bib                         Serialize deduplicated dataset to BibTeX",
  )
  println(
    "  to-ris                         Convert deduplicated dataset to RIS",
  )
  println(
    "  to-csl                         Export deduplicated dataset to CSL-JSON",
  )
  println("  help, --help                   Show this help message")
}

///|
fn run_demo() -> Unit {
  let raw_db = load_showcase_db()
  println("=== moonbib End-to-End Showcase ===")
  println(
    "Loaded " + raw_db.len().to_string() + " combined entries (BibTeX + RIS).",
  )
  println("")

  println("--- 1. Validation Report ---")
  let report = @moonbib.validate(raw_db)
  println(report.format_text())
  println("")

  println("--- 2. Deduplication & Metadata Merge ---")
  let (clean_db, dedup_report) = @moonbib.deduplicate(raw_db)
  println(
    "Removed " +
    dedup_report.removed_count.to_string() +
    " duplicate(s); remaining: " +
    clean_db.len().to_string() +
    " entries.",
  )
  for g in dedup_report.groups {
    println("  Primary kept: " + g.primary_key)
  }
  println("")

  let sorted = @moonbib.sort_entries(clean_db, @moonbib.YearDesc)

  println("--- 3. GB/T 7714-2015 Bibliography (Sorted by Year Desc) ---")
  println(@moonbib.format_bibliography(sorted, @moonbib.Gbt7714))
  println("")

  println("--- 4. IEEE Bibliography ---")
  println(@moonbib.format_bibliography(sorted, @moonbib.Ieee))
  println("")

  println("--- 5. APA 7th Bibliography ---")
  println(@moonbib.format_bibliography(sorted, @moonbib.Apa7))
}

///|
fn main {
  let args = @env.args()
  // Skip argv[0] executable name
  let cmd = if args.length() >= 2 { args[1] } else { "demo" }
  match cmd {
    "help" | "--help" | "-h" => print_usage()
    "validate" => {
      let report = @moonbib.validate(load_showcase_db())
      println(report.format_text())
    }
    "dedup" => {
      let (clean_db, report) = @moonbib.deduplicate(load_showcase_db())
      println(
        "Deduplicated: removed " +
        report.removed_count.to_string() +
        " duplicate(s), " +
        clean_db.len().to_string() +
        " unique entries remaining.",
      )
      println(@moonbib.serialize_bibtex(clean_db))
    }
    "cite" => {
      let mut style_name = "gbt7714"
      for i = 2; i < args.length(); i = i + 1 {
        if args[i] == "--style" && i + 1 < args.length() {
          style_name = args[i + 1]
        }
      }
      let (clean_db, _) = @moonbib.deduplicate(load_showcase_db())
      let sorted = @moonbib.sort_entries(clean_db, @moonbib.YearDesc)
      println(@moonbib.format_bibliography(sorted, parse_style(style_name)))
    }
    "to-bib" => {
      let (clean_db, _) = @moonbib.deduplicate(load_showcase_db())
      println(@moonbib.serialize_bibtex(clean_db))
    }
    "to-ris" => {
      let (clean_db, _) = @moonbib.deduplicate(load_showcase_db())
      println(@moonbib.serialize_ris(clean_db))
    }
    "to-csl" => {
      let (clean_db, _) = @moonbib.deduplicate(load_showcase_db())
      println(@moonbib.to_csl_json(clean_db))
    }
    _ => run_demo()
  }
}
