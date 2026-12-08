-- 069 (coordinator, 1.10.0): the pharmacy hands out the supplies too.
--
-- Asked from the clinic, 2026-12-08: the pharmacy screen showed the medicines the doctor
-- prescribed and nothing of the disposables (gauze, tape, syringes) put on the same
-- consultation, so they could not be prepared with the medicines; a patient with
-- disposables only never reached the pharmacy's list at all. (1.7.1 had kept supply
-- lines out of the dispensing lists on purpose; the clinic now works the other way.)
--
-- A supply line (order_item, code_type 'supply') gets the two columns a prescription
-- line has had from the start: when it was handed out and by whom. While dispensed_at
-- is NULL the line waits at the pharmacy, with the prescriptions of its consultation;
-- "Finish dispensing" stamps both. Nothing else changes: the count still leaves the
-- shelf when the doctor puts the line on the consultation (supply_movement, 055), the
-- bill reads the line as before.
--
-- Lines that exist when this runs were never waiting anywhere: they are stamped with
-- their own date and no staff, so the update does not fill the waiting list with every
-- supply since 1.7.0. The "dispensed" list shows only lines somebody handed out
-- (dispensed_by set), so those old lines do not appear there either.

ALTER TABLE order_item ADD COLUMN IF NOT EXISTS dispensed_at TIMESTAMPTZ;
ALTER TABLE order_item ADD COLUMN IF NOT EXISTS dispensed_by INTEGER REFERENCES staff(id);

UPDATE order_item
   SET dispensed_at = COALESCE(created_at, NOW())
 WHERE code_type = 'supply' AND dispensed_at IS NULL;

-- The waiting lines of a consultation, and the lines handed out on a day.
CREATE INDEX IF NOT EXISTS idx_oi_supply_waiting   ON order_item (consultation_id) WHERE code_type = 'supply' AND dispensed_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_oi_supply_dispensed ON order_item (dispensed_at)    WHERE code_type = 'supply' AND dispensed_by IS NOT NULL;
