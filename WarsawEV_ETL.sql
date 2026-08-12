-- ==============================================================================
-- Projekt: Analiza Sesji Ładowania Pojazdów Elektrycznych (Warszawa)
-- Architektura: Proces ETL, Schemat Gwiazdy (Star Schema), Detekcja Anomalii
-- ==============================================================================

-- KROK 1: Inicjalizacja bazy danych i audyt załadowanych surowych plików
CREATE DATABASE WarsawEV;
GO

USE WarsawEV;
GO

SELECT COUNT(*) AS LiczbaWszystkichSesji FROM charging_sessions;
SELECT TOP 50 * FROM charging_sessions;

-- KROK 2: Warstwa Czyszczenia (Data Cleaning) 
-- Zabezpieczenie przed błędami w plikach poprzez bezpieczną konwersję (TRY_CAST)
CREATE VIEW vw_CleanChargingSessions AS
SELECT 
    session_id,
    customer_id,
    station_id,
    TRY_CAST(session_start_time AS datetime) AS start_time,
    TRY_CAST(kwh_charged AS float) AS kwh_charged,
    TRY_CAST(cost_per_kwh AS float) AS cost_per_kwh,
    TRY_CAST(total_cost AS float) AS total_cost
FROM 
    charging_sessions;
GO

-- Szybki test działania widoku i łączenia z klientami
SELECT TOP 100
    s.session_id,
    s.start_time,
    s.kwh_charged,
    s.total_cost,
    c.car_model,
    c.income_tier
FROM 
    vw_CleanChargingSessions s
LEFT JOIN 
    customers c ON s.customer_id = c.customer_id
ORDER BY 
    s.start_time DESC;

-- Weryfikacja nagłówków w tabelach słownikowych przed złączeniem
SELECT TOP 1 * FROM charging_stations;
SELECT TOP 1 * FROM districts;

-- KROK 3: Warstwa Staging (Master View) 
-- Zbudowanie głównej płaskiej tabeli integrującej wszystkie wymiary
CREATE VIEW vw_WarsawEV_Master AS
SELECT 
    s.session_id,
    s.start_time,
    s.kwh_charged,
    s.total_cost,
    c.car_model,
    c.income_tier AS customer_income_tier,
    st.operator_name,
    st.district_name,
    d.projected_evs
FROM 
    vw_CleanChargingSessions s
LEFT JOIN 
    customers c ON s.customer_id = c.customer_id
LEFT JOIN 
    charging_stations st ON s.station_id = st.station_id
LEFT JOIN 
    districts d ON st.district_name = d.district_name;
GO

-- KROK 4: Zaawansowana Analityka i Kontrola Jakości (Data Quality)
-- Wykorzystanie Funkcji Okna (Window Functions) do wyliczenia wskaźnika Z-score 
-- i zidentyfikowania ekstremalnych odchyleń w kosztach ładowania per dzielnica
WITH ChargingStats AS (
    SELECT 
        session_id,
        start_time,
        district_name,
        total_cost,
        AVG(total_cost) OVER(PARTITION BY district_name) AS avg_district_cost,
        STDEV(total_cost) OVER(PARTITION BY district_name) AS stdev_district_cost
    FROM 
        vw_WarsawEV_Master
    WHERE 
        total_cost IS NOT NULL
)
SELECT 
    session_id,
    start_time,
    district_name,
    total_cost,
    ROUND(avg_district_cost, 2) AS avg_district_cost,
    ROUND((total_cost - avg_district_cost) / NULLIF(stdev_district_cost, 0), 2) AS z_score
FROM 
    ChargingStats
WHERE 
    ABS((total_cost - avg_district_cost) / NULLIF(stdev_district_cost, 0)) > 2
ORDER BY 
    z_score DESC;

-- KROK 5: Modelowanie Hurtowni Danych (Data Warehouse)
-- Przebudowa płaskich struktur na zoptymalizowany Schemat Gwiazdy z relacjami
CREATE TABLE Dim_Customer (
    customer_id NVARCHAR(50) PRIMARY KEY,
    car_model NVARCHAR(255),
    income_tier NVARCHAR(50)
);

CREATE TABLE Dim_Station (
    station_id NVARCHAR(50) PRIMARY KEY,
    operator_name NVARCHAR(255),
    district_name NVARCHAR(255),
    projected_evs NVARCHAR(50)
);

CREATE TABLE Fact_ChargingSession (
    session_id NVARCHAR(50) PRIMARY KEY,
    customer_id NVARCHAR(50),
    station_id NVARCHAR(50),
    start_time DATETIME,
    kwh_charged FLOAT,
    total_cost FLOAT,
    
    CONSTRAINT FK_Fact_Customer FOREIGN KEY (customer_id) REFERENCES Dim_Customer(customer_id),
    CONSTRAINT FK_Fact_Station FOREIGN KEY (station_id) REFERENCES Dim_Station(station_id)
);
GO

-- KROK 6: Proces Ładowania Danych (ETL Load)
-- Wrzucanie do tabel wymiarów wyłącznie unikalnych (DISTINCT) słowników
INSERT INTO Dim_Customer (customer_id, car_model, income_tier)
SELECT DISTINCT 
    customer_id, 
    car_model, 
    income_tier
FROM customers;
GO

INSERT INTO Dim_Station (station_id, operator_name, district_name, projected_evs)
SELECT DISTINCT 
    s.station_id, 
    s.operator_name, 
    d.district_name, 
    d.projected_evs
FROM charging_stations s
LEFT JOIN districts d ON s.district_name = d.district_name;
GO

-- Ładowanie głównej tabeli faktów czystymi transakcjami z naszego widoku
INSERT INTO Fact_ChargingSession (session_id, customer_id, station_id, start_time, kwh_charged, total_cost)
SELECT 
    session_id, 
    customer_id, 
    station_id, 
    start_time, 
    kwh_charged, 
    total_cost
FROM vw_CleanChargingSessions;
GO

-- KROK 7: Weryfikacja optymalizacji bazy 
-- Testowe zapytanie grupujące przychody na docelowej strukturze wymiarowej
SELECT TOP 15
    c.car_model,
    s.district_name,
    COUNT(f.session_id) AS liczba_sesji,
    ROUND(SUM(f.total_cost), 2) AS suma_przychodow_pln
FROM 
    Fact_ChargingSession f
JOIN 
    Dim_Customer c ON f.customer_id = c.customer_id
JOIN 
    Dim_Station s ON f.station_id = s.station_id
GROUP BY 
    c.car_model,
    s.district_name
ORDER BY 
    suma_przychodow_pln DESC;