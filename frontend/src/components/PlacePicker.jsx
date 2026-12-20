import { useMemo, useState } from "react";
import MapView from "./MapView.jsx";
import { getMyPlace } from "../lib/maps.js";

// The store owner clicks on the map to put the branch pin. value = { lat, lng } or null
export default function PlacePicker({ value, onChange, disabled }) {
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const markers = useMemo(() => (value ? [{ id: "pick", lat: value.lat, lng: value.lng, kind: "pick", title: "Branch" }] : []), [value]);

  const useMine = async () => {
    setBusy(true);
    setError("");
    try {
      onChange(await getMyPlace());
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="place-picker">
      <div className="place-picker-bar">
        <span className="muted">
          {value ? `Pin at ${value.lat.toFixed(5)}, ${value.lng.toFixed(5)}` : "Click on the map where the branch is."}
        </span>
        <span className="row-actions">
          <button type="button" className="btn btn-ghost btn-sm" onClick={useMine} disabled={disabled || busy}>
            {busy ? "Finding you..." : "Use my current location"}
          </button>
          {value ? (
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => onChange(null)} disabled={disabled}>
              Remove pin
            </button>
          ) : null}
        </span>
      </div>
      {error ? <p className="error">{error}</p> : null}
      <MapView markers={markers} onMapClick={disabled ? undefined : onChange} height={300} fit={false} />
    </div>
  );
}
