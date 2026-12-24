import { useEffect, useMemo, useState } from "react";
import { ErrorState, Loading, useAsync, money } from "../../components/ui.jsx";
import { browseProviders, browseCities, listCategories, browseCentersMap } from "../../customerApi.js";
import MapView from "../../components/MapView.jsx";
import { distanceKm, formatKm, getMyPlace, hasPlace, toLatLng } from "../../lib/maps.js";
import { photoUrl } from "../../lib/photos.js";

const escapeHtml = (t) => String(t ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);

const RATINGS = [
  { value: "", label: "Any rating" },
  { value: "4", label: "4★ and up" },
  { value: "3", label: "3★ and up" },
];

// The first page a customer sees: filters on the left, every approved store as a card on the right.
export default function FindWorkshop() {
  const [text, setText] = useState("");
  const [search, setSearch] = useState("");
  const [types, setTypes] = useState([]);
  const [city, setCity] = useState("");
  const [priceText, setPriceText] = useState({ min: "", max: "" });
  const [price, setPrice] = useState({ min: "", max: "" });
  const [minRating, setMinRating] = useState("");
  const [sort, setSort] = useState("rating");
  const [filtersOpen, setFiltersOpen] = useState(false);
  const [view, setView] = useState("list");
  const [myPlace, setMyPlace] = useState(null);
  const [placeError, setPlaceError] = useState("");
  const [locating, setLocating] = useState(false);

  // wait a moment after typing before searching
  useEffect(() => {
    const timer = setTimeout(() => setSearch(text.trim()), 300);
    return () => clearTimeout(timer);
  }, [text]);

  useEffect(() => {
    const timer = setTimeout(() => setPrice(priceText), 500);
    return () => clearTimeout(timer);
  }, [priceText]);

  const categories = useAsync(() => listCategories(), []);
  const cities = useAsync(() => browseCities(), []);
  const typeKey = types.join(",");
  const stores = useAsync(
    () =>
      browseProviders({
        search,
        categoryIds: typeKey,
        city,
        minPrice: price.min,
        maxPrice: price.max,
        minRating,
        sort: sort === "near" ? "rating" : sort,
      }),
    [search, typeKey, city, price.min, price.max, minRating, sort]
  );
  const centersMap = useAsync(() => browseCentersMap(), []);

  // every branch that has a place on the map, grouped by store
  const placesByStore = useMemo(() => {
    const map = new Map();
    for (const c of Array.isArray(centersMap.data) ? centersMap.data : []) {
      if (!hasPlace(c)) continue;
      if (!map.has(c.providerId)) map.set(c.providerId, []);
      map.get(c.providerId).push({ ...c, ...toLatLng(c) });
    }
    return map;
  }, [centersMap.data]);

  const nearestKm = (providerId) => {
    if (!myPlace) return null;
    const list = placesByStore.get(providerId);
    if (!list?.length) return null;
    return Math.min(...list.map((c) => distanceKm(myPlace, c)));
  };

  const askPlace = async () => {
    setLocating(true);
    setPlaceError("");
    try {
      setMyPlace(await getMyPlace());
      return true;
    } catch (err) {
      setPlaceError(err.message);
      return false;
    } finally {
      setLocating(false);
    }
  };

  const changeSort = async (value) => {
    if (value === "near" && !myPlace) {
      const ok = await askPlace();
      if (!ok) return;
    }
    setSort(value);
  };

  const cats = Array.isArray(categories.data) ? categories.data : [];
  const cityList = Array.isArray(cities.data) ? cities.data : [];
  const baseRows = Array.isArray(stores.data) ? stores.data : [];
  const rows =
    sort === "near" && myPlace
      ? [...baseRows].sort((a, b) => (nearestKm(a.providerId) ?? 1e9) - (nearestKm(b.providerId) ?? 1e9))
      : baseRows;
  const activeCount =
    types.length + (city ? 1 : 0) + (price.min || price.max ? 1 : 0) + (minRating ? 1 : 0) + (search ? 1 : 0);

  const toggleType = (id) =>
    setTypes((list) => (list.includes(id) ? list.filter((x) => x !== id) : [...list, id]));

  const clear = () => {
    setText("");
    setSearch("");
    setTypes([]);
    setCity("");
    setPriceText({ min: "", max: "" });
    setPrice({ min: "", max: "" });
    setMinRating("");
  };

  return (
    <div className="shop-layout">
      <aside className={`filters-side ${filtersOpen ? "is-open" : ""}`} aria-label="Filters">
        <div className="filters-head">
          <h2>Filters</h2>
          {activeCount ? (
            <button type="button" className="link-btn" onClick={clear}>
              Clear all
            </button>
          ) : null}
        </div>

        <fieldset className="filter-group">
          <legend>Store type</legend>
          {cats.map((c) => {
            const id = String(c.categoryId);
            return (
              <label key={id} className="filter-option">
                <input type="checkbox" checked={types.includes(id)} onChange={() => toggleType(id)} />
                <span>{c.categoryName}</span>
              </label>
            );
          })}
        </fieldset>

        <fieldset className="filter-group">
          <legend>City</legend>
          <label className="filter-option">
            <input type="radio" name="city" checked={city === ""} onChange={() => setCity("")} />
            <span>All cities</span>
          </label>
          {cityList.map((name) => (
            <label key={name} className="filter-option">
              <input type="radio" name="city" checked={city === name} onChange={() => setCity(name)} />
              <span>{name}</span>
            </label>
          ))}
        </fieldset>

        <fieldset className="filter-group">
          <legend>Service price (EGP)</legend>
          <div className="price-row">
            <input
              type="number"
              min="0"
              inputMode="numeric"
              placeholder="Min"
              aria-label="Minimum price"
              value={priceText.min}
              onChange={(event) => setPriceText({ ...priceText, min: event.target.value })}
            />
            <span aria-hidden="true">–</span>
            <input
              type="number"
              min="0"
              inputMode="numeric"
              placeholder="Max"
              aria-label="Maximum price"
              value={priceText.max}
              onChange={(event) => setPriceText({ ...priceText, max: event.target.value })}
            />
          </div>
          <p className="hint">Shows workshops with at least one service in this range.</p>
        </fieldset>

        <fieldset className="filter-group">
          <legend>Rating</legend>
          {RATINGS.map((r) => (
            <label key={r.value || "any"} className="filter-option">
              <input type="radio" name="rating" checked={minRating === r.value} onChange={() => setMinRating(r.value)} />
              <span>{r.label}</span>
            </label>
          ))}
        </fieldset>

        <button type="button" className="btn btn-solid btn-block filters-done" onClick={() => setFiltersOpen(false)}>
          Show {rows.length === 1 ? "1 workshop" : `${rows.length} workshops`}
        </button>
      </aside>

      <section className="shop-main">
        <div className="shop-search">
          <input
            type="search"
            value={text}
            onChange={(event) => setText(event.target.value)}
            placeholder="Search a workshop or a service, e.g. oil change"
            aria-label="Search workshops and services"
          />
        </div>

        <div className="shop-bar">
          <p className="muted">
            {stores.loading ? "Searching..." : rows.length === 1 ? "1 workshop" : `${rows.length} workshops`}
          </p>
          <div className="shop-bar-right">
            <div className="view-toggle" role="group" aria-label="View">
              <button type="button" className={view === "list" ? "is-on" : ""} aria-pressed={view === "list"} onClick={() => setView("list")}>
                List
              </button>
              <button type="button" className={view === "map" ? "is-on" : ""} aria-pressed={view === "map"} onClick={() => setView("map")}>
                Map
              </button>
            </div>
            <button type="button" className="btn btn-ghost btn-sm filters-toggle" onClick={() => setFiltersOpen(true)}>
              Filters{activeCount ? ` (${activeCount})` : ""}
            </button>
            <label className="shop-sort">
              <span>Sort by</span>
              <select value={sort} onChange={(event) => changeSort(event.target.value)} disabled={locating}>
                <option value="rating">Top rated</option>
                <option value="near">Nearest first</option>
                <option value="price">Lowest price</option>
                <option value="name">Name</option>
              </select>
            </label>
          </div>
        </div>

        {placeError ? <p className="notice notice-warn">{placeError}</p> : null}
        {locating ? <p className="state-line">Finding your location...</p> : null}
        {stores.error ? <ErrorState error={stores.error} onRetry={stores.reload} /> : null}
        {stores.loading && !stores.data ? <Loading label="Loading workshops" /> : null}

        {!stores.error && !(stores.loading && !stores.data) ? (
          rows.length === 0 ? (
            <div className="shop-empty">
              <p>No workshop matches these filters.</p>
              <button type="button" className="btn btn-ghost btn-sm" onClick={clear}>
                Clear all filters
              </button>
            </div>
          ) : view === "map" ? (
            <StoresMap rows={rows} placesByStore={placesByStore} myPlace={myPlace} onLocate={askPlace} locating={locating} />
          ) : (
            <div className="store-grid">
              {rows.map((store) => (
                <StoreCard key={store.providerId} store={store} km={nearestKm(store.providerId)} />
              ))}
            </div>
          )
        ) : null}
      </section>
    </div>
  );
}

export function StoreLogo({ name, logoUrl, size = "md" }) {
  const [broken, setBroken] = useState(false);
  useEffect(() => setBroken(false), [logoUrl]);
  const letters = String(name || "?")
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((word) => word[0])
    .join("")
    .toUpperCase();
  if (logoUrl && !broken) {
    return <img className={`store-logo store-logo-${size}`} src={logoUrl} alt="" onError={() => setBroken(true)} />;
  }
  return (
    <span className={`store-logo store-logo-${size} store-logo-letters`} aria-hidden="true">
      {letters}
    </span>
  );
}

export function Stars({ rating, count }) {
  if (!count) return <span className="stars stars-new">New</span>;
  return (
    <span className="stars" title={`${rating} out of 5 from ${count} reviews`}>
      ★ {Number(rating).toFixed(1)} <span className="muted">({count})</span>
    </span>
  );
}

function StoresMap({ rows, placesByStore, myPlace, onLocate, locating }) {
  const markers = useMemo(() => {
    const list = [];
    for (const store of rows) {
      for (const c of placesByStore.get(store.providerId) || []) {
        list.push({
          id: `c${c.centerId}`,
          lat: c.lat,
          lng: c.lng,
          kind: "store",
          title: store.name,
          html: `<div class="map-info"><strong>${escapeHtml(store.name)}</strong><br><span>${escapeHtml(c.centerName)}</span><br><span>${escapeHtml(
            [c.area, c.city].filter(Boolean).join(", ")
          )}</span><br><a href="#/customer/shop/${store.providerId}">Open the workshop &rarr;</a></div>`,
        });
      }
    }
    if (myPlace) list.push({ id: "me", lat: myPlace.lat, lng: myPlace.lng, kind: "me", title: "You are here" });
    return list;
  }, [rows, placesByStore, myPlace]);

  const missing = rows.filter((s) => !(placesByStore.get(s.providerId) || []).length).length;

  return (
    <div className="stores-map">
      <MapView markers={markers} height={520} />
      <div className="stores-map-foot">
        <span className="muted">
          {missing ? `${missing} of these workshops have not put their place on the map yet.` : "Click a pin to see the workshop."}
        </span>
        {!myPlace ? (
          <button type="button" className="btn btn-ghost btn-sm" onClick={onLocate} disabled={locating}>
            Show me on the map
          </button>
        ) : null}
      </div>
    </div>
  );
}

function StoreCard({ store, km }) {
  const place = [store.area, store.city].filter(Boolean).join(", ");
  return (
    <a className="store-card" href={`#/customer/shop/${store.providerId}`}>
      <div className="store-card-top">
        <StoreLogo name={store.name} logoUrl={photoUrl("store", store.providerId, store.photoVersion)} />
        <Stars rating={store.rating} count={store.reviewsCount} />
      </div>
      <h3>{store.name}</h3>
      <p className="store-card-type">{store.categoryName}</p>
      {place || km !== null ? (
        <p className="store-card-place muted">
          {place}
          {km !== null && km !== undefined ? <span className="store-card-km"> · {formatKm(km)} away</span> : null}
        </p>
      ) : null}
      <div className="store-card-foot">
        <span>{store.servicesCount === 1 ? "1 service" : `${store.servicesCount} services`}</span>
        {store.startingPrice != null ? <span>From {money(store.startingPrice)}</span> : null}
      </div>
    </a>
  );
}
