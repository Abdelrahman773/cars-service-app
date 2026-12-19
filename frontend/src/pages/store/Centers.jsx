import { Section, GapNotice, Loading, useAsync, Table } from "../../components/ui.jsx";
import { STORE_ENDPOINTS, STORE_PROCEDURES, listCenters } from "../../storeApi.js";

export default function Centers() {
  const centers = useAsync(() => listCenters(), []);
  const rows = Array.isArray(centers.data) ? centers.data : [];

  return (
    <Section title="Centers" sub="The branches customers can drive to.">
      {centers.loading ? <Loading label="Loading your centers" /> : null}
      {!centers.loading && rows.length > 0 ? (
        <Table
          rows={rows}
          rowKey={(row) => row.centerId ?? row.center_id ?? row.centerName}
          columns={[
            { key: "centerName", label: "Center", render: (row) => row.centerName ?? row.center_name ?? "-" },
            { key: "contactInfo", label: "Phone", render: (row) => row.contactInfo ?? row.contact_info ?? "-" },
            { key: "city", label: "City", render: (row) => row.city ?? "-" },
            { key: "street", label: "Street", render: (row) => row.street ?? "-" },
          ]}
        />
      ) : null}
      {!centers.loading && rows.length === 0 ? (
        <GapNotice
          title="The centers endpoints are not in the backend yet"
          endpoints={STORE_ENDPOINTS.centers}
          procedures={STORE_PROCEDURES.centers}
          error={centers.error}
        />
      ) : null}
    </Section>
  );
}
