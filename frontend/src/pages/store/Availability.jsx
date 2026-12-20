import { useState } from "react";
import { ErrorState, Section, Loading, useAsync } from "../../components/ui.jsx";
import { getHours, setHour } from "../../storeApi.js";

// yyyy-mm-dd of a date in the laptop's own time
const iso = (date) => {
  const pad = (n) => String(n).padStart(2, "0");
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
};
const addDays = (text, days) => {
  const [y, m, d] = text.split("-").map(Number);
  return iso(new Date(y, m - 1, d + days));
};
const hourLabel = (h) => {
  const suffix = h < 12 ? "AM" : "PM";
  const twelve = h % 12 === 0 ? 12 : h % 12;
  return `${twelve}:00 ${suffix}`;
};

// Hours are OPEN by default from 9 AM to 10 PM (the last booking starts at 9 PM).
// The owner clicks an hour to close it, or clicks a night hour to open it.
export default function Availability() {
  const today = iso(new Date());
  const [date, setDate] = useState(today);
  const day = useAsync(() => getHours(date), [date]);
  const hours = Array.isArray(day.data?.hours) ? day.data.hours : [];
  const from = day.data?.defaultOpenFrom ?? 9;
  const to = (day.data?.defaultOpenTo ?? 21) + 1;

  const [busyHour, setBusyHour] = useState(null);
  const [error, setError] = useState(null);

  const toggle = async (row) => {
    if (row.state === "booked" || row.isPast) return;
    setBusyHour(row.hour);
    setError(null);
    try {
      await setHour({ date, hour: row.hour, open: row.state !== "open" });
      day.reload();
    } catch (err) {
      setError(err);
    } finally {
      setBusyHour(null);
    }
  };

  const openCount = hours.filter((h) => h.state === "open" && !h.isPast).length;
  const bookedCount = hours.filter((h) => h.state === "booked").length;

  return (
    <Section
      title="Availability"
      sub={`Every day is open from ${hourLabel(from)} to ${hourLabel(to)} unless you close an hour. Click an hour to close it or open it.`}
      actions={
        <>
          <button type="button" className={`btn btn-sm ${date === today ? "btn-solid" : "btn-ghost"}`} onClick={() => setDate(today)}>
            Today
          </button>
          <button
            type="button"
            className={`btn btn-sm ${date === addDays(today, 1) ? "btn-solid" : "btn-ghost"}`}
            onClick={() => setDate(addDays(today, 1))}
          >
            Tomorrow
          </button>
          <button
            type="button"
            className="btn btn-ghost btn-sm"
            onClick={() => setDate(addDays(date, -1) < today ? today : addDays(date, -1))}
            aria-label="Previous day"
          >
            ‹
          </button>
          <input type="date" value={date} min={today} onChange={(event) => event.target.value && setDate(event.target.value)} />
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => setDate(addDays(date, 1))} aria-label="Next day">
            ›
          </button>
        </>
      }
    >
      <div className="hour-legend">
        <span>
          <i className="dot dot-free" /> Open (customers can book) · {openCount}
        </span>
        <span>
          <i className="dot dot-booked" /> Booked · {bookedCount}
        </span>
        <span>
          <i className="dot dot-closed" /> Closed
        </span>
      </div>

      {error ? <ErrorState error={error} /> : null}
      {day.loading && !day.data ? <Loading label="Loading the day" /> : null}
      {day.error ? <ErrorState error={day.error} onRetry={day.reload} /> : null}

      {!day.error && hours.length ? (
        <div className="hour-grid">
          {hours.map((row) => {
            const css = row.state === "open" ? "free" : row.state;
            const label =
              row.state === "booked"
                ? `Booked${row.customerName ? ` · ${row.customerName}` : ""}`
                : row.state === "open"
                  ? "Open"
                  : "Closed";
            return (
              <button
                key={row.hour}
                type="button"
                className={`hour hour-${css} ${row.isPast ? "hour-past" : ""}`}
                disabled={row.isPast || row.state === "booked" || busyHour !== null}
                onClick={() => toggle(row)}
                title={
                  row.isPast
                    ? "This hour has passed"
                    : row.state === "booked"
                      ? "A customer booked this hour"
                      : row.state === "open"
                        ? "Click to close this hour"
                        : "Click to open this hour"
                }
              >
                <b>{hourLabel(row.hour)}</b>
                <small>{busyHour === row.hour ? "Saving..." : label}</small>
              </button>
            );
          })}
        </div>
      ) : null}
    </Section>
  );
}
