import { request } from "./api.js";

function query(params) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params || {})) {
    if (value !== undefined && value !== null && value !== "") search.set(key, String(value));
  }
  const suffix = search.toString();
  return suffix ? `?${suffix}` : "";
}

export const getDashboard = (params) => request("GET", `/api/admin/dashboard${query(params)}`);
export const getDashboardSummary = () => request("GET", "/api/admin/dashboard/summary");
export const getBookingsByStatus = () => request("GET", "/api/admin/dashboard/bookings-by-status");
export const getServiceStats = () => request("GET", "/api/admin/dashboard/services");
export const getProviderStats = () => request("GET", "/api/admin/dashboard/providers");
export const getMonthlyRevenue = () => request("GET", "/api/admin/dashboard/monthly-revenue");
export const getNewCustomers = () => request("GET", "/api/admin/dashboard/new-customers");

export const listAdmins = () => request("GET", "/api/admin/admins");
export const createAdmin = (body) => request("POST", "/api/admin/admins", body);
export const updateAdmin = (administratorId, body) => request("PUT", `/api/admin/admins/${administratorId}`, body);
export const setAdminActive = (administratorId, isActive) =>
  request("PUT", `/api/admin/admins/${administratorId}/active`, { isActive });

export const listCustomers = (params) => request("GET", `/api/admin/customers${query(params)}`);
export const getCustomerBookings = (customerId) => request("GET", `/api/admin/customers/${customerId}/bookings`);
export const softDeleteCustomer = (customerId, reason) =>
  request("DELETE", `/api/admin/customers/${customerId}${query({ reason })}`);
export const restoreCustomer = (customerId) => request("POST", `/api/admin/customers/${customerId}/restore`);
export const unlockCustomer = (customerId) => request("POST", `/api/admin/customers/${customerId}/unlock`);

export const listProviders = (params) => request("GET", `/api/admin/providers${query(params)}`);
export const approveProvider = (providerId) => request("POST", `/api/admin/providers/${providerId}/approve`);
export const rejectProvider = (providerId, reason) => request("POST", `/api/admin/providers/${providerId}/reject`, { reason });
export const suspendProvider = (providerId, reason) => request("POST", `/api/admin/providers/${providerId}/suspend`, { reason });
export const reactivateProvider = (providerId) => request("POST", `/api/admin/providers/${providerId}/reactivate`);
export const getProviderNotifications = (providerId) => request("GET", `/api/admin/providers/${providerId}/notifications`);

export const listBookings = (params) => request("GET", `/api/admin/bookings${query(params)}`);

export const recordContact = (customerId) => request("POST", "/api/admin/contacts", { customerId });
export const listContacts = (administratorId) => request("GET", `/api/admin/contacts${query({ administratorId })}`);

export const getCommissionRate = () => request("GET", "/api/admin/commission/rate");
export const setCommissionRate = (ratePercent, note) =>
  request("PUT", "/api/admin/commission/rate", { ratePercent, note });
export const getCommissionHistory = () => request("GET", "/api/admin/commission/history");
export const getBookingCommission = (bookingId) => request("GET", `/api/admin/commission/bookings/${bookingId}`);
export const getCommissionReport = (params) => request("GET", `/api/admin/commission/report${query(params)}`);
export const getProviderEarnings = (providerId, params) =>
  request("GET", `/api/admin/commission/providers/${providerId}${query(params)}`);

export const listComplaints = (params) => request("GET", `/api/admin/complaints${query(params)}`);
export const getComplaint = (complaintId) => request("GET", `/api/admin/complaints/${complaintId}`);
export const updateComplaintStatus = (complaintId, status) =>
  request("PUT", `/api/admin/complaints/${complaintId}/status`, { status });
export const resolveComplaint = (complaintId, resolutionNote) =>
  request("POST", `/api/admin/complaints/${complaintId}/resolve`, { resolutionNote });
