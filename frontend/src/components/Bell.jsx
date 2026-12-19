import { useEffect, useState } from "react";
import { getUnreadCount, onNewNotification, disconnectNotifications } from "../notificationsApi.js";

export default function Bell({ href }) {
  const [count, setCount] = useState(0);

  useEffect(() => {
    let alive = true;
    getUnreadCount()
      .then((value) => {
        if (alive) setCount(value || 0);
      })
      .catch(() => {
        return;
      });
    const stop = onNewNotification(() => {
      getUnreadCount()
        .then((value) => setCount(value || 0))
        .catch(() => {
          return;
        });
    });
    return () => {
      alive = false;
      stop();
      disconnectNotifications();
    };
  }, []);

  return (
    <a className="bell" href={href} aria-label={`Notifications${count ? `, ${count} unread` : ""}`}>
      <svg className="bell-icon" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
        <path d="M18 8a6 6 0 1 0-12 0c0 6-2 7-2 7h16s-2-1-2-7" />
        <path d="M10.3 20a2 2 0 0 0 3.4 0" />
      </svg>
      {count > 0 ? <span className="bell-count">{count > 99 ? "99+" : count}</span> : null}
    </a>
  );
}
