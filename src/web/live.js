/* ==========================================================
   LIVE · the app on the database
   The app at / (Flow 5) runs on src/server/app.js only: catalogue and prices, saved units, bookings,
   Manong offers, tracking, chat, extra charges and the rating. Nothing here is simulated; the aide side
   (Team 2, or npm run mock-aide) moves a booking along and this file follows it by polling.
   "Continue with Google" is real Google sign-in (src/server/app.js, /api/auth/google).
   The ?lab prototype picker keeps its sample data. reference/mang-juan-frontend.html is a frozen copy of
   the whole prototype from before this file existed.
   ========================================================== */
if (APP5) {
  const TIER_OF = { CHECKUP: 'quick', STANDARD: 'standard', MAJOR: 'major' };
  const TYPE_OF = { quick: 'CHECKUP', standard: 'STANDARD', major: 'MAJOR' };
  const OPEN_ST = ['Requested', 'Pending Confirmation'];
  // Billing: the job is done and the Manong is logging extra charges; then he finishes it himself.
  const WORKING_ST = ['In Progress', 'Billing'];
  const ACTIVE_ST = [...OPEN_ST, 'Accepted', 'Confirmed', ...WORKING_ST];
  const BOOKING_SCREENS = ['a-finding', 'a-found', 'a-pending', 'a-declined', 'a-summary'];
  const COMPOSE_SCREENS = ['a-service', 'a-details', 'a-confirm'];
  const WATCH_SCREENS = [...BOOKING_SCREENS, 'a-home', 'a-history', 'a-account', 'a-messages', 'a-notifs'];
  const WD = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const NO_UNIT = { id: null, t: 'Add your condo unit', s: 'Tap to add where Manong should go', short: 'No unit yet' };
  const LOADING_UNIT = { id: null, t: 'Loading your unit…', s: '', short: 'Loading…' };
  const SOMEONE = { key: 'none', name: 'Your Manong', first: 'Manong', ini: 'MJ', img: '', skills: '', rating: '–', jobs: 0, vehicle: '' };
  const DEMO_OFF = { nF: [], past: [], chat: [], voucher: false, photosA: [], symptomsA: [], live: null, units: [], paid5: 0, tip: 0 };
  // This device's own lists, kept across visits. Private mode just doesn't keep them.
  const saved5 = (k, d) => {
    try {
      return JSON.parse(localStorage.getItem(k)) ?? d;
    } catch {
      return d;
    }
  };
  // Account > Notifications (U20).
  const switches5 = () => ({ book: true, ...saved5('mj_notif_sw', {}) });
  // Finished jobs the resident chose not to rate ("Skip for now"): they no longer hold up a new booking.
  const skipped5 = () => new Set(saved5('mj_skip_rate', []));
  const skip5 = (id) => {
    try {
      localStorage.setItem('mj_skip_rate', JSON.stringify([...skipped5(), id].slice(-50)));
    } catch {
      /* private mode: kept for this visit only */
    }
  };

  // ---------- state with no sample data ----------
  const freshLive = fresh;
  fresh = (v) => {
    if (v !== 'f5') return freshLive(v);
    // Logout calls fresh(): the next person on this device must not see the last resident's units.
    ADDRESSES.splice(0, ADDRESSES.length, NO_UNIT);
    return Object.assign(freshLive(v), DEMO_OFF, { sw: switches5() });
  };
  if (st.variant === 'f5') Object.assign(st, DEMO_OFF, { sw: switches5() });

  // ---------- small helpers ----------
  const codes5 = {};
  const ref5 = (id) => codes5[id] || 'MJ-' + String(id || '').slice(0, 6).toUpperCase();
  const first5 = (name) => String(name || '').split(' ')[0];
  const err5 = (e) => {
    if (e && e.code === 'UNAUTHENTICATED') return; // api5 already sent them to Log in
    toast(e && e.offline ? "Can't reach the server right now. Please try again in a moment." : (e && e.fields && Object.values(e.fields)[0]) || (e && e.message) || 'Something went wrong');
  };
  // A finished, unrated job waits for the rating for a day, then moves to Past on every device.
  const RATE_WINDOW_MS = 24 * 3600 * 1000;
  const isLive5 = (b) => ACTIVE_ST.includes(b.status) || (b.status === 'Completed' && b.aide_id && !b.reviewed_at && !b.rating_skipped_at && !skipped5().has(b.id) && Date.now() - Date.parse(b.updated_at) < RATE_WINDOW_MS);
  const settled5 = (b) => b.status === 'Completed' && (b.reviewed_at || b.rating_skipped_at || skipped5().has(b.id));
  // Extra charges need no approval: whatever the Manong logs while billing is on the bill.
  const charges5 = () => (st.live ? st.live.charges : []);
  const agreed5 = () => {
    const b = st.live && st.live.booking;
    return b ? (b.agreed_price ?? b.price_offer ?? b.base_price ?? 0) : priceA();
  };
  const total5 = () => agreed5() + charges5().reduce((a, c) => a + c.amount, 0);
  // The Manong marks the job paid once he has the money (no payment gateway).
  const paid5 = () => Boolean(st.live && st.live.booking.payment_status === 'paid');
  const openOffers5 = () => (st.live ? st.live.offers.filter((o) => o.status === 'open') : []);
  // The prototype's templates drop these strings into HTML unescaped, so no tags may get through.
  const plain = (s) => String(s ?? '').replace(/[<>]/g, '');

  // A Manong row from the database, in the shape the prototype's screens draw.
  function manong5(a) {
    if (!a) return null;
    const name = plain(a.full_name);
    const m = { key: a.id, name, first: first5(name), ini: name.split(' ').map((w) => w[0]).slice(0, 2).join('').toUpperCase(),
      img: '', skills: plain(a.skills), /* initials only, no profile photos */ rating: Number(a.rating).toFixed(1), jobs: a.jobs_count, vehicle: plain(a.vehicle) };
    MANONGS[m.key] = m;
    return m;
  }
  // The screens ask aideF() who the Manong is; it picks st.pickManong from the category roster.
  function pin5(m, cat) {
    const r = ROSTER3[cat] || (ROSTER3[cat] = []);
    const i = r.findIndex((a) => a.m.key === m.key);
    if (i >= 0) r.splice(i, 1);
    r.unshift({ m, km: 0, now: true, busy: [] });
    st.pickManong = m.key;
  }

  // ---------- real dates ----------
  // The prototype's calendar keys days 20, 21, ... from "today, Oct 20". Key 20 is now the real today.
  const today0 = () => {
    const d = new Date();
    d.setHours(0, 0, 0, 0);
    return d;
  };
  const dateOfKey = (n) => {
    const d = today0();
    d.setDate(d.getDate() + (n - 20));
    return d;
  };
  for (let n = 20; n <= 80; n++) DAY_LONG[n] = WD[dateOfKey(n).getDay()];
  // U08: book up to 30 days ahead (PO rule, 2026-12-01; the server refuses later dates).
  DAYS_F.splice(0, DAYS_F.length, ...Array.from({ length: 30 }, (_, i) => [i === 0 ? 'Today' : WD[dateOfKey(20 + i).getDay()], 20 + i]));
  // Time slots from the real clock: only times at least 30 minutes from now (the prototype's "today"
  // list was fixed at 3 PM onward).
  const slotAt = (day, t) => {
    const [, h, m, ap] = /^(\d+):(\d+) (AM|PM)$/.exec(t);
    const d = dateOfKey(day);
    d.setHours((+h % 12) + (ap === 'PM' ? 12 : 0), +m);
    return d;
  };
  slotsF = (day) => TIMES.filter((t) => slotAt(day, t) - Date.now() > 30 * 60 * 1000);
  // Every service shows the contract durations (U06; marn, 2026-12-01): Checkup 15 min, Standard 30 to
  // 60 min, Major 1+ hours. Cleaning and moving had their own estimates, and screens disagreed.
  for (const c of Object.keys(DUR3_CAT)) delete DUR3_CAT[c];
  Object.assign(FD, { quick: DUR3.q, standard: DUR3.s, major: DUR3.m });
  // Plumbing kept the prototype's own tier copy and durations; use the contract durations (U06) and
  // the plumbing wording, like every other service.
  for (const [k, c] of [['quick', 'q'], ['standard', 's'], ['major', 'm']]) {
    const d = CAT3.plumbing.tiers[c].desc.replace(/^e\.g\. /, '');
    Object.assign(TIERS_PLUMB5[k], { dur: dur3('plumbing', c), desc: d.charAt(0).toUpperCase() + d.slice(1) });
  }
  const keyOfDate = (iso) => {
    const d = new Date(iso);
    d.setHours(0, 0, 0, 0);
    return 20 + Math.round((d - today0()) / 86400000);
  };
  const fixText5 = (s) => s.replace(/Oct (\d{1,2})\b/g, (m, n) => (+n >= 20 && +n <= 80 ? `${MON[dateOfKey(+n).getMonth()]} ${dateOfKey(+n).getDate()}` : m))
    .replace(/About null mins away/g, 'Getting ready to head over');
  const fmtWhen5 = (iso) => new Date(iso).toLocaleString('en-PH', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit' });
  function fixScreen5() {
    const w = document.createTreeWalker(phone, NodeFilter.SHOW_TEXT);
    for (let n; (n = w.nextNode());) if (/Oct \d|null mins/.test(n.nodeValue)) n.nodeValue = fixText5(n.nodeValue);
    phone.querySelectorAll('.f4date b').forEach((b) => {
      const k = +b.textContent;
      if (k >= 20) b.textContent = dateOfKey(k).getDate();
    });
    const mon = (d) => d.toLocaleDateString('en-US', { month: 'long', year: 'numeric' }), last = mon(dateOfKey(20 + DAYS_F.length - 1));
    phone.querySelectorAll('.f4mon').forEach((el) => (el.textContent = mon(today0()) === last ? last : `${mon(today0())} – ${last}`));
    // The prototype marks one sample slot as fully booked; real availability isn't known yet.
    phone.querySelectorAll('.f4time[disabled]').forEach((b) => {
      b.disabled = false;
      b.dataset.act = 'time';
      b.dataset.arg = b.textContent;
    });
    // Late in the day nothing is left today: today can't be picked.
    if (!slotsF(20).length)
      phone.querySelectorAll('.f4date[data-arg="20"]').forEach((b) => {
        b.disabled = true;
        delete b.dataset.act;
      });
  }
  const renderLive = render;
  render = (c) => {
    // A dropped session (expired token) never loads units: back to "Add your condo unit".
    if (ADDRESSES[0] === LOADING_UNIT && !token5()) ADDRESSES.splice(0, ADDRESSES.length, NO_UNIT);
    renderLive(c);
    fixScreen5();
  };
  const toastLive = toast;
  toast = (m) => toastLive(fixText5(String(m)));
  // Re-render after a poll without losing a half-typed chat message.
  function rerender5() {
    const inp = phone.querySelector('.chatbar input, .f3-chatbar input');
    const v = inp && inp.value, focused = inp && document.activeElement === inp;
    render();
    const now = phone.querySelector('.chatbar input, .f3-chatbar input');
    if (now && v) now.value = v;
    if (now && focused) now.focus();
  }

  // ---------- catalogue, units and bookings from the server ----------
  let catalog5 = false;
  function applyCatalog(categories) {
    const K = { CHECKUP: 'q', STANDARD: 's', MAJOR: 'm' };
    OLD_TILES.splice(0, OLD_TILES.length);
    for (const c of categories) {
      CATS[c.key] = CATS[c.key] || { who: 'Manong', name: c.name, icon: 'wrench', pro: `${c.name} Specialist`, tone: CATS.repairs.tone, symptoms: [], materials: [['Materials', 0]] };
      CATS[c.key].name = c.name;
      CAT3[c.key] = CAT3[c.key] || { q: 'How big is the job?', issue: 'Issue', crew: 'Manong', def: 's', note: '', chips: 'Add details', symptoms: [], ph: 'Tell Manong what you need', extra: [], part: ['Part', 0, ''],
        tiers: { q: T('Checkup', '', 0, 'Base charge'), s: T('Standard service', '', 0, 'Most booked', 1), m: T('Major repair', '', 0, 'Starting price') } };
      for (const s of c.services) {
        CAT3[c.key].tiers[K[s.service_type]].price = s.base_price;
        if (c.key === 'plumbing') TIERS_PLUMB5[TIER_OF[s.service_type]].price = s.base_price;
      }
      OLD_TILES.push([c.key, c.name, CATS[c.key].icon]);
      SVC4[c.key] = c.description;
    }
    if (!st.fb) setCat5(st.cat);
  }
  function applyUnits(units) {
    st.units = units;
    const rows = units.map((x) => {
      const u = Object.fromEntries(Object.entries(x).map(([k, v]) => [k, typeof v === 'string' ? plain(v) : v]));
      return { id: u.id, t: [u.building, u.tower].filter(Boolean).join(', '),
        s: [`Unit ${u.unit_number}`, u.floor && `Floor ${u.floor}`, u.tower, u.building, u.street, u.city].filter(Boolean).join(', '),
        short: [`Unit ${u.unit_number}`, u.tower].filter(Boolean).join(', '), notes: u.notes };
    });
    ADDRESSES.splice(0, ADDRESSES.length, ...(rows.length ? rows : [NO_UNIT]));
    const keep = ADDRESSES.findIndex((a) => a.id && a.id === st.unit5);
    st.addrA = keep >= 0 ? keep : Math.max(0, units.findIndex((u) => u.is_default));
    st.unit5 = addrA().id;
  }
  function applyBookings(list) {
    list.forEach((b) => b.code && (codes5[b.id] = b.code));
    st.srv = list;
    st.past = list.filter((b) => b.aide && settled5(b)).map((b) => ({
      id: ref5(b.id), cat: CATS[b.category] ? b.category : 'repairs', tier: TIER_OF[b.service_type],
      // This booking's own category's tier name: TIERS_A holds whichever category was opened last.
      tierName: b.category !== 'plumbing' && CAT3[b.category] ? cap5(CAT3[b.category].tiers[TIER_OF[b.service_type][0]].name) : TIERS_PLUMB5[TIER_OF[b.service_type]].name,
      title: `${CATS[b.category] ? CATS[b.category].name : b.category} on ${MON[new Date(b.created_at).getMonth()]} ${new Date(b.created_at).getDate()}`,
      manong: manong5(b.aide), total: (b.agreed_price ?? b.price_offer ?? b.base_price ?? 0) + (b.charges_total || 0),
      agreed: b.agreed_price ?? b.price_offer ?? b.base_price ?? 0, extras: b.charges_total || 0, pay: b.payment_method, unpaid: b.payment_status !== 'paid', report: plain(b.report || ''),
    }));
  }
  // Signed in: units, bookings and the open booking. flow5.js calls sync5 after log-in and on Bookings.
  sync5 = async () => {
    if (!st.user) return;
    try {
      const [{ units }, { bookings }] = await Promise.all([api5('GET', '/me/units'), api5('GET', '/bookings')]);
      applyUnits(units);
      applyBookings(bookings);
      news5(bookings);
      // Opens the newest live booking when none is open, but never while a new request is being
      // filled in: opening one rewrites the category, tier and price the form uses.
      if (!st.bid && !COMPOSE_SCREENS.includes(st.screen)) {
        const a = bookings.find(isLive5);
        if (a) st.bid = a.id;
      }
      if (st.bid) await refresh5();
      else st.fb = null;
      if (WATCH_SCREENS.includes(st.screen) || st.screen === 'a-confirm') rerender5();
    } catch (e) {
      if (!e.offline) err5(e);
    }
  };

  // Phone photos are bigger than the 2 MB the server takes: send a JPEG of at most 1600 px.
  async function shrink5(file) {
    const img = await createImageBitmap(file);
    const k = Math.min(1, 1600 / Math.max(img.width, img.height));
    const c = Object.assign(document.createElement('canvas'), { width: Math.round(img.width * k), height: Math.round(img.height * k) });
    c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
    return new Promise((done) => c.toBlob(done, 'image/jpeg', 0.85));
  }

  // ---------- the open booking ----------
  const keyOf5 = (b) => (OPEN_ST.includes(b.status) ? 'finding' : b.status === 'Completed' ? 'done' : WORKING_ST.includes(b.status) || b.aide_status ? 'onway' : b.booking_type === 'scheduled' ? 'confirmed' : 'onway');
  function derive5(d) {
    const b = d.booking;
    if (b.code) codes5[b.id] = b.code;
    if (b.category !== st.cat) setCat5(b.category);
    st.cat = b.category;
    st.tierA = TIER_OF[b.service_type];
    st.when = b.booking_type === 'scheduled' ? 'schedule' : 'now';
    if (b.agreed_price != null) TIERS_A[st.tierA] = { ...TIERS_A[st.tierA], price: b.agreed_price };
    st.offer = b.price_offer;
    if (b.payment_method) st.pay = b.payment_method;
    const u = ADDRESSES.findIndex((a) => a.id && a.id === b.unit_id);
    // st.unit5 too, or the next units refresh puts the default unit back on the Confirm screen.
    if (u >= 0) Object.assign(st, { addrA: u, unit5: b.unit_id });
    const m = manong5(d.aide);
    if (m) pin5(m, b.category);
    else st.pickManong = null;
    st.eta = b.eta_minutes;
    st.arrived = b.aide_status === 'arrived' || WORKING_ST.includes(b.status);
    st.chat = d.messages.map((x) => ({ me: x.sender === 'resident', t: x.type === 'IMAGE' ? '📷 Photo' : x.body, img: x.image_url }));
    const sched = b.scheduled_for;
    // The booking's own day and time, so Confirm (after cancelling a request) shows what was booked.
    const time = sched ? new Date(sched).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' }).replace(/\s/g, ' ') : 'Now';
    if (sched) Object.assign(st, { day: keyOfDate(sched), time });
    st.fb = { status: keyOf5(b), mode: st.when, cat: b.category, tier: st.tierA, m: m || SOMEONE, bid: b.id,
      day: sched ? keyOfDate(sched) : 20, time };
  }
  function transitions5(prev, d) {
    const a = prev && prev.booking, b = d.booking;
    if (!a || a.id !== b.id) return;
    const m = manong5(d.aide) || SOMEONE, pm = manong5(prev.aide) || SOMEONE;
    const on = st.sw.book !== false; // Account > Notifications > Booking updates
    const say = (t, to = 'a-home') => {
      if (!on) return;
      pushN(t, to);
      toast(t);
    };
    if (a.aide_id && !b.aide_id && OPEN_ST.includes(b.status)) {
      say(`${pm.first} can't make it. Keep looking for another Manong, or cancel.`, 'a-history');
      st.backout5 = { id: b.id, name: pm.first }; // refresh5 asks once the screen has moved
    }
    if (b.aide_status !== a.aide_status && b.aide_status === 'on_the_way') say(`${m.first} is on the way${b.eta_minutes != null ? `, about ${b.eta_minutes} mins` : ''}`);
    else if (b.eta_minutes !== a.eta_minutes && b.aide_status === 'on_the_way') toast(`${m.first} is about ${b.eta_minutes} mins away`);
    if (b.aide_status !== a.aide_status && b.aide_status === 'arrived') say(`${m.first} has arrived`);
    if (b.status !== a.status) {
      // Arriving and starting can land in the same poll; say both.
      if (b.status === 'In Progress') say(a.aide_status === 'arrived' ? `${m.first} started the job` : `${m.first} has arrived and started the job`);
      if (b.status === 'Billing') say(`${m.first} finished the work and is preparing your bill`);
      if (b.status === 'Completed') say(`${m.first} marked the job done. Review and pay.`, 'a-history');
      if (b.status === 'Declined') say('No Manong could take your request. Nothing was charged.', 'a-history');
    }
    const newOffers = openOffers5().length; // st.live is already d here
    const oldOffers = prev.offers.filter((o) => o.status === 'open').length;
    // Offers that only reopened because the booked Manong backed out aren't new.
    if (newOffers > oldOffers && !(a.aide_id && !b.aide_id) && st.screen !== 'a-finding') say(`A Manong accepted your ${CATS[b.category] ? CATS[b.category].name.toLowerCase() : ''} request. Pick from the queue.`, 'a-history');
    const theirs = (x) => x.messages.filter((y) => y.sender === 'aide');
    if (on && theirs(d).length > theirs(prev).length && !(st.sheet && st.sheet.type === 'chat')) {
      const last = theirs(d)[theirs(d).length - 1];
      const said = last.type === 'IMAGE' ? 'sent a photo' : last.body;
      pushN(`${m.first}: ${said}`, 'a-messages');
      toast(`${m.first}: ${said}`);
    }
  }
  // Forgets the open booking. derive5 put the agreed price into the tier, so put the base prices back
  // (Confirm after a cancel showed the agreed price as the base).
  function drop5(more) {
    Object.assign(st, { bid: null, live: null, fb: null, pickManong: null }, more);
    setCat5(st.cat);
  }
  // Polls the open booking. Re-renders only when something changed.
  async function refresh5() {
    const id = st.bid;
    if (!id) return;
    let d;
    try {
      d = await api5('GET', `/bookings/${id}`);
    } catch (e) {
      if (e.code !== 'NOT_FOUND') throw e;
      // Deleted (the mock aide's clean sweep): forget it and go home.
      drop5();
      if (BOOKING_SCREENS.includes(st.screen)) go('a-home', { reset: true, replace: true });
      return sync5();
    }
    if (st.bid !== id) return;
    const prev = st.live;
    if (prev && JSON.stringify(prev) === JSON.stringify(d)) return;
    st.live = d;
    transitions5(prev, d);
    // transitions5 already told the resident; the list poll (news5) mustn't say it again.
    const was = seen5.get(id);
    if (was) seen5.set(id, { ...was, status: d.booking.status, aide_id: d.booking.aide_id, aide_status: d.booking.aide_status, open_offers: openOffers5().length,
      aide_messages: d.messages.filter((m) => m.sender === 'aide').length });
    if (!isLive5(d.booking)) {
      const onIt = BOOKING_SCREENS.includes(st.screen);
      drop5();
      // Declined while the resident watches: say so on a screen, not just a toast on Home.
      if (onIt && d.booking.status === 'Declined') {
        st.decl5 = { cat: d.booking.category, scheduled: d.booking.booking_type === 'scheduled' };
        go('a-nomanong5', { reset: true, replace: true });
        st.stack = ['a-home'];
      } else if (onIt) go('a-home', { reset: true, replace: true });
      return sync5();
    }
    derive5(d);
    const route = ROUTE_F[keyF(st.fb)];
    if (BOOKING_SCREENS.includes(st.screen) && route !== st.screen) {
      go(route, { replace: true });
      st.stack = ['a-home'];
    } else if (WATCH_SCREENS.includes(st.screen)) rerender5();
    // Open items 38/42 (marn, 2026-12-02): when the booked Manong backs out, the resident chooses.
    if (st.backout5 && st.backout5.id === id && BOOKING_SCREENS.includes(st.screen)) {
      sheet('backout5');
      st.backout5 = { ...st.backout5, id: null }; // asked once; the name stays for the sheet
    }
  }
  // U20 for every booking, not just the open one: the list is polled too, and a change on a booking
  // the resident doesn't have open becomes a notification that leads to Bookings.
  const seen5 = new Map();
  function news5(list) {
    const on = st.sw.book !== false;
    for (const b of list) {
      const was = seen5.get(b.id);
      seen5.set(b.id, b);
      if (!was || b.id === st.bid || !on) continue;
      const cat = CATS[b.category] ? CATS[b.category].name.toLowerCase() : b.category;
      const who = b.aide ? first5(b.aide.full_name) : was.aide ? first5(was.aide.full_name) : 'Your Manong';
      const say = (t) => {
        pushN(t, 'a-history');
        toast(t);
      };
      if (b.open_offers > was.open_offers && !b.aide_id) say(`A Manong accepted your ${cat} request. Pick from the queue in Bookings.`);
      if (was.aide_id && !b.aide_id && OPEN_ST.includes(b.status)) say(`${who} can't make your ${cat} job. Keep looking or cancel it in Bookings.`);
      if (b.aide_status !== was.aide_status && b.aide_status === 'on_the_way') say(`${who} is on the way for your ${cat} job`);
      if (b.aide_status !== was.aide_status && b.aide_status === 'arrived') say(`${who} has arrived for your ${cat} job`);
      if (b.status !== was.status) {
        if (b.status === 'In Progress') say(`${who} started your ${cat} job`);
        if (b.status === 'Billing') say(`${who} finished your ${cat} job and is preparing the bill`);
        if (b.status === 'Completed') say(`${who} marked your ${cat} job done. Review and pay in Bookings.`);
        if (b.status === 'Declined') say(`No Manong could take your ${cat} request. Nothing was charged.`);
      }
      if (b.aide_messages > was.aide_messages) say(`${who} sent a message about your ${cat} job`);
    }
  }
  let listing = false;
  setInterval(async () => {
    if (listing || !st.user || document.hidden) return;
    listing = true;
    try {
      const { bookings } = await api5('GET', '/bookings');
      applyBookings(bookings);
      news5(bookings);
      if (['a-home', 'a-history'].includes(st.screen) && !st.sheet) rerender5();
    } catch {
      /* offline for a moment: the next poll tries again */
    } finally {
      listing = false;
    }
  }, 6000);
  let polling = false;
  setInterval(async () => {
    if (polling || !st.user || !st.bid || document.hidden) return;
    polling = true;
    try {
      await refresh5();
    } catch {
      /* offline for a moment: the next poll tries again */
    } finally {
      polling = false;
    }
  }, 3000);

  // ---------- screens ----------
  // Home: the services come from the catalogue; the sample "recent jobs" are gone.
  // Confirm: the price is the minimum payment; Manongs accept it and queue, nobody haggles.
  const confirmLive = S['a-confirm'];
  // U08: Now or Later is chosen right on Confirm (it used to hide behind the pencil).
  const whenSeg5 = () => `<div class="tips" role="radiogroup" aria-label="When" style="margin:10px 0 2px 44px">${[['now', 'Now'], ['schedule', 'Schedule for later']].map(([k, l]) => `<button class="${st.when === k ? 'on' : ''}" role="radio" aria-checked="${st.when === k}" data-act="when5q" data-arg="${k}">${l}</button>`).join('')}</div>`;
  // U11: what the Manong will read, so the resident can check it before sending.
  const problem5 = () => {
    const sym = (st.symptomsA || []).join(', '), desc = (st.descA || '').trim(), notes = (st.notesA || '').trim();
    const pics = (st.photosA || []).map((p) => `<img src="${esc(p.src)}" alt="Photo of the issue" style="width:48px;height:48px;object-fit:cover;border-radius:8px" />`).join('');
    return `<section class="f5card f5sum"><div class="row top"><span class="ic">${i5('ic-info')}</span><div class="grow"><small>The problem</small><b>${esc(desc || sym || 'No description')}</b>
      ${desc && sym ? `<p>Symptoms: ${esc(sym)}</p>` : ''}${notes ? `<p>Notes: ${esc(notes)}</p>` : ''}${pics ? `<div style="display:flex;gap:6px;margin-top:8px">${pics}</div>` : ''}</div>
      <button class="ed" data-act="go" data-arg="a-details" aria-label="Edit the problem details">${i5('ic-pencil')}</button></div></section>`;
  };
  S['a-confirm'] = () => confirmLive().replace('<small>Your price offer</small>', '<small>Your price (minimum payment)</small>')
    .replace(/<p>Verified technicians nearby will review your request\.[^<]*<\/p>/, "<p>Verified Manongs nearby who accept your price join a queue, and you pick one. Parts or extra work your Manong logs after the job are added to your bill.</p>")
    .replace(/(aria-label="Edit time">[\s\S]*?<\/button><\/div>)/, `$1${whenSeg5()}`)
    .replace('<section class="f5card f5fare">', `${problem5()}<section class="f5card f5fare">`);
  const homeLive = S['a-home'];
  // Until the catalogue answers, Home shows placeholder rows instead of the old offline list.
  const skel5 = `<div class="f4svcs f5skel" aria-busy="true" aria-label="Loading services">${'<span class="f4svc"><i></i><span class="grow"><i></i><i></i></span></span>'.repeat(4)}</div>`;
  S['a-home'] = () => {
    const h = homeLive().replace(/<h2 class="f4h">Recent jobs in your building<\/h2><div class="f4jobs">[\s\S]*?<\/div>/, '');
    return catalog5 || st.search.trim() ? h : h.replace(/<div class="f4svcs">[\s\S]*?<\/div>/, skel5);
  };

  // Find your Manong: a queue (marn, 2026-11-30). Manongs who accept the request line up in the order
  // they accepted, all at your price; you pick one. No negotiation before the job: your price is the
  // minimum payment, and parts or extra work are settled after the service.
  S['a-finding'] = () => {
    const o = offer5();
    const list = openOffers5().map((x) => ({ m: manong5(x.aide), role: x.aide.skills, mins: 0, km: 0, price: x.price, counter: false }));
    const cards = list.map((x, i) => offerCard5(x).replace('Exact Match', `#${i + 1} in queue`).replace('Accepted your offer', 'Accepted your request'))
      .join('').replace(/<span>•<\/span><img[^>]*ic-moto[^>]*><span class="eta">[^<]*<\/span>/g, '');
    return `${statusBar()}${canopy('Find Your Manong', 'Manongs who accept your request line up here. Pick one.', { backAct: 'home' })}
  <div class="scroll f5find" style="padding-bottom:110px">${map5('inflow')}
    <div class="f5card f5status"><i></i><b>Waiting for Manongs nearby...</b><span><small>Your price (minimum)</small><b>${peso(o)}</b></span></div>
    <div class="f5oh"><h2>Manong Queue</h2><span>${list.length ? `${list.length} accepted` : 'Waiting'}</span></div>
    ${cards || '<p class="f5wait">Manongs nearby are reviewing your request. Those who accept show up here, first come first listed.</p>'}
    <button class="f5card f5warr" data-act="sheet" data-arg="warranty5"><span class="ic">${i5('ic-warranty')}</span><span class="grow"><b>Mang Juan Labor Warranty</b><small>Every booking covers 7-day labor back guarantee</small></span>${i5('ic-chev')}</button>
  </div>
  <div class="f5cta"><button class="f5stop" data-act="sheet" data-arg="cancelFind5">${i5('ic-x-big')}<span>Cancel Request</span></button></div>${homeBar}`;
  };
  // One tap used to cancel at once; ask first, like the Bookings tab does.
  SHEETS.backout5 = () => `<h3>${esc((st.backout5 && st.backout5.name) || 'Your Manong')} can't make it</h3><p class="sub">Your request is open again. Keep looking for another Manong, or cancel it. Nothing is charged.</p>
  <div class="stack"><button class="btn primary" data-act="keepLook5">Keep looking</button><button class="btn danger" data-act="dropBack5">Cancel request</button></div>`;
  SHEETS.cancelFind5 = () => `<h3>Cancel this request?</h3><p class="sub">Manongs in the queue are let go. Nothing is charged.</p>
  <div class="stack"><button class="btn danger" data-act="cancelFind5">Cancel request</button><button class="btn secondary" data-act="closeSheet">Keep waiting</button></div>`;
  AFTER['a-finding'] = () => {}; // no sample offers on a timer; the poll brings real ones

  // Tracking: ETA and arrival come from the Manong. Only he can mark the job done.
  AFTER['a-found'] = () => {};
  Object.assign(LIVE, {
    etaA: () => (st.live && st.live.booking.status === 'Billing' ? 'Billing' : st.live && st.live.booking.status === 'In Progress' ? 'Working' : st.arrived ? 'Arrived' : st.eta != null ? `~ ${st.eta} mins` : 'Getting ready'),
    etaPct: () => (st.arrived ? 100 : st.eta != null ? Math.max(10, 100 - st.eta * 4) : 15) + '%',
    km: () => (st.arrived ? 'At your building' : st.eta != null ? `About ${st.eta} mins away` : 'Preparing to head over'),
    totalA: () => peso(total5()) + '.00',
  });
  const foundLive = S['a-found'];
  S['a-found'] = () => {
    const b = st.live && st.live.booking, ref = ref5(b && b.id);
    // No GPS: the status comes from what the Manong taps on his side.
    const pass = st.live && st.live.gate_pass;
    let h = foundLive().replace(/<button class="abtn center" data-act="jobDoneA"[\s\S]*?<\/button>/, '')
      .replace('PIN: MJ-8821', pass ? `Pass code: ${esc(pass)}` : 'Tap to show the guard').replace(/MJ-8821/g, ref)
      .replace('Real-time dispatch & GPS updates to your door.', 'Updates as your Manong heads over and works.');
    if (b && b.status === 'In Progress') h = h.replace('Manong is at your door', 'Job in progress').replace('Manong Has Arrived', 'Job In Progress');
    // Once he has started, cancelling is gone but reporting a problem stays.
    const noCancel = (x) => x.replace(/<button class="agrey" data-act="sheet" data-arg="cancelReportA">[\s\S]*?<\/button>/, `<button class="agrey" data-act="sheet" data-arg="report">${ic('x')}Report an issue</button>`);
    if (b && b.status === 'Billing') h = h.replace('Manong is at your door', 'Preparing your bill').replace('Manong Has Arrived', 'Work Done');
    if (b && (b.status === 'In Progress' || b.status === 'Billing')) {
      // U14: what he has logged so far, shown while he works; it's final when he finishes the job.
      const list = charges5().map((c) => `<div><span>${esc(c.label)}</span><span>${peso(c.amount)}</span></div>`).join('');
      h = h.replace('<button class="agrey" data-act="sheet" data-arg="cancelReportA">', `<div class="greybox kv" style="margin-bottom:10px"><div><span>Agreed price</span><span>${peso(agreed5())}</span></div>${list}<div><span>Total so far</span><span><b>${peso(total5())}</b></span></div></div><button class="agrey" data-act="sheet" data-arg="cancelReportA">`);
    }
    return b && WORKING_ST.includes(b.status) ? noCancel(h) : h;
  };
  const set5 = (obj, k, value) => Object.defineProperty(obj, k, { configurable: true, enumerable: true, writable: true, value });
  set5(SHEETS, 'qr', () => {
    const d = st.live, a = d && d.aide;
    const row = (k, v) => `<div><span>${k}</span><span>${v}</span></div>`;
    const body = !a ? '<p class="sub">Your gate pass shows here once a Manong is booked.</p>'
      : `<p class="sub">Show this to the guard at ${esc(d.booking.condo_name)}.</p>
    <div class="greybox kv" style="margin-bottom:12px">${row('Manong', `<b>${esc(a.full_name)}</b>`)}${row('Booking', esc(ref5(st.bid)))}${row('Unit', esc(addrA().short))}${row('Pass code', d.gate_pass ? `<b>${esc(d.gate_pass)}</b>` : 'None on file')}</div>
    ${d.gate_pass ? '' : '<p class="sub">His accreditation here has no pass code yet, so the guard checks his name against your booking.</p>'}`;
    return `<h3 style="text-align:center">Lobby gate pass</h3>${body}<button class="btn primary" data-act="closeSheet">Done</button>`;
  });
  // Chat: the server takes up to 500 characters, and photos (sent on their own, no caption).
  const chatLive = SHEETS.chat;
  const bubble5 = (m) => `<div class="bubble ${m.me ? 'me' : 'them'}">${esc(m.t)}</div>`;
  SHEETS.chat = (s) => {
    const shown = st.chat.map((m) => (m.img ? `<div class="bubble ${m.me ? 'me' : 'them'}"><a href="${esc(m.img)}" target="_blank" rel="noopener"><img src="${esc(m.img)}" alt="Photo" style="display:block;max-width:200px;max-height:240px;border-radius:10px" /></a></div>` : bubble5(m))).join('');
    return chatLive(s).replace(st.chat.map(bubble5).join(''), shown)
      // Quick replies are the resident's side of the conversation ("I'm at the lobby" is the Manong's line).
      .replace(/I’m at the lobby/g, 'I’m home, come on up')
      .replace('<input name="m"', '<input name="m" maxlength="500"')
      .replace('<button type="submit" aria-label="Send">', `<button type="button" data-act="photo5" aria-label="Send a photo">${ic('camera')}</button><button type="submit" aria-label="Send">`);
  };
  // Past job receipt: what was actually paid, line by line, with that booking's payment method.
  SHEETS.receiptF = () => {
    const i = +st.sheet.arg2 || 0, p = st.past[i];
    if (!p) return '<h3>Receipt not found</h3><button class="btn secondary" data-act="closeSheet">Close</button>';
    const row = (k, v) => `<div><span>${k}</span><span>${v}</span></div>`;
    return `<h3>${esc(CATS[p.cat].name)}, ${esc(p.tierName.toLowerCase())}</h3><p class="sub">${p.id} • ${esc(p.title.replace(/^.* on /, ''))} • ${esc(p.manong.name)}</p>
  <div class="greybox kv" style="margin-bottom:16px">${row('Agreed price', peso(p.agreed))}${p.extras ? row('Extra charges', peso(p.extras)) : ''}${row('Total', `<b>${peso(p.total)}</b>`)}${row('Payment', `${p.pay === 'gcash' ? 'GCash' : 'Cash'}, ${p.unpaid ? 'not paid yet' : 'paid'}`)}</div>
  ${p.report ? `<p class="sub" style="margin:-6px 0 16px"><b>Work done:</b> ${esc(p.report)}</p>` : ''}
  <div class="stack"><button class="btn primary" data-act="rebookF" data-arg="${i}">Book this again</button><button class="btn secondary" data-act="closeSheet">Close</button></div>`;
  };

  // Scheduled and confirmed: real request time.
  const pendingLive = S['a-pending'];
  S['a-pending'] = () => {
    const b = st.live && st.live.booking;
    const h = pendingLive().replace(/Request sent Oct 20, 4:12 PM/, b ? `Request sent ${fmtWhen5(b.created_at)}` : 'Request sent').replace(/ confirmed at 4:15 PM/, ' confirmed');
    // Booked ahead: chat with him before the day (most Manongs have no phone number on file).
    return st.live && st.live.aide ? h.replace('<button class="agrey" data-act="sheet" data-arg="cancelF">', `<button class="agrey" data-act="sheet" data-arg="chat">${ic('msg')}Chat with ${esc(first5(st.live.aide.full_name))}</button><button class="agrey" data-act="sheet" data-arg="cancelF">`) : h;
  };

  // GCash goes straight to the Manong: show his number (GCash accounts use the mobile number) or say where to get it.
  const gcashTo5 = () => {
    const n = st.live && st.live.aide && st.live.aide.phone;
    return n ? `GCash to ${esc(n)}` : 'GCash to your Manong (ask him for his number in chat)';
  };
  // Order summary: agreed price and the extra charges (no tip in the shared schema).
  const sumLive = S['a-summary'];
  S['a-summary'] = () => {
    st.partOk = false;
    const b = st.live && st.live.booking;
    // U17: a fresh, empty rating for each booking, so nothing is submitted that the resident didn't pick.
    if (st.rated5 !== st.bid) Object.assign(st, { rated5: st.bid, stars: 0, praise: [], review: '' });
    const rows = `<div><span>Agreed price</span><span>${peso(agreed5())}</span></div>${charges5().map((c) => `<div><span>${esc(c.label)}</span><span>${peso(c.amount)}</span></div>`).join('')}${b && b.report ? `<div><span>Work done</span><span style="text-align:right;max-width:65%">${esc(b.report)}</span></div>` : ''}`;
    st.tip = 0;
    return sumLive().replace(/<div><span>Duration<\/span><span>35 mins<\/span><\/div>/, rows).replace(/#MJ-8821/g, '#' + ref5(st.bid))
      .replace(/<section class="card">\s*<div style="display:flex;gap:8px;align-items:center"><span style="color:#7a5a00">[\s\S]*?<\/section>/, '')
      // There is no payment gateway or escrow: the resident pays the Manong directly.
      .replace('GCASH PAID', paid5() ? 'PAID BY GCASH' : 'PAY BY GCASH').replace('PAY IN CASH', paid5() ? 'PAID IN CASH' : 'PAY IN CASH')
      .replace('GCash (Paid Escrow)', gcashTo5())
      .replace('<button class="f4txt" data-act="home">Skip for now</button>', '<button class="f4txt" data-act="skipRate5">Skip for now</button>')
      .replace('<b style="color:#7a5a00;font-size:15px"></b>', '<b style="color:#7a5a00;font-size:15px">Tap a star to rate</b>');
  };
  const payLive = SHEETS.payA;
  SHEETS.payA = (s) => payLive(s).replace('Held in escrow until the job is done', 'Send to your Manong after the job');
  const thanksLive = S['a-thanks'];
  // No email is sent (no email provider yet), so don't say one was.
  S['a-thanks'] = () => thanksLive().replace(/<span>Total paid<\/span><b>[^<]*<\/b>/, `<span>${st.paidOk5 ? 'Total paid' : 'Total to pay'}</span><b>${peso(st.paid5)}</b>`)
    .replace(/ We sent the receipt to [^<]*\./, ' You can download the receipt below.');

  // ---------- Bookings and Messages (U18, U12) ----------
  // Both are drawn from the server's booking list (st.srv), so every booking shows, not only the open one.
  const tierName5 = (b) => (b.category !== 'plumbing' && CAT3[b.category] ? cap5(CAT3[b.category].tiers[TIER_OF[b.service_type][0]].name) : TIERS_PLUMB5[TIER_OF[b.service_type]].name);
  const catName5 = (b) => (CATS[b.category] ? CATS[b.category].name : b.category);
  const billOf5 = (b) => Number(b.agreed_price ?? b.price_offer ?? b.base_price ?? 0) + Number(b.charges_total || 0);
  const dayOf5 = (iso) => new Date(iso).toLocaleDateString('en-PH', { weekday: 'short', month: 'short', day: 'numeric' });
  const whenOf5 = (b) => (b.scheduled_for ? fmtWhen5(b.scheduled_for) : `On-demand • ${dayOf5(b.created_at)}`);
  // What the resident sees for each state; the chip colours are Flow 5's.
  const stateOf5 = (b) => {
    if (b.aide_status === 'on_the_way') return ['On the way', 'onway'];
    if (b.aide_status === 'arrived') return ['Arrived', 'onway'];
    return {
      Requested: ['Finding a Manong', 'pending'], 'Pending Confirmation': ['Finding a Manong', 'pending'], Accepted: ['Booked', 'confirmed'],
      Confirmed: ['Confirmed', 'confirmed'], 'In Progress': ['In progress', 'onway'], Billing: ['Preparing your bill', 'onway'],
      Completed: [b.payment_status === 'paid' ? 'Paid' : 'Done, not paid yet', 'paid'], Cancelled: ['Cancelled', 'declined'], Declined: ['No Manong found', 'declined'],
    }[b.status] || [b.status, 'pending'];
  };
  const chip5 = (b) => {
    const [t, k] = stateOf5(b);
    return `<span class="f4chip ${k}">${esc(t)}</span>`;
  };
  const who5 = (b) => (b.aide ? manong5(b.aide) : null);
  const CANCEL_ST = ['Requested', 'Pending Confirmation', 'Accepted', 'Confirmed'];
  const bkRow5 = (b, act) => {
    const m = who5(b);
    return `<div class="listrow f5srow">${m ? avF(m, 44) : ic(CATS[b.category] ? CATS[b.category].icon : 'wrench')}<div class="grow" data-act="${act}" data-arg="${esc(b.id)}" role="button" tabindex="0" style="cursor:pointer">
    <b>${esc(catName5(b))}, ${esc(tierName5(b).toLowerCase())}</b><small>${esc(whenOf5(b))}${m ? ` • ${esc(m.name)}` : ''} • ${peso(billOf5(b))}</small>
    <span style="display:block;margin-top:6px">${chip5(b)}</span></div>
    ${act === 'open5' && CANCEL_ST.includes(b.status) && !b.aide_status ? `<button class="f5cxl" data-act="sheet" data-arg="cancelSrv5" data-arg2="${esc(b.id)}">Cancel</button>` : ''}</div>`;
  };
  const group5 = (title, rows) => (rows.length ? `<h3 class="f4cap" style="margin:10px 4px 8px">${title}</h3><div class="list">${rows.join('')}</div>` : '');
  S['a-history'] = () => {
    const all = st.srv || [], up = st.bkTabF !== 'past';
    const live = all.filter(isLive5);
    // Upcoming: booked ahead and not started yet, soonest first. Everything else live is happening now.
    const ahead = (b) => b.booking_type === 'scheduled' && ['Pending Confirmation', 'Confirmed'].includes(b.status) && !b.aide_status;
    const now = live.filter((b) => !ahead(b) && b.status !== 'Completed').sort((a, b) => Date.parse(b.created_at) - Date.parse(a.created_at));
    // Finished, waiting only for the resident's rating (they leave Active after a day).
    const rate = live.filter((b) => b.status === 'Completed').sort((a, b) => Date.parse(b.updated_at) - Date.parse(a.updated_at));
    const soon = live.filter(ahead).sort((a, b) => Date.parse(a.scheduled_for) - Date.parse(b.scheduled_for));
    const past = all.filter((b) => !isLive5(b)).sort((a, b) => Date.parse(b.updated_at) - Date.parse(a.updated_at));
    const empty = (t, s) => `<div class="f4empty"><img src="${A}illo-manong.png" alt="" /><b>${t}</b><p>${s}</p><button class="abtn center" data-act="tab" data-arg="a-home">Book a Manong</button></div>`;
    const body = up
      ? group5('Happening now', now.map((b) => bkRow5(b, 'open5'))) + group5('Upcoming', soon.map((b) => bkRow5(b, 'open5'))) + group5('Done, waiting for your rating', rate.map((b) => bkRow5(b, 'open5'))) || empty('Nothing booked yet', 'Your active Manong jobs will show up here.')
      : group5('Past bookings', past.map((b) => bkRow5(b, 'past5'))) || empty('No past bookings', 'Finished and cancelled jobs will show up here.');
    return tabsF(`${statusBar()}<div class="ohome">${topF('Bookings')}
    <div class="f4seg"><button class="${up ? 'on' : ''}" data-act="bkTabF" data-arg="up">Active</button><button class="${up ? '' : 'on'}" data-act="bkTabF" data-arg="past">Past</button></div>
    <div class="scroll" style="padding:8px 16px 20px">${body}</div>${oldTabs('a-history')}</div>${homeBar}`);
  };
  // A closed booking in full: the bill line by line, the rating, or why it closed.
  SHEETS.past5 = () => {
    const d = st.past5;
    if (!d) return '<h3>Loading…</h3>';
    const b = d.booking, m = d.aide ? manong5(d.aide) : null, row = (k, v) => `<div><span>${k}</span><span>${v}</span></div>`;
    const done = b.status === 'Completed';
    const bill = done
      ? row('Agreed price', peso(Number(b.agreed_price ?? b.price_offer ?? 0))) + d.charges.map((c) => row(esc(c.label), peso(c.amount))).join('') + row('Total', `<b>${peso(Number(d.total ?? billOf5(b)))}</b>`)
        + row('Payment', `${b.payment_method === 'gcash' ? 'GCash' : 'Cash'}, ${b.payment_status === 'paid' ? 'paid' : 'not paid yet'}`)
      : row('Price', peso(Number(b.price_offer ?? b.base_price ?? 0))) + row('Charged', '<b>₱0</b>') + (b.cancel_reason ? row('Reason', esc(b.cancel_reason)) : '');
    return `<h3>${esc(catName5(b))}, ${esc(tierName5(b).toLowerCase())}</h3><p class="sub">${esc(ref5(b.id))} • ${esc(whenOf5(b))}${m ? ` • ${esc(m.name)}` : ''}</p>
  <p style="margin:0 0 10px">${chip5(b)}</p>
  <div class="greybox kv" style="margin-bottom:12px">${bill}</div>
  ${b.report ? `<p class="sub" style="margin:0 0 10px"><b>Work done:</b> ${esc(b.report)}</p>` : ''}
  ${b.rating ? `<p class="sub" style="margin:0 0 14px"><b>Your rating:</b> ${'★'.repeat(b.rating)}${b.review ? ` “${esc(b.review)}”` : ''}</p>` : ''}
  <div class="stack"><button class="btn primary" data-act="rebook5" data-arg="${esc(b.id)}">Book this again</button>${m ? `<button class="btn secondary" data-act="thread5" data-arg="${esc(b.id)}">Messages with ${esc(m.first)}</button>` : ''}<button class="btn secondary" data-act="closeSheet">Close</button></div>`;
  };
  // Messages: one conversation per booking with a Manong, newest first.
  S['a-messages'] = () => {
    const rows = (st.srv || []).filter((b) => b.aide && (isLive5(b) || b.aide_messages > 0)).slice(0, 20).map((b) => {
      const m = manong5(b.aide);
      return `<button class="listrow" data-act="thread5" data-arg="${esc(b.id)}">${avF(m, 48)}<div class="grow"><b>${esc(m.name)}</b><small>${esc(catName5(b))} • ${esc(whenOf5(b))}</small><span style="display:block;margin-top:6px">${chip5(b)}</span></div>${ic('chevR')}</button>`;
    });
    return tabsF(`${statusBar()}<div class="ohome">${topF('Messages')}
  <div class="scroll" style="padding:16px"><div class="list">
    ${rows.join('') || '<p class="empty" style="margin:8px 4px 16px">Chat with your Manong opens here once you accept an offer.</p>'}</div></div>${oldTabs('a-messages')}</div>${homeBar}`);
  };
  // A closed job's chat, read only.
  SHEETS.thread5 = () => {
    const d = st.thread5, m = d && d.aide ? manong5(d.aide) : null;
    const msgs = d ? d.messages.map((x) => `<div class="bubble ${x.sender === 'resident' ? 'me' : 'them'}">${x.type === 'IMAGE' ? (x.image_url ? `<img src="${esc(x.image_url)}" alt="Photo" style="display:block;max-width:200px;max-height:240px;border-radius:10px" />` : '📷 Photo') : esc(x.body)}</div>`).join('') : '';
    return `<h3>${m ? esc(m.name) : 'Messages'}</h3><p class="sub">${d ? `${esc(catName5(d.booking))} • ${esc(whenOf5(d.booking))}. This job is closed, so the chat is read only.` : 'Loading…'}</p>
  <div class="chat" style="max-height:50vh;overflow:auto;margin-bottom:12px">${msgs || '<p class="sub">No messages on this job.</p>'}</div>
  <button class="btn secondary" data-act="closeSheet">Close</button>`;
  };

  // Account: real profile (me5 in flow5.js) with an Edit sheet; no sample promo.
  const acctLive = S['a-account'];
  S['a-account'] = () => acctLive().replace('data-act="toast" data-arg="Profile editing is not in this prototype"', 'data-act="profile5"').replace(/<button class="f4promo"[\s\S]*?<\/button>/, '')
    .replace(/(<b>Addresses<\/b><small>)\d+ saved/, `$1${st.units.length} saved`)
    .replace('data-arg="Mang Juan support replies within 5 minutes"', `data-arg="${NO_SUPPORT5}"`)
    .replace('data-arg="Terms and privacy open in your browser"', `data-arg="${NO_TERMS5}"`)
    .replace('data-arg="Language is English only in this prototype"', 'data-arg="English only for now"');
  const welcomeLive = S['a-welcome'];
  S['a-welcome'] = () => welcomeLive().replace('data-arg="Terms of Service open in your browser"', `data-arg="${NO_TERMS5}"`)
    .replace('data-arg="Privacy Policy opens in your browser"', `data-arg="${NO_TERMS5}"`);

  // Cancelled: this booking's reference and time, not the sample ones. Nothing is paid before the job,
  // so nothing is refunded, whatever the payment method.
  const cancelledLive = S['a-cancelled'];
  S['a-cancelled'] = () => {
    const c = st.cx5 || { ref: 'MJ-', at: new Date() };
    return cancelledLive().replace(/#MJ-8821/g, '#' + c.ref).replace(' • #GC-99412', '').replace('Today, 10:45 AM', fmtWhen5(c.at))
      .replace('SERVICE CANCELLED • FULL REFUND', 'SERVICE CANCELLED • NO CHARGE').replace('>REFUNDED<', '>NOT CHARGED<')
      .replace('Service Cancelled • Refund &amp; Details', 'Service Cancelled • Details').replace('<b>Payment &amp; Refund</b>', '<b>Payment</b>')
      .replace(/<div><dt>Cancellation Fee<\/dt>[\s\S]*?<div><dt>Refund Method<\/dt><dd[^>]*>[^<]*<\/dd><\/div>/, '<div><dt>Charged</dt><dd class="b">₱0.00</dd></div>')
      .replace('<dt>Original Total</dt>', '<dt>Price</dt>')
      .replace(/<b>Wallet Protection:<\/b> No cancellation penalty was charged\.[^<]*(<mark>[^<]*<\/mark>[^<]*)?/, 'No cancellation fee was charged.')
      .replace(/<p class="help">[\s\S]*?<\/button><\/section>/, '</section>');
  };

  // U20: a request no Manong could take (the aide side closed it as Declined).
  S['a-nomanong5'] = () => {
    const d = st.decl5 || {}, name = CATS[d.cat] ? CATS[d.cat].name.toLowerCase() : 'service';
    return `${statusBar()}${canopy('No Manong Available', 'Your request is closed and you won\'t be charged.', { backAct: 'home' })}
  <div class="scroll" style="margin-top:-12px;padding-top:12px"><div class="body"><section class="card"><p style="margin:0;font-size:15px;line-height:1.45">No Manong nearby could take your ${esc(name)} request${d.scheduled ? ' at that time' : ' right now'}. Try again${d.scheduled ? ' with another time' : ' in a little while, or schedule it for later'}.</p></section></div></div>
  <div class="afoot">${d.cat ? `<button class="abtn center" data-act="startA" data-arg="${esc(d.cat)}">Book ${esc(name)} again</button>` : ''}<button class="agrey" data-act="home">Back to Home</button></div>${homeBar}`;
  };

  // ---------- sheets ----------
  // Not built yet (ICM open items): password reset, reports, support chat, terms, vouchers.
  const NO_SUPPORT5 = "Support isn't in the app yet. For a job, message your Manong from Bookings.";
  const NO_TERMS5 = "The terms and privacy policy aren't published yet.";
  set5(SHEETS, 'forgot', () => `<h3>Forgot your password?</h3><p class="sub">Resetting a password in the app isn't available yet. Ask the Mang Juan team to reset it for you, then log in with the new one.</p>
  <button class="btn primary" data-act="closeSheet">OK</button>`);
  set5(SHEETS, 'report', () => `<h3>Report a problem</h3><p class="sub">Reports aren't in the app yet. For a problem with this job, tell your Manong in chat.</p>
  <div class="stack">${st.live && st.live.aide ? '<button class="btn primary" data-act="sheet" data-arg="chat">Message your Manong</button>' : ''}<button class="btn secondary" data-act="closeSheet">Close</button></div>`);
  set5(SHEETS, 'voucher', () => '<h3>Vouchers</h3><p class="sub">No vouchers yet.</p><button class="btn primary" data-act="closeSheet">OK</button>');
  const crLive = SHEETS.cancelReportA, cfLive = SHEETS.cancelFindA;
  set5(SHEETS, 'cancelReportA', (s) => crLive(s).replace('Free before Manong starts. GCash hold is released.', 'Free before Manong starts. Nothing is charged.'));
  set5(SHEETS, 'cancelFindA', (s) => cfLive(s).replace(' and release your GCash hold', ''));
  // Only booking updates exist, shown in the app while it's open (no phone notifications yet).
  set5(SHEETS, 'notifSettings', () => `<h3>Notifications</h3><p class="sub">Shown in the app while it's open. Phone notifications aren't set up yet.</p>
  <div class="opts"><div class="opt" style="cursor:default"><span class="grow"><b>Booking updates</b><small>Queue, on the way, started, done, and messages</small></span><button class="f4sw ${st.sw.book !== false ? 'on' : ''}" role="switch" aria-checked="${st.sw.book !== false}" aria-label="Booking updates" data-act="swF" data-arg="book"><i></i></button></div></div>
  <button class="btn primary" data-act="closeSheet">Done</button>`);
  SHEETS.addressA = () => `<h3>Service address</h3><p class="sub">Where should Manong go?</p>
  <div class="opts">${st.units.length ? ADDRESSES.map((a, i) => `<div class="opt ${st.addrA === i ? 'on' : ''}" style="cursor:default"><button style="display:flex;gap:12px;align-items:center;flex:1;text-align:left" data-act="pickAddrA" data-arg="${i}">${ic('building')}<span class="grow"><b>${esc(a.t)}</b><small>${esc(a.s)}</small></span>${st.addrA === i ? ic('check') : ''}</button><button class="link" data-act="editUnit5" data-arg="${esc(a.id)}" aria-label="Edit ${esc(a.short)}">${ic('pencil')}</button><button class="link" data-act="sheet" data-arg="rmUnit5" data-arg2="${esc(a.id)}" aria-label="Remove ${esc(a.short)}">${ic('x')}</button></div>`).join('') : '<p class="sub">No saved units yet.</p>'}</div>
  <div class="stack"><button class="btn primary" data-act="addUnit5">Add a unit</button><button class="btn secondary" data-act="closeSheet">Close</button></div>`;
  const field5 = (model, label, ph, max) => `<label class="sub" style="display:block;margin:10px 0 4px">${label}</label><input class="sheetin" data-model="${model}" value="${esc(st[model] || '')}" placeholder="${ph}" maxlength="${max}" aria-label="${label}" />`;
  const condoPick5 = () => {
    const list = st.condos5 || [];
    if (!list.length) return field5('u5b', 'Condo or building', 'Avida Towers Prime Taft', 100);
    if (!list.includes(st.u5b)) st.u5b = list[0];
    return `<label class="sub" style="display:block;margin:10px 0 4px" for="u5b">Condo or building</label><select id="u5b" class="sheetin" data-model="u5b" aria-label="Condo or building">${list.map((n) => `<option ${n === st.u5b ? 'selected' : ''}>${esc(n)}</option>`).join('')}</select>
  <p class="sub" style="margin:4px 0 0">Mang Juan serves these buildings for now.</p>`;
  };
  // U02: removing a unit asks first.
  SHEETS.rmUnit5 = () => {
    const a = ADDRESSES.find((x) => x.id === st.sheet.arg2);
    return `<h3>Remove this unit?</h3><p class="sub">${esc(a ? a.s : 'This unit')} won't be offered for new bookings. Bookings already made keep their address.</p>
  <div class="stack"><button class="btn danger" data-act="rmUnit5" data-arg="${esc(st.sheet.arg2)}">Remove unit</button><button class="btn secondary" data-act="sheet" data-arg="addressA">Keep it</button></div>`;
  };
  SHEETS.unit5 = () => `<h3>${st.u5id ? 'Edit your condo unit' : 'Add your condo unit'}</h3><p class="sub">So Manong knows where to go.</p><div id="unitForm">
  ${condoPick5()}${field5('u5n', 'Unit number', '12B', 20)}${field5('u5t', 'Tower (optional)', 'Tower 1', 40)}${field5('u5f', 'Floor (optional)', '12', 10)}
  ${field5('u5x', 'Notes for Manong (optional)', 'Gate 2, ask the guard', 200)}</div>
  ${st.u5err ? `<p class="f5err2" role="alert" style="margin:10px 0 0">${esc(st.u5err)}</p>` : ''}
  <div class="stack" style="margin-top:14px"><button class="btn primary" data-act="saveUnit5" ${st.busy ? 'disabled' : ''}>Save unit</button><button class="btn secondary" data-act="closeSheet">Cancel</button></div>`;
  SHEETS.profile5 = () => `<h3>Edit profile</h3><div id="profileForm">${field5('p5n', 'Full name', 'Juan Dela Cruz', 100)}${field5('p5e', 'Email', 'name@email.com', 254)}${field5('p5m', 'Mobile number', '0917 123 4567', 20)}</div>
  <div class="stack" style="margin-top:14px"><button class="btn primary" data-act="saveProfile5" ${st.busy ? 'disabled' : ''}>Save</button><button class="btn secondary" data-act="closeSheet">Cancel</button></div>`;

  // ---------- actions ----------
  // U15: a receipt or notice as a page the resident can print or save as PDF. "Label: value" lines become
  // table rows. Opens in a new tab; if the tab is blocked, it downloads as an .html file instead.
  function printable5(lines, file) {
    const rows = lines.slice(1).map((l) => {
      const i = l.indexOf(': ');
      return i > 0 ? `<tr><th>${esc(l.slice(0, i))}</th><td>${esc(l.slice(i + 2))}</td></tr>` : `<tr><td colspan="2">${esc(l)}</td></tr>`;
    }).join('');
    const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>${esc(lines[0])}</title><style>body{font:15px/1.5 system-ui,sans-serif;max-width:480px;margin:32px auto;padding:0 16px;color:#222}h1{font-size:20px}table{width:100%;border-collapse:collapse}th,td{padding:8px 0;border-bottom:1px solid #ddd;vertical-align:top}th{text-align:left;font-weight:600}td{text-align:right}td[colspan]{text-align:left}p{color:#666;font-size:13px}@media print{p{display:none}}</style></head>
<body><h1>${esc(lines[0])}</h1><table>${rows}</table><p>Use your browser's Print menu to print it or save it as a PDF.</p></body></html>`;
    const url = URL.createObjectURL(new Blob([html], { type: 'text/html' }));
    if (!window.open(url, '_blank')) Object.assign(document.createElement('a'), { href: url, download: `${file}.html` }).click();
    setTimeout(() => URL.revokeObjectURL(url), 60000);
  }
  // U15: the open booking's bill, line by line.
  function receipt5() {
    const b = st.live && st.live.booking, m = aideF(), ref = ref5(b && b.id), pay = (b && b.payment_method) || st.pay;
    const lines = ['MANG JUAN E-RECEIPT', `Booking: ${ref}`, `${tA().name}: ${peso(agreed5())}`, ...charges5().map((c) => `${c.label}: ${peso(c.amount)}`), `Total: ${peso(total5())}`,
      `Payment: ${paid5() ? 'Paid' : 'To pay'} by ${pay === 'gcash' ? 'GCash' : 'cash'}`, `Manong: ${m.name}`, ...(b && b.report ? [`Work done: ${b.report}`] : [])];
    return { ref, lines };
  }
  // Booking updates stay on this booking's Manong: a tel: link, or chat when he has no number on file.
  set5(ACT, 'call', () => {
    const a = st.live && st.live.aide, n = a && String(a.phone || '').replace(/[^\d+]/g, '');
    if (n) return void (location.href = `tel:${n}`);
    toast(a ? `${first5(a.full_name)}'s number isn't on file. Message him in chat.` : 'You can call your Manong once he is booked.');
  });
  // U19: the same service again. The request goes to every Manong nearby: a booking can't ask for one
  // Manong yet (ICM open item), so the toast doesn't promise him.
  set5(ACT, 'rebookF', (i) => {
    const p = st.past[+i];
    if (!p) return;
    st.sheet = null;
    ACT.startA(p.cat);
    st.pref5 = p.manong && p.manong.key;
    if (TIERS_A[p.tier]) st.tierA = p.tier;
    go('a-details');
    toast(`Booking ${CATS[p.cat].name.toLowerCase()} again. Any Manong nearby can accept, ${p.manong.first} too if he's free.`);
  });
  const ACT_LIVE = { confirmCancelA: ACT.confirmCancelA, cancelF: ACT.cancelF, find5: ACT.find5, startA: ACT.startA };
  const notCancellable5 = () => {
    if (!(st.live && WORKING_ST.includes(st.live.booking.status))) return false;
    st.sheet = null;
    render();
    toast("The job has started, so it can't be cancelled here. Talk to your Manong.");
    return true;
  };
  // New request: the server stores it, then Manongs answer with offers (polled).
  book5 = () => {
    const now = st.when === 'now';
    const problem = [st.descA.trim(), st.notesA.trim() && `Notes: ${st.notesA.trim()}`].filter(Boolean).join(' / ').slice(0, 300);
    api5('POST', '/bookings', {
      category: st.cat, service_type: TYPE_OF[st.tierA], booking_type: now ? 'on-demand' : 'scheduled', ...(now ? {} : { scheduled_for: realTime5() }),
      unit_id: addrA().id, problem, symptoms: st.symptomsA.slice(0, 10), price_offer: offer5(), payment_method: st.pay, ...(st.pref5 && { preferred_aide_id: st.pref5 }),
    }).then(({ booking }) => {
      st.bid = booking.id;
      st.live = null;
      photos5(booking.id, st.photosA.slice());
      return refresh5();
    }).catch((e) => {
      if (st.screen === 'a-finding') go('a-confirm', { replace: true });
      err5(e);
    });
  };
  // U04: the request's photos go up once it is saved, each shrunk to a JPEG under the server's 2 MB.
  // They are data URLs from the file picker (the CSP blocks fetch() on data:, so decode by hand).
  async function photos5(id, list) {
    const blobOf = (url) => {
      const [head, b64] = url.split(',');
      return new Blob([Uint8Array.from(atob(b64), (c) => c.charCodeAt(0))], { type: head.slice(5).split(';')[0] });
    };
    let failed = 0;
    for (const p of list.filter((x) => String(x.src).startsWith('data:'))) {
      try {
        await api5('POST', `/bookings/${id}/attachments`, await shrink5(blobOf(p.src)));
      } catch {
        failed++;
      }
    }
    if (failed) toast(`${failed} photo${failed > 1 ? 's' : ''} couldn't be added to your request`);
  }
  unbook5 = () => {
    const id = st.bid, reason = st.cxReason5 || null;
    drop5({ cxReason5: null });
    if (id) api5('PATCH', `/bookings/${id}/cancel`, { reason }).catch(err5).finally(sync5);
  };
  Object.assign(ACT, {
    social(n) {
      if (n === 'Google') return void (location.href = '/api/auth/google');
      toast(`${n} sign-in is coming soon. Use Google or your mobile number.`);
    },
    // Several bookings can be open at once (marn, 2026-12-01): a new one only puts the open one
    // away. It keeps running and stays in Bookings.
    startA(k) {
      if (st.fb) drop5();
      st.pref5 = null; // a new booking names no Manong; rebook sets one after this
      return ACT_LIVE.startA.call(ACT, k);
    },
    // Opens one of the resident's bookings from the Bookings tab.
    open5(id) {
      if (id === st.bid && st.fb) return ACT.openActiveF();
      drop5();
      st.bid = id;
      refresh5().then(() => {
        if (st.bid === id && st.fb) go(ROUTE_F[keyF(st.fb)], { reset: true });
        st.stack = ['a-home', 'a-history'];
      }).catch(err5);
    },
    // U18: a closed booking's details, fetched when opened (the list has no line items).
    past5(id) {
      st.past5 = null;
      sheet('past5');
      api5('GET', `/bookings/${id}`).then((d) => {
        st.past5 = d;
        if (st.sheet && st.sheet.type === 'past5') render();
      }).catch(err5);
    },
    // Messages: a live booking opens its own chat; a closed one shows its chat read only.
    async thread5(id) {
      const b = (st.srv || []).find((x) => x.id === id);
      try {
        if (b && isLive5(b)) {
          if (st.bid !== id) {
            drop5();
            st.bid = id;
            await refresh5();
          }
          return sheet('chat');
        }
        st.thread5 = null;
        sheet('thread5');
        st.thread5 = await api5('GET', `/bookings/${id}`);
        if (st.sheet && st.sheet.type === 'thread5') render();
      } catch (e) {
        err5(e);
      }
    },
    // U19 from any past booking: the same service and tier. The request still goes to every Manong
    // nearby (ICM open item 48).
    rebook5(id) {
      const b = (st.srv || []).find((x) => x.id === id);
      if (!b) return;
      st.sheet = null;
      ACT.startA(b.category);
      st.pref5 = b.aide_id || null;
      st.tierA = TIER_OF[b.service_type];
      go('a-details');
      const m = b.aide && first5(b.aide.full_name);
      toast(`Booking ${catName5(b).toLowerCase()} again. Any Manong nearby can accept${m ? `, ${m} too if he's free` : ''}.`);
    },
    keepLook5() {
      st.backout5 = null;
      st.sheet = null;
      render();
    },
    dropBack5() {
      st.backout5 = null;
      ACT.cancelFind5();
    },
    when5q(w) {
      st.when = w;
      if (w === 'schedule') return sheet('when5');
      render();
    },
    takePhoto() {
      const up = phone.querySelector('input[data-upload="A"]');
      if (up) up.click();
      else toast('You can add up to 3 photos');
    },
    find5() {
      if (!st.user) {
        toast('Log in to book a Manong');
        st.resume5 = 'a-confirm'; // back to this booking after logging in or signing up
        return go('a-login');
      }
      if (!addrA().id) {
        toast('Add your condo unit first');
        return ACT.addUnit5();
      }
      return ACT_LIVE.find5.call(ACT);
    },
    accept5(k) {
      const o = openOffers5().find((x) => x.aide.id === k);
      if (!o) return;
      api5('POST', `/bookings/${st.bid}/offers/${o.id}/accept`).then(() => refresh5()).then(() => {
        st.stack = ['a-home'];
        toast(`${first5(o.aide.full_name)} is booked at ${peso(o.price)}`);
      }).catch((e) => {
        err5(e);
        refresh5().catch(() => {});
      });
    },
    decline5(k) {
      const o = openOffers5().find((x) => x.aide.id === k);
      if (!o) return;
      api5('POST', `/bookings/${st.bid}/offers/${o.id}/decline`).then(() => {
        toast('Offer declined');
        return refresh5();
      }).catch(err5);
    },
    confirmCancelA() {
      if (notCancellable5()) return;
      st.cx5 = { ref: ref5(st.bid), at: new Date() };
      return ACT_LIVE.confirmCancelA.call(ACT);
    },
    cancelF() {
      if (notCancellable5()) return;
      st.cx5 = { ref: ref5(st.bid), at: new Date() };
      // The reason picked in the cancel sheet is saved with the booking (unbook5 sends it).
      const r = st.sheet && st.sheet.reason;
      st.cxReason5 = r != null && r >= 0 ? ['Plans changed', 'Fixed it myself', 'Booked the wrong time', 'Other'][r] : null;
      return ACT_LIVE.cancelF.call(ACT);
    },
    // U16: rate later. The job moves to Past and stops holding up a new booking.
    skipRate5() {
      if (st.bid) {
        skip5(st.bid);
        // Every device (open item 52). Before migration 015 this fails and the browser copy stands.
        api5('POST', `/bookings/${st.bid}/skip-rating`).catch(() => {});
      }
      drop5();
      go('a-home', { reset: true, replace: true });
      toast('Saved to Bookings, Past');
      sync5();
    },
    leaveFindF() {
      go('a-home', { reset: true, replace: true });
    },
    // A photo in chat: shrunk to a JPEG under the server's 2 MB, then sent as its own message.
    photo5() {
      if (!(st.bid && st.live && st.live.aide)) return toast('Chat opens once you accept an offer');
      const i = Object.assign(document.createElement('input'), { type: 'file', accept: 'image/*' });
      i.onchange = async () => {
        const file = i.files[0];
        if (!file) return;
        toast('Sending photo…');
        try {
          await api5('POST', `/bookings/${st.bid}/photos`, await shrink5(file));
          await refresh5();
          rerender5();
        } catch (e) {
          if (e instanceof Error) return toast("That file isn't a photo we can send");
          err5(e);
        }
      };
      i.click();
    },
    submitA() {
      const b = st.live && st.live.booking;
      if (!b) return go('a-home', { reset: true, replace: true });
      if (!st.stars) return toast('Tap a star to rate, or skip for now');
      api5('POST', `/bookings/${b.id}/review`, { rating: st.stars, praise: st.praise.slice(0, 6), review: st.review, payment_method: st.pay }).then(() => {
        st.paid5 = total5();
        st.paidOk5 = paid5();
        st.rc5 = receipt5(); // the thanks screen downloads it after the booking is let go
        drop5({ review: '', pickManong: st.pickManong }); // the thanks screen still names him
        go('a-thanks', { replace: true });
        sync5();
      }).catch(err5);
    },
    receipt() {
      const r = st.live ? receipt5() : st.rc5;
      if (!r) return toast('Open the job from Bookings to get its receipt');
      printable5(r.lines, `mang-juan-receipt-${r.ref}`);
    },
    // The cancellation notice, as a printable page like the receipt.
    notice5() {
      const c = st.cancelled;
      if (!c) return toast('Nothing to show');
      const ref = (st.cx5 && st.cx5.ref) || ref5(null);
      printable5(['MANG JUAN CANCELLATION NOTICE', `Booking: ${ref}`, `Service: ${c.tier} (${c.cat})`, `Price: ${peso(c.total)}`, 'Charged: ₱0', `Reason: ${c.reason}`, ...(c.m && c.m.key !== 'none' ? [`Manong: ${c.m.name}`] : [])], `mang-juan-cancellation-${ref}`);
    },
    pickAddrA(i) {
      st.addrA = +i;
      st.unit5 = addrA().id;
      st.sheet = null;
      render();
    },
    rmUnit5(id) {
      st.sheet = { type: 'addressA' };
      api5('DELETE', `/me/units/${id}`).then(() => toast('Unit removed')).catch(err5).finally(() => sync5().then(() => st.sheet && render()));
    },
    addUnit5() {
      Object.assign(st, { u5id: null, u5b: '', u5n: '', u5t: '', u5f: '', u5x: '', u5err: '' });
      sheet('unit5');
    },
    // U02: change a saved unit (same form, sent as a PATCH).
    editUnit5(id) {
      const u = st.units.find((x) => x.id === id);
      if (!u) return;
      Object.assign(st, { u5id: id, u5b: u.building, u5n: u.unit_number, u5t: u.tower || '', u5f: u.floor || '', u5x: u.notes || '', u5err: '' });
      sheet('unit5');
    },
    saveUnit5() {
      const body = { building: st.u5b || '', unit_number: st.u5n || '', tower: st.u5t || '', floor: st.u5f || '', notes: st.u5x || '' };
      st.busy = true;
      render();
      (st.u5id ? api5('PATCH', `/me/units/${st.u5id}`, body) : api5('POST', '/me/units', body)).then(({ unit }) => {
        Object.assign(st, { busy: false, sheet: null, unit5: unit.id, u5id: null, u5b: '', u5n: '', u5t: '', u5f: '', u5x: '', u5err: '' });
        toast('Unit saved');
        return sync5();
      }).catch((e) => {
        st.busy = false;
        st.u5err = e && !e.offline && e.code !== 'UNAUTHENTICATED' ? (e.fields && Object.values(e.fields)[0]) || e.message : '';
        render();
        shake('#unitForm');
        if (!st.u5err) err5(e);
      });
    },
    profile5() {
      const u = st.user || {};
      Object.assign(st, { p5n: u.full_name || '', p5e: u.email || '', p5m: (u.mobile_number || '').replace(/^\+63/, '0') });
      sheet('profile5');
    },
    saveProfile5() {
      st.busy = true;
      render();
      api5('PATCH', '/me', { full_name: st.p5n, email: st.p5e, mobile_number: st.p5m }).then(({ resident }) => {
        Object.assign(st, { user: resident, busy: false, sheet: null });
        render();
        toast('Profile saved');
      }).catch((e) => {
        st.busy = false;
        render();
        shake('#profileForm');
        err5(e);
      });
    },
  });

  // Flow 3 (full.js layer()) owns sendChat as a getter-only property, so plain assignment can't replace it.
  Object.defineProperty(ACT, 'sendChat', {
    configurable: true,
    enumerable: true,
    writable: true,
    value(text) {
      const t = String(text || '').trim();
      if (!t || !st.bid) return;
      if (!(st.live && st.live.aide)) return toast('Chat opens once you accept an offer');
      const mine = { me: true, t };
      st.chat.push(mine);
      render();
      api5('POST', `/bookings/${st.bid}/messages`, { body: t }).then(() => refresh5()).catch((e) => {
        // Refused (too long, chat closed): take it back off the screen, then say why.
        st.chat = st.chat.filter((m) => m !== mine);
        rerender5();
        err5(e);
      });
    },
  });

  // No sample addresses before sign-in; a signed-in resident sees "Loading" until sync5 brings them.
  applyUnits([]);
  if (token5()) ADDRESSES.splice(0, ADDRESSES.length, LOADING_UNIT);
  // #24: the accredited condos, for the unit form's picker.
  api5('GET', '/condos').then(({ condos }) => (st.condos5 = condos)).catch(() => {});
  // A changed address (#f5/...) makes app.js boot() reset the state, which forgot the signed-in resident
  // while the token stayed. Sign back in from the token, as a reload does (flow5.js DOMContentLoaded).
  addEventListener('hashchange', () => {
    if (!is5() || st.user || !token5()) return;
    api5('GET', '/me').then(({ resident }) => {
      Object.assign(st, { user: resident, api: true });
      if (['a-welcome', 'a-login'].includes(st.screen)) go('a-home', { reset: true, replace: true });
      else render();
      sync5();
    }).catch(() => {});
  });
  // #29: Escape closes a sheet, like tapping outside it.
  addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && st.sheet) {
      st.sheet = null;
      render();
    }
  });
  // The catalogue is public, so guests see real services and prices too.
  api5('GET', '/categories').then(({ categories }) => {
    applyCatalog(categories);
  }).catch(() => {}).finally(() => {
    catalog5 = true; // on failure the built-in list stays, which beats placeholders forever
    if (['a-home', 'a-service', 'a-welcome'].includes(st.screen)) render();
  });
}
