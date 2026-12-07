FROM alpine:latest AS build
RUN apk add --no-cache build-base autoconf automake git linux-headers \
    openssl-dev openssl-libs-static zlib-dev zlib-static
ARG OPENSSH_TAG=V_10_2_P1
RUN git clone --depth 1 --branch ${OPENSSH_TAG} https://github.com/openssh/openssh-portable /src
WORKDIR /src
RUN autoreconf && ./configure --with-ldflags=-static
RUN make -j"$(nproc)" ssh scp sftp ssh-keygen ssh-keyscan
# Checks: binary is static and post-quantum KEX is available
RUN ! readelf -l ssh | grep -q INTERP \
 && ./ssh -V \
 && ./ssh -Q kex | grep -x mlkem768x25519-sha256 \
 && ./ssh -Q kex | grep -x sntrup761x25519-sha512
RUN mkdir /out && cp ssh scp sftp ssh-keygen ssh-keyscan /out/ && strip /out/*

FROM scratch
COPY --from=build /out/ /
