<p align="center">
  <img src="assets/icon/icon.png" alt="qGo" width="112">
</p>

<h1 align="center">qGo</h1>

<p align="center">
  <b>Skip the canteen queue. Order ahead, pick a time, walk up and collect.</b>
</p>

<p align="center">
  <img src="docs/screenshots/1_stalls_light.png" alt="Stalls" width="200">
  <img src="docs/screenshots/2_stall_menu_light.png" alt="Stall menu" width="200">
  <img src="docs/screenshots/3_cart_light.png" alt="Cart and pickup slot" width="200">
  <img src="docs/screenshots/4_order_tracker_light.png" alt="Live order tracker" width="200">
</p>

---

Lunch break is short and canteen queues are long. qGo lets students order
from their phone, choose a 10-minute pickup slot, and see the exact time
their food will be ready. When it's ready, they get a notification, show a
QR code at the counter and go.

Speed is only part of it. The main thing qGo gives students is a clear
answer: **"ready at 12:42"**, not "soon".

## For students

- **See what's quiet.** Every stall shows how busy it is and its earliest
  pickup time before you open the menu.
- **Order ahead.** Browse menus, build a cart, and sold-out dishes are
  marked so you can't order them by mistake.
- **Pick your time.** Choose a 10-minute pickup slot. Each slot takes a
  limited number of orders, so the time you pick is one the stall can meet.
- **Watch it live.** Follow the order from Received to Preparing to Ready,
  with a push notification when it's done.
- **Show and go.** Show the QR code at the counter to collect. The screen
  stays awake so it's ready to scan.
- **Change your mind.** Cancel until the stall starts on it, or reorder a
  past meal in one tap.

## For stall staff

<p align="center">
  <img src="docs/screenshots/6_staff_board_tablet_light.png" alt="Staff order board on a tablet" width="640">
</p>

- **A live order board.** New orders appear as they come in and move along
  in one tap: Accept, Preparing, Ready, Collected. It works on a phone or on
  a tablet at the counter.
- **Scan to hand over.** Scan the student's QR code to mark the order
  collected, or type the order number if the camera isn't available.
- **Stay in control.** Mark dishes sold out, pause new orders, delay or
  cancel an order, and set how many orders each slot takes.
- **Handle no-shows.** Orders left uncollected for 15 minutes are flagged
  late and can be marked as no-shows.
- **Bring in your team.** Create invite codes so co-workers can join your
  stall.

## For canteen admins

A web dashboard at **[qgo-admin.vercel.app](https://qgo-admin.vercel.app)**
for adding stalls, setting opening hours, managing menus and invite codes,
and managing staff.

## Built to be relied on

- **No overbooking.** Slot limits are enforced on the server, so two people
  can't both take the last place in a slot.
- **One tap, one order.** Double taps and retries never create duplicate
  orders.
- **Secure by default.** Students only ever see their own orders and staff
  only see their own stall's. This is enforced by the database itself, not
  just hidden in the app.
- **Works on bad Wi-Fi.** If the connection drops, the last data stays on
  screen and the app catches up when it reconnects.
- **Accessible.** WCAG AA contrast in light and dark mode, screen reader
  labels, layouts that hold up at 200% text size, and large tap targets on
  the staff board.

## Under the hood

Flutter app for iOS and Android, backed by Supabase (Postgres, Auth,
Realtime, Edge Functions) with push through Firebase Cloud Messaging. The
admin dashboard is React + Vite on Vercel.

Running it locally: [docs/SETUP.md](docs/SETUP.md).
