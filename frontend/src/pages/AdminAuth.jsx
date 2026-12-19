import { useState } from "react";
import Logo from "../components/Logo.jsx";
import { Field } from "../components/ui.jsx";
import { ApiError, loginAdmin } from "../api.js";

export default function AdminAuth({ onAuthed }) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  const submit = async (event) => {
    event.preventDefault();
    setBusy(true);
    setError("");
    try {
      const session = await loginAdmin(email.trim(), password);
      onAuthed(session);
      window.location.hash = "#/admin";
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Something went wrong. Please try again.");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="auth">
      <aside className="auth-side">
        <a className="brand brand-light" href="#/">
          <Logo />
          <span className="brand-name" lang="ar" dir="rtl">
            هتدورها هنورها
          </span>
        </a>
        <div className="auth-side-copy">
          <h2>Platform administration.</h2>
          <p>Approve stores, follow bookings and complaints, and set the commission rate.</p>
        </div>
      </aside>

      <main className="auth-main">
        <form className="auth-card" onSubmit={submit} noValidate>
          <h1>Admin log in</h1>
          <p className="auth-sub">Administrator accounts are created from inside the admin area.</p>

          {error ? (
            <div className="banner" role="alert">
              {error}
            </div>
          ) : null}

          <Field id="email" label="Email">
            <input id="email" type="email" value={email} onChange={(event) => setEmail(event.target.value)} autoComplete="email" required />
          </Field>

          <Field id="password" label="Password">
            <input
              id="password"
              type="password"
              value={password}
              onChange={(event) => setPassword(event.target.value)}
              autoComplete="current-password"
              required
            />
          </Field>

          <button className="btn btn-solid btn-lg btn-block" type="submit" disabled={busy}>
            {busy ? "Please wait..." : "Log in"}
          </button>
        </form>
      </main>
    </div>
  );
}
