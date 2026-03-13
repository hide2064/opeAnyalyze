from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import schema, analysis, rf

app = FastAPI(
    title="opeAnyalyze API",
    description="MySQL データ分析 REST API",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://localhost:3000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(schema.router)
app.include_router(analysis.router)
app.include_router(rf.router)


@app.get("/")
def root():
    return {"message": "opeAnyalyze API is running"}
