# Use slim python base
FROM python:3.11-slim

# set working dir
WORKDIR /app

# environment: avoid Python writing pycache and buffer stdout
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    POETRY_VIRTUALENVS_CREATE=false \
    PATH=/app/.local/bin:$PATH \
    PORT=8000 \
    GUNICORN_WORKERS=2

# install system deps required for some packages (if any)
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    curl \
    && rm -rf /var/lib/apt/lists/*

# copy requirements (note: your file is requirement.txt from listing)
COPY requirement.txt ./requirement.txt

# install python deps
RUN pip install --upgrade pip \
    && pip install --user -r requirement.txt

# copy app
COPY . /app

# create a non-root user and chown app (optional but recommended)
RUN useradd -m appuser && chown -R appuser:appuser /app
USER appuser

# expose port
EXPOSE $PORT

# healthcheck (optional)
HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD curl -f http://localhost:${PORT}/docs || exit 1

# run with gunicorn + uvicorn workers
# Assumes your FastAPI app instance is `app` inside main.py -> "main:app"
CMD ["gunicorn", "main:app", \
     "-k", "uvicorn.workers.UvicornWorker", \
     "-w", "2", \
     "-b", "0.0.0.0:8000", \
     "--log-level", "info", \
     "--access-logfile", "-"]
