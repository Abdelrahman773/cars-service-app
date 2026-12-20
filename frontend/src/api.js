export const API_URL = (import.meta.env.VITE_API_URL || "https://localhost:7277").replace(/\/+$/, "");

const SESSION_KEY = "carservice.session";

// The sign-in is kept per browser tab (sessionStorage), so one tab can be a customer,
// another a store owner and another an admin, and each tab always acts as its own user.
// The old shared copy in localStorage is removed so it cannot leak into other tabs.
const store = window.sessionStorage;
try {
  window.localStorage.removeItem(SESSION_KEY);
} catch {
  // storage blocked: nothing to clean
}

export class ApiError extends Error {
  constructor(message, { status = 0, fieldErrors = {} } = {}) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.fieldErrors = fieldErrors;
  }
}

export function getSession() {
  try {
    const raw = store.getItem(SESSION_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

export function saveSession(session) {
  try {
    if (session) store.setItem(SESSION_KEY, JSON.stringify(session));
    else store.removeItem(SESSION_KEY);
  } catch {
    return;
  }
}

export function clearSession() {
  saveSession(null);
}

export function getToken() {
  return getSession()?.token || null;
}

function fieldErrorsFrom(data) {
  const out = {};
  if (data && typeof data === "object" && data.errors) {
    for (const [key, value] of Object.entries(data.errors)) {
      const name = key.split(".").pop();
      out[name.charAt(0).toLowerCase() + name.slice(1)] = Array.isArray(value) ? value[0] : String(value);
    }
  }
  return out;
}

export async function request(method, path, body) {
  const token = getToken();
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers["Content-Type"] = "application/json";

  let res;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ApiError("Cannot reach the server. Check that the API is running and its certificate is trusted.");
  }

  const text = await res.text();
  let data = null;
  if (text) {
    try {
      data = JSON.parse(text);
    } catch {
      data = text;
    }
  }

  if (!res.ok) {
    const message =
      (data && typeof data === "object" && data.message) ||
      (typeof data === "string" && data) ||
      `Request failed (${res.status}).`;
    throw new ApiError(message, { status: res.status, fieldErrors: fieldErrorsFrom(data) });
  }
  return data;
}

export const getMe = () => request("GET", "/api/auth/me");

function customerSession(data) {
  const customer = data?.customer ?? {};
  return {
    role: "Customer",
    token: data?.token ?? null,
    expiresAt: data?.expiresAt ?? null,
    user: {
      id: customer.customerId ?? customer.customer_id ?? null,
      name: customer.name ?? customer.customer_name ?? "",
      email: customer.email ?? customer.customer_email ?? "",
    },
  };
}

export async function loginCustomer(email, password) {
  const data = await request("POST", "/api/auth/customer/login", { email, password });
  saveSession(customerSession(data));
  return getSession();
}

export async function registerCustomer({ name, email, password, phone }) {
  const data = await request("POST", "/api/auth/customer/register", { name, email, password, phone });
  if (data && data.success === false) throw new ApiError(data.message || "Could not create the account.");
  saveSession(customerSession(data));
  return getSession();
}

export const listStoreCategories = () => request("GET", "/api/auth/provider/categories");

export async function loginStore(email, password) {
  const data = await request("POST", "/api/auth/provider/login", { email, password });
  const provider = data?.provider ?? {};
  saveSession({
    role: "Provider",
    token: data?.token ?? null,
    expiresAt: data?.expiresAt ?? null,
    user: {
      id: provider.providerId ?? null,
      name: provider.serviceName ?? "",
      email: provider.email ?? "",
      approvalStatus: provider.approvalStatus ?? "",
    },
  });
  return getSession();
}

export async function registerStore({
  serviceName,
  email,
  password,
  phoneNumber,
  serviceAddress,
  categoryId,
  description,
}) {
  const data = await request("POST", "/api/auth/provider/register", {
    serviceName,
    email,
    password,
    phoneNumber,
    serviceAddress,
    categoryId,
    description,
  });
  const provider = data?.provider ?? {};
  saveSession({
    role: "Provider",
    token: data?.token ?? null,
    expiresAt: data?.expiresAt ?? null,
    user: {
      id: provider.providerId ?? null,
      name: provider.serviceName ?? "",
      email: provider.email ?? "",
      approvalStatus: provider.approvalStatus ?? "Pending",
    },
  });
  return getSession();
}

export async function loginAdmin(email, password) {
  const data = await request("POST", "/api/auth/admin/login", { email, password });
  const admin = data?.admin ?? {};
  saveSession({
    role: "Admin",
    token: data?.token ?? null,
    expiresAt: data?.expiresAt ?? null,
    user: {
      id: admin.administratorId ?? null,
      name: admin.adminName ?? "",
      email: admin.email ?? "",
      isSuperAdmin: Boolean(admin.isSuperAdmin),
    },
  });
  return getSession();
}
