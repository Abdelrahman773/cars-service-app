import { useCallback, useEffect, useState } from "react";
import { Section, Loading, ErrorState, Field, money } from "../../components/ui.jsx";
import ObjectTable, { Facts } from "../../components/ObjectTable.jsx";
import {
  getCommissionHistory,
  getCommissionRate,
  getCommissionReport,
  getProviderEarnings,
  setCommissionRate,
} from "../../adminApi.js";

export default function Commission() {
  const [rate, setRate] = useState(null);
  const [rateError, setRateError] = useState(null);
  const [history, setHistory] = useState([]);
  const [report, setReport] = useState(null);
  const [reportError, setReportError] = useState(null);
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const [form, setForm] = useState({ ratePercent: "", note: "" });
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [providerId, setProviderId] = useState("");
  const [earnings, setEarnings] = useState(null);
  const [earningsError, setEarningsError] = useState(null);

  const loadRate = useCallback(() => {
    getCommissionRate()
      .then((data) => {
        setRate(data);
        setForm((current) => ({ ...current, ratePercent: String(data?.ratePercent ?? data?.rate_percent ?? "") }));
      })
      .catch((err) => setRateError(err));
  }, []);

  const loadReport = useCallback(() => {
    setReportError(null);
    getCommissionReport({ from, to })
      .then((data) => setReport(data))
      .catch((err) => setReportError(err));
  }, [from, to]);

  useEffect(() => {
    loadRate();
    getCommissionHistory()
      .then((data) => setHistory(Array.isArray(data) ? data : []))
      .catch((err) => setRateError(err));
  }, [loadRate]);

  useEffect(() => {
    loadReport();
  }, [loadReport]);

  const save = async (event) => {
    event.preventDefault();
    setBusy(true);
    setMessage("");
    try {
      await setCommissionRate(Number(form.ratePercent), form.note.trim() || null);
      setMessage("Commission rate saved. It applies to new bookings only.");
      loadRate();
      getCommissionHistory()
        .then((data) => setHistory(Array.isArray(data) ? data : []))
        .catch(() => undefined);
    } catch (err) {
      setRateError(err);
    } finally {
      setBusy(false);
    }
  };

  const loadEarnings = async (event) => {
    event.preventDefault();
    const id = Number(providerId);
    if (!id) return;
    setEarningsError(null);
    setEarnings(null);
    try {
      setEarnings(await getProviderEarnings(id, { from, to }));
    } catch (err) {
      setEarningsError(err);
    }
  };

  return (
    <>
      <Section title="Commission rate" sub="A percentage of every new booking, kept by the platform.">
        {rateError ? <ErrorState error={rateError} onRetry={loadRate} /> : null}
        {rate ? <Facts value={rate} /> : null}
        <form className="form-grid" onSubmit={save}>
          <Field id="ratePercent" label="Rate percent">
            <input
              id="ratePercent"
              inputMode="decimal"
              value={form.ratePercent}
              onChange={(event) => setForm({ ...form, ratePercent: event.target.value.replace(/[^0-9.]/g, "") })}
              required
            />
          </Field>
          <Field id="note" label="Note (optional)">
            <input id="note" value={form.note} onChange={(event) => setForm({ ...form, note: event.target.value })} maxLength={200} />
          </Field>
          <button type="submit" className="btn btn-solid" disabled={busy}>
            {busy ? "Saving..." : "Save the rate"}
          </button>
        </form>
        {message ? <p className="notice notice-ok">{message}</p> : null}
      </Section>

      <Section title="Rate history">
        <ObjectTable rows={history} empty="No rate changes recorded." />
      </Section>

      <Section
        title="Commission report"
        sub="Last 30 days unless you pick a period."
        actions={
          <div className="filters">
            <input type="date" value={from} onChange={(event) => setFrom(event.target.value)} aria-label="From date" />
            <input type="date" value={to} onChange={(event) => setTo(event.target.value)} aria-label="To date" />
          </div>
        }
      >
        {reportError ? <ErrorState error={reportError} onRetry={loadReport} /> : null}
        {report?.totals ? (
          <>
            <h3 className="sub-head">Totals</h3>
            <Facts value={report.totals} />
          </>
        ) : null}
        {report?.byProvider ? (
          <>
            <h3 className="sub-head">By store</h3>
            <ObjectTable rows={report.byProvider} empty="No bookings in this period." />
          </>
        ) : null}
        {!reportError && !report ? <Loading label="Loading the report" /> : null}
      </Section>

      <Section title="Store earnings" sub="What one store earned and what the platform kept.">
        <form className="inline-form" onSubmit={loadEarnings}>
          <input
            value={providerId}
            onChange={(event) => setProviderId(event.target.value.replace(/[^0-9]/g, ""))}
            placeholder="Store id"
            inputMode="numeric"
            aria-label="Store id"
          />
          <button type="submit" className="btn btn-ghost btn-sm">
            Load earnings
          </button>
        </form>
        {earningsError ? <ErrorState error={earningsError} onRetry={() => undefined} /> : null}
        {earnings?.summary ? (
          <>
            <h3 className="sub-head">Summary</h3>
            <Facts value={earnings.summary} />
          </>
        ) : null}
        {earnings?.bookings ? <ObjectTable rows={earnings.bookings} empty="No bookings for this store." /> : null}
      </Section>
    </>
  );
}
