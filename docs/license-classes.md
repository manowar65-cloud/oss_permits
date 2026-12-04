# License classes

A contractor is identified by **class + number**, never the number alone.

Example: **E 28939** is journeyman electrician license 28939. **A 28939** is a different person (master, same digits).

## Massachusetts electrical (MGL c. 141 § 3 and 237 CMR)

Individual certificates (statute):

| Code | Title | Slot on the electric permit |
|------|--------|-----------------------------|
| **A** | Master Electrician | Applicant |
| **B** | Journeyman Electrician (official Class B) | Licensee |
| **C** | Systems Contractor | Applicant |
| **D** | Systems Technician | Licensee |

Business-entity licenses (237 CMR 16.03; [Mass.gov electrician FAQs](https://www.mass.gov/info-details/electricians-faqs-general-topics)):

| Code | Title | Who can hold it |
|------|--------|-----------------|
| **A1** | Electrical Business | Company with a **Master (A)** as Licensee of Record. Only a Master can obtain A1. A journeyman cannot form an LLC/corp for electrical work. |
| **C1** | Systems Business | Company with a **Systems Contractor (C)** as Licensee of Record. |

**Pulling permits:** An individual Master working **in their own name** is still **A**. A **company** doing the work needs **A1** (or **C1** for systems). Many cities and towns now ask for the A1 number on the permit. A1 is not a substitute for Class A on the person doing/supervising the work.

On a contractor record, **A** (or **C**) stays the personal class. **A1** / **C1** go in the separate **Business License** fields. The electric permit has the same split: Applicant is A/C; a Business (A1/C1) row is filled from the contractor when present.

**S-License** (separate from C/D): required to engage in the *security-systems* business; the person must already hold an electrical or systems license ([Mass.gov](https://www.mass.gov/info-details/electricians-faqs-general-topics)).

This municipality’s original Access data and the printed permit form also use:

| Code | Title |
|------|--------|
| **E** | Journeyman Electrician (historical / municipal; typed as `E 28939`) |
| **EE**, **JR** | Other journeyman variants |
| **AA**, **MR** | Master / restricted master |
| **S** | Systems / security |

So: **A = Master**, **E = Journeyman** on this app’s forms. Official CMR **B** is also a journeyman and is stored as its own class.

## Other trades (MA)

| Code | Title |
|------|--------|
| MP / JP | Master / Journeyman Plumber |
| MG / JG | Master / Journeyman Gas Fitter |
| CS | Construction Supervisor |
| HIC | Home Improvement Contractor |
| AR | Architect |
| PE | Engineer |

## Other New England electrical

Catalog rows also exist for CT (`E-1`, `E-2`, `C-5`, `C-6`, `L-5`, `L-6`), RI (`A`/`B`), NH/VT (`ME`/`JE`), and ME (`MS`/`JY`).

## How lookup works

`Contractor.find_for_permit_lookup(number, class)` requires **both**.  
`Master Electrician` is treated as **A**, `Journeyman Electrician` as **E**, `Construction Supervisor` as **CS**, and so on (`Licenseclass.match_keys`).

The `licenseclasses` table is the source of form dropdowns. Contractors store the **code** in `LicenseClass`.
