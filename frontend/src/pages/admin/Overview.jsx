import { Section, Loading, ErrorState, useAsync } from "../../components/ui.jsx";
import ObjectTable, { Facts } from "../../components/ObjectTable.jsx";
import {
  getBookingsByStatus,
  getDashboardSummary,
  getMonthlyRevenue,
  getNewCustomers,
  getProviderStats,
  getServiceStats,
} from "../../adminApi.js";

export default function AdminOverview() {
  const summary = useAsync(() => getDashboardSummary(), []);
  const byStatus = useAsync(() => getBookingsByStatus(), []);
  const revenue = useAsync(() => getMonthlyRevenue(), []);
  const newCustomers = useAsync(() => getNewCustomers(), []);
  const services = useAsync(() => getServiceStats(), []);
  const providers = useAsync(() => getProviderStats(), []);

  return (
    <>
      <Section title="Platform summary" sub="All-time numbers from the admin views.">
        {summary.loading ? <Loading label="Loading the summary" /> : null}
        {summary.error ? <ErrorState error={summary.error} onRetry={summary.reload} /> : null}
        {summary.data ? <Facts value={summary.data} /> : null}
      </Section>

      <Section title="Bookings by status">
        {byStatus.loading ? <Loading label="Loading bookings by status" /> : null}
        {byStatus.error ? <ErrorState error={byStatus.error} onRetry={byStatus.reload} /> : null}
        {byStatus.data ? <ObjectTable rows={byStatus.data} /> : null}
      </Section>

      <Section title="Revenue per month">
        {revenue.loading ? <Loading label="Loading revenue" /> : null}
        {revenue.error ? <ErrorState error={revenue.error} onRetry={revenue.reload} /> : null}
        {revenue.data ? <ObjectTable rows={revenue.data} /> : null}
      </Section>

      <Section title="New customers per month">
        {newCustomers.loading ? <Loading label="Loading new customers" /> : null}
        {newCustomers.error ? <ErrorState error={newCustomers.error} onRetry={newCustomers.reload} /> : null}
        {newCustomers.data ? <ObjectTable rows={newCustomers.data} /> : null}
      </Section>

      <Section title="Services" sub="Bookings count per service.">
        {services.loading ? <Loading label="Loading services" /> : null}
        {services.error ? <ErrorState error={services.error} onRetry={services.reload} /> : null}
        {services.data ? <ObjectTable rows={services.data} /> : null}
      </Section>

      <Section title="Stores" sub="Rating and money per store.">
        {providers.loading ? <Loading label="Loading stores" /> : null}
        {providers.error ? <ErrorState error={providers.error} onRetry={providers.reload} /> : null}
        {providers.data ? <ObjectTable rows={providers.data} /> : null}
      </Section>
    </>
  );
}
