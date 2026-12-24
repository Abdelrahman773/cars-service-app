import { Section, Badge, statusTone, Loading, ErrorState, useAsync, Table, when, day, money } from "../../components/ui.jsx";
import MyPhotoPanel from "../../components/MyPhotoPanel.jsx";
import { request } from "../../api.js";
import { getDashboard } from "../../storeApi.js";

const time = (value) => (value ? String(value).slice(0, 5) : "-");

export default function StoreOverview({ session }) {
  const status = useAsync(() => request("GET", "/api/auth/provider/status"), []);
  const data = status.data;
  const approval = data?.approvalStatus || session?.user?.approvalStatus;
  const approved = approval === "Approved";

  // the numbers only exist for an approved store (the API refuses the others)
  const dashboard = useAsync(() => (approved ? getDashboard() : Promise.resolve(null)), [approved]);
  const summary = dashboard.data?.summary ?? null;
  const today = Array.isArray(dashboard.data?.bookings) ? dashboard.data.bookings : [];

  return (
    <>
      <Section title={data?.serviceName || session?.user?.name || "Your store"} sub="Your store and its approval status.">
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
            {approval && !approved ? (
              <p className="hint">
                While the store is {String(approval).toLowerCase()}, customers do not see it and you cannot add services,
                centers or open hours.
              </p>
            ) : null}
          </>
        ) : null}
        <h3 className="sub-title">Store photo</h3>
        <p className="muted">Customers see it on your card in Workshops and on your store page.</p>
        <MyPhotoPanel name={data?.serviceName || session?.user?.name} label="Store photo" shape="square" />
      </Section>

      {approved ? (
        <Section title="Store numbers" sub="Bookings, money and what customers can book.">
          {dashboard.loading ? <Loading label="Loading your numbers" /> : null}
          {dashboard.error ? <ErrorState error={dashboard.error} onRetry={dashboard.reload} /> : null}
          {summary ? (
            <>
              <dl className="facts">
                <div>
                  <dt>Waiting for you</dt>
                  <dd>{summary.pendingBookings ?? 0} booking(s)</dd>
                </div>
                <div>
                  <dt>Today</dt>
                  <dd>{summary.todayBookings ?? 0} booking(s)</dd>
                </div>
                <div>
                  <dt>Working on now</dt>
                  <dd>{summary.inProgressBookings ?? 0}</dd>
                </div>
                <div>
                  <dt>Done this month</dt>
                  <dd>{summary.completedThisMonth ?? 0}</dd>
                </div>
                <div>
                  <dt>Revenue this month</dt>
                  <dd>{money(summary.revenueThisMonth ?? 0)}</dd>
                </div>
                <div>
                  <dt>Services</dt>
                  <dd>{summary.activeServices ?? 0}</dd>
                </div>
                <div>
                  <dt>Centers</dt>
                  <dd>{summary.activeCenters ?? 0}</dd>
                </div>
                <div>
                  <dt>Rating</dt>
                  <dd>
                    {summary.reviewCount ? `${Number(summary.averageRating).toFixed(1)} / 5` : "No reviews yet"}
                    {summary.reviewCount ? <span className="muted"> ({summary.reviewCount})</span> : null}
                  </dd>
                </div>
              </dl>

              {!summary.activeServices || !summary.activeCenters ? (
                <div className="notice notice-warn">
                  <strong>
                    Customers can book you after you add at least one service and one center. Your hours are open 9 AM - 10 PM by default.
                  </strong>
                </div>
              ) : null}

              <h3 className="sub-title">Waiting for you and today</h3>
              <Table
                rows={today}
                empty="Nothing waiting and nothing for today."
                rowKey={(row) => row.bookingId}
                columns={[
                  { key: "bookingId", label: "Booking", render: (row) => `#${row.bookingId}` },
                  { key: "customerName", label: "Customer", render: (row) => row.customerName ?? "-" },
                  { key: "serviceName", label: "Service", render: (row) => row.serviceName ?? "-" },
                  { key: "vehicle", label: "Car", render: (row) => row.vehicle ?? "-" },
                  { key: "date", label: "Date", render: (row) => `${day(row.scheduledDate)} ${time(row.scheduledTime)}` },
                  { key: "price", label: "Price", render: (row) => money(row.price) },
                  { key: "status", label: "Status", render: (row) => <Badge tone={statusTone(row.status)}>{row.status}</Badge> },
                ]}
              />
              <p className="hint">
                Accept or reject bookings on the <a href="#/store/bookings">Bookings</a> page.
              </p>
            </>
          ) : null}
        </Section>
      ) : null}
    </>
  );
}
