# Rebuild the preprint

The source loads the [official JMLR style](https://github.com/JmlrOrg/jmlr-style-file/blob/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty) with its preprint option. This is an independent manuscript. The style does not imply submission, acceptance or endorsement.

Use the unmodified [jmlr2e.sty](https://raw.githubusercontent.com/JmlrOrg/jmlr-style-file/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty) in the same directory as the main source. The style is external to this distribution. The retrieval script downloads it from that pinned URL and checks the digest before writing it. You can also supply a verified copy manually. Preserve LF line endings. Its SHA-256 is `a430a875d561235951800e4e21d2631e18ddf0b369646ec276f43ea5080f27c3`. The upstream file retains its own notices. The MIT terms in STYLE-LICENSE apply to the build.py, check_pdf.py and the blank starter only.

## Reproduce the PDF

Use Python 3.11 or newer and [Tectonic](https://tectonic-typesetting.github.io/) on PATH. From the top of an unpacked copy, run the following commands. The separate [PDF requirements](requirements-pdf.txt) are for checking the PDF. The bibliography is in [paper.tex](paper.tex). No bibliography download or external graphics are required.

~~~sh
python -m pip install -r requirements-pdf.txt
python -B get_style.py
python -B build.py paper.tex --output rebuilt.pdf
python -B check_pdf.py rebuilt.pdf
~~~

Using a separate output preserves the distributed [paper.pdf](paper.pdf) and its checksum. By default build.py writes paper.pdf and check_pdf.py checks it. The first build can download TeX resources. Use the same build command with --cached for a populated offline cache. All intermediate build and font files use temporary directories. The style retrieval script reuses a matching file and refuses to overwrite a different one. Keep the official style out of redistributions.

The release used Tectonic 0.17.0+20260731 and SOURCE_DATE_EPOCH=1797984000. Set this variable before compiling to reuse the timestamp. In a POSIX shell run `export SOURCE_DATE_EPOCH=1797984000`. In PowerShell use `$env:SOURCE_DATE_EPOCH="1797984000"`. Without the variable the builder uses the modification time of the source. Different TeX bundles and engines may produce different bytes.

The expected result is an 18-page US Letter preprint with a blank author field. The official proof environment inserts a final line break after its square. Tectonic can report an underfull horizontal box at each such ending. Inspect those seven endings and the page breaks. Resolve any overflow, missing glyph or unresolved reference. The automated checker inspects metadata, margins, page numbers and font embedding. It cannot validate the mathematics. The [Lean verification](proof/README.md) covers selected parts of the argument.

The archived [version 1.0](https://github.com/Myles-Li/source-count-audits/tree/v1.0) contains the original Typst build instructions and PDF. Version 1.1 keeps all 16 sections, both appendices, all result statements and both numbered experimental tables. The last part of the proof of Theorem 3 now precedes Section 11. Appendix A points to its new location. Citations use author and year. The link to Kapoor, Horvitz and Basu now points to the IJCAI proceedings.
