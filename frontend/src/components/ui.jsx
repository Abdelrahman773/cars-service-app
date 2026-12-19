import { useCallback, useEffect, useRef, useState } from "react";

export function useAsync(load, deps = []) {
  const [state, setState] = useState({ data: null, error: null, loading: true });
  const alive = useRef(true);
  const run = useCallback(() => {
    setState((s) => ({ ...s, loading: true, error: null }));
    Promise.resolve()
      .then(load)
      .then((data) => {
        if (alive.current) setState({ data, error: null, loading: false });
      })
      .catch((error) => {
        if (alive.current) setState({ data: null, error, loading: false });
      });
  }, deps);

  useEffect(() => {
    alive.current = true;
    run();
    return () => {
      alive.current = false;
    };
  }, [run]);

  return { ...state, reload: run };
}

export function Loading({ label = "Loading" }) {
  return <p className="state-line">{label}...</p>;
}

export function ErrorState({ error, onRetry }) {
  return (
    <div className="notice notice-error" role="alert">
      <strong>{error?.message || "Something went wrong."}</strong>
      {error?.status ? <span className="notice-meta">HTTP {error.status}</span> : null}
      {onRetry ? (
        <button type="button" className="btn btn-ghost btn-sm" onClick={onRetry}>
          Try again
        </button>
      ) : null}
    </div>
  );
}

export function Empty({ children }) {
  return <p className="state-line">{children}</p>;
}

export function Section({ title, sub, actions, children }) {
  return (
    <section className="panel">
      <div className="panel-head">
        <div>
          <h2>{title}</h2>
          {sub ? <p className="muted">{sub}</p> : null}
        </div>
        {actions ? <div className="panel-actions">{actions}</div> : null}
      </div>
      {children}
    </section>
  );
}

export function Badge({ tone = "plain", children }) {
  return <span className={`badge badge-${tone}`}>{children}</span>;
}

export function statusTone(value) {
  const text = String(value || "").toLowerCase();
  if (text === "approved" || text === "completed" || text === "active" || text === "confirmed" || text === "resolved") return "ok";
  if (text === "pending" || text === "in review" || text === "in progress" || text === "unread") return "warn";
  if (text === "rejected" || text === "suspended" || text === "cancelled" || text === "canceled" || text === "open" || text === "failed") return "bad";
  return "plain";
}

export function Table({ columns, rows, rowKey, empty = "Nothing here yet." }) {
  if (!rows || rows.length === 0) return <Empty>{empty}</Empty>;
  return (
    <div className="table-wrap">
      <table className="table">
        <thead>
          <tr>
            {columns.map((column) => (
              <th key={column.key} scope="col">
                {column.label}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, index) => (
            <tr key={rowKey ? rowKey(row, index) : index}>
              {columns.map((column) => (
                <td key={column.key}>{column.render ? column.render(row) : formatCell(row[column.key])}</td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

export function formatCell(value) {
  if (value === null || value === undefined || value === "") return <span className="muted">-</span>;
  if (typeof value === "boolean") return value ? "Yes" : "No";
  if (typeof value === "object") return JSON.stringify(value);
  return String(value);
}

export function money(value) {
  if (value === null || value === undefined || value === "") return "-";
  const number = Number(value);
  if (Number.isNaN(number)) return String(value);
  return `EGP ${number.toLocaleString("en-EG", { maximumFractionDigits: 2 })}`;
}

export function when(value) {
  if (!value) return "-";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return String(value);
  return date.toLocaleString("en-GB", { dateStyle: "medium", timeStyle: "short" });
}

export function day(value) {
  if (!value) return "-";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return String(value);
  return date.toLocaleDateString("en-GB", { dateStyle: "medium" });
}

export function Field({ id, label, error, hint, children }) {
  return (
    <div className={`field ${error ? "has-error" : ""}`}>
      <label htmlFor={id}>{label}</label>
      {children}
      {error ? (
        <p className="error" role="alert">
          {error}
        </p>
      ) : hint ? (
        <p className="hint">{hint}</p>
      ) : null}
    </div>
  );
}

export function GapNotice({ title, endpoints, procedures, error }) {
  return (
    <div className="gap">
      <h3>{title}</h3>
      <p>
        The backend does not expose this screen yet, so nothing is loaded and no data is invented. The screen is wired to the
        endpoints below and will show live data as soon as a controller answers them.
      </p>
      <dl className="gap-list">
        {endpoints ? (
          <div>
            <dt>Endpoint the screen calls</dt>
            <dd>
              <code>{endpoints}</code>
            </dd>
          </div>
        ) : null}
        {procedures ? (
          <div>
            <dt>Stored procedure ready in SQL</dt>
            <dd>
              <code>{procedures}</code>
            </dd>
          </div>
        ) : null}
        {error ? (
          <div>
            <dt>Answer from the API</dt>
            <dd>
              <code>
                HTTP {error.status || "?"} {error.message}
              </code>
            </dd>
          </div>
        ) : null}
      </dl>
    </div>
  );
}
