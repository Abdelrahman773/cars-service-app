import { useEffect, useState } from "react";
import Landing from "./pages/Landing.jsx";
import CustomerAuth from "./pages/CustomerAuth.jsx";
import StoreAuth from "./pages/StoreAuth.jsx";
import AdminAuth from "./pages/AdminAuth.jsx";
import Shell from "./components/Shell.jsx";
import CustomerLayout from "./components/CustomerLayout.jsx";
import FindWorkshop from "./pages/customer/FindWorkshop.jsx";
import StorePage from "./pages/customer/StorePage.jsx";
import CustomerProfile from "./pages/customer/Profile.jsx";
import Vehicles from "./pages/customer/Vehicles.jsx";
import CustomerBookings from "./pages/customer/Bookings.jsx";
import StoreOverview from "./pages/store/Overview.jsx";
import Services from "./pages/store/Services.jsx";
import Centers from "./pages/store/Centers.jsx";
import Availability from "./pages/store/Availability.jsx";
import StoreBookings from "./pages/store/Bookings.jsx";
import StoreReviews from "./pages/store/Reviews.jsx";
import AdminOverview from "./pages/admin/Overview.jsx";
import Providers from "./pages/admin/Providers.jsx";
import Customers from "./pages/admin/Customers.jsx";
import AdminBookings from "./pages/admin/Bookings.jsx";
import Complaints from "./pages/admin/Complaints.jsx";
import Commission from "./pages/admin/Commission.jsx";
import Admins from "./pages/admin/Admins.jsx";
import ChatPage from "./pages/ChatPage.jsx";
import NotificationsPage from "./pages/NotificationsPage.jsx";
import { getSession } from "./api.js";

const LINKS = {
  Customer: [
    { href: "#/customer", label: "Find a workshop" },
    { href: "#/customer/vehicles", label: "My cars" },
    { href: "#/customer/bookings", label: "Bookings" },
    { href: "#/customer/chat", label: "Messages" },
    { href: "#/customer/notifications", label: "Notifications" },
  ],
  Provider: [
    { href: "#/store", label: "Overview" },
    { href: "#/store/services", label: "Services" },
    { href: "#/store/centers", label: "Centers" },
    { href: "#/store/availability", label: "Availability" },
    { href: "#/store/bookings", label: "Bookings" },
    { href: "#/store/reviews", label: "Reviews" },
    { href: "#/store/chat", label: "Messages" },
    { href: "#/store/notifications", label: "Notifications" },
  ],
  Admin: [
    { href: "#/admin", label: "Dashboard" },
    { href: "#/admin/providers", label: "Stores" },
    { href: "#/admin/customers", label: "Customers" },
    { href: "#/admin/bookings", label: "Bookings" },
    { href: "#/admin/complaints", label: "Complaints" },
    { href: "#/admin/commission", label: "Commission" },
    { href: "#/admin/admins", label: "Administrators" },
    { href: "#/admin/notifications", label: "Notifications" },
  ],
};

const PAGES = {
  "/customer": FindWorkshop,
  "/customer/vehicles": Vehicles,
  "/customer/profile": CustomerProfile,
  "/customer/bookings": CustomerBookings,
  "/customer/chat": ChatPage,
  "/customer/notifications": NotificationsPage,
  "/store": StoreOverview,
  "/store/services": Services,
  "/store/centers": Centers,
  "/store/availability": Availability,
  "/store/bookings": StoreBookings,
  "/store/reviews": StoreReviews,
  "/store/chat": ChatPage,
  "/store/notifications": NotificationsPage,
  "/admin": AdminOverview,
  "/admin/providers": Providers,
  "/admin/customers": Customers,
  "/admin/bookings": AdminBookings,
  "/admin/complaints": Complaints,
  "/admin/commission": Commission,
  "/admin/admins": Admins,
  "/admin/notifications": NotificationsPage,
};

const LOGIN_ROUTE = { Customer: "#/login", Provider: "#/store/login", Admin: "#/admin/login" };

function useRoute() {
  const read = () => {
    const raw = window.location.hash.replace(/^#/, "") || "/";
    const path = raw.split("?")[0];
    return path.replace(/\/+$/, "") || "/";
  };
  const [route, setRoute] = useState(read);
  useEffect(() => {
    const onChange = () => {
      setRoute(read());
      window.scrollTo(0, 0);
    };
    window.addEventListener("hashchange", onChange);
    return () => window.removeEventListener("hashchange", onChange);
  }, []);
  return route;
}

function Gate({ role }) {
  const target = LOGIN_ROUTE[role];
  return (
    <div className="auth">
      <aside className="auth-side">
        <span className="brand brand-light">
          <span className="brand-name" lang="ar" dir="rtl">
            هتدورها هنورها
          </span>
        </span>
        <div className="auth-side-copy">
          <h2>Sign in to continue.</h2>
          <p>This area belongs to {role === "Provider" ? "a store owner" : role === "Admin" ? "an admin" : "a customer"} account.</p>
        </div>
      </aside>
      <main className="auth-main">
        <div className="auth-card">
          <h1>Not signed in</h1>
          <p className="auth-sub">Use the sign-in page for this area.</p>
          <a className="btn btn-solid btn-lg btn-block" href={target}>
            Go to sign in
          </a>
        </div>
      </main>
    </div>
  );
}

export default function App() {
  const route = useRoute();
  const [session, setSession] = useState(getSession);

  const signedOut = () => {
    setSession(null);
    window.location.hash = "/";
  };

  if (route === "/" || route === "") return <Landing session={session} />;
  if (route === "/login" || route === "/register")
    return <CustomerAuth mode={route === "/register" ? "register" : "login"} onAuthed={setSession} />;
  if (route === "/store/login" || route === "/store/register")
    return <StoreAuth mode={route === "/store/register" ? "register" : "login"} onAuthed={setSession} />;
  if (route === "/admin/login") return <AdminAuth onAuthed={setSession} />;

  // a store page for customers: #/customer/shop/{providerId}
  const shop = route.match(/^\/customer\/shop\/(\d+)$/);
  const Page = shop ? StorePage : PAGES[route];
  if (!Page) return <Landing session={session} />;

  const role = route.startsWith("/store") ? "Provider" : route.startsWith("/admin") ? "Admin" : "Customer";
  if (!session || session.role !== role) return <Gate role={role} />;

  if (role === "Customer") {
    // workshops + store page: navbar only; everything else is the dashboard (navbar + left menu)
    const dashboard = !shop && route !== "/customer";
    const query = new URLSearchParams(window.location.hash.split("?")[1] || "");
    return (
      <CustomerLayout session={session} current={shop ? "#/customer" : `#${route}`} dashboard={dashboard} onSignOut={signedOut}>
        <Page
          key={`${route}?${query.get("store") || ""}`}
          session={session}
          shopId={shop ? Number(shop[1]) : undefined}
          openStoreId={route === "/customer/chat" && Number(query.get("store")) > 0 ? Number(query.get("store")) : undefined}
        />
      </CustomerLayout>
    );
  }

  return (
    <Shell session={session} links={LINKS[role]} current={`#${route}`} onSignOut={signedOut}>
      <Page session={session} />
    </Shell>
  );
}
