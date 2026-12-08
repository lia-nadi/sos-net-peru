### Real data

| Layer | Source | Detail |
|---|---|---|
| **Mobile sites** | **OpenCelliD** (CC BY-SA 4.0), MCC 716 | 11,897 real GSM, UMTS and LTE cells (updated 2025-2026), grouped into **9,378 sites** in Lima and Callao. Operators are anonymised (A-D, largest to smallest) |
| Historical earthquakes | **USGS FDSN Event API** | 6,370 events M ≥ 4.5 from 1900 to today |
| Live monitoring | **USGS FDSN Event API**, queried every 5 min | Falls back to the local catalogue when offline |
| Districts | Official INEI boundaries (IDDIST = ubigeo) | 49 districts. La Punta and Santa Anita use an approximate geometry because the source has them empty |
| **Population (2025 Census)** | **National Census 2025, INEI** (results published in 2026; public API at censos2025.inei.gob.pe, "total population" indicator) | 11.18 million in Lima and Callao (10.14 M in Metropolitan Lima and 1.09 M in Callao). Total population is the enumerated population plus the omission estimated by the Post-Enumeration Survey. The 2020 projection is kept for comparison |
| Soil (Vs30) | Slope of a real elevation model (AWS Terrain Tiles), with the **Wald & Allen (2007)** method used by the USGS global map, corrected with **CISMID** micro-zonation at district level | Amplification follows Borcherdt (1994) |
| Hospitals and fire stations | **OpenStreetMap** | 135 hospitals and 57 fire stations. The MINSA IPRESS registry (2017) was reviewed, but only 9 % of Lima's facilities have coordinates |
| **Observed intensities** | **USGS ShakeMap** (station lists of 28 earthquakes M ≥ 5 within 400 km of Lima) | 158 observations inside Lima and Callao: 95 "Did You Feel It?" (DYFI), 39 historical intensities and 24 seismic stations. Plus 9 IGP district intensities |
| 3D terrain | **AWS Terrain Tiles** (terrarium, z11) | Elevation of antennas and hospitals; hillshade |
| Satellite imagery | **Esri World Imagery** | Optional basemap |
| 3D buildings | **OpenStreetMap** via **OpenFreeMap** (OpenMapTiles schema) | `render_height` heights |
| Coastline | **OpenStreetMap** (`natural=coastline`) | A district is coastal if it touches a 400 m strip along the coastline |

### Models (illustrative)
- **Seismic source:** for M ≥ 7, a linear rupture along the trench (azimuth 325°) of length L = 10^(-2.44 + 0.59·M) km, after Wells & Coppersmith (1994).
- **Intensity:** MMI = 6.52 + 0.76·M − 3.54·log10(R) + soil ΔMMI.
  - Calibrated by weighted least squares (every earthquake weighs the same) on **167 real intensities from 28 earthquakes** (USGS ShakeMap and IGP).
  - The earlier calibration used only 9 points and overestimated large earthquakes (+0.59 degree bias).
- **Out-of-sample validation** (*Evidence* tab, `R/validacion.R`):
  - **80/20 split by earthquake, repeated 500 times**: median test error of 0.81 MMI.
  - **Leave one earthquake out (LOEO)**: error of 0.83 MMI, with 82 % of predictions within ±1 degree.
  - **Verdict: validated** (meets 4 of 4 criteria fixed before measuring).
  - It also passes **15 of 15 coherence tests**.
- **Map:** intensity is computed on a ~450 m grid (`R/malla.R`). Each cell's soil is the slope-based Vs30; where CISMID classifies the district, its classification is used.
- **Operator A ring assumption** (P1): unprotected aerial fibre along the Costa Verde cliffs, where landslides occurred at intensities VI-VII in 1974 and 2007. The ring is cut if its mean MMI reaches 6.5.
- **Check against a real event:** the 15/06/2025 earthquake (M5.6, USGS) gives 0 % of sites down; OSIPTEL reported no service interruption.
- **Site failures:** fragility curves for structure, power and fibre, plus battery depletion.
- **P1 scenario assumption:** Operator A has an unprotected fibre ring in southern Lima. It can be switched off with its toggle.
- **Early warning:** Vp = 6.5 km/s and Vs = 3.5 km/s, with detection at the nearest coastal station plus 4 s of processing.
- **Tsunami:** shallow-water speed √(g·400 m).
- **Congestion:** peak demand scales with the felt intensity.
- **Live alert-level threshold:** a **proposal** of this prototype; current regulation sets no thresholds.

### Synthetic (declared)
- Battery autonomy and fibre redundancy of each site.
- Scenario facts: percentages, times and number of calls.

### Legal sources
The knowledge base of 45 verified articles is in `../knowledge_base/`. The official texts are in `../../investigacion_P1/fuentes/`.
