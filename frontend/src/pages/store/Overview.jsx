import { Section, Badge, statusTone, Loading, ErrorState, useAsync, GapNotice, when } from "../../components/ui.jsx";
import { request } from "../../api.js";
import { STORE_ENDPOINTS, STORE_PROCEDURES, getDashboard } from "../../storeApi.js";

export default function StoreOverview({ session }) {
  const status = useAsync(() => request("GET", "/api/auth/provider/status"), []);
  const dashboard = useAsync(() => getDashboard(), []);

  const data = status.data;
  const approval = data?.approvalStatus || session?.user?.approvalStatus;

  return (
    <>
      <Section title={data?.serviceName || session?.user?.name || "Your store"} sub="Approval status comes from the store owner API.">
        {status.loading ? <Loading label="Loading your store status" /> : null}
        {status.error ? <ErrorState error={status.error} onRetry={status.reload} /> : null}
        {data ? (
          <>
            <dl className="facts">
              <div>
                <dt>Store id</dt>
                <dd>{data.providerId}</dd>
              </div>
              <div>
                <dt>Status</dt>
                <dd>
                  <Badge tone={statusTone(approval)}>{approval || "-"}</Badge>
                </dd>
              </div>
              <div>
                <dt>Approved</dt>
                <dd>{data.approvedAt ? when(data.approvedAt) : "Not yet"}</dd>
              </div>
              <div>
                <dt>Suspended</dt>
                <dd>{data.suspendedAt ? when(data.suspendedAt) : "No"}</dd>
              </div>
            </dl>
            {data.rejectionReason ? (
              <div className="notice notice-error">
                <strong>Rejected: {data.rejectionReason}</strong>
              </div>
            ) : null}
            {data.suspensionReason ? (
              <div className="notice notice-warn">
                <strong>Suspended: {data.suspensionReason}</strong>
              </div>
            ) : null}
            {approval && approval !== "Approved" ? (
              <p className="hint">
                While the store is {String(approval).toLowerCase()}, customers do not see it and working-store actions are
                refused by the API.
              </p>
            ) : null}
          </>
        ) : null}
      </Section>

      <Section title="Store numbers" sub="Bookings, revenue and today's schedule.">
        {dashboard.loading ? <Loading label="Loading the store dashboard" /> : null}
        {!dashboard.loading && dashboard.error ? (
          <GapNotice
            title="The store dashboard endpoint is not in the backend yet"
            endpoints={STORE_ENDPOINTS.dashboard}
            procedures={STORE_PROCEDURES.dashboard}
            error={dashboard.error}
          />
        ) : null}
        {dashboard.data ? <pre className="raw">{JSON.stringify(dashboard.data, null, 2)}</pre> : null}
      </Section>
    </>
  );
}
