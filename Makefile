.PHONY: all check fmt test

all: check test

check:
	geblang check --strict src
	geblang check --strict tests
	geblang check --strict examples

fmt:
	geblang fmt src/*.gb src/webauthn/*.gb tests/*.gb

test:
	geblang test tests
	geblang test --runtime evaluator tests
