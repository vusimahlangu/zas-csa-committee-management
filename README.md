# ZASCSA eMbalenhle Branch Committee Portal

A mobile-friendly, invitation-only committee web application for the Zion Apostolic Swaziland Church of South Africa – eMbalenhle Branch.

## Features

- Shared finance dashboard based on verified bank balances and ledger records.
- Expenditure requests, member votes, formal decision references and payment recording.
- Departmental task assignment with a mandatory existing committee resolution reference.
- Monthly / quarterly report export (CSV).
- Committee resolutions and database audit trail.
- Nine-member directory and role-based actions.
- Private evidence storage for quotations, receipts and bank documents.
- WhatsApp share button to send the deployed portal URL to the committee.

## Important: this is a deployable application source package, not an already-hosted live portal

A Supabase project, nine individual member login accounts, and a Vercel (or other hosting) deployment are still required. Until those steps are completed, no committee member can access shared online records. No bank account is connected and no bank credentials are collected.

## 1. Create and apply the Supabase backend (PowerShell automation)

For this release, do not manually paste SQL into Supabase SQL Editor. Use the bundled `Deploy-ZASCSA-Automated.ps1` script from the PowerShell deployment kit. The script installs the Supabase CLI as a project dependency, runs `supabase init`, creates a timestamped migration from `supabase/schema.sql`, links the existing Supabase project, previews the change, and applies it using `npx supabase db push --remote`.

The v1.3.1 migration seeds nine generic Demo Member profiles only. It does not insert actual committee names, phone numbers or login credentials. The database project shown in the setup screenshots is hosted in Frankfurt, Germany. Keep it strictly for technical testing until the Church has approved the hosting/data-transfer arrangement and POPIA assessment.

The script requires a Supabase CLI personal access token and the database password created for the project. Enter those only in the PowerShell/Supabase CLI prompts; never paste them into ChatGPT, source files, GitHub or WhatsApp. It also asks for the public project URL/key configuration. Use only the `sb_publishable_...` key in the browser app.

## 2. Invite each committee member individually

Create one Auth user for each member using a real email address and a unique password / invitation. Do not use a shared group login. The nine committee records are:

- Demo Member 01 — secretary
- Demo Member 02 — finance
- Demo Member 03 — financial oversight
- Demo Member 04 — transport
- Demo Member 05 — property
- Demo Member 06 — programmes
- Demo Member 07 — uniform
- Demo Member 08 — purchasing and inventory
- Demo Member 09 — president

After creating an Auth user for a person, copy that user's UUID from Supabase Authentication and link it to the matching committee record in the SQL Editor. Example:

```sql
update public.committee_members
set auth_user_id = 'PASTE-AUTH-USER-UUID-HERE'
where member_name = 'Demo Member 01';
```

Repeat once for each of the nine members, matching each person's own email/login to their correct row. Never link one login to more than one member.

## 3. Configure the frontend

1. Copy `.env.example` to `.env`.
2. In the Supabase project settings, copy the Project URL and public publishable key into `.env`:

```dotenv
VITE_SUPABASE_URL=https://YOUR-PROJECT.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_YOUR_PUBLISHABLE_KEY
```

3. Install dependencies and run locally:

```bash
npm install
npm run dev
```

4. Build for production:

```bash
npm run build
```

Do **not** put a Supabase `service_role` key in `.env`, frontend code, GitHub, WhatsApp or a public deployment. Only the publishable key (or legacy anon key for compatibility) belongs in the browser; Row Level Security protects the data. Never put a Supabase secret/service-role key in any VITE_ variable.

## 4. Deploy and share through WhatsApp

1. Push the project to a private GitHub repository controlled by the Church.
2. Import that repository into Vercel (or another static frontend host).
3. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` as deployment environment variables.
4. Deploy and test login, records, role restrictions and private document uploads.
5. Open the deployed URL on a phone and use **Share on WhatsApp** in the portal to send the link to the committee group.
6. Members open the link and sign in individually. They can add the portal to their phone's home screen through their browser.

The WhatsApp button shares the portal link only. It does not send financial statements or sensitive documents into a group chat. Automatic WhatsApp notifications would require a separate, opt-in WhatsApp Business Platform integration and approved business credentials.

## 5. Governance settings that must be approved before live use

The software intentionally does not invent the Church's quorum, voting threshold, spending limits or emergency authority. Before using real funds, the Committee must approve and minute:

- Quorum and voting rules for financial decisions.
- Whether an expenditure requires a simple majority, a specific quorum or unanimous approval.
- Monetary limits and when multiple quotations are mandatory.
- Emergency spending and subsequent ratification rules.
- Which bank signatories may execute payments under the bank mandate.
- Reporting and document-retention periods.

The app requires a previously recorded resolution reference to finalize a request. Members may record one vote per request. The President or Secretary records the formal outcome against an existing resolution; the app does not substitute its own voting rule for the Church's constitution.

## 6. Role model

- **All nine members:** view the shared financial, requests, task, resolution, committee and audit records; submit expenditure requests and vote once on requests.
- **Demo Member 01 (Secretary):** records resolutions, assigns approved tasks and records formal request decisions against existing resolutions.
- **Demo Member 02 (Finance):** submits opening bank balances, records income/adjustments and records payments against approved requests.
- **Demo Member 03 (Oversight):** independently verifies opening balances, income and payments.
- **Demo Member 09 (President):** governance oversight, records resolutions, assigns approved tasks, records formal decisions and can independently verify records.
- **Department owners:** update the status of tasks assigned to them.

Bank payments are still executed separately through the bank's own channel and authorized bank mandate. The portal logs and reconciles payments; it does not initiate EFTs.

## 7. Data and security notes

- All sensitive database tables have Row Level Security enabled.
- The document bucket is private and files are accessed using short-lived signed URLs.
- Finance entry verification is separate from finance entry creation.
- Payment recording is restricted to Finance and requires an approved request.
- Audit records are read-only to the frontend and written by database triggers.
- Corrections should be made through documented adjustments / resolutions rather than deleting ledger records.
- This package has not undergone an independent penetration test or formal security audit. Test using non-sensitive sample data first.


## 8. Data-location and POPIA checkpoint

The existing test project screenshot shows Central EU (Frankfurt), `eu-central-1`. Supabase's published region list currently does not list a South African region, and the project's region cannot be changed in place. Treat this project as test-only until the Church has documented its decision on cross-border hosting and confirmed an appropriate condition under POPIA section 72 and the relevant Supabase data-processing terms. A region choice alone does not establish POPIA compliance. For real records, confirm the responsible party, operator agreement, member privacy notice, access controls, retention period and incident process. If the Church requires South African data residency, choose a provider/database that offers an appropriate South African region before production; migrating later requires a new project and a data migration.

## Current limitations / next production upgrades

- No direct bank integration; statement figures are entered and independently verified.
- No automatic WhatsApp group bot or notifications.
- Member account creation and UUID linking are administrator tasks in Supabase.
- File upload size is limited by the storage bucket configuration.
- The Committee must approve its governance thresholds and resolution procedures before live financial operation.

### Related-request decision rule

A formal expenditure resolution must include the exact expenditure request reference in its `related_request_ref` field. The decision RPC checks that the resolution outcome matches the decision and that the resolution refers to that exact request. General committee resolutions may leave this field blank and can still support tasks or general matters where appropriate.

## Additional workflow notes

- Quarterly departmental reports are submitted by each member for their own assigned department. One report per department and quarter is allowed; review the text carefully before submitting.
- Resolution attachments can contain signed minutes or decision evidence. A request-specific approval/rejection must include the exact request reference in the resolution's related-request field.
- A request shows committee votes, but the system does not invent a quorum or majority rule. The Committee must follow its constitution and record the formal outcome in the resolution register.
- The most recent verified bank statement balance is treated as a reconciliation baseline. The balance calculation adds verified ledger items dated after that statement date. Transactions dated on or before the statement date are assumed to be included in the statement balance.
- An expenditure is shown as fully paid only after independent verification of the payment record(s) reaches the approved amount.
