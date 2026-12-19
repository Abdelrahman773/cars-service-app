import { ErrorState, Section, GapNotice, Loading, useAsync, Table, day } from "../../components/ui.jsx";
import { STORE_ENDPOINTS, STORE_PROCEDURES, listAvailability } from "../../storeApi.js";

export default function Availability() {
  const slots = useAsync(() => listAvailability(), []);
  const rows = Array.isArray(slots.data) ? slots.data : [];

  return (
    <Section title="Availability" sub="The free slots customers can book.">
      {slots.loading ? <Loading label="Loading your slots" /> : null}
      {!slots.loading && !slots.error ? (
        <Table
          rows={rows}
          rowKey={(row) => row.slotId ?? row.slot_id ?? `${row.slotDate}-${row.slotTime}`}
          columns={[
            { key: "slotDate", label: "Date", render: (row) => day(row.slotDate ?? row.slot_date) },
            { key: "slotTime", label: "Time", render: (row) => row.slotTime ?? row.slot_time ?? "-" },
            { key: "isBooked", label: "Booked", render: (row) => (row.isBooked ?? row.is_booked ? "Yes" : "No") },
          ]}
        />
      ) : null}
      {!slots.loading && slots.error?.status === 404 ? (
        <GapNotice
          title="The availability endpoints are not in the backend yet"
          endpoints={STORE_ENDPOINTS.availability}
          procedures={STORE_PROCEDURES.availability}
          error={slots.error}
        />
      ) : null}
      {!slots.loading && slots.error && slots.error.status !== 404 ? (
        <ErrorState error={slots.error} onRetry={slots.reload} />
      ) : null}
    </Section>
  );
}
