import type { Session } from "@supabase/supabase-js";
import { Centered } from "../App";
import { supabase } from "../supabase";
import { CopyButton } from "./CopyButton";

/** Signed in, but not in the admins table: show how to become an admin. */
export function NotAdmin({ session }: { session: Session }) {
  const sql = `insert into public.admins (user_id)\nvalues ('${session.user.id}');`;
  return (
    <Centered>
      <p className="wordmark">
        <span>q</span>Go <em>Admin</em>
      </p>
      <h1>This account isn't an admin</h1>
      <p className="muted">
        You're signed in as <strong>{session.user.email}</strong>. To make this account an admin,
        run this once in the Supabase dashboard's <strong>SQL Editor</strong>, then reload this
        page.
      </p>
      <div className="code-block">
        <pre>{sql}</pre>
        <CopyButton text={sql} label="Copy SQL" />
      </div>
      <div className="row">
        <button className="btn" onClick={() => location.reload()}>
          Reload
        </button>
        <button className="btn ghost" onClick={() => supabase.auth.signOut()}>
          Sign out
        </button>
      </div>
    </Centered>
  );
}
