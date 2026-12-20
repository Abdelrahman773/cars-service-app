import { useCallback, useEffect, useRef, useState } from "react";
import { ErrorState, Loading, Section, Empty, when } from "../components/ui.jsx";
import {
  getAutoReply,
  getConversation,
  getMessages,
  getMyConversations,
  getReplySuggestions,
  markAsRead,
  onAiTyping,
  onConversationUpdated,
  onMessagesRead,
  onNewMessage,
  openConversationWithCustomer,
  openConversationWithStore,
  sendMessage,
  setAutoReply,
} from "../chatApi.js";
import Avatar from "../components/Avatar.jsx";
import { photoUrlMaybe } from "../lib/photos.js";

export default function ChatPage({ session, openStoreId }) {
  const isStore = session?.role === "Provider";
  const [conversations, setConversations] = useState([]);
  const [listError, setListError] = useState(null);
  const [loadingList, setLoadingList] = useState(true);
  const [activeId, setActiveId] = useState(null);
  const [details, setDetails] = useState(null);
  const [messages, setMessages] = useState([]);
  const [messagesError, setMessagesError] = useState(null);
  const [loadingMessages, setLoadingMessages] = useState(false);
  const [draft, setDraft] = useState("");
  const [sending, setSending] = useState(false);
  const [sendError, setSendError] = useState("");
  const [aiTyping, setAiTyping] = useState(false);
  const [suggestions, setSuggestions] = useState([]);
  const [suggestError, setSuggestError] = useState("");
  const [autoReply, setAutoReplyValue] = useState(null);
  const [newPeerId, setNewPeerId] = useState("");
  const [opening, setOpening] = useState(false);
  const endRef = useRef(null);
  const listRef = useRef(null);
  const [suggesting, setSuggesting] = useState(false);

  const loadList = useCallback(() => {
    setLoadingList(true);
    setListError(null);
    getMyConversations()
      .then((rows) => {
        const list = Array.isArray(rows) ? rows : [];
        setConversations(list);
        setActiveId((current) => current ?? list[0]?.conversationId ?? null);
      })
      .catch((err) => setListError(err))
      .finally(() => setLoadingList(false));
  }, []);

  useEffect(() => {
    loadList();
  }, [loadList]);

  // Came from the "Message" button on a store page (#/customer/chat?store=ID):
  // open (or reuse) the chat with that store and show it.
  useEffect(() => {
    if (isStore || !openStoreId) return undefined;
    let alive = true;
    setOpening(true);
    openConversationWithStore(openStoreId)
      .then((conversation) => {
        if (!alive) return;
        loadList();
        if (conversation?.conversationId) setActiveId(conversation.conversationId);
        window.history.replaceState(null, "", "#/customer/chat");
      })
      .catch((err) => {
        if (alive) setListError(err);
      })
      .finally(() => {
        if (alive) setOpening(false);
      });
    return () => {
      alive = false;
    };
  }, [openStoreId, isStore, loadList]);

  useEffect(() => {
    if (!isStore) return;
    getAutoReply()
      .then((value) => setAutoReplyValue(Boolean(value)))
      .catch(() => setAutoReplyValue(null));
  }, [isStore]);

  const loadMessages = useCallback(
    (conversationId) => {
      if (!conversationId) return;
      setLoadingMessages(true);
      setMessagesError(null);
      setSuggestions([]);
      setSuggestError("");
      Promise.all([getConversation(conversationId), getMessages(conversationId, { limit: 50 })])
        .then(([info, rows]) => {
          setDetails(info);
          setMessages(Array.isArray(rows) ? rows : []);
          markAsRead(conversationId).catch(() => undefined);
        })
        .catch((err) => setMessagesError(err))
        .finally(() => setLoadingMessages(false));
    },
    []
  );

  useEffect(() => {
    loadMessages(activeId);
  }, [activeId, loadMessages]);

  useEffect(() => {
    if (!activeId) return undefined;
    const stopNew = onNewMessage(activeId, (message) => {
      setMessages((current) => (current.some((item) => item.messageId === message.messageId) ? current : [...current, message]));
      markAsRead(activeId).catch(() => undefined);
    });
    const stopTyping = onAiTyping(activeId, (typing) => setAiTyping(Boolean(typing)));
    const stopRead = onMessagesRead(activeId, () => {
      setMessages((current) => current.map((item) => ({ ...item, isRead: true })));
    });
    const stopUpdated = onConversationUpdated(() => loadList());
    return () => {
      stopNew();
      stopTyping();
      stopRead();
      stopUpdated();
    };
  }, [activeId, loadList]);

  // keep the newest message in view by scrolling the message box only
  // (scrollIntoView also scrolled the whole page, which made the page jump)
  useEffect(() => {
    const box = listRef.current;
    if (box) box.scrollTop = box.scrollHeight;
  }, [messages, aiTyping]);

  const submit = async (event) => {
    event.preventDefault();
    const text = draft.trim();
    if (!text || !activeId) return;
    setSending(true);
    setSendError("");
    try {
      const message = await sendMessage(activeId, text);
      setMessages((current) => (current.some((item) => item.messageId === message.messageId) ? current : [...current, message]));
      setDraft("");
      setSuggestions([]);
      loadList();
    } catch (err) {
      setSendError(err?.message || "The message did not go out.");
    } finally {
      setSending(false);
    }
  };

  const askSuggestions = async () => {
    if (!activeId || suggesting) return;
    setSuggestError("");
    setSuggestions([]);
    setSuggesting(true);
    try {
      const rows = await getReplySuggestions(activeId);
      setSuggestions(Array.isArray(rows) ? rows : []);
    } catch (err) {
      setSuggestError(err?.message || "The AI suggestions are not available.");
    } finally {
      setSuggesting(false);
    }
  };

  const toggleAutoReply = async () => {
    try {
      const value = await setAutoReply(!autoReply);
      setAutoReplyValue(Boolean(value));
    } catch (err) {
      setSuggestError(err?.message || "Could not change the automatic replies.");
    }
  };

  const startConversation = async (event) => {
    event.preventDefault();
    const id = Number(newPeerId);
    if (!id) return;
    setOpening(true);
    setListError(null);
    try {
      const conversation = isStore ? await openConversationWithCustomer(id) : await openConversationWithStore(id);
      setNewPeerId("");
      loadList();
      if (conversation?.conversationId) setActiveId(conversation.conversationId);
    } catch (err) {
      setListError(err);
    } finally {
      setOpening(false);
    }
  };

  const active = conversations.find((item) => item.conversationId === activeId) || null;
  const peerName = isStore ? active?.customerName : active?.providerName;

  return (
    <Section
      title="Messages"
      sub={isStore ? "Talk to your customers, with AI suggestions when you want them." : "Talk to the workshop that is handling your car."}
    >
      <div className="chat">
        <div className="chat-list">
          {/* No search / "open by id" any more: a customer starts a chat only from the
              "Message" button on a store page, and a store only replies. */}
          <p className="hint chat-new">
            {isStore
              ? "Customers appear here as soon as they write to you. Only a customer can start a chat."
              : "To talk to a new workshop, open it from Workshops and press Message."}
          </p>

          {loadingList ? <Loading label="Loading conversations" /> : null}
          {listError ? <ErrorState error={listError} onRetry={loadList} /> : null}
          {!loadingList && !listError && conversations.length === 0 ? <Empty>No conversations yet.</Empty> : null}
          <ul className="conv">
            {conversations.map((conversation) => {
              const name = isStore ? conversation.customerName : conversation.providerName;
              return (
                <li key={conversation.conversationId}>
                  <button
                    type="button"
                    className={`conv-item ${conversation.conversationId === activeId ? "is-active" : ""}`}
                    onClick={() => setActiveId(conversation.conversationId)}
                  >
                    <span className="conv-name">
                      <Avatar
                        src={isStore ? photoUrlMaybe("customer", conversation.customerId) : photoUrlMaybe("store", conversation.providerId)}
                        name={name}
                        size={28}
                        shape={isStore ? "circle" : "square"}
                      />
                      {name || `Conversation ${conversation.conversationId}`}
                    </span>
                    <span className="conv-last">{conversation.lastMessageText || "No messages yet"}</span>
                    <span className="conv-meta">
                      {conversation.lastMessageAt ? when(conversation.lastMessageAt) : ""}
                      {conversation.unreadCount ? <span className="conv-unread">{conversation.unreadCount}</span> : null}
                    </span>
                  </button>
                </li>
              );
            })}
          </ul>
        </div>

        <div className="chat-main">
          {!activeId ? (
            <Empty>Pick a conversation on the left.</Empty>
          ) : (
            <>
              <div className="chat-head">
                <div>
                  <h3>{peerName || `Conversation ${activeId}`}</h3>
                  <p className="muted">
                    Conversation #{activeId}
                    {details?.createdAt ? ` . opened ${when(details.createdAt)}` : ""}
                  </p>
                </div>
                {isStore && autoReply !== null ? (
                  <label className="check">
                    <input type="checkbox" checked={autoReply} onChange={toggleAutoReply} />
                    AI replies for me
                  </label>
                ) : null}
              </div>

              {loadingMessages ? <Loading label="Loading messages" /> : null}
              {messagesError ? <ErrorState error={messagesError} onRetry={() => loadMessages(activeId)} /> : null}

              <ul className="msgs" ref={listRef}>
                {messages.map((message) => {
                  // the AI answers for the store, so on the store's screen its messages are on the store's side
                  const mine = isStore
                    ? message.senderType === "Provider" || message.senderType === "AI"
                    : message.senderType === "Customer";
                  const ai = message.senderType === "AI" || message.isAiGenerated;
                  return (
                    <li key={message.messageId} className={`msg ${mine ? "is-mine" : ""} ${ai ? "is-ai" : ""}`}>
                      <p className="msg-text">{message.messageText}</p>
                      <p className="msg-meta">
                        {ai ? (isStore ? "AI for you" : "AI") : mine ? "You" : message.senderType}
                        {message.sentAt ? ` . ${when(message.sentAt)}` : ""}
                      </p>
                    </li>
                  );
                })}
                {messages.length === 0 && !loadingMessages && !messagesError ? <li className="state-line">No messages yet. Say hello.</li> : null}
                {aiTyping ? <li className="msg is-ai is-typing">The AI is writing...</li> : null}
                <li ref={endRef} />
              </ul>

              {isStore ? (
                <div className="suggest">
                  <button type="button" className="btn btn-ghost btn-sm" onClick={askSuggestions} disabled={suggesting} aria-busy={suggesting}>
                    {suggesting ? (
                      <>
                        <span className="spinner" aria-hidden="true" /> Thinking...
                      </>
                    ) : (
                      "Suggest a reply"
                    )}
                  </button>
                  {suggesting ? <span className="muted suggest-wait">The AI is writing 3 replies, this can take a few seconds.</span> : null}
                  {suggestError ? <span className="error">{suggestError}</span> : null}
                  {suggestions.map((suggestion, index) => (
                    <button key={index} type="button" className="suggestion" onClick={() => setDraft(suggestion)}>
                      {suggestion}
                    </button>
                  ))}
                </div>
              ) : null}

              <form className="composer" onSubmit={submit}>
                <textarea
                  value={draft}
                  onChange={(event) => setDraft(event.target.value)}
                  rows={2}
                  placeholder="Write a message"
                  maxLength={2000}
                />
                <button type="submit" className="btn btn-solid" disabled={sending || !draft.trim()}>
                  {sending ? "Sending..." : "Send"}
                </button>
              </form>
              {sendError ? <p className="error">{sendError}</p> : null}
            </>
          )}
        </div>
      </div>
    </Section>
  );
}
