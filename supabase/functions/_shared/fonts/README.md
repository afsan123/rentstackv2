# Fonts for the PDF receipt

Noto Sans and Noto Sans Bengali, from the Noto Project
(https://github.com/notofonts), licensed under the SIL Open Font License 1.1
(https://openfontlicense.org). The files are used unmodified.

- `NotoSansBengali-Regular.ttf`, `NotoSansBengali-Bold.ttf`: Bangla text and digits.
- `NotoSans-Regular.ttf`: Latin letters, digits and punctuation (the Bengali font has none).

The receipt draws each glyph as a vector outline after shaping the text with
fontkit, so conjuncts and vowel signs come out right. See `receipt_pdf.ts`.
