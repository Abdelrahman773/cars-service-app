import { ErrorState, Section, GapNotice, Loading, useAsync, Table, money } from "../../components/ui.jsx";
import { STORE_ENDPOINTS, STORE_PROCEDURES, listServices } from "../../storeApi.js";

export default function Services() {
  const services = useAsync(() => listServices(), []);
  const rows = Array.isArray(services.data) ? services.data : [];

  return (
    <Section title="Services" sub="What your workshop offers and what it costs.">
      {services.loading ? <Loading label="Loading your services" /> : null}
      {!services.loading && !services.error ? (
        <Table
          rows={rows}
          rowKey={(row) => row.serviceId ?? row.service_id ?? row.serviceName}
          columns={[
            { key: "name", label: "Service", render: (row) => row.name ?? row.serviceName ?? row.service_name ?? "-" },
            { key: "description", label: "Description", render: (row) => row.description ?? "-" },
            { key: "price", label: "Price", render: (row) => money(row.price) },
            { key: "duration", label: "Minutes", render: (row) => row.duration ?? row.duration_minutes ?? "-" },
          ]}
        />
      ) : null}
      {!services.loading && services.error?.status === 404 ? (
        <GapNotice
          title="The services endpoints are not in the backend yet"
          endpoints={STORE_ENDPOINTS.services}
          procedures={STORE_PROCEDURES.services}
          error={services.error}
        />
      ) : null}
      {!services.loading && services.error && services.error.status !== 404 ? (
        <ErrorState error={services.error} onRetry={services.reload} />
      ) : null}
    </Section>
  );
}
