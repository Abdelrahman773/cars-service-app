import { useCallback, useEffect, useState } from "react";
import { ErrorState, Loading, Section, Badge, when, statusTone, Empty } from "../components/ui.jsx";
import {
  getMyNotifications,
  markAllNotificationsRead,
  markNotificationRead,
} from "../notificationsApi.js";

const PAGE_SIZE = 20;

export default function NotificationsPage() {
  const [page, setPage] = useState(1);
  const [unreadOnly, setUnreadOnly] = useState(false);
  const [data, setData] = useState(null);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);

  const load = useCallback(() => {
    setLoading(true);
    setError(null);
    getMyNotifications({ unreadOnly, page, pageSize: PAGE_SIZE })
      .then((result) => setData(result))
      .catch((err) => setError(err))
      .finally(() => setLoading(false));
  }, [page, unreadOnly]);

  useEffect(() => {
    load();
  }, [load]);

  const markOne = async (notificationId) => {
    setBusy(true);
    try {
      await markNotificationRead(notificationId);
      load();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const markAll = async () => {
    setBusy(true);
    try {
      await markAllNotificationsRead();
      load();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const items = data?.items ?? [];
  const total = data?.total ?? 0;
  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));

  return (
    <Section
      title="Notifications"
      sub={data ? `${total} in total` : undefined}
      actions={
        <>
          <label className="check">
            <input
              type="checkbox"
              checked={unreadOnly}
              onChange={(event) => {
                setPage(1);
                setUnreadOnly(event.target.checked);
              }}
            />
            Unread only
          </label>
          <button type="button" className="btn btn-ghost btn-sm" onClick={markAll} disabled={busy || items.length === 0}>
            Mark all read
          </button>
        </>
      }
    >
      {loading ? <Loading label="Loading notifications" /> : null}
      {error ? <ErrorState error={error} onRetry={load} /> : null}
      {!loading && !error && items.length === 0 ? <Empty>No notifications yet.</Empty> : null}
      {items.length > 0 ? (
        <ul className="feed">
          {items.map((item) => (
            <li key={item.notificationId} className={item.isRead ? "feed-item" : "feed-item is-unread"}>
              <div>
                <p>{item.message}</p>
                <p className="feed-meta">
                  {when(item.sentAt)}
                  {item.type ? <span className="dot">.</span> : null}
                  {item.type ? `${item.type}${item.relatedId ? ` #${item.relatedId}` : ""}` : null}
                </p>
              </div>
              <div className="feed-actions">
                <Badge tone={statusTone(item.status)}>{item.status || (item.isRead ? "Read" : "Unread")}</Badge>
                {!item.isRead ? (
                  <button type="button" className="btn btn-ghost btn-sm" onClick={() => markOne(item.notificationId)} disabled={busy}>
                    Mark read
                  </button>
                ) : null}
              </div>
            </li>
          ))}
        </ul>
      ) : null}
      {pages > 1 ? (
        <div className="pager">
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => setPage((value) => Math.max(1, value - 1))} disabled={page === 1}>
            Previous
          </button>
          <span className="muted">
            Page {page} of {pages}
          </span>
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => setPage((value) => Math.min(pages, value + 1))} disabled={page >= pages}>
            Next
          </button>
        </div>
      ) : null}
    </Section>
  );
}
