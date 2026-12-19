import { useCallback, useEffect, useState } from "react";
import { Section, Loading, ErrorState } from "../../components/ui.jsx";
import ObjectTable, { totalOf } from "../../components/ObjectTable.jsx";
import { getBookingCommission, listBookings } from "../../adminApi.js";

const STATUSES = ["", "Pending", "Confirmed", "Accepted", "In Progress", "Completed", "Cancelled", "Rejected"];
const PAGE_SIZE = 20;

export default function AdminBookings() {
  const [status, setStatus] = useState("");
  const [providerId, setProviderId] = useState("");
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const [page, setPage] = useState(1);
  const [rows, setRows] = useState([]);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [commission, setCommission] = useState(null);
  const [commissionFor, setCommissionFor] = useState(null);

  const load = useCallback(() => {
    setLoading(true);
    setError(null);
    listBookings({ status, providerId, from, to, page, pageSize: PAGE_SIZE })
      .then((data) => setRows(Array.isArray(data) ? data : []))
      .catch((err) => setError(err))
      .finally(() => setLoading(false));
  }, [status, providerId, from, to, page]);

  useEffect(() => {
    load();
  }, [load]);

  const showCommission = async (bookingId) => {
    setCommissionFor(bookingId);
    setCommission(null);
    try {
      setCommission(await getBookingCommission(bookingId));
    } catch (err) {
      setError(err);
    }
  };

  const idOf = (row) => row.bookingId ?? row.booking_id;

  const extra = [
    {
      key: "actions",
      label: "Commission",
      render: (row) => (
        <button type="button" className="btn btn-ghost btn-sm" onClick={() => showCommission(idOf(row))}>
          Calculate
        </button>
      ),
    },
  ];

  const total = totalOf(rows);
  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));

  return (
    <Section
      title="Bookings"
      sub={total ? `${total} booking(s) for this filter` : undefined}
      actions={
        <div className="filters">
          <select value={status} onChange={(event) => { setPage(1); setStatus(event.target.value); }}>
            {STATUSES.map((value) => (
              <option key={value || "all"} value={value}>
                {value || "All statuses"}
              </option>
            ))}
          </select>
          <input
            value={providerId}
            onChange={(event) => { setPage(1); setProviderId(event.target.value.replace(/[^0-9]/g, "")); }}
            placeholder="Store id"
            inputMode="numeric"
          />
          <input type="date" value={from} onChange={(event) => { setPage(1); setFrom(event.target.value); }} aria-label="From date" />
          <input type="date" value={to} onChange={(event) => { setPage(1); setTo(event.target.value); }} aria-label="To date" />
        </div>
      }
    >
      {loading ? <Loading label="Loading bookings" /> : null}
      {error ? <ErrorState error={error} onRetry={load} /> : null}
      {!loading && !error ? <ObjectTable rows={rows} empty="No bookings for this filter." extra={extra} rowKey={(row) => idOf(row)} /> : null}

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

      {commissionFor ? (
        <div className="drawer">
          <div className="drawer-head">
            <h3>Commission for booking {commissionFor}</h3>
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => { setCommissionFor(null); setCommission(null); }}>
              Close
            </button>
          </div>
          {commission === null ? <Loading label="Calculating" /> : <ObjectTable rows={[commission]} />}
        </div>
      ) : null}
    </Section>
  );
}
