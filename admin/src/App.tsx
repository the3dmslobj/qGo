import type { Session } from "@supabase/supabase-js";
import { useEffect, useState } from "react";
import { api, errorMessage } from "./api";
import { Dashboard } from "./components/Dashboard";
import { NotAdmin } from "./components/NotAdmin";
import { SignIn } from "./components/SignIn";
import { isConfigured, supabase } from "./supabase";

type Gate =
  | { kind: "loading" }
  | { kind: "signed-out" }
  | { kind: "checking"; session: Session }
  | { kind: "not-admin"; session: Session }
  | { kind: "admin"; session: Session }
  | { kind: "error"; session: Session; message: string };

export function App() {
  const [gate, setGate] = useState<Gate>({ kind: "loading" });

  useEffect(() => {
    let cancelled = false;

    async function decide(session: Session | null) {
      if (!session) return setGate({ kind: "signed-out" });
      setGate({ kind: "checking", session });
      try {
        const admin = await api.isAdmin();
        if (!cancelled) setGate({ kind: admin ? "admin" : "not-admin", session });
      } catch (e) {
        if (!cancelled) setGate({ kind: "error", session, message: errorMessage(e) });
      }
    }

    supabase.auth.getSession().then(({ data }) => decide(data.session));
    const { data } = supabase.auth.onAuthStateChange((event, session) => {
      // Token refreshes keep the same user; don't flash the checking screen.
      if (event === "SIGNED_IN" || event === "SIGNED_OUT") decide(session);
    });
    return () => {
      cancelled = true;
      data.subscription.unsubscribe();
    };
  }, []);

  if (!isConfigured) {
    return (
      <Centered>
        <h1>Not configured</h1>
        <p className="muted">
          Set <code>VITE_SUPABASE_URL</code> and <code>VITE_SUPABASE_PUBLISHABLE_KEY</code>, then
          rebuild.
        </p>
      </Centered>
    );
  }

  switch (gate.kind) {
    case "loading":
    case "checking":
      return (
        <Centered>
          <div className="spinner" aria-label="Loading" />
        </Centered>
      );
    case "signed-out":
      return <SignIn />;
    case "not-admin":
      return <NotAdmin session={gate.session} />;
    case "error":
      return (
        <Centered>
          <h1>Couldn't check your access</h1>
          <p className="muted">{gate.message}</p>
          <div className="row">
            <button className="btn" onClick={() => location.reload()}>
              Try again
            </button>
            <button className="btn ghost" onClick={() => supabase.auth.signOut()}>
              Sign out
            </button>
          </div>
        </Centered>
      );
    case "admin":
      return <Dashboard session={gate.session} />;
  }
}

export function Centered({ children }: { children: React.ReactNode }) {
  return (
    <main className="centered">
      <div className="centered-inner">{children}</div>
    </main>
  );
}
