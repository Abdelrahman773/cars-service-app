import { useState } from "react";
import StarRow, { StarPicker } from "../../components/StarRow.jsx";
import { ErrorState, Section, Loading, useAsync, Table, Badge, statusTone, money, day } from "../../components/ui.jsx";
import { listBookings, cancelBooking, listMyReviews, rateBooking, browseCentersMap } from "../../customerApi.js";
import { directionsUrl, hasPlace, searchUrl, toLatLng } from "../../lib/maps.js";

function hourLabel(time) {
  if (!time) return "";
  const text = String(time);
  const match = text.match(/(\d{1,2}):(\d{2})/);
  if (!match) return text;
  const h = Number(match[1]);
  const hour = h % 12 === 0 ? 12 : h % 12;
  return `${hour}:${match[2]} ${h < 12 ? "AM" : "PM"}`;
}

export default function CustomerBookings() {
  const bookings = useAsync(() => listBookings(), []);
  const rows = Array.isArray(bookings.data) ? bookings.data : [];
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState(null);
  const reviews = useAsync(() => listMyReviews(), []);
  const places = useAsync(() => browseCentersMap(), []);
  const placeOf = new Map((Array.isArray(places.data) ? places.data : []).map((c) => [c.centerId, c]));
  const directionsFor = (row) => {
    const c = placeOf.get(row.centerId ?? row.center_id);
    if (c && hasPlace(c)) return directionsUrl(toLatLng(c));
    const name = row.providerName ?? row.provider_name ?? "";
    const where = c ? [c.street, c.area, c.city].filter(Boolean).join(", ") : row.centerName ?? row.center_name ?? "";
    return searchUrl(`${name} ${where}`.trim());
  };
  const reviewOf = new Map((Array.isArray(reviews.data) ? reviews.data : []).map((r) => [r.bookingId, r]));

  // the "Rate" form for one completed booking
  const [rateFor, setRateFor] = useState(null);
  const [stars, setStars] = useState(0);
  const [comment, setComment] = useState("");
  const [rateBusy, setRateBusy] = useState(false);
  const [rateError, setRateError] = useState(null);

  const openRate = (row) => {
    setRateFor(row);
    setStars(0);
    setComment("");
    setRateError(null);
    setMessage("");
    window.scrollTo({ top: 0, behavior: "smooth" });
  };

  const sendRate = async (event) => {
    event.preventDefault();
    if (!rateFor || !stars) return;
    const id = rateFor.bookingId ?? rateFor.booking_id;
    setRateBusy(true);
    setRateError(null);
    try {
      await rateBooking(id, { rating: stars, comment: comment.trim() || null });
      setMessage(`Thanks! Your ${stars}-star review of ${rateFor.providerName ?? rateFor.provider_name ?? "the workshop"} was sent.`);
      setRateFor(null);
      reviews.reload();
    } catch (err) {
      setRateError(err);
    } finally {
      setRateBusy(false);
    }
  };

  const cancel = async (row) => {
    const id = row.bookingId ?? row.booking_id;
    if (!window.confirm(`Cancel booking #${id}?`)) return;
    setBusy(true);
    setMessage("");
    setError(null);
    try {
      await cancelBooking(id);
      setMessage(`Booking #${id} cancelled.`);
      bookings.reload();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Section
      title="My bookings"
      sub="Everything you booked, newest first."
      actions={
        <a className="btn btn-solid btn-sm" href="#/customer">
          Book a service
        </a>
      }
    >
      {message ? <p className="notice notice-ok">{message}</p> : null}
      {rateFor ? (
        <form className="rate-box" onSubmit={sendRate}>
          <div className="rate-box-head">
            <div>
              <h3>Rate {rateFor.providerName ?? rateFor.provider_name ?? "the workshop"}</h3>
              <p className="muted">
                {rateFor.serviceName ?? rateFor.service_name} · booking #{rateFor.bookingId ?? rateFor.booking_id}. You can rate a
                booking once.
              </p>
            </div>
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => setRateFor(null)} disabled={rateBusy}>
              Close
            </button>
          </div>
          <StarPicker value={stars} onChange={setStars} disabled={rateBusy} />
          <label className="rate-comment">
            <span>Tell others about it (optional)</span>
            <textarea
              rows={3}
              maxLength={1000}
              value={comment}
              onChange={(event) => setComment(event.target.value)}
              placeholder="How was the service, the time and the price?"
            />
          </label>
          {rateError ? <ErrorState error={rateError} /> : null}
          <div className="row-actions">
            <button type="submit" className="btn btn-solid" disabled={!stars || rateBusy}>
              {rateBusy ? "Sending..." : "Send review"}
            </button>
          </div>
        </form>
      ) : null}
      {error ? <ErrorState error={error} /> : null}
      {bookings.loading ? <Loading label="Loading your bookings" /> : null}
      {bookings.error ? <ErrorState error={bookings.error} onRetry={bookings.reload} /> : null}
      {!bookings.loading && !bookings.error ? (
        <Table
          rows={rows}
          rowKey={(row) => row.bookingId ?? row.booking_id}
          empty="No bookings yet. Find a workshop and book your first service."
          columns={[
            { key: "bookingId", label: "Booking", render: (row) => `#${row.bookingId ?? row.booking_id}` },
            { key: "serviceName", label: "Service", render: (row) => row.serviceName ?? row.service_name ?? "-" },
            {
              key: "providerName",
              label: "Workshop",
              render: (row) => {
                const id = row.providerId ?? row.provider_id;
                const name = row.providerName ?? row.provider_name ?? "-";
                return id ? <a href={`#/customer/shop/${id}`}>{name}</a> : name;
              },
            },
            { key: "car", label: "Car", render: (row) => [row.brand, row.model].filter(Boolean).join(" ") || "-" },
            {
              key: "scheduledDate",
              label: "When",
              render: (row) =>
                `${day(row.scheduledDate ?? row.scheduled_date)} ${hourLabel(row.scheduledTime ?? row.scheduled_time)}`.trim(),
            },
            { key: "price", label: "Price", render: (row) => money(row.price ?? row.total_price) },
            {
              key: "status",
              label: "Status",
              render: (row) => (
                <>
                  <Badge tone={statusTone(row.status)}>{row.status ?? "-"}</Badge>
                  {row.rejectionReason ?? row.rejection_reason ? (
                    <p className="muted">{row.rejectionReason ?? row.rejection_reason}</p>
                  ) : null}
                </>
              ),
            },
            {
              key: "actions",
              label: "",
              render: (row) => {
                if (row.status === "Pending" || row.status === "Accepted") {
                  return (
                    <div className="row-actions">
                      <a className="btn btn-ghost btn-sm" href={directionsFor(row)} target="_blank" rel="noreferrer">
                        Directions ↗
                      </a>
                      <button type="button" className="btn btn-ghost btn-sm" onClick={() => cancel(row)} disabled={busy}>
                        Cancel
                      </button>
                    </div>
                  );
                }
                if (row.status === "Completed") {
                  const mine = reviewOf.get(row.bookingId ?? row.booking_id);
                  if (mine) return <StarRow value={mine.rating} />;
                  if (reviews.loading) return null;
                  return (
                    <button type="button" className="btn btn-solid btn-sm" onClick={() => openRate(row)}>
                      ★ Rate
                    </button>
                  );
                }
                return null;
              },
            },
          ]}
        />
      ) : null}
    </Section>
  );
}
