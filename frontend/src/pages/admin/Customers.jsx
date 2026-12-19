import { useCallback, useEffect, useState } from "react";
import { Section, Loading, ErrorState, Badge, statusTone } from "../../components/ui.jsx";
import ObjectTable, { totalOf } from "../../components/ObjectTable.jsx";
import { getCustomerBookings, listCustomers, restoreCustomer, softDeleteCustomer, unlockCustomer } from "../../adminApi.js";

const PAGE_SIZE = 20;

export default function Customers() {
  const [search, setSearch] = useState("");
  const [term, setTerm] = useState("");
  const [includeDeleted, setIncludeDeleted] = useState(false);
  const [page, setPage] = useState(1);
  const [rows, setRows] = useState([]);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [historyFor, setHistoryFor] = useState(null);
  const [history, setHistory] = useState(null);

  const load = useCallback(() => {
    setLoading(true);
    setError(null);
    listCustomers({ search: term, includeDeleted, page, pageSize: PAGE_SIZE })
      .then((data) => setRows(Array.isArray(data) ? data : []))
      .catch((err) => setError(err))
      .finally(() => setLoading(false));
  }, [term, includeDeleted, page]);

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

  const openHistory = async (customerId) => {
    setHistoryFor(customerId);
    setHistory(null);
    try {
      const data = await getCustomerBookings(customerId);
      setHistory(Array.isArray(data) ? data : []);
    } catch (err) {
      setError(err);
    }
  };

  const idOf = (row) => row.customerId ?? row.customer_id;

  const extra = [
    {
      key: "actions",
      label: "Actions",
      render: (row) => {
        const id = idOf(row);
        const deleted = row.isDeleted ?? row.is_deleted ?? row.deletedAt ?? row.deleted_at;
        return (
          <div className="row-actions">
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => openHistory(id)}>
              Bookings
            </button>
            <button type="button" className="btn btn-ghost btn-sm" disabled={busy} onClick={() => run(() => unlockCustomer(id), `Customer ${id} unlocked.`)}>
              Unlock
            </button>
            {deleted ? (
              <button type="button" className="btn btn-solid btn-sm" disabled={busy} onClick={() => run(() => restoreCustomer(id), `Customer ${id} restored.`)}>
                Restore
              </button>
            ) : (
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                disabled={busy}
                onClick={() => {
                  const reason = window.prompt("Why is this customer deleted?");
                  if (reason !== null) run(() => softDeleteCustomer(id, reason), `Customer ${id} deleted.`);
                }}
              >
                Delete
              </button>
            )}
          </div>
        );
      },
    },
  ];

  const total = totalOf(rows);
  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));

  return (
    <Section
      title="Customers"
      sub={total ? `${total} customer(s) for this filter` : undefined}
      actions={
        <>
          <label className="check">
            <input
              type="checkbox"
              checked={includeDeleted}
              onChange={(event) => {
                setPage(1);
                setIncludeDeleted(event.target.checked);
              }}
            />
            Include deleted
          </label>
          <form
            className="inline-form"
            onSubmit={(event) => {
              event.preventDefault();
              setPage(1);
              setTerm(search.trim());
            }}
          >
            <input value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Name, email or phone" />
            <button type="submit" className="btn btn-ghost btn-sm">
              Search
            </button>
          </form>
        </>
      }
    >
      {message ? <p className="notice notice-ok">{message}</p> : null}
      {loading ? <Loading label="Loading customers" /> : null}
      {error ? <ErrorState error={error} onRetry={load} /> : null}
      {!loading && !error ? <ObjectTable rows={rows} empty="No customers for this filter." extra={extra} rowKey={(row) => idOf(row)} /> : null}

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

      {historyFor ? (
        <div className="drawer">
          <div className="drawer-head">
            <h3>Bookings of customer {historyFor}</h3>
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => { setHistoryFor(null); setHistory(null); }}>
              Close
            </button>
          </div>
          {history === null ? <Loading label="Loading bookings" /> : null}
          {history ? <ObjectTable rows={history} empty="This customer has no bookings." /> : null}
          {history && history.length > 0 ? <Badge tone={statusTone(history[0]?.status)}>{history.length} booking(s)</Badge> : null}
        </div>
      ) : null}
    </Section>
  );
}
