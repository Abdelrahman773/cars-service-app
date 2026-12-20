import { API_URL, ApiError, getToken } from "../api.js";

// Pictures are kept in the database (table Photo). See PhotosController.cs.
// kind: "customer" | "store" | "center"
export function photoUrl(kind, id, version) {
  if (!id || version === null || version === undefined) return null;
  return `${API_URL}/api/photos/${kind}/${id}?v=${version}`;
}

// Same address without a version (when we do not know if there is a photo, e.g. in the chat list)
export function photoUrlMaybe(kind, id) {
  return id ? `${API_URL}/api/photos/${kind}/${id}` : null;
}

// Make a picture small in the browser before sending it: max 600px, JPEG ~85%.
// A 5 MB phone photo becomes about 60-150 KB.
export async function shrinkImage(file, max = 600) {
  if (!file || !/^image\/(jpeg|png|webp)$/i.test(file.type)) {
    throw new ApiError("Use a JPG, PNG or WEBP picture.");
  }
  const url = URL.createObjectURL(file);
  try {
    const img = await new Promise((resolve, reject) => {
      const image = new Image();
      image.onload = () => resolve(image);
      image.onerror = () => reject(new ApiError("This picture could not be opened."));
      image.src = url;
    });
    const scale = Math.min(1, max / Math.max(img.naturalWidth, img.naturalHeight));
    const w = Math.max(1, Math.round(img.naturalWidth * scale));
    const h = Math.max(1, Math.round(img.naturalHeight * scale));
    const canvas = document.createElement("canvas");
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext("2d");
    ctx.fillStyle = "#ffffff"; // transparent PNG -> white background in the JPEG
    ctx.fillRect(0, 0, w, h);
    ctx.drawImage(img, 0, 0, w, h);
    const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85));
    if (!blob) throw new ApiError("This picture could not be prepared.");
    return blob;
  } finally {
    URL.revokeObjectURL(url);
  }
}

async function send(method, path, blob) {
  const headers = {};
  const token = getToken();
  if (token) headers.Authorization = `Bearer ${token}`;
  let body;
  if (blob) {
    body = new FormData();
    body.append("file", blob, "photo.jpg");
  }
  let res;
  try {
    res = await fetch(`${API_URL}${path}`, { method, headers, body });
  } catch {
    throw new ApiError("Cannot reach the server.");
  }
  const text = await res.text();
  let data = null;
  try {
    data = text ? JSON.parse(text) : null;
  } catch {
    data = text;
  }
  if (!res.ok) throw new ApiError((data && data.message) || `The picture was not saved (HTTP ${res.status}).`, { status: res.status });
  return data;
}

function changed() {
  window.dispatchEvent(new Event("photo-changed"));
}

export const getMyPhoto = () => send("GET", "/api/photos/me");
export async function uploadMyPhoto(blob) {
  const r = await send("PUT", "/api/photos/me", blob);
  changed();
  return r;
}
export async function deleteMyPhoto() {
  const r = await send("DELETE", "/api/photos/me");
  changed();
  return r;
}
export const uploadCenterPhoto = (centerId, blob) => send("PUT", `/api/photos/center/${centerId}`, blob);
export const deleteCenterPhoto = (centerId) => send("DELETE", `/api/photos/center/${centerId}`);
