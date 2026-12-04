> **Status: archived.** This project is no longer actively maintained. It is kept as an archive of a period inspection-office system, not as a production recommendation. No new releases or issues will be taken.

# Permits

Inspection-office software for building, electrical, and plumbing/gas permits.
It also covers inspections, certificates of inspection, certificates of
occupancy, fees, and receipts. A new install starts from an empty database.

Staff steps are in [docs/manual.md](docs/manual.md). License codes are in
[docs/license-classes.md](docs/license-classes.md).

## License

This project is open source under the [MIT License](LICENSE).

## Third-party official forms

The Massachusetts government form templates in `public/` (building, electrical,
plumbing, gas, certificate of inspection, certificate of occupancy, receipt, and
related official forms — the `.pdf` files) are
**not part of this project and are not covered by the license above**. They are
official government forms that anyone may use and copy freely. The project does
not claim ownership of them or of any modifications made to them. If you fill,
modify, or re-export an official form, treat the result as your own work, not as
a project artifact.

See [NOTICE](NOTICE).

## Requirements

- Ruby 4.0.6 (see `.ruby-version`)
- MySQL or MariaDB
- Bundler

## Install

```bash
bundle install
cp .env.example .env
```

Set `DATABASE_PASSWORD` and `SECRET_KEY_BASE` in `.env`. Set `ADMIN_EMAIL` and
`ADMIN_PASSWORD` if you want the first staff user. Set `CITY_NAME`,
`CITY_STATE`, and `CITY_ZIP` before seeding. Leave the database names pointed
at empty databases (`permits_development` and `permits_test` unless you
override them).

```bash
bin/rails db:create db:schema:load db:seed
bin/rails server
```

`db:schema:load` builds the tables. Old migrations assume tables that a blank
database does not have, so do not use `db:migrate` for a first install.
`db:seed` fills license classes, trades, permit-number counters, departments,
inspection types, use groups, construction types, certificate types, document
types, fee rows, and one city settings row. It creates an admin user only when
both `ADMIN_EMAIL` and `ADMIN_PASSWORD` are set.

Sign in at `/login`. The home page is Today's dashboard.

Generated letters and uploads go in `public/docs`. That directory is gitignored.

## Tests

```bash
bin/ci
```

`bin/ci` is the production-bar suite. `bin/test` runs the full suite. CI normally ran
`bin/ci` on every push and pull request; for this archived repository that is kept
as a record and is not expected to be re-run. The
test database is `permits_test` unless `PERMITS_TEST_DATABASE` is set.

## Addresses

A parcel site address is `STREET_NUMBER` plus `STREET_NAME`. Mailing address is
`MAILING_STREET_NUMBER` plus `MAILING_STREET_NAME`. `MAILING_ADDRESS_1` and
`MAILING_ADDRESS_2` are extra lines, such as a post office box or an attention
line. Permits, certificates, tickets, documents, and miscellaneous receipts
store the same split as `Street_Number` and `Street_Name`.
