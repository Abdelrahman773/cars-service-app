import { useState } from "react";
import Logo from "../components/Logo.jsx";
import { Field } from "../components/ui.jsx";
import { ApiError, loginCustomer, registerCustomer } from "../api.js";
import PhotoPicker from "../components/PhotoPicker.jsx";
import { uploadMyPhoto } from "../lib/photos.js";

const ADMIN_DOOR = "####";

const EMPTY = { name: "", email: "", phone: "", password: "", confirm: "" };

export default function CustomerAuth({ mode, onAuthed }) {
  const isRegister = mode === "register";
  const [values, setValues] = useState(EMPTY);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [show, setShow] = useState(false);

  const set = (field) => (event) => {
    setValues((current) => ({ ...current, [field]: event.target.value }));
    setError("");
  };

  const [photo, setPhoto] = useState(null); // optional picture chosen while registering

  const submit = async (event) => {
    event.preventDefault();
    // Hidden door to the admin sign-in: "####" in both the email and the password fields.
    // The admin page is not linked anywhere for normal users; it still needs a real admin account.
    if (!isRegister && values.email.trim() === ADMIN_DOOR && values.password === ADMIN_DOOR) {
      window.location.hash = "#/admin/login";
      return;
    }
    if (isRegister && values.password !== values.confirm) {
      setError("Passwords do not match.");
      return;
    }
    setBusy(true);
    setError("");
    try {
      const session = isRegister
        ? await registerCustomer({
            name: values.name.trim(),
            email: values.email.trim(),
            phone: values.phone.trim(),
            password: values.password,
          })
        : await loginCustomer(values.email.trim(), values.password);
      if (isRegister && photo) {
        // the account exists now; the picture is optional, so a failed upload does not stop the sign-up
        await uploadMyPhoto(photo).catch(() => undefined);
      }
      onAuthed(session);
      window.location.hash = "#/customer";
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
          <h2>{isRegister ? "Create your customer account." : "Welcome back."}</h2>
          <p>{isRegister ? "One account for your cars and every workshop you use." : "Your cars, bookings and messages are waiting."}</p>
        </div>
      </aside>

      <main className="auth-main">
        <form className="auth-card" onSubmit={submit} noValidate>
          <h1>{isRegister ? "Create account" : "Customer log in"}</h1>
          <p className="auth-sub">
            {isRegister ? "Already registered? " : "New here? "}
            <a href={isRegister ? "#/login" : "#/register"}>{isRegister ? "Log in" : "Create an account"}</a>
          </p>
          <p className="auth-sub">
            Store owner? <a href={isRegister ? "#/store/register" : "#/store/login"}>Use the store sign in</a>
          </p>

          {error ? (
            <div className="banner" role="alert">
              {error}
            </div>
          ) : null}

          {isRegister ? (
            <Field id="name" label="Full name">
              <input id="name" value={values.name} onChange={set("name")} autoComplete="name" maxLength={100} required />
            </Field>
          ) : null}

          <Field id="email" label="Email">
            <input id="email" type="email" value={values.email} onChange={set("email")} autoComplete="email" maxLength={150} required />
          </Field>

          {isRegister ? (
            <Field id="phone" label="Phone number">
              <input id="phone" type="tel" value={values.phone} onChange={set("phone")} autoComplete="tel" maxLength={20} required />
            </Field>
          ) : null}

          <Field id="password" label="Password" hint={isRegister ? "At least 8 characters." : undefined}>
            <div className="pw-wrap">
              <input
                id="password"
                type={show ? "text" : "password"}
                value={values.password}
                onChange={set("password")}
                autoComplete={isRegister ? "new-password" : "current-password"}
                minLength={isRegister ? 8 : undefined}
                required
              />
              <button type="button" className="pw-toggle" onClick={() => setShow((value) => !value)} aria-pressed={show}>
                {show ? "Hide" : "Show"}
              </button>
            </div>
          </Field>

          {isRegister ? (
            <Field id="confirm" label="Confirm password">
              <input id="confirm" type={show ? "text" : "password"} value={values.confirm} onChange={set("confirm")} autoComplete="new-password" required />
            </Field>
          ) : null}

          {isRegister ? (
            <div className="field">
              <PhotoPicker name={values.name || values.email} label="Profile photo (optional)" onPick={setPhoto} busy={busy} />
            </div>
          ) : null}

          <button className="btn btn-solid btn-lg btn-block" type="submit" disabled={busy}>
            {busy ? "Please wait..." : isRegister ? "Create account" : "Log in"}
          </button>
        </form>
      </main>
    </div>
  );
}
