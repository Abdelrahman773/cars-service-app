import { useEffect, useMemo, useState } from "react";
import MapView from "../../components/MapView.jsx";
import Avatar from "../../components/Avatar.jsx";
import {
  computeRoute,
  directionsUrl,
  distanceKm,
  formatKm,
  formatMinutes,
  getMyPlace,
  hasPlace,
  searchUrl,
  toLatLng,
} from "../../lib/maps.js";
import { photoUrl } from "../../lib/photos.js";
import { ErrorState, Loading, useAsync, money, day } from "../../components/ui.jsx";
import StarRow from "../../components/StarRow.jsx";
import { browseProvider, browseFreeSlots, listVehicles, createBooking } from "../../customerApi.js";
import { StoreLogo, Stars } from "./FindWorkshop.jsx";

function isoDay(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, "0");
  const d = String(date.getDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

function nextDays(count) {
  const today = new Date();
  return Array.from({ length: count }, (_, i) => {
    const date = new Date(today.getFullYear(), today.getMonth(), today.getDate() + i);
    return {
      value: isoDay(date),
      top: i === 0 ? "Today" : i === 1 ? "Tomorrow" : date.toLocaleDateString("en-GB", { weekday: "short" }),
      bottom: date.toLocaleDateString("en-GB", { day: "numeric", month: "short" }),
    };
  });
}

function hourLabel(time) {
  const [h, m] = String(time).split(":").map(Number);
  const suffix = h < 12 ? "AM" : "PM";
  const hour = h % 12 === 0 ? 12 : h % 12;
  return `${hour}:${String(m || 0).padStart(2, "0")} ${suffix}`;
}

// One store: a little about it, its services, and booking a service.
export default function StorePage({ shopId }) {
  const details = useAsync(() => browseProvider(shopId), [shopId]);
  const [serviceId, setServiceId] = useState(null);

  if (details.loading) return <Loading label="Loading the workshop" />;
  if (details.error) {
    return (
      <div className="browse">
        <a className="back-link" href="#/customer">
          ← All workshops
        </a>
        <ErrorState error={details.error} onRetry={details.reload} />
      </div>
    );
  }

  const { store, services = [], centers = [], reviews = [] } = details.data || {};
  const chosen = services.find((s) => s.serviceId === serviceId);
  const centerPlaces = centers.map((c) => [c.area, c.city].filter(Boolean).join(", ")).filter(Boolean);

  return (
    <div className="browse">
      <a className="back-link" href="#/customer">
        ← All workshops
      </a>

      <section className="store-hero">
        <StoreLogo name={store.name} logoUrl={photoUrl("store", store.providerId, store.photoVersion)} size="lg" />
        <div className="store-hero-main">
          <div className="store-hero-top">
            <div>
              <p className="store-card-type">{store.categoryName}</p>
              <h2>{store.name}</h2>
            </div>
            <a className="btn btn-dark store-message" href={`#/customer/chat?store=${store.providerId}`}>
              <svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.6A8 8 0 1 1 21 12z" />
              </svg>
              Message
            </a>
          </div>
          <Stars rating={store.rating} count={store.reviewsCount} />
          {store.description ? <p className="store-hero-text">{store.description}</p> : null}
          <dl className="store-facts">
            {store.city ? (
              <div>
                <dt>City</dt>
                <dd>{store.city}</dd>
              </div>
            ) : null}
            <div>
              <dt>Address</dt>
              <dd>{store.address}</dd>
            </div>
            <div>
              <dt>Phone</dt>
              <dd>
                <a href={`tel:${store.phone}`}>{store.phone}</a>
              </dd>
            </div>
            {centers.length > 1 ? (
              <div>
                <dt>Branches</dt>
                <dd>{centerPlaces.length ? centerPlaces.join(" · ") : `${centers.length} branches`}</dd>
              </div>
            ) : null}
          </dl>
        </div>
      </section>

      <section className="store-services">
        <h3>Services</h3>
        {services.length === 0 ? (
          <p className="state-line">This workshop has not added any services yet.</p>
        ) : (
          <div className="service-grid">
            {services.map((service) => (
              <article key={service.serviceId} className={`service-card ${service.serviceId === serviceId ? "service-card-on" : ""}`}>
                <h4>{service.name}</h4>
                {service.description ? <p className="muted">{service.description}</p> : null}
                <div className="service-card-foot">
                  <span className="service-price">{money(service.price)}</span>
                  {service.duration ? <span className="muted">{service.duration} min</span> : null}
                </div>
                <button
                  type="button"
                  className={`btn ${service.serviceId === serviceId ? "btn-dark" : "btn-solid"} btn-block`}
                  onClick={() => setServiceId(service.serviceId === serviceId ? null : service.serviceId)}
                >
                  {service.serviceId === serviceId ? "Close" : "Book"}
                </button>
              </article>
            ))}
          </div>
        )}
      </section>

      {chosen ? (
        <BookingForm key={chosen.serviceId} store={store} service={chosen} centers={centers} onClose={() => setServiceId(null)} />
      ) : null}

      <LocationSection store={store} centers={centers} />

      <section className="store-reviews">
        <h3>
          Reviews{" "}
          {store.reviewsCount ? (
            <span className="muted">
              · ★ {Number(store.rating).toFixed(1)} from {store.reviewsCount}
            </span>
          ) : null}
        </h3>
        {reviews.length === 0 ? (
          <p className="state-line">No reviews yet. Customers can rate this workshop after a completed booking.</p>
        ) : (
          <ul className="review-list">
            {reviews.map((r) => (
              <li key={r.reviewId} className="review-item">
                <div className="review-item-head">
                  <strong>{r.customerName || "Customer"}</strong>
                  <StarRow value={r.rating} />
                </div>
                <p className="muted review-meta">
                  {r.serviceName || "Service"} · {day(r.reviewDate)}
                </p>
                {r.comment ? <p className="review-text">{r.comment}</p> : null}
              </li>
            ))}
          </ul>
        )}
      </section>
    </div>
  );
}

function BookingForm({ store, service, centers, onClose }) {
  const vehicles = useAsync(() => listVehicles(), []);
  const cars = Array.isArray(vehicles.data) ? vehicles.data : [];
  const days = nextDays(14);

  const [vehicleId, setVehicleId] = useState("");
  const [centerId, setCenterId] = useState(centers.length ? String(centers[0].centerId) : "");
  const [date, setDate] = useState(days[0].value);
  const [time, setTime] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState(null);
  const [done, setDone] = useState(null);

  const slots = useAsync(() => browseFreeSlots(store.providerId, date), [store.providerId, date]);
  const free = Array.isArray(slots.data) ? slots.data : [];

  useEffect(() => {
    if (!vehicleId && cars.length) setVehicleId(String(cars[0].vehicleId ?? cars[0].vehicle_id));
  }, [cars, vehicleId]);

  useEffect(() => {
    setTime("");
  }, [date]);

  useEffect(() => {
    document.getElementById("booking-form")?.scrollIntoView({ behavior: "smooth", block: "start" });
  }, []);

  const confirm = async () => {
    setBusy(true);
    setError(null);
    try {
      const result = await createBooking({
        vehicleId: Number(vehicleId),
        serviceId: service.serviceId,
        centerId: centerId ? Number(centerId) : null,
        scheduledDate: date,
        scheduledTime: `${date}T${time}:00`,
      });
      setDone(result?.bookingId ?? result?.booking_id ?? true);
    } catch (err) {
      setError(err);
      slots.reload();
    } finally {
      setBusy(false);
    }
  };

  const carName = (car) =>
    [car.brand, car.model, car.publishYear ?? car.publish_year].filter(Boolean).join(" ") +
    ((car.vehicleNumber ?? car.vehicle_number) ? ` · ${car.vehicleNumber ?? car.vehicle_number}` : "");

  return (
    <section className="booking-box" id="booking-form" aria-label={`Book ${service.name}`}>
      <div className="booking-box-head">
        <div>
          <h3>Book {service.name}</h3>
          <p className="muted">
            {store.name} · {money(service.price)}
            {service.duration ? ` · about ${service.duration} min` : ""}
          </p>
        </div>
        <button type="button" className="btn btn-ghost btn-sm" onClick={onClose}>
          Close
        </button>
      </div>

      {done ? (
        <div className="notice notice-ok booking-done">
          <strong>Booking {done === true ? "" : `#${done} `}sent to {store.name}.</strong>
          <span>The workshop will accept or reject it, and you will get a notification.</span>
          <a className="btn btn-solid btn-sm" href="#/customer/bookings">
            See my bookings
          </a>
        </div>
      ) : vehicles.loading ? (
        <Loading label="Loading your cars" />
      ) : vehicles.error ? (
        <ErrorState error={vehicles.error} onRetry={vehicles.reload} />
      ) : cars.length === 0 ? (
        <div className="notice notice-warn booking-done">
          <strong>You have no car on your account yet.</strong>
          <span>Add your car first, then come back to book.</span>
          <a className="btn btn-solid btn-sm" href="#/customer/vehicles">
            Go to My cars
          </a>
        </div>
      ) : (
        <>
          <div className="booking-step">
            <h4>1. Your car</h4>
            <select value={vehicleId} onChange={(event) => setVehicleId(event.target.value)} aria-label="Your car">
              {cars.map((car) => {
                const id = car.vehicleId ?? car.vehicle_id;
                return (
                  <option key={id} value={id}>
                    {carName(car)}
                  </option>
                );
              })}
            </select>
          </div>

          {centers.length > 1 ? (
            <div className="booking-step">
              <h4>2. Branch</h4>
              <select value={centerId} onChange={(event) => setCenterId(event.target.value)} aria-label="Branch">
                {centers.map((center) => (
                  <option key={center.centerId} value={center.centerId}>
                    {center.centerName}
                    {center.area || center.city ? ` · ${[center.area, center.city].filter(Boolean).join(", ")}` : ""}
                  </option>
                ))}
              </select>
            </div>
          ) : null}

          <div className="booking-step">
            <h4>{centers.length > 1 ? "3" : "2"}. Day</h4>
            <div className="day-strip" role="group" aria-label="Day">
              {days.map((d) => (
                <button
                  key={d.value}
                  type="button"
                  className={`day-chip ${d.value === date ? "day-chip-on" : ""}`}
                  onClick={() => setDate(d.value)}
                >
                  <span>{d.top}</span>
                  <strong>{d.bottom}</strong>
                </button>
              ))}
            </div>
          </div>

          <div className="booking-step">
            <h4>{centers.length > 1 ? "4" : "3"}. Time</h4>
            {slots.loading ? <Loading label="Loading free times" /> : null}
            {slots.error ? <ErrorState error={slots.error} onRetry={slots.reload} /> : null}
            {!slots.loading && !slots.error && free.length === 0 ? (
              <p className="state-line">No free time on this day. Try another day.</p>
            ) : null}
            {!slots.loading && !slots.error && free.length > 0 ? (
              <div className="time-grid" role="group" aria-label="Time">
                {free.map((slot) => (
                  <button
                    key={slot.availabilityId}
                    type="button"
                    className={`time-chip ${slot.time === time ? "time-chip-on" : ""}`}
                    onClick={() => setTime(slot.time)}
                  >
                    {hourLabel(slot.time)}
                  </button>
                ))}
              </div>
            ) : null}
          </div>

          {error ? <ErrorState error={error} /> : null}

          <div className="booking-confirm">
            <p className="muted">
              {time
                ? `${service.name} on ${new Date(`${date}T00:00:00`).toLocaleDateString("en-GB", {
                    weekday: "long",
                    day: "numeric",
                    month: "long",
                  })} at ${hourLabel(time)}`
                : "Choose a time to continue."}
            </p>
            <button type="button" className="btn btn-solid btn-lg" disabled={!time || !vehicleId || busy} onClick={confirm}>
              {busy ? "Booking..." : `Confirm booking · ${money(service.price)}`}
            </button>
          </div>
        </>
      )}
    </section>
  );
}

// Where the workshop is: the branches on a map, the route from the customer, distance and time.
function LocationSection({ store, centers }) {
  const placed = useMemo(() => centers.filter(hasPlace).map((c) => ({ ...c, ...toLatLng(c) })), [centers]);
  const [me, setMe] = useState(null);
  const [route, setRoute] = useState(null);
  const [target, setTarget] = useState(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  const markers = useMemo(() => {
    const list = placed.map((c) => ({ id: `c${c.centerId}`, lat: c.lat, lng: c.lng, kind: "store", title: c.centerName }));
    if (me) list.push({ id: "me", lat: me.lat, lng: me.lng, kind: "me", title: "You are here" });
    return list;
  }, [placed, me]);

  const showRoute = async () => {
    setBusy(true);
    setError("");
    try {
      const from = await getMyPlace();
      setMe(from);
      // the closest branch
      const nearest = [...placed].sort((a, b) => distanceKm(from, a) - distanceKm(from, b))[0];
      setTarget(nearest);
      try {
        const r = await computeRoute(from, nearest);
        setRoute(r);
      } catch {
        // the route service did not answer: still show both points and the straight distance
        setRoute({ path: null, meters: Math.round(distanceKm(from, nearest) * 1000), seconds: null, straight: true });
      }
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  };

  const address = (c) => [c.street, c.area, c.city].filter(Boolean).join(", ");
  const firstAddress = centers[0] ? address(centers[0]) : store.address;

  return (
    <section className="store-location">
      <h3>Location &amp; directions</h3>

      {placed.length === 0 ? (
        <div className="notice notice-warn location-missing">
          <span>This workshop has not put its place on the map yet.</span>
          <a className="btn btn-ghost btn-sm" href={searchUrl(`${store.name}, ${firstAddress || store.address}`)} target="_blank" rel="noreferrer">
            Search the address in Google Maps
          </a>
        </div>
      ) : (
        <>
          <div className="route-bar">
            <button type="button" className="btn btn-solid" onClick={showRoute} disabled={busy}>
              {busy ? (
                <>
                  <span className="spinner" aria-hidden="true" /> Finding the way...
                </>
              ) : route ? (
                "Update the route"
              ) : (
                "Show route from my location"
              )}
            </button>
            {route ? (
              <p className="route-result">
                <strong>{formatKm(route.meters / 1000)}</strong>
                {route.seconds ? <span> · about {formatMinutes(route.seconds)} by car</span> : null}
                {route.straight ? <span className="muted"> (straight line)</span> : null}
                {target ? <span className="muted"> to {target.centerName}</span> : null}
              </p>
            ) : (
              <p className="muted">Your location is used on this page only. It is not saved.</p>
            )}
            <a
              className="btn btn-ghost"
              href={directionsUrl(target || placed[0], me)}
              target="_blank"
              rel="noreferrer"
            >
              Open in Google Maps ↗
            </a>
          </div>
          {error ? <p className="notice notice-warn">{error}</p> : null}
          <MapView markers={markers} route={route?.path || null} height={360} />
        </>
      )}

      {centers.length ? (
        <ul className="branch-list">
          {centers.map((c) => (
            <li key={c.centerId} className="branch-item">
              <Avatar src={photoUrl("center", c.centerId, c.photoVersion)} name={c.centerName} size={64} shape="square" />
              <div>
                <strong>{c.centerName}</strong>
                <p className="muted">{address(c) || "Address not added"}</p>
                {c.phone ? (
                  <p className="muted">
                    <a href={`tel:${c.phone}`}>{c.phone}</a>
                  </p>
                ) : null}
              </div>
              {hasPlace(c) ? (
                <a className="btn btn-ghost btn-sm" href={directionsUrl(toLatLng(c), me)} target="_blank" rel="noreferrer">
                  Directions
                </a>
              ) : null}
            </li>
          ))}
        </ul>
      ) : null}
    </section>
  );
}
