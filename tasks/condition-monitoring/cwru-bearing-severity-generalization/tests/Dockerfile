FROM python:3.12-slim

WORKDIR /tests
COPY test.sh /tests/test.sh
COPY reference_outputs.json /tests/reference_outputs.json
RUN chmod +x /tests/test.sh
