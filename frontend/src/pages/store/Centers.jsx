import { useState } from "react";
import { ErrorState, Section, Loading, useAsync, Table, Field, Badge } from "../../components/ui.jsx";
import { listCenters, createCenter, updateCenter, deleteCenter, getMyCentersMap, setCenterLocation } from "../../storeApi.js";
import PlacePicker from "../../components/PlacePicker.jsx";
import PhotoPicker from "../../components/PhotoPicker.jsx";
import Avatar from "../../components/Avatar.jsx";
import { hasPlace, toLatLng } from "../../lib/maps.js";
import { photoUrl, uploadCenterPhoto, deleteCenterPhoto } from "../../lib/photos.js";

const EMPTY = { centerName: "", contactInfo: "", street: "", city: "", area: "", unitNumber: "" };

export default function Centers() {
  const centers = useAsync(() => listCenters(), []);
  const rows = Array.isArray(centers.data) ? centers.data : [];
  const mapInfo = useAsync(() => getMyCentersMap(), []);
  const infoOf = new Map((Array.isArray(mapInfo.data) ? mapInfo.data : []).map((c) => [c.centerId, c]));
  const [place, setPlace] = useState(null); // { lat, lng } of the pin in the form
  const [photo, setPhoto] = useState(null); // new small picture chosen in the form
  const [pickerKey, setPickerKey] = useState(0);

  const [form, setForm] = useState(EMPTY);
  const [editId, setEditId] = useState(null);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState(null);

  const set = (key) => (event) => setForm({ ...form, [key]: event.target.value });

  const reset = () => {
    setForm(EMPTY);
    setEditId(null);
    setPlace(null);
    setPhoto(null);
    setPickerKey((k) => k + 1);
  };

  const run = async (action, text) => {
    setBusy(true);
    setMessage("");
    setError(null);
    try {
      await action();
      setMessage(text);
      centers.reload();
      mapInfo.reload();
      return true;
    } catch (err) {
      setError(err);
      return false;
    } finally {
      setBusy(false);
    }
  };

  const submit = async (event) => {
    event.preventDefault();
    const body = {
      centerName: form.centerName.trim(),
      contactInfo: form.contactInfo.trim(),
      street: form.street.trim(),
      city: form.city.trim(),
      area: form.area.trim(),
      unitNumber: form.unitNumber ? Number(form.unitNumber) : null,
    };
    const before = editId ? infoOf.get(editId) : null;
    const hadPlace = before && hasPlace(before);
    const ok = await run(async () => {
      let id = editId;
      if (editId) await updateCenter(editId, body);
      else {
        const created = await createCenter(body);
        id = created?.centerId ?? created?.center_id;
      }
      if (!id) return;
      // the pin on the map and the photo are saved right after the center itself
      if (place || hadPlace) await setCenterLocation(id, place);
      if (photo) await uploadCenterPhoto(id, photo);
    }, editId ? `Center "${body.centerName}" updated.` : `Center "${body.centerName}" added.`);
    if (ok) reset();
  };

  const edit = (row) => {
    setEditId(row.centerId);
    setForm({
      centerName: row.centerName ?? "",
      contactInfo: row.contactInfo ?? "",
      street: row.street ?? "",
      city: row.city ?? "",
      area: row.area ?? "",
      unitNumber: row.unitNumber ? String(row.unitNumber) : "",
    });
    const info = infoOf.get(row.centerId);
    setPlace(info && hasPlace(info) ? toLatLng(info) : null);
    setPhoto(null);
    setPickerKey((k) => k + 1);
    setMessage("");
    window.scrollTo({ top: 0, behavior: "smooth" });
  };

  const remove = (row) => {
    if (!window.confirm(`Close the center "${row.centerName}"? Customers will not be able to book it.`)) return;
    run(() => deleteCenter(row.centerId), `Center "${row.centerName}" closed.`);
  };

  return (
    <>
      <Section title={editId ? "Edit center" : "Add a center"} sub="The branches customers can drive to.">
        {message ? <p className="notice notice-ok">{message}</p> : null}
        {error ? <ErrorState error={error} /> : null}
        <form className="form-grid" onSubmit={submit}>
          <Field id="cName" label="Center name">
            <input id="cName" value={form.centerName} onChange={set("centerName")} placeholder="Nasr City branch" maxLength={100} required />
          </Field>
          <Field id="cPhone" label="Phone">
            <input id="cPhone" value={form.contactInfo} onChange={set("contactInfo")} placeholder="01012345678" maxLength={20} required />
          </Field>
          <Field id="cStreet" label="Street">
            <input id="cStreet" value={form.street} onChange={set("street")} placeholder="45 Makram Ebeid" maxLength={150} required />
          </Field>
          <Field id="cCity" label="City">
            <input id="cCity" value={form.city} onChange={set("city")} placeholder="Cairo" maxLength={60} required />
          </Field>
          <Field id="cArea" label="Area">
            <input id="cArea" value={form.area} onChange={set("area")} placeholder="Nasr City" maxLength={80} required />
          </Field>
          <Field id="cUnit" label="Building no. (optional)">
            <input id="cUnit" type="number" min="0" value={form.unitNumber} onChange={set("unitNumber")} />
          </Field>
          <div className="form-wide">
            <span className="photo-picker-label">Place on the map</span>
            <PlacePicker value={place} onChange={setPlace} disabled={busy} />
          </div>
          <div className="form-wide">
            <PhotoPicker
              key={`photo-${pickerKey}`}
              label="Branch photo (optional)"
              name={form.centerName || "Branch"}
              shape="square"
              busy={busy}
              currentSrc={editId ? photoUrl("center", editId, infoOf.get(editId)?.photoVersion) : null}
              onPick={setPhoto}
              onRemoveSaved={
                editId
                  ? () =>
                      run(() => deleteCenterPhoto(editId), "The branch photo was removed.").then(() => setPickerKey((k) => k + 1))
                  : undefined
              }
            />
          </div>
          <div className="row-actions form-buttons">
            <button type="submit" className="btn btn-solid" disabled={busy}>
              {busy ? "Saving..." : editId ? "Save changes" : "Add center"}
            </button>
            {editId ? (
              <button type="button" className="btn btn-ghost" onClick={reset} disabled={busy}>
                Cancel
              </button>
            ) : null}
          </div>
        </form>
      </Section>

      <Section title="Your centers">
        {centers.loading ? <Loading label="Loading your centers" /> : null}
        {centers.error ? <ErrorState error={centers.error} onRetry={centers.reload} /> : null}
        {!centers.loading && !centers.error ? (
          <Table
            rows={rows}
            empty="No centers yet. Add your first one above."
            rowKey={(row) => row.centerId}
            columns={[
              {
                key: "centerName",
                label: "Center",
                render: (row) => (
                  <span className="cell-with-pic">
                    <Avatar src={photoUrl("center", row.centerId, infoOf.get(row.centerId)?.photoVersion)} name={row.centerName} size={36} shape="square" />
                    {row.centerName ?? "-"}
                  </span>
                ),
              },
              { key: "contactInfo", label: "Phone", render: (row) => row.contactInfo ?? "-" },
              {
                key: "address",
                label: "Address",
                render: (row) => [row.street, row.area, row.city].filter(Boolean).join(", ") || "-",
              },
              {
                key: "map",
                label: "Map",
                render: (row) =>
                  hasPlace(infoOf.get(row.centerId)) ? <Badge tone="ok">On the map</Badge> : <Badge tone="warn">Not set</Badge>,
              },
              {
                key: "active",
                label: "Open",
                render: (row) => (row.isActive ? <Badge tone="ok">Yes</Badge> : <Badge tone="bad">Closed</Badge>),
              },
              {
                key: "actions",
                label: "Actions",
                render: (row) =>
                  row.isActive ? (
                    <div className="row-actions">
                      <button type="button" className="btn btn-ghost btn-sm" disabled={busy} onClick={() => edit(row)}>
                        Edit
                      </button>
                      <button type="button" className="btn btn-ghost btn-sm" disabled={busy} onClick={() => remove(row)}>
                        Close
                      </button>
                    </div>
                  ) : null,
              },
            ]}
          />
        ) : null}
      </Section>
    </>
  );
}
