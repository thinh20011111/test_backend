# # ---------- Build stage ----------
# FROM ubuntu:20.04 AS build-dep

# SHELL ["/bin/bash", "-c"]
# RUN echo 'debconf debconf/frontend select Noninteractive' | debconf-set-selections

# # Install Node v16 (LTS)
# ENV NODE_VER="16.13.0"
# RUN ARCH= && \
#     dpkgArch="$(dpkg --print-architecture)" && \
#     case "${dpkgArch##*-}" in \
#       amd64) ARCH='x64';; \
#       ppc64el) ARCH='ppc64le';; \
#       s390x) ARCH='s390x';; \
#       arm64) ARCH='arm64';; \
#       armhf) ARCH='armv7l';; \
#       i386) ARCH='x86';; \
#       *) echo "unsupported architecture"; exit 1 ;; \
#     esac && \
#     echo "Etc/UTC" > /etc/localtime && \
#     apt-get update && \
#     apt-get install -y --no-install-recommends ca-certificates wget python apt-utils && \
#     cd ~ && \
#     wget -q https://nodejs.org/download/release/v$NODE_VER/node-v$NODE_VER-linux-$ARCH.tar.gz && \
#     tar xf node-v$NODE_VER-linux-$ARCH.tar.gz && \
#     rm node-v$NODE_VER-linux-$ARCH.tar.gz && \
#     mv node-v$NODE_VER-linux-$ARCH /opt/node

# Install Ruby 3.1.4
# ENV RUBY_VER="3.1.4"
# RUN apt-get update && \
#     apt-get install -y --no-install-recommends build-essential \
#       bison libyaml-dev libgdbm-dev libreadline-dev libjemalloc-dev \
#       libncurses5-dev libffi-dev zlib1g-dev libssl-dev && \
#     cd ~ && \
#     wget https://cache.ruby-lang.org/pub/ruby/${RUBY_VER%.*}/ruby-$RUBY_VER.tar.gz && \
#     tar xf ruby-$RUBY_VER.tar.gz && \
#     cd ruby-$RUBY_VER && \
#     ./configure --prefix=/opt/ruby \
#       --with-jemalloc \
#       --with-shared \
#       --disable-install-doc && \
#     make -j"$(nproc)" > /dev/null && \
#     make install && \
#     rm -rf ../ruby-$RUBY_VER.tar.gz ../ruby-$RUBY_VER

# ENV PATH="/opt/ruby/bin:/opt/node/bin:${PATH}"

# # Tooling & headers for bundle/yarn install
# RUN npm install -g npm@9.8.1 && \
#     npm install -g yarn && \
#     gem install bundler && \
#     apt-get update && \
#     apt-get install -y --no-install-recommends git libicu-dev libidn11-dev \
#       libpq-dev libprotobuf-dev protobuf-compiler shared-mime-info

# # Install app deps (Ruby & JS) in build stage
# COPY Gemfile* package.json yarn.lock /opt/emso/
# RUN cd /opt/emso && \
#     bundle config set --local deployment 'true' && \
#     bundle config set --local without 'development test' && \
#     bundle config set silence_root_warning true && \
#     bundle install -j"$(nproc)" && \
#     yarn install --pure-lockfile

# # ---------- Runtime stage ----------
# FROM ubuntu:20.04 AS runtime

# # Copy runtimes
# COPY --from=build-dep /opt/node /opt/node
# COPY --from=build-dep /opt/ruby /opt/ruby

# # PATH (không đưa /opt/emso/bin để tránh đụng binstub)
# ENV PATH="/opt/ruby/bin:/opt/node/bin:${PATH}"

# # Tạo user chạy app
# ARG UID=991
# ARG GID=991
# SHELL ["/bin/bash", "-o", "pipefail", "-c"]
# RUN apt-get update && \
#     echo "Etc/UTC" > /etc/localtime && \
#     apt-get install -y --no-install-recommends whois wget bc && \
#     addgroup --gid $GID emso && \
#     useradd -m -u $UID -g $GID -d /opt/emso emso && \
#     echo "emso:$(head /dev/urandom | tr -dc A-Za-z0-9 | head -c 24 | mkpasswd -s -m sha-256)" | chpasswd && \
#     rm -rf /var/lib/apt/lists/*

# # Runtime deps
# RUN echo 'debconf debconf/frontend select Noninteractive' | debconf-set-selections
# RUN apt-get update && \
#     apt-get -y --no-install-recommends install \
#       libssl1.1 libpq5 imagemagick ffmpeg libjemalloc2 \
#       libicu66 libprotobuf17 libidn11 libyaml-0-2 \
#       file ca-certificates tzdata libreadline8 gcc tini apt-utils bc && \
#     ln -s /opt/emso /emso && \
#     gem install bundler && \
#     rm -rf /var/cache && \
#     rm -rf /var/lib/apt/lists/*

# # Copy source + deps đã cài từ build stage
# COPY --chown=emso:emso . /opt/emso
# COPY --from=build-dep --chown=emso:emso /opt/emso /opt/emso

# # Làm việc trong thư mục app
# WORKDIR /opt/emso

# # Phòng trường hợp bin/* chưa có quyền thực thi (không bắt buộc, nhưng an toàn)
# RUN chmod +x bin/* || true

# # Env prod
# ENV RAILS_ENV="production" \
#     NODE_ENV="production" \
#     RAILS_SERVE_STATIC_FILES="true" \
#     BIND="0.0.0.0"

# # Chạy với user non-root
# USER emso

# # Precompile assets (dùng bundle exec để chắc gọi đúng rails gem)
# RUN OTP_SECRET=precompile_placeholder \
#     SECRET_KEY_BASE=precompile_placeholder \
#     bundle exec rails assets:precompile && \
#     yarn cache clean

# ENTRYPOINT ["/usr/bin/tini", "--"]
# CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
# EXPOSE 3000


# =========================
# Build stage (Ruby + gems)
# =========================
FROM ubuntu:20.04 AS build-dep

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC

# Toolchain + headers cho các native gem: pg, idn-ruby, charlock_holmes, cld3
RUN sed -i 's|http://archive.ubuntu.com/ubuntu/|mirror://mirrors.ubuntu.com/mirrors.txt|g' /etc/apt/sources.list && \
    sed -i 's|http://security.ubuntu.com/ubuntu/|mirror://mirrors.ubuntu.com/mirrors.txt|g' /etc/apt/sources.list && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
      ca-certificates wget curl git \
      build-essential pkg-config cmake \
      bison libyaml-dev libgdbm-dev libreadline-dev libjemalloc-dev \
      libncurses5-dev libffi-dev zlib1g-dev libssl-dev \
      libpq-dev \
      libidn11-dev \
      libicu-dev icu-devtools \
      libprotobuf-dev protobuf-compiler \
    && rm -rf /var/lib/apt/lists/*

# Build Ruby 3.1.4
ENV RUBY_VER="3.1.4"
RUN wget -q https://cache.ruby-lang.org/pub/ruby/${RUBY_VER%.*}/ruby-$RUBY_VER.tar.gz && \
    tar xf ruby-$RUBY_VER.tar.gz && cd ruby-$RUBY_VER && \
    ./configure --prefix=/opt/ruby --with-jemalloc --with-shared --disable-install-doc && \
    make -j"$(nproc)" > /dev/null && make install && \
    cd .. && rm -rf ruby-$RUBY_VER ruby-$RUBY_VER.tar.gz

# Đưa ruby vào PATH trước khi dùng gem/bundle
ENV PATH="/opt/ruby/bin:${PATH}"

# Bundler
RUN gem install bundler

# Cài gems (deployment) vào vendor/bundle
WORKDIR /opt/emso
COPY Gemfile Gemfile.lock /opt/emso/

# (Tùy chọn) sanity check: đảm bảo tool đã có
# RUN protoc --version && pkg-config --modversion icu-i18n protobuf

# Config build cho native gems rồi cài
RUN bundle config set deployment true && \
    bundle config set without 'development test' && \
    bundle config set silence_root_warning true && \
    bundle config set build.pg --with-pg-config=/usr/bin/pg_config && \
    bundle config set build.idn-ruby --with-idn-config=/usr/bin/idn-config && \
    bundle config set build.charlock_holmes --with-icu-dir=/usr && \
    bundle config set build.cld3 --with-protobuf-lib=/usr/lib/x86_64-linux-gnu --with-protobuf-include=/usr/include && \
    bundle install -j"$(nproc)"

# =========================
# Runtime stage (Ruby only)
# =========================
FROM ubuntu:20.04 AS runtime

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC

# Lib runtime (không cần gói -dev)
RUN apt-get update && \
    apt-get -y --no-install-recommends install \
      libssl1.1 libpq5 imagemagick ffmpeg libjemalloc2 \
      libicu66 libprotobuf17 libidn11 libyaml-0-2 \
      file ca-certificates tzdata libreadline8 gcc tini apt-utils bc whois wget \
    && rm -rf /var/lib/apt/lists/*

# Copy Ruby runtime & vendor/bundle đã cài từ build stage
COPY --from=build-dep /opt/ruby /opt/ruby
COPY --from=build-dep /opt/emso /opt/emso
ENV PATH="/opt/ruby/bin:${PATH}"

# Tạo user non-root
ARG UID=991
ARG GID=991
RUN addgroup --gid ${GID} emso && \
    useradd -m -u ${UID} -g ${GID} -d /opt/emso emso && \
    ln -s /opt/emso /emso && \
    gem install bundler

# Copy source app (không có Node/yarn)
WORKDIR /opt/emso
COPY --chown=emso:emso . /opt/emso

# Đảm bảo bin/* có quyền thực thi
RUN chmod +x bin/* || true

# ENV production (backend only; bật SERVE_STATIC_FILES=true nếu có prebuilt assets)
ENV RAILS_ENV=production \
    RAILS_LOG_TO_STDOUT=true \
    RAILS_SERVE_STATIC_FILES=false \
    BIND=0.0.0.0 \
    MALLOC_ARENA_MAX=2

USER emso
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
EXPOSE 3000
