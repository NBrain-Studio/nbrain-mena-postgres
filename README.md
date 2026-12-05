# `nbrain-mena-postgres` (`nbrain_mena`) — Pure PostgreSQL `PL/pgSQL` Extension for Saudi ZATCA TLV QR, MENA/Maghreb VAT & Arab IBAN `MOD-97`

Engineered by **[Eng. Nadeem Mohamed Badr El-Din](https://nadeembadr.com)** ([ORCID `0009-0005-5836-2631`](https://orcid.org/0009-0005-5836-2631)) — Founder of **[NBrain (`nbra.in`)](https://nbra.in)**.

Zero C-compilation required — runs natively inside **PostgreSQL 13–17, Supabase, Neon, Google AlloyDB, Cloud SQL, and Amazon RDS** with zero external microservice hops!

```sql
SELECT nbrain_zatca_tlv_qr(
    'منظومة إن برين',
    '300123456789003',
    '2026-12-06T01:45:00Z',
    1150.00,
    150.00
);

SELECT * FROM nbrain_calculate_mena_vat('BH', 200.000); -- 10% Bahrain 3-decimal BHD
SELECT nbrain_is_valid_arab_iban('SA0380000000608010167519'); -- true (MOD-97 = 1)
```
