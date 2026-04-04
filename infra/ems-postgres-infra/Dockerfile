FROM postgres:18

ENV PGDATA=/data

HEALTHCHECK --interval=10s --timeout=5s --retries=5 \
  CMD ["pg_isready", "-U", "postgres", "-d", "postgres"]

EXPOSE 5432