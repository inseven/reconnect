FROM buildpack-deps:trixie@sha256:9ee2912b56201d736f585ef31f2ded84cd003b072c500d771d754d02c7f66dcc

RUN apt-get update \
    && apt-get install --yes --no-install-recommends lua5.4 \
    && rm -rf /var/lib/apt/lists/*

# SIBO SDK
RUN curl --fail --location --output /tmp/sibo-sdk.zip https://f002.backblazeb2.com/file/psion-sdks/sibo-sdk-20261206193952.zip \
    && echo "c1422b736c712ccd3c2eef27d45462a464f6d4b8d2f50d0b13126e654c975e0a  /tmp/sibo-sdk.zip" | sha256sum --check \
    && unzip -q /tmp/sibo-sdk.zip -d /opt/sibo \
    && chmod -R a+rX /opt/sibo \
    && rm /tmp/sibo-sdk.zip

# emu2
RUN git clone https://github.com/dmsc/emu2.git /opt/emu2 \
    && cd /opt/emu2 \
    && git checkout --detach 9d8698d06e67359bc8b230c2d19d5b1503e60819 \
    && make

ENV PATH="/opt/emu2:/opt/sibo/bin:$PATH"

WORKDIR /workspace
