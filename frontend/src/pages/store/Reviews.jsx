import { ErrorState, Section, Loading, useAsync, day } from "../../components/ui.jsx";
import { listReviews } from "../../storeApi.js";
import StarRow from "../../components/StarRow.jsx";

const pick = (row, ...keys) => {
  for (const key of keys) if (row?.[key] !== undefined && row?.[key] !== null) return row[key];
  return undefined;
};

// What customers said about the store (written after a completed booking).
export default function StoreReviews() {
  const data = useAsync(() => listReviews(), []);
  const rows = Array.isArray(data.data?.reviews) ? data.data.reviews : [];
  const summary = data.data?.summary || {};
  const count = Number(pick(summary, "reviewCount", "review_count") ?? rows.length) || 0;
  const avg = Number(pick(summary, "averageRating", "average_rating") ?? 0);
  const bars = [
    [5, pick(summary, "fiveStar", "five_star")],
    [4, pick(summary, "fourStar", "four_star")],
    [3, pick(summary, "threeStar", "three_star")],
    [2, pick(summary, "twoStar", "two_star")],
    [1, pick(summary, "oneStar", "one_star")],
  ];

  return (
    <Section title="Reviews" sub="What customers said after their booking was completed.">
      {data.loading && !data.data ? <Loading label="Loading reviews" /> : null}
      {data.error ? <ErrorState error={data.error} onRetry={data.reload} /> : null}

      {!data.error && data.data ? (
        <>
          <div className="review-summary">
            <div className="review-avg">
              <strong>{count ? avg.toFixed(1) : "–"}</strong>
              <StarRow value={avg} size="lg" />
              <span className="muted">{count === 1 ? "1 review" : `${count} reviews`}</span>
            </div>
            <div className="review-bars">
              {bars.map(([stars, value]) => {
                const n = Number(value) || 0;
                return (
                  <div key={stars} className="review-bar">
                    <span>{stars}★</span>
                    <i>
                      <b style={{ width: count ? `${(n / count) * 100}%` : 0 }} />
                    </i>
                    <span className="muted">{n}</span>
                  </div>
                );
              })}
            </div>
          </div>

          {rows.length === 0 ? (
            <p className="state-line">No reviews yet. Customers can rate you after a booking is completed.</p>
          ) : (
            <ul className="review-list">
              {rows.map((r) => (
                <li key={pick(r, "reviewId", "review_id")} className="review-item">
                  <div className="review-item-head">
                    <strong>{pick(r, "customerName", "customer_name") || "Customer"}</strong>
                    <StarRow value={r.rating} />
                  </div>
                  <p className="muted review-meta">
                    {pick(r, "serviceName", "service_name") || "Service"}
                    {pick(r, "bookingId", "booking_id") ? ` · booking #${pick(r, "bookingId", "booking_id")}` : ""} ·{" "}
                    {day(pick(r, "reviewDate", "review_date"))}
                  </p>
                  {pick(r, "reviewComment", "review_comment") ? (
                    <p className="review-text">{pick(r, "reviewComment", "review_comment")}</p>
                  ) : null}
                </li>
              ))}
            </ul>
          )}
        </>
      ) : null}
    </Section>
  );
}
