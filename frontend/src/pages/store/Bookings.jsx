import { useState } from "react";
import { ErrorState, Section, Loading, useAsync, Table, Badge, statusTone, money, day } from "../../components/ui.jsx";
import { listBookings, acceptBooking, rejectBooking, startBooking, completeBooking } from "../../storeApi.js";

const STATUSES = ["", "Pending", "Accepted", "In Progress", "Completed", "Rejected", "Cancelled"];
const time = (value) => (value ? String(value).slice(0, 5) : "-");

export default function StoreBookings() {
  const [status, setStatus] = useState("");
  const bookings = useAsync(() => listBookings({ status }), [status]);
  const rows = Array.isArray(bookings.data) ? bookings.data : [];

  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState(null);

  const run = async (action, text) => {
    setBusy(true);
    setMessage("");
    setError(null);
    try {
      await action();
      setMessage(text);
      bookings.reload();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const actionsFor = (row) => {
    const id = row.bookingId;
    switch (row.status) {
      case "Pending":
        return (
          <>
            <button type="button" className="btn btn-solid btn-sm" disabled={busy} onClick={() => run(() => acceptBooking(id), `Booking #${id} accepted. The customer was told.`)}>
              Accept
            </button>
            <button
              type="button"
              className="btn btn-ghost btn-sm"
              disabled={busy}
              onClick={() => {
                const reason = window.prompt("Why are you rejecting this booking? The customer will see it.");
                if (reason && reason.trim()) run(() => rejectBooking(id, reason.trim()), `Booking #${id} rejected. The customer was told.`);
              }}
            >
              Reject
            </button>
          </>
        );
      case "Accepted":
        return (
          <button type="button" className="btn btn-solid btn-sm" disabled={busy} onClick={() => run(() => startBooking(id), `Work on booking #${id} started.`)}>
            Start work
          </button>
        );
      case "In Progress":
        return (
          <button type="button" className="btn btn-solid btn-sm" disabled={busy} onClick={() => run(() => completeBooking(id), `Booking #${id} is done.`)}>
            Finish
          </button>
        );
      default:
        return <span className="muted">-</span>;
    }
  };

  return (
    <Section
      title="Bookings"
      sub="Accept, start and finish the jobs customers booked. The customer gets a notification at every step."
      actions={
        <select value={status} onChange={(event) => setStatus(event.target.value)} aria-label="Show bookings by status">
          {STATUSES.map((value) => (
            <option key={value || "all"} value={value}>
              {value || "All bookings"}
            </option>
          ))}
        </select>
      }
    >
      {message ? <p className="notice notice-ok">{message}</p> : null}
      {error ? <ErrorState error={error} /> : null}
      {bookings.loading ? <Loading label="Loading store bookings" /> : null}
      {bookings.error ? <ErrorState error={bookings.error} onRetry={bookings.reload} /> : null}
      {!bookings.loading && !bookings.error ? (
        <Table
          rows={rows}
          empty={status ? `No ${status.toLowerCase()} bookings.` : "No bookings yet. They appear here when customers book you."}
          rowKey={(row) => row.bookingId}
          columns={[
            { key: "bookingId", label: "Booking", render: (row) => `#${row.bookingId}` },
            {
              key: "customer",
              label: "Customer",
              render: (row) => (
                <>
                  {row.customerName ?? "-"}
                  {row.customerPhone ? <div className="muted">{row.customerPhone}</div> : null}
                </>
              ),
            },
            {
              key: "car",
              label: "Car",
              render: (row) => (
                <>
                  {[row.brand, row.model].filter(Boolean).join(" ") || "-"}
                  {row.vehicleNumber ? <div className="muted">{row.vehicleNumber}</div> : null}
                </>
              ),
            },
            { key: "service", label: "Service", render: (row) => row.serviceName ?? "-" },
            { key: "center", label: "Center", render: (row) => row.centerName ?? "-" },
            { key: "when", label: "Date", render: (row) => `${day(row.scheduledDate)} ${time(row.scheduledTime)}` },
            { key: "price", label: "Price", render: (row) => money(row.price) },
            {
              key: "status",
              label: "Status",
              render: (row) => (
                <>
                  <Badge tone={statusTone(row.status)}>{row.status ?? "-"}</Badge>
                  {row.rejectionReason ? <div className="muted">{row.rejectionReason}</div> : null}
                </>
              ),
            },
            { key: "actions", label: "Actions", render: (row) => <div className="row-actions">{actionsFor(row)}</div> },
          ]}
        />
      ) : null}
    </Section>
  );
}
