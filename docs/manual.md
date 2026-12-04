# Staff manual

A short guide for the clerk and the inspector. Install steps are in the
[README](../README.md). License codes are in
[license-classes.md](license-classes.md).

## Sign in

Open `/login`. Staff use **User Login**. Contractors use **Contractor Login**
and see only their own permits. After a staff sign-in, the home page is
Today's dashboard: permits in progress and inspections on the calendar.

The first staff account exists only if the installer set `ADMIN_EMAIL` and
`ADMIN_PASSWORD` before `db:seed`. Add more people under Users.

## One permit, start to finish

1. **Parcels.** Open Parcels and add the lot if it is not there. Enter the
   street number and the street name in their own fields. Enter the owner and,
   when it differs, the mailing number, mailing street, city, state, and ZIP.
   Extra mailing lines are for a post office box or an attention line.
2. **Open that parcel** and choose New Building Permit, New Electric Permit,
   New Plumbing Permit, or New Gas Permit. The form copies the site address
   and the owner mailing address. A building permit has to start from a
   parcel. Electric, plumbing, and gas permits can also start from an open
   building permit.
3. **License.** Look the contractor up by class and number together. `E 28939`
   and `A 28939` are different people. The class field has no blank choice.
   Codes, not titles, are what get stored. See
   [license-classes.md](license-classes.md).
4. **Save.** Print the application PDF from the permit menu. Take the fee
   (cash, check, or card if Stripe is configured) and print the receipt.
5. **Inspect.** From the open permit, choose New Inspection. The street and
   number fill in from the permit. Inspection types seeded for a new town are
   Rough, Final, Temp, Service, Foundation, and Insulation.
6. **Close out.** A certificate of occupancy is started from the building
   permit (New Cert. of Occ). A certificate of inspection is started from the
   parcel (New CI). CI types are Final, Temporary, and Partial.

Permit numbers come from the counters created at seed time. Each trade has its
own counter, and the year prefix is the two-digit year of the first seed.

## Calls and letters

From an open parcel, **New Call** records a complaint or request. **New
Document** starts a letter. Letter templates live under Docs (General letter,
Denial, and Insurance request on a fresh database). Edit those templates
before you rely on them. Attachments hang off the parcel or the permit.

A one-off fee that is not a permit is a miscellaneous receipt, under Receipts.

## What a fresh database contains

`db:seed` loads Massachusetts license classes, the trades Building, Electric,
Plumbing, and Gas, departments, the inspection and certificate types above,
common use groups and construction types, the three letter templates, fee
rows, and one settings row named from `CITY_NAME` (default "Your City").

It does not load parcels, permits, or contractors. Add those in the app, or
import them with your own process. Do not load another town's database into
this one.

## Payments and mail

Cash and check are recorded on the permit and printed as a receipt. Card
payments need `STRIPE_PUBLISHABLE_KEY` and `STRIPE_SECRET_KEY` in the
environment. Without a Stripe account, `bin/stripe-mock up` and
`STRIPE_MOCK_URL` run a local stand-in. That stand-in does not charge a card.

Outbound mail needs the SMTP settings in `.env`, plus `APP_HOST` so links in
messages point at this server. Reminders run through Solid Queue (`bin/jobs`
in production).

Printed forms are the PDFs in `public/`. Filled letters and uploaded files
land in `public/docs`, which is not part of git.
