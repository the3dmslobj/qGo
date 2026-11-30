import { useState } from "react";
import { Centered } from "../App";
import { supabase } from "../supabase";

export function SignIn() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
    setBusy(false);
    if (error) {
      setError(
        /invalid login/i.test(error.message)
          ? "Wrong email or password."
          : /fetch|network/i.test(error.message)
            ? "Can't reach the server. Check your connection."
            : error.message,
      );
    }
  }

  return (
    <Centered>
      <p className="wordmark">
        <span>q</span>Go <em>Admin</em>
      </p>
      <h1>Sign in</h1>
      <p className="muted">Use the same email and password as the qGo app.</p>
      <form className="stack" onSubmit={submit}>
        <label className="field">
          <span>Email</span>
          <input
            id="email"
            type="email"
            autoComplete="email"
            required
            value={email}
            onChange={(e) => setEmail(e.target.value)}
          />
        </label>
        <label className="field">
          <span>Password</span>
          <input
            id="password"
            type="password"
            autoComplete="current-password"
            required
            value={password}
            onChange={(e) => setPassword(e.target.value)}
          />
        </label>
        {error && (
          <p className="error" role="alert">
            {error}
          </p>
        )}
        <button className="btn primary" disabled={busy}>
          {busy ? "Signing in…" : "Sign in"}
        </button>
      </form>
    </Centered>
  );
}
