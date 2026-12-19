import { Table, Empty, formatCell } from "./ui.jsx";

export function label(key) {
  return key
    .replace(/([a-z0-9])([A-Z])/g, "$1 $2")
    .replace(/_/g, " ")
    .replace(/\b\w/g, (letter) => letter.toUpperCase());
}

export default function ObjectTable({ rows, empty = "No rows.", limit = 200, extra = [], rowKey }) {
  const list = Array.isArray(rows) ? rows : [];
  if (list.length === 0) return <Empty>{empty}</Empty>;
  const keys = Object.keys(list[0]).filter((key) => !String(key).toLowerCase().startsWith("total"));
  const columns = [
    ...keys.map((key) => ({ key, label: label(key), render: (row) => formatCell(row[key]) })),
    ...extra,
  ];
  return <Table rows={list.slice(0, limit)} columns={columns} rowKey={rowKey || ((row, index) => index)} />;
}

export function totalOf(rows) {
  const list = Array.isArray(rows) ? rows : [];
  if (list.length === 0) return 0;
  const key = Object.keys(list[0]).find((name) => name.toLowerCase() === "totalcount");
  return key ? Number(list[0][key]) || 0 : list.length;
}

export function Facts({ value }) {
  if (!value || typeof value !== "object") return <Empty>No numbers returned.</Empty>;
  const entries = Object.entries(value);
  if (entries.length === 0) return <Empty>No numbers returned.</Empty>;
  return (
    <dl className="facts">
      {entries.map(([key, item]) => (
        <div key={key}>
          <dt>{label(key)}</dt>
          <dd>{formatCell(item)}</dd>
        </div>
      ))}
    </dl>
  );
}
