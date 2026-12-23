# Go-live checklist — v1.3.1 TEST package

**Test package:** database seed records are generic demo identities. Keep real committee names, phone numbers, email addresses, bank balances and financial documents out of the project until the Church approves the Frankfurt hosting/data-transfer arrangement under POPIA section 72.

# Go-live checklist

## Governance approval
- [ ] Committee approves the policy, quorum, voting threshold and expenditure limits.
- [ ] Committee approves emergency spending and retrospective ratification process.
- [ ] Bank mandate and signatories are confirmed separately with the bank.

## Backend and members
- [ ] Supabase project created in Church-controlled account.
- [ ] `supabase/schema.sql` run successfully.
- [ ] Public sign-ups disabled.
- [ ] Nine real email accounts collected and individually invited.
- [ ] Each Auth user UUID linked to the correct committee member.
- [ ] Role mappings checked (Secretary, Finance, Oversight, President).
- [ ] Private document bucket confirmed.

## App deployment
- [ ] `.env` populated with project URL and public anon/publishable key.
- [ ] `npm run build` succeeds.
- [ ] Frontend deployed to Church-controlled host.
- [ ] Authentication redirect / site URL configured.
- [ ] WhatsApp link tested with the committee group.

## Acceptance testing using fake data
- [ ] Ordinary committee user can view all shared records.
- [ ] Ordinary committee user cannot record bank income or payments.
- [ ] Member cannot finalize a request without a matching resolution.
- [ ] Finance can submit income but cannot verify it.
- [ ] Oversight can verify but cannot create finance records.
- [ ] Finance cannot pay an unapproved request.
- [ ] Task assignment requires a real resolution reference.
- [ ] Only task owner, Secretary or President can update task progress.
- [ ] Audit entries appear for finance, task, request and resolution changes.
- [ ] Attachments are private and can only be opened by authenticated members.

## Launch
- [ ] Sample/test data removed using controlled administrative procedures before production use.
- [ ] First opening bank balance reconciled to a bank statement and independently verified.
- [ ] All members receive individual logins and a short user orientation.
- [ ] Confirm request-specific resolutions contain the exact related expenditure request reference.
- [ ] Test that the person who submitted or owns an expenditure request cannot finalize its formal decision.
- [ ] Test independent verification: a person cannot verify a financial record they entered.
- [ ] Test that a request is marked fully Paid only after its payment records are independently verified.
- [ ] Test quarterly report submission and confirm one report per department per quarter.
