// Logo mark: a magnifying glass (تدور, "you'll search") whose lens holds a
// car with its headlights on, throwing light rays (نور, "we'll light it up").
export default function Logo({ className = "logo-mark" }) {
  return (
    <svg className={className} viewBox="0 0 64 64" fill="none" aria-hidden="true">
      <g stroke="var(--plate-deep)" strokeWidth="3" strokeLinecap="round">
        <path d="M27 9V4M41.8 14.4L45 10.6M12.2 14.4L9 10.6" />
      </g>
      <circle cx="27" cy="32" r="17" fill="var(--plate)" stroke="currentColor" strokeWidth="4.5" />
      <path d="M40.4 45.4L55 60" stroke="currentColor" strokeWidth="7" strokeLinecap="round" />
      <path d="M18 32Q20 23 27 23Q34 23 36 32Z" fill="var(--on-plate)" />
      <path d="M21 32Q22 26 27 26Q32 26 33 32Z" fill="var(--plate)" />
      <rect x="15" y="32" width="24" height="7" rx="3" fill="var(--on-plate)" />
      <circle cx="19.5" cy="35.5" r="2" fill="#fff" />
      <circle cx="34.5" cy="35.5" r="2" fill="#fff" />
      <rect x="24" y="34.6" width="6" height="1.6" rx=".8" fill="var(--plate)" />
    </svg>
  );
}
