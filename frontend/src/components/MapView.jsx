import { useEffect, useRef, useState } from "react";
import { loadGoogleMaps, MAPS_KEY, CAIRO } from "../lib/maps.js";

const PIN = {
  store: { fill: "#f6c90e", stroke: "#12231f" },
  me: { fill: "#1a73e8", stroke: "#ffffff" },
  pick: { fill: "#d93025", stroke: "#ffffff" },
};

function icon(maps, kind) {
  const c = PIN[kind] || PIN.store;
  if (kind === "me") {
    return { path: maps.SymbolPath.CIRCLE, scale: 9, fillColor: c.fill, fillOpacity: 1, strokeColor: c.stroke, strokeWeight: 3 };
  }
  return {
    path: "M12 2C7.6 2 4 5.6 4 10c0 6 8 12 8 12s8-6 8-12c0-4.4-3.6-8-8-8z",
    fillColor: c.fill,
    fillOpacity: 1,
    strokeColor: c.stroke,
    strokeWeight: 1.6,
    scale: 1.7,
    anchor: new maps.Point(12, 22),
    labelOrigin: new maps.Point(12, 10),
  };
}

/**
 * A Google map.
 * markers: [{ id, lat, lng, kind: "store"|"me"|"pick", title, html, onClick }]
 * route:   array of google LatLng (from computeRoute) or null
 * onMapClick(latLng): optional (the place picker)
 */
export default function MapView({ markers = [], route = null, onMapClick, height = 340, zoom = 13, fit = true, className = "" }) {
  const box = useRef(null);
  const map = useRef(null);
  const drawn = useRef({ markers: [], line: null, info: null });
  const [state, setState] = useState(MAPS_KEY ? "loading" : "nokey");

  useEffect(() => {
    if (!MAPS_KEY) return undefined;
    let alive = true;
    const failed = () => alive && setState("refused");
    window.addEventListener("maps-auth-failed", failed);
    if (window.__mapsAuthFailed) failed();
    loadGoogleMaps()
      .then((maps) => {
        if (!alive || !box.current) return;
        map.current = new maps.Map(box.current, {
          center: CAIRO,
          zoom,
          mapTypeControl: false,
          streetViewControl: false,
          fullscreenControl: true,
          clickableIcons: false,
        });
        drawn.current.info = new maps.InfoWindow();
        setState("ready");
      })
      .catch(() => alive && setState("failed"));
    return () => {
      alive = false;
      window.removeEventListener("maps-auth-failed", failed);
    };
  }, []);

  // click on the map (place picker)
  useEffect(() => {
    const m = map.current;
    if (state !== "ready" || !m || !onMapClick) return undefined;
    const l = m.addListener("click", (e) => onMapClick({ lat: e.latLng.lat(), lng: e.latLng.lng() }));
    return () => l.remove();
  }, [state, onMapClick]);

  // markers + route
  useEffect(() => {
    const m = map.current;
    const maps = window.google?.maps;
    if (state !== "ready" || !m || !maps) return;
    drawn.current.markers.forEach((x) => x.setMap(null));
    drawn.current.markers = [];
    if (drawn.current.line) drawn.current.line.setMap(null);
    drawn.current.line = null;

    const bounds = new maps.LatLngBounds();
    for (const p of markers) {
      if (p.lat === null || p.lng === null || p.lat === undefined || p.lng === undefined) continue;
      const marker = new maps.Marker({ map: m, position: { lat: p.lat, lng: p.lng }, title: p.title || "", icon: icon(maps, p.kind) });
      if (p.html || p.onClick) {
        marker.addListener("click", () => {
          if (p.onClick) p.onClick();
          if (p.html) {
            drawn.current.info.setContent(p.html);
            drawn.current.info.open({ map: m, anchor: marker });
          }
        });
      }
      drawn.current.markers.push(marker);
      bounds.extend(marker.getPosition());
    }
    if (route && route.length) {
      drawn.current.line = new maps.Polyline({ map: m, path: route, strokeColor: "#1a73e8", strokeOpacity: 0.9, strokeWeight: 6 });
      route.forEach((pt) => bounds.extend(pt));
    }
    const count = drawn.current.markers.length + (route?.length ? 1 : 0);
    if (fit && count > 1) m.fitBounds(bounds, 56);
    else if (count === 1 && drawn.current.markers[0]) {
      m.setCenter(drawn.current.markers[0].getPosition());
      m.setZoom(15);
    }
  }, [state, markers, route, fit]);

  const note =
    state === "nokey"
      ? "The map needs a Google Maps key on this computer (frontend\\set-maps-key.bat)."
      : state === "refused"
        ? "Google Maps refused the key (or today's limit is used up). The 'Open in Google Maps' buttons still work."
        : state === "failed"
          ? "The map could not load. Check the internet connection."
          : null;

  return (
    <div className={`map-wrap ${className}`} style={{ height }}>
      <div ref={box} className="map-box" aria-label="Map" />
      {state === "loading" ? <div className="map-note">Loading the map...</div> : null}
      {note ? <div className="map-note map-note-warn">{note}</div> : null}
    </div>
  );
}
