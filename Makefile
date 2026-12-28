KEYCLOAK ?= quay.io/keycloak/keycloak:26.8.4
# An address of this machine that containers can reach, for back-channel logout.
HOST_ADDRESS ?= $(firstword $(shell hostname -I 2>/dev/null) host.docker.internal)

.PHONY: all check fmt test interop

all: check test

check:
	geblang check --strict src
	geblang check --strict tests
	geblang check --strict examples
	geblang check --strict interop

fmt:
	geblang fmt src/*.gb src/webauthn/*.gb tests/*.gb

test:
	geblang test tests
	geblang test --runtime evaluator tests

# Needs Docker.
interop:
	docker run -d --rm --name gebauth-keycloak -p 127.0.0.1:18080:8080 \
		--add-host host.docker.internal:host-gateway \
		-e KC_BOOTSTRAP_ADMIN_USERNAME=admin -e KC_BOOTSTRAP_ADMIN_PASSWORD=admin \
		$(KEYCLOAK) start-dev
	for i in $$(seq 90); do curl -sf -o /dev/null http://localhost:18080/realms/master && break; sleep 1; done
	GEBLANG_PATH=src geblang interop/keycloak.gb http://localhost:18080 $(HOST_ADDRESS); code=$$?; docker stop gebauth-keycloak; exit $$code
