# Data Sources & Attribution

The bundled domain packs are built from the following open datasets by
`Scripts/build_hinglish_pack.py` and `Scripts/build_medical_pack.py`.
Raw downloads live in `Scripts/datasets/` (not shipped in the app).

## Hinglish Core (`hinglish-core`)

- **Dakshina dataset** — Google Research.
  Romanization lexicon for Hindi: native-script words with attested Latin-script
  romanizations. Used for canonical spellings and their variants.
  License: **CC BY-SA 4.0**.
  https://github.com/google-research-datasets/dakshina
  Citation: Roark et al., *Processing South Asian Languages Written in the Latin
  Script: the Dakshina Dataset*, LREC 2020.
- **FrequencyWords** (hermitdave) — word frequency lists derived from the
  OpenSubtitles corpus. The Hindi list ranks pack entries by conversational
  usage; the English list filters out common English collisions.
  License: **CC BY-SA 4.0** (data).
  https://github.com/hermitdave/FrequencyWords

Because Dakshina is CC BY-SA, the generated `hinglish-core/words.json` is
distributed under **CC BY-SA 4.0** as a derivative word list.

## Medical — General (`medical-general`)

- **MeSH (Medical Subject Headings) 2026** — U.S. National Library of Medicine.
  Descriptor and entry-term vocabulary from the clinical categories (Anatomy,
  Diseases, Chemicals & Drugs, Techniques, Mental Disorders).
  Courtesy of the U.S. National Library of Medicine; freely available without
  charge. Use does not imply NLM endorsement.
  https://www.nlm.nih.gov/databases/download/mesh.html
- **FrequencyWords** (hermitdave) — English frequency list used only to rank
  terms by everyday usage and exclude stock-dictionary words (see above).

## Notes

- The GPL-licensed medical wordlists that are common online (OpenMedSpel,
  glutanimate/wordlist-medicalterms-en) were deliberately **not** used, to
  avoid GPL obligations conflicting with App Store distribution.
- Curated seed entries in `Scripts/PackSources/*.csv` (hand-written typo
  variants) are original to this project.
- The `overlaydemo`/`overlaydemomed` entries sharing the `xoverlaytest` variant
  are deliberate test seeds for the multi-pack-conflict UI; strip them before a
  public release.
