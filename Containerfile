# Tools for checking a model without running it. Built once with network; every check runs with --network none.
FROM docker.io/library/python:3.12-slim
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt \
 && useradd -m -u 10001 vet
USER vet
WORKDIR /work
