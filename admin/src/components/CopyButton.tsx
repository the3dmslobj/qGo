import { useState } from "react";

/** Copies `text`; shows "Copied" for a moment. */
export function CopyButton({ text, label = "Copy" }: { text: string; label?: string }) {
  const [copied, setCopied] = useState(false);

  async function copy() {
    try {
      await navigator.clipboard.writeText(text);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      window.prompt("Copy this:", text);
    }
  }

  return (
    <button type="button" className="btn small" onClick={copy} aria-live="polite">
      {copied ? "Copied" : label}
    </button>
  );
}
