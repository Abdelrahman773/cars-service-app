import { useCallback, useEffect, useState } from "react";
import { Section, Loading, ErrorState, Badge, statusTone, when } from "../../components/ui.jsx";
import ObjectTable, { totalOf } from "../../components/ObjectTable.jsx";
import {
  approveProvider,
  getProviderNotifications,
  listProviders,
  reactivateProvider,
  rejectProvider,
  suspendProvider,
} from "../../adminApi.js";

const STATUSES = ["", "Pending", "Approved", "Rejected", "Suspended"];
const PAGE_SIZE = 20;

export default function Providers() {
  const [status, setStatus] = useState("Pending");
  const [search, setSearch] = useState("");
  const [term, setTerm] = useState("");
  const [page, setPage] = useState(1);
  const [rows, setRows] = useState([]);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [notes, setNotes] = useState(null);
  const [noteFor, setNoteFor] = useState(null);
  const [message, setMessage] = useState("");

  const load = useCallback(() => {
    setLoading(true);
    setError(null);
    listProviders({ status, search: term, page, pageSize: PAGE_SIZE })
      .then((data) => setRows(Array.isArray(data) ? data : []))
      .catch((err) => setError(err))
      .finally(() => setLoading(false));
  }, [status, term, page]);

  useEffect(() => {
    load();
  }, [load]);

  const run = async (action, successText) => {
    setBusy(true);
    setMessage("");
    try {
      await action();
      setMessage(successText);
      load();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const showNotes = async (providerId) => {
    setNoteFor(providerId);
    setNotes(null);
    try {
      const data = await getProviderNotifications(providerId);
      setNotes(Array.isArray(data) ? data : []);
    } catch (err) {
      setError(err);
    }
  };

  const idOf = (row) => row.providerId ?? row.provider_id;

  const columns = [
    {
      key: "actions",
      label: "Actions",
      render: (row) => {
        const id = idOf(row);
        const current = row.approvalStatus ?? row.account_status ?? row.status;
        return (
          <div className="row-actions">
            {current === "Pending" || current === "Rejected" ? (
              <button type="button" className="btn btn-solid btn-sm" disabled={busy} onClick={() => run(() => approveProvider(id), `Store ${id} approved.`)}>
                Approve
              </button>
            ) : null}
            {current === "Pending" ? (
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                disabled={busy}
                onClick={() => {
                  const reason = window.prompt("Why is this store rejected?");
                  if (reason) run(() => rejectProvider(id, reason), `Store ${id} rejected.`);
                }}
              >
                Reject
              </button>
            ) : null}
            {current === "Approved" ? (
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                disabled={busy}
                onClick={() => {
                  const reason = window.prompt("Why is this store suspended?");
                  if (reason) run(() => suspendProvider(id, reason), `Store ${id} suspended.`);
                }}
              >
                Suspend
              </button>
            ) : null}
            {current === "Suspended" ? (
              <button type="button" className="btn btn-ghost btn-sm" disabled={busy} onClick={() => run(() => reactivateProvider(id), `Store ${id} reactivated.`)}>
                Reactivate
              </button>
            ) : null}
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => showNotes(id)}>
              History
            </button>
          </div>
        );
      },
    },
  ];

  const total = totalOf(rows);
  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));

  return (
    <Section
      title="Stores"
      sub={total ? `${total} store(s) for this filter` : undefined}
      actions={
        <>
          <select value={status} onChange={(event) => { setPage(1); setStatus(event.target.value); }}>
            {STATUSES.map((value) => (
              <option key={value || "all"} value={value}>
                {value || "All statuses"}
              </option>
            ))}
          </select>
          <form
            className="inline-form"
            onSubmit={(event) => {
              event.preventDefault();
              setPage(1);
              setTerm(search.trim());
            }}
          >
            <input value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Name or email" />
            <button type="submit" className="btn btn-ghost btn-sm">
              Search
            </button>
          </form>
        </>
      }
    >
      {message ? <p className="notice notice-ok">{message}</p> : null}
      {loading ? <Loading label="Loading stores" /> : null}
      {error ? <ErrorState error={error} onRetry={load} /> : null}
      {!loading && !error ? <ObjectTable rows={rows} empty="No stores for this filter." extra={columns} rowKey={(row) => idOf(row)} /> : null}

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

      {noteFor ? (
        <div className="drawer">
          <div className="drawer-head">
            <h3>Store {noteFor} history</h3>
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => { setNoteFor(null); setNotes(null); }}>
              Close
            </button>
          </div>
          {notes === null ? <Loading label="Loading the history" /> : null}
          {notes && notes.length === 0 ? <p className="state-line">No notifications for this store.</p> : null}
          {notes && notes.length > 0 ? (
            <ul className="feed">
              {notes.map((note, index) => (
                <li key={index} className="feed-item">
                  <div>
                    <p>{note.message ?? note.Message}</p>
                    <p className="feed-meta">{when(note.sentAt ?? note.sent_at)}</p>
                  </div>
                  <Badge tone={statusTone(note.status ?? note.Status)}>{note.status ?? note.Status ?? "-"}</Badge>
                </li>
              ))}
            </ul>
          ) : null}
        </div>
      ) : null}
    </Section>
  );
}
