import { ErrorState, Section, GapNotice, Loading, useAsync, Table, Badge, statusTone, money, day } from "../../components/ui.jsx";
import { STORE_ENDPOINTS, STORE_PROCEDURES, listBookings } from "../../storeApi.js";

export default function StoreBookings() {
  const bookings = useAsync(() => listBookings(), []);
  const rows = Array.isArray(bookings.data) ? bookings.data : [];

  return (
    <Section title="Bookings" sub="Accept, start and finish the jobs customers booked.">
      {bookings.loading ? <Loading label="Loading store bookings" /> : null}
      {!bookings.loading && !bookings.error ? (
        <Table
          rows={rows}
          rowKey={(row) => row.bookingId ?? row.booking_id}
          columns={[
            { key: "bookingId", label: "Booking", render: (row) => `#${row.bookingId ?? row.booking_id}` },
            { key: "customerName", label: "Customer", render: (row) => row.customerName ?? row.customer_name ?? "-" },
            { key: "serviceName", label: "Service", render: (row) => row.serviceName ?? row.service_name ?? "-" },
            { key: "scheduledDate", label: "Date", render: (row) => day(row.scheduledDate ?? row.scheduled_date) },
            { key: "price", label: "Price", render: (row) => money(row.price ?? row.total_price) },
            { key: "status", label: "Status", render: (row) => <Badge tone={statusTone(row.status)}>{row.status ?? "-"}</Badge> },
          ]}
        />
      ) : null}
      {!bookings.loading && bookings.error?.status === 404 ? (
        <GapNotice
          title="The store booking endpoints are not in the backend yet"
          endpoints={STORE_ENDPOINTS.bookings}
          procedures={STORE_PROCEDURES.bookings}
          error={bookings.error}
        />
      ) : null}
      {!bookings.loading && bookings.error && bookings.error.status !== 404 ? (
        <ErrorState error={bookings.error} onRetry={bookings.reload} />
      ) : null}
    </Section>
  );
}
