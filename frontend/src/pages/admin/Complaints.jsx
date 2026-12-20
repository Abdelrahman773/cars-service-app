import { useCallback, useEffect, useState } from "react";
import { Section, Loading, ErrorState } from "../../components/ui.jsx";
import ObjectTable, { totalOf, Facts } from "../../components/ObjectTable.jsx";
import { getComplaint, listComplaints, resolveComplaint, updateComplaintStatus } from "../../adminApi.js";

const STATUSES = ["", "Open", "In Review", "Resolved"];
const PAGE_SIZE = 20;

export default function Complaints() {
  const [status, setStatus] = useState("Open");
  const [page, setPage] = useState(1);
  const [rows, setRows] = useState([]);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [openId, setOpenId] = useState(null);
  const [detail, setDetail] = useState(null);

  const load = useCallback(() => {
    setLoading(true);
    setError(null);
    listComplaints({ status, page, pageSize: PAGE_SIZE })
      .then((data) => setRows(Array.isArray(data) ? data : []))
      .catch((err) => setError(err))
      .finally(() => setLoading(false));
  }, [status, page]);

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

  const open = async (complaintId) => {
    setOpenId(complaintId);
    setDetail(null);
    try {
      setDetail(await getComplaint(complaintId));
    } catch (err) {
      setError(err);
    }
  };

  const idOf = (row) => row.complaintId ?? row.complaint_id;

  const extra = [
    {
      key: "actions",
      label: "Actions",
      render: (row) => {
        const id = idOf(row);
        // Open -> In Review -> Resolved: only show the steps that are still possible
        const current = row.complaintStatus ?? row.complaint_status ?? "Open";
        return (
          <div className="row-actions">
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => open(id)}>
              View details
            </button>
            {current === "Open" ? (
              <button type="button" className="btn btn-ghost btn-sm" disabled={busy} onClick={() => run(() => updateComplaintStatus(id, "In Review"), `Complaint ${id} moved to In Review.`)}>
                In review
              </button>
            ) : null}
            {current !== "Resolved" ? (
              <button
                type="button"
                className="btn btn-solid btn-sm"
                disabled={busy}
                onClick={() => {
                  const note = window.prompt("How was this complaint resolved?");
                  if (note) run(() => resolveComplaint(id, note), `Complaint ${id} resolved.`);
                }}
              >
                Resolve
              </button>
            ) : null}
          </div>
        );
      },
    },
  ];

  const total = totalOf(rows);
  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));

  return (
    <Section
      title="Complaints"
      sub={total ? `${total} complaint(s) for this filter` : undefined}
      actions={
        <select value={status} onChange={(event) => { setPage(1); setStatus(event.target.value); }}>
          {STATUSES.map((value) => (
            <option key={value || "all"} value={value}>
              {value || "All statuses"}
            </option>
          ))}
        </select>
      }
    >
      {message ? <p className="notice notice-ok">{message}</p> : null}
      {loading ? <Loading label="Loading complaints" /> : null}
      {error ? <ErrorState error={error} onRetry={load} /> : null}
      {!loading && !error ? <ObjectTable rows={rows} empty="No complaints for this filter." extra={extra} rowKey={(row) => idOf(row)} /> : null}

      {pages > 1 ? (
        <div className="pager">
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => setPage((value) => Math.max(1, value - 1))} disabled={page === 1}>
            Previous
          </button>
          <span className="muted">
            Page {page} of {pages}
          </span>
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => setPage((value) => Math.min(pages, value + 1))} disabled={page >= pages}>
            Next
          </button>
        </div>
      ) : null}

      {openId ? (
        <div className="drawer">
          <div className="drawer-head">
            <h3>Complaint {openId}</h3>
            <button type="button" className="btn btn-ghost btn-sm" onClick={() => { setOpenId(null); setDetail(null); }}>
              Close
            </button>
          </div>
          {detail === null ? <Loading label="Loading the complaint" /> : <Facts value={detail} />}
        </div>
      ) : null}
    </Section>
  );
}
