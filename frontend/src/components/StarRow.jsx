// Read-only stars, e.g. <StarRow value={4} />
export default function StarRow({ value, size = "md" }) {
  const n = Math.round(Number(value) || 0);
  return (
    <span className={`star-row star-row-${size}`} role="img" aria-label={`${n} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((i) => (
        <span key={i} className={i <= n ? "star-on" : "star-off"} aria-hidden="true">
          ★
        </span>
      ))}
    </span>
  );
}

// Clickable 1-5 stars for writing a review
export function StarPicker({ value, onChange, disabled }) {
  const words = ["", "Bad", "Not good", "OK", "Good", "Excellent"];
  return (
    <div className="star-picker" role="radiogroup" aria-label="Your rating">
      {[1, 2, 3, 4, 5].map((i) => (
        <button
          key={i}
          type="button"
          role="radio"
          aria-checked={value === i}
          aria-label={`${i} star${i > 1 ? "s" : ""}`}
          className={i <= value ? "star-on" : "star-off"}
          disabled={disabled}
          onClick={() => onChange(i)}
        >
          ★
        </button>
      ))}
      <span className="star-word">{words[value] || "Choose stars"}</span>
    </div>
  );
}
