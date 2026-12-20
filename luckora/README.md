# Luckora: personalised digital surprise gifts

React + Vite frontend, Supabase (database, admin login, photo storage). Payments are manual by UPI over Instagram. The `backend/` Spring Boot folder (Razorpay) is **not used for now**; keep it for when you want online payments.

## How an order works
1. Customer fills the form on the website and gets an order code.
2. Customer messages you on Instagram with the code and photos.
3. You collect payment by UPI and check it in your UPI app.
4. In `/admin`, open the order, set Payment to Paid, add photos, edit the message and Publish.
5. Send the `/gift/<link>` to the customer in the chat.

## Setup
The Supabase project `luckora` is already created, the schema is applied and the `luckora-uploads` bucket exists. `frontend/.env` already has the Supabase URL and anon key. Remaining: create the admin user (step 3), set your Instagram username in `frontend/public/config.js`, run, deploy. Never commit `.env` to GitHub.
1. Create a Supabase project. In SQL Editor run `supabase/schema.sql`.
2. Storage: create a **public** bucket named `luckora-uploads`.
3. Authentication: create your admin user, then set its `app_metadata` to `{ "role": "admin" }` (Supabase dashboard or service-role API). Never put the service-role key in the browser.
4. `cd frontend && cp .env.example .env`, fill the Supabase URL and anon keyand your Instagram handle. `npm install && npm run dev`.
5. Deploy `frontend` to Netlify or Vercel (build `npm run build`, publish `dist`). `public/_redirects` already handles page refresh on `/gift/...`. Add the same env variables there.

## Before launch
- Read and edit the Privacy, Terms and Refund text in `src/App.jsx` (`legal` object).
- Test `/admin` with a non-admin account, and try opening a gift link that is not published.
- Not built yet: email alerts for new orders, interactive gift templates (all templates currently show the same page).
