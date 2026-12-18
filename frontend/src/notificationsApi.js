/*
 * Notifications (the bell) for the customer, store owner and admin pages:
 *
 *   import { getUnreadCount, getMyNotifications, markNotificationRead } from "./notificationsApi.js";
 *
 * Each user only gets their own notifications (the API reads who they are from the login token;
 * before login is ready it uses the test user chosen with setTestUser() in chatApi.js).
 * On an error every function throws ApiError with a readable `message`.
 */
import * as signalR from "@microsoft/signalr";
import { API_URL, getSession } from "./api.js";
import { apiRequest, getTestUser } from "./chatApi.js";

/**
 * Newest first.
 * Returns { total, items: [ { notificationId, message, status, isRead, sentAt, type, relatedId } ] }
 *   type: "Booking" | "ChatMessage" | "StoreStatus" | "Complaint" | "NewStore" | "NewComplaint"
 *   relatedId: the booking / conversation / store / complaint id (to open the right page on click)
 */
export const getMyNotifications = ({ unreadOnly = false, page = 1, pageSize = 20 } = {}) =>
  apiRequest("GET", `/api/notifications?unreadOnly=${unreadOnly}&page=${page}&pageSize=${pageSize}`);

/** The red number on the bell: returns a number. */
export const getUnreadCount = async () =>
  (await apiRequest("GET", "/api/notifications/unread-count")).unreadCount;

/** Mark one notification as read (for example when the user clicks it). */
export const markNotificationRead = (notificationId) =>
  apiRequest("PUT", `/api/notifications/${notificationId}/read`);

/** Mark all of them as read. Returns { marked } (how many changed). */
export const markAllNotificationsRead = () => apiRequest("PUT", "/api/notifications/read-all");

/* ------------------------------------------------------------------
 * Live: a new notification arrives the moment it is made (SignalR).
 *
 *   const stop = onNewNotification((n) => {
 *     setCount((c) => c + 1);
 *     setItems((list) => [n, ...list]);
 *   });
 *   // when the page closes: stop();
 * ------------------------------------------------------------------ */
let connection = null;
let starting = null;
const listeners = new Set();

async function connect() {
  if (connection) return starting;
  const token = getSession()?.token || null;
  connection = new signalR.HubConnectionBuilder()
    .withUrl(
      token ? `${API_URL}/hubs/notifications` : `${API_URL}/hubs/notifications?as=${getTestUser()}`,
      token ? { accessTokenFactory: () => getSession()?.token } : {}
    )
    .withAutomaticReconnect()
    .build();
  connection.on("NotificationReceived", (n) => listeners.forEach((fn) => fn(n)));
  starting = connection.start();
  return starting;
}

/** Calls callback(notification) for every new one. Returns a function that stops listening. */
export function onNewNotification(callback) {
  listeners.add(callback);
  connect().catch(() => {
    /* the bell still works with getUnreadCount() */
  });
  return () => {
    listeners.delete(callback);
    if (listeners.size === 0) disconnectNotifications();
  };
}

/** Closes the live connection (call it on sign out). */
export async function disconnectNotifications() {
  const c = connection;
  connection = null;
  starting = null;
  if (c) await c.stop();
}
