// Base URL of the .NET Core backend. Override with VITE_API_URL in .env
export const API_URL = import.meta.env.VITE_API_URL || "https://localhost:7277";

const SESSION_KEY = "carservice.session";

export class ApiError extends Error {
  constructor(message, { status = 0, fieldErrors = {} } = {}) {
    super(message);
    this.status = status;
    this.fieldErrors = fieldErrors;
  }
}

async function post(path, body) {
  let res;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    });
  } catch {
    // Backend is down, CORS blocked, or the dev HTTPS certificate isn't trusted
    throw new ApiError(
      "We can't reach the server right now. Check your connection and try again."
    );
  }

  let data = null;
  try {
    data = await res.json();
  } catch {
    /* empty or non-JSON body */
  }

  if (!res.ok) {
    // ASP.NET Core validation problems look like { errors: { Email: ["..."] } }
    const fieldErrors = {};
    if (data?.errors) {
      for (const [key, msgs] of Object.entries(data.errors)) {
        // "Vehicle.PublishYear" -> "publishYear"
        const last = key.split(".").pop();
        const field = last.charAt(0).toLowerCase() + last.slice(1);
        fieldErrors[field] = Array.isArray(msgs) ? msgs[0] : String(msgs);
      }
    }
    const message =
      data?.message ||
      data?.title ||
      (res.status === 401
        ? "Email or password is incorrect."
        : res.status === 409
        ? "An account with this email already exists."
        : "Something went wrong. Please try again.");
    throw new ApiError(message, { status: res.status, fieldErrors });
  }
  return data;
}

/*
 * Expected contracts (adjust once the backend is ready):
 *
 * POST /api/auth/register
 *   body:     { name, email, phoneNumber, password,
 *               vehicle: { brand, model, publishYear, vehicleNumber, vehicleCharacter } }
 *   (create the Customer and its Vehicle in one transaction)
 *   response: { token, customer: { customerId, name, email, phoneNumber } }
 *
 * POST /api/auth/login
 *   body:     { email, password }
 *   response: { token, customer: { customerId, name, email, phoneNumber } }
 */
export const registerCustomer = (payload) => post("/api/auth/register", payload);
export const loginCustomer = (payload) => post("/api/auth/login", payload);

export function saveSession(data) {
  try {
    localStorage.setItem(
      SESSION_KEY,
      JSON.stringify({ token: data?.token, customer: data?.customer ?? data })
    );
  } catch {
    /* storage unavailable */
  }
}

export function getSession() {
  try {
    return JSON.parse(localStorage.getItem(SESSION_KEY));
  } catch {
    return null;
  }
}

export function clearSession() {
  try {
    localStorage.removeItem(SESSION_KEY);
  } catch {
    /* ignore */
  }
}
