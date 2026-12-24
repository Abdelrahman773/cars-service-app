import { request } from "./api.js";

export const CUSTOMER_ENDPOINTS = {
  vehicles: "GET|POST /api/customer/vehicles and PUT|DELETE /api/customer/vehicles/{vehicleId}",
  bookings: "GET|POST /api/customer/bookings and POST /api/customer/bookings/{bookingId}/cancel",
  providers: "GET /api/customer/providers?categoryId=&city=",
  availability: "GET /api/customer/providers/{providerId}/availability?serviceId=&date=",
  reviews: "GET|POST /api/customer/bookings/{bookingId}/review",
  complaints: "GET|POST /api/customer/complaints",
};

export const CUSTOMER_PROCEDURES = {
  vehicles: "ValidateVehicleOwnership and the Vehicle statements in CUSTOMER_OPERATIONS_SQL.sql",
  bookings: "booking procedures in CUSTOMER_OPERATIONS_SQL.sql and store_owner_part_all_clean.sql",
  providers: "SearchServices / SearchCentersByCity / GetProviderPublicProfile in CARSAPP_SELECT_PROCEDURES.sql",
  availability: "GetAvailabilityByProvider in CARSAPP_SELECT_PROCEDURES.sql",
  reviews: "GetReviewsByCustomer / GetReviewsByProvider",
  complaints: "GetComplaintsByCustomer",
};

export const listVehicles = () => request("GET", "/api/customer/vehicles");
export const createVehicle = (body) => request("POST", "/api/customer/vehicles", body);
export const updateVehicle = (vehicleId, body) => request("PUT", `/api/customer/vehicles/${vehicleId}`, body);
export const deleteVehicle = (vehicleId) => request("DELETE", `/api/customer/vehicles/${vehicleId}`);

export const listBookings = () => request("GET", "/api/customer/bookings");
export const createBooking = (body) => request("POST", "/api/customer/bookings", body);
export const cancelBooking = (bookingId) => request("POST", `/api/customer/bookings/${bookingId}/cancel`);

function withQuery(path, params) {
  const query = new URLSearchParams();
  for (const [key, value] of Object.entries(params || {})) {
    if (value !== undefined && value !== null && value !== "") query.set(key, String(value));
  }
  const suffix = query.toString() ? `?${query}` : "";
  return request("GET", `${path}${suffix}`);
}

export const listProviders = (params) => withQuery("/api/customer/providers", params);
export const getAvailability = (providerId, params) =>
  withQuery(`/api/customer/providers/${providerId}/availability`, params);
export const listReviews = () => request("GET", "/api/customer/reviews");
export const createReview = (bookingId, body) => request("POST", `/api/customer/bookings/${bookingId}/review`, body);
export const listComplaints = () => request("GET", "/api/customer/complaints");
export const createComplaint = (body) => request("POST", "/api/customer/complaints", body);

export const listCategories = () => request("GET", "/api/auth/provider/categories");
export const listServicesByCategory = (categoryId) => request("GET", `/api/services/category/${categoryId}`);
export const getService = (serviceId) => request("GET", `/api/services/${serviceId}`);

// Browse stores (CustomerBrowseController) - the "Find a workshop" page and the store page
function browse(path, params) {
  return withQuery(`/api/customer/browse${path}`, params);
}
export const browseProviders = (params) => browse("/providers", params);
export const browseCities = () => browse("/cities");
export const browseProvider = (providerId) => browse(`/providers/${providerId}`);
export const browseFreeSlots = (providerId, date) => browse(`/providers/${providerId}/slots`, { date });

// Reviews (CustomerBrowseController): rate a completed booking once, and read my reviews
export const rateBooking = (bookingId, body) => request("POST", `/api/customer/browse/bookings/${bookingId}/review`, body);
export const listMyReviews = () => request("GET", "/api/customer/browse/my-reviews");

// Map: every open branch of every approved store, with its place and photo (StoreMapController)
export const browseCentersMap = () => request("GET", "/api/customer/browse/centers-map");
