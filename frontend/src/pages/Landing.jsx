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
    text: "Publish services, centers, mechanics and free slots. Accept bookings and answer customers from one place.",
    href: "#/store/login",
    cta: "Store owner sign in",
    alt: { href: "#/store/register", label: "Register your store" },
  },
  {
    title: "I manage the platform",
    text: "Approve stores, follow bookings and complaints, and set the commission rate.",
    href: "#/admin/login",
    cta: "Admin sign in",
    alt: null,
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
              Customers book a workshop, store owners run their centers and slots, and the platform keeps an eye on stores,
              bookings and commission. Every number you see comes from the API.
            </p>
          </div>
          <aside className="ticket" aria-label="How the three accounts fit together">
            <p className="ticket-title">One database, three roles</p>
            <p className="ticket-main">Customer, store owner, admin</p>
            <dl className="ticket-rows">
              <div>
                <dt>Customer</dt>
                <dd>Cars, bookings, chat</dd>
              </div>
              <div>
                <dt>Store owner</dt>
                <dd>Services, centers, slots</dd>
              </div>
              <div>
                <dt>Admin</dt>
                <dd>Approvals, commission</dd>
              </div>
            </dl>
          </aside>
        </section>

        <section className="section">
          <h2>Choose your door</h2>
          <p className="section-sub">Each role signs in with its own account type.</p>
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
              <p>A customer picks a service and a free slot at a workshop that is approved and has availability.</p>
            </li>
            <li>
              <h3>The store runs the job</h3>
              <p>The store owner accepts the booking, assigns a mechanic and moves it to in progress and then completed.</p>
            </li>
            <li>
              <h3>The platform keeps score</h3>
              <p>Admins approve stores, resolve complaints and see commission and revenue for any period.</p>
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
