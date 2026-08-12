# Warsaw-EV-Charging-Analysis

# 🇵🇱 O projekcie
Kompleksowy projekt analityczny (Data Engineering & BI) oparty na rzeczywistych danych o sesjach ładowania aut elektrycznych w Warszawie. Głównym celem było wydobycie i oczyszczenie surowych danych za pomocą procesu ETL w SQL Server oraz zbudowanie zoptymalizowanej hurtowni danych opartej na Schemacie Gwiazdy. Tak przygotowana, w pełni relacyjna architektura zasila interaktywny dashboard w Power BI, pozwalający na zaawansowaną analizę przychodów i zużycia energii.

# 🛠️ Tech Stack
- **Database & Data Engineering:** Microsoft SQL Server (T-SQL, SSMS)
- **Data Visualization & BI:** Power BI
- **Architecture:** Relational Database / Star Schema

# ⚙️ SQL & Data Engineering (ETL)
Cały proces czyszczenia i modelowania danych został przeprowadzony przy użyciu zapytań w języku T-SQL. Główne operacje obejmowały:
- **Data Cleaning & Validation:** Wykorzystanie funkcji `TRY_CAST` do bezpiecznego rzutowania typów danych oraz dynamiczna obsługa błędnych rekordów (dirty data) przy pomocy widoków (Views).
- **Data Transformations:** Użycie Common Table Expressions (CTE) oraz Window Functions (m.in. do kalkulacji Z-score i detekcji anomalii).
- **Data Warehouse Modeling:** Przekształcenie płaskich zbiorów w wydajny Schemat Gwiazdy (Star Schema), z podziałem na:
    - **Fact Table:** `Fact_ChargingSession` (centralna tabela przechowująca kluczowe metryki biznesowe, takie jak koszty sesji i pobrane kilowatogodziny).
    - **Dimension Tables:** `Dim_Customer` oraz `Dim_Station` (tabele wymiarów pozwalające na filtrowanie po modelach aut, operatorach i warszawskich dzielnicach).

# 📈 Power BI Dashboard
Gotowy model danych z SQL Server został załadowany do Power BI, gdzie posłużył jako silnik do stworzenia interaktywnego panelu decyzyjnego. Dashboard prezentuje:
- **Kluczowe wskaźniki (KPI):** Całkowity Przychód (PLN) oraz Zużyta Energia (kWh).
- **Analizę geograficzną i rynkową:** Dystrybucja przychodów z podziałem na konkretne dzielnice (wykres słupkowy) oraz udział poszczególnych operatorów w rynku (wykres pierścieniowy).
- **Dynamiczne filtrowanie:** Przejrzysty panel boczny pozwalający na błyskawiczne przekalkulowanie całego widoku pod kątem wybranego modelu samochodu.

  <img width="1319" height="732" alt="image" src="https://github.com/user-attachments/assets/e65b1a79-0a9e-4496-9d0c-6678c8a09ca0" />

  Przykładowe dane Tesla Model Y
  <img width="1356" height="734" alt="image" src="https://github.com/user-attachments/assets/86f6a56f-75e0-4b06-8958-17690a5f799d" />



