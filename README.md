# هتدورها هنورها — Car Service Booking Platform

A car-maintenance marketplace that connects **car owners** with **maintenance workshops**, run by **platform admins**.
Built as the project of our **Database Systems** course: one SQL Server database, an ASP.NET Core API and a React website.

> Customers find a workshop near them, see the route on a map, book a free hour, chat with the workshop and rate the job.
> Workshop owners run their services, branches, opening hours and bookings. Admins approve workshops, follow bookings and complaints, and set the platform commission.

---

## Contents
- [Features](#features)
- [Tech stack](#tech-stack)
- [How it fits together](#how-it-fits-together)
- [Project structure](#project-structure)
- [Run it on your computer](#run-it-on-your-computer)
- [Test accounts](#test-accounts)
- [How the main processes work](#how-the-main-processes-work)
- [API overview](#api-overview)
- [Database](#database)
- [Notes](#notes)
- [Team](#team)

---

## Features

### Customer (car owner)
- Register / log in, optional profile photo, **My profile** page
- **Find a workshop**: search by workshop or service name, filters on the left (store type, city, service price range, minimum rating), sort by top rated / lowest price / name / **nearest first**
- **List or Map view** of workshops (Google Maps pins)
- **Store page**: photo, info, phone, address, services with prices, branches with photos
- **Route on the map** from the customer's location to the nearest branch, with distance and driving time, plus *Open in Google Maps*
- **Booking**: choose car, branch, day (next 14 days) and a free hour
- **My cars**: add, edit, remove
- **My bookings**: status, cancel (Pending / Accepted), directions, **rate the workshop** (1–5 stars + comment) after the job is completed
- **Messages**: start a chat only from a store page (*Message* button)
- **Notifications** bell (live)

### Workshop owner
- Register the store (optional store photo) → waits for admin approval
- **Overview**: today's numbers (waiting, today, in progress, done this month, revenue, rating) and today's bookings
- **Services**: add / edit / remove (name, price, minutes, type, description)
- **Centers (branches)**: add / edit / close, **pin the branch on the map**, branch photo
- **Availability**: a 24-hour grid per day. Hours are **open by default 9 AM – 10 PM**; click to close an hour or open a night hour
- **Bookings**: Accept / Reject (with reason) → Start work → Finish
- **Reviews**: average, stars breakdown and every comment
- **Messages**: reply to customers, **AI reply suggestions**, optional **AI auto-reply**
- Notifications for new bookings, reviews, messages and approval

### Admin
- Dashboard (bookings, revenue, commission, stores, customers)
- **Stores**: approve / reject / suspend / reactivate
- **Customers**, **Bookings**, **Complaints** (open → in review → resolved)
- **Commission**: set the platform rate (super admin), history and reports
- **Administrators**: super admin creates admins and turns accounts on/off
- Admin sign-in is not linked from the home page (`#/admin/login`)

---

## Tech stack

| Part | Technology |
|---|---|
| Database | **SQL Server** (Express), T-SQL tables, procedures, views, triggers |
| Backend | **ASP.NET Core (.NET 10)** Web API, **Dapper**, **SignalR** (chat + notifications), **JWT** auth, **BCrypt** passwords |
| Frontend | **React 18** + **Vite**, plain CSS |
| Maps | **Google Maps JavaScript API** + **Routes API** (route, distance, time) |
| AI | **OpenRouter** (chat reply suggestions and auto-reply) |

---

## How it fits together

```
 React website (localhost:5173)
        │  HTTPS + JWT            ▲ live updates (SignalR: /hubs/chat, /hubs/notifications)
        ▼                         │
 ASP.NET Core API (localhost:7277 / 5277)
        │  Dapper (stored procedures + SQL)
        ▼
 SQL Server database: carsserivcedb
```

- Every user signs in and gets a **JWT** with their role (`Customer`, `Provider`, `Admin`).
- **Policies** decide who can call what (e.g. only an *approved* store can manage bookings).
- Many rules live in the database: procedures return `success` / `reason`, and **triggers** write notifications (new booking, status change, approval, complaint, new message).
- A background worker reads new notifications every 2 seconds and pushes them to the right user over SignalR.
- Pictures (profile, store, branch) are stored **in the database** (table `Photo`), resized in the browser before upload.

---

## Project structure

```
cars-service-app/
├── backend/
│   ├── api/
│   │   ├── run-api.bat              ← start the API
│   │   ├── set-ai-key.bat           ← change the OpenRouter key
│   │   └── CarsService.Api/
│   │       ├── Admin/               admin endpoints
│   │       ├── Auth/                login, JWT, roles, policies, store sign-up
│   │       ├── Browse/              store list & page, opening hours, map, photos, reviews
│   │       ├── Chat/  Ai/           chat + AI replies
│   │       ├── Customer/            cars, bookings
│   │       ├── Provider/            store owner endpoints
│   │       ├── Notifications/       bell + live push
│   │       └── Program.cs
│   └── sql/
│       ├── DATABASE.sql             ← THE database file (builds everything)
│       └── old/                     old files, not used
└── frontend/
    ├── run-frontend.bat             ← start the website
    ├── set-maps-key.bat             ← save your Google Maps key
    └── src/
        ├── pages/customer | store | admin
        ├── components/              layout, map, photo picker, stars ...
        ├── lib/                     maps.js, photos.js
        └── *Api.js                  calls to the API
```

---

## Run it on your computer

### 1. Install (once)
- **SQL Server Express** + **SQL Server Management Studio (SSMS)**
- **.NET 10 SDK**
- **Node.js** (LTS)

### 2. Create the database (once, or when DATABASE.sql changes)
1. Open `backend/sql/DATABASE.sql` in SSMS.
2. Press **Execute (F5)**.

> ⚠️ It **deletes** the database `carsserivcedb` if it exists and builds it again with the test data.

The API connects with `Server=localhost` (see `appsettings.json`). If your SQL Server is a named instance, set your own connection string **on your computer only**:
```
cd backend/api/CarsService.Api
dotnet user-secrets set "ConnectionStrings:carservicedb" "Server=localhost\SQLEXPRESS;Database=carsserivcedb;Trusted_Connection=True;TrustServerCertificate=True;"
```

### 3. Start the API
Double-click **`backend/api/run-api.bat`**.
- First time: it asks for an **OpenRouter API key** (for the AI chat; press Enter to skip) and Windows may ask to trust the local **HTTPS certificate** → *Yes*.
- Wait for `Now listening on: https://localhost:7277`.

### 4. (Optional) Google Maps key
Double-click **`frontend/set-maps-key.bat`** and paste your key. It is saved in `frontend/.env.local`, which is **not** uploaded to GitHub.
A free **Maps Demo Key** (no credit card) is enough: <https://mapsplatform.google.com/maps-demo-key/>.
Without a key the site still works; the map shows a short note and the *Open in Google Maps* buttons still work.

### 5. Start the website
Double-click **`frontend/run-frontend.bat`** (the first time it runs `npm install`).
Open **<http://localhost:5173>**.

Keep both windows open while you work; close them to stop.

---

## Test accounts

| Role | Email | Password |
|---|---|---|
| Super admin | `hossam.admin@carapp.com` | `Admin@12345` |
| Admin | `dina.admin@carapp.com` | `Admin@12345` |

- **Customers**: create one from *Create account* on the home page.
- **Store owners**: create one from *Register your store*, then approve it as an admin (*Stores → Approve*).
- Admins sign in at `http://localhost:5173/#/admin/login`.
- Sign-in is **per browser tab**, so you can test a customer, a store and an admin side by side in three tabs.

These are development accounts with test passwords only.

---

## How the main processes work

### Store sign-up and approval
1. A store owner registers → status **Pending**; every admin gets a notification.
2. While pending, the store is hidden from customers and cannot manage bookings.
3. An admin **approves** (or rejects with a reason) → the owner gets a notification and the store appears in *Find a workshop*.
4. An admin can **suspend** an approved store; it disappears until it is reactivated.

### Opening hours
- Every day is **open 9 AM – 10 PM by default** (the last booking starts at 9 PM).
- The owner clicks an hour to **close** it (or to **open** a night hour). This is saved as a row in `Service_Availability` with `is_active = 0 / 1`.
- Booked hours and past hours cannot be changed.

### Booking
1. The customer picks a service on a store page, then a car, a branch, a day and a **free hour** (open, not booked, not passed).
2. The booking is created as **Pending** with the price and the platform **commission** of that moment → the store gets a notification.
3. The store **Accepts** (or **Rejects** with a reason) → **Start work** → **Finish** (Completed). The customer is notified at every step.
4. The customer can **cancel** while the booking is Pending or Accepted; the hour becomes free again.

### Reviews
- After a booking is **Completed**, the customer can rate it **once** (1–5 stars + optional comment, Arabic supported).
- The store gets a notification; the rating shows on the store card, the store page and the store's *Reviews* page.

### Chat and AI
- Only a **customer** can start a chat, from the store page (*Message*). The store replies.
- The store can ask for **3 AI reply suggestions**, or turn on **AI auto-reply** (the AI answers using the store's services and prices).
- Messages arrive live (SignalR) and create notifications.

### Map
- Each branch has `latitude` / `longitude` (set by the owner by clicking on the map in *Centers*).
- The customer's location is asked **only when they press a button** and is **never sent to the server**; distance and route are computed in the browser (Google Routes API).

### Commission
- The platform rate is stored with its start date (`Commission_Rate`); each booking keeps the rate of the moment it was made, so changing the rate never changes old bookings.

---

## API overview

| Area | Main routes |
|---|---|
| Auth | `POST /api/auth/customer/register`, `POST /api/auth/customer/login`, `POST /api/auth/provider/register`, `POST /api/auth/provider/login`, `POST /api/auth/admin/login` |
| Customer | `/api/customer/vehicles`, `/api/customer/bookings`, `/api/customer/browse/providers`, `/api/customer/browse/providers/{id}`, `/api/customer/browse/providers/{id}/slots`, `/api/customer/browse/bookings/{id}/review` |
| Store owner | `/api/provider/dashboard`, `/api/provider/services`, `/api/provider/centers`, `/api/provider/hours`, `/api/provider/bookings/{id}/accept\|reject\|start\|complete`, `/api/provider/reviews` |
| Admin | `/api/admin/dashboard`, `/api/admin/providers`, `/api/admin/customers`, `/api/admin/bookings`, `/api/admin/complaints`, `/api/admin/commission/rate`, `/api/admin/commission/report`, `/api/admin/admins` |
| Chat | `/api/chat/conversations`, `/api/chat/conversations/{id}/messages`, hub `/hubs/chat` |
| Notifications | `GET /api/notifications`, `GET /api/notifications/unread-count`, `PUT /api/notifications/{id}/read`, hub `/hubs/notifications` |
| Photos | `GET /api/photos/{customer\|store\|center}/{id}`, `PUT/DELETE /api/photos/me`, `PUT/DELETE /api/photos/center/{id}` |

---

## Database

`backend/sql/DATABASE.sql` is the **only** database file. It contains, in order:
1. **Tables** (customers, vehicles, stores, categories, centers + locations, services, availability, bookings, appointments, reviews, complaints, chat, notifications, admins, commission, photos …)
2. **Store owner** procedures (`usp_StoreOwner_…`)
3. **Admin** functions, procedures, views (dashboard, revenue, stats) and **triggers** (notifications, commission)
4. **Chat** procedures and the new-message trigger
5. Read-only procedures used by the customer pages
6. A final check of the row counts

Team rule: any database change is made **in this file** and pushed to GitHub, so everyone rebuilds the same database.

---

## Notes
- Secrets never go to GitHub: the AI key and JWT key are in `dotnet user-secrets`; the Maps key is in `frontend/.env.local`.
- Passwords are hashed with **BCrypt**; store-owner login locks for 15 minutes after 5 wrong tries.
- Pictures are checked on the server (JPG / PNG / WEBP only, max 2 MB).

---

## Team
Database Systems course project, built by a team of four:

| Part | Team members |
|---|---|
| **Admin** area, **store owner (provider)** side and the **GUI** (website screens) | **Hady Ahmed** & **Aser Ibrahim** |
| **Customer** side: sign-up / login, cars, **bookings** and everything around them | **Abdelrahman** & **Omar** |
| **Messages (chat)** and the **AI** (reply suggestions and auto-reply) | **Hady Ahmed** |

Supervised by **Dr. Yousry** and **Eng. Kholoud**.
