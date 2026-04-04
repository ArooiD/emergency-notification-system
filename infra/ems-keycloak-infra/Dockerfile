FROM keycloak/keycloak:26.5.7

COPY --chown=1000:1000 --link ems-realm.json /opt/keycloak/data/import/ems-realm.json

ENTRYPOINT ["/opt/keycloak/bin/kc.sh", "start-dev", "--import-realm"]