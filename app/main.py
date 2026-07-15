from fastapi import FastAPI


app = FastAPI(title="TaskFlow API")


@app.get("/")
def read_root() -> dict[str, str]:
    return {"message": "TaskFlow API is running"}


@app.get("/health")
def health_check() -> dict[str, str]:
    return {"status": "healthy"}
