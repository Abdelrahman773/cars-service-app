import { ErrorState, Section, GapNotice, Loading, useAsync, Table } from "../../components/ui.jsx";
import { STORE_ENDPOINTS, STORE_PROCEDURES, listMechanics } from "../../storeApi.js";

export default function Mechanics() {
  const mechanics = useAsync(() => listMechanics(), []);
  const rows = Array.isArray(mechanics.data) ? mechanics.data : [];

  return (
    <Section title="Mechanics" sub="Who works on the cars in your centers.">
      {mechanics.loading ? <Loading label="Loading your mechanics" /> : null}
      {!mechanics.loading && !mechanics.error ? (
        <Table
          rows={rows}
          rowKey={(row) => row.mechanicId ?? row.mechanic_id ?? row.mechanicName}
          columns={[
            { key: "mechanicName", label: "Name", render: (row) => row.mechanicName ?? row.mechanic_name ?? row.name ?? "-" },
            { key: "phoneNumber", label: "Phone", render: (row) => row.phoneNumber ?? row.phone_number ?? "-" },
            { key: "specialization", label: "Specialization", render: (row) => row.specialization ?? row.specialty ?? "-" },
            { key: "centerName", label: "Center", render: (row) => row.centerName ?? row.center_name ?? "-" },
          ]}
        />
      ) : null}
      {!mechanics.loading && mechanics.error?.status === 404 ? (
        <GapNotice
          title="The mechanics endpoints are not in the backend yet"
          endpoints={STORE_ENDPOINTS.mechanics}
          procedures={STORE_PROCEDURES.mechanics}
          error={mechanics.error}
        />
      ) : null}
      {!mechanics.loading && mechanics.error && mechanics.error.status !== 404 ? (
        <ErrorState error={mechanics.error} onRetry={mechanics.reload} />
      ) : null}
    </Section>
  );
}
