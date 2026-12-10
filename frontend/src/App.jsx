import { useEffect, useState } from "react";
import Landing from "./pages/Landing.jsx";
import Auth from "./pages/Auth.jsx";
import { getSession, clearSession } from "./api.js";

// Tiny hash router so the project needs no extra dependencies.
// Swap for react-router-dom whenever you like.
function useRoute() {
  const read = () => window.location.hash.replace(/^#/, "") || "/";
  const [route, setRoute] = useState(read);
  useEffect(() => {
    const onChange = () => {
      setRoute(read());
      window.scrollTo(0, 0);
    };
    window.addEventListener("hashchange", onChange);
    return () => window.removeEventListener("hashchange", onChange);
  }, []);
  return route;
}

export default function App() {
  const route = useRoute();
  const [session, setSession] = useState(getSession);

  const handleAuthed = () => {
    setSession(getSession());
    window.location.hash = "/";
  };

  const handleSignOut = () => {
    clearSession();
    setSession(null);
  };

  if (route === "/login") return <Auth mode="login" onAuthed={handleAuthed} />;
  if (route === "/register") return <Auth mode="register" onAuthed={handleAuthed} />;
  return <Landing session={session} onSignOut={handleSignOut} />;
}
