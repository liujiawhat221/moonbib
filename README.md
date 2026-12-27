# moonbib

**纯 MoonBit 实现的零外部依赖学术文献解析、校验、去重与引用格式化引擎。**

A pure, zero-dependency MoonBit bibliography & academic citation engine supporting BibTeX / RIS parsing and bidirectional conversion, LaTeX decoding, 9 academic lint rules, metadata-preserving deduplication, GB/T 7714-2015 / IEEE / APA 7th / Chicago citation formatting, query/sorting, and CSL-JSON export.

---

## 核心特性 / Features

- **BibTeX 完整解析与格式化 (`bibtex_parser.mbt`)**
  - 支持 `@entry{key, ...}` 与 `@entry(key, ...)` 定界符、`%` 行注释、`@comment`、`@preamble`
  - 支持 `@string` 宏定义、12 个内置英文月份宏（`jan`–`dec`）、`#` 字符串拼接、嵌套花括号与转义引号
  - 支持 `crossref` 父条目字段继承，并具备带行列号的错误恢复诊断（`ParseDiagnostic`）
  - 确定性美观序列化输出（`serialize_bibtex` / `serialize_entry_bibtex`）
- **RIS 解析与 BibTeX ↔ RIS 双向转换 (`ris.mbt`)**
  - 完整解析 `TY  - ` 到 `ER  -` 标签记录，兼容 CRLF/LF、续行摘要、多作者 `AU`/`A1` 与起止页码 `SP`/`EP`
  - 缺少 `ID` 时自动生成确定性 cite key（如 `knuth1974structured`）
  - 支持无损导出标准 RIS（`serialize_ris`）
- **LaTeX 字符解码与标准化 (`latex.mbt`)**
  - 解码常见重音/变音符号（`\"o` → `ö`、`\'e` → `é`、`\H{o}` → `ő`、`\v{r}` → `ř`、`\c{c}` → `ç` 等）、连字（`\ss`、`\ae`、`\o`、`\aa`）、转义符号、排版破折号及 `\emph`/`\textbf`/`\url`
  - 提供 `encode_latex`、`normalize_title` 与 `normalize_doi`（自动清理 `https://doi.org/`、`doi:` 等前缀）
- **中英文作者解析与多风格排版 (`author.mbt`)**
  - 支持 BibTeX 三种标准姓名格式（`First [von] Last`、`[von] Last, First`、`[von] Last, Suffix, First`）
  - 自动保护花括号机构名（如 `{Barnes and Noble}`）与中文姓名（不破坏中文姓名结构）
- **学术规范校验器 (`validator.mbt`)**
  - 内置 9 条校验规则：`duplicate-key`、`missing-required-field`、`invalid-year`、`invalid-doi`、`invalid-url`、`invalid-pages`、`empty-field`、`unbalanced-braces`、`unresolved-crossref`
- **智能去重与元数据合并 (`dedup.mbt`)**
  - 按 cite key、标准化 DOI、以及标题 Jaccard 相似度（支持中英文）+ 年份识别重复条目
  - 自动保留字段最完整的条目为主记录，并将次要副本中的缺失字段（如 `abstract`、`pages`、`url`、`doi`）无损合并补齐
- **多标准参考文献格式化 (`formatter.mbt`)**
  - **GB/T 7714-2015**（中国国标：自动区分中文 `等` 与英文 `et al.`，自动输出 `[J]`、`[C]`、`[M]`、`[D]`、`[R]`、`[EB/OL]` 文献类型标志）
  - **IEEE**、**APA 7th**、**Chicago**
- **检索排序与 CSL-JSON 导出 (`query.mbt`, `csl_json.mbt`)**
  - 按年份、作者、标题、cite key 字典序排序；支持年份区间、文献类型、作者、全文关键词筛选
  - 导出符合规范的 **CSL-JSON**，便于对接 Zotero、Pandoc 与 Citeproc

---

## 项目结构 / Architecture

```text
moonbib/
├── moon.mod                # 模块元数据 (MIT, liujiawhat221/moonbib)
├── moon.pkg                # 根包依赖配置
├── model.mbt               # 核心数据模型 (EntryType, Author, BibEntry, BibDatabase)
├── latex.mbt               # LaTeX 解码/编码、标题与 DOI 标准化
├── author.mbt              # 中英文作者解析与多风格作者列表格式化
├── bibtex_parser.mbt       # BibTeX 词法/语法解析、宏展开、crossref 与序列化
├── ris.mbt                 # RIS 解析器、序列化器与 cite key 生成
├── validator.mbt           # 9 条学术文献规范静态校验规则
├── dedup.mbt               # 重复文献检测与字段互补合并器
├── formatter.mbt           # GB/T 7714-2015 / IEEE / APA 7th / Chicago 引用排版
├── query.mbt               # 字典序排序、过滤与全文检索
├── csl_json.mbt            # CSL-JSON 导出器
├── *_test.mbt              # 100+ 黑盒单元测试与端到端集成测试
├── cmd/main/main.mbt       # 可运行 CLI 演示程序
└── examples/               # 示例 BibTeX / RIS 数据集
```

---

## 快速开始 / Quick Start

### 环境要求 / Prerequisites
- 已安装 [MoonBit CLI 工具链](https://www.moonbitlang.cn/download/)（本仓库基于 `moon 0.1.20261218` / `moonc v1.0.0-rc3` 验证）

### 常用命令 / Commands

```bash
# 1. 静态检查（零警告通过，并校验所有目标后端）
moon check --target all --deny-warn

# 2. 检查代码格式
moon fmt --check

# 3. 运行全部单元测试与集成测试
moon test

# 4. 运行内置 CLI 端到端演示（BibTeX + RIS 合并 -> 校验 -> 去重 -> 国标/IEEE/APA 输出）
moon run cmd/main

# 5. 运行 CLI 子命令
moon run cmd/main -- --help
moon run cmd/main -- validate
moon run cmd/main -- dedup
moon run cmd/main -- cite --style gbt7714
moon run cmd/main -- cite --style ieee
moon run cmd/main -- cite --style apa7
moon run cmd/main -- to-ris
moon run cmd/main -- to-csl

# 6. 多端构建
moon build --target wasm
moon build --target wasm-gc
moon build --target js
# 若本地已安装 gcc/clang，也可构建原生可执行文件：
moon build --debug --target native
```

---

## 库调用示例 / Library Usage

```moonbit
let bib =
  #|@article{zhang2026,
  #|  author = {张三 and 李四 and 王五 and 赵六},
  #|  title = {基于 {MoonBit} 的学术文献处理引擎},
  #|  journal = {软件学报},
  #|  year = {2026},
  #|  volume = {37},
  #|  number = {4},
  #|  pages = {120--135},
  #|  doi = {10.13328/j.cnki.jos.007001}
  #|}

let parsed = @moonbib.parse_bibtex(bib)
let report = @moonbib.validate(parsed.database)
let (clean, _) = @moonbib.deduplicate(parsed.database)
let sorted = @moonbib.sort_entries(clean, @moonbib.YearDesc)

println(report.format_text())
println(@moonbib.format_bibliography(sorted, @moonbib.Gbt7714))
println(@moonbib.format_bibliography(sorted, @moonbib.Ieee))
println(@moonbib.to_csl_json(sorted))
```

---

## 许可证 / License

本项目采用 [MIT License](LICENSE) 开源。
