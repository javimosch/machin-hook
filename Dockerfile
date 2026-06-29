# A small image: the ~80 kB binary on a slim glibc base with the libs it links
# (libssl for replaying to https targets, libsqlite3 for storage). Build the binary
# first with ./build.sh, then: docker build -t machin-hook .
FROM debian:stable-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends libssl3 libsqlite3-0 ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY machin-hook /usr/local/bin/machin-hook
ENV PORT=8080
WORKDIR /data
EXPOSE 8080
ENTRYPOINT ["machin-hook"]
