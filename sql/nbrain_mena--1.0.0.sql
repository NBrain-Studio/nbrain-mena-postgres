-- NBrain Pan-MENA E-Invoicing & Banking Compliance Pure PL/pgSQL Extension v1.0.0
-- Engineered by Eng. Nadeem Mohamed Badr El-Din (https://nadeembadr.com) at NBrain (https://nbra.in)
-- Compatible with PostgreSQL 13..17, Supabase, Neon, Cloud SQL, AlloyDB, and Amazon RDS.

CREATE OR REPLACE FUNCTION nbrain_is_valid_saudi_vat(vat_no TEXT)
RETURNS BOOLEAN
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
    SELECT vat_no ~ '^3[0-9]{13}3$';
$$;

CREATE OR REPLACE FUNCTION nbrain_is_valid_uae_trn(trn TEXT)
RETURNS BOOLEAN
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
    SELECT trn ~ '^100[0-9]{12}$';
$$;

CREATE OR REPLACE FUNCTION nbrain_is_valid_egypt_rin(rin TEXT)
RETURNS BOOLEAN
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
    SELECT rin ~ '^[0-9]{9}$';
$$;

CREATE OR REPLACE FUNCTION nbrain_is_valid_morocco_ice(ice TEXT)
RETURNS BOOLEAN
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
    SELECT ice ~ '^[0-9]{15}$';
$$;

CREATE OR REPLACE FUNCTION nbrain_calculate_mena_vat(
    country_code TEXT,
    net_amount NUMERIC,
    OUT rate_pct NUMERIC(6,2),
    OUT decimals INT,
    OUT net_out NUMERIC(18,3),
    OUT vat_out NUMERIC(18,3),
    OUT gross_out NUMERIC(18,3)
)
LANGUAGE plpgsql IMMUTABLE STRICT PARALLEL SAFE AS $$
DECLARE
    c TEXT := UPPER(BTRIM(country_code));
BEGIN
    IF c = 'SA' THEN rate_pct := 15.00; decimals := 2;
    ELSIF c = 'EG' THEN rate_pct := 14.00; decimals := 2;
    ELSIF c = 'AE' THEN rate_pct := 5.00;  decimals := 2;
    ELSIF c = 'BH' THEN rate_pct := 10.00; decimals := 3;
    ELSIF c = 'OM' THEN rate_pct := 5.00;  decimals := 3;
    ELSIF c = 'JO' THEN rate_pct := 16.00; decimals := 3;
    ELSIF c = 'MA' THEN rate_pct := 20.00; decimals := 2;
    ELSIF c = 'TN' THEN rate_pct := 19.00; decimals := 3;
    ELSE
        RAISE EXCEPTION 'Unsupported MENA country code: %', country_code;
    END IF;

    net_out := ROUND(net_amount, decimals);
    vat_out := ROUND((net_out * rate_pct) / 100.0, decimals);
    gross_out := net_out + vat_out;
END;
$$;

CREATE OR REPLACE FUNCTION nbrain_zatca_tlv_qr(
    seller_name TEXT,
    vat_number TEXT,
    iso_timestamp TEXT,
    invoice_total NUMERIC(18,2),
    vat_total NUMERIC(18,2)
)
RETURNS TEXT
LANGUAGE plpgsql IMMUTABLE STRICT PARALLEL SAFE AS $$
DECLARE
    fields TEXT[] := ARRAY[
        seller_name,
        vat_number,
        iso_timestamp,
        TO_CHAR(ROUND(invoice_total, 2), 'FM999999999999990.00'),
        TO_CHAR(ROUND(vat_total, 2), 'FM999999999999990.00')
    ];
    buf BYTEA := ''::BYTEA;
    val_bytes BYTEA;
    b_len INT;
    i INT;
BEGIN
    IF NOT nbrain_is_valid_saudi_vat(vat_number) THEN
        RAISE EXCEPTION 'Invalid 15-digit Saudi ZATCA VAT number: %', vat_number;
    END IF;

    FOR i IN 1..5 LOOP
        val_bytes := CONVERT_TO(fields[i], 'UTF8');
        b_len := OCTET_LENGTH(val_bytes);
        IF b_len > 255 THEN
            RAISE EXCEPTION 'ZATCA TLV tag % exceeds 255 UTF-8 bytes (% bytes)', i, b_len;
        END IF;
        buf := buf || SET_BYTE(SET_BYTE('\x0000'::BYTEA, 0, i), 1, b_len) || val_bytes;
    END LOOP;

    -- Strip PostgreSQL multi-line base64 newlines so output is a single contiguous QR string
    RETURN REPLACE(REPLACE(ENCODE(buf, 'base64'), E'\n', ''), E'\r', '');
END;
$$;

CREATE OR REPLACE FUNCTION nbrain_is_valid_arab_iban(iban_raw TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql IMMUTABLE STRICT PARALLEL SAFE AS $$
DECLARE
    clean TEXT := UPPER(REGEXP_REPLACE(iban_raw, '\s+', '', 'g'));
    cc TEXT;
    rearr TEXT;
    digits TEXT := '';
    ch CHAR(1);
    i INT;
BEGIN
    IF LENGTH(clean) < 15 OR clean !~ '^[A-Z]{2}[0-9]{2}[A-Z0-9]+$' THEN
        RETURN FALSE;
    END IF;
    cc := SUBSTR(clean, 1, 2);
    IF (cc = 'SA' AND LENGTH(clean) <> 24)
       OR (cc = 'AE' AND LENGTH(clean) <> 23)
       OR (cc = 'EG' AND LENGTH(clean) <> 29)
       OR (cc = 'BH' AND LENGTH(clean) <> 22)
       OR (cc = 'KW' AND LENGTH(clean) <> 30)
       OR (cc = 'QA' AND LENGTH(clean) <> 29)
       OR (cc = 'OM' AND LENGTH(clean) <> 23)
       OR (cc = 'JO' AND LENGTH(clean) <> 30)
       OR (cc = 'MA' AND LENGTH(clean) <> 28)
       OR (cc = 'TN' AND LENGTH(clean) <> 24) THEN
        RETURN FALSE;
    END IF;

    rearr := SUBSTR(clean, 5) || SUBSTR(clean, 1, 4);
    FOR i IN 1..LENGTH(rearr) LOOP
        ch := SUBSTR(rearr, i, 1);
        IF ch BETWEEN 'A' AND 'Z' THEN
            digits := digits || (ASCII(ch) - 55)::TEXT;
        ELSE
            digits := digits || ch;
        END IF;
    END LOOP;

    RETURN MOD(digits::NUMERIC, 97) = 1;
END;
$$;
