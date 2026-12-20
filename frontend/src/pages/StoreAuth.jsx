import { useEffect, useState } from "react";
import Logo from "../components/Logo.jsx";
import { Field } from "../components/ui.jsx";
import { ApiError, listStoreCategories, loginStore, registerStore } from "../api.js";
import PhotoPicker from "../components/PhotoPicker.jsx";
import { uploadMyPhoto } from "../lib/photos.js";

const ADMIN_DOOR = "####";

const EMPTY = {
  serviceName: "",
  email: "",
  password: "",
  confirm: "",
  phoneNumber: "",
  serviceAddress: "",
  categoryId: "",
  description: "",
};

export default function StoreAuth({ mode, onAuthed }) {
  const isRegister = mode === "register";
  const [values, setValues] = useState(EMPTY);
  const [categories, setCategories] = useState([]);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    if (!isRegister) return;
    listStoreCategories()
      .then((rows) => setCategories(Array.isArray(rows) ? rows : []))
      .catch(() => setCategories([]));
  }, [isRegister]);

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
        ? await registerStore({
            serviceName: values.serviceName.trim(),
            email: values.email.trim(),
            password: values.password,
            phoneNumber: values.phoneNumber.trim(),
            serviceAddress: values.serviceAddress.trim(),
            categoryId: Number(values.categoryId),
            description: values.description.trim() || null,
          })
        : await loginStore(values.email.trim(), values.password);
      if (isRegister && photo) {
        // the account exists now; the picture is optional, so a failed upload does not stop the sign-up
        await uploadMyPhoto(photo).catch(() => undefined);
      }
      onAuthed(session);
      window.location.hash = "#/store";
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
          <h2>{isRegister ? "Put your workshop on the platform." : "Your workshop, back in one place."}</h2>
          <p>
            {isRegister
              ? "Register the store, then an admin approves it. Until then you can follow the request from your dashboard."
              : "Bookings, services, centers and messages are waiting."}
          </p>
        </div>
      </aside>

      <main className="auth-main">
        <form className="auth-card" onSubmit={submit} noValidate>
          <h1>{isRegister ? "Register a store" : "Store owner log in"}</h1>
          <p className="auth-sub">
            {isRegister ? "Already registered? " : "No store yet? "}
            <a href={isRegister ? "#/store/login" : "#/store/register"}>{isRegister ? "Log in" : "Register your store"}</a>
          </p>
          <p className="auth-sub">
            Customer? <a href={isRegister ? "#/register" : "#/login"}>Use the customer sign in</a>
          </p>

          {error ? (
            <div className="banner" role="alert">
              {error}
            </div>
          ) : null}

          {isRegister ? (
            <Field id="serviceName" label="Store name">
              <input id="serviceName" value={values.serviceName} onChange={set("serviceName")} maxLength={100} required />
            </Field>
          ) : null}

          <Field id="email" label="Email">
            <input id="email" type="email" value={values.email} onChange={set("email")} autoComplete="email" maxLength={150} required />
          </Field>

          {isRegister ? (
            <Field id="phoneNumber" label="Phone number">
              <input id="phoneNumber" type="tel" value={values.phoneNumber} onChange={set("phoneNumber")} maxLength={20} required />
            </Field>
          ) : null}

          <Field id="password" label="Password" hint={isRegister ? "At least 8 characters." : undefined}>
            <input
              id="password"
              type="password"
              value={values.password}
              onChange={set("password")}
              autoComplete={isRegister ? "new-password" : "current-password"}
              minLength={isRegister ? 8 : undefined}
              required
            />
          </Field>

          {isRegister ? (
            <>
              <Field id="confirm" label="Confirm password">
                <input id="confirm" type="password" value={values.confirm} onChange={set("confirm")} autoComplete="new-password" required />
              </Field>
              <Field id="serviceAddress" label="Store address">
                <input id="serviceAddress" value={values.serviceAddress} onChange={set("serviceAddress")} maxLength={150} required />
              </Field>
              <Field id="categoryId" label="Store type" hint={categories.length ? undefined : "Loading the store types from the API."}>
                <select id="categoryId" value={values.categoryId} onChange={set("categoryId")} required>
                  <option value="">Choose a type</option>
                  {categories.map((category) => (
                    <option key={category.categoryId} value={category.categoryId}>
                      {category.categoryName}
                    </option>
                  ))}
                </select>
              </Field>
              <Field id="description" label="Description (optional)">
                <textarea id="description" value={values.description} onChange={set("description")} rows={3} maxLength={500} />
              </Field>
              <div className="field">
                <PhotoPicker name={values.serviceName || "Store"} label="Store photo (optional)" shape="square" onPick={setPhoto} busy={busy} />
              </div>
            </>
          ) : null}

          <button className="btn btn-solid btn-lg btn-block" type="submit" disabled={busy}>
            {busy ? "Please wait..." : isRegister ? "Send the registration" : "Log in"}
          </button>
        </form>
      </main>
    </div>
  );
}
