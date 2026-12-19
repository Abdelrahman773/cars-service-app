import * as signalR from "@microsoft/signalr";
import { API_URL, ApiError, getSession } from "./api.js";

let testUser = "customer";

export async function setTestUser(role) {
  const next = role === "provider" ? "provider" : "customer";
  if (next === testUser) return;
  testUser = next;
  await disconnectChat();
}

export function getTestUser() {
  return testUser;
}

function getToken() {
  return getSession()?.token || null;
}

function authHeaders() {
  const token = getToken();
  return token ? { Authorization: `Bearer ${token}` } : { "X-Test-As": testUser };
}

export async function apiRequest(method, path, body) {
  return request(method, path, body);
}

async function request(method, path, body) {
  let res;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method,
      headers: {
        ...authHeaders(),
        ...(body !== undefined ? { "Content-Type": "application/json" } : {}),
      },
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ApiError("We can't reach the server right now. Check your connection and try again.");
  }

  let data = null;
  try {
    data = await res.json();
  } catch {
    
  }

  if (!res.ok) {
    throw new ApiError(data?.message || data?.title || "Something went wrong. Please try again.", {
      status: res.status,
    });
  }
  return data;
}

export const getCurrentUser = () => request("GET", "/api/chat/me");

export const getMyConversations = () => request("GET", "/api/chat/conversations");

export const openConversationWithStore = (providerId) =>
  request("POST", "/api/chat/conversations", { providerId });

export const openConversationWithCustomer = (customerId) =>
  request("POST", "/api/chat/conversations", { customerId });

export const getConversation = (conversationId) =>
  request("GET", `/api/chat/conversations/${conversationId}`);

export const getMessages = (conversationId, { beforeId, limit = 50 } = {}) => {
  const query = new URLSearchParams({ limit: String(limit) });
  if (beforeId) query.set("beforeId", String(beforeId));
  return request("GET", `/api/chat/conversations/${conversationId}/messages?${query}`);
};

export const sendMessage = (conversationId, text, { bookingId, fromSuggestion = false } = {}) =>
  request("POST", `/api/chat/conversations/${conversationId}/messages`, {
    text,
    bookingId: bookingId ?? null,
    fromSuggestion,
  });

export const markAsRead = (conversationId) =>
  request("POST", `/api/chat/conversations/${conversationId}/read`);

export const getReplySuggestions = async (conversationId) =>
  (await request("GET", `/api/chat/conversations/${conversationId}/suggestions`)).suggestions;

export const getAutoReply = async () => (await request("GET", "/api/chat/auto-reply")).autoReplyEnabled;

export const setAutoReply = async (enabled) =>
  (await request("PUT", "/api/chat/auto-reply", { enabled })).autoReplyEnabled;

let connection = null;
let starting = null;
const joinedConversations = new Map();

function getConnection() {
  if (!connection) {
    const token = getToken();
    connection = new signalR.HubConnectionBuilder()
      .withUrl(
        token ? `${API_URL}/hubs/chat` : `${API_URL}/hubs/chat?as=${testUser}`,
        token ? { accessTokenFactory: () => getToken() } : {}
      )
      .withAutomaticReconnect()
      .build();

    connection.onreconnected(() => {
      joinedConversations.forEach((_, id) => connection.invoke("JoinConversation", id).catch(() => {}));
    });
  }
  return connection;
}

export async function connectChat() {
  const conn = getConnection();
  if (conn.state === signalR.HubConnectionState.Connected) return;
  if (!starting) {
    starting = conn.start().finally(() => {
      starting = null;
    });
  }
  await starting;
}

export async function disconnectChat() {
  const conn = connection;
  connection = null;
  joinedConversations.clear();
  if (conn) await conn.stop();
}

function retainConversation(conversationId) {
  const count = joinedConversations.get(conversationId) ?? 0;
  joinedConversations.set(conversationId, count + 1);
  if (count > 0) return;

  connectChat()
    .then(() => getConnection().invoke("JoinConversation", conversationId))
    .catch((err) => console.error("Could not join the chat:", err));
}

function releaseConversation(conversationId) {
  const count = joinedConversations.get(conversationId) ?? 0;
  if (count > 1) {
    joinedConversations.set(conversationId, count - 1);
    return;
  }
  joinedConversations.delete(conversationId);
  const conn = connection;
  if (conn?.state === signalR.HubConnectionState.Connected) {
    conn.invoke("LeaveConversation", conversationId).catch(() => {});
  }
}

function listen(eventName, handler) {
  const conn = getConnection();
  conn.on(eventName, handler);
  connectChat().catch((err) => console.error("Chat connection failed:", err));
  return () => conn.off(eventName, handler);
}

function listenInConversation(conversationId, eventName, handler) {
  const stop = listen(eventName, handler);
  retainConversation(conversationId);
  return () => {
    stop();
    releaseConversation(conversationId);
  };
}

export function onNewMessage(conversationId, callback) {
  return listenInConversation(conversationId, "MessageReceived", (message) => {
    if (message.conversationId === conversationId) callback(message);
  });
}

export function onMessagesRead(conversationId, callback) {
  return listenInConversation(conversationId, "MessagesRead", (id, readerType) => {
    if (id === conversationId) callback(readerType);
  });
}

export function onAiTyping(conversationId, callback) {
  return listenInConversation(conversationId, "AiTyping", (id, isTyping) => {
    if (id === conversationId) callback(isTyping);
  });
}

export function onConversationUpdated(callback) {
  return listen("ConversationUpdated", (conversationId) => callback(conversationId));
}
