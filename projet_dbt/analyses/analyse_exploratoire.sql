-- Analyse exploratoire : taxis jaunes de New York de l'annaée 2024
-- Source : NYC TLC (Taxi & Limousine Commission), format Parquet


-- Chargement du fichier une seule fois dans une table en mémoire
-- évite de retélécharger le fichier à chaque requête
CREATE TABLE trips AS
SELECT *
FROM 'https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-12.parquet';

-- Aperçu de la structure : liste des colonnes et de leurs types
DESCRIBE trips;

-- Nombre de trajets par fournisseur (VendorID)
-- Code de l'entreprise qui fournit le système d'enregistrement du taxi
-- (ex. 1 = Creative Mobile Technologies, 2 = Curb Mobility)
SELECT 
    VendorID, 
    COUNT(*) AS trip_count
    FROM trips
GROUP BY VendorID
ORDER BY trip_count DESC;

-- Nombre de trajets par type de tarif (RatecodeID)
-- 1 = Standard, 2 = JFK, 3 = Newark, 4 = Nassau/Westchester,
-- 5 = Tarif négocié, 6 = Trajet groupé, 99 = Inconnu
-- Les NULL indiquent des données manquantes
SELECT 
    RatecodeID, 
    COUNT(*) AS trip_count
    FROM trips
GROUP BY RatecodeID
ORDER BY trip_count DESC;

-- Nombre de trajets selon le mode d'envoi des données (store_and_fwd_flag)
-- Y = trajet stocké dans le véhicule puis envoyé plus tard (pas de connexion)
-- N = trajet envoyé directement au serveur
SELECT 
    store_and_fwd_flag,
    COUNT(*) AS trip_count
    FROM trips
GROUP BY store_and_fwd_flag
ORDER BY trip_count DESC;

-- Nombre de trajets par moyen de paiement (payment_type)
-- 0 = Flex Fare, 1 = Carte bancaire, 2 = Espèces, 3 = Gratuit,
-- 4 = Litige, 5 = Inconnu, 6 = Trajet annulé
SELECT 
    payment_type,
     COUNT(*) AS trip_count
    FROM trips
GROUP BY payment_type
ORDER BY trip_count DESC;

-- Zones de prise en charge les plus fréquentes (PULocationID)
-- Identifiant de la zone TLC où le client est monté
SELECT 
    PULocationID, 
    COUNT(*) AS trip_count
    FROM trips
GROUP BY PULocationID
ORDER BY trip_count DESC
LIMIT 10;

-- Zones de dépose les plus fréquentes (DOLocationID)
-- Identifiant de la zone TLC où le client est descendu
SELECT 
    DOLocationID, 
    COUNT(*) AS trip_count
    FROM trips
GROUP BY DOLocationID
ORDER BY trip_count DESC
LIMIT 10;

-- Contrôles qualité des données : détection des trajets incohérents

-- Trajets dont l'heure de prise en charge est APRÈS l'heure de dépose

SELECT COUNT(*) AS trip_count,
    FROM trips
WHERE tpep_pickup_datetime > tpep_dropoff_datetime;

-- Trajets avec une distance nulle ou négative
--    Distance = 0 : course annulée, client non pris en charge,
--    ou compteur non déclenché

SELECT COUNT(*) AS trip_count,
    FROM trips
WHERE trip_distance <= 0;

-- Trajets avec une distance strictement négative
-- Valeur physiquement impossible : erreur de saisie ou de capteur

SELECT COUNT(*) AS trip_count,
    FROM trips
WHERE trip_distance < 0;


SELECT 
    COUNT(*) AS trip_count
    FROM trips
    WHERE Total_amount <= 0

SELECT tpep_pickup_datetime, tpep_dropoff_datetime, trip_distance, total_amount
    FROM trips
    WHERE total_amount <= 0
LIMIT 10;