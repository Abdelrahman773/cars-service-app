import Logo from "../components/Logo.jsx";

const DOORS = [
  {
    title: "I own a car",
    text: "Keep your cars, bookings and service history in one account, and message the workshop directly.",
    href: "#/login",
    cta: "Customer sign in",
    alt: { href: "#/register", label: "Create an account" },
  },
  {
    title: "I run a workshop",
    text: "Publish services, centers and free hours. Accept bookings and answer customers from one place.",
    href: "#/store/login",
    cta: "Store owner sign in",
    alt: { href: "#/store/register", label: "Register your store" },
  },
];

export default function Landing({ session }) {
  const area =
    session?.role === "Provider" ? "#/store" : session?.role === "Admin" ? "#/admin" : session?.role === "Customer" ? "#/customer" : null;

  return (
    <>
      <header className="nav">
        <a className="brand" href="#/">
          <Logo />
          <span className="brand-name" lang="ar" dir="rtl">
            هتدورها هنورها
          </span>
        </a>
        <div className="nav-actions">
          {area ? (
            <a className="btn btn-solid" href={area}>
              Open my dashboard
            </a>
          ) : (
            <>
              <a className="btn btn-ghost" href="#/login">
                Log in
              </a>
              <a className="btn btn-solid" href="#/register">
                Create account
              </a>
            </>
          )}
        </div>
      </header>

      <main>
        <section className="hero">
          <div className="hero-copy">
            <h1>Car service booking, from the first search to the finished job.</h1>
            <p className="lede">
              Customers find a workshop, book a free hour and chat with the store. Store owners run their services, centers
              and hours, and answer every booking from one place.
            </p>
          </div>
          <aside className="ticket" aria-label="How the two accounts fit together">
            <p className="ticket-title">One platform, two sides</p>
            <p className="ticket-main">Car owners and workshops</p>
            <dl className="ticket-rows">
              <div>
                <dt>Customer</dt>
                <dd>Cars, bookings, chat</dd>
              </div>
              <div>
                <dt>Store owner</dt>
                <dd>Services, centers, slots</dd>
              </div>
            </dl>
          </aside>
        </section>

        <section className="section">
          <h2>Choose your door</h2>
          <p className="section-sub">Car owners and workshops each sign in with their own account.</p>
          <div className="centers">
            {DOORS.map((door) => (
              <article key={door.title} className="center">
                <h3>{door.title}</h3>
                <p className="muted">{door.text}</p>
                <p className="door-actions">
                  <a className="btn btn-solid btn-sm" href={door.href}>
                    {door.cta}
                  </a>
                  {door.alt ? (
                    <a className="btn btn-ghost btn-sm" href={door.alt.href}>
                      {door.alt.label}
                    </a>
                  ) : null}
                </p>
              </article>
            ))}
          </div>
        </section>

        <section className="section">
          <h2>How it works</h2>
          <ol className="steps">
            <li>
              <h3>Search and book</h3>
              <p>A customer picks a workshop, a service and a free hour that suits them.</p>
            </li>
            <li>
              <h3>The store runs the job</h3>
              <p>The store owner accepts the booking, starts the work and marks it completed.</p>
            </li>
            <li>
              <h3>Rate the work</h3>
              <p>When the job is completed, the customer rates the workshop so others can choose well.</p>
            </li>
          </ol>
        </section>
      </main>

      <footer className="footer">
        <span>
          <bdi lang="ar">هتدورها هنورها</bdi> car service
        </span>
        <span className="muted">CSAI202 database systems project</span>
      </footer>
    </>
  );
}
