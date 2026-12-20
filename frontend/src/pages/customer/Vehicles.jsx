import { useState } from "react";
import { ErrorState, Section, Loading, useAsync, Table, Field } from "../../components/ui.jsx";
import { listVehicles, createVehicle, updateVehicle, deleteVehicle } from "../../customerApi.js";

const EMPTY = { brand: "", model: "", publishYear: "", vehicleNumber: "", vehicleCharacter: "" };
const THIS_YEAR = new Date().getFullYear();
const TYPES = ["Sedan", "Hatchback", "SUV", "Pickup", "Van", "Coupe", "Motorcycle", "Other"];

const pick = (row, camel, snake) => row[camel] ?? row[snake];

export default function Vehicles() {
  const vehicles = useAsync(() => listVehicles(), []);
  const rows = Array.isArray(vehicles.data) ? vehicles.data : [];

  const [form, setForm] = useState(EMPTY);
  const [editId, setEditId] = useState(null);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState(null);

  const set = (key) => (event) => setForm({ ...form, [key]: event.target.value });

  const reset = () => {
    setForm(EMPTY);
    setEditId(null);
  };

  const run = async (action, text) => {
    setBusy(true);
    setMessage("");
    setError(null);
    try {
      await action();
      setMessage(text);
      vehicles.reload();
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
      brand: form.brand.trim(),
      model: form.model.trim(),
      publishYear: form.publishYear ? Number(form.publishYear) : null,
      vehicleNumber: form.vehicleNumber.trim() || null,
      vehicleCharacter: form.vehicleCharacter || null,
    };
    const name = `${body.brand} ${body.model}`.trim();
    const ok = editId
      ? await run(() => updateVehicle(editId, body), `${name} updated.`)
      : await run(() => createVehicle(body), `${name} added to your cars.`);
    if (ok) reset();
  };

  const edit = (row) => {
    setEditId(pick(row, "vehicleId", "vehicle_id"));
    setForm({
      brand: row.brand ?? "",
      model: row.model ?? "",
      publishYear: String(pick(row, "publishYear", "publish_year") ?? ""),
      vehicleNumber: pick(row, "vehicleNumber", "vehicle_number") ?? "",
      vehicleCharacter: pick(row, "vehicleCharacter", "vehicle_character") ?? "",
    });
    setMessage("");
    setError(null);
    window.scrollTo({ top: 0, behavior: "smooth" });
  };

  const remove = (row) => {
    const name = `${row.brand ?? ""} ${row.model ?? ""}`.trim() || "this car";
    if (!window.confirm(`Remove ${name} from your cars?`)) return;
    run(() => deleteVehicle(pick(row, "vehicleId", "vehicle_id")), `${name} removed.`);
  };

  return (
    <>
      <Section title={editId ? "Edit car" : "Add a car"} sub="You need a car on your account to book a service.">
        {message ? <p className="notice notice-ok">{message}</p> : null}
        {error ? <ErrorState error={error} /> : null}
        <form className="form-grid" onSubmit={submit} autoComplete="off">
          <Field id="carBrand" label="Brand">
            <input id="carBrand" value={form.brand} onChange={set("brand")} placeholder="Toyota" maxLength={50} required />
          </Field>
          <Field id="carModel" label="Model">
            <input id="carModel" value={form.model} onChange={set("model")} placeholder="Corolla" maxLength={50} required />
          </Field>
          <Field id="carYear" label="Year">
            <input
              id="carYear"
              type="number"
              min="1950"
              max={THIS_YEAR + 1}
              step="1"
              value={form.publishYear}
              onChange={set("publishYear")}
              placeholder={String(THIS_YEAR - 3)}
            />
          </Field>
          <Field id="carPlate" label="Plate number">
            <input id="carPlate" value={form.vehicleNumber} onChange={set("vehicleNumber")} placeholder="ABC 1234" maxLength={30} />
          </Field>
          <Field id="carType" label="Type">
            <select id="carType" value={form.vehicleCharacter} onChange={set("vehicleCharacter")}>
              <option value="">Choose a type</option>
              {TYPES.map((type) => (
                <option key={type} value={type}>
                  {type}
                </option>
              ))}
              {form.vehicleCharacter && !TYPES.includes(form.vehicleCharacter) ? (
                <option value={form.vehicleCharacter}>{form.vehicleCharacter}</option>
              ) : null}
            </select>
          </Field>
          <div className="row-actions form-buttons">
            <button type="submit" className="btn btn-solid" disabled={busy}>
              {busy ? "Saving..." : editId ? "Save changes" : "Add car"}
            </button>
            {editId ? (
              <button type="button" className="btn btn-ghost" onClick={reset} disabled={busy}>
                Cancel
              </button>
            ) : null}
          </div>
        </form>
      </Section>

      <Section title="My cars" sub="Every car on your account.">
        {vehicles.loading ? <Loading label="Loading your cars" /> : null}
        {vehicles.error ? <ErrorState error={vehicles.error} onRetry={vehicles.reload} /> : null}
        {!vehicles.loading && !vehicles.error ? (
          <Table
            rows={rows}
            rowKey={(row) => pick(row, "vehicleId", "vehicle_id")}
            empty="No cars yet. Add your first car above."
            columns={[
              { key: "brand", label: "Brand" },
              { key: "model", label: "Model" },
              { key: "publishYear", label: "Year", render: (row) => pick(row, "publishYear", "publish_year") ?? "-" },
              { key: "vehicleNumber", label: "Plate", render: (row) => pick(row, "vehicleNumber", "vehicle_number") ?? "-" },
              { key: "vehicleCharacter", label: "Type", render: (row) => pick(row, "vehicleCharacter", "vehicle_character") ?? "-" },
              {
                key: "actions",
                label: "",
                render: (row) => (
                  <div className="row-actions">
                    <button type="button" className="btn btn-ghost btn-sm" onClick={() => edit(row)} disabled={busy}>
                      Edit
                    </button>
                    <button type="button" className="btn btn-ghost btn-sm" onClick={() => remove(row)} disabled={busy}>
                      Remove
                    </button>
                  </div>
                ),
              },
            ]}
          />
        ) : null}
      </Section>
    </>
  );
}
