# هتدورها هنورها – car service UI (React + Vite)

```bash
npm install
cp .env.example .env     # backend URL, default https://localhost:7277
npm run dev              # http://localhost:5173
```

Routes (hash based): `#/` landing, `#/login`, `#/register`.

## Backend notes (.NET)
- Enable CORS for `http://localhost:5173` (`AllowAnyHeader`, `AllowAnyMethod`).
- Open https://localhost:7277 once in the browser and trust the dev certificate,
  or `fetch` will fail with a network error.
- Expected endpoints are documented in `src/api.js`. Register sends the customer and their first vehicle together;
  create both rows in one transaction (`Vehicle.customer_id` is required).
- The `Customer` table has no password column. Add e.g. `password_hash VARCHAR(255) NOT NULL`
  (or use ASP.NET Identity) so login can work.
