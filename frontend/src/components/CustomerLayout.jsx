import { useEffect, useRef, useState } from "react";
import Logo from "./Logo.jsx";
import Bell from "./Bell.jsx";
import { clearSession } from "../api.js";
import { disconnectChat } from "../chatApi.js";
import { disconnectNotifications } from "../notificationsApi.js";
import { getMyPhoto, photoUrl } from "../lib/photos.js";

// The customer's frame: a navbar on top on every page.
// Dashboard pages (bookings, cars, messages, notifications) also get a small menu on the left.
// top bar: only Workshops (the dashboard pages are in the green menu and the profile menu)
const TOP_LINKS = [{ href: "#/customer", label: "Workshops" }];

export const DASHBOARD_LINKS = [
  { href: "#/customer/profile", label: "My profile" },
  { href: "#/customer/bookings", label: "My bookings" },
  { href: "#/customer/vehicles", label: "My cars" },
  { href: "#/customer/chat", label: "Messages" },
  { href: "#/customer/notifications", label: "Notifications" },
];

function initials(name) {
  return (
    String(name || "?")
      .split(/[\s@._-]+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((word) => word[0])
      .join("")
      .toUpperCase() || "?"
  );
}

export default function CustomerLayout({ session, current, dashboard, onSignOut, children }) {
  const user = session?.user || {};
  const name = user.name || user.email || "My account";
  const [menuOpen, setMenuOpen] = useState(false);
  const menuRef = useRef(null);
  const [photo, setPhoto] = useState(null);

  // my profile photo (refreshes after a change on the My profile page)
  useEffect(() => {
    let alive = true;
    const load = () =>
      getMyPhoto()
        .then((p) => alive && setPhoto(p?.hasPhoto ? photoUrl(p.kind, p.id, p.version) : null))
        .catch(() => alive && setPhoto(null));
    load();
    window.addEventListener("photo-changed", load);
    return () => {
      alive = false;
      window.removeEventListener("photo-changed", load);
    };
  }, []);

  // close the profile menu on outside click, Escape, or page change
  useEffect(() => {
    if (!menuOpen) return undefined;
    const onClick = (event) => {
      if (menuRef.current && !menuRef.current.contains(event.target)) setMenuOpen(false);
    };
    const onKey = (event) => {
      if (event.key === "Escape") setMenuOpen(false);
    };
    document.addEventListener("mousedown", onClick);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onClick);
      document.removeEventListener("keydown", onKey);
    };
  }, [menuOpen]);

  useEffect(() => setMenuOpen(false), [current]);

  const signOut = async () => {
    clearSession();
    await disconnectChat().catch(() => undefined);
    await disconnectNotifications().catch(() => undefined);
    if (onSignOut) onSignOut();
    else window.location.hash = "/";
  };

  const isOn = (href) => (href === "#/customer" ? current === "#/customer" : current === href);

  return (
    <div className="c-app">
      <header className="c-nav">
        <div className="c-nav-inner">
          <a className="brand c-nav-brand" href="#/customer">
            <Logo />
            <span className="brand-name" lang="ar" dir="rtl">
              هتدورها هنورها
            </span>
          </a>

          <nav className="c-nav-links" aria-label="Main">
            {TOP_LINKS.map((link) => (
              <a key={link.href} href={link.href} className={isOn(link.href) ? "is-active" : ""} aria-current={isOn(link.href) ? "page" : undefined}>
                {link.label}
              </a>
            ))}
          </nav>

          <div className="c-nav-right">
            <Bell href="#/customer/notifications" />
            <div className="c-profile" ref={menuRef}>
              <button
                type="button"
                className="c-avatar"
                aria-haspopup="menu"
                aria-expanded={menuOpen}
                aria-label={`Account menu for ${name}`}
                onClick={() => setMenuOpen((open) => !open)}
              >
                {photo ? <img src={photo} alt="" className="c-avatar-img" /> : initials(user.name || user.email)}
              </button>
              {menuOpen ? (
                <div className="c-menu" role="menu">
                  <div className="c-menu-head">
                    <strong>{user.name || "Customer"}</strong>
                    {user.email ? <span className="muted">{user.email}</span> : null}
                  </div>
                  <p className="c-menu-label">Dashboard</p>
                  {DASHBOARD_LINKS.map((link) => (
                    <a key={link.href} role="menuitem" href={link.href}>
                      {link.label}
                    </a>
                  ))}
                  <button type="button" role="menuitem" className="c-menu-out" onClick={signOut}>
                    Sign out
                  </button>
                </div>
              ) : null}
            </div>
          </div>
        </div>
      </header>

      {dashboard ? (
        <div className="c-dash">
          <aside className="c-dash-side" aria-label="Dashboard">
            <p className="c-dash-title">My dashboard</p>
            <nav className="c-dash-links">
              {DASHBOARD_LINKS.map((link) => (
                <a key={link.href} href={link.href} className={current === link.href ? "is-active" : ""} aria-current={current === link.href ? "page" : undefined}>
                  {link.label}
                </a>
              ))}
            </nav>
            <button type="button" className="btn btn-ghost btn-sm c-dash-out" onClick={signOut}>
              Sign out
            </button>
          </aside>
          <main className="c-dash-main">{children}</main>
        </div>
      ) : (
        <main className="c-page">{children}</main>
      )}
    </div>
  );
}
