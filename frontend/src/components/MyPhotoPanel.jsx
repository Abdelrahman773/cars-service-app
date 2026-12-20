import { useEffect, useState } from "react";
import PhotoPicker from "./PhotoPicker.jsx";
import { ErrorState } from "./ui.jsx";
import { deleteMyPhoto, getMyPhoto, photoUrl, uploadMyPhoto } from "../lib/photos.js";

// "My photo" for the signed-in customer (profile picture) or store owner (store photo)
export default function MyPhotoPanel({ name, label = "Photo", shape = "circle" }) {
  const [info, setInfo] = useState(null);
  const [picked, setPicked] = useState(null);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState(null);
  const [key, setKey] = useState(0);

  const load = () =>
    getMyPhoto()
      .then(setInfo)
      .catch(() => setInfo(null));
  useEffect(() => {
    load();
  }, []);

  const src = info?.hasPhoto ? photoUrl(info.kind, info.id, info.version) : null;

  const act = async (fn, text) => {
    setBusy(true);
    setError(null);
    setMessage("");
    try {
      await fn();
      setMessage(text);
      setPicked(null);
      setKey((k) => k + 1);
      await load();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="my-photo">
      {message ? <p className="notice notice-ok">{message}</p> : null}
      {error ? <ErrorState error={error} /> : null}
      <PhotoPicker
        key={key}
        name={name}
        label={label}
        shape={shape}
        busy={busy}
        currentSrc={src}
        onPick={setPicked}
        onRemoveSaved={() => act(deleteMyPhoto, "The photo was removed.")}
      />
      {picked ? (
        <div className="row-actions">
          <button type="button" className="btn btn-solid btn-sm" disabled={busy} onClick={() => act(() => uploadMyPhoto(picked), "The photo was saved.")}>
            {busy ? "Saving..." : "Save photo"}
          </button>
        </div>
      ) : null}
    </div>
  );
}
