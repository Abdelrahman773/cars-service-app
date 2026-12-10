import Logo from "../components/Logo.jsx";

// Dummy landing page. All data below is placeholder until the API is ready
// (services map to the Service table, centers to Service_Center + Location).

const SERVICES = [
  { name: "Oil and filter change", note: "Synthetic oil, new filter", duration: "45 min", price: 650 },
  { name: "Brake inspection and pads", note: "Front or rear axle", duration: "90 min", price: 1800 },
  { name: "Full diagnostic scan", note: "Engine, ABS, airbag, gearbox", duration: "60 min", price: 400 },
  { name: "Tyre rotation and balancing", note: "All four wheels", duration: "50 min", price: 500 },
  { name: "A/C check and recharge", note: "Leak test included", duration: "75 min", price: 950 },
];

const STEPS = [
  { title: "Add your car", text: "Enter the plate number once. We remember the brand, model and year for every visit." },
  { title: "Pick a service and a time", text: "See which workshops have a free slot, then book the one that suits you." },
  { title: "Drop off and track", text: "Get notified when the mechanic starts, and again when your car is ready." },
];

const CENTERS = [
  { name: "Maadi branch", area: "Maadi, Cairo", hours: "9:00 to 21:00" },
  { name: "Sheikh Zayed branch", area: "Sheikh Zayed, Giza", hours: "9:00 to 22:00" },
  { name: "Nasr City branch", area: "Nasr City, Cairo", hours: "10:00 to 20:00" },
];

export default function Landing({ session, onSignOut }) {
  const customer = session?.customer;

  return (
    <>
      <header className="nav">
        <a className="brand" href="#/">
          <Logo />
          <span className="brand-name" lang="ar" dir="rtl">هتدورها هنورها</span>
        </a>
        <nav className="nav-links" aria-label="Main">
          <a href="#services">Services</a>
          <a href="#how">How it works</a>
          <a href="#centers">Workshops</a>
        </nav>
        <div className="nav-actions">
          {customer ? (
            <>
              <span className="nav-user">Hi, {customer.name?.split(" ")[0] ?? "there"}</span>
              <button className="btn btn-ghost" onClick={onSignOut}>Sign out</button>
            </>
          ) : (
            <>
              <a className="btn btn-ghost" href="#/login">Log in</a>
              <a className="btn btn-solid" href="#/register">Create account</a>
            </>
          )}
        </div>
      </header>

      <main>
        <section className="hero">
          <div className="hero-copy">
            <h1>Your car, booked in before the engine cools.</h1>
            <p className="lede">
              Compare local workshops, see real prices and open time slots, and
              book a service in under a minute.
            </p>
            
          </div>

          <aside className="ticket" aria-label="Sample booking">
            <p className="ticket-title">Tomorrow, 10:30</p>
            <p className="ticket-main">Brake inspection and pads</p>
            <dl className="ticket-rows">
              <div><dt>Workshop</dt><dd>Maadi branch</dd></div>
              <div><dt>Duration</dt><dd>90 min</dd></div>
              <div><dt>Price</dt><dd>EGP 1,800</dd></div>
              <div><dt>Status</dt><dd className="pill">Confirmed</dd></div>
            </dl>
          </aside>
        </section>

        <section id="services" className="section">
          <h2>What it costs</h2>
          <p className="section-sub">Fixed prices, listed up front by every workshop.</p>
          <ul className="menu-board">
            {SERVICES.map((s) => (
              <li key={s.name}>
                <div>
                  <strong>{s.name}</strong>
                  <span>{s.note}</span>
                </div>
                <span className="menu-duration">{s.duration}</span>
                <span className="menu-price">EGP {s.price.toLocaleString()}</span>
              </li>
            ))}
          </ul>
        </section>

        <section id="how" className="section">
          <h2>How it works</h2>
          <ol className="steps">
            {STEPS.map((s) => (
              <li key={s.title}>
                <h3>{s.title}</h3>
                <p>{s.text}</p>
              </li>
            ))}
          </ol>
        </section>

        <section id="centers" className="section">
          <h2>Workshops near you</h2>
          <div className="centers">
            {CENTERS.map((c) => (
              <article key={c.name} className="center">
                <h3>{c.name}</h3>
                <p>{c.area}</p>
                <p className="muted">Open {c.hours}</p>
              </article>
            ))}
          </div>
        </section>

        <section className="cta">
          <h2>Ready when your car is.</h2>
          <a className="btn btn-dark btn-lg" href="#/register">Create a free account</a>
        </section>
      </main>

      <footer className="footer">
        <span><bdi lang="ar">هتدورها هنورها</bdi> car service</span>
        <span className="muted">Placeholder content for development</span>
      </footer>
    </>
  );
}
