import { useCallback, useEffect, useState } from "react";
import { api, errorMessage, type AdminStall, type StaffMember } from "../api";
import type { Notify } from "./Dashboard";

interface Props {
  stall: AdminStall;
  notify: Notify;
  onChanged: () => void;
}

/** Who works at the stall; remove someone who left. */
export function StaffPanel({ stall, notify, onChanged }: Props) {
  const [staff, setStaff] = useState<StaffMember[] | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      setStaff(await api.staff(stall.id));
      setError(null);
    } catch (e) {
      setError(errorMessage(e));
    }
  }, [stall.id]);

  useEffect(() => {
    load();
  }, [load]);

  async function remove(member: StaffMember) {
    const who = member.display_name || member.email;
    if (!window.confirm(`Remove ${who} from ${stall.name}? They become a student and lose the staff board.`)) return;
    try {
      await api.removeStaff(member.user_id);
      notify(`${who} removed`);
      await load();
      onChanged();
    } catch (e) {
      notify(errorMessage(e));
    }
  }

  return (
    <div className="stack">
      <p className="muted">
        People join with an invite code. Removing someone makes them a student again; if they still
        have an active code they could rejoin, so turn the code off too.
      </p>
      <div className="card">
        {error && (
          <div className="error-box">
            <p>{error}</p>
            <button className="btn small" onClick={load}>Try again</button>
          </div>
        )}
        {!staff && !error && <div className="spinner small" aria-label="Loading staff" />}
        {staff?.length === 0 && <p className="muted">Nobody has joined {stall.name} yet.</p>}
        <ul className="code-list">
          {staff?.map((m) => (
            <li key={m.user_id}>
              <span>
                <strong>{m.display_name || "No name"}</strong>
                <span className="muted small-text block">{m.email}</span>
              </span>
              <button className="btn small ghost push-right" onClick={() => remove(m)}>
                Remove
              </button>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}
