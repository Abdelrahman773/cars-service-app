import { useCallback, useEffect, useState } from "react";
import { Section, Loading, ErrorState, Field } from "../../components/ui.jsx";
import ObjectTable from "../../components/ObjectTable.jsx";
import { createAdmin, listAdmins, setAdminActive, updateAdmin } from "../../adminApi.js";

const EMPTY = { adminName: "", email: "", password: "", isSuperAdmin: false };

export default function Admins() {
  const [rows, setRows] = useState([]);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [values, setValues] = useState(EMPTY);

  const load = useCallback(() => {
    setLoading(true);
    setError(null);
    listAdmins()
      .then((data) => setRows(Array.isArray(data) ? data : []))
      .catch((err) => setError(err))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const run = async (action, successText) => {
    setBusy(true);
    setMessage("");
    try {
      await action();
      setMessage(successText);
      load();
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const submit = async (event) => {
    event.preventDefault();
    await run(
      () =>
        createAdmin({
          adminName: values.adminName.trim(),
          email: values.email.trim(),
          password: values.password,
          isSuperAdmin: Boolean(values.isSuperAdmin),
        }),
      "Administrator created."
    );
    setValues(EMPTY);
  };

  const idOf = (row) => row.administratorId ?? row.administrator_id;

  const extra = [
    {
      key: "actions",
      label: "Actions",
      render: (row) => {
        const id = idOf(row);
        const active = row.isActive ?? row.is_active;
        return (
          <div className="row-actions">
            <button
              type="button"
              className="btn btn-ghost btn-sm"
              disabled={busy}
              onClick={() => {
                const name = window.prompt("New name", row.adminName ?? row.addmin_name ?? "");
                if (name === null) return;
                const email = window.prompt("New email", row.email ?? "");
                if (email === null) return;
                run(() => updateAdmin(id, { adminName: name, email }), `Administrator ${id} updated.`);
              }}
            >
              Edit
            </button>
            <button type="button" className="btn btn-ghost btn-sm" disabled={busy} onClick={() => run(() => setAdminActive(id, !active), `Administrator ${id} ${active ? "turned off" : "turned on"}.`)}>
              {active ? "Turn off" : "Turn on"}
            </button>
          </div>
        );
      },
    },
  ];

  return (
    <>
      <Section title="Administrators" sub="Only a super admin can create one or turn an account on and off.">
        {message ? <p className="notice notice-ok">{message}</p> : null}
        {loading ? <Loading label="Loading administrators" /> : null}
        {error ? <ErrorState error={error} onRetry={load} /> : null}
        {!loading && !error ? <ObjectTable rows={rows} empty="No administrators returned." extra={extra} rowKey={(row) => idOf(row)} /> : null}
      </Section>

      <Section title="Add an administrator">
        <form className="form-grid" onSubmit={submit} autoComplete="off">
          <Field id="adminName" label="Name">
            <input id="adminName" value={values.adminName} onChange={(event) => setValues({ ...values, adminName: event.target.value })} required />
          </Field>
          <Field id="email" label="Email">
            <input id="email" type="email" autoComplete="off" value={values.email} onChange={(event) => setValues({ ...values, email: event.target.value })} required />
          </Field>
          <Field id="password" label="Password">
            <input id="password" type="password" autoComplete="new-password" placeholder="At least 8 characters" value={values.password} onChange={(event) => setValues({ ...values, password: event.target.value })} minLength={8} required />
          </Field>
          <label className="check">
            <input type="checkbox" checked={values.isSuperAdmin} onChange={(event) => setValues({ ...values, isSuperAdmin: event.target.checked })} />
            Super admin
          </label>
          <button type="submit" className="btn btn-solid" disabled={busy}>
            {busy ? "Saving..." : "Create administrator"}
          </button>
        </form>
      </Section>
    </>
  );
}
