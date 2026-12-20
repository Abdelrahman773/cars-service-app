import { useEffect, useState } from "react";

export function initials(name) {
  return (
    String(name || "?")
      .split(/[\s@._-]+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((w) => w[0])
      .join("")
      .toUpperCase() || "?"
  );
}

// A round (or square) picture with the name's first letters when there is no picture.
export default function Avatar({ src, name, size = 42, shape = "circle", className = "" }) {
  const [broken, setBroken] = useState(false);
  useEffect(() => setBroken(false), [src]);
  const style = { width: size, height: size, fontSize: Math.max(11, Math.round(size * 0.36)) };
  if (src && !broken) {
    return <img className={`avatar avatar-${shape} ${className}`} style={style} src={src} alt="" onError={() => setBroken(true)} />;
  }
  return (
    <span className={`avatar avatar-${shape} avatar-letters ${className}`} style={style} aria-hidden="true">
      {initials(name)}
    </span>
  );
}
