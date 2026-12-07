# ChiChat

ChiChat is a web-first social platform concept for connecting people, sharing posts, messaging, and building communities.

## Current starter features
- Responsive social-feed interface
- Light and dark theme toggle
- Local demo post composer and likes
- Explore, communities, messages, notifications, wallet, bookmarks, profile and settings views
- Custom ChiChat mark SVG placeholder

## Run locally
1. Install Node.js 20 or newer.
2. Run `npm install`.
3. Run `npm run dev`.
4. Open http://localhost:3000.

## Important
This is an early frontend prototype. Authentication, database persistence, real-time messaging, uploads, follows, community membership, moderation, and payment/wallet functionality still need secure backend implementation. Do not accept or store real payment details in this prototype.

## Stack
- Next.js App Router
- React and TypeScript
- Lucide icons


## Supabase setup
1. Create a Supabase project.
2. In Project Settings / API (or the Connect panel), copy the Project URL and publishable key.
3. Copy `.env.example` to `.env.local` and fill in `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`.
4. In Authentication > URL Configuration, set the Site URL to your local or deployed app URL and add `http://localhost:3000/auth/callback` plus your production callback URL to Redirect URLs.
5. In SQL Editor, run the complete script in `supabase/schema.sql`.
6. In Authentication > Providers, enable Email. Configure SMTP before public launch if you need reliable confirmation emails.
7. Run `npm install` and `npm run dev`.

## Implemented backend foundation
- Supabase browser and server clients with cookie session refresh.
- Email/password sign-up and sign-in pages.
- Email confirmation callback.
- SQL tables and Row Level Security policies for profiles, posts, follows, likes, comments, communities, memberships, conversations, messages, notifications and wallet ledger records.
- Storage buckets and starter upload policies.

## Not yet production-ready
The current home feed still contains demo content and local-only interactions. The schema is the backend foundation, not a complete finished product. Follow-up implementation is required for persistent feed queries, profile editing, post CRUD and media upload, follow/like/comment actions, secure conversation creation and realtime subscriptions, community moderation, notifications, reporting/blocking, admin tooling, and end-to-end tests.

**Payments:** wallet tables are ledger scaffolding only. Do not credit balances from the browser. Real deposits and transfers require a supported payment provider, server-side signed webhook verification, idempotency, reconciliation, fraud controls, identity checks and local regulatory review. Never expose a Supabase service-role key in browser code.
