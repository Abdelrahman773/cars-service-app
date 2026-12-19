import { Section, GapNotice, Loading, useAsync, Table, Badge, statusTone, money, day } from "../../components/ui.jsx";
import { CUSTOMER_ENDPOINTS, CUSTOMER_PROCEDURES, listBookings } from "../../customerApi.js";

export default function CustomerBookings() {
  const bookings = useAsync(() => listBookings(), []);
  const rows = Array.isArray(bookings.data) ? bookings.data : [];

  return (
    <Section title="My bookings" sub="Everything you booked, newest first.">
      {bookings.loading ? <Loading label="Loading your bookings" /> : null}
      {!bookings.loading && rows.length > 0 ? (
        <Table
          rows={rows}
          rowKey={(row) => row.bookingId ?? row.booking_id}
          columns={[
            { key: "bookingId", label: "Booking", render: (row) => `#${row.bookingId ?? row.booking_id}` },
            { key: "serviceName", label: "Service", render: (row) => row.serviceName ?? row.service_name ?? "-" },
            { key: "providerName", label: "Workshop", render: (row) => row.providerName ?? row.provider_name ?? "-" },
            { key: "scheduledDate", label: "Date", render: (row) => day(row.scheduledDate ?? row.scheduled_date) },
            { key: "price", label: "Price", render: (row) => money(row.price ?? row.total_price) },
            {
              key: "status",
              label: "Status",
              render: (row) => <Badge tone={statusTone(row.status)}>{row.status ?? "-"}</Badge>,
            },
          ]}
        />
      ) : null}
      {!bookings.loading && rows.length === 0 ? (
        <GapNotice
          title="Booking endpoints are not in the backend yet"
          endpoints={CUSTOMER_ENDPOINTS.bookings}
          procedures={CUSTOMER_PROCEDURES.bookings}
          error={bookings.error}
        />
      ) : null}
    </Section>
  );
}
