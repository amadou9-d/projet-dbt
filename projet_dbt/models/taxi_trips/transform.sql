-- Modèle : transform
-- Rôle   : nettoyer et enrichir les trajets de taxis jaunes de NYC
-- Source : tlc_taxi_trips.raw_yellow_tripdata (fichier Parquet NYC TLC)
-- Sortie : une vue avec des trajets valides, un moyen de paiement
--          lisible et la durée de chaque trajet en minutes


-- Étape 1 : récupération des données brutes
-- On retire les colonnes inutiles pour l'analyse :
--   VendorID   = fournisseur du système d'enregistrement
--   RatecodeID = type de tarif appliqué

{{ config(materialized='table') }}

WITH source_data AS (
    SELECT * EXCLUDE (VendorID, RatecodeID)
    FROM {{ source('tlc_taxi_trips', 'raw_yellow_tripdata') }}
),

-- Étape 2 : filtrage des trajets incohérents ou non exploitables

filtered_data AS (
    SELECT *
    FROM source_data
    WHERE
        passenger_count > 0                               -- au moins un passager à bord
        AND trip_distance > 0                             -- distance strictement positive
        AND total_amount > 0                              -- montant payé positif (exclut remboursements et annulations)
        AND tpep_pickup_datetime < tpep_dropoff_datetime  -- la prise en charge précède la dépose
        AND store_and_fwd_flag = 'N'                      -- données transmises en direct (plus fiables)
        AND tip_amount >= 0                               -- pas de pourboire négatif
        AND payment_type IN (1, 2)                        -- on garde uniquement carte (1) et espèces (2)
),


-- Étape 3 : transformation et enrichissement des données

transformed_data AS (
    SELECT
        -- toutes les colonnes, sauf celles qu'on recrée juste en dessous
        * EXCLUDE (passenger_count, payment_type),

        -- conversion du nombre de passagers en entier
        CAST(passenger_count AS BIGINT) AS passenger_count,

        -- segmentation du code de paiement en libellé lisible
        CASE
            WHEN payment_type = 1 THEN 'Credit Card'
            WHEN payment_type = 2 THEN 'Cash'
            ELSE 'Other'
        END AS payment_method,

        -- calcul de la durée du trajet en minutes
        DATE_DIFF('minute', tpep_pickup_datetime, tpep_dropoff_datetime) AS trip_duration_minutes

    FROM filtered_data
)



-- Résultat final : on exclut les trajets de moins d'une minute
SELECT *
FROM transformed_data
WHERE trip_duration_minutes > 0