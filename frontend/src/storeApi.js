import { request } from "./api.js";

export const STORE_ENDPOINTS = {
  profile: "GET /api/provider/profile",
  dashboard: "GET /api/provider/dashboard",
  services: "GET|POST /api/provider/services and PUT|DELETE /api/provider/services/{serviceId}",
  centers: "GET|POST /api/provider/centers and PUT|DELETE /api/provider/centers/{centerId}",
  mechanics: "GET|POST /api/provider/mechanics and PUT|DELETE /api/provider/mechanics/{mechanicId}",
  availability: "GET|POST /api/provider/availability and DELETE /api/provider/availability/{slotId}",
  bookings: "GET /api/provider/bookings and POST /api/provider/bookings/{bookingId}/accept|reject|start|complete",
  reviews: "GET /api/provider/reviews",
  schedule: "GET /api/provider/schedule?date=YYYY-MM-DD",
};

export const STORE_PROCEDURES = {
  profile: "usp_StoreOwner_GetProfile / usp_StoreOwner_UpdateProfile",
  dashboard: "usp_StoreOwner_GetDashboard",
  services: "usp_StoreOwner_ListServices / CreateService / UpdateService / DeleteService",
  centers: "usp_StoreOwner_ListCenters / CreateCenter / UpdateCenter / DeleteCenter",
  mechanics: "usp_StoreOwner_ListMechanics / CreateMechanic / UpdateMechanic / DeleteMechanic",
  availability: "usp_StoreOwner_ListAvailability / AddAvailabilitySlot / AddAvailabilityWeek / DeleteAvailabilitySlot",
  bookings: "usp_StoreOwner_ListBookings / GetBooking / AcceptBooking / RejectBooking / StartBooking / CompleteBooking",
  reviews: "usp_StoreOwner_ListReviews",
  schedule: "usp_StoreOwner_GetDaySchedule",
};

export const getProfile = () => request("GET", "/api/provider/profile");
export const updateProfile = (body) => request("PUT", "/api/provider/profile", body);
export const getDashboard = () => request("GET", "/api/provider/dashboard");

export const listServices = () => request("GET", "/api/provider/services");
export const createService = (body) => request("POST", "/api/provider/services", body);
export const updateService = (serviceId, body) => request("PUT", `/api/provider/services/${serviceId}`, body);
export const deleteService = (serviceId) => request("DELETE", `/api/provider/services/${serviceId}`);

export const listCenters = () => request("GET", "/api/provider/centers");
export const createCenter = (body) => request("POST", "/api/provider/centers", body);
export const updateCenter = (centerId, body) => request("PUT", `/api/provider/centers/${centerId}`, body);
export const deleteCenter = (centerId) => request("DELETE", `/api/provider/centers/${centerId}`);

export const listMechanics = () => request("GET", "/api/provider/mechanics");
export const createMechanic = (body) => request("POST", "/api/provider/mechanics", body);
export const updateMechanic = (mechanicId, body) => request("PUT", `/api/provider/mechanics/${mechanicId}`, body);
export const deleteMechanic = (mechanicId) => request("DELETE", `/api/provider/mechanics/${mechanicId}`);

export const listAvailability = () => request("GET", "/api/provider/availability");
export const addAvailabilitySlot = (body) => request("POST", "/api/provider/availability", body);
export const deleteAvailabilitySlot = (slotId) => request("DELETE", `/api/provider/availability/${slotId}`);

export const listBookings = (params = {}) => {
  const query = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== null && value !== "") query.set(key, String(value));
  }
  const suffix = query.toString() ? `?${query}` : "";
  return request("GET", `/api/provider/bookings${suffix}`);
};
export const getBooking = (bookingId) => request("GET", `/api/provider/bookings/${bookingId}`);
export const acceptBooking = (bookingId) => request("POST", `/api/provider/bookings/${bookingId}/accept`);
export const rejectBooking = (bookingId, reason) => request("POST", `/api/provider/bookings/${bookingId}/reject`, { reason });
export const startBooking = (bookingId) => request("POST", `/api/provider/bookings/${bookingId}/start`);
export const completeBooking = (bookingId) => request("POST", `/api/provider/bookings/${bookingId}/complete`);

export const listReviews = () => request("GET", "/api/provider/reviews");
export const getDaySchedule = (date) => request("GET", `/api/provider/schedule?date=${encodeURIComponent(date)}`);
