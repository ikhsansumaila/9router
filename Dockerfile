# TAHAP 1: Panggil Ubuntu asli dan ambil organ dalamnya (Library)
FROM ubuntu:22.04 AS ubuntu-libs
RUN apt-get update && apt-get install -y libgomp1 libstdc++6 curl

# TAHAP 2: Masukkan ke Alpine (9router)
FROM decolua/9router:latest
USER root

# 1. Siapkan folder karantina khusus library Ubuntu agar tidak bentrok dengan Alpine
RUN mkdir -p /ubuntu-libs /lib64

# 2. Salin SEMUA library C++, OpenMP, dan Glibc murni dari Ubuntu ke folder karantina
COPY --from=ubuntu-libs /lib/x86_64-linux-gnu/ /ubuntu-libs/
COPY --from=ubuntu-libs /usr/lib/x86_64-linux-gnu/ /ubuntu-libs/
# Salin curl beserta dependensinya dari ubuntu-libs ke lokasi yang dapat diakses di image utama
COPY --from=ubuntu-libs /usr/bin/curl /usr/bin/curl
# Agar curl bisa jalan, dia butuh libcurl4 dan libbrotli, kita copy semuanya
RUN chmod +x /usr/bin/curl

# 3. Buat jembatan penerjemah emas ke linker Ubuntu
RUN ln -sf /ubuntu-libs/ld-linux-x86-64.so.2 /lib64/ld-linux-x86-64.so.2

# 4. Masukkan biner Codex dan ganti namanya jadi 'codex.bin' (ini mesin aslinya)
COPY codex /usr/local/bin/codex.bin
RUN chmod +x /usr/local/bin/codex.bin

# 5. Buat Script Pembungkus (Wrapper) untuk mengecoh dashboard 9router
# Saat dashboard memanggil 'codex', script ini akan memaksa biner berjalan pakai library Ubuntu!
RUN echo '#!/bin/sh' > /usr/local/bin/codex && \
    echo 'export LD_LIBRARY_PATH=/ubuntu-libs' >> /usr/local/bin/codex && \
    echo 'exec /lib64/ld-linux-x86-64.so.2 /usr/local/bin/codex.bin "$@"' >> /usr/local/bin/codex && \
    chmod +x /usr/local/bin/codex

# 6. Buat wrapper untuk curl agar menggunakan library Ubuntu (libcurl4 dll)
RUN mv /usr/bin/curl /usr/bin/curl.bin && \
    echo '#!/bin/sh' > /usr/bin/curl && \
    echo 'export LD_LIBRARY_PATH=/ubuntu-libs' >> /usr/bin/curl && \
    echo 'exec /lib64/ld-linux-x86-64.so.2 /usr/bin/curl.bin "$@"' >> /usr/bin/curl && \
    chmod +x /usr/bin/curl