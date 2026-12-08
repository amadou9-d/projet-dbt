# Pipeline de données NYC Taxi - dbt + DuckDB

Pipeline ELT local qui charge, nettoie, transforme et teste **les trajets de taxis jaunes de New York pour l'année 2024** (environ 40 millions de lignes), avec **dbt** et **DuckDB**, sans aucune infrastructure cloud.

---

## Objectif

Construire un pipeline de données complet et reproductible :

1. **Extraire et charger** les données brutes publiées par la NYC Taxi & Limousine Commission (fichiers Parquet mensuels)
2. **Transformer** les données : suppression des trajets incohérents, typage, création de nouvelles colonnes
3. **Garantir la qualité** des données grâce à des tests automatisés
4. **Documenter** chaque source, modèle et colonne

---

## Stack technique

| Outil | Version | Rôle |
|---|---|---|
| Python | 3.13 | Environnement d'exécution |
| dbt-core | 1.12 | Transformation, tests et documentation |
| dbt-duckdb | 1.11 | Adaptateur dbt pour DuckDB |
| DuckDB | 2.0 | Moteur analytique local (lecture directe du Parquet) |
| dbt_expectations | 0.10.8 | Tests de qualité avancés |
| Git / GitHub | — | Versionnement |

---

## Architecture

```
Fichiers Parquet NYC TLC (12 mois 2024)
            │
            ▼
   source : tlc_taxi_trips.raw_yellow_tripdata
            │   (lecture directe avec read_parquet)
            ▼
   modèle : transform   (matérialisé en table)
      ├── source_data       → sélection des colonnes utiles
      ├── filtered_data     → suppression des trajets incohérents
      └── transformed_data  → typage + colonnes calculées
            │
            ▼
   tests de qualité (génériques, dbt_expectations, personnalisés)
```

---

## Structure du projet

```
projet-dbt/
├── requirements.txt              # dépendances Python figées
└── projet_dbt/
    ├── dbt_project.yml           # configuration du projet dbt
    ├── profiles.yml              # connexion à la base DuckDB locale
    ├── packages.yml              # packages dbt (dbt_expectations)
    ├── analyses/
    │   └── analyse_exploratoire.sql   # exploration et contrôles qualité initiaux
    ├── models/
    │   └── taxi_trips/
    │       ├── sources.yml       # déclaration de la source (12 fichiers Parquet)
    │       ├── transform.sql     # modèle de nettoyage et d'enrichissement
    │       └── schema.yml        # documentation et tests des colonnes
    └── tests/                    # tests personnalisés (SQL)
        ├── test_passenger_count.sql
        ├── test_trip_distance.sql
        └── test_trip_duration.sql
```

---

## Transformations appliquées

**Filtrage des trajets non exploitables :**

- au moins un passager
- distance et montant total strictement positifs
- heure de prise en charge antérieure à l'heure de dépose
- données transmises en direct (`store_and_fwd_flag = 'N'`)
- pourboire non négatif
- paiement par carte ou en espèces uniquement
- durée de trajet d'au moins une minute

**Enrichissement :**

- `passenger_count` converti en entier (`BIGINT`)
- `payment_method` : code de paiement traduit en libellé lisible (`Credit Card`, `Cash`)
- `trip_duration_minutes` : durée du trajet calculée en minutes

---

## Qualité des données

Le projet compte **29 tests** :

- **Tests génériques dbt** : `not_null` sur toutes les colonnes clés, `accepted_values` sur le moyen de paiement et le flag de transmission
- **Tests dbt_expectations** : bornes de valeurs (distance, montant, durée, pourboire, passagers) et contrôle de type
- **Tests personnalisés** : règles métier sur le nombre de passagers, la distance et la durée des trajets

---

## Lancer le projet

**1. Cloner le repo et créer l'environnement**

```powershell
git clone https://github.com/amadou9-d/projet-dbt.git
cd projet-dbt
python -m venv venv
.\venv\Scripts\activate
pip install -r requirements.txt
```

**2. Télécharger les données (une seule fois)**

```powershell
cd projet_dbt
$ProgressPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force data
1..12 | ForEach-Object {
    $m = "{0:D2}" -f $_
    Invoke-WebRequest "https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-$m.parquet" -OutFile "data\yellow_tripdata_2024-$m.parquet"
}
```

**3. Installer les packages, construire et tester**

```powershell
dbt deps
dbt run
dbt test
```

**4. (Optionnel) Générer la documentation interactive**

```powershell
dbt docs generate
dbt docs serve
```

---

## Adaptations techniques

Le projet utilise les versions récentes des outils, ce qui a demandé plusieurs adaptations :

- **DuckDB 2.0** : la syntaxe des lambdas `x -> ...` étant dépréciée, elle a été remplacée par `lambda x: ...`
- **dbt 1.12** : utilisation de `data_tests:` et de `arguments:` dans `schema.yml`, syntaxe recommandée pour éviter les avertissements de dépréciation
- **Performance et fiabilité** : les fichiers Parquet sont téléchargés une seule fois en local et le modèle est matérialisé en table. Cela évite de retélécharger environ 600 Mo à chaque test et de se faire bloquer par le serveur source (erreur HTTP 403)
- **Hygiène du repo** : données, base locale et environnement Python exclus via `.gitignore` ; versions des packages figées (`package-lock.yml`, `requirements.txt`)

---

## Pistes d'amélioration

- Ajouter un **seed** avec la table des zones TLC pour remplacer les identifiants de zone par des noms de quartiers
- Créer des **modèles d'agrégation** (trajets par heure, par zone, revenu moyen par trajet)
- Passer à un **modèle incrémental** pour intégrer de nouveaux mois sans tout recalculer
- Automatiser l'exécution avec **GitHub Actions**

---

## Source des données

- Données : [NYC Taxi & Limousine Commission — Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page)