# KISORA

International invitation-only platform connecting clients and verified professional profiles.

## Product principles
- Invitation-only registration managed by administrators.
- Adults only (18+), enforced server-side.
- Separate client and professional profile journeys.
- Identity verification status and provider references; identity documents must never be public.
- Private image sharing with access-controlled storage.
- Subscription-ready premium features.

## Stack
- Cloudflare Pages
- Supabase (Auth, PostgreSQL, Storage, Row Level Security)
- GitHub (`main`)

## Security
Never expose Supabase service-role credentials in browser code. All privileged operations must run server-side and enforce authorization.

## Status
Core application scaffold implemented: invitation-based registration, adult eligibility checks, client/professional profiles, Supabase authentication, profile editing, and an admin invitation interface. Production deployment is managed by Cloudflare Pages from the `main` branch. External identity verification and payment-provider activation remain configuration steps.