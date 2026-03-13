# opeAnyalyze 設計書

**バージョン**: 1.0.0
**作成日**: 2026-03-14
**概要**: MySQLに蓄積されたRF無線試験データをブラウザ上でインタラクティブに分析するWebアプリケーション

---

## 1. システム概要

```
┌─────────────────────────────────────────────────────────────────┐
│                        opeAnyalyze                              │
│                                                                 │
│  ┌──────────┐   CSV    ┌─────────┐   SQL    ┌───────────────┐  │
│  │ 試験装置  │ ──────→ │  MySQL  │ ←──────  │  Python       │  │
│  │MT8821C等 │  import  │  8.4    │          │  FastAPI      │  │
│  └──────────┘          │cellularA│  REST    │  :8000        │  │
│                        │nylyze   │ ──────→  │               │  │
│                        └─────────┘          └───────┬───────┘  │
│                                                     │ JSON     │
│                                             ┌───────▼───────┐  │
│                                             │  Vue.js 3     │  │
│                                             │  ECharts      │  │
│                                             │  :5173        │  │
│                                             └───────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. アーキテクチャ

### 2.1 全体構成

```
opeAnyalyze/
├── backend/                # Python / FastAPI
│   ├── app/
│   │   ├── main.py         # アプリエントリ・CORS設定
│   │   ├── config.py       # .env 読み込み（絶対パス）
│   │   ├── database.py     # SQLAlchemy エンジン管理
│   │   ├── routers/        # APIエンドポイント
│   │   ├── analyzers/      # 分析ロジック
│   │   ├── services/       # スキーマ取得サービス
│   │   └── models/         # Pydantic リクエスト/レスポンス
│   ├── scripts/
│   │   └── load_csv.py     # CSVインポートスクリプト
│   └── .env                # DB接続情報
│
├── frontend/               # Vue.js 3 / TypeScript
│   └── src/
│       ├── api/            # Axios APIクライアント
│       ├── stores/         # Pinia 状態管理
│       ├── views/          # ページコンポーネント
│       ├── components/
│       │   ├── filters/    # スライサー（絞り込みUI）
│       │   ├── rf/         # RFダッシュボード用チャート
│       │   ├── charts/     # 汎用チャート
│       │   └── controls/   # 汎用分析フォーム
│       └── types/          # TypeScript 型定義
│
├── docs/                   # 設計書
├── start_all.bat           # 一括起動
└── CLAUDE.md               # AI開発ガイド
```

---

## 3. 画面設計

### 3.1 RF試験ダッシュボード（メイン画面）

```
┌──────────────────────────────────────────────────────────────────────┐
│  opeAnyalyze  │ RF試験ダッシュボード ▶ │ 汎用分析 │                  │
├──────────────────────────────────────────────────────────────────────┤
│ [フィルタ]  DUTモデル▾  テクノロジー▾  バンド▾  温度▾  電圧▾  合否▾  │
├───────────────┬───────────────┬──────────────┬────────────────────── │
│  総測定数      │  PASS         │  FAIL        │  歩留り               │
│  1,000        │  997          │  3           │  99.7 %               │
├───────────────────────────────────────┬──────────────────────────────┤
│  合否率（グループ別）積み上げ棒グラフ  │  時系列推移 折れ線グラフ     │
│  ▉PASS ▉FAIL                          │  歩留り/平均値 選択可        │
│  ▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉▉            │  ___________________________  │
│                                       │ /                            │
│  [グループ軸選択▾]                     │  [集計期間▾] [指標▾]         │
├───────────────────────────────────────────────────────────────────── │
│  測定値分布（散布図 + 上下限ライン）                                  │
│  ・x軸: データインデックス / y軸: 測定値                             │
│  ・上限(赤)・下限(橙)破線  ・FAIL点は△マーカー                      │
│  [Test_Item選択▾] [グループ軸選択▾]  統計テーブル（平均・標準偏差等）│
├─────────────────────────────────────────┬────────────────────────────┤
│  マージン分析（散布図）                  │  FAIL一覧テーブル           │
│  x軸: 温度/電圧/周波数 選択可           │  Test_Item / FAIL数 / 歩留り│
│  PASS●(緑) / FAIL△(赤)                │                             │
│  上限・下限ライン表示                   │                             │
└─────────────────────────────────────────┴────────────────────────────┘
```

### 3.2 汎用分析画面

```
┌──────────────────┬───────────────────────────────────────────────────┐
│  サイドパネル     │  結果エリア                                       │
│  ─────────────   │                                                   │
│  テーブル選択▾   │  【基本統計】 → 記述統計テーブル                  │
│                  │  【時系列】   → 折れ線グラフ（DataZoom付き）       │
│  分析種別▾       │  【分布】     → ヒストグラム                       │
│  ・基本統計      │  【相関行列】 → ヒートマップ                       │
│  ・時系列        │  【グループ集計】→ 棒グラフ + テーブル             │
│  ・分布          │                                                   │
│  ・相関行列      │                                                   │
│  ・グループ集計  │                                                   │
│                  │                                                   │
│  [分析実行]      │                                                   │
└──────────────────┴───────────────────────────────────────────────────┘
```

---

## 4. データフロー

### 4.1 フィルタ操作 → 全チャート更新

```mermaid
sequenceDiagram
    actor User
    participant Slicer as SlicerPanel.vue
    participant Store as rfStore (Pinia)
    participant API as FastAPI /api/v1/rf/*
    participant DB as MySQL

    User->>Slicer: フィルタ選択変更
    Slicer->>Store: selected[key] = value
    Slicer->>Store: refresh()

    par 5本並列リクエスト
        Store->>API: GET /rf/summary?dut_models=...
        Store->>API: GET /rf/yield?group_by=Test_Item&...
        Store->>API: GET /rf/distribution?test_item=...
        Store->>API: GET /rf/trend?test_item=...
        Store->>API: GET /rf/margin?test_item=...
    end

    API->>DB: SELECT（パラメータ化クエリ）
    DB-->>API: 結果セット
    API-->>Store: JSON レスポンス

    Store->>Store: summary / yieldData / distStats 等を更新
    Store-->>Slicer: リアクティブ更新
    Note over Slicer: Vue リアクティビティにより<br/>全チャートが自動再描画
```

### 4.2 CSVインポートフロー

```mermaid
flowchart LR
    A[MT8821C\nCSVファイル] -->|load_csv.py| B[型変換\n・数値: float\n・空/ハイフン: NULL]
    B -->|INSERT...ON DUPLICATE| C[(MySQL\nrf_test_data)]
    C -->|1,000件| D[分析API]
```

---

## 5. API設計

### 5.1 エンドポイント一覧

| メソッド | パス | 説明 |
|---|---|---|
| GET | `/api/v1/tables` | テーブル一覧取得 |
| GET | `/api/v1/tables/{table}/columns` | カラム一覧取得 |
| POST | `/api/v1/analysis/statistics` | 基本統計分析 |
| POST | `/api/v1/analysis/timeseries` | 時系列分析 |
| POST | `/api/v1/analysis/distribution` | 分布（ヒストグラム）分析 |
| POST | `/api/v1/analysis/correlation` | 相関行列分析 |
| POST | `/api/v1/analysis/groupby` | グループ集計分析 |
| GET | `/api/v1/rf/filters` | RFフィルタ選択肢取得 |
| GET | `/api/v1/rf/summary` | KPIサマリ取得 |
| GET | `/api/v1/rf/yield` | 合否率（グループ別）|
| GET | `/api/v1/rf/distribution` | 測定値分布 |
| GET | `/api/v1/rf/trend` | 時系列推移 |
| GET | `/api/v1/rf/margin` | マージン分析 |

### 5.2 共通フィルタパラメータ（RF系）

全RFエンドポイントで以下のクエリパラメータを配列で受け付ける：

| パラメータ | 型 | 対応列 |
|---|---|---|
| `dut_models` | string[] | DUT_Model |
| `technologies` | string[] | Technology |
| `bands` | string[] | Band |
| `test_items` | string[] | Test_Item |
| `temperatures` | string[] | Temperature_C |
| `voltages` | string[] | Supply_Voltage_V |
| `judgments` | string[] | Judgment |
| `operators` | string[] | Operator_ID |

### 5.3 レスポンス例（/rf/summary）

```json
{
  "total": 1000,
  "pass_count": 997,
  "fail_count": 3,
  "yield_pct": 99.7
}
```

---

## 6. データベース設計

### 6.1 テーブル定義（rf_test_data）

```
┌─────────────────────────────────────────────────────────────────┐
│                      rf_test_data                               │
├──────────────────┬──────────────┬──────────┬────────────────────┤
│ カラム名          │ 型           │ NULL許可 │ 説明               │
├──────────────────┼──────────────┼──────────┼────────────────────┤
│ Test_ID ★PK      │ VARCHAR(20)  │ NO       │ テストID（T000001）│
│ Timestamp        │ DATETIME     │ YES      │ 測定日時           │
│ DUT_Model        │ VARCHAR(50)  │ YES      │ DUTモデル名        │
│ DUT_Serial       │ VARCHAR(50)  │ YES      │ シリアル番号       │
│ Operator_ID      │ VARCHAR(20)  │ YES      │ 操作者ID           │
│ Technology       │ VARCHAR(20)  │ YES      │ LTE / NR / W-CDMA  │
│ Band             │ VARCHAR(20)  │ YES      │ Band1, n77 等      │
│ Bandwidth_MHz    │ DECIMAL(8,2) │ YES      │ 帯域幅 [MHz]       │
│ Channel_Position │ VARCHAR(20)  │ YES      │ Low / Mid / High   │
│ UL_Frequency_MHz │ DECIMAL(12,3)│ YES      │ UL周波数 [MHz]     │
│ DL_Frequency_MHz │ DECIMAL(12,3)│ YES      │ DL周波数 [MHz]     │
│ Modulation       │ VARCHAR(20)  │ YES      │ 変調方式           │
│ RB_Allocation    │ VARCHAR(10)  │ YES      │ RBアロケーション   │
│ Temperature_C    │ DECIMAL(6,1) │ YES      │ 試験温度 [℃]       │
│ Supply_Voltage_V │ DECIMAL(5,2) │ YES      │ 電源電圧 [V]       │
│ Test_Item        │ VARCHAR(60)  │ YES      │ 試験項目名         │
│ Measured_Value   │ DECIMAL(15,4)│ YES      │ 測定値             │
│ Unit             │ VARCHAR(20)  │ YES      │ 単位               │
│ Upper_Limit      │ DECIMAL(15,4)│ YES      │ 上限値             │
│ Lower_Limit      │ DECIMAL(15,4)│ YES      │ 下限値             │
│ Judgment         │ VARCHAR(10)  │ YES      │ PASS / FAIL        │
└──────────────────┴──────────────┴──────────┴────────────────────┘
```

### 6.2 データ概要（サンプルデータ）

| 項目 | 値 |
|---|---|
| 総件数 | 1,000件 |
| PASS | 997件（99.7%）|
| FAIL | 3件（0.3%）|
| DUTモデル | 6種（DUT-A100 〜 DUT-C250）|
| テクノロジー | 3種（LTE / NR / W-CDMA）|
| バンド | 15種 |
| 試験項目 | 19種 |
| 温度条件 | 3点（-10℃ / 25℃ / 55℃）|
| 電圧条件 | 3点（3.5V / 3.8V / 4.2V）|

---

## 7. フロントエンド設計

### 7.1 状態管理（Pinia）

```mermaid
flowchart TD
    subgraph rfStore
        A[selected\nフィルタ選択状態] --> B[refresh]
        B -->|Promise.all| C[summary]
        B --> D[yieldData]
        B --> E[distStats / distRaw]
        B --> F[trendData]
        B --> G[marginData]
    end

    C --> H[KpiCards.vue]
    D --> I[YieldChart.vue]
    E --> J[DistributionChart.vue]
    F --> K[TrendChart.vue]
    G --> L[MarginChart.vue]

    subgraph schemaStore
        M[tables] --> N[columns]
    end
    N --> O[AnalysisForm.vue]
```

### 7.2 チャートコンポーネント一覧

| コンポーネント | チャート種別 | 使用ライブラリ | 説明 |
|---|---|---|---|
| `KpiCards.vue` | カード | HTML/CSS | 総数・PASS・FAIL・歩留り |
| `YieldChart.vue` | 積み上げ棒 | ECharts | グループ別合否率 |
| `DistributionChart.vue` | 散布図 | ECharts | 測定値分布・上下限線 |
| `TrendChart.vue` | 折れ線 | ECharts | 時系列推移（DataZoom）|
| `MarginChart.vue` | 散布図 | ECharts | マージン分析 |
| `LineChart.vue` | 折れ線 | ECharts | 汎用時系列 |
| `BarChart.vue` | 棒グラフ | ECharts | 汎用グループ集計 |
| `HistogramChart.vue` | ヒストグラム | ECharts | 汎用分布 |
| `HeatmapChart.vue` | ヒートマップ | ECharts | 相関行列 |

---

## 8. セキュリティ設計

### SQLインジェクション対策

| 対象 | 対策 |
|---|---|
| テーブル名・カラム名 | `validate_identifier()` でバッククォートエスケープ + 英数字チェック |
| WHERE句の値 | SQLAlchemy `text()` のバインドパラメータ（`:param`）を使用 |
| group_by / x_axis | サーバ側で許可リスト（`allowed` set）と照合 |

---

## 9. 環境・起動方法

### 動作環境

| 区分 | 内容 |
|---|---|
| OS | Windows 11 |
| Python | 3.12 |
| Node.js | 22系 |
| MySQL | 8.4.8（データ: `C:\MySQLData`）|
| 認証方式 | `caching_sha2_password`（MySQL 8.4デフォルト）|

### 起動手順

```
1. net start MySQL84      （サービスが停止中の場合）
2. start_all.bat          （バックエンド + フロントエンド同時起動）
3. http://localhost:5173  （ブラウザで開く）
```

### CSVインポート

```bash
cd backend
.venv\Scripts\python.exe scripts/load_csv.py \
  --csv "C:/work/opeAnyalyze/sampleData/MT8821C_Test_Data_Sample.csv" \
  [--truncate]   # 既存データを削除して再投入する場合
```

---

## 10. 依存ライブラリ

### Backend

| ライブラリ | バージョン | 用途 |
|---|---|---|
| fastapi | 0.115.6 | WebフレームワークAPI |
| uvicorn | 0.34.0 | ASGIサーバ |
| sqlalchemy | 2.0.36 | ORM・SQL実行 |
| pymysql | 1.1.1 | MySQLドライバ |
| pandas | 2.2.3 | データ集計・分析 |
| numpy | 2.2.1 | 数値計算 |
| scipy | 1.15.1 | 統計計算 |
| pydantic-settings | 2.7.0 | 設定管理 |

### Frontend

| ライブラリ | バージョン | 用途 |
|---|---|---|
| vue | 3.5.13 | UIフレームワーク |
| vue-router | 4.5.0 | ルーティング |
| pinia | 2.3.1 | 状態管理 |
| axios | 1.7.9 | HTTPクライアント |
| echarts | 5.5.1 | チャート描画 |
| vue-echarts | 7.0.3 | Vue向けEChartsラッパー |
| element-plus | 2.9.1 | UIコンポーネント |
| vite | 6.0.11 | ビルドツール |
