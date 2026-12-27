-- sample_data.sql -- illustrative data only (invented children and amounts,
-- modelled on the shape of real Kids Inc / NCS paperwork).
--
-- The sample is built so total outstanding is exactly 22470 cents
-- (EUR 224.70): the kind of shortfall that otherwise takes an evening of
-- email archaeology to explain. queries/shortfall_explainer.sql shows why.

PRAGMA foreign_keys = ON;

INSERT INTO child (id, name, class_group) VALUES
    (1, 'Child A', '1st Class'),
    (2, 'Child B', 'Senior Infants');

INSERT INTO service_period (id, label, kind, starts_on, ends_on) VALUES
    (1, '2026-autumn-term', 'term',      '2026-09-01', '2026-12-18'),
    (2, '2027-january-camp', 'camp',     '2027-01-04', '2027-01-05'),
    (3, '2027-february-camp', 'camp',    '2027-02-15', '2027-02-19'),
    (4, '2027-jan-inservice', 'inservice','2027-01-15', '2027-01-15'),
    (5, '2027-spring-term', 'term',      '2027-01-06', '2027-03-26');

-- Autumn term: gross 900.00 each, NCS covers 540.00, net 360.00 each.
INSERT INTO charge (id, child_id, period_id, description,
                    gross_cents, subsidy_cents, due_on) VALUES
    (1, 1, 1, 'After-school care, autumn term', 90000, 54000, '2026-09-15'),
    (2, 2, 1, 'After-school care, autumn term', 90000, 54000, '2026-09-15'),
    -- January camp: no subsidy, 80.00 each.
    (3, 1, 2, 'January camp',  8000, 0, '2026-12-10'),
    (4, 2, 2, 'January camp',  8000, 0, '2026-12-10'),
    -- In-service day: fully covered by subsidy for Child A only.
    (5, 1, 4, 'In-service day cover', 4500, 4500, '2027-01-08'),
    (6, 2, 4, 'In-service day cover', 4500, 0,    '2027-01-08'),
    -- February camp: gross 222.22, NCS brings it to 125.92 each.
    (7, 1, 3, 'February camp', 22222, 9630, '2027-01-20'),
    (8, 2, 3, 'February camp', 22222, 9630, '2027-01-20'),
    -- Spring-term deposit instalment: gross 200.00, NCS 113.57, net 86.43
    -- each, not yet paid. 51.84 (February) + 172.86 (spring) = 224.70.
    (9,  1, 5, 'Spring term deposit instalment', 20000, 11357, '2027-02-01'),
    (10, 2, 5, 'Spring term deposit instalment', 20000, 11357, '2027-02-01');

-- Award arithmetic behind the autumn subsidy: 12.5 h/week x EUR 3.60 x 12 weeks
-- = EUR 540.00 exactly. February: 8.5 x 3.40 x 3.333... is not tidy, so the
-- claim below deliberately disagrees by 30 cents to show v_subsidy_check.
INSERT INTO subsidy_claim (charge_id, reference, hours_per_week, rate_cents, weeks) VALUES
    (1, 'NCS-SAMPLE-A-AUTUMN', 12.5, 360, 12),
    (2, 'NCS-SAMPLE-B-AUTUMN', 12.5, 360, 12),
    (7, 'NCS-SAMPLE-A-FEB',    8.0,  400, 3),
    (8, 'NCS-SAMPLE-B-FEB',    8.0,  400, 3);

INSERT INTO payment (id, paid_on, amount_cents, method, reference, note) VALUES
    (1, '2026-09-14', 72000, 'card',     'PAY-AUTUMN-TERM', 'Both children, autumn net'),
    (2, '2026-12-09', 16000, 'card',     'PAY-JAN-CAMP',    'January camp, both'),
    (3, '2027-01-07',  4500, 'transfer', 'PAY-INSERVICE-B', 'Child B in-service'),
    (4, '2027-01-19', 20000, 'card',     'PAY-FEB-PART',    'Part payment, February camp'),
    (5, '2027-01-19',  1000, 'card',     'PAY-UNALLOCATED', 'Overpayment awaiting allocation');

-- Autumn, January camp and in-service fully paid; February camp part-paid
-- (net 25184, allocated 20000, balance 5184) and spring deposit unpaid
-- (17286). Total outstanding: exactly 22470 cents.
INSERT INTO payment_allocation (payment_id, charge_id, amount_cents) VALUES
    (1, 1, 36000),
    (1, 2, 36000),
    (2, 3,  8000),
    (2, 4,  8000),
    (3, 6,  4500),
    (4, 7, 12592),
    (4, 8,  7408);
