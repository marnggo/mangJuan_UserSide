// SQL for residents, saved addresses, the service catalogue, Manongs and bookings (db/schema.sql,
// main's schema mirrored on 2026-11-30).
// Every query is parameterised. The app talks to this object only, so tests can swap in an in-memory
// store with the same methods (tests/helpers/memoryStore.js).
//
// The API keeps its old shape (id, category key, unit, address, aide_status, rating on the booking), so
// the web client didn't have to change with the schema. The mapping lives here:
//  - category key = lower(aide_service_categories.name)
//  - a "unit" is a usr_resident_addresses row; building, street and city come from its condo
//  - the database statuses On the way / Arrived show as Accepted (on-demand) or Confirmed (scheduled)
//    plus aide_status, which is what contract.js and both apps still expect
//  - rating and review come from usr_booking_reviews (main has no tip)
//  - a booking's code (BK-1001-20261130) comes from main's trigger
import { BOOKING_STATES, BOOKING_TYPES } from '../utils/contract.js';

const S = BOOKING_STATES;
const ON_THE_WAY = 'On the way';
const ARRIVED = 'Arrived';
const OPEN = [S.REQUESTED, S.PENDING_CONFIRMATION];
const ASSIGNED = [S.ACCEPTED, S.CONFIRMED, ON_THE_WAY, ARRIVED];
// A status the API showed (Accepted, Confirmed) can be On the way or Arrived in the database.
const dbStates = (list) =>
  list.some((s) => s === S.ACCEPTED || s === S.CONFIRMED) ? [...list, ON_THE_WAY, ARRIVED] : list;

const RESIDENT =
  'resident_id AS id, email, mobile_number, full_name, is_verified_email, is_verified_number';

const BOOKING_FROM = `usr_bookings b
  JOIN aide_service_categories sc ON sc.service_category_id = b.service_category_id
  JOIN usr_resident_addresses ra ON ra.resident_address_id = b.resident_address_id
  JOIN usr_condominiums co ON co.condo_building_id = ra.condo_building_id
  LEFT JOIN usr_booking_reviews rv ON rv.booking_id = b.booking_id`;
const BOOKING = `b.booking_id AS id, lower(sc.name) AS category, b.service_type, b.booking_type,
  CASE WHEN b.status IN ('${ON_THE_WAY}', '${ARRIVED}')
    THEN CASE b.booking_type WHEN '${BOOKING_TYPES.SCHEDULED}' THEN '${S.CONFIRMED}' ELSE '${S.ACCEPTED}' END
    ELSE b.status END AS status,
  b.scheduled_for,
  concat_ws(', ', 'Unit ' || ra.unit_number, 'Floor ' || nullif(ra.floor, ''), nullif(ra.tower, ''), co.name,
    nullif(co.street, ''), nullif(co.city, '')) AS address,
  b.description AS problem, b.price_offer, b.resident_address_id AS unit_id, ra.notes AS unit_notes,
  co.condo_building_id AS condo_id, co.name AS condo_name,
  b.symptoms, b.base_price, b.payment_method, b.aide_id, b.agreed_price,
  CASE b.status WHEN '${ON_THE_WAY}' THEN 'on_the_way' WHEN '${ARRIVED}' THEN 'arrived' END AS aide_status,
  b.eta_minutes, rv.rating, rv.review, rv.reviewed_at, b.cancel_reason, b.booking_code AS code, b.report,
  b.created_at, b.updated_at,
  -- Migration 015's optional columns (open items 48, 52), read through to_jsonb so these queries keep
  -- working on a database that hasn't run it yet (they read as NULL there).
  (to_jsonb(b) ->> 'preferred_aide_id')::uuid AS preferred_aide_id,
  (to_jsonb(b) ->> 'rating_skipped_at')::timestamptz AS rating_skipped_at,
  (SELECT p.payment_status::text FROM usr_payments p WHERE p.booking_id = b.booking_id
   ORDER BY p.created_at DESC LIMIT 1) AS payment_status`;
// Photos the resident added to the request (U04); file_url is the path in the chat-images bucket.
const ATTACHMENT = 'photo_id AS id, booking_id, file_url, created_at';

// One row per Manong in the shape the apps draw. skills and categories come from their services.
// shortcut: aggregates every aide on each use; fine for tens of Manongs, make it a view or cache past that.
const AIDES = `(SELECT a.id, lower(a.first_name) AS key, concat_ws(' ', a.first_name, a.last_name) AS full_name,
    coalesce(string_agg(c.name, ' & ' ORDER BY c.sort_order), '') AS skills,
    coalesce(array_agg(lower(c.name) ORDER BY c.sort_order) FILTER (WHERE c.name IS NOT NULL), '{}') AS categories,
    -- U10: computed from residents' reviews and completed jobs; aide_aides.rating/jobs_count are never updated
    -- by either app, so they only fill in when there are no reviews yet.
    coalesce((SELECT round(avg(r.rating), 1)::float FROM usr_booking_reviews r
      JOIN usr_bookings rb ON rb.booking_id = r.booking_id WHERE rb.aide_id = a.id), a.rating::float) AS rating,
    greatest((SELECT count(*)::int FROM usr_bookings cb WHERE cb.aide_id = a.id AND cb.status = '${S.COMPLETED}'),
      a.jobs_count) AS jobs_count,
    a.profile_photo_path AS photo, NULL::text AS vehicle, a.is_active,
    a.first_name, a.last_name, nullif(a.phone_number, '') AS phone,
    (SELECT coalesce(array_agg(x.condo_building_id), '{}') FROM aide_condominium_accreditations x
     WHERE x.aide_id = a.id AND x.accreditation_status = 'Accredited') AS condos
  FROM aide_aides a
  LEFT JOIN aide_aides_service_categories ac ON ac.aide_id = a.id
  LEFT JOIN aide_service_categories c ON c.service_category_id = ac.service_category_id
  WHERE NOT a.is_deleted
  GROUP BY a.id)`;
const AIDE =
  'id, key, full_name, first_name, last_name, skills, categories, condos, rating, jobs_count, photo, vehicle, is_active, phone';
const aideJson = (a) =>
  `CASE WHEN ${a}.id IS NULL THEN NULL ELSE json_build_object('id', ${a}.id, 'key', ${a}.key,
     'full_name', ${a}.full_name, 'skills', ${a}.skills, 'rating', ${a}.rating,
     'jobs_count', ${a}.jobs_count, 'photo', ${a}.photo, 'vehicle', ${a}.vehicle) END`;
const OFFER = 'booking_offer_id AS id, booking_id, aide_id, price, kind, status, created_at';
// Charges need no approval (agreed by both PMs): the Manong logs them while billing, and voids a
// mistake. Residents and totals see only 'approved' ones, like main's usr_bookings_v.
const CHARGE = 'booking_charge_id AS id, booking_id, label, amount, status, created_at';
const BILLED = `status = 'approved'`;
// A photo message has no body; attachment_url is its path in the chat-images bucket.
const MESSAGE =
  'booking_message_id AS id, booking_id, aide_id, sender, body, message_type AS type, attachment_url, created_at';

const UNIT_FROM = `usr_resident_addresses ra JOIN usr_condominiums co ON co.condo_building_id = ra.condo_building_id`;
const UNIT = `ra.resident_address_id AS id, co.name AS building, ra.tower, ra.floor, ra.unit_number, co.street,
  co.city, ra.notes, ra.is_default, ra.created_at, ra.updated_at`;
const UNIT_COLS = ['condo_building_id', 'tower', 'floor', 'unit_number', 'notes'];

const duplicate = (e) =>
  Object.assign(new Error('duplicate resident'), {
    taken: /mobile|username/.test(String(e.constraint)) ? 'mobile_number' : 'email',
  });

export function pgStore(getDb) {
  const q = async (text, params) => (await getDb().query(text, params)).rows;
  // Runs fn(query) inside one transaction on one connection. `actor` ({ role, id }) is who the
  // status-history trigger records for any status change in it.
  async function tx(fn, actor) {
    const c = await getDb().connect();
    try {
      await c.query('BEGIN');
      if (actor)
        await c.query(
          `SELECT set_config('app.actor_role', $1, true), set_config('app.actor_id', $2, true)`,
          [actor.role, actor.id ?? ''],
        );
      const out = await fn(async (text, params) => (await c.query(text, params)).rows);
      await c.query('COMMIT');
      return out;
    } catch (e) {
      await c.query('ROLLBACK');
      throw e;
    } finally {
      c.release();
    }
  }
  const one = async (text, params) => (await q(text, params))[0] ?? null;
  // One booking in the API shape, optionally only if it is this resident's.
  const get = async (run, id, residentId) =>
    (
      await run(
        `SELECT ${BOOKING} FROM ${BOOKING_FROM} WHERE b.booking_id = $1 AND ($2::uuid IS NULL OR b.resident_id = $2)`,
        [id, residentId ?? null],
      )
    )[0] ?? null;
  // Runs an UPDATE/INSERT ... RETURNING booking_id, then reads the booking back (a CTE would see the old row).
  const write = async (run, text, params, residentId) => {
    const [row] = await run(text, params);
    return row ? get(run, row.booking_id, residentId) : null;
  };
  const resident = (id) => ({ role: 'resident', id });
  const aide = (id) => ({ role: 'aide', id });
  // Replaces a Manong's services and/or accredited condos (mock aide management).
  async function setAideLinks(t, id, { categories, condos }) {
    if (categories) {
      await t(`DELETE FROM aide_aides_service_categories WHERE aide_id = $1`, [id]);
      await t(
        `INSERT INTO aide_aides_service_categories (aide_id, service_category_id)
         SELECT $1, service_category_id FROM aide_service_categories WHERE lower(name) = ANY($2)`,
        [id, categories],
      );
    }
    if (condos) {
      await t(
        `UPDATE aide_condominium_accreditations SET accreditation_status = 'Revoked'
         WHERE aide_id = $1 AND NOT (condo_building_id = ANY($2)) AND accreditation_status = 'Accredited'`,
        [id, condos],
      );
      await t(
        `INSERT INTO aide_condominium_accreditations (aide_id, condo_building_id, accreditation_status)
         SELECT $1, condo_building_id, 'Accredited' FROM usr_condominiums WHERE condo_building_id = ANY($2)
         ON CONFLICT (aide_id, condo_building_id) DO UPDATE SET accreditation_status = 'Accredited'`,
        [id, condos],
      );
    }
  }
  const unitById = async (run, id) =>
    (await run(`SELECT ${UNIT} FROM ${UNIT_FROM} WHERE ra.resident_address_id = $1`, [id]))[0];

  return {
    ping: () => q('SELECT 1'),
    // Throws { taken: 'email' | 'mobile_number' } when the unique check fails.
    // usr_residents.username is required and unique, but nothing collects one yet (ICM open item 33),
    // so it is filled with the mobile number.
    async createResident({
      email,
      mobile_number,
      password_hash,
      full_name,
      is_verified_email = false,
      is_verified_number = false,
    }) {
      try {
        const rows = await q(
          `INSERT INTO usr_residents (email, mobile_number, password_hash, full_name, username, is_verified_email, is_verified_number)
           VALUES ($1, $2::text, $3, $4, $2::text, $5, $6) RETURNING ${RESIDENT}`,
          [email, mobile_number, password_hash, full_name, is_verified_email, is_verified_number],
        );
        return rows[0];
      } catch (e) {
        if (e.code === '23505') throw duplicate(e);
        throw e;
      }
    },
    // The only method that returns password_hash. It never leaves the server.
    findResidentForLogin({ email, mobile_number }) {
      return email
        ? one(
            `SELECT ${RESIDENT}, password_hash FROM usr_residents WHERE lower(email) = lower($1)`,
            [email],
          )
        : one(`SELECT ${RESIDENT}, password_hash FROM usr_residents WHERE mobile_number = $1`, [
            mobile_number,
          ]);
    },
    findResident(id) {
      return one(`SELECT ${RESIDENT} FROM usr_residents WHERE resident_id = $1`, [id]);
    },
    // Password reset. findResidentAuth also returns password_hash, for the server only. updatePassword
    // only writes while the stored hash is still the one the reset link was issued against, so a link
    // works once even when two requests race. Resolves to null when nothing was changed.
    findResidentAuth(id) {
      return one(`SELECT ${RESIDENT}, password_hash FROM usr_residents WHERE resident_id = $1`, [
        id,
      ]);
    },
    updatePassword(id, passwordHash, oldHash) {
      return one(
        `UPDATE usr_residents SET password_hash = $2 WHERE resident_id = $1 AND password_hash = $3 RETURNING resident_id AS id`,
        [id, passwordHash, oldHash],
      );
    },
    // U02. Throws { taken } like createResident. username follows the mobile number (open item 33),
    // or the old number would stay taken for the next person who registers it.
    async updateResident(id, { full_name, email, mobile_number }) {
      try {
        return await one(
          `UPDATE usr_residents SET full_name = COALESCE($2, full_name), email = COALESCE($3, email),
             mobile_number = COALESCE($4::text, mobile_number), username = COALESCE($4::text, username)
           WHERE resident_id = $1 RETURNING ${RESIDENT}`,
          [id, full_name ?? null, email ?? null, mobile_number ?? null],
        );
      } catch (e) {
        if (e.code === '23505') throw duplicate(e);
        throw e;
      }
    },

    // Accredited condos: the only buildings residents can save. Matched by name, ignoring case.
    findCondo(name) {
      return one(
        `SELECT condo_building_id AS id, name FROM usr_condominiums
         WHERE is_accredited AND lower(name) = lower($1)`,
        [name],
      );
    },
    async listCondos() {
      return (await q(`SELECT name FROM usr_condominiums WHERE is_accredited ORDER BY name`)).map(
        (r) => r.name,
      );
    },

    // U02 saved units (usr_resident_addresses). Archived ones are hidden. The default comes first.
    listUnits(residentId) {
      return q(
        `SELECT ${UNIT} FROM ${UNIT_FROM} WHERE ra.resident_id = $1 AND NOT ra.is_archived
         ORDER BY ra.is_default DESC, ra.created_at`,
        [residentId],
      );
    },
    findUnit(residentId, id) {
      return one(
        `SELECT ${UNIT} FROM ${UNIT_FROM}
         WHERE ra.resident_address_id = $1 AND ra.resident_id = $2 AND NOT ra.is_archived`,
        [id, residentId],
      );
    },
    // u.condo_building_id is already resolved by the caller. Returns null when the resident already
    // has `max` units. The first unit becomes the default.
    createUnit(residentId, u, max) {
      return tx(async (t) => {
        // Locks the resident row so two requests at once can't both pass the count.
        const [{ n }] = await t(
          `SELECT (SELECT count(*) FROM usr_resident_addresses WHERE resident_id = $1 AND NOT is_archived)::int AS n
           FROM usr_residents WHERE resident_id = $1 FOR UPDATE`,
          [residentId],
        );
        if (n >= max) return null;
        const isDefault = n === 0 || u.is_default === true;
        if (isDefault)
          await t(`UPDATE usr_resident_addresses SET is_default = false WHERE resident_id = $1`, [
            residentId,
          ]);
        const [{ id }] = await t(
          `INSERT INTO usr_resident_addresses (resident_id, ${UNIT_COLS.join(', ')}, is_default)
           VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING resident_address_id AS id`,
          [residentId, ...UNIT_COLS.map((k) => u[k] ?? ''), isDefault],
        );
        return unitById(t, id);
      });
    },
    // Returns null when the unit isn't the resident's. A unit a booking already uses is never changed
    // (the booking must keep showing where the job was): it is archived and the edit becomes a new row.
    updateUnit(residentId, id, u) {
      return tx(async (t) => {
        const [old] = await t(
          `SELECT ra.*, EXISTS (SELECT 1 FROM usr_bookings b WHERE b.resident_address_id = ra.resident_address_id) AS used
           FROM usr_resident_addresses ra
           WHERE ra.resident_address_id = $1 AND ra.resident_id = $2 AND NOT ra.is_archived FOR UPDATE`,
          [id, residentId],
        );
        if (!old) return null;
        const next = { ...old, ...u };
        if (u.is_default === true)
          await t(`UPDATE usr_resident_addresses SET is_default = false WHERE resident_id = $1`, [
            residentId,
          ]);
        if (!old.used) {
          await t(
            `UPDATE usr_resident_addresses SET ${UNIT_COLS.map((k, i) => `${k} = $${i + 2}`).join(', ')}, is_default = $7
             WHERE resident_address_id = $1`,
            [id, ...UNIT_COLS.map((k) => next[k]), next.is_default],
          );
          return unitById(t, id);
        }
        await t(
          `UPDATE usr_resident_addresses SET is_archived = true, is_default = false WHERE resident_address_id = $1`,
          [id],
        );
        const [row] = await t(
          `INSERT INTO usr_resident_addresses (resident_id, ${UNIT_COLS.join(', ')}, is_default)
           VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING resident_address_id AS id`,
          [residentId, ...UNIT_COLS.map((k) => next[k]), next.is_default],
        );
        return unitById(t, row.id);
      });
    },
    // Archived, never deleted: old bookings still point at it.
    async deleteUnit(residentId, id) {
      const rows = await q(
        `UPDATE usr_resident_addresses SET is_archived = true, is_default = false
         WHERE resident_address_id = $1 AND resident_id = $2 AND NOT is_archived RETURNING 1`,
        [id, residentId],
      );
      return rows.length > 0;
    },

    // U03, U06. Inactive categories are hidden from the catalogue and can't be booked.
    async listCatalog() {
      const [categories, prices] = await Promise.all([
        q(
          `SELECT lower(name) AS key, name, description FROM aide_service_categories
           WHERE is_active ORDER BY sort_order, name`,
        ),
        q(
          `SELECT lower(c.name) AS category, p.service_type, p.base_price
           FROM aide_service_prices p JOIN aide_service_categories c ON c.service_category_id = p.service_category_id`,
        ),
      ]);
      return { categories, prices };
    },
    findPrice(category, service_type) {
      return one(
        `SELECT p.base_price, p.service_category_id FROM aide_service_prices p
         JOIN aide_service_categories c ON c.service_category_id = p.service_category_id AND c.is_active
         WHERE lower(c.name) = $1 AND p.service_type = $2`,
        [category, service_type],
      );
    },

    // b.unit_id is one of the resident's saved units; b.service_category_id comes from findPrice.
    // preferred_aide_id is written only when given, so booking works before migration 015 is run.
    async createBooking(residentId, b) {
      try {
        return await this.insertBooking(residentId, b);
      } catch (e) {
        // 42703 undefined_column: migration 015 isn't run here yet, so book without naming him.
        if (e.code !== '42703' || !b.preferred_aide_id) throw e;
        return this.insertBooking(residentId, { ...b, preferred_aide_id: null });
      }
    },
    insertBooking(residentId, b) {
      const pref = b.preferred_aide_id ? [b.preferred_aide_id] : [];
      return tx(
        (t) =>
          write(
            t,
            `INSERT INTO usr_bookings (resident_id, resident_address_id, service_category_id, service_type, booking_type,
               status, scheduled_for, description, price_offer, symptoms, base_price, payment_method${pref.length ? ', preferred_aide_id' : ''})
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12${pref.length ? ', $13' : ''}) RETURNING booking_id`,
            [
              residentId,
              b.unit_id,
              b.service_category_id,
              b.service_type,
              b.booking_type,
              b.status,
              b.scheduled_for,
              b.problem,
              b.price_offer,
              b.symptoms,
              b.base_price,
              b.payment_method ?? null,
              ...pref,
            ],
          ),
        resident(residentId),
      );
    },
    // U18. Each with its Manong and the extra charges, for history and receipts. open_offers and
    // aide_messages let the app notice news on bookings the resident doesn't have open (U20).
    listBookings(residentId) {
      return q(
        `SELECT ${BOOKING}, ${aideJson('a')} AS aide,
           (SELECT COALESCE(sum(c.amount), 0) FROM usr_booking_charges c
            WHERE c.booking_id = b.booking_id AND c.${BILLED}) AS charges_total,
           (SELECT count(*)::int FROM usr_booking_offers o
            WHERE o.booking_id = b.booking_id AND o.status = 'open') AS open_offers,
           (SELECT count(*)::int FROM usr_booking_messages m
            WHERE m.booking_id = b.booking_id AND m.aide_id = b.aide_id AND m.sender = 'aide') AS aide_messages
         FROM ${BOOKING_FROM} LEFT JOIN ${AIDES} a ON a.id = b.aide_id
         WHERE b.resident_id = $1 ORDER BY b.created_at DESC LIMIT 100`,
        [residentId],
      );
    },
    // Everything the resident app polls for one booking. Chat shows only the current Manong's thread.
    async bookingDetail(residentId, id) {
      const booking = await get(q, id, residentId);
      if (!booking) return null;
      const [aideRow, offers, charges, messages, attachments] = await Promise.all([
        booking.aide_id
          ? one(`SELECT ${AIDE} FROM ${AIDES} a WHERE a.id = $1`, [booking.aide_id])
          : null,
        q(
          `SELECT o.booking_offer_id AS id, o.price, o.kind, o.status, o.created_at, ${aideJson('a')} AS aide
           FROM usr_booking_offers o JOIN ${AIDES} a ON a.id = o.aide_id
           WHERE o.booking_id = $1 ORDER BY o.created_at`,
          [id],
        ),
        q(
          `SELECT ${CHARGE} FROM usr_booking_charges WHERE booking_id = $1 AND ${BILLED} ORDER BY created_at`,
          [id],
        ),
        booking.aide_id
          ? q(
              `SELECT ${MESSAGE} FROM usr_booking_messages WHERE booking_id = $1 AND aide_id = $2
               ORDER BY created_at LIMIT 200`,
              [id, booking.aide_id],
            )
          : [],
        q(
          `SELECT ${ATTACHMENT} FROM aide_booking_attachments
           WHERE booking_id = $1 AND attachment_type = 'booking_photo' ORDER BY created_at`,
          [id],
        ),
      ]);
      return {
        booking,
        aide: aideRow,
        offers,
        charges,
        messages,
        attachments,
      };
    },
    // Rows typed 'part' or 'receipt' are the Manong's billing photos (Team 2), not ours.
    // A request photo, while nobody is booked yet and fewer than `max` are saved.
    // Returns the row, or null when the request is closed or full.
    addAttachment(residentId, bookingId, path, max) {
      return one(
        `INSERT INTO aide_booking_attachments (booking_id, file_url, attachment_type)
         SELECT booking_id, $3, 'booking_photo' FROM usr_bookings
         WHERE booking_id = $1 AND resident_id = $2 AND status = ANY($4)
           AND (SELECT count(*) FROM aide_booking_attachments a
                WHERE a.booking_id = $1 AND a.attachment_type = 'booking_photo') < $5
         RETURNING ${ATTACHMENT}`,
        [bookingId, residentId, path, OPEN, max],
      );
    },
    removeAttachment(id) {
      return q(`DELETE FROM aide_booking_attachments WHERE photo_id = $1`, [id]);
    },
    // The resident picks one Manong from the queue: he is booked at the resident's price (the minimum
    // payment), and the rest of the queue expires.
    // Returns { booking } or { error: 'NOT_FOUND' | 'CLOSED' }.
    acceptOffer(residentId, bookingId, offerId) {
      return tx(async (t) => {
        const [b] = await t(
          `SELECT booking_type, status, aide_id FROM usr_bookings WHERE booking_id = $1 AND resident_id = $2 FOR UPDATE`,
          [bookingId, residentId],
        );
        const [o] = b
          ? await t(
              `SELECT aide_id, price, status FROM usr_booking_offers WHERE booking_offer_id = $1 AND booking_id = $2`,
              [offerId, bookingId],
            )
          : [];
        if (!o) return { error: 'NOT_FOUND' };
        if (b.aide_id || !OPEN.includes(b.status) || o.status !== 'open')
          return { error: 'CLOSED' };
        const to = b.booking_type === BOOKING_TYPES.SCHEDULED ? S.CONFIRMED : S.ACCEPTED;
        await t(
          `UPDATE usr_booking_offers SET status = CASE WHEN booking_offer_id = $2 THEN 'accepted' ELSE 'expired' END
           WHERE booking_id = $1 AND (booking_offer_id = $2 OR status = 'open')`,
          [bookingId, offerId],
        );
        const booking = await write(
          t,
          `UPDATE usr_bookings SET aide_id = $2, agreed_price = $3, status = $4
           WHERE booking_id = $1 RETURNING booking_id`,
          [bookingId, o.aide_id, o.price, to],
        );
        return { booking };
      }, resident(residentId));
    },
    async declineOffer(residentId, bookingId, offerId) {
      const rows = await q(
        `UPDATE usr_booking_offers o SET status = 'declined' FROM usr_bookings b
         WHERE o.booking_offer_id = $1 AND o.booking_id = $2 AND b.booking_id = o.booking_id
           AND b.resident_id = $3 AND o.status = 'open'
         RETURNING o.booking_offer_id`,
        [offerId, bookingId, residentId],
      );
      return rows.length > 0;
    },
    // Text, or a photo already uploaded to the chat-images bucket (attachment_url = its path).
    addMessage({ booking_id, aide_id, sender, body = null, attachment_url = null }) {
      return one(
        `INSERT INTO usr_booking_messages (booking_id, aide_id, sender, body, message_type, attachment_url)
         VALUES ($1, $2, $3, $4, $5, $6) RETURNING ${MESSAGE}`,
        [booking_id, aide_id, sender, body, attachment_url ? 'IMAGE' : 'TEXT', attachment_url],
      );
    },
    // U16, U17: closes a completed booking with the rating and payment method. Once only.
    // r.praise isn't stored: usr_booking_reviews has no column for it.
    saveReview(residentId, id, r) {
      return tx(async (t) => {
        const [row] = await t(
          `INSERT INTO usr_booking_reviews (booking_id, rating, review)
           SELECT booking_id, $3, $4 FROM usr_bookings
           WHERE booking_id = $1 AND resident_id = $2 AND status = $5
           ON CONFLICT (booking_id) DO NOTHING RETURNING booking_id`,
          [id, residentId, r.rating, r.review ?? '', S.COMPLETED],
        );
        if (!row) return null;
        if (r.payment_method)
          await t(`UPDATE usr_bookings SET payment_method = $2 WHERE booking_id = $1`, [
            id,
            r.payment_method,
          ]);
        return get(t, id, residentId);
      }, resident(residentId));
    },
    // U16: "Skip for now" (open item 52): a completed, unrated job stops asking on every device.
    async skipRating(residentId, id) {
      try {
        return await tx(async (t) => {
          const [row] = await t(
            `UPDATE usr_bookings b SET rating_skipped_at = now()
             WHERE booking_id = $1 AND resident_id = $2 AND status = $3
               AND NOT EXISTS (SELECT 1 FROM usr_booking_reviews r WHERE r.booking_id = b.booking_id)
             RETURNING booking_id`,
            [id, residentId, S.COMPLETED],
          );
          return row ? get(t, id, residentId) : null;
        }, resident(residentId));
      } catch (e) {
        if (e.code !== '42703') throw e;
        // 42703 undefined_column: migration 015 isn't run here, so there is nowhere to remember the
        // skip. The app keeps it on the device, so answer as if it was saved.
        const b = await get(q, id, residentId);
        return b && b.status === S.COMPLETED && !b.reviewed_at ? b : null;
      }
    },
    findBooking(residentId, id) {
      return get(q, id, residentId);
    },
    // Changes the status only if it is still one of `from`, so two requests can't both win.
    // cancelReason is saved only when given (the resident's cancel). A resident can cancel while the
    // Manong is on the way, but not once he has arrived (TC-25): he is at the door.
    setBookingStatus(residentId, id, from, to, cancelReason = null) {
      const states = dbStates(from).filter((s) => !(to === S.CANCELLED && s === ARRIVED));
      return tx(
        (t) =>
          write(
            t,
            `UPDATE usr_bookings SET status = $4, cancel_reason = COALESCE($5, cancel_reason)
             WHERE booking_id = $1 AND resident_id = $2 AND status = ANY($3) RETURNING booking_id`,
            [id, residentId, states, to, cancelReason],
            residentId,
          ),
        resident(residentId),
      );
    },

    // Requests nobody is booked for end as Declined: on-demand ones older than `minutes`, scheduled
    // ones whose start time has passed. Their open queue entries expire. A booked job that never
    // started is Cancelled `staleHours` after its time. History says 'system'. Returns how many ended.
    expireRequests(minutes, staleHours) {
      return tx(
        async (t) => {
          const rows = await t(
            `UPDATE usr_bookings SET status = $3 WHERE aide_id IS NULL AND (
             (status = $1 AND created_at < now() - make_interval(mins => $4))
             OR (status = $2 AND scheduled_for <= now()))
           RETURNING booking_id`,
            [S.REQUESTED, S.PENDING_CONFIRMATION, S.DECLINED, minutes],
          );
          const ids = rows.map((r) => r.booking_id);
          if (ids.length)
            await t(
              `UPDATE usr_booking_offers SET status = 'expired' WHERE booking_id = ANY($1) AND status = 'open'`,
              [ids],
            );
          const stale = staleHours
            ? await t(
                `UPDATE usr_bookings SET status = $3, cancel_reason = 'Expired: the job never started'
                 WHERE aide_id IS NOT NULL AND status = ANY($1)
                   AND coalesce(scheduled_for, created_at) < now() - make_interval(hours => $2)
                 RETURNING booking_id`,
                [ASSIGNED, staleHours, S.CANCELLED],
              )
            : [];
          return ids.length + stale.length;
        },
        { role: 'system' },
      );
    },

    // ---------- mock aide side (npm run mock-aide) ----------
    // Every Manong, active or not; the page offers only active ones to act as.
    aideList() {
      return q(`SELECT ${AIDE} FROM ${AIDES} a ORDER BY a.full_name`);
    },
    aideCondos() {
      return q(
        `SELECT condo_building_id AS id, name, is_accredited FROM usr_condominiums ORDER BY name`,
      );
    },
    // a: { first_name, last_name, categories: [keys], condos: [condo ids] }. Returns the new Manong.
    aideCreate(a) {
      return tx(async (t) => {
        const [{ id }] = await t(
          // shortcut: main requires a birthdate the mock page doesn't ask for, so it gets a placeholder.
          `INSERT INTO aide_aides (first_name, last_name, birthdate, is_active)
           VALUES ($1, $2, '1990-01-01', true) RETURNING id`,
          [a.first_name, a.last_name],
        );
        await setAideLinks(t, id, a);
        return (await t(`SELECT ${AIDE} FROM ${AIDES} a WHERE a.id = $1`, [id]))[0];
      });
    },
    // Any of first_name, last_name, is_active, categories (replaces his services), condos (the condos he is accredited at;
    // others he had become Revoked). Returns null for an unknown id.
    aideUpdate(id, a) {
      return tx(async (t) => {
        const [row] = await t(
          `UPDATE aide_aides SET is_active = COALESCE($2, is_active), first_name = COALESCE($3, first_name),
             last_name = COALESCE($4, last_name)
           WHERE id = $1 RETURNING id`,
          [id, a.is_active ?? null, a.first_name ?? null, a.last_name ?? null],
        );
        if (!row) return null;
        await setAideLinks(t, id, a);
        return (await t(`SELECT ${AIDE} FROM ${AIDES} a WHERE a.id = $1`, [id]))[0];
      });
    },
    findAide(id) {
      return one(`SELECT ${AIDE} FROM ${AIDES} a WHERE a.id = $1 AND a.is_active`, [id]);
    },
    // Every resident's recent bookings with who, where, and each one's offers, charges and chat.
    async aideListBookings() {
      const bookings = await q(
        `SELECT ${BOOKING}, r.full_name AS resident_name, r.mobile_number AS resident_mobile, ${aideJson('a')} AS aide,
           v.unit_label, v.total_amount, v.started_at, v.completed_at
         FROM ${BOOKING_FROM} JOIN usr_residents r ON r.resident_id = b.resident_id
         JOIN usr_bookings_v v ON v.booking_id = b.booking_id
         LEFT JOIN ${AIDES} a ON a.id = b.aide_id
         ORDER BY b.created_at DESC LIMIT 50`,
      );
      const ids = bookings.map((b) => b.id);
      const [offers, charges, messages, history, attachments] = await Promise.all([
        q(
          `SELECT ${OFFER} FROM usr_booking_offers WHERE booking_id = ANY($1) ORDER BY created_at`,
          [ids],
        ),
        q(
          `SELECT ${CHARGE} FROM usr_booking_charges WHERE booking_id = ANY($1) ORDER BY created_at`,
          [ids],
        ),
        q(
          `SELECT ${MESSAGE} FROM usr_booking_messages WHERE booking_id = ANY($1) ORDER BY created_at`,
          [ids],
        ),
        q(
          `SELECT booking_id, from_status, to_status, changed_by_role, changed_by_id, changed_at
           FROM usr_booking_status_history WHERE booking_id = ANY($1) ORDER BY changed_at`,
          [ids],
        ),
        q(
          `SELECT ${ATTACHMENT} FROM aide_booking_attachments
           WHERE booking_id = ANY($1) AND attachment_type = 'booking_photo' ORDER BY created_at`,
          [ids],
        ),
      ]);
      const of = (rows, id) => rows.filter((r) => r.booking_id === id);
      return bookings.map((b) => ({
        ...b,
        offers: of(offers, b.id),
        charges: of(charges, b.id),
        messages: of(messages, b.id),
        history: of(history, b.id),
        attachments: of(attachments, b.id),
      }));
    },
    // Clean sweep: deletes every booking of every resident; offers, chat, charges, photos, reviews and
    // history go with them (ON DELETE CASCADE), and payments are deleted first. A paid non-cash job
    // has an admin disbursement that blocks deleting it (ON DELETE RESTRICT, and user_side can't
    // remove it), so those are kept. Residents, addresses, aides and the catalogue stay.
    // shortcut: one booking at a time (two queries each); fine for a test DB of a few hundred.
    aideDeleteAllBookings() {
      return tx(async (t) => {
        const ids = (await t(`SELECT booking_id FROM usr_bookings`)).map((r) => r.booking_id);
        let deleted = 0;
        for (const id of ids) {
          await t('SAVEPOINT one');
          try {
            await t(`DELETE FROM usr_payments WHERE booking_id = $1`, [id]);
            await t(`DELETE FROM usr_bookings WHERE booking_id = $1`, [id]);
            await t('RELEASE SAVEPOINT one');
            deleted++;
          } catch (e) {
            if (e.code !== '23503') throw e; // foreign_key_violation: an admin record keeps it
            await t('ROLLBACK TO SAVEPOINT one');
          }
        }
        return { deleted, kept: ids.length - deleted };
      });
    },
    // The booked Manong marks his finished job paid: one 'paid' payment for the bill's total, in the
    // method the resident chose. Returns the payment, or null if it isn't his completed job or is paid.
    aideMarkPaid(id, aideId) {
      return one(
        `INSERT INTO usr_payments (booking_id, resident_id, amount, payment_method, payment_status)
         SELECT v.booking_id, v.resident_id, v.total_amount, coalesce(v.payment_method, 'cash'), 'paid'
         FROM usr_bookings_v v
         WHERE v.booking_id = $1 AND v.aide_id = $2 AND v.status = $3
           AND NOT EXISTS (SELECT 1 FROM usr_payments p WHERE p.booking_id = v.booking_id AND p.payment_status = 'paid')
         RETURNING payment_id AS id, booking_id, payment_status::text, amount, payment_method::text, paid_at`,
        [id, aideId, S.COMPLETED],
      );
    },
    aideFindBooking(id) {
      return get(q, id);
    },
    // The Manong accepts and joins the queue at the resident's price (kind 'accept'; no counters).
    // Returns null if he is already queued or the request closed.
    aideMakeOffer(bookingId, aideId) {
      return one(
        `INSERT INTO usr_booking_offers (booking_id, aide_id, price, kind)
         SELECT booking_id, $2, coalesce(price_offer, base_price), 'accept' FROM usr_bookings
         WHERE booking_id = $1 AND aide_id IS NULL AND status = ANY($3)
         ON CONFLICT (booking_id, aide_id) DO NOTHING RETURNING ${OFFER}`,
        [bookingId, aideId, OPEN],
      );
    },
    // On the way (with ETA) or arrived: real statuses in the database. Only the assigned Manong,
    // before the job starts.
    aideSetProgress(id, aideId, { aide_status, eta_minutes }) {
      return tx(
        (t) =>
          write(
            t,
            `UPDATE usr_bookings SET status = $3, eta_minutes = $4
             WHERE booking_id = $1 AND aide_id = $2 AND status = ANY($5) RETURNING booking_id`,
            [id, aideId, aide_status === 'arrived' ? ARRIVED : ON_THE_WAY, eta_minutes, ASSIGNED],
          ),
        aide(aideId),
      );
    },
    // The assigned Manong backs out before starting: the request opens again, with the other
    // Manongs' offers back in play. He can't have charges yet: those come after the job starts.
    aideWithdraw(id, aideId) {
      return tx(async (t) => {
        const [row] = await t(
          `UPDATE usr_bookings SET aide_id = NULL, agreed_price = NULL, eta_minutes = NULL,
             status = CASE booking_type WHEN $3 THEN $4 ELSE $5 END
           WHERE booking_id = $1 AND aide_id = $2 AND status = ANY($6) RETURNING booking_id`,
          [id, aideId, BOOKING_TYPES.SCHEDULED, S.PENDING_CONFIRMATION, S.REQUESTED, ASSIGNED],
        );
        if (!row) return null;
        await t(
          `UPDATE usr_booking_offers SET status = CASE WHEN aide_id = $2 THEN 'withdrawn' ELSE 'open' END
           WHERE booking_id = $1 AND (aide_id = $2 OR status = 'expired')`,
          [id, aideId],
        );
        return get(t, id);
      }, aide(aideId));
    },
    // Parts and extra work, logged once the job has started (In Progress or Billing). No approval.
    aideAddCharge(id, aideId, { label, amount }) {
      return one(
        `INSERT INTO usr_booking_charges (booking_id, label, amount, status)
         SELECT booking_id, $3, $4, 'approved' FROM usr_bookings WHERE booking_id = $1 AND aide_id = $2 AND status = ANY($5)
         RETURNING ${CHARGE}`,
        [id, aideId, label, amount, [S.IN_PROGRESS, S.BILLING]],
      );
    },
    // Only from the status the aide saw, so a resident's cancel in between wins. `report` (what he
    // did) is saved when given; main requires one before Billing.
    aideSetStatus(id, from, to, aideId = null, report = null) {
      return tx(
        (t) =>
          write(
            t,
            `UPDATE usr_bookings SET status = $3, report = COALESCE($4, report)
             WHERE booking_id = $1 AND status = ANY($2) RETURNING booking_id`,
            [id, dbStates([from]), to, report],
          ),
        aide(aideId),
      );
    },
    // A charge logged by mistake: void, never deleted, so the bill's history stays. His job only,
    // while it is In Progress or Billing.
    aideVoidCharge(bookingId, chargeId, aideId) {
      return one(
        `UPDATE usr_booking_charges c SET status = 'void' FROM usr_bookings b
         WHERE c.booking_charge_id = $2 AND c.booking_id = $1 AND b.booking_id = c.booking_id
           AND b.aide_id = $3 AND b.status = ANY($4) AND c.${BILLED}
         RETURNING c.booking_charge_id AS id, c.booking_id, c.label, c.amount, c.status, c.created_at`,
        [bookingId, chargeId, aideId, [S.IN_PROGRESS, S.BILLING]],
      );
    },
    // Every booking the Manong holds or held, or is queued for (Team 2's A10, A17, A18), newest first.
    // offer_status is his queue entry's status, if he has one.
    aideJobs(aideId) {
      return q(
        `SELECT ${BOOKING}, r.full_name AS resident_name, v.total_amount, v.started_at, v.completed_at,
           o.status AS offer_status
         FROM ${BOOKING_FROM} JOIN usr_residents r ON r.resident_id = b.resident_id
         JOIN usr_bookings_v v ON v.booking_id = b.booking_id
         LEFT JOIN usr_booking_offers o ON o.booking_id = b.booking_id AND o.aide_id = $1
         WHERE b.aide_id = $1 OR o.aide_id IS NOT NULL
         ORDER BY coalesce(b.scheduled_for, b.created_at) DESC LIMIT 500`,
        [aideId],
      );
    },
    // The Manong leaves these requests' queues (A08 for a request he joined, or because he was booked
    // for a job at the same time). Only open entries. Returns how many he left.
    async aideLeaveQueue(aideId, bookingIds) {
      const rows = await q(
        `UPDATE usr_booking_offers SET status = 'withdrawn'
         WHERE aide_id = $1 AND booking_id = ANY($2) AND status = 'open' RETURNING booking_offer_id`,
        [aideId, bookingIds],
      );
      return rows.length;
    },
  };
}
