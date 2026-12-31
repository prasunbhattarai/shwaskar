ALTER TABLE referrals
    ADD COLUMN spirometry_fev1_l        NUMERIC(4,2) CHECK (spirometry_fev1_l > 0),
    ADD COLUMN spirometry_fvc_l         NUMERIC(4,2) CHECK (spirometry_fvc_l > 0),
    ADD COLUMN spirometry_fev1_pct_pred SMALLINT,
    ADD COLUMN spirometry_post_bd       BOOLEAN,
    ADD CONSTRAINT referrals_spirometry_complete CHECK (
        (spirometry_fev1_l IS NULL) = (spirometry_fvc_l IS NULL)
        AND (spirometry_fev1_l IS NULL) = (spirometry_post_bd IS NULL)
        AND (spirometry_fev1_pct_pred IS NULL OR spirometry_fev1_l IS NOT NULL)
        AND (spirometry_fev1_l IS NULL OR spirometry_fev1_l <= spirometry_fvc_l));
