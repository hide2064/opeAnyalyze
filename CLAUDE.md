# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

RF wireless test data analysis web application.
- **Data source**: MySQL 8.4 (`C:\MySQLData`, DB: `cellularAnylyze`, table: `rf_test_data`)
- **Backend**: Python / FastAPI (`backend/`)
- **Frontend**: Vue 3 + TypeScript + ECharts (`frontend/`)

## Commands

### Backend

```bash
cd backend

# Start (from project root via bat)
start_backend.bat

# Start manually
backend\.venv\Scripts\python.exe -m uvicorn app.main:app --reload --reload-dir backend --app-dir backend --port 8000

# Install dependencies
cd backend && .venv\Scripts\activate && pip install -r requirements.txt

# Import CSV data into MySQL
.venv\Scripts\python.exe scripts/load_csv.py --csv "C:/work/opeAnyalyze/sampleData/MT8821C_Test_Data_Sample.csv"
# Add --truncate to replace existing data
```

### Frontend

```bash
cd frontend
npm run dev      # Dev server at http://localhost:5173
npm run build    # Type-check + production build
```

### Both at once

```
start_all.bat    # Opens backend and frontend in separate windows
```

## Architecture

### Backend (`backend/app/`)

- **`main.py`** — FastAPI app, CORS config, router registration
- **`config.py`** — Reads `backend/.env` using absolute path (`Path(__file__).parent.parent / ".env"`) to avoid working-directory issues when launched via `--app-dir`
- **`database.py`** — SQLAlchemy engine singleton + `get_connection()` context manager
- **`routers/schema.py`** — `GET /api/v1/tables`, `GET /api/v1/tables/{table}/columns`
- **`routers/analysis.py`** — Generic analysis endpoints (`POST /api/v1/analysis/{type}`)
- **`routers/rf.py`** — RF test data specific endpoints (`GET /api/v1/rf/*`)
- **`analyzers/base.py`** — SQL injection prevention: `validate_identifier()` backtick-escapes table/column names; `build_where_clause()` generates parameterized WHERE clauses
- **`analyzers/`** — One module per analysis type: `statistics`, `timeseries`, `distribution`, `correlation`, `groupby`

### RF-specific API (`routers/rf.py`)

All endpoints accept filter arrays as query params (`dut_models[]`, `technologies[]`, `bands[]`, etc.):

| Endpoint | Description |
|---|---|
| `GET /rf/filters` | Distinct values for all slicer dimensions |
| `GET /rf/summary` | Total / PASS / FAIL / yield % KPIs |
| `GET /rf/yield?group_by=Test_Item` | PASS/FAIL counts grouped by any dimension |
| `GET /rf/distribution?test_item=EVM` | Per-group stats + raw scatter data with limit lines |
| `GET /rf/trend?test_item=EVM&freq=1D&metric=yield` | Time-series yield or avg value |
| `GET /rf/margin?test_item=EVM&x_axis=Temperature_C` | Scatter of measured vs X with upper/lower limits |

### Frontend (`frontend/src/`)

- **`stores/rfStore.ts`** — Single Pinia store holding all filter selections (`selected`) and all chart result data. Calling `rfStore.refresh()` fires all 5 API calls in parallel via `Promise.all` and updates every chart simultaneously.
- **`stores/schemaStore.ts`** — Generic table/column schema for the general analysis tab
- **`views/RfDashboardView.vue`** — Main dashboard: mounts `SlicerPanel` + KPI cards + 4 chart components. Chart config changes (group-by, freq, x-axis) emit events that update store fields and call `refresh()`.
- **`components/filters/SlicerPanel.vue`** — PowerBI-style multi-select slicers; any change calls `rfStore.refresh()`
- **`components/rf/`** — `KpiCards`, `YieldChart`, `DistributionChart`, `TrendChart`, `MarginChart`
- **`api/rf.ts`** — `buildParams()` converts `Record<string, string[]>` filter state into `URLSearchParams` arrays

### Data schema (`rf_test_data`)

Key columns: `Test_ID`, `Timestamp`, `DUT_Model`, `DUT_Serial`, `Operator_ID`, `Technology`, `Band`, `Bandwidth_MHz`, `Channel_Position`, `UL_Frequency_MHz`, `DL_Frequency_MHz`, `Modulation`, `RB_Allocation`, `Temperature_C`, `Supply_Voltage_V`, `Test_Item`, `Measured_Value`, `Unit`, `Upper_Limit`, `Lower_Limit`, `Judgment`

## MySQL Setup Notes

- Service name: `MySQL84`, data directory: `C:\MySQLData`
- Authentication: `caching_sha2_password` (default for MySQL 8.4 — `mysql_native_password` was removed)
- Start service: `net start MySQL84` (requires admin if not set to auto-start)
- Helper scripts: `fix_mysql_permissions.bat` / `.ps1` for permission/password recovery
