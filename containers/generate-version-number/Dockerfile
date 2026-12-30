FROM python:3.15.3@sha256:df4a11766eb1fc814c2c6ee97f40f2b1344721187b8ba625cd4339577823c1c3

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --only-binary :all: --require-hashes --requirement /tmp/requirements.txt

# Work around incorrect ownership of mounted directories (https://github.com/apple/container/issues/2686).
RUN git config --system --add safe.directory /workspace

WORKDIR /workspace
