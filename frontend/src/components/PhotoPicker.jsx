import { useEffect, useRef, useState } from "react";
import Avatar from "./Avatar.jsx";
import { shrinkImage } from "../lib/photos.js";

/**
 * Choose a picture. It is made small in the browser at once.
 * - onPick(blob|null): called with the small picture (or null when removed before saving)
 * - currentSrc: the saved picture, if any; onRemoveSaved: remove the saved picture
 */
export default function PhotoPicker({ name, currentSrc, onPick, onRemoveSaved, label = "Photo", shape = "circle", busy = false }) {
  const input = useRef(null);
  const [preview, setPreview] = useState(null);
  const [error, setError] = useState("");

  useEffect(() => () => preview && URL.revokeObjectURL(preview), [preview]);

  const choose = async (event) => {
    const file = event.target.files?.[0];
    event.target.value = "";
    if (!file) return;
    setError("");
    try {
      const blob = await shrinkImage(file);
      setPreview(URL.createObjectURL(blob));
      onPick(blob);
    } catch (err) {
      setError(err.message);
    }
  };

  const clearNew = () => {
    setPreview(null);
    onPick(null);
  };

  return (
    <div className="photo-picker">
      <Avatar src={preview || currentSrc} name={name} size={72} shape={shape} />
      <div className="photo-picker-side">
        <span className="photo-picker-label">{label}</span>
        <span className="row-actions">
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => input.current?.click()} disabled={busy}>
            {preview || currentSrc ? "Change" : "Choose a picture"}
          </button>
          {preview ? (
            <button type="button" className="btn btn-ghost btn-sm" onClick={clearNew} disabled={busy}>
              Undo
            </button>
          ) : currentSrc && onRemoveSaved ? (
            <button type="button" className="btn btn-ghost btn-sm" onClick={onRemoveSaved} disabled={busy}>
              Remove
            </button>
          ) : null}
        </span>
        <span className="hint">JPG, PNG or WEBP. It is made small before upload.</span>
        {error ? <span className="error">{error}</span> : null}
      </div>
      <input ref={input} type="file" accept="image/jpeg,image/png,image/webp" hidden onChange={choose} />
    </div>
  );
}
