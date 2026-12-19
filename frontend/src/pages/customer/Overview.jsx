import { Section, Badge, Loading, ErrorState, useAsync, when } from "../../components/ui.jsx";
import { getMe } from "../../api.js";
import { getUnreadCount } from "../../notificationsApi.js";
import { CUSTOMER_ENDPOINTS } from "../../customerApi.js";

export default function CustomerOverview({ session }) {
  const me = useAsync(() => getMe(), []);
  const unread = useAsync(() => getUnreadCount(), []);

  return (
    <>
      <Section title={`Hello, ${session?.user?.name || "there"}`} sub="This is what the API knows about your account right now.">
        {me.loading ? <Loading label="Loading your account" /> : null}
        {me.error ? <ErrorState error={me.error} onRetry={me.reload} /> : null}
        {me.data ? (
          <dl className="facts">
            <div>
              <dt>Signed in as</dt>
              <dd>
                <Badge tone="ok">{me.data.role}</Badge>
              </dd>
            </div>
            <div>
              <dt>Customer id</dt>
              <dd>{me.data.id}</dd>
            </div>
            <div>
              <dt>Name on the token</dt>
              <dd>{me.data.name || "-"}</dd>
            </div>
            <div>
              <dt>Unread notifications</dt>
              <dd>{unread.data ?? "-"}</dd>
            </div>
          </dl>
        ) : null}
        <p className="hint">
          {session?.expiresAt ? `This session ends ${when(session.expiresAt)}.` : "Log in again once your session expires."}
        </p>
      </Section>

      <Section title="Cars and bookings" sub="Both screens are built and call the endpoints below.">
        <div className="tiles">
          <a className="tile" href="#/customer/vehicles">
            <h3>My cars</h3>
            <p className="muted">{CUSTOMER_ENDPOINTS.vehicles}</p>
          </a>
          <a className="tile" href="#/customer/bookings">
            <h3>Bookings</h3>
            <p className="muted">{CUSTOMER_ENDPOINTS.bookings}</p>
          </a>
          <a className="tile" href="#/customer/chat">
            <h3>Messages</h3>
            <p className="muted">Live chat with the workshop, answered from the chat API.</p>
          </a>
        </div>
      </Section>
    </>
  );
}
