/*
 * Chat functions for the React pages. Import what you need:
 *
 *   import { getMyConversations, getMessages, sendMessage, onNewMessage } from "./chatApi.js";
 *
 * Every function returns a Promise (use await). On an error it throws ApiError
 * (from api.js) with a readable `message`, like the login/register functions.
 *
 * Needs the .NET API running (backend/api) and: npm install
 */
import * as signalR from "@microsoft/signalr";
import { API_URL, ApiError, getSession } from "./api.js";

/* ------------------------------------------------------------------
 * Who is calling
 * - After login (saveSession in api.js), every call sends the token:
 *     Authorization: Bearer <token>
 * - Before login is ready, the API uses fixed TEST users
 *   (customer 1 Ahmed Hassan / store 1 QuickFix), chosen with setTestUser().
 *   This only works while "Auth:UseFixedTestUsers" is true on the API.
 * ------------------------------------------------------------------ */
let testUser = "customer";

/** TEST ONLY: "customer" or "provider". Ignored when a login token exists. */
export async function setTestUser(role) {
  const next = role === "provider" ? "provider" : "customer";
  if (next === testUser) return;
  testUser = next;
  await disconnectChat(); // the live connection belongs to the old user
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

/** Shared by the other *Api.js files (same login token / test user). */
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
    /* empty body */
  }

  if (!res.ok) {
    throw new ApiError(data?.message || data?.title || "Something went wrong. Please try again.", {
      status: res.status,
    });
  }
  return data;
}

/* ------------------------------------------------------------------
 * Conversations
 * ------------------------------------------------------------------ */

/** { role: "Customer" | "Provider", id } */
export const getCurrentUser = () => request("GET", "/api/chat/me");

/**
 * My conversations, newest first:
 * [{ conversationId, customerId, customerName, providerId, providerName,
 *    lastMessageText, lastMessageSender, lastMessageAt, unreadCount }]
 */
export const getMyConversations = () => request("GET", "/api/chat/conversations");

/** Customer: open (or create) the chat with a store. Returns the conversation. */
export const openConversationWithStore = (providerId) =>
  request("POST", "/api/chat/conversations", { providerId });

/** Store owner: open (or create) the chat with a customer. Returns the conversation. */
export const openConversationWithCustomer = (customerId) =>
  request("POST", "/api/chat/conversations", { customerId });

/** { conversationId, customerName, providerName, autoReplyEnabled, ... } */
export const getConversation = (conversationId) =>
  request("GET", `/api/chat/conversations/${conversationId}`);

/* ------------------------------------------------------------------
 * Messages
 * ------------------------------------------------------------------ */

/**
 * Latest messages, oldest first:
 * [{ messageId, conversationId, senderType: "Customer"|"Provider"|"AI", senderId,
 *    messageText, bookingId, isAiGenerated, isRead, sentAt }]
 * To load older ones: getMessages(id, { beforeId: firstMessage.messageId })
 */
export const getMessages = (conversationId, { beforeId, limit = 50 } = {}) => {
  const query = new URLSearchParams({ limit: String(limit) });
  if (beforeId) query.set("beforeId", String(beforeId));
  return request("GET", `/api/chat/conversations/${conversationId}/messages?${query}`);
};

/**
 * Sends a message and returns it. The other side gets it live (onNewMessage).
 * bookingId: optional, to mention one of the customer's bookings with this store.
 * fromSuggestion: true when the store owner sends an AI suggestion.
 */
export const sendMessage = (conversationId, text, { bookingId, fromSuggestion = false } = {}) =>
  request("POST", `/api/chat/conversations/${conversationId}/messages`, {
    text,
    bookingId: bookingId ?? null,
    fromSuggestion,
  });

/** Marks the other side's messages as read. Returns { markedCount }. */
export const markAsRead = (conversationId) =>
  request("POST", `/api/chat/conversations/${conversationId}/read`);

/* ------------------------------------------------------------------
 * AI (store owner only)
 * ------------------------------------------------------------------ */

/** 3 suggested replies: ["...", "...", "..."] */
export const getReplySuggestions = async (conversationId) =>
  (await request("GET", `/api/chat/conversations/${conversationId}/suggestions`)).suggestions;

/** Is "AI replies for me" on? true / false */
export const getAutoReply = async () => (await request("GET", "/api/chat/auto-reply")).autoReplyEnabled;

/** Turn "AI replies for me" on or off. Returns the new value. */
export const setAutoReply = async (enabled) =>
  (await request("PUT", "/api/chat/auto-reply", { enabled })).autoReplyEnabled;

/* ------------------------------------------------------------------
 * Live updates (SignalR)
 * Every on...() function returns a function that stops listening:
 *
 *   useEffect(() => onNewMessage(id, (msg) => setMessages((m) => [...m, msg])), [id]);
 * ------------------------------------------------------------------ */

let connection = null;
let starting = null;
// conversationId -> how many listeners need it (we stay in the conversation while > 0)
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

    // After the connection comes back, join the open conversations again
    connection.onreconnected(() => {
      joinedConversations.forEach((_, id) => connection.invoke("JoinConversation", id).catch(() => {}));
    });
  }
  return connection;
}

/** Starts the live connection (the on...() functions call it for you). */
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

/** Closes the live connection. Call it on sign out (and after a new login). */
export async function disconnectChat() {
  const conn = connection;
  connection = null;
  joinedConversations.clear();
  if (conn) await conn.stop();
}

// Live events of one conversation only reach users who joined it on the server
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

/** New messages in one conversation (from both sides and from the AI). callback(message) */
export function onNewMessage(conversationId, callback) {
  return listenInConversation(conversationId, "MessageReceived", (message) => {
    if (message.conversationId === conversationId) callback(message);
  });
}

/** The other side read the messages of this conversation. callback(readerType) */
export function onMessagesRead(conversationId, callback) {
  return listenInConversation(conversationId, "MessagesRead", (id, readerType) => {
    if (id === conversationId) callback(readerType);
  });
}

/** The AI is writing an automatic reply: callback(true) when it starts, callback(false) when done. */
export function onAiTyping(conversationId, callback) {
  return listenInConversation(conversationId, "AiTyping", (id, isTyping) => {
    if (id === conversationId) callback(isTyping);
  });
}

/** Something changed in one of my conversations (new message): refresh the list / unread badge. */
export function onConversationUpdated(callback) {
  return listen("ConversationUpdated", (conversationId) => callback(conversationId));
}
