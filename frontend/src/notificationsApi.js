import * as signalR from "@microsoft/signalr";
import { API_URL, getSession } from "./api.js";
import { apiRequest, getTestUser } from "./chatApi.js";

export const getMyNotifications = ({ unreadOnly = false, page = 1, pageSize = 20 } = {}) =>
  apiRequest("GET", `/api/notifications?unreadOnly=${unreadOnly}&page=${page}&pageSize=${pageSize}`);

export const getUnreadCount = async () =>
  (await apiRequest("GET", "/api/notifications/unread-count")).unreadCount;

export const markNotificationRead = (notificationId) =>
  apiRequest("PUT", `/api/notifications/${notificationId}/read`);

export const markAllNotificationsRead = () => apiRequest("PUT", "/api/notifications/read-all");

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

export function onNewNotification(callback) {
  listeners.add(callback);
  connect().catch(() => {
    
  });
  return () => {
    listeners.delete(callback);
    if (listeners.size === 0) disconnectNotifications();
  };
}

export async function disconnectNotifications() {
  const c = connection;
  connection = null;
  starting = null;
  if (c) await c.stop();
}
