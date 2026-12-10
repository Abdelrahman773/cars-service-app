import { useState } from "react";
import Logo from "../components/Logo.jsx";
import { loginCustomer, registerCustomer, saveSession, ApiError } from "../api.js";

// Limits mirror the SQL schema (Customer table)
const LIMITS = { name: 100, email: 150, phoneNumber: 20, password: 128, brand: 50, model: 50, vehicleNumber: 30, vehicleCharacter: 50 };
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE_RE = /^\+?[0-9\s\-()]{7,20}$/;

const EMPTY = {
  name: "", email: "", phoneNumber: "", password: "", confirmPassword: "",
  brand: "", model: "", publishYear: "", vehicleNumber: "", vehicleCharacter: "",
};

function validate(mode, v) {
  const e = {};
  const name = v.name.trim();
  const email = v.email.trim();

  if (mode === "register") {
    if (!name) e.name = "Enter your full name.";
    else if (name.length > LIMITS.name) e.name = `Name can be at most ${LIMITS.name} characters.`;
  }

  if (!email) e.email = "Enter your email address.";
  else if (!EMAIL_RE.test(email)) e.email = "Enter a valid email, like name@example.com.";
  else if (email.length > LIMITS.email) e.email = `Email can be at most ${LIMITS.email} characters.`;

  if (mode === "register") {
    if (!v.phoneNumber.trim()) e.phoneNumber = "Enter your phone number.";
    else if (!PHONE_RE.test(v.phoneNumber.trim())) e.phoneNumber = "Enter a valid phone number, like +20 100 123 4567.";
  }

  if (!v.password) e.password = "Enter your password.";
  else if (mode === "register" && v.password.length < 8) e.password = "Use at least 8 characters.";

  if (mode === "register") {
    if (!v.confirmPassword) e.confirmPassword = "Re-enter your password.";
    else if (v.confirmPassword !== v.password) e.confirmPassword = "Passwords don't match.";
  }
  if (mode === "register") {
    const year = Number(v.publishYear);
    const maxYear = new Date().getFullYear() + 1;
    if (!v.brand.trim()) e.brand = "Enter your car’s brand.";
    if (!v.model.trim()) e.model = "Enter your car’s model.";
    if (!v.publishYear.trim()) e.publishYear = "Enter the model year.";
    else if (!Number.isInteger(year) || year < 1950 || year > maxYear) e.publishYear = `Enter a year between 1950 and ${maxYear}.`;
    if (!v.vehicleNumber.trim()) e.vehicleNumber = "Enter your plate number.";
    if (!v.vehicleCharacter.trim()) e.vehicleCharacter = "Enter your car’s type, like Sedan or SUV.";
  }
  return e;
}

function Field({ id, label, required, optional, error, hint, children }) {
  return (
    <div className={`field ${error ? "has-error" : ""}`}>
      <label htmlFor={id}>
        {label}
        {required && <span className="req" aria-hidden="true"> *</span>}
        {optional && <span className="opt"> (optional)</span>}
      </label>
      {children}
      {hint && !error && <p className="hint" id={`${id}-hint`}>{hint}</p>}
      {error && <p className="error" id={`${id}-error`} role="alert">{error}</p>}
    </div>
  );
}

export default function Auth({ mode, onAuthed }) {
  const isRegister = mode === "register";
  const [values, setValues] = useState(EMPTY);
  const [touched, setTouched] = useState({});
  const [serverErrors, setServerErrors] = useState({});
  const [formError, setFormError] = useState("");
  const [busy, setBusy] = useState(false);
  const [showPw, setShowPw] = useState(false);

  const clientErrors = validate(mode, values);
  const errors = { ...serverErrors, ...clientErrors };
  const visible = (f) => (touched[f] ? errors[f] : undefined);

  const set = (field) => (e) => {
    setValues((v) => ({ ...v, [field]: e.target.value }));
    setServerErrors((s) => ({ ...s, [field]: undefined }));
    setFormError("");
  };
  const blur = (field) => () => setTouched((t) => ({ ...t, [field]: true }));

  const inputProps = (field, extra = {}) => ({
    id: field,
    name: field,
    value: values[field],
    onChange: set(field),
    onBlur: blur(field),
    "aria-invalid": visible(field) ? "true" : "false",
    "aria-describedby": visible(field) ? `${field}-error` : undefined,
    disabled: busy,
    ...extra,
  });

  async function onSubmit(e) {
    e.preventDefault();
    // Mark every field as touched so all missing/invalid fields show errors
    const all = Object.fromEntries(Object.keys(EMPTY).map((k) => [k, true]));
    setTouched(all);
    setFormError("");

    const found = Object.keys(clientErrors);
    if (found.length) {
      // Move focus to the first invalid field
      document.getElementById(found[0])?.focus();
      return;
    }

    setBusy(true);
    try {
      const data = isRegister
        ? await registerCustomer({
            name: values.name.trim(),
            email: values.email.trim(),
            phoneNumber: values.phoneNumber.trim(),
            password: values.password,
            vehicle: {
              brand: values.brand.trim(),
              model: values.model.trim(),
              publishYear: Number(values.publishYear),
              vehicleNumber: values.vehicleNumber.trim().toUpperCase(),
              vehicleCharacter: values.vehicleCharacter.trim(),
            },
          })
        : await loginCustomer({ email: values.email.trim(), password: values.password });
      saveSession(data);
      onAuthed();
    } catch (err) {
      if (err instanceof ApiError) {
        setServerErrors(err.fieldErrors);
        setFormError(err.message);
      } else {
        setFormError("Something went wrong. Please try again.");
      }
    } finally {
      setBusy(false);
    }
  }

  const missingCount = Object.keys(clientErrors).length;
  const submittedWithErrors = Object.keys(touched).length === Object.keys(EMPTY).length && missingCount > 0;

  return (
    <div className="auth">
      <aside className="auth-side">
        <a className="brand brand-light" href="#/">
          <Logo />
          <span className="brand-name" lang="ar" dir="rtl">هتدورها هنورها</span>
        </a>
        <div className="auth-side-copy">
          <h2>{isRegister ? "Create your account, then book your first service." : "Welcome back."}</h2>
          <p>
            {isRegister
              ? "One account for every car you own and every workshop you use."
              : "Your cars, bookings and service history are waiting."}
          </p>
        </div>
      </aside>

      <main className="auth-main">
        <form className="auth-card" onSubmit={onSubmit} noValidate>
          <h1>{isRegister ? "Create account" : "Log in"}</h1>
          <p className="auth-sub">
            {isRegister ? "Already have an account? " : "New here? "}
            <a href={isRegister ? "#/login" : "#/register"}>
              {isRegister ? "Log in" : "Create an account"}
            </a>
          </p>

          {formError && (
            <div className="banner" role="alert">{formError}</div>
          )}
          {!formError && submittedWithErrors && (
            <div className="banner" role="alert">
              {missingCount === 1 ? "1 field needs your attention." : `${missingCount} fields need your attention.`}
            </div>
          )}

          {isRegister && (
            <Field id="name" label="Full name" required error={visible("name")}>
              <input {...inputProps("name", { type: "text", autoComplete: "name", maxLength: LIMITS.name })} />
            </Field>
          )}

          <Field id="email" label="Email" required error={visible("email")}>
            <input {...inputProps("email", { type: "email", autoComplete: "email", maxLength: LIMITS.email })} />
          </Field>

          {isRegister && (
            <Field
              id="phoneNumber"
              label="Phone number"
              required
              error={visible("phoneNumber")}
              hint="Used for booking reminders."
            >
              <input {...inputProps("phoneNumber", { type: "tel", autoComplete: "tel", maxLength: LIMITS.phoneNumber })} />
            </Field>
          )}

          <Field
            id="password"
            label="Password"
            required
            error={visible("password")}
            hint={isRegister ? "At least 8 characters." : undefined}
          >
            <div className="pw-wrap">
              <input
                {...inputProps("password", {
                  type: showPw ? "text" : "password",
                  autoComplete: isRegister ? "new-password" : "current-password",
                  maxLength: LIMITS.password,
                })}
              />
              <button type="button" className="pw-toggle" onClick={() => setShowPw((s) => !s)} aria-pressed={showPw}>
                {showPw ? "Hide" : "Show"}
              </button>
            </div>
          </Field>

          {isRegister && (
            <Field id="confirmPassword" label="Confirm password" required error={visible("confirmPassword")}>
              <input
                {...inputProps("confirmPassword", {
                  type: showPw ? "text" : "password",
                  autoComplete: "new-password",
                  maxLength: LIMITS.password,
                })}
              />
            </Field>
          )}

          {isRegister && (
            <fieldset className="vehicle-group">
              <legend>Your vehicle</legend>
              <p className="hint">You can add more cars later.</p>
              <div className="row-2">
                <Field id="brand" label="Brand" required error={visible("brand")}>
                  <input {...inputProps("brand", { type: "text", maxLength: LIMITS.brand })} />
                </Field>
                <Field id="model" label="Model" required error={visible("model")}>
                  <input {...inputProps("model", { type: "text", maxLength: LIMITS.model })} />
                </Field>
              </div>
              <div className="row-2">
                <Field id="publishYear" label="Model year" required error={visible("publishYear")}>
                  <input {...inputProps("publishYear", { type: "text", inputMode: "numeric", maxLength: 4 })} />
                </Field>
                <Field id="vehicleNumber" label="Plate number" required error={visible("vehicleNumber")}>
                  <input {...inputProps("vehicleNumber", { type: "text", maxLength: LIMITS.vehicleNumber, autoCapitalize: "characters" })} />
                </Field>
              </div>
              <Field id="vehicleCharacter" label="Vehicle type" required error={visible("vehicleCharacter")} hint="For example Sedan, SUV or Hatchback.">
                  <input {...inputProps("vehicleCharacter", { type: "text", maxLength: LIMITS.vehicleCharacter })} />
                </Field>
            </fieldset>
          )}

          <button className="btn btn-solid btn-lg btn-block" type="submit" disabled={busy}>
            {busy ? (isRegister ? "Creating account…" : "Logging in…") : isRegister ? "Create account" : "Log in"}
          </button>

          <p className="req-note"><span className="req">*</span> Required</p>
        </form>
      </main>
    </div>
  );
}
