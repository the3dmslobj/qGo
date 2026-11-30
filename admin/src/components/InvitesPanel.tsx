import { useCallback, useEffect, useState } from "react";
import { api, errorMessage, type AdminStall, type Invite } from "../api";
import { INVITE_CODE_LENGTH, inviteCodeProblem, normalizeInviteCode } from "../format";
import { CopyButton } from "./CopyButton";
import type { Notify } from "./Dashboard";

interface Props {
  stall: AdminStall;
  notify: Notify;
  onChanged: () => void;
}

/** Active invite codes for the stall, plus random or chosen new ones. */
export function InvitesPanel({ stall, notify, onChanged }: Props) {
  const [invites, setInvites] = useState<Invite[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [custom, setCustom] = useState("");
  const [touched, setTouched] = useState(false);
  const [busy, setBusy] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      setInvites(await api.invites(stall.id));
      setError(null);
    } catch (e) {
      setError(errorMessage(e));
    }
  }, [stall.id]);

  useEffect(() => {
    load();
  }, [load]);

  async function create(code?: string) {
    setBusy(true);
    setFormError(null);
    try {
      const made = await api.createInvite(stall.id, code);
      notify(`Code ${made} added`);
      setCustom("");
      setTouched(false);
      await load();
      onChanged();
    } catch (e) {
      setFormError(errorMessage(e));
    } finally {
      setBusy(false);
    }
  }

  async function revoke(code: string) {
    if (!window.confirm(`Turn off ${code}? Nobody new can join with it; people who already joined stay staff.`)) return;
    try {
      await api.revokeInvite(code);
      notify(`${code} turned off`);
      await load();
      onChanged();
    } catch (e) {
      notify(errorMessage(e));
    }
  }

  const problem = touched ? inviteCodeProblem(custom) : null;

  return (
    <div className="stack">
      <p className="muted">
        Staff enter a code in the app under Profile → Join as stall staff. Staff can also make codes
        themselves on their Capacity screen.
      </p>

      <div className="card">
        {error && (
          <div className="error-box">
            <p>{error}</p>
            <button className="btn small" onClick={load}>Try again</button>
          </div>
        )}
        {!invites && !error && <div className="spinner small" aria-label="Loading codes" />}
        {invites?.length === 0 && <p className="muted">No active codes. Add one below.</p>}
        <ul className="code-list">
          {invites?.map((i) => (
            <li key={i.code}>
              <span className="code">{i.code}</span>
              <span className="muted small-text hide-narrow">
                added {new Date(i.created_at).toLocaleDateString()}
              </span>
              <span className="row tight push-right">
                <CopyButton text={i.code} />
                <button className="btn small ghost" onClick={() => revoke(i.code)}>
                  Turn off
                </button>
              </span>
            </li>
          ))}
        </ul>
      </div>

      <div className="card form">
        <h3>Add a code</h3>
        <div className="row wrap">
          <button className="btn primary" onClick={() => create()} disabled={busy}>
            New random code
          </button>
          <span className="muted">or choose one:</span>
          <form
            className="row tight wrap"
            onSubmit={(e) => {
              e.preventDefault();
              setTouched(true);
              if (!inviteCodeProblem(custom)) create(normalizeInviteCode(custom));
            }}
          >
            <input
              id="custom-code"
              aria-label="Your own code"
              className="code-input"
              value={custom}
              maxLength={14}
              placeholder="NDLBAR2468"
              onChange={(e) => {
                setCustom(e.target.value.toUpperCase());
                setFormError(null);
                if (normalizeInviteCode(e.target.value).length >= INVITE_CODE_LENGTH) setTouched(true);
              }}
            />
            <button className="btn" disabled={busy}>Add</button>
          </form>
        </div>
        <small className={problem || formError ? "error" : "hint"}>
          {formError ??
            problem ??
            `${normalizeInviteCode(custom).length}/${INVITE_CODE_LENGTH} · letters and 2–9, no I, O, 0 or 1`}
        </small>
      </div>
    </div>
  );
}
