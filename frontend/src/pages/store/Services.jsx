import { useEffect, useState } from "react";
import { ErrorState, Section, Loading, useAsync, Table, Field, Badge, money } from "../../components/ui.jsx";
import { listStoreCategories } from "../../api.js";
import { listServices, createService, updateService, deleteService } from "../../storeApi.js";

const EMPTY = { name: "", description: "", price: "", duration: "", categoryId: "" };

export default function Services() {
  const services = useAsync(() => listServices(), []);
  const categories = useAsync(() => listStoreCategories(), []);
  const rows = Array.isArray(services.data) ? services.data : [];
  const cats = Array.isArray(categories.data) ? categories.data : [];

  const [form, setForm] = useState(EMPTY);
  const [editId, setEditId] = useState(null);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState(null);

  // first store type as the default choice
  useEffect(() => {
    if (!form.categoryId && cats.length) setForm((f) => ({ ...f, categoryId: String(cats[0].categoryId) }));
  }, [cats, form.categoryId]);

  const set = (key) => (event) => setForm({ ...form, [key]: event.target.value });

  const reset = () => {
    setForm({ ...EMPTY, categoryId: cats.length ? String(cats[0].categoryId) : "" });
    setEditId(null);
  };

  const run = async (action, text) => {
    setBusy(true);
    setMessage("");
    setError(null);
    try {
      await action();
      setMessage(text);
      services.reload();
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
      name: form.name.trim(),
      description: form.description.trim() || null,
      price: Number(form.price),
      duration: form.duration ? Number(form.duration) : null,
      categoryId: Number(form.categoryId),
    };
    const ok = editId
      ? await run(() => updateService(editId, body), `Service "${body.name}" updated.`)
      : await run(() => createService(body), `Service "${body.name}" added.`);
    if (ok) reset();
  };

  const edit = (row) => {
    setEditId(row.serviceId);
    setForm({
      name: row.name ?? "",
      description: row.description ?? "",
      price: String(row.price ?? ""),
      duration: row.duration ? String(row.duration) : "",
      categoryId: String(row.categoryId ?? ""),
    });
    setMessage("");
    window.scrollTo({ top: 0, behavior: "smooth" });
  };

  const remove = (row) => {
    if (!window.confirm(`Remove "${row.name}"? Customers will not see it any more.`)) return;
    run(() => deleteService(row.serviceId), `Service "${row.name}" removed.`);
  };

  return (
    <>
      <Section title={editId ? "Edit service" : "Add a service"} sub="What your workshop offers and what it costs.">
        {message ? <p className="notice notice-ok">{message}</p> : null}
        {error ? <ErrorState error={error} /> : null}
        <form className="form-grid" onSubmit={submit}>
          <Field id="svcName" label="Service name">
            <input id="svcName" value={form.name} onChange={set("name")} placeholder="Oil change" maxLength={100} required />
          </Field>
          <Field id="svcPrice" label="Price (EGP)">
            <input id="svcPrice" type="number" min="0" step="0.01" value={form.price} onChange={set("price")} placeholder="350" required />
          </Field>
          <Field id="svcDuration" label="Time (minutes)">
            <input id="svcDuration" type="number" min="1" step="1" value={form.duration} onChange={set("duration")} placeholder="45" />
          </Field>
          <Field id="svcCategory" label="Type">
            <select id="svcCategory" value={form.categoryId} onChange={set("categoryId")} required>
              {cats.map((c) => (
                <option key={c.categoryId} value={c.categoryId}>
                  {c.categoryName}
                </option>
              ))}
            </select>
          </Field>
          <Field id="svcDescription" label="Description (optional)">
            <input id="svcDescription" value={form.description} onChange={set("description")} placeholder="Engine oil and filter" />
          </Field>
          <div className="row-actions form-buttons">
            <button type="submit" className="btn btn-solid" disabled={busy}>
              {busy ? "Saving..." : editId ? "Save changes" : "Add service"}
            </button>
            {editId ? (
              <button type="button" className="btn btn-ghost" onClick={reset} disabled={busy}>
                Cancel
              </button>
            ) : null}
          </div>
        </form>
      </Section>

      <Section title="Your services">
        {services.loading ? <Loading label="Loading your services" /> : null}
        {services.error ? <ErrorState error={services.error} onRetry={services.reload} /> : null}
        {!services.loading && !services.error ? (
          <Table
            rows={rows}
            empty="No services yet. Add your first one above."
            rowKey={(row) => row.serviceId}
            columns={[
              { key: "name", label: "Service", render: (row) => row.name ?? "-" },
              { key: "description", label: "Description", render: (row) => row.description || "-" },
              { key: "category", label: "Type", render: (row) => row.categoryName ?? "-" },
              { key: "price", label: "Price", render: (row) => money(row.price) },
              { key: "duration", label: "Minutes", render: (row) => row.duration ?? "-" },
              { key: "bookings", label: "Bookings", render: (row) => row.bookingsCount ?? 0 },
              {
                key: "active",
                label: "Shown to customers",
                render: (row) => (row.isActive ? <Badge tone="ok">Yes</Badge> : <Badge tone="bad">Removed</Badge>),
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
                        Remove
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
