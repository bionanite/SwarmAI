
FROM elixir:1.16 as build
ENV MIX_ENV=prod LANG=C.UTF-8
RUN apt-get update && apt-get install -y build-essential git
WORKDIR /app
COPY mix.exs ./
COPY config ./config
RUN mix local.hex --force && mix local.rebar --force && mix deps.get --only prod && mix deps.compile
COPY lib ./lib
COPY priv ./priv
RUN mix compile
RUN mix release
FROM debian:bookworm-slim as run
ENV LANG=C.UTF-8 MIX_ENV=prod SHELL=/bin/bash
RUN apt-get update && apt-get install -y openssl curl ca-certificates && update-ca-certificates
WORKDIR /app
COPY --from=build /app/_build/prod/rel/swarm_ai ./
EXPOSE 4000
ENV PHX_SERVER=true
CMD ["/app/bin/swarm_ai","start"]
