FROM python:3.12-slim

WORKDIR /app
RUN mkdir -p /app/data /app/output

COPY data/split_manifest.json /app/data/split_manifest.json
COPY data/diagnostic_cases.json /app/data/diagnostic_cases.json
