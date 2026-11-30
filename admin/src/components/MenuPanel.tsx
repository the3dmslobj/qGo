import { useCallback, useEffect, useMemo, useState } from "react";
import { api, errorMessage, type AdminStall, type MenuItem } from "../api";
import { formatBaht, parseBaht } from "../format";
import type { Notify } from "./Dashboard";

interface Props {
  stall: AdminStall;
  notify: Notify;
  onChanged: () => void;
}

/** The stall's dishes: add, edit, mark sold out, delete. */
export function MenuPanel({ stall, notify, onChanged }: Props) {
  const [items, setItems] = useState<MenuItem[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [editing, setEditing] = useState<MenuItem | "new" | null>(null);

  const load = useCallback(async () => {
    try {
      setItems(await api.menu(stall.id));
      setError(null);
    } catch (e) {
      setError(errorMessage(e));
    }
  }, [stall.id]);

  useEffect(() => {
    load();
  }, [load]);

  const categories = useMemo(
    () => [...new Set((items ?? []).map((i) => i.category))],
    [items],
  );
  const grouped = useMemo(() => {
    const map = new Map<string, MenuItem[]>();
    for (const item of items ?? []) {
      map.set(item.category, [...(map.get(item.category) ?? []), item]);
    }
    return [...map.entries()];
  }, [items]);

  async function toggle(item: MenuItem) {
    try {
      await api.saveMenuItem(item.id, stall.id, {
        name: item.name,
        description: item.description ?? "",
        priceCents: item.price_cents,
        category: item.category,
        available: !item.available,
      });
      notify(item.available ? `${item.name} marked sold out` : `${item.name} back on the menu`);
      await load();
    } catch (e) {
      notify(errorMessage(e));
    }
  }

  async function remove(item: MenuItem) {
    if (!window.confirm(`Delete ${item.name}? Past orders keep its name and price.`)) return;
    try {
      await api.deleteMenuItem(item.id);
      notify(`${item.name} deleted`);
      await load();
      onChanged();
    } catch (e) {
      notify(errorMessage(e));
    }
  }

  return (
    <div className="stack">
      <div className="row">
        <button className="btn primary" onClick={() => setEditing("new")} disabled={editing !== null}>
          + Add dish
        </button>
      </div>

      {editing && (
        <DishForm
          item={editing === "new" ? null : editing}
          categories={categories}
          onCancel={() => setEditing(null)}
          onSave={async (input) => {
            await api.saveMenuItem(editing === "new" ? null : editing.id, stall.id, input);
            notify(editing === "new" ? `${input.name.trim()} added` : `${input.name.trim()} saved`);
            setEditing(null);
            await load();
            onChanged();
          }}
        />
      )}

      {error && (
        <div className="error-box">
          <p>{error}</p>
          <button className="btn small" onClick={load}>Try again</button>
        </div>
      )}
      {!items && !error && <div className="spinner small" aria-label="Loading menu" />}
      {items?.length === 0 && !editing && (
        <div className="card empty">
          <h3>No dishes yet</h3>
          <p className="muted">Students can't order from {stall.name} until it has a menu.</p>
        </div>
      )}

      {grouped.map(([category, dishes]) => (
        <div key={category} className="card table-card">
          <h3 className="group-title">{category}</h3>
          <table className="table">
            <tbody>
              {dishes.map((item) => (
                <tr key={item.id} className={item.available ? "" : "dim"}>
                  <td>
                    <strong>{item.name}</strong>
                    {item.description && <div className="muted small-text">{item.description}</div>}
                  </td>
                  <td className="num">{formatBaht(item.price_cents)}</td>
                  <td>
                    <button className={`chip-btn${item.available ? "" : " solid"}`} onClick={() => toggle(item)}>
                      {item.available ? "Available" : "Sold out"}
                    </button>
                  </td>
                  <td className="actions">
                    <button className="btn small ghost" onClick={() => setEditing(item)} disabled={editing !== null}>
                      Edit
                    </button>
                    <button className="btn small ghost" onClick={() => remove(item)}>
                      Delete
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ))}
    </div>
  );
}

function DishForm({
  item,
  categories,
  onSave,
  onCancel,
}: {
  item: MenuItem | null;
  categories: string[];
  onSave: (input: { name: string; description: string; priceCents: number; category: string; available: boolean }) => Promise<void>;
  onCancel: () => void;
}) {
  const [name, setName] = useState(item?.name ?? "");
  const [price, setPrice] = useState(item ? String(item.price_cents / 100) : "");
  const [category, setCategory] = useState(item?.category ?? categories[0] ?? "Mains");
  const [description, setDescription] = useState(item?.description ?? "");
  const [available, setAvailable] = useState(item?.available ?? true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const priceCents = parseBaht(price);
  const priceProblem = price && priceCents === null ? "Type a price in baht, e.g. 45 or 45.50." : null;

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    if (priceCents === null) return setError("Type a price in baht, e.g. 45 or 45.50.");
    setBusy(true);
    setError(null);
    try {
      await onSave({ name, description, priceCents, category, available });
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <form className="card form" onSubmit={submit}>
      <h3>{item ? `Edit ${item.name}` : "New dish"}</h3>
      <div className="grid-2">
        <label className="field span-2">
          <span>Name</span>
          <input id="dish-name" required maxLength={60} autoFocus value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. Mango sticky rice" />
        </label>
        <label className="field">
          <span>Price (฿)</span>
          <input id="dish-price" required inputMode="decimal" value={price} onChange={(e) => setPrice(e.target.value)} placeholder="45" />
          {priceProblem && <small className="error">{priceProblem}</small>}
        </label>
        <label className="field">
          <span>Category</span>
          <input id="dish-category" list="categories" maxLength={30} value={category} onChange={(e) => setCategory(e.target.value)} />
          <datalist id="categories">
            {["Mains", "Sides", "Drinks", "Desserts", ...categories]
              .filter((c, i, all) => all.indexOf(c) === i)
              .map((c) => <option key={c} value={c} />)}
          </datalist>
        </label>
        <label className="field span-2">
          <span>Description <small>optional</small></span>
          <input id="dish-description" maxLength={200} value={description} onChange={(e) => setDescription(e.target.value)} />
        </label>
        <label className="field check span-2">
          <input id="dish-available" type="checkbox" checked={available} onChange={(e) => setAvailable(e.target.checked)} />
          <span>Available <small>untick to show it as sold out</small></span>
        </label>
      </div>
      {error && <p className="error" role="alert">{error}</p>}
      <div className="row">
        <button className="btn primary" disabled={busy || priceCents === null}>
          {busy ? "Saving…" : item ? "Save dish" : "Add dish"}
        </button>
        <button type="button" className="btn ghost" onClick={onCancel} disabled={busy}>
          Cancel
        </button>
      </div>
    </form>
  );
}
