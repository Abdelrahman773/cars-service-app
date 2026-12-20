import Logo from "./Logo.jsx";
import Bell from "./Bell.jsx";
import { clearSession } from "../api.js";
import { disconnectChat } from "../chatApi.js";
import { disconnectNotifications } from "../notificationsApi.js";
import { useEffect, useState } from "react";
import Avatar from "./Avatar.jsx";
import { getMyPhoto, photoUrl } from "../lib/photos.js";

const ROLE_LABEL = { Customer: "Customer", Provider: "Store owner", Admin: "Admin" };

export default function Shell({ session, links, current, children, onSignOut }) {
  const role = session?.role;
  const user = session?.user || {};
  const [photo, setPhoto] = useState(null);

  // the store photo next to the store name (store owners only)
  useEffect(() => {
    if (role !== "Provider") return undefined;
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
  }, [role]);

  const signOut = async () => {
    clearSession();
    await disconnectChat().catch(() => undefined);
    await disconnectNotifications().catch(() => undefined);
    if (onSignOut) onSignOut();
    else window.location.hash = "/";
  };

  return (
    <div className="app">
      <aside className="side">
        <a className="brand brand-light side-brand" href="#/">
          <Logo />
          <span className="brand-name" lang="ar" dir="rtl">
            هتدورها هنورها
          </span>
        </a>
        <p className="side-role">{ROLE_LABEL[role] || role}</p>
        <nav className="side-nav" aria-label="Sections">
          {links.map((link) => (
            <a key={link.href} href={link.href} className={link.href === current ? "is-active" : ""} aria-current={link.href === current ? "page" : undefined}>
              {link.label}
            </a>
          ))}
        </nav>
        <div className="side-foot">
          <p className="side-user">
            {role === "Provider" ? <Avatar src={photo} name={user.name || user.email} size={34} shape="square" /> : null}
            <span>{user.name || user.email || "Signed in"}</span>
          </p>
          <button type="button" className="btn btn-ghost btn-sm side-signout" onClick={signOut}>
            Sign out
          </button>
        </div>
      </aside>
      <div className="app-main">
        <header className="topbar">
          <span className="topbar-title">{links.find((link) => link.href === current)?.label || "Dashboard"}</span>
          <div className="topbar-actions">
            <Bell href={`#/${role === "Provider" ? "store" : role === "Admin" ? "admin" : "customer"}/notifications`} />
          </div>
        </header>
        <main className="app-body">{children}</main>
      </div>
    </div>
  );
}
