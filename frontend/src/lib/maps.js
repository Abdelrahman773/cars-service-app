// Google Maps for the website. The key comes from frontend/.env.local (set-maps-key.bat), never from git.
export const MAPS_KEY = (import.meta.env.VITE_GOOGLE_MAPS_KEY || "").trim();
export const CAIRO = { lat: 30.0444, lng: 31.2357 };

let loading = null;

// Loads the Maps JavaScript API once for the whole site.
export function loadGoogleMaps() {
  if (window.google?.maps?.Map) return Promise.resolve(window.google.maps);
  if (!MAPS_KEY) return Promise.reject(new Error("NO_KEY"));
  if (loading) return loading;
  loading = new Promise((resolve, reject) => {
    const cb = "__onGoogleMapsReady";
    window[cb] = () => resolve(window.google.maps);
    // Google calls this when the key is refused (wrong key, daily limit, API not allowed)
    window.gm_authFailure = () => {
      window.__mapsAuthFailed = true;
      window.dispatchEvent(new Event("maps-auth-failed"));
    };
    const s = document.createElement("script");
    s.src = `https://maps.googleapis.com/maps/api/js?key=${encodeURIComponent(MAPS_KEY)}&v=weekly&libraries=geometry&loading=async&callback=${cb}`;
    s.async = true;
    s.onerror = () => {
      loading = null;
      reject(new Error("LOAD_FAILED"));
    };
    document.head.appendChild(s);
  });
  return loading;
}

const num = (v) => (v === null || v === undefined || v === "" ? null : Number(v));
export const hasPlace = (p) => num(p?.latitude) !== null && num(p?.longitude) !== null;
export const toLatLng = (p) => ({ lat: num(p.latitude ?? p.lat), lng: num(p.longitude ?? p.lng) });

// Straight-line distance in km (for "Nearest first" and the cards)
export function distanceKm(a, b) {
  const R = 6371;
  const rad = (d) => (d * Math.PI) / 180;
  const dLat = rad(b.lat - a.lat);
  const dLng = rad(b.lng - a.lng);
  const x = Math.sin(dLat / 2) ** 2 + Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(x));
}

export function formatKm(km) {
  if (km === null || km === undefined || Number.isNaN(km)) return "";
  return km < 1 ? `${Math.round(km * 1000)} m` : `${km < 10 ? km.toFixed(1) : Math.round(km)} km`;
}

export function formatMinutes(seconds) {
  const m = Math.max(1, Math.round(seconds / 60));
  if (m < 60) return `${m} min`;
  const h = Math.floor(m / 60);
  return `${h} h ${m % 60} min`;
}

// The customer's place, asked only when they press a button. Never sent to our server.
let lastPlace = null;
export function getMyPlace() {
  if (lastPlace) return Promise.resolve(lastPlace);
  return new Promise((resolve, reject) => {
    if (!navigator.geolocation) {
      reject(new Error("This browser cannot share your location."));
      return;
    }
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        lastPlace = { lat: pos.coords.latitude, lng: pos.coords.longitude };
        resolve(lastPlace);
      },
      (err) =>
        reject(
          new Error(
            err.code === 1
              ? "Location is blocked. Allow it from the lock icon next to the address bar, then try again."
              : "Your location could not be found. Try again."
          )
        ),
      { enableHighAccuracy: true, timeout: 15000, maximumAge: 60000 }
    );
  });
}

// Links that open the real Google Maps app / site (work even without a key)
export function directionsUrl(to, from) {
  const d = `${to.lat},${to.lng}`;
  const o = from ? `&origin=${from.lat},${from.lng}` : "";
  return `https://www.google.com/maps/dir/?api=1&destination=${d}${o}&travelmode=driving`;
}
export function searchUrl(text) {
  return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(text)}`;
}

// Driving route (Routes API computeRoutes). Returns { path, meters, seconds } or throws.
export async function computeRoute(from, to) {
  const res = await fetch("https://routes.googleapis.com/directions/v2:computeRoutes", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-Goog-Api-Key": MAPS_KEY,
      "X-Goog-FieldMask": "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline",
    },
    body: JSON.stringify({
      origin: { location: { latLng: { latitude: from.lat, longitude: from.lng } } },
      destination: { location: { latLng: { latitude: to.lat, longitude: to.lng } } },
      travelMode: "DRIVE",
    }),
  });
  if (!res.ok) throw new Error(`ROUTE_${res.status}`);
  const data = await res.json();
  const route = data?.routes?.[0];
  if (!route?.polyline?.encodedPolyline) throw new Error("NO_ROUTE");
  const maps = await loadGoogleMaps();
  const path = maps.geometry.encoding.decodePath(route.polyline.encodedPolyline);
  return {
    path,
    meters: route.distanceMeters ?? 0,
    seconds: Number(String(route.duration || "0s").replace("s", "")) || 0,
  };
}
