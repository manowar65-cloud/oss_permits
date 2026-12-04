# Changelog

All notable changes to the Permits Management System.

## [Unreleased]

### Relicensed under the MIT License — December 4, 2026

- The license is now the MIT License (`LICENSE`), with the copyright line
  "Copyright (c) 2026 oss_permits contributors". The earlier noncommercial
  license and `COMMERCIAL.md` were removed.
- Removed personal names and email addresses from the login pages, specs,
  factories, letterhead templates in `public/`, and image metadata.
- Tightened `.gitignore` (`.env.*` except `.env.example`, `*.log`, `*.sqlite3`,
  `.byebug_history`).
- The git history was squashed into a single initial commit.

### This project is archived — December 4, 2026

- An archive notice is at the top of the README. The project is no longer actively maintained; it is kept as an archive, not as a production recommendation. No new releases will be tagged.
- Final archive prep: the official-form source files (`.odg` / `.odt`) in `public/` were removed from the tracked tree, and the Node tooling (`package.json` / `package-lock.json` — agent tooling that never applied to the app) was removed. The `.pdf` official forms remain.
- The official Massachusetts permit form templates in `public/` are documented as third-party government forms (see the README and the `NOTICE` file): they are not part of this project and are not covered by the license. They are available to anyone to use and copy; the project does not claim them.

### Fossil cleanup and a GitHub Actions CI gate — December 4, 2026

- Removed dead PDF pieces: `pdfkit` / `ruport` / `wicked_pdf` gems and their
  `pdfkit.rb` / `wicked_pdf.rb` initializers, the `pdf.html.erb` layout, and
  the three unreachable `index.pdf.erb` templates (permits / cofos / certificates).
  Generated PDFs still go through Prawn and forms still fill via HexaPDF.
- Removed fossil backup files: `app/lib/search.rb`, `app/reports/templates.rb.back`,
  `config/initializers/kaminari_config.rb.old`,
  `config/initializers/paperclip.rb.back`, `doc/README_FOR_APP`,
  `config/cucumber.yml`, `config/mongrel_cluster.yml`, `config/unicorn.rb`.
- Pruned matching fossil comments from the Gemfile.
- `.github/workflows/ci.yml` — kept as a record. CI normally ran `bin/ci` on every push and pull request; for this archived repository it is not expected to be re-run.
- `bin/ci`'s header no longer references internal tooling phrasing.

**Specs:** none added (removal only). `bin/ci` green: 201 examples, 0 failures.

### A clerk manual and a project README — October 17, 2026

- `README.md` is the install page for a new clone: license, blank database, seed, and tests.
- `docs/manual.md` walks a clerk from a parcel through the permit, inspection, certificate, call, and letter.

### Permit street name and blank database — October 17, 2026

- Site street on buildings, electrics, plumbings, certificates, documents, tickets, and miscellaneous receipts is `Street_Name`. `Street_Number` is still the number. Owner and agent mailing streets stay `Owner_Street` / `Agent_Street`.
- A new permit copies `STREET_NUMBER` and `STREET_NAME` from the parcel; there is no combined-address parsing.
- The parcel table keeps the account, site address, owner, mailing address, notes, class, units, and zoning. Access leftover tables and combined-string splitters are not created.
- `db:seed` creates the lookup rows, permit-number counters, departments, inspection types, use groups, construction types, certificate types, document types, and a city settings row.
- Printed PDF forms still use the field name `Street`.

**Specs:** `seeds_spec`, `assessor_spec`, `permit_start_spec`, `certinspection_spec`, `inspection_spec`.
