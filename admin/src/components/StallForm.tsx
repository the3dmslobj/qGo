import { useState } from "react";
import { api, errorMessage, type AdminStall } from "../api";
import { nextFreeLetter, slotsPerDay, toTimeInput } from "../format";

interface Props {
  /** null for a new stall. */
  stall: AdminStall | null;
  usedLetters: string[];
  onSaved: (r: { stallId: string; inviteCode: string | null; name: string }) => void | Promise<void>;
  onCancel?: () => void;
  onDeleted?: () => void | Promise<void>;
}

/** Name, hours, prep time, capacity and order letter for a new or existing stall. */
export function StallForm({ stall, usedLetters, onSaved, onCancel, onDeleted }: Props) {
  const [name, setName] = useState(stall?.name ?? "");
  const [description, setDescription] = useState(stall?.description ?? "");
  const [openFrom, setOpenFrom] = useState(stall ? toTimeInput(stall.open_from) : "10:30");
  const [openUntil, setOpenUntil] = useState(stall ? toTimeInput(stall.open_until) : "14:30");
  const [prep, setPrep] = useState(stall?.prep_minutes ?? 10);
  const [capacity, setCapacity] = useState(stall?.slot_capacity ?? 8);
  const [letter, setLetter] = useState(stall?.order_prefix ?? nextFreeLetter(usedLetters));
  const [paused, setPaused] = useState(stall?.paused ?? false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const slots = slotsPerDay(openFrom, openUntil);
  const letterTaken = usedLetters.includes(letter.toUpperCase());

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const result = await api.saveStall(stall?.id ?? null, {
        name,
        description,
        openFrom,
        openUntil,
        prepMinutes: prep,
        slotCapacity: capacity,
        orderPrefix: letter,
        paused,
      });
      await onSaved({ ...result, name: name.trim() });
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  async function remove() {
    if (!stall) return;
    if (!window.confirm(`Delete ${stall.name}? Its menu, slots and invite codes are removed, and its staff become students.`)) return;
    setBusy(true);
    setError(null);
    try {
      await api.deleteStall(stall.id);
      await onDeleted?.();
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <form className="card form" onSubmit={submit}>
      <div className="grid-2">
        <label className="field span-2">
          <span>Stall name</span>
          <input id="stall-name" required maxLength={60} value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. Thai Desserts" />
        </label>
        <label className="field span-2">
          <span>Description <small>shown under the name in the app</small></span>
          <input id="stall-description" maxLength={200} value={description} onChange={(e) => setDescription(e.target.value)} placeholder="e.g. Mango sticky rice and iced desserts" />
        </label>
        <label className="field">
          <span>Opens</span>
          <input id="open-from" type="time" step={600} required value={openFrom} onChange={(e) => setOpenFrom(e.target.value)} />
        </label>
        <label className="field">
          <span>Closes</span>
          <input id="open-until" type="time" step={600} required value={openUntil} onChange={(e) => setOpenUntil(e.target.value)} />
        </label>
        <p className="hint span-2">
          {slots > 0
            ? `${slots} pickup slots a day, every 10 minutes from ${openFrom} to the last one 10 minutes before closing.`
            : "Closing time must be at least 10 minutes after opening time."}
        </p>
        <label className="field">
          <span>Orders per slot</span>
          <input id="capacity" type="number" min={1} max={100} required value={capacity} onChange={(e) => setCapacity(Number(e.target.value))} />
        </label>
        <label className="field">
          <span>Prep time (minutes)</span>
          <input id="prep" type="number" min={0} max={120} step={5} required value={prep} onChange={(e) => setPrep(Number(e.target.value))} />
        </label>
        <label className="field">
          <span>Order letter</span>
          <input
            id="letter"
            required
            maxLength={1}
            value={letter}
            onChange={(e) => setLetter(e.target.value.replace(/[^a-z]/gi, "").toUpperCase())}
            className="letter-input"
          />
          <small className={letterTaken ? "error" : "hint"}>
            {letterTaken ? `Another stall uses ${letter}.` : `Orders show as #${letter || "A"}001, #${letter || "A"}002…`}
          </small>
        </label>
        <label className="field check">
          <input id="paused" type="checkbox" checked={paused} onChange={(e) => setPaused(e.target.checked)} />
          <span>Paused <small>students can't order</small></span>
        </label>
      </div>
      <p className="hint">Staff can also change pause, orders per slot and prep time in the app.</p>

      {error && <p className="error" role="alert">{error}</p>}

      <div className="row">
        <button className="btn primary" disabled={busy || slots === 0 || letterTaken}>
          {busy ? "Saving…" : stall ? "Save changes" : "Create stall"}
        </button>
        {onCancel && (
          <button type="button" className="btn ghost" onClick={onCancel} disabled={busy}>
            Cancel
          </button>
        )}
        {stall && (
          <button
            type="button"
            className="btn danger push-right"
            onClick={remove}
            disabled={busy}
            title={stall.order_count > 0 ? "Stalls with orders can't be deleted; pause it instead." : undefined}
          >
            Delete stall
          </button>
        )}
      </div>
    </form>
  );
}
