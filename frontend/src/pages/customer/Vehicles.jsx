import { ErrorState, Section, GapNotice, Loading, useAsync, Table } from "../../components/ui.jsx";
import { CUSTOMER_ENDPOINTS, CUSTOMER_PROCEDURES, listVehicles } from "../../customerApi.js";

export default function Vehicles() {
  const vehicles = useAsync(() => listVehicles(), []);
  const rows = Array.isArray(vehicles.data) ? vehicles.data : [];

  return (
    <Section title="My cars" sub="Every car on your account.">
      {vehicles.loading ? <Loading label="Loading your cars" /> : null}
      {!vehicles.loading && !vehicles.error ? (
        <Table
          rows={rows}
          rowKey={(row) => row.vehicleId ?? row.vehicle_id}
          columns={[
            { key: "brand", label: "Brand" },
            { key: "model", label: "Model" },
            { key: "publishYear", label: "Year", render: (row) => row.publishYear ?? row.publish_year ?? "-" },
            { key: "vehicleNumber", label: "Plate", render: (row) => row.vehicleNumber ?? row.vehicle_number ?? "-" },
            { key: "vehicleCharacter", label: "Type", render: (row) => row.vehicleCharacter ?? row.vehicle_character ?? "-" },
          ]}
        />
      ) : null}
      {!vehicles.loading && vehicles.error?.status === 404 ? (
        <GapNotice
          title="Cars are not served by the backend yet"
          endpoints={CUSTOMER_ENDPOINTS.vehicles}
          procedures={CUSTOMER_PROCEDURES.vehicles}
          error={vehicles.error}
        />
      ) : null}
      {!vehicles.loading && vehicles.error && vehicles.error.status !== 404 ? (
        <ErrorState error={vehicles.error} onRetry={vehicles.reload} />
      ) : null}
    </Section>
  );
}
