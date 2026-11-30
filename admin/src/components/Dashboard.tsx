import type { Session } from "@supabase/supabase-js";
import { useCallback, useEffect, useState } from "react";
import { api, errorMessage, type AdminStall } from "../api";
import { toTimeInput } from "../format";
import { supabase } from "../supabase";
import { CopyButton } from "./CopyButton";
import { InvitesPanel } from "./InvitesPanel";
import { MenuPanel } from "./MenuPanel";
import { StaffPanel } from "./StaffPanel";
import { StallForm } from "./StallForm";

type Tab = "details" | "menu" | "invites" | "staff";
type Selection = { kind: "none" } | { kind: "new" } | { kind: "stall"; id: string };

export type Notify = (message: string) => void;

export function Dashboard({ session }: { session: Session }) {
  const [stalls, setStalls] = useState<AdminStall[] | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [selection, setSelection] = useState<Selection>({ kind: "none" });
  const [tab, setTab] = useState<Tab>("details");
  const [created, setCreated] = useState<{ name: string; code: string } | null>(null);
  const [toast, setToast] = useState<string | null>(null);

  const notify = useCallback<Notify>((message) => {
    setToast(message);
    window.setTimeout(() => setToast((t) => (t === message ? null : t)), 3200);
  }, []);

  const reload = useCallback(async () => {
    try {
      setStalls(await api.stalls());
      setLoadError(null);
    } catch (e) {
      setLoadError(errorMessage(e));
    }
  }, []);

  useEffect(() => {
    reload();
  }, [reload]);

  // Open the first stall once the list arrives.
  useEffect(() => {
    if (selection.kind === "none" && stalls?.length) {
      setSelection({ kind: "stall", id: stalls[0].id });
    }
  }, [stalls, selection.kind]);

  const selected =
    selection.kind === "stall" ? stalls?.find((s) => s.id === selection.id) : undefined;

  function open(id: string, nextTab: Tab = "details") {
    setSelection({ kind: "stall", id });
    setTab(nextTab);
    setCreated(null);
  }

  return (
    <div className="app">
      <header className="topbar">
        <p className="wordmark small">
          <span>q</span>Go <em>Admin</em>
        </p>
        <div className="topbar-right">
          <span className="muted hide-narrow">{session.user.email}</span>
          <button className="btn ghost small" onClick={() => supabase.auth.signOut()}>
            Sign out
          </button>
        </div>
      </header>

      <div className="layout">
        <aside className="sidebar" aria-label="Stalls">
          <div className="sidebar-head">
            <h2>Stalls</h2>
            <button
              className="btn primary small"
              onClick={() => {
                setSelection({ kind: "new" });
                setCreated(null);
              }}
            >
              + New stall
            </button>
          </div>
          {loadError && (
            <div className="error-box">
              <p>{loadError}</p>
              <button className="btn small" onClick={reload}>
                Try again
              </button>
            </div>
          )}
          {!stalls && !loadError && <div className="spinner small" aria-label="Loading stalls" />}
          {stalls?.length === 0 && <p className="muted">No stalls yet. Create the first one.</p>}
          <ul className="stall-list">
            {stalls?.map((s) => (
              <li key={s.id}>
                <button
                  className={`stall-item${selected?.id === s.id ? " active" : ""}`}
                  onClick={() => open(s.id)}
                >
                  <span className="letter">{s.order_prefix}</span>
                  <span className="stall-item-text">
                    <strong>{s.name}</strong>
                    <span className="muted">
                      {toTimeInput(s.open_from)}–{toTimeInput(s.open_until)} · {s.menu_count}{" "}
                      dishes · {s.staff_count} staff
                    </span>
                  </span>
                  {s.paused && <span className="chip">Paused</span>}
                </button>
              </li>
            ))}
          </ul>
        </aside>

        <main className="panel">
          {selection.kind === "new" && (
            <section>
              <h1>New stall</h1>
              <p className="muted lead">
                Creates the stall, its pickup slots for today and tomorrow, and a first invite code
                for its staff.
              </p>
              <StallForm
                stall={null}
                usedLetters={stalls?.map((s) => s.order_prefix) ?? []}
                onSaved={async ({ stallId, inviteCode, name }) => {
                  await reload();
                  open(stallId, "details");
                  if (inviteCode) setCreated({ name, code: inviteCode });
                  notify(`${name} created`);
                }}
                onCancel={() => setSelection(stalls?.length ? { kind: "stall", id: stalls[0].id } : { kind: "none" })}
              />
            </section>
          )}

          {selected && (
            <section>
              {created && (
                <div className="success-card" role="status">
                  <h2>{created.name} is ready</h2>
                  <p>Give this invite code to the stall's first staff member. They enter it in the app under Profile → Join as stall staff.</p>
                  <div className="code-row">
                    <span className="code big">{created.code}</span>
                    <CopyButton text={created.code} />
                  </div>
                  <p className="muted">Next, add the menu so students have something to order.</p>
                  <button className="btn primary" onClick={() => { setTab("menu"); setCreated(null); }}>
                    Add dishes
                  </button>
                </div>
              )}
              <div className="panel-head">
                <div>
                  <h1>{selected.name}</h1>
                  <p className="muted">
                    Order numbers #{selected.order_prefix}001… · {selected.order_count} orders so far
                    {selected.paused ? " · Paused" : ""}
                  </p>
                </div>
              </div>
              <nav className="tabs" role="tablist">
                {(
                  [
                    ["details", "Details"],
                    ["menu", `Menu (${selected.menu_count})`],
                    ["invites", `Invite codes (${selected.active_invites})`],
                    ["staff", `Staff (${selected.staff_count})`],
                  ] as [Tab, string][]
                ).map(([key, label]) => (
                  <button
                    key={key}
                    role="tab"
                    aria-selected={tab === key}
                    className={`tab${tab === key ? " active" : ""}`}
                    onClick={() => setTab(key)}
                  >
                    {label}
                  </button>
                ))}
              </nav>

              {tab === "details" && (
                <StallForm
                  key={selected.id}
                  stall={selected}
                  usedLetters={stalls!.filter((s) => s.id !== selected.id).map((s) => s.order_prefix)}
                  onSaved={async ({ name }) => {
                    await reload();
                    notify(`${name} saved`);
                  }}
                  onDeleted={async () => {
                    notify(`${selected.name} deleted`);
                    setSelection({ kind: "none" });
                    await reload();
                  }}
                />
              )}
              {tab === "menu" && <MenuPanel key={selected.id} stall={selected} notify={notify} onChanged={reload} />}
              {tab === "invites" && <InvitesPanel key={selected.id} stall={selected} notify={notify} onChanged={reload} />}
              {tab === "staff" && <StaffPanel key={selected.id} stall={selected} notify={notify} onChanged={reload} />}
            </section>
          )}

          {selection.kind === "none" && stalls?.length === 0 && (
            <section className="empty">
              <h1>No stalls yet</h1>
              <p className="muted">Create the canteen's first stall to get started.</p>
              <button className="btn primary" onClick={() => setSelection({ kind: "new" })}>
                + New stall
              </button>
            </section>
          )}
        </main>
      </div>

      {toast && (
        <div className="toast" role="status">
          {toast}
        </div>
      )}
    </div>
  );
}
